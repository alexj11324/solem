import Combine
import Foundation
import OSLog
import RevenueCat
import StoreKit

@MainActor
final class ProStore: ObservableObject {
    struct PriceComparison: Equatable {
        let regularPriceString: String
        let savingsPercent: Int
    }

    struct PromoOffering: Identifiable {
        let id: String
        let config: CatalogPromoOffer
        let offeringID: String
        let packages: [Package]
        let comparisons: [String: PriceComparison]

        func comparison(for package: Package) -> PriceComparison? {
            comparisons[package.storeProduct.productIdentifier]
        }

        var bestSavingsPercent: Int? {
            comparisons.values.map(\.savingsPercent).max()
        }
    }

    @Published private(set) var customer: CustomerInfo?
    @Published private(set) var packages: [Package] = []
    @Published private(set) var isLoading = false
    enum Transaction { case purchase, restore }
    @Published private(set) var transaction: Transaction?
    var isTransacting: Bool { transaction != nil }
    @Published var message: String?
    @Published private var pricingPresentations: Set<UUID> = []
    let trialReminder = TrialReminder()

    var isPricingVisible: Bool { !pricingPresentations.isEmpty }

    func setPricingVisible(_ visible: Bool, id: UUID) {
        if visible {
            pricingPresentations.insert(id)
        } else {
            pricingPresentations.remove(id)
        }
    }

    private var eligibleIntroOffers: [String: StoreProductDiscount] = [:]
    private let purchases: Purchases?
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Solem", category: "Purchases")
    var isConfigured: Bool { purchases != nil }
    var entitlement: EntitlementInfo? { customer?.entitlements.active["pro"] }
    var isPro: Bool { entitlement != nil }
    var renewingTrialEnd: Date? {
        guard let entitlement, entitlement.periodType == .trial, entitlement.willRenew,
              entitlement.ownershipType != .familyShared else { return nil }
        return entitlement.expirationDate
    }

    init() {
        #if DEBUG
        let prefixes = ["appl_", "test_"]
        #else
        let prefixes = ["appl_"]
        #endif
        guard let key = Bundle.main.object(forInfoDictionaryKey: "RevenueCatPublicKey") as? String,
              prefixes.contains(where: key.hasPrefix) else {
            purchases = nil
            return
        }
        let configuredPurchases = Purchases.configure(withAPIKey: key)
        purchases = configuredPurchases
        customer = configuredPurchases.cachedCustomerInfo
    }

    func observeCustomerInfo() async {
        guard let purchases else { return }
        for await info in purchases.customerInfoStream {
            await update(info)
        }
    }

    func refresh(forceCurrent: Bool = false) async {
        guard let purchases else { return }
        if trialReminder.issue != nil {
            await trialReminder.update(trialEnd: renewingTrialEnd)
        }
        do {
            let policy: CacheFetchPolicy = (forceCurrent || entitlement?.periodType == .trial) ? .fetchCurrent : .default
            await update(try await purchases.customerInfo(fetchPolicy: policy))
        } catch {
            if customer != nil { await trialReminder.update(trialEnd: renewingTrialEnd) }
            logger.error("Customer refresh failed (code \((error as NSError).code))")
        }
    }

    func syncRedeemedOffer() async {
        guard let purchases else { return }
        do {
            let info = try await purchases.syncPurchases()
            await update(info, requestPermission: true)
        } catch {
            logger.error("Offer code sync failed (code \((error as NSError).code))")
            await refresh(forceCurrent: true)
        }
    }

    private func update(_ info: CustomerInfo, requestPermission: Bool = false) async {
        // A foreground refresh can return after a newer purchase or restore.
        if info.requestDate >= (customer?.requestDate ?? .distantPast) { customer = info }
        await trialReminder.update(trialEnd: renewingTrialEnd, requestPermission: requestPermission)
    }

    func loadPlans() async {
        guard let purchases, !isLoading, !isTransacting else { return }
        isLoading = true
        defer { isLoading = false }
        await refresh()
        guard !isPro else { return }
        do {
            let current = try await purchases.offerings().current
            let plans = [current?.annual, current?.monthly, current?.lifetime].compactMap { $0 }
            for plan in plans {
                let id = plan.storeProduct.productIdentifier
                if plan.packageType == .annual,
                   let intro = plan.storeProduct.introductoryDiscount,
                   intro.paymentMode == .freeTrial,
                   await isEligibleForIntroOffer(plan, using: purchases) {
                    eligibleIntroOffers[id] = intro
                } else {
                    eligibleIntroOffers.removeValue(forKey: id)
                }
            }
            if plans.isEmpty { logger.error("Current offering has no supported packages") }
            packages = plans
        } catch {
            logger.error("Offering retrieval failed (code \((error as NSError).code))")
            packages = []
        }
    }

    /// Loads a remotely configured promotional Offering from RevenueCat.
    /// Fail-closed: returns nil if Pro is active, offering doesn't exist, or network fails.
    func loadPromoOffering(for config: CatalogPromoOffer) async -> PromoOffering? {
        guard let purchases, !isTransacting, !isPro,
              ContentCatalog.hasProContent(in: ContentCatalog.current) else { return nil }
        await refresh()
        guard !isPro, customer != nil else { return nil }
        do {
            let offerings = try await purchases.offerings()
            guard let offering = offerings.offering(identifier: config.offeringID) else {
                logger.info("Promo offering '\(config.offeringID, privacy: .public)' not found")
                return nil
            }
            let standard = [offering.annual, offering.monthly, offering.lifetime].compactMap { $0 }
            let promoPackages = standard.isEmpty ? offering.availablePackages : standard
            guard !promoPackages.isEmpty else {
                logger.info("Promo offering '\(config.offeringID, privacy: .public)' has no packages")
                return nil
            }

            var comparisons: [String: PriceComparison] = [:]
            let regularByType = regularPackagesByType(in: offerings.current)

            for package in promoPackages {
                let productID = package.storeProduct.productIdentifier
                let eligibleIntro: StoreProductDiscount?
                if let intro = package.storeProduct.introductoryDiscount,
                   await isEligibleForIntroOffer(package, using: purchases) {
                    eligibleIntroOffers[productID] = intro
                    eligibleIntro = intro
                } else {
                    eligibleIntroOffers.removeValue(forKey: productID)
                    eligibleIntro = nil
                }

                if let comparison = Self.priceComparison(
                    for: package,
                    eligibleIntro: eligibleIntro,
                    regularPackage: regularByType[package.packageType]
                ) {
                    comparisons[productID] = comparison
                }
            }

            return PromoOffering(
                id: "\(config.campaignID)::\(offering.identifier)",
                config: config,
                offeringID: offering.identifier,
                packages: promoPackages,
                comparisons: comparisons
            )
        } catch {
            logger.error("Promo offering retrieval failed (code \((error as NSError).code))")
            return nil
        }
    }

    func eligibleIntroOffer(for package: Package) -> StoreProductDiscount? {
        eligibleIntroOffers[package.storeProduct.productIdentifier]
    }

    func freeTrial(for package: Package) -> StoreProductDiscount? {
        guard package.packageType == .annual,
              let intro = eligibleIntroOffer(for: package),
              intro.paymentMode == .freeTrial else { return nil }
        return intro
    }

    private func isEligibleForIntroOffer(_ package: Package, using purchases: Purchases) async -> Bool {
        let product = package.storeProduct
        guard product.introductoryDiscount != nil else { return false }
        if let subscription = product.sk2Product?.subscription {
            return await subscription.isEligibleForIntroOffer
        }
        return await purchases.checkTrialOrIntroDiscountEligibility(product: product) == .eligible
    }

    private func regularPackagesByType(in offering: Offering?) -> [PackageType: Package] {
        guard let offering else { return [:] }
        var map: [PackageType: Package] = [:]
        for candidate in [offering.annual, offering.monthly, offering.lifetime].compactMap({ $0 }) {
            map[candidate.packageType] = candidate
        }
        return map
    }

    private static func priceComparison(
        for promo: Package,
        eligibleIntro: StoreProductDiscount?,
        regularPackage: Package?
    ) -> PriceComparison? {
        let product = promo.storeProduct

        if let intro = eligibleIntro,
           intro.paymentMode == .payUpFront || intro.paymentMode == .payAsYouGo,
           let productPeriod = product.subscriptionPeriod,
           intro.subscriptionPeriod.unit == productPeriod.unit,
           intro.subscriptionPeriod.value == productPeriod.value,
           intro.paymentMode == .payAsYouGo || intro.numberOfPeriods == 1,
           let percent = savingsPercent(regular: product.price, discounted: intro.price) {
            return PriceComparison(regularPriceString: product.localizedPriceString, savingsPercent: percent)
        }

        guard let regularPackage else { return nil }
        let regularProduct = regularPackage.storeProduct
        guard regularProduct.productIdentifier != product.productIdentifier,
              let regularCurrency = regularProduct.currencyCode,
              regularCurrency == product.currencyCode else { return nil }

        if promo.packageType != .lifetime {
            guard let regularPeriod = regularProduct.subscriptionPeriod,
                  let promoPeriod = product.subscriptionPeriod,
                  regularPeriod.unit == promoPeriod.unit,
                  regularPeriod.value == promoPeriod.value else { return nil }
        }

        guard let percent = savingsPercent(regular: regularProduct.price, discounted: product.price) else {
            return nil
        }
        return PriceComparison(regularPriceString: regularProduct.localizedPriceString, savingsPercent: percent)
    }

    private static func savingsPercent(regular: Decimal, discounted: Decimal) -> Int? {
        guard regular > 0, discounted >= 0, discounted < regular else { return nil }
        let ratio = NSDecimalNumber(decimal: (regular - discounted) / regular).doubleValue
        guard ratio.isFinite else { return nil }
        let percent = Int((ratio * 100).rounded())
        guard (5...95).contains(percent) else { return nil }
        return percent
    }

    func purchase(_ package: Package) async {
        guard let purchases, !isTransacting, !isLoading, !isPro, customer != nil,
              ContentCatalog.hasProContent(in: ContentCatalog.current) else { return }
        transaction = .purchase
        defer { transaction = nil }
        let productID = package.storeProduct.productIdentifier
        if let intro = package.storeProduct.introductoryDiscount {
            let eligible = await isEligibleForIntroOffer(package, using: purchases)
            guard !isPro, ContentCatalog.hasProContent(in: ContentCatalog.current) else { return }
            let previouslyEligible = eligibleIntroOffers[productID] != nil
            if eligible != previouslyEligible {
                if eligible {
                    eligibleIntroOffers[productID] = intro
                } else {
                    eligibleIntroOffers.removeValue(forKey: productID)
                }
                message = String(localized: "Your trial eligibility changed. Please review the updated plan before continuing.")
                return
            }
        }
        do {
            let result = try await purchases.purchase(package: package)
            guard !result.userCancelled else { return }
            await update(result.customerInfo, requestPermission: true)
            if !isPro {
                message = String(localized: "Your purchase is processing. Tap Restore if Pro doesn’t unlock shortly.")
            }
        } catch ErrorCode.purchaseCancelledError {
            return
        } catch ErrorCode.paymentPendingError {
            message = String(localized: "Payment is pending approval. Pro will activate once approved.")
        } catch {
            message = error.localizedDescription
        }
    }

    func restore() async {
        guard let purchases, !isTransacting, !isLoading else { return }
        transaction = .restore
        defer { transaction = nil }
        do {
            await update(try await purchases.restorePurchases(), requestPermission: true)
            message = isPro ? String(localized: "Solem Pro has been restored.") : String(localized: "No active Solem Pro purchase was found.")
        } catch {
            message = error.localizedDescription
        }
    }

    static func billingPeriod(for period: RevenueCat.SubscriptionPeriod?, locale: Locale) -> String? {
        guard let period else { return nil }
        if period.value == 1 {
            switch period.unit {
            case .day: return String(localized: "per day")
            case .week: return String(localized: "per week")
            case .month: return String(localized: "per month")
            case .year: return String(localized: "per year")
            @unknown default: return nil
            }
        }
        guard let duration = formattedDuration(period, locale: locale) else { return nil }
        return String(localized: "per \(duration)")
    }

    static func formattedDuration(_ period: RevenueCat.SubscriptionPeriod, count: Int = 1, locale: Locale) -> String? {
        let value = period.value * count
        guard value > 0 else { return nil }
        let components: DateComponents
        let units: NSCalendar.Unit
        switch period.unit {
        case .day: (components, units) = (DateComponents(day: value), .day)
        case .week: (components, units) = (DateComponents(day: 7 * value), .day)
        case .month: (components, units) = (DateComponents(month: value), .month)
        case .year: (components, units) = (DateComponents(year: value), .year)
        @unknown default: return nil
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        let formatter = DateComponentsFormatter()
        formatter.calendar = calendar
        formatter.allowedUnits = units
        formatter.unitsStyle = .full
        return formatter.string(from: components)
    }
}

extension ContentCatalog {
    static func proThemes(in catalog: Self?) -> [SolemTheme] {
        SolemTheme.allCases.filter { theme in
            CatalogTheme.defaultRequiresPro(theme.id)
        }
    }

    static func hasProContent(in catalog: Self?) -> Bool {
        [CatalogFeature.focusStats, .advancedStats, .intervals, .projectInsights, .cloudSync, .appleHealth]
            .contains { requiresPro($0, in: catalog) } ||
            !proThemes(in: catalog).isEmpty
    }
}

import Combine
import Foundation
import OSLog
import RevenueCat
import StoreKit

@MainActor
final class ProStore: ObservableObject {
    @Published private(set) var customer: CustomerInfo?
    @Published private(set) var packages: [Package] = []
    @Published private(set) var isLoading = false
    enum Transaction { case purchase, restore }
    @Published private(set) var transaction: Transaction?
    var isTransacting: Bool { transaction != nil }
    @Published var message: String?
    let trialReminder = TrialReminder()

    private var eligibleAnnualPackage: Package?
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

    func refresh() async {
        guard let purchases else { return }
        if trialReminder.issue != nil {
            await trialReminder.update(trialEnd: renewingTrialEnd)
        }
        do {
            let policy: CacheFetchPolicy = entitlement?.periodType == .trial ? .fetchCurrent : .default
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
            await refresh()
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
            var eligible: Package?
            if let annual = current?.annual, await canStartTrial(annual, using: purchases) {
                eligible = annual
            }
            if plans.isEmpty { logger.error("Current offering has no supported packages") }
            eligibleAnnualPackage = eligible
            packages = plans
        } catch {
            logger.error("Offering retrieval failed (code \((error as NSError).code))")
            eligibleAnnualPackage = nil
            packages = []
        }
    }

    func freeTrial(for package: Package) -> StoreProductDiscount? {
        guard package === eligibleAnnualPackage else { return nil }
        return package.storeProduct.introductoryDiscount
    }

    private func canStartTrial(_ package: Package, using purchases: Purchases) async -> Bool {
        let product = package.storeProduct
        guard package.packageType == .annual, product.introductoryDiscount?.paymentMode == .freeTrial else {
            return false
        }
        if let subscription = product.sk2Product?.subscription {
            return await subscription.isEligibleForIntroOffer
        }
        return await purchases.checkTrialOrIntroDiscountEligibility(product: product) == .eligible
    }

    func purchase(_ package: Package) async {
        guard let purchases, !isTransacting, !isLoading, !isPro, customer != nil,
              ContentCatalog.hasProContent(in: ContentCatalog.current) else { return }
        transaction = .purchase
        defer { transaction = nil }
        if package.packageType == .annual {
            let eligible = await canStartTrial(package, using: purchases)
            guard !isPro, ContentCatalog.hasProContent(in: ContentCatalog.current) else { return }
            if eligible != (freeTrial(for: package) != nil) {
                eligibleAnnualPackage = eligible ? package : nil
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

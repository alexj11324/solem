import Combine
import Foundation
import OSLog
import RevenueCat

@MainActor
final class ProStore: ObservableObject {
    @Published private(set) var customer: CustomerInfo?
    @Published private(set) var packages: [Package] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isTransacting = false
    @Published var message: String?

    private var eligibleAnnualPackage: Package?
    private let purchases: Purchases?
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Solem", category: "Purchases")
    var isConfigured: Bool { purchases != nil }
    var entitlement: EntitlementInfo? { customer?.entitlements.active["pro"] }
    var isPro: Bool { entitlement != nil }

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
            update(info)
        }
    }

    func refresh() async {
        guard let purchases else { return }
        do {
            update(try await purchases.customerInfo())
        } catch {
            logger.error("Customer refresh failed (code \((error as NSError).code))")
        }
    }

    private func update(_ info: CustomerInfo) {
        // A foreground refresh can return after a newer purchase or restore.
        if let customer, customer.requestDate > info.requestDate { return }
        customer = info
    }

    func loadPlans() async {
        guard let purchases, !isLoading, !isTransacting else { return }
        isLoading = true
        eligibleAnnualPackage = nil
        defer { isLoading = false }
        await refresh()
        guard !isPro else { return }
        do {
            let current = try await purchases.offerings().current
            packages = [current?.annual, current?.monthly, current?.lifetime].compactMap { $0 }
            if packages.isEmpty {
                logger.error("Current offering has no supported packages")
            }
            if let annual = current?.annual,
               annual.storeProduct.introductoryDiscount?.paymentMode == .freeTrial,
               await purchases.checkTrialOrIntroDiscountEligibility(product: annual.storeProduct) == .eligible {
                eligibleAnnualPackage = annual
            }
        } catch {
            logger.error("Offering retrieval failed (code \((error as NSError).code))")
            packages = []
        }
    }

    func freeTrial(for package: Package) -> StoreProductDiscount? {
        guard package === eligibleAnnualPackage else { return nil }
        return package.storeProduct.introductoryDiscount
    }

    func purchase(_ package: Package) async {
        guard let purchases, !isTransacting, !isLoading, !isPro, customer != nil,
              ContentCatalog.hasProContent(in: ContentCatalog.current) else { return }
        isTransacting = true
        defer { isTransacting = false }
        do {
            let result = try await purchases.purchase(package: package)
            guard !result.userCancelled else { return }
            update(result.customerInfo)
            if !isPro {
                message = "Your purchase is processing. Try Restore Purchases if Pro doesn’t appear."
            }
        } catch ErrorCode.purchaseCancelledError {
            return
        } catch ErrorCode.paymentPendingError {
            message = "Payment is pending approval. Pro will activate once approved."
        } catch {
            message = error.localizedDescription
        }
    }

    func restore() async {
        guard let purchases, !isTransacting, !isLoading else { return }
        isTransacting = true
        defer { isTransacting = false }
        do {
            update(try await purchases.restorePurchases())
            message = isPro ? "Solem Pro has been restored." : "No active Solem Pro purchase was found."
        } catch {
            message = error.localizedDescription
        }
    }
}

extension ContentCatalog {
    static func proThemes(in catalog: Self?) -> [SolemTheme] {
        SolemTheme.allCases.filter { theme in
            theme.catalogEntry(in: catalog)?.isProOnly ?? CatalogTheme.defaultRequiresPro(theme.id)
        }
    }

    static func hasProContent(in catalog: Self?) -> Bool {
        catalog?.requiresPro(.autoStart) == true || catalog?.requiresPro(.advancedStats) == true ||
            !proThemes(in: catalog).isEmpty
    }
}

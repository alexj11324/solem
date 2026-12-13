import RevenueCat
import SwiftUI

struct PricingView: View {
    @EnvironmentObject private var pro: ProStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    @State private var selection: String?
    let catalogRevision: String?
    var previewTheme: SolemTheme?

    private var selectedPackage: Package? {
        pro.packages.first { $0.identifier == selection } ?? pro.packages.first
    }

    var body: some View {
        let catalog = ContentCatalog.current
        let proThemes = previews(in: catalog)
        NavigationStack {
            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: 12) {
                        if !proThemes.isEmpty {
                            ThemeLibraryPreview(themes: proThemes,
                                                height: min(280, proxy.size.height * 0.28),
                                                isCovered: pro.isTransacting)
                                .id(catalogRevision)
                        }
                        if catalog?.requiresPro(.autoStart) == true {
                            Label("Automatically start the next timer", systemImage: "play.circle")
                        }
                        if catalog?.requiresPro(.advancedStats) == true {
                            Label("Monthly and yearly focus statistics", systemImage: "chart.bar")
                        }
                        if let entitlement = pro.entitlement {
                            activePlan(entitlement)
                        } else if !ContentCatalog.hasProContent(in: catalog) {
                            Text("Pro plans are currently unavailable.")
                        } else if pro.isLoading && pro.packages.isEmpty {
                            ProgressView("Loading plans…")
                        } else if pro.customer == nil {
                            Text("Couldn’t check your Pro status.")
                            Button("Try Again") { Task { await pro.loadPlans() } }
                        } else if let package = selectedPackage {
                            let trial = trialDisclosure(for: package)
                            plans
                            ZStack {
                                ForEach(pro.packages, id: \.identifier) { plan in
                                    Text(disclosure(for: plan))
                                        .opacity(plan.identifier == package.identifier ? 1 : 0)
                                        .accessibilityHidden(plan.identifier != package.identifier)
                                }
                            }
                            .font(.subheadline)
                            .multilineTextAlignment(.center)
                            purchaseButton(package, includesTrial: trial != nil)
                            ZStack {
                                let lifetime = package.packageType == .lifetime
                                Text("Subscriptions renew automatically unless canceled at least 24 hours before renewal.")
                                    .opacity(lifetime ? 0 : 1)
                                    .accessibilityHidden(lifetime)
                                if lifetime { Text("Solem Pro stays unlocked without recurring charges.") }
                            }
                                .multilineTextAlignment(.center)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        } else {
                            Text("Plans are currently unavailable.")
                            Button("Try Again") { Task { await pro.loadPlans() } }
                        }
                        Button {
                            Task { await pro.restore() }
                        } label: {
                            Text("Restore Purchases")
                                .frame(minHeight: 44)
                                .opacity(pro.isTransacting ? 0 : 1)
                                .overlay {
                                    if pro.isTransacting {
                                        ProgressView().accessibilityLabel("Contacting the store…")
                                    }
                                }
                        }
                        .disabled(pro.isLoading || pro.isTransacting)
                        legalLinks
                    }
                    .padding(.vertical, 18)
                    .padding(.horizontal, 20)
                    .frame(maxWidth: 520, minHeight: proxy.size.height)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .navigationTitle("Solem Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                        .disabled(pro.isTransacting)
                }
            }
        }
        .interactiveDismissDisabled(pro.isTransacting)
        .task { await pro.loadPlans() }
        .alert("Solem Pro", isPresented: Binding(
            get: { pro.message != nil },
            set: { if !$0 { pro.message = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(pro.message ?? "")
        }
    }

    private func previews(in catalog: ContentCatalog?) -> [SolemTheme] {
        let themes = ContentCatalog.proThemes(in: catalog)
        let featured = [previewTheme, .meshGradient, .waves, .flutedGlass].compactMap { $0 }
        var result: [SolemTheme] = []
        for theme in featured + themes where themes.contains(theme) && !result.contains(theme) {
            result.append(theme)
            if result.count == 3 { break }
        }
        return result
    }

    private func disclosure(for plan: Package) -> LocalizedStringKey {
        if let trial = trialDisclosure(for: plan) { return trial }
        switch plan.packageType {
        case .lifetime: return "One payment. No subscription."
        case .annual: return "Billed yearly. Cancel anytime."
        default: return "Billed monthly. Cancel anytime."
        }
    }

    private var legalLinks: some View {
        let layout = typeSize >= .xxLarge ? AnyLayout(VStackLayout(spacing: 2))
                                         : AnyLayout(HStackLayout(spacing: 20))
        return layout {
            Link(destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!) {
                Text("Terms of Use").frame(minHeight: 44)
            }
            Link(destination: URL(string: "https://getsolem.com/privacy/")!) {
                Text("Privacy Policy").frame(minHeight: 44)
            }
        }
        .font(.footnote)
        .multilineTextAlignment(.center)
    }

    @ViewBuilder
    private func activePlan(_ entitlement: EntitlementInfo) -> some View {
        Label("Solem Pro is active", systemImage: "checkmark.seal.fill")
            .font(.title2.bold())
        if let expiration = entitlement.expirationDate {
            let date = expiration.formatted(date: .abbreviated, time: .omitted)
            Text(entitlement.willRenew ? "Renews on \(date)" : "Expires on \(date)")
            if let url = pro.customer?.managementURL {
                Link("Manage Subscription", destination: url)
            }
        } else {
            Text("Lifetime access")
        }
    }

    private var plans: some View {
        let layout = typeSize >= .xxLarge ? AnyLayout(VStackLayout(spacing: 12))
                                         : AnyLayout(HStackLayout(spacing: 12))
        return VStack(spacing: 12) {
            layout {
                ForEach(pro.packages.filter { $0.packageType != .lifetime }, id: \.identifier) { plan in
                    planButton(plan)
                }
            }
            if let lifetime = pro.packages.first(where: { $0.packageType == .lifetime }) {
                planButton(lifetime)
            }
        }
        .disabled(pro.isTransacting || pro.isLoading)
    }

    private func planButton(_ plan: Package) -> some View {
        let selected = selectedPackage?.identifier == plan.identifier
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        let lifetime = plan.packageType == .lifetime
        let annual = plan.packageType == .annual
        let name = lifetime ? "Lifetime" : (annual ? "Annual" : "Monthly")
        let pricePeriod = lifetime ? "one time" : billingPeriod(for: plan) ?? (annual ? "per year" : "per month")
        let layout = lifetime && typeSize < .xxLarge ? AnyLayout(HStackLayout(spacing: 8))
                                                    : AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
        return Button {
            selection = plan.identifier
        } label: {
            layout {
                HStack {
                    Text(name).font(.subheadline.weight(.medium))
                    Spacer(minLength: 4)
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selected ? Color.primary : Color.secondary.opacity(0.55))
                        .accessibilityHidden(true)
                }
                Text(plan.storeProduct.localizedPriceString)
                    .font(.title2.bold())
                    .minimumScaleFactor(0.7)
                    .layoutPriority(1)
                Text(pricePeriod).font(.subheadline).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.leading)
            .padding(14)
            .background(Color.primary.opacity(selected ? 0.05 : 0), in: shape)
            .overlay {
                shape.strokeBorder(selected ? Color.primary : Color.secondary.opacity(0.3),
                                   lineWidth: selected ? 2 : 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func trialDisclosure(for package: Package) -> LocalizedStringKey? {
        guard let trial = pro.freeTrial(for: package),
              let duration = formattedDuration(trial.subscriptionPeriod, count: trial.numberOfPeriods),
              let period = billingPeriod(for: package) else { return nil }
        return "\(duration) free, then \(package.storeProduct.localizedPriceString) \(period)."
    }

    private func billingPeriod(for package: Package) -> String? {
        guard let period = package.storeProduct.subscriptionPeriod else { return nil }
        if period.value == 1 {
            switch period.unit {
            case .day: return String(localized: "per day")
            case .week: return String(localized: "per week")
            case .month: return String(localized: "per month")
            case .year: return String(localized: "per year")
            @unknown default: return nil
            }
        }
        guard let duration = formattedDuration(period) else { return nil }
        return String(localized: "per \(duration)")
    }

    private func formattedDuration(_ period: SubscriptionPeriod, count: Int = 1) -> String? {
        let value = period.value * count
        guard value > 0 else { return nil }
        let components: DateComponents
        let units: NSCalendar.Unit
        switch period.unit {
        case .day: (components, units) = (DateComponents(day: value), .day)
        case .week: (components, units) = (DateComponents(weekOfMonth: value), .weekOfMonth)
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

    private func purchaseButton(_ package: Package, includesTrial: Bool) -> some View {
        let title: LocalizedStringKey = includesTrial ? "Start Free Trial" : (package.packageType == .lifetime ? "Buy Lifetime" : "Subscribe")
        return Button {
            Task { await pro.purchase(package) }
        } label: {
            Text(title)
                .font(.headline)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 56)
                .foregroundStyle(Color(uiColor: .systemBackground))
                .background(Color.primary, in: Capsule())
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(pro.isTransacting || pro.isLoading)
    }
}

private struct ThemeLibraryPreview: View {
    let themes: [SolemTheme]
    let height: CGFloat
    let isCovered: Bool
    @State private var page = 0

    var body: some View {
        VStack(spacing: 6) {
            TabView(selection: $page) {
                ForEach(themes.indices, id: \.self) { index in
                    let theme = themes[index]
                    ThemePreview(theme: theme, isCovered: isCovered || index != page)
                        .overlay {
                            GlassCountdown(seconds: PomodoroSettings.defaults.focusMinutes * 60,
                                           isUnlimited: false, width: min(height * 0.78, 224), theme: theme)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(theme.displayName)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: themes.count > 1 ? .always : .never))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            .frame(height: height)
            .padding(.bottom, 16)
            Text("Unlock the full theme library")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
        }
        .multilineTextAlignment(.center)
    }
}

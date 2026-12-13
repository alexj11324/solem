import RevenueCat
import SwiftUI

struct PricingView: View {
    @EnvironmentObject private var pro: ProStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var selection: String?
    let catalogRevision: String?

    private var selectedPackage: Package? {
        pro.packages.first { $0.identifier == selection } ?? pro.packages.first
    }

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: 16) {
                        FeaturePreview(height: min(300, proxy.size.height * 0.35),
                                       isCovered: pro.isTransacting,
                                       catalogRevision: catalogRevision)
                        if let entitlement = pro.entitlement {
                            activePlan(entitlement)
                        } else if pro.isLoading {
                            ProgressView("Loading plans…")
                        } else if pro.customer == nil {
                            Text("Couldn’t check your Pro status.")
                            Button("Try Again") { Task { await pro.loadPlans() } }
                        } else if let package = selectedPackage {
                            plans
                            purchaseButton(package)
                            Text(package.packageType == .lifetime
                                 ? "One payment for lifetime access."
                                 : "Subscriptions renew automatically unless canceled at least 24 hours before renewal.")
                                .multilineTextAlignment(.center)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        } else {
                            Text("Plans are currently unavailable.")
                            Button("Try Again") { Task { await pro.loadPlans() } }
                        }
                        if pro.isTransacting {
                            ProgressView("Contacting the store…")
                        }
                        Button("Restore Purchases") { Task { await pro.restore() } }
                            .disabled(pro.isLoading || pro.isTransacting)
                        Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                            .font(.footnote)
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
        .disabled(pro.isTransacting)
    }

    private func planButton(_ plan: Package) -> some View {
        let selected = selectedPackage?.identifier == plan.identifier
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        let lifetime = plan.packageType == .lifetime
        let annual = plan.packageType == .annual
        let name = lifetime ? "Lifetime" : (annual ? "Annual" : "Monthly")
        let period = lifetime ? "one time" : (annual ? "per year" : "per month")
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
                Text(period).font(.subheadline).foregroundStyle(.secondary)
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

    private func purchaseButton(_ package: Package) -> some View {
        Button {
            Task { await pro.purchase(package) }
        } label: {
            Text(package.packageType == .lifetime ? "Buy Lifetime" : "Subscribe")
                .font(.headline)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 56)
                .foregroundStyle(Color(uiColor: .systemBackground))
                .background(Color.primary, in: Capsule())
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(pro.isTransacting)
    }
}

private struct FeaturePreview: View {
    enum Feature: CaseIterable {
        case themes, unlimited, widgets

        var theme: SolemTheme {
            switch self {
            case .themes: PomodoroSettings.defaults.theme
            case .unlimited: .warp
            case .widgets: .imageDithering
            }
        }

        var title: String {
            switch self {
            case .themes: "\(SolemTheme.allCases.count) focus themes"
            case .unlimited: "Open-ended focus"
            case .widgets: "Widgets and Live Activities"
            }
        }

        var detail: String {
            switch self {
            case .themes: "Choose a different backdrop for your timer."
            case .unlimited: "Count up from zero and finish when you’re ready."
            case .widgets: "Check the time left from your Lock Screen or Dynamic Island."
            }
        }
    }

    let height: CGFloat
    let isCovered: Bool
    let catalogRevision: String?
    @State private var feature = Feature.themes

    var body: some View {
        VStack(spacing: 6) {
            TabView(selection: $feature) {
                ForEach(Feature.allCases, id: \.self) { page in
                    ThemePreview(theme: page.theme, isCovered: isCovered || page != feature)
                        .overlay {
                            preview(for: page)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(page.title)
                        .tag(page)
                }
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            .frame(height: height)
            .padding(.bottom, 16)
            Text(feature.title)
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            Text(feature.detail)
                .font(.body)
                .foregroundStyle(.secondary)
                .frame(minHeight: 44, alignment: .top)
        }
        .multilineTextAlignment(.center)
    }

    @ViewBuilder
    private func preview(for page: Feature) -> some View {
        switch page {
        case .themes, .unlimited:
            GlassCountdown(seconds: PomodoroSettings.defaults.focusMinutes * 60,
                           isUnlimited: page == .unlimited,
                           width: min(height * 0.78, 224), theme: page.theme)
        case .widgets:
            VStack(alignment: .leading, spacing: 2) {
                Label(TimerDisplay.initial.title, systemImage: TimerDisplay.initial.symbol)
                    .font(.subheadline.weight(.semibold))
                Text("25:00")
                    .font(.largeTitle.weight(.semibold))
                    .monospacedDigit()
            }
            .dynamicTypeSize(...DynamicTypeSize.large)
            .padding(.horizontal, 30)
            .padding(.vertical, 18)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24))
        }
    }
}

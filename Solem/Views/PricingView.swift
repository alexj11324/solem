import SwiftUI

// Illustrative USD prices for the plan preview.
private enum PricingPlan: CaseIterable, Identifiable {
    case annual, monthly

    var id: Self { self }
    var name: String { self == .annual ? "Annual" : "Monthly" }
    var period: String { self == .annual ? "year" : "month" }
    var price: Decimal { self == .annual ? 19.99 : 2.99 }
    var yearlyCost: Decimal { self == .annual ? price : price * 12 }
    var formattedPrice: String { price.formatted(.currency(code: "USD")) }

    static var annualSavings: String {
        let fraction = 1 - annual.price / monthly.yearlyCost
        return fraction.formatted(.percent.precision(.fractionLength(0)))
    }
}

struct PricingView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var selection = PricingPlan.annual
    @State private var reviewingPlan = false

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        FeaturePreview(height: min(330, proxy.size.height * 0.42),
                                       isCovered: reviewingPlan)
                        Spacer(minLength: 28)
                        plans
                        Button {
                            reviewingPlan = true
                        } label: {
                            Text("Review plan")
                                .font(.headline)
                                .padding(.vertical, 10)
                                .frame(maxWidth: .infinity, minHeight: 56)
                                .foregroundStyle(Color(uiColor: .systemBackground))
                                .background(Color.primary, in: Capsule())
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 24)
                        Text("Pricing preview · No payment required")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.top, 12)
                    }
                    .padding(.vertical, 18)
                    .padding(.horizontal, 20)
                    .frame(maxWidth: 520, minHeight: proxy.size.height)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)
                .clipped()
            }
            .navigationTitle("Solem Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .alert("Solem Pro · \(selection.name)", isPresented: $reviewingPlan) {
            Button("Done") { dismiss() }
            Button("Change plan", role: .cancel) {}
        } message: {
            let total = selection.yearlyCost.formatted(.currency(code: "USD"))
            Text("\(selection.formattedPrice) per \(selection.period), totaling \(total) over 12 months.\n\nThis is a preview. You won’t be charged.")
        }
    }

    private var plans: some View {
        let layout = typeSize >= .xxLarge ? AnyLayout(VStackLayout(spacing: 12))
                                         : AnyLayout(HStackLayout(spacing: 12))
        return VStack(spacing: 14) {
            layout {
                ForEach(PricingPlan.allCases) { plan in
                    planButton(plan)
                }
            }
            let monthly = (PricingPlan.annual.price / 12).formatted(.currency(code: "USD"))
            Text("Annual works out to \(monthly)/month. Save \(PricingPlan.annualSavings).")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private func planButton(_ plan: PricingPlan) -> some View {
        let selected = selection == plan
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)

        return Button {
            selection = plan
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(plan.name).font(.subheadline.weight(.medium))
                    Spacer(minLength: 4)
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selected ? Color.primary : Color.secondary.opacity(0.55))
                        .accessibilityHidden(true)
                }
                .padding(.bottom, 10)
                Text(plan.formattedPrice)
                    .font(.title2.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text("per \(plan.period)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.leading)
            .padding(16)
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

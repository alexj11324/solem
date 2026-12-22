import RevenueCat
import StoreKit
import SwiftUI

struct PromoOfferView: View {
    private enum SectionID { case message }

    @EnvironmentObject private var store: TimerStore
    @EnvironmentObject private var pro: ProStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selection: String?
    @State private var restoring = false
    @State private var showingRedeemCode = false
    @State private var presentationID = UUID()
    @AppStorage("solem.proWelcome.completed.v1") private var hasSeenProWelcome = false

    let offer: ProStore.PromoOffering

    private var selectedPackage: Package? {
        offer.packages.first { $0.identifier == selection } ?? offer.packages.first
    }

    private var showsProWelcome: Bool {
        pro.isPro && !hasSeenProWelcome && !pro.isTransacting
    }

    private var cardBackground: Color {
        Color(uiColor: colorScheme == .dark ? .secondarySystemBackground : .secondarySystemGroupedBackground)
    }

    private var cardStroke: Color {
        Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.05)
    }

    var body: some View {
        Group {
            if showsProWelcome {
                ProWelcomeView {
                    hasSeenProWelcome = true
                    dismiss()
                }
            } else {
                offerContent
            }
        }
        .interactiveDismissDisabled(pro.isTransacting || showsProWelcome)
        .offerCodeRedemption(isPresented: $showingRedeemCode) { result in
            if case .success = result {
                Task { await pro.syncRedeemedOffer() }
            }
        }
        .onChange(of: pro.isPro && !pro.isTransacting && !restoring && hasSeenProWelcome, initial: true) { _, finished in
            if finished { dismiss() }
        }
        .onAppear { pro.setPricingVisible(true, id: presentationID) }
        .onDisappear {
            pro.setPricingVisible(false, id: presentationID)
            pro.message = nil
        }
    }

    private var offerContent: some View {
        let catalog = ContentCatalog.current
        let checkout = !pro.isPro ? selectedPackage : nil
        return NavigationStack {
            GeometryReader { proxy in
                let pinLinks = checkout != nil && typeSize <= .large && proxy.size.height >= 620 && proxy.size.width >= 360
                ScrollViewReader { scroller in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 22) {
                            if pro.isPro {
                                ProBenefitsView(justRestored: restoring)
                                    .padding(.top, 4)
                            } else if let checkout {
                                heroHeader(for: checkout)
                                highlightsCard(catalog: catalog)
                                planSection
                                if typeSize.isAccessibilitySize {
                                    purchaseNote(checkout)
                                }
                            }
                            if let message = pro.message, !pro.isPro {
                                Text(message)
                                    .font(.subheadline.weight(.medium))
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .id(SectionID.message)
                            }
                            if !pro.isPro && !pinLinks {
                                legalLinks.frame(maxWidth: .infinity).padding(.bottom, 12)
                            }
                        }
                        .padding(.top, pro.isPro ? 8 : 12)
                        .padding(.horizontal, pro.isPro ? 0 : 20)
                        .padding(.bottom, 16)
                        .frame(maxWidth: 540)
                        .frame(maxWidth: .infinity)
                    }
                    .background(pro.isPro ? Color(uiColor: .systemGroupedBackground) : Color(uiColor: .systemBackground))
                    .scrollBounceBehavior(.basedOnSize)
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        if let checkout {
                            VStack(spacing: 0) {
                                Divider()
                                VStack(spacing: 4) {
                                    purchaseArea(checkout)
                                    if pinLinks { legalLinks }
                                }
                                .padding(.horizontal, 20)
                                .padding(.top, 6)
                                .padding(.bottom, pinLinks ? 2 : 10)
                                .frame(maxWidth: 540)
                            }
                            .background(Color(uiColor: .systemBackground))
                        }
                    }
                    .onChange(of: pro.message) {
                        if pro.message != nil && !pro.isPro {
                            scroller.scrollTo(SectionID.message, anchor: .bottom)
                        }
                    }
                }
            }
            .navigationTitle("Special Offer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color(uiColor: .systemBackground), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        store.tapFeedback()
                        dismiss()
                    }
                    .disabled(pro.isTransacting)
                }
            }
        }
    }

    private func heroHeader(for package: Package) -> some View {
        let savings = offer.comparison(for: package)?.savingsPercent ?? offer.bestSavingsPercent
        return VStack(spacing: 12) {
            ThemeOrb(theme: store.effectiveTheme, size: 58)
                .shadow(
                    color: store.effectiveTheme.accent.opacity(colorScheme == .dark ? 0.35 : 0.22),
                    radius: 16,
                    y: 6
                )
                .accessibilityHidden(true)

            Group {
                if let badgeText = offer.config.badgeText {
                    Text(badgeText)
                } else if let savings {
                    Text("Save \(savings)%")
                } else {
                    Text("Special Offer")
                }
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.black)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(solemProGold, in: Capsule())

            Group {
                if let headline = offer.config.headline {
                    Text(headline)
                } else {
                    Text("Unlock Solem Pro for less")
                }
            }
            .font(.title2.weight(.bold))
            .multilineTextAlignment(.center)
            .accessibilityAddTraits(.isHeader)

            Group {
                if let subheadline = offer.config.subheadline {
                    Text(subheadline)
                } else {
                    Text("Enjoy all ambient themes, Focus Stats, custom tags, iCloud Sync, and Apple Health.")
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: 340)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private func highlightsCard(catalog: ContentCatalog?) -> some View {
        let total = SolemTheme.allCases.count
        let free = total - ContentCatalog.proThemes(in: catalog).count
        var items: [(symbol: String, title: String)] = []
        if free < total {
            items.append(("paintpalette.fill", String(localized: "All \(total) themes")))
        }
        if ContentCatalog.requiresPro(.focusStats, in: catalog) {
            items.append(("chart.bar.fill", String(localized: "Focus Stats")))
        }
        if ContentCatalog.requiresPro(.projectInsights, in: catalog) {
            items.append(("tag.fill", String(localized: "Custom Tags")))
        }
        if ContentCatalog.requiresPro(.cloudSync, in: catalog) {
            items.append(("icloud.fill", String(localized: "iCloud Sync")))
        }
        if ContentCatalog.requiresPro(.appleHealth, in: catalog) {
            items.append(("heart.fill", String(localized: "Apple Health")))
        }
        if ContentCatalog.requiresPro(.intervals, in: catalog) {
            items.append(("repeat", String(localized: "Auto-Repeat")))
        }
        if FocusAlarmManager.shared.isSupported && ContentCatalog.requiresPro(.systemAlarm, in: catalog) {
            items.append(("alarm.fill", String(localized: "System Alarm")))
        }

        return Group {
            if !items.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                        HStack(spacing: 12) {
                            Image(systemName: item.symbol)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .frame(width: 28, height: 28)
                                .background(
                                    Color(uiColor: .tertiarySystemFill),
                                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                                )
                                .accessibilityHidden(true)

                            Text(item.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)

                            Spacer(minLength: 8)

                            Image(systemName: "checkmark")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)

                        if index < items.count - 1 {
                            Divider()
                                .padding(.leading, 56)
                        }
                    }
                }
                .background(cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(cardStroke, lineWidth: 1)
                }
            }
        }
    }

    private var planSection: some View {
        VStack(spacing: 12) {
            ForEach(offer.packages, id: \.identifier) { plan in
                planButton(plan)
            }
        }
        .disabled(pro.isTransacting || pro.isLoading)
    }

    private func planButton(_ plan: Package) -> some View {
        let selected = selectedPackage?.identifier == plan.identifier
        let isLifetime = plan.packageType == .lifetime
        let intro = pro.eligibleIntroOffer(for: plan)
        let comparison = offer.comparison(for: plan)
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        let showsSelection = offer.packages.count > 1

        let displayedPrice: String = {
            if let intro, intro.paymentMode == .payUpFront || intro.paymentMode == .payAsYouGo {
                return intro.localizedPriceString
            }
            return plan.storeProduct.localizedPriceString
        }()

        let badgeLabel: Text? = {
            if let savings = comparison?.savingsPercent {
                return Text("Save \(savings)%")
            }
            if let intro, intro.paymentMode == .freeTrial,
               let duration = ProStore.formattedDuration(intro.subscriptionPeriod, count: intro.numberOfPeriods, locale: locale) {
                return Text("\(duration) free")
            }
            return nil
        }()

        return Button {
            guard showsSelection else { return }
            if !selected { store.selectionFeedback() }
            pro.message = nil
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                selection = plan.identifier
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    planName(plan)
                        .font(.body.weight(.semibold))
                    Spacer(minLength: 0)
                    if let badgeLabel, typeSize < .xxLarge {
                        badgeLabel
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(solemProGold, in: Capsule())
                    }
                    if showsSelection {
                        Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(selected ? Color.black : Color.secondary, solemProGold)
                            .accessibilityHidden(true)
                    }
                }

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if let comparison {
                        Text(verbatim: comparison.regularPriceString)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .strikethrough(true, color: .secondary)
                    }
                    if isLifetime {
                        Text("\(displayedPrice) once")
                            .font(.title2.weight(.semibold))
                    } else {
                        Text(verbatim: displayedPrice)
                            .font(.title2.weight(.semibold))
                        if let subtitle = periodSuffix(for: plan, intro: intro) {
                            Text(subtitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)

                if let badgeLabel, typeSize >= .xxLarge {
                    badgeLabel
                        .font(.subheadline.weight(.medium))
                }
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(solemProGold.opacity(selected ? 0.12 : 0), in: shape)
            .overlay {
                shape.strokeBorder(selected ? solemProGold : Color(uiColor: .separator), lineWidth: selected ? 1.5 : 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(planName(plan))
        .accessibilityValue(accessibilityPriceDescription(for: plan, comparison: comparison, intro: intro))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func periodSuffix(for package: Package, intro: StoreProductDiscount?) -> String? {
        if let intro, intro.paymentMode == .payUpFront,
           let duration = ProStore.formattedDuration(intro.subscriptionPeriod, count: intro.numberOfPeriods, locale: locale) {
            return String(localized: "for \(duration)")
        }
        if let intro, intro.paymentMode == .payAsYouGo,
           let period = ProStore.billingPeriod(for: intro.subscriptionPeriod, locale: locale) {
            return period
        }
        return ProStore.billingPeriod(for: package.storeProduct.subscriptionPeriod, locale: locale)
    }

    private func accessibilityPriceDescription(
        for package: Package,
        comparison: ProStore.PriceComparison?,
        intro: StoreProductDiscount?
    ) -> Text {
        let base: Text = {
            if let intro, intro.paymentMode == .freeTrial,
               let duration = ProStore.formattedDuration(intro.subscriptionPeriod, count: intro.numberOfPeriods, locale: locale) {
                return Text("\(duration) free, then \(priceLabel(for: package))")
            }
            if let intro, intro.paymentMode == .payUpFront,
               let duration = ProStore.formattedDuration(intro.subscriptionPeriod, count: intro.numberOfPeriods, locale: locale) {
                return Text("\(intro.localizedPriceString) for \(duration), then \(priceLabel(for: package))")
            }
            if let intro, intro.paymentMode == .payAsYouGo,
               let totalDuration = ProStore.formattedDuration(intro.subscriptionPeriod, count: intro.numberOfPeriods, locale: locale),
               let stepPeriod = ProStore.billingPeriod(for: intro.subscriptionPeriod, locale: locale) {
                return Text("\(intro.localizedPriceString) \(stepPeriod) for \(totalDuration), then \(priceLabel(for: package))")
            }
            return priceLabel(for: package)
        }()
        if let comparison {
            return Text("Save \(comparison.savingsPercent)%. \(base)")
        }
        return base
    }

    private func planName(_ package: Package) -> Text {
        switch package.packageType {
        case .lifetime: Text("Lifetime")
        case .annual: Text("Yearly")
        case .monthly: Text("Monthly")
        default: Text(package.storeProduct.localizedTitle)
        }
    }

    private func priceLabel(for package: Package) -> Text {
        let price = package.storeProduct.localizedPriceString
        if package.packageType == .lifetime { return Text("Pay \(price) once") }
        let period = ProStore.billingPeriod(for: package.storeProduct.subscriptionPeriod, locale: locale)
            ?? (package.packageType == .annual ? String(localized: "per year") : String(localized: "per month"))
        return Text("\(price) \(period)")
    }

    private func purchaseArea(_ package: Package) -> some View {
        let intro = pro.eligibleIntroOffer(for: package)
        return VStack(spacing: 0) {
            disclosureText(for: package, intro: intro)
                .font(typeSize.isAccessibilitySize ? .footnote : .subheadline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 44)
                .padding(.vertical, 4)

            purchaseButton(package, intro: intro)

            if !typeSize.isAccessibilitySize {
                purchaseNote(package).padding(.top, 6)
            }
        }
    }

    @ViewBuilder
    private func disclosureText(for package: Package, intro: StoreProductDiscount?) -> some View {
        if let intro, intro.paymentMode == .freeTrial,
           let duration = ProStore.formattedDuration(intro.subscriptionPeriod, count: intro.numberOfPeriods, locale: locale) {
            Text("\(duration) free, then \(priceLabel(for: package).bold()). Renews automatically.")
        } else if let intro, intro.paymentMode == .payUpFront,
                  let duration = ProStore.formattedDuration(intro.subscriptionPeriod, count: intro.numberOfPeriods, locale: locale) {
            Text("\(Text(intro.localizedPriceString).bold()) for \(duration), then \(priceLabel(for: package).bold()). Renews automatically.")
        } else if let intro, intro.paymentMode == .payAsYouGo,
                  let totalDuration = ProStore.formattedDuration(intro.subscriptionPeriod, count: intro.numberOfPeriods, locale: locale),
                  let stepPeriod = ProStore.billingPeriod(for: intro.subscriptionPeriod, locale: locale) {
            Text("\(Text(intro.localizedPriceString).bold()) \(stepPeriod) for \(totalDuration), then \(priceLabel(for: package).bold()). Renews automatically.")
        } else if package.packageType == .lifetime {
            Text("One-time payment of \(Text(package.storeProduct.localizedPriceString).bold()).")
        } else {
            Text("\(priceLabel(for: package).bold()). Renews automatically.")
        }
    }

    private func purchaseButton(_ package: Package, intro: StoreProductDiscount?) -> some View {
        let title: LocalizedStringKey = {
            if let intro {
                switch intro.paymentMode {
                case .freeTrial: return "Start Free Trial"
                case .payUpFront, .payAsYouGo: return "Claim Special Offer"
                @unknown default: break
                }
            }
            if offer.comparison(for: package) != nil {
                return "Claim Special Offer"
            }
            switch package.packageType {
            case .annual: return "Subscribe Yearly"
            case .lifetime: return "Buy Lifetime Access"
            default: return "Subscribe Monthly"
            }
        }()

        return Button {
            store.tapFeedback()
            pro.message = nil
            Task { await pro.purchase(package) }
        } label: {
            Text(title)
                .font(.headline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 56)
                .opacity(pro.transaction == .purchase ? 0 : 1)
                .overlay {
                    if pro.transaction == .purchase {
                        ProgressView()
                            .tint(Color(uiColor: .systemBackground))
                            .accessibilityLabel("Contacting the App Store…")
                    }
                }
                .foregroundStyle(Color(uiColor: .systemBackground))
                .background(Color.primary, in: Capsule())
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(pro.isTransacting || pro.isLoading)
    }

    private func purchaseNote(_ package: Package) -> some View {
        Text(package.packageType == .lifetime ? "One-time purchase · No subscription" : "Cancel anytime")
            .font(.footnote)
            .foregroundStyle(.primary.opacity(0.66))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }

    private var legalLinks: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) { accountActions }.fixedSize(horizontal: true, vertical: false)
            VStack(spacing: 2) {
                HStack(spacing: 18) { restoreAction; redeemAction }
                HStack(spacing: 18) { termsAction; privacyAction }
            }
        }
        .font(.footnote)
        .multilineTextAlignment(.center)
    }

    @ViewBuilder
    private var accountActions: some View {
        restoreAction
        redeemAction
        termsAction
        privacyAction
    }

    private var restoreAction: some View {
        Button {
            store.tapFeedback()
            pro.message = nil
            restoring = true
            Task {
                await pro.restore()
                if !pro.isPro { restoring = false }
            }
        } label: {
            Text("Restore")
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .opacity(pro.transaction == .restore ? 0 : 1)
                .overlay {
                    if pro.transaction == .restore {
                        ProgressView().accessibilityLabel("Restoring purchases…")
                    }
                }
        }
        .accessibilityLabel("Restore Purchases")
        .disabled(pro.isLoading || pro.isTransacting)
    }

    private var redeemAction: some View {
        Button {
            store.tapFeedback()
            pro.message = nil
            showingRedeemCode = true
        } label: {
            Text("Redeem Code")
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .disabled(pro.isLoading || pro.isTransacting)
    }

    private var termsAction: some View {
        Link(destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!) {
            Text("Terms")
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Terms of Use")
    }

    private var privacyAction: some View {
        Link(destination: URL(string: "https://getsolem.com/privacy/")!) {
            Text("Privacy")
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Privacy Policy")
    }
}

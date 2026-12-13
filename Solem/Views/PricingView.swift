import RevenueCat
import SwiftUI

private let proGold = Color(red: 1, green: 0.78, blue: 0.35)

struct PricingView: View {
    private enum SectionID { case plans, message }

    @EnvironmentObject private var store: TimerStore
    @EnvironmentObject private var pro: ProStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var selection: String?
    @State private var attemptedLoad = false
    @State private var restoring = false
    @ScaledMetric(relativeTo: .caption) private var badgeOffset: CGFloat = 10
    let catalogRevision: String?
    var previewTheme: SolemTheme?

    private var selectedPackage: Package? {
        pro.packages.first { $0.identifier == selection } ?? pro.packages.first
    }

    var body: some View {
        let catalog = ContentCatalog.current
        let available = ContentCatalog.hasProContent(in: catalog)
        let loading = available && !pro.isPro && pro.packages.isEmpty && (!attemptedLoad || pro.isLoading)
        let checkout = available && !pro.isPro && pro.customer != nil ? selectedPackage : nil
        NavigationStack {
            GeometryReader { proxy in
                let pinLinks = checkout != nil && typeSize <= .large && proxy.size.height >= 620 && proxy.size.width >= 360
                ScrollViewReader { scroller in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            if pro.isPro {
                                Label(restoring ? "Solem Pro has been restored." : "Solem Pro is active",
                                      systemImage: "checkmark.seal.fill")
                                    .font(.title2.weight(.medium))
                                    .padding(.vertical, 24)
                                ProBenefitsView()
                            } else if !available {
                                Text("Pro plans are currently unavailable.")
                            } else if loading {
                                ProgressView("Loading plans…")
                                    .frame(maxWidth: .infinity, minHeight: max(228, proxy.size.height - 112))
                            } else if pro.customer == nil {
                                unavailable("Couldn’t check whether you have Solem Pro.")
                            } else if let checkout {
                                let pages = previewPages(in: catalog)
                                if !pages.isEmpty {
                                    ProFeaturePreview(pages: pages, isCovered: pro.isTransacting,
                                                      height: min(220, max(170, proxy.size.height * 0.27)))
                                        .id(catalog?.revision ?? catalogRevision)
                                        .padding(.bottom, 28)
                                }
                                FeatureComparison(catalog: catalog)
                                if let trial = pro.freeTrial(for: checkout), let duration = trialDuration(for: checkout) {
                                    TrialTimeline(reminder: pro.trialReminder, duration: duration,
                                                  offersReminder: trial.subscriptionPeriod.unit != .day ||
                                                      trial.subscriptionPeriod.value * trial.numberOfPeriods > 2,
                                                  price: priceLabel(for: checkout))
                                        .padding(.top, 22)
                                }
                                plans
                                    .padding(.top, 32)
                                    .padding(.bottom, 20)
                                    .id(SectionID.plans)
                                if typeSize.isAccessibilitySize {
                                    purchaseNote(checkout)
                                }
                            } else {
                                unavailable("Plans are currently unavailable.")
                            }
                            if let message = pro.message, !pro.isPro {
                                Text(message)
                                    .font(.subheadline.weight(.medium))
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .id(SectionID.message)
                            }
                            if !pro.isPro && !pinLinks {
                                legalLinks.frame(maxWidth: .infinity).padding(.bottom, 12)
                            }
                        }
                        .padding(.top, checkout == nil ? 16 : 8)
                        .padding(.horizontal, 20)
                        .frame(maxWidth: 540)
                        .frame(maxWidth: .infinity)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollIndicatorsFlash(trigger: loading)
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        if let checkout {
                            VStack(spacing: 0) {
                                Divider()
                                VStack(spacing: 8) {
                                    purchaseArea(checkout)
                                    if pinLinks { legalLinks }
                                }
                                .padding(.horizontal, 20)
                                .padding(.top, 6)
                                .padding(.bottom, pinLinks ? 2 : 12)
                                .frame(maxWidth: 540)
                            }
                            .background(Color(uiColor: .systemBackground))
                        }
                    }
                    .onChange(of: selection) { _, selected in
                        // Adding the trial timeline above the cards must not push the selected plan offscreen.
                        if typeSize >= .xxLarge, let selected {
                            scroller.scrollTo(selected)
                        } else {
                            scroller.scrollTo(SectionID.plans, anchor: .bottom)
                        }
                    }
                    .onChange(of: pro.message) {
                        if pro.message != nil && !pro.isPro { scroller.scrollTo(SectionID.message, anchor: .bottom) }
                    }
                }
            }
            .navigationTitle("Solem Pro")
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
        .interactiveDismissDisabled(pro.isTransacting)
        .onChange(of: pro.isPro && !pro.isTransacting && !restoring, initial: true) { _, finished in
            if finished { dismiss() }
        }
        .onDisappear { pro.message = nil }
        .task {
            await pro.loadPlans()
            attemptedLoad = true
        }
    }

    private func unavailable(_ reason: LocalizedStringKey) -> some View {
        VStack(spacing: 12) {
            Text(reason).multilineTextAlignment(.center)
            Button("Try Again") {
                store.tapFeedback()
                Task { await pro.loadPlans() }
            }
            .frame(minHeight: 44)
        }
        .frame(maxWidth: .infinity)
    }

    private var plans: some View {
        let subscriptions = pro.packages.filter { $0.packageType != .lifetime }
        let cards = ForEach(subscriptions, id: \.identifier) { plan in
            planButton(plan)
        }
        return VStack(spacing: 16) {
            if !subscriptions.isEmpty {
                if typeSize >= .xxLarge {
                    VStack(spacing: 12) { cards }
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .top, spacing: 16) { cards }
                        VStack(spacing: 18) { cards }
                    }
                }
            }
            if let plan = pro.packages.first(where: { $0.packageType == .lifetime }) {
                planButton(plan)
            }
        }
        .disabled(pro.isTransacting || pro.isLoading)
    }

    private func trialDuration(for package: Package) -> String? {
        guard let trial = pro.freeTrial(for: package) else { return nil }
        return formattedDuration(trial.subscriptionPeriod, count: trial.numberOfPeriods)
    }

    private func purchaseArea(_ package: Package) -> some View {
        let duration = trialDuration(for: package)
        return VStack(spacing: 0) {
            Group {
                if let duration {
                    Text("\(duration) free, then \(priceLabel(for: package).bold()).")
                } else if package.packageType == .lifetime {
                    Text("One payment of \(Text(package.storeProduct.localizedPriceString).bold()).")
                } else {
                    Text("\(priceLabel(for: package).bold()). Renews automatically.")
                }
            }
            .font(typeSize.isAccessibilitySize ? .footnote : .subheadline)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 6)
            .frame(minHeight: 44)
            purchaseButton(package, includesTrial: duration != nil)
            if !typeSize.isAccessibilitySize {
                purchaseNote(package).padding(.top, 10)
            }
        }
    }

    private func purchaseNote(_ package: Package) -> some View {
        Text(package.packageType == .lifetime ? "No subscription." : "Cancel anytime.")
            .font(.footnote)
            .foregroundStyle(.primary.opacity(0.66))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }

    private func planName(_ package: Package) -> Text {
        switch package.packageType {
        case .lifetime: Text("Lifetime")
        case .annual: Text("Yearly")
        default: Text("Monthly")
        }
    }

    private func priceLabel(for package: Package) -> Text {
        let price = package.storeProduct.localizedPriceString
        if package.packageType == .lifetime { return Text("Pay \(price) once") }
        let period = billingPeriod(for: package) ?? (package.packageType == .annual
            ? String(localized: "per year") : String(localized: "per month"))
        return Text("\(price) \(period)")
    }

    private func planButton(_ plan: Package) -> some View {
        let selected = selectedPackage?.identifier == plan.identifier
        let isLifetime = plan.packageType == .lifetime
        let trial = trialDuration(for: plan)
        let price = plan.storeProduct.localizedPriceString
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        let check = Image(systemName: selected ? "checkmark.circle.fill" : "circle")
            .font(.title3)
            .symbolRenderingMode(.palette)
            .foregroundStyle(selected ? Color.black : Color.secondary, proGold)
            .accessibilityHidden(true)
        return Button {
            if !selected { store.selectionFeedback() }
            pro.message = nil
            selection = plan.identifier
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    planName(plan).font(.body.weight(.medium))
                    Spacer(minLength: 0)
                    if isLifetime && typeSize < .xxLarge {
                        Text("\(price) once").font(.body.weight(.medium))
                    }
                    check
                }
                if !isLifetime {
                    Text(verbatim: price)
                        .font(.title2.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                } else if typeSize >= .xxLarge {
                    Text("\(price) once").font(.body.weight(.medium))
                }
                if let trial, typeSize >= .xxLarge {
                    Text("\(trial) free").font(.subheadline.weight(.medium))
                }
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 16)
            .padding(.top, isLifetime ? 18 : 24)
            .padding(.bottom, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(proGold.opacity(selected ? 0.10 : 0), in: shape)
            .overlay {
                shape.strokeBorder(selected ? proGold : Color(uiColor: .separator), lineWidth: selected ? 1.5 : 1)
            }
            .overlay(alignment: .top) {
                if let trial, typeSize < .xxLarge {
                    Text("\(trial) free")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(proGold, in: Capsule())
                        .offset(y: -badgeOffset)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(planName(plan))
        .accessibilityValue(trial.map { Text("\($0) free, then \(priceLabel(for: plan))") } ?? priceLabel(for: plan))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .id(plan.identifier)
    }

    private func previewPages(in catalog: ContentCatalog?) -> [ProFeaturePreview.Page] {
        let themes = ContentCatalog.proThemes(in: catalog)
        var pages: [ProFeaturePreview.Page] = []
        let preferred = [previewTheme, .flutedGlass].compactMap { $0 }.first(where: themes.contains)
        if let theme = preferred ?? themes.first { pages.append(.theme(theme)) }
        if ContentCatalog.requiresPro(.projectInsights, in: catalog) {
            pages += [.tags, .hours]
        }
        return pages
    }

    private var legalLinks: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 18) { accountActions }.fixedSize(horizontal: true, vertical: false)
            VStack(spacing: 2) { accountActions }
        }
        .font(.footnote)
        .multilineTextAlignment(.center)
    }

    @ViewBuilder
    private var accountActions: some View {
        Button {
            store.tapFeedback()
            pro.message = nil
            restoring = true
            Task {
                await pro.restore()
                if !pro.isPro { restoring = false }
            }
        } label: {
            Text("Restore Purchases")
                .frame(minHeight: 44)
                .opacity(pro.transaction == .restore ? 0 : 1)
                .overlay {
                    if pro.transaction == .restore { ProgressView().accessibilityLabel("Restoring purchases…") }
                }
        }
        .disabled(pro.isLoading || pro.isTransacting)
        Link(destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!) {
            Text("Terms of Use").frame(minHeight: 44)
        }
        Link(destination: URL(string: "https://getsolem.com/privacy/")!) {
            Text("Privacy Policy").frame(minHeight: 44)
        }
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

    private func purchaseButton(_ package: Package, includesTrial: Bool) -> some View {
        let title: LocalizedStringKey = switch package.packageType {
        case .annual: includesTrial ? "Start Free Trial" : "Subscribe Yearly"
        case .lifetime: "Buy Lifetime Access"
        default: "Subscribe Monthly"
        }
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
                        ProgressView().tint(Color(uiColor: .systemBackground))
                            .accessibilityLabel("Contacting the store…")
                    }
                }
                .foregroundStyle(Color(uiColor: .systemBackground))
                .background(Color.primary, in: Capsule())
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(pro.isTransacting || pro.isLoading)
    }
}

struct ProBenefitsView: View {
    @EnvironmentObject private var pro: ProStore

    var body: some View {
        if let entitlement = pro.entitlement {
            VStack(alignment: .leading, spacing: 20) {
                if let start = entitlement.originalPurchaseDate {
                    let date = start.formatted(date: .abbreviated, time: .omitted)
                    Label("Pro since \(date)", systemImage: "checkmark.seal")
                }
                if let expiration = entitlement.expirationDate {
                    let date = expiration.formatted(date: .abbreviated, time: .omitted)
                    if entitlement.periodType == .trial {
                        Label(entitlement.willRenew ? "Paid plan starts on \(date)" : "Trial expires on \(date)",
                              systemImage: "calendar")
                    } else {
                        Label(entitlement.willRenew ? "Renews on \(date)" : "Expires on \(date)",
                              systemImage: "calendar")
                    }
                    if let end = pro.renewingTrialEnd, end.timeIntervalSinceNow > TrialReminder.leadTime {
                        ReminderStatus(reminder: pro.trialReminder, confirmedEnd: end)
                    }
                    if let url = pro.customer?.managementURL {
                        Link(destination: url) {
                            Label("Manage Subscription", systemImage: "arrow.up.right")
                                .frame(minHeight: 44)
                        }
                    }
                } else {
                    Label("Lifetime access", systemImage: "infinity")
                }
                Divider()
                Text("Your Pro benefits").font(.headline).accessibilityAddTraits(.isHeader)
                FeatureComparison(catalog: ContentCatalog.current, benefitsOnly: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .task { await pro.refresh() }
        }
    }
}

private struct FeatureComparison: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var columnWidth: CGFloat = 56
    let catalog: ContentCatalog?
    var benefitsOnly = false

    private var stacked: Bool { typeSize >= .xxLarge }

    var body: some View {
        let total = SolemTheme.allCases.count
        let free = total - ContentCatalog.proThemes(in: catalog).count
        let customTags = ContentCatalog.requiresPro(.projectInsights, in: catalog)
        VStack(alignment: .leading, spacing: benefitsOnly ? 16 : 0) {
            if !benefitsOnly {
                if !stacked {
                    HStack(spacing: 14) {
                        Text("Features").frame(maxWidth: .infinity, alignment: .leading)
                        Text("Free").frame(width: columnWidth)
                        Text("Pro").frame(width: columnWidth)
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary.opacity(0.7))
                    .accessibilityAddTraits(.isHeader)
                    .padding(.bottom, 16)
                }
                Divider()
            }
            if free < total {
                if benefitsOnly {
                    Label("All \(total) themes", systemImage: "paintpalette")
                } else {
                    row(Text("Themes"), free: Text("\(free)"), pro: Text("\(total)"))
                }
            }
            if customTags {
                featureRow("Custom tags", symbol: "tag")
                featureRow("Peak focus hours", symbol: "clock")
            }
            if ContentCatalog.requiresPro(.advancedStats, in: catalog) {
                featureRow("Monthly & yearly stats", symbol: "calendar")
            }
            featureRow("Focus stats", symbol: "chart.bar", isProOnly: false)
            featureRow("Badges", symbol: "medal", isProOnly: false)
            featureRow("iCloud sync", symbol: "icloud", isProOnly: false)
            featureRow("Apple Health", symbol: "heart", isProOnly: false)
            featureRow("Auto-repeat", symbol: "repeat", isProOnly: false)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func featureRow(_ title: LocalizedStringKey, symbol: String, isProOnly: Bool = true) -> some View {
        if benefitsOnly {
            if isProOnly { Label(title, systemImage: symbol) }
        } else {
            row(Text(title), free: isProOnly ? Text("Not included") : Text("Included"),
                pro: Text("Included"), isProOnly: isProOnly)
        }
    }

    private func row(_ title: Text, free: Text, pro: Text, isProOnly: Bool? = nil) -> some View {
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                             : AnyLayout(HStackLayout(spacing: 14))
        return VStack(spacing: 0) {
            layout {
                title.lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if stacked {
                    if let isProOnly {
                        Text(isProOnly ? "Pro only" : "Included in both").font(.subheadline)
                    } else {
                        Text("Free \(free) · Pro \(pro)").font(.subheadline)
                    }
                } else if let isProOnly {
                    Image(systemName: isProOnly ? "minus" : "checkmark")
                        .foregroundStyle(isProOnly ? Color.secondary : Color.primary)
                        .frame(width: columnWidth)
                    Image(systemName: "checkmark").frame(width: columnWidth)
                } else {
                    free.frame(width: columnWidth)
                    pro.fontWeight(.medium).frame(width: columnWidth)
                }
            }
            .padding(.vertical, 18)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(title). Free, \(free). Pro, \(pro)."))
            Divider()
        }
    }
}

private struct TrialTimeline: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let reminder: TrialReminder
    let duration: String
    let offersReminder: Bool
    let price: Text

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            step("lock.open.fill", first: true) {
                Text("Today").font(.body.weight(.medium))
                Text("Try all Pro features for free.")
                    .foregroundStyle(.primary.opacity(0.66))
            }
            if offersReminder {
                step("bell.fill") {
                    ReminderStatus(reminder: reminder, confirmedEnd: nil)
                }
            }
            step("calendar", last: true) {
                Text("After \(duration)").font(.body.weight(.medium))
                Text("Auto-renews at \(price).")
                    .foregroundStyle(.primary.opacity(0.66))
            }
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func step<Content: View>(_ symbol: String, first: Bool = false, last: Bool = false,
                                     @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 16) {
            Color.clear.frame(width: 34)
                .overlay {
                    VStack(spacing: 0) {
                        Rectangle().fill(first ? .clear : proGold.opacity(0.4))
                            .frame(width: 2, height: typeSize.isAccessibilitySize ? 18 : nil)
                        Image(systemName: symbol).font(.subheadline.weight(.medium))
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            .foregroundStyle(.primary)
                            .frame(width: 34, height: 34)
                            .background(proGold.opacity(0.24), in: Circle())
                        Rectangle().fill(last ? .clear : proGold.opacity(0.4)).frame(width: 2)
                    }
                }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) { content() }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 15)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct ReminderStatus: View {
    @EnvironmentObject private var store: TimerStore
    @ObservedObject var reminder: TrialReminder
    let confirmedEnd: Date?
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            switch reminder.issue {
            case .permission:
                Button {
                    store.tapFeedback()
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("2 days before your trial ends").font(.body.weight(.medium))
                        Text("Turn on notifications in Settings.")
                            .font(.subheadline).foregroundStyle(.primary.opacity(0.66))
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }.buttonStyle(.plain)
            case .needsAuthorization, .scheduling:
                if let confirmedEnd {
                    Button(reminder.issue == .needsAuthorization ? "Allow notifications for a trial reminder" : "Try setting the reminder again") {
                        store.tapFeedback()
                        Task { await reminder.update(trialEnd: confirmedEnd, requestPermission: true) }
                    }
                    .frame(minHeight: 44)
                }
            case nil:
                if let confirmedEnd {
                    let date = confirmedEnd.addingTimeInterval(-TrialReminder.leadTime)
                        .formatted(.dateTime.month(.abbreviated).day())
                    Text("Trial reminder on \(date)").font(.headline)
                } else {
                    Text("2 days before your trial ends").font(.body.weight(.medium))
                    Text(reminder.canNotify ? "Solem will remind you on this device." : "Allow notifications to get a reminder.")
                        .foregroundStyle(.primary.opacity(0.66))
                }
            }
        }
    }
}

private struct ProFeaturePreview: View {
    enum Page: Hashable {
        case theme(SolemTheme), tags, hours

        var title: Text {
            switch self {
            case .theme: Text("All \(SolemTheme.allCases.count) themes")
            case .tags: Text("Custom tags")
            case .hours: Text("Peak focus hours")
            }
        }
    }

    let pages: [Page]
    let isCovered: Bool
    let height: CGFloat
    @State private var page = 0

    var body: some View {
        VStack(spacing: 14) {
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { index in
                    slide(pages[index], visible: index == page).tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))

            HStack(spacing: 12) {
                pages[page].title.font(.headline)
                Spacer(minLength: 0)
                if pages.count > 1 {
                    HStack(spacing: 6) {
                        ForEach(pages.indices, id: \.self) { index in
                            Circle().fill(.primary.opacity(page == index ? 0.9 : 0.2))
                                .frame(width: 7, height: 7)
                        }
                    }
                    .accessibilityHidden(true)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityValue("\(page + 1) of \(pages.count)")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: page = min(page + 1, pages.count - 1)
                case .decrement: page = max(page - 1, 0)
                @unknown default: break
                }
            }
        }
    }

    @ViewBuilder
    private func slide(_ item: Page, visible: Bool) -> some View {
        switch item {
        case .theme(let theme):
            ThemePreview(theme: theme, isCovered: isCovered || !visible)
                .overlay {
                    GlassCountdown(seconds: FocusSettings.defaults.focusMinutes * 60,
                                   width: min(height * 0.98, 216), theme: theme)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(theme.displayName) timer")
        case .tags: tagPreview
        case .hours: hoursPreview
        }
    }

    private var tagPreview: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                tag("Design", color: .purple)
                tag("Writing", color: .pink)
            }
            .padding(.trailing, 26)
            HStack(spacing: 10) {
                tag("Guitar", color: .orange)
                tag("Spanish", color: .teal)
            }
            .padding(.leading, 26)
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LinearGradient(colors: [proGold.opacity(0.36), Color.pink.opacity(0.18)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sample tags: Design, Writing, Guitar, Spanish")
    }

    private func tag(_ name: String, color: Color) -> some View {
        HStack(spacing: 8) {
            FocusTagDot(color: color)
            Text(name).font(.body.weight(.medium))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background(Color(uiColor: .systemBackground).opacity(0.89), in: Capsule())
    }

    private var hoursPreview: some View {
        let hours: [TimeInterval] = [0, 0, 0, 0, 0, 5, 12, 28, 36, 55, 41, 22,
                                     5, 15, 23, 32, 27, 12, 3, 8, 18, 11, 4, 0].map { $0 * 60 }
        let peak = 9
        return VStack(alignment: .leading, spacing: 6) {
            Text(PeakHoursChart.hourRange(peak))
                .font(.title3.weight(.semibold)).monospacedDigit()
            PeakHoursChart(hours: hours, peak: hours[peak], color: .indigo)
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(LinearGradient(colors: [Color.indigo.opacity(0.16), Color.cyan.opacity(0.09)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Example peak focus hour: \(PeakHoursChart.hourRange(peak))")
    }
}

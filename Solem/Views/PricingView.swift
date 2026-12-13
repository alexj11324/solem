import RevenueCat
import SwiftUI

struct PricingView: View {
    @EnvironmentObject private var pro: ProStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var selection: String?
    @State private var previewPage = 0
    @State private var attemptedLoad = false
    let catalogRevision: String?
    var previewTheme: SolemTheme?

    private var selectedPackage: Package? {
        pro.packages.first { $0.identifier == selection } ?? pro.packages.first
    }

    var body: some View {
        let catalog = ContentCatalog.current
        let themes = previews(in: catalog)
        let available = ContentCatalog.hasProContent(in: catalog)
        let loading = available && !pro.isPro && pro.packages.isEmpty && (!attemptedLoad || pro.isLoading)
        let checkout = available && !pro.isPro && pro.customer != nil ? selectedPackage : nil
        NavigationStack {
            GeometryReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if checkout != nil, let annual = pro.packages.first(where: { $0.packageType == .annual }),
                           let trial = pro.freeTrial(for: annual), let duration = trialDuration(for: annual) {
                            // This is an annual offer above the comparison, independent of the plan picker.
                            Text("Yearly plan · \(duration) free")
                                .font(.title.bold())
                                .accessibilityAddTraits(.isHeader)
                                .padding(.bottom, 10)
                            TrialTimeline(reminder: pro.trialReminder, duration: duration,
                                          offersReminder: trial.subscriptionPeriod.unit != .day ||
                                              trial.subscriptionPeriod.value * trial.numberOfPeriods > 2,
                                          price: priceLabel(for: annual))
                                .padding(.bottom, 14)
                        }
                        if !loading, !themes.isEmpty {
                            ThemeLibraryPreview(themes: themes, isCovered: pro.isTransacting, page: $previewPage)
                                .id(catalogRevision)
                                .frame(height: min(264, max(112, proxy.size.height * 0.19)))
                                .padding(.bottom, 22)
                        }
                        if let entitlement = pro.entitlement {
                            VStack(alignment: .leading, spacing: 6) {
                                activePlan(entitlement)
                            }
                            .padding(.bottom, 26)
                        }
                        if available, !loading {
                            FeatureComparison(catalog: catalog)
                                .padding(.bottom, 26)
                        }
                        if !pro.isPro {
                            if !available {
                                Text("Pro plans are currently unavailable.")
                            } else if loading {
                                ProgressView("Loading plans…")
                                    .frame(maxWidth: .infinity, minHeight: max(228, proxy.size.height - 112))
                            } else if pro.customer == nil {
                                unavailable("Couldn’t check whether you have Solem Pro.")
                            } else if let package = checkout {
                                plans
                                purchaseArea(package).padding(.top, 26)
                            } else {
                                unavailable("Plans are currently unavailable.")
                            }
                        }
                        legalLinks
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .padding(.bottom, 4)
                    }
                    .padding(.top, 8)
                    .padding(.horizontal, 24)
                    .frame(maxWidth: 540)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollIndicatorsFlash(trigger: loading)
            }
            .navigationTitle("Solem Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color(uiColor: .systemBackground), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                        .disabled(pro.isTransacting)
                }
            }
        }
        .interactiveDismissDisabled(pro.isTransacting)
        .task {
            await pro.loadPlans()
            attemptedLoad = true
        }
        .alert("Solem Pro", isPresented: Binding(
            get: { pro.message != nil },
            set: { if !$0 { pro.message = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(pro.message ?? "")
        }
    }

    private func unavailable(_ reason: LocalizedStringKey) -> some View {
        VStack(spacing: 12) {
            Text(reason).multilineTextAlignment(.center)
            Button("Try Again") { Task { await pro.loadPlans() } }
                .frame(minHeight: 44)
        }
        .frame(maxWidth: .infinity)
    }

    private var plans: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Choose a plan")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, 6)
            ForEach(pro.packages, id: \.identifier) { plan in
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
        return VStack(spacing: 11) {
            Group {
                if let duration {
                    Text("\(duration) free, then \(priceLabel(for: package).bold()).")
                } else if package.packageType == .lifetime {
                    Text("Pay \(package.storeProduct.localizedPriceString) once. No subscription.")
                } else {
                    Text("\(priceLabel(for: package).bold()). Renews automatically.")
                }
            }
            .font(.subheadline)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            purchaseButton(package, includesTrial: duration != nil)
            Group {
                if package.packageType == .lifetime {
                    Text("On another device, sign in with the same Apple Account and tap Restore Purchases.")
                } else if duration != nil {
                    Text("Renews automatically. To avoid a charge, cancel in the App Store at least 24 hours before your trial ends.")
                } else {
                    Text("Cancel in the App Store at least 24 hours before your plan renews to avoid the next charge.")
                }
            }
            .font(.footnote)
            .foregroundStyle(.primary.opacity(0.66))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 5)
        }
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
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        let layout = typeSize >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                                          : AnyLayout(HStackLayout(spacing: 12))
        return Button {
            selection = plan.identifier
        } label: {
            HStack(spacing: 14) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3).foregroundStyle(Color.primary.opacity(selected ? 1 : 0.6))
                    .accessibilityHidden(true)
                layout {
                    VStack(alignment: .leading, spacing: 4) {
                        planName(plan).font(.headline)
                        if let duration = trialDuration(for: plan) {
                            Text("\(duration) free").font(.subheadline).foregroundStyle(.primary.opacity(0.66))
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    priceLabel(for: plan).font(.body.weight(.medium))
                }
            }
            .multilineTextAlignment(.leading)
            .padding(16)
            .frame(minHeight: 68)
            .background(Color.primary.opacity(selected ? 0.04 : 0), in: shape)
            .overlay {
                shape.strokeBorder(selected ? Color.primary : Color.secondary.opacity(0.3),
                                   lineWidth: selected ? 2 : 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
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
            Task { await pro.restore() }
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

    @ViewBuilder
    private func activePlan(_ entitlement: EntitlementInfo) -> some View {
        Label("Solem Pro is active", systemImage: "checkmark.seal.fill")
            .font(.title2.bold())
        if let expiration = entitlement.expirationDate {
            let date = expiration.formatted(date: .abbreviated, time: .omitted)
            Text(entitlement.willRenew ? "Renews on \(date)" : "Expires on \(date)")
            if let end = pro.renewingTrialEnd, end.timeIntervalSinceNow > TrialReminder.leadTime {
                ReminderStatus(reminder: pro.trialReminder, confirmedEnd: end)
                    .padding(.vertical, 10)
            }
            if let url = pro.customer?.managementURL {
                Link("Manage Subscription", destination: url)
                    .frame(minHeight: 44)
            }
        } else {
            Text("Lifetime access")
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

private struct FeatureComparison: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let catalog: ContentCatalog?

    var body: some View {
        let total = SolemTheme.allCases.count
        let free = total - ContentCatalog.proThemes(in: catalog).count
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("What’s included")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if !typeSize.isAccessibilitySize {
                    Text("Free").frame(width: 56)
                    Text("Pro").frame(width: 56)
                }
            }
            .font(.headline)
            .padding(.bottom, 12)
            Divider()
            row(Text("Timer themes"), free: Text("\(free)"), pro: Text("\(total)"))
            row(Text("Automatic breaks"), feature: .intervals,
                detail: Text("Turn them on for sessions of 45 minutes or more."))
            row(Text("Track time by project"), feature: .projectInsights,
                detail: Text("Compare this week’s focus time with last week’s."))
            row(Text("Start a new timer after a break"), feature: .autoStart,
                detail: Text("Choose whether it starts automatically."))
            row(Text("Monthly and yearly totals"), feature: .advancedStats)
            Text("Focus with or without a time limit. Both plans include breaks, tags, daily and weekly totals, awards and widgets.")
                .font(.subheadline)
                .foregroundStyle(.primary.opacity(0.66))
                .padding(.top, 14)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func row(_ title: Text, feature: CatalogFeature, detail: Text? = nil) -> some View {
        let requiresPro = ContentCatalog.requiresPro(feature, in: catalog)
        return row(title, free: requiresPro ? Text("Not included") : Text("Included"),
                   pro: Text("Included"), isProOnly: requiresPro, detail: detail)
    }

    private func row(_ title: Text, free: Text, pro: Text, isProOnly: Bool? = nil, detail: Text? = nil) -> some View {
        let label = detail.map { Text("\(title). \($0)") } ?? Text("\(title).")
        let vertical = typeSize.isAccessibilitySize
        let layout = vertical ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                              : AnyLayout(HStackLayout(spacing: 8))
        return VStack(spacing: 0) {
            layout {
                VStack(alignment: .leading, spacing: 3) {
                    title
                    if let detail {
                        detail.font(.subheadline).foregroundStyle(.primary.opacity(0.66))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if vertical {
                    if let isProOnly {
                        Text(isProOnly ? "Pro only" : "Included in both").font(.subheadline)
                    } else {
                        Text("Free \(free) · Pro \(pro)").font(.subheadline)
                    }
                } else if let isProOnly {
                    Image(systemName: isProOnly ? "minus" : "checkmark").frame(width: 56)
                    Image(systemName: "checkmark").frame(width: 56)
                } else {
                    free.frame(width: 56)
                    pro.bold().frame(width: 56)
                }
            }
            .padding(.vertical, 12)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(label) Free, \(free). Pro, \(pro)."))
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
                Text("Today").font(.headline)
                Text("Try all Pro features. No charge today.")
                    .foregroundStyle(.primary.opacity(0.66))
            }
            if offersReminder {
                step("bell.fill") {
                    ReminderStatus(reminder: reminder, confirmedEnd: nil)
                }
            }
            step("calendar", last: true) {
                Text("After \(duration)").font(.headline)
                Text("You’ll pay \(price.fontWeight(.semibold)) unless you cancel.")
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
                        Rectangle().fill(first ? .clear : Color.orange.opacity(0.4))
                            .frame(width: 2, height: typeSize.isAccessibilitySize ? 18 : nil)
                        Image(systemName: symbol).font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.black)
                            .frame(width: 34, height: 34)
                            .background(Color(red: 1, green: 0.78, blue: 0.35), in: Circle())
                        Rectangle().fill(last ? .clear : Color.orange.opacity(0.4)).frame(width: 2)
                    }
                }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) { content() }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 12)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct ReminderStatus: View {
    @ObservedObject var reminder: TrialReminder
    let confirmedEnd: Date?
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            switch reminder.issue {
            case .permission:
                Button {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("2 days before your trial ends").font(.headline)
                        Text("Turn on notifications in Settings.")
                            .font(.subheadline).foregroundStyle(.primary.opacity(0.66))
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }.buttonStyle(.plain)
            case .needsAuthorization, .scheduling:
                if let confirmedEnd {
                    Button(reminder.issue == .needsAuthorization ? "Allow notifications for a trial reminder" : "Try setting the reminder again") {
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
                    Text("2 days before your trial ends").font(.headline)
                    Text(reminder.canNotify ? "Solem will remind you on this device." : "Allow notifications to get a reminder.")
                        .foregroundStyle(.primary.opacity(0.66))
                }
            }
        }
    }
}

private struct ThemeLibraryPreview: View {
    let themes: [SolemTheme]
    let isCovered: Bool
    @Binding var page: Int

    var body: some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            TabView(selection: $page) {
                ForEach(themes.indices, id: \.self) { index in
                    let theme = themes[index]
                    ThemePreview(theme: theme, isCovered: isCovered || index != page)
                        .overlay {
                            GlassCountdown(seconds: PomodoroSettings.defaults.focusMinutes * 60,
                                           width: min(height * 0.86, geometry.size.width * 0.57, 224),
                                           theme: theme)
                                .offset(y: themes.count > 1 ? -9 : 0)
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
        }
        .multilineTextAlignment(.center)
    }
}

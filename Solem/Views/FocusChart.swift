import Charts
import SwiftUI

struct FocusChart: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var store: TimerStore
    @EnvironmentObject private var pro: ProStore
    let history: FocusHistory
    @Binding var selectedInterval: DateInterval?
    @State private var selectedPeriod = FocusPeriod.week
    @State private var anchor: Date?
    @State private var showingPricing = false

    private var allowsAdvancedStats: Bool { store.canUse(.advancedStats) }
    private var period: FocusPeriod {
        allowsAdvancedStats || !selectedPeriod.isAdvanced ? selectedPeriod : .week
    }
    private var periodSelection: Binding<FocusPeriod> {
        Binding(get: { period }, set: { newPeriod in
            guard newPeriod != period else { return }
            store.selectionFeedback()
            selectedPeriod = newPeriod
        })
    }

    var body: some View {
        TimelineView(.everyMinute) { context in
            let date = anchor ?? context.date
            let tags = store.tags
            let report = FocusReport(history: history, period: period, date: date, calendar: calendar, tags: tags)
            let selected = report.buckets.first { $0.interval == selectedInterval }
            let summary = selected ?? report.total
            // Keep one order for the stacks and the legend as the selection changes.
            let categories = tags.chartCategories.filter { report.total.tagDurations[$0?.id] != nil }
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Picker("Time range", selection: periodSelection) {
                        ForEach(FocusPeriod.allCases.filter { allowsAdvancedStats || !$0.isAdvanced }, id: \.self) { period in
                            Text(period.title).tag(period)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedPeriod) {
                        if let selectedInterval { anchor = min(selectedInterval.start, context.date) }
                        selectedInterval = nil
                    }
                    if !allowsAdvancedStats {
                        Button {
                            store.tapFeedback()
                            showingPricing = true
                        } label: {
                            Label("Month and year", systemImage: "lock.fill")
                                .font(.subheadline.weight(.medium))
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue("Solem Pro required")
                        .disabled(!pro.isConfigured)
                    }
                }
                navigation(report.total.interval, now: context.date)
                VStack(alignment: .leading, spacing: 3) {
                    Text(formattedFocusTime(summary.duration))
                        .font(.title.bold()).monospacedDigit()
                    Text("\(summary.count) sessions")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                bars(report.buckets, categories: categories, selected: selected)
                    // Swift Charts retains the previous axis colors during an appearance switch.
                    .id(colorScheme)
                if period == .week && selected == nil {
                    let week = report.total.interval
                    WeeklyFocusBreakdown(history: history, tags: tags, week: week,
                                         isCurrentWeek: week.start <= context.date && context.date < week.end)
                } else if !categories.isEmpty {
                    legend(categories, summary: summary)
                }
            }
            .onChange(of: report.total.interval) { selectedInterval = nil }
        }
        .onChange(of: allowsAdvancedStats) {
            guard !allowsAdvancedStats, selectedPeriod.isAdvanced else { return }
            selectedInterval = nil
            anchor = nil
            selectedPeriod = .week
        }
        .fullScreenCover(isPresented: $showingPricing) {
            PricingView(catalogRevision: ContentCatalog.current?.revision)
        }
    }

    private func navigation(_ interval: DateInterval, now: Date) -> some View {
        HStack(spacing: 4) {
            Button("Previous \(period.title)", systemImage: "chevron.left") {
                store.selectionFeedback()
                anchor = interval.start.addingTimeInterval(-1)
                selectedInterval = nil
            }
            .disabled(!history.sessions.contains { $0.start < interval.start })
            Button {
                if selectedInterval != nil || !(interval.start..<interval.end).contains(now) {
                    store.selectionFeedback()
                }
                if selectedInterval != nil { selectedInterval = nil }
                else { anchor = nil }
            } label: {
                HStack(spacing: 6) {
                    Text(selectedInterval.map(bucketLabel) ?? periodLabel(interval))
                    if selectedInterval != nil {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
            }
            .accessibilityHint(selectedInterval == nil ? "Return to the current period" : "Clear selection")
            Button("Next \(period.title)", systemImage: "chevron.right") {
                store.selectionFeedback()
                anchor = calendar.isDate(interval.end, equalTo: now, toGranularity: period.component)
                    ? nil : interval.end
                selectedInterval = nil
            }
            .disabled(interval.end > now)
        }
        .font(.subheadline.weight(.medium))
        .buttonStyle(.borderless)
        .labelStyle(.iconOnly)
        .tint(.primary)
        .controlSize(.large)
        .frame(minHeight: 44)
    }

    private func periodLabel(_ interval: DateInterval) -> String {
        let start = interval.start
        switch period {
        case .day: return start.formatted(date: .abbreviated, time: .omitted)
        case .week:
            let last = interval.end.addingTimeInterval(-1)
            return (start..<last).formatted(.interval.year().month(.abbreviated).day())
        case .month: return start.formatted(.dateTime.month(.wide).year())
        case .year: return start.formatted(.dateTime.year())
        }
    }

    private func bucketLabel(_ interval: DateInterval) -> String {
        switch period {
        case .day:
            return interval.start.formatted(.dateTime.hour().minute().timeZone())
        case .week, .month: return interval.start.formatted(date: .abbreviated, time: .omitted)
        case .year: return interval.start.formatted(.dateTime.month(.wide).year())
        }
    }

    private func tick(_ date: Date) -> String {
        switch period {
        case .day: return date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
        case .week: return date.formatted(.dateTime.weekday(typeSize.isAccessibilitySize ? .narrow : .abbreviated))
        case .month: return date.formatted(.dateTime.day())
        case .year: return date.formatted(.dateTime.month(.abbreviated))
        }
    }

    private func legend(_ categories: [FocusTag?], summary: FocusBucket) -> some View {
        let count = typeSize.isAccessibilitySize ? 1 : min(categories.count, categories.count == 4 || typeSize > .large ? 2 : 3)
        let columns = Array(repeating: GridItem(.flexible(), alignment: .topLeading), count: count)
        return LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
            ForEach(categories, id: \.self) { tag in
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    FocusTagDot(color: store.tagColor(for: tag?.id))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tag?.displayName ?? String(localized: "Untagged"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(formattedFocusTime(summary.tagDurations[tag?.id, default: 0]))
                            .font(.subheadline.weight(.medium).monospacedDigit())
                            .minimumScaleFactor(0.85)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func bars(_ buckets: [FocusBucket], categories: [FocusTag?], selected: FocusBucket?) -> some View {
        let hours = buckets.contains { $0.duration >= 7200 }
        let divisor = hours ? 3600.0 : 60.0
        let peak = buckets.map(\.duration).max() ?? 0
        let step = period == .week ? 1 : (period == .year ? 3 : 6)
        let keys = buckets.indices.map(String.init)
        return Chart(buckets.indices, id: \.self) { index in
            let bucket = buckets[index]
            if selected?.id == bucket.id {
                RuleMark(x: .value("Period", keys[index]))
                    .foregroundStyle(.secondary.opacity(0.6))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .zIndex(-1)
                    .accessibilityHidden(true)
            }
            if bucket.duration == 0 {
                BarMark(x: .value("Period", keys[index]), y: .value("Focus time", 0.0))
                    .foregroundStyle(.clear)
                    .accessibilityLabel(bucketLabel(bucket.interval))
                    .accessibilityValue(formattedFocusTime(0))
            } else {
                ForEach(categories, id: \.self) { tag in
                    if let seconds = bucket.tagDurations[tag?.id] {
                        BarMark(x: .value("Period", keys[index]),
                                y: .value("Focus time", seconds / divisor),
                                width: .ratio(0.62), stacking: .standard)
                            .foregroundStyle(by: .value("Tag", tag?.id ?? "untagged"))
                            .opacity(selected == nil || selected?.id == bucket.id ? 1 : 0.32)
                            .accessibilityLabel("\(bucketLabel(bucket.interval)), \(tag?.displayName ?? String(localized: "Untagged"))")
                            .accessibilityValue(formattedFocusTime(seconds))
                    }
                }
            }
        }
        .chartForegroundStyleScale { (id: String) in store.tagColor(for: id) }
        .chartLegend(.hidden)
        .chartYScale(domain: 0...max(1, peak * 1.1 / divisor))
        .chartXScale(domain: keys, range: .plotDimension(startPadding: period == .day ? 12 : 0, endPadding: 0))
        .chartXAxis {
            // Charts can emit a mark for every category even with a sparse values list.
            AxisMarks(values: keys) { value in
                if let key = value.as(String.self), let index = Int(key),
                   buckets.indices.contains(index), index.isMultiple(of: step) {
                    AxisValueLabel(centered: false) { Text(tick(buckets[index].id)).fixedSize() }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6, dash: [3, 4]))
                if let number = value.as(Double.self) {
                    AxisValueLabel { Text(number.formatted() + (hours ? String(localized: "h") : String(localized: "m"))) }
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .frame(height: 178)
        .chartOverlay { proxy in
            GeometryReader { geometry in
                if let plot = proxy.plotFrame {
                    let frame = geometry[plot]
                    Color.clear.contentShape(Rectangle())
                        .onTapGesture { point in
                            guard frame.contains(point) else { return }
                            select(at: point.x - frame.minX, proxy: proxy, buckets: buckets, toggle: true)
                        }
                        // Let the page scroll when a vertical swipe starts inside the plot.
                        .simultaneousGesture(DragGesture(minimumDistance: 18).onChanged { drag in
                            guard frame.contains(drag.startLocation),
                                  abs(drag.translation.width) > abs(drag.translation.height) else { return }
                            select(at: drag.location.x - frame.minX, proxy: proxy, buckets: buckets, toggle: false)
                        })
                }
            }
        }
    }

    private func select(at x: CGFloat, proxy: ChartProxy, buckets: [FocusBucket], toggle: Bool) {
        guard let key: String = proxy.value(atX: x),
              let index = Int(key), buckets.indices.contains(index) else { return }
        let interval = buckets[index].interval
        guard selectedInterval != interval || toggle else { return }
        store.selectionFeedback()
        selectedInterval = selectedInterval == interval ? nil : interval
    }
}

private extension FocusPeriod {
    var isAdvanced: Bool { self == .month || self == .year }
}

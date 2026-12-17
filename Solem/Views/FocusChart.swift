import Charts
import SwiftUI

enum StatsTagFilter: Hashable {
    case all
    case tag(String)
    case untagged

    func matches(_ session: FocusSession, knownTagIDs: Set<String>) -> Bool {
        let resolved = session.resolvedTagID(in: knownTagIDs)
        switch self {
        case .all: return true
        case .tag(let id): return resolved == id
        case .untagged: return resolved == nil
        }
    }
}

struct FocusChart: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var store: TimerStore
    let history: FocusHistory
    let period: FocusPeriod
    let tagFilter: StatsTagFilter
    let isDemoPreview: Bool
    @Binding var selectedInterval: DateInterval?
    @State private var anchor: Date?

    var body: some View {
        TimelineView(.everyMinute) { context in
            let date = anchor ?? context.date
            let tags = store.tags
            let knownTagIDs = Set(tags.map(\.id))
            let filteredHistory = FocusHistory(
                sessions: history.sessions.filter { tagFilter.matches($0, knownTagIDs: knownTagIDs) }
            )
            let report = FocusReport(history: filteredHistory, period: period, date: date, calendar: calendar, tags: tags)
            let previousDate = report.total.interval.start.addingTimeInterval(-1)
            let previousReport = FocusReport(history: filteredHistory, period: period, date: previousDate, calendar: calendar, tags: tags)
            let selected = report.buckets.first { $0.interval == selectedInterval }
            let summary = selected ?? report.total
            let categories = tags.chartCategories.filter { report.total.tagDurations[$0?.id] != nil }

            VStack(alignment: .leading, spacing: 22) {
                trendSection(
                    report: report,
                    previousReport: previousReport,
                    summary: summary,
                    selected: selected,
                    categories: categories,
                    filteredHistory: filteredHistory,
                    now: context.date
                )

                distributionSection(
                    report: report,
                    previousReport: previousReport,
                    summary: summary,
                    selected: selected,
                    tags: tags,
                    now: context.date
                )

                if period == .week && selected == nil && (store.canUse(.focusStats) || isDemoPreview),
                   let week = calendar.dateInterval(of: .weekOfYear, for: date) {
                    let insights = ProjectInsight.weekly(
                        history: filteredHistory,
                        tags: tags,
                        in: week,
                        calendar: calendar,
                        includeHours: true
                    )
                    let activeRows = insights.filter { $0.thisWeek > 0 }
                    if !activeRows.isEmpty {
                        PeakFocusHoursCard(
                            rows: activeRows,
                            isCurrentWeek: week.start <= context.date && context.date < week.end
                        )
                        .id(week.start)
                    }
                }
            }
            .onChange(of: report.total.interval) { selectedInterval = nil }
        }
        .onChange(of: period) {
            selectedInterval = nil
            anchor = nil
        }
        .onChange(of: tagFilter) {
            selectedInterval = nil
        }
    }

    private func trendSection(
        report: FocusReport,
        previousReport: FocusReport,
        summary: FocusBucket,
        selected: FocusBucket?,
        categories: [FocusTag?],
        filteredHistory: FocusHistory,
        now: Date
    ) -> some View {
        let delta = selected == nil ? percentageDelta(report: report, previousReport: previousReport, now: now) : nil
        let secondaryMetric = comparisonMetric(report: report, previousReport: previousReport, selected: selected, now: now)

        return VStack(alignment: .leading, spacing: 10) {
            Text("Focus Trend")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, 14)

            VStack(alignment: .leading, spacing: 16) {
                dateNavigation(report.total.interval, history: filteredHistory, now: now)

                HStack(alignment: .top, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(selected != nil ? String(localized: "Selected") : currentPeriodMetricTitle)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        Text(summary.duration >= 360_000
                             ? formattedTotalFocusHours(summary.duration)
                             : formattedFocusTime(summary.duration, width: .narrow))
                            .font(.title2.bold())
                            .monospacedDigit()
                            .minimumScaleFactor(0.8)
                        HStack(spacing: 6) {
                            Text("\(summary.count) sessions")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if let delta {
                                deltaBadge(delta)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)

                    if let secondaryMetric {
                        Rectangle()
                            .fill(Color(uiColor: .separator).opacity(0.45))
                            .frame(width: 1, height: 46)
                            .padding(.top, 4)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(secondaryMetric.title)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                            Text(secondaryMetric.duration >= 360_000
                                 ? formattedTotalFocusHours(secondaryMetric.duration)
                                 : formattedFocusTime(secondaryMetric.duration, width: .narrow))
                                .font(.title2.bold())
                                .monospacedDigit()
                                .minimumScaleFactor(0.8)
                            Text(secondaryMetric.caption)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityElement(children: .combine)
                    }
                }

                bars(report.buckets, categories: categories, selected: selected)
                    // Swift Charts retains the previous axis colors during an appearance switch.
                    .id(colorScheme)
            }
            .padding(18)
            .background(
                Color(uiColor: .secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
        }
    }

    private func distributionSection(
        report: FocusReport,
        previousReport: FocusReport,
        summary: FocusBucket,
        selected: FocusBucket?,
        tags: [FocusTag],
        now: Date
    ) -> some View {
        let items: [FocusDistributionItem] = tags.chartCategories.compactMap { tag in
            let current = summary.tagDurations[tag?.id] ?? 0
            let previous = selected == nil ? previousReport.total.tagDurations[tag?.id] : nil
            guard current > 0 else { return nil }
            return FocusDistributionItem(tag: tag, duration: current, previousDuration: previous)
        }
        .sorted { $0.duration > $1.duration }

        let isCurrentPeriod = (report.total.interval.start..<report.total.interval.end).contains(now)
        let label: String? = selected == nil ? previousPeriodShortLabel(isCurrent: isCurrentPeriod) : nil
        return FocusDistributionSection(
            items: items,
            totalDuration: summary.duration,
            comparisonLabel: label
        )
    }

    private var currentPeriodMetricTitle: String {
        switch period {
        case .day: return String(localized: "Day Total")
        case .week: return String(localized: "Week Total")
        case .month: return String(localized: "Month Total")
        case .year: return String(localized: "Year Total")
        }
    }

    private func previousPeriodShortLabel(isCurrent: Bool) -> String {
        if isCurrent {
            switch period {
            case .day: return String(localized: "Yesterday")
            case .week: return String(localized: "Last week")
            case .month: return String(localized: "Last month")
            case .year: return String(localized: "Last year")
            }
        }
        switch period {
        case .day: return String(localized: "Previous day")
        case .week: return String(localized: "Previous week")
        case .month: return String(localized: "Previous month")
        case .year: return String(localized: "Previous year")
        }
    }

    private var previousPeriodAccessibilityLabel: String {
        switch period {
        case .day: return String(localized: "Previous day")
        case .week: return String(localized: "Previous week")
        case .month: return String(localized: "Previous month")
        case .year: return String(localized: "Previous year")
        }
    }

    private var nextPeriodAccessibilityLabel: String {
        switch period {
        case .day: return String(localized: "Next day")
        case .week: return String(localized: "Next week")
        case .month: return String(localized: "Next month")
        case .year: return String(localized: "Next year")
        }
    }

    private struct ComparisonMetric {
        let title: String
        let duration: TimeInterval
        let caption: String
    }

    private func comparisonMetric(
        report: FocusReport,
        previousReport: FocusReport,
        selected: FocusBucket?,
        now: Date
    ) -> ComparisonMetric? {
        guard selected == nil else { return nil }
        let isCurrentPeriod = (report.total.interval.start..<report.total.interval.end).contains(now)
        switch period {
        case .day:
            return ComparisonMetric(
                title: isCurrentPeriod ? String(localized: "Yesterday") : String(localized: "Previous Day"),
                duration: previousReport.total.duration,
                caption: String(localized: "\(previousReport.total.count) sessions")
            )
        case .week, .month, .year:
            let elapsedBuckets = report.buckets.filter { $0.interval.start <= now }.count
            let activeBuckets = max(1, elapsedBuckets)
            let average = report.total.duration / Double(activeBuckets)
            let title = String(localized: "Average")
            let caption = period == .year
                ? String(localized: "per month")
                : String(localized: "per day")
            return ComparisonMetric(title: title, duration: average, caption: caption)
        }
    }

    private func percentageDelta(report: FocusReport, previousReport: FocusReport, now: Date) -> Int? {
        let current = report.total.duration
        let previous: TimeInterval
        if (report.total.interval.start..<report.total.interval.end).contains(now),
           report.buckets.count == previousReport.buckets.count {
            let elapsedCount = max(1, report.buckets.filter { $0.interval.start <= now }.count)
            previous = previousReport.buckets.prefix(elapsedCount).reduce(0) { $0 + $1.duration }
        } else {
            previous = previousReport.total.duration
        }
        guard previous > 60 else { return nil }
        return Int((((current - previous) / previous) * 100).rounded())
    }

    private func deltaBadge(_ delta: Int) -> some View {
        let positive = delta >= 0
        return HStack(spacing: 2) {
            Image(systemName: positive ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                .font(.system(size: 7))
            Text("\(abs(delta))%")
                .font(.caption.weight(.semibold).monospacedDigit())
        }
        .foregroundStyle(positive ? Color.green : Color.secondary)
    }

    private func dateNavigation(_ interval: DateInterval, history: FocusHistory, now: Date) -> some View {
        let canGoPrevious = history.sessions.contains { $0.start < interval.start }
        let canGoNext = interval.end <= now
        return HStack(spacing: 4) {
            Button {
                store.selectionFeedback()
                anchor = interval.start.addingTimeInterval(-1)
                selectedInterval = nil
            } label: {
                Image(systemName: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(previousPeriodAccessibilityLabel)
            .opacity(canGoPrevious ? 1 : 0.25)
            .disabled(!canGoPrevious)

            Button {
                if selectedInterval != nil || !(interval.start..<interval.end).contains(now) {
                    store.selectionFeedback()
                }
                if selectedInterval != nil { selectedInterval = nil }
                else { anchor = nil }
            } label: {
                HStack(spacing: 5) {
                    Text(selectedInterval.map(bucketLabel) ?? periodLabel(interval))
                        .lineLimit(1)
                    if selectedInterval != nil {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
            }
            .accessibilityHint(selectedInterval == nil ? "Return to the current period" : "Clear selection")

            Button {
                store.selectionFeedback()
                anchor = calendar.isDate(interval.end, equalTo: now, toGranularity: period.component)
                    ? nil : interval.end
                selectedInterval = nil
            } label: {
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(nextPeriodAccessibilityLabel)
            .opacity(canGoNext ? 1 : 0.25)
            .disabled(!canGoNext)
        }
        .font(.subheadline.weight(.medium))
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
        .padding(.horizontal, -8)
        .padding(.vertical, -8)
    }

    private func periodLabel(_ interval: DateInterval) -> String {
        let start = interval.start
        switch period {
        case .day: return start.formatted(date: .abbreviated, time: .omitted)
        case .week:
            let last = interval.end.addingTimeInterval(-1)
            return (start..<last).formatted(.interval.month(.abbreviated).day())
        case .month: return start.formatted(.dateTime.month(.abbreviated).year())
        case .year: return start.formatted(.dateTime.year())
        }
    }

    private func bucketLabel(_ interval: DateInterval) -> String {
        switch period {
        case .day:
            return interval.start.formatted(.dateTime.hour().minute())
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
                PointMark(x: .value("Period", keys[index]), y: .value("Focus time", 0.0))
                    .foregroundStyle(Color.secondary.opacity(0.22))
                    .symbolSize(14)
                    .offset(y: -3)
                    .accessibilityLabel(bucketLabel(bucket.interval))
                    .accessibilityValue(formattedFocusTime(0))
            } else {
                ForEach(categories, id: \.self) { tag in
                    if let seconds = bucket.tagDurations[tag?.id] {
                        BarMark(
                            x: .value("Period", keys[index]),
                            y: .value("Focus time", seconds / divisor),
                            width: .ratio(0.62),
                            stacking: .standard
                        )
                        .foregroundStyle(by: .value("Tag", tag?.id ?? "untagged"))
                        .cornerRadius(4)
                        .opacity(selected == nil || selected?.id == bucket.id ? 1 : 0.32)
                        .accessibilityLabel("\(bucketLabel(bucket.interval)), \(tag?.displayName ?? String(localized: "Untagged"))")
                        .accessibilityValue(formattedFocusTime(seconds))
                    }
                }
            }
        }
        .chartForegroundStyleScale { (id: String) in store.tagColor(for: id) }
        .chartLegend(.hidden)
        .chartYScale(domain: 0...(peak > 0 ? peak * 1.12 / divisor : 60))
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
        .frame(height: 184)
        .chartOverlay { proxy in
            GeometryReader { geometry in
                if let plot = proxy.plotFrame {
                    let frame = geometry[plot]
                    Color.clear.contentShape(Rectangle())
                        .onTapGesture { point in
                            guard frame.contains(point) else { return }
                            select(at: point.x - frame.minX, proxy: proxy, buckets: buckets, toggle: true)
                        }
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

extension FocusPeriod {
    var isAdvanced: Bool { self == .month || self == .year }
}

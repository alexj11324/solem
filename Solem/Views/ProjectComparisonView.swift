import Charts
import SwiftUI

struct WeeklyFocusBreakdown: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var typeSize
    let history: FocusHistory
    let tags: [FocusTag]
    let week: DateInterval
    let isCurrentWeek: Bool

    private var currentLabel: String { isCurrentWeek ? String(localized: "This week") : String(localized: "Selected week") }
    private var previousLabel: String { isCurrentWeek ? String(localized: "Last week") : String(localized: "Previous week") }
    private var stacked: Bool { typeSize > .xLarge }

    var body: some View {
        let showHours = store.canUse(.projectInsights)
        let insights = ProjectInsight.weekly(history: history, tags: tags, in: week, calendar: calendar,
                                             includeHours: showHours)
        let byID = Dictionary(uniqueKeysWithValues: insights.map { ($0.id, $0) })
        // Keep the chart's color order, including tags that only have time in the previous week.
        let rows = tags.chartCategories.compactMap { byID[$0?.id] }
        if !rows.isEmpty {
            comparison(rows).padding(.top, 8)
            if showHours {
                Divider().padding(.vertical, 8)
                PeakFocusHours(rows: rows.filter { $0.thisWeek > 0 }, isCurrentWeek: isCurrentWeek)
                    .id(week.start)
            }
        }
    }

    private func comparison(_ rows: [ProjectInsight]) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 15) {
            if !stacked {
                GridRow(alignment: .lastTextBaseline) {
                    Text("Tag")
                    Text(currentLabel).gridColumnAlignment(.trailing)
                    Text(previousLabel).gridColumnAlignment(.trailing)
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(Color.focusTagDetail)
            }
            ForEach(rows) { row in
                durations(row.thisWeek, row.lastWeek) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        FocusTagDot(color: store.tagColor(for: row.id))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.tag?.displayName ?? String(localized: "Untagged"))
                            if row.tag?.isArchived == true {
                                Text("Archived").font(.caption).foregroundStyle(Color.focusTagDetail)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            if !rows.isEmpty { Divider().gridCellUnsizedAxes(.horizontal) }
            durations(rows.reduce(0) { $0 + $1.thisWeek }, rows.reduce(0) { $0 + $1.lastWeek }) {
                Text("Total").frame(maxWidth: .infinity, alignment: .leading)
            }
            .fontWeight(.semibold)
        }
        .font(.subheadline.monospacedDigit())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("weeklyComparison")
    }

    @ViewBuilder
    private func durations<Title: View>(_ current: TimeInterval, _ previous: TimeInterval,
                                        @ViewBuilder title: () -> Title) -> some View {
        let first = formattedFocusTime(current)
        let second = formattedFocusTime(previous)
        if stacked {
            VStack(alignment: .leading, spacing: 4) {
                title().fontWeight(.semibold)
                Text("\(currentLabel) · \(first)")
                Text("\(previousLabel) · \(second)")
            }
            .accessibilityElement(children: .combine)
        } else {
            GridRow(alignment: .firstTextBaseline) {
                title()
                Text(formattedFocusTime(current, width: .narrow))
                    .fixedSize().accessibilityLabel("\(currentLabel), \(first)")
                Text(formattedFocusTime(previous, width: .narrow))
                    .fixedSize().accessibilityLabel("\(previousLabel), \(second)")
            }
        }
    }
}

private struct PeakFocusHours: View {
    private enum Filter: Equatable {
        case all
        case tag(String?)
    }

    @EnvironmentObject private var store: TimerStore
    @State private var filter: Filter = .all
    let rows: [ProjectInsight]
    let isCurrentWeek: Bool

    var body: some View {
        let selected = rows.first { filter == .tag($0.id) }
        let hours = selected?.hours ?? (0..<24).map { hour in
            rows.reduce(0) { $0 + $1.hours[hour] }
        }
        VStack(alignment: .leading, spacing: 12) {
            Text("Peak focus hours")
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            if let peak = hours.max(), peak > 0, let index = hours.firstIndex(of: peak) {
                if rows.count > 1 {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            let allTagsLabel = String(localized: "All tags")
                            filterButton(allTagsLabel, value: .all, selected: selected == nil)
                            ForEach(rows) { row in
                                let name = row.tag?.displayName ?? String(localized: "Untagged")
                                let matchesAll = name.localizedCaseInsensitiveCompare(allTagsLabel) == .orderedSame
                                filterButton(matchesAll ? String(localized: "Tag “\(name)”") : name,
                                             value: .tag(row.id), selected: filter == .tag(row.id))
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                    .scrollBounceBehavior(.basedOnSize)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(PeakHoursChart.hourRange(index)).font(.title2.bold()).monospacedDigit()
                    Text(isCurrentWeek ? "\(formattedFocusTime(peak)) this week" : "\(formattedFocusTime(peak)) in the selected week")
                        .font(.subheadline)
                        .foregroundStyle(Color.focusTagDetail)
                }
                .accessibilityElement(children: .combine)
                PeakHoursChart(hours: hours, peak: peak, color: selected.map { store.tagColor(for: $0.id) } ?? .primary)
                    .frame(height: 152)
            } else {
                Text(isCurrentWeek ? "No focus time this week yet." : "No focus time in the selected week.")
                    .foregroundStyle(.secondary)
            }
        }
        .onChange(of: rows.map(\.id)) {
            if !rows.contains(where: { filter == .tag($0.id) }) { filter = .all }
        }
    }

    private func filterButton(_ name: String, value: Filter, selected: Bool) -> some View {
        Button {
            guard filter != value else { return }
            store.selectionFeedback()
            filter = value
        } label: {
            Text(name)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .foregroundStyle(selected ? Color(uiColor: .systemBackground) : Color.primary)
                .background(selected ? Color.primary : Color.primary.opacity(0.08), in: Capsule())
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct PeakHoursChart: View {
    @Environment(\.colorScheme) private var colorScheme
    let hours: [TimeInterval]
    let peak: TimeInterval
    let color: Color

    var body: some View {
        let divisor = peak >= 7200 ? 3600.0 : 60.0
        let keys = hours.indices.map(String.init)
        return Chart(hours.indices, id: \.self) { index in
            BarMark(x: .value("Hour", keys[index]), y: .value("Focus time", hours[index] / divisor),
                    width: .ratio(0.72))
                .foregroundStyle(hours[index] == peak ? color : color.opacity(0.32))
                .cornerRadius(2)
                .accessibilityLabel(Self.hourRange(index))
                .accessibilityValue(formattedFocusTime(hours[index]))
        }
        .chartXScale(domain: keys, range: .plotDimension(startPadding: 12, endPadding: 0))
        .chartYScale(domain: 0...max(1, peak * 1.12 / divisor))
        .chartXAxis {
            AxisMarks(values: keys) { value in
                if let key = value.as(String.self), let hour = Int(key), hour.isMultiple(of: 6) {
                    AxisValueLabel(centered: false) {
                        Text(String(format: "%02d:00", hour)).fixedSize()
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6, dash: [3, 4]))
                if let n = value.as(Double.self) {
                    AxisValueLabel { Text(n.formatted() + (divisor == 3600 ? String(localized: "h") : String(localized: "m"))) }
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        // Rebuild cached axis labels when the system appearance changes.
        .id(colorScheme)
    }

    static func hourRange(_ hour: Int) -> String {
        // The model already grouped local clock hours. Format those values without a second time zone shift.
        var format = Date.FormatStyle.dateTime.hour().minute()
        format.timeZone = .gmt
        let start = Date(timeIntervalSince1970: Double(hour) * 3600)
        return "\(start.formatted(format))–\(start.addingTimeInterval(3600).formatted(format))"
    }
}

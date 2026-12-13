import Charts
import SwiftUI

struct ProjectComparisonView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        TimelineView(.everyMinute) { _ in
            // A session can finish after the timeline's most recent minute boundary.
            let insights = store.projectInsights(calendar: calendar)
            if !store.canUse(.projectInsights) {
                ContentUnavailableView("Solem Pro required", systemImage: "lock")
            } else if insights.isEmpty {
                ContentUnavailableView("No recent sessions", systemImage: "chart.bar",
                    description: Text("Focus time from this week and last week will appear here by tag."))
            } else {
                let byID = Dictionary(uniqueKeysWithValues: insights.map { ($0.id, $0) })
                let rows = store.tags.chartCategories.compactMap { byID[$0?.id] }
                let thisWeek = rows.reduce(0) { $0 + $1.thisWeek }
                let lastWeek = rows.reduce(0) { $0 + $1.lastWeek }
                let maximum = max(thisWeek, lastWeek)
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        week("This week", rows: rows, duration: \.thisWeek, total: thisWeek, maximum: maximum)
                        week("Last week", rows: rows, duration: \.lastWeek, total: lastWeek, maximum: maximum)
                        details(rows)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
            }
        }
        .navigationTitle("Weekly comparison")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func week(_ title: String, rows: [ProjectInsight], duration: KeyPath<ProjectInsight, TimeInterval>,
                      total: TimeInterval, maximum: TimeInterval) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(title)
                Spacer()
                Text(formattedFocusTime(total)).monospacedDigit()
            }
            .font(.headline)
            Chart(rows) { row in
                let seconds = row[keyPath: duration]
                if seconds > 0 {
                    BarMark(x: .value("Focus time", seconds), y: .value("Week", title),
                            height: .fixed(16), stacking: .standard)
                        .foregroundStyle(by: .value("Category", row.id ?? "untagged"))
                }
            }
            .chartForegroundStyleScale { (id: String) in store.tagColor(for: id) }
            .chartXScale(domain: 0...max(1, maximum), range: .plotDimension(padding: 0))
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartLegend(.hidden)
            .frame(height: 16)
            .background(.quaternary.opacity(0.45))
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }

    private func details(_ rows: [ProjectInsight]) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
            if !typeSize.isAccessibilitySize {
                GridRow {
                    Text("Category")
                    Text("This week").gridColumnAlignment(.trailing)
                    Text("Last week").gridColumnAlignment(.trailing)
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(Color.focusTagDetail)
            }
            ForEach(rows) { row in
                Divider().gridCellUnsizedAxes(.horizontal)
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) {
                        name(row)
                        Text("This week · \(formattedFocusTime(row.thisWeek))")
                        Text("Last week · \(formattedFocusTime(row.lastWeek))")
                    }
                } else {
                    GridRow(alignment: .firstTextBaseline) {
                        name(row)
                        Text(formattedFocusTime(row.thisWeek)).fixedSize()
                            .accessibilityLabel("This week, \(formattedFocusTime(row.thisWeek))")
                        Text(formattedFocusTime(row.lastWeek)).fixedSize()
                            .accessibilityLabel("Last week, \(formattedFocusTime(row.lastWeek))")
                    }
                    .font(.subheadline.monospacedDigit())
                }
                if let hour = row.peakHour {
                    Label("Peak this week · \(hourRange(hour)) · \(formattedFocusTime(row.peakDuration))",
                          systemImage: "clock")
                        .font(.footnote)
                        .foregroundStyle(Color.focusTagDetail)
                        .gridCellColumns(typeSize.isAccessibilitySize ? 1 : 3)
                }
            }
        }
    }

    private func name(_ row: ProjectInsight) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            FocusTagDot(color: store.tagColor(for: row.id))
            VStack(alignment: .leading, spacing: 2) {
                Text(row.tag?.name ?? "Untagged").font(.subheadline.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                if row.tag?.isArchived == true {
                    Text("Archived").font(.caption).foregroundStyle(Color.focusTagDetail)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func hourRange(_ hour: Int) -> String {
        // The model already grouped local clock hours. Format those values without a second time zone shift.
        var format = Date.FormatStyle.dateTime.hour().minute()
        format.timeZone = .gmt
        let start = Date(timeIntervalSince1970: Double(hour) * 3600)
        return "\(start.formatted(format))–\(start.addingTimeInterval(3600).formatted(format))"
    }
}

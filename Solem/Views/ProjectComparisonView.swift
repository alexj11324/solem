import SwiftUI

struct ProjectComparisonView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        TimelineView(.everyMinute) { _ in
            // A session can finish after the timeline's most recent minute boundary.
            let rows = store.projectInsights(calendar: calendar)
            if !store.canUse(.projectInsights) {
                ContentUnavailableView("Solem Pro required", systemImage: "lock")
            } else if rows.isEmpty {
                ContentUnavailableView("No recent sessions", systemImage: "chart.bar",
                    description: Text("Focus time from this week and last week will appear here by tag."))
            } else {
                let maximum = rows.reduce(0.0) { max($0, $1.thisWeek, $1.lastWeek) }
                List(rows) { row in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(row.tag?.name ?? "Untagged")
                                .font(.headline)
                                .accessibilityAddTraits(.isHeader)
                            if row.tag?.isArchived == true {
                                Text("Archived").font(.caption).foregroundStyle(Color.focusTagDetail)
                            }
                        }
                        week("This week", duration: row.thisWeek, maximum: maximum, color: .primary)
                        week("Last week", duration: row.lastWeek, maximum: maximum, color: Color(uiColor: .label).opacity(0.72))
                        if let hour = row.peakHour {
                            Label("Peak this week · \(hourRange(hour)) · \(formattedFocusTime(row.peakDuration))",
                                  systemImage: "clock")
                                .font(.footnote)
                                .foregroundStyle(Color.focusTagDetail)
                        }
                    }
                    .padding(.vertical, 8)
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("Weekly comparison")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func week(_ title: String, duration: TimeInterval, maximum: TimeInterval, color: Color) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout())
        return VStack(spacing: 5) {
            layout {
                Text(title).frame(maxWidth: .infinity, alignment: .leading)
                Text(formattedFocusTime(duration)).monospacedDigit()
            }
            .font(.subheadline)
            ProgressView(value: duration, total: max(1, maximum))
                .tint(color)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }

    private func hourRange(_ hour: Int) -> String {
        // The model already grouped local clock hours. Format those values without a second time zone shift.
        var format = Date.FormatStyle.dateTime.hour().minute()
        format.timeZone = .gmt
        let start = Date(timeIntervalSince1970: Double(hour) * 3600)
        return "\(start.formatted(format))–\(start.addingTimeInterval(3600).formatted(format))"
    }
}

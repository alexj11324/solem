import Charts
import SwiftUI

struct FocusDistributionItem: Identifiable {
    let tag: FocusTag?
    let duration: TimeInterval
    let previousDuration: TimeInterval?

    var id: String { tag?.id ?? "untagged" }
}

struct FocusDistributionSection: View {
    @EnvironmentObject private var store: TimerStore
    let items: [FocusDistributionItem]
    let totalDuration: TimeInterval
    let comparisonLabel: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Time by Tag")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
                .padding(.leading, 14)

            VStack(alignment: .leading, spacing: 16) {
                if items.isEmpty || totalDuration <= 0 {
                    Text("No focus time recorded.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 6)
                } else {
                    ForEach(items) { item in
                        distributionRow(item)
                    }
                }
            }
            .padding(18)
            .background(
                Color(uiColor: .secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("weeklyComparison")
        }
    }

    private func distributionRow(_ item: FocusDistributionItem) -> some View {
        let share = totalDuration > 0 ? item.duration / totalDuration : 0
        let percent = Int((share * 100).rounded())
        let color = store.tagColor(for: item.tag?.id)
        let name = item.tag?.displayName ?? String(localized: "Untagged")

        return VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                FocusTagDot(color: color)
                Text(name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                if item.tag?.isArchived == true {
                    Text("Archived")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
                }
                Spacer(minLength: 8)
                Text(item.duration >= 360_000
                     ? formattedTotalFocusHours(item.duration)
                     : formattedFocusTime(item.duration, width: .narrow))
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.primary)
                Text("\(percent)%")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 34, alignment: .trailing)
            }

            GeometryReader { proxy in
                let trackWidth = proxy.size.width
                let fillWidth = min(trackWidth, max(share > 0 ? 10 : 0, trackWidth * CGFloat(share)))
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(uiColor: .tertiarySystemFill))
                    Capsule()
                        .fill(color)
                        .frame(width: fillWidth)
                }
            }
            .frame(height: 10)

            if let previous = item.previousDuration, let comparisonLabel {
                Text("\(comparisonLabel): \(previous >= 360_000 ? formattedTotalFocusHours(previous) : formattedFocusTime(previous, width: .narrow))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct PeakFocusHoursCard: View {
    @EnvironmentObject private var store: TimerStore
    @State private var selectedHour: Int?
    let rows: [ProjectInsight]
    let isCurrentWeek: Bool

    var body: some View {
        let hours = (0..<24).map { hour in
            rows.reduce(0) { $0 + $1.hours[hour] }
        }
        let accentColor: Color = rows.count == 1 ? store.tagColor(for: rows[0].id) : .indigo

        VStack(alignment: .leading, spacing: 10) {
            Text("Peak Hours")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
                .padding(.leading, 14)

            VStack(alignment: .leading, spacing: 14) {
                if let peak = hours.max(), peak > 0, let peakIndex = hours.firstIndex(of: peak) {
                    let activeIndex = selectedHour.flatMap { hours.indices.contains($0) ? $0 : nil } ?? peakIndex
                    let activeDuration = hours[activeIndex]
                    let isShowingSelection = selectedHour != nil

                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(PeakHoursChart.hourRange(activeIndex))
                                .font(.title2.bold())
                                .monospacedDigit()
                            Text(isShowingSelection
                                 ? (isCurrentWeek
                                    ? "\(formattedFocusTime(activeDuration, width: .narrow)) this week"
                                    : "\(formattedFocusTime(activeDuration, width: .narrow)) total")
                                 : (isCurrentWeek
                                    ? "Peak hour · \(formattedFocusTime(peak, width: .narrow)) this week"
                                    : "Peak hour · \(formattedFocusTime(peak, width: .narrow))"))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)

                        Spacer(minLength: 8)

                        if isShowingSelection {
                            Button {
                                store.selectionFeedback()
                                selectedHour = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.body)
                                    .foregroundStyle(.secondary)
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Clear selection")
                            .padding(.top, -8)
                            .padding(.trailing, -8)
                        }
                    }

                    PeakHoursChart(
                        hours: hours,
                        peak: peak,
                        color: accentColor,
                        selectedHour: selectedHour,
                        onSelectHour: { hour in
                            store.selectionFeedback()
                            selectedHour = selectedHour == hour ? nil : hour
                        }
                    )
                    .frame(height: 148)
                } else {
                    Text(isCurrentWeek ? "No focus time yet this week." : "No focus time recorded for that week.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(18)
            .background(
                Color(uiColor: .secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
        }
        .onChange(of: rows.map(\.id)) {
            selectedHour = nil
        }
    }
}

struct PeakHoursChart: View {
    @Environment(\.colorScheme) private var colorScheme
    let hours: [TimeInterval]
    let peak: TimeInterval
    let color: Color
    var selectedHour: Int? = nil
    var onSelectHour: ((Int) -> Void)? = nil

    var body: some View {
        let divisor = peak >= 7200 ? 3600.0 : 60.0
        let keys = hours.indices.map(String.init)
        return Chart(hours.indices, id: \.self) { index in
            if selectedHour == index {
                RuleMark(x: .value("Hour", keys[index]))
                    .foregroundStyle(color.opacity(0.45))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .zIndex(-1)
                    .accessibilityHidden(true)
            }
            let isHighlighted = selectedHour != nil ? selectedHour == index : hours[index] == peak
            BarMark(x: .value("Hour", keys[index]), y: .value("Focus time", hours[index] / divisor),
                    width: .ratio(0.72))
                .foregroundStyle(isHighlighted ? color : color.opacity(0.42))
                .cornerRadius(3)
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
        .chartOverlay { proxy in
            if let onSelectHour {
                GeometryReader { geometry in
                    if let plot = proxy.plotFrame {
                        let frame = geometry[plot]
                        Color.clear.contentShape(Rectangle())
                            .onTapGesture { point in
                                guard frame.contains(point),
                                      let key: String = proxy.value(atX: point.x - frame.minX),
                                      let hour = Int(key), hours.indices.contains(hour) else { return }
                                onSelectHour(hour)
                            }
                    }
                }
            }
        }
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

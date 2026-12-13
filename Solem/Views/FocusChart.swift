import Charts
import SwiftUI

struct FocusChart: View {
    @Environment(\.calendar) private var calendar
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
        Binding(get: { period }, set: { selectedPeriod = $0 })
    }

    var body: some View {
        TimelineView(.everyMinute) { context in
            let date = anchor ?? context.date
            let report = FocusReport(history: history, period: period, date: date, calendar: calendar)
            let selected = report.buckets.first { $0.interval == selectedInterval }
            let summary = selected ?? report.total
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Picker("Time range", selection: periodSelection) {
                        ForEach(FocusPeriod.allCases.filter { allowsAdvancedStats || !$0.isAdvanced }, id: \.self) { period in
                            Text(period.rawValue).tag(period)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedPeriod) {
                        if let selectedInterval { anchor = min(selectedInterval.start, context.date) }
                        selectedInterval = nil
                    }
                    if !allowsAdvancedStats {
                        Button {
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
                    Text(summary.count == 1 ? "1 session" : "\(summary.count) sessions")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                bars(report.buckets, selected: selected)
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
            Button("Previous \(period.rawValue)", systemImage: "chevron.left") {
                anchor = interval.start.addingTimeInterval(-1)
                selectedInterval = nil
            }
            .disabled(!history.sessions.contains { $0.start < interval.start })
            Button {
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
            Button("Next \(period.rawValue)", systemImage: "chevron.right") {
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

    private func bars(_ buckets: [FocusBucket], selected: FocusBucket?) -> some View {
        let hours = buckets.contains { $0.duration >= 7200 }
        let divisor = hours ? 3600.0 : 60.0
        let peak = buckets.map(\.duration).max() ?? 0
        let step = period == .week ? 1 : (period == .year ? 3 : 6)
        return Chart(buckets.indices, id: \.self) { index in
            let bucket = buckets[index]
            BarMark(x: .value("Period", String(index)),
                    y: .value("Focus time", bucket.duration / divisor),
                    width: .ratio(0.62))
                .cornerRadius(5)
                .foregroundStyle((bucket.theme ?? .amberSun).accent.gradient)
                .opacity(selected == nil || selected?.id == bucket.id ? 1 : 0.32)
                .accessibilityLabel(bucketLabel(bucket.interval))
                .accessibilityValue("\(formattedFocusTime(bucket.duration)), \(bucket.count) completed")
        }
        .chartYScale(domain: 0...max(1, peak * 1.1 / divisor))
        .chartXScale(range: .plotDimension(startPadding: period == .day ? 12 : 0, endPadding: 0))
        .chartXAxis {
            // Charts can emit a mark for every category even with a sparse values list.
            AxisMarks(values: buckets.indices.map(String.init)) { value in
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
                    AxisValueLabel { Text(number.formatted() + (hours ? "h" : "m")) }
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .frame(height: 178)
        .chartGesture { proxy in
            SpatialTapGesture().onEnded { tap in
                guard let key: String = proxy.value(atX: tap.location.x),
                      let index = Int(key), buckets.indices.contains(index) else { return }
                let interval = buckets[index].interval
                selectedInterval = interval == selectedInterval ? nil : interval
            }
        }
    }

}

private extension FocusPeriod {
    var isAdvanced: Bool { self == .month || self == .year }
}

import SwiftUI

enum FocusExitPrompt: Identifiable {
    enum Kind: Hashable { case giveUp, minimum }

    case giveUp(title: String, message: String)
    case minimum

    var id: Kind {
        switch self {
        case .giveUp: return .giveUp
        case .minimum: return .minimum
        }
    }

    static func giveUp(for store: TimerStore, at date: Date = .now) -> Self {
        // Capture the copy when the confirmation opens so the buttons stay put.
        if let start = store.countUpStart {
            let elapsed = max(0, Int(date.timeIntervalSince(start)))
            if elapsed >= 60 {
                let minutes = elapsed / 60
                let time = minutes == 1 ? "one minute" : "\(minutes) minutes"
                return .giveUp(title: "Remember why you started.", message: "You’re \(time) in. Let’s keep going.")
            }
        } else if let plan = store.intervalPlan, plan.canSkip {
            return .giveUp(title: "A break is coming up.",
                           message: "Keep going until the end of this focus interval.")
        } else if let fraction = store.remainingFraction {
            if fraction <= 0.2 || store.remaining <= 60 {
                let minutes = Int(ceil(store.remaining / 60))
                let time = minutes > 1 ? "Just \(minutes) minutes left." : "Less than a minute to go."
                return .giveUp(title: "You’re almost there.", message: "\(time) Let’s finish strong.")
            }
            if fraction <= 0.5 {
                return .giveUp(title: "You’re halfway there.", message: "Let’s finish what you started.")
            }
            if fraction <= 0.8 {
                return .giveUp(title: "Remember why you started.", message: "You’ve found your rhythm. Let’s keep going.")
            }
        }
        return .giveUp(title: "You’ve already started.", message: "That’s the hardest part. Let’s keep going.")
    }
}

extension View {
    @ViewBuilder
    func focusSource(_ prompt: FocusExitPrompt.Kind, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18, *) {
            matchedTransitionSource(id: prompt, in: namespace)
        } else {
            self
        }
    }

    @ViewBuilder
    func focusZoom(from prompt: FocusExitPrompt.Kind, in namespace: Namespace.ID, enabled: Bool) -> some View {
        if #available(iOS 18, *), enabled {
            navigationTransition(.zoom(sourceID: prompt, in: namespace))
        } else {
            self
        }
    }
}

struct FocusExitSheet: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorScheme) private var scheme
    let prompt: FocusExitPrompt
    let availableHeight: CGFloat

    private var destructiveColor: Color {
        let traits = UITraitCollection {
            $0.userInterfaceStyle = scheme == .dark ? .dark : .light
            $0.accessibilityContrast = .high
        }
        let red = Color(uiColor: UIColor.systemRed.resolvedColor(with: traits))
        if #available(iOS 26.0, *) {
            // The short sheet picks up the colors of the scene behind it.
            return red.mix(with: Color(uiColor: .label), by: 0.5)
        }
        return red
    }

    var body: some View {
        Group {
            switch prompt {
            case let .giveUp(title, message):
                scrollableContent((title, message))
            case .minimum:
                TimelineView(.periodic(from: .now, by: 1)) { tick in
                    scrollableContent(minimumMessage(at: tick.date))
                }
            }
        }
        .foregroundStyle(Color(uiColor: .label))
        .presentationDetents(typeSize > .xLarge ? [.large] : [.height(min(328, max(200, availableHeight - 12)))])
        .presentationDragIndicator(.visible)
    }

    private func scrollableContent(_ message: (String, String)) -> some View {
        ViewThatFits(in: .vertical) {
            content(message)
            ScrollView { content(message) }
        }
    }

    private func content(_ message: (String, String)) -> some View {
        VStack(spacing: 0) {
            ThemeOrb(theme: store.effectiveTheme, size: 54)
                .accessibilityHidden(true)
                .padding(.bottom, 17)
            Text(message.0)
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            Text(message.1)
                .font(.body)
                .foregroundStyle(Color(uiColor: .label).opacity(0.78))
                .padding(.top, 6)
                .padding(.bottom, 22)
            Button { dismiss() } label: {
                Text("Keep Focusing")
                    .font(.headline)
                    .foregroundStyle(scheme == .dark ? Color.black : .white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(scheme == .dark ? Color.white : .black, in: Capsule())
            }
            Button(role: .destructive) {
                dismiss()
                store.giveUp()
            } label: {
                Text("Give Up")
                    .frame(minWidth: 100, minHeight: 50)
                    .contentShape(Rectangle())
            }
            .font(.body.weight(.medium))
            .foregroundStyle(destructiveColor)
            Text("Giving up discards this session.")
                .font(.footnote)
                .foregroundStyle(Color(uiColor: .label).opacity(0.7))
        }
        .buttonStyle(.plain)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: 380)
        .padding(.horizontal, 26)
        .padding(.top, 24)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity)
    }

    private func minimumMessage(at date: Date) -> (String, String) {
        let minimum = PomodoroSettings.minimumFocusMinutes
        if let start = store.countUpStart, date.timeIntervalSince(start) >= Double(minimum * 60) {
            return ("You made it", "You can finish now with the checkmark, or keep going.")
        }
        return ("Stay with it", "Keep going for \(minimum) minutes in total to make this session count.")
    }
}

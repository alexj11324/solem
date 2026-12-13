import SwiftUI

enum FocusExitPrompt: String, Identifiable {
    case giveUp, minimum
    var id: Self { self }
}

extension View {
    @ViewBuilder
    func focusSource(_ prompt: FocusExitPrompt, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18, *) {
            matchedTransitionSource(id: prompt, in: namespace)
        } else {
            self
        }
    }

    @ViewBuilder
    func focusZoom(from prompt: FocusExitPrompt, in namespace: Namespace.ID, enabled: Bool) -> some View {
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

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { tick in
            let message = encouragement(at: tick.date)
            ViewThatFits(in: .vertical) {
                content(message)
                ScrollView { content(message) }
            }
            .foregroundStyle(Color(uiColor: .label))
            .presentationDetents(typeSize > .xLarge ? [.large] : [.height(min(328, max(200, availableHeight - 12)))])
            .presentationDragIndicator(.visible)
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
            .foregroundStyle(.red)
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

    private func encouragement(at date: Date) -> (String, String) {
        if let start = store.countUpStart {
            let elapsed = max(0, Int(date.timeIntervalSince(start)))
            let minimum = PomodoroSettings.minimumFocusMinutes
            if prompt == .minimum {
                if elapsed < minimum * 60 {
                    return ("Stay with it", "Keep going for \(minimum) minutes in total to make this session count.")
                }
                return ("You made it", "You can finish now with the checkmark, or keep going.")
            }
            if elapsed >= 60 {
                let minutes = elapsed / 60
                let time = minutes == 1 ? "one minute" : "\(minutes) minutes"
                return ("Remember why you started.", "You’re \(time) in. Let’s keep going.")
            }
        } else if let fraction = store.remainingFraction {
            if fraction <= 0.2 || store.remaining <= 60 {
                let minutes = Int(ceil(store.remaining / 60))
                let time = minutes > 1 ? "Just \(minutes) minutes left." : "Less than a minute to go."
                return ("You’re almost there.", "\(time) Let’s finish strong.")
            }
            if fraction <= 0.5 {
                return ("You’re halfway there.", "Let’s finish what you started.")
            }
            if fraction <= 0.8 {
                return ("Remember why you started.", "You’ve found your rhythm. Let’s keep going.")
            }
        }
        return ("You’ve already started.", "That’s the hardest part. Let’s keep going.")
    }
}

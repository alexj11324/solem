import AVFoundation
import Foundation

@MainActor
final class FocusSoundPlayer: ObservableObject {
    static let shared = FocusSoundPlayer()

    private static let volumeScaleKey = "solem.soundscape.volumeScale"

    @Published var volumeScale: Float = 0.85 {
        didSet {
            let clamped = min(1.0, max(0.1, volumeScale))
            if clamped != volumeScale {
                volumeScale = clamped
                return
            }
            UserDefaults.standard.set(clamped, forKey: Self.volumeScaleKey)
            guard let player, player.isPlaying, currentSoundscape != .off else { return }
            player.setVolume(currentSoundscape.defaultVolume * clamped, fadeDuration: 0.12)
        }
    }

    private var player: AVAudioPlayer?
    private var chimePlayer: AVAudioPlayer?
    private var currentSoundscape: FocusSoundscape = .off
    private var activeSoundscape: FocusSoundscape = .off
    private var isFocusingActive = false
    private var previewTask: Task<Void, Never>?
    private var stopTask: Task<Void, Never>?

    private init() {
        if UserDefaults.standard.object(forKey: Self.volumeScaleKey) != nil {
            let saved = UserDefaults.standard.float(forKey: Self.volumeScaleKey)
            volumeScale = min(1.0, max(0.1, saved))
        }

        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            guard let info = notification.userInfo,
                  let typeValue = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeValue) else { return }
            let optionsValue = info[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
            Task { @MainActor [weak self] in
                switch type {
                case .began:
                    self?.handleAudioInterruptionBegan()
                case .ended:
                    if options.contains(.shouldResume) {
                        self?.handleAudioInterruptionEnded()
                    }
                @unknown default:
                    break
                }
            }
        }
    }

    private func handleAudioInterruptionBegan() {
        previewTask?.cancel()
        previewTask = nil
        stopTask?.cancel()
        stopTask = nil
        player?.pause()
    }

    private func handleAudioInterruptionEnded() {
        guard isFocusingActive, activeSoundscape != .off else { return }
        configureAudioSession(for: activeSoundscape)
        if let player {
            player.volume = 0
            player.play()
            player.setVolume(activeSoundscape.defaultVolume * volumeScale, fadeDuration: 0.65)
        } else {
            startLooping(activeSoundscape, fadeDuration: 0.65)
        }
    }

    /// Sync playback with active focus state. Plays continuously while focusing, fades out when paused or idle.
    func sync(soundscape: FocusSoundscape, isFocusing: Bool) {
        isFocusingActive = isFocusing
        activeSoundscape = isFocusing ? soundscape : .off
        previewTask?.cancel()
        previewTask = nil

        guard isFocusing, soundscape != .off else {
            fadeOutAndStop(duration: 0.55)
            return
        }
        startLooping(soundscape, fadeDuration: 0.65)
    }

    /// Briefly audition a soundscape when the user swipes while idle (not actively focusing).
    func audition(_ soundscape: FocusSoundscape, isFocusing: Bool) {
        if isFocusing {
            isFocusingActive = true
            activeSoundscape = soundscape
        }
        previewTask?.cancel()
        previewTask = nil

        guard soundscape != .off else {
            fadeOutAndStop(duration: 0.35)
            return
        }

        startLooping(soundscape, fadeDuration: 0.35)

        // If the timer isn't running yet, gently fade out the audition after 5 seconds.
        if !isFocusing {
            previewTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(5))
                guard !Task.isCancelled else { return }
                self?.fadeOutAndStop(duration: 0.9)
            }
        }
    }

    private func startLooping(_ soundscape: FocusSoundscape, fadeDuration: TimeInterval) {
        stopTask?.cancel()
        stopTask = nil

        if currentSoundscape == soundscape, let player, player.isPlaying {
            player.setVolume(soundscape.defaultVolume * volumeScale, fadeDuration: fadeDuration)
            return
        }

        guard let resourceName = soundscape.resourceName,
              let url = Bundle.main.url(forResource: resourceName, withExtension: "m4a") else {
            fadeOutAndStop(duration: 0.3)
            return
        }

        configureAudioSession(for: soundscape)

        do {
            let nextPlayer = try AVAudioPlayer(contentsOf: url)
            nextPlayer.numberOfLoops = -1
            nextPlayer.volume = 0
            nextPlayer.prepareToPlay()

            // Fade out previous player cleanly while crossfading into the new track.
            if let oldPlayer = player, oldPlayer.isPlaying {
                oldPlayer.setVolume(0, fadeDuration: 0.35)
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(380))
                    oldPlayer.stop()
                }
            }

            nextPlayer.play()
            nextPlayer.setVolume(soundscape.defaultVolume * volumeScale, fadeDuration: fadeDuration)
            player = nextPlayer
            currentSoundscape = soundscape
        } catch {
            // Fail gracefully without interrupting timer UX.
        }
    }

    private func fadeOutAndStop(duration: TimeInterval) {
        stopTask?.cancel()
        guard let activePlayer = player, activePlayer.isPlaying else {
            player = nil
            currentSoundscape = .off
            return
        }
        activePlayer.setVolume(0, fadeDuration: duration)
        currentSoundscape = .off
        let delayMs = Int(duration * 1000) + 40
        stopTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(delayMs))
            guard !Task.isCancelled else { return }
            activePlayer.stop()
            if self?.player === activePlayer {
                self?.player = nil
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            }
        }
    }

    /// Plays a gentle resonant chime when a focus session or break completes in the foreground.
    func playCompletionChime(for finishedMode: TimerMode) {
        let resource = finishedMode == .focus ? "chime-focus-end" : "chime-break-end"
        guard let url = Bundle.main.url(forResource: resource, withExtension: "caf") else { return }

        // If no ambient soundscape is playing, mix politely so we don't interrupt Apple Music or other audio.
        if player == nil || player?.isPlaying == false {
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers, .duckOthers])
            try? session.setActive(true)
        }

        do {
            let next = try AVAudioPlayer(contentsOf: url)
            next.volume = 0.85
            next.prepareToPlay()
            next.play()
            chimePlayer = next
        } catch {
            // Fail gracefully without interrupting timer UX.
        }
    }

    private func configureAudioSession(for soundscape: FocusSoundscape) {
        let session = AVAudioSession.sharedInstance()
        // Always claim exclusive playback so only one audio source plays at a time.
        try? session.setCategory(.playback, mode: .default, options: [])
        try? session.setActive(true)
    }
}

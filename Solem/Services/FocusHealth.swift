import Combine
import Foundation
import HealthKit

@MainActor
final class FocusHealth: ObservableObject {
    @Published private(set) var isEnabled = false
    @Published private(set) var isAvailable = HKHealthStore.isHealthDataAvailable()
    @Published private(set) var isRequesting = false
    @Published private(set) var status = String(localized: "Off")

    private let store = HKHealthStore()
    private let mindful = HKCategoryType(.mindfulSession)
    private var state = LocalState()
    private var loaded = false
    private var needsSave = false
    private var writing = false

    init() { refresh() }

    func activate() {
        guard !isRequesting else { return }
        refresh()
        drain()
    }

    // Called by Settings or Onboarding. Awaits the permission sheet cleanly without deadlocking.
    func enableForOnboarding() async {
        guard !isRequesting else { return }
        refresh()
        guard loaded, !isEnabled, isAvailable, !needsSave else { return }
        let account = ICloudFiles.currentAccount
        isRequesting = true
        status = String(localized: "Checking access…")
        defer { isRequesting = false }
        do {
            if store.authorizationStatus(for: mindful) == .notDetermined {
                try await store.requestAuthorization(toShare: [mindful], read: [])
            }
            guard store.authorizationStatus(for: mindful) == .sharingAuthorized else {
                status = String(localized: "Allow Mindful Minutes in Health.")
                return
            }
            guard Self.matchesCurrentAccount(account) else {
                status = String(localized: "Apple Account changed. Turn it on again.")
                return
            }
            state = LocalState(enabledAt: .now, account: account)
            guard persist() else { return }
            isEnabled = true
            status = String(localized: "On")
        } catch {
            status = String(localized: "Couldn’t request Health access.")
        }
    }

    // Called only by the Settings switch. Returning from the permission sheet
    // means the request finished, not that Health authorized a write.
    func setEnabled(_ enabled: Bool) {
        guard !isRequesting else { return }
        if !enabled {
            disable(String(localized: "Off"))
            return
        }
        refresh()
        guard loaded, !isEnabled, isAvailable, !needsSave else { return }
        let account = ICloudFiles.currentAccount
        isRequesting = true
        status = String(localized: "Checking access…")
        Task {
            defer { isRequesting = false }
            do {
                if store.authorizationStatus(for: mindful) == .notDetermined {
                    try await store.requestAuthorization(toShare: [mindful], read: [])
                }
                guard store.authorizationStatus(for: mindful) == .sharingAuthorized else {
                    status = String(localized: "Allow Mindful Minutes in Health.")
                    return
                }
                guard Self.matchesCurrentAccount(account) else {
                    status = String(localized: "Apple Account changed. Turn it on again.")
                    return
                }
                state = LocalState(enabledAt: .now, account: account)
                guard persist() else { return }
                isEnabled = true
                status = String(localized: "On")
            } catch {
                status = String(localized: "Couldn’t request Health access.")
            }
        }
    }

    // Only the local timer's completion callback supplies sessions. Never
    // enumerate the library, which can contain work imported from other devices.
    func record(_ session: FocusSession) {
        guard !isRequesting else { return }
        refresh()
        guard isEnabled, let start = state.enabledAt, let entry = Entry(session, since: start),
              !state.pending.contains(where: { $0.key == entry.key }) else { return }
        state.pending.append(entry)
        if persist() { drain() }
    }

    private func refresh() {
        isAvailable = HKHealthStore.isHealthDataAvailable()
        guard isAvailable else {
            isEnabled = false
            status = String(localized: "Apple Health isn’t available on this device.")
            return
        }
        if !loaded {
            do {
                state = try LocalState.load()
                loaded = true
            } catch {
                status = String(localized: "Couldn’t load Health settings on this device.")
                return
            }
        }
        if needsSave && !persist() { return }
        guard state.enabledAt != nil else {
            isEnabled = false
            status = store.authorizationStatus(for: mindful) == .sharingDenied
                ? String(localized: "Allow Mindful Minutes in Health.")
                : String(localized: "Off")
            return
        }
        guard Self.matchesCurrentAccount(state.account) else {
            isEnabled = false
            status = String(localized: "Apple Account changed. Turn it on again.")
            return
        }
        guard store.authorizationStatus(for: mindful) == .sharingAuthorized else {
            disable(String(localized: "Allow Mindful Minutes in Health."))
            return
        }
        isEnabled = true
        status = state.pending.isEmpty ? String(localized: "On") : String(localized: "Saving…")
    }

    private static func matchesCurrentAccount(_ account: Data?) -> Bool {
        let current = ICloudFiles.currentAccount
        if let account, let current { return ICloudFiles.sameAccount(account, current) }
        return account == nil && current == nil
    }

    private func disable(_ message: String) {
        isEnabled = false
        state = LocalState()
        if persist() { status = message }
    }

    private func persist() -> Bool {
        do {
            try state.save()
            needsSave = false
            return true
        } catch {
            needsSave = true
            isEnabled = false
            status = String(localized: "Couldn’t save on this device.")
            return false
        }
    }

    private func drain() {
        guard isEnabled, !writing, !state.pending.isEmpty else { return }
        writing = true
        Task {
            defer { writing = false }
            while let entry = state.pending.first {
                refresh()
                guard isEnabled else { return }
                do {
                    let samples = entry.windows.enumerated().map { index, window in
                        HKCategorySample(type: mindful, value: HKCategoryValue.notApplicable.rawValue,
                                         start: window.start, end: window.end, metadata: [
                                            HKMetadataKeySyncIdentifier: "com.alexjiang.Solem.focus.\(entry.key).\(index)",
                                            HKMetadataKeySyncVersion: NSNumber(value: 1)
                                         ])
                    }
                    try await store.save(samples)
                } catch {
                    guard state.pending.first?.key == entry.key else { continue }
                    refresh()
                    if isEnabled { status = String(localized: "Will retry when you reopen Solem.") }
                    return
                }
                // Turning the switch off while Health is saving clears the queue.
                guard state.pending.first?.key == entry.key else { continue }
                state.pending.removeFirst()
                guard persist() else { return }
            }
            if isEnabled { status = String(localized: "On") }
        }
    }

    private struct Entry: Codable {
        let key: String
        let windows: [DateInterval]

        init?(_ session: FocusSession, since enabledAt: Date) {
            guard session.end > enabledAt, session.end <= .now, session.duration.isFinite,
                  session.duration > 0 else { return nil }
            let periods = session.focusIntervals ?? [
                DateInterval(start: session.end.addingTimeInterval(-session.duration), end: session.end)
            ]
            var result: [DateInterval] = []
            var cursor = max(enabledAt, session.startedAt ?? .distantPast)
            var remaining = session.duration
            for period in periods.sorted(by: { $0.start < $1.start }) where remaining > 0 {
                let start = max(cursor, period.start)
                let end = min(session.end, period.end, start.addingTimeInterval(remaining))
                guard start < end else { continue }
                let window = DateInterval(start: start, end: end)
                result.append(window)
                remaining -= window.duration
                cursor = end
            }
            guard !result.isEmpty else { return nil }
            key = session.id
            windows = result
        }
    }

    // No settings or pending Health data enter TimerArchive or FocusLibrary.
    private struct LocalState: Codable {
        var enabledAt: Date?
        var account: Data?
        var pending: [Entry] = []

        private static let directory = URL.applicationSupportDirectory.appending(path: "LocalHealth", directoryHint: .isDirectory)
        private static var url: URL { directory.appending(path: "mindful.json") }

        static func load() throws -> Self {
            do {
                return try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
            } catch let error as CocoaError where [.fileReadNoSuchFile, .fileNoSuchFile].contains(error.code) {
                return Self()
            }
        }

        func save() throws {
            var directory = Self.directory
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            var flags = URLResourceValues()
            flags.isExcludedFromBackup = true
            try directory.setResourceValues(flags)
            try JSONEncoder().encode(self).write(to: Self.url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }
}

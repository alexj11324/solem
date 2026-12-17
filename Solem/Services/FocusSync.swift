import Combine
import Foundation

@MainActor
final class FocusSync: ObservableObject {
    @Published private(set) var isEnabled: Bool
    @Published private(set) var status = String(localized: "Checking…")
    @Published private(set) var canRetry = false
    @Published private(set) var canResume = false

    private static let enabledKey = "solem.focusSync.enabled"
    private static let accountPauseKey = "solem.focusSync.accountChanged"
    private let store: TimerStore
    private let codec = DispatchQueue(label: "com.alexjiang.Solem.FocusSync", qos: .utility)
    private var files: ICloudFiles?
    private var installationID: UUID?
    private var account: Data?
    private var generation = UUID()
    private var ready = false
    private var imports = 0
    private var dirty = false
    private var initial: FocusLibrary?
    private var saved: FocusLibrary?
    private var writing: FocusLibrary?

    init(store: TimerStore) {
        self.store = store
        let defaults = UserDefaults.standard
        if let explicitChoice = defaults.object(forKey: Self.enabledKey) as? Bool {
            isEnabled = explicitChoice
        } else {
            // Keep sync on for installations that already used it. A new installation
            // stays local until the user opts in; persist before any account binding.
            let previouslyConnected = store.cloudAccount != nil
            isEnabled = previouslyConnected
            defaults.set(previouslyConnected, forKey: Self.enabledKey)
        }
        if !isEnabled {
            status = String(localized: "Off")
            // Restoring an expired timer can save the first session before we subscribe.
            if store.cloudAccount == nil, !store.history.sessions.isEmpty, let current = ICloudFiles.currentAccount {
                _ = store.bindCloudAccount(current)
            }
        }
        store.onLibraryChange = { [weak self] in
            guard let self else { return }
            // Even with sync off, remember edits made under another account so
            // enabling sync later cannot silently upload them to the original one.
            if let current = ICloudFiles.currentAccount {
                if self.pauseIfAccountChanged(current) { return }
                if !self.isEnabled, self.store.cloudAccount == nil {
                    // Only an actual edit binds a previously unbound local archive.
                    _ = self.store.bindCloudAccount(current)
                }
            }
            guard self.isEnabled, self.account != nil else { return }
            guard self.store.historyError == nil else { self.stop(String(localized: "Couldn’t save on this device."), canRetry: true); return }
            self.dirty = true
            self.flush()
        }
    }

    func setEnabled(_ enabled: Bool) {
        guard enabled != isEnabled else { return }
        UserDefaults.standard.set(enabled, forKey: Self.enabledKey)
        isEnabled = enabled
        if enabled {
            activate()
        } else {
            stop(String(localized: "Off"))
            files = nil // Release the account observer as well as the stopped query.
        }
    }

    func activate() {
        activate(resuming: false)
    }

    func deactivate() {
        stop(String(localized: "Off"))
        files = nil
    }

    func resumeAfterAccountChange() {
        guard canResume else { return }
        activate(resuming: true)
    }

    private func pauseIfAccountChanged(_ current: Data) -> Bool {
        guard let bound = store.cloudAccount, !ICloudFiles.sameAccount(bound, current) else { return false }
        // All local edits share one archive. Returning to the original account
        // must not silently upload edits made while another account was active.
        UserDefaults.standard.set(true, forKey: Self.accountPauseKey)
        if isEnabled { stop(String(localized: "Paused. Switch back to your original Apple Account.")) }
        return true
    }

    private func activate(resuming: Bool) {
        guard isEnabled else {
            // A restored timer can finish before onLibraryChange is installed.
            if store.cloudAccount != nil, let current = ICloudFiles.currentAccount {
                _ = pauseIfAccountChanged(current)
            }
            return
        }
        if files == nil {
            do {
                let id = try Self.loadInstallationID()
                installationID = id
                files = ICloudFiles(installationID: id) { [weak self] in self?.receive($0) }
            } catch {
                stop(String(localized: "Couldn’t save on this device."), canRetry: true)
                return
            }
        }
        guard let current = ICloudFiles.currentAccount else { stop(String(localized: "iCloud Drive is unavailable."), canRetry: true); return }
        guard !pauseIfAccountChanged(current) else { return }
        if UserDefaults.standard.bool(forKey: Self.accountPauseKey) {
            guard store.cloudAccount != nil else { stop(String(localized: "Check your device storage."), canRetry: true); return }
            guard resuming else { stop(String(localized: "Paused after an account change."), canResume: true); return }
            UserDefaults.standard.removeObject(forKey: Self.accountPauseKey)
        }
        guard store.bindCloudAccount(current) else { stop(String(localized: "Check your device storage."), canRetry: true); return }
        if let account, ICloudFiles.sameAccount(account, current) {
            files?.refresh()
            return
        }
        stop(String(localized: "Syncing…"))
        account = current
        initial = store.focusLibrary
        files?.start(account: current)
    }

    private func stop(_ message: String, canRetry: Bool = false, canResume: Bool = false) {
        files?.stop()
        generation = UUID()
        account = nil
        ready = false
        imports = 0
        dirty = false
        initial = nil
        saved = nil
        writing = nil
        self.canRetry = canRetry
        self.canResume = canResume
        status = message
    }

    private func receive(_ event: ICloudFiles.Event) {
        guard isEnabled else { return }
        switch event {
        case .accountChanged:
            stop(String(localized: "Checking…"))
            activate()
        case .failed:
            stop(String(localized: "Couldn’t sync."), canRetry: true)
        case .snapshot(_, let sender, let data):
            imports += 1
            convert({ try JSONDecoder().decode(FocusLibrary.self, from: data) }) { sync, incoming in
                try sync.store.mergeLibrary(incoming)
                if sender == sync.installationID { sync.saved = incoming }
                sync.imports -= 1
                sync.flush()
            }
        case .ready:
            ready = true
            flush()
        case .saved:
            saved = writing
            writing = nil
            flush()
        }
    }

    // Only existing local records and explicit edits initiate a write. Receiving
    // another device's snapshot alone must never make the devices echo it back.
    private func flush() {
        guard let account, ready, imports == 0, writing == nil else { return }
        if let initial {
            let empty = FocusLibrary(history: FocusHistory(), tags: [], total: 0, preferences: FocusPreferences(.defaults))
            if initial != empty && initial != saved { dirty = true }
            self.initial = nil
        }
        guard dirty else { status = String(localized: "On"); return }
        guard let library = store.focusLibrary else { stop(String(localized: "Check your device storage."), canRetry: true); return }
        dirty = false
        guard library != saved else { status = String(localized: "On"); return }
        writing = library
        status = String(localized: "Syncing…")
        convert({ try JSONEncoder().encode(library) }) { sync, data in
            sync.files?.upload(data, account: account)
        }
    }

    // Preserve the order of incoming snapshots while the timer continues to run.
    // Account switches invalidate outstanding coding work as well as file access.
    private func convert<T: Sendable>(_ work: @escaping @Sendable () throws -> T,
                                      then: @escaping @MainActor @Sendable (FocusSync, T) throws -> Void) {
        let generation = generation
        codec.async { [weak self] in
            let result = Result(catching: work)
            DispatchQueue.main.async { [weak self] in
                guard let self, self.generation == generation, let account = self.account else { return }
                guard self.store.historyError == nil else { self.stop(String(localized: "Check your device storage."), canRetry: true); return }
                guard let bound = self.store.cloudAccount, ICloudFiles.sameAccount(bound, account) else {
                    self.activate()
                    return
                }
                do {
                    try then(self, result.get())
                } catch {
                    self.stop(self.store.historyError == nil ? String(localized: "Couldn’t sync.") : String(localized: "Check your device storage."), canRetry: true)
                }
            }
        }
    }

    private static func loadInstallationID() throws -> UUID {
        var directory = URL.applicationSupportDirectory.appending(path: "LocalIdentity", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try directory.setResourceValues(flags)
        let url = directory.appending(path: "installation")
        if FileManager.default.fileExists(atPath: url.path) {
            let text = try String(contentsOf: url, encoding: .utf8)
            guard let id = UUID(uuidString: text) else { throw CocoaError(.fileReadCorruptFile) }
            return id
        }
        let id = UUID()
        try Data(id.uuidString.utf8).write(to: url, options: .atomic)
        return id
    }
}

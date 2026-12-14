import Foundation

// Only completed work and user preferences cross devices. The running timer,
// selected tag, permissions and purchase state always belong to this device.
struct FocusLibrary: Codable, Equatable {
    private(set) var version = 1
    var sessions: [FocusSession]
    var tags: [FocusTag]
    var earlierCount: Int
    var preferences: FocusPreferences

    // An imported backup can contain the same legacy history on two devices.
    // Stamp the original identity before recomputing the lifetime numbers.
    init(history: FocusHistory, tags: [FocusTag], total: Int, preferences: FocusPreferences) {
        sessions = history.sessions.map { session in
            var value = session
            value.syncID = session.id
            return value
        }
        self.tags = tags.enumerated().map { index, tag in
            var value = tag
            if value.createdAt == nil { value.createdAt = Date(timeIntervalSinceReferenceDate: Double(index)) }
            return value
        }
        earlierCount = max(0, total - sessions.count)
        self.preferences = preferences
    }

    var total: Int { earlierCount + sessions.count }

    // Only re-tagging changes a completed session. A tag's name and its archive
    // state may change independently while two devices are offline.
    func merging(_ other: Self) throws -> Self {
        guard other.version == version, other.earlierCount >= 0,
              other.tags.allSatisfy({ !$0.isBuiltIn && !$0.id.isEmpty && (1...40).contains($0.name.count) }),
              other.sessions.allSatisfy({ session in
                  session.duration.isFinite && session.duration >= 0 && session.syncID?.isEmpty == false &&
                      session.start >= Date.distantPast && session.end <= Date.distantFuture &&
                      session.start <= session.end && (-1_000_000...1_000_000).contains(session.focusDay ?? 0)
              }),
              other.preferences.isValid else { throw CocoaError(.fileReadCorruptFile) }
        var result = self
        result.earlierCount = max(earlierCount, other.earlierCount)
        var byKey = Dictionary(sessions.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for session in other.sessions {
            if var old = byKey[session.id] {
                let current = (old.tagChangedAt ?? .distantPast, old.tagID ?? "")
                let incoming = (session.tagChangedAt ?? .distantPast, session.tagID ?? "")
                if incoming > current {
                    old.tagID = session.tagID
                    old.tagChangedAt = session.tagChangedAt
                }
                // Two restores of a legacy backup can infer different local days.
                old.focusDay = [old.focusDay, session.focusDay].compactMap { $0 }.min()
                byKey[session.id] = old
            } else {
                byKey[session.id] = session
            }
        }
        guard result.earlierCount < Int.max - byKey.count else { throw CocoaError(.fileReadCorruptFile) }
        result.sessions = byKey.values.sorted(by: FocusSession.startedEarlier)
        for index in result.sessions.indices {
            result.sessions[index].number = result.earlierCount + index + 1
        }

        var byID = Dictionary(tags.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        for tag in other.tags {
            guard var value = byID[tag.id] else { byID[tag.id] = tag; continue }
            if (tag.renamedAt ?? .distantPast, tag.name) > (value.renamedAt ?? .distantPast, value.name) {
                value.name = tag.name
                value.renamedAt = tag.renamedAt
            }
            if (tag.archiveChangedAt ?? .distantPast, tag.isArchived ? 1 : 0) >
                (value.archiveChangedAt ?? .distantPast, value.isArchived ? 1 : 0) {
                value.isArchived = tag.isArchived
                value.archiveChangedAt = tag.archiveChangedAt
            }
            value.createdAt = min(value.createdAt ?? .distantPast, tag.createdAt ?? .distantPast)
            byID[tag.id] = value
        }
        result.tags = byID.values.sorted { ($0.createdAt ?? .distantPast, $0.id) < ($1.createdAt ?? .distantPast, $1.id) }
        result.preferences.merge(other.preferences)
        return result
    }
}

// Track edits separately so that choosing a theme on iPad can't reset a
// break duration changed on iPhone. Untouched defaults never win an import.
struct FocusPreferences: Codable, Equatable {
    var value: FocusSettings
    private var edits: [String: Date] = [:]

    init(_ settings: FocusSettings) {
        value = .defaults
        update(settings, at: Date(timeIntervalSinceReferenceDate: 0))
    }

    var isValid: Bool {
        (value.focusMinutes == FocusSettings.unlimited || FocusSettings.focusRange.contains(value.focusMinutes))
            && (1...60).contains(value.shortBreakMinutes) && (1...120).contains(value.longBreakMinutes)
            && (1...12).contains(value.sessionsBeforeLongBreak)
    }

    mutating func update(_ settings: FocusSettings, at date: Date = .now) {
        apply(settings, localEdit: date, remoteEdits: [:])
    }

    mutating func merge(_ other: Self) {
        apply(other.value, localEdit: nil, remoteEdits: other.edits)
    }

    private mutating func apply(_ incoming: FocusSettings, localEdit: Date?, remoteEdits: [String: Date]) {
        func field<T: Equatable>(_ name: String, _ key: WritableKeyPath<FocusSettings, T>) {
            let oldValue = value[keyPath: key]
            let newValue = incoming[keyPath: key]
            if let localEdit {
                guard oldValue != newValue else { return }
                edits[name] = localEdit
            } else {
                guard let change = remoteEdits[name] else { return }
                let saved = edits[name] ?? .distantPast
                guard change > saved || (change == saved && String(describing: newValue) > String(describing: oldValue))
                else { return }
                edits[name] = change
            }
            value[keyPath: key] = newValue
        }
        field("focus", \.focusMinutes)
        field("short", \.shortBreakMinutes)
        field("long", \.longBreakMinutes)
        field("cycle", \.sessionsBeforeLongBreak)
        field("sounds", \.soundAndHaptics)
        field("theme", \.theme)
        field("screen", \.keepScreenOnDuringFocus)
        field("soundscape", \.soundscape)
    }
}

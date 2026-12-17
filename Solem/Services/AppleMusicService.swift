import Foundation
import MusicKit
import SwiftUI

@MainActor
final class AppleMusicService: ObservableObject {
    static let shared = AppleMusicService()

    private static let curatedQueries: [String] = [
        "Classical Concentration",
        "Sound Therapy: Focus",
        "Pure Focus",
        "Piano Chill",
        "Ambient Chill",
        "Study Beats",
    ]

    @Published private(set) var authorizationStatus: MusicAuthorization.Status = MusicAuthorization.currentStatus
    @Published private(set) var canPlayCatalogContent = false
    @Published private(set) var curatedPlaylists: [Playlist] = []
    @Published private(set) var libraryPlaylists: [Playlist] = []
    @Published private(set) var selectedPlaylistID: MusicItemID?
    @Published private(set) var selectedPlaylistName: String?
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private static let playlistIDKey = "solem.appleMusic.playlistID"
    private static let playlistNameKey = "solem.appleMusic.playlistName"

    private var player: ApplicationMusicPlayer { ApplicationMusicPlayer.shared }
    private var hasUsedPlayer = false
    private var playbackTask: Task<Void, Never>?
    private var loadedQueuePlaylistID: MusicItemID?

    private init() {
        if let savedID = UserDefaults.standard.string(forKey: Self.playlistIDKey), !savedID.isEmpty {
            selectedPlaylistID = MusicItemID(savedID)
            selectedPlaylistName = UserDefaults.standard.string(forKey: Self.playlistNameKey)
        }
    }

    var isAuthorized: Bool {
        authorizationStatus == .authorized
    }

    var hasActivePlaylist: Bool {
        selectedPlaylistID != nil
    }

    func refreshAuthorizationStatus() {
        authorizationStatus = MusicAuthorization.currentStatus
    }

    func refreshIfAuthorized() async {
        refreshAuthorizationStatus()
        guard isAuthorized else { return }
        if !curatedPlaylists.isEmpty || !libraryPlaylists.isEmpty { return }
        await loadSubscriptionAndPlaylists()
    }

    func connect() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        let status = await MusicAuthorization.request()
        authorizationStatus = status
        guard status == .authorized else {
            isLoading = false
            return
        }
        await loadSubscriptionAndPlaylists()
    }

    private func loadSubscriptionAndPlaylists() async {
        isLoading = true
        errorMessage = nil
        do {
            let subscription = try await MusicSubscription.current
            canPlayCatalogContent = subscription.canPlayCatalogContent
        } catch {
            canPlayCatalogContent = false
        }

        async let library = fetchLibraryPlaylists()
        async let curated = canPlayCatalogContent ? fetchCuratedPlaylists() : []

        let (loadedLibrary, loadedCurated) = await (library, curated)
        libraryPlaylists = loadedLibrary
        curatedPlaylists = loadedCurated

        if loadedLibrary.isEmpty && loadedCurated.isEmpty && !canPlayCatalogContent {
            errorMessage = nil
        }
        isLoading = false
    }

    private func fetchLibraryPlaylists() async -> [Playlist] {
        do {
            var request = MusicLibraryRequest<Playlist>()
            request.limit = 40
            let response = try await request.response()
            return Array(response.items)
        } catch {
            return []
        }
    }

    private func fetchCuratedPlaylists() async -> [Playlist] {
        let queries = Self.curatedQueries
        return await withTaskGroup(of: (Int, Playlist?).self) { group in
            for (index, term) in queries.enumerated() {
                group.addTask {
                    do {
                        var request = MusicCatalogSearchRequest(term: term, types: [Playlist.self])
                        request.limit = 4
                        let response = try await request.response()
                        let preferred = response.playlists.first(where: {
                            ($0.curatorName ?? "").localizedCaseInsensitiveContains("Apple Music")
                        }) ?? response.playlists.first
                        return (index, preferred)
                    } catch {
                        return (index, nil)
                    }
                }
            }

            var indexed: [(Int, Playlist)] = []
            for await (index, playlist) in group {
                if let playlist {
                    indexed.append((index, playlist))
                }
            }
            indexed.sort { $0.0 < $1.0 }
            var seen = Set<MusicItemID>()
            return indexed.compactMap { _, playlist in
                seen.insert(playlist.id).inserted ? playlist : nil
            }
        }
    }

    func selectPlaylist(_ playlist: Playlist, auditionImmediately: Bool) {
        playbackTask?.cancel()
        playbackTask = nil

        selectedPlaylistID = playlist.id
        selectedPlaylistName = playlist.name
        UserDefaults.standard.set(playlist.id.rawValue, forKey: Self.playlistIDKey)
        UserDefaults.standard.set(playlist.name, forKey: Self.playlistNameKey)
        errorMessage = nil

        playbackTask = Task {
            do {
                let detailed = try await playlist.with([.tracks])
                guard !Task.isCancelled, selectedPlaylistID == playlist.id else { return }
                hasUsedPlayer = true
                if let tracks = detailed.tracks, !tracks.isEmpty {
                    player.queue = ApplicationMusicPlayer.Queue(for: tracks)
                } else {
                    player.queue = [playlist]
                }
                player.state.repeatMode = .all
                loadedQueuePlaylistID = playlist.id
                if auditionImmediately {
                    try await player.play()
                }
            } catch {
                guard !Task.isCancelled, selectedPlaylistID == playlist.id else { return }
                errorMessage = String(localized: "Couldn’t play “\(playlist.name)”.")
            }
        }
    }

    func clearSelection() {
        playbackTask?.cancel()
        playbackTask = nil
        selectedPlaylistID = nil
        selectedPlaylistName = nil
        loadedQueuePlaylistID = nil
        UserDefaults.standard.removeObject(forKey: Self.playlistIDKey)
        UserDefaults.standard.removeObject(forKey: Self.playlistNameKey)
        if isAuthorized && hasUsedPlayer {
            player.pause()
        }
    }

    func sync(isFocusing: Bool) {
        playbackTask?.cancel()
        playbackTask = nil

        guard isAuthorized else { return }

        if !isFocusing {
            if hasUsedPlayer {
                player.pause()
            }
            return
        }

        guard let playlistID = selectedPlaylistID else { return }

        if hasUsedPlayer && loadedQueuePlaylistID == playlistID && !player.queue.entries.isEmpty {
            if player.state.playbackStatus != .playing {
                playbackTask = Task {
                    try? await player.play()
                }
            }
            return
        }

        playbackTask = Task {
            let resolved = await resolvePlaylist(id: playlistID)
            guard let playlist = resolved, !Task.isCancelled, selectedPlaylistID == playlistID else { return }
            let detailed = (try? await playlist.with([.tracks])) ?? playlist
            guard !Task.isCancelled, selectedPlaylistID == playlistID else { return }
            hasUsedPlayer = true
            if let tracks = detailed.tracks, !tracks.isEmpty {
                player.queue = ApplicationMusicPlayer.Queue(for: tracks)
            } else {
                player.queue = [detailed]
            }
            player.state.repeatMode = .all
            loadedQueuePlaylistID = playlistID
            guard !Task.isCancelled, selectedPlaylistID == playlistID else { return }
            try? await player.play()
        }
    }

    private func resolvePlaylist(id: MusicItemID) async -> Playlist? {
        if let existing = curatedPlaylists.first(where: { $0.id == id })
            ?? libraryPlaylists.first(where: { $0.id == id }) {
            return existing
        }

        do {
            var libraryRequest = MusicLibraryRequest<Playlist>()
            libraryRequest.filter(matching: \.id, equalTo: id)
            let libraryResponse = try await libraryRequest.response()
            if let found = libraryResponse.items.first {
                return found
            }
        } catch {}

        do {
            let catalogRequest = MusicCatalogResourceRequest<Playlist>(matching: \.id, equalTo: id)
            let catalogResponse = try await catalogRequest.response()
            if let found = catalogResponse.items.first {
                return found
            }
        } catch {}

        return nil
    }
}

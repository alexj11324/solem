import MusicKit
import SwiftUI

struct FocusSoundSheet: View {
    private enum FilterTab: String, CaseIterable, Identifiable {
        case piano = "Piano & Music"
        case nature = "Nature"
        case appleMusic = "Apple Music"
        var id: String { rawValue }
        var title: LocalizedStringKey {
            switch self {
            case .piano: return "Piano & Music"
            case .nature: return "Nature"
            case .appleMusic: return "Apple Music"
            }
        }
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var store: TimerStore
    @ObservedObject private var soundPlayer = FocusSoundPlayer.shared
    @ObservedObject private var appleMusic = AppleMusicService.shared
    @State private var activeTab: FilterTab = .piano

    let isFocusing: Bool

    private var selected: FocusSoundscape { store.settings.soundscape }
    private var isSilent: Bool { selected == .off && !appleMusic.hasActivePlaylist }

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14),
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                categoryBar
                    .padding(.top, 4)
                    .padding(.bottom, 12)

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if activeTab == .piano {
                            soundGrid(FocusSoundscape.tracks(in: .music))
                        } else if activeTab == .nature {
                            soundGrid(FocusSoundscape.tracks(in: .nature))
                        } else {
                            appleMusicContent
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 28)
                }
            }
            .background(Color(uiColor: .systemBackground))
            .safeAreaInset(edge: .bottom) {
                bottomBar
            }
            .navigationTitle("Soundscape")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        store.tapFeedback()
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(uiColor: .systemBackground))
        .onAppear {
            if appleMusic.hasActivePlaylist {
                activeTab = .appleMusic
            } else if selected.category == .nature {
                activeTab = .nature
            } else {
                activeTab = .piano
            }
        }
        .task {
            await appleMusic.refreshIfAuthorized()
        }
        .onDisappear {
            soundPlayer.sync(soundscape: store.settings.soundscape, isFocusing: isFocusing)
            appleMusic.sync(isFocusing: isFocusing)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase != .active && !isFocusing {
                soundPlayer.sync(soundscape: store.settings.soundscape, isFocusing: false)
                appleMusic.sync(isFocusing: false)
            }
        }
    }

    private var categoryBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(FilterTab.allCases) { tab in
                    let isSelected = activeTab == tab
                    Button {
                        store.selectionFeedback()
                        withAnimation(.easeInOut(duration: 0.22)) {
                            activeTab = tab
                        }
                    } label: {
                        Text(tab.title)
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background(
                                Capsule().fill(isSelected ? Color.primary : Color(uiColor: .secondarySystemBackground))
                            )
                            .foregroundStyle(isSelected ? Color(uiColor: .systemBackground) : Color.primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
        }
    }

    private func soundGrid(_ tracks: [FocusSoundscape]) -> some View {
        LazyVGrid(columns: columns, spacing: 14) {
            ForEach(tracks) { track in
                soundCard(track)
            }
        }
    }

    private func soundCard(_ track: FocusSoundscape) -> some View {
        let isSelected = selected == track
        return Button {
            if isSelected {
                selectSilent()
                return
            }
            store.selectionFeedback()
            if appleMusic.hasActivePlaylist {
                appleMusic.clearSelection()
            }
            store.settings.soundscape = track
            soundPlayer.audition(track, isFocusing: isFocusing)
            if isFocusing { store.refreshLiveActivity() }
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                Color.clear
                    .aspectRatio(4.0 / 3.0, contentMode: .fit)
                    .overlay {
                        if let cover = SoundCoverCache.image(for: track) {
                            Image(uiImage: cover)
                                .resizable()
                                .scaledToFill()
                        } else {
                            LinearGradient(
                                colors: track.cardColors,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        }
                    }
                    .clipped()
                    .overlay(alignment: .topTrailing) {
                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title3)
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.45), radius: 4, y: 1)
                                .padding(9)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 19, style: .continuous)
                                .strokeBorder(Color.primary, lineWidth: 2)
                                .padding(-3)
                        }
                    }

                Text(track.displayName)
                    .font(.subheadline.weight(isSelected ? .semibold : .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .padding(.top, 8)

                Text(track.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.top, 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var appleMusicContent: some View {
        if !appleMusic.isAuthorized {
            let isDenied = appleMusic.authorizationStatus == .denied || appleMusic.authorizationStatus == .restricted
            VStack(spacing: 14) {
                AppleMusicIcon(size: 52)
                    .padding(.top, 12)
                Text(isDenied ? "Apple Music Access Is Off" : "Connect Apple Music")
                    .font(.headline)
                Text(isDenied
                     ? "Allow Media & Apple Music access in Settings to play Focus playlists during sessions."
                     : "Play Curated for Focus playlists or import from your Apple Music Library during focus.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                Button {
                    store.tapFeedback()
                    if isDenied {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } else {
                        Task { await appleMusic.connect() }
                    }
                } label: {
                    if appleMusic.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    } else {
                        Text(isDenied ? "Open Settings" : "Connect")
                            .font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.primary)
                .foregroundStyle(Color(uiColor: .systemBackground))
                .clipShape(Capsule())
                .padding(.top, 6)
            }
            .padding(22)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color(uiColor: .secondarySystemBackground))
            )
        } else if appleMusic.isLoading && appleMusic.curatedPlaylists.isEmpty && appleMusic.libraryPlaylists.isEmpty {
            HStack(spacing: 12) {
                ProgressView()
                Text("Loading Apple Music…")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
        } else if appleMusic.curatedPlaylists.isEmpty && appleMusic.libraryPlaylists.isEmpty {
            VStack(spacing: 8) {
                Text(appleMusic.canPlayCatalogContent ? "No playlists available" : "Apple Music subscription required")
                    .font(.headline)
                Text(appleMusic.canPlayCatalogContent
                     ? "Add any playlist in Apple Music to your Library and it will appear here."
                     : "Built-in piano and nature sounds work offline without an Apple Music subscription.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(24)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(uiColor: .secondarySystemBackground))
            )
        } else {
            VStack(alignment: .leading, spacing: 22) {
                if !appleMusic.curatedPlaylists.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Curated for Focus")
                            .font(.headline)
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(appleMusic.curatedPlaylists) { playlist in
                                playlistCard(playlist)
                            }
                        }
                    }
                }

                if !appleMusic.libraryPlaylists.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Your Library")
                            .font(.headline)
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(appleMusic.libraryPlaylists) { playlist in
                                playlistCard(playlist)
                            }
                        }
                    }
                }
            }
        }

        if let errorMessage = appleMusic.errorMessage {
            Text(errorMessage)
                .font(.caption)
                .foregroundStyle(.red)
        }
    }

    private func playlistCard(_ playlist: Playlist) -> some View {
        let isSelected = appleMusic.selectedPlaylistID == playlist.id
        return Button {
            if isSelected {
                selectSilent()
                return
            }
            store.selectionFeedback()
            if store.settings.soundscape != .off {
                store.settings.soundscape = .off
                soundPlayer.audition(.off, isFocusing: false)
            }
            appleMusic.selectPlaylist(playlist, auditionImmediately: true)
            if isFocusing { store.refreshLiveActivity() }
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                Color.clear
                    .aspectRatio(1.0, contentMode: .fit)
                    .overlay {
                        if let artwork = playlist.artwork {
                            GeometryReader { proxy in
                                ArtworkImage(artwork, width: proxy.size.width)
                                    .scaledToFill()
                                    .frame(width: proxy.size.width, height: proxy.size.height)
                            }
                        } else {
                            LinearGradient(
                                colors: [Color(red: 0.16, green: 0.20, blue: 0.26), Color(red: 0.08, green: 0.10, blue: 0.14)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            .overlay {
                                Image(systemName: "music.note")
                                    .font(.title)
                                    .foregroundStyle(.white.opacity(0.7))
                            }
                        }
                    }
                    .clipped()
                    .overlay(alignment: .topTrailing) {
                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title3)
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.45), radius: 4, y: 1)
                                .padding(9)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 19, style: .continuous)
                                .strokeBorder(Color.primary, lineWidth: 2)
                                .padding(-3)
                        }
                    }

                Text(playlist.name)
                    .font(.subheadline.weight(isSelected ? .semibold : .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .padding(.top, 8)

                Text(playlist.curatorName ?? "Apple Music")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.top, 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var bottomBar: some View {
        VStack(spacing: 12) {
            if selected != .off {
                HStack(spacing: 12) {
                    Image(systemName: "speaker.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Slider(value: $soundPlayer.volumeScale, in: 0.1...1.0)
                        .tint(.primary)
                    Image(systemName: "speaker.wave.3.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Button {
                selectSilent()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "speaker.slash")
                        .font(.subheadline.weight(.medium))
                    Text("Silent")
                        .font(.subheadline.weight(.medium))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(
                    Capsule().fill(isSilent ? Color.primary.opacity(0.14) : Color(uiColor: .secondarySystemBackground))
                )
                .foregroundStyle(.primary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .background(Color(uiColor: .systemBackground))
        .overlay(alignment: .top) {
            Divider()
        }
    }

    private func selectSilent() {
        store.selectionFeedback()
        store.settings.soundscape = .off
        soundPlayer.audition(.off, isFocusing: false)
        appleMusic.clearSelection()
        if isFocusing { store.refreshLiveActivity() }
    }
}

private enum SoundCoverCache {
    @MainActor private static var cache: [FocusSoundscape: UIImage] = [:]

    @MainActor
    static func image(for track: FocusSoundscape) -> UIImage? {
        if let existing = cache[track] { return existing }
        guard let url = Bundle.main.url(forResource: "cover-\(track.rawValue)", withExtension: "jpg"),
              let img = UIImage(contentsOfFile: url.path) else {
            return nil
        }
        cache[track] = img
        return img
    }
}

private extension FocusSoundscape {
    var cardColors: [Color] {
        switch self {
        case .off:
            return [Color(red: 0.22, green: 0.23, blue: 0.25), Color(red: 0.14, green: 0.15, blue: 0.17)]
        case .pianoSatie:
            return [Color(red: 0.26, green: 0.34, blue: 0.42), Color(red: 0.12, green: 0.17, blue: 0.24)]
        case .pianoClair:
            return [Color(red: 0.19, green: 0.28, blue: 0.44), Color(red: 0.09, green: 0.13, blue: 0.24)]
        case .pianoNocturne:
            return [Color(red: 0.36, green: 0.30, blue: 0.28), Color(red: 0.16, green: 0.13, blue: 0.13)]
        case .pianoReverie:
            return [Color(red: 0.34, green: 0.42, blue: 0.40), Color(red: 0.16, green: 0.22, blue: 0.22)]
        case .pianoChopin18:
            return [Color(red: 0.44, green: 0.34, blue: 0.26), Color(red: 0.20, green: 0.15, blue: 0.12)]
        case .pianoChopin16:
            return [Color(red: 0.24, green: 0.26, blue: 0.34), Color(red: 0.11, green: 0.12, blue: 0.18)]
        case .acousticSatie:
            return [Color(red: 0.46, green: 0.38, blue: 0.28), Color(red: 0.22, green: 0.18, blue: 0.13)]
        case .lightRain:
            return [Color(red: 0.24, green: 0.35, blue: 0.40), Color(red: 0.11, green: 0.18, blue: 0.22)]
        case .rainWindow:
            return [Color(red: 0.20, green: 0.28, blue: 0.34), Color(red: 0.09, green: 0.13, blue: 0.18)]
        case .oceanWaves:
            return [Color(red: 0.18, green: 0.38, blue: 0.42), Color(red: 0.08, green: 0.18, blue: 0.24)]
        case .windTrees:
            return [Color(red: 0.24, green: 0.38, blue: 0.32), Color(red: 0.10, green: 0.19, blue: 0.16)]
        case .riverStream:
            return [Color(red: 0.22, green: 0.40, blue: 0.38), Color(red: 0.10, green: 0.20, blue: 0.21)]
        case .campfire:
            return [Color(red: 0.48, green: 0.28, blue: 0.18), Color(red: 0.20, green: 0.11, blue: 0.08)]
        case .quietLibrary:
            return [Color(red: 0.38, green: 0.34, blue: 0.28), Color(red: 0.18, green: 0.16, blue: 0.13)]
        case .brownNoise:
            return [Color(red: 0.26, green: 0.24, blue: 0.23), Color(red: 0.12, green: 0.11, blue: 0.11)]
        }
    }
}

/// Official-style Apple Music app icon badge (coral-pink gradient squircle + white beamed double eighth-note).
struct AppleMusicIcon: View {
    var size: CGFloat = 24

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.984, green: 0.361, blue: 0.455), // #FB5C74
                            Color(red: 0.980, green: 0.137, blue: 0.231), // #FA233B
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            AppleMusicGlyph()
                .fill(.white)
                .padding(size * 0.19)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Official-style Apple Health app icon badge (white squircle + signature top-right coral heart).
struct AppleHealthIcon: View {
    var size: CGFloat = 24

    var body: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
                .fill(.white)

            Image(systemName: "heart.fill")
                .font(.system(size: size * 0.46, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Color(red: 1.0, green: 0.34, blue: 0.45),
                            Color(red: 0.96, green: 0.15, blue: 0.31),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .padding(.top, size * 0.15)
                .padding(.trailing, size * 0.15)
        }
        .overlay {
            RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private struct AppleMusicGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let x0 = rect.minX
        let y0 = rect.minY

        func pt(_ nx: CGFloat, _ ny: CGFloat) -> CGPoint {
            CGPoint(x: x0 + nx * w, y: y0 + ny * h)
        }

        var path = Path()
        let leftStemX: CGFloat = 0.34
        let rightStemX: CGFloat = 0.86
        let stemWidth: CGFloat = 0.11

        path.move(to: pt(leftStemX, 0.17))
        path.addLine(to: pt(rightStemX + stemWidth, 0.04))
        path.addLine(to: pt(rightStemX + stemWidth, 0.22))
        path.addLine(to: pt(leftStemX, 0.35))
        path.closeSubpath()

        path.addRect(CGRect(x: x0 + leftStemX * w, y: y0 + 0.17 * h, width: stemWidth * w, height: 0.65 * h))
        path.addRect(CGRect(x: x0 + rightStemX * w, y: y0 + 0.04 * h, width: stemWidth * w, height: 0.66 * h))
        path.addEllipse(in: CGRect(x: x0 + 0.11 * w, y: y0 + 0.71 * h, width: 0.34 * w, height: 0.24 * h))
        path.addEllipse(in: CGRect(x: x0 + 0.63 * w, y: y0 + 0.59 * h, width: 0.34 * w, height: 0.24 * h))

        return path
    }
}

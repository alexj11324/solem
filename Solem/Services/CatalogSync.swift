import Foundation
import OSLog

/// A failed or cancelled refresh leaves the previous manifest and its artwork intact.
actor CatalogSync {
    static let shared = CatalogSync()
    private let endpoint = URL(string: "https://solem-content.pages.dev/v1/")!
    private let logger = Logger(subsystem: "com.alexjiang.Solem", category: "Content")
    private let session: URLSession
    private var syncing = false

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 45
        config.httpMaximumConnectionsPerHost = 4
        config.urlCache = nil
        session = URLSession(configuration: config)
    }

    func refresh() async -> ContentCatalog? {
        guard !syncing else { return nil }
        syncing = true
        defer { syncing = false }
        do {
            let data = try await fetch("catalog.json", limit: 512 * 1024)
            let old = ContentCatalog.current
            let catalog = try ContentCatalog.parse(data, previous: old)
            var directory = ContentCatalog.directory
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try directory.setResourceValues(values)

            // Filenames are content hashes. A revision reuses every unchanged image.
            var files = [String: CatalogAsset]()
            for asset in catalog.assets.values { files[asset.filename] = asset }
            let missing = files.values.filter { !catalog.hasFile($0) }
            if old?.revision == catalog.revision, missing.isEmpty { return nil }

            try await withThrowingTaskGroup(of: Void.self) { group in
                for (index, asset) in missing.enumerated() {
                    if index >= 4 { try await group.next() }
                    group.addTask { try await self.store(asset) }
                }
                try await group.waitForAll()
            }
            try Task.checkCancellation()
            try data.write(to: ContentCatalog.manifestURL, options: .atomic)
            // Keep the last visible version usable until both the app and widget switch.
            let retained = Set(files.keys).union(old?.assets.values.map(\.filename) ?? [])
            let cached = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            for url in cached ?? []
                where url.lastPathComponent != "catalog.json" && !retained.contains(url.lastPathComponent) {
                try? FileManager.default.removeItem(at: url)
            }
            logger.info("Ready: \(catalog.revision, privacy: .public), \(missing.count) new images")
            return catalog
        } catch {
            if !Task.isCancelled {
                logger.error("Content refresh failed: \(String(describing: error), privacy: .public)")
            }
            return nil
        }
    }

    private func store(_ asset: CatalogAsset) async throws {
        let bytes = try await fetch("assets/" + asset.filename, limit: asset.bytes)
        try ContentCatalog.verify(bytes, asset: asset)
        try bytes.write(to: ContentCatalog.directory.appending(path: asset.filename), options: .atomic)
    }

    private func fetch(_ path: String, limit: Int) async throws -> Data {
        let (url, response) = try await session.download(from: endpoint.appending(path: path))
        defer { try? FileManager.default.removeItem(at: url) }
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              http.url?.host == endpoint.host, http.url?.scheme == "https",
              let count = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, count <= limit
        else { throw URLError(.badServerResponse) }
        return try Data(contentsOf: url)
    }
}

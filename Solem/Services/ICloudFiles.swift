import CryptoKit
import Foundation
import os

@MainActor
final class ICloudFiles: NSObject {
    enum Event: Sendable {
        case accountChanged(Data?)
        case ready(account: Data)
        case snapshot(account: Data, installationID: UUID, data: Data)
        case saved(account: Data)
        case failed(account: Data?, error: Error)
    }

    static var currentAccount: Data? {
        FileManager.default.ubiquityIdentityToken.flatMap(CloudIdentity.archive)
    }

    static func sameAccount(_ lhs: Data, _ rhs: Data) -> Bool {
        guard let token = FileManager.default.ubiquityIdentityToken else { return false }
        return CloudIdentity.matches(lhs, token) && CloudIdentity.matches(rhs, token)
    }

    private let installationID: UUID
    private let onEvent: @MainActor (Event) -> Void
    private let queue = DispatchQueue(label: "com.alexjiang.Solem.iCloudFiles", qos: .utility)
    private var session: CloudSession?
    private var directory: URL?
    private var query: NSMetadataQuery?
    private var ready = false

    init(installationID: UUID, onEvent: @escaping @MainActor (Event) -> Void) {
        self.installationID = installationID
        self.onEvent = onEvent
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(identityChanged),
                                               name: .NSUbiquityIdentityDidChange, object: nil)
    }

    isolated deinit { stop() }

    @objc nonisolated private func identityChanged() {
        DispatchQueue.main.async { [weak self] in self?.resetAccount() }
    }

    private func resetAccount() {
        stop()
        onEvent(.accountChanged(Self.currentAccount))
    }

    func start(account: Data) {
        stop()
        let session = CloudSession(account: account)
        guard session.isCurrent else { resetAccount(); return }
        self.session = session
        perform({ try $0.open() }) { owner, directory in
            owner.observe(directory)
        }
    }

    func stop() {
        session?.cancel()
        session = nil
        if let query {
            NotificationCenter.default.removeObserver(self, name: nil, object: query)
            query.stop()
        }
        query = nil
        directory = nil
        ready = false
    }

    func refresh() {
        guard let session else { return }
        guard let query else { start(account: session.account); return }
        if !query.isGathering { scan(query, retryDownloads: true) }
    }

    func upload(_ data: Data, account: Data) {
        guard let session, let directory, ready, Self.sameAccount(account, session.account) else {
            onEvent(.failed(account: account, error: CloudFileError.notReady))
            return
        }
        let url = CloudSession.file(installationID, in: directory)
        perform({ try $0.write(data, to: url) }) { owner, _ in
            // The system uploads this coordinated local replacement asynchronously.
            owner.onEvent(.saved(account: account))
        }
    }

    // A query needs a live run loop. Only collect metadata here. The serial queue
    // resolves the container and performs all coordination, hashing and file I/O.
    private func observe(_ directory: URL) {
        let query = NSMetadataQuery()
        query.operationQueue = .main
        query.searchScopes = [NSMetadataQueryUbiquitousDataScope]
        query.predicate = NSPredicate(format: "%K LIKE %@", NSMetadataItemFSNameKey, "*.json")
        self.directory = directory
        self.query = query
        for name in [Notification.Name.NSMetadataQueryDidFinishGathering, .NSMetadataQueryDidUpdate] {
            NotificationCenter.default.addObserver(self, selector: #selector(changed(_:)), name: name, object: query)
        }
        if !query.start() {
            NotificationCenter.default.removeObserver(self, name: nil, object: query)
            self.query = nil
            onEvent(.failed(account: session?.account, error: CloudFileError.queryUnavailable))
        }
    }

    @objc private func changed(_ note: Notification) {
        guard let query, note.object as? NSMetadataQuery === query else { return }
        if note.name == .NSMetadataQueryDidFinishGathering || note.userInfo == nil {
            // A new foreground session may be recovering from an earlier
            // download error. Live updates alone must not start a retry loop.
            scan(query, retryDownloads: note.name == .NSMetadataQueryDidFinishGathering)
        } else {
            let changed = [NSMetadataQueryUpdateAddedItemsKey, NSMetadataQueryUpdateChangedItemsKey]
                .flatMap { note.userInfo?[$0] as? [NSMetadataItem] ?? [] }
            if !ready { scan(query) } else { read(changed) }
        }
    }

    private func scan(_ query: NSMetadataQuery, retryDownloads: Bool = false) {
        query.disableUpdates()
        defer { query.enableUpdates() }
        let items = (0..<query.resultCount).compactMap { query.result(at: $0) as? NSMetadataItem }
        read(items, fullScan: true, retryDownloads: retryDownloads)
    }

    private func read(_ items: [NSMetadataItem], fullScan: Bool = false, retryDownloads: Bool = false) {
        guard let directory, let session else { return }
        var entries: [UUID: NSMetadataItem] = [:]
        for item in items {
            guard let url = item.value(forAttribute: NSMetadataItemURLKey) as? URL,
                  let id = CloudSession.identifier(of: url, in: directory) else { continue }
            entries[id] = item
        }
        // On a restored installation, merge our previous snapshot before allowing
        // the first upload. Also check the exact path if indexing hasn't caught up.
        let own = entries.removeValue(forKey: installationID)
        for (id, item) in entries { enqueue(id, item: item) }
        if fullScan || own != nil { enqueue(installationID, item: own) }

        func enqueue(_ id: UUID, item: NSMetadataItem?) {
            let url = CloudSession.file(id, in: directory)
            let status = item?.value(forAttribute: NSMetadataUbiquitousItemDownloadingStatusKey) as? String
            let downloading = item?.value(forAttribute: NSMetadataUbiquitousItemIsDownloadingKey) as? Bool == true
            let downloadError = item?.value(forAttribute: NSMetadataUbiquitousItemDownloadingErrorKey) as? NSError
            let uploadError = item?.value(forAttribute: NSMetadataUbiquitousItemUploadingErrorKey) as? NSError
            let indexed = item != nil
            perform({ session in
                if let uploadError { throw uploadError }
                if let downloadError, !retryDownloads { throw downloadError }
                if downloadError != nil || status.map({ $0 != NSMetadataUbiquitousItemDownloadingStatusCurrent }) == true {
                    if !downloading { try session.download(url) }
                    return CloudRead.pending
                }
                return try session.read(url, indexed: indexed, retryDownload: retryDownloads)
            }) { owner, result in
                if case .pending = result { return }
                if case .snapshot(let data) = result {
                    owner.onEvent(.snapshot(account: session.account, installationID: id, data: data))
                }
                guard owner.session === session, id == owner.installationID, !owner.ready else { return }
                owner.ready = true
                owner.onEvent(.ready(account: session.account))
            }
        }
    }

    private func perform<T: Sendable>(_ work: @escaping @Sendable (CloudSession) throws -> T,
                                      then: @escaping @MainActor @Sendable (ICloudFiles, T) -> Void) {
        guard let session else { return }
        queue.async { [weak self] in
            let result = Result { try session.check(); return try work(session) }
            DispatchQueue.main.async { [weak self] in
                guard let self, self.session === session else { return }
                guard session.isCurrent else { self.resetAccount(); return }
                switch result {
                case .success(let value): then(self, value)
                case .failure(let error): self.onEvent(.failed(account: session.account, error: error))
                }
            }
        }
    }
}

// The opaque system token promises NSCoding, not NSSecureCoding. Invoke the
// live token's own coder directly. Never instantiate a token class from input.
private enum CloudIdentity {
    typealias Token = any NSCoding & NSObjectProtocol

    static func archive(_ token: Token) -> Data? {
        guard let object = token as? NSObject else { return nil }
        let coder = NSKeyedArchiver(requiringSecureCoding: true)
        coder.encode(NSStringFromClass(object.classForCoder), forKey: "SolemTokenClass")
        token.encode(with: coder)
        coder.finishEncoding()
        guard coder.error == nil, matches(coder.encodedData, token) else { return nil }
        return coder.encodedData
    }

    static func matches(_ data: Data, _ token: Token) -> Bool {
        guard let object = token as? NSObject, let type = object.classForCoder as? NSCoding.Type,
              let coder = try? NSKeyedUnarchiver(forReadingFrom: data) else { return false }
        coder.requiresSecureCoding = true
        coder.decodingFailurePolicy = .setErrorAndReturn
        defer { coder.finishDecoding() }
        guard coder.decodeObject(of: NSString.self, forKey: "SolemTokenClass") as String? == NSStringFromClass(object.classForCoder),
              let archived = type.init(coder: coder), coder.error == nil else { return false }
        return token.isEqual(archived)
    }
}

private enum CloudRead { case pending, unchanged, snapshot(Data) }
private enum CloudFileError: Error { case notReady, containerUnavailable, queryUnavailable, unexpectedLocation }

// Only the serial file queue touches digests. Cancellation also runs on the main actor.
private final class CloudSession: Sendable {
    let account: Data
    private let cancelled = OSAllocatedUnfairLock(initialState: false)
    private let digests = OSAllocatedUnfairLock(initialState: [URL: SHA256.Digest]())

    init(account: Data) { self.account = account }

    var isCurrent: Bool {
        guard !cancelled.withLock({ $0 }), let token = FileManager.default.ubiquityIdentityToken else { return false }
        return CloudIdentity.matches(account, token)
    }

    func cancel() { cancelled.withLock { $0 = true } }

    func check() throws {
        guard isCurrent else { throw CancellationError() }
    }

    static func file(_ id: UUID, in directory: URL) -> URL {
        directory.appending(path: id.uuidString + ".json", directoryHint: .notDirectory)
    }

    static func identifier(of url: URL, in directory: URL) -> UUID? {
        guard url.isFileURL, let id = UUID(uuidString: url.deletingPathExtension().lastPathComponent),
              url.path == file(id, in: directory).path else { return nil }
        return id
    }

    func open() throws -> URL {
        let manager = FileManager.default
        guard let root = manager.url(forUbiquityContainerIdentifier: "iCloud.com.alexjiang.Solem") else {
            throw CloudFileError.containerUnavailable
        }
        let directory = root.appending(path: "Focus", directoryHint: .isDirectory)
        try check()
        if !manager.fileExists(atPath: directory.path) {
            try coordinate(directory, writing: []) { target in
                try manager.createDirectory(at: target, withIntermediateDirectories: true)
            }
        }
        let values = try directory.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        guard values.isDirectory == true, values.isSymbolicLink != true else { throw CloudFileError.unexpectedLocation }
        return directory
    }

    func download(_ url: URL) throws {
        try check()
        try FileManager.default.startDownloadingUbiquitousItem(at: url)
    }

    func read(_ url: URL, indexed: Bool, retryDownload: Bool = false) throws -> CloudRead {
        let values: URLResourceValues
        do {
            values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey,
                .ubiquitousItemDownloadingStatusKey, .ubiquitousItemIsDownloadingKey,
                .ubiquitousItemDownloadingErrorKey, .ubiquitousItemUploadingErrorKey])
        } catch let error as CocoaError where !indexed && [.fileNoSuchFile, .fileReadNoSuchFile].contains(error.code) {
            return .unchanged
        }
        if let error = values.ubiquitousItemUploadingError { throw error }
        if let error = values.ubiquitousItemDownloadingError, !retryDownload { throw error }
        if values.ubiquitousItemDownloadingError != nil || values.ubiquitousItemDownloadingStatus.map({ $0 != .current }) == true {
            if values.ubiquitousItemIsDownloading != true { try download(url) }
            return .pending
        }
        guard values.isRegularFile == true, values.isSymbolicLink != true else { throw CloudFileError.unexpectedLocation }
        let data = try coordinate(url) { try Data(contentsOf: $0) }
        let digest = SHA256.hash(data: data)
        let previous = digests.withLock { $0.updateValue(digest, forKey: url) }
        return previous == digest ? .unchanged : .snapshot(data)
    }

    func write(_ data: Data, to url: URL) throws {
        let digest = SHA256.hash(data: data)
        try coordinate(url, writing: .forReplacing) { try data.write(to: $0, options: .atomic) }
        digests.withLock { $0[url] = digest }
    }

    private func coordinate<T>(_ url: URL, writing: NSFileCoordinator.WritingOptions? = nil,
                               _ body: (URL) throws -> T) throws -> T {
        let coordinator = NSFileCoordinator()
        var error: NSError?
        var result: Result<T, Error>?
        func access(_ target: URL) {
            result = Result {
                guard target.standardizedFileURL == url.standardizedFileURL else { throw CloudFileError.unexpectedLocation }
                // A coordinator may have waited for another process across an account switch.
                try check()
                return try body(target)
            }
        }
        if let writing {
            coordinator.coordinate(writingItemAt: url, options: writing, error: &error, byAccessor: access)
        } else {
            coordinator.coordinate(readingItemAt: url, options: .withoutChanges, error: &error, byAccessor: access)
        }
        if let error { throw error }
        guard let result else { throw CloudFileError.unexpectedLocation }
        return try result.get()
    }
}

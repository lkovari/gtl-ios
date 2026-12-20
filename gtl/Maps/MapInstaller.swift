import Foundation

/// Runs installs one at a time, off the main thread. A file is checked before it replaces an installed map.
actor MapInstaller {
    static let shared = MapInstaller()

    func installDownload(id: String, temp: URL, destination: URL) throws {
        defer { try? FileManager.default.removeItem(at: temp) }
        if id == OsmCatalog.tuhuId {
            try TuhuPackage.install(zip: temp, destination: destination, usableSpace: MapDownloader.freeSpace())
        } else {
            if let failure = MapFileImport.unreadableMap(temp) { throw failure }
            try Self.replace(destination, with: temp)
        }
        MapPaths.excludeFromBackup(destination)
    }

    func importFile(id: String, from url: URL, destination: URL, usableSpace: Int64? = MapDownloader.freeSpace()) throws {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        var coordinationError: NSError?
        var result: Result<Void, Error>?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { readable in
            result = Result { try Self.importReadable(id: id, from: readable, destination: destination, usableSpace: usableSpace) }
        }
        if let coordinationError { throw coordinationError }
        try result?.get()
    }

    private static func importReadable(id: String, from url: URL, destination: URL, usableSpace: Int64?) throws {
        guard let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize.map(Int64.init) else {
            throw DownloadFailure.sizeUnreadable
        }
        if let failure = MapFileImport.validate(mapId: id, fileExtension: url.pathExtension, byteCount: size) { throw failure }
        guard let usableSpace else { throw DownloadFailure.freeSpaceUnreadable }
        if id == OsmCatalog.tuhuId {
            try TuhuPackage.install(zip: url, destination: destination, usableSpace: usableSpace) { try checkRegion(id: id, map: $0) }
        } else {
            if let failure = MapFileImport.unreadableMap(url) { throw failure }
            try checkRegion(id: id, map: url)
            guard DownloadBudget.canStart(contentLength: size, usableSpace: usableSpace, cap: DownloadBudget.maxOsmBytes) else {
                throw DownloadFailure.notEnoughSpace
            }
            let temp = FileManager.default.temporaryDirectory.appendingPathComponent("\(id)-\(UUID().uuidString)")
            defer { try? FileManager.default.removeItem(at: temp) }
            try FileManager.default.copyItem(at: url, to: temp)
            if let failure = MapFileImport.unreadableMap(temp) { throw failure }
            try replace(destination, with: temp)
        }
        MapPaths.excludeFromBackup(destination)
    }

    private static func checkRegion(id: String, map: URL) throws {
        guard let reader = MapFileReader.open(map) else { throw DownloadFailure.mapUnreadable }
        defer { reader.close() }
        guard MapRegionBounds.matches(mapId: id, bounds: reader.header.bounds) else { throw DownloadFailure.wrongRegion }
    }

    static func replace(_ destination: URL, with source: URL) throws {
        if FileManager.default.fileExists(atPath: destination.path) {
            _ = try FileManager.default.replaceItemAt(destination, withItemAt: source, options: .usingNewMetadataOnly)
        } else {
            try FileManager.default.moveItem(at: source, to: destination)
        }
    }

    static func message(for error: Error) -> String {
        if let failure = error as? DownloadFailure { return failure.message }
        if let package = error as? TuhuPackage.PackageError { return package.localizedDescription }
        if (error as? CocoaError)?.code == .fileWriteOutOfSpace { return DownloadFailure.notEnoughSpace.message }
        return DownloadFailure.installFailed.message
    }
}

import Foundation
import Compression

enum TuhuPackage {
    static func install(
        zip: URL,
        destination: URL,
        usableSpace: Int64?,
        check: (URL) throws -> Void = { _ in }
    ) throws {
        let entries = try ZipArchive.entries(zip)
        if entries.count > DownloadBudget.maxTuhuEntries {
            throw PackageError.tooManyEntries
        }
        let maps = entries.filter { isMap($0.name) }
        guard !maps.isEmpty else { throw PackageError.missingMap }
        let folder = destination.deletingLastPathComponent().appendingPathComponent("tuhu-unpack", isDirectory: true)
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let unpacked = folder.appendingPathComponent("unpacked.map")
        for entry in maps {
            if entry.uncompressed > DownloadBudget.maxTuhuUnzipBytes {
                throw PackageError.tooLarge
            }
            if !DownloadBudget.canUnpack(uncompressedBytes: entry.uncompressed, usableSpace: usableSpace) {
                throw PackageError.notEnoughSpace
            }
            try ZipArchive.extract(entry, from: zip).write(to: unpacked)
            guard MapFileImport.unreadableMap(unpacked) == nil else { continue }
            try check(unpacked)
            try MapInstaller.replace(destination, with: unpacked)
            return
        }
        throw DownloadFailure.mapUnreadable
    }

    static func isMap(_ name: String) -> Bool {
        let parts = name.split(separator: "/")
        guard !name.hasSuffix("/"), let file = parts.last, !file.hasPrefix("."), parts.first != "__MACOSX" else { return false }
        return file.lowercased().hasSuffix(".map")
    }

    enum PackageError: LocalizedError {
        case tooManyEntries
        case tooLarge
        case missingMap
        case badZip
        case notEnoughSpace
        var errorDescription: String? {
            switch self {
            case .tooManyEntries: return L10n.text("Archive has too many files", "A csomagban túl sok fájl van")
            case .tooLarge: return L10n.text("Archive is too large", "A csomag túl nagy")
            case .missingMap: return L10n.text("Archive has no map", "A csomagban nincs térkép")
            case .badZip: return L10n.text("Archive could not be read", "A csomag nem olvasható")
            case .notEnoughSpace: return L10n.text("Not enough free space", "Nincs elég szabad hely")
            }
        }
    }
}

enum ZipArchive {
    struct Entry {
        var name: String
        var method: UInt16
        var compressed: Int64
        var uncompressed: Int64
        var localOffset: Int64
    }

    static func entries(_ url: URL) throws -> [Entry] {
        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        guard data.count > 22 else { throw TuhuPackage.PackageError.badZip }
        var eocd = -1
        let start = max(0, data.count - 66_000)
        var index = data.count - 22
        while index >= start {
            if data[index] == 0x50 && data[index + 1] == 0x4b && data[index + 2] == 0x05 && data[index + 3] == 0x06 {
                eocd = index
                break
            }
            index -= 1
        }
        guard eocd >= 0 else { throw TuhuPackage.PackageError.badZip }
        let count = Int(uint16(data, eocd + 10))
        let centralSize = Int(uint32(data, eocd + 12))
        let centralOffset = Int(uint32(data, eocd + 16))
        guard centralOffset + centralSize <= data.count else { throw TuhuPackage.PackageError.badZip }
        var cursor = centralOffset
        var entries: [Entry] = []
        for _ in 0..<count {
            guard cursor + 46 <= data.count, data[cursor] == 0x50, data[cursor + 1] == 0x4b else { break }
            let method = uint16(data, cursor + 10)
            let compressed = Int64(uint32(data, cursor + 20))
            let uncompressed = Int64(uint32(data, cursor + 24))
            let nameLen = Int(uint16(data, cursor + 28))
            let extraLen = Int(uint16(data, cursor + 30))
            let commentLen = Int(uint16(data, cursor + 32))
            let local = Int64(uint32(data, cursor + 42))
            guard cursor + 46 + nameLen <= data.count else { throw TuhuPackage.PackageError.badZip }
            let nameData = data.subdata(in: (cursor + 46)..<(cursor + 46 + nameLen))
            let name = String(data: nameData, encoding: .utf8) ?? ""
            entries.append(Entry(name: name, method: method, compressed: compressed, uncompressed: uncompressed, localOffset: local))
            cursor += 46 + nameLen + extraLen + commentLen
        }
        return entries
    }

    static func extract(_ entry: Entry, from url: URL) throws -> Data {
        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        let local = Int(entry.localOffset)
        guard local + 30 <= data.count else { throw TuhuPackage.PackageError.badZip }
        let nameLen = Int(uint16(data, local + 26))
        let extraLen = Int(uint16(data, local + 28))
        let start = local + 30 + nameLen + extraLen
        let end = start + Int(entry.compressed)
        guard end <= data.count else { throw TuhuPackage.PackageError.badZip }
        let payload = data.subdata(in: start..<end)
        if entry.method == 0 { return payload }
        if entry.method == 8, let inflated = inflate(payload, expected: Int(entry.uncompressed)) { return inflated }
        throw TuhuPackage.PackageError.badZip
    }

    private static func inflate(_ source: Data, expected: Int) -> Data? {
        guard expected > 0 else { return nil }
        let capacity = expected
        let destination = UnsafeMutablePointer<UInt8>.allocate(capacity: capacity)
        defer { destination.deallocate() }
        let size = source.withUnsafeBytes { raw -> Int in
            guard let base = raw.bindMemory(to: UInt8.self).baseAddress else { return 0 }
            return compression_decode_buffer(destination, capacity, base, source.count, nil, COMPRESSION_ZLIB)
        }
        guard size == expected else { return nil }
        return Data(bytes: destination, count: size)
    }

    private static func uint16(_ data: Data, _ offset: Int) -> UInt16 {
        UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
    }

    private static func uint32(_ data: Data, _ offset: Int) -> UInt32 {
        UInt32(data[offset]) | (UInt32(data[offset + 1]) << 8) | (UInt32(data[offset + 2]) << 16) | (UInt32(data[offset + 3]) << 24)
    }
}

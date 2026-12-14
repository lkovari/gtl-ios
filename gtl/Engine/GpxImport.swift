import Foundation

enum GpxImportFailure: Error, Equatable {
    case unreadable
    case tooLarge
    case notGpx
    case noTrack
    case missingCoordinate
}

enum GpxImportCopy {
    static func message(_ failure: GpxImportFailure) -> String {
        switch failure {
        case .unreadable:
            return L10n.text("Could not read the GPX file.", "A GPX fájl nem olvasható.")
        case .tooLarge:
            return L10n.text("The GPX file is larger than 20 MB.", "A GPX fájl nagyobb 20 MB-nál.")
        case .notGpx:
            return L10n.text("This file is not a GPX track.", "Ez a fájl nem GPX nyomvonal.")
        case .noTrack:
            return L10n.text("This file has no track.", "Ebben a fájlban nincs nyomvonal.")
        case .missingCoordinate:
            return L10n.text(
                "A GPX point has no latitude or longitude.",
                "Egy GPX-pontnak nincs szélessége vagy hosszúsága."
            )
        }
    }
}

enum GpxImporter {
    static let byteLimit = 20 * 1024 * 1024
    static let pointCap = 20_000

    static func read(_ url: URL) -> Result<Data, GpxImportFailure> {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > byteLimit {
            return .failure(.tooLarge)
        }
        guard let data = try? Data(contentsOf: url, options: [.mappedIfSafe]) else {
            return .failure(.unreadable)
        }
        if data.count > byteLimit { return .failure(.tooLarge) }
        return .success(data)
    }

    static func parse(_ data: Data) -> Result<[[GeoPoint]], GpxImportFailure> {
        if data.count > byteLimit { return .failure(.tooLarge) }
        let parser = XMLParser(data: data)
        let handler = GpxSax()
        parser.delegate = handler
        let ok = parser.parse()
        if handler.coordinateMissing { return .failure(.missingCoordinate) }
        if !ok || handler.broken { return .failure(.notGpx) }
        if handler.segments.isEmpty { return .failure(.noTrack) }
        return .success(handler.segments)
    }

    static func forDisplay(_ segments: [[GeoPoint]]) -> [[GeoPoint]] {
        var tolerance = 5.0
        var drawn = simplify(segments.filter { $0.count >= 2 }, tolerance)
        while drawn.reduce(0, { $0 + $1.count }) > pointCap && tolerance < 10_000 {
            tolerance *= 2
            drawn = simplify(drawn, tolerance)
        }
        return drawn
    }

    private static func simplify(_ segments: [[GeoPoint]], _ tolerance: Double) -> [[GeoPoint]] {
        segments.map { DouglasPeucker.simplify($0, toleranceMeters: tolerance) }.filter { $0.count >= 2 }
    }
}

enum ImportedTrackHit {
    static let nearMeters = 40.0

    static func tolerance(metersAcrossPoints: Double) -> Double {
        max(nearMeters, metersAcrossPoints)
    }

    static func contains(segments: [[GeoPoint]], latitude: Double, longitude: Double, toleranceMeters: Double) -> Bool {
        let probe = GeoPoint(latitude: latitude, longitude: longitude, altitude: nil)
        for segment in segments {
            guard segment.count >= 2 else { continue }
            for index in 0..<(segment.count - 1) {
                if distance(segment[index], segment[index + 1], probe) <= toleranceMeters { return true }
            }
        }
        return false
    }

    private static func distance(_ start: GeoPoint, _ end: GeoPoint, _ point: GeoPoint) -> Double {
        let endXY = GeoProjection.eastNorth(originLat: start.latitude, originLon: start.longitude, lat: end.latitude, lon: end.longitude)
        let pointXY = GeoProjection.eastNorth(originLat: start.latitude, originLon: start.longitude, lat: point.latitude, lon: point.longitude)
        let dx = endXY.0
        let dy = endXY.1
        let lengthSquared = dx * dx + dy * dy
        if lengthSquared == 0 { return GeoProjection.hypot(pointXY.0, pointXY.1) }
        let t = min(1, max(0, (pointXY.0 * dx + pointXY.1 * dy) / lengthSquared))
        return GeoProjection.hypot(pointXY.0 - t * dx, pointXY.1 - t * dy)
    }
}

enum ImportedTrackFile {
    static func location() -> URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("imported-gpx.json")
    }

    static func load() -> [[GeoPoint]] {
        load(from: location())
    }

    static func load(from url: URL) -> [[GeoPoint]] {
        guard let data = try? Data(contentsOf: url),
              let stored = try? JSONDecoder().decode(StoredTrack.self, from: data) else { return [] }
        return stored.segments.map { segment in
            segment.map { GeoPoint(latitude: $0.latitude, longitude: $0.longitude, altitude: nil) }
        }.filter { $0.count >= 2 }
    }

    static func save(_ segments: [[GeoPoint]]) throws {
        try save(segments, to: location())
    }

    static func save(_ segments: [[GeoPoint]], to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let stored = StoredTrack(segments: segments.map { segment in
            segment.map { StoredPoint(latitude: $0.latitude, longitude: $0.longitude) }
        })
        try JSONEncoder().encode(stored).write(to: url, options: .atomic)
        var target = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try target.setResourceValues(values)
    }

    static func remove() {
        try? FileManager.default.removeItem(at: location())
    }

    private struct StoredPoint: Codable {
        var latitude: Double
        var longitude: Double
    }

    private struct StoredTrack: Codable {
        var segments: [[StoredPoint]]
    }
}

enum MapTraffic {
    static func shows(usage: UsageType, layer: MapLayer, offline: Bool) -> Bool {
        if offline { return false }
        switch usage {
        case .FOUR_WHEELERS, .TWO_WHEELERS:
            return layer == .standard || layer == .hybrid
        default:
            return false
        }
    }
}

private final class GpxSax: NSObject, XMLParserDelegate {
    var segments: [[GeoPoint]] = []
    var coordinateMissing = false
    var broken = false
    private var current: [GeoPoint] = []
    private var inSegment = false
    private var inRoute = false

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        if coordinateMissing { return }
        switch localName(qName ?? elementName) {
        case "trkseg":
            inSegment = true
            current = []
        case "rte":
            inRoute = true
            current = []
        case "trkpt":
            guard inSegment else { return }
            append(attributeDict, parser)
        case "rtept":
            guard inRoute else { return }
            append(attributeDict, parser)
        default:
            break
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        switch localName(qName ?? elementName) {
        case "trkseg":
            commit()
            inSegment = false
        case "rte":
            commit()
            inRoute = false
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, parseErrorOccurred parseError: Error) {
        broken = true
    }

    private func append(_ attributes: [String: String], _ parser: XMLParser) {
        guard let latitude = coordinate(attributes, "lat"), let longitude = coordinate(attributes, "lon") else {
            coordinateMissing = true
            parser.abortParsing()
            return
        }
        current.append(GeoPoint(latitude: latitude, longitude: longitude, altitude: nil))
    }

    private func commit() {
        if current.count >= 2 { segments.append(current) }
        current = []
    }

    private func coordinate(_ attributes: [String: String], _ key: String) -> Double? {
        guard let raw = attributes[key] else { return nil }
        return Double(raw.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private func localName(_ name: String) -> String {
        guard let colon = name.lastIndex(of: ":") else { return name }
        return String(name[name.index(after: colon)...])
    }
}

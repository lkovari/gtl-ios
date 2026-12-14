import XCTest
@testable import gtl

final class GpxImportTests: XCTestCase {
    func testTrackSegmentsStaySeparate() {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <gpx version="1.1" creator="test" xmlns="http://www.topografix.com/GPX/1/1">
          <trk><name>Forest</name>
            <trkseg>
              <trkpt lat="47" lon="19"><ele>100</ele><time>2020-01-01T00:00:00Z</time></trkpt>
              <trkpt lat="47" lon="19.01"></trkpt>
            </trkseg>
            <trkseg>
              <trkpt lat="48" lon="19"></trkpt>
              <trkpt lat="48" lon="19.01"></trkpt>
            </trkseg>
          </trk>
        </gpx>
        """
        let segments = trySegments(xml)
        XCTAssertEqual(segments.count, 2)
        XCTAssertEqual(segments[0].last?.latitude ?? 0, 47, accuracy: 0.0001)
        XCTAssertEqual(segments[1].first?.latitude ?? 0, 48, accuracy: 0.0001)
        XCTAssertFalse(ImportedTrackHit.contains(segments: segments, latitude: 47.5, longitude: 19.005, toleranceMeters: 40))
        XCTAssertTrue(ImportedTrackHit.contains(segments: segments, latitude: 47, longitude: 19.005, toleranceMeters: 40))
    }

    func testRouteAndNamespacedExtension() {
        let xml = """
        <gpx version="1.0" xmlns:gpxtpx="http://www.garmin.com/xmlschemas/TrackPointExtension/v1">
          <rte>
            <rtept lat="47" lon="19"><extensions><gpxtpx:TrackPointExtension><gpxtpx:hr>80</gpxtpx:hr></gpxtpx:TrackPointExtension></extensions></rtept>
            <rtept lat="47.02" lon="19.02"></rtept>
          </rte>
          <wpt lat="46" lon="18"><name>Camp</name></wpt>
        </gpx>
        """
        let segments = trySegments(xml)
        XCTAssertEqual(segments.count, 1)
        XCTAssertEqual(segments[0].count, 2)
        XCTAssertEqual(segments[0][0].latitude, 47, accuracy: 0.0001)
        XCTAssertNil(segments[0][0].altitude)
    }

    func testPrefixedTrackPoint() {
        let xml = """
        <gpx:gpx version="1.1">
          <gpx:trk><gpx:trkseg>
            <gpx:trkpt lat="47.1" lon="19.1"></gpx:trkpt>
            <gpx:trkpt lat="47.2" lon="19.2"></gpx:trkpt>
          </gpx:trkseg></gpx:trk>
        </gpx:gpx>
        """
        let segments = trySegments(xml)
        XCTAssertEqual(segments.count, 1)
        XCTAssertEqual(segments[0][1].longitude, 19.2, accuracy: 0.0001)
    }

    func testWaypointOnlyAndBrokenXmlAndMissingCoordinate() {
        XCTAssertEqual(failure("<gpx><wpt lat=\"47\" lon=\"19\"></wpt></gpx>"), .noTrack)
        XCTAssertEqual(failure("not xml"), .notGpx)
        XCTAssertEqual(failure("<gpx><trk><trkseg><trkpt lon=\"19\"></trkpt></trkseg></trk></gpx>"), .missingCoordinate)
        XCTAssertEqual(failure("<gpx><rte><rtept lat=\"47\"></rtept></rte></gpx>"), .missingCoordinate)
        var huge = Data(repeating: 0x20, count: GpxImporter.byteLimit + 1)
        huge.insert(contentsOf: Data("<gpx></gpx>".utf8), at: 0)
        XCTAssertEqual(GpxImporter.parse(huge), .failure(.tooLarge))
    }

    func testHitUsesDrawnLineAndScreenTolerance() {
        let line = [
            GeoPoint(latitude: 47, longitude: 19),
            GeoPoint(latitude: 47.002, longitude: 19)
        ]
        let beside = GeoProjection.latLon(originLat: 47.001, originLon: 19, east: 30, north: 0)
        XCTAssertTrue(ImportedTrackHit.contains(segments: [line], latitude: beside.0, longitude: beside.1, toleranceMeters: 40))
        let far = GeoProjection.latLon(originLat: 47.001, originLon: 19, east: 200, north: 0)
        XCTAssertFalse(ImportedTrackHit.contains(segments: [line], latitude: far.0, longitude: far.1, toleranceMeters: 40))
        XCTAssertEqual(ImportedTrackHit.tolerance(metersAcrossPoints: 10), 40)
        XCTAssertEqual(ImportedTrackHit.tolerance(metersAcrossPoints: 80), 80)
        let gap = [
            [GeoPoint(latitude: 47, longitude: 19), GeoPoint(latitude: 47, longitude: 19.01)],
            [GeoPoint(latitude: 47.01, longitude: 19), GeoPoint(latitude: 47.01, longitude: 19.01)]
        ]
        XCTAssertFalse(ImportedTrackHit.contains(segments: gap, latitude: 47.005, longitude: 19.005, toleranceMeters: 40))
    }

    func testDisplaySimplifyKeepsABendAndCapsALongLine() {
        let bend = [
            GeoPoint(latitude: 47, longitude: 19),
            GeoPoint(latitude: 47.001, longitude: 19.001),
            GeoPoint(latitude: 47.002, longitude: 19)
        ]
        XCTAssertEqual(GpxImporter.forDisplay([bend]).first?.count, 3)
        let wiggle = [
            GeoPoint(latitude: 47, longitude: 19),
            GeoPoint(latitude: 47.00001, longitude: 19.00001),
            GeoPoint(latitude: 47.002, longitude: 19)
        ]
        XCTAssertEqual(GpxImporter.forDisplay([wiggle]).first?.count, 2)
        var points: [GeoPoint] = []
        for index in 0..<25_000 {
            points.append(GeoPoint(latitude: 47, longitude: 19 + Double(index) * 0.00001))
        }
        let drawn = GpxImporter.forDisplay([points])
        XCTAssertLessThanOrEqual(drawn.reduce(0) { $0 + $1.count }, GpxImporter.pointCap)
        XCTAssertEqual(drawn.first?.first, points.first)
        XCTAssertEqual(drawn.first?.last, points.last)
    }

    func testStoredFileRoundTripExcludesBackup() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("imported-gpx-\(UUID().uuidString).json")
        let segments = [[
            GeoPoint(latitude: 47, longitude: 19, altitude: 12),
            GeoPoint(latitude: 47.01, longitude: 19.02)
        ]]
        try ImportedTrackFile.save(segments, to: url)
        let loaded = ImportedTrackFile.load(from: url)
        XCTAssertEqual(loaded, [[
            GeoPoint(latitude: 47, longitude: 19),
            GeoPoint(latitude: 47.01, longitude: 19.02)
        ]])
        let values = try url.resourceValues(forKeys: [.isExcludedFromBackupKey])
        XCTAssertEqual(values.isExcludedFromBackup, true)
        try FileManager.default.removeItem(at: url)
    }

    func testTrafficFollowsUsageAndMapLayer() {
        XCTAssertTrue(MapTraffic.shows(usage: .FOUR_WHEELERS, layer: .standard, offline: false))
        XCTAssertTrue(MapTraffic.shows(usage: .TWO_WHEELERS, layer: .hybrid, offline: false))
        XCTAssertTrue(MapTraffic.shows(usage: .FOUR_WHEELERS, layer: .hybrid, offline: false))
        XCTAssertFalse(MapTraffic.shows(usage: .FOUR_WHEELERS, layer: .satellite, offline: false))
        XCTAssertFalse(MapTraffic.shows(usage: .TWO_WHEELERS, layer: .standard, offline: true))
        XCTAssertFalse(MapTraffic.shows(usage: .BICYCLE, layer: .standard, offline: false))
        XCTAssertFalse(MapTraffic.shows(usage: .RUNNER, layer: .hybrid, offline: false))
        XCTAssertFalse(MapTraffic.shows(usage: .AIRCRAFT, layer: .standard, offline: false))
        XCTAssertFalse(MapTraffic.shows(usage: .WATERCRAFT, layer: .hybrid, offline: false))
        XCTAssertFalse(MapTraffic.shows(usage: .WALKING_HIKE, layer: .standard, offline: false))
    }

    private func trySegments(_ xml: String) -> [[GeoPoint]] {
        guard case .success(let segments) = GpxImporter.parse(Data(xml.utf8)) else {
            XCTFail(xml)
            return []
        }
        return segments
    }

    private func failure(_ xml: String) -> GpxImportFailure? {
        guard case .failure(let failure) = GpxImporter.parse(Data(xml.utf8)) else { return nil }
        return failure
    }
}

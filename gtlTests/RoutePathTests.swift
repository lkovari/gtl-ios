import XCTest
@testable import gtl

final class RoutePathTests: XCTestCase {
    func testAverageAndMaxFollowTheExistingStats() {
        let start = TrackSample(timestampMillis: 0, latitude: 47, longitude: 19, altitude: 100, speedMps: 10, bearing: 0, ambientTemperature: nil, eventKind: .START)
        var end = start
        end.timestampMillis = 100_000
        end.latitude = 47.009
        end.speedMps = 12
        end.eventKind = .MOVE
        let stats = TrackStatsCalculator.compute([start, end])
        let distance = FixAcceptance.haversineMeters(start.latitude, start.longitude, end.latitude, end.longitude)
        XCTAssertEqual(stats.averageSpeedMps, Float(distance / 100), accuracy: 0.05)
        XCTAssertEqual(stats.maxSpeedMps, Float(distance / 100), accuracy: 0.05)
        let readout = RouteTabSpeeds.pathReadout(
            hasPath: true,
            stats: stats,
            points: [GeoPoint(latitude: start.latitude, longitude: start.longitude, altitude: nil), GeoPoint(latitude: end.latitude, longitude: end.longitude, altitude: nil)]
        )
        XCTAssertEqual(readout.averageMps ?? -1, stats.averageSpeedMps, accuracy: 0.001)
        XCTAssertEqual(readout.maxMps ?? -1, stats.maxSpeedMps, accuracy: 0.001)
    }

    func testCourseUsesTheLastSegmentThatMoved() {
        let north = [
            GeoPoint(latitude: 47, longitude: 19, altitude: nil),
            GeoPoint(latitude: 47.001, longitude: 19, altitude: nil),
            GeoPoint(latitude: 47.001, longitude: 19.001, altitude: nil)
        ]
        let east = RouteTabSpeeds.courseDegrees(north) ?? -1
        XCTAssertEqual(east, 90, accuracy: 1)
        let held = north + [GeoPoint(latitude: 47.001, longitude: 19.001, altitude: nil)]
        XCTAssertEqual(RouteTabSpeeds.courseDegrees(held) ?? -1, east, accuracy: 0.01)
        XCTAssertNil(RouteTabSpeeds.courseDegrees([north[0], north[0]]))
        XCTAssertEqual(RoutePathReadout.empty, RouteTabSpeeds.pathReadout(hasPath: false, stats: TrackStatsCalculator.compute([]), points: []))
    }
}

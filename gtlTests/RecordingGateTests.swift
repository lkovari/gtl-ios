import XCTest
@testable import gtl

final class RecordingGateTests: XCTestCase {
    func testThreeSlowFixesAfterGraceArePause() {
        let threshold = UsageType.TWO_WHEELERS.pauseSpeedMps()
        var pause = PauseDetection()
        pause.observe(speedMps: 0.1, elapsedSinceStartMillis: 6_000, pauseSpeedMps: threshold)
        pause.observe(speedMps: 0.1, elapsedSinceStartMillis: 7_000, pauseSpeedMps: threshold)
        XCTAssertFalse(pause.isPause)
        pause.observe(speedMps: 0.1, elapsedSinceStartMillis: 8_000, pauseSpeedMps: threshold)
        XCTAssertTrue(pause.isPause)
    }

    func testSlowFixesInsideGraceAreNotPause() {
        let threshold = UsageType.TWO_WHEELERS.pauseSpeedMps()
        var pause = PauseDetection()
        pause.observe(speedMps: 0.1, elapsedSinceStartMillis: 1_000, pauseSpeedMps: threshold)
        pause.observe(speedMps: 0.1, elapsedSinceStartMillis: 2_000, pauseSpeedMps: threshold)
        pause.observe(speedMps: 0.1, elapsedSinceStartMillis: 4_999, pauseSpeedMps: threshold)
        XCTAssertFalse(pause.isPause)
    }

    func testFastFixResetsSlowStreakAndUnknownSpeedDoesNot() {
        let threshold = UsageType.TWO_WHEELERS.pauseSpeedMps()
        var reset = PauseDetection()
        reset.observe(speedMps: 0.1, elapsedSinceStartMillis: 6_000, pauseSpeedMps: threshold)
        reset.observe(speedMps: 0.1, elapsedSinceStartMillis: 7_000, pauseSpeedMps: threshold)
        reset.observe(speedMps: 5, elapsedSinceStartMillis: 8_000, pauseSpeedMps: threshold)
        reset.observe(speedMps: 0.1, elapsedSinceStartMillis: 9_000, pauseSpeedMps: threshold)
        reset.observe(speedMps: 0.1, elapsedSinceStartMillis: 10_000, pauseSpeedMps: threshold)
        XCTAssertFalse(reset.isPause)

        var unknown = PauseDetection()
        unknown.observe(speedMps: 0.1, elapsedSinceStartMillis: 6_000, pauseSpeedMps: threshold)
        unknown.observe(speedMps: 0.1, elapsedSinceStartMillis: 7_000, pauseSpeedMps: threshold)
        unknown.observe(speedMps: nil, elapsedSinceStartMillis: 8_000, pauseSpeedMps: threshold)
        unknown.observe(speedMps: 0.1, elapsedSinceStartMillis: 9_000, pauseSpeedMps: threshold)
        XCTAssertTrue(unknown.isPause)
        XCTAssertEqual(unknown.slowStreak, 3)
    }

    func testHeartbeatIsDueAtFiveSecondsAndHoldsThePreviousCoordinate() {
        XCTAssertFalse(StationaryHeartbeat.isDue(previousMillis: nil, currentMillis: 5_000))
        XCTAssertFalse(StationaryHeartbeat.isDue(previousMillis: 0, currentMillis: 4_999))
        XCTAssertTrue(StationaryHeartbeat.isDue(previousMillis: 0, currentMillis: 5_000))
        let previous = sample(t: 0, lat: 47, lon: 19, speed: 0)
        var current = sample(t: 5_000, lat: 48, lon: 20, speed: 0)
        current.altitude = 140
        let held = StationaryHeartbeat.hold(current: current, previous: previous)
        XCTAssertEqual(held.latitude, previous.latitude, accuracy: 0.0000001)
        XCTAssertEqual(held.longitude, previous.longitude, accuracy: 0.0000001)
        XCTAssertEqual(held.timestampMillis, 5_000)
        XCTAssertEqual(held.altitude, 140, accuracy: 0.001)
    }

    func testSmartDensityStoresAStationaryHeartbeatAsPause() {
        let usage = UsageType.TWO_WHEELERS
        let filter = usage.defaultFilter()
        let started: Int64 = 0
        var pause = PauseDetection()
        var previous: TrackFix?
        var stored: [LoggedFixDecision] = []
        let fixes = [
            sample(t: 0, lat: 47, lon: 19, speed: 20),
            sample(t: 2_000, lat: 47, lon: 19, speed: 0.1),
            sample(t: 4_000, lat: 47, lon: 19, speed: 0.1),
            sample(t: 6_000, lat: 47, lon: 19, speed: 0.1)
        ]
        for fix in fixes {
            let decision = LoggedFixAdmit.decide(
                previous: previous,
                current: fix,
                rawSpeedMps: fix.speedMps,
                startedAtMillis: started,
                pause: pause,
                filter: filter,
                densityMix: 0,
                usage: usage
            )
            pause = decision.pause
            if let point = decision.store {
                previous = point
                stored.append(decision)
            }
        }
        XCTAssertEqual(stored.count, 2)
        XCTAssertEqual(stored[0].kind, .START)
        XCTAssertEqual(stored[1].kind, .PAUSE)
        XCTAssertEqual(stored[1].store?.timestampMillis, 6_000)
        XCTAssertEqual(stored[1].store?.latitude ?? 0, 47, accuracy: 0.0000001)
    }

    func testGateScenarioKeepsTwoPauseRunsAndLimitsTheStopGap() {
        let usage = UsageType.TWO_WHEELERS
        let started: Int64 = 0
        var fixes: [(TrackFix, Float?)] = [
            (sample(t: 0, lat: 47, lon: 19, speed: 0.1), 0.1),
            (sample(t: 1_500, lat: 47, lon: 19, speed: 0.1), 0.1),
            (sample(t: 3_000, lat: 47, lon: 19, speed: 0.1), 0.1),
            (sample(t: 4_500, lat: 47, lon: 19, speed: 0.1), 0.1),
            (sample(t: 8_000, lat: 47.002, lon: 19, speed: 20), 20),
            (sample(t: 11_000, lat: 47.004, lon: 19, speed: 20), 20),
            (sample(t: 13_000, lat: 47.004, lon: 19, speed: 0.1), 0.1),
            (sample(t: 15_000, lat: 47.004, lon: 19, speed: 0.1), 0.1),
            (sample(t: 16_000, lat: 47.004, lon: 19, speed: 0.1), 0.1),
            (sample(t: 19_000, lat: 47.006, lon: 19, speed: 20), 20),
            (sample(t: 21_000, lat: 47.006, lon: 19, speed: 0.1), 0.1),
            (sample(t: 23_000, lat: 47.006, lon: 19, speed: 0.1), 0.1),
            (sample(t: 24_000, lat: 47.006, lon: 19, speed: 0.1), 0.1),
            (sample(t: 27_000, lat: 47.00605, lon: 19, speed: 0.1), 0.1)
        ]
        let events = admit(fixes, usage: usage, started: started)
        XCTAssertFalse(events.contains { $0.kind == .PAUSE && $0.timestampMillis < 5_000 })
        let stopTime: Int64 = 27_500
        var withStop = events
        if let last = events.last {
            withStop.append(TrackLogEvent(
                timestampMillis: stopTime,
                latitude: last.latitude,
                longitude: last.longitude,
                altitude: last.altitude,
                speedMps: 0,
                kind: .STOP
            ))
        }
        let markers = TrackLogExport.markers(withStop)
        let pauses = markers.filter { $0.kind == .PAUSE }
        XCTAssertEqual(pauses.count, 2)
        XCTAssertEqual(markers.last?.kind, .STOP)
        XCTAssertLessThan(pauses[1].event.timestampMillis, stopTime)
        let lastTrack = TrackLogExport.path(withStop).last
        XCTAssertNotNil(lastTrack)
        XCTAssertLessThanOrEqual(stopTime - (lastTrack?.timestampMillis ?? 0), 5_000)
        if let lastTrack, let second = pauses.last {
            let gap = FixAcceptance.haversineMeters(
                second.event.latitude, second.event.longitude, lastTrack.latitude, lastTrack.longitude
            )
            XCTAssertGreaterThan(gap, 1)
        }
    }

    func testMovingSmartFixesStayStoredWithoutAHeartbeatDuplicate() {
        let usage = UsageType.TWO_WHEELERS
        var fixes: [(TrackFix, Float?)] = []
        for index in 0..<6 {
            let fix = sample(t: Int64(index) * 3_000, lat: 47 + Double(index) * 0.002, lon: 19, speed: 30)
            fixes.append((fix, 30))
        }
        let events = admit(fixes, usage: usage, started: 0)
        XCTAssertEqual(events.count, fixes.count)
        XCTAssertEqual(events.first?.kind, .START)
        XCTAssertTrue(events.dropFirst().allSatisfy { $0.kind == .MOVE })
        let times = events.map(\.timestampMillis)
        XCTAssertEqual(Set(times).count, times.count)
    }

    func testNavigationAccuracyIsOnlyForLoggingVehicles() {
        XCTAssertTrue(LoggingLocationAccuracy.wantsNavigation(usage: .TWO_WHEELERS, logging: true))
        XCTAssertTrue(LoggingLocationAccuracy.wantsNavigation(usage: .FOUR_WHEELERS, logging: true))
        XCTAssertTrue(LoggingLocationAccuracy.wantsNavigation(usage: .WATERCRAFT, logging: true))
        XCTAssertFalse(LoggingLocationAccuracy.wantsNavigation(usage: .TWO_WHEELERS, logging: false))
        XCTAssertFalse(LoggingLocationAccuracy.wantsNavigation(usage: .AIRCRAFT, logging: true))
        XCTAssertFalse(LoggingLocationAccuracy.wantsNavigation(usage: .RUNNER, logging: true))
        XCTAssertFalse(LoggingLocationAccuracy.wantsNavigation(usage: .BICYCLE, logging: true))
        XCTAssertFalse(LoggingLocationAccuracy.wantsNavigation(usage: .WALKING_HIKE, logging: true))
    }

    func testPlausibleMslIgnoresTheEllipsoid() {
        XCTAssertEqual(GpsAltitude.pick(gnssMsl: 95.7, fusedMsl: nil, gnssEllipsoid: 140, fusedEllipsoid: 150), 95.7)
        XCTAssertNil(GpsAltitude.pick(gnssMsl: nil, fusedMsl: nil, gnssEllipsoid: 140, fusedEllipsoid: 150))
        XCTAssertNil(GpsAltitude.pick(gnssMsl: -500, fusedMsl: nil, gnssEllipsoid: 140, fusedEllipsoid: nil))
    }

    func testGpxRoundsCoordinatesAndElevationWithoutChangingTheValue() {
        let latitude = 47.12345678901234
        let longitude = -19.98765432109876
        let point = GeoPoint(latitude: latitude, longitude: longitude, altitude: 242.26)
        let gpx = GpxExporter.export(GpxDocument(tracks: [
            GpxTrack(
                name: "round",
                points: [GpxTrackPoint(point: point, timestampMillis: 0)],
                waypoints: [GpxWaypoint(name: "A", point: point, timestampMillis: 0)]
            )
        ]))
        XCTAssertTrue(gpx.contains("lat=\"47.1234568\""))
        XCTAssertTrue(gpx.contains("lon=\"-19.9876543\""))
        XCTAssertTrue(gpx.contains("<ele>242.3</ele>"))
        XCTAssertFalse(gpx.contains("47.123456789"))
        let finite = 47.5
        XCTAssertEqual(GpxText.coordinate(finite), "47.5000000")
        XCTAssertEqual(finite, 47.5)
        XCTAssertEqual(GpxText.coordinate(47.12345675), "47.1234568")
        XCTAssertEqual(GpxText.coordinate(.nan), "0")
        XCTAssertEqual(GpxText.coordinate(.infinity), "0")
        XCTAssertEqual(GpxText.elevation(.nan), "0")
        XCTAssertFalse(gpx.contains("nan"))
        XCTAssertFalse(gpx.contains("inf"))
    }

    func testPauseBesideStopStaysWhenTheStandIsLongerThanFiveSeconds() {
        let pause = TrackLogEvent(timestampMillis: 1_000, latitude: 47, longitude: 19, altitude: 100, speedMps: 0, kind: .PAUSE)
        let same = TrackLogEvent(timestampMillis: 22_000, latitude: 47, longitude: 19, altitude: 100, speedMps: 0, kind: .MOVE)
        let briefStop = TrackLogEvent(timestampMillis: 2_000, latitude: 47, longitude: 19, altitude: 100, speedMps: 0, kind: .STOP)
        let longStop = TrackLogEvent(timestampMillis: 23_000, latitude: 47, longitude: 19, altitude: 100, speedMps: 0, kind: .STOP)
        let start = TrackLogEvent(timestampMillis: 0, latitude: 46, longitude: 18, altitude: 100, speedMps: 1, kind: .START)
        let away = TrackLogEvent(timestampMillis: 10_000, latitude: 47.01, longitude: 19.01, altitude: 100, speedMps: 0, kind: .PAUSE)
        XCTAssertFalse(TrackLogExport.markers([start, pause, same, briefStop]).contains { $0.kind == .PAUSE })
        let kept = TrackLogExport.markers([start, pause, same, longStop])
        XCTAssertTrue(kept.contains { $0.kind == .PAUSE })
        XCTAssertTrue(kept.contains { $0.kind == .STOP })
        let distant = TrackLogExport.markers([
            start,
            away,
            TrackLogEvent(timestampMillis: 20_000, latitude: 47.02, longitude: 19.02, altitude: 100, speedMps: 0, kind: .MOVE),
            TrackLogEvent(timestampMillis: 21_000, latitude: 47.02, longitude: 19.02, altitude: 100, speedMps: 0, kind: .STOP)
        ])
        XCTAssertTrue(distant.contains { $0.kind == .PAUSE })
    }

    private func admit(_ fixes: [(TrackFix, Float?)], usage: UsageType, started: Int64) -> [TrackLogEvent] {
        var pause = PauseDetection()
        var previous: TrackFix?
        var events: [TrackLogEvent] = []
        for (fix, raw) in fixes {
            let decision = LoggedFixAdmit.decide(
                previous: previous,
                current: fix,
                rawSpeedMps: raw,
                startedAtMillis: started,
                pause: pause,
                filter: usage.defaultFilter(),
                densityMix: 0,
                usage: usage
            )
            pause = decision.pause
            if let stored = decision.store, let kind = decision.kind {
                previous = stored
                events.append(TrackLogEvent(
                    timestampMillis: stored.timestampMillis,
                    latitude: stored.latitude,
                    longitude: stored.longitude,
                    altitude: stored.altitude,
                    speedMps: raw,
                    kind: kind
                ))
            }
        }
        return events
    }

    private func sample(t: Int64, lat: Double, lon: Double, speed: Float) -> TrackFix {
        TrackFix(
            timestampMillis: t,
            latitude: lat,
            longitude: lon,
            altitude: 100,
            speedMps: speed,
            bearing: 0,
            accuracyMeters: 5,
            satellitesInFix: -1
        )
    }
}

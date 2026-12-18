import Foundation
import XCTest
@testable import gtl

final class SpeedPlausibilityTests: XCTestCase {
    func testNegativeSpeedAndNegativeAccuracyAreNotUsable() {
        XCTAssertFalse(GpsSpeed.isUsable(speed: -1, speedAccuracy: 0.5))
        XCTAssertFalse(GpsSpeed.isUsable(speed: 20, speedAccuracy: -1))
        XCTAssertFalse(GpsSpeed.isUsable(speed: .nan, speedAccuracy: 1))
        XCTAssertFalse(GpsSpeed.isUsable(speed: 20, speedAccuracy: .infinity))
        XCTAssertTrue(GpsSpeed.isUsable(speed: 0, speedAccuracy: 0))
        XCTAssertTrue(GpsSpeed.isUsable(speed: 20, speedAccuracy: 1))
    }

    func testKnownSlowSpeedHoldsTheOutput() {
        let filter = KalmanTrackFilter()
        let first = fix(t: 0, east: 0, speed: 0.2)
        let start = filter.observe(first, usage: .FOUR_WHEELERS, strength: .MEDIUM, stationaryLock: true, speedKnown: true)
        var held = first
        held.timestampMillis = 1_000
        let output = filter.observe(held, usage: .FOUR_WHEELERS, strength: .MEDIUM, stationaryLock: true, speedKnown: true)
        XCTAssertEqual(output.latitude, start.latitude, accuracy: 0.0000001)
        XCTAssertEqual(output.longitude, start.longitude, accuracy: 0.0000001)
        XCTAssertEqual(output.speedMps, 0, accuracy: 0.05)
    }

    func testUnknownSpeedDoesNotLockAMovingCar() {
        let filter = KalmanTrackFilter()
        for index in 0...15 {
            let sample = fix(t: Int64(index) * 1_000, east: Double(index) * 20, speed: 20)
            _ = filter.observe(sample, usage: .FOUR_WHEELERS, strength: .MEDIUM, stationaryLock: true, speedKnown: true)
        }
        let moved = fix(t: 20_000, east: 15 * 20 + 100, speed: 0)
        let output = filter.observe(moved, usage: .FOUR_WHEELERS, strength: .MEDIUM, stationaryLock: true, speedKnown: false)
        let error = FixAcceptance.haversineMeters(output.latitude, output.longitude, moved.latitude, moved.longitude)
        XCTAssertLessThan(error, 30)
        XCTAssertGreaterThan(output.speedMps, 10)
    }

    func testUnknownSpeedCanLockWhenTheCarHasNotMoved() {
        let filter = KalmanTrackFilter()
        let first = fix(t: 0, east: 0, speed: 0, bearing: 0)
        _ = filter.observe(first, usage: .FOUR_WHEELERS, strength: .MEDIUM, stationaryLock: true, speedKnown: true)
        var still = first
        still.timestampMillis = 1_000
        still.speedMps = 50
        let output = filter.observe(still, usage: .FOUR_WHEELERS, strength: .MEDIUM, stationaryLock: true, speedKnown: false)
        XCTAssertEqual(output.latitude, first.latitude, accuracy: 0.0000001)
        XCTAssertEqual(output.longitude, first.longitude, accuracy: 0.0000001)
        XCTAssertEqual(output.speedMps, 0, accuracy: 0.05)
    }

    func testHeartbeatDoesNotFreezeARawPointThatMoved() {
        let previous = fix(t: 0, east: 0, speed: 20)
        var current = previous
        current.timestampMillis = 5_000
        let decision = LoggedFixAdmit.decide(
            previous: previous,
            current: current,
            rawSpeedMps: nil,
            startedAtMillis: 0,
            pause: PauseDetection(),
            filter: UsageType.FOUR_WHEELERS.defaultFilter(),
            densityMix: 0,
            usage: .FOUR_WHEELERS,
            rawLatitude: north(of: previous.latitude, meters: 116),
            rawLongitude: previous.longitude
        )
        XCTAssertNil(decision.store)
    }

    func testHeartbeatHoldsARawPointThatStayedPut() {
        let previous = fix(t: 0, east: 0, speed: 0, bearing: 0)
        var current = previous
        current.timestampMillis = 5_000
        let decision = LoggedFixAdmit.decide(
            previous: previous,
            current: current,
            rawSpeedMps: 0,
            startedAtMillis: 0,
            pause: PauseDetection(),
            filter: UsageType.FOUR_WHEELERS.defaultFilter(),
            densityMix: 0,
            usage: .FOUR_WHEELERS,
            rawLatitude: north(of: previous.latitude, meters: 5),
            rawLongitude: previous.longitude
        )
        XCTAssertEqual(decision.store?.latitude ?? -1, previous.latitude, accuracy: 0.0000001)
        XCTAssertEqual(decision.store?.longitude ?? -1, previous.longitude, accuracy: 0.0000001)
    }

    func testJumpKeepsThePreviousSpeedWhenTheChipDisagrees() {
        let filter = warmFilter()
        let jump = fix(t: 16_000, east: 15 * 20 + 116, speed: 64.4)
        let output = filter.observe(jump, usage: .FOUR_WHEELERS, strength: .MEDIUM, stationaryLock: true, speedKnown: true)
        XCTAssertGreaterThan(output.speedMps, 10)
        XCTAssertLessThan(output.speedMps, 30)
    }

    func testJumpAdoptsTheChipSpeedWhenItAgreesWithTheSegment() {
        let filter = warmFilter()
        let jump = fix(t: 16_000, east: 15 * 20 + 116, speed: 116)
        let output = filter.observe(jump, usage: .FOUR_WHEELERS, strength: .MEDIUM, stationaryLock: true, speedKnown: true)
        XCTAssertGreaterThan(output.speedMps, 80)
        XCTAssertLessThan(output.speedMps, 140)
    }

    func testConsistentPositionIgnoresADopplerSpike() {
        let filter = warmFilter()
        let next = fix(t: 16_000, east: 15 * 20 + 20, speed: 64.4)
        let output = filter.observe(next, usage: .FOUR_WHEELERS, strength: .MEDIUM, stationaryLock: true, speedKnown: true)
        XCTAssertGreaterThan(output.speedMps, 10)
        XCTAssertLessThan(output.speedMps, 30)
    }

    func testHeldPointThenOneSecondJumpDoesNotSetTheMaximum() {
        let stats = TrackStatsCalculator.compute(spikeTrack())
        XCTAssertGreaterThan(stats.maxSpeedMps, 15)
        XCTAssertLessThan(stats.maxSpeedMps, 25)
    }

    func testSustainedMotorwaySpeedStaysTheMaximum() {
        let speed = 163.0 / 3.6
        let stats = TrackStatsCalculator.compute(steady(speed: speed, segmentSeconds: 3, count: 6, stored: Float(speed)))
        XCTAssertEqual(stats.maxSpeedMps, Float(speed), accuracy: 1)
    }

    func testStoredChipSpeedDoesNotRaiseTheMaximumAboveThePath() {
        let stats = TrackStatsCalculator.compute(steady(speed: 20, segmentSeconds: 1, count: 8, stored: 64))
        XCTAssertEqual(stats.maxSpeedMps, 20, accuracy: 1)
        XCTAssertLessThan(stats.maxSpeedMps, 30)
    }

    func testSustainedAircraftSpeedIsKept() {
        let stats = TrackStatsCalculator.compute(steady(speed: 80, segmentSeconds: 4, count: 5, stored: 80))
        XCTAssertEqual(stats.maxSpeedMps, 80, accuracy: 2)
    }

    func testZeroAndNegativeIntervalsDoNotProduceAnInfiniteMaximum() {
        let zero = TrackStatsCalculator.compute([
            sample(t: 0, north: 0, speed: 10),
            sample(t: 0, north: 1_000, speed: 10)
        ])
        XCTAssertEqual(zero.maxSpeedMps, 0, accuracy: 0.001)
        XCTAssertTrue(zero.maxSpeedMps.isFinite)
        let backward = TrackStatsCalculator.compute([
            sample(t: 5_000, north: 0, speed: 10),
            sample(t: 1_000, north: 500, speed: 10)
        ])
        XCTAssertEqual(backward.maxSpeedMps, 0, accuracy: 0.001)
        XCTAssertTrue(backward.maxSpeedMps.isFinite)
        let brief = TrackStatsCalculator.compute([
            sample(t: 0, north: 0, speed: 20),
            sample(t: 1_000, north: 20, speed: 20),
            sample(t: 1_200, north: 1_000, speed: 64)
        ])
        XCTAssertEqual(brief.maxSpeedMps, 20, accuracy: 1)
        XCTAssertTrue(brief.maxSpeedMps.isFinite)
    }

    func testEmptyAndShortTracks() {
        XCTAssertEqual(TrackStatsCalculator.compute([]).maxSpeedMps, 0, accuracy: 0.001)
        XCTAssertEqual(TrackStatsCalculator.compute([sample(t: 0, north: 0, speed: 40)]).maxSpeedMps, 0, accuracy: 0.001)
        let pair = [
            sample(t: 0, north: 0, speed: 1),
            sample(t: 2_000, north: 40, speed: 1)
        ]
        let stats = TrackStatsCalculator.compute(pair)
        XCTAssertEqual(stats.maxSpeedMps, 20, accuracy: 0.5)
    }

    func testFoldMatchesComputeOnTheSpikeTrack() {
        let rows = spikeTrack()
        var fold = TrackStatsFold()
        var previous: TrackSample?
        for row in rows {
            fold.add(row, previous: previous)
            previous = row
        }
        XCTAssertEqual(fold.stats, TrackStatsCalculator.compute(rows))
    }

    func testAverageStaysDistanceOverMovingTime() {
        let rows = steady(speed: 20, segmentSeconds: 1, count: 10, stored: 20)
        let stats = TrackStatsCalculator.compute(rows)
        XCTAssertEqual(stats.averageSpeedMps, 20, accuracy: 0.5)
        XCTAssertEqual(stats.maxSpeedMps, 20, accuracy: 1)
    }

    private func warmFilter() -> KalmanTrackFilter {
        let filter = KalmanTrackFilter()
        for index in 0...15 {
            let sample = fix(t: Int64(index) * 1_000, east: Double(index) * 20, speed: 20)
            _ = filter.observe(sample, usage: .FOUR_WHEELERS, strength: .MEDIUM, stationaryLock: true, speedKnown: true)
        }
        return filter
    }

    private func fix(t: Int64, east: Double, speed: Float, bearing: Float = 90) -> TrackFix {
        TrackFix(
            timestampMillis: t,
            latitude: 47,
            longitude: 19 + east / metersPerDegreeLongitude(47),
            altitude: 100,
            speedMps: speed,
            bearing: bearing,
            accuracyMeters: 5,
            satellitesInFix: 8
        )
    }

    private func spikeTrack() -> [TrackSample] {
        let cruise = 70.0 / 3.6
        let step = cruise * 4
        return [
            sample(t: 0, north: 0, speed: Float(cruise)),
            sample(t: 4_000, north: step, speed: Float(cruise)),
            sample(t: 9_000, north: step, speed: 0),
            sample(t: 10_000, north: step + 116, speed: 64.4),
            sample(t: 14_000, north: step + 116 + step, speed: Float(cruise)),
            sample(t: 18_000, north: step + 116 + step * 2, speed: Float(cruise))
        ]
    }

    private func steady(speed: Double, segmentSeconds: Int64, count: Int, stored: Float) -> [TrackSample] {
        var rows: [TrackSample] = []
        for index in 0...count {
            let north = speed * Double(segmentSeconds) * Double(index)
            rows.append(sample(t: segmentSeconds * 1_000 * Int64(index), north: north, speed: stored))
        }
        return rows
    }

    private func sample(t: Int64, north: Double, speed: Float) -> TrackSample {
        TrackSample(
            timestampMillis: t,
            latitude: 47 + north / metersPerDegreeLatitude,
            longitude: 19,
            altitude: 100,
            speedMps: speed,
            bearing: 0,
            ambientTemperature: nil,
            eventKind: .MOVE
        )
    }

    private func north(of latitude: Double, meters: Double) -> Double {
        latitude + meters / metersPerDegreeLatitude
    }

    private var metersPerDegreeLatitude: Double { 6_371_000.0 * .pi / 180 }

    private func metersPerDegreeLongitude(_ latitude: Double) -> Double {
        metersPerDegreeLatitude * cos(latitude * .pi / 180)
    }
}

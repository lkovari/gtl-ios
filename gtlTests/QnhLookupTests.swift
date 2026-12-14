import XCTest
@testable import gtl

final class QnhLookupTests: XCTestCase {
    func testNearbyMetarBeatsTheModelAndADistantOneDoesNot() {
        let now: Int64 = 1_700_000_000_000
        let here = (lat: 47.0, lon: 19.0)
        let close = metar(lat: 47.0, lon: 19.2, altim: 1020, observed: now - 10 * 60_000, icao: "LHBP")
        let mid = metar(lat: 47.0, lon: 19.7, altim: 1004, observed: now - 10 * 60_000, icao: "LHNY")
        let closeDistance = FixAcceptance.haversineMeters(here.lat, here.lon, close.latitude, close.longitude)
        let midDistance = FixAcceptance.haversineMeters(here.lat, here.lon, mid.latitude, mid.longitude)
        XCTAssertLessThan(closeDistance, 30_000)
        XCTAssertGreaterThan(midDistance, 30_000)
        XCTAssertLessThan(midDistance, 100_000)
        let won = QnhLookup.choose(modelHpa: 1010, metars: [close], latitude: here.lat, longitude: here.lon, usage: .TWO_WHEELERS, nowMillis: now)
        XCTAssertEqual(won?.origin, .metar)
        XCTAssertEqual(won?.hpa, 1020)
        XCTAssertEqual(won?.icao, "LHBP")
        let lost = QnhLookup.choose(modelHpa: 1010, metars: [mid], latitude: here.lat, longitude: here.lon, usage: .TWO_WHEELERS, nowMillis: now)
        XCTAssertEqual(lost?.origin, .model)
        XCTAssertEqual(lost?.hpa, 1010)
        let aircraft = QnhLookup.choose(modelHpa: 1010, metars: [mid], latitude: here.lat, longitude: here.lon, usage: .AIRCRAFT, nowMillis: now)
        XCTAssertEqual(aircraft?.origin, .metar)
        XCTAssertEqual(aircraft?.hpa, 1004)
    }

    func testStaleOrMissingAltimDropsTheReport() {
        let now: Int64 = 1_700_000_000_000
        let stale = metar(lat: 47, lon: 19, altim: 1020, observed: now - 91 * 60_000, icao: "LHBP")
        let missing = MetarReport(altimHpa: nil, obsTimeMillis: now, latitude: 47, longitude: 19, icaoId: "LHBP")
        let choice = QnhLookup.choose(modelHpa: 1011, metars: [stale, missing], latitude: 47, longitude: 19, usage: .TWO_WHEELERS, nowMillis: now)
        XCTAssertEqual(choice?.origin, .model)
        let fallback = QnhLookup.choose(modelHpa: nil, metars: [stale], latitude: 47, longitude: 19, usage: .TWO_WHEELERS, nowMillis: now)
        XCTAssertNil(fallback)
    }

    func testManualOrOpenRecordingBlocksTheWrite() {
        XCTAssertFalse(QnhLookup.mayWrite(manual: true, logging: false))
        XCTAssertFalse(QnhLookup.mayWrite(manual: false, logging: true))
        XCTAssertTrue(QnhLookup.mayWrite(manual: false, logging: false))
        XCTAssertFalse(QnhLookup.mayApplyFetch(manual: true, logging: false, sliderEditing: false, calibrated: false))
        XCTAssertFalse(QnhLookup.mayApplyFetch(manual: false, logging: false, sliderEditing: true, calibrated: false))
        XCTAssertFalse(QnhLookup.mayApplyFetch(manual: false, logging: true, sliderEditing: false, calibrated: true))
        XCTAssertTrue(QnhLookup.mayApplyFetch(manual: false, logging: true, sliderEditing: false, calibrated: false))
    }

    func testRoundingClampsAndKeepsTheSign() {
        XCTAssertEqual(QnhLookup.roundQnh(899.6), 900)
        XCTAssertEqual(QnhLookup.roundQnh(1100.6), 1100)
        XCTAssertEqual(QnhLookup.roundQnh(1013.5), 1014)
        XCTAssertEqual(QnhLookup.roundQnh(1013.4), 1013)
        XCTAssertEqual(QnhLookup.roundCoordinate(-21.6555), -21.656, accuracy: 0.0001)
        XCTAssertEqual(QnhLookup.roundCoordinate(48.3954), 48.395, accuracy: 0.0001)
        let box = QnhLookup.bbox(lat: 48.395, lon: 21.656, delta: 0.5)
        XCTAssertEqual(box.minLat, 47.895, accuracy: 0.0001)
        XCTAssertEqual(box.minLon, 21.156, accuracy: 0.0001)
        XCTAssertEqual(box.maxLat, 48.895, accuracy: 0.0001)
        XCTAssertEqual(box.maxLon, 22.156, accuracy: 0.0001)
    }

    func testObsTimeUnitsMatchAndParsersReadTheFixedSamples() {
        let seconds = QnhLookup.obsMillis(1_700_000_000)
        let millis = QnhLookup.obsMillis(1_700_000_000_000)
        XCTAssertEqual(seconds, millis)
        let model = """
        {"properties":{"timeseries":[{"data":{"instant":{"details":{"air_pressure_at_sea_level":1016.4}}}}]}}
        """.data(using: .utf8) ?? Data()
        XCTAssertEqual(QnhLookup.parseModel(model) ?? 0, 1016.4, accuracy: 0.01)
        let metar = """
        [{"icaoId":"LHBP","lat":47.43,"lon":19.26,"altim":1024,"obsTime":1700000000,"slp":1020}]
        """.data(using: .utf8) ?? Data()
        let parsed = QnhLookup.parseMetars(metar)
        XCTAssertEqual(parsed.count, 1)
        XCTAssertEqual(parsed[0].altimHpa ?? 0, 1024, accuracy: 0.01)
        XCTAssertEqual(parsed[0].icaoId, "LHBP")
        XCTAssertEqual(parsed[0].obsTimeMillis, 1_700_000_000_000)
    }

    @MainActor
    func testStoredQnhSurvivesMissingKeysAndRoundTripsTheNewOnes() {
        let name = "qnh-settings-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name) ?? .standard
        defaults.removePersistentDomain(forName: name)
        let store = SettingsStore(defaults: defaults)
        let loaded = store.load()
        XCTAssertEqual(loaded.qnhHpa, BaroAltitude.standardAtmosphereHpa)
        XCTAssertFalse(loaded.qnhManual)
        XCTAssertEqual(loaded.qnhOrigin, "")
        var settings = loaded
        settings.qnhHpa = 1022
        settings.qnhManual = true
        settings.qnhOrigin = QnhOrigin.manual.rawValue
        settings.usageType = .BICYCLE
        store.save(settings)
        let again = store.load()
        XCTAssertEqual(again.qnhHpa, 1022)
        XCTAssertTrue(again.qnhManual)
        XCTAssertEqual(again.qnhOrigin, "MANUAL")
        XCTAssertEqual(again.usageType, .BICYCLE)
        defaults.removePersistentDomain(forName: name)
    }

    func testOffsetUsesTheQnhItIsGiven() {
        let atStandard = BaroAltitude.offsetHpa(pressureHpa: 1000, gpsMeters: 100, qnhHpa: BaroAltitude.standardAtmosphereHpa)
        let atFetched = BaroAltitude.offsetHpa(pressureHpa: 1000, gpsMeters: 100, qnhHpa: 1025)
        XCTAssertNotEqual(atStandard, atFetched)
    }

    private func metar(lat: Double, lon: Double, altim: Float, observed: Int64, icao: String) -> MetarReport {
        MetarReport(altimHpa: altim, obsTimeMillis: observed, latitude: lat, longitude: lon, icaoId: icao)
    }
}

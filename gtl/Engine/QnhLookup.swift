import Foundation

enum QnhOrigin: String, Equatable {
    case model = "MODEL"
    case metar = "METAR"
    case manual = "MANUAL"
}

struct MetarReport: Equatable {
    var altimHpa: Float?
    var obsTimeMillis: Int64?
    var latitude: Double
    var longitude: Double
    var icaoId: String?
}

struct QnhChoice: Equatable {
    var hpa: Float
    var origin: QnhOrigin
    var icao: String?
    var distanceKm: Int?
}

enum QnhLookup {
    static let metarFreshMillis: Int64 = 90 * 60 * 1000
    static let groundRadiusMeters = 30_000.0
    static let aircraftRadiusMeters = 100_000.0
    static let fallbackRadiusMeters = 100_000.0
    private static let posix = Locale(identifier: "en_US_POSIX")

    static func roundCoordinate(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        let text = String(format: "%.3f", locale: posix, value)
        return Double(text) ?? 0
    }

    static func bbox(lat: Double, lon: Double, delta: Double) -> (minLat: Double, minLon: Double, maxLat: Double, maxLon: Double) {
        let latitude = roundCoordinate(lat)
        let longitude = roundCoordinate(lon)
        return (
            roundCoordinate(latitude - delta),
            roundCoordinate(longitude - delta),
            roundCoordinate(latitude + delta),
            roundCoordinate(longitude + delta)
        )
    }

    static func roundQnh(_ hpa: Float) -> Float {
        guard hpa.isFinite else { return BaroAltitude.clampQnh(BaroAltitude.standardAtmosphereHpa) }
        let clamped = BaroAltitude.clampQnh(hpa)
        let rounded: Float = clamped >= 0 ? floor(clamped + 0.5) : ceil(clamped - 0.5)
        return BaroAltitude.clampQnh(rounded)
    }

    static func mayWrite(manual: Bool, logging: Bool) -> Bool {
        !manual && !logging
    }

    static func mayApplyFetch(manual: Bool, logging: Bool, sliderEditing: Bool, calibrated: Bool) -> Bool {
        if manual || sliderEditing { return false }
        if logging && calibrated { return false }
        return true
    }

    static func choose(
        modelHpa: Float?,
        metars: [MetarReport],
        latitude: Double,
        longitude: Double,
        usage: UsageType,
        nowMillis: Int64
    ) -> QnhChoice? {
        let ranked = metars.compactMap { report -> (MetarReport, Double, Float)? in
            guard let altim = report.altimHpa, altim.isFinite,
                  let observed = report.obsTimeMillis,
                  report.latitude.isFinite, report.longitude.isFinite,
                  nowMillis >= observed,
                  nowMillis - observed <= metarFreshMillis else { return nil }
            let distance = FixAcceptance.haversineMeters(latitude, longitude, report.latitude, report.longitude)
            return (report, distance, altim)
        }.sorted { $0.1 < $1.1 }
        let preferred = usage == .AIRCRAFT ? aircraftRadiusMeters : groundRadiusMeters
        if let nearest = ranked.first, nearest.1 <= preferred {
            return metarChoice(nearest.0, altim: nearest.2, distance: nearest.1)
        }
        if let modelHpa, modelHpa.isFinite {
            return QnhChoice(hpa: roundQnh(modelHpa), origin: .model, icao: nil, distanceKm: nil)
        }
        if let nearest = ranked.first, nearest.1 <= fallbackRadiusMeters {
            return metarChoice(nearest.0, altim: nearest.2, distance: nearest.1)
        }
        return nil
    }

    static func parseModel(_ data: Data) -> Float? {
        guard let root = jsonObject(data) as? [String: Any],
              let properties = root["properties"] as? [String: Any],
              let timeseries = properties["timeseries"] as? [Any],
              let first = timeseries.first as? [String: Any],
              let instant = first["data"] as? [String: Any],
              let details = (instant["instant"] as? [String: Any])?["details"] as? [String: Any],
              let pressure = finiteDouble(details["air_pressure_at_sea_level"]) else { return nil }
        return Float(pressure)
    }

    static func parseMetars(_ data: Data) -> [MetarReport] {
        guard let rows = jsonObject(data) as? [Any] else { return [] }
        return rows.compactMap { row in
            guard let fields = row as? [String: Any] else { return nil }
            let observed = finiteDouble(fields["obsTime"]).flatMap(obsMillis)
            return MetarReport(
                altimHpa: finiteDouble(fields["altim"]).map { Float($0) },
                obsTimeMillis: observed,
                latitude: finiteDouble(fields["lat"]) ?? .nan,
                longitude: finiteDouble(fields["lon"]) ?? .nan,
                icaoId: fields["icaoId"] as? String
            )
        }
    }

    static func obsMillis(_ value: Double) -> Int64? {
        guard value.isFinite, value > 0 else { return nil }
        if value < 1e12 { return Int64((value * 1000).rounded()) }
        return Int64(value.rounded())
    }

    private static func metarChoice(_ report: MetarReport, altim: Float, distance: Double) -> QnhChoice {
        let kilometers = Int((distance / 1000).rounded())
        let icao = report.icaoId?.trimmingCharacters(in: .whitespacesAndNewlines)
        return QnhChoice(
            hpa: roundQnh(altim),
            origin: .metar,
            icao: (icao?.isEmpty == false) ? icao : nil,
            distanceKm: kilometers
        )
    }

    private static func jsonObject(_ data: Data) -> Any? {
        try? JSONSerialization.jsonObject(with: data)
    }

    private static func finiteDouble(_ value: Any?) -> Double? {
        guard let number = value as? NSNumber else { return nil }
        let double = number.doubleValue
        return double.isFinite ? double : nil
    }
}

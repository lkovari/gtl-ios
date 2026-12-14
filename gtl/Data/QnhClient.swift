import Foundation

struct QnhFetchResult: Equatable {
    var choice: QnhChoice?
    var failure: String?
    var latitude: Double
    var longitude: Double
}

enum QnhClient {
    static let userAgent = "GPS Track Logger (com.lkovari.mobile.apps.gtl; laszlo.kovary@gmail.com)"
    static let timeout: TimeInterval = 4

    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = timeout
        configuration.waitsForConnectivity = false
        return URLSession(configuration: configuration)
    }()

    static func fetch(latitude: Double, longitude: Double, usage: UsageType, nowMillis: Int64) async -> QnhFetchResult {
        let lat = QnhLookup.roundCoordinate(latitude)
        let lon = QnhLookup.roundCoordinate(longitude)
        let modelResult = await load(url: modelURL(lat: lat, lon: lon))
        let metarResult = await metars(lat: lat, lon: lon)
        let model = modelResult.value.flatMap { QnhLookup.parseModel($0) }
        let reports = metarResult.value.map { QnhLookup.parseMetars($0) } ?? []
        let choice = QnhLookup.choose(
            modelHpa: model,
            metars: reports,
            latitude: lat,
            longitude: lon,
            usage: usage,
            nowMillis: nowMillis
        )
        if let choice {
            return QnhFetchResult(choice: choice, failure: nil, latitude: lat, longitude: lon)
        }
        let failure = modelResult.failure ?? metarResult.failure ?? "empty"
        return QnhFetchResult(choice: nil, failure: failure, latitude: lat, longitude: lon)
    }

    private static func modelURL(lat: Double, lon: Double) -> URL? {
        var parts = URLComponents(string: "https://api.met.no/weatherapi/locationforecast/2.0/compact")
        parts?.queryItems = [
            URLQueryItem(name: "lat", value: String(format: "%.3f", locale: Locale(identifier: "en_US_POSIX"), lat)),
            URLQueryItem(name: "lon", value: String(format: "%.3f", locale: Locale(identifier: "en_US_POSIX"), lon))
        ]
        return parts?.url
    }

    private static func metars(lat: Double, lon: Double) async -> LoadResult {
        let first = await load(url: metarURL(lat: lat, lon: lon, delta: 0.5))
        if first.failure == nil, let data = first.value, emptyArray(data) {
            return await load(url: metarURL(lat: lat, lon: lon, delta: 1))
        }
        return first
    }

    private static func metarURL(lat: Double, lon: Double, delta: Double) -> URL? {
        let box = QnhLookup.bbox(lat: lat, lon: lon, delta: delta)
        let bbox = String(
            format: "%.3f,%.3f,%.3f,%.3f",
            locale: Locale(identifier: "en_US_POSIX"),
            box.minLat, box.minLon, box.maxLat, box.maxLon
        )
        var parts = URLComponents(string: "https://aviationweather.gov/api/data/metar")
        parts?.queryItems = [
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "bbox", value: bbox)
        ]
        return parts?.url
    }

    private static func load(url: URL?) async -> LoadResult {
        guard let url else { return LoadResult(value: nil, failure: "unreachable") }
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        do {
            let (data, response) = try await session.data(for: request)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                return LoadResult(value: nil, failure: "http")
            }
            return LoadResult(value: data, failure: nil)
        } catch {
            return LoadResult(value: nil, failure: token(error))
        }
    }

    private static func emptyArray(_ data: Data) -> Bool {
        guard let rows = try? JSONSerialization.jsonObject(with: data) as? [Any] else { return false }
        return rows.isEmpty
    }

    private static func token(_ error: Error) -> String {
        guard let urlError = error as? URLError else { return "unreachable" }
        if urlError.code == .timedOut { return "timeout" }
        return "unreachable"
    }

    private struct LoadResult {
        var value: Data?
        var failure: String?
    }
}

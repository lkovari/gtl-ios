import Foundation

/// Bounds from the headers of the mirror's map files, read on 2026-12-20.
/// No two regions overlap by more than a quarter, so half is a safe limit even when a newer file has slightly different bounds.
enum MapRegionBounds {
    static let minimumOverlap = 0.5

    static let boxes: [String: LatLonBounds] = [
        "eu-hungary": box(45.63, 16.01, 48.69, 23.01),
        "eu-austria": box(46.27, 9.43, 49.12, 17.26),
        "eu-slovakia": box(47.63, 16.73, 49.72, 22.67),
        "eu-romania": box(43.51, 20.14, 48.37, 30.38),
        "eu-croatia": box(42.06, 12.99, 46.66, 19.56),
        "eu-slovenia": box(45.32, 13.21, 46.98, 16.70),
        "eu-germany": box(47.17, 5.76, 55.25, 15.15),
        "eu-poland": box(48.89, 13.89, 55.33, 24.26),
        "eu-czech": box(48.44, 11.98, 51.16, 18.96),
        "eu-italy": box(34.98, 6.50, 47.20, 19.22),
        "eu-france": box(41.14, -7.04, 51.53, 10.00),
        "eu-spain": box(35.16, -9.88, 44.25, 5.20),
        "eu-portugal": box(29.60, -31.70, 42.26, -6.08),
        "eu-netherlands": box(50.65, 2.84, 54.12, 7.33),
        "eu-belgium": box(49.39, 2.24, 51.70, 6.51),
        "eu-switzerland": box(45.72, 5.85, 47.91, 10.60),
        "eu-england": box(49.48, -7.20, 56.17, 2.35),
        "eu-scotland": box(54.44, -14.96, 61.24, 0.32),
        "eu-wales": box(50.94, -6.28, 53.87, -2.55),
        "eu-ireland": box(49.50, -14.50, 56.97, -4.96),
        "eu-greece": box(34.49, 18.87, 41.85, 29.76),
        "eu-sweden": box(54.93, 10.44, 69.17, 24.32),
        "eu-norway": box(57.45, -11.47, 81.15, 35.63),
        "eu-finland": box(59.19, 18.92, 70.20, 31.72),
        "eu-denmark": box(54.34, 7.60, 58.16, 15.75),
        "eu-ukraine": box(43.91, 22.03, 52.49, 40.34),
        "eu-serbia": box(42.13, 18.71, 46.29, 23.11),
        "eu-bulgaria": box(41.13, 22.25, 44.32, 29.29),
        "asia-japan": box(19.98, 122.46, 45.92, 154.57),
        "asia-india": box(5.80, 67.57, 35.83, 97.52),
        "us-california": box(32.38, -125.99, 42.12, -114.03),
        "us-new-york": box(40.34, -79.86, 45.12, -71.56),
        "us-texas": box(25.60, -106.75, 36.62, -92.92),
        "ca-ontario": box(41.56, -95.26, 57.61, -74.21),
        "sa-brazil": box(-35.57, -74.12, 5.62, -27.57),
        "au-australia": box(-57.17, 68.03, -8.71, 169.10)
    ]

    static func matches(mapId: String, bounds: LatLonBounds) -> Bool {
        if mapId == OsmCatalog.tuhuId {
            guard let hungary = boxes["eu-hungary"] else { return false }
            let latitude = (hungary.minLatitude + hungary.maxLatitude) / 2
            let longitude = (hungary.minLongitude + hungary.maxLongitude) / 2
            return (bounds.minLatitude...max(bounds.minLatitude, bounds.maxLatitude)).contains(latitude)
                && (bounds.minLongitude...max(bounds.minLongitude, bounds.maxLongitude)).contains(longitude)
        }
        guard let expected = boxes[mapId] else { return false }
        return overlap(expected, bounds) >= minimumOverlap
    }

    /// Shared area divided by combined area, in degrees.
    static func overlap(_ a: LatLonBounds, _ b: LatLonBounds) -> Double {
        let height = max(0, min(a.maxLatitude, b.maxLatitude) - max(a.minLatitude, b.minLatitude))
        let width = max(0, min(a.maxLongitude, b.maxLongitude) - max(a.minLongitude, b.minLongitude))
        let shared = height * width
        let combined = area(a) + area(b) - shared
        return combined > 0 ? shared / combined : 0
    }

    private static func area(_ box: LatLonBounds) -> Double {
        (box.maxLatitude - box.minLatitude) * (box.maxLongitude - box.minLongitude)
    }

    private static func box(_ south: Double, _ west: Double, _ north: Double, _ east: Double) -> LatLonBounds {
        LatLonBounds(minLatitude: south, minLongitude: west, maxLatitude: north, maxLongitude: east)
    }
}

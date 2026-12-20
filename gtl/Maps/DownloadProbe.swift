import Foundation
import Security

enum CertificateVerdict: Equatable {
    case unknown
    /// The chain and the host name are fine, and only the date is past.
    case expiredOnly
    case notYetValid
    case other

    static func of(_ trust: SecTrust, now: Date = Date()) -> CertificateVerdict {
        guard let chain = SecTrustCopyCertificateChain(trust) as? [SecCertificate], !chain.isEmpty else { return .unknown }
        let windows = chain.compactMap { CertificateDER.validity(of: $0) }
        guard windows.count == chain.count,
              let latestStart = windows.map(\.notBefore).max(),
              let earliestEnd = windows.map(\.notAfter).min() else { return .unknown }
        if latestStart > now { return .notYetValid }
        guard earliestEnd < now, latestStart < earliestEnd else { return .other }
        var policies: CFArray?
        var anchors: CFArray?
        var copy: SecTrust?
        guard SecTrustCopyPolicies(trust, &policies) == errSecSuccess, let policies,
              SecTrustCreateWithCertificates(chain as CFArray, policies, &copy) == errSecSuccess, let copy else { return .unknown }
        if SecTrustCopyCustomAnchorCertificates(trust, &anchors) == errSecSuccess, let anchors {
            SecTrustSetAnchorCertificates(copy, anchors)
        }
        SecTrustSetVerifyDate(copy, earliestEnd.addingTimeInterval(-1) as CFDate)
        return SecTrustEvaluateWithError(copy, nil) ? .expiredOnly : .other
    }
}

enum DownloadFailure: Error, Equatable {
    case noNetwork
    case timeout
    case hostUnreachable
    case certificateExpired
    case certificateNotYetValid
    case secureConnectionFailed
    case notFound
    case serverStatus(Int)
    case sizeUnreadable
    case fileTooLarge
    case freeSpaceUnreadable
    case notEnoughSpace
    case downloadFailed
    case mapUnreadable
    case wrongZip
    case wrongMap
    case wrongRegion
    case installFailed
    case addressNotAllowed

    var message: String {
        switch self {
        case .noNetwork:
            return L10n.text("No network connection.", "Nincs hálózati kapcsolat.")
        case .timeout:
            return L10n.text("The server did not respond in time.", "A kiszolgáló nem válaszolt időben.")
        case .hostUnreachable:
            return L10n.text("The map server could not be reached.", "A térkép kiszolgálója nem érhető el.")
        case .certificateExpired:
            return L10n.text("The map server certificate has expired.", "A térkép kiszolgálójának tanúsítványa lejárt.")
        case .certificateNotYetValid:
            return L10n.text("The map server certificate is not yet valid.", "A térkép kiszolgálójának tanúsítványa még nem érvényes.")
        case .secureConnectionFailed:
            return L10n.text("A secure connection to the map server could not be established.", "A biztonságos kapcsolat a térkép kiszolgálójával nem jött létre.")
        case .notFound:
            return L10n.text("The map file was not found on the server.", "A térképfájl nem található a kiszolgálón.")
        case .serverStatus(let code):
            return L10n.text("The server returned an error (\(code)).", "A kiszolgáló hibát adott vissza (\(code)).")
        case .sizeUnreadable:
            return L10n.text("The download size could not be read.", "A letöltés mérete nem olvasható.")
        case .fileTooLarge:
            return L10n.text("The file is larger than this download allows.", "A fájl nagyobb, mint amit ez a letöltés enged.")
        case .freeSpaceUnreadable:
            return L10n.text("Free space could not be read.", "A szabad hely nem olvasható.")
        case .notEnoughSpace:
            return L10n.text("Not enough free space", "Nincs elég szabad hely")
        case .downloadFailed:
            return L10n.text("The download failed.", "A letöltés nem sikerült.")
        case .mapUnreadable:
            return L10n.text("The map file could not be read.", "A térképfájl nem olvasható.")
        case .wrongZip:
            return L10n.text("A zip file is required.", "Zip fájl kell.")
        case .wrongMap:
            return L10n.text("The map file must be a .map file.", "A térképfájlnak .map kiterjesztésűnek kell lennie.")
        case .wrongRegion:
            return L10n.text("This file is a map of another area.", "Ez a fájl más terület térképe.")
        case .installFailed:
            return L10n.text("The map could not be installed.", "A térkép telepítése nem sikerült.")
        case .addressNotAllowed:
            return L10n.text("Download address is not allowed", "A letöltési cím nem engedélyezett")
        }
    }
}

enum DownloadProbeOutcome: Equatable {
    case success(Int64)
    case certificateExpired
    case failed(DownloadFailure)

    var failureMessage: String {
        switch self {
        case .success:
            return DownloadFailure.downloadFailed.message
        case .certificateExpired:
            return DownloadFailure.certificateExpired.message
        case .failed(let failure):
            return failure.message
        }
    }
}

enum DownloadClassification {
    private static let certificateCodes: Set<Int> = [
        NSURLErrorSecureConnectionFailed,
        NSURLErrorServerCertificateHasBadDate,
        NSURLErrorServerCertificateUntrusted,
        NSURLErrorServerCertificateHasUnknownRoot,
        NSURLErrorServerCertificateNotYetValid
    ]

    static func outcome(statusCode: Int, contentLength: Int64) -> DownloadProbeOutcome {
        if statusCode == 404 { return .failed(.notFound) }
        guard (200...299).contains(statusCode) else { return .failed(.serverStatus(statusCode)) }
        guard contentLength > 0 else { return .failed(.sizeUnreadable) }
        return .success(contentLength)
    }

    static func outcome(errorCode: Int, certificate: CertificateVerdict) -> DownloadProbeOutcome {
        if certificateCodes.contains(errorCode) {
            switch certificate {
            case .expiredOnly:
                return .certificateExpired
            case .notYetValid:
                return .failed(.certificateNotYetValid)
            case .other:
                return .failed(.secureConnectionFailed)
            case .unknown:
                if errorCode == NSURLErrorServerCertificateHasBadDate { return .certificateExpired }
                if errorCode == NSURLErrorServerCertificateNotYetValid { return .failed(.certificateNotYetValid) }
                return .failed(.secureConnectionFailed)
            }
        }
        switch errorCode {
        case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost, NSURLErrorDataNotAllowed:
            return .failed(.noNetwork)
        case NSURLErrorTimedOut:
            return .failed(.timeout)
        case NSURLErrorCannotFindHost, NSURLErrorCannotConnectToHost, NSURLErrorDNSLookupFailed:
            return .failed(.hostUnreachable)
        case NSURLErrorClientCertificateRejected, NSURLErrorClientCertificateRequired:
            return .failed(.secureConnectionFailed)
        default:
            return .failed(.downloadFailed)
        }
    }
}

enum DownloadSize {
    private static let recorder = CertificateRecorder()
    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 20
        config.waitsForConnectivity = false
        return URLSession(configuration: config, delegate: recorder, delegateQueue: nil)
    }()

    static func probe(of url: URL) async -> DownloadProbeOutcome {
        var request = URLRequest(url: url)
        request.httpMethod = "HEAD"
        request.timeoutInterval = 20
        do {
            let (_, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { return .failed(.downloadFailed) }
            return DownloadClassification.outcome(statusCode: http.statusCode, contentLength: length(of: http))
        } catch {
            guard let urlError = error as? URLError else { return .failed(.downloadFailed) }
            let host = urlError.failingURL?.host ?? url.host ?? ""
            return DownloadClassification.outcome(errorCode: urlError.code.rawValue, certificate: recorder.verdict(for: host))
        }
    }

    private static func length(of http: HTTPURLResponse) -> Int64 {
        if http.expectedContentLength > 0 { return http.expectedContentLength }
        if let raw = http.value(forHTTPHeaderField: "Content-Length"), let value = Int64(raw), value > 0 {
            return value
        }
        return 0
    }
}

enum MapFileImport {
    static func host(for mapId: String) -> String? {
        downloadURL(for: mapId)?.host?.lowercased()
    }

    static func downloadURL(for mapId: String) -> URL? {
        if mapId == OsmCatalog.tuhuId { return OsmCatalog.tuhuURL }
        return OsmCatalog.regions.first { $0.id == mapId }?.url
    }

    static func offersWorkaround(mapId: String, expiredHosts: Set<String>) -> Bool {
        guard let host = host(for: mapId) else { return false }
        return expiredHosts.contains(host)
    }

    static func expiredTitle(mapId: String) -> String {
        if mapId == OsmCatalog.tuhuId {
            return L10n.text("The Turistautak.hu certificate has expired.", "A Turistautak.hu tanúsítványa lejárt.")
        }
        return L10n.text("The OpenStreetMap mirror certificate has expired.", "Az OpenStreetMap tükör tanúsítványa lejárt.")
    }

    static func expiredDetail() -> String {
        L10n.text(
            "The app cannot download it securely. Safari warns you about the certificate, and you decide whether to continue. Then choose the file here. Safari usually saves it in Files → Downloads.",
            "Az app ezért nem tudja biztonságosan letölteni. A Safari figyelmeztet a tanúsítványra, és te döntöd el, hogy folytatod-e. Utána itt válaszd ki a fájlt. A Safari általában a Fájlok → Letöltések mappába menti."
        )
    }

    static func validate(mapId: String, fileExtension: String, byteCount: Int64) -> DownloadFailure? {
        let kind = fileExtension.lowercased()
        if mapId == OsmCatalog.tuhuId {
            if kind != "zip" { return .wrongZip }
            if byteCount > DownloadBudget.maxTuhuDownloadBytes { return .fileTooLarge }
            return nil
        }
        if kind != "map" { return .wrongMap }
        if byteCount > DownloadBudget.maxOsmBytes { return .fileTooLarge }
        return nil
    }

    static func unreadableMap(_ url: URL) -> DownloadFailure? {
        OsmMapFile.isReadable(url) ? nil : .mapUnreadable
    }

    static func pickerCancelled(_ error: Error) -> Bool {
        if error is CancellationError { return true }
        if let cocoa = error as? CocoaError, cocoa.code == .userCancelled { return true }
        return false
    }
}

private final class CertificateRecorder: NSObject, URLSessionDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private var verdicts: [String: CertificateVerdict] = [:]

    func verdict(for host: String) -> CertificateVerdict {
        lock.lock()
        defer { lock.unlock() }
        return verdicts[host.lowercased()] ?? .unknown
    }

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        if let trust = challenge.protectionSpace.serverTrust {
            let verdict = CertificateVerdict.of(trust)
            lock.lock()
            verdicts[challenge.protectionSpace.host.lowercased()] = verdict
            lock.unlock()
        }
        completionHandler(.performDefaultHandling, nil)
    }
}

enum CertificateDER {
    static func validity(of certificate: SecCertificate) -> (notBefore: Date, notAfter: Date)? {
        validity(in: SecCertificateCopyData(certificate) as Data)
    }

    static func validity(in data: Data) -> (notBefore: Date, notAfter: Date)? {
        var cursor = DERCursor(data: data)
        guard let certificate = cursor.readConstructed(0x30) else { return nil }
        var body = DERCursor(data: certificate)
        guard let tbs = body.readConstructed(0x30) else { return nil }
        var fields = DERCursor(data: tbs)
        if fields.peekTag() == 0xA0 { _ = fields.readTLV() }
        guard fields.readTLV() != nil, fields.readTLV() != nil, fields.readTLV() != nil else { return nil }
        guard let validity = fields.readConstructed(0x30) else { return nil }
        var times = DERCursor(data: validity)
        guard let notBefore = times.readTime(), let notAfter = times.readTime() else { return nil }
        return (notBefore, notAfter)
    }
}

private struct DERCursor {
    let data: Data
    var index = 0

    func peekTag() -> UInt8? {
        guard index < data.count else { return nil }
        return data[index]
    }

    mutating func readConstructed(_ tag: UInt8) -> Data? {
        guard let tlv = readTLV(), tlv.tag == tag else { return nil }
        return tlv.value
    }

    mutating func readTime() -> Date? {
        guard let tlv = readTLV() else { return nil }
        guard let text = String(data: tlv.value, encoding: .ascii) else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        if tlv.tag == 0x17 {
            formatter.dateFormat = "yyMMddHHmmss'Z'"
            return formatter.date(from: text)
        }
        if tlv.tag == 0x18 {
            formatter.dateFormat = "yyyyMMddHHmmss'Z'"
            return formatter.date(from: text)
        }
        return nil
    }

    mutating func readTLV() -> (tag: UInt8, value: Data)? {
        guard index < data.count else { return nil }
        let tag = data[index]
        index += 1
        guard let length = readLength(), index + length <= data.count else { return nil }
        let value = data.subdata(in: index..<(index + length))
        index += length
        return (tag, value)
    }

    mutating func readLength() -> Int? {
        guard index < data.count else { return nil }
        let first = Int(data[index])
        index += 1
        if first < 0x80 { return first }
        let count = first & 0x7F
        guard count > 0, count <= 4, index + count <= data.count else { return nil }
        var length = 0
        for _ in 0..<count {
            length = (length << 8) | Int(data[index])
            index += 1
        }
        return length
    }
}

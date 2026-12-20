import Security
import XCTest
@testable import gtl

final class DownloadProbeTests: XCTestCase {
    private static let root = "MIIBmDCCAT2gAwIBAgIULgoFk/7LmoVV8WblVlK40I+zukcwCgYIKoZIzj0EAwIwGDEWMBQGA1UEAwwNR1RMIFRlc3QgUm9vdDAgFw0yMDAxMDEwMDAwMDBaGA8yMDYwMDEwMTAwMDAwMFowGDEWMBQGA1UEAwwNR1RMIFRlc3QgUm9vdDBZMBMGByqGSM49AgEGCCqGSM49AwEHA0IABLIBnpDSwM7YXseoqvrWt97AtyvP1ZgHI3Dt3jYXlsBA/Xd3Gle1cqZkED2NbVOY4J57jCP3GrZT9CDZOKxudDqjYzBhMB0GA1UdDgQWBBQ3q4AbtxEj2HBfHIPtC5dUVZDYBjAfBgNVHSMEGDAWgBQ3q4AbtxEj2HBfHIPtC5dUVZDYBjAPBgNVHRMBAf8EBTADAQH/MA4GA1UdDwEB/wQEAwICBDAKBggqhkjOPQQDAgNJADBGAiEA83WZf/gPbRcJl0+dDWGEBgN6T1TYh2NmOqg2lnsgTeICIQDSwFpHfa21vYP3h48HMm7wUTuA4Qz4EkHBgXWBJ7Odvw=="
    private static let expiredLeaf = "MIIByzCCAXGgAwIBAgIUJ+VMphKJTN+cPJpqpkIbVKWVTC0wCgYIKoZIzj0EAwIwGDEWMBQGA1UEAwwNR1RMIFRlc3QgUm9vdDAeFw0yNDAxMDEwMDAwMDBaFw0yNDEyMzEwMDAwMDBaMBwxGjAYBgNVBAMMEW1hcHMuZXhhbXBsZS50ZXN0MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEseO7hX06VWysjv9VAvkvOtWXXwfqkDd4fs0hpvfheaHKMle3OFrHRgtma0F968ZOZEiqkHA6gkO499GVrZ84h6OBlDCBkTAcBgNVHREEFTATghFtYXBzLmV4YW1wbGUudGVzdDATBgNVHSUEDDAKBggrBgEFBQcDATAOBgNVHQ8BAf8EBAMCB4AwDAYDVR0TAQH/BAIwADAdBgNVHQ4EFgQUuHsaT6eU2yVup8JHCJmqkG2ymicwHwYDVR0jBBgwFoAUN6uAG7cRI9hwXxyD7QuXVFWQ2AYwCgYIKoZIzj0EAwIDSAAwRQIhAIEryTmbJhLoxGZPoJ2RzH7yTATAx7ONwegjRKRjNfVjAiBfO3b8VuGrJYwuWqQXIGvHuG5pK0LnNMGM2jc4UnQrLw=="
    private static let expiredSelfSigned = "MIIBwjCCAWigAwIBAgIUZVay+wML9wQ42vmylvMIVg96N14wCgYIKoZIzj0EAwIwHDEaMBgGA1UEAwwRbWFwcy5leGFtcGxlLnRlc3QwHhcNMjQwMTAxMDAwMDAwWhcNMjQxMjMxMDAwMDAwWjAcMRowGAYDVQQDDBFtYXBzLmV4YW1wbGUudGVzdDBZMBMGByqGSM49AgEGCCqGSM49AwEHA0IABLHju4V9OlVsrI7/VQL5LzrVl18H6pA3eH7NIab34XmhyjJXtzhax0YLZmtBfevGTmRIqpBwOoJDuPfRla2fOIejgYcwgYQwHQYDVR0OBBYEFLh7Gk+nlNslbqfCRwiZqpBtsponMB8GA1UdIwQYMBaAFLh7Gk+nlNslbqfCRwiZqpBtsponMA8GA1UdEwEB/wQFMAMBAf8wHAYDVR0RBBUwE4IRbWFwcy5leGFtcGxlLnRlc3QwEwYDVR0lBAwwCgYIKwYBBQUHAwEwCgYIKoZIzj0EAwIDSAAwRQIhAJc0LUWgfHSD1HnLRcXmXnzF1IHPF4EBZlYCAVg69KLnAiBIkzUxHvBQDkXM0wemqMrhrByj4L78gOT+jSdpLGvNyg=="
    private static let during2024 = Date(timeIntervalSince1970: 1_718_000_000)
    private static let in2025 = Date(timeIntervalSince1970: 1_750_000_000)
    private static let in2023 = Date(timeIntervalSince1970: 1_690_000_000)

    private func verdict(_ leaf: String, host: String = "maps.example.test", now: Date) throws -> CertificateVerdict {
        func certificate(_ text: String) throws -> SecCertificate {
            try XCTUnwrap(SecCertificateCreateWithData(nil, XCTUnwrap(Data(base64Encoded: text)) as CFData))
        }
        let anchor = try certificate(Self.root)
        var trust: SecTrust?
        let policy = SecPolicyCreateSSL(true, host as CFString)
        XCTAssertEqual(SecTrustCreateWithCertificates(try certificate(leaf), policy, &trust), errSecSuccess)
        let made = try XCTUnwrap(trust)
        SecTrustSetAnchorCertificates(made, [anchor] as CFArray)
        SecTrustSetVerifyDate(made, now as CFDate)
        return CertificateVerdict.of(made, now: now)
    }

    func testOnlyATrustedCertificateForThisHostCountsAsExpired() throws {
        XCTAssertEqual(try verdict(Self.expiredLeaf, now: Self.in2025), .expiredOnly)
        XCTAssertEqual(try verdict(Self.expiredLeaf, host: "other.example.test", now: Self.in2025), .other)
        XCTAssertEqual(try verdict(Self.expiredSelfSigned, now: Self.in2025), .other)
        XCTAssertEqual(try verdict(Self.expiredLeaf, now: Self.during2024), .other)
        XCTAssertEqual(try verdict(Self.expiredLeaf, now: Self.in2023), .notYetValid)
    }

    func testTheVerdictDecidesACertificateError() {
        let untrusted = NSURLErrorServerCertificateUntrusted
        let badDate = NSURLErrorServerCertificateHasBadDate
        XCTAssertEqual(DownloadClassification.outcome(errorCode: untrusted, certificate: .expiredOnly), .certificateExpired)
        XCTAssertEqual(DownloadClassification.outcome(errorCode: untrusted, certificate: .other), .failed(.secureConnectionFailed))
        XCTAssertEqual(DownloadClassification.outcome(errorCode: badDate, certificate: .other), .failed(.secureConnectionFailed))
        XCTAssertEqual(DownloadClassification.outcome(errorCode: untrusted, certificate: .unknown), .failed(.secureConnectionFailed))
        XCTAssertEqual(DownloadClassification.outcome(errorCode: badDate, certificate: .unknown), .certificateExpired)
        XCTAssertEqual(DownloadClassification.outcome(errorCode: untrusted, certificate: .notYetValid), .failed(.certificateNotYetValid))
        XCTAssertEqual(DownloadClassification.outcome(errorCode: NSURLErrorServerCertificateNotYetValid, certificate: .unknown), .failed(.certificateNotYetValid))
    }

    func testAnEarlierExpiredVerdictDoesNotHideANetworkError() {
        XCTAssertEqual(DownloadClassification.outcome(errorCode: NSURLErrorTimedOut, certificate: .expiredOnly), .failed(.timeout))
    }

    func testNetworkTimeoutAndHostEachKeepTheirOwnMessage() {
        XCTAssertEqual(DownloadClassification.outcome(errorCode: NSURLErrorNotConnectedToInternet, certificate: .unknown), .failed(.noNetwork))
        XCTAssertEqual(DownloadClassification.outcome(errorCode: NSURLErrorTimedOut, certificate: .unknown), .failed(.timeout))
        XCTAssertEqual(DownloadClassification.outcome(errorCode: NSURLErrorCannotFindHost, certificate: .unknown), .failed(.hostUnreachable))
        XCTAssertEqual(DownloadClassification.outcome(errorCode: NSURLErrorCannotConnectToHost, certificate: .unknown), .failed(.hostUnreachable))
        XCTAssertEqual(DownloadFailure.noNetwork.message, L10n.text("No network connection.", "Nincs hálózati kapcsolat."))
        XCTAssertEqual(DownloadFailure.timeout.message, L10n.text("The server did not respond in time.", "A kiszolgáló nem válaszolt időben."))
        XCTAssertEqual(DownloadFailure.hostUnreachable.message, L10n.text("The map server could not be reached.", "A térkép kiszolgálója nem érhető el."))
        XCTAssertNotEqual(DownloadFailure.noNetwork.message, DownloadFailure.sizeUnreadable.message)
    }

    func testMissingLengthIsTheOnlySizeMessage() {
        XCTAssertEqual(DownloadClassification.outcome(statusCode: 200, contentLength: 0), .failed(.sizeUnreadable))
        XCTAssertEqual(DownloadClassification.outcome(statusCode: 200, contentLength: 12), .success(12))
        XCTAssertEqual(DownloadClassification.outcome(statusCode: 404, contentLength: 12), .failed(.notFound))
        XCTAssertEqual(DownloadClassification.outcome(statusCode: 503, contentLength: 12), .failed(.serverStatus(503)))
        XCTAssertEqual(DownloadFailure.sizeUnreadable.message, L10n.text("The download size could not be read.", "A letöltés mérete nem olvasható."))
        XCTAssertEqual(DownloadFailure.notFound.message, L10n.text("The map file was not found on the server.", "A térképfájl nem található a kiszolgálón."))
        XCTAssertEqual(DownloadFailure.serverStatus(503).message, L10n.text("The server returned an error (503).", "A kiszolgáló hibát adott vissza (503)."))
    }

    func testExpiredHostOpensTheWorkaroundOnlyOnThatHost() {
        let osm = "ftp-stud.hs-esslingen.de"
        let tuhu = "turistautak.elte.hu"
        XCTAssertTrue(MapFileImport.offersWorkaround(mapId: "eu-hungary", expiredHosts: [osm]))
        XCTAssertTrue(MapFileImport.offersWorkaround(mapId: "eu-austria", expiredHosts: [osm]))
        XCTAssertFalse(MapFileImport.offersWorkaround(mapId: OsmCatalog.tuhuId, expiredHosts: [osm]))
        XCTAssertTrue(MapFileImport.offersWorkaround(mapId: OsmCatalog.tuhuId, expiredHosts: [tuhu]))
        XCTAssertFalse(MapFileImport.offersWorkaround(mapId: "eu-hungary", expiredHosts: [tuhu]))
        XCTAssertFalse(MapFileImport.offersWorkaround(mapId: "eu-hungary", expiredHosts: []))
    }

    func testEveryCatalogAddressIsHttps() {
        XCTAssertEqual(OsmCatalog.tuhuURL.scheme, "https")
        XCTAssertTrue(OsmCatalog.regions.allSatisfy { $0.url.scheme == "https" })
    }

    func testImportRejectsTheWrongKindAndAFileOverTheCap() {
        XCTAssertEqual(
            MapFileImport.validate(mapId: OsmCatalog.tuhuId, fileExtension: "map", byteCount: 100),
            .wrongZip
        )
        XCTAssertEqual(
            MapFileImport.validate(mapId: "eu-hungary", fileExtension: "zip", byteCount: 100),
            .wrongMap
        )
        XCTAssertEqual(
            MapFileImport.validate(mapId: OsmCatalog.tuhuId, fileExtension: "zip", byteCount: DownloadBudget.maxTuhuDownloadBytes + 1),
            .fileTooLarge
        )
        XCTAssertEqual(
            MapFileImport.validate(mapId: "eu-hungary", fileExtension: "map", byteCount: DownloadBudget.maxOsmBytes + 1),
            .fileTooLarge
        )
        XCTAssertNil(MapFileImport.validate(mapId: "eu-hungary", fileExtension: "map", byteCount: 2048))
        XCTAssertEqual(DownloadFailure.fileTooLarge.message, L10n.text("The file is larger than this download allows.", "A fájl nagyobb, mint amit ez a letöltés enged."))
        XCTAssertEqual(DownloadFailure.wrongZip.message, L10n.text("A zip file is required.", "Zip fájl kell."))
        XCTAssertEqual(DownloadFailure.wrongMap.message, L10n.text("The map file must be a .map file.", "A térképfájlnak .map kiterjesztésűnek kell lennie."))
    }

    func testAnUnreadableMapFileIsNamedAsSuch() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("not-a-map-\(UUID().uuidString).map")
        try Data("not mapsforge".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        XCTAssertEqual(MapFileImport.unreadableMap(url), .mapUnreadable)
        XCTAssertEqual(DownloadFailure.mapUnreadable.message, L10n.text("The map file could not be read.", "A térképfájl nem olvasható."))
    }

    func testACancelledFilePickerIsNotAnError() {
        XCTAssertTrue(MapFileImport.pickerCancelled(CocoaError(.userCancelled)))
        XCTAssertTrue(MapFileImport.pickerCancelled(CancellationError()))
        XCTAssertFalse(MapFileImport.pickerCancelled(CocoaError(.fileReadNoSuchFile)))
    }

    func testLiveTuristautakProbeReportsTheExpiredCertificate() async throws {
        try XCTSkipUnless(
            ProcessInfo.processInfo.environment["GTL_NETWORK_TESTS"] == "1",
            "Set GTL_NETWORK_TESTS=1 to probe the live Turistautak host."
        )
        let outcome = await DownloadSize.probe(of: OsmCatalog.tuhuURL)
        XCTAssertEqual(outcome, .certificateExpired)
        let osm = await DownloadSize.probe(of: OsmCatalog.regions[0].url)
        if case .success(let length) = osm {
            XCTAssertGreaterThan(length, 0)
        } else {
            XCTFail("OSM Hungary probe should succeed while its certificate is valid")
        }
    }
}

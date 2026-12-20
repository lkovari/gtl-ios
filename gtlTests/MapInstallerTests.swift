import XCTest
@testable import gtl

final class MapInstallerTests: XCTestCase {
    private var folder: URL!
    private var destination: URL!
    private let space: Int64 = 1 << 40
    private let hungary = MapRegionBounds.boxes["eu-hungary"]!
    private let austria = MapRegionBounds.boxes["eu-austria"]!

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("installer-\(UUID().uuidString)", isDirectory: true)
        let maps = folder.appendingPathComponent("maps", isDirectory: true)
        try FileManager.default.createDirectory(at: maps, withIntermediateDirectories: true)
        destination = maps.appendingPathComponent("installed.map")
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Fixtures

    private func big<T: FixedWidthInteger>(_ value: T) -> Data { withUnsafeBytes(of: value.bigEndian) { Data($0) } }
    private func little<T: FixedWidthInteger>(_ value: T) -> Data { withUnsafeBytes(of: value.littleEndian) { Data($0) } }

    private func map(_ bounds: LatLonBounds, marker: UInt8 = 0, declared: UInt64? = nil) -> Data {
        let size = 2048
        var rest = big(UInt32(5)) + big(declared ?? UInt64(size)) + big(UInt64(0))
        for value in [bounds.minLatitude, bounds.minLongitude, bounds.maxLatitude, bounds.maxLongitude] {
            rest += big(Int32((value * 1_000_000).rounded()))
        }
        rest += big(UInt16(256)) + Data([8]) + Data("Mercator".utf8) + Data([0])
        rest += big(UInt16(0)) + big(UInt16(0)) + Data([1, 14, 0, 21]) + big(UInt64(200)) + big(UInt64(1000))
        var data = Data("mapsforge binary OSM".utf8) + big(UInt32(rest.count)) + rest
        data += Data(repeating: marker, count: size - data.count)
        return data
    }

    private func zip(_ files: [(name: String, data: Data)], nameLength: UInt16? = nil) -> Data {
        var body = Data()
        var central = Data()
        for file in files {
            let name = Data(file.name.utf8)
            let offset = UInt32(body.count)
            let size = little(UInt32(file.data.count))
            body += little(UInt32(0x0403_4b50)) + Data(repeating: 0, count: 14) + size + size
            body += little(UInt16(name.count)) + little(UInt16(0)) + name + file.data
            central += little(UInt32(0x0201_4b50)) + Data(repeating: 0, count: 16) + size + size
            central += little(nameLength ?? UInt16(name.count)) + Data(repeating: 0, count: 12) + little(offset) + name
        }
        let count = little(UInt16(files.count))
        let end = little(UInt32(0x0605_4b50)) + Data(repeating: 0, count: 4) + count + count
        return body + central + end + little(UInt32(central.count)) + little(UInt32(body.count)) + little(UInt16(0))
    }

    private func write(_ data: Data, _ name: String) throws -> URL {
        let url = folder.appendingPathComponent(name)
        try data.write(to: url)
        return url
    }

    private func importing(_ url: URL, id: String = "eu-hungary", space: Int64? = 1 << 40) async -> Error? {
        do {
            try await MapInstaller.shared.importFile(id: id, from: url, destination: destination, usableSpace: space)
            return nil
        } catch {
            return error
        }
    }

    private func assertOnlyInstalledMap(_ expected: Data, file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertEqual(try Data(contentsOf: destination), expected, file: file, line: line)
        let names = try FileManager.default.contentsOfDirectory(atPath: destination.deletingLastPathComponent().path)
        XCTAssertEqual(names, ["installed.map"], file: file, line: line)
    }

    // MARK: Map files

    func testAnOversizedDeclaredLengthIsUnreadableInsteadOfACrash() throws {
        XCTAssertFalse(OsmMapFile.isReadable(try write(map(hungary, declared: .max), "bad.map")))
        XCTAssertFalse(OsmMapFile.isReadable(try write(map(hungary, declared: 4096), "cut.map")))
        XCTAssertTrue(OsmMapFile.isReadable(try write(map(hungary), "good.map")))
    }

    func testImportInstallsAndReplacesAMapAndKeepsThePickedFile() async throws {
        let first = try write(map(hungary, marker: 1), "first.map")
        let second = try write(map(hungary, marker: 2), "second.map")
        let firstError = await importing(first)
        XCTAssertNil(firstError)
        try assertOnlyInstalledMap(map(hungary, marker: 1))
        let secondError = await importing(second)
        XCTAssertNil(secondError)
        try assertOnlyInstalledMap(map(hungary, marker: 2))
        XCTAssertTrue(FileManager.default.fileExists(atPath: second.path))
        XCTAssertEqual(try destination.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup, true)
    }

    func testARefusedImportKeepsTheInstalledMap() async throws {
        let installed = map(hungary, marker: 7)
        try installed.write(to: destination)
        let broken = await importing(try write(map(hungary, declared: .max), "broken.map"))
        XCTAssertEqual(broken as? DownloadFailure, .mapUnreadable)
        let other = await importing(try write(map(austria), "austria.map"))
        XCTAssertEqual(other as? DownloadFailure, .wrongRegion)
        let full = await importing(try write(map(hungary), "full.map"), space: DownloadBudget.reserveBytes + 1)
        XCTAssertEqual(full as? DownloadFailure, .notEnoughSpace)
        let unknown = await importing(try write(map(hungary), "unknown.map"), space: nil)
        XCTAssertEqual(unknown as? DownloadFailure, .freeSpaceUnreadable)
        let missing = await importing(folder.appendingPathComponent("missing.map"))
        XCTAssertNotNil(missing)
        try assertOnlyInstalledMap(installed)
    }

    func testARefusedDownloadKeepsTheInstalledMapAndDeletesTheDownload() async throws {
        let installed = map(hungary, marker: 7)
        try installed.write(to: destination)
        let temp = try write(Data("not a map".utf8), "download")
        do {
            try await MapInstaller.shared.installDownload(id: "eu-hungary", temp: temp, destination: destination)
            XCTFail("An unreadable download must not be installed")
        } catch {
            XCTAssertEqual(error as? DownloadFailure, .mapUnreadable)
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: temp.path))
        try assertOnlyInstalledMap(installed)
    }

    func testAFullDiskIsNamedAsSuch() {
        XCTAssertEqual(MapInstaller.message(for: CocoaError(.fileWriteOutOfSpace)), DownloadFailure.notEnoughSpace.message)
        XCTAssertEqual(MapInstaller.message(for: CocoaError(.fileReadUnknown)), DownloadFailure.installFailed.message)
    }

    // MARK: Turistautak zip

    func testAZipNameLengthPastTheEndIsBadZipInsteadOfACrash() throws {
        let url = try write(zip([("tuhu.map", map(hungary))], nameLength: .max), "bad.zip")
        XCTAssertThrowsError(try TuhuPackage.install(zip: url, destination: destination, usableSpace: space)) {
            guard case TuhuPackage.PackageError.badZip = $0 else { return XCTFail("\($0)") }
        }
    }

    func testARepackedZipInstallsTheRealMap() async throws {
        let good = map(hungary, marker: 3)
        let url = try write(zip([
            ("tuhu/", Data()),
            ("tuhu/tuhu.map", good),
            ("__MACOSX/tuhu/._tuhu.map", Data("metadata".utf8))
        ]), "repacked.zip")
        let error = await importing(url, id: OsmCatalog.tuhuId)
        XCTAssertNil(error)
        try assertOnlyInstalledMap(good)
    }

    func testARefusedZipKeepsTheInstalledMapAndLeavesNothingBehind() async throws {
        let installed = map(hungary, marker: 7)
        try installed.write(to: destination)
        let garbage = await importing(try write(zip([("foo.map", Data("garbage".utf8))]), "garbage.zip"), id: OsmCatalog.tuhuId)
        XCTAssertEqual(garbage as? DownloadFailure, .mapUnreadable)
        let photos = await importing(try write(zip([("photo.jpg", Data("jpg".utf8))]), "photos.zip"), id: OsmCatalog.tuhuId)
        guard case TuhuPackage.PackageError.missingMap? = photos else { return XCTFail("\(String(describing: photos))") }
        let other = await importing(try write(zip([("austria.map", map(austria))]), "austria.zip"), id: OsmCatalog.tuhuId)
        XCTAssertEqual(other as? DownloadFailure, .wrongRegion)
        let full = await importing(try write(zip([("tuhu.map", map(hungary))]), "full.zip"), id: OsmCatalog.tuhuId, space: DownloadBudget.reserveBytes)
        guard case TuhuPackage.PackageError.notEnoughSpace? = full else { return XCTFail("\(String(describing: full))") }
        try assertOnlyInstalledMap(installed)
    }

    // MARK: Regions

    func testEveryRegionMatchesOnlyItself() {
        for region in OsmCatalog.regions {
            guard let box = MapRegionBounds.boxes[region.id] else { XCTFail("No bounds for \(region.id)"); continue }
            let matching = OsmCatalog.regions.filter { MapRegionBounds.matches(mapId: $0.id, bounds: box) }.map(\.id)
            XCTAssertEqual(matching, [region.id])
        }
        XCTAssertTrue(MapRegionBounds.matches(mapId: OsmCatalog.tuhuId, bounds: hungary))
        XCTAssertFalse(MapRegionBounds.matches(mapId: OsmCatalog.tuhuId, bounds: austria))
    }
}

import XCTest
import CoreLocation
@testable import TowerGuard

final class OpenCellIDServiceTests: XCTestCase {
    func testDecodeResponse() throws {
        let json = """
        {"cells":[{"mcc":310,"mnc":260,"lac":1234,"cellid":56789,
                   "radio":"LTE","lat":37.33,"lon":-122.03,
                   "range":2500,"samples":42,"updated":1700000000}]}
        """.data(using: .utf8)!

        let towers = try OpenCellIDService.decode(json)
        XCTAssertEqual(towers.count, 1)
        let tower = try XCTUnwrap(towers.first)
        XCTAssertEqual(tower.mcc, 310)
        XCTAssertEqual(tower.mnc, 260)
        XCTAssertEqual(tower.technology, .lte)
        XCTAssertEqual(tower.rangeMeters, 2500)
        XCTAssertEqual(tower.id, "310-260-1234-56789")
    }

    func testDecodeToleratesMissingOptionals() throws {
        let json = """
        {"cells":[{"mcc":262,"mnc":1,"lac":9,"cellid":1,"radio":"NR","lat":52.5,"lon":13.4}]}
        """.data(using: .utf8)!

        let towers = try OpenCellIDService.decode(json)
        XCTAssertEqual(towers.first?.technology, .nr5g)
        XCTAssertNil(towers.first?.rangeMeters)
        XCTAssertNil(towers.first?.updatedAt)
    }

    func testDecodeSingleCell() throws {
        let json = """
        {"mcc":310,"mnc":260,"lac":1234,"cellid":56789,"radio":"LTE",
         "lat":37.33,"lon":-122.03,"range":1500,"samples":10}
        """.data(using: .utf8)!
        let tower = try OpenCellIDService.decodeSingle(json)
        XCTAssertEqual(tower?.cellID, 56789)
        XCTAssertEqual(tower?.technology, .lte)
    }

    func testDecodeSingleCellNotFoundError() throws {
        let json = #"{"error":"cell not found"}"#.data(using: .utf8)!
        XCTAssertNil(try OpenCellIDService.decodeSingle(json))
    }

    func testBoundingBoxAroundCenter() {
        let box = BoundingBox(center: CLLocationCoordinate2D(latitude: 40, longitude: -74),
                              spanMeters: 2_000)
        XCTAssertLessThan(box.minLatitude, 40)
        XCTAssertGreaterThan(box.maxLatitude, 40)
        XCTAssertLessThan(box.minLongitude, -74)
        XCTAssertGreaterThan(box.maxLongitude, -74)
        // ~2km box => lat delta about 0.018 degrees total
        XCTAssertEqual(box.maxLatitude - box.minLatitude, 0.018, accuracy: 0.002)
    }
}

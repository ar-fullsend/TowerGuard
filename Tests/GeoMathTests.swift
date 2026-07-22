import XCTest
import CoreLocation
@testable import TowerGuard

final class GeoMathTests: XCTestCase {
    func testBearingDueNorth() {
        let from = CLLocationCoordinate2D(latitude: 0, longitude: 0)
        let to = CLLocationCoordinate2D(latitude: 1, longitude: 0)
        XCTAssertEqual(GeoMath.bearing(from: from, to: to), 0, accuracy: 0.01)
    }

    func testBearingDueEast() {
        let from = CLLocationCoordinate2D(latitude: 0, longitude: 0)
        let to = CLLocationCoordinate2D(latitude: 0, longitude: 1)
        XCTAssertEqual(GeoMath.bearing(from: from, to: to), 90, accuracy: 0.01)
    }

    func testBearingWrapsToPositive() {
        let from = CLLocationCoordinate2D(latitude: 0, longitude: 0)
        let to = CLLocationCoordinate2D(latitude: 0, longitude: -1)
        XCTAssertEqual(GeoMath.bearing(from: from, to: to), 270, accuracy: 0.01)
    }

    func testCompassPoints() {
        XCTAssertEqual(GeoMath.compassPoint(for: 0), "N")
        XCTAssertEqual(GeoMath.compassPoint(for: 44), "NE")
        XCTAssertEqual(GeoMath.compassPoint(for: 90), "E")
        XCTAssertEqual(GeoMath.compassPoint(for: 180), "S")
        XCTAssertEqual(GeoMath.compassPoint(for: 359), "N")
    }
}

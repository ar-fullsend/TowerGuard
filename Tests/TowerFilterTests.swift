import XCTest
@testable import TowerGuard

final class TowerFilterTests: XCTestCase {
    private let tower = CellTower(mcc: 310, mnc: 260, lac: 1, cellID: 100,
                                  technology: .lte, latitude: 37.0, longitude: -122.0,
                                  rangeMeters: nil, samples: nil, updatedAt: nil)

    func testEmptyFilterMatchesEverything() {
        XCTAssertFalse(TowerFilter().isActive)
        XCTAssertTrue(TowerFilter().matches(tower, userLocation: nil))
    }

    func testTechnologyFilter() {
        var filter = TowerFilter()
        filter.technologies = [.nr5g]
        XCTAssertFalse(filter.matches(tower, userLocation: nil))
        filter.technologies.insert(.lte)
        XCTAssertTrue(filter.matches(tower, userLocation: nil))
    }

    func testNetworkFilter() {
        var filter = TowerFilter()
        filter.networks = ["310-260"]
        XCTAssertTrue(filter.matches(tower, userLocation: nil))
        filter.networks = ["262-1"]
        XCTAssertFalse(filter.matches(tower, userLocation: nil))
    }

    func testDistanceFilter() {
        var filter = TowerFilter()
        filter.maxDistanceMeters = 1_000
        let nearby = CoordinateBox(latitude: 37.0, longitude: -122.0)
        let farAway = CoordinateBox(latitude: 38.0, longitude: -122.0)
        XCTAssertTrue(filter.matches(tower, userLocation: nearby))
        XCTAssertFalse(filter.matches(tower, userLocation: farAway))
        // Unknown user location: distance filter can't apply, tower passes.
        XCTAssertTrue(filter.matches(tower, userLocation: nil))
    }
}

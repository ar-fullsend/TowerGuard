import XCTest
import CoreLocation
@testable import TowerGuard

final class ServingCellEstimatorTests: XCTestCase {
    private let userLocation = CLLocation(latitude: 37.0, longitude: -122.0)

    private func tower(cellID: Int, tech: RadioTechnology = .lte,
                       mcc: Int = 310, mnc: Int = 260,
                       lat: Double, lon: Double,
                       range: Double? = 2_000, samples: Int? = 50) -> CellTower {
        CellTower(mcc: mcc, mnc: mnc, lac: 1, cellID: cellID, technology: tech,
                  latitude: lat, longitude: lon,
                  rangeMeters: range, samples: samples, updatedAt: nil)
    }

    func testPrefersNearestMatchingTower() {
        let near = tower(cellID: 1, lat: 37.001, lon: -122.0)   // ~110 m
        let far = tower(cellID: 2, lat: 37.05, lon: -122.0)     // ~5.5 km
        let estimate = ServingCellEstimator.estimate(
            from: [far, near], location: userLocation, technology: .lte, homeNetwork: nil)
        XCTAssertEqual(estimate?.tower.cellID, 1)
    }

    func testTechnologyMismatchPenalized() {
        let nearGSM = tower(cellID: 1, tech: .gsm, lat: 37.001, lon: -122.0)
        let fartherLTE = tower(cellID: 2, tech: .lte, lat: 37.005, lon: -122.0)
        let estimate = ServingCellEstimator.estimate(
            from: [nearGSM, fartherLTE], location: userLocation, technology: .lte, homeNetwork: nil)
        XCTAssertEqual(estimate?.tower.cellID, 2)
    }

    func testHomeNetworkDisqualifiesOtherCarriers() {
        let otherCarrier = tower(cellID: 1, mnc: 410, lat: 37.001, lon: -122.0)
        let homeCarrier = tower(cellID: 2, mnc: 260, lat: 37.01, lon: -122.0)
        let estimate = ServingCellEstimator.estimate(
            from: [otherCarrier, homeCarrier], location: userLocation,
            technology: .lte, homeNetwork: "310-260")
        XCTAssertEqual(estimate?.tower.cellID, 2)
    }

    func testNoCandidatesReturnsNil() {
        let estimate = ServingCellEstimator.estimate(
            from: [], location: userLocation, technology: .lte, homeNetwork: nil)
        XCTAssertNil(estimate)

        // All candidates on the wrong network also yields nil.
        let wrongNetwork = tower(cellID: 1, mnc: 410, lat: 37.001, lon: -122.0)
        XCTAssertNil(ServingCellEstimator.estimate(
            from: [wrongNetwork], location: userLocation, technology: .lte, homeNetwork: "310-260"))
    }

    func testClearWinnerNearbyIsConfident() {
        let only = tower(cellID: 1, lat: 37.001, lon: -122.0)
        let estimate = ServingCellEstimator.estimate(
            from: [only], location: userLocation, technology: .lte, homeNetwork: nil)
        XCTAssertEqual(estimate?.confidence, .high)
    }
}

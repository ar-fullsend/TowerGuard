import Foundation
import CoreLocation

/// User-selected filters for which towers to show on the map and list.
struct TowerFilter: Equatable, Codable {
    /// Selected technologies; empty means "all".
    var technologies: Set<RadioTechnology> = []
    /// Selected MCC-MNC pairs as "mcc-mnc" strings; empty means "all".
    var networks: Set<String> = []
    /// Maximum distance from the user in meters; nil means unlimited.
    var maxDistanceMeters: Double? = nil

    var isActive: Bool {
        !technologies.isEmpty || !networks.isEmpty || maxDistanceMeters != nil
    }

    func matches(_ tower: CellTower, userLocation: CoordinateBox?) -> Bool {
        if !technologies.isEmpty && !technologies.contains(tower.technology) {
            return false
        }
        if !networks.isEmpty && !networks.contains("\(tower.mcc)-\(tower.mnc)") {
            return false
        }
        if let max = maxDistanceMeters, let loc = userLocation {
            if tower.distance(from: loc.coordinate) > max { return false }
        }
        return true
    }
}

/// Codable wrapper for a coordinate (CLLocationCoordinate2D isn't Codable).
struct CoordinateBox: Equatable, Codable {
    var latitude: Double
    var longitude: Double

    var coordinate: CLLocationCoordinate2D {
        .init(latitude: latitude, longitude: longitude)
    }
}

import SwiftUI
import MapKit
import CoreLocation

struct TowerDetailView: View {
    let tower: CellTower
    @EnvironmentObject private var locationService: LocationService

    var body: some View {
        List {
            Section {
                Map(initialPosition: .region(MKCoordinateRegion(
                    center: tower.coordinate,
                    latitudinalMeters: (tower.rangeMeters ?? 1_000) * 2.5,
                    longitudinalMeters: (tower.rangeMeters ?? 1_000) * 2.5
                ))) {
                    Marker("Tower", systemImage: "antenna.radiowaves.left.and.right",
                           coordinate: tower.coordinate)
                    if let range = tower.rangeMeters {
                        MapCircle(center: tower.coordinate, radius: range)
                            .foregroundStyle(.blue.opacity(0.15))
                            .stroke(.blue.opacity(0.5), lineWidth: 1)
                    }
                }
                .frame(height: 200)
                .listRowInsets(EdgeInsets())
                .allowsHitTesting(false)
            }

            Section("Identity") {
                LabeledContent("Technology", value: tower.technology.rawValue)
                LabeledContent("Cell ID", value: String(tower.cellID))
                LabeledContent("LAC/TAC", value: String(tower.lac))
                LabeledContent("MCC", value: String(tower.mcc))
                LabeledContent("MNC", value: String(tower.mnc))
            }

            Section("Location") {
                LabeledContent("Latitude", value: String(format: "%.5f", tower.latitude))
                LabeledContent("Longitude", value: String(format: "%.5f", tower.longitude))
                if let range = tower.rangeMeters {
                    LabeledContent("Est. range", value: GeoMath.formattedDistance(range))
                }
                if let samples = tower.samples {
                    LabeledContent("Samples", value: String(samples))
                }
                if let updated = tower.updatedAt {
                    LabeledContent("Updated", value: updated.formatted(date: .abbreviated, time: .shortened))
                }
            }

            if let coord = locationService.location?.coordinate {
                Section("From your position") {
                    let bearing = GeoMath.bearing(from: coord, to: tower.coordinate)
                    LabeledContent("Distance", value: GeoMath.formattedDistance(tower.distance(from: coord)))
                    LabeledContent("Bearing", value: String(format: "%.0f° (%@)", bearing, GeoMath.compassPoint(for: bearing)))
                    CompassPointerView(targetBearing: bearing)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .navigationTitle("Tower \(String(tower.cellID))")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Arrow that points toward the tower relative to device heading —
/// useful for aiming a directional antenna or just walking toward it.
struct CompassPointerView: View {
    let targetBearing: Double
    @EnvironmentObject private var locationService: LocationService

    var body: some View {
        let heading = locationService.heading?.trueHeading ?? 0
        Image(systemName: "location.north.fill")
            .font(.system(size: 44))
            .rotationEffect(.degrees(targetBearing - heading))
            .animation(.easeInOut(duration: 0.2), value: heading)
            .padding(.vertical, 8)
            .accessibilityLabel("Direction to tower")
    }
}

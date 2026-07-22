import SwiftUI
import CoreLocation

struct TowerListView: View {
    @EnvironmentObject private var towerStore: TowerStore
    @EnvironmentObject private var locationService: LocationService
    @EnvironmentObject private var telephonyService: CoreTelephonyService

    var body: some View {
        NavigationStack {
            List {
                Section("Current connection") {
                    LabeledContent("Radio", value: telephonyService.servingCell.technology.rawValue)
                    if let location = locationService.location {
                        LabeledContent("GPS accuracy",
                                       value: GeoMath.formattedDistance(location.horizontalAccuracy))
                    }
                }

                Section("Nearby towers") {
                    let towers = towerStore.visibleTowers(near: locationService.location)
                    if towers.isEmpty {
                        Text("No towers loaded yet. Open the Map tab and tap refresh, or add an OpenCellID key in Settings.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(towers) { tower in
                        NavigationLink(value: tower) {
                            TowerRow(tower: tower, userLocation: locationService.location)
                        }
                    }
                }
            }
            .navigationTitle("Towers")
            .navigationDestination(for: CellTower.self) { tower in
                TowerDetailView(tower: tower)
            }
        }
    }
}

private struct TowerRow: View {
    let tower: CellTower
    let userLocation: CLLocation?

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("\(tower.technology.rawValue) · Cell \(String(tower.cellID))")
                    .font(.headline)
                Text("MCC \(String(tower.mcc)) · MNC \(String(tower.mnc)) · LAC \(String(tower.lac))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let coord = userLocation?.coordinate {
                let distance = tower.distance(from: coord)
                let bearing = GeoMath.bearing(from: coord, to: tower.coordinate)
                VStack(alignment: .trailing) {
                    Text(GeoMath.formattedDistance(distance))
                    Text(GeoMath.compassPoint(for: bearing))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

import SwiftUI
import CoreLocation

struct TowerListView: View {
    @EnvironmentObject private var towerStore: TowerStore
    @EnvironmentObject private var locationService: LocationService
    @EnvironmentObject private var telephonyService: CoreTelephonyService
    @AppStorage("homeNetwork") private var homeNetwork = ""
    @State private var showManualEntry = false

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

                servingCellSection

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
            .sheet(isPresented: $showManualEntry) {
                ManualCellEntryView()
            }
        }
    }

    /// Identified (exact, from Field Test) or estimated serving cell.
    @ViewBuilder
    private var servingCellSection: some View {
        Section {
            if let identified = towerStore.identifiedServingTower {
                NavigationLink(value: identified) {
                    VStack(alignment: .leading, spacing: 2) {
                        TowerRow(tower: identified, userLocation: locationService.location)
                        Text("Identified via Field Test")
                            .font(.caption2)
                            .foregroundStyle(.green)
                    }
                }
            } else if let estimate = servingEstimate {
                NavigationLink(value: estimate.tower) {
                    VStack(alignment: .leading, spacing: 2) {
                        TowerRow(tower: estimate.tower, userLocation: locationService.location)
                        Text("Estimated · \(estimate.confidence.rawValue) confidence")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                Text("Not enough data to estimate your serving tower yet.")
                    .foregroundStyle(.secondary)
            }
            Button("Identify exactly (Field Test)…") { showManualEntry = true }
                .font(.callout)
        } header: {
            Text("Serving cell")
        } footer: {
            if towerStore.identifiedServingTower == nil {
                Text("iOS doesn't expose the serving cell ID, so the estimate ranks nearby towers by technology, network, and distance. Use Field Test entry for an exact match.")
            }
        }
    }

    private var servingEstimate: ServingCellEstimator.Estimate? {
        guard let location = locationService.location else { return nil }
        return ServingCellEstimator.estimate(
            from: towerStore.towers,
            location: location,
            technology: telephonyService.servingCell.technology,
            homeNetwork: homeNetwork.isEmpty ? nil : homeNetwork)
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

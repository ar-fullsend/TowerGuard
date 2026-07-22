import SwiftUI
import MapKit

struct TowerMapView: View {
    @EnvironmentObject private var locationService: LocationService
    @EnvironmentObject private var towerStore: TowerStore
    @AppStorage("openCellIDAPIKey") private var apiKey = ""

    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var visibleRegion: MKCoordinateRegion?
    @State private var selectedTower: CellTower?
    @State private var showFilters = false

    var body: some View {
        NavigationStack {
            Map(position: $cameraPosition, selection: $selectedTower) {
                UserAnnotation()
                ForEach(towerStore.visibleTowers(near: locationService.location)) { tower in
                    Marker(tower.technology.rawValue,
                           systemImage: "antenna.radiowaves.left.and.right",
                           coordinate: tower.coordinate)
                        .tint(color(for: tower.technology))
                        .tag(tower)
                }
            }
            .onMapCameraChange { context in
                visibleRegion = context.region
            }
            .mapControls {
                MapUserLocationButton()
                MapCompass()
                MapScaleView()
            }
            .sheet(item: $selectedTower) { tower in
                TowerDetailView(tower: tower)
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showFilters) {
                FilterView()
                    .presentationDetents([.medium])
            }
            .overlay(alignment: .bottom) {
                if let error = towerStore.lastError {
                    Text(error)
                        .font(.footnote)
                        .padding(8)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
                        .padding()
                }
            }
            .navigationTitle("TowerGuard")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showFilters = true
                    } label: {
                        Image(systemName: towerStore.filter.isActive
                              ? "line.3.horizontal.decrease.circle.fill"
                              : "line.3.horizontal.decrease.circle")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await loadTowers() }
                    } label: {
                        if towerStore.isLoading {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .disabled(towerStore.isLoading)
                }
            }
        }
    }

    private func loadTowers() async {
        let center = visibleRegion?.center
            ?? locationService.location?.coordinate
        guard let center else { return }
        let span = visibleRegion.map { max($0.span.latitudeDelta * 111_000, 1_000) } ?? 5_000
        await towerStore.refresh(around: center, apiKey: apiKey, spanMeters: min(span, 20_000))
    }

    private func color(for tech: RadioTechnology) -> Color {
        switch tech {
        case .nr5g: return .purple
        case .lte: return .blue
        case .umts: return .teal
        case .gsm: return .orange
        case .cdma: return .brown
        case .unknown: return .gray
        }
    }
}

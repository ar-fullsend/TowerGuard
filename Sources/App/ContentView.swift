import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var locationService: LocationService

    var body: some View {
        TabView {
            TowerMapView()
                .tabItem { Label("Map", systemImage: "map") }

            TowerListView()
                .tabItem { Label("Towers", systemImage: "antenna.radiowaves.left.and.right") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .onAppear { locationService.requestPermission() }
    }
}

#Preview {
    ContentView()
        .environmentObject(LocationService())
        .environmentObject(CoreTelephonyService())
        .environmentObject(TowerStore())
}

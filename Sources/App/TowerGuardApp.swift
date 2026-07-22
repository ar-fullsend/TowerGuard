import SwiftUI

@main
struct TowerGuardApp: App {
    @StateObject private var locationService = LocationService()
    @StateObject private var telephonyService = CoreTelephonyService()
    @StateObject private var towerStore = TowerStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(locationService)
                .environmentObject(telephonyService)
                .environmentObject(towerStore)
        }
    }
}

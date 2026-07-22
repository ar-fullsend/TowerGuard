import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var towerStore: TowerStore
    @AppStorage("openCellIDAPIKey") private var apiKey = ""
    @AppStorage("homeNetwork") private var homeNetwork = ""
    @State private var showClearConfirm = false
    @State private var exportURL: URL?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("OpenCellID API key", text: $apiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Data source")
                } footer: {
                    Text("Get a free key at opencellid.org. Tower data is only requested when you tap refresh, and your key is stored locally on this device.")
                }

                Section {
                    Picker("Home network", selection: $homeNetwork) {
                        Text("Not set").tag("")
                        ForEach(towerStore.availableNetworks, id: \.self) { network in
                            Text(network).tag(network)
                        }
                    }
                } header: {
                    Text("Carrier")
                } footer: {
                    Text("Your carrier's MCC-MNC (visible in Field Test, or pick from loaded data). Used to improve the serving-cell estimate; stays on this device.")
                }

                Section("Offline data") {
                    LabeledContent("Cached towers", value: String(towerStore.towers.count))
                    Button("Export as JSON") { export() }
                        .disabled(towerStore.towers.isEmpty)
                    Button("Clear cache", role: .destructive) { showClearConfirm = true }
                        .disabled(towerStore.towers.isEmpty)
                }

                Section("About") {
                    LabeledContent("Version", value: Bundle.main.appVersion)
                    Link("Source code on GitHub",
                         destination: URL(string: "https://github.com/ar-fullsend/TowerGuard")!)
                    Text("TowerGuard is free, open source, and privacy-first: no ads, no analytics, no tracking. All processing happens on your device.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .confirmationDialog("Delete all cached tower data?",
                                isPresented: $showClearConfirm,
                                titleVisibility: .visible) {
                Button("Clear cache", role: .destructive) { towerStore.clear() }
            }
            .sheet(item: $exportURL) { url in
                ShareLink(item: url) { Text("Share towers.json") }
                    .presentationDetents([.height(120)])
            }
        }
    }

    private func export() {
        guard let data = try? towerStore.exportJSON() else { return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("towers.json")
        try? data.write(to: url, options: .atomic)
        exportURL = url
    }
}

extension URL: Identifiable {
    public var id: String { absoluteString }
}

extension Bundle {
    var appVersion: String {
        let version = infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"
        let build = infoDictionary?["CFBundleVersion"] as? String
        return build.map { "\(version) (\($0))" } ?? version
    }
}

import SwiftUI

/// Filter sheet: technology, network, and max distance.
struct FilterView: View {
    @EnvironmentObject private var towerStore: TowerStore
    @Environment(\.dismiss) private var dismiss

    private let distanceOptions: [(label: String, meters: Double?)] = [
        ("Any", nil), ("1 km", 1_000), ("2 km", 2_000), ("5 km", 5_000), ("10 km", 10_000),
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Technology") {
                    ForEach(RadioTechnology.allCases) { tech in
                        Toggle(tech.rawValue, isOn: binding(for: tech))
                    }
                }

                if !towerStore.availableNetworks.isEmpty {
                    Section("Network (MCC-MNC)") {
                        ForEach(towerStore.availableNetworks, id: \.self) { network in
                            Toggle(network, isOn: binding(forNetwork: network))
                        }
                    }
                }

                Section("Max distance") {
                    Picker("Max distance", selection: $towerStore.filter.maxDistanceMeters) {
                        ForEach(distanceOptions, id: \.label) { option in
                            Text(option.label).tag(option.meters)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if towerStore.filter.isActive {
                    Button("Clear all filters", role: .destructive) {
                        towerStore.filter = TowerFilter()
                    }
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func binding(for tech: RadioTechnology) -> Binding<Bool> {
        Binding(
            get: { towerStore.filter.technologies.contains(tech) },
            set: { on in
                if on { towerStore.filter.technologies.insert(tech) }
                else { towerStore.filter.technologies.remove(tech) }
            }
        )
    }

    private func binding(forNetwork network: String) -> Binding<Bool> {
        Binding(
            get: { towerStore.filter.networks.contains(network) },
            set: { on in
                if on { towerStore.filter.networks.insert(network) }
                else { towerStore.filter.networks.remove(network) }
            }
        )
    }
}

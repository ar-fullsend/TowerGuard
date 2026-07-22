import SwiftUI

/// Guides the user through iOS Field Test mode and lets them enter the
/// serving cell identity they see there. We then resolve the exact tower
/// from cache or OpenCellID.
struct ManualCellEntryView: View {
    @EnvironmentObject private var towerStore: TowerStore
    @Environment(\.dismiss) private var dismiss
    @AppStorage("openCellIDAPIKey") private var apiKey = ""

    @State private var mcc = ""
    @State private var mnc = ""
    @State private var lac = ""
    @State private var cellID = ""
    @State private var isLookingUp = false
    @State private var resultMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("""
                    1. Open the Phone app and dial *3001#12345#*
                    2. In Field Test, open **RAT > Serving Cell Info** (LTE) or **NR Serving Cell Info** (5G)
                    3. Note these values:
                       • MCC (mobile country code)
                       • MNC (mobile network code)
                       • TAC or LAC
                       • Cell Identity / Cell ID
                    4. Enter them below to pin your exact serving tower
                    """)
                    .font(.callout)
                } header: {
                    Text("How to find your serving cell")
                } footer: {
                    Text("Field Test is a built-in iOS tool; dialing the code is free and makes no call.")
                }

                Section("Cell identity") {
                    numberField("MCC (e.g. 310)", text: $mcc)
                    numberField("MNC (e.g. 260)", text: $mnc)
                    numberField("TAC / LAC", text: $lac)
                    numberField("Cell ID", text: $cellID)
                }

                Section {
                    Button {
                        Task { await lookUp() }
                    } label: {
                        if isLookingUp {
                            ProgressView()
                        } else {
                            Text("Find this tower")
                        }
                    }
                    .disabled(isLookingUp || !inputValid)

                    if let resultMessage {
                        Text(resultMessage).font(.footnote).foregroundStyle(.secondary)
                    }
                }

                if towerStore.identifiedServingTower != nil {
                    Section {
                        Button("Clear identified tower", role: .destructive) {
                            towerStore.identifiedServingTower = nil
                        }
                    }
                }
            }
            .navigationTitle("Identify serving cell")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private var inputValid: Bool {
        Int(mcc) != nil && Int(mnc) != nil && Int(lac) != nil && Int(cellID) != nil
    }

    private func numberField(_ label: String, text: Binding<String>) -> some View {
        TextField(label, text: text)
            .keyboardType(.numberPad)
    }

    private func lookUp() async {
        guard let mccValue = Int(mcc), let mncValue = Int(mnc),
              let lacValue = Int(lac), let cidValue = Int(cellID) else { return }
        isLookingUp = true
        defer { isLookingUp = false }
        do {
            let found = try await towerStore.identifyServingCell(
                mcc: mccValue, mnc: mncValue, lac: lacValue, cellID: cidValue, apiKey: apiKey)
            if found {
                resultMessage = nil
                dismiss()
            } else {
                resultMessage = "OpenCellID doesn't know this cell yet. Double-check the values, or the cell may be too new."
            }
        } catch {
            resultMessage = error.localizedDescription
        }
    }
}

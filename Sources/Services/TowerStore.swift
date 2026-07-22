import Foundation
import CoreLocation

/// Central observable store: holds fetched towers, applies filters, and
/// caches results to disk so previously seen areas work offline.
@MainActor
final class TowerStore: ObservableObject {
    @Published private(set) var towers: [CellTower] = []
    @Published var filter = TowerFilter()
    @Published private(set) var isLoading = false
    @Published var lastError: String?

    /// Cell the user identified exactly via Field Test manual entry.
    /// Takes precedence over the automatic estimate in the UI.
    @Published var identifiedServingTower: CellTower?

    private let cacheURL: URL

    init() {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        cacheURL = dir.appendingPathComponent("towers.json")
        loadCache()
    }

    /// Towers passing the current filter, nearest first when a location is known.
    func visibleTowers(near location: CLLocation?) -> [CellTower] {
        let box = location.map { CoordinateBox(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude) }
        var result = towers.filter { filter.matches($0, userLocation: box) }
        if let coord = location?.coordinate {
            result.sort { $0.distance(from: coord) < $1.distance(from: coord) }
        }
        return result
    }

    /// Distinct networks (mcc-mnc) present in loaded data, for filter UI.
    var availableNetworks: [String] {
        Array(Set(towers.map { "\($0.mcc)-\($0.mnc)" })).sorted()
    }

    func refresh(around center: CLLocationCoordinate2D, apiKey: String, spanMeters: Double = 5_000) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let service = OpenCellIDService(apiKey: apiKey)
            let fetched = try await service.towers(in: BoundingBox(center: center, spanMeters: spanMeters))
            merge(fetched)
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
    }

    /// Looks up an exact cell (from Field Test values) and marks it as the
    /// identified serving tower. Returns whether the cell was found.
    func identifyServingCell(mcc: Int, mnc: Int, lac: Int, cellID: Int, apiKey: String) async throws -> Bool {
        // Prefer already-loaded data — works offline.
        let id = "\(mcc)-\(mnc)-\(lac)-\(cellID)"
        if let cached = towers.first(where: { $0.id == id }) {
            identifiedServingTower = cached
            return true
        }
        let service = OpenCellIDService(apiKey: apiKey)
        guard let tower = try await service.tower(mcc: mcc, mnc: mnc, lac: lac, cellID: cellID) else {
            return false
        }
        merge([tower])
        identifiedServingTower = tower
        return true
    }

    /// Merges new towers, replacing stale entries for the same cell.
    func merge(_ newTowers: [CellTower]) {
        var byID = Dictionary(uniqueKeysWithValues: towers.map { ($0.id, $0) })
        for tower in newTowers { byID[tower.id] = tower }
        towers = Array(byID.values)
        saveCache()
    }

    func clear() {
        towers = []
        try? FileManager.default.removeItem(at: cacheURL)
    }

    /// Exports current towers as JSON for the user (share sheet).
    func exportJSON() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(towers)
    }

    // MARK: - Cache

    private func loadCache() {
        guard let data = try? Data(contentsOf: cacheURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        towers = (try? decoder.decode([CellTower].self, from: data)) ?? []
    }

    private func saveCache() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(towers) {
            try? data.write(to: cacheURL, options: .atomic)
        }
    }
}

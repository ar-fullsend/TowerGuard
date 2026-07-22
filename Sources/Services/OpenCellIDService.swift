import Foundation
import CoreLocation

/// Queries the OpenCellID (unwiredlabs-compatible) API for cells inside a
/// bounding box. Requires a free API key the user supplies in Settings —
/// no key ships with the app, and no request is made until the user opts in.
struct OpenCellIDService {
    enum ServiceError: LocalizedError {
        case missingAPIKey
        case badResponse(Int)
        case decoding(Error)

        var errorDescription: String? {
            switch self {
            case .missingAPIKey:
                return "Add your free OpenCellID API key in Settings to load tower data."
            case .badResponse(let code):
                return "OpenCellID returned an error (HTTP \(code))."
            case .decoding(let error):
                return "Could not read OpenCellID data: \(error.localizedDescription)"
            }
        }
    }

    var apiKey: String
    var session: URLSession = .shared

    private static let baseURL = URL(string: "https://opencellid.org/cell/getInArea")!
    private static let cellGetURL = URL(string: "https://opencellid.org/cell/get")!

    /// Fetches cells within the given region (bounding box), newest first.
    func towers(in region: BoundingBox, limit: Int = 200) async throws -> [CellTower] {
        guard !apiKey.isEmpty else { throw ServiceError.missingAPIKey }

        var components = URLComponents(url: Self.baseURL, resolvingAgainstBaseURL: false)!
        components.queryItems = [
            .init(name: "key", value: apiKey),
            .init(name: "BBOX", value: region.bboxString),
            .init(name: "format", value: "json"),
            .init(name: "limit", value: String(limit)),
        ]

        let (data, response) = try await session.data(from: components.url!)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw ServiceError.badResponse(http.statusCode)
        }
        return try Self.decode(data)
    }

    /// Looks up a single cell by exact identity (e.g. values the user read
    /// from iOS Field Test mode). Returns nil if OpenCellID doesn't know it.
    func tower(mcc: Int, mnc: Int, lac: Int, cellID: Int) async throws -> CellTower? {
        guard !apiKey.isEmpty else { throw ServiceError.missingAPIKey }

        var components = URLComponents(url: Self.cellGetURL, resolvingAgainstBaseURL: false)!
        components.queryItems = [
            .init(name: "key", value: apiKey),
            .init(name: "mcc", value: String(mcc)),
            .init(name: "mnc", value: String(mnc)),
            .init(name: "lac", value: String(lac)),
            .init(name: "cellid", value: String(cellID)),
            .init(name: "format", value: "json"),
        ]

        let (data, response) = try await session.data(from: components.url!)
        if let http = response as? HTTPURLResponse {
            if http.statusCode == 404 { return nil }
            guard (200..<300).contains(http.statusCode) else {
                throw ServiceError.badResponse(http.statusCode)
            }
        }
        return try Self.decodeSingle(data)
    }

    static func decodeSingle(_ data: Data) throws -> CellTower? {
        do {
            let cell = try JSONDecoder().decode(Cell.self, from: data)
            return cell.tower
        } catch {
            // OpenCellID reports "cell not found" as {"error": ...} with 200.
            if (try? JSONDecoder().decode(APIError.self, from: data)) != nil {
                return nil
            }
            throw ServiceError.decoding(error)
        }
    }

    static func decode(_ data: Data) throws -> [CellTower] {
        do {
            let payload = try JSONDecoder().decode(Response.self, from: data)
            return payload.cells.map { $0.tower }
        } catch {
            throw ServiceError.decoding(error)
        }
    }

    // MARK: - Wire format

    private struct APIError: Decodable {
        let error: String
    }

    private struct Response: Decodable {
        let cells: [Cell]
    }

    private struct Cell: Decodable {
        let mcc: Int
        let mnc: Int
        let lac: Int
        let cellid: Int
        let radio: String?
        let lat: Double
        let lon: Double
        let range: Double?
        let samples: Int?
        let updated: TimeInterval?

        var tower: CellTower {
            CellTower(
                mcc: mcc, mnc: mnc, lac: lac, cellID: cellid,
                technology: RadioTechnology(openCellIDRadio: radio ?? ""),
                latitude: lat, longitude: lon,
                rangeMeters: range, samples: samples,
                updatedAt: updated.map { Date(timeIntervalSince1970: $0) }
            )
        }
    }
}

/// A latitude/longitude bounding box for area queries.
struct BoundingBox: Equatable {
    var minLatitude: Double
    var minLongitude: Double
    var maxLatitude: Double
    var maxLongitude: Double

    /// OpenCellID expects "latmin,lonmin,latmax,lonmax".
    var bboxString: String {
        "\(minLatitude),\(minLongitude),\(maxLatitude),\(maxLongitude)"
    }

    init(minLatitude: Double, minLongitude: Double, maxLatitude: Double, maxLongitude: Double) {
        self.minLatitude = minLatitude
        self.minLongitude = minLongitude
        self.maxLatitude = maxLatitude
        self.maxLongitude = maxLongitude
    }

    /// Box of `spanMeters` on a side centered on a coordinate.
    init(center: CLLocationCoordinate2D, spanMeters: Double) {
        let latDelta = spanMeters / 111_000 / 2
        let lonDelta = spanMeters / (111_000 * max(cos(center.latitude * .pi / 180), 0.01)) / 2
        minLatitude = center.latitude - latDelta
        maxLatitude = center.latitude + latDelta
        minLongitude = center.longitude - lonDelta
        maxLongitude = center.longitude + lonDelta
    }
}

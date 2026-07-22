import Foundation
import CoreLocation

/// Radio access technology reported for a cell.
enum RadioTechnology: String, Codable, CaseIterable, Identifiable {
    case nr5g = "5G"
    case lte = "LTE"
    case umts = "UMTS"
    case gsm = "GSM"
    case cdma = "CDMA"
    case unknown = "Unknown"

    var id: String { rawValue }

    /// Maps an OpenCellID `radio` field to a technology.
    init(openCellIDRadio: String) {
        switch openCellIDRadio.uppercased() {
        case "NR": self = .nr5g
        case "LTE": self = .lte
        case "UMTS", "WCDMA": self = .umts
        case "GSM": self = .gsm
        case "CDMA": self = .cdma
        default: self = .unknown
        }
    }
}

/// A cell tower (or more precisely, a cell) known from the local database
/// or an external source such as OpenCellID.
struct CellTower: Identifiable, Codable, Equatable, Hashable {
    var id: String { "\(mcc)-\(mnc)-\(lac)-\(cellID)" }

    /// Mobile country code.
    let mcc: Int
    /// Mobile network code.
    let mnc: Int
    /// Location area code (GSM/UMTS) or tracking area code (LTE/NR).
    let lac: Int
    /// Cell identifier.
    let cellID: Int

    let technology: RadioTechnology
    let latitude: Double
    let longitude: Double

    /// Approximate coverage radius in meters, if known.
    let rangeMeters: Double?
    /// Number of measurement samples backing this location, if known.
    let samples: Int?
    /// Last time this cell was seen/updated in the source database.
    let updatedAt: Date?

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// Distance in meters from the given coordinate.
    func distance(from coordinate: CLLocationCoordinate2D) -> CLLocationDistance {
        CLLocation(latitude: latitude, longitude: longitude)
            .distance(from: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude))
    }
}

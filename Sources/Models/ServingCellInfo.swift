import Foundation

/// Information about the cell currently serving the device, as far as
/// public iOS APIs allow. Core Telephony exposes carrier and radio
/// technology; raw CID/LAC and signal metrics are not available via
/// public API, so those fields are optional and populated only when a
/// source (e.g. field-test import) provides them.
struct ServingCellInfo: Equatable {
    let carrierName: String?
    let mcc: Int?
    let mnc: Int?
    let technology: RadioTechnology
    let timestamp: Date

    init(carrierName: String? = nil,
         mcc: Int? = nil,
         mnc: Int? = nil,
         technology: RadioTechnology = .unknown,
         timestamp: Date = Date()) {
        self.carrierName = carrierName
        self.mcc = mcc
        self.mnc = mnc
        self.technology = technology
        self.timestamp = timestamp
    }
}

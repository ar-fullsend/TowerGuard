import Foundation
import CoreTelephony
import Combine

/// Reads what public Core Telephony APIs expose about the serving network:
/// current radio access technology per SIM. (Carrier name/MCC/MNC via
/// CTCarrier is deprecated and returns placeholders on iOS 16+, so we
/// surface only what the OS still reports truthfully.)
@MainActor
final class CoreTelephonyService: ObservableObject {
    @Published private(set) var servingCell = ServingCellInfo()

    private let networkInfo = CTTelephonyNetworkInfo()
    private var cancellable: AnyCancellable?

    init() {
        refresh()
        cancellable = NotificationCenter.default
            .publisher(for: .CTServiceRadioAccessTechnologyDidChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.refresh() }
    }

    func refresh() {
        let radio = networkInfo.serviceCurrentRadioAccessTechnology?.values.first
        servingCell = ServingCellInfo(technology: Self.technology(forRadioAccess: radio))
    }

    static func technology(forRadioAccess value: String?) -> RadioTechnology {
        guard let value else { return .unknown }
        switch value {
        case CTRadioAccessTechnologyNR, CTRadioAccessTechnologyNRNSA:
            return .nr5g
        case CTRadioAccessTechnologyLTE:
            return .lte
        case CTRadioAccessTechnologyWCDMA,
             CTRadioAccessTechnologyHSDPA,
             CTRadioAccessTechnologyHSUPA:
            return .umts
        case CTRadioAccessTechnologyGPRS,
             CTRadioAccessTechnologyEdge:
            return .gsm
        case CTRadioAccessTechnologyCDMA1x,
             CTRadioAccessTechnologyCDMAEVDORev0,
             CTRadioAccessTechnologyCDMAEVDORevA,
             CTRadioAccessTechnologyCDMAEVDORevB,
             CTRadioAccessTechnologyeHRPD:
            return .cdma
        default:
            return .unknown
        }
    }
}

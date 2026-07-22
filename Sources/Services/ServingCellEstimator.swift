import Foundation
import CoreLocation

/// Infers which cell is most likely serving the device. iOS gives us no
/// ground truth, so this ranks known towers by how well they match the
/// current radio technology, the user's home network, and distance
/// relative to each cell's estimated range. The result is explicitly a
/// guess and carries a confidence level.
enum ServingCellEstimator {

    struct Estimate: Equatable {
        let tower: CellTower
        let score: Double
        let confidence: Confidence
    }

    enum Confidence: String {
        case high = "High"
        case medium = "Medium"
        case low = "Low"
    }

    /// - Parameters:
    ///   - towers: candidate towers (typically the store's loaded set).
    ///   - location: current user location.
    ///   - technology: current serving radio technology from Core Telephony.
    ///   - homeNetwork: user's carrier as "mcc-mnc", if configured.
    static func estimate(from towers: [CellTower],
                         location: CLLocation,
                         technology: RadioTechnology,
                         homeNetwork: String?) -> Estimate? {
        let coord = location.coordinate

        var best: (tower: CellTower, score: Double)?
        var runnerUpScore = 0.0

        for tower in towers {
            var score = 1.0

            // Wrong network is disqualifying when we know the home network.
            if let home = homeNetwork, !home.isEmpty {
                guard "\(tower.mcc)-\(tower.mnc)" == home else { continue }
            }

            // Technology match matters a lot; unknown device tech is neutral.
            if technology != .unknown {
                score *= (tower.technology == technology) ? 1.0 : 0.25
            }

            // Distance vs the cell's estimated range: inside range is good,
            // far outside decays quickly.
            let distance = tower.distance(from: coord)
            let range = tower.rangeMeters ?? defaultRange(for: tower.technology)
            let ratio = distance / max(range, 100)
            score *= 1.0 / (1.0 + ratio * ratio)

            // More measurement samples = more trustworthy position.
            if let samples = tower.samples {
                score *= min(1.0, 0.5 + Double(samples) / 50.0)
            }

            if score > (best?.score ?? 0) {
                runnerUpScore = best?.score ?? 0
                best = (tower, score)
            } else if score > runnerUpScore {
                runnerUpScore = score
            }
        }

        guard let best, best.score > 0.01 else { return nil }
        return Estimate(tower: best.tower,
                        score: best.score,
                        confidence: confidence(bestScore: best.score, runnerUp: runnerUpScore))
    }

    /// Typical coverage radius when the database has no range estimate.
    static func defaultRange(for technology: RadioTechnology) -> Double {
        switch technology {
        case .nr5g: return 500      // often small cells / mmWave-ish
        case .lte: return 2_000
        case .umts: return 3_000
        case .gsm, .cdma: return 5_000
        case .unknown: return 2_000
        }
    }

    private static func confidence(bestScore: Double, runnerUp: Double) -> Confidence {
        // Confident only when the best candidate is both plausible in
        // absolute terms and clearly ahead of the next one.
        let margin = runnerUp > 0 ? bestScore / runnerUp : .infinity
        if bestScore > 0.4 && margin > 2 { return .high }
        if bestScore > 0.15 && margin > 1.3 { return .medium }
        return .low
    }
}

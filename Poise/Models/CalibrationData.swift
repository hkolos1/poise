import Foundation

/// The neutral head orientation captured during calibration, in degrees.
struct CalibrationData: Codable, Equatable, Sendable {
    var pitch: Double
    var roll: Double
    var date: Date
}

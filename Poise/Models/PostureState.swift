/// What Poise shows about head posture. Poise estimates head position only, not spinal posture.
enum PostureState: Equatable, Sendable {
    case notCalibrated
    case good
    case poor
}

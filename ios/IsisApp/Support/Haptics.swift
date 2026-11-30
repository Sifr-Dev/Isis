import Foundation
import IsisDomain

/// Haptic feedback seam. The Android build vibrates with a short waveform when a
/// countdown finishes; iOS uses the equivalent success notification feedback.
@MainActor
public protocol Haptics {
    func timerCompleted()
}

@MainActor
public struct NoopHaptics: Haptics {
    public init() {}
    public func timerCompleted() {}
}

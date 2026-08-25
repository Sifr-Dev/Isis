import Foundation
import UIKit

/// The iOS completion feedback: the same short double-pulse the user feels on
/// Android's waveform, expressed as the platform's success notification.
@MainActor
public struct UIKitHaptics: Haptics {
    public init() {}

    public func timerCompleted() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
    }
}

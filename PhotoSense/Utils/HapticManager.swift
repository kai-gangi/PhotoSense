import UIKit
import SwiftUI

/// Provides haptic feedback utilities for the app.
enum HapticManager {
    /// Triggers a light impact feedback.
    static func lightTap() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }
    /// Triggers a medium impact feedback.
    static func mediumTap() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }
    /// Triggers a heavy impact feedback.
    static func heavyTap() {
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.impactOccurred()
    }
    /// Triggers a soft impact feedback.
    static func softTap() {
        let generator = UIImpactFeedbackGenerator(style: .soft)
        generator.impactOccurred()
    }
    /// Triggers a rigid impact feedback.
    static func rigidTap() {
        let generator = UIImpactFeedbackGenerator(style: .rigid)
        generator.impactOccurred()
    }
    /// Triggers a success notification feedback.
    static func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
    /// Triggers a warning notification feedback.
    static func warning() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
    }
    /// Triggers an error notification feedback.
    static func error() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
    }
    /// Triggers a selection feedback.
    static func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }
}

enum HapticStyle {
extension View {
    /// Adds haptic feedback on tap.
    func hapticOnTap(_ style: HapticStyle = .medium) -> some View {
        self.simultaneousGesture(
            TapGesture().onEnded { _ in
                style.trigger()
            }
        )
    }
}

/// Supported haptic feedback styles.
enum HapticStyle {
    case light, medium, heavy, soft, rigid, success, warning, error, selection
    /// Triggers the corresponding haptic feedback.
    func trigger() {
        switch self {
        case .light: HapticManager.lightTap()
        case .medium: HapticManager.mediumTap()
        case .heavy: HapticManager.heavyTap()
        case .soft: HapticManager.softTap()
        case .rigid: HapticManager.rigidTap()
        case .success: HapticManager.success()
        case .warning: HapticManager.warning()
        case .error: HapticManager.error()
        case .selection: HapticManager.selection()
        }
    }
}

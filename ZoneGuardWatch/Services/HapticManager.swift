import Foundation
import WatchKit

/// Distinct WatchKit haptic feedback patterns for coaching stages and workout milestones.
@MainActor
final class HapticManager {
    private let device = WKInterfaceDevice.current()

    func play(for stage: CoachingStage) {
        switch stage {
        case .approaching:
            // Gentle warning tap.
            device.play(.directionUp)
        case .entering:
            // Distinct warning double-pulse.
            device.play(.notification)
            Task {
                try? await Task.sleep(for: .milliseconds(180))
                device.play(.retry)
            }
        case .sustainedOvershoot, .zoneBudgetExceeded:
            // Stronger unmistakable alert pattern.
            device.play(.failure)
            Task {
                try? await Task.sleep(for: .milliseconds(220))
                device.play(.failure)
            }
        case .recovered:
            device.play(.success)
        case .inZone:
            break
        }
    }

    func playSplitMilestone() {
        device.play(.click)
        Task {
            try? await Task.sleep(for: .milliseconds(140))
            device.play(.directionUp)
        }
    }

    func playStart() {
        device.play(.start)
    }

    func playPause() {
        device.play(.stop)
    }

    func playResume() {
        device.play(.start)
    }

    func playComplete() {
        device.play(.success)
        Task {
            try? await Task.sleep(for: .milliseconds(240))
            device.play(.notification)
        }
    }
}

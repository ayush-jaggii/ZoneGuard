import Foundation
import WatchConnectivity

/// WatchConnectivity bridge on iPhone for receiving workouts from Apple Watch
/// and syncing updated profiles & heart-rate zone settings back to the Watch.
@MainActor
final class iOSConnectivityService: NSObject, WCSessionDelegate {
    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    var onWorkoutReceived: ((CompletedWorkoutRecord) -> Void)?
    var isWatchPaired: Bool {
        WCSession.isSupported() && WCSession.default.isPaired
    }

    override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    func pushSettings(_ settings: ZoneGuardSettings, profiles: [WorkoutProfile]) {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        var context: [String: Any] = [:]
        if let sData = try? encoder.encode(settings) {
            context["settings"] = sData
        }
        if let pData = try? encoder.encode(profiles) {
            context["profiles"] = pData
        }
        try? WCSession.default.updateApplicationContext(context)
    }

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {}

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let data = userInfo["completedWorkout"] as? Data else { return }
        Task { @MainActor in
            if let workout = try? self.decoder.decode(CompletedWorkoutRecord.self, from: data) {
                self.onWorkoutReceived?(workout)
            }
        }
    }
}

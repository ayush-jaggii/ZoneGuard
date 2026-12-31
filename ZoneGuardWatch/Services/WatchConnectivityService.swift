import Foundation
import WatchConnectivity

/// Resilient WatchConnectivity transport from Watch to iPhone.
@MainActor
final class WatchConnectivityService: NSObject, WCSessionDelegate {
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

    var onSettingsReceived: ((ZoneGuardSettings) -> Void)?
    var onProfilesReceived: (([WorkoutProfile]) -> Void)?

    override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    func sendCompletedWorkout(_ workout: CompletedWorkoutRecord) {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else {
            WorkoutPersistence.shared.enqueueForSync(workout)
            return
        }
        guard let data = try? encoder.encode(workout) else { return }
        WCSession.default.transferUserInfo(["completedWorkout": data, "workoutID": workout.id.uuidString])
        WorkoutPersistence.shared.markSynced(workoutID: workout.id)
    }

    func flushPendingWorkouts() {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        for workout in WorkoutPersistence.shared.loadPendingSync() {
            sendCompletedWorkout(workout)
        }
    }

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        if activationState == .activated {
            Task { @MainActor in
                self.flushPendingWorkouts()
            }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        let settingsData = applicationContext["settings"] as? Data
        let profilesData = applicationContext["profiles"] as? Data
        Task { @MainActor in
            self.handleIncomingData(settingsData: settingsData, profilesData: profilesData)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        let settingsData = userInfo["settings"] as? Data
        let profilesData = userInfo["profiles"] as? Data
        Task { @MainActor in
            self.handleIncomingData(settingsData: settingsData, profilesData: profilesData)
        }
    }

    private func handleIncomingData(settingsData: Data?, profilesData: Data?) {
        if let data = settingsData,
           let settings = try? decoder.decode(ZoneGuardSettings.self, from: data) {
            WorkoutPersistence.shared.saveSettings(settings)
            onSettingsReceived?(settings)
        }
        if let data = profilesData,
           let profiles = try? decoder.decode([WorkoutProfile].self, from: data) {
            WorkoutPersistence.shared.saveProfiles(profiles)
            onProfilesReceived?(profiles)
        }
    }
}

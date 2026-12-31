import Foundation

/// Atomic local JSON persistence on Apple Watch so workouts, profiles, and settings
/// survive disconnects, restarts, or background termination.
final class WorkoutPersistence: @unchecked Sendable {
    static let shared = WorkoutPersistence()

    private let fileManager = FileManager.default
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private var baseURL: URL {
        let dir = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let folder = dir.appendingPathComponent("ZoneGuard", isDirectory: true)
        if !fileManager.fileExists(atPath: folder.path) {
            try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        return folder
    }

    private var workoutsURL: URL { baseURL.appendingPathComponent("completed_workouts.json") }
    private var profilesURL: URL { baseURL.appendingPathComponent("profiles.json") }
    private var settingsURL: URL { baseURL.appendingPathComponent("settings.json") }
    private var pendingSyncURL: URL { baseURL.appendingPathComponent("pending_sync.json") }

    private init() {
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func saveSettings(_ settings: ZoneGuardSettings) {
        write(settings, to: settingsURL)
    }

    func loadSettings() -> ZoneGuardSettings {
        read(ZoneGuardSettings.self, from: settingsURL) ?? ZoneGuardSettings()
    }

    func saveProfiles(_ profiles: [WorkoutProfile]) {
        write(profiles, to: profilesURL)
    }

    func loadProfiles() -> [WorkoutProfile] {
        read([WorkoutProfile].self, from: profilesURL) ?? WorkoutProfile.presets
    }

    func appendWorkout(_ workout: CompletedWorkoutRecord) {
        var existing = loadWorkouts()
        // Prevent duplicate saves by matching id or HealthKit UUID.
        if existing.contains(where: {
            $0.id == workout.id || (workout.healthKitWorkoutUUID != nil && $0.healthKitWorkoutUUID == workout.healthKitWorkoutUUID)
        }) {
            return
        }
        existing.insert(workout, at: 0)
        write(existing, to: workoutsURL)
    }

    func updateWorkout(_ workout: CompletedWorkoutRecord) {
        var existing = loadWorkouts()
        if let idx = existing.firstIndex(where: { $0.id == workout.id }) {
            existing[idx] = workout
            write(existing, to: workoutsURL)
        }
    }

    func loadWorkouts() -> [CompletedWorkoutRecord] {
        read([CompletedWorkoutRecord].self, from: workoutsURL) ?? []
    }

    func enqueueForSync(_ workout: CompletedWorkoutRecord) {
        var queue = loadPendingSync()
        if !queue.contains(where: { $0.id == workout.id }) {
            queue.append(workout)
            write(queue, to: pendingSyncURL)
        }
    }

    func loadPendingSync() -> [CompletedWorkoutRecord] {
        read([CompletedWorkoutRecord].self, from: pendingSyncURL) ?? []
    }

    func markSynced(workoutID: UUID) {
        var queue = loadPendingSync()
        queue.removeAll { $0.id == workoutID }
        write(queue, to: pendingSyncURL)
    }

    private func write<T: Encodable>(_ value: T, to url: URL) {
        guard let data = try? encoder.encode(value) else { return }
        try? data.write(to: url, options: [.atomic])
    }

    private func read<T: Decodable>(_ type: T.Type, from url: URL) -> T? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode(type, from: data)
    }
}

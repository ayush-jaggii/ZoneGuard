import Foundation
import Observation

/// Central @Observable state store for ZoneGuard iOS.
@Observable
@MainActor
final class iOSAppStore {
    let healthKit = iOSHealthKitService()
    let connectivity = iOSConnectivityService()

    var settings: ZoneGuardSettings
    var profiles: [WorkoutProfile]
    var workouts: [CompletedWorkoutRecord]
    var isHealthAuthorized: Bool = false
    var isSyncingHealthKit: Bool = false
    var statusMessage: String?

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

    private var baseURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folder = dir.appendingPathComponent("ZoneGuard", isDirectory: true)
        if !FileManager.default.fileExists(atPath: folder.path) {
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        return folder
    }

    private var workoutsURL: URL { baseURL.appendingPathComponent("workouts.json") }
    private var profilesURL: URL { baseURL.appendingPathComponent("profiles.json") }
    private var settingsURL: URL { baseURL.appendingPathComponent("settings.json") }

    init() {
        self.settings = Self.load(ZoneGuardSettings.self, filename: "settings.json") ?? ZoneGuardSettings()
        self.profiles = Self.load([WorkoutProfile].self, filename: "profiles.json") ?? WorkoutProfile.presets
        self.workouts = Self.load([CompletedWorkoutRecord].self, filename: "workouts.json") ?? []

        connectivity.onWorkoutReceived = { [weak self] workout in
            self?.upsertWorkout(workout)
        }
    }

    // MARK: - Persistence & Sync

    func saveAndPushSettings() {
        write(settings, to: settingsURL)
        connectivity.pushSettings(settings, profiles: profiles)
    }

    func saveAndPushProfiles() {
        write(profiles, to: profilesURL)
        connectivity.pushSettings(settings, profiles: profiles)
    }

    func upsertWorkout(_ workout: CompletedWorkoutRecord) {
        if let idx = workouts.firstIndex(where: {
            $0.id == workout.id ||
            (workout.healthKitWorkoutUUID != nil && $0.healthKitWorkoutUUID == workout.healthKitWorkoutUUID)
        }) {
            workouts[idx] = workout
        } else {
            workouts.append(workout)
        }
        workouts.sort { $0.startDate > $1.startDate }
        write(workouts, to: workoutsURL)
    }

    func requestHealthAccessAndSync() async {
        isSyncingHealthKit = true
        defer { isSyncingHealthKit = false }
        do {
            try await healthKit.requestAuthorization()
            isHealthAuthorized = true
            let hkWorkouts = await healthKit.fetchRunningWorkouts(limit: 40, zoneConfig: settings.zoneConfig)
            for w in hkWorkouts {
                // Only add if not already represented by a richer Watch-synced ZoneGuard record.
                let exists = workouts.contains {
                    $0.healthKitWorkoutUUID == w.healthKitWorkoutUUID || $0.id == w.id
                }
                if !exists {
                    workouts.append(w)
                }
            }
            workouts.sort { $0.startDate > $1.startDate }
            write(workouts, to: workoutsURL)
        } catch {
            statusMessage = "HealthKit access denied: \(error.localizedDescription)"
        }
    }

    // MARK: - Computed Analytics

    var weeklyWorkouts: [CompletedWorkoutRecord] {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return workouts.filter { $0.startDate >= weekAgo }
    }

    var weeklyDistanceMeters: Double {
        weeklyWorkouts.reduce(0) { $0 + $1.distanceMeters }
    }

    var weeklyDurationSeconds: TimeInterval {
        weeklyWorkouts.reduce(0) { $0 + $1.durationSeconds }
    }

    var aggregateZoneDistribution: ZoneDistribution {
        var total = ZoneDistribution()
        for w in workouts {
            for z in HeartRateZone.allCases {
                total.add(w.zoneDistribution.seconds(in: z), to: z)
            }
        }
        return total
    }

    private func write<T: Encodable>(_ value: T, to url: URL) {
        guard let data = try? encoder.encode(value) else { return }
        try? data.write(to: url, options: [.atomic])
    }

    private static func load<T: Decodable>(_ type: T.Type, filename: String) -> T? {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let url = dir.appendingPathComponent("ZoneGuard").appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: url) else { return nil }
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return try? d.decode(type, from: data)
    }
}

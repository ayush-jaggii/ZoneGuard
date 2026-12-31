import Foundation
import HealthKit
import CoreMotion
import Observation

/// Central workout coordinator for ZoneGuard Watch.
/// Manages HKWorkoutSession, HKLiveWorkoutBuilder, HKWorkoutRouteBuilder,
/// GPS tracking, CoreMotion cadence fallback, predictive heart-rate coaching,
/// automatic/manual splits, and non-distorting post-workout HR recovery.
@Observable
@MainActor
final class WorkoutManager: NSObject {
    enum SessionPhase: Equatable {
        case idle
        case starting
        case running
        case paused
        case saving
        case recovery
        case summary
    }

    // Dependencies
    private let healthKit = HealthKitManager()
    private let location = LocationManager()
    private let haptics = HapticManager()
    private let audioCoach = AudioCoach()
    private let connectivity = WatchConnectivityService()
    private let pedometer = CMPedometer()

    // Engines
    private var zoneCalculator: ZoneCalculator
    private var coachingEngine: PredictiveCoachingEngine
    private let splitTracker = SplitTracker(splitDistanceMeters: 1000.0)
    private let recoveryTracker = RecoveryTracker()

    // HealthKit live objects
    private var workoutSession: HKWorkoutSession?
    private var workoutBuilder: HKLiveWorkoutBuilder?
    private var routeBuilder: HKWorkoutRouteBuilder?

    // Published state
    var phase: SessionPhase = .idle
    var settings: ZoneGuardSettings
    var profiles: [WorkoutProfile]
    var selectedProfile: WorkoutProfile
    var metrics = LiveMetricsSnapshot()
    var zoneStatus: ZoneStatusSnapshot?
    var zoneDistribution = ZoneDistribution()
    var activeAlert: CoachingAlert?
    var coachingStage: CoachingStage = .inZone
    var completedSplits: [SplitRecord] = []
    var lastCompletedWorkout: CompletedWorkoutRecord?
    var recoveryData: HeartRateRecoveryData?
    var errorMessage: String?
    var isAuthorized: Bool = false

    // Internal series buffers
    private var workoutStartDate: Date?
    private var hrSeries: [HeartRateSamplePoint] = []
    private var cadenceSeries: [DynamicsSamplePoint] = []
    private var powerSeries: [DynamicsSamplePoint] = []
    private var strideSeries: [DynamicsSamplePoint] = []
    private var verticalOscSeries: [DynamicsSamplePoint] = []
    private var gctSeries: [DynamicsSamplePoint] = []
    private var coachingAlertCount: Int = 0
    private var bestPaceSecPerKm: Double?
    private var halfWayAnnounced: Bool = false
    private var timerTask: Task<Void, Never>?
    private var recoveryQuery: HKAnchoredObjectQuery?
    private var recoveryEndTask: Task<Void, Never>?

    override init() {
        let loadedSettings = WorkoutPersistence.shared.loadSettings()
        let loadedProfiles = WorkoutPersistence.shared.loadProfiles()
        self.settings = loadedSettings
        self.profiles = loadedProfiles
        self.selectedProfile = loadedProfiles.first ?? WorkoutProfile.presets[0]
        self.zoneCalculator = ZoneCalculator(configuration: loadedSettings.zoneConfig)
        self.coachingEngine = PredictiveCoachingEngine(
            zoneCalculator: ZoneCalculator(configuration: loadedSettings.zoneConfig),
            coachingConfig: loadedSettings.coachingConfig,
            targetProfile: loadedProfiles.first ?? WorkoutProfile.presets[0]
        )
        super.init()

        connectivity.onSettingsReceived = { [weak self] newSettings in
            self?.applySettings(newSettings)
        }
        connectivity.onProfilesReceived = { [weak self] newProfiles in
            guard let self else { return }
            self.profiles = newProfiles
            if let match = newProfiles.first(where: { $0.id == self.selectedProfile.id }) {
                self.selectedProfile = match
            } else if let first = newProfiles.first {
                self.selectedProfile = first
            }
            self.coachingEngine.targetProfile = self.selectedProfile
        }

        location.onLocationUpdate = { [weak self] _, totalGPSDistance, elevGain, altitude in
            guard let self, self.phase == .running else { return }
            if self.metrics.distanceMeters < totalGPSDistance {
                self.metrics.distanceMeters = totalGPSDistance
            }
            self.metrics.elevationGainMeters = elevGain
            self.splitTracker.recordSample(
                heartRate: self.metrics.heartRateBPM,
                cadenceSPM: self.metrics.cadenceSPM,
                elevationMeters: altitude
            )
            self.checkSplitsAndMilestones()
        }
    }

    func applySettings(_ newSettings: ZoneGuardSettings) {
        settings = newSettings
        WorkoutPersistence.shared.saveSettings(newSettings)
        let calc = ZoneCalculator(configuration: newSettings.zoneConfig)
        zoneCalculator = calc
        coachingEngine.zoneCalculator = calc
        coachingEngine.coachingConfig = newSettings.coachingConfig
    }

    func requestPermissions() async {
        do {
            try await healthKit.requestAuthorization()
            isAuthorized = true
            location.requestAuthorization()

            if settings.zoneConfig.method == .heartRateReserve,
               let resting = await healthKit.fetchLatestRestingHeartRate() {
                var updated = settings
                updated.zoneConfig.restingHeartRate = resting
                applySettings(updated)
            }
        } catch {
            errorMessage = "Health access needed: \(error.localizedDescription)"
        }
    }

    func selectProfile(_ profile: WorkoutProfile) {
        selectedProfile = profile
        coachingEngine.targetProfile = profile
    }

    // MARK: - Workout Lifecycle

    func startOutdoorRun() async {
        guard phase == .idle || phase == .summary else { return }
        phase = .starting
        errorMessage = nil

        if !isAuthorized {
            await requestPermissions()
        }

        guard healthKit.isHealthDataAvailable else {
            errorMessage = "HealthKit is unavailable on this device."
            phase = .idle
            return
        }

        let config = HKWorkoutConfiguration()
        config.activityType = .running
        config.locationType = .outdoor

        do {
            let session = try HKWorkoutSession(healthStore: healthKit.healthStore, configuration: config)
            let builder = session.associatedWorkoutBuilder()
            builder.dataSource = HKLiveWorkoutDataSource(healthStore: healthKit.healthStore, workoutConfiguration: config)

            // Explicitly enable running dynamics collection where supported on Watch SE 2 / watchOS.
            let extraTypes: [HKQuantityTypeIdentifier] = [
                .runningPower,
                .runningStrideLength,
                .runningVerticalOscillation,
                .runningGroundContactTime,
                .runningSpeed
            ]
            for id in extraTypes {
                if let qType = HKQuantityType.quantityType(forIdentifier: id) {
                    builder.dataSource?.enableCollection(for: qType, predicate: nil)
                }
            }

            session.delegate = self
            builder.delegate = self

            workoutSession = session
            workoutBuilder = builder
            routeBuilder = HKWorkoutRouteBuilder(healthStore: healthKit.healthStore, device: .local())

            resetRunState()
            let now = Date()
            workoutStartDate = now

            session.startActivity(with: now)
            try await builder.beginCollection(at: now)
            location.startTracking(with: routeBuilder)
            startPedometerCadence()
            startElapsedTimer()

            phase = .running
            haptics.playStart()
            if settings.coachingConfig.alertMode == .combined || settings.coachingConfig.alertMode == .voiceOnly {
                audioCoach.speak("Workout started. Target \(selectedProfile.primaryTargetZone.title).", force: true)
            }
        } catch {
            errorMessage = "Could not start workout: \(error.localizedDescription)"
            phase = .idle
        }
    }

    func pause() {
        guard phase == .running else { return }
        workoutSession?.pause()
        location.pauseTracking()
        phase = .paused
        haptics.playPause()
    }

    func resume() {
        guard phase == .paused else { return }
        workoutSession?.resume()
        location.resumeTracking()
        phase = .running
        haptics.playResume()
    }

    func recordManualLap() {
        guard phase == .running || phase == .paused else { return }
        let lap = splitTracker.recordManualLap(
            totalDistance: metrics.distanceMeters,
            totalElapsed: metrics.elapsedSeconds,
            timestamp: Date()
        )
        completedSplits = splitTracker.completedSplits
        haptics.playSplitMilestone()
        if let builder = workoutBuilder {
            let interval = DateInterval(start: lap.endTimestamp.addingTimeInterval(-lap.durationSeconds), end: lap.endTimestamp)
            let event = HKWorkoutEvent(type: .lap, dateInterval: interval, metadata: ["split": lap.index])
            builder.addWorkoutEvents([event]) { _, _ in }
        }
    }

    func discardWorkout() async {
        stopTimersAndSensors()
        workoutSession?.end()
        workoutBuilder?.discardWorkout()
        workoutSession = nil
        workoutBuilder = nil
        routeBuilder = nil
        resetRunState()
        phase = .idle
    }

    func finishAndSaveWorkout() async {
        guard phase == .running || phase == .paused else { return }
        phase = .saving
        stopTimersAndSensors()

        let endDate = Date()
        let startDate = workoutStartDate ?? endDate.addingTimeInterval(-metrics.elapsedSeconds)
        let completionBPM = metrics.heartRateBPM

        // Finalize trailing split if meaningful.
        _ = splitTracker.finalizeTrailingSplit(
            totalDistance: metrics.distanceMeters,
            totalElapsed: metrics.elapsedSeconds,
            timestamp: endDate
        )
        completedSplits = splitTracker.completedSplits

        // Finalize authoritative distribution from timestamped HR samples.
        let finalDistribution = zoneCalculator.distribution(from: hrSeries)
        zoneDistribution = finalDistribution

        var savedHKUUID: UUID?
        var savedSuccessfully = false

        workoutSession?.end()

        if let builder = workoutBuilder {
            do {
                try await builder.endCollection(at: endDate)
                if let hkWorkout = try await builder.finishWorkout() {
                    savedHKUUID = hkWorkout.uuid
                    savedSuccessfully = true
                    await location.finishRoute(for: hkWorkout)
                }
            } catch {
                errorMessage = "HealthKit save error: \(error.localizedDescription)"
            }
        }

        let avgPace: Double? = metrics.distanceMeters >= 50
            ? metrics.elapsedSeconds / (metrics.distanceMeters / 1000.0)
            : nil

        let record = CompletedWorkoutRecord(
            healthKitWorkoutUUID: savedHKUUID,
            startDate: startDate,
            endDate: endDate,
            durationSeconds: metrics.elapsedSeconds,
            distanceMeters: metrics.distanceMeters,
            averagePaceSecPerKm: avgPace,
            bestPaceSecPerKm: bestPaceSecPerKm,
            averageHeartRateBPM: metrics.averageHeartRateBPM,
            maxHeartRateBPM: metrics.maxHeartRateBPM,
            activeCalories: metrics.activeCalories,
            totalCalories: metrics.totalCalories,
            elevationGainMeters: metrics.elevationGainMeters,
            profileName: selectedProfile.name,
            profileTargetZone: selectedProfile.primaryTargetZone,
            plannedAllocations: selectedProfile.zoneAllocations,
            zoneDistribution: finalDistribution,
            splits: completedSplits,
            route: location.recordedCoordinates,
            heartRateSeries: hrSeries,
            cadenceSeries: cadenceSeries,
            powerSeries: powerSeries,
            strideLengthSeries: strideSeries,
            verticalOscillationSeries: verticalOscSeries,
            groundContactTimeSeries: gctSeries,
            recovery: nil,
            coachingAlertCount: coachingAlertCount,
            savedToHealthKit: savedSuccessfully
        )

        lastCompletedWorkout = record
        WorkoutPersistence.shared.appendWorkout(record)
        connectivity.sendCompletedWorkout(record)

        workoutSession = nil
        workoutBuilder = nil

        haptics.playComplete()
        if settings.coachingConfig.alertMode == .combined || settings.coachingConfig.alertMode == .voiceOnly {
            audioCoach.speak("Workout completed.", force: true)
        }

        // Start 3-minute post-workout HR recovery monitoring WITHOUT altering workout duration.
        startRecoveryMonitoring(completionDate: endDate, initialBPM: completionBPM)
    }

    func dismissSummary() {
        stopRecoveryMonitoring()
        audioCoach.deactivate()
        phase = .idle
    }

    // MARK: - Recovery Monitoring

    private func startRecoveryMonitoring(completionDate: Date, initialBPM: Double?) {
        recoveryTracker.start(at: completionDate, initialBPM: initialBPM)
        recoveryData = recoveryTracker.data
        phase = .recovery

        guard let hrType = HKQuantityType.quantityType(forIdentifier: .heartRate) else {
            phase = .summary
            return
        }

        let predicate = HKQuery.predicateForSamples(withStart: completionDate, end: nil, options: .strictStartDate)
        let query = HKAnchoredObjectQuery(
            type: hrType,
            predicate: predicate,
            anchor: nil,
            limit: HKObjectQueryNoLimit
        ) { [weak self] _, samples, _, _, _ in
            Task { @MainActor in
                self?.processRecoverySamples(samples)
            }
        }
        query.updateHandler = { [weak self] _, samples, _, _, _ in
            Task { @MainActor in
                self?.processRecoverySamples(samples)
            }
        }
        recoveryQuery = query
        healthKit.healthStore.execute(query)

        recoveryEndTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(185))
            guard let self else { return }
            self.finalizeRecovery()
        }
    }

    private func processRecoverySamples(_ samples: [HKSample]?) {
        guard let qSamples = samples as? [HKQuantitySample] else { return }
        let unit = HKUnit.count().unitDivided(by: .minute())
        for sample in qSamples {
            let bpm = sample.quantity.doubleValue(for: unit)
            recoveryTracker.ingest(bpm: bpm, at: sample.endDate)
        }
        recoveryData = recoveryTracker.data
        if var workout = lastCompletedWorkout {
            workout.recovery = recoveryTracker.data
            lastCompletedWorkout = workout
            WorkoutPersistence.shared.updateWorkout(workout)
        }
    }

    func finalizeRecovery() {
        stopRecoveryMonitoring()
        if var workout = lastCompletedWorkout {
            workout.recovery = recoveryTracker.data
            lastCompletedWorkout = workout
            WorkoutPersistence.shared.updateWorkout(workout)
            connectivity.sendCompletedWorkout(workout)
        }
        phase = .summary
    }

    private func stopRecoveryMonitoring() {
        recoveryEndTask?.cancel()
        recoveryEndTask = nil
        if let q = recoveryQuery {
            healthKit.healthStore.stop(q)
            recoveryQuery = nil
        }
    }

    // MARK: - Helpers

    private func resetRunState() {
        metrics = LiveMetricsSnapshot()
        zoneStatus = nil
        zoneDistribution = ZoneDistribution()
        activeAlert = nil
        coachingStage = .inZone
        completedSplits.removeAll()
        hrSeries.removeAll()
        cadenceSeries.removeAll()
        powerSeries.removeAll()
        strideSeries.removeAll()
        verticalOscSeries.removeAll()
        gctSeries.removeAll()
        coachingAlertCount = 0
        bestPaceSecPerKm = nil
        halfWayAnnounced = false
        splitTracker.reset()
        coachingEngine.reset()
        coachingEngine.targetProfile = selectedProfile
    }

    private func stopTimersAndSensors() {
        timerTask?.cancel()
        timerTask = nil
        location.stopTracking()
        pedometer.stopUpdates()
    }

    private func startElapsedTimer() {
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard let self, let builder = self.workoutBuilder else { continue }
                if self.phase == .running || self.phase == .paused {
                    let elapsed = builder.elapsedTime
                    self.metrics.elapsedSeconds = elapsed
                    if self.metrics.distanceMeters >= 50 && elapsed > 0 {
                        self.metrics.averagePaceSecPerKm = elapsed / (self.metrics.distanceMeters / 1000.0)
                    }
                    self.metrics.currentSplitNumber = self.splitTracker.currentSplitNumber
                    self.metrics.currentSplitDistanceMeters = self.splitTracker.currentSplitDistance(totalDistance: self.metrics.distanceMeters)
                    self.metrics.currentSplitPaceSecPerKm = self.splitTracker.currentSplitPace(
                        totalDistance: self.metrics.distanceMeters,
                        totalElapsed: elapsed
                    )
                }
            }
        }
    }

    private func startPedometerCadence() {
        guard CMPedometer.isCadenceAvailable() else { return }
        pedometer.startUpdates(from: Date()) { [weak self] data, _ in
            guard let cadence = data?.currentCadence?.doubleValue else { return }
            let spm = cadence * 60.0
            guard spm > 60 && spm < 260 else { return }
            Task { @MainActor in
                guard let self, self.phase == .running else { return }
                self.metrics.cadenceSPM = spm
                self.metrics.cadenceAvailability = .calculatedFromMotion
                self.cadenceSeries.append(DynamicsSamplePoint(elapsedSeconds: self.metrics.elapsedSeconds, value: spm))
            }
        }
    }

    private func checkSplitsAndMilestones() {
        let newSplits = splitTracker.updateDistance(
            totalDistance: metrics.distanceMeters,
            totalElapsed: metrics.elapsedSeconds,
            timestamp: Date()
        )
        if !newSplits.isEmpty {
            completedSplits = splitTracker.completedSplits
            haptics.playSplitMilestone()
            if settings.coachingConfig.announceKilometreSplits,
               settings.coachingConfig.alertMode == .combined || settings.coachingConfig.alertMode == .voiceOnly,
               let latest = newSplits.last {
                let pace = UnitsAndFormatting.paceString(secondsPerKm: latest.averagePaceSecPerKm, unit: settings.unitSystem)
                audioCoach.speak("Kilometre \(latest.index) completed. Pace \(pace).")
            }
        }

        if !halfWayAnnounced, selectedProfile.targetType == .distance,
           selectedProfile.targetDistanceMeters >= 2000,
           metrics.distanceMeters >= selectedProfile.targetDistanceMeters / 2.0 {
            halfWayAnnounced = true
            if settings.coachingConfig.alertMode == .combined || settings.coachingConfig.alertMode == .voiceOnly {
                audioCoach.speak("Halfway through your run.")
            }
        }
    }

    private func handleHeartRate(bpm: Double, timestamp: Date) {
        guard DataValidation.isValidHeartRate(bpm) else { return }
        metrics.heartRateBPM = bpm
        metrics.maxHeartRateBPM = max(metrics.maxHeartRateBPM ?? bpm, bpm)

        let point = HeartRateSamplePoint(timestamp: timestamp, elapsedSeconds: metrics.elapsedSeconds, bpm: bpm)
        hrSeries.append(point)
        zoneStatus = zoneCalculator.status(for: bpm)
        zoneDistribution = zoneCalculator.distribution(from: hrSeries)
        splitTracker.recordSample(heartRate: bpm, cadenceSPM: metrics.cadenceSPM, elevationMeters: location.currentAltitudeMeters)

        if let alert = coachingEngine.ingest(bpm: bpm, at: timestamp, distribution: zoneDistribution) {
            activeAlert = alert
            coachingStage = alert.stage
            coachingAlertCount += 1
            deliverAlert(alert)
        } else {
            coachingStage = coachingEngine.currentStage
        }
    }

    private func deliverAlert(_ alert: CoachingAlert) {
        let mode = settings.coachingConfig.alertMode
        if mode == .combined || mode == .hapticOnly {
            haptics.play(for: alert.stage)
        }
        if mode == .combined || mode == .voiceOnly {
            audioCoach.speak(alert.spokenPrompt)
        }
    }

    private func updateStatistics(from builder: HKLiveWorkoutBuilder, for types: Set<HKSampleType>) {
        let now = Date()
        for type in types {
            guard let quantityType = type as? HKQuantityType,
                  let statistics = builder.statistics(for: quantityType) else { continue }

            switch quantityType.identifier {
            case HKQuantityTypeIdentifier.heartRate.rawValue:
                let unit = HKUnit.count().unitDivided(by: .minute())
                if let recent = statistics.mostRecentQuantity()?.doubleValue(for: unit) {
                    handleHeartRate(bpm: recent, timestamp: now)
                }
                if let avg = statistics.averageQuantity()?.doubleValue(for: unit) {
                    metrics.averageHeartRateBPM = avg
                }
                if let maxVal = statistics.maximumQuantity()?.doubleValue(for: unit) {
                    metrics.maxHeartRateBPM = maxVal
                }

            case HKQuantityTypeIdentifier.activeEnergyBurned.rawValue:
                if let sum = statistics.sumQuantity()?.doubleValue(for: .kilocalorie()) {
                    metrics.activeCalories = sum
                }

            case HKQuantityTypeIdentifier.basalEnergyBurned.rawValue:
                if let basal = statistics.sumQuantity()?.doubleValue(for: .kilocalorie()) {
                    metrics.totalCalories = metrics.activeCalories + basal
                }

            case HKQuantityTypeIdentifier.distanceWalkingRunning.rawValue:
                if let dist = statistics.sumQuantity()?.doubleValue(for: .meter()) {
                    metrics.distanceMeters = max(metrics.distanceMeters, dist)
                    checkSplitsAndMilestones()
                }

            case HKQuantityTypeIdentifier.runningSpeed.rawValue:
                let unit = HKUnit.meter().unitDivided(by: .second())
                if let speed = statistics.mostRecentQuantity()?.doubleValue(for: unit), speed > 0.5 {
                    let paceSecPerKm = 1000.0 / speed
                    metrics.currentPaceSecPerKm = paceSecPerKm
                    if paceSecPerKm > 150 && paceSecPerKm < 1200 {
                        bestPaceSecPerKm = min(bestPaceSecPerKm ?? paceSecPerKm, paceSecPerKm)
                    }
                }

            case HKQuantityTypeIdentifier.runningPower.rawValue:
                if let watts = statistics.mostRecentQuantity()?.doubleValue(for: .watt()) {
                    metrics.runningPowerWatts = watts
                    metrics.powerAvailability = .liveHealthKit
                    powerSeries.append(DynamicsSamplePoint(elapsedSeconds: metrics.elapsedSeconds, value: watts))
                }

            case HKQuantityTypeIdentifier.runningStrideLength.rawValue:
                if let stride = statistics.mostRecentQuantity()?.doubleValue(for: .meter()) {
                    metrics.strideLengthMeters = stride
                    metrics.strideAvailability = .liveHealthKit
                    strideSeries.append(DynamicsSamplePoint(elapsedSeconds: metrics.elapsedSeconds, value: stride))
                }

            case HKQuantityTypeIdentifier.runningVerticalOscillation.rawValue:
                let cmUnit = HKUnit.meterUnit(with: .centi)
                if let vo = statistics.mostRecentQuantity()?.doubleValue(for: cmUnit) {
                    metrics.verticalOscillationCM = vo
                    metrics.verticalOscillationAvailability = .liveHealthKit
                    verticalOscSeries.append(DynamicsSamplePoint(elapsedSeconds: metrics.elapsedSeconds, value: vo))
                }

            case HKQuantityTypeIdentifier.runningGroundContactTime.rawValue:
                let msUnit = HKUnit.secondUnit(with: .milli)
                if let gct = statistics.mostRecentQuantity()?.doubleValue(for: msUnit) {
                    metrics.groundContactTimeMS = gct
                    metrics.groundContactTimeAvailability = .liveHealthKit
                    gctSeries.append(DynamicsSamplePoint(elapsedSeconds: metrics.elapsedSeconds, value: gct))
                }

            default:
                break
            }
        }
    }
}

// MARK: - HKWorkoutSessionDelegate & HKLiveWorkoutBuilderDelegate

extension WorkoutManager: HKWorkoutSessionDelegate, HKLiveWorkoutBuilderDelegate {
    nonisolated func workoutSession(
        _ workoutSession: HKWorkoutSession,
        didChangeTo toState: HKWorkoutSessionState,
        from fromState: HKWorkoutSessionState,
        date: Date
    ) {
        Task { @MainActor in
            switch toState {
            case .running:
                if self.phase == .paused { self.phase = .running }
            case .paused:
                if self.phase == .running { self.phase = .paused }
            default:
                break
            }
        }
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        Task { @MainActor in
            self.errorMessage = error.localizedDescription
        }
    }

    nonisolated func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        Task { @MainActor in
            self.updateStatistics(from: workoutBuilder, for: collectedTypes)
        }
    }

    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}
}

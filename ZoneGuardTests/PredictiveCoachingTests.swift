import Testing
import Foundation
@testable import ZoneGuardShared

@Suite("PredictiveCoachingEngine Tests")
struct PredictiveCoachingTests {
    @Test("Emits approaching, entering, overshoot, and recovered stages")
    func fullStageProgression() {
        let config = HeartRateZoneConfiguration(method: .percentageOfMaxHR, maxHeartRate: 200) // Z2 cap = 140
        let coachingConfig = CoachingConfiguration(
            alertMode: .combined,
            approachingBufferBPM: 5,
            hysteresisBPM: 3,
            sustainedOvershootSeconds: 20,
            alertCooldownSeconds: 25
        )
        let engine = PredictiveCoachingEngine(
            zoneCalculator: ZoneCalculator(configuration: config),
            coachingConfig: coachingConfig,
            targetProfile: WorkoutProfile.presets[0] // Easy Aerobic Z2
        )

        let t0 = Date(timeIntervalSince1970: 0)
        let dist = ZoneDistribution()

        // Seed steady Z2
        #expect(engine.ingest(bpm: 130, at: t0, distribution: dist) == nil)
        #expect(engine.ingest(bpm: 132, at: t0.addingTimeInterval(5), distribution: dist) == nil)

        // Approach Z3 (136..139 with 5 BPM buffer)
        let approach1 = engine.ingest(bpm: 138, at: t0.addingTimeInterval(10), distribution: dist)
        let approach2 = engine.ingest(bpm: 139, at: t0.addingTimeInterval(15), distribution: dist)
        #expect(approach1?.stage == .approaching || approach2?.stage == .approaching)

        // Cross into Z3 (>=140 after EMA smoothing)
        _ = engine.ingest(bpm: 145, at: t0.addingTimeInterval(20), distribution: dist)
        let enter = engine.ingest(bpm: 148, at: t0.addingTimeInterval(25), distribution: dist)
        #expect(enter?.stage == .entering || engine.currentStage == .entering)

        // Sustained overshoot after >20s above boundary
        _ = engine.ingest(bpm: 150, at: t0.addingTimeInterval(40), distribution: dist)
        let over = engine.ingest(bpm: 152, at: t0.addingTimeInterval(52), distribution: dist)
        #expect(over?.stage == .sustainedOvershoot || engine.currentStage == .sustainedOvershoot)

        // Recover well below boundary (<= 137)
        _ = engine.ingest(bpm: 132, at: t0.addingTimeInterval(60), distribution: dist)
        _ = engine.ingest(bpm: 129, at: t0.addingTimeInterval(65), distribution: dist)
        let rec = engine.ingest(bpm: 126, at: t0.addingTimeInterval(70), distribution: dist)
        #expect(rec?.stage == .recovered || engine.currentStage == .recovered)
    }

    @Test("Suppresses false errors for zones allowed by workout budget")
    func respectsZoneBudget() {
        let config = HeartRateZoneConfiguration(method: .percentageOfMaxHR, maxHeartRate: 200)
        let tempo = WorkoutProfile.presets.first { $0.name == "Tempo Run" }! // Allows 20% Z4
        let engine = PredictiveCoachingEngine(
            zoneCalculator: ZoneCalculator(configuration: config),
            coachingConfig: CoachingConfiguration(),
            targetProfile: tempo
        )
        let t0 = Date(timeIntervalSince1970: 0)
        let dist = ZoneDistribution()

        #expect(engine.ingest(bpm: 155, at: t0, distribution: dist) == nil)
        #expect(engine.ingest(bpm: 162, at: t0.addingTimeInterval(5), distribution: dist) == nil)
        // Entering Z4 is allowed initially because Tempo Run allocates 20% to Z4
        let alert = engine.ingest(bpm: 168, at: t0.addingTimeInterval(10), distribution: dist)
        #expect(alert?.stage != .entering)
    }
}

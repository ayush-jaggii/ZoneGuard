import Testing
import Foundation
@testable import ZoneGuardShared

@Suite("Recovery & Validation Tests")
struct RecoveryAndValidationTests {
    @Test("Calculates 1-minute and 2-minute heart-rate recovery drops")
    func recoveryCurveDrops() {
        let tracker = RecoveryTracker()
        let end = Date(timeIntervalSince1970: 5_000)
        tracker.start(at: end, initialBPM: 162)

        tracker.ingest(bpm: 148, at: end.addingTimeInterval(30))
        tracker.ingest(bpm: 132, at: end.addingTimeInterval(60))
        tracker.ingest(bpm: 118, at: end.addingTimeInterval(120))
        tracker.ingest(bpm: 110, at: end.addingTimeInterval(180))

        #expect(tracker.data.oneMinuteRecoveryBPM == 30)
        #expect(tracker.data.twoMinuteRecoveryBPM == 44)
    }

    @Test("Validates preset profile allocations sum to 100%")
    func presetProfilesSumToHundred() {
        for profile in WorkoutProfile.presets {
            #expect(profile.isAllocationValid)
            #expect(DataValidation.isValidAllocationSum(profile.zoneAllocations))
        }
    }

    @Test("Formats pace, duration, and distance consistently")
    func formattingUtilities() {
        #expect(UnitsAndFormatting.distanceString(meters: 5250, unit: .metric) == "5.25 km")
        #expect(UnitsAndFormatting.paceString(secondsPerKm: 330, unit: .metric) == "5:30")
        #expect(UnitsAndFormatting.durationString(seconds: 3725) == "1:02:05")
    }
}

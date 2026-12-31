import Testing
import Foundation
@testable import ZoneGuardShared

@Suite("SplitTracker Tests")
struct SplitTrackerTests {
    @Test("Automatically emits 1 km splits and tracks manual laps")
    func automaticAndManualSplits() {
        let tracker = SplitTracker(splitDistanceMeters: 1000)
        tracker.recordSample(heartRate: 140, cadenceSPM: 170, elevationMeters: 10)
        tracker.recordSample(heartRate: 146, cadenceSPM: 174, elevationMeters: 18)

        let splits1 = tracker.updateDistance(totalDistance: 1050, totalElapsed: 300)
        #expect(splits1.count == 1)
        #expect(splits1[0].index == 1)
        #expect(splits1[0].averageHeartRateBPM == 143)
        #expect(splits1[0].elevationChangeMeters == 8)
        #expect(!splits1[0].isManualLap)

        tracker.recordSample(heartRate: 152, cadenceSPM: 178, elevationMeters: 22)
        let lap = tracker.recordManualLap(totalDistance: 1500, totalElapsed: 440)
        #expect(lap.index == 2)
        #expect(lap.isManualLap)
        #expect(lap.distanceMeters == 500)
    }
}

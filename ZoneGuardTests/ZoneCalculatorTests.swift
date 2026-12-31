import Testing
import Foundation
@testable import ZoneGuardShared

@Suite("ZoneCalculator Tests")
struct ZoneCalculatorTests {
    @Test("Maps BPM accurately using % of Max HR")
    func mapsBPMByMaxHR() {
        let config = HeartRateZoneConfiguration(method: .percentageOfMaxHR, maxHeartRate: 200)
        let calc = ZoneCalculator(configuration: config)

        #expect(calc.zone(for: 105) == .zone1) // < 120
        #expect(calc.zone(for: 120) == .zone2) // 120-139
        #expect(calc.zone(for: 145) == .zone3) // 140-159
        #expect(calc.zone(for: 170) == .zone4) // 160-179
        #expect(calc.zone(for: 185) == .zone5) // >= 180
    }

    @Test("Computes Heart-Rate Reserve (Karvonen) boundaries")
    func karvonenBoundaries() {
        let config = HeartRateZoneConfiguration(method: .heartRateReserve, maxHeartRate: 190, restingHeartRate: 50)
        let z2 = config.range(for: .zone2)
        // Reserve = 140; 60% = 50 + 84 = 134, 70% = 50 + 98 = 148
        #expect(z2.lowerBPM == 134)
        #expect(z2.upperBPM == 148)
    }

    @Test("Integrates time in zone and accounts for missing data gaps")
    func distributionHandlesGaps() {
        let config = HeartRateZoneConfiguration(method: .percentageOfMaxHR, maxHeartRate: 200)
        let calc = ZoneCalculator(configuration: config, maxSampleGapSeconds: 20)
        let start = Date(timeIntervalSince1970: 1_000)

        let samples = [
            HeartRateSamplePoint(timestamp: start, elapsedSeconds: 0, bpm: 130),        // Z2
            HeartRateSamplePoint(timestamp: start.addingTimeInterval(10), elapsedSeconds: 10, bpm: 132), // +10s Z2
            HeartRateSamplePoint(timestamp: start.addingTimeInterval(60), elapsedSeconds: 60, bpm: 150), // +50s gap -> missing
            HeartRateSamplePoint(timestamp: start.addingTimeInterval(70), elapsedSeconds: 70, bpm: 152)  // +10s Z3
        ]

        let dist = calc.distribution(from: samples)
        #expect(dist.seconds(in: .zone2) == 10)
        #expect(dist.seconds(in: .zone3) == 10)
        #expect(dist.missingDataSeconds == 50)
    }
}

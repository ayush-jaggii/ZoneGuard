# ZoneGuard

**ZoneGuard** is an open-source, native **Apple Watch and iPhone** outdoor running app built with SwiftUI, HealthKit, CoreLocation, MapKit, and Liquid Glass. Its core differentiator is **deterministic, predictive heart-rate zone coaching** — alerting you *before* you drift out of your target zone using smoothed heart-rate trends, hysteresis, and workout zone-budget awareness.

---

## Features

- **Native Outdoor Run Tracking (Apple Watch):** Powered by `HKWorkoutSession`, `HKLiveWorkoutBuilder`, `HKLiveWorkoutDataSource`, and `HKWorkoutRouteBuilder` — saves real workouts and GPS routes directly to **Apple Health** and **Apple Fitness**.
- **Predictive Heart-Rate Coaching:**
  - Exponential moving average (EMA) smoothing to suppress isolated optical HR spikes.
  - Trend-based BPM/sec slope projection for early warnings.
  - Four coaching stages: **Approaching**, **Entering**, **Sustained Overshoot**, and **Recovered**.
  - Configurable hysteresis, cooldown timers, and **zone-budget awareness** (won't penalize allowed Tempo/Interval zones).
  - Distinct WatchKit haptic patterns + `AVSpeechSynthesizer` voice coaching (Combined, Haptic Only, Voice Only, or Visual Only).
- **Workout Profiles & Zone Allocation:** Presets for Easy Aerobic, Recovery, Tempo, Intervals, and Long Run with customizable 100% zone-allocation targets.
- **Automatic 1 km Splits & Manual Laps:** Tracks pace, HR, cadence, and elevation change per split.
- **Post-Workout Heart-Rate Recovery:** Monitors 30s, 1m, 2m, and 3m HR recovery *without* inflating recorded workout duration.
- **Running Dynamics:** Collects native HealthKit metrics where supported (running power, stride length, vertical oscillation, ground contact time) with `CMPedometer` cadence fallback clearly labeled.
- **iPhone Companion & Analytics:** Route maps with MapKit, Swift Charts trends, zone adherence breakdowns, split tables, and resilient WatchConnectivity sync.
- **Liquid Glass UI:** Built with native SwiftUI Liquid Glass APIs (`glassEffect`, `GlassEffectContainer`, `.buttonStyle(.glass)`, `.scrollEdgeEffectStyle(.soft)`), ambient depth backdrops, progressive blur scroll edges, custom app icon, and animated launch reveal.
- **Privacy First:** Zero external servers, zero third-party analytics, zero ads. All health and GPS data stay on-device and in Apple Health.

---

## Requirements

- **Xcode 27.3+** (or Xcode 26+ with iOS 26 / watchOS 26 SDKs for Liquid Glass APIs)
- **iOS 26.0+** / **watchOS 26.0+**
- Apple Watch & iPhone for live HealthKit, GPS, haptic, and workout testing

---

## Project Structure

```text
ZoneGuard/
├── ZoneGuardShared/        # Models, deterministic HR zone engine, predictive coaching,
│                           # split/recovery trackers, formatting, theme & Liquid Glass components
├── ZoneGuardWatch/         # Native watchOS app (primary workout recorder)
├── ZoneGuardiOS/           # Native iOS app (planner, history, MapKit routes, Swift Charts)
├── ZoneGuardTests/         # Swift Testing unit tests for the deterministic core engine
├── scripts/
│   └── generate_xcodeproj.py  # Reproducible Xcode project generator
├── Package.swift           # SwiftPM package for running core unit tests on macOS
└── ZoneGuard.xcodeproj/    # Generated Xcode project (iOS + embedded watchOS targets)
```

---

## Setup (Before Running on Your Devices)

No personal signing identifiers or team IDs are checked into this repository. To build and run on your own iPhone and Apple Watch:

1. Clone the repository:
   ```bash
   git clone https://github.com/YOUR_USERNAME/ZoneGuard.git
   cd ZoneGuard
   ```
2. Open `ZoneGuard.xcodeproj` in Xcode.
3. For **both** targets (`ZoneGuardiOS` and `ZoneGuardWatch`) under **Signing & Capabilities**:
   - Select your own **Apple Developer Team**.
   - Update the Bundle Identifiers (for example: `com.yourname.zoneguard` and `com.yourname.zoneguard.watchkitapp`).
4. Update `WKCompanionAppBundleIdentifier` in `ZoneGuardWatch/App/Info.plist` to match your iOS Bundle Identifier.
5. Run `ZoneGuardiOS` on your iPhone, then run `ZoneGuardWatch` directly on your Apple Watch to register your Watch UDID and enable Developer Mode if needed.

### Regenerating the Xcode Project

```bash
python3 scripts/generate_xcodeproj.py
```

---

## Running Unit Tests

The core zone calculator, predictive coaching engine, split tracker, and recovery tracker are tested independently via Swift Testing:

```bash
swift test
```

---

## License

Released under the [MIT License](LICENSE).

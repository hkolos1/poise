# Poise

Stay naturally aligned. A macOS menu bar utility that estimates head posture from AirPods motion and sends a gentle notification when your head stays away from your calibrated neutral position.

Poise estimates **head position only**. It does not measure spinal or back posture and is not a medical device.

## Requirements and compatibility (verified 2026-11-29)

| Item | Value |
|---|---|
| macOS | 14 or later (`CMHeadphoneMotionManager` is `API_AVAILABLE(macos(14.0))`). Developed on macOS 27.0.1, Xcode 27.2, Swift 6.4.2 |
| AirPods | Models with head tracking: AirPods Pro (all), AirPods Max, AirPods 3rd gen and later, Beats Fit Pro. Verified with AirPods Pro on this Mac |
| Data used | `attitude.pitch` and `attitude.roll` only. Yaw drifts and has no fixed reference, so it is ignored |
| Update rate | ~45 Hz measured |
| Permission | Motion & Fitness, prompted on first launch (`NSMotionUsageDescription`). No entitlements, no sandbox, no paid developer account |
| Notifications | Standard UserNotifications permission, prompted on first launch |

### Measured behaviour (Phase 1 proof of concept)
- Removing **one** AirPod causes a disconnect/connect blip and a ~1.5 s gap, then data continues from the other bud. Poise only reports "Waiting for AirPods" after 3 s without samples.
- Sitting still: a 5 s window varied by 0.14° combined, so calibration (3 s average) is stable.

## Development

Open `Poise.xcodeproj` in Xcode and press Run. The app appears in the menu bar (no Dock icon).

- **Project file:** generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen). Both are committed, so Xcode works without XcodeGen. After adding, removing or moving files, run `xcodegen generate` (`brew install xcodegen`) rather than editing the project in Xcode, or the next generate overwrites those changes.
- **Tests:** ⌘U in Xcode, or `xcodebuild -project Poise.xcodeproj -scheme Poise test`. They cover the posture logic (`PostureEvaluator`).
- **Signing:** "Sign to Run Locally" (ad-hoc). No Apple Developer account is needed.

## Build and install

```sh
./scripts/install.sh                               # ad-hoc signed
SIGN_ID="Apple Development" ./scripts/install.sh   # keeps Motion permission across reinstalls
```

The script builds Release with `xcodebuild`, verifies the signature, replaces `/Applications/Poise.app` and launches it. Xcode does not need to be open, and the installed app runs on its own.

**Signing.** An ad-hoc signature works, but macOS ties the Motion permission to the exact binary, so it may ask again after each reinstall. Signing with your free "Apple Development" certificate avoids that; the first time, macOS asks for your login keychain password; choose *Always Allow*. The app is built locally and never quarantined, so Gatekeeper does not block it.

**Icons.** `scripts/make-icons.sh` regenerates `AppIcon.icns` from `Poise/Resources/Brand/poise-icon.svg` (needs ImageMagick). Only needed when the artwork changes.

## Project layout
```
Poise/App            PoiseApp (menu bar scene)
Poise/Features       MenuBar, Posture (monitor, evaluator, status view), Settings
Poise/Services       HeadphoneMotionService, NotificationService
Poise/Models         PostureState, CalibrationData
Poise/Utilities      Theme (brand colour tokens)
Poise/Resources      Brand assets, AppIcon.icns
Tests/PoiseTests     Posture logic tests
poc/                 Phase 1 proof of concept (raw sensor logger)
```

## How detection works
1. **Calibrate** averages 3 s of pitch/roll as the neutral baseline (stored in UserDefaults).
2. Samples are smoothed with an exponential moving average (0.8 s time constant).
3. Deviation = √(Δpitch² + Δroll²). Sensitivity sets the limit: Low 18°, Medium 12°, High 7°.
4. Over the limit for 2 s → state **Poor** (menu bar figure turns pink). Back below 80% of the limit → **Good**.
5. Over the limit for the *Alert after* delay → one notification per episode, at most one every 5 minutes.

Tests for this logic: ⌘U in Xcode.

## Privacy
Everything runs locally. Stored: calibration baseline and preferences. Not stored: motion history. No network access.

## Brand
See `Poise/Resources/Brand/BRAND.md`.

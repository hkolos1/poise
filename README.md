<div align="center">

<img src="docs/images/icon.png" width="128" alt="Poise app icon">

# Poise

**Stay naturally aligned.**

A quiet macOS menu bar app that uses your AirPods' motion sensors to notice when your head drifts out of a comfortable position, and nudges you when it stays there.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://skillicons.dev/icons?i=swift%2Capple%2Cgithub%2Cbash&theme=light">
  <img src="https://skillicons.dev/icons?i=swift%2Capple%2Cgithub%2Cbash&theme=dark" alt="Swift, Apple, GitHub, Bash">
</picture>

</div>

<br>

<p align="center">
  <img src="docs/images/hero.png" alt="Poise open from the macOS menu bar, showing a Good posture state" width="100%">
</p>

## Features

- **Lives in the menu bar.** No Dock icon and no main window. The seated figure turns pink when your posture slips.
- **Uses your AirPods.** Reads head pitch and roll from compatible AirPods through `CMHeadphoneMotionManager`. No camera.
- **One-tap calibration.** Sit comfortably, press *Calibrate*, and Poise averages 3 seconds of your neutral position.
- **Sustained deviation only.** Smoothing, a short grace period and hysteresis mean a quick glance down or a nod never counts.
- **Gentle notifications.** One native notification per slouch, with a configurable delay and repeat interval.
- **Liquid Glass UI.** A live deviation gauge, glass cards and the Poise colour palette in light and dark mode.
- **Launch at login**, plus a System / Light / Dark appearance switch.
- **Private by design.** Everything runs on your Mac: no network, no accounts, no analytics, no stored motion history.

<p align="center">
  <img src="docs/images/states.png" alt="Poise popover in the Good state and in the Poor state" width="640">
</p>

<p align="center"><sub>Good: close to your neutral position. Poor: held past the limit, so the card and the menu bar icon turn pink.</sub></p>

## How it works

```
AirPods IMU ──► CMHeadphoneMotionManager ──► pitch, roll (~45 Hz)
                                                   │
                                      EMA smoothing (τ = 0.8 s)
                                                   │
                    deviation = √(Δpitch² + Δroll²) vs. calibrated neutral
                                                   │
               over limit ≥ 2 s ─► Poor   ·   over limit ≥ Alert after ─► notification
                                                   │
                         back below 80 % of limit ─► Good (new episode)
```

| Setting | Options | What it does |
|---|---|---|
| Sensitivity | Low · Medium · High | Allowed deviation: 18° · 12° · 7° |
| Alert after | 15 s · 30 s · 1 min · 2 min | How long you must stay over the limit before a notification |
| Remind again | 1 · 5 · 15 · 30 min | Minimum time between two notifications |

Yaw (turning left and right) is ignored on purpose. It drifts, has no fixed reference, and looking at a second screen isn't bad posture.

> [!NOTE]
> Poise estimates **head position only**. It does not measure your spine or back and is not a medical device.

## Tech stack

| | |
|---|---|
| **Language** | Swift 6 with strict concurrency (`@MainActor`, `@Observable`) |
| **UI** | SwiftUI `MenuBarExtra` and Liquid Glass (`glassEffect`, `GlassEffectContainer`, glass button styles) |
| **Sensors** | CoreMotion: `CMHeadphoneMotionManager` |
| **Notifications** | UserNotifications |
| **Login item** | ServiceManagement: `SMAppService.mainApp` |
| **Persistence** | `UserDefaults` (settings and calibration baseline only) |
| **Logging** | `os.Logger` |
| **Tests** | Swift Testing |
| **Project** | Xcode, generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen) |
| **Dependencies** | None |

## Requirements

| | |
|---|---|
| macOS | 26 or later (Liquid Glass). `CMHeadphoneMotionManager` itself is available from macOS 14 |
| Mac | Apple silicon (tested on arm64) |
| AirPods | Models with head tracking: AirPods Pro (all generations), AirPods Max, AirPods (3rd generation and later), Beats Fit Pro |
| Permissions | Motion & Fitness, and Notifications, both prompted on first launch |
| To build | Xcode 26 or later, and a free Apple ID for the "Apple Development" signing certificate |

## Install from source

```sh
git clone https://github.com/hkolos1/poise.git
cd poise
echo "DEVELOPMENT_TEAM = YOUR_TEAM_ID" > Config/Local.xcconfig
./scripts/install.sh
```

`install.sh` builds a Release build with `xcodebuild`, verifies the signature, replaces `/Applications/Poise.app` and launches it. Xcode doesn't need to stay open, and the installed app runs on its own.

### Signing

macOS ties the notification and Motion permissions to the app's code signature, so Poise needs a **stable** one:

- Put your team ID in `Config/Local.xcconfig`, which git ignores. It's the `OU` in your certificate. Find it with `security find-certificate -c "Apple Development" -p | openssl x509 -noout -subject`.
- A free Apple ID is enough. No paid developer account and no special entitlements are needed.
- The first signed build asks for your login keychain password. Choose **Always Allow**.
- An ad-hoc build (`SIGN_ID=- ./scripts/install.sh`) runs, but every build looks like a different app to macOS, and notifications fail with *"Notifications are not allowed for this application"*.

The app is built locally and never quarantined, so Gatekeeper doesn't block it.

## Development

Open **`Poise.xcodeproj`** and press **⌘R**. Poise appears in the menu bar. Press **⌘U** to run the tests.

- The project file is generated from `project.yml`. After adding, moving or deleting files, run `xcodegen generate` (`brew install xcodegen`) rather than editing the project in Xcode.
- The posture logic (`PostureEvaluator`) is a pure struct with tests: smoothing, grace period, hysteresis and cooldown.
- `scripts/make-icons.sh` regenerates `AppIcon.icns` from the SVG source (needs ImageMagick).

```
Poise/
├── App/             PoiseApp: menu bar scene and wiring
├── Features/
│   ├── MenuBar/     MenuBarView: the popover
│   ├── Posture/     PostureMonitor, PostureEvaluator (pure logic), PostureStatusView + gauge
│   └── Settings/    SettingsStore: UserDefaults, launch at login, appearance
├── Services/        HeadphoneMotionService, NotificationService
├── Models/          PostureState, CalibrationData
├── Utilities/       Theme: brand colour tokens
└── Resources/Brand/ Icon source (SVG), AppIcon.icns, mono mark, BRAND.md
Tests/PoiseTests/    Posture logic tests
Config/              Signing.xcconfig (+ your git-ignored Local.xcconfig)
poc/                 Phase 1 proof of concept: raw sensor logger
```

### Notes from hardware testing

- Updates arrive at about 45 Hz from AirPods Pro.
- Taking **one** AirPod out causes a brief disconnect/connect blip and a gap of about 1.5 s, then tracking continues from the other bud. Poise waits 3 s without samples before it reports the AirPods as gone.
- Sitting still, the readings vary by about 0.14° over 5 s, so a 3-second calibration is stable.

## Privacy

Poise has no network code, no accounts, no analytics and no telemetry. It stores only your settings and one calibration baseline (pitch, roll and a timestamp) in `UserDefaults`. Motion samples are used live and then discarded.

## Brand

Premium minimal: near-black surfaces with violet, lilac and pink accents, and the system font. Colour tokens and assets are documented in [`BRAND.md`](Poise/Resources/Brand/BRAND.md).

| Ink | Graphite | Smoke | Violet | Lilac | Pink |
|---|---|---|---|---|---|
| `#0C0B10` | `#18161E` | `#2A2733` | `#8B6BFF` | `#C4A8FF` | `#FF8AD0` |

## License

The source code is under the [MIT License](LICENSE). The Poise name, the app icon and the brand images are not part of that license. If you distribute a fork, please give it your own name and icon.

---

<sub>Poise is an independent personal project and is not affiliated with, endorsed by, or sponsored by Apple Inc. AirPods, MacBook, macOS and SF Symbols are trademarks of Apple Inc. The app icon is original artwork. The MacBook in the screenshots is an illustration, not an Apple product image.</sub>

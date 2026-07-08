# Roll For It — Session Handoff

Context doc so a fresh chat can pick up without re-deriving everything. Last updated 2026-07-07.

/ **Read [PLAN.md](PLAN.md) first** (the product spec) and [README.md](README.md) (status). This
file is the *working state + environment + gotchas* a new session needs.

---

## 1. What this is

**Roll For It** — a standalone **watchOS** D&D "decision roller." Face a real decision → roll a d20 on
your wrist → your character sheet adds a modifier → beat the DC → do the thing. Built in Swift/SwiftUI.
The user is **new to Swift**; keep code beginner-readable and explain non-obvious choices.

## 2. Current status — v1 + Cinematic die are DONE and RUN on the simulator

Implemented and building cleanly (Xcode `BUILD SUCCEEDED`, and a standalone `swiftc -typecheck` passes):

- Character sheet: name + 4 abilities (Stamina/Wisdom/Willpower/Charm), scores 1–20, 5e modifier
  `floor((score−10)/2)`, XP + leveling. JSON persistence in the app's Documents dir.
- Preset decisions with starter set + full add/edit/delete, each keyed to an ability + default DC.
- Roll screen: DC picker (Easy 10 / Med 15 / Hard 20), advantage/disadvantage, Digital Crown,
  tap-to-roll.
- **Quick vs Cinematic roll style** (the newest feature — see §6): Quick = number shuffle;
  Cinematic = 2D d20 tumbles/settles, nat 20 glows gold, nat 1 cracks. Setting in `@AppStorage`,
  long-press die to toggle, crown velocity drives tumble speed. The die face is the classic d20
  icon: front-face triangle inscribed at alternating hexagon vertices + facet lines to the edge
  midpoints, number sized to fit the face (fixed 2026-07-07 — it used to be a floating triangle).
- **Result reveal is delayed** (2026-07-07): during the tumble only random faces show; the true
  value is painted when the spring settle completes, then the die holds 0.9 s (cinematic) /
  0.3 s (quick — `DieRoller.cinematicHold`/`quickHold`) before `onSettled` presents the result
  sheet. `store.record(...)` now runs in that settled callback (RollView), so backing out
  mid-tumble logs nothing and grants no XP.
- Result screen: SUCCESS/FAILURE/NAT 20/NAT 1, math, flavor text, "Obeyed / Vetoed" follow-up
  (veto framed in-fiction).
- History journal + "fate compliance" %.
- Level-up overlay: obeyed rolls grant XP (+10, +25 for nat 20), level-up → +1 to a chosen stat.

**Verified live on the watch simulator** (home screen renders; the cinematic tumble + nat-20 glow
were recorded — see `docs/cinematic-die.gif`). What is NOT yet click-tested: see §7.

## 3. Environment (important — machine-specific quirks)

- **Xcode 26.3**, Swift 6.2, macOS (Darwin 24.6). Swift **language mode 5.0** in the project
  (`SWIFT_VERSION = 5.0`) to avoid Swift 6 strict-concurrency friction with the DispatchQueue
  scheduling in `DieRoller`.
- **watchOS 26.2 simulator runtime is installed** (was downloaded this session, ~3.9 GB). Devices
  available include **"Apple Watch Series 11 (46mm)"** — that's the one used below.
- The **watchOS SDK** is present even without the runtime, so you can type-check offline (see §5).
- **No GUI automation available**: `System Events` lacks accessibility permission and `cliclick`
  isn't installed, so you can't tap the sim from the CLI. `simctl` has no tap subcommand either.
  To exercise UI you either (a) drive it by hand in the open Simulator, or (b) add a temporary
  launch-arg harness like the one used this session (see §6, "how it was verified").

## 4. Project layout

```
dnd-decision-roller/
  PLAN.md, README.md, HANDOFF.md, .gitignore
  docs/cinematic-die.gif
  RollForIt/
    RollForIt.xcodeproj/project.pbxproj      # hand-written; objectVersion 77, file-system-synchronized group
    RollForIt Watch App/
      RollForItApp.swift                     # @main -> HomeView
      Models/  Ability, Character, Decision, Difficulty, RollResult, RollLogEntry, RollStyle
      Store/   AppStore.swift              # @Observable single source of truth + JSON persist
      Support/ Haptics, Flavor, DieRoller  # DieRoller = the tumble engine
      Views/   Home, Roll, Result, CharacterSheet, DecisionEdit, History, LevelUpOverlay,
               CinematicDieView, Settings
      Assets.xcassets                      # AppIcon (placeholder, no image), AccentColor (purple)
```

- Project uses a **PBXFileSystemSynchronizedRootGroup** — you do NOT list source files in the
  pbxproj; just drop `.swift` files under `RollForIt Watch App/` and they're picked up. Requires
  Xcode 16+.
- Bundle id: **`com.rollforit.RollForIt`**. Product name `RollForIt`, display name "Roll For It".
  Deployment target watchOS 10.0.

## 5. Build / run / test commands (copy-paste)

Type-check offline (no runtime needed, fast sanity check):
```sh
cd "RollForIt/RollForIt Watch App"
SDK=$(xcrun --sdk watchos26.2 --show-sdk-path)
find . -name '*.swift' -print0 | xargs -0 xcrun swiftc -sdk "$SDK" -target arm64-apple-watchos10.0 -typecheck
```

Build + install + launch on the sim:
```sh
cd RollForIt
DEVICE="Apple Watch Series 11 (46mm)"
xcodebuild -scheme "RollForIt Watch App" -destination "platform=watchOS Simulator,name=$DEVICE" -configuration Debug build
APP="$HOME/Library/Developer/Xcode/DerivedData/RollForIt-auehqtctgtaytagatlmbemcmaqqq/Build/Products/Debug-watchsimulator/RollForIt.app"
xcrun simctl install "$DEVICE" "$APP"
xcrun simctl launch "$DEVICE" com.rollforit.RollForIt
```
(DerivedData hash may differ on a clean checkout — resolve with
`xcodebuild -showBuildSettings ... | grep TARGET_BUILD_DIR`.)

Screenshot / record:
```sh
xcrun simctl io "$DEVICE" screenshot out.png
xcrun simctl io "$DEVICE" recordVideo --codec h264 out.mp4   # Ctrl-C to stop (exits non-zero, file is fine)
```

## 6. GOTCHAS already solved (don't rediscover these)

1. **Standalone watch app install fails** unless the generated Info.plist has BOTH
   `WKApplication = YES` **and `WKWatchOnly = YES`**. Without `WKWatchOnly`, `simctl install`
   errors "WatchKit 2.0 app ... Missing WKCompanionAppBundleIdentifier". Set via
   `INFOPLIST_KEY_WKApplication` + `INFOPLIST_KEY_WKWatchOnly` in the target build settings
   (already done in both Debug/Release).
2. **Bundle id must not end in `.watchkitapp`** — that suffix makes the installer treat it as a
   legacy companion app. Using plain `com.rollforit.RollForIt`.
3. `simctl recordVideo` is under **`simctl io <device> recordVideo`**, not a top-level subcommand.
4. **Dictionary with enum key** (`[Ability: Int]` in `Character`) encodes as a JSON array, which is
   fine and round-trips — don't "fix" it.
5. **5e modifier needs floor()**, not Swift integer division (`-3/2 == -1` truncates; we want −2).
   Handled in `Character.modifier`.

### How the cinematic die was verified (throwaway harness — already removed)
A temporary `__DebugDieDemo.swift` + a `-dieDemo` launch-arg branch in `RollForItApp` drove the real
`DieRoller`/`CinematicDieView` in an auto-roll loop so it could be recorded (no tap available). Both
were deleted afterward; the shipping app is clean (`grep -rn "dieDemo\|DebugDieDemo" RollForIt` → none).
Re-add the same pattern if you need to record UI again.

## 7. What is NOT yet tested (highest-value next work)

Integrated flows compile but were never click-tested (only the isolated die engine was):
- Full loop: Home → decision → DC → Roll → Result → Obeyed/Vetoed → back (die resets on dismiss).
- Quick mode in the real `RollView` (only Cinematic was recorded).
- Long-press die → style toggle + toast.
- Crown: preview spin, flick-to-roll (`crownVelocity > 22`), impulse→tumble scaling.
- Persistence across relaunch; XP crossing 100 → level-up overlay → +1 applied.
- Decision CRUD incl. swipe-to-delete; History + compliance %.
- **Two-dice cinematic is BUILT** (2026-07-08, PLAN §5.3): advantage/disadvantage shows a 76 pt
  pair; left = `dice[0]`, right = `dice[1]`; the unused die tumbles counter-clockwise at
  0.86× impulse, silently, and dims (0.35 opacity, 0.85 scale) once it lands. Verified via the
  §6 harness (`docs/advantage-dice.gif`) — but not yet click-tested inside the real `RollView`.
- Layout on 41 mm & 49 mm; haptic feel (device only).
- Boundary: `total == dc` is a success; negative modifiers.

**No unit-test target exists.** Recommended: add one for `RollResult` (adv/disadv = max/min, success
boundary), `Character.modifier` (negative floor), `AppStore` (XP thresholds, complianceRate),
`DieRoller.Plan` (swap times strictly increasing; the true value is painted only at settle, never
by a swap).

## 8. Die-roll core algorithm (design rationale, from physics-dice research)

Followed the teal / dice-box lineage but adapted to a lightweight **2D** watch animation
(PLAN explicitly forbids 3D/SceneKit on watch). Key principle: **decouple fairness from motion.**
- `RollResult.roll(...)` picks the outcome with a fair RNG (testable, independent of animation).
- `DieRoller` only *performs* it: initial angular velocity `ω₀` (tap impulse or crown spin) decaying
  under friction `ω(t) = ω₀·e^(−k·t)`; faces swap every `stepDegrees` of rotation so flip cadence +
  haptic ticks slow with the die; spring settle at the end; die lands upright (rotation snapped to a
  360° multiple).
- At rest we **"paint" the predetermined value** onto the settled face → no cocked/invalid rolls.
- Params (in `DieRoller`): `k=2.3`, `omegaMin=40`, `stepDegrees=50`, impulse 2000–4400 deg/s,
  default 2400. Tunable — the "feel" hasn't been dialed on-device.
Sources: github.com/byWulf/threejs-dice, github.com/3d-dice/dice-box-threejs,
timjklein36.github.io/posts/physics_dice_rolls.

## 9. Git

Repo lives at **https://github.com/advtparmar/RollForIt** (branch `main`, initialized 2026-07-08
with the user's blessing — git actions are otherwise his call). `.gitignore` covers DerivedData,
.DS_Store, and `.claude/settings.local.json`.

## 10. Suggested next steps (in the user's likely priority order)

1. Click-test the integrated flows in §7 and fix anything that surfaces.
2. Tune the cinematic feel (duration/spin count/glow) — needs judgement on the sim/device.
3. Add the unit-test target (§7).
4. First-launch onboarding + empty states (PLAN §5.5).
5. "Pseudo-3D" die polish (`rotation3DEffect` wobble) — user parked this 2026-07-08.
6. Then v2: HealthKit-driven stats, WidgetKit complication, streaks/decay, die skins.
   App Store release is deliberately deferred — functionality first.

## 11. User working style (from this session)

- Wants to run/commit things **himself** — provide copy-paste commands, don't auto-`git`.
- Values seeing it actually run, not just "it compiles."
- Withholding interactive machine access for now — prefer analysis/docs + explicit commands over
  driving his machine.

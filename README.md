# Roll For It — a D&D Decision Roller for Apple Watch

Standalone watchOS app. When you face a real decision ("Should I run another 10 minutes?"),
you roll a d20 on your wrist; your character sheet adds a modifier; beat the DC → do the thing.

See [PLAN.md](PLAN.md) for the full concept and roadmap.

## Status — v1 built

The v1 loop from the plan is implemented:

- **Character sheet** — name + 4 abilities (Stamina, Wisdom, Willpower, Charm), scores 1–20,
  5e modifiers `floor((score − 10) / 2)`, XP + leveling. Persists as JSON in the app's
  Documents directory.
- **Preset decisions** — starter presets + full add/edit/delete, each keyed to an ability
  and a default DC.
- **Roll screen** — DC picker (Easy 10 / Medium 15 / Hard 20), advantage/disadvantage,
  Digital Crown spin with haptic ticks, tap-to-roll with a settling animation. Advantage and
  disadvantage tumble two dice side by side; the die that doesn't count dims when it lands
  (see [docs/advantage-dice.gif](docs/advantage-dice.gif)).
- **Quick / Cinematic roll styles** — Quick is a fast number-shuffle; Cinematic tumbles
  a 2D d20 that spins, slows, and settles on its face (nat 20 glows gold, nat 1 cracks).
  Chosen in Settings, long-press the die to switch on the fly; crown spin velocity drives
  the tumble ("spin harder, roll harder"). See [docs/cinematic-die.gif](docs/cinematic-die.gif).
- **Result screen** — success/failure verdict, nat 20 / nat 1 moments, flavor text,
  "did you obey the dice?" follow-up (a veto is always allowed, framed in-fiction).
- **History** — roll journal with a "fate compliance" percentage.
- **Leveling** — obeyed rolls grant XP (+10, +25 for a nat 20); level-ups let you add +1
  to a stat.

## Project layout

```
RollForIt/
  RollForIt.xcodeproj
  RollForIt Watch App/
    RollForItApp.swift        # @main entry point
    Models/                 # Ability, Character, Decision, Difficulty, RollResult, RollLogEntry, RollStyle
    Store/AppStore.swift    # @Observable single source of truth + JSON persistence
    Support/                # Haptics, Flavor text, DieRoller (the tumble engine)
    Views/                  # Home, Roll, Result, CharacterSheet, DecisionEdit, History, LevelUp,
                            #   CinematicDieView (2D d20), Settings
    Assets.xcassets
```

## How the die roll works

The design follows the teal / [dice-box](https://github.com/3d-dice/dice-box-threejs) lineage of
physics dice software, but adapted to a lightweight 2D watch animation: **fairness is decoupled
from motion.** A fair RNG in `RollResult` picks the outcome; `DieRoller` only *performs* it. The
tumble is a "rigid-body-lite" model — an initial angular velocity `ω₀` (tap impulse or crown spin)
that decays under friction `ω(t) = ω₀·e^(−k·t)`. Faces swap every fixed slice of rotation, so the
number-flip cadence and its haptic ticks slow as the die slows. At rest we "paint" the predetermined
value onto the face — so there are never cocked/invalid rolls, and the roll stays unit-testable.

## Building & running

Open `RollForIt/RollForIt.xcodeproj` in Xcode and run on a watchOS Simulator (or your own watch).

To build from the command line you need the watchOS platform component installed
(Xcode ▸ Settings ▸ Components, or `xcodebuild -downloadPlatform watchOS`). Once installed:

```sh
cd RollForIt
xcodebuild -scheme "RollForIt Watch App" \
  -destination 'platform=watchOS Simulator,name=Apple Watch Series 11 (46mm)' build
```

Requires Xcode 16+ (uses file-system-synchronized project groups) and watchOS 10+.

## What's next (v2, from PLAN.md)

HealthKit-driven stats, WidgetKit complication for one-tap rolls, streaks + stat decay,
oath mode, shareable result cards.

## License

[MIT](LICENSE)

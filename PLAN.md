# Roll For It — a D&D Decision Roller for Apple Watch

**Core idea:** When you face a real-life decision ("Should I run another 10 minutes?"), you roll a d20 on your wrist. Your personal character sheet adds a modifier (Stamina, Wisdom, etc.) to the roll. Beat the DC → do the thing.

Standalone watchOS app. No iPhone companion required.

---

## Part 1 — Improvements to the Base Idea

### 1.1 Make the character sheet *earned*, not just set
The biggest hook: your stats shouldn't be numbers you type in — they should reflect your actual life.

- **HealthKit-driven stats.** Derive Constitution/Stamina from workout history, resting heart rate, and VO2 max. Derive Dexterity from step count/activity rings. Sleep data feeds a daily "rested" condition.
- **XP and leveling.** Accepting a roll's verdict and completing the task grants XP. Level-ups let you add +1 to a stat of your choice. This turns the app into a light habit-builder.
- **Stat decay.** Skip workouts for a week → Stamina modifier drops. Keeps the sheet honest.

### 1.2 Richer roll mechanics (all straight from 5e)
- **Difficulty Class (DC).** Ask "how hard is this?" before rolling (Easy 10 / Medium 15 / Hard 20). The roll succeeds or fails against the DC instead of a vague number.
- **Advantage / Disadvantage.** Well-rested (from sleep data) or on a streak → roll 2d20 take highest. Skipped it yesterday → take lowest.
- **Nat 20 / Nat 1 moments.** Critical success = special haptic + animation + bonus XP ("Do it, and do it with style"). Nat 1 = a funny consolation ("The dice have spoken. Sit down.").
- **Skill list, not just raw stats.** Map decisions to 5e-style skills: *Athletics* (exercise), *Willpower* (skip dessert), *Persuasion* (send that message), *Investigation* (start that assignment). Each keyed to an underlying ability score.

### 1.3 Visual dice — watch the roll, or just get the number
A **roll style setting** so users choose how much ceremony they want:

- **Quick mode.** Number-shuffle only; answer in under a second. For "just tell me."
- **Cinematic mode.** An actual d20 tumbles on screen — spins, bounces, settles on its face — with haptic ticks that slow as the die does. Crown-rolling drives the tumble speed directly, so spinning harder rolls harder.
- Toggle in Settings, plus long-press the roll screen to switch on the fly. Complication/Action-button rolls default to Quick.
- Cinematic extras: die skins (obsidian, gold, prismatic) as level-up rewards; nat 20 gets a glow/confetti burst; nat 1 cracks the die.

### 1.4 Reduce friction — this lives on a wrist
- **Preset decision buttons.** 4–6 user-defined quick decisions ("Run more?", "Snooze?", "One more episode?") so a roll is two taps.
- **Complication / widget.** Tap the watch face → straight into a roll.
- **Digital Crown to roll.** Spin the crown to "roll" the die with haptic ticks — far more satisfying than tapping a button.
- **Action button support** (Ultra) for the default decision.

### 1.5 Accountability & fun
- **Roll history / journal.** Log each decision, roll, and whether you obeyed the dice. Show your "fate compliance" percentage.
- **Streaks.** Consecutive days of obeying the dice = advantage tomorrow.
- **Shareable results.** "Rolled a nat 20 on *Go to the gym*" as a shareable card.
- **Oath mode (hardcore).** Opt-in: you pre-commit to obey the roll; breaking an oath costs XP.

### 1.6 Sensible guardrails
- A "veto" is always allowed — the app should nudge, not control. Frame vetoes in-fiction ("You resist the will of the dice") rather than as failure.
- Exclude decision categories that shouldn't be gamified (health/safety/finance) from presets.

### Suggested v1 scope (keep it small)
Character sheet with 4 stats (manual entry) → preset decisions with DC picker → crown-spin d20 roll with haptics → Quick/Cinematic roll-style toggle (2D tumble animation, not 3D) → result screen → roll history. **Everything else is v2+.**

---

## Part 2 — Implementation Plan (beginner-friendly)

You're new to Swift, so this is ordered as a learning path where each phase produces something that runs.

### Prerequisites
- A Mac with **Xcode** (free, Mac App Store). The watchOS Simulator is included — you don't need a physical watch until Phase 6.
- Apple ID (free) to run on simulator; **Apple Developer Program ($99/yr) only if** you want it on your real watch long-term or on the App Store. A free account can install to your own watch for 7 days at a time.
- Learn as you go with: **Hacking with Swift — 100 Days of SwiftUI** (free, hackingwithswift.com) and Apple's SwiftUI tutorials. You don't need to finish them first — do days 1–15 (Swift basics) then start building.

### Tech choices (don't overthink these)
| Concern | Choice | Why |
|---|---|---|
| Language / UI | Swift + SwiftUI | Only realistic option for watchOS; SwiftUI is beginner-friendly |
| Target | watchOS 10+ standalone app | Modern APIs, no iPhone target to maintain |
| Persistence | SwiftData (or plain JSON in app storage for v1) | SwiftData is Apple's simple built-in database |
| Haptics | WKInterfaceDevice.play(_:) | One-liner haptic feedback |
| Die animation (Cinematic) | SwiftUI 2D: rotating d20 shape with swapping face numbers, spring easing | Reads as a real tumble; avoid SceneKit/3D on watchOS — heavy, battery-hungry, and hard for a beginner |
| Health data (v2) | HealthKit | Workout/sleep/HR reads |
| Complications (v2) | WidgetKit | Watch-face entry point |

### Phase 0 — Setup (a weekend)
1. Install Xcode; create project: **watchOS → App**, name it, check "Watch App" only (no iOS target).
2. Run the default "Hello World" in the watch Simulator.
3. Put the project in a Git repo (Xcode does this at creation — check the box).

### Phase 1 — The die (1–2 weeks while learning Swift)
Goal: a screen with a d20 that rolls.
1. Model: `struct RollResult { let d20: Int; let modifier: Int; let total: Int }`.
2. A "Roll" button → `Int.random(in: 1...20)` → show result with a brief number-shuffle animation.
3. Add haptic on roll (`.success` for nat 20, `.failure` for nat 1).
4. **Cinematic mode:** a d20 shape (SwiftUI `Path` hexagon or an SF Symbol like `dice`) that rotates with `rotationEffect` while cycling random face numbers on a `Timer`, decelerating via spring animation until it lands on the true result (~1.5–2 s). Store the Quick/Cinematic choice in `@AppStorage`.
5. **Stretch:** roll by rotating the Digital Crown (`.digitalCrownRotation` modifier) with tick haptics; in Cinematic mode, map crown velocity to tumble speed.

*You learn: SwiftUI views, @State, animations.*

### Phase 2 — The character sheet (1 week)
Goal: stats that persist between launches.
1. Model: `Character` with name + 4 abilities (e.g., Stamina, Wisdom, Willpower, Charm), scores 1–20, computed modifier `(score - 10) / 2` (standard 5e).
2. Edit screen: steppers or crown-scrollable pickers per stat.
3. Persist with SwiftData (`@Model` class) or `Codable` JSON to disk.

*You learn: data modeling, navigation, persistence.*

### Phase 3 — Decisions & DCs (1 week)
Goal: the actual product loop.
1. Model: `Decision { name, linkedAbility, defaultDC }`.
2. Home screen = list of preset decisions + an "custom roll" option.
3. Flow: tap decision → (optional) adjust DC (Easy 10 / Medium 15 / Hard 20) → roll → **result screen: "17 + 2 = 19 vs DC 15 — SUCCESS. Go run."**
4. CRUD for presets (add/edit/delete). Text input on watch is painful — offer a picker of common decisions plus dictation.

*You learn: navigation stacks, forms, app architecture (keep models in one folder, views in another).*

### Phase 4 — History & XP (1 week)
1. Log every roll: decision, result, success/fail, timestamp, obeyed? (asked via follow-up notification or next launch).
2. History list view; compliance % at top.
3. XP: +10 per obeyed roll, +25 for nat 20s; level = simple XP table; level-up grants +1 to a stat.

### Phase 5 — Polish (1–2 weeks)
1. App icon, color theme; refine the Cinematic tumble (bounce, settle wobble, nat-20 glow / nat-1 crack).
2. Settings screen with the Quick/Cinematic toggle + long-press-to-switch on the roll screen.
3. Advantage/disadvantage toggle on the roll screen (Cinematic shows two dice tumbling side by side).
4. Flavor text pools for crit success/fail.
5. Empty states, first-launch onboarding (build your character).

### Phase 6 — On-wrist testing & release
1. Pair your real Apple Watch, run on device, tune haptics and text sizes (test on 41 mm and 49 mm layouts).
2. TestFlight with a few friends (needs paid developer account).
3. App Store submission: screenshots, privacy labels (easy in v1 — no data leaves the device).

### v2 roadmap (after shipping)
1. **HealthKit stats** — the killer feature. Requires permission handling; read workouts/sleep to auto-set modifiers and advantage.
2. **Complication/widget** via WidgetKit for one-tap rolls from the watch face.
3. **Streaks + stat decay.**
4. **iPhone companion** for comfortable character editing (only if watch-only editing proves painful).
5. **Oath mode, shareable cards.**
6. **Die skins** (level-up rewards) and, if demand exists, a true physics-based 3D die via SceneKit — evaluate battery cost first.

### Realistic timeline
~8–10 weeks part-time from zero Swift to a v1 on your own wrist. The die rolls in week 2 — momentum matters more than the schedule.

### Pitfalls to expect
- **Scope creep:** HealthKit is tempting; ship manual stats first.
- **Watch text entry** is bad — design around pickers and presets.
- **Simulator ≠ device:** haptics and crown feel can only be tuned on real hardware.
- **Battery/attention:** keep every interaction under ~10 seconds; that's the watchOS design contract.

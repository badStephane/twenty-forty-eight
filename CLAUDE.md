# CLAUDE.md

Guidance for Claude Code when working in this repository.

## What this repository is

A **greenfield coding exercise**: implement the game 2048 as a **Flutter/Dart** mobile app.

The game itself is **not implemented yet** — the repo holds a scaffold plus the spec:
- `README.md` — the exercise specification (requirements + bonus features)
- `2048.01.png` — a reference screenshot of the target UI

`README.md` is the authoritative requirements document. Read it before implementing anything; it defines the acceptance criteria.

## Scope: mobile only

The target is phones, iOS and Android. Only `ios/` and `android/` platform
folders exist, and there is no plan to add web or desktop ones.

Practical consequences, decided 2026-12-19:
- Swiping is the control. The on-screen arrow pad shows **only** when a screen
  reader is active, since VoiceOver and TalkBack swallow swipe gestures for
  their own navigation and would otherwise make the game unplayable.
- Arrow-key handling is kept for iPads with a hardware keyboard; it is not
  there for desktop.
- Landscape still matters: phones rotate, so the side-by-side layout stays.

## Visual theme: dark, not the README screenshot

Decided 2026-12-20, at the user's request: the app uses a dark brown theme
with amber accents and motion streaks behind sliding tiles, modelled on a
screenshot the user supplied, **not** on `2048.01.png`.

`2048.01.png` is still the spec for *layout and features*; it is no longer
the reference for colour. All colours live in `lib/ui/app_theme.dart` — no
widget should hold a raw hex literal.

## Undo and haptics

Undo keeps one `GameState` in memory and puts it back; it is cleared by any
fresh deal, survives a game over on purpose, and never rolls back the best
score. Do not grow it into a history without being asked — one step is the
design, not a limitation.

`Haptics` (`lib/game/haptics.dart`) is an interface like `SoundPlayer`, so
tests assert on what would have been felt. There is deliberately no mute
setting. A simulator has no motor: strengths can only be judged on a real
device.

## Dragging the board

`lib/ui/board_drag.dart`. The tiles follow the finger: `BoardDragTracker`
turns a drag into a `DragPreview`, and `BoardView` draws that instead of the
settled tiles. `GameController.previewMove` answers what a swipe *would* do
without playing it — pure, because the board is a value.

Three numbers decide how it feels, and all three are pinned by a test:
`fullSlideDistance` (64 px of travel completes a slide), `commitFraction`
(0.4 of a slide dragged out plays the move) and `flickVelocity` (100, the
old swipe rule, kept so habit still works). **They can only be judged with a
thumb** — like the haptics, a simulator cannot tell you if they are right.
Judged on the phone and accepted on 2026-12-20; if you change one, it has
to go back on a device.

Two things that look like details and are not:

- The slide that follows a committed drag starts at the drag's progress,
  read off `oldWidget.dragPreview` in `didUpdateWidget`. Starting at zero
  yanks the tiles back. It is read from the previous build rather than
  remembered so that a restart or an arrow key cannot inherit a stale offset.
- The drag preview is rendered by its own `ListenableBuilder` around
  `BoardView`, not merged into the page-level one. Merged higher up, every
  frame of a gesture rebuilds the score panel and both selectors.

Flutter reports a velocity of **zero** for a very short fast flick — it
declines to call it a fling at all. So the velocity path cannot be reached
through a widget test; `BoardDragTracker` is unit-tested directly for it.
This is also why the distance threshold matters: before it, a short quick
swipe did nothing.

## Saved games

`lib/game/saved_game.dart` holds the game in progress; the JSON lives in
`lib/data/shared_preferences_saved_game_store.dart`. Tile **ids** are part
of the save — the board view animates by them, and a resume whose ids
collided with freshly spawned ones would animate the wrong tiles.

`SavedGame.fromMap` treats storage as untrusted: every field is checked and
anything unexpected discards the whole save rather than half-restoring.
`toMap` carries a `version`; bump it whenever the shape changes, so an old
save is refused instead of misread.

`GameController.start()` is the single startup path. Order matters: a save
carries its own board size and level, so it is restored before anything
that would deal a fresh board, and the best score is loaded last because
which record applies depends on both.

Verified across two launches on the simulator on 2026-12-20, using the
probe recipe below; the container UUID was checked to confirm nothing was
reinstalled between them.

## The daily challenge

`lib/game/daily_challenge.dart`. The board is seeded from the **local**
calendar date (`yyyymmdd`), so everyone playing that day gets the same deal
and the scores mean something next to each other. Board size and level are
pinned to 4x4 Classic for the same reason — `DailyChallenge.boardSize` and
`.difficulty` — and `changeBoardSize` / `changeDifficulty` are refused while
it runs.

A daily run is **never written to the save file**, and the free game saved
underneath is left untouched; leaving the mode resumes it. The reason is
that a `Random`'s internal state cannot be serialised, so a resumed
challenge would spawn differently from one played in a single sitting and
would quietly stop being the same challenge. Not resuming is the honest
failure. To make dailies resumable later, draw each spawn from
`Random(seed + moveIndex)` instead of one long-lived generator, and save the
move count.

Because nothing is saved, the daily best is persisted on **every move**
(`lib/game/daily_best_store.dart`, one key per day), not just at game over.
`restart()` re-seeds from the same date, so a retry is a retry of the same
puzzle; the id generator is deliberately *not* reset, or the replayed tiles
would collide with the ones still on screen.

## Difficulty

`lib/game/difficulty.dart`. A level is a weighted bag of spawn values
(`spawnWeights`), drawn by cumulative distribution in `TileSpawner`.

Easy, Classic and Hard stay inside the core brief's "2 or 4". **Chaos is the
only level allowed to leave it**, on the strength of the bonus section's
"choose tile values (e.g. 2, 4, 8, ...)"; a test in `difficulty_test.dart`
fails if any other level deals something else. Weights must sum to 1 and be
listed in ascending order — also tested.

Best scores are keyed by board size **and** level. `Difficulty.classic`
deliberately keeps the old `best_score_<size>` key so records predating
difficulty levels survive; only the other levels take a suffixed key.

## Milestones

`lib/game/milestone.dart` — pure arithmetic, and deliberately ignorant of
`GameController.winningValue`: whether 2048 deserves special treatment is a
question for whoever owns the win.

The game shows `[best tile] → [next]` above the board, and throws a short
party when a tile beats every previous one. Three suppressions, all
deliberate:

- **Below `celebrationFloor` (128)** nothing is announced. Doublings come
  every few seconds early on; celebrating them would cheapen the rest.
- **Winning** keeps its overlay. 2048 is not also a milestone.
- **A record that ends the game** stays quiet. "512!" over a game-over card
  is two contradictory things said at once.

`milestoneJustReached` is a one-move event, like `lastMovements`: set by the
move that earned it and cleared by the next move, an undo, a fresh deal or
a resume. The celebration widget is keyed by the value so a new record
replays it, and it is `IgnorePointer` — a party that swallowed a swipe
would punish the player for doing well.

The record is measured on the board **before** the spawn: it is earned by
merging, never handed over by a lucky deal.

## Sound

Three effects (`lib/game/sound_effect.dart`), played through `audioplayers`.
The clips in `assets/audio/` are **generated**, not downloaded: regenerate
them with `python3 tools/make_sounds.py`, never hand-edit the WAVs.

The engine depends only on the `SoundPlayer` / `SoundPreferenceStore`
interfaces, so unit and widget tests assert on what *would* have played and
never open an audio device. Anything that can only fail on real hardware —
a missing asset, an audio session the OS rejects — belongs in
`integration_test/sound_playback_test.dart`.

**No test can tell you the game was audible.** The volume and the output
route are outside the app entirely, and a clip plays to the end regardless.

The session used `AVAudioSessionCategory.ambient` until 2026-12-20, when a
second report of silence ruled the switch out: `ambient` is muted by the
iPhone's ring/silent switch, and a player who leaves that switch on cannot
tell a muted game from a broken one. It is now `playback` with
`mixWithOthers` — audible whatever the switch says, and still mixing with
music instead of ending it. `AudioPlayersSoundPlayer.audioContext` is public
and pinned by `test/data/audio_session_test.dart` for exactly this reason:
the session is the one piece of the stack no test can hear.

Two dead ends, so they are not re-explored: `PlayerMode.lowLatency` and the
`seek` before each `resume` cannot keep an iPhone quiet — the darwin plugin
treats `setPlayerMode` as a no-op and the clips decode and advance. The four
WAVs are not too quiet either; they peak between a third and four fifths of
full scale. The integration test now checks that
playback *advances* rather than only that it threw nothing, which is
strictly more, but a silent phone still looks exactly like a working one
from inside.

**The real cause of the silence, found on 2026-12-20:** `main()` built the
app *before* initialising the binding. `withPersistentStore` constructs
`AudioPlayersSoundPlayer`, whose constructor reaches straight for the
platform channels, so the whole of `_prepare` threw "Binding has not yet
been initialized" into a caught, silent failure, and no clip was ever
loaded. `shared_preferences` survived it only because it touches a channel
later, at `load()`. `WidgetsFlutterBinding.ensureInitialized()` now runs
first, pinned by `test/data/startup_binding_test.dart`.

No widget or integration test can catch this: each initialises a binding on
its first line, which is exactly why `sound_playback_test.dart` heard every
clip while the app heard none. **The console on a simulator found it in one
run** — `flutter run -d <simulator udid>` and read the first twenty lines.
Reach for that before theorising; and note the phone needs Developer Mode
for `flutter run`, while `xcrun devicectl device install app` installs
without it.

Verified on the phone on 2026-12-20, after a report of no sound: the clip
decoded, playback ran and the position advanced, with no errors. The silent
switch was blamed at first; the category change above is what followed when
the report came back a second time.

`flutter install` **uninstalls the old build first**, so every install wipes
the saved game, the best scores and the sound setting. Expect a fresh board
after one, and do not read it as a persistence bug.

## Expected stack

Flutter / Dart. The README links to Flutter's animation docs, and the project lives under `mobile-dev/`, so Flutter is the intended target rather than a web or native implementation. Confirm with the user before choosing anything else.

**Note:** `flutter` and `dart` are on `PATH` via Homebrew (`/opt/homebrew/bin`) as of 2026-12-20. Still never assume a build succeeded without running it.

## Project layout

The Dart-side scaffold is hand-written (the Flutter SDK was not available when it
was created), so the **platform folders do not exist yet**:

```
lib/
  main.dart          entry point
  app.dart           MaterialApp, theme
  ui/game_page.dart  placeholder screen (header, score tiles, board area)
  game/              pure game logic — empty, this is where the engine goes
test/widget_test.dart  smoke test
pubspec.yaml, analysis_options.yaml, .gitignore
```

To generate `android/`, `ios/`, and any other platform targets once the SDK is
installed, run `flutter create .` in the repo root. It adds the missing platform
folders and leaves `lib/`, `test/` and `pubspec.yaml` in place.

Keep `README.md` and `2048.01.png` — they are the spec, not generated output.

## Commands

```bash
flutter pub get          # install dependencies
flutter run              # run on a connected device/simulator
flutter test             # run tests
flutter analyze          # static analysis / lints
dart format .            # format
```

## Verifying best-score persistence

Verified on the iPhone 13 simulator on 2026-12-19: a score written by one
launch was read back and displayed by the next.

Three traps make this easy to "disprove" by accident. All three produced a
false failure before the check was done properly:

1. `flutter test integration_test` installs the app fresh for each run **and
   uninstalls it afterwards**, wiping the container. Two such runs can never
   demonstrate persistence.
2. `xcrun simctl install` creates a **new** container, so anything seeded
   before a reinstall is gone. Check the container UUID with
   `xcrun simctl get_app_container <udid> <bundle id> data` — if it changed,
   the data did not survive for that reason, not because of the code.
3. Seeding with `xcrun simctl spawn <udid> defaults write ...` does **not**
   work: `shared_preferences` 2.5 does not read the value back, whatever
   `defaults read` reports. Only a write made by the plugin itself counts.

The procedure that does work, without reinstalling between the two launches:
add a temporary probe in `main()` that reads the score and writes a marker
value only when it reads 0, build and install once, then launch, terminate
and launch again. The marker showing on the second launch can only have come
from storage. Remove the probe afterwards.

`integration_test/best_score_persistence_test.dart` covers what a single
launch allows: that a saved value survives `prefs.reload()`, which re-reads
through the platform channel rather than the Dart-side cache.

## Domain requirements (from README.md)

Core, all required:
- 4x4 grid; tiles valued 2 or 4; game starts with 3–4 randomly placed tiles
- Swipe in four directions; tiles slide as far as possible in that direction
- Animated tile movement (not instant repaints)
- Equal-valued colliding tiles merge into one of double value; score updates
- A new tile spawns in a random empty slot after each move
- Game over when no legal move exists (grid full and no equal adjacent tiles)
- Restart button
- Live **current** and **best** score display; best score updated at game over

Bonus (optional): on-screen directional buttons, difficulty levels, configurable grid size (4x4/5x5/6x6), sound, responsive layout.

## Implementation guidance

- **Separate game logic from widgets.** The board, move resolution, merge rules and game-over detection are pure Dart and should be unit-testable without a widget tree. The README explicitly asks for best practices and documented decisions.
- **Move resolution is the hard part.** A move is: compress → merge (one merge per tile per move) → compress. A tile created by a merge must not merge again in the same move. Cover this with tests.
- **A move that changes nothing is not a move** — do not spawn a new tile and do not count it.
- **Keep randomness injectable** (pass a `Random` or seed) so tests are deterministic.
- **Best score needs persistence** to survive restarts; pick a storage approach (e.g. `shared_preferences`) and note the decision.
- Follow the immutability rule from the global coding style: model board state as values returned from moves, not mutated in place.

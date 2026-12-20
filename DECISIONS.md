# Design decisions

The exercise asks for documented decisions. This file records the ones that
were genuine choices — where a reasonable developer could have gone another
way — together with what each one cost. It is not a feature list; for what
the game does, read [README.md](README.md) and run it.

Decisions that only restate the spec are left out. So are the obvious ones.

---

## 1. The engine knows nothing about Flutter

`lib/game/` is plain Dart. It imports `package:flutter/foundation.dart` in
exactly one file, `game_controller.dart`, and only for `ChangeNotifier` and
`debugPrint`. No board rule, no merge, no game-over check is reachable only
through a widget.

The payoff is that the rules are tested as rules. `board_move_test.dart`
asserts on lists of integers, not on pixels, and runs in milliseconds.

The cost is indirection: playing a move touches `GamePage` →
`GameController` → `Board`, and a reader chasing "what happens on a swipe"
reads three files. For a board game whose rules are the interesting part,
that trade is worth making.

## 2. The board is a value, never mutated

`Board.move()` returns a new `Board`; `Tile.doubled()` returns a new `Tile`;
cells are a `List<Tile?>.unmodifiable`. Nothing in `lib/game/` edits state in
place except the tile id counter (see §4).

This is what makes the animation layer simple. `BoardView` holds the previous
board and the new one at the same time and interpolates between them. With a
mutated board it would have had to snapshot defensively, and a missed copy
would show up as a visual glitch rather than a crash.

It also gives an exact test for "nothing happened" — see §3.

The cost is allocation: a 6x6 move builds 36 slots and up to 36 tiles. At one
move per swipe this is irrelevant, and measuring before optimising matters
more than the saving would.

## 3. A no-op move is signalled by object identity

A swipe into a wall must not spawn a tile or count as a move. Rather than
comparing boards cell by cell, `Board.move()` returns **the same instance**
when nothing shifted, and callers test with `identical()`.

This is the cheapest possible check and it cannot drift out of step with the
move logic: there is no equality implementation to keep in sync. `BoardView`
uses the same signal to decide whether to animate at all.

The risk is that it is implicit — a future `Board.copyWith()` that returned a
fresh instance for an unchanged board would break it silently. The behaviour
is pinned by tests in `board_move_test.dart` and `board_view_test.dart`.

## 4. Tiles carry an id, and ids are the one piece of mutable state

A tile keeps its `id` across moves so the UI can animate *that* tile from its
old cell to its new one. Ids come from `TileIdGenerator`, deliberately the
only mutable object in `lib/game/`: uniqueness across a whole game is not
something a pure function can provide.

**This bit us.** `Board.fromValues()` numbers its tiles from a generator of
its own, and so does `TileSpawner`. Both start at zero, so a controller handed
an opening board would spawn a tile reusing an id already on that board. Two
tiles then claimed to be the same one, and Flutter raised "Duplicate keys
found". The controller now advances the spawner's generator past the highest
id on any board it adopts (`TileIdGenerator.reserveAbove`).

It went unnoticed because no existing test swiped **twice** from a supplied
board. One did, while testing something unrelated, and found it.
`tile_identity_test.dart` now covers it directly.

## 5. Merged tiles are keyed by id *and* value

`BoardView` keys each tile widget `'$id-$value'`, not `'$id'`.

An unchanged tile keeps its element and simply moves. A tile whose value just
doubled gets a *fresh* element, so its entry animation replays — which is
exactly the "pop" that reads as a merge. The merge feedback falls out of the
keying rather than needing a separate animation to drive.

## 6. Movements carry pre-merge values, so a merge can be watched

`TileMovement.value` is the value *before* merging. During the slide the board
drawn is the one described by the movements — both tiles at their old values,
travelling. Only when the slide ends does the view switch to the real board,
where the merged value and the newly spawned tile appear.

Without this, two tiles would visibly become one before they met, and the new
tile would appear mid-slide. The ordering is what makes a merge read as a
collision rather than a substitution.

## 7. Randomness is injected

`TileSpawner` takes a `Random`. Tests seed it; the app does not. Without this
every test touching a spawn would be a coin flip, and a flaky suite teaches
people to re-run rather than to read.

One test still had to be rewritten around it: a game-over case passed or
failed depending on whether the spawned tile was a 2 or a 4. Seeding hid the
problem instead of fixing it. The board was rebuilt so that *both* values end
the game — a property, not a lucky seed.

## 8. A difficulty is the bag of tiles it deals from

A level is a weighted distribution of spawn values (`Difficulty.spawnWeights`),
not a single probability. That shape was chosen because the brief pulls in two
directions.

The **core instructions** fix tile values at 2 or 4, the opening count at 3-4,
and spawn placement as random — which leaves only the 2-vs-4 ratio to vary.
Easy, Classic and Hard each stay inside that: never a 4, one in ten, roughly
one in three.

The **bonus** section then explicitly invites "the ability to choose tile
values (e.g. 2, 4, 8, ...)". Chaos takes it up, dealing 8s one spawn in ten.
It is the only level that leaves the core rules, and a test enforces that —
if a future level deals something other than 2s and 4s, it fails.

Chaos is not simply "harder". An 8 pairs with neither a 2 nor a 4, so it sits
in the way until the board catches up; but once it does, it has skipped two
merges' worth of work. It plays faster and messier rather than strictly
tougher, which is why it is named for its character and not placed at the end
of a difficulty ramp.

A cumulative-distribution draw was preferred to a chain of comparisons so that
adding a value to a level needs no change in the spawner. The cost is that
the weights must sum to 1 and the insertion order must stay ascending; both
are covered by tests rather than left to a comment.

Changing level deals a fresh game, as changing board size does: new odds
applied to a board the old odds already shaped would be neither fair nor
meaningful.

## 9. Best scores are split by board size and by level

A 6x6 board gives far more room to combine; an easy game deals no 4s at all.
A single shared record would let one 6x6 or one easy run bury every other
best for good, which makes the displayed number meaningless.

`Difficulty.classic` keeps the original, unsuffixed storage key, so records
set before levels existed survive an upgrade in place.

## 10. Storage and audio sit behind interfaces

`BestScoreStore`, `SoundPreferenceStore`, `DifficultyStore` and `SoundPlayer`
are abstract, with an in-memory implementation beside each and a real one in
`lib/data/`. The engine never imports `shared_preferences` or `audioplayers`.

Widget tests therefore never open an audio device or touch the disk, and they
assert on what *would* have been played. Three small interfaces rather than
one `Settings` object: they have nothing to do with each other, and a shared
bag becomes a junk drawer.

## 11. Sound clips are generated, not downloaded

`tools/make_sounds.py` synthesises the three WAVs in `assets/audio/`. No
licensing question, the files are a few kilobytes, and the character of each
sound is reproducible from the script rather than being an opaque binary.
Levels are normalised to deliberate targets — the slide tick is quietest,
since it plays on every single swipe.

A merge replaces the tick rather than sounding under it, and the game-over
notes play alone, so no move ever stacks two sounds. The iOS session is
`ambient`: the game honours the silent switch and mixes with whatever is
already playing.

## 12. The theme departs from the reference screenshot

`2048.01.png` is light. The app is dark brown with amber accents, and sliding
tiles leave motion streaks.

This was an explicit request from the project owner, made against a different
reference. It is recorded here because the screenshot is part of the brief,
and a reviewer comparing the two should know the divergence is deliberate.
The screenshot remains the reference for *layout and features*; only colour
departs from it. Every colour lives in `lib/ui/app_theme.dart`, so reverting
to the light palette means editing one file.

## 13. Mobile only, and the arrow pad is an accessibility affordance

Only `ios/` and `android/` exist. On a phone the swipe is the control, and an
on-screen pad would steal room from the board.

The pad is therefore shown **only when a screen reader is active**. VoiceOver
and TalkBack consume swipe gestures for their own navigation, which would
otherwise leave the game unplayable. Arrow-key handling is kept for iPads with
a hardware keyboard.

## 14. What the tests are for, and what they missed

113 unit and widget tests, plus 5 integration tests that run on a device.

The split is deliberate. Anything that can only fail on real hardware belongs
in `integration_test/`: a missing asset, an audio session the OS rejects, a
preference that does not actually survive a relaunch.

Two failures are worth recording because they show where widget tests are
blind:

- **The game-over message was unreadable.** Five tests asserted the words were
  present and all passed. They were present — over a translucent veil, on top
  of the tile digits showing through. Only a screenshot of a real device
  showed it. Fixed with an opaque card.
- **The iOS audio session was configured invalidly.** `mixWithOthers` is not
  permitted with the `ambient` category. Every widget test passed, because no
  widget test opens an audio session. The integration test caught it on first
  run.

Verifying that the best score survives a relaunch also needed care: running
`flutter test integration_test` installs the app fresh and uninstalls it
afterwards, so two such runs can never demonstrate persistence. The procedure
that does work is written up in `CLAUDE.md`.

---

## Known limitations

- **No saved game.** Closing the app loses the board; only the best score,
  chosen level and sound setting persist. `GamePage` accepts an
  `initialBoard`, so the restore path exists but is unused.
- **No undo.** Boards are immutable and movements are already recorded, so the
  history needed for it is there; nothing consumes it.
- **Scores are not comparable across installs.** Storage is local only.
- **`package:flutter/material.dart` is deprecated** in the Flutter version used
  here, in favour of a `material_ui` package that is neither in the SDK nor
  resolvable from pub. `flutter analyze` therefore reports one deprecation per
  file importing it; those are the only findings. Adopting the replacement is
  not currently possible.

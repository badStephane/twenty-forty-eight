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

## 8b. Winning is a moment, not an end

The brief's first line states the objective: build a tile worth 2048. So
the game has to notice.

It is modelled as two things rather than one. `GameState.hasWon` is a fact
about the game; `GameStatus.won` is the announcement. `continuePlaying()`
clears the second and keeps the first, which is what stops the message
reappearing each time another 2048 appears. Collapsing them into a single
flag would have meant either nagging the player or forgetting that they won.

Winning on the last legal move is handled rather than hidden: the win is
announced anyway, because reaching 2048 is the point, and continuing then
finds the dead board and ends the game properly.

The target stays 2048 on every board size. It is easier on a 6x6, but
scaling it would mean the game stops asking what its title says it asks.

## 8c. A saved game is validated like any other input

Closing the app used to lose the board. It now survives, which on mobile is
the difference between a game people return to and one they do not.

The save keeps tile **ids**, not just values. Ids are what the board view
animates by; restoring values alone would let a freshly spawned tile reuse
a live id — the same class of bug as §4, arriving by a different route.

Storage is outside the program, so `SavedGame.fromMap` trusts nothing: types,
ranges, the cell count, duplicate ids, and that every value is a power of
two. Anything unexpected discards the whole save. Losing one game in
progress is a far smaller cost than starting into an impossible board, so
it never throws and never half-restores. The map carries a version, so a
save written by a future build is refused rather than misread.

The best score is deliberately *not* in the save. It is already persisted on
its own, keyed by size and level, and storing it twice would invite the two
copies to disagree.

Startup funnels through one method, `GameController.start()`. The order is
forced: a save carries its own board size and level, so it must be restored
before anything that deals a fresh board, and the best score comes last
because which record applies depends on both.

## 8d. Undo goes back one move, not many

Boards are immutable, so undo is just keeping the previous `GameState` and
putting it back — §2 paying for itself a second time.

One step, deliberately. A full history would let a player walk back out of
every mistake, which is a different and much easier game. One step covers
what undo is actually for: the swipe you regretted before your thumb left
the screen.

Two consequences worth stating. Undo works **after** the game has ended —
rescuing a game you did not mean to lose is most of the point, and refusing
there would be perverse. And the best score is **not** rolled back: it was
genuinely reached, and walking it back would make the record a function of
how often you press undo.

The snapshot lives in memory only. Undo is for the move you just made, not
for last week, so it does not belong in the save file.

## 8e. Haptics report what nothing else does

A merge, a win and a game over each get a buzz, scaled so the game has a
shape you can feel without looking.

A plain slide gets none: felt on every swipe it would be noise rather than
information.

The interesting one is the **blocked** swipe. Swiping into a wall changes
nothing, makes no sound and moves no tile — which is indistinguishable from
the app having frozen. A selection tick there is the only feedback the
player gets, and it is the single most useful haptic in the game.

There is no mute setting for haptics, and that is not an omission. Haptics
are what a player relies on *instead* of sound in a quiet place, so tying
them to the sound toggle would be backwards; both platforms already offer a
system-wide switch.

### 8f. The daily challenge is seeded, pinned, and deliberately not resumable

The randomness was already injected, for tests. Seeding it from the date
costs almost nothing and turns a solitaire into something comparable: the
same board for everyone, that day.

Two choices follow from *comparable*, and neither is incidental.

**The board size and the level are pinned** to 4x4 Classic. A score from a
6x6 Easy run is not worth putting beside one from a 4x4 Hard run, so the
mode does not allow the question. The selectors stay on screen, greyed out,
rather than disappearing: a control that vanishes reads as a bug, one that
greys out reads as a rule.

**A daily run is never saved.** This is the uncomfortable one. Every other
mode survives being closed. The daily does not, because the internal state
of a `Random` cannot be serialised: a resumed challenge would spawn
different tiles from an uninterrupted one, and the two scores would no
longer be the same contest. The failure would be silent — the game would
look fine and the leaderboard would be quietly wrong. Refusing to resume is
visible and therefore honest. The free game saved underneath is untouched,
so leaving the challenge hands that game straight back.

It can be made resumable without giving up comparability: draw each spawn
from `Random(seed + moveIndex)` rather than one long-lived generator, and
store the move count. That was not built, because nothing yet asks for it.

Because nothing is saved, the day's best is written on every move rather
than at game over. Otherwise closing the app mid-attempt would lose a score
that was genuinely reached.

`restart()` re-seeds from the same date — the day is one puzzle, so a retry
has to be a retry of *that* puzzle. The tile id generator is pointedly not
reset along with it: ids are what the board view animates by, and reusing
one still on screen is the bug already described in §4.

Retries are unlimited. A one-shot lockout would need state that the mode
does not otherwise keep, and the exercise gains nothing from policing it.

### 8g. The tiles follow the finger

Until now a swipe was judged only once it ended: the finger moved, nothing
happened, and then the board animated. That is a slideshow of a move, not a
move. Now `GameController.previewMove` answers what a direction *would* do
without playing it, and the board draws that under the finger. The engine
needed no change to allow this — the board was already a value, so asking a
hypothetical question costs nothing and alters nothing. That is the
immutability decision of §2 paying for itself a second time.

The gesture owns none of the game. `BoardDragTracker` accumulates travel and
hands back a direction on release; the page decides what that means. So the
thresholds are unit-testable without a board on screen.

Three choices worth stating:

**The commit threshold is 0.4 of a slide, not a half.** The move has to
commit while the tiles visibly still have somewhere to go, or the animation
that finishes the job has nothing left to show.

**A full slide is 64 px of finger travel, not one cell.** The cell would
seem more natural, but it would mean a 6x6 board demands a shorter flick
than a 4x4 one purely because its cells are smaller. The gesture belongs to
the thumb, not the grid.

**A blocked direction is still handed to the game.** The tiles do not budge
— there is nowhere to go — but the refusal and its buzz come from the game,
as they did before, rather than being silently swallowed by the gesture.

The slide that follows a committed drag resumes from where the finger left
off, read off the previous build rather than stored. Stored, a restart or an
arrow-key move would inherit a stale offset and start 40% of the way in.

One thing the tests cannot reach: Flutter reports a velocity of zero for a
very short fast flick, declining to classify it as a fling. The widget tests
therefore cannot exercise the velocity path, and `BoardDragTracker` is
tested directly for it instead. The same finding explains a quiet
improvement: before the distance threshold existed, a short quick swipe did
nothing at all.

### 8h. A goal you can actually reach

2048 is a long way off, and for most games it never arrives. So the board
now carries the next rung of the ladder — your best tile and the one above
it — and marks the moment you climb one.

The rules live in `Milestone`, which is pure arithmetic and knows nothing
about the winning tile. That ignorance is the point: whether 2048 deserves
its own treatment belongs to whoever owns the win, not to the ladder.

Three things are deliberately *not* celebrated, and each was a judgement
rather than an oversight:

- **Anything under 128.** Early doublings come every few seconds. Announcing
  them would be noise, and would make the ones that matter feel cheap.
- **2048 itself.** It already has an overlay. Two celebrations for one event
  is worse than either alone.
- **A record that also ends the game.** Saying "512!" over a card that says
  there are no moves left is two contradictory messages at once. The ending
  gets the last word.

The record is read off the board *before* the new tile spawns: it is earned
by merging, never handed over by a lucky deal.

`milestoneJustReached` is a one-move event rather than lasting state, the
same shape as `lastMovements` — set by the move that earned it, cleared by
the next move, an undo, a fresh deal or a resume. Resuming matters: a saved
game full of 512s was earned in an earlier sitting and should not throw a
party on launch.

The celebration ignores pointers. A flourish that swallowed the next swipe
would be a punishment for playing well.

Two things only the screen could settle. The rays first ran from 22% to 46%
of the board's half-width, which put them behind the plaque so that the
burst read as a few stray sticks; they now start at 52%. And the whole
effect was inspected by rendering the widget to a PNG from a test rather
than by chasing it with simulator screenshots — the celebration lasts a
second and `simctl` needs about half of one per capture.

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

## 12. The colours come from a brand kit, not the reference screenshot

The app wears the project owner's "Fusion + Swipe" logo kit, kept in
`design/brand/`. It uses three colours: ink `#1D2340`, merge coral
`#FF5A36` and cream `#F6F2EA`. Tiles warm from cream to coral as merges
heat up, then turn to ink. The 2048 tile *is* the logo: ink, coral digits,
a coral ring.

The kit replaced a short-lived dark brown theme. It is recorded here because
the screenshot is part of the brief, and a reviewer comparing the two should
know the divergence is deliberate. The screenshot remains the reference for
*layout and features*; only colour and identity depart from it.

Three rules from the kit shape the code:

- **Coral belongs to the merged tile.** No control is painted coral: buttons
  are ink, and secondary controls sit on a sand surface. A player's eye goes
  to coral, so coral should only mean "a merge happened here".
- **Below 48 px the symbol drops its speed lines**, which turn to mush at
  small sizes. `BrandMark.showsSpeedLinesAt` encodes the threshold.
- **The logo is drawn, not shipped as an image.** `BrandMark` and
  `LogoAnimation` are painters on the kit's 256-unit grid, so the app takes
  no SVG dependency for two small marks.

Every colour lives in `lib/ui/app_theme.dart`. `test/ui/brand_palette_test.dart`
pins each tile to the kit and checks contrast: AA for text in the chrome,
and 3:1 for tile digits, which are large and bold. The 128 tile is the
tightest, at 3.9:1.

The launch animation is part of the identity: the logo assembles itself
the way a merge plays out. It is skipped by a tap and by the system's
reduce-motion setting. It is off in widget tests, so they open on the
home screen.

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

Verifying that anything survives a relaunch needed care: running
`flutter test integration_test` installs the app fresh and uninstalls it
afterwards, so two such runs can never demonstrate persistence. The
procedure that does work — seed on one launch, observe on the next, and
check the container UUID to prove nothing was reinstalled between them — is
written up in `CLAUDE.md`. Both the best score and the saved game were
verified that way.

---

## Known limitations

- **Scores are not comparable across installs.** Storage is local only.
- **Haptics are unverified by machine.** A simulator has no motor and a test
  can only assert that a buzz was *requested*. Whether the strengths feel
  right was judged on a device, by hand.
- **No test can prove the game was heard.** The audio session is
  `ambient`, which iOS silences with the ring/silent switch; the volume and
  the output route are outside the app. The integration test checks that
  playback advances rather than merely that nothing threw, which rules out
  a dead decoder or a refused session, but a muted handset is
  indistinguishable from a working one from inside the app. This was not
  hypothetical: a report of total silence on 2026-12-20 turned out to be
  the handset's switch, and three green audio tests had said nothing.
- **The drag's three constants cannot be verified by machine.** How far a
  finger must travel (64 px) and how much of a slide commits the move (0.4)
  are feel, not correctness. The tests pin the numbers so that a change is
  deliberate, but only a thumb can say whether they are the right ones.
  Judged on a device and accepted on 2026-12-20; any future change to them
  has to be judged the same way.
- **`package:flutter/material.dart` is deprecated** in the Flutter version used
  here, in favour of a `material_ui` package that is neither in the SDK nor
  resolvable from pub. `flutter analyze` therefore reports one deprecation per
  file importing it; those are the only findings. Adopting the replacement is
  not currently possible.

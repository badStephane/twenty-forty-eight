<p align="center">
  <img src="design/brand/2048-logo-horizontal.svg" alt="2048" width="360">
</p>

# 2048 — Fusion + Swipe

The sliding-tile puzzle as a Flutter app for iOS and Android. Swipe, merge,
reach 2048. It has three board sizes, four difficulty levels, a daily
challenge everyone plays from the same deal, undo, sound and haptics, and
a saved game that survives a restart.

<p align="center">
  <img src="docs/images/launch.gif" alt="The launch animation: tiles pop in, one is swiped in and merges, 2048 appears" width="220">
  &nbsp;&nbsp;
  <img src="docs/images/home.png" alt="The home screen" width="220">
  &nbsp;&nbsp;
  <img src="docs/images/palette-board.png" alt="A board showing every tile colour from 2 to 4096" width="220">
</p>

## Visual identity

The app wears the **Fusion + Swipe** brand kit. The logo is the game in one
gesture: the top row has just slid, its two tiles have merged, and the speed
lines trail the swipe.

| Colour | Hex | Role |
|---|---|---|
| Ink | `#1D2340` | Text, buttons, score boxes, the 2048 tile |
| Merge coral | `#FF5A36` | Reserved for merges: the hot tiles and the merged half of the logo |
| Cream | `#F6F2EA` | Page background, the 2 tile |

The tiles warm from cream to coral as merges heat up, then turn to ink. The
**2048 tile is the logo itself**: ink with coral digits, ringed in coral.
Every pair of tile colours is pinned by a test, and so is its contrast: AA
for text around the board, and 3:1 for the large, bold tile digits.

The kit's rules hold in the code. **Coral never paints a control**, so it
always means "a merge happened here". **Below 48 px the symbol drops its
speed lines.** The logo is drawn with Flutter painters rather than shipped
as images.

Kit sources (SVG logos, usage guide, palette sheet) are in
[`design/brand/`](design/brand/). Colours live in one file,
[`lib/ui/app_theme.dart`](lib/ui/app_theme.dart).

## The launch animation

The app opens the way a move plays out:

1. The **native launch screen** is plain ink, so there is no white flash
   before Flutter starts.
2. The bottom tiles and the right coral tile **pop in**.
3. The left coral tile is **swiped in** with its speed lines, and the two
   **merge** with a squash and a damped bounce.
4. The **"2048" wordmark** fades up, the logo holds for half a second, and the
   screen **fades into the home screen**.

The animation lasts 1.6 s, about 2.5 s with the hold and the fade. **A tap
skips it**, and so does the system's **reduce-motion** setting. On a narrow
screen only the symbol is animated. The code is in
[`lib/splash/`](lib/splash/).

## Running it

```bash
flutter pub get
flutter run                 # on a connected device or simulator
flutter test                # unit and widget tests
```

Regenerate the app icons and the native launch screen after changing the
kit's images:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

`flutter_launcher_icons` also rewrites a setting in
`ios/Runner.xcodeproj/project.pbxproj` (a known bug). Revert that file
afterwards.

Why things are built the way they are is in [`DECISIONS.md`](DECISIONS.md).

---

## The brief

It is April 2014, and the popular game "2048" has not yet been released. Your task is to implement the game before the official release. The objective of the game is to slide numbered tiles on a grid to combine them and create a tile with the number 2048.

<center>
<img src="./2048.01.png?raw=true" style = "width: 228px !important; height: 328px !important;"/>
</center>

### Instructions

To complete this exercise, you will need to do the following:

- Create the 4x4 grid and fill it with `tiles` valued at either 2 or 4.
- The game must start with 3-4 `tiles` randomly placed on the board.
- Implement the ability for players to swipe the `tiles` in any of the four directions and have them move as far as possible in the chosen direction.
- Use [animation](https://docs.flutter.dev/development/ui/widgets/animation) to smoothly move the `tiles`. You are free to choose the colors for the `tiles`.
- If two `tiles` with the same value collide, they should merge into one tile with twice the value, and the score must be updated accordingly.
- After each move, a new `tile` must appear randomly in an empty slot on the board.
- The game ends when no legal moves are possible (i.e., the grid is full, and no adjacent `tiles` have the same value).
- You must add a `restart` button so that the player can restart the game and try to achieve a higher score.
- Include functionality to track and display the `current` and `best scores` live during gameplay.
- Update the `best score` if necessary when the game is over.

Remember to follow best practices for coding and game development, and be sure to document your code and any decisions made during the development process.

### Bonus

To enhance the game, you can consider implementing the following features:

- Design a user interface (UI) for the game, including buttons for moving the `tiles` and displaying scores.
- Add difficulty levels or additional gameplay options, such as the ability to choose `tile` values (e.g. 2, 4, 8, ...) or customize the grid size (e.g. 4x4, 5x5, 6x6, ...).
- Incorporate sound effects or background music to improve the gameplay experience.
- Ensure the game is responsive and supports different devices and screen sizes.

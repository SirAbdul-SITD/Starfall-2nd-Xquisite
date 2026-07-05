# Starfall

A star-placement logic puzzle for Android (Flutter), based on Star Battle.
Chart the one true sky.

## Run

```bash
cd starfall
flutter create .
flutter pub get
flutter run
```

## The puzzle

The grid is divided into colored regions. Place exactly **one star** in
every row, every column, and every region. Stars can never touch — not even
diagonally.

**Tap** a cell to cycle it: blank → star → dot (marking it as definitely
empty) → blank. Conflicts (touching stars, or too many stars in a row,
column, or region) are flagged in red live.

## Why every level is solvable

Like several other puzzles in this catalog (Kakuro, Nurikabe), naive random
generation almost never produces a uniquely-solvable Star Battle: growing
regions independently from a valid star placement gave a **0% uniqueness
rate** across 60 test attempts in early development.

`generator.py` instead:

1. Places N stars, one per row and column, with no two adjacent (a
   constrained random permutation).
2. Grows N connected regions outward from those star seeds via random
   frontier expansion, covering the whole grid.
3. If the resulting regions admit more than one valid star placement (the
   common case), runs a **targeted repair pass**: finds a genuinely
   different valid placement, and for each region where that alternate
   placement's star cell differs from the intended solution's star cell,
   moves that specific disputed cell into a neighboring region — which
   invalidates the alternate's use of it without disturbing the intended
   solution. The repair loop includes cycle detection (tracking previously
   seen region configurations) since early versions could oscillate a cell
   back and forth between two regions indefinitely without converging.
4. A puzzle is only accepted after an independent `count_solutions` check
   confirms exactly one placement.

All 150 shipped boards were independently re-verified for structure (every
region connected, exactly one star per row/column/region, no adjacent
stars) and uniqueness before bundling.

## Project layout

```
lib/
  main.dart
  models/puzzle.dart
  services/        palette, puzzle_repository, progress, settings, audio
  painters/board_painter.dart      # region tints, star icons, region borders
  screens/         home, level_select, game, settings
assets/
  data/puzzles.json                # 150 verified puzzles
  audio/                           # procedural SFX + ambient track
screens/                           # Play Store screenshots (1080x1920)
generator.py                       # reference generator/solver
```

## Notes

- State persists locally via `shared_preferences`. No network, no accounts.
- Audio is procedurally generated WAV; the ambient track is intentionally
  large so the release build comfortably exceeds typical minimum size
  requirements.

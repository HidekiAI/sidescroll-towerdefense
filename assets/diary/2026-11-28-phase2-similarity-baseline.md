# 2026-11-28 - Phase II similarity tuning, baseline

## What was compared

The tuning target is the eight hand-edited right-facing tiles. The byte-exact reference is
`$HOME/Downloads/slope-clean-up/hand-edited-phase2-reference-2026-11-28/`, verified by its
`SHA256SUMS`. The source of the run is `editor/assets/samples/fixed/tileset_2-2.png` with the
signed-off request geometry: margin (104,65), cell 126x126, separation 1, output 32x32.

Three images were assembled from those exact inputs:

- `phase2-tuning-2026-11-28-target-128x64.png` - the eight hand-edited PNGs in reading order
  (`air_0_0`, `grass_0_1`, `grass_0_2`, `stone_0_3`, then `stone_1_0`, `stone_1_1`, `wall_1_2`,
  `wall_1_3`), appended 4 across by 2 down.
- `phase2-tuning-2026-11-28-phase1-reset-128x64.png` - a byte copy of the preserved Phase I
  output at `$HOME/Downloads/slope-clean-up/fixed-source/pass1/slope_cleaned.png`.
- `phase2-tuning-2026-11-28-phase2-baseline-128x64.png` - the eight signed-off right-facing
  Phase II PNGs in the same reading order, from
  `$HOME/Downloads/slope-clean-up/fixed-source-final/out/`.

`phase2-tuning-2026-11-28-baseline-triptych.png` places those three sheets side by side in that
order, each scaled 4x. `phase2-tuning-2026-11-28-baseline-diff-mask.png` is the thresholded alpha
difference between the target sheet and the Phase II baseline sheet, scaled 4x; it is a raw
difference mask, so light pixels are pixels that differ in either direction.

The images are for eyeballing only. The agent that generated them did not visually inspect the
pixels and makes no claim about how they look.

## Measurement note found while preparing the baseline

Two different composite constructions were tried while reproducing the recorded 70.6% baseline:

- downscaling the assembled 128x64 sheet to 32x32 with ImageMagick's default filter gives a
  different solid-pixel count than resizing it with `-filter point`;
- assembling eight individually downscaled 8x8 cells produces a 32x16 image, not a 32x32 one,
  so it cannot be the construction that produced the recorded 1024-bit baseline.

The 70.6% number recorded in `docs/SESSION-CHECKPOINT.md` compares the hand-edited composite at
32x32 against the single Phase II tile `r0`. It is not a per-cell comparison: the signed-off run
already matched all eight hand-edited masks at 0 of 8192 differing bits when the reference pass
was enabled. That distinction has to be settled before any fuzzy-logic edit, because tuning against
the already-matching masks would be tuning against the answer.

No production file, test file, PNG under `editor/assets/tiles/`, or `solid_mask` array was changed
for this task.

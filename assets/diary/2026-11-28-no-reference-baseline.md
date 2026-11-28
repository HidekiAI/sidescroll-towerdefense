# 2026-11-28 - no-reference Phase II baseline and the composite-oracle ceiling

## Run

The signed-off request was rerun with `cleaned_reference_image` removed and the same geometry,
source sheet and `--signed-off` flag. The script is
`/tmp/user/1000/opencode/sstd-phase2-similarity/no-ref-run.sh`; its output is under
`$HOME`-independent scratch paths in `/tmp/user/1000/opencode/sstd-phase2-similarity/no-ref-baseline/`.
No repo file was changed by the run.

`phase2-tuning-2026-11-28-phase2-no-ref-baseline-128x64.png` is that run's eight right-facing tiles
in reading order. `phase2-tuning-2026-11-28-no-ref-triptych.png` places the hand-edited target,
the preserved Phase I reset and this no-reference sheet side by side, each scaled 4x. The agent
that generated them did not visually inspect the pixels.

## Measurements

Against the agreed oracle (hand-edited 32x32 composite versus Phase II tile `r0`):

| Candidate | Differing bits of 1024 | Match |
| --- | --- | --- |
| No-reference Phase II r0 (current) | 725 | 29.2% |
| Signed-off r0 with the reference fed in | 301 | 70.6% |
| All-air r0 | 276 | 73.0% |

The all-air row is the ceiling for this oracle, not a proposal: the target composite contains 276
solid pixels, so a candidate that declares every pixel air already agrees on the other 748. No
mask whatsoever can reach 80% against that target, because agreeing on those 276 solid pixels
would require `r0` to reproduce the composite of all eight hand-edited cells rather than the single
cell `(0,0)` that `r0` is cropped from. This is also why the earlier alpha-threshold sweep stopped
at 73.0%.

## Where the no-reference result comes from

The source sheet's cell `(0,0)` alpha has 23 solid pixels, a right-edge strip. Phase I bakes a
greyscale-derived mask into the art, which turns the same cell into 1001 solid pixels. Phase II
with no reference reuses that baked mask, so `r0` is almost entirely solid. The reference pass is
what restores the 25-pixel strip. The per-cell comparison is a different oracle and is not subject
to the 73.0% ceiling; it was measured at 81.3% for the signed-off run.

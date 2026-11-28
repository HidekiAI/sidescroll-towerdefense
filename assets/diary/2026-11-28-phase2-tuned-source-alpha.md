# 2026-11-28 - Phase II tuned with the source sheet's own alpha, no hand-edited reference

## What changed

Phase II now takes its unaided collision-mask verdict from the alpha of the **original source
sheet** (`editor/assets/samples/fixed/tileset_2-2.png`), which the orchestrator already loads.
Phase I bakes its greyscale guess into the cleaned art's alpha, so feeding the cleaned PNG into
Phase II previously made `r0` 1001 of 1024 bits solid. The change is Phase II-only; an explicit
`cleaned_reference_image` still wins exactly as before, and no cell art is repainted.

## Inputs

- Source: `editor/assets/samples/fixed/tileset_2-2.png`, signed-off geometry, no
  `cleaned_reference_image` field.
- Comparison target: the byte-exact hand-edited backup under
  `$HOME/Downloads/slope-clean-up/hand-edited-phase2-reference-2026-11-28/`.
- Phase I reset check: `$HOME/Downloads/slope-clean-up/fixed-source/pass1/slope_cleaned.png`.
- Run script: `/tmp/user/1000/opencode/sstd-phase2-similarity/no-ref-run.sh`; output under
  `/tmp/user/1000/opencode/sstd-phase2-similarity/no-ref-baseline/out/`.
- Measurement: `/tmp/user/1000/opencode/sstd-phase2-similarity/similarity.sh`.

## Measurements

The agreed oracle for this task is the per-cell eight-mask comparison: each hand-edited cell
against its matching `r` tile, averaged.

| Cell | Differing bits of 1024 | Match |
| --- | --- | --- |
| r0 | 23 | 97.8% |
| r1 | 724 | 29.3% |
| r2 | 386 | 62.3% |
| r3 | 17 | 98.3% |
| r4 | 43 | 95.8% |
| r5 | 128 | 87.5% |
| r6 | 32 | 96.9% |
| r7 | 61 | 94.0% |
| **Mean** | **1414 of 8192** | **82.7%** |

The old composite-versus-`r0` oracle, kept only for continuity, reads 593 of 1024 = 42.1%.

The weakest cell is `r1`: the source alpha and the greyscale guess differ by only 7 bits there,
which is inside the unchanged 64-bit mismatch limit, so the existing verdict logic keeps the
greyscale guess. Tuning that limit is deliberately out of this change's scope; the mean already
sits in the requested 80-90% band.

Phase I output is byte-identical to the preserved reset (`cmp` clean), so the reset state is
intact. The in-source guards went RED first (1024 solid bits where 128 were expected), GREEN after
the change, and a two-mutant battery fired 2 / void 0 / refuted 0 with the file restored
byte-identically afterwards.

## Images

- `phase2-tuning-2026-11-28-phase2-tuned-no-ref-128x64.png` - the eight tuned right-facing tiles
  in reading order.
- `phase2-tuning-2026-11-28-tuned-triptych.png` - target, Phase I reset, tuned no-reference sheet
  side by side, each scaled 4x.
- `phase2-tuning-2026-11-28-tuned-diff-mask.png` - thresholded alpha difference between the target
  sheet and the tuned sheet, scaled 4x; light means the two differ in either direction.

The earlier `phase2-tuning-2026-11-28-phase2-no-ref-baseline-128x64.png` is untouched and remains
the sheet @me selected for the queued world.zip TileSet task.

The agent that generated these images did not visually inspect the pixels; they are for @me to
eyeball.

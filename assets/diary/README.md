# assets/diary - retained review previews

A dated visual diary of what was actually eyeballed during the slope work. Kept deliberately so
progress reports and post-mortems can reference those pixels later. These are reference images,
not build output.

| File | Generated | What it shows |
| --- | --- | --- |
| `sstd-slope-grass-30deg-4x2-preview.png` | 2026-11-25 | Montage of the eight committed 32x32 tiles named by `editor/assets/tilesets/slope_grass_30deg_4x2.tres`, scaled 8x with 2 px spacing on `#404040`; 1040x520. Used to inspect the slope group before implementation. |
| `sstd-slope-cell-0-0.png` | 2026-11-25 | One 126x126 cell cropped from the source sheet `editor/assets/samples/tileset_2-2.png` at margin (104,65), pitch 127. Used to confirm the source grid geometry for issue #178 (grass slope conversion tool). |
| `phase2-tuning-2026-11-28-target-128x64.png` | 2026-11-28 | The eight byte-exact hand-edited right-facing cells from the verified `$HOME/Downloads/slope-clean-up/hand-edited-phase2-reference-2026-11-28/` backup, in reading order. Similarity target for Phase II tuning. |
| `phase2-tuning-2026-11-28-phase1-reset-128x64.png` | 2026-11-28 | Byte copy of the preserved Phase I output `$HOME/Downloads/slope-clean-up/fixed-source/pass1/slope_cleaned.png`; the reset state for tuning. |
| `phase2-tuning-2026-11-28-phase2-baseline-128x64.png` | 2026-11-28 | The eight signed-off right-facing Phase II tiles from `$HOME/Downloads/slope-clean-up/fixed-source-final/out/`, in reading order. |
| `phase2-tuning-2026-11-28-baseline-triptych.png` | 2026-11-28 | Target, Phase I reset, Phase II baseline side by side in that order, each scaled 4x. |
| `phase2-tuning-2026-11-28-baseline-diff-mask.png` | 2026-11-28 | Thresholded alpha difference between the target sheet and the Phase II baseline sheet, scaled 4x; light means the two differ in either direction. |
| `phase2-tuning-2026-11-28-phase2-no-ref-baseline-128x64.png` | 2026-11-28 | The eight signed-off-geometry output tiles from a run with `cleaned_reference_image` removed, in reading order. This is the starting point for the fuzzy-logic tuning and the sheet @me chose for the later world.zip TileSet task. |
| `phase2-tuning-2026-11-28-no-ref-triptych.png` | 2026-11-28 | Target, Phase I reset, no-reference Phase II side by side in that order, each scaled 4x. The comparison @me reviewed before asking for the TileSet task. |
| `phase2-tuning-2026-11-28-phase2-tuned-no-ref-128x64.png` | 2026-11-28 | The eight Phase II tiles after the source-alpha verdict change, same signed-off geometry, still with no hand-edited reference. 82.7% per-cell match. |
| `phase2-tuning-2026-11-28-tuned-triptych.png` | 2026-11-28 | Target, Phase I reset, tuned no-reference sheet side by side in that order, each scaled 4x. |
| `phase2-tuning-2026-11-28-tuned-diff-mask.png` | 2026-11-28 | Thresholded alpha difference between the target sheet and the tuned sheet, scaled 4x; light means the two differ in either direction. |

`2026-11-28-world-zip-tilesets.md` records the #261 payload: which chosen no-reference sheet was
paired into the gitignored `editor/world.zip`, the exact atlas/companion/index names, the eight
terrain keys, the mutation and integration evidence, and the ten gate exit codes.

The montage was rendered from tracked tile PNGs and the cell crop from the tracked source sheet,
so both can be regenerated without anything under `/tmp`. The 2026-11-28 images were built from
the verified backup and the two preserved run directories; their exact inputs and the measurement
ambiguity found while building them are recorded in
[2026-11-28-phase2-similarity-baseline.md](2026-11-28-phase2-similarity-baseline.md). The tuned
images and their per-cell measurements are recorded in
[2026-11-28-phase2-tuned-source-alpha.md](2026-11-28-phase2-tuned-source-alpha.md). The agent that
generated them did not visually inspect the pixels.

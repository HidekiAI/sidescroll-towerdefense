# Plan: Phase II source-alpha verdict, no hand-edited reference (#239)

## Scope and decisions

Tracked under the OPEN #239 (two-phase slope source-art preprocessing). This plan covers only the
iterative Phase II tuning @me requested on 2026-11-28. It does **not** close or merge #239, does
not touch #260 (auto-bounding detects 1-4 px pitches), does not approve threshold `0.15`, does not
resume the paused signed-off publish, and does not start the world.zip TileSet task @me queued.

Decisions from @me on 2026-11-28:

- Phase II must reach the similarity band **without** feeding the hand-edited PNGs in as
  `cleaned_reference_image`.
- The oracle is the **per-cell eight-mask comparison**: each hand-edited cell against its matching
  Phase II tile, averaged. The earlier composite-versus-`r0` oracle was abandoned after measurement
  proved it tops out at 73.0% (an all-air `r0` already agrees on the 748 air pixels of the 276-solid
  target).
- The assistant writes the production change and every test.
- Keep a dated image-bearing diary under `assets/diary/`, one entry per attempt, and state that the
  agent did not visually inspect the pixels.

## Measured state before the change

- No-reference run: `r0` is 1001/1024 solid, because Phase I bakes a greyscale-derived mask into the
  art's alpha and Phase II reuses that mask. Source cell `(0,0)` alpha before Phase I has 23 solid
  pixels.
- Signed-off reference-fed run: all eight masks match the hand-edited cells at 0/8192 differing
  bits; per-cell mean 100%. This proves the geometry and packing are correct, not that the tool can
  work unaided.
- The cleaned source sheet's own alpha differs from the hand-edited cells by 126/8192 bits, so the
  unaided per-cell target is about 98.5%, comfortably inside the requested band.

## Root cause

`fn_mask_and_bake_cell` derives every mask from `to_greyscale(&artwork)`, which ignores alpha.
Phase I (`fn_clean_cell`) bakes that greyscale verdict into the cleaned art, destroying the
cleanup signal the source sheet already carries in its alpha. Phase II (`fn_convert_resource`) then
reads the Phase I art, so a no-reference run has no usable alpha left and inherits the all-solid
greyscale guess. The existing reference path is the only reason the signed-off run succeeded.

## Design

Keep Phase I byte-for-byte unchanged. Use the alpha already present in the **original source sheet**
as the unaided Phase II verdict. The source sheet is already loaded by `fn_convert_resource` as
`sheet`; no new field, file read, or dependency is needed.

1. Add `fn_source_alpha_mask_for_cell(cell, request, sheet) -> Vec<u8>` beside
   `fn_reference_mask_for_cell`. It crops and flips through the same `fn_crop_resize_flip_cell`, so
   margins, pitch, resize and flip cannot drift from the art, then calls `fn_alpha_mask_from_image`.
2. In `fn_emit_cell_outputs`, build the verdict mask per cell as a two-case choice: an explicit
   `cleaned_reference_image` still wins exactly as today; otherwise use the source-alpha mask from
   the original sheet. Pass it through the existing `reference: Option<(&str, &[u8])>` argument of
   `fn_mask_and_bake_cell`, with the path label naming which sheet supplied it.
3. Reuse `REFERENCE_ALPHA_SOLID_THRESHOLD` (128) and `REFERENCE_MASK_MISMATCH_LIMIT` (64) unchanged.
   `fn_refine_mask_with_reference` keeps its journal line, now naming the source sheet when it acts
   as the verdict, so a run can be replayed from the log.
4. `fn_clean_cell` keeps passing `None`. Phase I's cleaned PNG and sidecar masks are therefore
   identical before and after; verify by regenerating the preserved Phase I sheet and comparing
   bytes.
5. No cell art is repainted: the change selects which mask is baked, never how pixels are drawn.

## Tests, RED first

All tests are in-source in `tools/import-tiles/src/main.rs`, beside the code they guard.

- `source_alpha_refines_without_a_cleaned_reference`: build a source sheet with uniform ground RGB
  and a known row-alpha pattern using the existing `fn_reference_alpha_sheet` helper, request with
  `cleaned_reference_image: None`, and assert the emitted mask has the alpha verdict's solid-bit
  count rather than all 1024. RED today, GREEN after the change.
- `explicit_reference_still_wins_over_source_alpha`: source alpha on the right half, explicit
  reference on the left half; assert the output follows the explicit reference. Existing `REFINE`
  behaviour is the contract.
- Update no existing test unless its pinned behaviour genuinely changes: `fn_two_grey_sheet` paints
  every alpha pixel solid, so `without_cleaned_reference_pass_one_mask_is_unchanged` should stay
  GREEN unchanged. If it goes RED, treat that as a regression of the Phase I guard, not a test to
  edit away.

Mutation battery before declaring GREEN:

- disable the source-alpha fallback -> first guard must go RED;
- invert the source-alpha verdict at the threshold -> first guard must go RED;
- route the source-alpha mask into `fn_clean_cell` -> Phase I byte comparison must go RED.

Every mutant is applied to one file, run, then restored byte-identically; only tracked paths are
touched.

## Real run and diary

After the guards are GREEN, rerun the signed-off geometry with no reference and measure all eight
cells against the byte-exact hand-edited backup. Generate a 128x64 sheet and a per-cell diff image
for the attempt, add a dated diary entry and README rows, and state that the agent did not visually
inspect the pixels. Then run `cargo test -p import-tiles`, `cargo test -p sstd-core`, `cargo build`,
`cargo fmt --check -p import-tiles` and `git diff --check`, all gated on exit code.

## Explicitly out of scope

Importer-level dedup; the world.zip TileSet; threshold `0.15`; closing or merging #239 or #260;
any change to cleaned art, `.uid` files, `editor/assets/tiles/` or `solid_mask` arrays.

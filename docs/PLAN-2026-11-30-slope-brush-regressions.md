# Plan: slope brush X-flip, world.zip persistence, and cursor redraw (#263)

Date: 2026-11-30. Branch: `local/fix/slope-brush-regressions` (from `trunk`).

## Objective

Fix the three defects reported against the shipped #262 (Placement-tab slope brushes)
feature, and nothing else:

1. X-flip must mirror the TileSet arrangement first, then flip each tile.
2. A Placement-tab save must carry the placed slope tiles into `world.zip` so they survive a reload.
3. The TileSet-sized cursor must follow mouse motion without a click.

Ticket: #263 (combined bug issue), filed 2026-11-30 with the measured evidence and
`Difficulty: M`. Scope decision recorded by @me in the same session: for the persistence
defect, allow a terrain key when its tile PNG is carried in the archive and write those
PNGs on save. Do not hardcode slope keys into `CANONICAL_TERRAIN`, and do not persist the
TileSet atlas in this fix (#261 stays open).

## Verified facts (read directly, not inferred)

| Fact | Evidence |
| --- | --- |
| `TileSetGrouping.resolve()` emits `x = base_x + local_x` with no mirror path | `editor/scripts/resources/tile_set_grouping.gd:26-46` |
| `_stamp_slope()` writes `entry.x` unchanged and applies `flip_h` from the brush flag only | `editor/scripts/placement_editor.gd:541-569` |
| The brush palette already carries `flip_h` metadata per normal/mirrored item | `editor/scripts/placement_editor.gd:85-95` |
| `WorldArchive.is_allowed_terrain_key()` accepts only canonical keys or the `stamp_` prefix | `editor/scripts/world_archive.gd:52-57` |
| `load_world()` validates every screen tile with that same static check, after `tile_images` is populated | `editor/scripts/world_archive.gd:299-320` and `:332-342` |
| Both save collectors drop a key the check rejects, before looking up its PNG | `editor/scripts/placement_editor.gd:739-752`, `editor/scripts/map_editor.gd:1108-1121` |
| Both editors' `get_tile_image()` can resolve `res://assets/tiles/{key}_32x32.png` | `editor/scripts/placement_editor.gd:137-148`, `editor/scripts/map_editor.gd:331-350` |
| `save_world()` writes every supplied `tiles` key as `tiles/{key}.png` | `editor/scripts/world_archive.gd:144-150` |
| Read-only probe of the local `editor/world.zip` returns `ok=false`: `illegal terrain key 'slope_grass_30deg_4x2_r0' in screen 1`, `screens=0`, `tile_images=0` | headless Godot 4.7.2 probe, 2026-11-30 |
| The cursor is drawn from `get_local_mouse_position()` in `_draw()` | `editor/scripts/placement_grid_display.gd:123-138` |
| `_gui_input()` handles only mouse buttons; mouse motion queues no redraw | `editor/scripts/placement_grid_display.gd:140-146` |
| `_input()` calls `_update_hud()` on motion but never redraws the grid | `editor/scripts/placement_editor.gd:496-502` |

## Technical design

### 1. Mirror the set arrangement, then flip each tile

Build on the existing `grouping.resolve(base_x, base_y)` result; do not change
`TileSetGrouping` (its resolver is shared with the Map tab and the archive loader).
In `_stamp_slope()`, when the brush carries `flip_h`, replace each resolved cell's
column with `base_x + (grouping.width_tiles - 1) - (resolved_x - base_x)` before the
bounds check and the write. Row is unchanged. The per-tile `flip_h` field keeps its
current value from the brush flag, and `source_rect` stays at the original atlas cell
because the view applies the flip at draw time (`placement_grid_display.gd:87-100`).

This makes a 4-wide set map `(0,0) -> (3,0)`, `(1,0) -> (2,0)`, and so on, exactly as
@me stated. The arrangement mirror and the art flip are two distinct steps; neither
substitutes for the other. Early opt-out guards (`grouping == null`, out of bounds,
empty key) stay in place.

### 2. PNG-backed terrain keys survive a save and reload

Make the allowlist rule symmetrical around the archive's own PNG payload:

- `WorldArchive.is_allowed_terrain_key(key, tile_images := {})` returns true for an
  empty-key false, a `stamp_` key, a canonical key, **or a key present in `tile_images`**.
  The default argument keeps every existing caller source-compatible.
- `load_world()` passes the `tile_images` dictionary it just built into the validation
  call. A world carrying `tiles/{key}.png` is therefore accepted for that key.
- Both `_collect_world_tiles()` copies remove the pre-image allowlist early-out and let
  `get_tile_image(key)` be the save gate: a key is written iff its PNG can be read from
  the user cache or the shipped catalog. The load-side mirror of that rule is the
  `tile_images` clause above, so save and load agree without a hardcoded art-key list.

No change to `save_world()` arity, `CANONICAL_TERRAIN`, the archive version, or the
TileSet file channels.

### 3. Redraw the cursor on mouse motion

Add a `InputEventMouseMotion` arm to `placement_grid_display.gd::_gui_input()` that calls
`queue_redraw()`. The view owns its own invalidation; `_input()` in `placement_editor.gd`
stays as-is. The draw path already bounds-checks the tile, so a motion outside the grid
draws nothing and costs only one redraw.

## Tests (written RED before any production edit)

- `editor/tests/test_placement_slope_brush.gd`: change the mirrored-stamp assertions so
  they expect the column mirror, including the map-grid and screen-cache assertions that
  currently pin the old key at the unmirrored origin. Back-to-back repeats stay.
- `editor/tests/test_slope_world_zip.gd` (new): both save collectors include a
  PNG-backed slope key; `WorldArchive.save_world()` then `load_world()` round trip keeps
  the key and its image; a key with no PNG still stays out.
- `editor/tests/test_placement_cursor.gd` (new): connects to the grid's built-in `draw`
  signal and requires two successive mouse motions each to produce one draw. The first
  attempt used a spy subclass overriding `queue_redraw()`; Godot 4.7.2 refuses that with
  `Parse Error: The method "queue_redraw()" overrides a method from native class
  "CanvasItem"`, so the spy was removed and the draw signal is the observation point.
  A known `reload_textures()` invalidation controls the mechanism before motion is tested.

Races do not apply: all three paths are single-threaded editor input and save/load flows.
Back-to-back repeats are covered for stamping and for motion. Every guard must go RED on
the unmodified code and be mutation-checked by reversing one production line at a time;
a mutation that does not parse or does not fire is void and is discarded. The unmodified
cursor code is itself the RED state, and reverting the added motion arm after the fix is
the mutation check for that guard.

## Gates

Exit code only, on Godot 4.7.2:

```sh
$HOME/bin/godot4 --headless --path editor --script res://tests/test_placement_slope_brush.gd
$HOME/bin/godot4 --headless --path editor --script res://tests/test_slope_world_zip.gd
$HOME/bin/godot4 --headless --path editor --script res://tests/test_placement_cursor.gd
$HOME/bin/godot4 --headless --path editor --script res://tests/test_screen_store.gd
$HOME/bin/godot4 --headless --path editor --script res://tests/test_image_to_map.gd
$HOME/bin/godot4 --headless --path editor --script res://tests/test_terrain_brush.gd
$HOME/bin/godot4 --headless --path editor --script res://tests/test_override_merge.gd
cargo test -p sstd-core
```

`test_screen_store` is known RED under 4.7.2 for issue #85 (ZIPPacker directory entry);
that failure is not from this change. `editor/world.zip` is gitignored local state and is
never a fixture.

## Mini-checkpoints (first unchecked box is the resume point)

- [x] Write RED guards for set mirroring, PNG-backed keys, and cursor redraw. Command:
  the three new/updated test scripts above. Expected: exit 1 with named failures.
  Recovery: keep only the failing assertions; do not touch production files.
  MEASURED 2026-11-30 exit codes: slope brush 1 (`failures=26`, mirrored-stamp, map-grid
  and screen-cache keys all at the unmirrored origin), slope world.zip 1 (both collectors
  drop the slope key, load rejects it on both passes, invented key still refused), cursor
  1 (draw-signal control passes with one draw, both motions add zero). Logs:
  `/tmp/user/1000/opencode/test_placement_{slope_brush,cursor}.red*.log` and
  `test_slope_world_zip.red.log`.
- [x] Mutation-check each guard. Command: reverse one production line per mutant in a
  throwaway copy under `/tmp/user/1000/opencode/`. Expected: each mutant fires, parses,
  and reddens its named guard. Recovery: discard void mutants, never loosen an assertion.
  MEASURED 2026-11-30: 4 mutants, 0 VOID, 0 REFUTED, all FIRED. Harness
  `/tmp/user/1000/opencode/sstd-slope-mutations.sh`, throwaway editor copy
  `/tmp/user/1000/opencode/sstd-mutant-editor/`, logs `sstd-mutant-M{1,2,3,4}-*.log`.
  M1 reverts the column mirror -> mirrored-stamp failures; M2 drops `tile_images` from
  the load allowlist -> world-load failures; M3 nulls the Placement collector image ->
  Placement-collector failure; M4 turns the motion `queue_redraw()` into `pass` -> both
  motion failures. The copy needed one `--headless --import` first: without its global
  `class_name` cache the first three runs were VOID parse errors, not test failures.
- [x] Apply the three production fixes in one coherent pass, with block-intent comments.
  `placement_editor.gd::_stamp_slope()` mirrors columns before the per-cell art flip;
  `world_archive.gd::is_allowed_terrain_key()` accepts a PNG-backed key and `load_world()`
  passes its `tile_images`; both `_collect_world_tiles()` copies gate on a readable PNG
  instead of the static allowlist; `placement_grid_display.gd::_gui_input()` redraws on
  mouse motion.
- [x] Run all gates by exit code; record numbers in `docs/SESSION-CHECKPOINT.md`.
  MEASURED 2026-11-30, Godot 4.7.2: all eight exit 0 (`overall=0` in
  `sstd-slope-regression-gates.log`). Slope brush 83 assertions; image-to-map 9;
  terrain-brush 14; `test_screen_store` now green including
  `world-shared tile stored exactly once` (the issue #85 ZIPPacker directory-entry
  assertion has since been fixed) and `overrides` green; `cargo test -p sstd-core`
  160 passed / 0 failed - the old "110 tests" note is stale.
- [ ] Commit on this branch, reference #263, and ask once before push/merge and before any
  issue comment or close. Current state: all code, guards and docs are written and gated;
  nothing committed yet; outward GitHub writes beyond #263's creation are NOT authorised.

## Out of scope

No undo (#34), no #239 two-phase preprocessing, no #260 pitch detection, no Phase II
fuzzy tuning, no TileSet-atlas persistence in the archive (#261), no undo/redo work, no
signed-off slope publish without a fresh explicit go-ahead.

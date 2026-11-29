# Plan: slope brush in the Placement tab (#262)

## Technical design

The Placement tab currently places only entities: `placement_editor.gd::place_at()` appends to
`_placements`, and its terrain is seeded from `map_editor.gd::get_tile_grid()` on tab switch.
Slopes are terrain, so a Placement slope brush must write `_tiles` / `_tile_data`, not
`_placements`, or the Simulator ground table cannot see it.

Existing pieces this change builds on:

- `TileSetGrouping.resolve(base_x, base_y)` returns one entry per cell with `terrain_key`,
  `flip_h`, `flip_v`, `sub_tile_mask`, `elevation_tiles` and `z_depth`. This is the same resolver
  `map_editor.gd::_place_tile_set()` uses, so the two tabs stamp identical cells.
- `placement_editor.gd::_refresh_palette()` fills `entity_palette` (an `ItemList`) from
  `_entity_defs`; `entity_palette.set_item_metadata()` keeps the extra brush state on the item,
  so no parallel array and no new scene node is needed.
- `main.gd::_on_tab_changed()` already hands `map_editor._tile_set_groupings` to the Terrain
  editor and seeds Placement's tile bank and screen id. The same handoff adds groupings to
  Placement, and the return path seeds Map's grid from Placement.
- `ScreenStore.register()` / `set_cache()` / `position_of_id()` make an unplaced screen real;
  `_serialize()` is the cache payload the Simulator reads.
- `placement_grid_display.gd::_draw()` already honours `flip_h` from `get_tile_data()`, so a
  mirrored brush renders without a renderer change.

Changes, all in GDScript:

1. `placement_editor.gd`: add `set_tile_set_groupings()`, `get_tile_grid()`; append two
   `ItemList` entries per world-archive grouping (normal, X-mirrored) with metadata
   `{"kind": "slope", "key": ..., "flip_h": ...}`; branch `_on_select_entity()` and `place_at()`
   on that metadata; add `_stamp_slope()` writing resolved cells with the brush's flip flag.
   Persist `flip_h` / `flip_v` as flat fields in `_serialize()` and restore them in
   `_apply_screen()`, matching the file's existing flat tile-entry format.
2. `map_editor.gd`: add `set_tile_grid(tiles, tile_data)` as the mirror of its existing
   `get_tile_grid()`; duplicate the dictionaries and redraw.
3. `main.gd`: pass groupings into Placement on tab 3; push Placement's grid into Map on tab 2.

No `.tres` file, Rust change, world-archive format change, or new scene node. Ponytail: reuse
the existing palette `ItemList` and the existing resolver; no new abstraction.

Edge cases: only groupings tagged `world_archive` become brushes (the authored `.tres` groups
stay Map-only); out-of-bounds cells are skipped exactly as in Map; stamping twice on the same
origin rewrites the same eight cells (idempotent); stamping on an unplaced screen registers it at
`next_free_position()` before caching so the Simulator can read it. There is no concurrency:
all editor state is single-threaded Godot main-loop state; back-to-back stamping is covered.

## RED-first guard

`editor/tests/test_placement_slope_brush.gd` (new `SceneTree` suite, exit-code gate):

- palette exposes exactly two slope brushes for one world-archive grouping, with the right metadata;
- normal stamp writes the eight terrain keys with `flip_h == false`;
- mirrored stamp writes the same keys with `flip_h == true`;
- double stamp stays at eight cells with the same values;
- stamping an unplaced screen registers and caches it; a placed screen's cache gets the tiles;
- `_serialize()` keeps the flip flags and `_apply_screen()` restores them;
- `placement_editor.get_tile_grid()` and `map_editor.set_tile_grid()` exist and round-trip a
  mirrored cell.

Mutation battery: (1) drop the mirrored palette entry, (2) ignore the mirrored flip flag in the
stamp, (3) drop `flip_h` from `_serialize()`. Each must FIRE, PARSE and turn its named assertion
red; the file is then restored byte-identically.

## Gates

Six GDScript suites (the four legacy suites, the world.zip guard and the new Placement guard),
plus the Rust gate, workspace build, `cargo fmt --check`, a headless boot and `git diff --check`;
every gate is judged on exit code. All 11 exited 0; log in
`/tmp/user/1000/opencode/sstd-placement-slope-brush-gates.log`. Resume:
`bash /tmp/user/1000/opencode/sstd-placement-slope-brush-gates.sh`.

## Mini-checkpoints

- [x] Write the RED guard in `editor/tests/test_placement_slope_brush.gd`. Evidence:
      `sstd-placement-slope-brush-red.log`, exit 1, one missing-seam failure. Partial state:
      guard exists, production files unchanged; re-run the Godot command in that log.
- [x] Implement placement_editor.gd brush selection, stamping, persistence and grid access.
      Evidence: the guard reports 74 assertions and exits 0. Partial state: if the log shows
      fewer assertions, re-run `bash /tmp/user/1000/opencode/sstd-placement-slope-brush-gates.sh`
      and read the named failure before editing.
- [x] Implement map_editor.gd `set_tile_grid` and the main.gd tab handoff. Evidence: the two
      map-grid assertions pass in the green guard log.
- [x] Mutation-check the guard. Evidence: `sstd-placement-slope-brush-mutations.log`,
      `fired=3 void=0 refuted=0 restored=yes`; resume with
      `bash /tmp/user/1000/opencode/sstd-placement-slope-brush-mutations.sh`.
- [x] Run all gates. Evidence: `sstd-placement-slope-brush-gates.log`, `overall=0`; resume with
      `bash /tmp/user/1000/opencode/sstd-placement-slope-brush-gates.sh`.
- [x] Commit on `feat/placement-slope-brush`, then ask once before push/merge. Evidence: commit
      `59d75f3` with only the six explicit paths; the branch was pushed to `origin`, fast-forward
      merged into `trunk` and trunk pushed as `14f0819..59d75f3`. Partial state: check
      `git log -1 --oneline` before repeating any of it. Remaining work is @me's in-app check of
      the two brushes; issue #262 stays OPEN for that reason.

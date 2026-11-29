# Plan: pair atlas PNGs with tileset JSON in world.zip (#261)

Refs: #261 (load world.zip TileSets into the map-editor palette). One agent only; no subagents,
so the independent plan gate is deliberately not run. The issue body plus @me's 2026-11-28 format
decisions are the scope anchors.

## Standing constraints

- Do not create or edit any `.tres` file. @me's reason: needing Godot for `.tres` is exactly why the
  TileSet must live in `world.zip`. A hypothetical Rust view framework is not a research task.
- Format decision, recorded verbatim in `AGENTS.md`: "how about per png file, have its
  accomodated tileset json file, i.e. foo-32x32-4x2.png is a 4x2 tileset, then we need a
  foo-32x32-4x2.tileset.json". Addition, also verbatim: "I'm also fine with a main meta-index
  tile_sets.json that has index|list of all tileSets for that world.zip". **Both are in scope.**
- The payload sheet is the tracked no-reference sheet
  `assets/diary/phase2-tuning-2026-11-28-phase2-no-ref-baseline-128x64.png`, chosen by @me on
  2026-11-28. Do not substitute the signed-off, reference-fed sheet.
- No cleaned art, generated tool output, `.uid` file, or `editor/world.zip` is staged. Only explicit
  tracked paths are staged. `editor/world.zip` is gitignored runtime data.
- #239 (two-phase slope source-art preprocessing) and #260 (auto-bounding detects 1-4 px pitches)
  stay OPEN. Threshold `0.15` stays unapproved. The signed-off slope publish stays paused.
- No new dependency, no Rust production change, no timestamps in emitted JSON, no repainting of
  cell art. The assistant writes production logic and every test.

## Objective and measured defect

`map_editor.gd:_load_tile_sets()` only scans `res://assets/tilesets/*.tres`.
`world_archive.gd:load_world()` reads screens, `tiles/*.png`, entity overrides, terrain overrides,
entity defs and layers, but never discovers a grouped TileSet. Consequently a world archive cannot
make a grouped TileSet appear in the map-editor palette or the terrain editor's
"TileSets using this terrain" list.

Measured before any edit:
- `editor/world.zip.disabled` contains `manifest.json`, three screens, `tiles/grass.png`,
  `tiles/dirt.png`, `layers.json` and `entity_defs.json`; no tileset companion file.
- `grep -R 'tile_sets.json' editor/scripts` finds only the import-tool copy destination in
  `terrain_editor.gd:717`, not an archive reader.
- `main.gd:_on_tab_changed()` already calls
  `terrain_editor.set_tile_set_groupings(map_editor._tile_set_groupings)` when tab 0 is shown, so
  no terrain-editor code change is needed once the world sets are in that array.
- The chosen sheet is 128x64 PNG, i.e. 4 x 2 cells of 32x32 px.

## Archive format

Inside `world.zip`:

```
tiles/foo-32x32-4x2.png            # 128x64 atlas, 4 columns x 2 rows
tiles/foo-32x32-4x2.tileset.json   # one TileSet object (authoritative)
tile_sets.json                     # meta-index: {"version": ..., "tile_sets": ["foo-32x32-4x2"]}
```

The companion JSON is one object with the shape of a `TileSet` from
`editor/schemas/tile_sets.schema.json`: `key`, `display_name`, `width_tiles`, `height_tiles`,
`tiles` (each with `local_x`, `local_y`, `terrain_key`, optional integer `elevation_tiles`,
`z_depth`, `sub_tile_mask`) and `tags`. The meta-index is a root-level list of set names only; it
is regenerated on save for external consumers and is **not** read to decide which sets load.
Cell size is derived exactly from the PNG dimensions divided by `width_tiles`/`height_tiles`; a
non-integer division rejects the set and logs the reason. A PNG without a companion JSON stays a
flat tile-bank image, so legacy worlds are unchanged.

## Technical design

1. `editor/scripts/world_archive.gd` owns discovery, validation, slicing and persistence.
   - Add `const TILE_SET_SUFFIX := ".tileset.json"` and
     `const TILE_SETS_INDEX_PATH := "tile_sets.json"`.
   - Extend `save_world(..., tile_set_files: Array = [])` with a trailing optional argument. Each
     entry is `{"name": String, "image": Image, "definition": Dictionary}`. It writes
     `tiles/<name>.png` and `tiles/<name>.tileset.json`, plus a root `tile_sets.json` index whose
     `tile_sets` is the list of names; an empty array emits none of them. Reject an empty name or
     one containing `/` or `..` before opening the packer, logging the exact input.
   - In `load_world()`, collect the file list, then process every `tiles/*.tileset.json` first:
     parse the sibling PNG, require exact divisibility of width/height by the declared grid, slice
     each declared cell with `Image.get_region()` and put it into `tile_images[terrain_key]`, append
     the raw definition to `tile_sets`, and append `{"name", "image", "definition"}` to
     `tile_set_files`. Atlas PNGs are excluded from the ordinary flat-tile loop. The meta-index is
     ignored on load, by design.
   - Coerce `width_tiles`, `height_tiles` and every entry's `local_x`, `local_y`,
     `elevation_tiles`, `z_depth` and `sub_tile_mask` to `int` before use, because Godot JSON
     Variants can arrive as floats. Emit journal lines with counts and failure reasons.
   - Return `"tile_sets": []`, `"tile_set_files": []` on every path. Complexity is O(atlas cells)
     per load; no timestamps are emitted.

2. `editor/scripts/resources/tile_set_grouping.gd` owns conversion of one persisted set.
   - Add `static fn from_tile_set_dict(source: Dictionary) -> TileSetGrouping`: early-out guards for
     required fields, construct a resource, assign `key`, `display_name`, `width_tiles`,
     `height_tiles`, `tiles` and `tags`, then return it only when `validate()` passes, else `null`.
   - This reuses the existing `validate()` contract; no second validity rule is invented.

3. `editor/scripts/screen_store.gd` owns in-memory world state.
   - Add `world_tile_sets: Array = []`, `world_tile_set_files: Array = []` and
     `world_tile_images: Dictionary = {}`.
   - `apply_world_data()` fills all three from `data`; `load_world_package()` already routes through
     it. Boot loading through `main.gd:_wire_editors()` also routes through it before editors are
     wired, so no `main.gd` edit is needed.

4. `editor/scripts/map_editor.gd` owns palette registration and archive save.
   - Add `_world_tile_sets_raw: Array = []` and `_world_tile_set_files: Array = []`.
   - Add `fn restore_world_tile_sets(raw_sets: Array, source_files: Array) -> void`: remove prior
     groupings tagged `world_archive`, convert each dict through
     `TileSetGrouping.from_tile_set_dict`, append valid results, store both arrays for save, log
     `[editor/map] world tilesets: N loaded, M rejected` and refresh the palette. Use early-out
     guards and one list append per accepted set; no contorted mutable fold.
   - Call it from `set_screen_store()` (boot path) and `_load_world_package()` (import path).
     Also call `_restore_tile_bank(_store.world_tile_images)` from `set_screen_store()` so the
     world's own sliced cells are used for thumbnails instead of the shipped fallback PNG.
   - Change `_save_world()` to pass `_world_tile_set_files` as the new trailing argument. The pointer
     file format is unchanged.

5. Terrain editor: no code change. Its `_refresh_tile_set_preview()` filters
   `_tile_set_groupings` by `category:<terrain_key>` tags or bridge keys, and `main.gd` already
   hands it the map editor's array. The generated set therefore carries `category:` tags for all
   eight `slope_grass_30deg_4x2_r*` terrain keys.

6. Payload generation (after code is green): a throwaway headless GDScript under
   `/tmp/user/1000/opencode/` names the pair `slope_grass_30deg_4x2_no-ref-32x32-4x2`, builds the
   definition from the chosen sheet's 32x32 cells keyed `slope_grass_30deg_4x2_r0` .. `r7`, and
   calls `WorldArchive.save_world(..., tile_set_files)` to produce `editor/world.zip`. It also
   writes `user://data/world.json` pointing at that absolute zip path so the app boots into it.
   These runtime files are never staged. A tracked diary entry records the exact command and hash.

7. Test layer: headless GDScript, because the defect is in Godot resource/archive wiring. Pure
   file work plus one temp zip; no network, no clock-derived fixture, no shared state, so a race
   is not applicable. Back-to-back save/load is tested by writing the same world twice and
   comparing the definitions.

## RED guard (`editor/tests/test_world_zip_tilesets.gd`)

Written before production code; it parses before the new methods exist by checking arity and
`has_method` rather than calling them directly. It builds a temp 128x64 atlas plus
`foo-32x32-4x2.tileset.json` and a root `tile_sets.json` index with `ZIPPacker`, then asserts:

- `load_world()` returns `ok`, one raw TileSet with pinned key, dimensions, eight entries and
  integer-typed fields, eight sliced `tile_images` under the declared terrain keys with the exact
  pixel of the matching atlas cell, and no flat image for the atlas name (pre-change: `tile_sets`
  missing -> RED);
- `TileSetGrouping.from_tile_set_dict()` converts that dict, validates it and exposes the
  `category:` tag (pre-change: method missing -> RED);
- a legacy world with a plain PNG and no companion JSON exposes an empty `tile_sets` array and
  keeps the PNG as a flat tile-bank image;
- after implementation, a save/load round trip with `tile_set_files` preserves the definition,
  atlas PNG and sliced cells twice in a row, and the saved zip's `tile_sets.json` index lists the
  set name.

The guard exits 1 with a printed `failures=N` count and 0 only when all checks pass. Mutation
battery must show at least two distinct mutants turning named checks red: (a) skip companion-file
discovery in `world_archive.gd`, (b) make `from_tile_set_dict` omit tags. Restores must be
byte-identical.

## STEP LEDGER

| Step | Status | Evidence | Fingerprint |
| --- | --- | --- | --- |
| S0 | done | this plan + checkpoint pointer | `docs/PLAN-2026-11-28-world-zip-tilesets.md` |
| S1 | done | RED guard: 14 named failures, exit 1, no parse error | `editor/tests/test_world_zip_tilesets.gd` |
| S2 | done | archive + converter checks green; 8 cells sliced | `world_archive.gd`, `tile_set_grouping.gd` |
| S3 | done | boot/import/save green; all five Godot suites exit 0 | `screen_store.gd`, `map_editor.gd` |
| S4 | done | mutation script `fired=3 void=0 refuted=0`, byte-identical restores | `/tmp/user/1000/opencode/sstd-world-tileset-mutations.sh` |
| S5 | done | `editor/world.zip` listing + all ten gates exit 0 | `assets/diary/2026-11-28-world-zip-tilesets.md` |
| S6 | done (local) | review waived by @me; explicit-path commit on feat/world-zip-tilesets; push/merge not requested | the local commit |

## Step S1 - write and run the RED guard

Read first: `editor/schemas/tile_sets.schema.json`,
`editor/tests/test_both_slope_sets_appear_in_palette.gd`, `editor/scripts/world_archive.gd`.
Do: rewrite only `editor/tests/test_world_zip_tilesets.gd` for the per-PNG format plus the
meta-index. Done when:
`$HOME/bin/godot4 --headless --path editor --script res://tests/test_world_zip_tilesets.gd`
exits 1 and prints the named failures. STOP if it exits 0 before production code or fails to parse;
a parse error is a void experiment, not a RED result. Recovery: delete only that new test file.

## Step S2 - archive discovery, slicing and converter

Read first: the test and `world_archive.gd`, `tile_set_grouping.gd`. Do: the changes in design
sections 1 and 2. Done when: the RED guard's archive/converter checks exit 0, eight cells are
sliced, and a world without companion JSON still loads. Expected numbers: 1 set, 8 sliced cells,
0 sets for the legacy world.

## Step S3 - wire boot, import and save

Read first: `screen_store.gd:apply_world_data`, `map_editor.gd:set_screen_store`,
`map_editor.gd:_load_world_package`, `map_editor.gd:_save_world`, `main.gd:_on_tab_changed`.
Do: the changes in design sections 3 and 4. Done when: the guard's round-trip and tag checks exit 0,
and the four documented GDScript suites still exit 0. STOP if any suite regresses; fix only this
feature's lines.

## Step S4 - mutation check

Write `/tmp/user/1000/opencode/sstd-world-tileset-mutations.sh`, apply each mutant with a tracked-file
backup, run the guard, record which assertion went red, restore byte-identically, and confirm the
unmutated guard returns to green. Done when `fired>=2 void=0 refuted=0` and `git diff` is clean for
the mutated files.

## Step S5 - generate the real world.zip and run all gates

Generate `editor/world.zip` from the chosen sheet with the headless script in design section 6.
Verify `unzip -l editor/world.zip` lists the paired
`tiles/slope_grass_30deg_4x2_no-ref-32x32-4x2.png` and `.tileset.json` plus the root
`tile_sets.json`; assert the sliced cells are byte-identical to the chosen PNG's cells. Run the new
guard, the four documented Godot suites, `cargo test -p sstd-core`, `cargo build`,
`cargo fmt --check` and `git diff --check`. Record exit codes in a dated diary entry and in the
checkpoint.

## Step S6 - self-review and publish decision

Search lessons first, self-review every touched hunk with the block-intent/magic-number/FP checklist,
fix every Low and Nit on added lines, then stage only the explicit production/test/doc paths.
Commit with a Conventional Commit subject referencing #261. ASK before any push or merge; do not
push or merge on this step's own authority.

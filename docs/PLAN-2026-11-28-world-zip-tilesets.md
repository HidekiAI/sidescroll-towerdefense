# Plan: carry TileSets inside world.zip (#261)

Refs: #261 (load world.zip TileSets into the map-editor palette). One agent only; no subagents,
so the independent plan gate is deliberately not run. The issue body is the scope anchor.

## Standing constraints

- Do not create or edit any `.tres` file. @me's reason: needing Godot for `.tres` is exactly why the
  TileSet must live in `world.zip`. A hypothetical Rust view framework is not a research task.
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
entity defs and layers, but never reads `tile_sets.json`, even though
`editor/schemas/tile_sets.schema.json` already defines that document. Consequently a world archive
cannot make a grouped TileSet appear in the map-editor palette or the terrain editor's
"TileSets using this terrain" list.

Measured before any edit:
- `editor/world.zip.disabled` contains `manifest.json`, three screens, `tiles/grass.png`,
  `tiles/dirt.png`, `layers.json` and `entity_defs.json`; no `tile_sets.json`.
- `grep -R 'tile_sets.json' editor/scripts` finds only the import-tool copy destination in
  `terrain_editor.gd:717`, not an archive reader.
- `main.gd:_on_tab_changed()` already calls
  `terrain_editor.set_tile_set_groupings(map_editor._tile_set_groupings)` when tab 0 is shown, so
  no terrain-editor code change is needed once the world sets are in that array.
- The chosen sheet is 128x64 PNG, i.e. 4 x 2 cells of 32x32 px.

## Technical design

1. `editor/scripts/world_archive.gd` owns the archive format.
   - Add `const TILE_SETS_PATH := "tile_sets.json"`.
   - Extend `save_world(..., tile_sets: Array = [])` with a trailing optional argument. When the
     array is non-empty, write `{"version": WORLD_VERSION, "tile_sets": tile_sets}` through the
     existing `ZIPPacker` path. When empty, emit no file, so existing worlds stay byte-stable.
   - In `load_world()`, parse `tile_sets.json` in the existing `get_files()` loop. Accept only a
     Dictionary with an Array `tile_sets`; coerce `width_tiles`, `height_tiles` and every entry's
     `local_x`, `local_y`, `elevation_tiles`, `z_depth` and `sub_tile_mask` to `int` before use,
     because Godot JSON Variants can arrive as floats. Return `"tile_sets": []` on every path.
   - Complexity is O(number of sets x entries) per load; no timestamps are emitted.

2. `editor/scripts/resources/tile_set_grouping.gd` owns conversion of one persisted set.
   - Add `static fn from_tile_set_dict(source: Dictionary) -> TileSetGrouping`: early-out guards for
     the required fields, construct a resource, assign `key`, `display_name`, `width_tiles`,
     `height_tiles`, `tiles` and `tags`, then return it only when `validate()` passes, else `null`.
   - This reuses the existing `validate()` contract; no second validity rule is invented.

3. `editor/scripts/screen_store.gd` owns in-memory world state.
   - Add `world_tile_sets: Array = []` and `world_tile_images: Dictionary = {}`.
   - `apply_world_data()` fills both from `data`; `load_world_package()` already routes through it.
     Boot loading through `main.gd:_wire_editors()` also routes through it before editors are
     wired, so no `main.gd` edit is needed.

4. `editor/scripts/map_editor.gd` owns palette registration and archive save.
   - Add `_world_tile_sets_raw: Array = []`.
   - Add `fn restore_world_tile_sets(raw_sets: Array) -> void`: remove prior groupings tagged
     `world_archive`, convert each dict through `TileSetGrouping.from_tile_set_dict`, append valid
     results, store the raw dicts for save, log `[editor/map] world tilesets: N loaded, M rejected`
     and refresh the palette. Use one early-out guard plus `match`/combinators where the shape
     needs branching; no mutable accumulator beyond the unavoidable append list.
   - Call it from `set_screen_store()` (boot path) and `_load_world_package()` (import path).
     Also call `_restore_tile_bank(_store.world_tile_images)` from `set_screen_store()` so the
     world's own cell art is used for the thumbnail instead of the shipped fallback PNG.
   - Change `_save_world()` to pass `_world_tile_sets_raw` as the new trailing `WorldArchive.save_world`
     argument. The pointer file format is unchanged.

5. Terrain editor: no code change. Its `_refresh_tile_set_preview()` filters
   `_tile_set_groupings` by `category:<terrain_key>` tags or bridge keys, and `main.gd` already
   hands it the map editor's array. The generated set therefore carries `category:` tags for all
   eight `slope_grass_30deg_4x2_r*` terrain keys.

6. Payload generation (after code is green): a throwaway headless GDScript under
   `/tmp/user/1000/opencode/` slices the chosen 128x64 sheet into eight 32x32 images keyed
   `slope_grass_30deg_4x2_r0` .. `r7`, writes a minimal manifest plus one screen and calls
   `WorldArchive.save_world(..., tile_sets)` to produce `editor/world.zip`. It also writes
   `user://data/world.json` pointing at that absolute zip path so the app boots into it. These
   runtime files are never staged. A tracked diary entry records the exact command and hash.

7. Test layer: headless GDScript, because the defect is in Godot resource/archive wiring. Pure
   file reads plus one temp zip; no network, no clock-derived fixture, no shared state, so a race
   is not applicable. Back-to-back load/save is tested by writing the same world twice and
   comparing the `tile_sets` content.

## RED guard (`editor/tests/test_world_zip_tilesets.gd`)

Written before production code. It builds a temp zip with `ZIPPacker` containing `manifest.json`,
`tile_sets.json` and one `tiles/stamp_probe.png`, then asserts:

- `WorldArchive.load_world()` returns `ok` and a `tile_sets` array of size 1 with the pinned key,
  dimensions, eight entries and integer-typed fields (pre-change: key missing -> RED);
- `TileSetGrouping.from_tile_set_dict()` converts that dict, validates it and exposes the
  `category:` tags (pre-change: method missing -> RED; the method is referenced through
  `has_method` so the script still parses before implementation);
- a second world without `tile_sets.json` loads with `"tile_sets": []`;
- after implementation, a save/load round trip preserves the same tile-set content twice in a row.

The guard exits 1 with a printed `failures=N` count and 0 only when all checks pass. Mutation
battery must show at least two distinct mutants turning named checks red: (a) drop the
`tile_sets.json` parse branch in `world_archive.gd`, (b) make `from_tile_set_dict` omit tags.
Restores must be byte-identical.

## STEP LEDGER

| Step | Status | Evidence | Fingerprint |
| --- | --- | --- | --- |
| S0 | done | this plan + checkpoint pointer | `docs/PLAN-2026-11-28-world-zip-tilesets.md` |
| S1 | pending | RED guard output, exit 1 | `editor/tests/test_world_zip_tilesets.gd` |
| S2 | pending | archive + converter tests green | `world_archive.gd`, `tile_set_grouping.gd` |
| S3 | pending | boot/import/save tests green | `screen_store.gd`, `map_editor.gd` |
| S4 | pending | mutation script `fired>=2 void=0 refuted=0` | `/tmp/user/1000/opencode/sstd-world-tileset-mutations.sh` |
| S5 | pending | `editor/world.zip` listing + all gates exit 0 | diary entry + gate log |
| S6 | pending | self-review, explicit-path commit, ask before push/merge | commit hash |

## Step S1 — write and run the RED guard

Read first: `editor/schemas/tile_sets.schema.json`, `editor/tests/test_both_slope_sets_appear_in_palette.gd`,
`editor/scripts/world_archive.gd`. Do: create only `editor/tests/test_world_zip_tilesets.gd` with
the assertions above. Done when:
`$HOME/bin/godot4 --headless --path editor --script res://tests/test_world_zip_tilesets.gd`
exits 1 and prints the named failures. STOP if it exits 0 before production code or fails to parse;
a parse error is a void experiment, not a RED result. Recovery: delete only that new test file.

## Step S2 — archive read/write and converter

Read first: the test and `world_archive.gd`, `tile_set_grouping.gd`. Do: the changes in design
sections 1 and 2. Done when: the RED guard's archive/converter checks exit 0 and a world without
`tile_sets.json` still loads. Expected numbers: 1 set, 8 entries, 0 sets for the legacy world.

## Step S3 — wire boot, import and save

Read first: `screen_store.gd:apply_world_data`, `map_editor.gd:set_screen_store`,
`map_editor.gd:_load_world_package`, `map_editor.gd:_save_world`, `main.gd:_on_tab_changed`.
Do: the changes in design sections 3 and 4. Done when: the guard's round-trip and tag checks exit 0,
and the four documented GDScript suites still exit 0. STOP if any suite regresses; fix only this
feature's lines.

## Step S4 — mutation check

Write `/tmp/user/1000/opencode/sstd-world-tileset-mutations.sh`, apply each mutant with a tracked-file
backup, run the guard, record which assertion went red, restore byte-identically, and confirm the
unmutated guard returns to green. Done when `fired>=2 void=0 refuted=0` and `git diff` is clean for
the mutated files.

## Step S5 — generate the real world.zip and run all gates

Generate `editor/world.zip` from the chosen sheet with the headless script in design section 6.
Verify `unzip -l editor/world.zip` lists `tile_sets.json` and the eight `tiles/slope_grass_30deg_4x2_r*.png`
entries; assert the sheet slice is byte-identical to the chosen PNG's cells. Run the new guard,
the four documented Godot suites, `cargo test -p sstd-core`, `cargo build`, `cargo fmt --check`
and `git diff --check`. Record exit codes in a dated diary entry and in the checkpoint.

## Step S6 — self-review and publish decision

Search lessons first, self-review every touched hunk with the block-intent/magic-number/FP checklist,
fix every Low and Nit on added lines, then stage only the explicit production/test/doc paths.
Commit with a Conventional Commit subject referencing #261. ASK before any push or merge; do not
push or merge on this step's own authority.

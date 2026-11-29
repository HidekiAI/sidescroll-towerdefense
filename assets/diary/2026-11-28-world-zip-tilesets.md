# 2026-11-28 - no-reference slope sheet inside world.zip as a TileSet (#261)

## What was installed

@me chose the tracked no-reference sheet
`phase2-tuning-2026-11-28-phase2-no-ref-baseline-128x64.png` (128x64, 4x2 cells of 32x32),
not the signed-off reference-fed sheet. It was written into the gitignored runtime archive
`editor/world.zip` as the pair:

- `tiles/slope_grass_30deg_4x2_no-ref-32x32-4x2.png`
- `tiles/slope_grass_30deg_4x2_no-ref-32x32-4x2.tileset.json`

plus the root `tile_sets.json` index. The definition key is `slope_grass_30deg_4x2_noref`,
its eight entries are `slope_grass_30deg_4x2_r0` .. `r7` in reading order, and it carries
`world_archive`, `slope`, `grassland` and one `category:<terrain key>` tag per cell. Elevation,
depth and sub-tile mask values mirror the authored `.tres` entry so the slope renders the same.
The generator reused the tracked `editor/world.zip.disabled` screens and flat tiles; the archive
was not hand-painted and no `.tres` file was created or edited. `user://data/world.json` points
at the absolute generated zip path.

## Verification

- RED guard `editor/tests/test_world_zip_tilesets.gd` first ran with 14 named failures, exit 1,
  no parse error. After implementation it exits 0 with `failures=0`.
- Mutation battery `/tmp/user/1000/opencode/sstd-world-tileset-mutations.sh`: `fired=3 void=0 refuted=0`,
  every restore byte-identical. Mutants: skip companion discovery, drop converted tags, skip the
  root index. The first attempt named the wrong assertion (the guard checks the array's type,
  not its length) and was refuted; correcting the expected failure name made it fire. That was a
  harness defect, not a production defect.
- Headless editor integration check `/tmp/user/1000/opencode/sstd-verify-world-tileset-editor.gd`
  loaded the generated archive through `ScreenStore`, wired a real `map_editor.tscn` and
  `terrain_editor.tscn`, and found the set in the palette group entries and in
  "TileSets using slope_grass_30deg_4x2_r0" (one item). An initial zero-item result came from the
  harness assigning an untyped Array to the terrain editor's typed `Array[Dictionary]` property
  with `set()`; element-by-element conversion fixed the harness.
- All ten gates exit 0, logged in `/tmp/user/1000/opencode/sstd-world-tileset-gates.log`:
  the five GDScript suites, the editor integration check, `cargo test -p sstd-core`,
  `cargo build`, `cargo fmt --check` and `git diff --check`.
- Generator verification `/tmp/user/1000/opencode/sstd-world-zip-generate-final.log` exits 0 and
  confirms each of the eight sliced atlas cells matches the source sheet byte for byte.

## Discoveries worth keeping

- Godot's float `Color` to 8-bit PNG conversion floors each channel, so a test fixture that
  paints a float colour must build its expected colour through `Color8` before comparing. The
  first guard run failed on eight pixel assertions because of this, not because of slicing.
- Some GDScript suites rewrite `user://data/world.json` with a legacy `{"screens": {}, ...}`
  pointer. The pointer must be regenerated *after* the last test run; the final generator run
  above did that. The gitignored `editor/world.zip` itself was untouched by those suites.

## Scope boundaries kept

#239 (two-phase slope source-art preprocessing) and #260 (auto-bounding detects 1-4 px pitches)
stay OPEN. Threshold `0.15` stays unapproved and the signed-off slope publish stays paused.
No new Rust dependency, no Rust production change, no timestamps in emitted JSON, and no
repainting of cell art. Review/walkthrough was explicitly waived by @me after the test guard
was approved.

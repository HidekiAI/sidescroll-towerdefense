# Plan: 4x2 placement cursor for the slope brush (2026-11-30)

TL;DR: report the selected world TileSet rectangle from `get_selected_footprint()` with a top-left anchor; the existing cursor drawing already honours that dictionary. Detail below.

## Verified facts (measured, not assumed)

| Fact | Evidence |
| --- | --- |
| `get_selected_footprint()` returns 0x0 when no entity is selected | `editor/scripts/placement_editor.gd:223-226` |
| Selecting a slope clears `_selected_entity_key` | `editor/scripts/placement_editor.gd:237-242` |
| The cursor draws 1x1 when the footprint is 0x0 | `editor/scripts/placement_grid_display.gd:126-138` |
| The same drawing already applies `anchor_top` to top-left anchors | `editor/scripts/placement_grid_display.gd:130-132` |
| The slope stamp resolves dimensions and cells through `_find_slope_grouping()` | `editor/scripts/placement_editor.gd:531-535`, `:579-584` |
| A grouping carries `width_tiles` / `height_tiles` | `editor/scripts/resources/tile_set_grouping.gd:5-6` |
| The slope guard already sets up two brushes from a 4x2 grouping | `editor/tests/test_placement_slope_brush.gd:10-19`, `:143-151` |

Measured with `sed`/`grep` on 2026-11-30; no code is in flight for this change.

## Design

One function changes: `placement_editor.gd:get_selected_footprint()`. When `_selected_slope_key` is set, resolve it through the existing `_find_slope_grouping()` (the same resolver `_stamp_slope()` uses) and return `w_tiles`, `h_tiles` and `anchor_top: true`. A missing grouping falls back to the existing 0x0 result. When no slope is selected, the entity branch is byte-for-byte unchanged, so entity brushes keep their bottom-anchored rectangle.

`placement_grid_display.gd` needs no edit: it already reads `anchor_top` and multiplies the reported dimensions by `tile_size`. The clicked cell stays the rectangle's top-left for both the normal and X-flipped brush, matching `TileSetGrouping.resolve(base_x, base_y)`.

Ownership: `placement_editor.gd` owns the selection state and the reported footprint; `placement_grid_display.gd` owns only drawing; `tile_set_grouping.gd` owns the dimensions.

No new state, no new helper outside the touched function, no new dependency. Complexity is one linear scan over loaded groupings per redraw, the same cost the stamp already pays.

## Tests (RED first)

Extend `editor/tests/test_placement_slope_brush.gd` with a `_check_footprint()` helper and three cases: normal 4x2 slope top-left, X-flipped 4x2 slope top-left, and the default entity keeping its def-derived footprint with no top anchor. No race applies: the footprint is a pure read of single-threaded editor state. Back-to-back selection is covered by selecting normal, then mirrored, then entity in sequence.

Run `godot4 --headless --path editor --script res://tests/test_placement_slope_brush.gd` and gate on exit code. Capture RED before the production edit, green after, then mutate the returned `anchor_top` and the slope dimension branch separately to prove both assertions can fail; restore and re-run green.

## Gates

- `editor/tests/test_placement_slope_brush.gd` exit 0.
- The other five GDScript suites from the workspace AGENTS.md exit 0.
- `git diff --check` exit 0.
- Headless editor boot exit 0.

No Rust code is touched, so the cargo gates are not repeated unless the tree changes underneath.

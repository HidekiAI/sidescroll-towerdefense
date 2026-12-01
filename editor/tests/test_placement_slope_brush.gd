extends SceneTree
# RED-first guard: the Placement tab must stamp the world.zip slope TileSet as
# terrain, once normally and once X-mirrored, and hand that grid back to the Map tab.
# Uses only constructed groupings and user:// state; no untracked fixture and no clock input.
# All editor state is single-threaded; back-to-back stamping is covered below, a race is not applicable.

const PLACEMENT_SCENE: String = "res://scenes/placement_editor.tscn"
const MAP_SCENE: String = "res://scenes/map_editor.tscn"
const SET_KEY: String = "slope_grass_30deg_4x2_noref"
const SET_NAME: String = "30 Grass Slope 4x2 (no-reference)"
const WORLD_ARCHIVE_TAG: String = "world_archive"
const TERRAIN_PREFIX: String = "slope_grass_30deg_4x2_r"
const GRID_COLUMNS: int = 4
const GRID_ROWS: int = 2
const CELL_COUNT: int = GRID_COLUMNS * GRID_ROWS
const BASE_X: int = 5
const BASE_Y: int = 20
const MIRROR_BASE_X: int = 10
const MIRROR_BASE_Y: int = 2
const PLACED_SCREEN_ID: int = 2
const UNPLACED_SCREEN_ID: int = 99
const EXPECTED_BRUSH_COUNT: int = 2
const ENTITY_PALETTE_INDEX: int = 0

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
    _run.call_deferred()


func _check(condition: bool, description: String) -> void:
    _checks += 1
    if not condition:
        _failures += 1
        printerr("FAIL: " + description)


func _finish() -> void:
    print("test_placement_slope_brush : %s (%d assertions)" % [
        "PASS (failures=0)" if _failures == 0 else "FAIL (failures=%d)" % _failures,
        _checks,
    ])
    quit(0 if _failures == 0 else 1)


# Tab-round-trip guard: selecting the X-flipped slope brush, then simulating a
# tab switch (set_tile_set_groupings + _refresh_palette), must leave the X-flip
# brush selected. The same lifecycle runs when leaving/entering Placement via main.gd.
func _test_tab_round_trip_preserves_xflip(placement: Control) -> void:
    var brushes: Dictionary = _brush_indices(placement.entity_palette)
    if brushes.size() != EXPECTED_BRUSH_COUNT:
        return

    # Select the X-flipped brush through the public handler.
    _select_brush(placement, int(brushes["mirrored"]))
    _check(bool(placement._selected_slope_flip_h),
        "X-flip brush sets _selected_slope_flip_h=true before tab switch")
    _check(String(placement._selected_slope_key) == SET_KEY,
        "X-flip brush records grouping key before tab switch")

    # Simulate the main.gd tab-switch cycle: leave Placement, come back,
    # re-populating the palette from groupings before restoring selection.
    placement.set_tile_set_groupings([_grouping()])
    placement._refresh_palette()

    # After refresh, the palette must still list both slope brushes.
    var post_brushes: Dictionary = _brush_indices(placement.entity_palette)
    _check(post_brushes.size() == EXPECTED_BRUSH_COUNT,
        "palette re-creates both slope brushes after tab round-trip")

    # The X-flipped item must still exist with flip_h=true metadata.
    _check(post_brushes.has("mirrored"), "mirrored brush survives tab round-trip")
    if post_brushes.has("mirrored"):
        var mirrored_meta: Variant = placement.entity_palette.get_item_metadata(int(post_brushes["mirrored"]))
        var mirrored: Dictionary = mirrored_meta as Dictionary
        _check(bool(mirrored.get("flip_h", false)), "mirrored metadata carries flip_h=true")

    # After refresh, selection state must still be X-flip (internal state survives).
    _check(bool(placement._selected_slope_flip_h),
        "_selected_slope_flip_h still true after tab round-trip")
    _check(String(placement._selected_slope_key) == SET_KEY,
        "_selected_slope_key still X-flip grouping after tab round-trip")


# Builds one valid world-archive grouping from constants, with a distinct key per cell.
func _grouping() -> TileSetGrouping:
    var grouping: TileSetGrouping = TileSetGrouping.new()
    grouping.key = SET_KEY
    grouping.display_name = SET_NAME
    grouping.width_tiles = GRID_COLUMNS
    grouping.height_tiles = GRID_ROWS
    var cells: Array = []
    for cell_index in range(CELL_COUNT):
        cells.append({
            "local_x": cell_index % GRID_COLUMNS,
            "local_y": cell_index / GRID_COLUMNS,
            "terrain_key": TERRAIN_PREFIX + str(cell_index),
            "elevation_tiles": 0,
            "z_depth": 0,
            "sub_tile_mask": 15,
        })
    grouping.tiles = cells
    grouping.tags.assign([WORLD_ARCHIVE_TAG])
    return grouping


func _terrain_key(cell_index: int) -> String:
    return TERRAIN_PREFIX + str(cell_index)


# Reads brush placement from ItemList metadata so the assertion does not depend on item order.
func _brush_indices(palette: ItemList) -> Dictionary:
    var result: Dictionary = {}
    for item_index in range(palette.item_count):
        var metadata: Variant = palette.get_item_metadata(item_index)
        if not (metadata is Dictionary):
            continue
        var brush: Dictionary = metadata as Dictionary
        if String(brush.get("kind", "")) != "slope" or String(brush.get("key", "")) != SET_KEY:
            continue
        result["mirrored" if bool(brush.get("flip_h", false)) else "normal"] = item_index
    return result


# Selects a brush through the same signal handler the app uses.
func _select_brush(placement: Control, item_index: int) -> void:
    placement._on_select_entity(item_index)


# Asserts all eight stamped cells carry the grouping's terrain keys and the expected flip.
func _check_cells(placement: Control, base_x: int, base_y: int, flip_h: bool, label: String) -> void:
    for cell_index in range(CELL_COUNT):
        var cell_x: int = base_x + cell_index % GRID_COLUMNS
        var cell_y: int = base_y + cell_index / GRID_COLUMNS
        _check(String(placement.get_tile(cell_x, cell_y)) == _terrain_key(cell_index),
            "%s writes %s at %d,%d" % [label, _terrain_key(cell_index), cell_x, cell_y])
        var tile_data: Dictionary = placement.get_tile_data(cell_x, cell_y)
        _check(bool(tile_data.get("flip_h", false)) == flip_h,
            "%s flip_h on cell %d is %s" % [label, cell_index, str(flip_h)])


# Asserts the mirrored stamp maps local column k to width_tiles-1-k, keeping the art flip.
func _check_mirrored_cells(placement: Control, base_x: int, base_y: int, label: String) -> void:
    for cell_index in range(CELL_COUNT):
        var local_col: int = cell_index % GRID_COLUMNS
        var local_row: int = cell_index / GRID_COLUMNS
        var cell_x: int = base_x + (GRID_COLUMNS - 1 - local_col)
        var cell_y: int = base_y + local_row
        _check(String(placement.get_tile(cell_x, cell_y)) == _terrain_key(cell_index),
            "%s mirrors %s to %d,%d" % [label, _terrain_key(cell_index), cell_x, cell_y])
        var tile_data: Dictionary = placement.get_tile_data(cell_x, cell_y)
        _check(bool(tile_data.get("flip_h", false)),
            "%s keeps flip_h on mirrored cell %d" % [label, cell_index])


# Asserts the reported cursor rectangle matches the currently selected brush.
func _check_footprint(placement: Control, expected_w_tiles: int, expected_h_tiles: float, anchor_top: bool, label: String) -> void:
    var footprint: Dictionary = placement.get_selected_footprint()
    _check(int(footprint.get("w_tiles", 0)) == expected_w_tiles,
        "%s cursor width is %d tiles" % [label, expected_w_tiles])
    _check(float(footprint.get("h_tiles", 0)) == expected_h_tiles,
        "%s cursor height is %s tiles" % [label, str(expected_h_tiles)])
    _check(bool(footprint.get("anchor_top", false)) == anchor_top,
        "%s cursor anchor_top is %s" % [label, str(anchor_top)])


# Finds one serialized tile entry by coordinate; missing entries are reported as a failure.
func _serialized_entry(serialized: Dictionary, cell_x: int, cell_y: int) -> Dictionary:
    for entry_variant in serialized.get("tiles", []):
        var entry: Dictionary = entry_variant
        if int(entry.get("x", -1)) == cell_x and int(entry.get("y", -1)) == cell_y:
            return entry
    _check(false, "serialized tile exists at %d,%d" % [cell_x, cell_y])
    return {}


func _run() -> void:
    var placement: Control = (load(PLACEMENT_SCENE) as PackedScene).instantiate()
    root.add_child(placement)
    var map_editor: Control = (load(MAP_SCENE) as PackedScene).instantiate()
    root.add_child(map_editor)

    # Guard the missing seams first so the RED run reports failures instead of runtime errors.
    var seams_ready: bool = placement.has_method("set_tile_set_groupings") \
        and placement.has_method("get_tile_grid") and map_editor.has_method("set_tile_grid")
    _check(seams_ready, "placement and map expose the slope-brush seams")
    if not seams_ready:
        _finish()
        return

    placement.set_tile_set_groupings([_grouping()])
    var brushes: Dictionary = _brush_indices(placement.entity_palette)
    _check(brushes.size() == EXPECTED_BRUSH_COUNT, "palette shows exactly two slope brushes")
    if brushes.size() != EXPECTED_BRUSH_COUNT:
        _finish()
        return

    # Normal slope reports the full TileSet rectangle anchored at the clicked cell.
    _select_brush(placement, int(brushes["normal"]))
    _check_footprint(placement, GRID_COLUMNS, GRID_ROWS, true, "normal slope")

    # Normal stamp writes the grouping's eight cells without a flip.
    placement.place_at(BASE_X, BASE_Y)
    _check_cells(placement, BASE_X, BASE_Y, false, "normal stamp")

    # X-flip keeps the same rectangle, still anchored at the clicked cell.
    _select_brush(placement, int(brushes["mirrored"]))
    _check_footprint(placement, GRID_COLUMNS, GRID_ROWS, true, "X-flip slope")

    # Mirrored stamp mirrors the set columns, then flips each tile's art.
    placement.place_at(MIRROR_BASE_X, MIRROR_BASE_Y)
    _check_mirrored_cells(placement, MIRROR_BASE_X, MIRROR_BASE_Y, "mirrored stamp")

    # A repeated stamp on the same origin is safe and leaves the same eight cells.
    placement.place_at(MIRROR_BASE_X, MIRROR_BASE_Y)
    _check_mirrored_cells(placement, MIRROR_BASE_X, MIRROR_BASE_Y, "back-to-back stamp")

    # Both mirrors must survive the screen cache format and a restore.
    var serialized: Dictionary = placement._serialize()
    _check(bool(_serialized_entry(serialized, MIRROR_BASE_X, MIRROR_BASE_Y).get("flip_h", false)),
        "serialized tile keeps flip_h")
    placement._apply_screen(serialized)
    _check_mirrored_cells(placement, MIRROR_BASE_X, MIRROR_BASE_Y, "restored stamp")

    # The Map tab receives the mirrored terrain and flip flags on tab switch.
    var grid: Dictionary = placement.get_tile_grid()
    map_editor.set_tile_grid(grid["tiles"], grid["tile_data"])
    _check(String(map_editor.get_tile(MIRROR_BASE_X, MIRROR_BASE_Y)) == _terrain_key(3),
        "map grid receives the mirrored terrain key")
    _check(bool(map_editor.get_tile_data(MIRROR_BASE_X, MIRROR_BASE_Y).get("flip_h", false)),
        "map grid receives flip_h")

    # A placed screen's cache is what the Simulator reads for the ground table.
    var store: ScreenStore = ScreenStore.new()
    store.register(1, 0, PLACED_SCREEN_ID, "")
    placement._screen_id = PLACED_SCREEN_ID
    placement.set_screen_store(store)
    placement.set_tile_grid(grid["tiles"], grid["tile_data"])
    placement.place_at(BASE_X, BASE_Y)
    var cached: Dictionary = store.get_cache(1, 0)
    _check(cached.has("tiles"), "placed screen cache carries tiles")
    if cached.has("tiles"):
        var cached_entry: Dictionary = _serialized_entry(cached, BASE_X, BASE_Y)
        _check(String(cached_entry.get("terrain", "")) == _terrain_key(3),
            "cached tile carries the mirrored slope terrain key")

    # Stamping on an unplaced screen registers it so the cache has a coordinate.
    placement._screen_id = UNPLACED_SCREEN_ID
    placement.set_screen_store(store)
    placement.place_at(BASE_X, BASE_Y)
    _check(store.has_id(UNPLACED_SCREEN_ID), "unplaced screen is registered on stamp")
    var unplaced_pos: Vector2i = store.position_of_id(UNPLACED_SCREEN_ID)
    _check(unplaced_pos != Vector2i(-1, -1), "registered screen has a real position")
    if unplaced_pos != Vector2i(-1, -1):
        var unplaced_cache: Dictionary = store.get_cache(unplaced_pos.x, unplaced_pos.y)
        _check(unplaced_cache.has("tiles"), "registered screen cache carries tiles")

    # Entity brushes keep their def-derived footprint and the original bottom anchor.
    var entity_def: Dictionary = placement._entity_defs[ENTITY_PALETTE_INDEX]
    _select_brush(placement, ENTITY_PALETTE_INDEX)
    _check_footprint(placement, int(entity_def["width_tiles"]), float(entity_def["height_tiles"]), false, "entity")

    # Tab-round-trip: X-flip slope selection must survive a set_tile_set_groupings + _refresh_palette cycle.
    _test_tab_round_trip_preserves_xflip(placement)

    _finish()

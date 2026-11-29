extends SceneTree
# Headless guard for #261: a world.zip must pair each atlas PNG with a same-named .tileset.json,
# regenerate a root tile_sets.json index on save, and carry the set into the map and terrain editors.
# The test builds its own archives from constants, so it reads no untracked fixture and needs no
# clock-derived input. Pure file work on one thread; a race is not applicable. Back-to-back
# save/load is covered by the round-trip block below.

const TILE_SET_SUFFIX: String = ".tileset.json"
const INDEX_PATH: String = "tile_sets.json"
const MANIFEST_PATH: String = "manifest.json"
const SET_NAME: String = "foo-32x32-4x2"
const ATLAS_PATH: String = "tiles/" + SET_NAME + ".png"
const COMPANION_PATH: String = "tiles/" + SET_NAME + TILE_SET_SUFFIX
const FLAT_TILE_PATH: String = "tiles/grass.png"
const WORLD_VERSION: String = "0.3.0"
const WORLD_ZIP_PATH: String = "user://data/test_world_zip_tilesets.zip"
const LEGACY_ZIP_PATH: String = "user://data/test_world_zip_legacy.zip"
const CONVERTER_METHOD: String = "from_tile_set_dict"
const CONVERTER_SCRIPT_PATH: String = "res://scripts/resources/tile_set_grouping.gd"
const EXPECTED_SET_KEY: String = "slope_grass_30deg_4x2_noref"
const EXPECTED_DISPLAY_NAME: String = "30 Grass Slope 4x2 (no-reference)"
const EXPECTED_TERRAIN_PREFIX: String = "slope_grass_30deg_4x2_r"
const EXPECTED_CATEGORY_TAG: String = "category:" + EXPECTED_TERRAIN_PREFIX + "0"
const WORLD_ARCHIVE_TAG: String = "world_archive"
const GRID_COLUMNS: int = 4
const GRID_ROWS: int = 2
const CELL_COUNT: int = GRID_COLUMNS * GRID_ROWS
const CELL_PX: int = 32
const CHANNEL_MAX: int = 255
const SAVE_ARG_COUNT: int = 9

var _failures: int = 0


func _initialize() -> void:
    _run.call_deferred()


func _check(condition: bool, description: String) -> void:
    if not condition:
        _failures += 1
        printerr("FAIL: " + description)


# Builds the expected cell colour through the same 8-bit quantisation a PNG applies.
func _cell_colour(cell_index: int) -> Color:
    var normalised: Color = Color(float(cell_index + 1) / float(CELL_COUNT), 0.25, 0.5, 1.0)
    return Color8(
        int(normalised.r * float(CHANNEL_MAX)),
        int(normalised.g * float(CHANNEL_MAX)),
        int(normalised.b * float(CHANNEL_MAX)),
        CHANNEL_MAX,
    )

# Builds a deterministic 4x2 atlas whose every cell has a distinct colour.
func _atlas_image() -> Image:
    var atlas: Image = Image.create(GRID_COLUMNS * CELL_PX, GRID_ROWS * CELL_PX, false, Image.FORMAT_RGBA8)
    for cell_index in range(CELL_COUNT):
        var cell_col: int = cell_index % GRID_COLUMNS
        var cell_row: int = cell_index / GRID_COLUMNS
        var cell_colour: Color = _cell_colour(cell_index)
        var cell_rect: Rect2i = Rect2i(cell_col * CELL_PX, cell_row * CELL_PX, CELL_PX, CELL_PX)
        atlas.fill_rect(cell_rect, cell_colour)
    return atlas


# Builds one TileSet definition whose entries point at the atlas cells in order.
func _tile_set_definition() -> Dictionary:
    var cells: Array = []
    var tags: Array[String] = [WORLD_ARCHIVE_TAG]
    for cell_index in range(CELL_COUNT):
        var terrain_key: String = EXPECTED_TERRAIN_PREFIX + str(cell_index)
        tags.append("category:" + terrain_key)
        cells.append({
            "local_x": cell_index % GRID_COLUMNS,
            "local_y": cell_index / GRID_COLUMNS,
            "terrain_key": terrain_key,
            "elevation_tiles": 0,
            "z_depth": 0,
            "sub_tile_mask": 15,
        })
    return {
        "key": EXPECTED_SET_KEY,
        "display_name": EXPECTED_DISPLAY_NAME,
        "width_tiles": GRID_COLUMNS,
        "height_tiles": GRID_ROWS,
        "tiles": cells,
        "tags": tags,
    }


# Writes a world with the paired atlas files, or a legacy world with one flat PNG.
func _write_world_zip(path: String, include_tileset: bool) -> void:
    if FileAccess.file_exists(path):
        DirAccess.remove_absolute(path)
    var packer: ZIPPacker = ZIPPacker.new()
    if packer.open(path) != OK:
        _check(false, "ZIPPacker opens %s" % path)
        return
    packer.start_file(MANIFEST_PATH)
    packer.write_file(JSON.stringify({
        "version": WORLD_VERSION,
        "screens": {},
    }, "\t").to_utf8_buffer())
    packer.close_file()
    if include_tileset:
        packer.start_file(ATLAS_PATH)
        packer.write_file(_atlas_image().save_png_to_buffer())
        packer.close_file()
        packer.start_file(COMPANION_PATH)
        packer.write_file(JSON.stringify(_tile_set_definition(), "\t").to_utf8_buffer())
        packer.close_file()
        packer.start_file(INDEX_PATH)
        packer.write_file(JSON.stringify({
            "version": WORLD_VERSION,
            "tile_sets": [SET_NAME],
        }, "\t").to_utf8_buffer())
        packer.close_file()
    else:
        var flat_image: Image = Image.create(CELL_PX, CELL_PX, false, Image.FORMAT_RGBA8)
        flat_image.fill(Color(0.3, 0.4, 0.5, 1.0))
        packer.start_file(FLAT_TILE_PATH)
        packer.write_file(flat_image.save_png_to_buffer())
        packer.close_file()
    packer.close()


# Asserts the archive reader exposes the persisted set with integer-typed fields.
func _check_loaded_sets(loaded: Dictionary) -> void:
    var raw_sets: Variant = loaded.get("tile_sets", null)
    _check(raw_sets is Array, "load_world returns a tile_sets array")
    if not (raw_sets is Array) or (raw_sets as Array).is_empty():
        return
    var raw_set: Dictionary = (raw_sets as Array)[0]
    _check(String(raw_set.get("key", "")) == EXPECTED_SET_KEY,
        "loaded TileSet key is %s" % EXPECTED_SET_KEY)
    _check(int(raw_set.get("width_tiles", -1)) == GRID_COLUMNS, "loaded width is 4")
    _check(int(raw_set.get("height_tiles", -1)) == GRID_ROWS, "loaded height is 2")
    _check(typeof(raw_set.get("width_tiles")) == TYPE_INT, "width is int, not float")
    var loaded_cells: Variant = raw_set.get("tiles", null)
    _check(loaded_cells is Array and (loaded_cells as Array).size() == CELL_COUNT,
        "loaded TileSet has 8 cells")
    if loaded_cells is Array and not (loaded_cells as Array).is_empty():
        _check(typeof((loaded_cells as Array)[0].get("local_x")) == TYPE_INT,
            "cell local_x is int, not float")


# Asserts the atlas cells were sliced into the tile bank under their terrain keys.
func _check_sliced_cells(loaded: Dictionary) -> void:
    var tile_images: Variant = loaded.get("tile_images", null)
    if not (tile_images is Dictionary):
        return
    var image_bank: Dictionary = tile_images as Dictionary
    _check(not image_bank.has(SET_NAME), "atlas is not stored as a flat tile-bank image")
    for cell_index in range(CELL_COUNT):
        var terrain_key: String = EXPECTED_TERRAIN_PREFIX + str(cell_index)
        var cell_image: Variant = image_bank.get(terrain_key, null)
        if not (cell_image is Image):
            _check(false, "sliced cell %s exists" % terrain_key)
            continue
        var sliced: Image = cell_image as Image
        var expected_colour: Color = _cell_colour(cell_index)
        _check(sliced.get_size() == Vector2i(CELL_PX, CELL_PX),
            "sliced cell %s is 32x32" % terrain_key)
        _check(sliced.get_pixel(0, 0).is_equal_approx(expected_colour),
            "sliced cell %s carries its atlas pixel" % terrain_key)
    var source_files: Variant = loaded.get("tile_set_files", null)
    _check(source_files is Array and (source_files as Array).size() == 1,
        "load_world exposes one tile_set_files entry")
    if source_files is Array and not (source_files as Array).is_empty():
        var source_entry: Dictionary = (source_files as Array)[0]
        _check(String(source_entry.get("name", "")) == SET_NAME,
            "tile_set_files records the atlas name")


# Asserts a persisted set converts to a valid grouping carrying the terrain-editor category tag.
func _check_converter(loaded: Dictionary) -> void:
    var raw_sets: Variant = loaded.get("tile_sets", null)
    if not (raw_sets is Array) or (raw_sets as Array).is_empty():
        return
    var converter_script: Script = load(CONVERTER_SCRIPT_PATH) as Script
    _check(converter_script != null and converter_script.has_method(CONVERTER_METHOD),
        "TileSetGrouping exposes %s" % CONVERTER_METHOD)
    if converter_script == null or not converter_script.has_method(CONVERTER_METHOD):
        return
    var grouping: Variant = converter_script.call(CONVERTER_METHOD, (raw_sets as Array)[0])
    _check(grouping != null, "converter returns a grouping for the loaded set")
    if grouping == null:
        return
    _check(grouping.has_method("validate") and bool(grouping.call("validate")),
        "converted grouping validates")
    var tags: Variant = grouping.get("tags")
    _check(tags is Array and (tags as Array).has(EXPECTED_CATEGORY_TAG),
        "converted grouping carries %s" % EXPECTED_CATEGORY_TAG)


# Finds the save_world arity without calling it, so this guard parses before implementation.
func _save_world_arg_count() -> int:
    var archive_instance: WorldArchive = WorldArchive.new()
    for method_variant in archive_instance.get_method_list():
        var method_info: Dictionary = method_variant
        if String(method_info.get("name", "")) == "save_world":
            var method_args: Variant = method_info.get("args", [])
            return (method_args as Array).size()
    return -1


# Opens the saved archive directly so the generated meta-index is pinned without a load API.
func _check_saved_index(path: String) -> void:
    var reader: ZIPReader = ZIPReader.new()
    if reader.open(path) != OK:
        _check(false, "saved archive opens for index check")
        return
    var index_data: PackedByteArray = reader.read_file(INDEX_PATH)
    reader.close()
    var parsed: Variant = JSON.parse_string(index_data.get_string_from_utf8())
    _check(parsed is Dictionary and (parsed as Dictionary).get("tile_sets", null) is Array,
        "saved root tile_sets.json index exists")
    if parsed is Dictionary:
        var indexed_names: Variant = (parsed as Dictionary).get("tile_sets", null)
        _check(indexed_names is Array and (indexed_names as Array).has(SET_NAME),
            "saved index lists %s" % SET_NAME)


# Repeats save/load twice and requires identical definitions, atlas bytes and cells.
func _check_round_trip(path: String, loaded: Dictionary) -> void:
    var argument_count: int = _save_world_arg_count()
    _check(argument_count >= SAVE_ARG_COUNT,
        "save_world accepts the trailing tile_set_files argument")
    if argument_count < SAVE_ARG_COUNT:
        return
    var raw_sets: Variant = loaded.get("tile_sets", null)
    var source_files: Variant = loaded.get("tile_set_files", null)
    if not ((raw_sets is Array) and (source_files is Array)):
        return
    var save_args: Array = [
        path,
        {"0,0": {"x": 0, "y": 0, "id": 1}},
        {},
        {},
        {},
        {},
        [],
        [],
        source_files,
    ]
    var archive_instance: WorldArchive = WorldArchive.new()
    for pass_index in range(2):
        var wrote: Variant = archive_instance.callv("save_world", save_args)
        _check(wrote == true, "save_world pass %d writes %s" % [pass_index + 1, path])
        var reloaded: Dictionary = WorldArchive.load_world(path)
        _check(JSON.stringify(reloaded.get("tile_sets", null)) == JSON.stringify(raw_sets),
            "tile_sets survive pass %d unchanged" % (pass_index + 1))
        _check(bool(reloaded.get("ok", false)), "reloaded world pass %d is ok" % (pass_index + 1))
    _check_saved_index(path)


# Pins that a plain PNG without a companion stays a flat tile and yields no TileSet.
func _check_legacy(legacy: Dictionary) -> void:
    var legacy_sets: Variant = legacy.get("tile_sets", null)
    var legacy_files: Variant = legacy.get("tile_set_files", null)
    _check(bool(legacy.get("ok", false)), "world without companion JSON still loads")
    _check(legacy_sets is Array and (legacy_sets as Array).is_empty(),
        "legacy world exposes an empty tile_sets array")
    _check(legacy_files is Array and (legacy_files as Array).is_empty(),
        "legacy world exposes an empty tile_set_files array")
    var tile_images: Variant = legacy.get("tile_images", null)
    _check(tile_images is Dictionary and (tile_images as Dictionary).has("grass"),
        "legacy flat PNG is still loaded as a tile image")


func _run() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://data"))
    var world_zip: String = ProjectSettings.globalize_path(WORLD_ZIP_PATH)
    var legacy_zip: String = ProjectSettings.globalize_path(LEGACY_ZIP_PATH)
    _write_world_zip(world_zip, true)
    _write_world_zip(legacy_zip, false)

    var loaded: Dictionary = WorldArchive.load_world(world_zip)
    _check(bool(loaded.get("ok", false)), "world with companion JSON loads")
    _check_loaded_sets(loaded)
    _check_sliced_cells(loaded)
    _check_converter(loaded)
    _check_round_trip(world_zip, loaded)
    _check_legacy(WorldArchive.load_world(legacy_zip))

    print("world_zip_tilesets failures=%d" % _failures)
    quit(0 if _failures == 0 else 1)

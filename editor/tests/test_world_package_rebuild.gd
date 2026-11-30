extends SceneTree
# RED-first guard for the world package model: the committed default package is the build
# source for a world zip, never a runtime fallback. All art is read from tracked files or
# built in memory; file work is single-threaded, and a race is not applicable. Back-to-back
# rebuild idempotency and a strict-isolation refusal are covered below.

const PACKAGE_DIR: String = "res://default_package"
const PACKAGE_INDEX: String = "res://default_package/tilesets.json"
const CELL_ART_DIR: String = "res://assets/tiles"
const SET_KEY: String = "slope_grass_30deg_4x2"
const GRID_WIDTH: int = 4
const GRID_HEIGHT: int = 2
const CELL_COUNT: int = 8
const CELL_PX: int = 32
const TILE_DIR: String = "tiles"
const TILE_SET_SUFFIX: String = ".tileset.json"
const TILE_SETS_INDEX: String = "tile_sets.json"
const WORLD_ARCHIVE_TAG: String = "world_archive"
const DEFAULT_ZIP: String = "user://data/test_master_default.zip"
const ISOLATED_ZIP: String = "user://data/test_master_isolated.zip"
const ALT_PACKAGE_DIR: String = "user://data/test_alt_package"
const ALT_ZIP: String = "user://data/test_master_alt.zip"

# Distinct per-cell colour so a swap of art is detectable by one pixel read.
const ALT_COLOR: Color = Color(0.05, 0.85, 0.25, 1.0)

var _failures: int = 0


func _initialize() -> void:
    _run.call_deferred()


func _check(condition: bool, description: String) -> void:
    if not condition:
        _failures += 1
        printerr("FAIL: " + description)


func _read_json(path: String) -> Variant:
    var file: FileAccess = FileAccess.open(path, FileAccess.READ)
    if file == null:
        return null
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    return parsed


# Reads the committed package index and asserts it declares the slope brush fully.
func _check_package_index() -> void:
    var parsed: Variant = _read_json(PACKAGE_INDEX)
    _check(parsed is Dictionary, "package index parses")
    if not (parsed is Dictionary):
        return
    var index: Dictionary = parsed as Dictionary
    _check(String(index.get("package", "")) == "default", "package index names the default package")
    var sets: Variant = index.get("tile_sets", null)
    _check(sets is Array and (sets as Array).size() == 1, "package index declares one tile set")
    if not (sets is Array) or (sets as Array).is_empty():
        return
    var definition: Dictionary = (sets as Array)[0]
    _check(String(definition.get("key", "")) == SET_KEY, "package set key is " + SET_KEY)
    _check(String(definition.get("display_name", "")) != "", "package set has a display name")
    _check(int(definition.get("width_tiles", 0)) == GRID_WIDTH, "package set is 4 tiles wide")
    _check(int(definition.get("height_tiles", 0)) == GRID_HEIGHT, "package set is 2 tiles tall")
    var tags: Variant = definition.get("tags", null)
    _check(tags is Array and (tags as Array).has(WORLD_ARCHIVE_TAG),
        "package set carries the placement palette tag")
    var cells: Variant = definition.get("tiles", null)
    _check(cells is Array and (cells as Array).size() == CELL_COUNT, "package set declares 8 cells")
    var atlas_path: String = PACKAGE_DIR.path_join(String(definition.get("atlas", "")))
    _check(FileAccess.file_exists(atlas_path), "package atlas exists at " + atlas_path)


# Compares each package cell against the committed per-cell PNG it must reproduce, so a
# mis-sliced or mis-ordered atlas is caught without opening Godot.
func _check_atlas_cells(definition: Dictionary) -> void:
    var atlas_path: String = PACKAGE_DIR.path_join(String(definition.get("atlas", "")))
    var atlas: Image = Image.load_from_file(ProjectSettings.globalize_path(atlas_path))
    _check(atlas != null, "package atlas loads as an image")
    if atlas == null:
        return
    _check(atlas.get_width() == GRID_WIDTH * CELL_PX and atlas.get_height() == GRID_HEIGHT * CELL_PX,
        "package atlas is %dx%d px" % [GRID_WIDTH * CELL_PX, GRID_HEIGHT * CELL_PX])
    for cell_variant in (definition.get("tiles", []) as Array):
        var cell: Dictionary = cell_variant
        var terrain_key: String = String(cell.get("terrain_key", ""))
        var art_path: String = CELL_ART_DIR.path_join(terrain_key + "_%dx%d.png" % [CELL_PX, CELL_PX])
        var art: Image = Image.load_from_file(ProjectSettings.globalize_path(art_path)) if FileAccess.file_exists(art_path) else null
        _check(art != null, "committed art exists for " + terrain_key)
        if art == null:
            continue
        var region: Rect2i = Rect2i(
            int(cell.get("local_x", 0)) * CELL_PX,
            int(cell.get("local_y", 0)) * CELL_PX,
            CELL_PX,
            CELL_PX,
        )
        _check(atlas.get_region(region).get_data() == art.get_data(),
            "package atlas cell reproduces the committed art of " + terrain_key)


# The reader must hand the zip writer entries the writer already understands: a name, an
# Image, and a definition with no package-only atlas field left in it.
func _check_package_reader(definition: Dictionary) -> void:
    var entries: Array = WorldArchive.fn_package_tile_set_files(PACKAGE_DIR)
    _check(entries.size() == 1, "package reader returns one tile set")
    if entries.is_empty():
        return
    var entry: Dictionary = entries[0]
    _check(String(entry.get("name", "")) == SET_KEY, "package reader names the set " + SET_KEY)
    _check(entry.get("image", null) is Image, "package reader resolves the atlas to an Image")
    var carried: Variant = entry.get("definition", null)
    _check(carried is Dictionary, "package reader carries the definition")
    if not (carried is Dictionary):
        return
    _check(not (carried as Dictionary).has("atlas"), "package reader strips the package-only atlas field")
    _check(String((carried as Dictionary).get("key", "")) == SET_KEY, "package reader keeps the set key")


# Strictness pin: the default package's art must NOT rescue a zip that references it without
# carrying its own copy, because a package belongs to exactly one world.
func _check_strict_isolation() -> void:
    var zip_path: String = ProjectSettings.globalize_path(ISOLATED_ZIP)
    var screens: Dictionary = {1: {
        "version": "0.3.0", "screen_id": 1,
        "tiles": [{"x": 0, "y": 0, "terrain": SET_KEY + "_r3", "sub_tile_mask": 15}],
    }}
    _check(WorldArchive.save_world(zip_path, {"0,0": {"x": 0, "y": 0, "id": 1}}, screens, {}),
        "isolation world is written")
    _check(not bool(WorldArchive.load_world(zip_path).get("ok", false)),
        "a zip referencing package art it does not carry is rejected")


# A rebuild must produce a self-contained world: the atlas pair, the index, and every cell
# available as a terrain key.
func _check_rebuild(zip_path: String, label: String) -> void:
    DirAccess.remove_absolute(zip_path)
    _check(WorldArchive.create_world_from_package(zip_path, PACKAGE_DIR),
        "rebuild writes a world zip (%s)" % label)
    var reader: ZIPReader = ZIPReader.new()
    if reader.open(zip_path) != OK:
        _check(false, "rebuilt world opens as a zip (%s)" % label)
        return
    var files: PackedStringArray = reader.get_files()
    reader.close()
    _check(files.has("%s/%s.png" % [TILE_DIR, SET_KEY]), "rebuilt world carries the atlas PNG (%s)" % label)
    _check(files.has("%s/%s%s" % [TILE_DIR, SET_KEY, TILE_SET_SUFFIX]),
        "rebuilt world carries the companion JSON (%s)" % label)
    _check(files.has(TILE_SETS_INDEX), "rebuilt world carries the tile_sets.json index (%s)" % label)
    var loaded: Dictionary = WorldArchive.load_world(zip_path)
    _check(bool(loaded.get("ok", false)), "rebuilt world loads (%s)" % label)
    var bank: Variant = loaded.get("tile_images", null)
    _check(bank is Dictionary and (bank as Dictionary).size() >= CELL_COUNT,
        "rebuilt world exposes every slope cell (%s)" % label)
    var definitions: Variant = loaded.get("tile_sets", null)
    _check(definitions is Array and (definitions as Array).size() == 1,
        "rebuilt world carries one tile set (%s)" % label)
    if definitions is Array and not (definitions as Array).is_empty():
        var tags: Variant = ((definitions as Array)[0] as Dictionary).get("tags", null)
        _check(tags is Array and (tags as Array).has(WORLD_ARCHIVE_TAG),
            "rebuilt set stays visible in the placement palette (%s)" % label)
        # Every sliced cell must reproduce its committed art, which is what pins the cell
        # ordering through the zip round trip.
        _check_rebuilt_cells((definitions as Array)[0] as Dictionary, bank, label)


# Compares each rebuilt cell against the committed PNG named by its own terrain key.
func _check_rebuilt_cells(definition: Dictionary, bank: Variant, label: String) -> void:
    if not (bank is Dictionary):
        return
    var tile_bank: Dictionary = bank as Dictionary
    for cell_variant in (definition.get("tiles", []) as Array):
        var terrain_key: String = String((cell_variant as Dictionary).get("terrain_key", ""))
        var art_path: String = CELL_ART_DIR.path_join(terrain_key + "_%dx%d.png" % [CELL_PX, CELL_PX])
        if not tile_bank.has(terrain_key) or not FileAccess.file_exists(art_path):
            _check(false, "rebuilt cell present for " + terrain_key + " (%s)" % label)
            continue
        var art: Image = Image.load_from_file(ProjectSettings.globalize_path(art_path))
        _check((tile_bank[terrain_key] as Image).get_data() == art.get_data(),
            "rebuilt cell reproduces the committed art of %s (%s)" % [terrain_key, label])


# Builds a rival package whose art is a flat distinct colour, so the rebuilt brushes prove
# they come from the package handed in rather than from anything committed.
func _write_alt_package() -> bool:
    var tile_dir: String = ALT_PACKAGE_DIR.path_join(TILE_DIR)
    DirAccess.make_dir_recursive_absolute(tile_dir)
    var atlas: Image = Image.create(GRID_WIDTH * CELL_PX, GRID_HEIGHT * CELL_PX, false, Image.FORMAT_RGBA8)
    atlas.fill(ALT_COLOR)
    if atlas.save_png(tile_dir.path_join(SET_KEY + ".png")) != OK:
        return false
    var source: Variant = _read_json(PACKAGE_INDEX)
    if not (source is Dictionary):
        return false
    var index: Dictionary = (source as Dictionary).duplicate(true)
    index["package"] = "rival"
    var definition: Dictionary = (index["tile_sets"] as Array)[0]
    definition["atlas"] = "%s/%s.png" % [TILE_DIR, SET_KEY]
    var file: FileAccess = FileAccess.open(ALT_PACKAGE_DIR.path_join("tilesets.json"), FileAccess.WRITE)
    if file == null:
        return false
    file.store_string(JSON.stringify(index, "\t"))
    file.close()
    return true


func _check_alt_package() -> void:
    _check(_write_alt_package(), "rival package is written")
    var zip_path: String = ProjectSettings.globalize_path(ALT_ZIP)
    DirAccess.remove_absolute(zip_path)
    _check(WorldArchive.create_world_from_package(zip_path, ALT_PACKAGE_DIR),
        "rebuild accepts a rival package directory")
    var loaded: Dictionary = WorldArchive.load_world(zip_path)
    _check(bool(loaded.get("ok", false)), "rival world loads")
    var bank: Variant = loaded.get("tile_images", null)
    _check(bank is Dictionary and (bank as Dictionary).has(SET_KEY + "_r0"),
        "rival world exposes its own slope cell")
    if bank is Dictionary and (bank as Dictionary).has(SET_KEY + "_r0"):
        var cell: Image = (bank as Dictionary)[SET_KEY + "_r0"]
        # Compared against the rival atlas as stored, because PNG quantizes the authored colour.
        var stored: Image = Image.load_from_file(ProjectSettings.globalize_path(
            ALT_PACKAGE_DIR.path_join("%s/%s.png" % [TILE_DIR, SET_KEY])))
        _check(stored != null and cell.get_pixel(CELL_PX / 2, CELL_PX / 2) == stored.get_pixel(CELL_PX / 2, CELL_PX / 2),
            "rival world brushes carry the rival package art")
    DirAccess.remove_absolute(zip_path)


# The boot path itself must recover: a pointer whose zip is gone rebuilds the world and
# loads it, so a deleted world.zip cannot leave the editor with zero screens and no brushes.
func _check_boot_rebuild() -> void:
    var pointer_dir: String = ProjectSettings.globalize_path("user://data/test_master_pointer")
    DirAccess.make_dir_recursive_absolute(pointer_dir)
    var missing_zip: String = pointer_dir.path_join("boot.zip")
    DirAccess.remove_absolute(missing_zip)
    var pointer: String = pointer_dir.path_join("world.json")
    var file: FileAccess = FileAccess.open(pointer, FileAccess.WRITE)
    if file == null:
        _check(false, "boot pointer is written")
        return
    file.store_string(JSON.stringify({"version": "0.2.0", "world": "boot.zip"}, "\t"))
    file.close()
    var store: ScreenStore = ScreenStore.new()
    _check(store.load_world(pointer), "boot load recovers a deleted world zip")
    _check(FileAccess.file_exists(missing_zip), "boot rebuild writes the zip back")
    _check(store.world_tile_sets.size() == 1, "recovered world exposes one tile set")
    _check(store.world_tile_images.size() >= CELL_COUNT, "recovered world exposes every slope cell")
    # A second boot over the already-rebuilt zip must stay a plain load, not a rebuild.
    var second: ScreenStore = ScreenStore.new()
    _check(second.load_world(pointer), "boot load succeeds back-to-back")
    _check(second.world_package_path == missing_zip, "second boot points at the rebuilt zip")
    DirAccess.remove_absolute(missing_zip)
    DirAccess.remove_absolute(pointer)


func _run() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://data"))
    var parsed: Variant = _read_json(PACKAGE_INDEX)
    if not (parsed is Dictionary) or ((parsed as Dictionary).get("tile_sets", []) as Array).is_empty():
        _check(false, "package index is readable before any other guard runs")
        _finish()
        return
    var definition: Dictionary = (((parsed as Dictionary)["tile_sets"]) as Array)[0]
    _check_package_index()
    _check_atlas_cells(definition)
    _check_package_reader(definition)
    _check_strict_isolation()
    var zip_path: String = ProjectSettings.globalize_path(DEFAULT_ZIP)
    _check_rebuild(zip_path, "first")
    _check_rebuild(zip_path, "repeat")
    _check_alt_package()
    _check_boot_rebuild()
    DirAccess.remove_absolute(zip_path)
    DirAccess.remove_absolute(ProjectSettings.globalize_path(ISOLATED_ZIP))
    _finish()


func _finish() -> void:
    print("test_world_package_rebuild failures=%d" % _failures)
    quit(0 if _failures == 0 else 1)

extends SceneTree
# RED-first guard for #263: a slope terrain key backed by a PNG must be collected by both
# editors and survive a world.zip save/reload. All images are constructed in-memory, so the
# test reads no untracked world.zip. File work is single-threaded; a race is not applicable.
# Back-to-back save/reload and a refused unbacked key are covered below.

const PLACEMENT_SCENE: String = "res://scenes/placement_editor.tscn"
const MAP_SCENE: String = "res://scenes/map_editor.tscn"
const SLOPE_KEY: String = "slope_grass_30deg_4x2_r0"
const UNKNOWN_KEY: String = "hotspring"
const WORLD_ZIP_PATH: String = "user://data/test_slope_world_zip.zip"
const BAD_ZIP_PATH: String = "user://data/test_slope_world_zip_bad.zip"
const CELL_PX: int = 32

var _failures: int = 0


func _initialize() -> void:
    _run.call_deferred()


func _check(condition: bool, description: String) -> void:
    if not condition:
        _failures += 1
        printerr("FAIL: " + description)


# Builds a distinct colour per key so a round trip proves the exact image survived.
func _image_for(key: String) -> Image:
    var image: Image = Image.create(CELL_PX, CELL_PX, false, Image.FORMAT_RGBA8)
    image.fill(Color(0.2, 0.4, 0.6, 1.0) if key == SLOPE_KEY else Color(0.9, 0.1, 0.1, 1.0))
    return image


# Builds one screen that references the given terrain keys at distinct cells.
func _screen_with(keys: Array) -> Dictionary:
    var cells: Array = []
    for tile_index in range(keys.size()):
        cells.append({
            "x": tile_index, "y": 0,
            "terrain": String(keys[tile_index]),
            "sub_tile_mask": 15,
        })
    return {"version": "0.3.0", "screen_id": 1, "tiles": cells}


func _manifest() -> Dictionary:
    return {"0,0": {"x": 0, "y": 0, "id": 1}}


# A PNG-backed slope key must pass both editors' save gate; an unbacked invented key must not.
func _check_collector(editor: Variant, label: String) -> void:
    editor._tile_images[SLOPE_KEY] = _image_for(SLOPE_KEY)
    var screens: Dictionary = {1: _screen_with([SLOPE_KEY, UNKNOWN_KEY])}
    var collected: Dictionary = editor._collect_world_tiles(screens)
    _check(collected.has(SLOPE_KEY), "%s collector carries the PNG-backed slope key" % label)
    _check(not collected.has(UNKNOWN_KEY), "%s collector drops the unbacked key" % label)


# Saves and reloads twice so a repeated save cannot silently drop the slope PNG.
func _check_round_trip(world_zip: String) -> void:
    var screens: Dictionary = {1: _screen_with([SLOPE_KEY])}
    var original: Image = _image_for(SLOPE_KEY)
    var tile_bank: Dictionary = {SLOPE_KEY: original}
    for pass_index in range(2):
        _check(WorldArchive.save_world(world_zip, _manifest(), screens, tile_bank),
            "save_world pass %d writes the slope world" % (pass_index + 1))
        var loaded: Dictionary = WorldArchive.load_world(world_zip)
        _check(bool(loaded.get("ok", false)), "world with PNG-backed slope key loads on pass %d" % (pass_index + 1))
        var bank: Variant = loaded.get("tile_images", null)
        _check(bank is Dictionary and (bank as Dictionary).has(SLOPE_KEY),
            "slope tile survives pass %d" % (pass_index + 1))
        if bank is Dictionary and (bank as Dictionary).has(SLOPE_KEY):
            var restored: Image = (bank as Dictionary)[SLOPE_KEY]
            _check(restored.get_pixel(0, 0).is_equal_approx(original.get_pixel(0, 0)),
                "slope pixels survive pass %d" % (pass_index + 1))
            tile_bank = bank as Dictionary


# An invented key without a PNG in the archive stays refused.
func _check_unbacked_rejected(bad_zip: String) -> void:
    var screens: Dictionary = {1: _screen_with([UNKNOWN_KEY])}
    _check(WorldArchive.save_world(bad_zip, _manifest(), screens, {}),
        "save_world writes the invented-key world")
    _check(not bool(WorldArchive.load_world(bad_zip).get("ok", false)),
        "invented key without a PNG is still rejected")


func _run() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://data"))
    var world_zip: String = ProjectSettings.globalize_path(WORLD_ZIP_PATH)
    var bad_zip: String = ProjectSettings.globalize_path(BAD_ZIP_PATH)
    var placement: Control = (load(PLACEMENT_SCENE) as PackedScene).instantiate()
    root.add_child(placement)
    var map_editor: Control = (load(MAP_SCENE) as PackedScene).instantiate()
    root.add_child(map_editor)
    _check_collector(placement, "Placement")
    _check_collector(map_editor, "Map")
    _check_round_trip(world_zip)
    _check_unbacked_rejected(bad_zip)
    DirAccess.remove_absolute(world_zip)
    DirAccess.remove_absolute(bad_zip)
    _finish()


func _finish() -> void:
    print("test_slope_world_zip failures=%d" % _failures)
    quit(0 if _failures == 0 else 1)

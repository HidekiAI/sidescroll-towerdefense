class_name WorldArchive
extends RefCounted

const WORLD_VERSION := "0.3.0"
const WORLD_EXT := ".zip"

# Canonical gameplay terrain types a world is allowed to reference.
# A world may override the *visuals* of these (tiles/{key}.png) but never
# introduce a new gameplay type. User-authored decorative tile art is
# allowed under the "stamp_" key prefix.
const CANONICAL_TERRAIN: PackedStringArray = [
    "air", "grass", "dirt", "stone", "wall", "water", "lava",
    "hill_up", "hill_down",
    "slope_up_0", "slope_up_1", "slope_up_2", "slope_up_3", "slope_up_4", "slope_up_5", "slope_up_6",
]

const MANIFEST_PATH := "manifest.json"
const SCREEN_DIR := "screens"
const TILE_DIR := "tiles"
const ENTITY_OVERRIDE_DIR := "entity_overrides"
const TERRAIN_OVERRIDES_PATH := "terrain_overrides.json"
const WORLD_ENTITY_DEFS_PATH := "entity_defs.json"
const LAYERS_PATH := "layers.json"
const TILE_SET_SUFFIX := ".tileset.json"
const TILE_SETS_INDEX_PATH := "tile_sets.json"

static func is_world_path(path: String) -> bool:
    return path.ends_with(WORLD_EXT)

# Given a path (a .zip world, or a world.json pointer that references one),
# return the world .zip path to actually load, or "" if it resolves to nothing.
# Both editors' import/bootstrap use this so a pointer file loads the real world.
static func resolve_world_pointer(path: String) -> String:
    if path.is_empty() or not FileAccess.file_exists(path):
        return ""
    if is_world_path(path):
        return path
    var f := FileAccess.open(path, FileAccess.READ)
    if not f:
        return ""
    var parsed = JSON.parse_string(f.get_as_text())
    f.close()
    if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("world") or not parsed["world"] is String:
        return ""
    var pkg: String = parsed["world"]
    if not pkg.begins_with("/") and not pkg.begins_with("res://"):
        pkg = path.get_base_dir().path_join(pkg)
    if FileAccess.file_exists(pkg):
        return pkg
    return ""

# A world may carry its own PNG for a key (tiles/{key}.png); that PNG is the authority
# for allowing the key, so caller-supplied tile_images are checked before the canonical list.
static func is_allowed_terrain_key(key: String, tile_images: Dictionary = {}) -> bool:
    if key.is_empty():
        return false
    if key.begins_with("stamp_") or tile_images.has(key):
        return true
    return CANONICAL_TERRAIN.has(key)

static func png_bytes(img: Image) -> PackedByteArray:
    if img == null:
        return PackedByteArray()
    return img.save_png_to_buffer()

static func normalize_rgba8(img: Image) -> Image:
    if img == null or img.get_format() == Image.FORMAT_RGBA8:
        return img
    img.convert(Image.FORMAT_RGBA8)
    return img

static func png_to_image(data: PackedByteArray) -> Image:
    if data.is_empty():
        return null
    var img := Image.new()
    if img.load_png_from_buffer(data) != OK:
        return null
    return normalize_rgba8(img)

# Writes each atlas PNG with its same-named .tileset.json companion, then a root index
# listing the set names. An empty list emits none of them, so legacy worlds stay byte-stable.
static func fn_write_tile_set_files(packer: ZIPPacker, tile_set_files: Array) -> void:
    var set_names: Array = []
    for entry_variant in tile_set_files:
        var entry: Dictionary = entry_variant
        var set_name: String = str(entry.get("name", ""))
        # A name is the whole identity of the pair, so reject anything that could escape tiles/.
        if set_name.is_empty() or set_name.contains("/") or set_name.contains(".."):
            push_error("World TileSet rejected, unsafe name: '%s'" % set_name)
            continue
        var atlas: Image = entry.get("image", null)
        var definition: Variant = entry.get("definition", null)
        # Both halves of the pair are required: a definition alone cannot render a thumbnail.
        if atlas == null or not (definition is Dictionary):
            push_error("World TileSet rejected, incomplete pair: '%s'" % set_name)
            continue
        packer.start_file("%s/%s.png" % [TILE_DIR, set_name])
        packer.write_file(png_bytes(atlas))
        packer.close_file()
        packer.start_file("%s/%s%s" % [TILE_DIR, set_name, TILE_SET_SUFFIX])
        packer.write_file(JSON.stringify(definition, "\t").to_utf8_buffer())
        packer.close_file()
        set_names.append(set_name)
    if not set_names.is_empty():
        packer.start_file(TILE_SETS_INDEX_PATH)
        packer.write_file(JSON.stringify({
            "version": WORLD_VERSION,
            "tile_sets": set_names,
        }, "\t").to_utf8_buffer())
        packer.close_file()
    print("[world] tile sets written=%d" % set_names.size())

# Saves a whole world (map = collection of screens) into a self-contained zip.
#   manifest: ScreenStore-compatible screens table: {"0,0": {x,y,id}, ...}
#   screens:  per-screen serialized dicts keyed by screen id: {1: {...}, 2: {...}}
#   tiles:    shared tile bank keyed by tile id: {"grass": Image, "stamp_5": Image, ...}
#   entity_overrides: optional overrides of default entity defs keyed by entity key
#   terrain_overrides: optional partial terrain patches keyed by terrain key (e.g. {"grass": {"color_hex": "#8a8a8a"}})
#   world_entity_defs: optional full entity definitions (override + new, e.g. [{"key": "steam_tank", ...}])
static func save_world(
    path: String,
    manifest: Dictionary,
    screens: Dictionary,
    tiles: Dictionary,
    entity_overrides: Dictionary = {},
    terrain_overrides: Dictionary = {},
    world_entity_defs: Array = [],
    layers: Array = [],
    tile_set_files: Array = [],
) -> bool:
    if FileAccess.file_exists(path):
        DirAccess.remove_absolute(path)
    var p := ZIPPacker.new()
    if p.open(path) != OK:
        return false
    p.start_file(MANIFEST_PATH)
    p.write_file(JSON.stringify({
        "version": WORLD_VERSION,
        "screens": manifest,
    }, "\t").to_utf8_buffer())
    p.close_file()
    for key in screens:
        p.start_file("%s/%d.json" % [SCREEN_DIR, int(key)])
        p.write_file(JSON.stringify(screens[key], "\t").to_utf8_buffer())
        p.close_file()
    for key in tiles:
        var img: Image = tiles[key]
        if img == null:
            continue
        p.start_file("%s/%s.png" % [TILE_DIR, key])
        p.write_file(png_bytes(img))
        p.close_file()
    for key in entity_overrides:
        p.start_file("%s/%s.json" % [ENTITY_OVERRIDE_DIR, key])
        p.write_file(JSON.stringify(entity_overrides[key], "\t").to_utf8_buffer())
        p.close_file()
    if not terrain_overrides.is_empty():
        p.start_file(TERRAIN_OVERRIDES_PATH)
        p.write_file(JSON.stringify({
            "version": WORLD_VERSION,
            "overrides": terrain_overrides,
        }, "\t").to_utf8_buffer())
        p.close_file()
    if not world_entity_defs.is_empty():
        p.start_file(WORLD_ENTITY_DEFS_PATH)
        p.write_file(JSON.stringify({
            "version": WORLD_VERSION,
            "entities": world_entity_defs,
        }, "\t").to_utf8_buffer())
        p.close_file()
    if not layers.is_empty():
        p.start_file(LAYERS_PATH)
        p.write_file(JSON.stringify({
            "version": WORLD_VERSION,
            "layers": layers,
        }, "\t").to_utf8_buffer())
        p.close_file()
    fn_write_tile_set_files(p, tile_set_files)
    p.close()
    return true

# Coerces the JSON numbers a companion carries into integers before grid math sees them.
static func fn_typed_tile_set(definition: Dictionary) -> Dictionary:
    if not (definition.has("key") and definition.has("display_name") and definition.has("tiles")):
        return {}
    var tiles_variant: Variant = definition.get("tiles", null)
    if not (tiles_variant is Array):
        return {}
    var typed: Dictionary = definition.duplicate(true)
    typed["width_tiles"] = int(typed.get("width_tiles", 0))
    typed["height_tiles"] = int(typed.get("height_tiles", 0))
    var typed_cells: Array = []
    for cell_variant in tiles_variant as Array:
        if not (cell_variant is Dictionary):
            continue
        var cell: Dictionary = cell_variant
        cell["local_x"] = int(cell.get("local_x", -1))
        cell["local_y"] = int(cell.get("local_y", -1))
        cell["elevation_tiles"] = int(cell.get("elevation_tiles", 0))
        cell["z_depth"] = int(cell.get("z_depth", 0))
        cell["sub_tile_mask"] = int(cell.get("sub_tile_mask", 15))
        typed_cells.append(cell)
    typed["tiles"] = typed_cells
    return typed

# Discovers every atlas/companion pair, slices its cells into the shared tile bank, and
# returns the raw definitions plus the source pairs needed to save the world again.
static func fn_load_tile_sets(reader: ZIPReader, files: PackedStringArray, tile_images: Dictionary) -> Dictionary:
    var raw_sets: Array = []
    var source_files: Array = []
    var atlas_paths: Array = []
    var rejected: int = 0
    for companion_path in files:
        if not (companion_path.begins_with(TILE_DIR + "/") and companion_path.ends_with(TILE_SET_SUFFIX)):
            continue
        var set_name: String = companion_path.trim_prefix(TILE_DIR + "/").trim_suffix(TILE_SET_SUFFIX)
        var atlas_path: String = "%s/%s.png" % [TILE_DIR, set_name]
        var image_bytes: PackedByteArray = reader.read_file(atlas_path)
        # The companion is authoritative; without its atlas the pair cannot render or save.
        if image_bytes.is_empty():
            rejected += 1
            push_error("World TileSet '%s' has no atlas at %s" % [set_name, atlas_path])
            continue
        var parsed: Variant = JSON.parse_string(reader.read_file(companion_path).get_string_from_utf8())
        if not (parsed is Dictionary):
            rejected += 1
            push_error("World TileSet '%s' has an invalid companion JSON" % set_name)
            continue
        var typed_definition: Dictionary = fn_typed_tile_set(parsed as Dictionary)
        if typed_definition.is_empty():
            rejected += 1
            push_error("World TileSet '%s' lacks key, display_name or tiles" % set_name)
            continue
        var atlas: Image = png_to_image(image_bytes)
        if atlas == null:
            rejected += 1
            push_error("World TileSet '%s' atlas is not a decodable PNG" % set_name)
            continue
        var grid_width: int = int(typed_definition["width_tiles"])
        var grid_height: int = int(typed_definition["height_tiles"])
        # Cell size is derived, never authored: a non-integer split is a malformed pair.
        if grid_width < 1 or grid_height < 1 or atlas.get_width() % grid_width != 0 or atlas.get_height() % grid_height != 0:
            rejected += 1
            push_error("World TileSet '%s' grid %dx%d does not divide atlas %dx%d" % [
                set_name, grid_width, grid_height, atlas.get_width(), atlas.get_height()])
            continue
        var cell_width_px: int = atlas.get_width() / grid_width
        var cell_height_px: int = atlas.get_height() / grid_height
        for cell_variant in typed_definition["tiles"]:
            var cell: Dictionary = cell_variant
            var terrain_key: String = str(cell.get("terrain_key", ""))
            if terrain_key.is_empty():
                continue
            var cell_region: Rect2i = Rect2i(
                int(cell["local_x"]) * cell_width_px,
                int(cell["local_y"]) * cell_height_px,
                cell_width_px,
                cell_height_px,
            )
            tile_images[terrain_key] = normalize_rgba8(atlas.get_region(cell_region))
        raw_sets.append(typed_definition)
        source_files.append({
            "name": set_name,
            "image": atlas,
            "definition": typed_definition,
        })
        atlas_paths.append(atlas_path)
    print("[world] tile sets discovered=%d rejected=%d" % [raw_sets.size(), rejected])
    return {
        "tile_sets": raw_sets,
        "tile_set_files": source_files,
        "atlas_paths": atlas_paths,
    }

# Loads a whole world zip into memory. Returns:
#   {"ok": true, "manifest": {...}, "screens": {id: {...}}, "tile_images": {key: Image}, "entity_overrides": {...}}
#   {"ok": false} on any failure.
static func load_world(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {"ok": false}
    var r := ZIPReader.new()
    if r.open(path) != OK:
        return {"ok": false}
    var manifest_data := r.read_file(MANIFEST_PATH)
    if manifest_data.is_empty():
        r.close()
        return {"ok": false}
    var parsed = JSON.parse_string(manifest_data.get_string_from_utf8())
    if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("screens"):
        r.close()
        return {"ok": false}
    var manifest: Dictionary = parsed["screens"]
    var screens: Dictionary = {}
    var tile_images: Dictionary = {}
    var entity_overrides: Dictionary = {}
    var terrain_overrides: Dictionary = {}
    var world_entity_defs: Array = []
    var layers: Array = []
    # TileSet pairs are resolved before the flat-tile loop so atlas PNGs are not
    # mistaken for ordinary tile-bank images.
    var tile_set_bundle: Dictionary = fn_load_tile_sets(r, r.get_files(), tile_images)
    var atlas_paths: Array = tile_set_bundle.get("atlas_paths", [])
    for f in r.get_files():
        if f.begins_with(SCREEN_DIR + "/") and f.ends_with(".json"):
            var id_str: String = f.trim_prefix(SCREEN_DIR + "/").trim_suffix(".json")
            var file_json = JSON.parse_string(r.read_file(f).get_string_from_utf8())
            if typeof(file_json) == TYPE_DICTIONARY:
                screens[int(id_str)] = file_json
        elif f.begins_with(TILE_DIR + "/") and f.ends_with(".png"):
            if atlas_paths.has(f):
                continue
            var key: String = f.trim_prefix(TILE_DIR + "/").trim_suffix(".png")
            var img := png_to_image(r.read_file(f))
            if img != null:
                tile_images[key] = img
        elif f.begins_with(ENTITY_OVERRIDE_DIR + "/") and f.ends_with(".json"):
            var key: String = f.trim_prefix(ENTITY_OVERRIDE_DIR + "/").trim_suffix(".json")
            var file_json = JSON.parse_string(r.read_file(f).get_string_from_utf8())
            if typeof(file_json) == TYPE_DICTIONARY:
                entity_overrides[key] = file_json
        elif f == TERRAIN_OVERRIDES_PATH:
            var file_json = JSON.parse_string(r.read_file(f).get_string_from_utf8())
            if typeof(file_json) == TYPE_DICTIONARY and file_json.has("overrides"):
                terrain_overrides = file_json["overrides"]
        elif f == WORLD_ENTITY_DEFS_PATH:
            var file_json = JSON.parse_string(r.read_file(f).get_string_from_utf8())
            if typeof(file_json) == TYPE_DICTIONARY and file_json.has("entities"):
                world_entity_defs = file_json["entities"]
        elif f == LAYERS_PATH:
            var file_json = JSON.parse_string(r.read_file(f).get_string_from_utf8())
            if typeof(file_json) == TYPE_DICTIONARY and file_json.has("layers"):
                layers = file_json["layers"]
    r.close()
    # Validate per-doc rule: a world may reference canonical terrain, stamp_* art, or
    # any key it carries a PNG for. An unbacked invented type (e.g. "hotspring") is
    # still rejected, so a PNG inside the archive is the only new-key authority.
    for id in screens:
        for t in screens[id].get("tiles", []):
            var key: String = t.get("terrain", "")
            if key == "" or key == "air":
                continue
            if not is_allowed_terrain_key(key, tile_images):
                push_error("World rejected: illegal terrain key '%s' in screen %d" % [key, id])
                return {"ok": false}
    return {
        "ok": true,
        "manifest": manifest,
        "screens": screens,
        "tile_images": tile_images,
        "entity_overrides": entity_overrides,
        "terrain_overrides": terrain_overrides,
        "world_entity_defs": world_entity_defs,
        "layers": layers,
        "tile_sets": tile_set_bundle.get("tile_sets", []),
        "tile_set_files": tile_set_bundle.get("tile_set_files", []),
    }
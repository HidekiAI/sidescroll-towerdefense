extends Control

const USER_DATA_DIR := "user://data"
const DEFAULT_WORLD_PATH := "user://data/world.json"
const DEFAULT_WORLD_FILE := "world.zip"
const KEY_WORLD_FILE_NAME := "defaults.world_file_name"
const KEY_WORLD_JSON_PATH := "defaults.world_json_path"
const KEY_FILE_DIALOG_DIR := "defaults.file_dialog_dir"

var _world_json_path := DEFAULT_WORLD_PATH

var current_tab := 0
var is_dirty := false
var project_path := ""
var _bridge: Node
var _grid_config: Dictionary = {}
var screen_store: ScreenStore
var _framework_terrains: Array[Dictionary] = []
var _framework_entities: Array[Dictionary] = []
var _terrain_overrides: Dictionary = {}
var _world_entity_defs: Array = []
var _saved_slope_key: String = ""
var _saved_slope_flip_h: bool = false

var tabs: TabContainer
var terrain_editor: Node
var entity_editor: Node
var map_editor: Node
var placement_editor: Node
var simulator: Node
# The Simulator tab is a plain Control wrapping `world_view.tscn` (main.tscn:826), so the camera
# controls live one node below the tab root. Separate field because the tab root has no script.
var simulator_world_view: Node

const TAB_NAMES: Array[String] = [
	"tile", "entity", "map", "placement", "simulator",
]
const TAB_LABELS: Array[String] = [
	"Tile Types", "Entity Types", "Map Editor", "Placement Editor", "Simulator",
]

func get_current_tab_name() -> String:
	return TAB_NAMES[current_tab]

func log(msg: String) -> void:
	print("[%s] %s" % [get_current_tab_name(), msg])

func log_error(msg: String) -> void:
	push_error("[%s] %s" % [get_current_tab_name(), msg])

func log_warning(msg: String) -> void:
	push_warning("[%s] %s" % [get_current_tab_name(), msg])

func _ready() -> void:
	# Quit is handled manually (dirty-save prompt on WM_CLOSE_REQUEST); the
	# engine's default auto-accept would quit even while the dialog awaits (#60).
	get_tree().auto_accept_quit = false
	tabs = $TabContainer
	terrain_editor = tabs.get_child(0)
	entity_editor = tabs.get_child(1)
	map_editor = tabs.get_child(2)
	placement_editor = tabs.get_child(3)
	simulator = tabs.get_child(4)
	simulator_world_view = simulator.get_node_or_null("WorldView")
	_load_bridge()
	_init_config_db()
	_seed_config_defaults()
	_world_json_path = get_world_json_path()
	_load_grid_config()
	_load_framework_defaults()
	tabs.tab_changed.connect(_on_tab_changed)
	_wire_editors()
	_auto_load_last_map()
	_start_grpc_server_if_enabled()

# #64 Phase 2: expose SwitchTab/CaptureScreenshot over gRPC via the Rust bridge.
# Enables external test runners (CI scripts, LLM agents) to drive the editor.
# The gRPC server runs on a background tokio thread; commands are drained by
# `_bridge.poll_grpc_commands()` in `_process` on the Godot main thread.
#
# Port is configurable. Capturing screenshots requires a real display server
# (headless returns an explicit error), but tab switching works in any mode.
const GRPC_ENABLED := true
const GRPC_PORT := 50051

func _start_grpc_server_if_enabled() -> void:
	if not GRPC_ENABLED:
		return
	if not _bridge or not _bridge.has_method("set_tab_container"):
		return
	_bridge.set_tab_container(tabs)
	if _bridge.has_method("start_grpc_server"):
		var res: Variant = _bridge.start_grpc_server(GRPC_PORT)
		print("[grpc] start_grpc_server(", GRPC_PORT, ") -> ", res)

func _process(_delta: float) -> void:
	if _bridge and _bridge.has_method("poll_grpc_commands"):
		var handled: int = _bridge.poll_grpc_commands()
		if handled > 0:
			print("[grpc] handled ", handled, " command(s) this frame")

func _load_bridge() -> void:
	if ClassDB.class_exists("SstdBridge"):
		_bridge = ClassDB.instantiate("SstdBridge")
		add_child(_bridge)
	else:
		push_error("GDExtension not found — SstdBridge class unavailable")
		assert(false, "GDExtension bridge is required")

func _init_config_db() -> void:
	var config_dir := user_data_dir().path_join("config")
	DirAccess.make_dir_recursive_absolute(config_dir)
	var db_path := config_dir.path_join("sstd_config.sqlite3")
	var result: Variant = _bridge.init_config_db(db_path)
	var parsed = JSON.parse_string(result)
	assert(parsed != null and parsed.get("ok", false), "Failed to init config DB: " + str(parsed))

# Per-user writable base for all runtime writes (`res://` stays read-only so a
# packaged build works). First call creates the directory.
func user_data_dir() -> String:
	var abs := ProjectSettings.globalize_path(USER_DATA_DIR)
	DirAccess.make_dir_recursive_absolute(abs)
	return abs

func _get_config_or(key: String, fallback: String) -> String:
	if _bridge and _bridge.has_method("get_config_value"):
		var value: Variant = _bridge.get_config_value(key)
		if value != null and value != "":
			return str(value)
	return fallback

func _seed_config_defaults() -> void:
	for key in [KEY_WORLD_FILE_NAME, KEY_WORLD_JSON_PATH, KEY_FILE_DIALOG_DIR]:
		if _get_config_or(key, "") == "":
			var value: String = DEFAULT_WORLD_FILE if key == KEY_WORLD_FILE_NAME \
					else DEFAULT_WORLD_PATH if key == KEY_WORLD_JSON_PATH else ""
			if _bridge and _bridge.has_method("set_config_value"):
				_bridge.set_config_value(key, value)
				print("[main] seeded config %s = %s" % [key, value])

func get_default_world_file() -> String:
	return _get_config_or(KEY_WORLD_FILE_NAME, DEFAULT_WORLD_FILE)

func get_world_json_path() -> String:
	return _get_config_or(KEY_WORLD_JSON_PATH, DEFAULT_WORLD_PATH)

func get_file_dialog_dir() -> String:
	return _get_config_or(KEY_FILE_DIALOG_DIR, "")

func _load_grid_config() -> void:
	assert(_bridge != null and _bridge.has_method("get_grid_config"), "Bridge must be loaded before grid config")
	var json: Variant = _bridge.get_grid_config()
	var parsed = JSON.parse_string(json)
	assert(parsed != null and typeof(parsed) == TYPE_DICTIONARY, "Failed to parse grid config from bridge")
	_grid_config = parsed

func _load_framework_defaults() -> void:
	var terrain_path := "res://default_package/terrain_types.json"
	var entity_path := "res://default_package/entity_defs.json"
	var tf := FileAccess.open(terrain_path, FileAccess.READ)
	if tf:
		var parsed = JSON.parse_string(tf.get_as_text())
		tf.close()
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("tiles"):
			_framework_terrains.clear()
			for item in parsed["tiles"]:
				_framework_terrains.append(item as Dictionary)
			print("[main] Loaded %d framework terrain types from %s" % [_framework_terrains.size(), terrain_path])
		else:
			push_warning("Failed to parse " + terrain_path)
	else:
		push_warning("Framework terrain_types.json not found at " + terrain_path)
	var ef := FileAccess.open(entity_path, FileAccess.READ)
	if ef:
		var parsed = JSON.parse_string(ef.get_as_text())
		ef.close()
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("entities"):
			_framework_entities.clear()
			for item in parsed["entities"]:
				_framework_entities.append(item as Dictionary)
			print("[main] Loaded %d framework entity defs from %s" % [_framework_entities.size(), entity_path])
		else:
			push_warning("Failed to parse " + entity_path)
	else:
		push_warning("Framework entity_defs.json not found at " + entity_path)

func on_world_loaded(data: Dictionary) -> void:
	_terrain_overrides = data.get("terrain_overrides", {})
	_world_entity_defs = data.get("world_entity_defs", [])
	if terrain_editor and not _framework_terrains.is_empty():
		terrain_editor.set_framework_terrains(_framework_terrains)
		if not _terrain_overrides.is_empty():
			terrain_editor.apply_terrain_overrides(_terrain_overrides)
	if entity_editor and not _framework_entities.is_empty():
		entity_editor.set_framework_entities(_framework_entities)
		if not _world_entity_defs.is_empty():
			entity_editor.apply_world_entity_defs(_world_entity_defs)
	if simulator_world_view != null and simulator_world_view.has_method("refresh_ground"):
		# The Simulator's ground table is derived from the ScreenStore, so it is rebuilt whenever a
		# world replaces the store's contents. Boot auto-load is the case that needs it: the store was
		# handed over empty while `_wire_editors` ran, and only got its screens afterwards.
		simulator_world_view.refresh_ground()
	# Keep the Placement tab's slope brushes in sync with the world's TileSets.
	# Populate map_editor's tile set groupings from world data so they reach the palette.
	if map_editor and map_editor.has_method("restore_world_tile_sets"):
		map_editor.restore_world_tile_sets(
			data.get("tile_sets", []) as Array,
			data.get("tile_set_files", []) as Array
		)
	refresh_placement_palette()
	print("[main] World loaded: %d terrain overrides, %d world entity defs, avatar at %s" % [
		_terrain_overrides.size(), _world_entity_defs.size(),
		str(simulator_world_view.get_avatar_position())
			if simulator_world_view != null and simulator_world_view.has_method("get_avatar_position")
			else "unavailable"])

# Rebuilds the Placement tab's palette from the Map editor's current tile set groupings.
func refresh_placement_palette() -> void:
	if placement_editor and placement_editor.has_method("set_tile_set_groupings"):
		placement_editor.set_tile_set_groupings(map_editor._tile_set_groupings)
		placement_editor._refresh_palette()

func get_terrain_overrides_for_save() -> Dictionary:
	if terrain_editor and terrain_editor.has_method("collect_terrain_overrides"):
		return terrain_editor.collect_terrain_overrides()
	return {}

func get_world_entity_defs_for_save() -> Array:
	if entity_editor and entity_editor.has_method("collect_world_entity_defs"):
		return entity_editor.collect_world_entity_defs()
	return []

func inject_simulator_hills(store: ScreenStore) -> void:
	if store == null:
		return
	if store.is_occupied(1, 0) or store.is_occupied(2, 0):
		return  # boot world already has these screens; do not clobber
	var max_w: int = int(_grid_config.get("max_tiles_per_screen_x", 60))
	var max_h: int = int(_grid_config.get("max_tiles_per_screen_y", 33))
	var ground_row: int = max_h - 2  # ground line: row 31 on a 33-row screen
	var tile_h: int = int(_grid_config.get("tile_height_in_pixels", 32))

	# Screen 2 at position (1, 0): 7x4 slope set at left edge (columns 0-6).
	var key2: String = "1,0"
	store.screens[key2] = {"x": 1, "y": 0, "id": 2, "file": ""}
	var tiles2: Array = []
	for i in range(max_w):
		if i < 7:
			# 7x4 slope: rise 4 tiles over 7 columns, using integer steps.
			# y = ground_row - int(4*i/7) gives: i=0→0, i=1→0, i=2→1, i=3→1, i=4→2, i=5→2, i=6→3
			var y: int = ground_row - int(4 * i / 7)
			tiles2.append({"x": i, "y": y, "terrain": "slope_up_" + str(i)})
		else:
			tiles2.append({"x": i, "y": ground_row, "terrain": "dirt"})
	store.cache[key2] = {"tiles": tiles2}

	# Screen 3 at position (2, 0): jump-hill — a 4:7 slope set at local columns 14-20,
	# rising 4 tiles over 7 columns, flush to flat ground at both edges.
	var key3: String = "2,0"
	store.screens[key3] = {"x": 2, "y": 0, "id": 3, "file": ""}
	var tiles3: Array = []
	for i in range(max_w):
		if i >= 14 and i < 21:
			# 4:7 slope set, col offset 0..6 within the set.
			var col: int = i - 14
			var slope_key: String = "slope_up_" + str(col)
			tiles3.append({"x": i, "y": ground_row - int(4 * col / 7), "terrain": slope_key})
		else:
			tiles3.append({"x": i, "y": ground_row, "terrain": "dirt"})
	store.cache[key3] = {"tiles": tiles3}

# #126 step 7: build the terrain-key -> solid_mask map from the framework terrain types the
# editor already loaded and hand it to the simulator's world view before the ground profile
# builder reads masks by key. A terrain without a solid_mask stays absent so the profile
# builder keeps its documented whole-tile fallback.
#
func _inject_terrain_masks() -> void:
	if simulator_world_view == null or terrain_editor == null:
		return
	if not simulator_world_view.has_method("set_terrain_masks"):
		return
	var terrain_masks: Dictionary = {}
	for terrain_type in terrain_editor.get_terrain_types():
		var terrain_key: String = String(terrain_type.get("key", ""))
		if terrain_key == "" or not terrain_type.has("solid_mask"):
			continue
		terrain_masks[terrain_key] = PackedByteArray(terrain_type["solid_mask"])
	simulator_world_view.set_terrain_masks(terrain_masks)

func _wire_editors() -> void:
	screen_store = ScreenStore.new()
	screen_store.load_world(_world_json_path)
	# #122: inject visible hill terrain into the simulator so hills are verifiable.
	# Boot loads an empty manifest (zero screens), so add hills directly.
	inject_simulator_hills(screen_store)
	for ed in [terrain_editor, entity_editor, map_editor, placement_editor, simulator]:
		if ed.has_method("set_bridge"):
			ed.set_bridge(_bridge)
		if ed.has_method("set_grid_config"):
			ed.set_grid_config(_grid_config)
		if ed.has_method("set_main_reference"):
			ed.set_main_reference(self)
		if ed.has_method("set_screen_store"):
			ed.set_screen_store(screen_store)
	if terrain_editor and not _framework_terrains.is_empty():
		terrain_editor.set_framework_terrains(_framework_terrains)
	if entity_editor and not _framework_entities.is_empty():
		entity_editor.set_framework_entities(_framework_entities)
	# The Simulator tab root has no script, so the camera controls on the WorldView child are wired
	# here. Only these two: the bridge reaches WorldView through the loader's own default, and
	# wiring it from here would change what the backdrop renders, which #119 does not ask for.
	if simulator_world_view != null:
		if simulator_world_view.has_method("set_grid_config"):
			simulator_world_view.set_grid_config(_grid_config)
		# #122: the Simulator is the only place the avatar walks, so it is the only view that
		# follows it. The other WorldView users keep the user-driven camera (#119/#120).
		if simulator_world_view.has_method("set_camera_follow"):
			simulator_world_view.set_camera_follow(true)
		if simulator_world_view.has_method("set_screen_store"):
			simulator_world_view.set_screen_store(screen_store)
		# #126: the ground profile reads tile masks by terrain key; inject them before the
		# walker starts stepping. The helper guards on null so this is safe on every path.
		_inject_terrain_masks()
		if simulator_world_view.has_method("set_bridge_obj") and _bridge != null:
			simulator_world_view.set_bridge_obj(_bridge)
		elif simulator_world_view.has_method("try_get_bridge"):
			simulator_world_view.try_get_bridge()

func _sync_tile_set_categories_to_db() -> void:
	if not _bridge or not _bridge.has_method("set_tile_set_category"):
		return
	for ts in map_editor._tile_set_groupings:
		for tag in ts.tags:
			if tag.begins_with("category:"):
				var terrain_key: String = tag.trim_prefix("category:")
				_bridge.set_tile_set_category(ts.key, terrain_key)

func _save_last_map_path(path: String) -> void:
	if _bridge and _bridge.has_method("set_config_value"):
		_bridge.set_config_value("last_map_path", path)

func _get_last_map_path() -> String:
	if _bridge and _bridge.has_method("get_config_value"):
		return _bridge.get_config_value("last_map_path") as String
	return ""

func _auto_load_last_map() -> void:
	var path := _get_last_map_path()
	if path.is_empty():
		print("[main] No last map recorded — editor starts fresh")
		return
	if path.begins_with("res://"):
		path = ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(path):
		print("[main] Last map no longer exists, skipping: " + path)
		return
	map_editor._on_import_file(path)
	print("[main] Auto-loaded last map: " + path)
	print("[main] world_package_path=%s screens=%d" % [screen_store.world_package_path if screen_store else "", screen_store.screens.size() if screen_store else 0])

func _on_tab_changed(tab: int) -> void:
	var tab_was: int = current_tab
	current_tab = tab
	print("[%s] Switched to tab" % get_current_tab_name())

	# Save slope selection state when leaving Placement tab
	if tab_was == 3 and placement_editor != null:
		_saved_slope_key = String(placement_editor._selected_slope_key)
		_saved_slope_flip_h = bool(placement_editor._selected_slope_flip_h)

	if tab == 0:
		terrain_editor.set_tile_set_groupings(map_editor._tile_set_groupings)
		_sync_tile_set_categories_to_db()
	if tab == 2:
		placement_editor.cache_current_screen()
		map_editor.set_terrain_types(terrain_editor.get_terrain_types())
		map_editor.set_tile_bank(placement_editor.get_tile_bank())
		# Terrain stamped by a Placement slope brush must be the Map tab's grid too.
		var placement_grid_data: Dictionary = placement_editor.get_tile_grid()
		map_editor.set_tile_grid(placement_grid_data["tiles"], placement_grid_data["tile_data"])
		if map_editor.tile_grid:
			map_editor.tile_grid.set_terrain_types(terrain_editor.get_terrain_types())
	if tab == 3:
		map_editor.cache_current_screen()
		placement_editor.set_terrain_types(terrain_editor.get_terrain_types())
		placement_editor.set_entity_defs(entity_editor.get_entity_defs())
		placement_editor.set_tile_bank(map_editor.get_tile_bank())
		placement_editor.set_tile_set_groupings(map_editor._tile_set_groupings)
		# Restore slope selection before refreshing palette so internal state is correct.
		if _saved_slope_key != "":
			placement_editor._selected_slope_key = _saved_slope_key
			placement_editor._selected_slope_flip_h = _saved_slope_flip_h
		placement_editor._refresh_palette()
		# After palette rebuild, re-select the matching brush in the UI.
		if _saved_slope_key != "":
			placement_editor._select_slope_brush(_saved_slope_key, _saved_slope_flip_h)
		placement_editor._screen_id = map_editor._screen_id
		placement_editor.screen_spin.set_value_no_signal(placement_editor._screen_id)
		placement_editor._sync_position_from_id()
		if placement_editor._store and placement_editor._store.is_occupied(
				placement_editor._screen_pos.x, placement_editor._screen_pos.y):
			placement_editor._restore_screen()
		else:
			var grid: Dictionary = map_editor.get_tile_grid()
			placement_editor.set_tile_grid(grid["tiles"], grid["tile_data"])
		placement_editor._update_hud()
	if tab == 4 and simulator_world_view != null:
		# Start and Jump are one rule: entering the tab centres on the active screen. The Simulator
		# performs no add / delete / move / clone, so "active" is whichever editor was just on
		# screen -- Placement's pick when coming from Placement, Map's otherwise. Read, not copied:
		# writing Placement's id back into map_editor would change what the Map tab shows.
		# The rebuild comes first: a hole painted in the Map tab reaches the stepper only through
		# the ground table, and the jump below rebuilds nothing.
		if simulator_world_view.has_method("refresh_ground"):
			simulator_world_view.refresh_ground()
		var active_screen_id: int = map_editor._screen_id
		if tab_was == 3:
			active_screen_id = placement_editor._screen_id
		if simulator_world_view.has_method("center_on_screen"):
			simulator_world_view.center_on_screen(active_screen_id)
		# The camera jump above is pinned by #119/#120, so the avatar has to come to it: entering
		# the tab starts the walk on the screen the other tabs were on, or the tab opens on a view
		# with no avatar in it.
		if simulator_world_view.has_method("reset_walker_on_screen"):
			simulator_world_view.reset_walker_on_screen(active_screen_id)

func new_project() -> void:
	if await _confirm_save_dirty() == 0:
		return
	pass

func open_project(path: String) -> void:
	if await _confirm_save_dirty() == 0:
		return
	pass

func save_project() -> void:
	pass

func save_project_as(path: String) -> void:
	pass

func navigate_to_tileset(tileset_key: String) -> void:
	tabs.current_tab = 2
	map_editor.select_tile_set(tileset_key)

func export_json(path: String) -> void:
	pass

func import_json(path: String) -> void:
	pass

func mark_dirty() -> void:
	is_dirty = true

func clear_dirty() -> void:
	is_dirty = false

# Save/Discard/Cancel prompt for dirty state (#60). Returns 2=save-then-proceed,
# 1=discard-and-proceed, 0=cancel. Non-dirty callers skip the prompt and get 1.
# Modal (awaited): safe to call from _notification quit / new / open / import.
func _confirm_save_dirty() -> int:
	if not is_dirty:
		return 1
	var dlg := _build_unsaved_dialog()
	var done := false
	var choice := 0
	var on_resolve := func(c: int) -> void:
		choice = c
		done = true
		dlg.queue_free()
	dlg.get_ok_button().pressed.connect(func() -> void: on_resolve.call(2))
	dlg.get_cancel_button().pressed.connect(func() -> void: on_resolve.call(1))
	dlg.close_requested.connect(func() -> void: on_resolve.call(0))
	dlg.popup_centered()
	while not done:
		await get_tree().process_frame
	return choice

# NOTIFICATION_WM_CLOSE_REQUEST cannot be handled with an await: the engine calls
# the handler, discards the coroutine, and the continuation never resumes — so the
# quit prompt would return without quitting. Instead we drive it via callbacks:
# the dialog must resolve to an explicit get_tree().quit() or Cancel keeps the
# app alive. (#60)
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not is_dirty:
			get_tree().quit()
			return
		_close_open_file_dialogs()
		var dlg := _build_unsaved_dialog()
		var on_resolve := func(c: int) -> void:
			dlg.queue_free()
			if c == 2 and map_editor and map_editor.has_method("_save_world"):
				map_editor._save_world()
			if c != 0:
				get_tree().quit()
		dlg.get_ok_button().pressed.connect(func() -> void: on_resolve.call(2))
		dlg.get_cancel_button().pressed.connect(func() -> void: on_resolve.call(1))
		dlg.close_requested.connect(func() -> void: on_resolve.call(0))
		dlg.popup_centered()

# A still-open FileDialog is an exclusive child window; a second exclusive dialog
# (the quit prompt) would fail to open. Hide them before prompting. (#60)
func _close_open_file_dialogs() -> void:
	for child in get_tree().root.get_children():
		_hide_dialogs_in(child)

func _hide_dialogs_in(node: Node) -> void:
	if node is FileDialog and node.visible:
		node.hide()
	for child in node.get_children():
		_hide_dialogs_in(child)

func _build_unsaved_dialog() -> ConfirmationDialog:
	var dlg := ConfirmationDialog.new()
	dlg.title = "Unsaved changes"
	dlg.dialog_text = "The current map has unsaved changes.\nSave before continuing?"
	dlg.ok_button_text = "Save"
	dlg.cancel_button_text = "Discard"
	var abort := Button.new()
	abort.text = "Cancel"
	abort.pressed.connect(func() -> void: dlg.close_requested.emit())
	dlg.add_child(abort)
	dlg.get_cancel_button().icon = null
	dlg.min_size = Vector2(420, 0)
	add_child(dlg)
	return dlg

# Guard for interactive load/new/open: returns 0=cancel, else proceeds (after
# saving if the user chose Save). Callers await this before replacing the world.
func _confirm_dirty_or_save() -> int:
	var choice: int = await _confirm_save_dirty()
	if choice == 2:
		if map_editor and map_editor.has_method("_save_world"):
			map_editor._save_world()
	return choice

extends SceneTree
# RED-first guard for #263: mouse motion over the Placement grid must invalidate the
# cursor draw, twice in a row, without a click. Observes the `draw` signal directly.
# Input is single-threaded; back-to-back motion is covered below; a race is not applicable.

const GRID_SCRIPT_PATH: String = "res://scripts/placement_grid_display.gd"
const MOTION_REPEATS: int = 2
const MOTION_PIXEL_X: float = 64.0
const MOTION_PIXEL_Y: float = 96.0

var _failures: int = 0
var _draw_count: int = 0
var _grid: Control = null


func _initialize() -> void:
    _run.call_deferred()


func _check(condition: bool, description: String) -> void:
    if not condition:
        _failures += 1
        printerr("FAIL: " + description)


# Waits until queued invalidations have been turned into draw signals.
func _settle() -> void:
    await process_frame
    await process_frame


# Counts a draw signal so the observation mechanism is proven before testing motion.
func _on_draw() -> void:
    _draw_count += 1


# Confirms the draw signal counts a known invalidation, not just any frame tick.
func _check_known_redraw() -> void:
    _grid.reload_textures()
    await _settle()
    _check(_draw_count == 1, "draw signal counts a known reload invalidation")


# Sends the same motion twice and requires one invalidation per event.
func _check_motion_redraws() -> void:
    for motion_index in range(MOTION_REPEATS):
        var before: int = _draw_count
        var motion: InputEventMouseMotion = InputEventMouseMotion.new()
        motion.position = Vector2(MOTION_PIXEL_X, MOTION_PIXEL_Y)
        _grid._gui_input(motion)
        await _settle()
        _check(_draw_count == before + 1,
            "mouse motion %d queues one redraw" % (motion_index + 1))


func _run() -> void:
    var grid_script: Script = load(GRID_SCRIPT_PATH) as Script
    _check(grid_script != null, "grid script loads")
    if grid_script == null:
        _finish()
        return
    _grid = grid_script.new() as Control
    root.add_child(_grid)
    _grid.draw.connect(_on_draw)
    await _settle()
    _draw_count = 0
    await _check_known_redraw()
    await _check_motion_redraws()
    _finish()


func _finish() -> void:
    print("test_placement_cursor failures=%d" % _failures)
    quit(0 if _failures == 0 else 1)

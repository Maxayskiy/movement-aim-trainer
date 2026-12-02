extends GutTest
## DebugOverlay does its stats and key work only while the panel shows:
## workflow/plans/039-idle-frame-work.md.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const ALPHA_TOL: float = 0.001

var _player: SUCC
var _overlay: DebugOverlay


func before_each() -> void:
	_player = PLAYER_SCENE.instantiate() as SUCC
	_overlay = _player.get_node("DebugOverlay") as DebugOverlay
	_overlay.start_visible = false
	add_child_autofree(_player)
	_player.set_physics_process(false)


func after_each() -> void:
	Input.action_release("jump")


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _stats() -> Label:
	return _overlay.get_node("Panel/VBox/Stats") as Label


func _key_jump() -> Label:
	return _overlay.get_node("Panel/VBox/Keys/KeyJump") as Label


func _toggle() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = "toggle_debug"
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_hidden_panel_does_no_stats_or_key_work() -> void:
	await wait_process_frames(2)
	var stats_before: String = _stats().text
	var alpha_before: float = _key_jump().modulate.a
	_player.velocity = Vector3(10.16, -5.0, 0.0)
	Input.action_press("jump")
	await wait_process_frames(10)
	assert_eq(_stats().text, stats_before, "stats text unchanged")
	assert_almost_eq(_key_jump().modulate.a, alpha_before, ALPHA_TOL, "key alpha unchanged")
	var speedometer: Label = _overlay.get_node("Speedometer") as Label
	assert_eq(speedometer.text, "400", "speedometer still updates")


func test_showing_the_panel_is_current_after_one_frame() -> void:
	await wait_process_frames(2)
	_player.velocity = Vector3(10.16, -5.0, 0.0)
	Input.action_press("jump")
	await wait_process_frames(3)
	_toggle()
	await wait_process_frames(1)
	assert_true(_overlay.panel_visible)
	assert_string_contains(_stats().text, "-197")
	assert_almost_eq(_key_jump().modulate.a, 1.0, ALPHA_TOL, "KeyJump lit")


func test_key_boxes_are_looked_up_once() -> void:
	var source: String = (load("res://src/debug/debug_overlay.gd") as GDScript).source_code
	var start: int = source.find("func _process(")
	var end: int = source.find("func _unhandled_input(")
	assert_gt(start, -1, "_process found")
	assert_gt(end, start, "_process ends before _unhandled_input")
	assert_false(source.substr(start, end - start).contains("get_node"), "no get_node per frame")

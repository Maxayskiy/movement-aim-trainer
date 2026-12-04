extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const NO_VALUE: String = "—"

var _player: SUCC
var _overlay: DebugOverlay


func before_each() -> void:
	_player = PLAYER_SCENE.instantiate() as SUCC
	_overlay = _player.get_node("DebugOverlay") as DebugOverlay
	_overlay.start_visible = true
	add_child_autofree(_player)
	_player.set_physics_process(false)


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _stats() -> String:
	return (_overlay.get_node("Panel/VBox/Stats") as Label).text


func _aspect() -> float:
	var size: Vector2 = _overlay.get_viewport().get_visible_rect().size
	return size.x / size.y


func test_default_lines() -> void:
	await wait_frames(2)
	var text: String = _stats()
	assert_string_contains(text, "sens     3.00")
	var expected: String = FovMath.describe(110.0, AimSettings.FovType.HORIZONTAL_4_3, _aspect())
	assert_string_contains(text, "fov      " + expected)


func test_lines_follow_edits() -> void:
	var setup: PlayerAimSetup = _player.get_node("AimSetup") as PlayerAimSetup
	setup.settings = AimSettings.new()
	setup.settings.sensitivity = 0.75
	setup.settings.fov = 90.0
	await wait_frames(2)
	var text: String = _stats()
	assert_string_contains(text, "sens     0.75")
	var expected: String = FovMath.describe(90.0, AimSettings.FovType.HORIZONTAL_4_3, _aspect())
	assert_string_contains(text, "fov      " + expected)


func test_no_aim_setup_shows_dashes() -> void:
	_overlay.aim_setup = null
	await wait_frames(2)
	var text: String = _stats()
	assert_string_contains(text, "sens     " + NO_VALUE)
	assert_string_contains(text, "fov      " + NO_VALUE)

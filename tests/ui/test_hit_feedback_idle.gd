extends GutTest
## HitFeedback redraws the marker only while it shows: workflow/plans/039-idle-frame-work.md.

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")
const DUMMY_CONFIG_PATH: String = "res://src/targets/dummy_config.tres"
const FEEDBACK_CONFIG_PATH: String = "res://src/ui/hit_feedback_config.tres"
const SHOT_GAP_TICKS: int = 32
const IDLE_FRAMES: int = 30
const ALPHA_TOL: float = 0.001

var _rig: MovementRig
var _player: SUCC
var _feedback: HitFeedback
var _view: HitMarkerView
var _config: HitFeedbackConfig
var _draws: int = 0


func before_each() -> void:
	_draws = 0
	_rig = MovementRig.new()
	add_child_autofree(_rig)
	_player = _rig.spawn(MovementRig.test_config())
	var rifle: Rifle = _player.get_node("Rifle") as Rifle
	rifle.require_captured_mouse = false
	rifle.config = rifle.config.duplicate() as RifleConfig
	_feedback = _player.get_node("HitFeedback") as HitFeedback
	_view = _feedback.get_node("Marker") as HitMarkerView
	_config = (load(FEEDBACK_CONFIG_PATH) as HitFeedbackConfig).duplicate() as HitFeedbackConfig
	_config.marker_duration = 0.1
	_feedback.config = _config
	var dummy: Dummy = DUMMY_SCENE.instantiate() as Dummy
	dummy.config = (load(DUMMY_CONFIG_PATH) as DummyConfig).duplicate() as DummyConfig
	dummy.config.max_health = 1000.0
	dummy.position = Vector3(0.0, 0.0, -10.0)
	_rig.add_child(dummy)
	_view.draw.connect(_on_draw)


func after_each() -> void:
	_fire_event(false)


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_draw() -> void:
	_draws += 1


func _fire_event(pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


## Frames until the fade has run out on the wall clock. Works with and without --fixed-fps.
func _wait_fade_end() -> void:
	var guard: int = 0
	while _feedback.fade.alpha(Time.get_ticks_usec() / 1e6) > 0.0 and guard < 100000:
		await get_tree().process_frame
		guard += 1
	await _frames(2)


func _click() -> void:
	_fire_event(true)
	_fire_event(false)
	for i: int in 2:
		await get_tree().physics_frame
	await get_tree().process_frame


func _settle() -> void:
	assert_true(await _rig.settle(), "player settles")
	await _frames(3)
	_draws = 0


func test_no_draws_before_any_hit() -> void:
	await _settle()
	await _frames(IDLE_FRAMES)
	assert_eq(_draws, 0, "idle draws")


func test_draws_during_fade_then_none() -> void:
	await _settle()
	await _click()
	assert_gt(_draws, 0, "draws while showing")
	assert_gt(_view.alpha, 0.0, "showing")
	await _wait_fade_end()
	assert_almost_eq(_view.alpha, 0.0, ALPHA_TOL)
	_draws = 0
	await _frames(IDLE_FRAMES)
	assert_eq(_draws, 0, "idle draws after the fade")


func test_second_hit_draws_again() -> void:
	await _settle()
	await _click()
	await _wait_fade_end()
	await _frames(IDLE_FRAMES)
	_draws = 0
	for i: int in SHOT_GAP_TICKS:
		await get_tree().physics_frame
	await _click()
	assert_gt(_draws, 0, "second hit draws")
	assert_gt(_view.alpha, 0.0, "showing again")

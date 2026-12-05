extends GutTest
## Values set through the TuningPanel drive real movement live.
## workflow/plans/015-tuning-panel.md "Movement check".

const SPEED_TOL_UPS: float = 5.0
const RUN_TICKS: int = 256

var _rig: MovementRig
var _panel: TuningPanel


func before_each() -> void:
	_rig = MovementRig.new()
	add_child_autofree(_rig)
	var config: SUCCConfig = (load("res://src/player/player_config.tres") as SUCCConfig).duplicate()
	_rig.spawn(config)
	_panel = _rig.player.get_node("TuningPanel") as TuningPanel
	assert_true(await _rig.settle(), "player settles on the floor")


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _forward(jump: bool = false) -> SUCCInput:
	var input: SUCCInput = SUCCInput.new()
	input.move = Vector2(0.0, -1.0)
	input.jump = jump
	return input


func _apex(trace: Array[MovementRig.Sample]) -> float:
	var apex: float = 0.0
	for s: MovementRig.Sample in trace:
		apex = maxf(apex, s.position.y - trace[0].position.y)
	return apex


func test_max_speed_600_makes_the_player_run_at_600() -> void:
	_panel.row_for(&"max_speed").slider.value = 600.0
	await _rig.play([MovementRig.Step.new(_forward(), RUN_TICKS)])
	var last: MovementRig.Sample = _rig.trace[_rig.trace.size() - 1]
	var ups: float = MovementRig.ups(MovementRig.horizontal_speed(last.velocity))
	assert_almost_eq(ups, 600.0, SPEED_TOL_UPS, "speed settles at the panel value")


func _jump_trace(ticks_after: int) -> void:
	var idle: SUCCInput = SUCCInput.new()
	var jump: SUCCInput = SUCCInput.new()
	jump.jump = true
	await _rig.play([MovementRig.Step.new(jump, 1), MovementRig.Step.new(idle, ticks_after)])


func _airtime() -> int:
	var jumped: int = -1
	for i: int in _rig.trace.size():
		if _rig.trace[i].jumped:
			jumped = i
		elif _rig.trace[i].landed and jumped >= 0:
			return i - jumped
	return -1


## Airtime is 2 * sqrt(2h / g), so halving gravity multiplies it by sqrt(2).
## The apex stays jump_height: SUCC sets the impulse to sqrt(2 * g * h).
func test_halving_gravity_multiplies_airtime_by_root_two() -> void:
	await _jump_trace(128)
	var normal_air: int = _airtime()
	var normal_apex: float = _apex(_rig.trace)
	assert_gt(normal_air, 0, "lands")
	assert_true(await _rig.settle(), "settled again")
	_panel.row_for(&"gravity").slider.value = 400.0
	await _jump_trace(256)
	assert_almost_eq(float(_airtime()) / normal_air, sqrt(2.0), 0.05, "airtime ratio")
	assert_almost_eq(_apex(_rig.trace), normal_apex, MovementRig.HEIGHT_TOL_M, "same apex")


func test_jump_height_row_raises_the_apex() -> void:
	await _jump_trace(128)
	var normal_apex: float = _apex(_rig.trace)
	assert_true(await _rig.settle(), "settled again")
	_panel.row_for(&"jump_height").slider.value = 80.0
	await _jump_trace(192)
	assert_almost_eq(_apex(_rig.trace), 80.0 / SUCCConfig.SOURCE_MULT, MovementRig.HEIGHT_TOL_M)
	assert_gt(_apex(_rig.trace), normal_apex + 0.5)

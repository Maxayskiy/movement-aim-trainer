extends GutTest
## RunResults with the real player: behaviour 13 of workflow/plans/021-first-course.md.
## Start gate at the origin, finish gate at z = -20, both facing -Z, 8 x 6 m.

const FINISH_Z: float = -20.0
const SPAWN_Y: float = 0.01

var _rig: MovementRig
var _player: SUCC
var _respawn: PlayerRespawn
var _run: CourseRun
var _results: RunResults


func before_each() -> void:
	_rig = MovementRig.new()
	add_child_autofree(_rig)


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _gate(kind: CourseGate.Kind, at: Vector3) -> CourseGate:
	var gate: CourseGate = CourseGate.new()
	gate.kind = kind
	gate.size = Vector2(8.0, 6.0)
	gate.position = at
	_rig.add_child(gate)
	return gate


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame
	await get_tree().process_frame


func _setup() -> void:
	_player = _rig.spawn(MovementRig.test_config(), Vector3(0.0, SPAWN_Y, 0.5))
	_respawn = _player.get_node("Respawn") as PlayerRespawn
	_run = CourseRun.new()
	_run.start_gate = _gate(CourseGate.Kind.START, Vector3.ZERO)
	_run.finish_gate = _gate(CourseGate.Kind.FINISH, Vector3(0.0, 0.0, FINISH_Z))
	_run.tracked = _player.get_node("Collision") as Node3D
	_run.respawn = _respawn
	_rig.add_child(_run)
	_results = RunResults.new()
	_results.run = _run
	_rig.add_child(_results)
	watch_signals(_results)


func test_respawn_after_finish_clears_the_summary() -> void:
	_setup()
	assert_true(await _rig.settle(), "settled")
	_player.velocity = Vector3(0.0, 0.0, -10.0)
	for i: int in 64:
		await _wait(1)
		if _run.clock.state == RunClock.State.RUNNING:
			break
	assert_eq(_run.clock.state, RunClock.State.RUNNING)
	_player.global_position = Vector3(0.0, SPAWN_Y, FINISH_Z + 1.0)
	await _wait(1)
	_player.global_position = Vector3(0.0, SPAWN_Y, FINISH_Z - 1.0)
	await _wait(2)
	assert_eq(_run.clock.state, RunClock.State.FINISHED)
	assert_not_null(_results.last_summary)
	_respawn.respawn()
	assert_signal_emit_count(_results, "summary_cleared", 1)
	assert_null(_results.last_summary)

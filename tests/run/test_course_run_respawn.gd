extends GutTest
## CourseRun with the real player: behaviours 7 to 9 of workflow/plans/042-run-gates.md.
## Start gate at the origin, finish gate at z = -20, both facing -Z, 8 x 6 m.
## tracked = the player's Collision (hull centre), respawn = its Respawn.

const FINISH_Z: float = -20.0
const SPAWN_Y: float = 0.01


## Records (tick, tracked z) on every physics tick, after the player has moved.
class ZRecorder:
	extends Node
	var tracked: Node3D
	var ticks: Array[int] = []
	var zs: Array[float] = []

	func _init() -> void:
		process_physics_priority = 50

	func _physics_process(_delta: float) -> void:
		ticks.append(Engine.get_physics_frames())
		zs.append(tracked.global_position.z)


var _rig: MovementRig
var _player: SUCC
var _respawn: PlayerRespawn
var _run: CourseRun


func before_each() -> void:
	_rig = MovementRig.new()
	add_child_autofree(_rig)


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Spawns the player at z and adds the gates and the run.
func _setup(z: float) -> void:
	_player = _rig.spawn(MovementRig.test_config(), Vector3(0.0, SPAWN_Y, z))
	_respawn = _player.get_node("Respawn") as PlayerRespawn
	var start: CourseGate = _gate(CourseGate.Kind.START, Vector3.ZERO)
	var finish: CourseGate = _gate(CourseGate.Kind.FINISH, Vector3(0.0, 0.0, FINISH_Z))
	_run = CourseRun.new()
	_run.start_gate = start
	_run.finish_gate = finish
	_run.tracked = _player.get_node("Collision") as Node3D
	_run.respawn = _respawn
	_rig.add_child(_run)
	watch_signals(_run)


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


## Pushes the player through the start gate and waits until the run starts.
func _start_run() -> void:
	_player.velocity = Vector3(0.0, 0.0, -10.0)
	for i: int in 64:
		await _wait(1)
		if _run.clock.state == RunClock.State.RUNNING:
			return
	fail_test("the run did not start")


func test_start_tick_is_first_tick_past_the_plane() -> void:
	_setup(0.5)
	assert_true(await _rig.settle(), "settled")
	var recorder: ZRecorder = ZRecorder.new()
	recorder.tracked = _run.tracked
	_rig.add_child(recorder)
	await _start_run()
	await _wait(2)
	var first_past: int = -1
	for i: int in recorder.zs.size():
		if recorder.zs[i] <= 0.0:
			first_past = recorder.ticks[i]
			break
	assert_signal_emit_count(_run, "run_started", 1)
	assert_ne(first_past, -1, "the hull centre passed the plane")
	assert_eq(get_signal_parameters(_run, "run_started")[0] as int, first_past)


func test_respawn_resets_the_run() -> void:
	_setup(0.5)
	assert_true(await _rig.settle(), "settled")
	await _start_run()
	await _wait(5)
	_respawn.respawn()
	assert_signal_emit_count(_run, "run_reset", 1)
	assert_eq(_run.clock.state, RunClock.State.IDLE)
	assert_eq(_run.elapsed_ticks(), 0)
	await _wait(5)
	assert_signal_emit_count(_run, "run_reset", 1)
	assert_eq(_run.clock.state, RunClock.State.IDLE)


func test_teleport_does_not_cross() -> void:
	_setup(-5.0)
	assert_true(await _rig.settle(), "settled")
	_player.global_position = Vector3(0.0, SPAWN_Y, 10.0)
	await _wait(1)
	assert_eq(_run.clock.state, RunClock.State.IDLE)
	_respawn.respawn()
	await _wait(5)
	assert_signal_not_emitted(_run, "run_started")
	assert_eq(_run.clock.state, RunClock.State.IDLE)
	assert_almost_eq(_player.global_position.z, -5.0, 0.001)


func test_fall_resets_the_run() -> void:
	_setup(0.5)
	assert_true(await _rig.settle(), "settled")
	await _start_run()
	_player.global_position = Vector3(0.0, -31.0, _player.global_position.z)
	await _wait(2)
	assert_signal_emit_count(_run, "run_reset", 1)
	assert_eq(_run.clock.state, RunClock.State.IDLE)
	assert_signal_emit_count(_run, "run_started", 1)

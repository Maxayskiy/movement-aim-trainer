extends GutTest
## CourseRun with gates and a plain Node3D as the tracked point: behaviours 3 to 6,
## 9 and 10 of workflow/plans/042-run-gates.md.
## Start gate at the origin, finish gate at z = -20, both facing -Z, 8 x 6 m.

const FINISH_Z: float = -20.0
const Y: float = 1.0

var _root: Node3D
var _start: CourseGate
var _finish: CourseGate
var _tracked: Node3D
var _run: CourseRun


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)
	_start = _gate(CourseGate.Kind.START, Vector3.ZERO)
	_finish = _gate(CourseGate.Kind.FINISH, Vector3(0.0, 0.0, FINISH_Z))
	_tracked = Node3D.new()
	_tracked.position = Vector3(0.0, Y, 1.0)
	_root.add_child(_tracked)
	_run = CourseRun.new()
	_run.start_gate = _start
	_run.finish_gate = _finish
	_run.tracked = _tracked
	_root.add_child(_run)
	watch_signals(_run)


func _gate(kind: CourseGate.Kind, at: Vector3) -> CourseGate:
	var gate: CourseGate = CourseGate.new()
	gate.kind = kind
	gate.size = Vector2(8.0, 6.0)
	gate.position = at
	_root.add_child(gate)
	return gate


## Moves the tracked point to z (at x), and returns once the run has checked
## that tick. Returns the tick.
func _move(z: float, x: float = 0.0) -> int:
	_tracked.position = Vector3(x, Y, z)
	await get_tree().physics_frame
	var tick: int = Engine.get_physics_frames()
	await get_tree().process_frame
	return tick


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame
	await get_tree().process_frame


func _start_tick() -> int:
	return get_signal_parameters(_run, "run_started")[0] as int


func _do_start() -> void:
	await _move(1.0)
	await _move(-1.0)


func test_start() -> void:
	await _do_start()
	assert_signal_emit_count(_run, "run_started", 1)
	assert_eq(_run.clock.state, RunClock.State.RUNNING)


func test_finish() -> void:
	await _do_start()
	await _wait(10)
	await _move(FINISH_Z + 1.0)
	var finish_tick: int = await _move(FINISH_Z - 1.0)
	assert_signal_emit_count(_run, "run_finished", 1)
	var result: RunResult = get_signal_parameters(_run, "run_finished")[0] as RunResult
	assert_eq(result.raw_ticks, finish_tick - _start_tick())
	assert_true(result.raw_ticks >= 11, "at least 10 ticks waited")
	assert_eq(_run.clock.state, RunClock.State.FINISHED)
	# A second finish crossing does nothing.
	await _move(FINISH_Z + 1.0)
	await _move(FINISH_Z - 1.0)
	assert_signal_emit_count(_run, "run_finished", 1)
	assert_eq(_run.elapsed_ticks(), result.raw_ticks)


func test_frozen_time() -> void:
	await _do_start()
	await _move(FINISH_Z + 1.0)
	await _move(FINISH_Z - 1.0)
	var frozen: int = _run.elapsed_ticks()
	await _wait(20)
	assert_eq(_run.elapsed_ticks(), frozen)


func test_restart() -> void:
	await _do_start()
	await _wait(10)
	# Back around the gate, outside its rectangle, then forward through it again.
	await _move(-1.0, 10.0)
	await _move(1.0, 10.0)
	await _move(1.0)
	var restart_tick: int = await _move(-1.0)
	assert_signal_emit_count(_run, "run_started", 2)
	assert_eq(_start_tick(), restart_tick)
	assert_eq(_run.elapsed_ticks(), Engine.get_physics_frames() - restart_tick)
	assert_true(_run.elapsed_ticks() <= 1, "elapsed restarted from 0")
	assert_eq(_run.clock.state, RunClock.State.RUNNING)


func test_backwards_start_while_running() -> void:
	await _do_start()
	await _move(1.0)
	assert_signal_emit_count(_run, "run_reset", 1)
	assert_eq(_run.clock.state, RunClock.State.IDLE)
	assert_eq(_run.elapsed_ticks(), 0)


func test_backwards_start_after_finish() -> void:
	await _do_start()
	await _move(FINISH_Z + 1.0)
	await _move(FINISH_Z - 1.0)
	await _move(FINISH_Z + 1.0, 10.0)
	await _move(-1.0, 10.0)
	await _move(-1.0)
	await _move(1.0)
	assert_signal_emit_count(_run, "run_reset", 1)
	assert_eq(_run.clock.state, RunClock.State.IDLE)
	assert_eq(_run.elapsed_ticks(), 0)


func test_backwards_start_while_idle() -> void:
	await _move(-1.0, 10.0)
	await _move(-1.0)
	await _move(1.0)
	assert_signal_not_emitted(_run, "run_reset")
	assert_signal_not_emitted(_run, "run_started")
	assert_eq(_run.clock.state, RunClock.State.IDLE)


func test_finish_backwards_does_nothing() -> void:
	await _do_start()
	await _move(FINISH_Z - 1.0, 10.0)
	await _move(FINISH_Z - 1.0)
	await _move(FINISH_Z + 1.0)
	assert_signal_not_emitted(_run, "run_finished")
	assert_signal_not_emitted(_run, "run_reset")
	assert_eq(_run.clock.state, RunClock.State.RUNNING)


func test_finish_while_idle_does_nothing() -> void:
	await _move(1.0, 10.0)
	await _move(FINISH_Z + 1.0, 10.0)
	await _move(FINISH_Z + 1.0)
	await _move(FINISH_Z - 1.0)
	assert_signal_not_emitted(_run, "run_finished")
	assert_eq(_run.clock.state, RunClock.State.IDLE)


func test_high_speed_crosses_start_then_finish() -> void:
	await _move(30.0, 10.0)
	await _move(30.0)
	var tick: int = await _move(-30.0)
	assert_signal_emit_count(_run, "run_started", 1)
	assert_signal_emit_count(_run, "run_finished", 1)
	assert_eq(_start_tick(), tick)
	var result: RunResult = get_signal_parameters(_run, "run_finished")[0] as RunResult
	assert_eq(result.raw_ticks, 0)
	assert_eq(_run.clock.state, RunClock.State.FINISHED)


func test_miss_outside_the_rectangle() -> void:
	await _move(1.0, 5.0)
	await _move(-1.0, 5.0)
	assert_signal_not_emitted(_run, "run_started")
	assert_eq(_run.clock.state, RunClock.State.IDLE)


func test_null_gate_errors_without_crash() -> void:
	var run: CourseRun = CourseRun.new()
	run.start_gate = _start
	run.tracked = _tracked
	_root.add_child(run)
	assert_push_error("CourseRun")
	assert_false(run.is_physics_processing())
	await _move(1.0)
	await _move(-1.0)
	assert_eq(run.clock.state, RunClock.State.IDLE)
	assert_eq(run.elapsed_ticks(), 0)

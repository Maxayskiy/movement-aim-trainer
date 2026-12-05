extends GutTest
## CourseRun with run targets: behaviours 2, 3, 6 to 10 of
## workflow/plans/043-run-targets.md.
## Start gate at the origin, finish gate at z = -20, both facing -Z, 8 x 6 m.
## A RunTargets with 4 dummies at x = 20, away from the tracked path.

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")
const FINISH_Z: float = -20.0
const Y: float = 1.0
const TARGET_COUNT: int = 4

var _root: Node3D
var _tracked: Node3D
var _run: CourseRun
var _targets: RunTargets
var _dummies: Array[Dummy] = []
## Each dummy's visible flag when run_started arrived.
var _visible_at_start: Array[bool] = []


func before_each() -> void:
	_dummies.clear()
	_visible_at_start.clear()
	_root = Node3D.new()
	add_child_autofree(_root)
	_tracked = Node3D.new()
	_tracked.position = Vector3(0.0, Y, 1.0)
	_root.add_child(_tracked)
	_targets = RunTargets.new()
	for i: int in TARGET_COUNT:
		var dummy: Dummy = DUMMY_SCENE.instantiate() as Dummy
		dummy.position = Vector3(20.0, 0.0, -float(i) * 4.0)
		_targets.add_child(dummy)
		_dummies.append(dummy)
	_root.add_child(_targets)
	_run = _make_run(_targets)
	watch_signals(_run)


func _make_run(targets: RunTargets) -> CourseRun:
	var run: CourseRun = CourseRun.new()
	run.start_gate = _gate(CourseGate.Kind.START, Vector3.ZERO)
	run.finish_gate = _gate(CourseGate.Kind.FINISH, Vector3(0.0, 0.0, FINISH_Z))
	run.tracked = _tracked
	run.targets = targets
	_root.add_child(run)
	return run


func _gate(kind: CourseGate.Kind, at: Vector3) -> CourseGate:
	var gate: CourseGate = CourseGate.new()
	gate.kind = kind
	gate.size = Vector2(8.0, 6.0)
	gate.position = at
	_root.add_child(gate)
	return gate


func _move(z: float, x: float = 0.0) -> void:
	_tracked.position = Vector3(x, Y, z)
	await get_tree().physics_frame
	await get_tree().process_frame


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame
	await get_tree().process_frame


func _do_start() -> void:
	await _move(1.0)
	await _move(-1.0)


func _do_finish() -> void:
	await _move(FINISH_Z + 1.0)
	await _move(FINISH_Z - 1.0)


func _result() -> RunResult:
	return get_signal_parameters(_run, "run_finished")[0] as RunResult


func _assert_all_hidden(why: String) -> void:
	for dummy: Dummy in _dummies:
		assert_false(dummy.visible, why)
		assert_true((dummy.get_node("Collision") as CollisionShape3D).disabled, why)


func _assert_all_alive(why: String) -> void:
	for dummy: Dummy in _dummies:
		assert_true(dummy.visible, why)
		assert_false((dummy.get_node("Collision") as CollisionShape3D).disabled, why)
		assert_true(dummy.health.alive, why)


func _on_run_started(_tick: int) -> void:
	for dummy: Dummy in _dummies:
		_visible_at_start.append(dummy.visible)


func test_idle() -> void:
	await _wait(2)
	_assert_all_hidden("hidden on load")
	assert_null(_run.last_result)


func test_start_spawns_before_signal() -> void:
	_run.run_started.connect(_on_run_started)
	await _do_start()
	assert_eq(_visible_at_start, [true, true, true, true], "visible when run_started arrives")
	_assert_all_alive("spawned on start")


func test_finish_with_misses() -> void:
	await _do_start()
	_dummies[0].take_hit(Hit.new(1000.0))
	_dummies[2].take_hit(Hit.new(1000.0))
	await _wait(10)
	await _do_finish()
	assert_signal_emit_count(_run, "run_finished", 1)
	var result: RunResult = _result()
	assert_eq(result.targets_total, 4)
	assert_eq(result.targets_killed, 2)
	assert_eq(result.penalty_ticks, 512)
	assert_eq(result.final_ticks(), result.raw_ticks + 512)
	_assert_all_hidden("despawned at the finish")
	assert_eq(_run.last_result, result)


func test_penalty_slider_read_at_finish() -> void:
	await _do_start()
	_dummies[0].take_hit(Hit.new(1000.0))
	_dummies[1].take_hit(Hit.new(1000.0))
	_run.miss_penalty_seconds = 1.0
	await _do_finish()
	assert_eq(_result().penalty_ticks, 256)


func test_all_killed_still_needs_finish() -> void:
	await _do_start()
	for dummy: Dummy in _dummies:
		dummy.take_hit(Hit.new(1000.0))
	await _wait(5)
	assert_eq(_run.clock.state, RunClock.State.RUNNING)
	assert_signal_not_emitted(_run, "run_finished")
	await _do_finish()
	var result: RunResult = _result()
	assert_eq(result.penalty_ticks, 0)
	assert_eq(result.final_ticks(), result.raw_ticks)


func test_kill_on_finish_tick() -> void:
	var rifle: Rifle = Rifle.new()
	assert_lt(_dummies[0].process_physics_priority, rifle.process_physics_priority)
	assert_lt(rifle.process_physics_priority, CourseRun.PHYSICS_PRIORITY)
	rifle.free()
	await _do_start()
	for i: int in TARGET_COUNT - 1:
		_dummies[i].take_hit(Hit.new(1000.0))
	await _move(FINISH_Z + 1.0)
	# Same physics frame: the last kill, then the finish crossing.
	_dummies[TARGET_COUNT - 1].take_hit(Hit.new(1000.0))
	await _move(FINISH_Z - 1.0)
	assert_signal_emit_count(_run, "run_finished", 1)
	assert_eq(_result().targets_killed, 4)
	assert_eq(_result().penalty_ticks, 0)


func test_restart_brings_targets_back() -> void:
	await _do_start()
	_dummies[1].take_hit(Hit.new(1000.0))
	await _wait(5)
	# Back around the gate, outside its rectangle, then forward again.
	await _move(-1.0, 10.0)
	await _move(1.0, 10.0)
	await _do_start()
	assert_signal_emit_count(_run, "run_started", 2)
	_assert_all_alive("restart spawns all")
	assert_eq(_targets.killed, 0)
	assert_null(_run.last_result)


func test_restart_after_finish_clears_result() -> void:
	await _do_start()
	await _do_finish()
	assert_not_null(_run.last_result)
	await _move(FINISH_Z - 1.0, 10.0)
	await _move(1.0, 10.0)
	await _do_start()
	assert_null(_run.last_result)
	_assert_all_alive("restart after finish spawns all")


func test_backwards_start_while_running() -> void:
	await _do_start()
	await _move(1.0)
	assert_eq(_run.clock.state, RunClock.State.IDLE)
	_assert_all_hidden("backwards start despawns")
	assert_null(_run.last_result)


func test_backwards_start_after_finish() -> void:
	await _do_start()
	await _do_finish()
	await _move(FINISH_Z + 1.0, 10.0)
	await _move(-1.0, 10.0)
	await _move(-1.0)
	await _move(1.0)
	assert_signal_emit_count(_run, "run_reset", 1)
	_assert_all_hidden("backwards start after finish")
	assert_null(_run.last_result)


func test_no_targets() -> void:
	_root.remove_child(_run)
	_run.free()
	var run: CourseRun = _make_run(null)
	watch_signals(run)
	await _do_start()
	await _do_finish()
	assert_signal_emit_count(run, "run_finished", 1)
	var result: RunResult = get_signal_parameters(run, "run_finished")[0] as RunResult
	assert_eq(result.targets_total, 0)
	assert_eq(result.penalty_ticks, 0)
	assert_eq(result.final_ticks(), result.raw_ticks)
	assert_eq(run.last_result, result)

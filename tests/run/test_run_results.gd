extends GutTest
## RunResults: behaviours 11 to 13 of workflow/plans/021-first-course.md.
## Start gate at the origin, finish gate at z = -20, both facing -Z, 8 x 6 m.
## A RunTargets with 4 dummies at x = 20, plus a RunResults listening to the run.

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")
const FINISH_Z: float = -20.0
const Y: float = 1.0

var _root: Node3D
var _tracked: Node3D
var _run: CourseRun
var _targets: RunTargets
var _dummies: Array[Dummy] = []
var _results: RunResults


func before_each() -> void:
	_dummies.clear()
	_root = Node3D.new()
	add_child_autofree(_root)
	_tracked = Node3D.new()
	_tracked.position = Vector3(0.0, Y, 1.0)
	_root.add_child(_tracked)
	_targets = RunTargets.new()
	for i: int in 4:
		var dummy: Dummy = DUMMY_SCENE.instantiate() as Dummy
		dummy.position = Vector3(20.0, 0.0, -float(i) * 4.0)
		_targets.add_child(dummy)
		_dummies.append(dummy)
	_root.add_child(_targets)
	_run = CourseRun.new()
	_run.start_gate = _gate(CourseGate.Kind.START, Vector3.ZERO)
	_run.finish_gate = _gate(CourseGate.Kind.FINISH, Vector3(0.0, 0.0, FINISH_Z))
	_run.tracked = _tracked
	_run.targets = _targets
	_root.add_child(_run)
	_results = RunResults.new()
	_results.run = _run
	_root.add_child(_results)
	watch_signals(_results)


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


## Back around the finish gate and the start gate, ready for another start.
func _go_around() -> void:
	await _move(FINISH_Z - 1.0, 10.0)
	await _move(1.0, 10.0)
	await _move(1.0)


## One run: start, wait, kill the first `kills` dummies, finish.
func _do_run(wait_ticks: int, kills: int) -> void:
	await _do_start()
	for i: int in kills:
		_dummies[i].take_hit(Hit.new(1000.0))
	await _wait(wait_ticks)
	await _do_finish()


func test_idle() -> void:
	await _wait(2)
	assert_null(_results.last_summary)
	assert_false(_results.best.has_best())


func test_first_finish() -> void:
	await _do_run(10, 4)
	assert_signal_emit_count(_results, "summary_ready", 1)
	var summary: RunSummary = _results.last_summary
	assert_not_null(summary)
	assert_eq(summary.previous_best_ticks, -1)
	assert_true(summary.is_new_best)
	assert_eq(summary.best_ticks(), summary.result.final_ticks())
	assert_eq(summary, get_signal_parameters(_results, "summary_ready")[0] as RunSummary)
	assert_eq(_results.best.best_ticks, summary.result.final_ticks())


func test_slower_second_run() -> void:
	await _do_run(10, 4)
	var first: int = _results.last_summary.result.final_ticks()
	await _go_around()
	await _do_run(60, 4)
	var summary: RunSummary = _results.last_summary
	assert_signal_emit_count(_results, "summary_ready", 2)
	assert_false(summary.is_new_best)
	assert_eq(summary.previous_best_ticks, first)
	assert_eq(summary.delta_ticks(), summary.result.final_ticks() - first)
	assert_gt(summary.delta_ticks(), 0)
	assert_eq(_results.best.best_ticks, first)


func test_faster_third_run() -> void:
	await _do_run(10, 4)
	await _go_around()
	await _do_run(60, 4)
	var second: int = _results.best.best_ticks
	await _go_around()
	await _do_run(0, 4)
	var summary: RunSummary = _results.last_summary
	assert_true(summary.is_new_best)
	assert_lt(summary.delta_ticks(), 0)
	assert_lt(_results.best.best_ticks, second)
	assert_eq(summary.previous_best_ticks, second)


func test_penalty_counts() -> void:
	# A: fast, 2 missed (+512 ticks). B: 100 ticks slower raw, nothing missed.
	await _do_run(0, 2)
	var a: RunSummary = _results.last_summary
	assert_eq(a.result.penalty_ticks, 512)
	await _go_around()
	await _do_run(100, 4)
	var b: RunSummary = _results.last_summary
	assert_eq(b.result.penalty_ticks, 0)
	assert_true(b.is_new_best, "B is faster once the penalty is added")
	assert_eq(_results.best.best_ticks, b.result.final_ticks())


func test_clear_on_restart() -> void:
	await _do_run(5, 4)
	await _go_around()
	await _do_start()
	assert_null(_results.last_summary)
	assert_signal_emit_count(_results, "summary_cleared", 1)


func test_clear_on_backwards_start() -> void:
	await _do_run(5, 4)
	await _move(FINISH_Z + 1.0, 10.0)
	await _move(-1.0, 10.0)
	await _move(-1.0)
	await _move(1.0)
	assert_null(_results.last_summary)
	assert_signal_emit_count(_results, "summary_cleared", 1)
	# Idle now: another backwards crossing changes nothing.
	await _move(-1.0, 10.0)
	await _move(-1.0)
	await _move(1.0)
	assert_signal_emit_count(_results, "summary_cleared", 1)


func test_best_survives_clear() -> void:
	await _do_run(5, 4)
	var best: int = _results.best.best_ticks
	await _go_around()
	await _do_start()
	assert_eq(_results.best.best_ticks, best)


func test_null_run() -> void:
	var results: RunResults = RunResults.new()
	_root.add_child(results)
	assert_push_error("RunResults")
	await _wait(2)
	assert_null(results.last_summary)

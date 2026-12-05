extends GutTest
## RunTimerLabel with a penalty: behaviour 11 of workflow/plans/043-run-targets.md.
## Start gate at the origin, finish gate at z = -20, both facing -Z, 8 x 6 m.
## A RunTargets with 4 dummies at x = 20.

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")
const FINISH_Z: float = -20.0
const Y: float = 1.0
const TPS: int = 128

var _root: Node3D
var _tracked: Node3D
var _run: CourseRun
var _dummies: Array[Dummy] = []
var _label: RunTimerLabel


func before_each() -> void:
	_dummies.clear()
	_root = Node3D.new()
	add_child_autofree(_root)
	_tracked = Node3D.new()
	_tracked.position = Vector3(0.0, Y, 1.0)
	_root.add_child(_tracked)
	var targets: RunTargets = RunTargets.new()
	for i: int in 4:
		var dummy: Dummy = DUMMY_SCENE.instantiate() as Dummy
		dummy.position = Vector3(20.0, 0.0, -float(i) * 4.0)
		targets.add_child(dummy)
		_dummies.append(dummy)
	_root.add_child(targets)
	_run = CourseRun.new()
	_run.start_gate = _gate(CourseGate.Kind.START, Vector3.ZERO)
	_run.finish_gate = _gate(CourseGate.Kind.FINISH, Vector3(0.0, 0.0, FINISH_Z))
	_run.tracked = _tracked
	_run.targets = targets
	_root.add_child(_run)
	watch_signals(_run)
	_label = RunTimerLabel.new()
	_label.run = _run
	_root.add_child(_label)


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


func test_finish_shows_final_time() -> void:
	await _move(1.0)
	await _move(-1.0)
	_dummies[0].take_hit(Hit.new(1000.0))
	_dummies[1].take_hit(Hit.new(1000.0))
	for i: int in 20:
		await get_tree().physics_frame
	await _move(FINISH_Z + 1.0)
	await _move(FINISH_Z - 1.0)
	await get_tree().process_frame
	var result: RunResult = get_signal_parameters(_run, "run_finished")[0] as RunResult
	assert_eq(_label.text, RunTimeFormat.format(result.raw_ticks + 512, TPS))


func test_backwards_start_after_finish() -> void:
	await _move(1.0)
	await _move(-1.0)
	await _move(FINISH_Z + 1.0)
	await _move(FINISH_Z - 1.0)
	await _move(FINISH_Z + 1.0, 10.0)
	await _move(-1.0, 10.0)
	await _move(-1.0)
	await _move(1.0)
	await get_tree().process_frame
	assert_eq(_label.text, "0:00.00")

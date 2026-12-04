extends GutTest
## RunKillsLabel: behaviours 9, 12 to 14 and the Sliders of
## workflow/plans/043-run-targets.md.
## Start gate at the origin, finish gate at z = -20, both facing -Z, 8 x 6 m.
## A RunTargets with 4 dummies at x = 20.

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")
const FINISH_Z: float = -20.0
const Y: float = 1.0

var _root: Node3D
var _tracked: Node3D
var _run: CourseRun
var _targets: RunTargets
var _dummies: Array[Dummy] = []
var _label: RunKillsLabel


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
	_label = RunKillsLabel.new()
	_label.run = _run
	_root.add_child(_label)


func _gate(kind: CourseGate.Kind, at: Vector3) -> CourseGate:
	var gate: CourseGate = CourseGate.new()
	gate.kind = kind
	gate.size = Vector2(8.0, 6.0)
	gate.position = at
	_root.add_child(gate)
	return gate


func _move(z: float) -> void:
	_tracked.position = Vector3(0.0, Y, z)
	await get_tree().physics_frame
	await get_tree().process_frame


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _do_start() -> void:
	await _move(1.0)
	await _move(-1.0)


func _do_finish() -> void:
	await _move(FINISH_Z + 1.0)
	await _move(FINISH_Z - 1.0)
	await _frames(1)


func _color() -> Color:
	return _label.get_theme_color("font_color")


func test_default_layout() -> void:
	assert_eq(_label.top_offset, 115.0)
	assert_eq(_label.font_size, 22)
	await _frames(1)
	assert_eq(_label.offset_top, 115.0)
	assert_eq(_label.get_theme_font_size("font_size"), 22)


func test_idle() -> void:
	await _frames(2)
	assert_eq(_label.text, "")


func test_running_counts_kills() -> void:
	await _do_start()
	await _frames(1)
	assert_eq(_label.text, "0/4")
	assert_eq(_color(), _label.running_color)
	_dummies[0].take_hit(1000.0)
	await _frames(1)
	assert_eq(_label.text, "1/4")
	for i: int in range(1, 4):
		_dummies[i].take_hit(1000.0)
	await _frames(1)
	assert_eq(_label.text, "4/4")
	assert_eq(_color(), _label.running_color)


func test_finished_with_misses() -> void:
	await _do_start()
	_dummies[0].take_hit(1000.0)
	_dummies[1].take_hit(1000.0)
	await _do_finish()
	assert_eq(_label.text, "+4.00 (2 missed)")
	assert_eq(_color(), _label.finished_color)
	await _frames(30)
	assert_eq(_label.text, "+4.00 (2 missed)")
	assert_eq(_color(), _label.finished_color)


func test_finished_none_missed() -> void:
	await _do_start()
	for dummy: Dummy in _dummies:
		dummy.take_hit(1000.0)
	await _do_finish()
	assert_eq(_label.text, "")


func test_live_sliders() -> void:
	await _do_start()
	await _frames(1)
	_label.running_color = Color(0.2, 0.9, 0.3, 1.0)
	await _frames(1)
	assert_eq(_color(), Color(0.2, 0.9, 0.3, 1.0))
	_label.top_offset = 150.0
	await _frames(1)
	assert_eq(_label.offset_top, 150.0)
	assert_eq(_label.offset_bottom, 150.0)


func test_no_targets_shows_nothing() -> void:
	_run.targets = null
	await _do_start()
	await _frames(1)
	assert_eq(_label.text, "")


func test_null_run_no_error() -> void:
	var label: RunKillsLabel = RunKillsLabel.new()
	_root.add_child(label)
	await _frames(2)
	assert_eq(label.text, "")

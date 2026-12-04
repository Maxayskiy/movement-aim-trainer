extends GutTest
## RunTimerLabel: behaviours 13, 14 and the Sliders of workflow/plans/042-run-gates.md.
## Start gate at the origin, finish gate at z = -20, both facing -Z, 8 x 6 m.

const FINISH_Z: float = -20.0
const Y: float = 1.0
const TPS: int = 128

var _root: Node3D
var _tracked: Node3D
var _run: CourseRun
var _label: RunTimerLabel


func before_each() -> void:
	_root = Node3D.new()
	add_child_autofree(_root)
	_tracked = Node3D.new()
	_tracked.position = Vector3(0.0, Y, 1.0)
	_root.add_child(_tracked)
	_run = CourseRun.new()
	_run.start_gate = _gate(CourseGate.Kind.START, Vector3.ZERO)
	_run.finish_gate = _gate(CourseGate.Kind.FINISH, Vector3(0.0, 0.0, FINISH_Z))
	_run.tracked = _tracked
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


func _move(z: float) -> void:
	_tracked.position = Vector3(0.0, Y, z)
	await get_tree().physics_frame
	await get_tree().process_frame


func _ticks(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame
	await get_tree().process_frame


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _color() -> Color:
	return _label.get_theme_color("font_color")


func test_idle() -> void:
	await _frames(2)
	assert_eq(_label.text, "0:00.00")
	assert_eq(_color(), _label.idle_color)


func test_running() -> void:
	await _move(-1.0)
	await _ticks(TPS)
	await _frames(1)
	assert_eq(_label.text, RunTimeFormat.format(_run.elapsed_ticks(), TPS))
	assert_true(_label.text == "0:01.00" or _label.text == "0:01.01", _label.text)
	assert_eq(_color(), _label.running_color)


func test_finished() -> void:
	await _move(-1.0)
	await _ticks(10)
	await _move(FINISH_Z - 1.0)
	await _frames(1)
	var result: RunResult = get_signal_parameters(_run, "run_finished")[0] as RunResult
	var expected: String = RunTimeFormat.format(result.raw_ticks, TPS)
	assert_eq(_label.text, expected)
	assert_eq(_color(), _label.finished_color)
	await _frames(30)
	assert_eq(_label.text, expected)
	assert_eq(_color(), _label.finished_color)


func test_live_sliders() -> void:
	await _move(-1.0)
	await _frames(1)
	_label.running_color = Color(0.1, 0.2, 0.9, 1.0)
	await _frames(1)
	assert_eq(_color(), Color(0.1, 0.2, 0.9, 1.0))
	_label.top_offset = 120.0
	await _frames(1)
	assert_eq(_label.offset_top, 120.0)
	_label.font_size = 40
	await _frames(1)
	assert_eq(_label.get_theme_font_size("font_size"), 40)


func test_default_layout() -> void:
	await _frames(1)
	assert_eq(_label.offset_top, 80.0)
	assert_eq(_label.get_theme_font_size("font_size"), 28)


func test_no_run() -> void:
	var label: RunTimerLabel = RunTimerLabel.new()
	_root.add_child(label)
	await _frames(2)
	assert_eq(label.text, "0:00.00")
	assert_eq(label.get_theme_color("font_color"), label.idle_color)
	assert_push_error_count(0)
	assert_engine_error_count(0)

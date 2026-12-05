extends GutTest
## RunResultsPanel: behaviours 13 to 16, 18 and the Sliders of
## workflow/plans/021-first-course.md.
## Start gate at the origin, finish gate at z = -20, both facing -Z, 8 x 6 m.
## A RunTargets with 4 dummies at x = 20, a RunResults and the panel.

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")
const PANEL_SCENE: PackedScene = preload("res://src/ui/run_results_panel.tscn")
const FINISH_Z: float = -20.0
const Y: float = 1.0
const RATE: int = 128

var _root: Node3D
var _tracked: Node3D
var _run: CourseRun
var _dummies: Array[Dummy] = []
var _results: RunResults
var _panel: RunResultsPanel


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
	_results = RunResults.new()
	_results.run = _run
	_root.add_child(_results)
	_panel = PANEL_SCENE.instantiate() as RunResultsPanel
	_panel.results = _results
	add_child_autofree(_panel)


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
	await _wait(1)


func _go_around() -> void:
	await _move(FINISH_Z - 1.0, 10.0)
	await _move(1.0, 10.0)
	await _move(1.0)


func _do_run(wait_ticks: int, kills: int) -> void:
	await _do_start()
	for i: int in kills:
		_dummies[i].take_hit(Hit.new(1000.0))
	await _wait(wait_ticks)
	await _do_finish()


func _line(node_name: String) -> Label:
	return _panel.get_node("Lines/" + node_name) as Label


func _color(node_name: String) -> Color:
	return _line(node_name).get_theme_color("font_color")


func test_default_layout() -> void:
	assert_eq(_panel.top_offset, 150.0)
	assert_eq(_panel.panel_width, 320.0)
	assert_eq(_panel.font_size, 20)
	assert_eq(_panel.background_color, Color(0.0, 0.0, 0.0, 0.55))
	assert_eq(_panel.text_color, Color(1.0, 1.0, 1.0, 1.0))
	assert_eq(_panel.better_color, Color(0.4, 0.9, 0.45, 1.0))
	assert_eq(_panel.worse_color, Color(1.0, 0.5, 0.45, 1.0))
	assert_eq(_panel.new_best_color, Color(1.0, 0.85, 0.3, 1.0))
	await _wait(1)
	assert_eq(_panel.offset_top, 150.0)
	assert_eq(_panel.offset_left, -160.0)
	assert_eq(_panel.offset_right, 160.0)
	assert_eq(_panel.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_hidden_idle_and_running() -> void:
	await _wait(2)
	assert_false(_panel.visible)
	await _do_start()
	await _wait(2)
	assert_false(_panel.visible)


func test_first_finish_with_misses() -> void:
	await _do_run(10, 2)
	var result: RunResult = _results.last_summary.result
	var final_text: String = RunTimeFormat.format(result.raw_ticks + 512, RATE)
	assert_true(_panel.visible)
	assert_eq(_line("Time").text, "Time " + RunTimeFormat.format(result.raw_ticks, RATE))
	assert_eq(_line("Penalty").text, "Penalty +4.00 (2 missed)")
	assert_eq(_line("Final").text, "Final " + final_text)
	assert_eq(_line("Best").text, "Best " + final_text)
	assert_false(_line("Delta").visible)
	assert_true(_line("NewBest").visible)
	assert_eq(_line("NewBest").text, "NEW BEST")
	assert_eq(_color("NewBest"), _panel.new_best_color)
	assert_eq(_color("Time"), _panel.text_color)


func test_slower_second_finish() -> void:
	await _do_run(10, 4)
	var best_text: String = _line("Best").text
	await _go_around()
	await _do_run(60, 4)
	var summary: RunSummary = _results.last_summary
	assert_eq(_line("Penalty").text, "Penalty +0.00")
	assert_true(_line("Delta").visible)
	assert_eq(_line("Delta").text, RunTimeFormat.format_delta(summary.delta_ticks(), RATE))
	assert_true(_line("Delta").text.begins_with("+"))
	assert_eq(_color("Delta"), _panel.worse_color)
	assert_false(_line("NewBest").visible)
	assert_eq(_line("Best").text, best_text)


func test_faster_third_finish() -> void:
	await _do_run(10, 4)
	await _go_around()
	await _do_run(60, 4)
	await _go_around()
	await _do_run(0, 4)
	var summary: RunSummary = _results.last_summary
	assert_true(_line("Delta").text.begins_with("-"))
	assert_eq(_color("Delta"), _panel.better_color)
	assert_true(_line("NewBest").visible)
	assert_eq(
		_line("Best").text, "Best " + RunTimeFormat.format(summary.result.final_ticks(), RATE)
	)


func test_restart_hides() -> void:
	await _do_run(5, 4)
	assert_true(_panel.visible)
	await _go_around()
	await _do_start()
	await _wait(1)
	assert_false(_panel.visible)


func test_live_sliders() -> void:
	await _do_run(5, 4)
	_panel.background_color = Color(0.2, 0.0, 0.0, 0.9)
	_panel.top_offset = 200.0
	_panel.panel_width = 400.0
	_panel.font_size = 30
	_panel.text_color = Color(0.1, 0.2, 0.3, 1.0)
	await _wait(1)
	var style: StyleBoxFlat = _panel.get_theme_stylebox("panel") as StyleBoxFlat
	assert_eq(style.bg_color, Color(0.2, 0.0, 0.0, 0.9))
	assert_eq(_panel.offset_top, 200.0)
	assert_eq(_panel.offset_left, -200.0)
	assert_eq(_panel.offset_right, 200.0)
	assert_eq(_line("Time").get_theme_font_size("font_size"), 30)
	assert_eq(_color("Time"), Color(0.1, 0.2, 0.3, 1.0))


func test_null_results_hidden_no_error() -> void:
	var panel: RunResultsPanel = PANEL_SCENE.instantiate() as RunResultsPanel
	add_child_autofree(panel)
	await _wait(2)
	assert_false(panel.visible)
	assert_push_error_count(0)
	assert_engine_error_count(0)

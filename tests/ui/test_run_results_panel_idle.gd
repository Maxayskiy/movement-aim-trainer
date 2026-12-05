extends GutTest
## RunResultsPanel style pass: behaviour 5 (Q15) of workflow/plans/044-audit-cleanup.md.
## The panel reads only RunResults.last_summary, so the tests set it directly.

const PANEL_SCENE: PackedScene = preload("res://src/ui/run_results_panel.tscn")
const RATE: int = 128
const MARKER: Color = Color(0.1, 0.2, 0.3, 1.0)

var _results: RunResults
var _panel: RunResultsPanel


func before_each() -> void:
	# Not in the tree: no run to connect to, the panel only reads last_summary.
	_results = autofree(RunResults.new())
	_panel = PANEL_SCENE.instantiate() as RunResultsPanel
	_panel.results = _results
	add_child_autofree(_panel)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


## A finish of `ticks` against a previous best (-1: none).
func _finish(ticks: int, previous_best: int) -> void:
	var summary: RunSummary = RunSummary.new()
	summary.result = RunResult.new(ticks, RATE)
	summary.previous_best_ticks = previous_best
	summary.is_new_best = previous_best < 0 or ticks < previous_best
	_results.last_summary = summary


func _color(line: String) -> Color:
	return (_panel.get_node("Lines/" + line) as Label).get_theme_color("font_color")


func test_idle_frames_leave_the_colours_alone() -> void:
	_finish(RATE * 10, -1)
	await _frames(2)
	assert_eq(_color("Time"), _panel.text_color, "styled after the finish")
	(_panel.get_node("Lines/Time") as Label).add_theme_color_override("font_color", MARKER)
	await _frames(10)
	assert_eq(_color("Time"), MARKER, "no style pass without a colour change")


func test_text_colour_edit_applies_next_frame() -> void:
	_finish(RATE * 10, -1)
	await _frames(2)
	_panel.text_color = Color(0.5, 0.6, 0.7, 1.0)
	await _frames(1)
	assert_eq(_color("Time"), Color(0.5, 0.6, 0.7, 1.0))


func test_rebuild_restyles_the_delta() -> void:
	_finish(RATE * 9, RATE * 10)
	await _frames(1)
	assert_eq(_color("Delta"), _panel.better_color, "faster than the best")
	_finish(RATE * 11, RATE * 9)
	await _frames(1)
	assert_eq(_color("Delta"), _panel.worse_color, "slower than the best")

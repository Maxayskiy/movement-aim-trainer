extends GutTest
## Behaviour 20 of workflow/plans/021-first-course.md: the movement course has
## a RunResults and the results panel.

const COURSE_PATH: String = "res://levels/movement_course/movement_course.tscn"

var _course: Node


func before_each() -> void:
	var scene: PackedScene = load(COURSE_PATH) as PackedScene
	_course = scene.instantiate()
	add_child_autofree(_course)


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func test_results_wiring() -> void:
	var run: CourseRun = _course.get_node("CourseRun") as CourseRun
	var results: RunResults = _course.get_node("RunResults") as RunResults
	var panel: RunResultsPanel = _course.get_node("UI/HUD/ResultsPanel") as RunResultsPanel
	assert_not_null(results)
	assert_not_null(panel)
	assert_eq(results.run, run)
	assert_eq(panel.results, results)
	await get_tree().process_frame
	assert_false(panel.visible, "hidden until a finish")

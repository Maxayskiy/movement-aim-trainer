extends GutTest
## Behaviours 1, 2, 16 and 17 and the Sliders of workflow/plans/043-run-targets.md:
## the movement course's run targets and kills line.

const COURSE_PATH: String = "res://levels/movement_course/movement_course.tscn"
const DUMMY_SCENE_PATH: String = "res://src/targets/dummy.tscn"
const RUN_CONFIG_PATH: String = "res://src/targets/run_dummy_config.tres"
const RANGE_CONFIG_PATH: String = "res://src/targets/dummy_config.tres"
const POS_TOL: float = 0.001
const VALUE_TOL: float = 0.001
const POSITIONS: Dictionary[String, Vector3] = {
	"R1": Vector3(-25.0, 0.0, -8.0),
	"R2": Vector3(-50.0, 0.0, 8.0),
	"R3": Vector3(-85.0, 0.0, -30.0),
	"R4": Vector3(-75.0, 0.0, -65.0),
}

var _course: Node


func before_each() -> void:
	var scene: PackedScene = load(COURSE_PATH) as PackedScene
	_course = scene.instantiate()
	add_child_autofree(_course)


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _targets() -> RunTargets:
	return _course.get_node_or_null("RunTargets") as RunTargets


func test_run_targets_layout() -> void:
	var targets: RunTargets = _targets()
	assert_not_null(targets, "RunTargets at the root")
	if targets == null:
		return
	var names: Array[String] = []
	for child: Node in targets.get_children():
		names.append(child.name)
	assert_eq(names, ["R1", "R2", "R3", "R4"])
	for target_name: String in POSITIONS:
		var dummy: Dummy = targets.get_node(target_name) as Dummy
		assert_not_null(dummy, target_name)
		assert_eq(dummy.scene_file_path, DUMMY_SCENE_PATH, target_name)
		assert_almost_eq(
			dummy.global_position, POSITIONS[target_name], Vector3.ONE * POS_TOL, target_name
		)
		assert_eq(dummy.config.resource_path, RUN_CONFIG_PATH, target_name)


func test_run_dummy_config() -> void:
	var run_config: DummyConfig = load(RUN_CONFIG_PATH) as DummyConfig
	var range_config: DummyConfig = load(RANGE_CONFIG_PATH) as DummyConfig
	assert_eq(run_config.color, Color(0.1, 0.8, 0.9, 1.0))
	assert_almost_eq(run_config.width, range_config.width, VALUE_TOL)
	assert_almost_eq(run_config.height, range_config.height, VALUE_TOL)
	assert_almost_eq(run_config.max_health, range_config.max_health, VALUE_TOL)


func test_wiring() -> void:
	var run: CourseRun = _course.get_node("CourseRun") as CourseRun
	assert_eq(run.targets, _targets())
	var kills: RunKillsLabel = _course.get_node_or_null("UI/HUD/RunKills") as RunKillsLabel
	assert_not_null(kills, "UI/HUD/RunKills")
	if kills != null:
		assert_eq(kills.run, run)


func test_hidden_at_spawn() -> void:
	for i: int in 10:
		await get_tree().physics_frame
	await get_tree().process_frame
	var targets: RunTargets = _targets()
	assert_not_null(targets)
	if targets != null:
		for child: Node in targets.get_children():
			assert_false((child as Dummy).visible, "%s hidden" % child.name)
	for child: Node in _course.get_node("Targets").get_children():
		assert_true((child as Dummy).visible, "%s visible" % child.name)


func test_penalty_default() -> void:
	var run: CourseRun = _course.get_node("CourseRun") as CourseRun
	assert_almost_eq(run.miss_penalty_seconds, 2.0, VALUE_TOL)

extends GutTest
## course_01: behaviours 1 to 8 and 20 of workflow/plans/021-first-course.md.

const COURSE_PATH: String = "res://levels/course_01/course_01.tscn"
const RUN_CONFIG_PATH: String = "res://src/targets/run_dummy_config.tres"
const POS_TOL: float = 0.001
## Highest ledge a jump climbs, from tests/movement/test_jump_ledge.gd.
const LEDGE_LIMIT: float = 1.613
const JUMP_APEX: float = 1.143
## Gap clears on equal heights at 400 and 450 ups, from test_bhop_gaps.gd.
const GAP_AT_400_UPS: float = 7.73
const GAP_AT_450_UPS: float = 8.73
const DUMMY_WIDTH: float = 0.813
const DUMMY_HEIGHT: float = 1.829

const TARGETS: Dictionary[String, Vector3] = {
	"T01": Vector3(-5.5, 4.0, -22.0),
	"T02": Vector3(5.5, 4.0, -37.0),
	"T03": Vector3(-5.5, 4.0, -52.0),
	"T04": Vector3(28.0, 4.0, -72.5),
	"T05": Vector3(66.0, 0.0, -52.0),
	"T06": Vector3(66.0, 1.0, -35.5),
	"T07": Vector3(66.0, 2.0, -17.5),
	"T08": Vector3(38.0, 2.0, -4.0),
	"T09": Vector3(24.0, 1.0, -4.0),
	"T10": Vector3(14.0, 0.0, -2.0),
}

var _course: Node3D
var _player: SUCC


func before_each() -> void:
	var scene: PackedScene = load(COURSE_PATH) as PackedScene
	_course = scene.instantiate() as Node3D
	add_child_autofree(_course)
	_player = _course.get_node("Player") as SUCC


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame
	await get_tree().process_frame


func _box(box_name: String) -> CourseBox:
	return _course.find_child(box_name, true, false) as CourseBox


## The box's extent on one axis as Vector2(min, max).
func _span(box: CourseBox, axis: int) -> Vector2:
	var half: float = box.size[axis] / 2.0
	return Vector2(box.global_position[axis] - half, box.global_position[axis] + half)


func _top(box: CourseBox) -> float:
	return _span(box, 1).y


func test_wiring() -> void:
	var run: CourseRun = _course.get_node("CourseRun") as CourseRun
	assert_eq(run.start_gate, _course.get_node("Gates/StartGate"))
	assert_eq(run.finish_gate, _course.get_node("Gates/FinishGate"))
	assert_eq(run.tracked, _course.get_node("Player/Collision"))
	assert_eq(run.respawn, _course.get_node("Player/Respawn"))
	assert_eq(run.targets, _course.get_node("RunTargets"))
	assert_eq(run.miss_penalty_seconds, 2.0)
	var results: RunResults = _course.get_node("RunResults") as RunResults
	assert_eq(results.run, run)
	assert_eq((_course.get_node("UI/HUD/RunTimer") as RunTimerLabel).run, run)
	assert_eq((_course.get_node("UI/HUD/RunKills") as RunKillsLabel).run, run)
	assert_eq((_course.get_node("UI/HUD/ResultsPanel") as RunResultsPanel).results, results)


func test_spawn() -> void:
	assert_almost_eq(_player.global_position, Vector3(0.0, 0.11, 8.0), Vector3.ONE * POS_TOL)
	assert_almost_eq(-_player.global_basis.z, Vector3(0.0, 0.0, -1.0), Vector3.ONE * POS_TOL)
	var start: CourseGate = _course.get_node("Gates/StartGate") as CourseGate
	var hull: Node3D = _player.get_node("Collision") as Node3D
	assert_gt(start.to_gate_local(hull.global_position).z, 0.0, "behind the start gate")
	await _wait(10)
	var run: CourseRun = _course.get_node("CourseRun") as CourseRun
	assert_eq(run.clock.state, RunClock.State.IDLE)


func test_gates() -> void:
	var start: CourseGate = _course.get_node("Gates/StartGate") as CourseGate
	assert_eq(start.kind, CourseGate.Kind.START)
	assert_eq(start.size, Vector2(10.0, 6.0))
	assert_almost_eq(start.global_position, Vector3.ZERO, Vector3.ONE * POS_TOL)
	assert_almost_eq(-start.global_basis.z, Vector3(0.0, 0.0, -1.0), Vector3.ONE * POS_TOL)
	var finish: CourseGate = _course.get_node("Gates/FinishGate") as CourseGate
	assert_eq(finish.kind, CourseGate.Kind.FINISH)
	assert_eq(finish.size, Vector2(10.0, 8.0))
	assert_almost_eq(finish.global_position, Vector3(7.0, 0.0, 7.0), Vector3.ONE * POS_TOL)
	assert_almost_eq(-finish.global_basis.z, Vector3(-1.0, 0.0, 0.0), Vector3.ONE * POS_TOL)


func test_bodies_are_course_boxes() -> void:
	var geometry: Node = _course.get_node("Geometry")
	var count: int = 0
	for node: Node in geometry.find_children("*", "StaticBody3D", true, false):
		count += 1
		assert_true(node is CourseBox, "%s is a CourseBox" % node.name)
	assert_gt(count, 0)
	assert_eq(geometry.find_children("*", "CSGShape3D", true, false).size(), 0, "no CSG")


func test_hurdles() -> void:
	var step_height: float = _player.config.step_height
	for i: int in range(1, 6):
		var hurdle: CourseBox = _box("Hurdle%d" % i)
		assert_not_null(hurdle, "Hurdle%d" % i)
		assert_almost_eq(hurdle.size.y, 0.6, POS_TOL)
		assert_almost_eq(_top(hurdle), 0.6, POS_TOL)
		assert_gt(hurdle.size.y, step_height)
		assert_lt(hurdle.size.y, JUMP_APEX)


func test_gaps() -> void:
	var edges: Array[CourseBox] = [_box("LegTwoFloor"), _box("P2"), _box("P3"), _box("P4")]
	var expected: Array[float] = [5.0, 6.5, 8.0]
	for i: int in 3:
		var gap: float = _span(edges[i + 1], 2).x - _span(edges[i], 2).y
		assert_almost_eq(gap, expected[i], POS_TOL, "gap %d" % i)
	assert_lt(expected[0], GAP_AT_400_UPS)
	assert_lt(expected[1], GAP_AT_400_UPS)
	assert_gt(expected[2], GAP_AT_400_UPS)
	assert_lt(expected[2], GAP_AT_450_UPS)


func test_ledges() -> void:
	var names: Array[String] = ["P4", "L1", "L2", "L3", "TopPlatform"]
	var tops: Array[float] = [0.0, 1.2, 2.4, 3.6, 4.8]
	for i: int in names.size():
		assert_almost_eq(_top(_box(names[i])), tops[i], POS_TOL, names[i])
		if i > 0:
			assert_lt(_top(_box(names[i])) - _top(_box(names[i - 1])), LEDGE_LIMIT, names[i])
		assert_almost_eq(_span(_box(names[i]), 1).x, -1.0, POS_TOL, "%s bottom" % names[i])


func test_ramp() -> void:
	var ramp: CourseBox = _box("SurfRamp")
	var normal: Vector3 = ramp.global_basis.y
	assert_almost_eq(normal, Vector3(0.0, 0.6, -0.8), Vector3.ONE * POS_TOL)
	assert_gt(normal.angle_to(Vector3.UP), _player.ramp_angle_threshold)
	var face_centre: Vector3 = ramp.global_position + normal * ramp.size.y / 2.0
	var up_slope: Vector3 = ramp.global_basis.z
	var half: float = ramp.size.z / 2.0
	var high: Vector3 = face_centre + up_slope * half
	var low: Vector3 = face_centre - up_slope * half
	assert_almost_eq(high.y, 4.2, POS_TOL)
	assert_almost_eq(high.z, 8.0, POS_TOL)
	assert_almost_eq(low.y, -1.8, POS_TOL)
	assert_almost_eq(low.z, 3.5, POS_TOL)
	assert_almost_eq(_span(ramp, 0), Vector2(12.0, 50.0), Vector2.ONE * POS_TOL)


func test_targets() -> void:
	var targets: RunTargets = _course.get_node("RunTargets") as RunTargets
	var names: Array[String] = []
	for child: Node in targets.get_children():
		names.append(child.name)
	var expected: Array[String] = []
	expected.assign(TARGETS.keys())
	assert_eq(names, expected)
	for target_name: String in TARGETS:
		var dummy: Dummy = targets.get_node(target_name) as Dummy
		assert_almost_eq(dummy.global_position, TARGETS[target_name], Vector3.ONE * POS_TOL)
		assert_eq(dummy.config.resource_path, RUN_CONFIG_PATH, target_name)
	await _wait(10)
	for dummy: Node in targets.get_children():
		assert_false((dummy as Dummy).visible, "%s hidden at spawn" % dummy.name)


## True if the boxes overlap with volume (touching faces don't count).
func _overlaps(a: AABB, b: AABB) -> bool:
	var inner: AABB = a.intersection(b)
	return inner.size.x > POS_TOL and inner.size.y > POS_TOL and inner.size.z > POS_TOL


func test_clear_path() -> void:
	var lanes: Array[AABB] = [
		AABB(Vector3(-4.5, 0.0, -72.0), Vector3(9.0, 3.0, 84.0)),
		AABB(Vector3(5.0, 0.0, -71.5), Vector3(55.0, 3.0, 9.0)),
	]
	var solids: Array[AABB] = []
	for target_name: String in TARGETS:
		var feet: Vector3 = TARGETS[target_name]
		var corner: Vector3 = feet - Vector3(DUMMY_WIDTH / 2.0, 0.0, DUMMY_WIDTH / 2.0)
		solids.append(AABB(corner, Vector3(DUMMY_WIDTH, DUMMY_HEIGHT, DUMMY_WIDTH)))
	for pillar: Node in _course.get_node("Geometry/Pillars").get_children():
		var box: CourseBox = pillar as CourseBox
		solids.append(AABB(box.global_position - box.size / 2.0, box.size))
	assert_eq(_course.get_node("Geometry/Pillars").get_child_count(), 6)
	for lane: AABB in lanes:
		for solid: AABB in solids:
			assert_false(_overlaps(lane, solid), "%s vs %s" % [lane, solid])

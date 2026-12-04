extends GutTest
## Behaviours 15 and 16 of workflow/plans/042-run-gates.md: the movement course's
## gates, run and timer.

const COURSE_PATH: String = "res://levels/movement_course/movement_course.tscn"
const POS_TOL: float = 0.001
const DIR_TOL: float = 0.001

var _course: Node


func before_each() -> void:
	var scene: PackedScene = load(COURSE_PATH) as PackedScene
	_course = scene.instantiate()
	add_child_autofree(_course)


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _start() -> CourseGate:
	return _course.get_node("Gates/StartGate") as CourseGate


func _finish() -> CourseGate:
	return _course.get_node("Gates/FinishGate") as CourseGate


func _run() -> CourseRun:
	return _course.get_node("CourseRun") as CourseRun


func _overlay() -> DebugOverlay:
	return _course.get_node("Player/DebugOverlay") as DebugOverlay


func _forward(gate: Node3D) -> Vector3:
	return -gate.global_transform.basis.z


func _toggle() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = "toggle_debug"
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_start_gate_layout() -> void:
	var gate: CourseGate = _start()
	assert_not_null(gate)
	assert_eq(gate.kind, CourseGate.Kind.START)
	assert_almost_eq(gate.global_position, Vector3(-6.0, 0.0, 0.0), Vector3.ONE * POS_TOL)
	assert_almost_eq(_forward(gate), Vector3(-1.0, 0.0, 0.0), Vector3.ONE * DIR_TOL)
	assert_eq(gate.size, Vector2(8.0, 6.0))
	assert_almost_eq(gate.global_transform.basis.get_scale(), Vector3.ONE, Vector3.ONE * DIR_TOL)


func test_finish_gate_layout() -> void:
	var gate: CourseGate = _finish()
	assert_not_null(gate)
	assert_eq(gate.kind, CourseGate.Kind.FINISH)
	assert_almost_eq(gate.global_position, Vector3(-80.0, 0.0, -92.0), Vector3.ONE * POS_TOL)
	assert_almost_eq(_forward(gate), Vector3(0.0, 0.0, -1.0), Vector3.ONE * DIR_TOL)
	assert_eq(gate.size, Vector2(13.0, 10.0))
	assert_almost_eq(gate.global_transform.basis.get_scale(), Vector3.ONE, Vector3.ONE * DIR_TOL)


func test_run_and_timer_exports() -> void:
	var run: CourseRun = _run()
	assert_not_null(run)
	assert_eq(run.get_parent(), _course, "CourseRun at the root")
	assert_same(run.start_gate, _start(), "start_gate")
	assert_same(run.finish_gate, _finish(), "finish_gate")
	assert_same(run.tracked, _course.get_node("Player/Collision"), "tracked")
	assert_same(run.respawn, _course.get_node("Player/Respawn"), "respawn")
	var timer: RunTimerLabel = _course.get_node("UI/HUD/RunTimer") as RunTimerLabel
	assert_not_null(timer)
	if timer:
		assert_same(timer.run, run, "RunTimer.run")


func test_spawn_is_behind_start_and_stays_idle() -> void:
	watch_signals(_run())
	var hull: Node3D = _course.get_node("Player/Collision") as Node3D
	assert_gt(_start().to_gate_local(hull.global_position).z, 0.0, "spawn behind the start gate")
	for i: int in 10:
		await get_tree().physics_frame
	await get_tree().process_frame
	assert_eq(_run().clock.state, RunClock.State.IDLE)
	assert_signal_not_emitted(_run(), "run_started")


func test_gates_show_only_with_the_f3_panel() -> void:
	(_overlay().get_node("Panel") as Control).visible = false
	await wait_process_frames(2)
	assert_false(_start().visual_visible, "start hidden")
	assert_false(_finish().visual_visible, "finish hidden")
	_toggle()
	await wait_process_frames(2)
	assert_true(_overlay().panel_visible, "panel on")
	assert_true(_start().visual_visible, "start visible")
	assert_true(_finish().visual_visible, "finish visible")

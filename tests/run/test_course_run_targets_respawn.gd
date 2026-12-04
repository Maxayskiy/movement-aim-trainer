extends GutTest
## CourseRun with run targets and the real player: behaviour 8 of
## workflow/plans/043-run-targets.md. Start gate at the origin, finish gate at
## z = -20, both facing -Z, 8 x 6 m. A RunTargets with 2 dummies at x = 10.

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")
const FINISH_Z: float = -20.0
const SPAWN_Y: float = 0.01

var _rig: MovementRig
var _player: SUCC
var _respawn: PlayerRespawn
var _run: CourseRun
var _dummies: Array[Dummy] = []


func before_each() -> void:
	_dummies.clear()
	_rig = MovementRig.new()
	add_child_autofree(_rig)
	_player = _rig.spawn(MovementRig.test_config(), Vector3(0.0, SPAWN_Y, 0.5))
	_respawn = _player.get_node("Respawn") as PlayerRespawn
	var targets: RunTargets = RunTargets.new()
	for i: int in 2:
		var dummy: Dummy = DUMMY_SCENE.instantiate() as Dummy
		dummy.position = Vector3(10.0, 0.0, -5.0 - float(i) * 4.0)
		targets.add_child(dummy)
		_dummies.append(dummy)
	_rig.add_child(targets)
	_run = CourseRun.new()
	_run.start_gate = _gate(CourseGate.Kind.START, Vector3.ZERO)
	_run.finish_gate = _gate(CourseGate.Kind.FINISH, Vector3(0.0, 0.0, FINISH_Z))
	_run.tracked = _player.get_node("Collision") as Node3D
	_run.respawn = _respawn
	_run.targets = targets
	_rig.add_child(_run)


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _gate(kind: CourseGate.Kind, at: Vector3) -> CourseGate:
	var gate: CourseGate = CourseGate.new()
	gate.kind = kind
	gate.size = Vector2(8.0, 6.0)
	gate.position = at
	_rig.add_child(gate)
	return gate


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame
	await get_tree().process_frame


func _start_run() -> void:
	_player.velocity = Vector3(0.0, 0.0, -10.0)
	for i: int in 64:
		await _wait(1)
		if _run.clock.state == RunClock.State.RUNNING:
			return
	fail_test("the run did not start")


func _assert_hidden(why: String) -> void:
	for dummy: Dummy in _dummies:
		assert_false(dummy.visible, why)
		assert_true((dummy.get_node("Collision") as CollisionShape3D).disabled, why)


func _assert_visible(why: String) -> void:
	for dummy: Dummy in _dummies:
		assert_true(dummy.visible, why)


func test_respawn_hides_targets() -> void:
	assert_true(await _rig.settle(), "settled")
	await _start_run()
	_assert_visible("visible during the run")
	_respawn.respawn()
	_assert_hidden("hidden after respawn")
	assert_eq(_run.clock.state, RunClock.State.IDLE)


func test_fall_hides_targets() -> void:
	assert_true(await _rig.settle(), "settled")
	await _start_run()
	_assert_visible("visible during the run")
	_player.global_position = Vector3(0.0, -31.0, _player.global_position.z)
	await _wait(2)
	_assert_hidden("hidden after a fall")
	assert_eq(_run.clock.state, RunClock.State.IDLE)

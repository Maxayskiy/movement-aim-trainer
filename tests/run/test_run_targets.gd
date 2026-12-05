extends GutTest
## RunTargets: behaviours 1, 2, 3, 5, 8 and 9 of workflow/plans/043-run-targets.md.
## A RunTargets built in code with 3 dummies and one plain Node3D child.

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")

var _targets: RunTargets
var _dummies: Array[Dummy] = []


func before_each() -> void:
	_dummies.clear()
	_targets = RunTargets.new()
	for i: int in 3:
		var dummy: Dummy = DUMMY_SCENE.instantiate() as Dummy
		dummy.position = Vector3(float(i) * 2.0, 0.0, -10.0)
		_targets.add_child(dummy)
		_dummies.append(dummy)
	_targets.add_child(Node3D.new())
	watch_signals(_targets)
	add_child_autofree(_targets)


func _collision_disabled(dummy: Dummy) -> bool:
	return (dummy.get_node("Collision") as CollisionShape3D).disabled


func test_ready_despawns_and_owns() -> void:
	assert_eq(_targets.total, 3, "the Node3D is ignored")
	for dummy: Dummy in _dummies:
		assert_true(dummy.run_owned)
		assert_false(dummy.visible)
		assert_true(_collision_disabled(dummy))


func test_spawn_all() -> void:
	_targets.spawn_all()
	for dummy: Dummy in _dummies:
		assert_true(dummy.visible)
		assert_false(_collision_disabled(dummy))
		assert_true(dummy.health.alive)
	assert_eq(_targets.killed, 0)
	assert_signal_emitted_with_parameters(_targets, "kills_changed", [0, 3])


func test_kill_counts_once() -> void:
	_targets.spawn_all()
	_dummies[0].take_hit(Hit.new(1000.0))
	assert_eq(_targets.killed, 1)
	assert_signal_emit_count(_targets, "kills_changed", 2)
	assert_signal_emitted_with_parameters(_targets, "kills_changed", [1, 3])
	_dummies[0].take_hit(Hit.new(1000.0))
	assert_eq(_targets.killed, 1, "a dead target ignores hits")
	assert_signal_emit_count(_targets, "kills_changed", 2)


func test_despawn_keeps_count_until_spawn() -> void:
	_targets.spawn_all()
	_dummies[1].take_hit(Hit.new(1000.0))
	_targets.despawn_all()
	for dummy: Dummy in _dummies:
		assert_false(dummy.visible)
		assert_true(_collision_disabled(dummy))
	assert_eq(_targets.killed, 1)
	_targets.spawn_all()
	for dummy: Dummy in _dummies:
		assert_true(dummy.health.alive)
		assert_true(dummy.visible)
	assert_eq(_targets.killed, 0)


func test_no_dummies() -> void:
	var empty: RunTargets = RunTargets.new()
	empty.add_child(Node3D.new())
	watch_signals(empty)
	add_child_autofree(empty)
	assert_eq(empty.total, 0)
	empty.spawn_all()
	assert_signal_emitted_with_parameters(empty, "kills_changed", [0, 0])

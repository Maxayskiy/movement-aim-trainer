extends GutTest
## Dummy's run_owned mode: behaviours 1 to 4 of workflow/plans/043-run-targets.md.
## A dummy.tscn instance in the tree, respawn_delay 1.0, kills from take_hit(1000).

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")
const CONFIG_PATH: String = "res://src/targets/dummy_config.tres"
const TPS: int = 128
const HEALTH_TOL: float = 0.001

var _dummy: Dummy


func before_each() -> void:
	_dummy = DUMMY_SCENE.instantiate() as Dummy
	var config: DummyConfig = (load(CONFIG_PATH) as DummyConfig).duplicate() as DummyConfig
	config.respawn_delay = 1.0
	_dummy.config = config
	add_child_autofree(_dummy)
	watch_signals(_dummy)
	await _ticks(1)


func _ticks(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame
	await get_tree().process_frame


func _collision_disabled() -> bool:
	return (_dummy.get_node("Collision") as CollisionShape3D).disabled


func test_unowned_still_respawns() -> void:
	assert_false(_dummy.run_owned, "run_owned defaults to false")
	_dummy.take_hit(Hit.new(1000.0))
	assert_false(_dummy.visible, "hidden when killed")
	await _ticks(TPS)
	assert_signal_emit_count(_dummy, "respawned", 1)
	assert_true(_dummy.visible)
	assert_false(_collision_disabled())
	assert_true(_dummy.health.alive)


func test_run_owned_stays_dead() -> void:
	_dummy.run_owned = true
	_dummy.take_hit(Hit.new(1000.0))
	await _ticks(300)
	assert_false(_dummy.visible)
	assert_true(_collision_disabled())
	assert_false(_dummy.health.alive)
	assert_signal_not_emitted(_dummy, "respawned")


func test_despawn_live_dummy() -> void:
	_dummy.run_owned = true
	_dummy.despawn()
	assert_false(_dummy.visible)
	assert_true(_collision_disabled())
	assert_true(_dummy.health.alive, "despawn doesn't kill")
	assert_signal_not_emitted(_dummy, "died")
	await _ticks(2)
	assert_false(_dummy.visible, "stays hidden")


func test_spawn_after_kill() -> void:
	_dummy.run_owned = true
	_dummy.take_hit(Hit.new(1000.0))
	await _ticks(2)
	_dummy.spawn()
	assert_true(_dummy.visible)
	assert_false(_collision_disabled())
	assert_true(_dummy.health.alive)
	assert_almost_eq(_dummy.health.health, 100.0, HEALTH_TOL)
	assert_signal_not_emitted(_dummy, "respawned")


func test_spawn_heals() -> void:
	_dummy.run_owned = true
	_dummy.take_hit(Hit.new(40.0))
	assert_almost_eq(_dummy.health.health, 60.0, HEALTH_TOL)
	_dummy.spawn()
	assert_almost_eq(_dummy.health.health, 100.0, HEALTH_TOL)
	assert_true(_dummy.visible)
	assert_signal_not_emitted(_dummy, "respawned")

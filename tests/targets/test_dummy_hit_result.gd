extends GutTest
## Dummy.take_hit write-back: behaviour 2 and 3 of workflow/plans/045-hit-contract.md.

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")
const CONFIG_PATH: String = "res://src/targets/dummy_config.tres"

var _dummy: Dummy


func before_each() -> void:
	_dummy = _make_dummy(100.0)


func _make_dummy(max_health: float) -> Dummy:
	var config: DummyConfig = (load(CONFIG_PATH) as DummyConfig).duplicate() as DummyConfig
	config.max_health = max_health
	var dummy: Dummy = DUMMY_SCENE.instantiate() as Dummy
	dummy.config = config
	add_child_autofree(dummy)
	return dummy


func _hit(dummy: Dummy, damage: float) -> Hit:
	var hit: Hit = Hit.new(damage)
	dummy.take_hit(hit)
	return hit


func test_damaged_then_killed_then_ignored() -> void:
	for i: int in 3:
		var hit: Hit = _hit(_dummy, 25.0)
		assert_eq(hit.result, Hit.Result.DAMAGED, "hit %d result" % (i + 1))
		assert_eq(hit.dealt, 25.0, "hit %d dealt" % (i + 1))
	var kill: Hit = _hit(_dummy, 25.0)
	assert_eq(kill.result, Hit.Result.KILLED, "hit 4 result")
	assert_eq(kill.dealt, 25.0, "hit 4 dealt")
	var dead: Hit = _hit(_dummy, 25.0)
	assert_eq(dead.result, Hit.Result.IGNORED, "hit 5 (dead) result")
	assert_eq(dead.dealt, 0.0, "hit 5 (dead) dealt")


func test_zero_damage_is_ignored() -> void:
	assert_eq(_hit(_dummy, 0.0).result, Hit.Result.IGNORED)


func test_overkill_is_removed_from_dealt() -> void:
	var dummy: Dummy = _make_dummy(30.0)
	var hit: Hit = _hit(dummy, 100.0)
	assert_eq(hit.result, Hit.Result.KILLED, "result")
	assert_eq(hit.dealt, 30.0, "dealt")
	assert_eq(hit.damage, 100.0, "offered damage unchanged")

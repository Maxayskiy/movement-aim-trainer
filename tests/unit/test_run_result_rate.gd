extends GutTest
## RunResult tick rate default: behaviour 11 (Q21) of workflow/plans/044-audit-cleanup.md.

var _saved_rate: int


func before_each() -> void:
	_saved_rate = Engine.physics_ticks_per_second


func after_each() -> void:
	Engine.physics_ticks_per_second = _saved_rate


func test_default_rate_follows_the_engine() -> void:
	Engine.physics_ticks_per_second = 60
	assert_eq(RunResult.new().tick_rate, 60, "_init default")
	assert_eq(RunResult.new(5).tick_rate, 60, "_init default with ticks given")

class_name RunResult
extends RefCounted
## One finished run: plain data, so a later stage chain can list and add up results.

## Finish tick - start tick.
var raw_ticks: int = 0
## Physics ticks per second at the finish.
var tick_rate: int = Engine.physics_ticks_per_second
## Run targets in the level (0: no targets).
var targets_total: int = 0
## Run targets killed during the run.
var targets_killed: int = 0
## Time added for targets not killed.
var penalty_ticks: int = 0


func _init(ticks: int = 0, rate: int = Engine.physics_ticks_per_second) -> void:
	raw_ticks = ticks
	tick_rate = rate


func seconds() -> float:
	return float(raw_ticks) / float(tick_rate)


func missed() -> int:
	return targets_total - targets_killed


## Raw time plus the penalty.
func final_ticks() -> int:
	return raw_ticks + penalty_ticks

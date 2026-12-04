class_name RunResult
extends RefCounted
## One finished run: plain data, so a later stage chain can list and add up results.

## Finish tick - start tick.
var raw_ticks: int = 0
## Physics ticks per second at the finish.
var tick_rate: int = 128


func _init(ticks: int = 0, rate: int = 128) -> void:
	raw_ticks = ticks
	tick_rate = rate


func seconds() -> float:
	return float(raw_ticks) / float(tick_rate)

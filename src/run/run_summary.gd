class_name RunSummary
extends RefCounted
## One finish for the results panel: the run's result and how it compares to
## the session best. Plain data.

var result: RunResult
## The session best before this run. -1: none.
var previous_best_ticks: int = -1
var is_new_best: bool = false


func has_previous_best() -> bool:
	return previous_best_ticks >= 0


## The session best after this run.
func best_ticks() -> int:
	if is_new_best:
		return result.final_ticks()
	return previous_best_ticks


## Final time minus the previous best. Only valid when has_previous_best().
func delta_ticks() -> int:
	return result.final_ticks() - previous_best_ticks

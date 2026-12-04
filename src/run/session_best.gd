class_name SessionBest
extends RefCounted
## The lowest final time (raw plus penalty, in ticks) recorded this session.

## -1: no run recorded yet.
var best_ticks: int = -1


func has_best() -> bool:
	return best_ticks >= 0


## Stores the time if it is the first or strictly lower. Returns true if stored.
func record(final_ticks: int) -> bool:
	if has_best() and final_ticks >= best_ticks:
		return false
	best_ticks = final_ticks
	return true

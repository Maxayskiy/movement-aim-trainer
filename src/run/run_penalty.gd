class_name RunPenalty
extends RefCounted
## The time penalty for targets not killed, in whole physics ticks.


## missed x the ticks of one miss (seconds_each rounded to whole ticks).
## Missed below 0 counts as 0.
static func ticks(missed: int, seconds_each: float, tick_rate: int) -> int:
	return maxi(missed, 0) * roundi(seconds_each * tick_rate)

class_name RunTimeFormat
extends RefCounted
## Run time text: m:ss.mm, truncated, never rounded. Penalty text: +s.mm. Delta text: ±s.mm.


static func format(ticks: int, tick_rate: int) -> String:
	@warning_ignore("integer_division")
	var centis: int = ticks * 100 / tick_rate
	@warning_ignore("integer_division")
	var minutes: int = centis / 6000
	@warning_ignore("integer_division")
	var secs: int = (centis / 100) % 60
	return "%d:%02d.%02d" % [minutes, secs, centis % 100]


## Penalty text: +s.mm, truncated, no minutes.
static func format_penalty(ticks: int, tick_rate: int) -> String:
	@warning_ignore("integer_division")
	var centis: int = ticks * 100 / tick_rate
	@warning_ignore("integer_division")
	return "+%d.%02d" % [centis / 100, centis % 100]


## Difference text: -s.mm or +s.mm, truncated. Zero is +0.00.
static func format_delta(ticks: int, tick_rate: int) -> String:
	var sign_text: String = "-" if ticks < 0 else "+"
	@warning_ignore("integer_division")
	var centis: int = absi(ticks) * 100 / tick_rate
	@warning_ignore("integer_division")
	return "%s%d.%02d" % [sign_text, centis / 100, centis % 100]

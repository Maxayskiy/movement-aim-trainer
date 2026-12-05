class_name TuningUnits
extends RefCounted
## Pure logic of the dev tuning panel: stored (metres) <-> display (Source units),
## the copy text and the debug-build gate.

const COPY_COMMENT_GAP: String = "  # "
const WHOLE_TOL: float = 0.005
const FRACTION_DIGITS: int = 6


## Stored value (m) to what the panel shows.
static func to_display(stored: float, unit: TuningEntry.Unit) -> float:
	if unit == TuningEntry.Unit.NONE:
		return stored
	return stored * SUCCConfig.SOURCE_MULT


## What the panel shows to the stored value (m).
static func to_stored(display: float, unit: TuningEntry.Unit) -> float:
	if unit == TuningEntry.Unit.NONE:
		return display
	return display / SUCCConfig.SOURCE_MULT


static func suffix(unit: TuningEntry.Unit) -> String:
	match unit:
		TuningEntry.Unit.U:
			return "u"
		TuningEntry.Unit.U_PER_S:
			return "u/s"
		TuningEntry.Unit.U_PER_S2:
			return "u/s²"
	return ""


## A number without a useless ".0": 800.0 -> "800", 157.48 -> "157.48".
static func format_number(value: float) -> String:
	if absf(value - roundf(value)) < WHOLE_TOL:
		return str(int(roundf(value)))
	return String.num(value, FRACTION_DIGITS)


## One line per entry: "name = stored  # display unit". Unitless and bool
## values have no comment.
static func copy_text(config: SUCCConfig, list: TuningList) -> String:
	var lines: PackedStringArray = []
	for entry: TuningEntry in list.entries:
		var stored: Variant = config.get(entry.property)
		if typeof(stored) == TYPE_BOOL:
			lines.append("%s = %s" % [entry.property, str(stored).to_lower()])
			continue
		var value: float = stored
		var line: String = "%s = %s" % [entry.property, format_number(value)]
		if entry.unit != TuningEntry.Unit.NONE:
			var shown: String = format_number(to_display(value, entry.unit))
			line += COPY_COMMENT_GAP + shown + " " + suffix(entry.unit)
		lines.append(line)
	return "\n".join(lines)


## Behaviour 1: the panel exists only in debug builds.
static func allowed(debug_build: bool) -> bool:
	return debug_build

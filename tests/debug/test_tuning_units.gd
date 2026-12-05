extends GutTest
## TuningUnits: stored (metres) <-> display (Source units), copy text, debug gate.
## workflow/plans/015-tuning-panel.md.

const ROUND_TRIP_TOL: float = 1e-4
const DISPLAY_TOL: float = 0.01


func _entry(property: StringName, unit: TuningEntry.Unit, label: String = "") -> TuningEntry:
	var entry: TuningEntry = TuningEntry.new()
	entry.property = property
	entry.label = label
	entry.unit = unit
	return entry


func test_gravity_shows_as_800() -> void:
	assert_almost_eq(TuningUnits.to_display(20.32, TuningEntry.Unit.U_PER_S2), 800.0, 0.1)


func test_speed_shows_as_400() -> void:
	assert_almost_eq(TuningUnits.to_display(10.16, TuningEntry.Unit.U_PER_S), 400.0, 0.1)


func test_length_shows_as_45() -> void:
	assert_almost_eq(TuningUnits.to_display(1.143, TuningEntry.Unit.U), 45.0, DISPLAY_TOL)


func test_unitless_shows_as_stored() -> void:
	assert_eq(TuningUnits.to_display(7.5, TuningEntry.Unit.NONE), 7.5)


func test_display_to_stored() -> void:
	assert_almost_eq(
		TuningUnits.to_stored(600.0, TuningEntry.Unit.U_PER_S), 600.0 / 39.37, ROUND_TRIP_TOL
	)


func test_round_trip_keeps_value_for_every_unit() -> void:
	for unit: TuningEntry.Unit in TuningEntry.Unit.values():
		var display: float = TuningUnits.to_display(3.217, unit)
		assert_almost_eq(TuningUnits.to_stored(display, unit), 3.217, ROUND_TRIP_TOL)


func test_suffix_per_unit() -> void:
	assert_eq(TuningUnits.suffix(TuningEntry.Unit.NONE), "")
	assert_eq(TuningUnits.suffix(TuningEntry.Unit.U), "u")
	assert_eq(TuningUnits.suffix(TuningEntry.Unit.U_PER_S), "u/s")
	assert_eq(TuningUnits.suffix(TuningEntry.Unit.U_PER_S2), "u/s²")


func test_copy_text_has_one_line_per_entry_in_list_order() -> void:
	var config: SUCCConfig = SUCCConfig.new()
	config.gravity = 20.32
	config.max_speed = 10.16
	config.acceleration = 7.5
	config.bhop_buffered_jump = true
	var list: TuningList = TuningList.new()
	list.entries = [
		_entry(&"max_speed", TuningEntry.Unit.U_PER_S),
		_entry(&"gravity", TuningEntry.Unit.U_PER_S2),
		_entry(&"acceleration", TuningEntry.Unit.NONE),
		_entry(&"bhop_buffered_jump", TuningEntry.Unit.NONE),
	]
	var lines: PackedStringArray = TuningUnits.copy_text(config, list).split("\n", false)
	assert_eq(lines.size(), 4)
	assert_eq(lines[0], "max_speed = 10.16  # 400 u/s")
	assert_eq(lines[1], "gravity = 20.32  # 800 u/s²")
	assert_eq(lines[2], "acceleration = 7.5")
	assert_eq(lines[3], "bhop_buffered_jump = true")


func test_format_number_drops_a_zero_fraction() -> void:
	assert_eq(TuningUnits.format_number(800.0), "800")
	assert_eq(TuningUnits.format_number(44.99996), "45")
	assert_eq(TuningUnits.format_number(157.48), "157.48")


func test_allowed_only_in_a_debug_build() -> void:
	assert_true(TuningUnits.allowed(true))
	assert_false(TuningUnits.allowed(false))

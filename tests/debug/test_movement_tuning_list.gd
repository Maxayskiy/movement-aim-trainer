extends GutTest
## movement_tuning.tres: the 13 rows of the dev tuning panel, in order, each one
## a real SUCCConfig property whose file default sits inside its slider range.
## workflow/plans/015-tuning-panel.md.

const LIST_PATH: String = "res://src/debug/movement_tuning.tres"
const CONFIG_PATH: String = "res://src/player/player_config.tres"
const EXPECTED: Array[StringName] = [
	&"gravity",
	&"jump_height",
	&"bhop_buffered_jump",
	&"acceleration",
	&"friction",
	&"stop_speed",
	&"max_speed",
	&"air_acceleration",
	&"max_air_speed",
	&"enforce_max_velocity",
	&"max_velocity",
	&"crouch_speed_modifier",
	&"sprint_speed_modifier",
]

var _list: TuningList
var _config: SUCCConfig


func before_all() -> void:
	_list = load(LIST_PATH) as TuningList
	_config = ResourceLoader.load(CONFIG_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as SUCCConfig


func _property_type(property: StringName) -> int:
	for info: Dictionary in SUCCConfig.new().get_property_list():
		if info["name"] == String(property):
			return info["type"]
	return TYPE_NIL


func test_list_loads() -> void:
	assert_not_null(_list)


func test_has_the_13_entries_in_order() -> void:
	var names: Array[StringName] = []
	for entry: TuningEntry in _list.entries:
		names.append(entry.property)
	assert_eq(names, EXPECTED)


func test_every_property_exists_on_the_config() -> void:
	for entry: TuningEntry in _list.entries:
		assert_ne(_property_type(entry.property), TYPE_NIL, "%s exists" % entry.property)


func test_every_entry_has_a_label() -> void:
	for entry: TuningEntry in _list.entries:
		assert_ne(entry.label, "", "%s label" % entry.property)


func test_bool_entries_are_on_bool_properties_only() -> void:
	var bools: Array[StringName] = [&"bhop_buffered_jump", &"enforce_max_velocity"]
	for entry: TuningEntry in _list.entries:
		var is_bool: bool = _property_type(entry.property) == TYPE_BOOL
		assert_eq(is_bool, bools.has(entry.property), "%s type" % entry.property)
		if not is_bool:
			assert_eq(_property_type(entry.property), TYPE_FLOAT, "%s is a float" % entry.property)


func test_float_entries_have_a_sane_range_and_the_default_inside_it() -> void:
	for entry: TuningEntry in _list.entries:
		if _property_type(entry.property) != TYPE_FLOAT:
			continue
		assert_lt(entry.min_value, entry.max_value, "%s min < max" % entry.property)
		assert_gt(entry.step, 0.0, "%s step" % entry.property)
		var stored: float = _config.get(entry.property)
		var shown: float = TuningUnits.to_display(stored, entry.unit)
		assert_between(shown, entry.min_value, entry.max_value, "%s default" % entry.property)

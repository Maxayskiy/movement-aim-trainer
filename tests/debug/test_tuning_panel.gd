extends GutTest
## TuningPanel: toggling, mouse mode, rows, live writes, reset and session-only
## values. workflow/plans/015-tuning-panel.md.

const CONFIG_PATH: String = "res://src/player/player_config.tres"
const LIST_PATH: String = "res://src/debug/movement_tuning.tres"
const VALUE_TOL: float = 1e-6

var _rig: MovementRig
var _player: SUCC
var _config: SUCCConfig
var _panel: TuningPanel
var _file: SUCCConfig
var _list: TuningList


func before_each() -> void:
	_file = ResourceLoader.load(CONFIG_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as SUCCConfig
	_list = load(LIST_PATH) as TuningList
	_config = (load(CONFIG_PATH) as SUCCConfig).duplicate() as SUCCConfig
	_rig = MovementRig.new()
	add_child_autofree(_rig)
	_player = _rig.spawn(_config)
	_panel = _player.get_node("TuningPanel") as TuningPanel
	await wait_process_frames(2)


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _press(action: String) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _assert_config_equals_file(message: String) -> void:
	for entry: TuningEntry in _list.entries:
		var want: Variant = _file.get(entry.property)
		var got: Variant = _config.get(entry.property)
		assert_eq(got, want, "%s %s" % [message, entry.property])


func test_starts_closed() -> void:
	assert_false(_panel.is_open)
	assert_false((_panel.get_node("Backdrop") as Control).visible)


func test_toggle_opens_then_closes() -> void:
	_press("toggle_tuning")
	assert_true(_panel.is_open, "first press opens")
	_press("toggle_tuning")
	assert_false(_panel.is_open, "second press closes")


func test_escape_closes() -> void:
	_press("toggle_tuning")
	_press("ui_cancel")
	assert_false(_panel.is_open)


func test_escape_while_closed_does_nothing() -> void:
	_press("ui_cancel")
	assert_false(_panel.is_open)


func test_open_asks_for_a_free_mouse_and_close_for_a_captured_one() -> void:
	_press("toggle_tuning")
	assert_eq(_panel.requested_mouse_mode, Input.MOUSE_MODE_VISIBLE)
	_press("toggle_tuning")
	assert_eq(_panel.requested_mouse_mode, Input.MOUSE_MODE_CAPTURED)


func test_backdrop_covers_the_screen_and_stops_clicks() -> void:
	_press("toggle_tuning")
	var backdrop: Control = _panel.get_node("Backdrop") as Control
	assert_true(backdrop.visible)
	assert_eq(backdrop.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_eq(backdrop.anchor_right, 1.0)
	assert_eq(backdrop.anchor_bottom, 1.0)


func test_one_row_per_entry_showing_its_default() -> void:
	assert_eq(_panel.rows.size(), _list.entries.size())
	for row: TuningRow in _panel.rows:
		var want: float = TuningUnits.to_display(
			float(_file.get(row.entry.property)), row.entry.unit
		)
		if row.is_bool:
			assert_eq(row.default_label.text, "on" if _file.get(row.entry.property) else "off")
		else:
			assert_eq(row.default_label.text, "(%s)" % TuningUnits.format_number(want))


func test_building_and_opening_leave_every_config_value_exact() -> void:
	_press("toggle_tuning")
	await wait_process_frames(2)
	_assert_config_equals_file("after open")


func test_max_speed_row_writes_the_config_at_once() -> void:
	var row: TuningRow = _panel.row_for(&"max_speed")
	row.slider.value = 600.0
	assert_almost_eq(_config.max_speed, 600.0 / SUCCConfig.SOURCE_MULT, VALUE_TOL)


func test_typed_number_writes_the_config_at_once() -> void:
	var row: TuningRow = _panel.row_for(&"stop_speed")
	row.edit.text = "123.5"
	row.edit.text_submitted.emit("123.5")
	assert_almost_eq(_config.stop_speed, 123.5 / SUCCConfig.SOURCE_MULT, VALUE_TOL)
	assert_eq(row.slider.value, 124.0, "slider follows, snapped")


func test_checkbox_writes_a_bool() -> void:
	var row: TuningRow = _panel.row_for(&"enforce_max_velocity")
	row.check.button_pressed = true
	assert_true(_config.enforce_max_velocity)


func test_reset_restores_every_value() -> void:
	for row: TuningRow in _panel.rows:
		if row.is_bool:
			row.check.button_pressed = not row.check.button_pressed
		else:
			row.slider.value = row.slider.max_value
	_panel.reset_to_defaults()
	_assert_config_equals_file("after reset")
	var speed_row: TuningRow = _panel.row_for(&"max_speed")
	assert_eq(speed_row.slider.value, 400.0)


func test_copy_values_puts_the_text_on_the_clipboard() -> void:
	_panel.copy_values()
	assert_eq(_panel.last_copied, TuningUnits.copy_text(_config, _list))
	assert_string_contains(_panel.last_copied, "max_speed = 10.16  # 400 u/s")


func test_edits_stay_in_the_session() -> void:
	_panel.row_for(&"gravity").slider.value = 400.0
	var cached: SUCCConfig = (
		ResourceLoader.load(CONFIG_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as SUCCConfig
	)
	assert_eq(cached.gravity, _file.gravity, "file value unchanged")
	_player.get_node("Respawn").call("respawn")
	assert_almost_eq(_config.gravity, 400.0 / SUCCConfig.SOURCE_MULT, VALUE_TOL)


func test_escape_closes_while_a_number_box_has_focus() -> void:
	_press("toggle_tuning")
	var row: TuningRow = _panel.row_for(&"gravity")
	row.edit.grab_focus()
	assert_true(row.edit.has_focus(), "number box focused")
	var event: InputEventKey = InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.physical_keycode = KEY_ESCAPE
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	assert_false(_panel.is_open)

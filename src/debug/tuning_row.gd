class_name TuningRow
extends HBoxContainer
## One row of the dev tuning panel: label, slider, number box and the default
## (bool values: a checkbox). Writes its SUCCConfig property the moment it
## changes. Building or refreshing a row never writes the config.

const LABEL_WIDTH: float = 130.0
const SLIDER_WIDTH: float = 130.0
const EDIT_WIDTH: float = 80.0
const UNIT_WIDTH: float = 40.0

var entry: TuningEntry
var is_bool: bool = false
var slider: HSlider
var edit: LineEdit
var check: CheckBox
var default_label: Label

var _config: SUCCConfig
var _default: Variant


## Builds the controls for entry. default_value is the file value, stored units.
func setup(tuning_entry: TuningEntry, config: SUCCConfig, default_value: Variant) -> void:
	entry = tuning_entry
	_config = config
	_default = default_value
	is_bool = typeof(default_value) == TYPE_BOOL
	var name_label: Label = Label.new()
	name_label.text = entry.label
	name_label.custom_minimum_size.x = LABEL_WIDTH
	add_child(name_label)
	if is_bool:
		_build_check()
	else:
		_build_slider()
	default_label = Label.new()
	default_label.text = _default_text()
	add_child(default_label)
	refresh()


## Shows the config's current value, without writing it.
func refresh() -> void:
	if is_bool:
		check.set_pressed_no_signal(_config.get(entry.property))
		return
	var shown: float = TuningUnits.to_display(_config.get(entry.property), entry.unit)
	slider.set_value_no_signal(shown)
	edit.text = TuningUnits.format_number(shown)


## Writes a value in display units to the config and shows it.
func set_display_value(display: float) -> void:
	_config.set(entry.property, TuningUnits.to_stored(display, entry.unit))
	refresh()


## Writes the file default back to the config and shows it.
func apply_default() -> void:
	_config.set(entry.property, _default)
	refresh()


func _build_check() -> void:
	check = CheckBox.new()
	check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	check.toggled.connect(_on_check_toggled)
	add_child(check)


func _build_slider() -> void:
	slider = HSlider.new()
	slider.min_value = entry.min_value
	slider.max_value = entry.max_value
	slider.step = entry.step
	slider.custom_minimum_size.x = SLIDER_WIDTH
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(_on_slider_changed)
	add_child(slider)
	edit = LineEdit.new()
	edit.custom_minimum_size.x = EDIT_WIDTH
	edit.text_submitted.connect(_on_edit_submitted)
	edit.focus_exited.connect(_on_edit_focus_exited)
	add_child(edit)
	var unit_label: Label = Label.new()
	unit_label.text = TuningUnits.suffix(entry.unit)
	unit_label.custom_minimum_size.x = UNIT_WIDTH
	add_child(unit_label)


func _default_text() -> String:
	if is_bool:
		return "on" if _default else "off"
	var shown: float = TuningUnits.to_display(_default, entry.unit)
	return "(%s)" % TuningUnits.format_number(shown)


func _on_check_toggled(pressed: bool) -> void:
	_config.set(entry.property, pressed)


func _on_slider_changed(value: float) -> void:
	_config.set(entry.property, TuningUnits.to_stored(value, entry.unit))
	edit.text = TuningUnits.format_number(value)


func _on_edit_submitted(text: String) -> void:
	if text.is_valid_float():
		set_display_value(text.to_float())
	else:
		refresh()
	edit.release_focus()


func _on_edit_focus_exited() -> void:
	_on_edit_submitted(edit.text)

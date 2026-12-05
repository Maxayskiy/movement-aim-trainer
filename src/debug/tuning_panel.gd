class_name TuningPanel
extends CanvasLayer
## Dev-only panel for tuning the player's SUCCConfig live (F1). Debug builds only.
## Open: the mouse is free and a backdrop absorbs clicks, so SUCC does not recapture it.
## Values are session-only: nothing is written to disk.

## The values to tune, one row each.
@export var tuning: TuningList
## The file the defaults are read from, ignoring edits to the cached copy.
@export_file("*.tres") var defaults_path: String = "res://src/player/player_config.tres"
## Opens at start (for the proof screenshot).
@export var start_open: bool = false
@export_range(240.0, 800.0, 1.0) var panel_width: float = 420.0
@export_range(10, 32, 1) var font_size: int = 16

var is_open: bool = false
## The mouse mode the panel last asked for.
var requested_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_CAPTURED
var rows: Array[TuningRow] = []
## The text the last copy put on the clipboard (headless has no clipboard to read).
var last_copied: String = ""

var _player: SUCC
var _defaults: SUCCConfig
var _theme: Theme = Theme.new()
var _last_panel_width: float = NAN
var _last_font_size: int = -1

@onready var _backdrop: Control = $Backdrop
@onready var _panel: PanelContainer = $Panel
@onready var _rows_box: VBoxContainer = $Panel/VBox/Scroll/Rows
@onready var _reset_button: Button = $Panel/VBox/Buttons/Reset
@onready var _copy_button: Button = $Panel/VBox/Buttons/Copy


func _ready() -> void:
	if not TuningUnits.allowed(OS.is_debug_build()):
		queue_free()
		return
	_player = get_parent() as SUCC
	if _player == null:
		push_error("TuningPanel: parent must be a SUCC.")
		set_process(false)
		set_process_unhandled_input(false)
		set_process_input(false)
		return
	_defaults = (
		ResourceLoader.load(defaults_path, "", ResourceLoader.CACHE_MODE_IGNORE) as SUCCConfig
	)
	if tuning == null or _defaults == null or _player.config == null:
		push_error("TuningPanel: needs a tuning list, a defaults file and a player config.")
		set_process(false)
		set_process_unhandled_input(false)
		set_process_input(false)
		return
	_reset_button.pressed.connect(reset_to_defaults)
	_copy_button.pressed.connect(copy_values)
	_panel.theme = _theme
	_build_rows()
	_apply_layout()
	_backdrop.visible = false
	_panel.visible = false
	if start_open:
		set_open(true)


func _process(_delta: float) -> void:
	_apply_layout()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_tuning"):
		set_open(not is_open)
		get_viewport().set_input_as_handled()


## Esc is read before the GUI, so a focused number box cannot swallow it.
func _input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed("ui_cancel"):
		set_open(false)
		get_viewport().set_input_as_handled()


## Shows or hides the panel and frees or recaptures the mouse.
func set_open(open: bool) -> void:
	is_open = open
	_backdrop.visible = open
	_panel.visible = open
	if open:
		for row: TuningRow in rows:
			row.refresh()
	else:
		get_viewport().gui_release_focus()
	requested_mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = requested_mouse_mode


func row_for(property: StringName) -> TuningRow:
	for row: TuningRow in rows:
		if row.entry.property == property:
			return row
	return null


func reset_to_defaults() -> void:
	for row: TuningRow in rows:
		row.apply_default()


## Puts the values on the clipboard, ready to paste into player_config.tres.
func copy_values() -> void:
	last_copied = TuningUnits.copy_text(_player.config, tuning)
	DisplayServer.clipboard_set(last_copied)


func _build_rows() -> void:
	for entry: TuningEntry in tuning.entries:
		var row: TuningRow = TuningRow.new()
		_rows_box.add_child(row)
		row.setup(entry, _player.config, _defaults.get(entry.property))
		rows.append(row)


func _apply_layout() -> void:
	if panel_width != _last_panel_width:
		_last_panel_width = panel_width
		_panel.offset_left = _panel.offset_right - panel_width
	if font_size != _last_font_size:
		_last_font_size = font_size
		_theme.default_font_size = font_size

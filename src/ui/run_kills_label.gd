class_name RunKillsLabel
extends Label
## The kills line under the run timer. Running: killed/total. Idle, finished
## and no targets: empty (the results panel shows the penalty).
## Reads its sliders every frame.

## The run whose targets this label counts. Null: shows nothing.
@export var run: CourseRun
## Pixels from the screen centre down to the top of the label.
@export_range(0.0, 500.0, 1.0) var top_offset: float = 115.0
@export_range(12, 96, 1) var font_size: int = 22
## Running: same as the timer's running colour.
@export var running_color: Color = Color(0.85, 0.85, 0.85, 1.0)

var _last_top_offset: float = NAN
var _last_font_size: int = -1
var _last_color: Color = Color(0.0, 0.0, 0.0, 0.0)
var _last_text: String = ""


func _ready() -> void:
	text = ""
	_update()


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	var new_text: String = ""
	var color: Color = running_color
	if run != null:
		match run.clock.state:
			RunClock.State.RUNNING:
				new_text = _running_text()
	if new_text != _last_text:
		_last_text = new_text
		text = new_text
	if color != _last_color:
		_last_color = color
		add_theme_color_override("font_color", color)
	_apply_layout()


func _running_text() -> String:
	if run.targets == null or run.targets.total == 0:
		return ""
	return "%d/%d" % [run.targets.killed, run.targets.total]


func _apply_layout() -> void:
	if top_offset != _last_top_offset:
		_last_top_offset = top_offset
		offset_top = top_offset
		offset_bottom = top_offset
	if font_size != _last_font_size:
		_last_font_size = font_size
		add_theme_font_size_override("font_size", font_size)

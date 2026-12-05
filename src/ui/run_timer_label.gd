class_name RunTimerLabel
extends Label
## The run timer on the HUD, under the speedometer: CourseRun's time in m:ss.mm,
## coloured by the run state. Finished: the final time, penalty included.
## Always visible. Reads its sliders every frame.

## The run whose time this label shows. Null: shows 0:00.00.
@export var run: CourseRun
## Pixels from the screen centre down to the top of the label.
@export_range(0.0, 500.0, 1.0) var top_offset: float = 80.0
@export_range(12, 96, 1) var font_size: int = 28
## Idle: slightly grey.
@export var idle_color: Color = Color(0.6, 0.6, 0.6, 1.0)
## Running: brighter grey, not quite white.
@export var running_color: Color = Color(0.85, 0.85, 0.85, 1.0)
## Finished: the final time's colour.
@export var finished_color: Color = Color(1.0, 1.0, 1.0, 1.0)

var _last_top_offset: float = NAN
var _last_font_size: int = -1
var _last_color: Color = Color(0.0, 0.0, 0.0, 0.0)
var _last_ticks: int = -1


func _ready() -> void:
	_update()


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	var ticks: int = 0
	var color: Color = idle_color
	if run != null:
		ticks = run.elapsed_ticks()
		match run.clock.state:
			RunClock.State.RUNNING:
				color = running_color
			RunClock.State.FINISHED:
				color = finished_color
				# The final time: raw plus the missed-target penalty.
				if run.last_result != null:
					ticks = run.last_result.final_ticks()
	if ticks != _last_ticks:
		_last_ticks = ticks
		text = RunTimeFormat.format(ticks, Engine.physics_ticks_per_second)
	if color != _last_color:
		_last_color = color
		add_theme_color_override("font_color", color)
	_apply_layout()


func _apply_layout() -> void:
	if top_offset != _last_top_offset:
		_last_top_offset = top_offset
		offset_top = top_offset
		offset_bottom = top_offset
	if font_size != _last_font_size:
		_last_font_size = font_size
		add_theme_font_size_override("font_size", font_size)

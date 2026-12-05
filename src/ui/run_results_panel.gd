class_name RunResultsPanel
extends PanelContainer
## The results panel after a finish: raw time, penalty, final time, the session
## best, the difference to the previous best and NEW BEST. Shows while
## RunResults.last_summary is set. Reads its sliders every frame; the lines are
## rebuilt only when the summary changes.

## Whose last_summary this panel shows. Null: stays hidden.
@export var results: RunResults
## Pixels from the screen centre down to the top of the panel.
@export_range(0.0, 600.0, 1.0) var top_offset: float = 150.0
@export_range(160.0, 800.0, 1.0) var panel_width: float = 320.0
@export_range(12, 96, 1) var font_size: int = 20
@export var background_color: Color = Color(0.0, 0.0, 0.0, 0.55)
## Time, Penalty, Final and Best.
@export var text_color: Color = Color(1.0, 1.0, 1.0, 1.0)
## The delta line when it is negative.
@export var better_color: Color = Color(0.4, 0.9, 0.45, 1.0)
## The delta line when it is zero or positive.
@export var worse_color: Color = Color(1.0, 0.5, 0.45, 1.0)
@export var new_best_color: Color = Color(1.0, 0.85, 0.3, 1.0)

var _style: StyleBoxFlat = StyleBoxFlat.new()
var _shown: RunSummary
var _last_top_offset: float = NAN
var _last_width: float = NAN
var _last_font_size: int = -1
var _last_background: Color = Color(0.0, 0.0, 0.0, 0.0)
var _last_text_color: Color = Color(NAN, NAN, NAN, NAN)
var _last_better_color: Color = Color(NAN, NAN, NAN, NAN)
var _last_worse_color: Color = Color(NAN, NAN, NAN, NAN)
var _last_new_best_color: Color = Color(NAN, NAN, NAN, NAN)
## Set by _rebuild: _delta_negative may have changed, so the next style pass runs.
var _style_dirty: bool = true
var _delta_negative: bool = false

@onready var _time: Label = $Lines/Time
@onready var _penalty: Label = $Lines/Penalty
@onready var _final: Label = $Lines/Final
@onready var _best: Label = $Lines/Best
@onready var _delta: Label = $Lines/Delta
@onready var _new_best: Label = $Lines/NewBest


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", _style)
	visible = false
	_update()


func _process(_delta_time: float) -> void:
	_update()


func _update() -> void:
	var summary: RunSummary = null
	if results != null:
		summary = results.last_summary
	if summary != _shown:
		_shown = summary
		_rebuild(summary)
	visible = summary != null
	_apply_layout()
	_apply_style()


func _rebuild(summary: RunSummary) -> void:
	if summary == null:
		return
	var result: RunResult = summary.result
	var rate: int = result.tick_rate
	_time.text = "Time %s" % RunTimeFormat.format(result.raw_ticks, rate)
	if result.missed() > 0:
		_penalty.text = (
			"Penalty %s (%d missed)"
			% [RunTimeFormat.format_penalty(result.penalty_ticks, rate), result.missed()]
		)
	else:
		_penalty.text = "Penalty %s" % RunTimeFormat.format_penalty(result.penalty_ticks, rate)
	_final.text = "Final %s" % RunTimeFormat.format(result.final_ticks(), rate)
	_best.text = "Best %s" % RunTimeFormat.format(summary.best_ticks(), rate)
	_delta.visible = summary.has_previous_best()
	if _delta.visible:
		_delta.text = RunTimeFormat.format_delta(summary.delta_ticks(), rate)
	_delta_negative = summary.has_previous_best() and summary.delta_ticks() < 0
	_new_best.visible = summary.is_new_best
	_new_best.text = "NEW BEST"
	_style_dirty = true


func _apply_layout() -> void:
	if top_offset != _last_top_offset:
		_last_top_offset = top_offset
		offset_top = top_offset
		offset_bottom = top_offset
	if panel_width != _last_width:
		_last_width = panel_width
		offset_left = -panel_width / 2.0
		offset_right = panel_width / 2.0
	if font_size != _last_font_size:
		_last_font_size = font_size
		for label: Label in _lines():
			label.add_theme_font_size_override("font_size", font_size)


func _apply_style() -> void:
	if background_color != _last_background:
		_last_background = background_color
		_style.bg_color = background_color
	if (
		not _style_dirty
		and text_color == _last_text_color
		and better_color == _last_better_color
		and worse_color == _last_worse_color
		and new_best_color == _last_new_best_color
	):
		return
	_style_dirty = false
	_last_text_color = text_color
	_last_better_color = better_color
	_last_worse_color = worse_color
	_last_new_best_color = new_best_color
	for label: Label in [_time, _penalty, _final, _best]:
		label.add_theme_color_override("font_color", text_color)
	_delta.add_theme_color_override("font_color", better_color if _delta_negative else worse_color)
	_new_best.add_theme_color_override("font_color", new_best_color)


func _lines() -> Array[Label]:
	return [_time, _penalty, _final, _best, _delta, _new_best]

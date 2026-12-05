class_name Crosshair
extends Control
## Draws a PNG crosshair at the centre of this control, on whole pixels.

@export var texture: Texture2D
@export_range(0.25, 4.0, 0.05) var crosshair_scale: float = 1.0

## The rect of the last draw. Rect2() while nothing is drawn.
var last_rect: Rect2 = Rect2()

var _last_texture: Texture2D
var _last_scale: float = 0.0
var _last_size: Vector2 = Vector2.ZERO


## Where the texture goes: centred in area_size on whole pixels (see plan 024).
static func draw_rect_for(area_size: Vector2, texture_size: Vector2, scale: float) -> Rect2:
	var drawn: Vector2 = (texture_size * scale).round()
	return Rect2(((area_size - drawn) / 2.0).floor(), drawn)


func _process(_delta: float) -> void:
	if texture != _last_texture or crosshair_scale != _last_scale or size != _last_size:
		_last_texture = texture
		_last_scale = crosshair_scale
		_last_size = size
		queue_redraw()


func _draw() -> void:
	if texture == null:
		last_rect = Rect2()
		return
	last_rect = draw_rect_for(size, texture.get_size(), crosshair_scale)
	draw_texture_rect(texture, last_rect, false)

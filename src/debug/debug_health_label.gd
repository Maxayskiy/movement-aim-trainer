class_name DebugHealthLabel
extends Label3D
## Debug: a dummy's health above its head while the F3 panel is visible.
## Sits above the target's head: the target's resized signal gives the height.
## Finds the DebugOverlay through a DebugOverlayLink.

## The dummy this label belongs to.
@export var target: Dummy
## Metres above the head. Applied at the next resize.
@export var head_gap: float = 0.3

var _overlay_link: DebugOverlayLink = DebugOverlayLink.new(self)
## Health shown last. Not signal-driven: Dummy.spawn() resets health and emits nothing.
var _last_health: float = NAN


func _ready() -> void:
	if target != null:
		target.resized.connect(_on_resized)
	_overlay_link.start()
	_update()


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	visible = _overlay_link.panel_visible()
	if visible and target != null and target.health.health != _last_health:
		_last_health = target.health.health
		text = str(ceili(_last_health))


func _on_resized(height: float) -> void:
	position.y = height + head_gap

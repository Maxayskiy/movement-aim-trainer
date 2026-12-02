class_name DebugHealthLabel
extends Label3D
## Debug: a dummy's health above its head while the F3 panel is visible.
## Sits above the target's head: the target's resized signal gives the height.
## Finds the DebugOverlay through its group, and again if the overlay comes or goes.

## The dummy this label belongs to.
@export var target: Dummy
## Metres above the head. Applied at the next resize.
@export var head_gap: float = 0.3

var _overlay: DebugOverlay


func _ready() -> void:
	if target != null:
		target.resized.connect(_on_resized)
	_find_overlay()
	if _overlay == null:
		_listen_for_overlay()
		# An overlay in the same scene may not be in its group yet.
		_find_overlay.call_deferred()
	_update()


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	visible = _overlay != null and _overlay.panel_visible
	if visible and target != null:
		text = str(ceili(target.health.health))


func _find_overlay() -> void:
	if _overlay != null:
		return
	var found: DebugOverlay = get_tree().get_first_node_in_group(DebugOverlay.GROUP) as DebugOverlay
	if found != null:
		_take_overlay(found)


func _listen_for_overlay() -> void:
	# Freeing a whole scene can take this label out of the tree before the overlay.
	if not is_inside_tree():
		return
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _take_overlay(overlay: DebugOverlay) -> void:
	_overlay = overlay
	overlay.tree_exiting.connect(_on_overlay_exiting, CONNECT_ONE_SHOT)
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is DebugOverlay:
		_take_overlay(node as DebugOverlay)


func _on_overlay_exiting() -> void:
	_overlay = null
	_listen_for_overlay()


func _on_resized(height: float) -> void:
	position.y = height + head_gap

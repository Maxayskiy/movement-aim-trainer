class_name DebugOverlayLink
extends RefCounted
## Finds the DebugOverlay for a node in another scene, through DebugOverlay.GROUP,
## and again if the overlay comes or goes. The host owns one link and calls
## start() from its _ready.

## The overlay found. Null: none in the tree.
var overlay: DebugOverlay

var _host: Node


func _init(host: Node) -> void:
	_host = host


func start() -> void:
	_find()
	if overlay == null:
		_listen()
		# An overlay in the same scene may not be in its group yet.
		_find.call_deferred()


## True while an overlay is linked and its F3 panel is visible.
func panel_visible() -> bool:
	return overlay != null and overlay.panel_visible


func _host_in_tree() -> bool:
	return is_instance_valid(_host) and _host.is_inside_tree()


func _find() -> void:
	if overlay != null or not _host_in_tree():
		return
	var tree: SceneTree = _host.get_tree()
	var found: DebugOverlay = tree.get_first_node_in_group(DebugOverlay.GROUP) as DebugOverlay
	if found != null:
		_take(found)


func _listen() -> void:
	# Freeing a whole scene can take the host out of the tree before the overlay.
	if not _host_in_tree():
		return
	var tree: SceneTree = _host.get_tree()
	if not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)


func _take(found: DebugOverlay) -> void:
	overlay = found
	found.tree_exiting.connect(_on_overlay_exiting, CONNECT_ONE_SHOT)
	var tree: SceneTree = found.get_tree()
	if tree.node_added.is_connected(_on_node_added):
		tree.node_added.disconnect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is DebugOverlay:
		_take(node as DebugOverlay)


func _on_overlay_exiting() -> void:
	overlay = null
	_listen()

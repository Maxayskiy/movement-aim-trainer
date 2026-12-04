@tool
class_name CourseGate
extends Node3D
## A start or finish gate: a flat rectangle with a forward direction. A passive
## level piece: it knows nothing about the player; CourseRun tests paths against it.
## The rectangle lies in the local XY plane, size.x wide and size.y high, with its
## bottom edge centred on the origin. Forward is local -Z. Keep the scale at 1.
## Debug view: always in the editor; in the game only while the F3 panel is open.
## Finds the DebugOverlay through its group, and again if the overlay comes or goes.

enum Kind { START, FINISH }

const MIN_SIZE: float = 0.5
const MAX_SIZE: float = 100.0
const START_COLOR: Color = Color(0.2, 0.9, 0.3)
const FINISH_COLOR: Color = Color(0.95, 0.25, 0.25)
const QUAD_ALPHA: float = 0.25
const ARROW_ALPHA: float = 0.8
const ARROW_SIZE: Vector3 = Vector3(0.1, 0.1, 1.5)

@export var kind: Kind = Kind.START:
	set(value):
		kind = value
		_apply()
## Rectangle width and height in m, each clamped to 0.5..100.
@export var size: Vector2 = Vector2(8.0, 6.0):
	set(value):
		size = value.clamp(Vector2(MIN_SIZE, MIN_SIZE), Vector2(MAX_SIZE, MAX_SIZE))
		_apply()

## True while the debug quad and arrow are shown.
var visual_visible: bool:
	get:
		return _visual != null and _visual.visible

var _visual: Node3D
var _quad: MeshInstance3D
var _arrow: MeshInstance3D
var _overlay: DebugOverlay


func _ready() -> void:
	_visual = Node3D.new()
	add_child(_visual, false, Node.INTERNAL_MODE_FRONT)
	_quad = MeshInstance3D.new()
	_quad.mesh = QuadMesh.new()
	_quad.material_override = _material(QUAD_ALPHA)
	_visual.add_child(_quad)
	_arrow = MeshInstance3D.new()
	var arrow_mesh: BoxMesh = BoxMesh.new()
	arrow_mesh.size = ARROW_SIZE
	_arrow.mesh = arrow_mesh
	_arrow.material_override = _material(ARROW_ALPHA)
	_visual.add_child(_arrow)
	_apply()
	if Engine.is_editor_hint():
		set_process(false)
		return
	_find_overlay()
	if _overlay == null:
		_listen_for_overlay()
		# An overlay in the same scene may not be in its group yet.
		_find_overlay.call_deferred()
	_update_visibility()


func _process(_delta: float) -> void:
	_update_visibility()


## A point in world space, in this gate's local space.
func to_gate_local(global_point: Vector3) -> Vector3:
	return to_local(global_point)


func _update_visibility() -> void:
	_visual.visible = _overlay != null and _overlay.panel_visible


func _apply() -> void:
	if _quad == null:
		return
	(_quad.mesh as QuadMesh).size = size
	_quad.position = Vector3(0.0, size.y / 2.0, 0.0)
	_arrow.position = Vector3(0.0, size.y / 2.0, -ARROW_SIZE.z / 2.0)
	var color: Color = START_COLOR if kind == Kind.START else FINISH_COLOR
	(_quad.material_override as StandardMaterial3D).albedo_color = Color(color, QUAD_ALPHA)
	(_arrow.material_override as StandardMaterial3D).albedo_color = Color(color, ARROW_ALPHA)


func _material(alpha: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(START_COLOR, alpha)
	return material


func _find_overlay() -> void:
	if _overlay != null:
		return
	var found: DebugOverlay = get_tree().get_first_node_in_group(DebugOverlay.GROUP) as DebugOverlay
	if found != null:
		_take_overlay(found)


func _listen_for_overlay() -> void:
	# Freeing a whole scene can take this gate out of the tree before the overlay.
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

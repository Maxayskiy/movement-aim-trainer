class_name HitMarkers
extends Node3D
## Debug: a small red sphere at each rifle hit while the F3 panel is visible.
## A child of the Player root. The overlay, rifle and respawn exports are set in
## player.tscn; a null one switches that hookup off.

@export var overlay: DebugOverlay
@export var rifle: Rifle
@export var respawn: PlayerRespawn
@export var marker_diameter: float = 0.08
## Seconds a marker stays.
@export var marker_lifetime: float = 2.0
## The oldest marker goes first when a new one would pass this.
@export var max_markers: int = 64
@export var marker_color: Color = Color(1.0, 0.0, 0.0)

var _mesh: SphereMesh
var _markers: Array[Marker] = []


## One spawned sphere and when it appeared.
class Marker:
	var node: MeshInstance3D
	var spawned_usec: int

	func _init(new_node: MeshInstance3D, new_spawned_usec: int) -> void:
		node = new_node
		spawned_usec = new_spawned_usec


func _ready() -> void:
	# Markers stay at world hit points while the player moves.
	top_level = true
	global_transform = Transform3D.IDENTITY
	_build_mesh()
	if rifle != null:
		rifle.shot_fired.connect(_on_shot_fired)
	if respawn != null:
		respawn.respawned.connect(clear)


func marker_count() -> int:
	return _markers.size()


## Marker world positions, oldest first.
func marker_positions() -> Array[Vector3]:
	var positions: Array[Vector3] = []
	for marker: Marker in _markers:
		positions.append(marker.node.global_position)
	return positions


func clear() -> void:
	while not _markers.is_empty():
		_drop_oldest()


func _process(_delta: float) -> void:
	visible = _panel_visible()
	var now: int = Time.get_ticks_usec()
	var lifetime_usec: int = int(marker_lifetime * 1_000_000.0)
	while not _markers.is_empty() and now - _markers[0].spawned_usec >= lifetime_usec:
		_drop_oldest()


## Frees the oldest marker. Does nothing when there is none, so a cap loop with
## max_markers <= 0 still ends.
func _drop_oldest() -> void:
	if _markers.is_empty():
		return
	_markers[0].node.queue_free()
	_markers.remove_at(0)


func _panel_visible() -> bool:
	return overlay != null and overlay.panel_visible


func _on_shot_fired(
	_origin: Vector3, _direction: Vector3, hit_position: Vector3, collider: Object
) -> void:
	if collider == null or not _panel_visible():
		return
	while _markers.size() >= max_markers and not _markers.is_empty():
		_drop_oldest()
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = _mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_position = hit_position
	_markers.append(Marker.new(node, Time.get_ticks_usec()))


func _build_mesh() -> void:
	_mesh = SphereMesh.new()
	_mesh.radius = marker_diameter / 2.0
	_mesh.height = marker_diameter
	_mesh.radial_segments = 12
	_mesh.rings = 6
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = marker_color
	_mesh.material = material

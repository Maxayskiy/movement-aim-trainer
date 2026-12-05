extends GutTest
## Dummy idle ticks: behaviour 7 (Q17) of workflow/plans/044-audit-cleanup.md.

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")
const CONFIG_PATH: String = "res://src/targets/dummy_config.tres"
const MARKER_POSITION: Vector3 = Vector3(7.0, 7.0, 7.0)
const MARKER_COLOR: Color = Color(0.1, 0.2, 0.3, 1.0)
const TOL: float = 0.001

var _dummy: Dummy


func before_each() -> void:
	_dummy = DUMMY_SCENE.instantiate() as Dummy
	_dummy.config = (load(CONFIG_PATH) as DummyConfig).duplicate() as DummyConfig
	add_child_autofree(_dummy)
	await _ticks(1)


func _ticks(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame
	await get_tree().process_frame


func _collision() -> CollisionShape3D:
	return _dummy.get_node("Collision") as CollisionShape3D


func _mesh_instance() -> MeshInstance3D:
	return _dummy.get_node("Mesh") as MeshInstance3D


func _material() -> StandardMaterial3D:
	return (_mesh_instance().mesh as CapsuleMesh).material as StandardMaterial3D


func _set_markers() -> void:
	_collision().position = MARKER_POSITION
	_mesh_instance().position = MARKER_POSITION
	_material().albedo_color = MARKER_COLOR


func test_idle_ticks_leave_position_and_colour_alone() -> void:
	_set_markers()
	await _ticks(10)
	assert_eq(_collision().position, MARKER_POSITION, "collision position")
	assert_eq(_mesh_instance().position, MARKER_POSITION, "mesh position")
	assert_eq(_material().albedo_color, MARKER_COLOR, "colour")


func test_height_change_moves_the_centre_next_tick() -> void:
	_set_markers()
	_dummy.config.height = 3.0
	await _ticks(1)
	assert_almost_eq(_collision().position.y, 1.5, TOL, "collision centre")
	assert_almost_eq(_mesh_instance().position.y, 1.5, TOL, "mesh centre")


func test_colour_change_applies_next_tick() -> void:
	_set_markers()
	_dummy.config.color = Color(0.9, 0.1, 0.1, 1.0)
	await _ticks(1)
	assert_eq(_material().albedo_color, Color(0.9, 0.1, 0.1, 1.0))

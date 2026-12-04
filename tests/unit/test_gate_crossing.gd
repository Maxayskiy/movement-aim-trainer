extends GutTest
## GateCrossing: behaviour 2 of workflow/plans/042-run-gates.md.

const SIZE: Vector2 = Vector2(8, 6)
const FORWARD: GateCrossing.Direction = GateCrossing.Direction.FORWARD
const BACKWARD: GateCrossing.Direction = GateCrossing.Direction.BACKWARD
const NONE: GateCrossing.Direction = GateCrossing.Direction.NONE


func _test(from: Vector3, to: Vector3, size: Vector2 = SIZE) -> GateCrossing.Direction:
	return GateCrossing.test(from, to, size)


func test_forward_and_backward() -> void:
	assert_eq(_test(Vector3(0, 1, 1), Vector3(0, 1, -1)), FORWARD)
	assert_eq(_test(Vector3(0, 1, -1), Vector3(0, 1, 1)), BACKWARD)


func test_one_side_is_none() -> void:
	assert_eq(_test(Vector3(0, 1, 2), Vector3(0, 1, 0.5)), NONE)
	assert_eq(_test(Vector3(0, 1, -2), Vector3(0, 1, -0.5)), NONE)


func test_no_movement_is_none() -> void:
	assert_eq(_test(Vector3(0, 1, 1), Vector3(0, 1, 1)), NONE)
	assert_eq(_test(Vector3(0, 1, 0), Vector3(0, 1, 0)), NONE)


func test_plane_edge_rules() -> void:
	assert_eq(_test(Vector3(0, 1, 0.5), Vector3(0, 1, 0)), FORWARD)
	assert_eq(_test(Vector3(0, 1, 0), Vector3(0, 1, 0.5)), BACKWARD)
	assert_eq(_test(Vector3(0, 1, 0), Vector3(0, 1, -0.5)), NONE)


func test_rectangle_width_edges() -> void:
	assert_eq(_test(Vector3(4, 1, 1), Vector3(4, 1, -1)), FORWARD)
	assert_eq(_test(Vector3(-4, 1, 1), Vector3(-4, 1, -1)), FORWARD)
	assert_eq(_test(Vector3(4.01, 1, 1), Vector3(4.01, 1, -1)), NONE)
	assert_eq(_test(Vector3(-4.01, 1, 1), Vector3(-4.01, 1, -1)), NONE)


func test_rectangle_height_edges() -> void:
	assert_eq(_test(Vector3(0, 0, 1), Vector3(0, 0, -1)), FORWARD)
	assert_eq(_test(Vector3(0, 6, 1), Vector3(0, 6, -1)), FORWARD)
	assert_eq(_test(Vector3(0, -0.01, 1), Vector3(0, -0.01, -1)), NONE)
	assert_eq(_test(Vector3(0, 6.01, 1), Vector3(0, 6.01, -1)), NONE)


func test_slanted_path_uses_the_plane_point() -> void:
	assert_eq(_test(Vector3(-10, 1, 5), Vector3(10, 1, -5)), FORWARD)
	assert_eq(_test(Vector3(-10, 1, 1), Vector3(-2, 1, -1)), NONE)


func test_high_speed_crosses() -> void:
	assert_eq(_test(Vector3(0, 1, 50), Vector3(0, 1, -50)), FORWARD)
	assert_eq(_test(Vector3(0, 1, -50), Vector3(0, 1, 50)), BACKWARD)

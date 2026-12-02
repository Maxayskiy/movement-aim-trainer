extends GutTest
## HitMarkers with max_markers <= 0: workflow/plans/039-idle-frame-work.md.
## The cap loop must end, and a hit leaves exactly one marker.

const WALL_Z: float = -20.0

var _rig: MovementRig
var _player: SUCC
var _rifle: Rifle
var _markers: HitMarkers
var _wall: HitTarget


func before_each() -> void:
	_rig = MovementRig.new()
	add_child_autofree(_rig)
	_player = _rig.spawn(MovementRig.test_config())
	_rifle = _player.get_node("Rifle") as Rifle
	_markers = _player.get_node("HitMarkers") as HitMarkers
	(_player.get_node("DebugOverlay/Panel") as Control).visible = true
	_wall = HitTarget.make(Vector3(10.0, 10.0, 1.0), Vector3(0.0, 2.0, WALL_Z - 0.5))
	_rig.add_child(_wall)


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _emit_hit(at: Vector3) -> void:
	_rifle.shot_fired.emit(Vector3.ZERO, Vector3.FORWARD, at, _wall)


func test_zero_cap_keeps_one_marker() -> void:
	_markers.max_markers = 0
	_emit_hit(Vector3(0.0, 1.0, WALL_Z))
	assert_eq(_markers.marker_count(), 1, "first hit")
	_emit_hit(Vector3(1.0, 1.0, WALL_Z))
	assert_eq(_markers.marker_count(), 1, "second hit")


func test_negative_cap_keeps_one_marker() -> void:
	_markers.max_markers = -3
	_emit_hit(Vector3(0.0, 1.0, WALL_Z))
	_emit_hit(Vector3(1.0, 1.0, WALL_Z))
	assert_eq(_markers.marker_count(), 1)

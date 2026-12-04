extends GutTest
## course_01 surf ramp: behaviours 6 and 7 of workflow/plans/021-first-course.md.
## Drives the course's player with a SUCCInput set as player.command.

const COURSE_PATH: String = "res://levels/course_01/course_01.tscn"
## 1 m down the slope from the ramp's high edge (x 49), 0.3 m above the face.
const START: Vector3 = Vector3(49.0, 3.7, 7.4)
const SPEED: float = 10.16
const RIDE_TICKS: int = 512
const LOW_EDGE_Z: float = 3.5
const PAD_TOL: float = 0.01

var _course: Node3D
var _player: SUCC
var _recorder: PathRecorder


## Records the player's position and floor type after every physics tick.
class PathRecorder:
	extends Node
	var player: SUCC
	var positions: Array[Vector3] = []
	var floors: Array[SUCC.FloorType] = []

	func _init() -> void:
		process_physics_priority = 50

	func _physics_process(_delta: float) -> void:
		positions.append(player.global_position)
		floors.append(player.floor_type)

	func report() -> String:
		var lines: Array[String] = []
		for i: int in range(0, positions.size(), 16):
			lines.append("%d: %s floor %d" % [i, positions[i], floors[i]])
		return "\n".join(lines)


func before_each() -> void:
	var scene: PackedScene = load(COURSE_PATH) as PackedScene
	_course = scene.instantiate() as Node3D
	add_child_autofree(_course)
	_player = _course.get_node("Player") as SUCC
	_recorder = PathRecorder.new()
	_recorder.player = _player
	_course.add_child(_recorder)


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame
	await get_tree().process_frame


## Facing -X at 400 ups, strafe key held toward +Z (the player's left) or not.
func _launch(strafe: bool) -> void:
	var input: SUCCInput = SUCCInput.new()
	input.yaw = PI / 2.0
	input.move = Vector2(-1.0, 0.0) if strafe else Vector2.ZERO
	_player.command = input
	_player.global_position = START
	_player.rotation.y = PI / 2.0
	_player.velocity = Vector3(-SPEED, 0.0, 0.0)


func test_ramp_is_surfable() -> void:
	var input: SUCCInput = SUCCInput.new()
	_player.command = input
	_player.global_position = Vector3(31.0, 1.3, 5.75)
	_player.velocity = Vector3.ZERO
	var surfing: bool = false
	for i: int in 5:
		await _wait(1)
		surfing = surfing or _player.floor_type == SUCC.FloorType.RAMP
	assert_true(surfing, "floor_type is RAMP within 5 ticks\n" + _recorder.report())


func test_ridable() -> void:
	_launch(true)
	await _wait(RIDE_TICKS)
	var report: String = _recorder.report()
	var reached: int = -1
	for i: int in _recorder.positions.size():
		if _recorder.positions[i].x <= 12.0:
			reached = i
			break
	assert_ne(reached, -1, "reaches x <= 12\n" + report)
	if reached == -1:
		return
	assert_gt(_recorder.positions[reached].y, 0.0, "above y 0 at x 12\n" + report)
	assert_almost_eq(_player.global_position.y, 0.0, PAD_TOL, "landed on the pad\n" + report)
	assert_eq(_player.floor_type, SUCC.FloorType.FLOOR, "on the floor\n" + report)
	assert_true(_player.is_on_floor(), "on the floor\n" + report)


func test_off_without_input() -> void:
	_launch(false)
	await _wait(RIDE_TICKS)
	var left: int = -1
	for i: int in _recorder.positions.size():
		if _recorder.positions[i].z < LOW_EDGE_Z:
			left = i
			break
	assert_ne(left, -1, "leaves past the low edge\n" + _recorder.report())
	if left != -1:
		assert_gt(_recorder.positions[left].x, 30.0, "before x 30\n" + _recorder.report())

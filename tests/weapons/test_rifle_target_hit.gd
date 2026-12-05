extends GutTest
## Rifle hits through HitEvents: behaviour 1, 4 and 5 of workflow/plans/045-hit-contract.md.
## The player stands at the origin facing -Z.

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")
const DUMMY_CONFIG_PATH: String = "res://src/targets/dummy_config.tres"
const SHOT_GAP_TICKS: int = 32
const BOX_SIZE: Vector3 = Vector3(10.0, 10.0, 1.0)
const WALL_Z: float = -20.0

var _rig: MovementRig
var _player: SUCC
var _rifle: Rifle
## Signal log: [name, tick, ...]. shot_fired: direction, hit_position, collider.
## hit_resolved: target, hit.
var _events: Array[Array] = []


func before_each() -> void:
	_events.clear()
	_rig = MovementRig.new()
	add_child_autofree(_rig)
	_player = _rig.spawn(MovementRig.test_config())
	_rifle = _player.get_node("Rifle") as Rifle
	_rifle.require_captured_mouse = false
	_rifle.config = _rifle.config.duplicate() as RifleConfig
	_rifle.shot_fired.connect(_on_shot_fired)
	HitEvents.hit_resolved.connect(_on_hit_resolved)


func after_each() -> void:
	HitEvents.hit_resolved.disconnect(_on_hit_resolved)
	_fire_event(false)


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_shot_fired(
	_o: Vector3, direction: Vector3, hit_position: Vector3, collider: Object
) -> void:
	_events.append(["shot_fired", Engine.get_physics_frames(), direction, hit_position, collider])


func _on_hit_resolved(target: Object, hit: Hit) -> void:
	_events.append(["hit_resolved", Engine.get_physics_frames(), target, hit])


func _on_damaged(_damage: float, _health_left: float) -> void:
	_events.append(["damaged", Engine.get_physics_frames()])


func _on_died() -> void:
	_events.append(["died", Engine.get_physics_frames()])


func _named(event_name: String) -> Array[Array]:
	var found: Array[Array] = []
	for event: Array in _events:
		if event[0] == event_name:
			found.append(event)
	return found


func _settle() -> void:
	assert_true(await _rig.settle(), "player settles")
	await get_tree().process_frame


func _fire_event(pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame
	await get_tree().process_frame


func _click() -> void:
	_fire_event(true)
	_fire_event(false)
	await _ticks(2)


func _hold_fire(shots: int) -> void:
	_fire_event(true)
	await _ticks((shots - 1) * SHOT_GAP_TICKS + 2)
	_fire_event(false)


func test_dummy_kill_sends_3_damaged_then_a_kill() -> void:
	var dummy: Dummy = DUMMY_SCENE.instantiate() as Dummy
	dummy.config = (load(DUMMY_CONFIG_PATH) as DummyConfig).duplicate() as DummyConfig
	dummy.config.max_health = 100.0
	dummy.position = Vector3(0.0, 0.0, -10.0)
	_rig.add_child(dummy)
	dummy.damaged.connect(_on_damaged)
	dummy.died.connect(_on_died)
	await _settle()
	await _hold_fire(4)
	var resolved: Array[Array] = _named("hit_resolved")
	var shots: Array[Array] = _named("shot_fired")
	assert_eq(resolved.size(), 4, "4 hit_resolved")
	assert_eq(shots.size(), 4, "4 shot_fired")
	if resolved.size() != 4 or shots.size() != 4:
		return
	var expected: Array[Hit.Result] = [
		Hit.Result.DAMAGED, Hit.Result.DAMAGED, Hit.Result.DAMAGED, Hit.Result.KILLED
	]
	for i: int in 4:
		var hit: Hit = resolved[i][3] as Hit
		var label: String = "shot %d" % i
		assert_same(resolved[i][2], dummy, label + " target")
		assert_eq(hit.result, expected[i], label + " result")
		assert_almost_eq(hit.damage, 25.0, 0.0001, label + " damage")
		assert_almost_eq(hit.dealt, 25.0, 0.0001, label + " dealt")
		assert_same(hit.source, _rifle, label + " source")
		assert_same(hit.instigator, _player, label + " instigator")
		assert_eq(hit.direction, shots[i][2] as Vector3, label + " direction")
		assert_true(hit.has_point, label + " has_point")
		assert_eq(hit.position, shots[i][3] as Vector3, label + " position")
		assert_almost_eq(hit.normal.length(), 1.0, 0.0001, label + " unit normal")
		assert_lt(hit.normal.dot(hit.direction), 0.0, label + " normal faces the shooter")
		assert_eq(hit.shape, 0, label + " shape")
	# Per shot, on one tick: damaged (and died on the kill), hit_resolved, shot_fired.
	var expected_order: Array[String] = []
	for i: int in 4:
		expected_order.append("damaged")
		if i == 3:
			expected_order.append("died")
		expected_order.append("hit_resolved")
		expected_order.append("shot_fired")
	var order: Array[String] = []
	for event: Array in _events:
		order.append(event[0] as String)
	assert_eq(order, expected_order, "event order")
	if order != expected_order:
		return
	var i: int = 0
	while i < _events.size():
		var tick: int = _events[i][1] as int
		while _events[i][0] != "shot_fired":
			assert_eq(_events[i][1], tick, "same tick, event %d" % i)
			i += 1
		assert_eq(_events[i][1], tick, "same tick, event %d" % i)
		i += 1


func test_plain_wall_gives_no_hit_resolved() -> void:
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = BOX_SIZE
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0.0, 2.0, WALL_Z - BOX_SIZE.z / 2.0)
	_rig.add_child(wall)
	await _settle()
	await _click()
	var shots: Array[Array] = _named("shot_fired")
	assert_eq(shots.size(), 1)
	if shots.size() == 1:
		assert_same(shots[0][4], wall)
	assert_eq(_named("hit_resolved").size(), 0)


func test_miss_gives_no_hit_resolved() -> void:
	await _settle()
	await _click()
	assert_eq(_named("shot_fired").size(), 1)
	assert_eq(_named("hit_resolved").size(), 0)


func test_ignored_hit_is_announced() -> void:
	var target: HitTarget = HitTarget.make(BOX_SIZE, Vector3(0.0, 2.0, WALL_Z - BOX_SIZE.z / 2.0))
	target.result = Hit.Result.IGNORED
	_rig.add_child(target)
	await _settle()
	await _click()
	assert_eq(target.hits.size(), 1, "damage recorded")
	var resolved: Array[Array] = _named("hit_resolved")
	assert_eq(resolved.size(), 1, "announced once")
	if resolved.size() == 1:
		assert_same(resolved[0][2], target, "target")
		assert_eq((resolved[0][3] as Hit).result, Hit.Result.IGNORED, "result IGNORED")


func test_rifle_has_no_target_hit_signal() -> void:
	assert_false(_rifle.has_signal("target_hit"))

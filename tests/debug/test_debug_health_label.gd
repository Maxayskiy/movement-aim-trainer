extends GutTest
## DebugHealthLabel and Dummy.resized: behaviours 4, 5, 7 and Q7 of
## workflow/plans/038-debug-label-cleanup.md.

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")
const COURSE_PATH: String = "res://levels/movement_course/movement_course.tscn"
const CONFIG_PATH: String = "res://src/targets/dummy_config.tres"
const HEIGHT_TOL: float = 0.001

var _rig: MovementRig
var _player: SUCC


func before_each() -> void:
	_rig = MovementRig.new()
	add_child_autofree(_rig)


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _config() -> DummyConfig:
	return (load(CONFIG_PATH) as DummyConfig).duplicate() as DummyConfig


func _add_dummy(config: DummyConfig = null) -> Dummy:
	var dummy: Dummy = DUMMY_SCENE.instantiate() as Dummy
	dummy.config = config if config != null else _config()
	dummy.position = Vector3(0.0, 0.0, -10.0)
	_rig.add_child(dummy)
	return dummy


func _spawn_player(panel_visible: bool) -> void:
	_player = _rig.spawn(MovementRig.test_config(), Vector3(0.0, 0.01, 0.0))
	var overlay: DebugOverlay = _player.get_node("DebugOverlay") as DebugOverlay
	(overlay.get_node("Panel") as Control).visible = panel_visible


func _label(dummy: Dummy) -> DebugHealthLabel:
	return dummy.get_node("HealthLabel") as DebugHealthLabel


func _ticks(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame
	await get_tree().process_frame


func test_overlay_arrives_later() -> void:
	var dummy: Dummy = _add_dummy()
	await _ticks(1)
	assert_false(_label(dummy).visible, "hidden with no overlay")
	_spawn_player(true)
	await _ticks(1)
	assert_true(_label(dummy).visible, "visible once the overlay exists")
	assert_eq(_label(dummy).text, "100")


func test_overlay_leaves_and_returns() -> void:
	var dummy: Dummy = _add_dummy()
	_spawn_player(true)
	await _ticks(1)
	assert_true(_label(dummy).visible, "visible with the panel on")
	_player.free()
	await _ticks(1)
	assert_false(_label(dummy).visible, "hidden after the player is freed")
	_spawn_player(true)
	await _ticks(1)
	assert_true(_label(dummy).visible, "visible again with a new player")


func test_dummy_without_a_label() -> void:
	var dummy: Dummy = DUMMY_SCENE.instantiate() as Dummy
	dummy.get_node("HealthLabel").free()
	dummy.config = _config()
	dummy.config.respawn_delay = 0.25
	_rig.add_child(dummy)
	var log: Array[String] = []
	dummy.died.connect(func() -> void: log.append("died"))
	dummy.respawned.connect(func() -> void: log.append("respawned"))
	await _ticks(1)
	var hit := Hit.new(100.0)
	dummy.take_hit(hit)
	assert_eq(hit.result, Hit.Result.KILLED)
	for i: int in Engine.physics_ticks_per_second:
		await get_tree().physics_frame
	await get_tree().process_frame
	assert_eq(log, ["died", "respawned"] as Array[String])


func test_resized_signal() -> void:
	var config: DummyConfig = _config()
	var heights: Array[float] = []
	var dummy: Dummy = DUMMY_SCENE.instantiate() as Dummy
	dummy.config = config
	dummy.resized.connect(func(height: float) -> void: heights.append(height))
	_rig.add_child(dummy)
	assert_eq(heights.size(), 1, "first sync emits")
	await _ticks(16)
	assert_eq(heights.size(), 1, "no emit on idle ticks")
	config.width = 2.0
	await _ticks(1)
	assert_eq(heights.size(), 2, "width change emits")
	assert_almost_eq(heights[1], 2.0, HEIGHT_TOL)
	config.height = 3.0
	await _ticks(1)
	assert_eq(heights.size(), 3, "height change emits")
	assert_almost_eq(heights[2], 3.0, HEIGHT_TOL)
	await _ticks(16)
	assert_eq(heights.size(), 3, "no emit on idle ticks")


func test_freeing_the_whole_scene_raises_no_error() -> void:
	var scene: Node = (load(COURSE_PATH) as PackedScene).instantiate()
	add_child(scene)
	await _ticks(1)
	scene.free()
	assert_engine_error_count(0, "no script error while the scene is freed")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

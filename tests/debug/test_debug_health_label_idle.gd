extends GutTest
## DebugHealthLabel idle frames: behaviour 6 (Q16) of workflow/plans/044-audit-cleanup.md.

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")
const CONFIG_PATH: String = "res://src/targets/dummy_config.tres"
const MARKER: String = "marker"

var _rig: MovementRig
var _overlay: DebugOverlay


func before_each() -> void:
	_rig = MovementRig.new()
	add_child_autofree(_rig)


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _set_panel(panel_visible: bool) -> void:
	(_overlay.get_node("Panel") as Control).visible = panel_visible


## A dummy (max health from the shipped config) and a player with the panel visible.
func _setup() -> Dummy:
	var dummy: Dummy = DUMMY_SCENE.instantiate() as Dummy
	dummy.config = (load(CONFIG_PATH) as DummyConfig).duplicate() as DummyConfig
	dummy.config.respawn_delay = 100.0
	dummy.position = Vector3(0.0, 0.0, -10.0)
	_rig.add_child(dummy)
	var player: SUCC = _rig.spawn(MovementRig.test_config(), Vector3(0.0, 0.01, 0.0))
	_overlay = player.get_node("DebugOverlay") as DebugOverlay
	_set_panel(true)
	return dummy


func _label(dummy: Dummy) -> DebugHealthLabel:
	return dummy.get_node("HealthLabel") as DebugHealthLabel


func _full(dummy: Dummy) -> String:
	return str(ceili(dummy.health.max_health))


func test_idle_frames_leave_the_text_alone() -> void:
	var dummy: Dummy = _setup()
	await _frames(2)
	assert_eq(_label(dummy).text, _full(dummy), "shows full health")
	_label(dummy).text = MARKER
	await _frames(10)
	assert_eq(_label(dummy).text, MARKER, "no rebuild without a health change")


func test_a_hit_shows_the_new_health() -> void:
	var dummy: Dummy = _setup()
	await _frames(2)
	_label(dummy).text = MARKER
	dummy.take_hit(Hit.new(30.0))
	await _frames(1)
	assert_eq(_label(dummy).text, str(ceili(dummy.health.health)))


func test_spawn_after_a_kill_shows_full_health() -> void:
	var dummy: Dummy = _setup()
	await _frames(2)
	dummy.take_hit(Hit.new(dummy.health.max_health))
	await _frames(1)
	assert_eq(_label(dummy).text, "0", "dead")
	dummy.spawn()
	await _frames(1)
	assert_eq(_label(dummy).text, _full(dummy), "spawn() emits nothing but still shows")


func test_first_visible_frame_shows_the_current_health() -> void:
	var dummy: Dummy = _setup()
	await _frames(2)
	_set_panel(false)
	await _frames(1)
	dummy.take_hit(Hit.new(30.0))
	await _frames(2)
	_set_panel(true)
	await _frames(1)
	assert_true(_label(dummy).visible, "visible again")
	assert_eq(_label(dummy).text, str(ceili(dummy.health.health)))

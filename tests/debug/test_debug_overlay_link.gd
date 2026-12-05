extends GutTest
## DebugOverlayLink: behaviour 2 (Q12) of workflow/plans/044-audit-cleanup.md.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")

var _rig: MovementRig


func before_each() -> void:
	_rig = MovementRig.new()
	add_child_autofree(_rig)


func after_all() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _ticks(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame
	await get_tree().process_frame


## A player with its DebugOverlay; returns the overlay.
func _spawn_overlay(panel_visible: bool = true) -> DebugOverlay:
	var player: SUCC = _rig.spawn(MovementRig.test_config(), Vector3(0.0, 0.01, 0.0))
	var overlay: DebugOverlay = player.get_node("DebugOverlay") as DebugOverlay
	_set_panel(overlay, panel_visible)
	return overlay


func _set_panel(overlay: DebugOverlay, panel_visible: bool) -> void:
	(overlay.get_node("Panel") as Control).visible = panel_visible


func _host_with_link(parent: Node) -> DebugOverlayLink:
	var host: Node3D = Node3D.new()
	parent.add_child(host)
	var link: DebugOverlayLink = DebugOverlayLink.new(host)
	link.start()
	return link


func test_finds_an_overlay_already_in_the_group() -> void:
	var overlay: DebugOverlay = _spawn_overlay()
	await _ticks(1)
	var link: DebugOverlayLink = _host_with_link(_rig)
	assert_same(link.overlay, overlay)


func test_finds_an_overlay_added_later() -> void:
	var link: DebugOverlayLink = _host_with_link(_rig)
	await _ticks(1)
	assert_null(link.overlay, "no overlay yet")
	var overlay: DebugOverlay = _spawn_overlay()
	await _ticks(1)
	assert_same(link.overlay, overlay)


func test_forgets_a_leaving_overlay_and_finds_the_next() -> void:
	var first: DebugOverlay = _spawn_overlay()
	await _ticks(1)
	var link: DebugOverlayLink = _host_with_link(_rig)
	assert_same(link.overlay, first)
	first.get_parent().free()
	await _ticks(1)
	assert_null(link.overlay, "forgotten after it left")
	var second: DebugOverlay = _spawn_overlay()
	await _ticks(1)
	assert_same(link.overlay, second)


func test_panel_visible_follows_the_panel() -> void:
	var link: DebugOverlayLink = _host_with_link(_rig)
	await _ticks(1)
	assert_false(link.panel_visible(), "false with no overlay")
	var overlay: DebugOverlay = _spawn_overlay(false)
	await _ticks(1)
	assert_false(link.panel_visible(), "panel hidden")
	_set_panel(overlay, true)
	assert_true(link.panel_visible(), "panel shown")
	_set_panel(overlay, false)
	assert_false(link.panel_visible(), "panel hidden again")


func test_freeing_the_whole_scene_raises_no_error() -> void:
	var scene: Node3D = Node3D.new()
	_rig.add_child(scene)
	# Player first, host second: siblings exit in reverse order, so the host
	# leaves the tree before the overlay does.
	var player: Node = PLAYER_SCENE.instantiate()
	scene.add_child(player)
	var link: DebugOverlayLink = _host_with_link(scene)
	var host: Node = scene.get_child(scene.get_child_count() - 1)
	await _ticks(1)
	assert_not_null(link.overlay, "found before the free")
	var exits: Array[String] = []
	host.tree_exiting.connect(func() -> void: exits.append("host"))
	link.overlay.tree_exiting.connect(func() -> void: exits.append("overlay"))
	scene.free()
	assert_eq(exits, ["host", "overlay"] as Array[String], "host leaves before the overlay")
	await _ticks(1)
	assert_engine_error_count(0, "no script error while the scene is freed")
	assert_null(link.overlay)

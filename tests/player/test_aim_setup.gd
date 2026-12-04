extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")
const TOL: float = 0.01


func _spawn(settings: AimSettings) -> SUCC:
	var player: SUCC = PLAYER_SCENE.instantiate() as SUCC
	var setup: PlayerAimSetup = player.get_node("AimSetup") as PlayerAimSetup
	setup.settings = settings
	# A per-test copy, so seeding values here doesn't change the shared .tres.
	player.config = player.config.duplicate() as SUCCConfig
	add_child_autofree(player)
	player.set_physics_process(false)
	return player


func _setup(player: SUCC) -> PlayerAimSetup:
	return player.get_node("AimSetup") as PlayerAimSetup


func test_first_frame_applies_all() -> void:
	var player: SUCC = _spawn(AimSettings.new())
	await wait_frames(2)
	assert_eq(player.config.mouse_sensitivity, 3.0)
	assert_eq(player.config.degrees_per_unit, 0.022)
	assert_false(player.camera_rig.invert_mouse_y)
	assert_almost_eq(player.camera_rig.camera.fov, 93.93, TOL)


func test_live_edits_apply() -> void:
	var settings: AimSettings = AimSettings.new()
	var player: SUCC = _spawn(settings)
	await wait_frames(2)
	settings.sensitivity = 1.5
	settings.fov = 90.0
	settings.invert_y = true
	await wait_frames(2)
	assert_eq(player.config.mouse_sensitivity, 1.5)
	assert_almost_eq(player.camera_rig.camera.fov, 73.74, TOL)
	assert_true(player.camera_rig.invert_mouse_y)


func test_fov_type_switch_keeps_number() -> void:
	var settings: AimSettings = AimSettings.new()
	settings.fov = 110.0
	var player: SUCC = _spawn(settings)
	await wait_frames(2)
	assert_almost_eq(player.camera_rig.camera.fov, 93.93, TOL)
	settings.fov_type = AimSettings.FovType.VERTICAL
	await wait_frames(2)
	assert_almost_eq(player.camera_rig.camera.fov, 110.0, TOL)


func test_first_frame_overwrites_hand_set_values() -> void:
	var player: SUCC = _spawn(AimSettings.new())
	player.config.mouse_sensitivity = 9.0
	player.config.degrees_per_unit = 0.044
	player.camera_rig.invert_mouse_y = true
	player.camera_rig.camera.fov = 90.0
	await wait_frames(2)
	assert_eq(player.config.mouse_sensitivity, 3.0)
	assert_eq(player.config.degrees_per_unit, 0.022)
	assert_false(player.camera_rig.invert_mouse_y)
	assert_almost_eq(player.camera_rig.camera.fov, 93.93, TOL)


func test_unchanged_setting_leaves_destination_alone() -> void:
	var settings: AimSettings = AimSettings.new()
	var player: SUCC = _spawn(settings)
	await wait_frames(2)
	player.config.mouse_sensitivity = 9.0
	player.camera_rig.invert_mouse_y = true
	player.camera_rig.camera.fov = 90.0
	await wait_frames(2)
	assert_eq(player.config.mouse_sensitivity, 9.0)
	assert_true(player.camera_rig.invert_mouse_y)
	assert_eq(player.camera_rig.camera.fov, 90.0)
	settings.sensitivity = 2.0
	await wait_frames(2)
	assert_eq(player.config.mouse_sensitivity, 2.0)


func test_turn_amount_per_count() -> void:
	var settings: AimSettings = AimSettings.new()
	var player: SUCC = _spawn(settings)
	await wait_frames(2)
	var before: float = player.rotation.y
	player.camera_rig.turn(Vector2(100, 0) * settings.radians_per_count())
	assert_almost_eq(rad_to_deg(before - player.rotation.y), 6.6, TOL)


func test_null_settings_uses_defaults() -> void:
	var player: SUCC = _spawn(null)
	await wait_frames(2)
	assert_almost_eq(player.camera_rig.camera.fov, 93.93, TOL)
	assert_eq(player.config.mouse_sensitivity, 3.0)


func test_parent_not_succ() -> void:
	var holder: Node = Node.new()
	var setup: PlayerAimSetup = PlayerAimSetup.new()
	holder.add_child(setup)
	add_child_autofree(holder)
	await wait_frames(2)
	assert_push_error("PlayerAimSetup: parent must be a SUCC.")
	assert_false(setup.is_processing())

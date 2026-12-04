class_name PlayerAimSetup
extends Node
## Copies AimSettings into SUCC's config, camera rig and camera, when a value changes.

## Null: all defaults.
@export var settings: AimSettings

var _player: SUCC
var _last_sensitivity: float = NAN
var _last_invert_y: Variant = null
var _last_fov: float = NAN
var _last_fov_type: int = -1


func _ready() -> void:
	if settings == null:
		settings = AimSettings.new()
	_player = get_parent() as SUCC
	if _player == null:
		push_error("PlayerAimSetup: parent must be a SUCC.")
		set_process(false)


func _process(_delta: float) -> void:
	# SUCC's camera_rig is an @onready, so it is still null in this node's _ready.
	var rig: SUCCCamera = _player.camera_rig
	if rig == null or rig.camera == null:
		return
	if settings.sensitivity != _last_sensitivity:
		_last_sensitivity = settings.sensitivity
		_player.config.mouse_sensitivity = settings.sensitivity
		_player.config.degrees_per_unit = AimSettings.DEGREES_PER_COUNT
	if settings.invert_y != _last_invert_y:
		_last_invert_y = settings.invert_y
		rig.invert_mouse_y = settings.invert_y
	if settings.fov != _last_fov or settings.fov_type != _last_fov_type:
		_last_fov = settings.fov
		_last_fov_type = settings.fov_type
		rig.camera.fov = FovMath.vertical(settings.fov, settings.fov_type)

class_name Dummy
extends StaticBody3D
## A static capsule target. It takes hits from any cause through take_hit (the
## hit contract, see Hit). At 0 health it hides, stops colliding and comes back
## after the config's respawn delay.
## Its origin is at its feet. Health logic is in TargetHealth.
## A run-owned dummy (set by RunTargets) never respawns by itself: the run
## calls spawn() and despawn().

## Every hit that counts. damage has overkill removed.
signal damaged(damage: float, health_left: float)
## Right after the damaged of the killing hit.
signal died
signal respawned

## Emitted when the capsule size is applied (also on the first sync).
## height is the applied capsule height in metres.
signal resized(height: float)

@export var config: DummyConfig

var health: TargetHealth = TargetHealth.new()
## Set by RunTargets. True: no auto-respawn; only spawn() brings it back.
var run_owned: bool = false

var _shape: CapsuleShape3D
var _mesh: CapsuleMesh
var _material: StandardMaterial3D
var _last_max_health: float = NAN
## Last applied config sizes: the shape stores 32-bit floats, so comparing
## against it would never match and would rewrite it every tick.
var _last_width: float = NAN
var _last_height: float = NAN
## NAN start: the first sync writes the colour.
var _last_color: Color = Color(NAN, NAN, NAN, NAN)

@onready var _collision: CollisionShape3D = $Collision
@onready var _mesh_instance: MeshInstance3D = $Mesh


func _init() -> void:
	# Before the rifle (priority 0): a shot on the respawn tick must see the
	# dummy back.
	process_physics_priority = -1


func _ready() -> void:
	if config == null:
		config = DummyConfig.new()
	# Own copies: instances never share a shape, mesh or material.
	_shape = _collision.shape.duplicate() as CapsuleShape3D
	_collision.shape = _shape
	_mesh = _mesh_instance.mesh.duplicate() as CapsuleMesh
	_material = _mesh.material.duplicate() as StandardMaterial3D
	_mesh.material = _material
	_mesh_instance.mesh = _mesh
	health.ticks_per_second = Engine.physics_ticks_per_second
	_sync_config()
	health.reset()


## A hit from any cause. Writes hit.result: IGNORED (dead, or damage <= 0),
## DAMAGED or KILLED; and hit.dealt: the damage that counted (0 when IGNORED).
func take_hit(hit: Hit) -> void:
	var result: Hit.Result = health.take(hit.damage, Engine.get_physics_frames())
	hit.result = result
	if result == Hit.Result.IGNORED:
		hit.dealt = 0.0
		return
	hit.dealt = health.last_damage
	damaged.emit(health.last_damage, health.health)
	if result == Hit.Result.KILLED:
		visible = false
		_collision.disabled = true
		died.emit()


func _physics_process(_delta: float) -> void:
	_sync_config()
	if run_owned:
		return
	if health.tick(Engine.get_physics_frames()):
		visible = true
		_collision.disabled = false
		respawned.emit()


## Alive at full health, visible, colliding. Emits nothing.
func spawn() -> void:
	health.reset()
	visible = true
	_collision.disabled = false


## Hidden, not colliding. Health is unchanged. Emits nothing.
func despawn() -> void:
	visible = false
	_collision.disabled = true


func _sync_config() -> void:
	if config.width != _last_width or config.height != _last_height:
		_last_width = config.width
		_last_height = config.height
		var radius: float = config.width / 2.0
		var height: float = maxf(config.height, config.width)
		var centre: Vector3 = Vector3(0.0, height / 2.0, 0.0)
		# Set height first when growing so height never drops under 2 x radius.
		_shape.height = maxf(height, _shape.height)
		_shape.radius = radius
		_shape.height = height
		_mesh.height = maxf(height, _mesh.height)
		_mesh.radius = radius
		_mesh.height = height
		_collision.position = centre
		_mesh_instance.position = centre
		resized.emit(height)
	if config.color != _last_color:
		_last_color = config.color
		_material.albedo_color = config.color
	# Only on change: a clamped value would otherwise warn every tick.
	if config.max_health != _last_max_health:
		_last_max_health = config.max_health
		health.max_health = config.max_health
	health.respawn_delay = config.respawn_delay

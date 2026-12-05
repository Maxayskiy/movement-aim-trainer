class_name Hit
extends RefCounted
## One hit, from any cause to any receiver: the hit contract's parcel.
## The cause builds a fresh Hit, sets the cause fields and delivers it with
## HitEvents.send(target, hit), the only delivery path. The receiver's
## take_hit(hit: Hit) -> void reads it and writes result and dealt. After
## delivery nobody changes or keeps it; one fresh Hit per delivery.

enum Result { IGNORED, DAMAGED, KILLED }

# Set by the cause.
## The offered damage. Receivers never change it.
var damage: float
## What hit: a rifle, a grenade, water.
var source: Object = null
## Who gets credit: the player, an enemy, or null.
var instigator: Node = null
## World-space travel direction toward the receiver. Zero: unknown.
var direction: Vector3 = Vector3.ZERO
## True when position and normal hold a contact point.
var has_point: bool = false
## Contact point. Zero when has_point is false.
var position: Vector3 = Vector3.ZERO
## Contact surface normal. Zero when has_point is false.
var normal: Vector3 = Vector3.ZERO
## Index of the hit collision shape. -1: unknown.
var shape: int = -1

# Set by the receiver.
## What the hit did.
var result: Result = Result.IGNORED
## Health really lost: overkill and shields removed.
var dealt: float = 0.0


func _init(hit_damage: float = 0.0) -> void:
	damage = hit_damage

class_name GateCrossing
extends RefCounted
## Swept test of one tick's path against a gate rectangle. Pure math: points
## come in the gate's local space. The rectangle lies in the local XY plane,
## size.x wide and size.y high, with its bottom edge centred on the origin.
## Forward is local -Z.

enum Direction { NONE, FORWARD, BACKWARD }


## FORWARD if from.z > 0 >= to.z, BACKWARD if from.z <= 0 < to.z, and in both
## cases only if the plane point lies inside the rectangle (edges included).
static func test(from_local: Vector3, to_local: Vector3, size: Vector2) -> Direction:
	var direction: Direction = Direction.NONE
	if from_local.z > 0.0 and to_local.z <= 0.0:
		direction = Direction.FORWARD
	elif from_local.z <= 0.0 and to_local.z > 0.0:
		direction = Direction.BACKWARD
	else:
		return Direction.NONE
	var t: float = from_local.z / (from_local.z - to_local.z)
	var hit: Vector3 = from_local.lerp(to_local, t)
	if absf(hit.x) > size.x / 2.0 or hit.y < 0.0 or hit.y > size.y:
		return Direction.NONE
	return direction

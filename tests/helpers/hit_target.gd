class_name HitTarget
extends StaticBody3D
## Test target: a static box that records the damage of every take_hit call.

var hits: Array[float] = []
## What take_hit writes into hit.result.
var result: Hit.Result = Hit.Result.DAMAGED


## A box of the given size centred at position.
static func make(size: Vector3, position: Vector3) -> HitTarget:
	var target: HitTarget = HitTarget.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	target.add_child(shape)
	target.position = position
	return target


## Records hit.damage and writes result; dealt is the full damage unless IGNORED.
## Keeps no reference to the Hit.
func take_hit(hit: Hit) -> void:
	hits.append(hit.damage)
	hit.result = result
	if result != Hit.Result.IGNORED:
		hit.dealt = hit.damage

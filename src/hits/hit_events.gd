extends Node
## Autoload HitEvents: the one way to deliver a Hit, and its one announcement.

## Every delivered hit, IGNORED too, after the receiver's take_hit. Listeners
## read the Hit and never change it.
signal hit_resolved(target: Object, hit: Hit)


## Delivers hit to target's take_hit(hit: Hit) -> void, then emits hit_resolved,
## all inside this call. False, with nothing delivered or announced, when target
## is null, freed or has no take_hit, or hit is null (also a push_error).
## target is a Variant, not an Object: a freed instance fails a typed Object
## parameter's check at the call, before this function can return false.
func send(target: Variant, hit: Hit) -> bool:
	if hit == null:
		push_error("HitEvents.send: hit is null.")
		return false
	if not is_instance_valid(target):
		return false
	var receiver: Object = target as Object
	if not receiver.has_method("take_hit"):
		return false
	receiver.call("take_hit", hit)
	hit_resolved.emit(receiver, hit)
	return true

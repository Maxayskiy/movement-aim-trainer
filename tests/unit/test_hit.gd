extends GutTest
## Hit and HitEvents.send: behaviour 1, 3, 4 and 5 of workflow/plans/045-hit-contract.md.
## No scene: plain receiver nodes.


## Logs every take_hit into a shared log, then writes write_result (if set).
class Receiver:
	extends Node

	var events: Array[Array]
	var calls: int = 0
	var write: bool = true
	var write_result: Hit.Result = Hit.Result.DAMAGED

	func _init(shared_log: Array[Array]) -> void:
		events = shared_log

	func take_hit(hit: Hit) -> void:
		calls += 1
		events.append(["take_hit", self, hit])
		if write:
			hit.result = write_result
			hit.dealt = hit.damage


## Removes itself (queue_free) inside take_hit.
class SelfFreeing:
	extends Node

	func take_hit(hit: Hit) -> void:
		hit.result = Hit.Result.KILLED
		queue_free()


## Sends a second hit to inner inside its own take_hit (like a grenade blast).
class Chaining:
	extends Node

	var inner: Node

	func take_hit(hit: Hit) -> void:
		HitEvents.send(inner, Hit.new(1.0))
		hit.result = Hit.Result.KILLED


## Log of take_hit and hit_resolved: [name, target, hit, result at that moment].
var _log: Array[Array] = []


func before_each() -> void:
	_log.clear()
	HitEvents.hit_resolved.connect(_on_hit_resolved)


func after_each() -> void:
	HitEvents.hit_resolved.disconnect(_on_hit_resolved)


func _on_hit_resolved(target: Object, hit: Hit) -> void:
	_log.append(["hit_resolved", target, hit, hit.result, hit.dealt])


func _resolved() -> Array[Array]:
	var found: Array[Array] = []
	for entry: Array in _log:
		if entry[0] == "hit_resolved":
			found.append(entry)
	return found


func _receiver() -> Receiver:
	var receiver: Receiver = Receiver.new(_log)
	add_child_autofree(receiver)
	return receiver


func test_new_hit_defaults() -> void:
	var hit: Hit = Hit.new()
	assert_eq(hit.damage, 0.0, "damage")
	assert_eq(hit.result, Hit.Result.IGNORED, "result")
	assert_eq(hit.dealt, 0.0, "dealt")
	assert_false(hit.has_point, "has_point")
	assert_eq(hit.direction, Vector3.ZERO, "direction")
	assert_eq(hit.position, Vector3.ZERO, "position")
	assert_eq(hit.normal, Vector3.ZERO, "normal")
	assert_eq(hit.shape, -1, "shape")
	assert_null(hit.source, "source")
	assert_null(hit.instigator, "instigator")
	assert_eq(Hit.new(25.0).damage, 25.0, "constructor damage")


func test_send_calls_take_hit_once_then_announces() -> void:
	var receiver: Receiver = _receiver()
	var hit: Hit = Hit.new(25.0)
	assert_true(HitEvents.send(receiver, hit), "returns true")
	assert_eq(receiver.calls, 1, "take_hit once")
	assert_eq(_log.size(), 2, "take_hit + hit_resolved")
	if _log.size() != 2:
		return
	assert_eq(_log[0][0], "take_hit", "take_hit first")
	assert_same(_log[0][2], hit, "same Hit instance delivered")
	assert_eq(_log[1][0], "hit_resolved", "then hit_resolved")
	assert_same(_log[1][1], receiver, "target")
	assert_same(_log[1][2], hit, "same Hit announced")
	assert_eq(_log[1][3], Hit.Result.DAMAGED, "write-back visible to listener")
	assert_eq(_log[1][4], 25.0, "dealt visible to listener")


func test_send_to_object_without_take_hit_does_nothing() -> void:
	var wall: Node = Node.new()
	add_child_autofree(wall)
	assert_false(HitEvents.send(wall, Hit.new(25.0)), "returns false")
	assert_eq(_log.size(), 0, "no hit_resolved")


func test_send_to_null_does_nothing() -> void:
	assert_false(HitEvents.send(null, Hit.new(25.0)), "returns false")
	assert_eq(_log.size(), 0, "no hit_resolved")


func test_send_to_freed_object_does_nothing() -> void:
	var receiver: Receiver = Receiver.new(_log)
	receiver.free()
	assert_false(HitEvents.send(receiver, Hit.new(25.0)), "returns false")
	assert_eq(_log.size(), 0, "no call, no hit_resolved")


func test_send_null_hit_errors_and_does_nothing() -> void:
	var receiver: Receiver = _receiver()
	assert_false(HitEvents.send(receiver, null), "returns false")
	assert_push_error_count(1, "push_error for a null hit")
	assert_eq(receiver.calls, 0, "no call")
	assert_eq(_log.size(), 0, "no hit_resolved")


func test_receiver_that_writes_nothing_is_still_announced() -> void:
	var receiver: Receiver = _receiver()
	receiver.write = false
	assert_true(HitEvents.send(receiver, Hit.new(25.0)))
	var resolved: Array[Array] = _resolved()
	assert_eq(resolved.size(), 1, "announced once")
	if resolved.size() == 1:
		assert_eq(resolved[0][3], Hit.Result.IGNORED, "result IGNORED")
		assert_eq(resolved[0][4], 0.0, "dealt 0")


func test_receiver_that_queue_frees_itself_is_still_announced() -> void:
	var receiver: SelfFreeing = SelfFreeing.new()
	add_child(receiver)
	assert_true(HitEvents.send(receiver, Hit.new(25.0)))
	var resolved: Array[Array] = _resolved()
	assert_eq(resolved.size(), 1, "announced once")
	if resolved.size() == 1:
		assert_same(resolved[0][1], receiver, "target is the receiver")
		assert_eq(resolved[0][3], Hit.Result.KILLED, "result")
	await get_tree().process_frame
	assert_false(is_instance_valid(receiver), "freed at the end of the frame")


func test_nested_send_announces_inner_hit_first() -> void:
	var inner: Receiver = _receiver()
	var outer: Chaining = Chaining.new()
	outer.inner = inner
	add_child_autofree(outer)
	assert_true(HitEvents.send(outer, Hit.new(25.0)))
	var resolved: Array[Array] = _resolved()
	assert_eq(resolved.size(), 2, "both announced once")
	if resolved.size() != 2:
		return
	assert_same(resolved[0][1], inner, "inner first")
	assert_same(resolved[1][1], outer, "outer second")
	assert_eq(inner.calls, 1, "inner take_hit once")

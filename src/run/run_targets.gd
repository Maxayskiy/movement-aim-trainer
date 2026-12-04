class_name RunTargets
extends Node3D
## A level piece: its direct Dummy children are a run's targets. Spawns and
## despawns them and counts kills since the last spawn. Knows nothing about
## gates or time: CourseRun calls it.

## On every kill and every spawn_all (killed 0).
signal kills_changed(killed: int, total: int)

var total: int:
	get:
		return _dummies.size()
var killed: int:
	get:
		return _killed

var _dummies: Array[Dummy] = []
var _killed: int = 0


func _ready() -> void:
	for child: Node in get_children():
		if child is Dummy:
			var dummy: Dummy = child as Dummy
			dummy.run_owned = true
			dummy.despawn()
			dummy.died.connect(_on_died)
			_dummies.append(dummy)


## Every target alive and visible; the kill count back to 0.
func spawn_all() -> void:
	for dummy: Dummy in _dummies:
		dummy.spawn()
	_killed = 0
	kills_changed.emit(0, total)


## Every target hidden. The kill count is kept until the next spawn.
func despawn_all() -> void:
	for dummy: Dummy in _dummies:
		dummy.despawn()


func _on_died() -> void:
	_killed += 1
	kills_changed.emit(_killed, total)

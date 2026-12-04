class_name CourseRun
extends Node
## One timed run over a level's start and finish gates. Reads the tracked
## point once per physics tick, after the player has moved, tests that tick's
## path against each gate and drives a RunClock. Separate from the level, so
## stage chains and modes can reuse levels.

signal run_started(tick: int)
signal run_finished(result: RunResult)
## A running or finished run went back to idle.
signal run_reset

## Runs after the player (priority 0) in the same physics tick.
const PHYSICS_PRIORITY: int = 100

@export var start_gate: CourseGate
@export var finish_gate: CourseGate
## The point that crosses gates: the player's hull centre (its Collision node).
@export var tracked: Node3D
## Resets the run on respawn. Null: no respawn reset.
@export var respawn: PlayerRespawn
## The run's targets: spawned on start, despawned on finish and reset.
## Null: no targets.
@export var targets: RunTargets
## Seconds added per target not killed. Read at the finish.
@export_range(0.0, 10.0, 0.1) var miss_penalty_seconds: float = 2.0

var clock: RunClock = RunClock.new()
## The result of the current finish while FINISHED, otherwise null.
var last_result: RunResult

## The tracked position at the end of the last tick (P0).
var _last_position: Vector3


func _ready() -> void:
	process_physics_priority = PHYSICS_PRIORITY
	if tracked == null or start_gate == null or finish_gate == null:
		push_error("CourseRun: start_gate, finish_gate and tracked must be set.")
		set_physics_process(false)
		return
	_last_position = tracked.global_position
	if respawn != null:
		respawn.respawned.connect(_on_respawned)


func elapsed_ticks() -> int:
	return clock.elapsed_ticks(Engine.get_physics_frames())


func _physics_process(_delta: float) -> void:
	var now: Vector3 = tracked.global_position
	var tick: int = Engine.get_physics_frames()
	match _crossing(start_gate, now):
		GateCrossing.Direction.FORWARD:
			if targets != null:
				targets.spawn_all()
			last_result = null
			clock.start(tick)
			run_started.emit(tick)
		GateCrossing.Direction.BACKWARD:
			_reset()
	if _crossing(finish_gate, now) == GateCrossing.Direction.FORWARD:
		var result: RunResult = clock.finish(tick)
		if result != null:
			_finish(result)
	_last_position = now


func _finish(result: RunResult) -> void:
	if targets != null:
		result.targets_total = targets.total
		result.targets_killed = targets.killed
	result.penalty_ticks = RunPenalty.ticks(result.missed(), miss_penalty_seconds, result.tick_rate)
	last_result = result
	if targets != null:
		targets.despawn_all()
	run_finished.emit(result)


func _crossing(gate: CourseGate, now: Vector3) -> GateCrossing.Direction:
	return GateCrossing.test(gate.to_gate_local(_last_position), gate.to_gate_local(now), gate.size)


func _reset() -> void:
	if targets != null:
		targets.despawn_all()
	last_result = null
	if clock.reset():
		run_reset.emit()


## A teleport's path never counts as a crossing.
func _on_respawned() -> void:
	_reset()
	_last_position = tracked.global_position

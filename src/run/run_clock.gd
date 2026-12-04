class_name RunClock
extends RefCounted
## Run state and time in whole physics ticks. Pure logic: the caller passes the
## tick number, so tests need no scene.

enum State { IDLE, RUNNING, FINISHED }

var state: State:
	get:
		return _state

var _state: State = State.IDLE
var _start_tick: int = 0
var _finish_tick: int = 0


## To RUNNING from any state, counting from tick.
func start(tick: int) -> void:
	_state = State.RUNNING
	_start_tick = tick


## Only while RUNNING: moves to FINISHED and returns the result. Otherwise null.
func finish(tick: int) -> RunResult:
	if _state != State.RUNNING:
		return null
	_state = State.FINISHED
	_finish_tick = tick
	return RunResult.new(_finish_tick - _start_tick, Engine.physics_ticks_per_second)


## To IDLE. True if the state changed.
func reset() -> bool:
	if _state == State.IDLE:
		return false
	_state = State.IDLE
	return true


func elapsed_ticks(now_tick: int) -> int:
	match _state:
		State.RUNNING:
			return now_tick - _start_tick
		State.FINISHED:
			return _finish_tick - _start_tick
	return 0

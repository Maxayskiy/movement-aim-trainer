extends GutTest
## RunClock and RunResult: behaviours 3 to 5, 7 and 11 of workflow/plans/042-run-gates.md.
## Ticks counted by hand at 128 ticks per second.

const SECONDS_TOL: float = 0.000001


func test_new_clock_is_idle() -> void:
	var clock: RunClock = RunClock.new()
	assert_eq(clock.state, RunClock.State.IDLE)
	assert_eq(clock.elapsed_ticks(500), 0)
	assert_null(clock.finish(10))
	assert_eq(clock.state, RunClock.State.IDLE)
	assert_false(clock.reset())


func test_start_runs_and_restarts() -> void:
	var clock: RunClock = RunClock.new()
	clock.start(100)
	assert_eq(clock.state, RunClock.State.RUNNING)
	assert_eq(clock.elapsed_ticks(228), 128)
	clock.start(300)
	assert_eq(clock.state, RunClock.State.RUNNING)
	assert_eq(clock.elapsed_ticks(310), 10)


func test_finish_returns_result_and_freezes() -> void:
	var clock: RunClock = RunClock.new()
	clock.start(100)
	var result: RunResult = clock.finish(1334)
	assert_not_null(result)
	assert_eq(result.raw_ticks, 1234)
	assert_eq(result.tick_rate, 128)
	assert_almost_eq(result.seconds(), 9.640625, SECONDS_TOL)
	assert_eq(clock.state, RunClock.State.FINISHED)
	assert_eq(clock.elapsed_ticks(5000), 1234)
	assert_null(clock.finish(2000))
	assert_eq(clock.state, RunClock.State.FINISHED)
	assert_eq(clock.elapsed_ticks(6000), 1234)


func test_reset_from_running() -> void:
	var clock: RunClock = RunClock.new()
	clock.start(100)
	assert_true(clock.reset())
	assert_eq(clock.state, RunClock.State.IDLE)
	assert_eq(clock.elapsed_ticks(200), 0)


func test_reset_from_finished() -> void:
	var clock: RunClock = RunClock.new()
	clock.start(100)
	clock.finish(150)
	assert_true(clock.reset())
	assert_eq(clock.state, RunClock.State.IDLE)
	assert_eq(clock.elapsed_ticks(200), 0)


func test_start_from_finished() -> void:
	var clock: RunClock = RunClock.new()
	clock.start(100)
	clock.finish(150)
	clock.start(400)
	assert_eq(clock.state, RunClock.State.RUNNING)
	assert_eq(clock.elapsed_ticks(450), 50)

extends GutTest
## RunResult target fields: behaviours 7 and 9 of workflow/plans/043-run-targets.md.


func test_defaults() -> void:
	var result: RunResult = RunResult.new(1234, 128)
	assert_eq(result.targets_total, 0)
	assert_eq(result.targets_killed, 0)
	assert_eq(result.penalty_ticks, 0)
	assert_eq(result.missed(), 0)
	assert_eq(result.final_ticks(), 1234)


func test_missed_and_final() -> void:
	var result: RunResult = RunResult.new(1234, 128)
	result.targets_total = 4
	result.targets_killed = 2
	result.penalty_ticks = 512
	assert_eq(result.missed(), 2)
	assert_eq(result.final_ticks(), 1746)

extends GutTest
## RunSummary: behaviour 12 of workflow/plans/021-first-course.md.


func _make(final: int, previous: int, is_new: bool) -> RunSummary:
	var summary: RunSummary = RunSummary.new()
	summary.result = RunResult.new(final, 128)
	summary.previous_best_ticks = previous
	summary.is_new_best = is_new
	return summary


func test_slower_than_best() -> void:
	var summary: RunSummary = _make(1100, 1000, false)
	assert_true(summary.has_previous_best())
	assert_eq(summary.delta_ticks(), 100)
	assert_eq(summary.best_ticks(), 1000)


func test_faster_than_best() -> void:
	var summary: RunSummary = _make(900, 1000, true)
	assert_eq(summary.delta_ticks(), -100)
	assert_eq(summary.best_ticks(), 900)


func test_first_run() -> void:
	var summary: RunSummary = _make(1000, -1, true)
	assert_false(summary.has_previous_best())
	assert_eq(summary.best_ticks(), 1000)

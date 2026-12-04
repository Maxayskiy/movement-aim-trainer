extends GutTest
## SessionBest: behaviour 11 of workflow/plans/021-first-course.md.


func test_new_has_no_best() -> void:
	var best: SessionBest = SessionBest.new()
	assert_false(best.has_best())
	assert_eq(best.best_ticks, -1)


func test_record_keeps_only_strictly_lower() -> void:
	var best: SessionBest = SessionBest.new()
	assert_true(best.record(1000))
	assert_eq(best.best_ticks, 1000)
	assert_false(best.record(1200))
	assert_eq(best.best_ticks, 1000)
	assert_false(best.record(1000), "a tie is not a new best")
	assert_eq(best.best_ticks, 1000)
	assert_true(best.record(999))
	assert_eq(best.best_ticks, 999)
	assert_true(best.has_best())

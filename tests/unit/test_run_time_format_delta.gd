extends GutTest
## RunTimeFormat.format_delta: behaviour 16 of workflow/plans/021-first-course.md.

const CASES_128: Dictionary[int, String] = {
	-54: "-0.42",
	141: "+1.10",
	0: "+0.00",
	-128: "-1.00",
	8192: "+64.00",
	-1: "-0.00",
}


func test_examples_at_128_hz() -> void:
	for ticks: int in CASES_128:
		assert_eq(RunTimeFormat.format_delta(ticks, 128), CASES_128[ticks], "%d ticks" % ticks)


func test_at_100_hz() -> void:
	assert_eq(RunTimeFormat.format_delta(100, 100), "+1.00")

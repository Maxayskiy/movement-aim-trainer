extends GutTest
## RunTimeFormat.format_penalty: behaviour 13 of workflow/plans/043-run-targets.md.

const CASES_128: Dictionary[int, String] = {
	512: "+4.00",
	256: "+2.00",
	38: "+0.29",
	0: "+0.00",
	8192: "+64.00",
}


func test_examples_at_128_hz() -> void:
	for ticks: int in CASES_128:
		assert_eq(RunTimeFormat.format_penalty(ticks, 128), CASES_128[ticks], "%d ticks" % ticks)


func test_at_100_hz() -> void:
	assert_eq(RunTimeFormat.format_penalty(100, 100), "+1.00")

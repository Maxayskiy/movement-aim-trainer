extends GutTest
## RunTimeFormat: behaviour 12 of workflow/plans/042-run-gates.md.

const CASES_128: Dictionary[int, String] = {
	0: "0:00.00",
	1: "0:00.00",
	127: "0:00.99",
	128: "0:01.00",
	1234: "0:09.64",
	6399: "0:49.99",
	7680: "1:00.00",
	76800: "10:00.00",
}


func test_examples_at_128_hz() -> void:
	for ticks: int in CASES_128:
		assert_eq(RunTimeFormat.format(ticks, 128), CASES_128[ticks], "%d ticks" % ticks)


func test_100_hz() -> void:
	assert_eq(RunTimeFormat.format(100, 100), "0:01.00")

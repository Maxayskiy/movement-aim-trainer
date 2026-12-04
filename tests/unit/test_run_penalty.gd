extends GutTest
## RunPenalty: behaviour 7 of workflow/plans/043-run-targets.md.


func test_examples_at_128_hz() -> void:
	assert_eq(RunPenalty.ticks(0, 2.0, 128), 0, "0 missed")
	assert_eq(RunPenalty.ticks(1, 2.0, 128), 256, "1 missed")
	assert_eq(RunPenalty.ticks(2, 2.0, 128), 512, "2 missed")
	assert_eq(RunPenalty.ticks(1, 0.3, 128), 38, "1 missed, 0.3 s rounds 38.4")
	assert_eq(RunPenalty.ticks(3, 0.3, 128), 114, "3 missed, 0.3 s")
	assert_eq(RunPenalty.ticks(2, 0.0, 128), 0, "0 s each")
	assert_eq(RunPenalty.ticks(-1, 2.0, 128), 0, "negative missed counts as 0")


func test_at_100_hz() -> void:
	assert_eq(RunPenalty.ticks(2, 2.0, 100), 400)

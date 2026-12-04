class_name RunResults
extends Node
## Listens to a CourseRun and builds a RunSummary for each finish, against the
## session best. Outside the level, like CourseRun, so a later stage chain is
## just another listener. The best lives in memory until the game quits.

## A finish was summarised.
signal summary_ready(summary: RunSummary)
## last_summary went back to null.
signal summary_cleared

@export var run: CourseRun

var best: SessionBest = SessionBest.new()
## The summary of the current finish, otherwise null.
var last_summary: RunSummary


func _ready() -> void:
	if run == null:
		push_error("RunResults: run must be set.")
		return
	run.run_started.connect(_on_run_started)
	run.run_finished.connect(_on_run_finished)
	run.run_reset.connect(_clear)


func _on_run_finished(result: RunResult) -> void:
	var summary: RunSummary = RunSummary.new()
	summary.result = result
	summary.previous_best_ticks = best.best_ticks
	summary.is_new_best = best.record(result.final_ticks())
	last_summary = summary
	summary_ready.emit(summary)


func _on_run_started(_tick: int) -> void:
	_clear()


func _clear() -> void:
	if last_summary == null:
		return
	last_summary = null
	summary_cleared.emit()

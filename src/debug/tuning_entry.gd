class_name TuningEntry
extends Resource
## One row of the dev tuning panel: which SUCCConfig value it edits, how it is
## labelled and its slider range. Range values are in display units.

## How the stored value (metres) shows on screen.
enum Unit { NONE, U, U_PER_S, U_PER_S2 }

## The SUCCConfig property this row edits.
@export var property: StringName
@export var label: String = ""
@export var unit: Unit = Unit.NONE
@export var min_value: float = 0.0
@export var max_value: float = 1.0
@export var step: float = 0.01

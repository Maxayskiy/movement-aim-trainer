class_name AimSettings
extends Resource
## Mouse and view settings, edited in the inspector (aim_settings.tres).

enum FovType { HORIZONTAL_4_3, HORIZONTAL_16_9, VERTICAL }

## Degrees of turn per mouse count at sensitivity 1 (TF2, CS2, Apex, Titanfall 2).
## Fixes what the sensitivity units mean; not a feel value.
const DEGREES_PER_COUNT: float = 0.022

## TF2/CS units: sensitivity x 0.022 degrees per mouse count.
@export_range(0.05, 20.0, 0.01) var sensitivity: float = 3.0
## Degrees, measured as fov_type says.
@export_range(60.0, 130.0, 1.0) var fov: float = 110.0
@export var fov_type: FovType = FovType.HORIZONTAL_4_3
## On: moving the mouse forward looks down.
@export var invert_y: bool = false


func radians_per_count() -> float:
	return deg_to_rad(sensitivity * DEGREES_PER_COUNT)

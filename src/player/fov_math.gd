class_name FovMath
extends RefCounted
## Field-of-view conversions. Angles in degrees.

## Per FOV type: the screen aspect its value is measured on (0: vertical, no
## conversion) and its short label. A new type needs one entry here.
const TYPES: Dictionary = {
	AimSettings.FovType.HORIZONTAL_4_3: {"aspect": 4.0 / 3.0, "label": "h4:3"},
	AimSettings.FovType.HORIZONTAL_16_9: {"aspect": 16.0 / 9.0, "label": "h16:9"},
	AimSettings.FovType.VERTICAL: {"aspect": 0.0, "label": "v"},
}


## Godot's vertical angle for a value measured as `type` says.
static func vertical(fov: float, type: AimSettings.FovType) -> float:
	var aspect: float = TYPES[type]["aspect"]
	if aspect == 0.0:
		return fov
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(fov) / 2.0) / aspect))


## Horizontal angle of a vertical angle on a screen of this width / height.
static func horizontal_at(vertical_deg: float, aspect: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(vertical_deg) / 2.0) * aspect))


## "110 h4:3 (94° v, 125° h)": the value, its type, then vertical and horizontal angles.
static func describe(fov: float, type: AimSettings.FovType, aspect: float) -> String:
	var label: String = TYPES[type]["label"]
	var v: float = vertical(fov, type)
	return (
		"%d %s (%d° v, %d° h)" % [roundi(fov), label, roundi(v), roundi(horizontal_at(v, aspect))]
	)

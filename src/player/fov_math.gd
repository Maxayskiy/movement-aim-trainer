class_name FovMath
extends RefCounted
## Field-of-view conversions. Angles in degrees.

const ASPECT_4_3: float = 4.0 / 3.0
const ASPECT_16_9: float = 16.0 / 9.0


## Godot's vertical angle for a value measured as `type` says.
static func vertical(fov: float, type: AimSettings.FovType) -> float:
	var aspect: float
	match type:
		AimSettings.FovType.HORIZONTAL_4_3:
			aspect = ASPECT_4_3
		AimSettings.FovType.HORIZONTAL_16_9:
			aspect = ASPECT_16_9
		_:
			return fov
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(fov) / 2.0) / aspect))


## Horizontal angle of a vertical angle on a screen of this width / height.
static func horizontal_at(vertical_deg: float, aspect: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(vertical_deg) / 2.0) * aspect))


## "110 h4:3 (94° v, 125° h)": the value, its type, then vertical and horizontal angles.
static func describe(fov: float, type: AimSettings.FovType, aspect: float) -> String:
	var label: String
	match type:
		AimSettings.FovType.HORIZONTAL_4_3:
			label = "h4:3"
		AimSettings.FovType.HORIZONTAL_16_9:
			label = "h16:9"
		_:
			label = "v"
	var v: float = vertical(fov, type)
	return (
		"%d %s (%d° v, %d° h)" % [roundi(fov), label, roundi(v), roundi(horizontal_at(v, aspect))]
	)

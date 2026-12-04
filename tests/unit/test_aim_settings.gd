extends GutTest


func test_defaults() -> void:
	var s: AimSettings = AimSettings.new()
	assert_eq(s.sensitivity, 3.0)
	assert_eq(s.fov, 110.0)
	assert_eq(s.fov_type, AimSettings.FovType.HORIZONTAL_4_3)
	assert_false(s.invert_y)


func test_degrees_per_count_constant() -> void:
	assert_eq(AimSettings.DEGREES_PER_COUNT, 0.022)


func test_radians_per_count() -> void:
	var s: AimSettings = AimSettings.new()
	assert_almost_eq(s.radians_per_count(), deg_to_rad(0.066), 0.000001)
	s.sensitivity = 1.5
	assert_almost_eq(s.radians_per_count(), deg_to_rad(0.033), 0.000001)

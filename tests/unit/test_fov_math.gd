extends GutTest

const TOL: float = 0.01
const WIDE: float = 16.0 / 9.0


func test_vertical_from_horizontal_4_3() -> void:
	assert_almost_eq(FovMath.vertical(110.0, AimSettings.FovType.HORIZONTAL_4_3), 93.93, TOL)
	assert_almost_eq(FovMath.vertical(90.0, AimSettings.FovType.HORIZONTAL_4_3), 73.74, TOL)
	assert_almost_eq(FovMath.vertical(60.0, AimSettings.FovType.HORIZONTAL_4_3), 46.83, TOL)
	assert_almost_eq(FovMath.vertical(130.0, AimSettings.FovType.HORIZONTAL_4_3), 116.26, TOL)


func test_vertical_from_horizontal_16_9() -> void:
	assert_almost_eq(FovMath.vertical(103.0, AimSettings.FovType.HORIZONTAL_16_9), 70.53, TOL)


func test_vertical_passes_through() -> void:
	assert_almost_eq(FovMath.vertical(90.0, AimSettings.FovType.VERTICAL), 90.0, TOL)


func test_same_number_three_types() -> void:
	var v: float = FovMath.vertical(110.0, AimSettings.FovType.VERTICAL)
	var h43: float = FovMath.vertical(110.0, AimSettings.FovType.HORIZONTAL_4_3)
	var h169: float = FovMath.vertical(110.0, AimSettings.FovType.HORIZONTAL_16_9)
	assert_almost_eq(v, 110.0, TOL)
	assert_gt(absf(v - h43), 1.0)
	assert_gt(absf(h43 - h169), 1.0)


func test_horizontal_at() -> void:
	var v110: float = FovMath.vertical(110.0, AimSettings.FovType.HORIZONTAL_4_3)
	var v90: float = FovMath.vertical(90.0, AimSettings.FovType.HORIZONTAL_4_3)
	var v103: float = FovMath.vertical(103.0, AimSettings.FovType.HORIZONTAL_16_9)
	assert_almost_eq(FovMath.horizontal_at(v110, WIDE), 124.59, TOL)
	assert_almost_eq(FovMath.horizontal_at(v90, WIDE), 106.26, TOL)
	assert_almost_eq(FovMath.horizontal_at(v90, 4.0 / 3.0), 90.0, TOL)
	assert_almost_eq(FovMath.horizontal_at(v103, WIDE), 103.0, TOL)
	assert_gt(FovMath.horizontal_at(v90, 21.0 / 9.0), FovMath.horizontal_at(v90, WIDE))


func test_describe() -> void:
	assert_eq(
		FovMath.describe(110.0, AimSettings.FovType.HORIZONTAL_4_3, WIDE),
		"110 h4:3 (94° v, 125° h)"
	)
	assert_eq(
		FovMath.describe(103.0, AimSettings.FovType.HORIZONTAL_16_9, WIDE),
		"103 h16:9 (71° v, 103° h)"
	)
	assert_eq(FovMath.describe(90.0, AimSettings.FovType.VERTICAL, WIDE), "90 v (90° v, 121° h)")

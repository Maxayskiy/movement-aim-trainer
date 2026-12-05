extends GutTest
## PNG crosshair: workflow/plans/024-png-crosshair.md.

const CROSSHAIR_SCENE: PackedScene = preload("res://src/ui/crosshair.tscn")
const SCREEN: Vector2 = Vector2(2560.0, 1440.0)
const CENTER: Vector2 = Vector2(1280.0, 720.0)
const HUD_THEME_PATH: String = "res://assets/ui/hud_theme.tres"
const COURSES: Array[String] = [
	"res://levels/course_01/course_01.tscn",
	"res://levels/movement_course/movement_course.tscn",
]


func _mount(cross: Crosshair) -> void:
	var holder: Control = Control.new()
	holder.size = SCREEN
	add_child_autofree(holder)
	holder.add_child(cross)


func test_rect_even_size_scale_one() -> void:
	assert_eq(Crosshair.draw_rect_for(SCREEN, Vector2(32, 32), 1.0), Rect2(1264, 704, 32, 32))


func test_rect_odd_size_scale_one() -> void:
	assert_eq(Crosshair.draw_rect_for(SCREEN, Vector2(31, 31), 1.0), Rect2(1264, 704, 31, 31))


func test_rect_scale_two() -> void:
	assert_eq(Crosshair.draw_rect_for(SCREEN, Vector2(32, 32), 2.0), Rect2(1248, 688, 64, 64))


func test_rect_scale_non_whole() -> void:
	assert_eq(Crosshair.draw_rect_for(SCREEN, Vector2(32, 32), 1.5), Rect2(1256, 696, 48, 48))


func test_rect_whole_pixels_and_centred() -> void:
	for tex: Vector2 in [Vector2(32, 32), Vector2(31, 31), Vector2(50, 50)]:
		for s: float in [0.25, 0.35, 1.0, 1.5, 4.0]:
			var rect: Rect2 = Crosshair.draw_rect_for(SCREEN, tex, s)
			assert_eq(rect.position, rect.position.floor(), "whole position %s x%s" % [tex, s])
			assert_eq(rect.size, rect.size.round(), "whole size %s x%s" % [tex, s])
			var off: Vector2 = (rect.position + rect.size / 2.0 - CENTER).abs()
			assert_true(off.x <= 0.5 and off.y <= 0.5, "centred %s x%s: %s" % [tex, s, off])


func test_scene_filter_linear_and_scale_one_size() -> void:
	var cross: Crosshair = CROSSHAIR_SCENE.instantiate() as Crosshair
	autofree(cross)
	assert_eq(cross.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR)
	assert_not_null(cross.texture)
	assert_eq(cross.crosshair_scale, 1.0)
	var rect: Rect2 = Crosshair.draw_rect_for(SCREEN, cross.texture.get_size(), 1.0)
	assert_eq(rect.size, cross.texture.get_size())


func test_scale_change_applies_next_frame() -> void:
	var cross: Crosshair = CROSSHAIR_SCENE.instantiate() as Crosshair
	_mount(cross)
	await get_tree().process_frame
	await get_tree().process_frame
	var before: Rect2 = cross.last_rect
	cross.crosshair_scale = 2.0
	await get_tree().process_frame
	await get_tree().process_frame
	assert_ne(cross.last_rect, before)
	assert_eq(cross.last_rect.size, (cross.texture.get_size() * 2.0).round())


func test_ignores_mouse() -> void:
	var cross: Crosshair = CROSSHAIR_SCENE.instantiate() as Crosshair
	autofree(cross)
	assert_eq(cross.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_null_texture_draws_nothing() -> void:
	var cross: Crosshair = CROSSHAIR_SCENE.instantiate() as Crosshair
	cross.texture = null
	_mount(cross)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_no_new_orphans()
	assert_eq(cross.last_rect, Rect2())


func test_courses_use_png_crosshair_under_other_layers() -> void:
	for path: String in COURSES:
		var course: Node = (load(path) as PackedScene).instantiate()
		add_child_autofree(course)
		var node: Node = course.get_node_or_null("UI/HUD/Crosshair")
		assert_true(node is Crosshair, "%s Crosshair type" % path)
		assert_false(node is Label, "%s no Label" % path)
		assert_not_null((node as Crosshair).texture, "%s texture" % path)
		var hud_layer: CanvasLayer = course.get_node("UI") as CanvasLayer
		var feedback_scene: PackedScene = load("res://src/ui/hit_feedback.tscn") as PackedScene
		var feedback: CanvasLayer = feedback_scene.instantiate() as CanvasLayer
		autofree(feedback)
		assert_gt(feedback.layer, hud_layer.layer, "%s hit feedback above HUD" % path)
		var overlay: CanvasLayer = (
			(load("res://src/debug/debug_overlay.tscn") as PackedScene).instantiate() as CanvasLayer
		)
		autofree(overlay)
		assert_gt(overlay.layer, feedback.layer, "%s overlay above feedback" % path)


func test_theme_has_no_crosshair_type() -> void:
	var theme: Theme = load(HUD_THEME_PATH) as Theme
	assert_false(theme.get_type_list().has(&"HUDCrosshair"))

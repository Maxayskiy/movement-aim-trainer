# Saves a PNG of a scene with the debug overlay on. Used by screenshot.ps1.
# Run (windowed, not headless):
#   godot --path <root> -s <abs path of this file> -- <scene> <frames> <out>
# <scene> is a res:// path, <frames> the physics frames to wait, <out> the PNG path.
# Prints "SCREENSHOT PROJECT <path>", "SCREENSHOT OVERLAYS <n>", then "SCREENSHOT SAVED <path>".
# Exits 1 (with a message on stderr) on any failure.
# Loads the scene in _initialize, not _init: _init runs before autoloads are
# registered, so scripts that name an autoload (HitEvents) would fail to compile.
extends SceneTree

var _frames_left: int = 0
var _out: String = ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 3:
		_fail("expected three arguments after --: scene, frames, out")
		return
	_out = args[2]
	_frames_left = args[1].to_int()
	if _frames_left < 1:
		_fail("frames must be at least 1: %s" % args[1])
		return
	print("SCREENSHOT PROJECT %s" % ProjectSettings.globalize_path("res://"))
	var packed: PackedScene = load(args[0]) as PackedScene
	if packed == null:
		_fail("scene does not load: %s" % args[0])
		return
	var scene: Node = packed.instantiate()
	# The scene is not in the tree yet, so start_visible is set before DebugOverlay._ready().
	print("SCREENSHOT OVERLAYS %d" % _show_overlays(scene))
	root.add_child(scene)
	physics_frame.connect(_on_physics_frame)


## Sets start_visible on every DebugOverlay under node (node included). Returns how many.
func _show_overlays(node: Node) -> int:
	var found: int = 0
	var overlay: DebugOverlay = node as DebugOverlay
	if overlay != null:
		overlay.start_visible = true
		found += 1
	for child: Node in node.get_children():
		found += _show_overlays(child)
	return found


func _on_physics_frame() -> void:
	_frames_left -= 1
	if _frames_left > 0:
		return
	physics_frame.disconnect(_on_physics_frame)
	# Let the last frame draw before reading the viewport.
	await process_frame
	await process_frame
	var image: Image = root.get_texture().get_image()
	if image == null or image.is_empty():
		_fail("the viewport has no image")
		return
	var err: Error = image.save_png(_out)
	if err != OK:
		_fail("could not save %s (error %d)" % [_out, err])
		return
	print("SCREENSHOT SAVED %s" % _out)
	quit(0)


func _fail(reason: String) -> void:
	printerr("screenshot.gd: %s" % reason)
	quit(1)

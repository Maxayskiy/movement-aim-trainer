extends GutTest
## Behaviour 8 of workflow/plans/038-debug-label-cleanup.md: the player scene's
## typed node exports point at the right siblings.

const PLAYER_SCENE: PackedScene = preload("res://src/player/player.tscn")


func test_player_scene_exports() -> void:
	var player: Node = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	var overlay: DebugOverlay = player.get_node("DebugOverlay") as DebugOverlay
	var rifle: Rifle = player.get_node("Rifle") as Rifle
	var respawn: PlayerRespawn = player.get_node("Respawn") as PlayerRespawn
	var markers: HitMarkers = player.get_node("HitMarkers") as HitMarkers
	var feedback: HitFeedback = player.get_node("HitFeedback") as HitFeedback
	assert_same(markers.overlay, overlay, "HitMarkers.overlay")
	assert_same(markers.rifle, rifle, "HitMarkers.rifle")
	assert_same(markers.respawn, respawn, "HitMarkers.respawn")
	assert_same(feedback.player, player, "HitFeedback.player")
	assert_same(overlay.respawn, respawn, "DebugOverlay.respawn")

extends GutTest
## HitFeedback reacts to any player-credited hit from HitEvents, whatever the
## source: behaviour 6 of workflow/plans/045-hit-contract.md. No rifle shot:
## hits go straight to a dummy with HitEvents.send.

const DUMMY_SCENE: PackedScene = preload("res://src/targets/dummy.tscn")
const DUMMY_CONFIG_PATH: String = "res://src/targets/dummy_config.tres"
const FEEDBACK_CONFIG_PATH: String = "res://src/ui/hit_feedback_config.tres"
const ALPHA_TOL: float = 0.001
const FLOAT_TOL: float = 0.0001
const KILL_DAMAGE: float = 1000.0
const HIT_DAMAGE: float = 10.0

var _rig: MovementRig
var _player: SUCC
var _feedback: HitFeedback
var _view: HitMarkerView
var _config: HitFeedbackConfig
var _dummy: Dummy
## A plain stand-in for a future cause (grenade, hazard).
var _source: Node


func before_each() -> void:
	_rig = MovementRig.new()
	add_child_autofree(_rig)
	_player = _rig.spawn(MovementRig.test_config())
	_feedback = _player.get_node("HitFeedback") as HitFeedback
	_view = _feedback.get_node("Marker") as HitMarkerView
	_config = (load(FEEDBACK_CONFIG_PATH) as HitFeedbackConfig).duplicate() as HitFeedbackConfig
	_feedback.config = _config
	_dummy = DUMMY_SCENE.instantiate() as Dummy
	_dummy.config = (load(DUMMY_CONFIG_PATH) as DummyConfig).duplicate() as DummyConfig
	_dummy.config.max_health = 100.0
	_dummy.position = Vector3(0.0, 0.0, -10.0)
	_rig.add_child(_dummy)
	_source = Node.new()
	add_child_autofree(_source)
	watch_signals(_feedback)
	await get_tree().process_frame


func _now() -> float:
	return Time.get_ticks_usec() / 1e6


func _assert_color(got: Color, expected: Color, text: String) -> void:
	assert_almost_eq(got.r, expected.r, FLOAT_TOL, text + " r")
	assert_almost_eq(got.g, expected.g, FLOAT_TOL, text + " g")
	assert_almost_eq(got.b, expected.b, FLOAT_TOL, text + " b")
	assert_almost_eq(got.a, expected.a, FLOAT_TOL, text + " a")


## Sends a point-less hit from _source to the dummy, then lets one frame draw.
func _send(damage: float, instigator: Node) -> Hit:
	var hit: Hit = Hit.new(damage)
	hit.source = _source
	hit.instigator = instigator
	hit.has_point = false
	assert_true(HitEvents.send(_dummy, hit), "delivered")
	await get_tree().process_frame
	return hit


func _assert_nothing() -> void:
	assert_signal_emit_count(_feedback, "hitsound_played", 0, "no hit sound")
	assert_signal_emit_count(_feedback, "killsound_played", 0, "no kill sound")
	assert_almost_eq(_feedback.fade.alpha(_now()), 0.0, ALPHA_TOL, "no marker")
	assert_almost_eq(_view.alpha, 0.0, ALPHA_TOL, "nothing drawn")


func test_player_kill_from_any_source_shows_kill_feedback() -> void:
	var hit: Hit = await _send(KILL_DAMAGE, _player)
	assert_eq(hit.result, Hit.Result.KILLED, "killed")
	assert_signal_emit_count(_feedback, "killsound_played", 1)
	assert_signal_emit_count(_feedback, "hitsound_played", 0)
	assert_true(_feedback.fade.killed, "kill marker")
	assert_gt(_view.alpha, 0.0, "marker showing")
	_assert_color(_view.color, _config.kill_color, "view colour")


func test_player_damage_from_any_source_shows_hit_feedback() -> void:
	var hit: Hit = await _send(HIT_DAMAGE, _player)
	assert_eq(hit.result, Hit.Result.DAMAGED, "damaged")
	assert_signal_emit_count(_feedback, "hitsound_played", 1)
	assert_signal_emit_count(_feedback, "killsound_played", 0)
	assert_false(_feedback.fade.killed, "hit marker")
	assert_gt(_view.alpha, 0.0, "marker showing")
	_assert_color(_view.color, _config.hit_color, "view colour")


func test_no_instigator_gives_nothing() -> void:
	var hit: Hit = await _send(KILL_DAMAGE, null)
	assert_eq(hit.result, Hit.Result.KILLED, "the hit still killed")
	_assert_nothing()


func test_other_instigator_gives_nothing() -> void:
	var other: Node = Node.new()
	add_child_autofree(other)
	var hit: Hit = await _send(KILL_DAMAGE, other)
	assert_eq(hit.result, Hit.Result.KILLED, "the hit still killed")
	_assert_nothing()


func test_ignored_player_hit_gives_nothing() -> void:
	var hit: Hit = await _send(0.0, _player)
	assert_eq(hit.result, Hit.Result.IGNORED, "ignored")
	_assert_nothing()


func test_null_player_gives_nothing() -> void:
	_feedback.player = null
	var hit: Hit = await _send(KILL_DAMAGE, _player)
	assert_eq(hit.result, Hit.Result.KILLED, "the hit still killed")
	_assert_nothing()

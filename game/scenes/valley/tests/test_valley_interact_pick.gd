extends SceneTree
## Lane scenes, round seven: the valley's interact key follows the one rule (InteractPick), headless in the real
## LivingValley. A resident stands in front of the notice board: facing the board, the key and the prompt are the
## board's; turned to the resident at arm's length, they are the resident's; the pick holds what it chose through a
## small turn. Zero script errors, zero orphans.
##   godot --headless --path game --script res://scenes/valley/tests/test_valley_interact_pick.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const U := preload("res://people/tests/t_util.gd")

var _log: Logger = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _face(lv: LivingValley, at: Vector3) -> void:
	var p := lv.player_actor.global_position
	lv.player_actor.face_yaw = atan2(at.x - p.x, at.z - p.z)
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look


func _run() -> void:
	var u = U.new("valley_interact_pick")
	_log = _Log.new()
	OS.add_logger(_log)
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var tmp := OS.get_user_data_dir().path_join("scenes_valley_interact_pick")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	var t_wait := Time.get_ticks_msec()          # the valley is up when its world and hero are (a cap, not a clock)
	while (lv.world == null or lv.player_actor == null) and Time.get_ticks_msec() - t_wait < 90000:
		await process_frame
	await _settle(6)
	var board := ValleyDeeds.NOTICE_BOARD_POS
	var gy := float(lv.world.landscape.ground_y_at(board.x, board.z + 2.0)) + 0.1
	lv.world.teleport_player(lv.player_actor, Vector3(board.x, gy, board.z + 2.0))
	await _settle(2)
	var me := lv.player_actor.global_position
	var board_at := Vector3(board.x, me.y, board.z)
	# A resident steps in front of the board, half a metre off the line to it.
	var talk := ValleyTalk.of(lv)
	var res: ValleyResidents = talk._residents()
	var who: ValleyResidents.Agent = null
	if res != null:
		for a: ValleyResidents.Agent in res.agents:
			if (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) and not (a.activity == "stall_front" and a.phase == ValleyResidents.PH_AT):
				who = a
				break
	u.check(who != null, "a resident is out in the valley to stand in the way")
	if who == null:
		quit(u.finish())
		return
	var stand := board_at.lerp(me, 0.55) + Vector3(0.45, 0.0, 0.0)
	who.pos = stand
	_face(lv, board_at)
	var cands := lv.interact_candidates()
	var kinds := cands.map(func(c: Dictionary) -> String: return String(c.kind))
	u.check("deeds_board" in kinds and "talk" in kinds, "both the board and the resident are in reach", kinds)
	var t := lv.interact_target()
	u.check(String(t.get("kind", "")) == "deeds_board", "facing the board with a resident in front of it: the key is the board's", t)
	u.check(lv.interact_prompt().contains("notice board"), "and the prompt says so (the same pick)", lv.interact_prompt())
	# A small turn toward the resident: the board holds (the pick's memory), no flicker.
	var yaw_b := lv.player_actor.face_yaw
	var yaw_r := atan2(stand.x - me.x, stand.z - me.z)
	var toward := signf(wrapf(yaw_r - yaw_b, -PI, PI))
	lv.player_actor.face_yaw = yaw_b + deg_to_rad(6.0) * toward
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	u.check(String(lv.interact_target().get("kind", "")) == "deeds_board", "a small turn toward the resident keeps the board", lv.interact_target())
	# Turned square to the resident (who is nearer): the key talks.
	lv.player_actor.face_yaw = yaw_r + deg_to_rad(20.0) * toward
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	var t2 := lv.interact_target()
	u.check(String(t2.get("kind", "")) == "talk" and String(t2.get("key", "")) == who.key, "turned away from the board to the resident: the key talks to them", t2)
	u.check(lv.interact_prompt().begins_with("[@interact] Talk to"), "and the prompt names the talk", lv.interact_prompt())
	# The key itself, facing the board: the board's card opens, no conversation.
	_face(lv, board_at)
	lv.action_context_interact()
	await _settle(2)
	u.check(lv.deeds_presenter != null and String(lv.deeds_presenter._card_kind) == "board" and not talk.is_open(),
		"E facing the board opens the board, not a conversation", [lv.deeds_presenter._card_kind if lv.deeds_presenter != null else "", talk.is_open()])
	lv.hud_orchestrator.close_interaction_card()
	await _settle(1)
	# Behind the player: nothing.
	who.pos = board_at + Vector3(0.0, 0.0, -6.0)
	lv.world.teleport_player(lv.player_actor, Vector3(board.x, gy, board.z + 2.7))
	await _settle(1)
	lv.player_actor.face_yaw = atan2(me.x - board_at.x, me.z - board_at.z)
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	var t3 := lv.interact_target()
	u.check(String(t3.get("kind", "")) != "deeds_board", "with the board behind the player beyond arm's length the key does not reach it", t3)
	# ---- teardown ----
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _settle(3)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	var errs := _log.call(&"error_count") as int
	u.check(errs == 0 and orphans == 0, "zero script errors and zero orphan nodes after teardown", "errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	quit(u.finish())

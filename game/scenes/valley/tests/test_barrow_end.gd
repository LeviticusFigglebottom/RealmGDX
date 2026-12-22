extends SceneTree
## The end of the Hollowbone Barrow, and its way out, in the live valley (audit of playtest 2: "ends in an empty room").
##   BE1  the hero lies on a bier in the last room, his stone and his chest beside him, and there is floor before all three
##   BE2  the prompts: the chest at the chest, the stone at the stone, nothing in between, the way out only at the way out
##   BE3  the key does what the prompt says, and far from the way out it does not carry him up
##   BE4  the chest gives Fordkeeper by its name, with its story, two draughts and coin; once
##   BE6  out of the water of every pool, by the keys, back to the dry floor: nobody is shut in
##   BE5  after a save and a load the chest is open, the blade is in the pack, and a second go gives nothing
## Plants (`-- plant=<name>`, must go red): `anywhere` (the way out reaches 40 m), `forget` (the chest is not remembered).
## Run: godot --headless --path game --script res://scenes/valley/tests/test_barrow_end.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _passed := 0
var _failed := 0
var _plant := ""
var _reach: Dictionary = {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("plant="):
			_plant = a.substr(6)
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String) -> void:
	_passed += 1 if cond else 0
	_failed += 0 if cond else 1
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", gid, what])


func _settle(n := 4) -> void:
	for _i in n:
		await physics_frame
	for _i in 2:
		await process_frame


func _spawn(base: String, cfg := {}) -> LivingValley:
	var lv := (load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	if not cfg.is_empty():
		lv.apply_session_config(cfg)
	root.add_child(lv)
	return lv


func _free(lv: LivingValley) -> void:
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle()


func _still(lv: LivingValley) -> void:
	for rec: Dictionary in lv.world.dungeon_bestiary.occupants:
		rec.hold_t = 1e9


## A stand cell the walk check reaches, `want_m` from `p` (and 2.3 m clear of `clear_of`): where a player can really be.
func _stand(lv: LivingValley, p: Vector3, want_m: float, clear_of := Vector3.INF) -> Vector3:
	var best := Vector3.INF
	var err := INF
	if _reach.is_empty():
		_reach = DungeonWalkability.lint(lv.world.dungeon_built, {keep_reach = true}).get("reach", {})
	for c: Vector3i in _reach:
		var w := lv.world.dungeon_world_pos(Vector3(c) + Vector3(0.5, 0.3, 0.5))
		if absf(w.y - p.y) > 2.5:
			continue
		if clear_of.is_finite() and Vector2(w.x - clear_of.x, w.z - clear_of.z).length() < 2.3:
			continue
		var e := absf(Vector2(w.x - p.x, w.z - p.z).length() - want_m)
		if e < err:
			err = e
			best = w
	return best


func _go(lv: LivingValley, at: Vector3) -> String:
	lv.world.teleport_player(lv.player_actor, at)
	await _settle(2)
	lv.hud._sync_compass_and_prompt_from_parent()
	return lv.hud.prompt_text()


func _blades(lv: LivingValley) -> Array:
	return lv.session.m9_world.item_ledger.list_items(lv.local_slot).filter(func(it: ItemModel) -> bool: return it.display_name == "Fordkeeper")


## Into the water of each pool, on each side of it, and out by walking and jumping toward the nearest dry floor.
func _pools(lv: LivingValley) -> void:
	var plan := lv.world.dungeon_built["plan"] as DungeonGrammar.Plan
	var stuck: Array[String] = []
	var tried := 0
	for pool: Dictionary in plan.water_pools:
		var lo: Vector3i = pool["lo"]
		var hi: Vector3i = pool["hi"]
		for at: Vector2i in [Vector2i(lo.x + 9, lo.z + 9), Vector2i(hi.x - 10, lo.z + 9), Vector2i(lo.x + 9, hi.z - 10), Vector2i(hi.x - 10, hi.z - 10)]:
			if DungeonGrammar.is_reliquary_dry(at.x, at.y, pool):
				continue
			tried += 1
			var a := lv.player_actor
			lv.world.teleport_player(a, lv.world.dungeon_world_pos(Vector3(at.x + 0.5, lo.y + 1.0, at.y + 0.5)))
			await _settle(20)
			var low := a.global_position.y
			var goal := _stand(lv, a.global_position + Vector3(0, 0.8, 0), 0.0)
			var t0 := Time.get_ticks_msec()
			var out := false
			Input.action_press(&"move_forward")
			while Time.get_ticks_msec() - t0 < 25000:
				var to := goal - a.global_position
				lv.player_ctrl.cam_yaw = atan2(-to.x, -to.z)
				if Engine.get_physics_frames() % 40 == 0:
					Input.action_press(&"jump")
				elif Engine.get_physics_frames() % 40 == 6:
					Input.action_release(&"jump")
				await physics_frame
				if a.global_position.y >= goal.y - 0.4 and Vector2(to.x, to.z).length() < 1.0:
					out = true
					break
			Input.action_release(&"move_forward")
			Input.action_release(&"jump")
			if not out:
				stuck.append("%s at %.1f, %.1f below the floor, %.1f m from it" % [str(at), low, goal.y - a.global_position.y, Vector2(goal.x - a.global_position.x, goal.z - a.global_position.z).length()])
	_ok("BE6", tried > 0 and stuck.is_empty(), "%d ways into the water, %d without a way out %s" % [tried, stuck.size(), str(stuck)])


func _run() -> void:
	var base := OS.get_user_data_dir().path_join("test_barrow_end")
	DirAccess.make_dir_recursive_absolute(base)
	var lv := _spawn(base)
	await _settle(6)
	var end: BarrowEnd = lv.world.barrow_end
	if end == null or not end.chest_at.is_finite():
		_ok("BE1", false, "the barrow has no bier")
		quit(1)
		return
	_still(lv)
	lv.action_toggle_dungeon()
	await _settle()
	var words: Dictionary = BarrowEnd.text()["prompts"]
	var by_chest := _stand(lv, end.chest_at, 1.3)
	var by_stone := _stand(lv, end.stone_at, 2.6, end.chest_at)
	var before := _stand(lv, end.stone_at, 6.0)
	var by_door := _stand(lv, end.way_out_at, 0.5)
	var far := _stand(lv, end.way_out_at, 34.0)
	var d := func(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
	var hero_room: Dictionary = (lv.world.dungeon_built["plan"] as DungeonGrammar.Plan).rooms["hero_room"]
	var cell := Vector3i((hero_room["bier"] as Dictionary)["at"] as Vector3i)
	var vol: VoxelVolume = lv.world.dungeon_built["volume"]
	var hollow := 0
	var right: Vector3i = (hero_room["bier"] as Dictionary)["right"]
	var deep: Vector3i = (hero_room["bier"] as Dictionary)["toward"]
	for i in range(-13, 14):
		var filled := false
		for k in range(-3, 4):
			var c := cell + right * i + deep * k + Vector3i(0, 11, 0)
			filled = filled or vol.get_voxel(c.x, c.y, c.z) != 0
		hollow += 0 if filled else 1
	_ok("BE1", hollow <= 3 and d.call(by_chest, end.chest_at) < 1.7 and d.call(by_stone, end.stone_at) < 2.9 and absf(d.call(before, end.stone_at) - 6.0) < 0.6,
		"he lies there (%d of 27 empty along him); a player stands %.2f m from the chest, %.2f m from the stone, %.2f m before it" % [hollow, d.call(by_chest, end.chest_at), d.call(by_stone, end.stone_at), d.call(before, end.stone_at)])

	if _plant == "anywhere":
		end.way_out_at = far
	var got := [await _go(lv, by_chest), await _go(lv, by_stone), await _go(lv, before), await _go(lv, by_door), await _go(lv, far)]
	_ok("BE2", got == ["[E] %s" % words["chest"], "[E] %s" % words["stone"], "", "[E] %s" % words["way_out"], ""], "chest, stone, between, way out, 34 m from it: %s" % str(got))

	lv.action_context_interact()
	await _settle()
	var stayed := lv._in_dungeon
	await _go(lv, before)
	lv.action_context_interact()
	await _settle()
	stayed = stayed and lv._in_dungeon
	await _go(lv, by_stone)
	lv.action_context_interact()
	_ok("BE3", stayed and lv._in_dungeon, "the key far from the way out leaves him below (%s)" % str(stayed))

	var led := lv.session.m9_world.item_ledger
	var coin0 := lv.session.purse.coin(lv.local_slot)
	var n0 := led.list_items(lv.local_slot).size()
	await _go(lv, by_chest)
	lv.action_context_interact()
	await _settle()
	var b := _blades(lv)
	var told := b.size() == 1 and JSON.stringify((b[0] as ItemModel).to_dict()).contains("held a ford")
	var n1 := led.list_items(lv.local_slot).size()
	var coin1 := lv.session.purse.coin(lv.local_slot)
	if _plant == "forget":
		lv.session.journey.erase(BarrowEnd.MARK)
	lv.action_context_interact()
	await _settle()
	_ok("BE4", b.size() == 1 and told and n1 >= n0 + 2 and coin1 > coin0 and _blades(lv).size() == 1 and lv.session.purse.coin(lv.local_slot) == coin1,
		"Fordkeeper %d (story %s), %d things more, coin %d to %d; a second go: %d blades" % [b.size(), str(told), n1 - n0, coin0, coin1, _blades(lv).size()])

	var path := base.path_join("barrow_end.rlmsav")
	lv.quick_save_base = path
	var saved := bool(lv.action_quick_save(true).get("ok", false))
	await _free(lv)
	lv = _spawn(base, {"save_path": path, "enable_autosave": false})
	await _settle(6)
	_still(lv)
	end = lv.world.barrow_end
	await _go(lv, by_chest)
	var open := end.opened()
	lv.action_context_interact()
	await _settle()
	_ok("BE5", saved and open and _blades(lv).size() == 1, "after a load the chest is open (%s) and there is %d Fordkeeper" % [str(open), _blades(lv).size()])

	await _pools(lv)
	await _go(lv, by_door)
	lv.action_context_interact()
	await _settle()
	_ok("BE3", not lv._in_dungeon, "at the way out the key takes him up")
	await _free(lv)
	DirAccess.remove_absolute(path)
	print("SUMMARY test_barrow_end: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

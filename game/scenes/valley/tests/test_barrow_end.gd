extends SceneTree
## The end of the Hollowbone Barrow, and its way out, in the live valley (audit of playtest 2: "ends in an empty room").
##   BE1  the hero lies on a bier in the last room, his stone and his chest beside him, and there is floor before all three
##   BE2  the prompts: the chest at the chest, the stone at the stone, nothing in between, the way out only at the way out
##   BE3  the key does what the prompt says, and far from the way out it does not carry him up
##   BE4  the chest gives Fordkeeper by its name, with its story, two draughts and coin; once
##   BE6  out of the water of every pool, by the keys, back to the dry floor: nobody is shut in
##   BE7  a chest keeps what is left and put in it, over a save and a load, and nothing lies beside it
##   BE8  a save made below, loaded: he stands on floor from which the stair is reached
##   BE9  the first opening wakes the one who keeps the hoard (DungeonBestiary.rouse_keeper): his sound at once, he rises; a
##        second opening wakes nobody
##   BE5  after a save and a load the chest is open, the blade is in the pack, and a second go gives nothing
## Plants (`-- plant=<name>`, must go red): `anywhere` (the way out reaches 40 m), `forget` (the chest is not remembered),
## `asleep` (nobody keeps the hoard), `afloat` (he hangs over the bier), `leak` (something is missing from the chest after the load), `aloft`.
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
	var stuck: Array[String] = []
	var tried := 0
	for pool: Dictionary in lv.world.dungeon_built["water_pools"]:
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
	var row: Dictionary = (BarrowEnd.text()["hero"] as Dictionary).duplicate(true)
	if _plant == "afloat":
		row["lies_at"] = 10.0
	FigureModel.enabled = true
	var him := BarrowHero.lay(end, hero_room["bier"], row, BarrowEnd.text()["cut"], lv.world.dungeon_world_pos, (lv.world.dungeon_built["plan"] as DungeonGrammar.Plan).biome, null)
	var t0 := Time.get_ticks_msec()
	while him.rig == null and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	FigureModel.enabled = false
	var off: Array[String] = []
	var right := Vector3((hero_room["bier"] as Dictionary)["right"] as Vector3i)
	if him.rig == null:
		off.append("no figure")
	else:
		for part: StringName in [&"head", &"hips", &"foot_l", &"foot_r", &"hand_l", &"hand_r"]:
			var at: Vector3 = (him.rig.bones[part] as Node3D).global_position - lv.world.dungeon_world_pos(Vector3(cell) + Vector3(0.5, 0.0, 0.5))
			var along := at.dot(right)
			if absf(along) > 1.2 or absf(at.dot(right.cross(Vector3.UP))) > 0.55 or at.y < 0.72 or at.y > 1.1 or (part == &"head" and along > -0.4) or (String(part).begins_with("foot") and along < 0.5):
				off.append("%s at %s" % [part, str(at.snapped(Vector3.ONE * 0.01))])
	him.queue_free()
	_ok("BE1", off.is_empty() and d.call(by_chest, end.chest_at) < 1.7 and d.call(by_stone, end.stone_at) < 2.9 and absf(d.call(before, end.stone_at) - 6.0) < 0.6,
		"he lies on it, head to the left, hands on his breast (off: %s); a player stands %.2f m from the chest, %.2f m from the stone, %.2f m before it" % [str(off), d.call(by_chest, end.chest_at), d.call(by_stone, end.stone_at), d.call(before, end.stone_at)])

	if _plant == "anywhere":
		end.way_out_at = far
	var king: DbBossLive = lv.world.barrow.boss_live()       # his fight is another suite's (test_db_barrow_king, test_db_barrow_e2e)
	if king != null:
		king.engaged = true
		king.finished = false
		var fought := [end.use_at(by_chest), end.use_at(by_door)]
		king.finished = true
		_ok("BE2c", fought == ["", "way_out"] and end.use_at(by_chest) == "chest", "while the king is up and fights the chest is not offered in his hall, and the way out by the stair is; when he is done the chest is: %s, %s" % [str(fought), end.use_at(by_chest)])
	var got := [await _go(lv, by_chest), await _go(lv, by_stone), await _go(lv, before), await _go(lv, by_door), await _go(lv, far)]
	var behind := [end.use_at(end.stone_at - end.facing * 1.0 - Vector3(0.0, 1.2, 0.0)), end.use_at(end.stone_at + end.facing * 1.0 - Vector3(0.0, 1.2, 0.0))]
	_ok("BE2b", behind == ["", "stone"], "a metre behind the stone nothing to read, a metre before it the stone: %s" % str(behind))
	_ok("BE2", got == ["[@interact] %s" % words["chest"], "[@interact] %s" % words["stone"], "", "[@interact] %s" % words["way_out"], ""], "chest, stone, between, way out, 34 m from it: %s" % str(got))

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
	var foes := lv.world.dungeon_bestiary
	var keeper := {}
	for rec: Dictionary in foes.occupants:
		if bool(rec.leads) and bool(rec.alive) and foes.cell_to_world(rec.cell as Vector3).distance_to(end.chest_at) <= DungeonBestiary.KEEPS_M:
			keeper = rec
			rec.awake = false                  # (he may have heard the hero come: here he sleeps again)
			rec.hurt_by_slot = -1
			rec["leads"] = _plant != "asleep"
	var heard: Array[String] = []
	foes.stirring.connect(func(id: String, _at: Vector3) -> void: heard.append(id))
	lv.action_context_interact()
	var roused := heard.duplicate()
	var rising := not keeper.is_empty() and float(keeper.get("rouse_t", -1.0)) >= 0.0
	await _settle()
	var b := _blades(lv)
	var told := b.size() == 1 and JSON.stringify((b[0] as ItemModel).to_dict()).contains("held a ford")
	var n1 := led.list_items(lv.local_slot).size()
	var coin1 := lv.session.purse.coin(lv.local_slot)
	if _plant == "forget":
		lv.session.journey.erase(BarrowEnd.MARK)
		(led.slot_state(lv.local_slot)["containers"] as Dictionary).erase(BarrowEnd.CHEST_ID)
	if not keeper.is_empty():
		keeper.awake = false
		keeper.rouse_t = -1.0
	lv.action_context_interact()
	await _settle()
	_ok("BE9", rising and roused == [String(keeper.id)] and (heard.size() == 1 or _plant == "forget"), "opened: heard %s, he rises: %s; opened again: %d more" % [str(roused), rising, heard.size() - roused.size()])
	_ok("BE4", b.size() == 1 and told and n1 >= n0 + 2 and coin1 > coin0 and _blades(lv).size() == 1 and lv.session.purse.coin(lv.local_slot) == coin1,
		"Fordkeeper %d (story %s), %d things more, coin %d to %d; a second go: %d blades" % [b.size(), str(told), n1 - n0, coin0, coin1, _blades(lv).size()])

	# Another chest: he takes one thing, leaves the rest, and puts a draught in.
	var fill := func() -> LootBody: return LootBody.dungeon_chest(lv.session, "test", 3)
	var c := LootBody.found_chest(lv.session, lv.local_slot, "find.test", fill)
	var inside := c.items.size()
	var in_pack := lv.valley_gear.gear.heaps().size()
	c.take(c.items[inside - 1], lv.local_slot)
	for it: ItemModel in led.list_items(lv.local_slot):
		if it.base_id == "kit.healing_draught" and c.items.size() < inside:
			var put := c.put(it.item_id, lv.local_slot)
			if not bool(put.get("ok", false)):
				print("    put ", it.item_id, " ", put)
	var left := LootBody.found_chest(lv.session, lv.local_slot, "find.test", fill)

	var path := base.path_join("barrow_end.rlmsav")
	lv.quick_save_base = path
	var saved := bool(lv.action_quick_save(true).get("ok", false))
	await _free(lv)
	lv = _spawn(base, {"save_path": path, "enable_autosave": false})
	await _settle(6)
	_still(lv)
	end = lv.world.barrow_end
	var where := lv.player_actor.global_position + (Vector3(0.0, 40.0, 0.0) if _plant == "aloft" else Vector3.ZERO)
	var home := INF                        # to the nearest place of the floor the stair can be reached from
	for floor_c: Vector3i in _reach:
		home = minf(home, where.distance_to(lv.world.dungeon_world_pos(Vector3(floor_c) + Vector3(0.5, 0.0, 0.5))))
	_ok("BE8", lv._in_dungeon and home < 0.7, "loaded below (%s), he stands %.2f m from floor that leads to the stair" % [lv._in_dungeon, home])
	await _go(lv, by_chest)
	var open := end.opened()
	lv.action_context_interact()
	await _settle()
	_ok("BE5", saved and open and _blades(lv).size() == 1, "after a load the chest is open (%s) and there is %d Fordkeeper" % [str(open), _blades(lv).size()])

	var after := LootBody.found_chest(lv.session, lv.local_slot, "find.test", func() -> LootBody: return LootBody.dungeon_chest(lv.session, "test", 3))
	if _plant == "leak":
		after.take(after.items[0], lv.local_slot)
	_ok("BE7", inside >= 1 and left.items.size() == inside and after.items.size() == inside and after.items.any(func(i: ItemModel) -> bool: return i.base_id == "kit.healing_draught") and after.coin_cp == 0 and lv.valley_gear.gear.heaps().size() == in_pack,
		"a chest of %d: one out, his own in, %d; after a load %d, nothing on the floor (%d heaps)" % [inside, left.items.size(), after.items.size(), lv.valley_gear.gear.heaps().size()])

	await _pools(lv)
	await _go(lv, by_door)
	lv.action_context_interact()
	await _settle()
	_ok("BE3", not lv._in_dungeon, "at the way out the key takes him up")
	await _free(lv)
	DirAccess.remove_absolute(path)
	print("SUMMARY test_barrow_end: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

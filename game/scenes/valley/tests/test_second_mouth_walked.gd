extends "res://world/region/tests/test_mouths_walked.gd"
## Out of a dungeon by the way that ends in the country, as a player goes (country number 5): in by the mouth's key, to the lord's room,
## the lord counted as down, the key at the foot of the rope, and on foot from where he comes out back to the way in.
##   SW1  before the lord is down there is nothing to press at its foot, nor ever at the hole or the grate from without
##   SW2  the key brings him out at the country's spot, on his feet, looking away from the piece, and he is told where the way in lies
##   SW3  he walks from there to the way in by the forward key alone
## ONLY=3 so many of them (3 when none is said), a hole and a shaft among them.
## REALM_COUNTRY=towns godot --headless --path game --script res://scenes/valley/tests/test_second_mouth_walked.gd

var _told: Array[String] = []


func _to_level(slot: int, want: int) -> bool:
	var sd := lv.world.site_dungeons
	for _hop in 8:
		var st := sd.state(slot)
		if int(st.level) == want:
			return true
		var pick := ""
		for id: String in (st.built as Dictionary).get("link_points", {}):
			var t := sd.link_target(slot, id)
			if not t.is_empty() and int(t.level) > int(st.level) and int(t.level) <= want:
				pick = id
		if pick == "":
			return false
		lv.world.teleport_player(lv.player_actor, sd._stand_world(slot, st.built.link_points[pick] as Vector3i))
		for i in 4:
			await physics_frame
		lv.action_context_interact()
		await _through(true)
	return int(sd.state(slot).level) == want


## Nothing that lives there may touch him: what the key does is asked here, not who wins.
func _peace() -> void:
	var foes := lv._dungeon_foes()
	for rec: Dictionary in foes.occupants if foes != null else []:
		rec.hold_t = 1e9
	lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp


func _one(row: Dictionary, e: Dictionary) -> String:
	var at: Vector2 = row["pos"]
	if not await _stand(at):
		return "SW1 the land never came"
	if String(lv.interact_target().get("kind", "")) == "dungeon_mouth" or lv.interact_prompt() != "":
		return "SW1 there is something to press at it from without ('%s')" % lv.interact_prompt()
	if not await _stand(e["mouth"]):
		return "SW1 the land at the mouth never came"
	SettlementEntrances.of(lv).enter(e)
	if not await _through(true):
		return "SW1 he does not get in"
	var slot := int(e["slot"])
	var sd := lv.world.site_dungeons
	var plan: Dictionary = sd.state(slot).plan
	var lk: Dictionary = {}
	for l: Dictionary in plan.links:
		if l.has("up"):
			lk = l
	if lk.is_empty():
		return "SW1 its plan has no way up"
	if not await _to_level(slot, int(lk.from_level)):
		return "SW1 he does not come to the lord's level"
	_peace()
	if not sd.link_target(slot, String(lk.id)).is_empty():
		return "SW1 the way is open while the lord lives"
	var save := ValleySiteDungeons.save_of(lv.session)
	save.slay(0, String(row["site"]), SiteDungeonSave.pack_key(DbBossBook.boss_pack(plan)), plan)
	lv.world.teleport_player(lv.player_actor, sd._stand_world(slot, (sd.state(slot).built.link_points as Dictionary)[String(lk.id)] as Vector3i))
	for i in 6:
		_peace()
		await physics_frame
	var said := lv.interact_prompt()
	if not said.contains(ValleySecondMouth.prompt(String(row["kind"])).get_slice("] ", 1)):
		return "SW2 at its foot he reads '%s'" % said
	lv.action_context_interact()
	if not await _through(false):
		return "SW2 the key does not bring him out"
	var p := lv.player_actor.global_position
	if Vector2(p.x, p.z).distance_to(at) > 1.0 or absf(p.y - float(row["y"])) > 0.6 or not lv.player_actor.is_on_floor():
		return "SW2 he stands at %s, the spot is %s at %.2f" % [p, at, row["y"]]
	var off: Vector2 = row["facing"]
	if absf(angle_difference(lv.player_actor.face_yaw, atan2(off.x, off.y))) > 0.2:
		return "SW2 he looks the wrong way"
	if not _told.any(func(s: String) -> bool: return s.contains(" paces to the ")):
		return "SW2 nobody tells him where he is (%s)" % str(_told.slice(-3))
	held = 0
	for q: Vector2 in (row["walk"] as PackedVector2Array).slice(1):
		var left := await _go(q, 0.8, 120.0)
		if left > 1.0:
			return "SW3 %.1f m short of %s, at %s" % [left, q, lv.player_actor.global_position.snappedf(0.01)] + _before(q)
	return ""


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	OS.set_environment("REALM_COUNTRY", "towns")
	var many := int(OS.get_environment("ONLY")) if OS.get_environment("ONLY") != "" else 3
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 2
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	for _i in 6:
		await physics_frame
	lv.world.arrival_timeout_s = 300.0
	var d: RegionDesign = lv.world.region.design
	print("--- country of number %d, %d second mouths" % [d.country_rev, d.second_mouths.size()])
	physics_frame.connect(func() -> void:
		var l: Variant = lv.hud.get(&"_status_toast_lbl") if is_instance_valid(lv) and lv.hud != null else null
		if l is Label and (_told.is_empty() or _told[-1] != (l as Label).text):
			_told.append((l as Label).text))
	var rows: Array = []
	for k in d.second_mouths.size():                     # a shaft, a hole, a shaft ...
		for kind: String in ["shaft", "hole"]:
			var of_kind := d.second_mouths.filter(func(r: Dictionary) -> bool: return String(r["kind"]) == kind)
			if k < of_kind.size():
				rows.append(of_kind[k])
	var said: Array = []
	var n := 0
	for row: Dictionary in rows.slice(0, many):
		for e: Dictionary in d.entrances:
			if String(e["plan_site"]) != String(row["site"]):
				continue
			n += 1
			var why := await _one(row, e)
			print("     %s %s: %s" % [row["kind"], row["site"], "out and back" if why == "" else why])
			if why != "":
				said.append("%s %s" % [row["site"], why])
				if lv._in_dungeon:
					lv.action_toggle_dungeon()
					await _through(false)
	_ok(n >= mini(many, 2) and said.is_empty(), "SW1 SW2 SW3 %d ways out into the country, used and walked from%s" % [n, "" if said.is_empty() else ": " + " | ".join(PackedStringArray(said))])
	for t: String in _tmp_dirs:
		OS.move_to_trash(t)
	print("SUMMARY: %d PASS, %d FAIL" % [checks - fails, fails])
	quit(int(fails > 0))

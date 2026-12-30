extends SceneTree
## Cloud DB (docs/cloud/db/LOOT.md "The trophy"): the one thing taken from a slain boss by hand. A real session, real
## levels and the site's own key road (nearest_use, use_prompt, use_point), no scene:
##   TR1 every boss of bosses.json leaves a thing of its own; a body file's own `trophy` wins over the catalogue
##   TR2 the boss falls: the hoard goes into the pack as before, the trophy does not; it lies on a floor a player can
##       stand on, near where he fell, and the key's words name it
##   TR3 a site with no trophy saves as before (no row); the row round-trips
##   TR4 left, saved, loaded into a new session a week later, the level built anew with no body in it: it still lies there
##   TR5 the key takes it: one item, named and worth its price; the stand-in goes; a second press or command gives none,
##       after a load too
##   TR6 a boss who goes his way (an ending without a body) or is buried with his hoard leaves none; one felled by an
##       ending does
##   TR7 the drawing side's one state: "" , open, taken
##   TR8 a body whose figure draws the thing (a stand-in for LordShow): on it, `lies_at` and `taken` are kept; built anew he
##       is fielded dead and `alone`: he cannot be struck, wake, rise or count, his escort is not there, and the key's point
##       is where the figure says the thing is
## Planted faults: TF1 a taken mark that is lost lets it be taken twice; TF2 a save that forgets the row loses it; TF3 a
## point that hangs on the body is gone with the body; TF4 a damaged row lies nowhere and breaks nothing.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_trophy.gd

const SLOT := 1
const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")

var _passed := 0
var _failed := 0
var _knobs := {}


func _ok(cond: bool, label: String) -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s" % ["PASS" if cond else "FAIL", label])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(600.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 600 s")
		quit(2))
	_run.call_deferred()


func _def(id: String) -> Dictionary:
	for b: Dictionary in DbBossBook.data().bosses:
		if String(b.id) == id:
			return b
	return {}


func _world(vs: ValleySession, plan: Dictionary) -> DelveBotWorld:
	var w := DelveBotWorld.new()
	root.add_child(w)
	w.setup(vs)
	w.set_sites([{site_id = plan.site_id, plan = plan, slot = SLOT}])
	return w


func _live(w: DelveBotWorld) -> DbBossLive:
	return w.site_dungeons.state(SLOT).get("boss", null) as DbBossLive


## What of a trophy is to be seen at `at`: "stand-in", "body" (a dead one whose own file draws it, and his thing is there), else "nothing".
func _lies_there(live: DbBossLive, w: DelveBotWorld, at: Vector3) -> String:
	var si := live.get_node_or_null(^"SiteTrophy") as Node3D
	var b: Variant = w.site_dungeons.state(SLOT).get("bestiary")
	var on_him := false
	if b is DungeonBestiary and is_instance_valid(b):
		for rec: Dictionary in (b as DungeonBestiary).occupants:
			var fig := String(rec.get("figure", rec.species))
			if not bool(rec.alive) and not bool(rec.get("taken", false)) and String(SiteTrophy.body_row(fig).get("piece", "")) != "" and rec.get("lies_at") is Transform3D:
				on_him = on_him or SiteTrophy.lies(fig, rec.lies_at, bool(rec.get("alone", false))).distance_to(at) < 1.0
	if si != null:
		return "both" if on_him else ("stand-in" if si.global_position.distance_to(at) < 0.05 else "nothing")
	return "body" if on_him else "nothing"


func _strike_down(live: DbBossLive) -> Dictionary:
	var rec := live.boss_rec()
	for _i in 200:
		if not bool(rec.alive):
			break
		live.fight.warded = false
		live.best._damage_occupant(rec, (rec.ai as MonsterAI).max_hp * 0.2, "cut", 0, Vector3.FORWARD, 0, "melee")
	return rec


func _items(vs: ValleySession, cls := "") -> Array:
	return vs.m9_world.item_ledger.list_items(0).filter(func(it: ItemModel) -> bool:
		var c := String(SiteLootGrant.meta(it).get("cls", ""))
		return c != "" and (cls == "" or c == cls))


## What the key would do for one who stands at the trophy.
func _press(w: DelveBotWorld, at: Vector3) -> Dictionary:
	var u := w.site_dungeons.nearest_use(SLOT, at)
	return {use = String(u.get("id", "")), prompt = w.site_dungeons.use_prompt(SLOT, u),
		res = w.site_dungeons.use_point(SLOT, String(u.id), 0) if String(u.get("id", "")) == "b|trophy" else {}}


func _end(w: DelveBotWorld) -> void:
	w.release()
	w.queue_free()


func _run() -> void:
	_knobs = DungeonRoster.resolve_knobs({})
	if OS.get_cmdline_user_args().has("--only=alone"):
		await _alone()
		quit(0 if _failed == 0 else 1)
		return
	_catalogue()
	await _same_visit("pillar_troll")
	var troll := CreatureLibrary.spec_of(SiteTrophy.figure_of(Duels.plan_for(_def("pillar_troll"), 3, _knobs)))
	var its: Variant = troll.get("trophy", null)
	troll.erase("trophy")                                   # a body that shows none: then it is hung on him, and a stand-in lies after
	await _same_visit("pillar_troll", true)
	if its != null:
		troll["trophy"] = its
	_spares()
	for id: String in ["barrow_king", "pillar_troll", "roost_dragon"]:
		await _boss(id)
	await _endings()
	await _alone()
	print("test_db_trophy: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _catalogue() -> void:
	var cat := SiteLootCatalog.get_default()
	var rows := cat.section("trophies")
	var by := {}
	var twice: Array = []
	for id: String in SiteLootCatalog._ids(rows):
		for b: Variant in rows[id].get("bosses", []):
			if by.has(b):
				twice.append(b)
			by[b] = id
	var ids: Array = (DbBossBook.data().bosses as Array).map(func(b: Dictionary) -> String: return String(b.id))
	var none := ids.filter(func(b: String) -> bool: return not by.has(b))
	var lost := by.keys().filter(func(b: String) -> bool: return not ids.has(b))
	_ok(none.is_empty() and twice.is_empty() and lost.is_empty() and by.size() == ids.size(), "TR1 each of the %d bosses leaves one thing of its own (none: %s, two: %s, unknown: %s)" % [ids.size(), none, twice, lost])
	_ok(cat.check().is_empty(), "TR1 the catalogue is sound with its trophies %s" % str(cat.check()))
	_ok(SiteTrophy.item_for({}, "no_such_boss") == "t_token", "TR1 a boss nobody has written for leaves the plain token")
	var plan := {occupants = {packs = [{role = "boss", species = "hill_troll", level = 0, room = "r"}]}}
	var before := SiteTrophy.item_for(plan, "barrow_king")
	var spec := CreatureLibrary.spec_of("hill_troll")
	var had: Variant = spec.get("trophy", null)
	spec["trophy"] = {"item": "t_troll_tusk", "piece": "tusk"}
	_ok(before == "t_oath_ring" and SiteTrophy.item_for(plan, "barrow_king") == "t_troll_tusk" and String(SiteTrophy.body_row("hill_troll").piece) == "tusk",
		"TR1 a body file's own trophy wins over the catalogue's")
	if had == null:
		spec.erase("trophy")
	else:
		spec["trophy"] = had


## TR9: he cuts it off the body where he has just felled him: the line that it is left is taken back (QA AUDIT_11 row 8).
func _same_visit(id: String, bare := false) -> void:
	var plan: Dictionary = Duels.plan_for(_def(id), 3, _knobs)
	plan.site_id = "trophy_now_" + id
	var vs := DelveBotRun.boot("")
	var w := _world(vs, plan)
	w.mount(SLOT, int(DbBossBook.boss_pack(plan).level))
	var live := _live(w)
	var said: Array = []
	var back: Array = []
	live.best.notice.connect(func(t: String) -> void: said.append(t))
	live.best.notice_back.connect(func(t: String, waiting_only: bool) -> void: back.append([t, waiting_only]))
	# TR10: it is seen on him while he stands, and off him when he lies; his own body shows it where it has one, and then nothing is hung on him besides
	var own_body := String(SiteTrophy.body_row(SiteTrophy.figure_of(plan)).get("piece", "")) != ""
	live._process(0.0)
	var on := live.get_node_or_null(^"LordThing") as Node3D
	var body := live.best.cell_to_world(live.boss_rec().cell)
	var worn := on != null and on.global_position.distance_to(body) < live.best._height_of(live.boss_rec()) * 1.3 + float(live.boss_rec().radius) + float(live.boss_rec().front_m)
	_strike_down(live)
	live.step()
	live._process(0.0)
	await process_frame
	var after := _lies_there(live, w, live.use_points().get("trophy", Vector3.INF))
	if own_body:
		_ok(on == null and live.get_node_or_null(^"LordThing") == null and after == "body", "TR10 %s: his own body shows his thing, no second one hangs on him, and it lies on it after (%s)" % [id, after])
	else:
		_ok(worn and live.get_node_or_null(^"LordThing") == null and after == "stand-in", "TR10 %s: his thing is seen on him in the fight, and lies by him after (%s)" % [id, after])
	if bare:
		_end(w)
		await process_frame
		return
	var left := said.filter(func(t: String) -> bool: return t.contains("by hand"))
	var before := back.size()
	var p := _press(w, live.use_points().get("trophy", Vector3.INF))
	_ok(left.size() == 1 and before == 0 and bool(p.res.get("ok", false)) and back == [[left[0], false]], "TR9 %s: taken at once, and nobody is told any more that it is left: %s" % [id, str(back)])
	# TR11: in the pack it does what it is for, the nearest village speaks of it once, and of nothing when it is sold
	var led := SiteLoot.ledger_of(vs, 0)
	_ok(SiteLoot.holds_tool(vs, 0, "grapnel") and SiteLoot._relic_line(vs, 0, "grapnel").contains("tusk"), "TR11 %s: his tusk opens what a grapnel opens, with its own words" % id)
	var says := SiteTrophy.town_line(vs, 0, String(plan.site_id))
	led.remove_item(0, int(_items(vs, "trophy")[0].item_id))
	_ok(says != "" and SiteTrophy.town_line(vs, 0, String(plan.site_id)) == "" and not SiteLoot.holds_tool(vs, 0, "grapnel"), "TR11 %s: sold, it does nothing and nobody asks after it" % id)
	_end(w)


## TR12: what spares a harm spares that one and no other.
func _spares() -> void:
	var vs := DelveBotRun.boot("")
	var led := SiteLoot.ledger_of(vs, 0)
	var rows := SiteLootCatalog.get_default().section("trophies")
	var bad: Array = []
	for id: String in SiteLootCatalog._ids(rows):
		var sp: Dictionary = (rows[id] as Dictionary).get("spares", {})
		if DbLordThing.mesh(id) == null:
			bad.append(id + ": no form")
		if sp.is_empty():
			continue
		var r: Dictionary = led.submit_command(0, "add_site_find", {site_id = "x", room_id = "", place = "x", finds = [{cls = "trophy", id = id, boss_name = "X"}], cp = 0, goods = []})
		for h: String in SiteLootCatalog.SPARES:
			var k := SiteLoot.spare_k(vs, 0, h)
			if (h == String(sp.what)) != (k < 1.0) or (h == String(sp.what) and not is_equal_approx(k, float(sp.k))):
				bad.append("%s %s %.2f" % [id, h, k])
		led.remove_item(0, int((r.item_ids as Array)[0]))
	_ok(bad.is_empty() and SiteLoot.spare_k(vs, 0, "fire") == 1.0, "TR12 a thing that spares a harm spares that one and no other; every thing has a form (%s)" % str(bad))
	var cat := SiteLootCatalog.from_dicts(SiteLootCatalog.get_default().rules, SiteLootCatalog.get_default().cat.duplicate(true))
	(cat.section("trophies")["t_rime_heart"] as Dictionary).erase("spares")
	_ok(cat.check().any(func(e: String) -> bool: return e.contains("t_rime_heart: does nothing")), "TF5 planted: a lord's thing that does nothing is named")


func _boss(id: String) -> void:
	var def := _def(id)
	var plan := {}
	for t: int in [3, 5, 1, 6]:
		plan = Duels.plan_for(def, t, _knobs)
		if not plan.is_empty():
			break
	if plan.is_empty():
		_ok(false, "TR2 %s: no plan" % id)
		return
	plan.site_id = "trophy_" + id
	var sid := String(plan.site_id)
	var lv := int(DbBossBook.boss_pack(plan).level)
	var vs := DelveBotRun.boot("")
	var w := _world(vs, plan)
	w.mount(SLOT, lv)
	var live := _live(w)
	var save := SiteDungeonSave.of(vs)
	var blank := String(SiteTrophy.state(vs, sid).state)
	var hoard0 := _items(vs).size()
	var fell := live.best.cell_to_world(live.boss_rec().cell)
	_strike_down(live)
	live.step()
	var t := SiteTrophy.state(vs, sid)
	var at: Vector3 = live.use_points().get("trophy", Vector3.INF)
	var rel: Vector3i = (t.cell as Vector3i) - (live.built.origin as Vector3i)
	_ok(_items(vs).size() > hoard0 and _items(vs, "trophy").is_empty() and SiteLootBook.boss_taken(save, sid) and live.reach.has(rel) and at.distance_to(fell) < 5.0,
		"TR2 %s falls: %d things of the hoard in the pack, the trophy not; it lies %.1f m from him on a floor to stand on" % [id, _items(vs).size() - hoard0, at.distance_to(fell)])
	_ok(blank == "" and String(t.state) == "open" and int(t.level) == lv and live.lines.any(func(l: String) -> bool: return l.contains("by hand")), "TR7 %s: \"\" before, then open: %s (%s) on level %d; \"%s\"" % [id, t.item, t.name, lv, live.lines.back()])
	var body := String(t.piece) != ""
	var there := _lies_there(live, w, at)
	_ok(there == ("body" if body else "stand-in"), "TR2 %s: %s at the point (%s)" % [id, "his own body has the thing on it" if body else "a stand-in lies", there])
	# TR3/TR4: out, saved, a week, another session, the level built anew
	var shared: Variant = JSON.parse_string(JSON.stringify(save.save_shared_dict()))
	var mine: Variant = JSON.parse_string(JSON.stringify(save.to_dict(0)))
	var h := save.state_hash()
	_end(w)
	await process_frame
	var vs2 := DelveBotRun.boot("")
	var save2 := SiteDungeonSave.of(vs2)
	_ok(bool(save2.load_shared_dict(shared).ok) and bool(save2.from_dict(0, mine).ok) and save2.state_hash() == h, "TR3 %s: the save round-trips" % id)
	vs2.advance_world_days(7)
	var w2 := _world(vs2, plan)
	w2.mount(SLOT, lv)
	var live2 := _live(w2)
	var gone := live2 != null and live2.boss_rec().is_empty()
	var at2: Vector3 = live2.use_points().get("trophy", Vector3.INF) if live2 != null else Vector3.INF
	_ok(gone and at2.distance_to(at) < 0.05, "TR4 %s: a week later, no body there, it lies where it lay" % id)
	there = _lies_there(live2, w2, at2)
	_ok(there == ("body" if body else "stand-in"), "TR4 %s: and it is to be seen there, not only taken (%s)" % [id, there])
	if body:                                                   # planted: nobody fielded for it, and the key says there is something where nothing lies
		var best2: DungeonBestiary = w2.site_dungeons.state(SLOT).bestiary
		var kept := best2.occupants
		best2.occupants = []
		_ok(_lies_there(live2, w2, at2) == "nothing", "TF2 %s: planted, his body not fielded: seen that nothing lies there" % id)
		best2.occupants = kept
	# TF3: a point that follows the body (as the endings' do) is gone with it
	live2.points["planted"] = {kind = "planted", follow = true}
	_ok(gone and not live2.use_points().has("planted") and live2.use_points().has("trophy"), "TF3 %s: planted, a trophy that hangs on the body: lost; this one is not" % id)
	live2.points.erase("planted")
	# TF2: a save that forgets the row
	var cut: Dictionary = (shared as Dictionary).duplicate(true)
	(cut.sites[sid] as Dictionary).erase("trophy")
	var s3 := SiteDungeonSave.new()
	s3.load_shared_dict(cut)
	_ok(SiteTrophy.parse(SiteTrophy._tags(s3, sid)).is_empty() and s3.state_hash() != h, "TF2 %s: planted, a save without the row: the thing is lost, and the hash tells" % id)
	# TR5
	var p := _press(w2, at2 + Vector3(0.3, 0.0, 0.0))
	var got := _items(vs2, "trophy")
	var it: ItemModel = got[0] if not got.is_empty() else null
	_ok(String(p.use) == "b|trophy" and String(p.prompt).begins_with("[@interact] Take ") and bool(p.res.get("ok", false)) and got.size() == 1 and it.display_name == String(t.name) and not it.display_name.contains("{")
		and is_equal_approx(float(it.craft_profile.value), float(SiteLootCatalog.get_default().row("trophies", t.item).value)), "TR5 %s: \"%s\" gives %s; \"%s\"" % [id, p.prompt, it.display_name if it != null else "nothing", String(p.res.get("text", ""))])
	live2._process(0.0)
	await process_frame
	var again := vs2.submit_sim_command(0, &"site_dungeon_progress", {site_id = sid, action = "trophy_take"})
	var lay := vs2.submit_sim_command(0, &"site_dungeon_progress", {site_id = sid, action = "trophy_lay", arg = SiteTrophy.lay_arg(lv, t.cell, t.item)})
	_ok(String(_press(w2, at2).use) != "b|trophy" and live2.get_node_or_null(^"SiteTrophy") == null and not _inner_ok(again) and not _inner_ok(lay) and _items(vs2, "trophy").size() == 1
		and String(SiteTrophy.state(vs2, sid).state) == "taken", "TR5 %s: taken once: no point, no stand-in, a second taking or laying refused" % id)
	var save4 := SiteDungeonSave.new()
	save4.load_shared_dict(JSON.parse_string(JSON.stringify(save2.save_shared_dict())))
	save2.load_shared_dict(save4.save_shared_dict())
	_end(w2)
	await process_frame
	var w3 := _world(vs2, plan)
	w3.mount(SLOT, lv)
	_ok(not _live(w3).use_points().has("trophy") and not _inner_ok(vs2.submit_sim_command(0, &"site_dungeon_progress", {site_id = sid, action = "trophy_take"})) and _items(vs2, "trophy").size() == 1, "TR5 %s: nor after a load" % id)
	# TF1: the mark lost
	((save2.shared[sid] as Dictionary).trophy as Array).erase("taken")
	vs2.submit_sim_command(0, &"site_dungeon_progress", {site_id = sid, action = "trophy_take"})
	_ok(_items(vs2, "trophy").size() == 2, "TF1 %s: planted, the taken mark lost: a second one is had, and the count tells" % id)
	_end(w3)
	await process_frame


func _inner_ok(r: Dictionary) -> bool:
	return bool((r.get("result", r) as Dictionary).get("ok", false)) if r.get("result", r) is Dictionary else false


func _endings() -> void:
	var s := SiteDungeonSave.new()
	s.slay(0, "x", "0/r/bat")
	_ok(not (s.save_shared_dict().sites.x as Dictionary).has("trophy"), "TR3 a site without a trophy writes no row")
	_ok(SiteTrophy.parse(["at:1:2:x:4", "item:t_token"]).is_empty() and SiteTrophy.parse(["taken"]).is_empty() and SiteTrophy.parse(["at:0:-3:4:5", "item:t_token"]).cell == Vector3i(-3, 4, 5), "TF4 a damaged row lies nowhere")
	for want: String in ["gone", "slain", "buried"]:
		var pick := {}
		var eid := ""
		for b: Dictionary in DbBossBook.data().bosses:
			for e: Dictionary in b.get("endings", []):
				if pick.is_empty() and String(e.get("result", "")) == ("gone" if want == "gone" else "slain") and (want == "gone" or bool(e.get("forfeit_reward", false)) == (want == "buried")):
					pick = Duels.plan_for(b, 3, _knobs)
					eid = String(e.id)
		if pick.is_empty():
			_ok(false, "TR6 no boss with the ending %s" % want)
			continue
		pick.site_id = "trophy_end_" + want
		var vs := DelveBotRun.boot("")
		var w := _world(vs, pick)
		w.mount(SLOT, int(DbBossBook.boss_pack(pick).level))
		_live(w)._ended("gone" if want == "gone" else "slain", want == "buried")
		var st := String(SiteTrophy.state(vs, pick.site_id).state)
		_ok(st == ("open" if want == "slain" else ""), "TR6 %s ends \"%s\" (%s): trophy \"%s\"" % [_live(w).card.id, eid, want, st])
		_end(w)
		await process_frame


const SHOW := """extends RefCounted
static func trophy_at(_spec: Dictionary, at: Transform3D, alone: bool) -> Vector3:
	return at * (Vector3(0.6, 0.0, 0.0) if alone else Vector3(0.0, 0.0, 1.0))
"""


func _alone() -> void:
	var plan: Dictionary = Duels.plan_for(_def("pillar_troll"), 3, _knobs)
	plan.site_id = "trophy_alone"
	var sid := String(plan.site_id)
	DbBossBook.boss_pack(plan)["count"] = [3, 3]
	var fig := SiteTrophy.figure_of(plan)
	var spec := CreatureLibrary.spec_of(fig)
	var had: Variant = spec.get("trophy", null)
	spec["trophy"] = {"item": "t_troll_tusk", "piece": "tusk"}
	var path := OS.get_user_data_dir().path_join("lord_show_stand_in.gd")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(SHOW)
	f.close()
	var own := SiteTrophy.show_path
	SiteTrophy.show_path = path
	var lv := int(DbBossBook.boss_pack(plan).level)
	var vs := DelveBotRun.boot("")
	var w := _world(vs, plan)
	w.mount(SLOT, lv)
	var live := _live(w)
	var n0 := live.best.occupants.size()
	var rec := _strike_down(live)
	live.step()
	live._process(0.0)
	var at: Vector3 = live.use_points().get("trophy", Vector3.INF)
	_ok(rec.get("lies_at") is Transform3D and rec.get("alone") == false and rec.get("taken") == false and at.distance_to((rec.lies_at as Transform3D) * Vector3(0.0, 0.0, 1.0)) < 2.0
		and live.get_node_or_null(^"SiteTrophy") == null, "TR8 the slain body carries lies_at, and the figure draws the thing (no stand-in)")
	w.site_dungeons.clear()
	w.mount(SLOT, lv)
	live = _live(w)
	var best: DungeonBestiary = w.site_dungeons.state(SLOT).bestiary
	var dead := best.find("site_%s#0" % SiteDungeonSave.pack_key(DbBossBook.boss_pack(plan))) if best != null else {}
	_ok(not dead.is_empty() and n0 > 1 and best.occupants.size() == 1 and bool(dead.get("alone", false)) and not bool(dead.alive) and (w.site_dungeons.state(SLOT).pack_bodies as Dictionary).values().all(func(p: Array) -> bool: return p.is_empty()),
		"TR8 built anew: he alone of %d is fielded (%d), dead, and no pack waits for his death" % [n0, best.occupants.size()])
	if dead.is_empty():
		SiteTrophy.show_path = own
		return
	var kills := best.kills_by_slot.duplicate()
	var bag := _items(vs).size()
	var hit := best.apply_player_melee_hit(at, Vector3.FORWARD, {base_damage = 500.0, reach_m = 3.0, damage_type = "crush"}, best.cell_to_world(dead.cell) + Vector3(0.0, 0.0, 0.5), 0)
	for _i in 60:
		best.tick_combat(0.1, [])
	var p2: Vector3 = live.use_points().get("trophy", Vector3.INF)
	_ok(not bool(hit.hit) and not bool(dead.alive) and best.wake_dormant() == 0 and not best.get_lock_on_candidates().any(func(r: Dictionary) -> bool: return bool(r.valid)) and best.alive_count() == 0 and best.kills_by_slot == kills and _items(vs).size() == bag and live.fight == null,
		"TR8 he cannot be struck, locked on, woken or counted, nor does he rise (hit %s, alive %s of %d, locks %d, kills %s)" % [hit.hit, dead.alive, best.alive_count(), best.get_lock_on_candidates().filter(func(r: Dictionary) -> bool: return bool(r.valid)).size(), str(best.kills_by_slot)])
	_ok(p2.distance_to((dead.lies_at as Transform3D) * Vector3(0.6, 0.0, 0.0)) < 0.05 and p2.distance_to(at) < 0.05, "TR8 the key's point is where the figure shows the thing")
	var p := _press(w, p2)
	live._process(0.0)
	_ok(bool(p.res.get("ok", false)) and bool(dead.taken) and _items(vs, "trophy").size() == 1, "TR8 taken: rec.taken is set and the thing is in the pack")
	w.site_dungeons.clear()
	w.mount(SLOT, lv)
	var b3: Variant = w.site_dungeons.state(SLOT).get("bestiary", null)
	_ok(b3 == null or not is_instance_valid(b3) or (b3 as DungeonBestiary).occupants.is_empty(), "TR8 after that nobody is fielded for it")
	SiteTrophy.show_path = own
	if had == null:
		spec.erase("trophy")
	else:
		spec["trophy"] = had
	DirAccess.remove_absolute(path)
	_end(w)
	await process_frame

extends SceneTree
## Berend, who lights the lamps of the Lamplit Howe (HoweKeeper).
##   HK1 he stands in the room of the horses on the first floor, on floor that is walked to, nearer to a wall than to a door; nowhere below
##   HK2 the king's own name is on the wall beside him: read with the key, and then his words are known (planted: from afar there is none)
##   HK3 with the king up his first talk is due; cut down, or laid to rest, the other two are, and never the first again
##   HK4 the oil: he owns to it once the boy is out, and that is told; a season is paid once and lasts one; then he asks again
##   HK5 cut down, and some days later: he is at the Flagon, the wall still has the name
##   HK6 nobody met him: both endings stand without him
##   HK7 every row and fact his talks ask for is one he answers, and his name is nobody else's
##   HK9 through TalkScenes itself: his files have no fault, he speaks first, every row can be said, the name is learnt from him, and
##       with the king cut down or at rest the talk that fits opens (a check of the join: skipped, and said so, where PEOPLE's part is not)
##   HP1 planted: another place has no keeper
##   HK8 the light on the hill: a lantern before the mouth while somebody buys the oil, none before and after
## godot --headless --path game --script res://world/dungeons/db/tests/test_howe_keeper.gd

const SLOT := 1


## Stands for TalkScenes (PEOPLE), as far as he asks it.
class Talks extends RefCounted:
	var put := {}
	var on := ""
	var over: Array = []
	var rows := {}
	func own(_id: String, _o: Object) -> void: pass
	func place_person(_s: int, key: String, nm: String, body: Node3D, opts := {}) -> void: put[key] = [nm, body, opts]
	func remove_person(_s: int, key: String) -> void: put.erase(key)
	func running(_s: int, _k: String) -> String: return on
	func finish(_s: int, scene: String) -> void:
		over.append(scene)
		on = ""
	func keep_row(_s: int, _k: String, id: String, say: String, scene: String, _n: String) -> void: rows[id] = [say, scene]
	func drop_row(_s: int, id: String) -> void: rows.erase(id)


class World extends RefCounted:
	var region: Object = null
	var design: Object = null
	var entrances: Array = []


class Host extends Node3D:
	var session: Object = null
	var world: Object = null
	var lit: Array = []


var fails := 0
var passes := 0
var vs: ValleySession
var world: DelveBotWorld
var plan: Dictionary
var talks := Talks.new()
var _n := 0


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ((" -- " + more) if more != "" else ""))
	passes += int(c)
	fails += int(not c)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _mount(level := 0, fresh := true) -> HoweKeeper:
	if fresh:
		_n += 1
		plan.site_id = "hk_%d" % _n
	world.set_sites([{site_id = plan.site_id, plan = plan, slot = SLOT}])
	world.site_dungeons.unmount(SLOT)
	if world.mount(SLOT, level) == null:
		return null
	return world.site_dungeons.state(SLOT).get("keeper", null) as HoweKeeper


func _lantern(host: Node) -> bool:
	var l := (load("res://world/dungeons/db/howe_light.gd") as GDScript).call(&"of", host) as Node3D
	l.call(&"tend")
	var n := l.get(&"lantern") as Node3D
	return n != null and not n.is_queued_for_deletion()


func _do(action: String, arg: String) -> void:
	vs.submit_sim_command(0, &"site_dungeon_progress", {site_id = plan.site_id, action = action, arg = arg})


func _run() -> void:
	plan = SitePresetProof.plan_for("made_bearers_fire_1").duplicate(true)
	vs = DelveBotRun.boot("")
	vs.set_meta(HoweKeeper.TALKS, talks)
	world = DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	_stands()
	_endings()
	_files()
	_spoken()
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


func _stands() -> void:
	var k := _mount()
	if k == null:
		_ok(false, "HK1 he stands in the room of the horses")
		return
	var st := world.site_dungeons.state(SLOT)
	var spot: Dictionary = k.get_meta(&"spot")
	var room := String((plan.mission.set_pieces[0] as Dictionary).room)
	var rm: Dictionary = st.built.rooms[room]
	var feet := world.site_dungeons._stand_world(SLOT, spot.at as Vector3i)
	var door := INF
	for e: Vector3i in rm.exits:
		door = minf(door, world.site_dungeons._stand_world(SLOT, e - (st.built.get("origin", Vector3i.ZERO) as Vector3i)).distance_to(feet))
	var way := (st.bestiary as DungeonBestiary).paths.way((st.bestiary as DungeonBestiary).world_to_cell(feet + Vector3(spot.into as Vector3i) * 1.0), (st.bestiary as DungeonBestiary).world_to_cell(feet))
	_ok(world.site_dungeons.room_at(SLOT, feet) == room and int(rm.floor_y) >= 0 and door > 2.0 and not way.is_empty() and talks.put.has(HoweKeeper.KEY), "HK1 he stands in the room of the horses, by its wall, %.1f m from the nearest door" % door, "%s %s" % [room, spot])
	var sd := world.site_dungeons
	var u := sd.nearest_use(SLOT, k.mark)
	_ok(String(u.get("id", "")) == "k|wall" and sd.use_prompt(SLOT, u).contains("scratched"), "HK2 beside him the key reads what is scratched into the wall", str(u))
	_ok(String(sd.nearest_use(SLOT, k.mark + Vector3(spot.into as Vector3i) * 4.0).get("id", "")) != "k|wall", "HK2 planted: from four metres off it does not")
	var save := SiteDungeonSave.of(vs)
	var before := save.boss_known(0, plan.site_id).is_empty()
	var said := String(sd.use_point(SLOT, "k|wall", 0).get("text", ""))
	_ok(before and k.given != "" and said.contains(k.given) and not save.boss_known(0, plan.site_id).is_empty(), "HK2 it is the king's own name, and whoever has read it knows him", said)
	_ok(bool(k.talk_fact(0, &"still_up", "")) and not bool(k.talk_fact(0, &"slain", "")) and not bool(k.talk_fact(0, &"rested", "")), "HK3 while the king is up his first talk is due, and no other")
	_ok(_mount(1, false) == null and not talks.put.has(HoweKeeper.KEY), "HK1 and on the floor below nobody of him stands")
	var other := plan.duplicate(true)
	other["preset"] = "made_pumps_1"
	_ok(HoweKeeper.make(sd, SLOT, {level = 0}, {plan = other}) == null, "HP1 planted: another place has no keeper")


func _endings() -> void:
	var k := _mount()
	if k == null:
		return
	var pack := String(DbBossBook.boss_pack(plan).get("id", SiteDungeonSave.pack_key(DbBossBook.boss_pack(plan))))
	_ok(HoweKeeper.ending(vs) == "" and not HoweKeeper.buyer_known(vs), "HK6 nobody has met him: the howe is as it is", pack)
	k.talk_act(0, &"told_oil", "")
	_ok(HoweKeeper.buyer_known(vs) and bool(k.talk_fact(0, &"oil_told", "")), "HK4 he owns to the oil, and that is known from then on")
	var save := SiteDungeonSave.of(vs)
	save.end_boss(0, plan.site_id, "rest", SiteDungeonSave.pack_key(DbBossBook.boss_pack(plan)), false, "", plan)
	talks.on = HoweKeeper.SCENES[0]
	k._turn_of_things()
	_ok(HoweKeeper.ending(vs) == "rest" and bool(k.talk_fact(0, &"rested", "")) and talks.over == [HoweKeeper.SCENES[0]], "HK3 laid to rest: the first talk gives way to the last", str(talks.over))
	var had := DbBossEnd.purse(vs, 0)
	DbBossEnd._move_coin(vs, 0, 200)
	var purse := DbBossEnd.purse(vs, 0)
	var res := k.talk_act(0, &"pay", "")
	if purse >= 0:
		_ok(bool(res.ok) and DbBossEnd.purse(vs, 0) == purse - HoweKeeper.WINTER_CP and HoweKeeper.oil_paid(vs) == "hero" and HoweKeeper.light_seen(vs), "HK4 a season's oil is his to pay, and the light stands again", "%d of %d" % [DbBossEnd.purse(vs, 0), purse])
		_ok(not bool(k.talk_act(0, &"pay", "").ok) and DbBossEnd.purse(vs, 0) == purse - HoweKeeper.WINTER_CP, "HK4 and it is not paid twice")
	else:
		_ok(false, "HK4 the purse of this session answers", str(had))
	var host := Host.new()
	host.session = vs
	var id := String(plan.site_id)
	host.world = World.new()
	host.world.region = World.new()
	host.world.region.design = World.new()
	host.world.region.design.entrances = [{"slot": int((vs.site_dungeon_roster.slots_by_site_id as Dictionary)[id]), "mouth": Vector2(30, 40), "out": Vector2(0, 1), "y": 5.0}]
	root.add_child(host)
	host.lit = [_lantern(host)]
	_do("open_oneway", "keeper:nobody")
	var tags: Array = save.shared[plan.site_id].oneways_opened
	for i in tags.size():
		if String(tags[i]).begins_with("keeper:paid@"):
			tags[i] = "keeper:paid@%d" % (DbBossEnd.today(vs) - HoweKeeper.SEASON_DAYS)
	k._turn_of_things()
	host.lit = [host.lit[0], _lantern(host)]
	_ok(HoweKeeper.oil_paid(vs) == "" and not HoweKeeper.light_seen(vs) and talks.rows.has("oil") and String(talks.rows.oil[0]) != "", "HK4 when the season's oil is burnt he asks again", str(talks.rows))
	_ok(bool(host.lit[0]) and not bool(host.lit[1]), "HK8 a lantern hangs before its mouth while the oil is paid, and none when it is burnt", str(host.lit))
	host.queue_free()
	k.talk_act(0, &"ask_marta", "")
	k._turn_of_things()
	_ok(HoweKeeper.oil_paid(vs) == "marta" and not talks.rows.has("oil"), "HK4 what Marta buys goes on by itself")

	k = _mount()
	save.slay(0, plan.site_id, SiteDungeonSave.pack_key(DbBossBook.boss_pack(plan)), plan)
	_ok(HoweKeeper.ending(vs) == "slain" and bool(k.talk_fact(0, &"slain", "")) and not bool(k.talk_fact(0, &"rested", "")), "HK3 cut down: that talk is due")
	k = _mount(0, false)
	_ok(k != null and k.get_node_or_null(^"Berend") != null and not HoweKeeper.sits_by_the_fire(vs), "HK5 the same day he is still there")
	var tg: Array = save.shared[plan.site_id].oneways_opened
	for i in tg.size():
		if String(tg[i]).begins_with("keeper:fell@"):
			tg[i] = "keeper:fell@%d" % (DbBossEnd.today(vs) - HoweKeeper.FIRE_AFTER_DAYS)
	k = _mount(0, false)
	_ok(HoweKeeper.sits_by_the_fire(vs) and k != null and k.get_node_or_null(^"Berend") == null and not talks.put.has(HoweKeeper.KEY) and k.read_the_wall(0).contains(k.given), "HK5 days later he is at the Flagon, and the name is still on the wall")


## Everything his talks ask, he answers; and no list of names holds his.
func _files() -> void:
	var k := HoweKeeper.new()
	var src := FileAccess.get_file_as_string("res://world/dungeons/db/howe_keeper.gd")
	var none: Array[String] = []
	for id: String in HoweKeeper.SCENES:
		var d: Variant = DataRoot.load_json("quests/talks/%s.json" % id)
		if not d is Dictionary or String((d as Dictionary).get("id", "")) != id or String((d as Dictionary).get("who", "")) != HoweKeeper.KEY:
			none.append(id)
			continue
		var asks: Array = ((d as Dictionary).starts_when as Array).duplicate()
		for nd: Dictionary in ((d as Dictionary).nodes as Dictionary).values():
			for r: Dictionary in nd.rows:
				asks.append_array(r.get("when", []))
				if r.has("do") and not src.contains("&\"%s\":\n" % String(r["do"])):
					none.append("%s does %s" % [id, r["do"]])
		for m: RegExMatch in RegEx.create_from_string("\\{([a-z_]+)\\}").search_all(JSON.stringify((d as Dictionary).nodes)):
			asks.append(m.get_string(1))
		for a: Variant in asks:
			if not src.contains("&\"%s\": return" % String(a).trim_prefix("!")):
				none.append("%s asks %s" % [id, a])
	k.free()
	_ok(none.is_empty(), "HK7 all his talks ask or do, he answers", str(none))
	var lists := 0
	var same: Array[String] = []
	for at: String in [DataRoot.dir().path_join("cultures"), DataRoot.dir().path_join("people")]:
		for f: String in DirAccess.get_files_at(at):
			lists += 1
			if FileAccess.get_file_as_string(at.path_join(f)).contains("Berend"):
				same.append(f)
	_ok(lists > 5 and same.is_empty(), "HK7 his name is in none of %d lists of names" % lists, str(same))


const SCENES_GD := "res://dialogue/talk_scenes.gd"

func _spoken() -> void:
	if not ResourceLoader.exists(SCENES_GD):
		print("  [SKIP] HK9 TalkScenes is not in this tree: his talks are not tried")
		return
	var script := load(SCENES_GD) as GDScript
	var bad: Array = []
	for id: String in HoweKeeper.SCENES:
		bad.append_array((script.call(&"problems", DataRoot.load_json("quests/talks/%s.json" % id)) as Array).map(func(q: Variant) -> String: return "%s %s" % [id, q]))
	_ok(bad.is_empty(), "HK9 TalkScenes finds no fault in his files", str(bad))
	vs.remove_meta(HoweKeeper.TALKS)
	var real: Object = script.call(&"register", vs)
	var k := _mount()
	var key := HoweKeeper.KEY
	var first: Dictionary = real.call(&"first_words", 0, key)
	_ok(String(first.get("scene", "")) == "howe_berend" and String(first.get("call", "")) == "Was that you?", "HK9 he speaks first, and with those words", str(first))
	var page: Dictionary = real.call(&"open", 0, key, -5, 1, "Berend", "")
	var heard: Array[String] = _say_all(real, key, page, "scene:row:stop")
	var all := " ".join(PackedStringArray(heard))
	_ok(all.contains("There's nobody after me") and all.contains("Because he lies still in it") and all.contains("It's %s." % k.given) and all.contains("Not before."), "HK9 every row of the first talk is answered", all.left(400))
	_ok(not SiteDungeonSave.of(vs).boss_known(0, plan.site_id).is_empty(), "HK9 and the king's name is learnt from him")
	_ok(String(real.call(&"running", 0, key)) == "howe_berend", "HK9 how to stop him can be asked again")
	SiteDungeonSave.of(vs).slay(0, plan.site_id, SiteDungeonSave.pack_key(DbBossBook.boss_pack(plan)), plan)
	k._turn_of_things()
	page = real.call(&"open", 0, key, -5, 1, "Berend", "")
	_ok(JSON.stringify(page).contains("Then that's done."), "HK9 with the king cut down he says that it is done", str(page).left(300))
	k = _mount()
	(real.get(&"_slots") as Dictionary).clear()
	k._owns(k.get_node(^"Berend") as Node3D)
	SiteDungeonSave.of(vs).end_boss(0, plan.site_id, "rest", SiteDungeonSave.pack_key(DbBossBook.boss_pack(plan)), false, "", plan)
	k._turn_of_things()
	page = real.call(&"open", 0, key, -5, 1, "Berend", "")
	_ok(JSON.stringify(page).contains("Who buys the oil now?") and JSON.stringify(page).contains("Nobody will."), "HK9 with the king at rest he asks for the oil", str(page).left(400))
	_ok(not JSON.stringify(page).contains("Ask Marta"), "HK9 while the boy is not known to be home nobody is sent to Marta")
	vs.submit_sim_command(0, &"site_dungeon_progress", {site_id = DbBarrow.site_id_of(), action = "open_oneway", arg = DbBarrowRefuge.ID})
	_ok(HoweKeeper.boy_home(vs), "HK9 the boy's door at Hollowbone stands open")
	var pid := int(vs.deeds.call(&"person_by_key", "marta_quillfeather")) if vs.deeds != null else 0
	_ok(HoweKeeper.marta_lives(vs) == (pid > 0), "HK9 whether Marta lives is asked of the people themselves", "person %d" % pid)
	if pid > 0:
		(real.get(&"_slots") as Dictionary).clear()
		k._owns(k.get_node(^"Berend") as Node3D)
		page = real.call(&"open", 0, key, -5, 1, "Berend", "")
		_ok(JSON.stringify(page).contains("Ask Marta at the Flagon."), "HK9 with the boy home and Marta alive he can be sent to her", str(page).left(400))
	var out: Dictionary = real.call(&"choose", 0, key, -5, 1, "Berend", "scene:row:nobody")
	k._turn_of_things()
	_ok(JSON.stringify(out).contains("Then I'll make it last.") and (real.call(&"kept", 0, key) as Array).size() == 1, "HK9 nobody pays: he makes it last, and can be asked about it later", str(out).left(300))


## Says every row that is there until only `again` (which stays) and the farewell are left; what was answered.
func _say_all(real: Object, key: String, page: Dictionary, again: String) -> Array[String]:
	var out: Array[String] = []
	var said := {}
	for _i in 12:
		for l: Dictionary in page.get("lines", []):
			out.append(String(l.get("text", "")))
		var next := ""
		for r: Dictionary in page.get("menu", []):
			if String(r.id).begins_with("scene:row:") and not said.has(r.id):
				next = String(r.id)
				break
		if next == "":
			break
		said[next] = true
		page = real.call(&"choose", 0, key, -5, 1, "Berend", next)
	if not said.has(again):
		out.append("(never offered: %s)" % again)
	return out

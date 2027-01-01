extends SceneTree
## "Are there old places under these hills?" can be asked in every town of the country, and is answered from where he stands.
##   WA1  a grown resident of the town farthest from the map's middle has the question in the talk
##   WA2  the answer names the nearest way down of that town, and none of Belorgard's own; planted: sorted from the map's middle it is another
##   WA3  what he was told of stands on his map and in the Ledger's page of places, and did not before
##   WA4  every further question tells of the next nearest; when all are told, they say so and nothing is told twice
##   godot --headless --path game --script res://world/dungeons/db/tests/test_db_ways_asked.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley


func _ok(id: String, ok: bool, what: String, more: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(more).left(900)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _boot() -> void:
	var tmp := OS.get_user_data_dir().path_join("db_ways_asked")
	for d: String in ["saves", "prefs"]:
		DirAccess.make_dir_recursive_absolute(tmp.path_join(d))
	var la := (load("res://scenes/launcher.tscn") as PackedScene).instantiate() as RealmLauncher
	la.parse_cli_on_ready = false
	la.auto_quit_on_exit = false
	la.enable_menu_backdrop = false
	la.saves_root = tmp.path_join("saves")
	la.prefs_dir = tmp.path_join("prefs")
	root.add_child(la)
	await _frames(3)
	la.menu_node.ensure_initialized()
	la.menu_node.set_world_seed(11)
	la.menu_node.select_experience("sandbox")
	la.menu_node.prepare_spawn_picker()
	la.menu_node.launch_new_world()
	await _frames(50)
	v = la.active_world as LivingValley
	if v != null:
		ValleyOrientation.of(v).choose("skip")


func _town() -> SettlementCrowd.Town:
	var best: SettlementCrowd.Town = null
	for t: SettlementCrowd.Town in SettlementTalk.crowd_of(v).towns:
		if best == null or (t.rec["pos"] as Vector2).length() > (best.rec["pos"] as Vector2).length():
			best = t
	return best


func _nearest(at: Vector2) -> Array:
	var ents := SettlementEntrances.entrances_of(v).duplicate()
	ents.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["mouth"] as Vector2).distance_to(at) < (b["mouth"] as Vector2).distance_to(at))
	return ents.slice(0, 3)


func _end() -> void:
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)


func _said(r: Dictionary) -> String:
	return " ".join((r.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"])))


func _go() -> void:
	await _boot()
	if v == null or SettlementEntrances.entrances_of(v).size() < 3:
		_ok("WA1", false, "New Journey boots with the country")
		_end()
		return
	var tw := _town()
	var c: Vector2 = tw.rec["pos"]
	LJ.stand(v, Vector3(c.x, v.world.ground_y_at(c.x, c.y), c.y))
	var crowd := SettlementTalk.crowd_of(v)
	var who: SettlementCrowd.Agent = null
	for _w in 200:
		await _frames(20)
		for a: SettlementCrowd.Agent in crowd.drawn_agents():
			if who == null and a.age != "child":
				who = a
		if who != null and not v.world.is_held(v.player_actor):
			break
	if who == null:
		_ok("WA1", false, "nobody grown was met in the town", tw.rec["id"])
		_end()
		return
	var talk := SettlementTalk.of(v)
	var ids := func(r: Dictionary) -> Array: return (r.get("menu", []) as Array).map(func(x: Dictionary) -> String: return String(x["id"]))
	var open := talk.talk_to_key(who.key)
	_ok("WA1", ids.call(open).count(ValleyWaysDown.ASK) == 1, "the question stands in the talk of a town %d m from the middle" % roundi(c.length()), ids.call(open))

	var me := v.player_actor.global_position
	var near := _nearest(Vector2(me.x, me.z))
	ValleyWaysDown.planted_middle = true
	var middle := ValleyWaysDown.doors_near(v)
	ValleyWaysDown.planted_middle = false
	var plans: Dictionary = v.session.site_dungeon_roster["plans_by_site_id"]
	var sid := String(near[0]["id"])
	# (the first talk has put this town's rumours in his journal, and its places on the page with them: taken off again, so that it is the question that tells him)
	var mine: Dictionary = SiteDungeonSave.of(v.session).loot_slots.get(v.local_slot, {})
	if mine.has("charted"):
		(mine["charted"] as Array).clear()
	var before := SitePreset.heard_of(v.session, v.local_slot, plans[sid.trim_prefix("entrance_")])
	var text := _said(talk.choose(ValleyWaysDown.ASK))
	var place := SettlementEntrances.place_name(v, near[0])
	_ok("WA2", text.to_lower().contains(place.to_lower()) and not text.contains("{") and middle[0] != "site:" + sid, "told of %s, %d m from here; planted, they would name %s" % [place, roundi((near[0]["mouth"] as Vector2).distance_to(Vector2(me.x, me.z))), middle[0]], text)
	var mark := MapKnowledge.of(v.session).mark_of(v.local_slot, "below_door:site:" + sid)
	_ok("WA3", not before and SitePreset.heard_of(v.session, v.local_slot, plans[sid.trim_prefix("entrance_")]) and String(mark.get("words", "")).to_lower() == place.to_lower(), "it is in the Ledger's page and on his map", [before, mark])

	var sid2 := String(near[1]["id"])
	DelveLive.mouth_line(v, near[1])
	_ok("WA3", SitePreset.heard_of(v.session, v.local_slot, plans[sid2.trim_prefix("entrance_")]) and not SitePreset.heard_of(v.session, v.local_slot, plans[String(near[2]["id"]).trim_prefix("entrance_")]), "who has stood before a mouth has heard of the place too; planted: of a third he has not", sid2)

	var texts: Array[String] = [text]
	for _k in 3:
		texts.append(_said(talk.choose(ValleyWaysDown.ASK)))
	_ok("WA4", texts[1].to_lower().contains(SettlementEntrances.place_name(v, near[1]).to_lower()) and texts[2].to_lower().contains(SettlementEntrances.place_name(v, near[2]).to_lower()) and texts[3] == WaysDown.word("ask_none")
		and ids.call(talk.last_response).count(ValleyWaysDown.ASK) == 1, "the next nearest each time, and then no more", texts)
	talk.close()
	_end()

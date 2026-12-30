extends SceneTree
## Cloud PR gate: Shattered Provinces keeps "work for any sword" and "shifting borders" from the first evening. New Journey by
## its buttons, seed 11, played by held keys, E and clicks until his name is on the roll.
##   AS01 the board on the first evening is not empty: the levy's notice hangs first after the town's own story, names both realms and the way to the serjeant
##   AS02 taken down by its button it is in the journal, the goal line and on the map at the serjeant's post
##   AS03 the townsfolk speak of the serjeant, and of a town that changed hands, by the Chronicle's own names and years
##   AS04 by keys to the post; E opens his card; he signs; the errand closes by itself and the notice is gone
##   AS05 F5 and F9 keep both; the next day the board does not call him again
##   AS06 asked for news, somebody tells of a taken town by name: the town, who had it and who has it are the event's
##   AS07 an open call dies with the war
##   AS08 the same rules set by hand do the same; The Old Empire, at war or not, has no such notice and no such talk; no wage, no notice
##   AS09 a town's last fall counts, a ruin and a town won back are left out, each kind of line has its names
##   AS10 0 SCRIPT ERROR
##   godot --headless --path game --script res://tests/pr/test_any_sword.gd   (exit = failures)
##   --planted: war is no habit of the land (AS01 and AS03 must fail)

const U := preload("res://people/tests/t_util.gd")
const SP := preload("res://tests/stories/story_play_lib.gd")
const MENU := preload("res://scenes/menu/schema_config.gd").CHRONICLE_MENU_DEFAULTS      # what New Journey adds to every world
const RULES := {"politics.realm_count": [10, 14], "politics.max_realm_share": 0.12, "politics.war_frequency": "high", "politics.war_curve": "flat"}

var u: Object
var p: Variant
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	u = U.new("any_sword")
	p = SP.new(self, "any_sword")
	var ok: bool = await p.boot(11, "", KEY_1, true, "shattered_provinces")
	if not ok:
		u.check(false, "AS00 New Journey, Shattered Provinces, by its buttons")
		quit(u.finish())
		return
	v = p.v
	if "--planted" in OS.get_cmdline_user_args():
		v.session.game_session.config_overrides.merge({"politics.war_frequency": "low", "world.size": "large"}, true)
	await p.idle(2.0)
	_talk()
	if await _board():
		await _sign()
	_moot()
	_rules()
	_pick()
	u.check(p.trap.count == 0, "AS10 0 SCRIPT ERROR", p.trap.lines)
	await p.finish()
	quit(u.finish())


func _talk() -> void:
	v.session.deeds.update_town_pressure()
	var w: Dictionary = v.session.deeds.store.settlement_info["world"]
	var c: Dictionary = preload("res://dialogue/dialogue_context.gd").bark_ctx(v.session.deeds.store, int(v.session.deeds.store.persons.keys()[1]))
	var said := {}
	for sym: String in ["world.muster", "world.fell"]:
		said[sym] = []
		if (sym == "world.muster" and w.has("muster")) or w.has("fell_town"):
			for i in 12:
				(said[sym] as Array).append(String(v.session.deeds.dialogue.grammar.realise(sym, c, i, {})))
	var hello := {}
	for i in 60:
		hello[String(v.session.deeds.dialogue.grammar.realise("world.hello", c, i, {}))] = true
	var rows := TownFalls.of(v.session)
	print("  falls: %s\n  said: %s" % [str(rows), str(said)])
	var true_ones := rows.all(func(r: Dictionary) -> bool: return _event_says(r))
	u.check(String(w.get("muster", "")) == "war" and (said["world.muster"] as Array).all(func(t: String) -> bool: return t.contains("serjeant"))
		and hello.keys().any(func(t: String) -> bool: return t.contains("serjeant")) and hello.keys().any(func(t: String) -> bool: return t.contains(String(w.get("fell_town", "?"))))
		and w.has("fell_town") and (said["world.fell"] as Array).all(func(t: String) -> bool: return t.contains(String(w["fell_from"])) or t.contains(String(w["fell_town"]))) and not rows.is_empty() and true_ones,
		"AS03 the serjeant and a town that changed hands are the talk", [w, rows.size(), true_ones])
	# AS06: asked for news
	var pid := int(v.session.deeds.join_slot(v.local_slot))
	var st: Object = v.session.deeds.store
	var ids: Array = st.persons.keys().filter(func(i: int) -> bool: return i != pid and String(st.token(int(st.persons[i].get("role", 0)))).begins_with("role."))
	ids.sort()
	var told: Array = []
	var for_known := 0
	for i: int in ids.slice(0, 6):
		for l0: Dictionary in (v.session.deeds.dialogue.choose(pid, i, "open") as Dictionary).get("lines", []):
			for_known += int(l0.has("to_known") and String(l0["to_known"]) != "" and not hello.has(String(l0["to_known"])))
		for l: Dictionary in (v.session.deeds.dialogue.choose(pid, i, "topic:rumours") as Dictionary).get("lines", []):
			if l.has("fate"):
				told.append(String(l["text"]))
	print("  news: %s" % str(told))
	u.check(for_known > 0, "AS06b what marks the world has words for one who knows him, too", for_known)
	u.check(told.any(func(t: String) -> bool: return rows.any(func(r: Dictionary) -> bool: return t.contains(String(r["realm"])) or t.contains(String(r["old_realm"])))) and not str(told).contains("{"),
		"AS06 asked for news they tell of a taken town by name", told)


## The Chronicle's own record of a fall names the same town and realms.
func _event_says(r: Dictionary) -> bool:
	for ev: Dictionary in v.session.chronicle.call(&"events_since", 0, 0.29, false):
		if int(ev["id"]) == int(r["event"]):
			return int(ev["kind"]) in [7, 8] and (String(ev["text"]).contains(String(r["town"])) or bool(r["home"])) and String(ev["text"]).contains(String(r["realm"]).trim_prefix("the ").trim_prefix("The "))
	return false


func _board() -> bool:
	await p.close_all()
	await p.go(ValleyDeeds.NOTICE_BOARD_POS, 1.8)
	for _n in 6:
		if p.prompt().to_lower().contains("notice"):
			break
		await p.idle(0.5)
	await p.key(KEY_E)
	await p.frames(8)
	var ids: PackedStringArray = p.card_ids()
	var c := AnySword.call_of(v.session)
	var nth := 1 if not ids.is_empty() and String(ids[0]).begins_with("accept:story:") and StoryEngine.beside(String(ids[0]).trim_prefix("accept:story:")) else 0
	var words := str((p.card_spec().get("choices", []) as Array).slice(nth, nth + 1)) if p.card_open() else ""
	p.step("E at the notice board", "%s %s" % [p.card_line(), words])
	var there: bool = ids.size() > nth and String(ids[nth]).begins_with("accept:muster:")
	u.check(there and not c.is_empty() and words.containsn(String(c.get("realm_name", "?"))) and words.containsn(String(c.get("enemy_name", "?"))) and words.contains("training yard")
		and not p.card_line().contains("Nobody is asking"), "AS01 the levy's notice hangs first after the town's own story on the first evening", [ids, words, c])
	if not there:
		await p.close_all()
		return false
	await p.press_card(String(ids[nth]))
	await p.idle(1.5)
	await p.close_all()
	await p.idle(1.5)
	var pin: Array = p.pins().filter(func(x: Dictionary) -> bool: return String(x["label"]).contains("recruiting serjeant"))
	var at := ValleyService.of(v).post_pos()
	var e: Dictionary = v.session.quest_log.get_entry(v.local_slot, AnySword.quest_id(c))
	u.check(String(e.get("status", "")) == "active" and pin.size() == 1 and Vector2(float(pin[0]["x"]) - at.x, float(pin[0]["z"]) - at.z).length() < 2.0 and String(e.get("objective", "")).contains("training yard"),
		"AS02 in the journal and on the map, at the post", [e.get("objective", ""), p.goal(), pin, at])
	return true


func _sign() -> void:
	var sv := ValleyService.of(v)
	var c := AnySword.call_of(v.session)
	var at := sv.post_pos()
	var left: float = await p.go(at, 1.4)
	p.look_at(at)
	await p.idle(1.0)
	var pr: String = p.prompt()
	var coin: int = p.purse()
	await p.key(KEY_E)
	await p.frames(8)
	var first: PackedStringArray = p.card_ids()
	p.step("E at the post (%.1f m)" % left, "%s %s" % [p.card_line(), str(first)])
	for want: String in ["terms:%d" % int(c["realm"]), "sign:"]:
		for id: String in p.card_ids():
			if id == want or id.begins_with(want):
				await p.press_card(id)
				await p.frames(6)
				break
	p.step("the terms and the roll", "%s %s" % [p.card_line(), str(p.card_ids())])
	await p.close_all()
	await p.idle(2.0)
	var qid := AnySword.quest_id(c)
	var e: Dictionary = v.session.quest_log.get_entry(v.local_slot, qid)
	var hung := AnySword.notices(v.session, v.local_slot)
	var serving := String(ServiceLog.of(v.session).slot(v.local_slot).status) == ServiceTerms.SERVING
	u.check(pr.contains("serjeant") and serving and p.purse() > coin and String(e.get("status", "")) == "completed" and hung.is_empty(), "AS04 to the post by keys, signed, and the errand closes", [pr, first, serving, p.purse() - coin, e.get("status", ""), hung.size()])
	var loaded: bool = await p.quick_save_load()
	v = p.v
	await p.idle(2.0)
	e = v.session.quest_log.get_entry(v.local_slot, qid)
	await p.sleep_flagon("the first night")
	var next := AnySword.notices(v.session, v.local_slot)
	u.check(loaded and String(ServiceLog.of(v.session).slot(v.local_slot).status) == ServiceTerms.SERVING and String(e.get("status", "")) == "completed" and next.is_empty(),
		"AS05 kept by a save; on the next day nobody calls him twice", [loaded, e.get("status", ""), next.size(), p.clock_str()])


func _moot() -> void:
	var qid := "muster:999999:999998"
	v.session.quest_log.accept_quest(v.local_slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "muster", "surfaces": {"title": "x", "objective": "x"}, "clock": {"days_remaining": 3}}, 0)
	(ValleyLife.of(v).provider("any_sword") as AnySword).sync(v)
	var st := String(v.session.quest_log.get_entry(v.local_slot, qid).get("status", ""))
	u.check(st in ["moot", "completed"], "AS07 an open call does not outlive its war", st)


func _world_of(preset: String, own: Dictionary, year: int) -> ValleySession:
	var vs := ValleySession.new()
	vs.boot({"preset": preset, "seed": 11, "jump_in_year": year, "config_overrides": MENU.merged(own)})
	return vs


func _rules() -> void:
	var own := _world_of("old_empire", RULES, 40)
	var wo := TownWorld.of_session(own)
	var fell := TownFalls.of(own).size()
	var made := 0
	var years := 0
	while made == 0 and years < 12:                     # a war of his own or of others comes within the years, by the rules alone
		made = AnySword.notices(own, 0).size()
		if made == 0:
			own.chronicle.call(&"run_years", 1)
			years += 1
	var oe := _world_of("old_empire", {}, 40)
	var never := true
	var wars := 0
	for _y in 12:
		wars += int(TownWorld.of_session(oe).get("wars", 0))
		never = never and AnySword.notices(oe, 0).is_empty() and TownFalls.of(oe).is_empty()
		oe.chronicle.call(&"run_years", 1)
	var unpaid := _world_of("shattered_provinces", {"player.service_pay_mult": 0.0}, 40)
	u.check(bool(wo["borders"]) and made == 1 and fell > 0 and never and AnySword.call_of(unpaid).is_empty(), "AS08 by the rules, never by a name; The Old Empire as it was", [wo["rule"], made, years, fell, never, wars])


func _pick() -> void:
	var towns := {1: {"id": 1, "x": 0, "z": 0, "owner": 5, "name": "Home"}, 2: {"id": 2, "x": 90, "z": 0, "owner": 6, "name": "Near"}, 3: {"id": 3, "x": 10, "z": 0, "owner": 5, "name": "Back"},
		4: {"id": 4, "x": 5, "z": 0, "owner": 6, "ruined": 1, "name": "Ash"}}
	var realms := {5: "the Kingdom of Aldmark", 6: "the Kingdom of Berrin"}
	var y := 360 * 1440
	var rows := [{"town": 2, "realm": 5, "was": 6, "tick": 0, "event": 1, "how": "taken"}, {"town": 2, "realm": 6, "was": 5, "tick": 3 * y, "event": 2, "how": "taken"},
		{"town": 3, "realm": 6, "was": 5, "tick": 3 * y, "event": 3, "how": "taken"}, {"town": 4, "realm": 6, "was": 5, "tick": 3 * y, "event": 4, "how": "taken"}, {"town": 1, "realm": 5, "was": 6, "tick": 2 * y, "event": 5, "how": "signed"}]
	var got := TownFalls.pick(rows, towns, realms, 1, 5 * y)
	var g: Object = v.session.deeds.dialogue.grammar
	var c: Dictionary = preload("res://dialogue/dialogue_context.gd").bark_ctx(v.session.deeds.store, int(v.session.deeds.store.persons.keys()[1]))
	var bad := []
	for line: String in ["taken.here", "taken.near", "signed.here", "signed.near"]:
		for i in 8:
			c["fate"] = (got[0] as Dictionary).merged({"line": line}, true)
			var t := String(g.realise("fate." + line, c, i, {}))
			if t == "" or t.contains("{") or not (t.contains("Aldmark") and t.contains("Berrin")):
				bad.append([line, t])
	u.check(got.size() == 2 and String(got[0]["line"]) == "signed.here" and String(got[1]["town"]) == "Near" and int(got[1]["event"]) == 2 and String(got[1]["ago"]) == "two years ago"
		and TownFalls.ago(360 * 35) == "in my father's day" and bad.is_empty(), "AS09 the last fall counts, ruins and towns won back are left out", [got, bad.slice(0, 3)])

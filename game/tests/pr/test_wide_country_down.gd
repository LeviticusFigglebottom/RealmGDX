extends SceneTree
## Cloud PR gate: The Wide Country keeps "thick with dungeons" from the first evening. New Journey by its buttons, seed 11,
## played by held keys, E and clicks down into Hollowbone Barrow and home again with the end told.
##   WD01 the card he begins with is this world's own (not the guilds'), and the first person he speaks to tells of the holes
##   WD02 its rulers are spoken of as a wide land's, not as the feuding lords'
##   WD03 the notice board, by E, has the work below at its head; the button takes it up, the journal and the map say whom to hear
##   WD04 the widow stands where the notice says (E answers); she gives the work, the goal line and the map show the barrow
##   WD05 out of town by keys to the arch, E, down; a quick save and load below keep it
##   WD06 the lamp stands on the way in, E takes it up, the journal turns homeward; up again by the stair
##   WD16 the mark of that work: below it stands on the lamp, a load later too, and once he has it on the way out; planted, on the way out from the first
##   WD07 the end told to her: the pay, the board's proclamation, the journal closed, the town speaks of it
##   WD08 "Are there old places under these hills?" gives the second way down; two ways known, both on the map
##   WD09 the Sunken Vault by the signpost's road and home: the seller of maps has the account
##   WD10 the same rules set by hand in The Old Empire do the same; that empire untouched, thin lands and old saves have none
##        of it; half the rule, no lamp (the widow asks in a land thick with holes, and nowhere else)
##   WD11 the data is sound; the names are the world's own and the same each time
##   WD12 0 SCRIPT ERROR
##   WD13 before the arch sits one of the two who came up; E, and he tells what he did: a third answer waits at the telling;
##        to stand at the arch is not to have been below
##   WD15 the light he lifts below is seen, and one or two of those who live there come for him
##   WD14 the next morning the end has gone on by itself: the board has it, and somebody new stands in the town and is answered
##        (by the rules alone, and with nobody going down: test_first_descent.gd)
##   godot --headless --path game --script res://tests/pr/test_wide_country_down.gd   (exit = failures)
##   --planted: the land's old places are as rare as usual (WD01, WD03 and more must fail)

const U := preload("res://people/tests/t_util.gd")
const SP := preload("res://tests/stories/story_play_lib.gd")
const JK := preload("res://core/journey_knobs.gd")
const Goal := preload("res://quests/quest_goal.gd")
const RULES := {"world.dungeon_density": 2.0, "world.size": "large"}

var u: Object
var p: Variant
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	u = U.new("wide_country_down")
	p = SP.new(self, "wide_down")
	var ok: bool = await p.boot(11, "", KEY_1, true, "daggerfall_classic")
	if not ok:
		u.check(false, "WD00 New Journey, The Wide Country, by its buttons")
		quit(u.finish())
		return
	v = p.v
	if "--planted" in OS.get_cmdline_user_args():
		v.session.game_session.config_overrides["world.dungeon_density"] = 1.0
		v.session.deeds.update_town_pressure()
	await p.idle(2.0)
	_first_words()
	if await _board() and await _widow():
		if await _down():
			await _lamp()
			await _told()
			await _next_day()
	await _asked()
	await _vault()
	_rules()
	u.check(p.trap.count == 0, "WD12 0 SCRIPT ERROR", p.trap.lines)
	await p.finish()
	quit(u.finish())


func _state(id: String) -> String:
	return WaysDown.job_state(v.session, v.local_slot, id)


func _speakers(n: int) -> Array:
	var st: Object = v.session.deeds.store
	var pid := int(v.session.deeds.join_slot(v.local_slot))
	var ids: Array = st.persons.keys().filter(func(i: int) -> bool: return i != pid and String(st.token(int(st.persons[i].get("role", 0)))).begins_with("role."))
	ids.sort()
	return ids.slice(0, n)


func _said(npc: int, choice: String) -> String:
	var pid := int(v.session.deeds.join_slot(v.local_slot))
	return " ".join(PackedStringArray((v.session.deeds.dialogue.choose(pid, npc, choice) as Dictionary).get("lines", []).map(func(l: Dictionary) -> String: return String(l.get("text", "")))))


func _first_words() -> void:
	var seen := ValleyOrientation.of(v).world_seen()
	var guild := String((JSON.parse_string(FileAccess.get_file_as_string("res://quests/data/orientation.json")) as Dictionary)["world_arrival"]["guilds"])
	v.session.deeds.update_town_pressure()
	var ids := _speakers(6)
	var first := _said(int(ids[0]), "open")
	var others := ids.slice(1).map(func(i: int) -> String: return _said(int(i), "open"))
	print("  arrival: %s\n  first words: %s\n  others: %s" % [seen, first, str(others)])
	u.check(seen.contains("hole in the ground") and seen != guild and ["going down", "your own rope", "wide country"].any(func(w: String) -> bool: return first.contains(w)),
		"WD01 an arrival and a first stranger of its own", [seen, first])
	var w: Dictionary = v.session.deeds.store.settlement_info["world"]
	var said := _said(int(ids[1]), "topic:ruler")
	var feud: Array = v.session.deeds.dialogue.grammar.get("symbols").get("world.rule.feuding", []) if v.session.deeds.dialogue.grammar.get("symbols") is Dictionary else []
	u.check(String(w["rule"]) != "feuding" and int(w["deep"]) == 3 and not bool(w["borders"]) and not feud.has(said) and said != "", "WD02 a wide land's rulers", [w["rule"], w["realms"], said])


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
	var words := str((p.card_spec().get("choices", []) as Array).slice(0, 2)) if p.card_open() else ""
	p.step("E at the notice board", "%s %s" % [p.card_line(), words])
	var there := "accept:below:lamp" in ids.slice(0, 2) and "accept:below:map" in ids.slice(0, 3)
	if there:
		await p.press_card("accept:below:lamp")
	await p.idle(1.5)
	await p.close_all()
	await p.idle(1.5)
	var who := String(WaysDown.args_of(v.session, "lamp")["who"])
	var pin: Array = p.pins().filter(func(x: Dictionary) -> bool: return String(x["label"]).contains(who))
	var ent: Dictionary = v.session.quest_log.get_entry(v.local_slot, "below:lamp")
	return u.check(there and _state("lamp") == "heard" and String(ent.get("status", "")) == "active" and String(ent.get("objective", "")).contains(who) and pin.size() == 1,
		"WD03 the work below hangs first on the board and is taken up from there", [ids, _state("lamp"), ent.get("objective", ""), pin, p.goal()]) or there


## To one of them by keys, E, and the card is theirs.
func _to(id: String) -> bool:
	var at := ValleyWaysDown.spot(v, id)
	var who := String(WaysDown.args_of(v.session, id)["who"])
	await p.close_all()
	var left: float = await p.go(at, 1.6)
	for off: Vector3 in [Vector3.ZERO, Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		if off != Vector3.ZERO:
			await p.walk_keys(at + off, 0.4, 4.0)
		p.look_at(at)
		await p.frames(6)
		if p.prompt().contains(who):
			break
	var pr: String = p.prompt()
	await p.key(KEY_E)
	await p.frames(8)
	p.step("E before %s (%.1f m)" % [who, left], "%s %s" % [p.card_line(), str(p.card_ids())])
	return pr.contains(who) and p.card_open()


func _widow() -> bool:
	var met := await _to("lamp")
	var ids: PackedStringArray = p.card_ids()
	await p.press_card("take")
	await p.frames(6)
	var answer: String = p.card_line()
	await p.press_card("close")
	await p.close_all()
	await p.idle(1.5)
	var pin: Array = p.pins().filter(func(x: Dictionary) -> bool: return String(x["label"]).begins_with("Hollowbone Barrow ("))
	var there: bool = pin.size() == 1 and Vector2(float(pin[0]["x"]) - v.world.barrow_pos.x, float(pin[0]["z"]) - v.world.barrow_pos.z).length() < 2.0
	return u.check(met and "take" in ids and "no" in ids and _state("lamp") == "taken" and there and String(v.session.quest_log.get_entry(v.local_slot, "below:lamp").get("objective", "")).contains("Hollowbone"),
		"WD04 the widow gives the work, and the barrow is on the map", [met, ids, answer, pin, p.goal()])


func _down() -> bool:
	var w := v.world
	var o := w.barrow_out()
	var left: float = await p.go(w.barrow_pos + o * 8.0, 2.0)
	if left > 6.0:
		await p.seek(w.barrow_pos + o * 8.0, 2.0, 60.0)
	await _the_other()
	await p.walk_keys(w.barrow_pos + o * 1.5, 0.8, 12.0)
	await p.idle(1.5)
	u.check(not WaysDown.state(v.session, v.local_slot)["been"].has("barrow"), "WD13 to stand at the arch is not to have been below", WaysDown.state(v.session, v.local_slot)["been"])
	var pr: String = p.prompt()
	p.step("at the arch", "%.1f m short" % left)
	await p.key(KEY_E)
	await p.frames(20)
	var below := v._in_dungeon
	p.step("E at the arch", "below %s" % str(below))
	var loaded: bool = await p.quick_save_load()
	v = p.v
	return u.check(pr.contains("Hollowbone") and below and loaded and v._in_dungeon and _state("lamp") == "taken" and WaysDown.state(v.session, v.local_slot)["been"].has("barrow"),
		"WD05 down by the arch, and a save and load below keep the work", [pr, below, loaded, v._in_dungeon, _state("lamp")])


## To one of the job's folk by keys, E, and the card is theirs: the ids on it ([] when it is not).
func _to_folk(fid: String) -> PackedStringArray:
	var rows: Array = ValleyWaysDown.of(v).folk(v).filter(func(f: Dictionary) -> bool: return String(f["folk"]) == fid)
	if rows.is_empty():
		return []
	var at: Vector3 = rows[0]["pos"]
	var want := WaysDown.say(v.session, "lamp", String(rows[0]["row"]["prompt"])).trim_prefix("[@interact] ")
	await p.close_all()
	await p.go(at, 1.6)
	for off: Vector3 in [Vector3.ZERO, Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		if off != Vector3.ZERO:
			await p.walk_keys(at + off, 0.4, 4.0)
		p.look_at(at)
		await p.frames(6)
		if p.prompt().contains(want):
			break
	var ok: bool = p.prompt().contains(want)
	await p.key(KEY_E)
	await p.frames(8)
	p.step("E before " + fid, "%s %s" % [p.card_line(), str(p.card_ids())])
	return p.card_ids() if ok and p.card_open() else PackedStringArray()


func _the_other() -> void:
	var ids := await _to_folk("mate")
	await p.press_card("hear")
	await p.frames(6)
	var told := ValleyWaysDown.of(v).last_text
	await p.press_card("close")
	await p.close_all()
	u.check("hear" in ids and "pass" in ids and told.contains("made for two") and WaysDown.back_choices(v.session, v.local_slot, "lamp").size() == 3, "WD13 one of the two who came up tells what he did", [ids, told])


func _next_day() -> void:
	var evening: Array = WaysDown.folk(v.session, v.local_slot, 18.0).map(func(f: Dictionary) -> String: return String(f["id"]))
	var slept := 0
	for _k in 3:
		slept += await p.sleep_flagon("the night after")
		if WaysDown.today(v.session) > int(WaysDown.run_of(v.session, v.local_slot, "lamp")["day"]) and WildEncounters.hour_of(v) >= 6.0:
			break
	while WildEncounters.hour_of(v) < 9.1:
		var t0: int = p.chron()
		await p.close_all()
		await p.key(KEY_N)
		await p.frames(8)
		await p.press_card("wait_hour")
		await p.frames(12)
		await p.close_all()
		if p.chron() == t0:
			await p.idle(20.0)
	await p.idle(2.5)
	var board: Array = v.session.quest_board.proclamations.map(func(x: Dictionary) -> String: return String(x["text"]))
	var ids := await _to_folk("mother")
	var words: String = String(p.card_spec().get("body", ""))
	await p.press_card("tell")
	await p.frames(6)
	var after := ValleyWaysDown.of(v).last_text
	await p.press_card("close")
	await p.close_all()
	u.check(evening == ["her_cut"] and str(board).contains("called their guides home") and "tell" in ids and "keep" in ids and words.contains("told you so") and after.contains("hanging matter")
		and str(v.session.surfaces.player_state(v.local_slot)).contains("the other half"), "WD14 the next day it has gone on, and somebody has come about it", [evening, slept, board.slice(0, 2), ids, after])


## Nearest living foe that he can see, within `m`.
func _foe(m: float) -> Dictionary:
	var best := {}
	for r: Variant in v._lock_on_candidates(v.local_slot):
		if r is Dictionary and (r as Dictionary).get("pos") is Vector3 and bool((r as Dictionary).get("valid", true)):
			var d := (v.player_actor.global_position - ((r as Dictionary)["pos"] as Vector3)).length()
			if d < m:
				m = d
				best = r
	return best


func _click() -> void:
	for on: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = on
		Input.parse_input_event(ev)
		await p.frames(3)


## Along the barrow's own ways by held keys, striking what comes near.
func _by_the_ways(to: Vector3, stop: float) -> float:
	var w := v.world
	var cell := func(at: Vector3) -> Vector3: return (at - w.dungeon_world_pos(Vector3.ZERO)) * 16.0
	var t0 := Time.get_ticks_msec()
	while v._in_dungeon and p._flat(p.pos(), to) > stop and Time.get_ticks_msec() - t0 < 240000 and not v.player_actor.is_down():
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp      # the way is what is tested, not how this hand fights
		var f := _foe(3.0)
		if not f.is_empty():
			p.look_at(f["pos"])
			await _click()
			await p.frames(8)
			continue
		var pts: PackedVector3Array = w.dungeon_bestiary.paths.way(cell.call(p.pos()), cell.call(to))
		var next := to
		for q: Vector3 in pts:
			var at := w.dungeon_world_pos(q + Vector3(0.5, 0.0, 0.5))
			if p._flat(p.pos(), at) > 1.6:
				next = at
				break
		await p.walk_keys(next, 0.7, 1.5)
	return p._flat(p.pos(), to)


func _lamp() -> void:
	var at := ValleyWaysDown.lamp_pos(v.world)
	var from := v.world.dungeon_entrance_world()
	var hp0 := v.player_actor.hp
	var to := Goal.goal(v, v.local_slot)
	ValleyWaysDown.planted_only_out = true
	var old := Goal.goal(v, v.local_slot)
	ValleyWaysDown.planted_only_out = false
	var left := await _by_the_ways(at, 1.4)
	var pr: String = p.prompt()
	await p.key(KEY_E)
	await p.frames(6)
	var took := _state("lamp")
	var back := Goal.goal(v, v.local_slot)
	u.check(not to.is_empty() and to["way"] == "" and (to["pos"] as Vector3).distance_to(at) < 0.1 and old.get("way", "") == "out" and back.get("way", "") == "out",
		"WD16 below, the mark stands on the lamp, then on the way out; planted, on the way out from the first", [to, old, back])
	var foes := v.world.dungeon_bestiary
	var seen: Array = ValleyWaysDown.of(v).seen
	print("  about the lamp: %s" % str(foes.occupants.map(func(r: Dictionary) -> Array: return [r.id, r.alive, r.leads, snappedf((r.cell as Vector3).distance_to(foes.world_to_cell(at)) * DungeonBestiary.S, 0.1),
		snappedf(DungeonPaths.length_of(foes.paths.way(r.cell, foes.world_to_cell(at))) * DungeonBestiary.S, 0.1)])))
	var came: Array = []
	for _k in 12:
		await p.idle(0.5)
		for id: String in seen:
			if not came.has(id) and (bool(foes.find(id).get("awake", false)) or not bool(foes.find(id).get("alive", true))):
				came.append(id)
	u.check(seen.size() in [1, 2] and came.size() == seen.size() and ValleyWaysDown.of(v).last_text.contains("something else answers"), "WD15 whoever lifts a light down there is seen by it, and they come", [seen, came])
	p.step("E at the lamp (%.1f m from the stair, %.1f short, health %d of %d)" % [p._flat(at, from), left, v.player_actor.hp, hp0], ValleyWaysDown.of(v).last_text)
	left = await _by_the_ways(from, 1.0)
	p.look_at(from)
	await p.frames(4)
	await p.key(KEY_E)
	await p.frames(30)
	u.check(pr.contains("lamp") and took == "found" and not v._in_dungeon and p._flat(p.pos(), v.world.barrow_pos) < 6.0 and p._flat(at, from) > 4.0,
		"WD06 the lamp taken up below, and up again by the stair", [pr, took, left, v._in_dungeon])


func _told() -> void:
	var coin: int = p.purse()
	var met := await _to("lamp")
	var ids: PackedStringArray = p.card_ids()
	await p.press_card("cut")
	await p.frames(6)
	var answer: String = p.card_line()
	await p.press_card("close")
	await p.close_all()
	await p.idle(1.5)
	var got: int = p.purse() - coin
	var procs: Array = v.session.quest_board.proclamations
	var town := ""
	for i: int in _speakers(3):
		var out := ValleyWaysDown.talk_decorate(ValleyTalk.of(v), {"lines": [], "menu": [], "closed": false}, i, true)
		town += str(out["lines"])
	u.check(met and "cut" in ids and "why" in ids and "worn" in ids and got == 24 and _state("lamp") == "done" and not procs.is_empty() and String(procs[0]["text"]).contains("Hollowbone")
		and String(v.session.quest_log.get_entry(v.local_slot, "below:lamp").get("status", "")) == "completed" and town.count("text") == 3,          # three people on the first days, each with their own (test_first_descent FD06)
		"WD07 the end is told, paid, proclaimed and spoken of", [ids, answer, got, procs.slice(0, 1), town])


## The question, put by keys and clicks to somebody who lives here.
func _asked() -> void:
	var talk := ValleyTalk.of(v)
	await p.close_all()
	var opened := false
	var asked: Array = []                              # the healer's key is for his wounds: then the next one
	for _try in 8:
		var near := {}
		for a: Object in v.ai_director.residents.agents:
			var ap: Vector3 = a.get(&"pos")
			if a in asked:
				continue
			if near.is_empty() or p.pos().distance_to(ap) < p.pos().distance_to(near["pos"]):
				near = {"pos": ap, "who": a}
		if near.is_empty():
			break
		asked.append(near["who"])
		await p.go(near["pos"], 1.5)
		await p.frames(4)
		if p.prompt().contains("Talk"):
			await p.key(KEY_E)
			await p.frames(10)
			opened = talk.is_open()
		if opened:
			break
	var rows: Array = []
	if opened and talk.panel != null:
		rows = (talk.last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
		talk.panel.reach(ValleyWaysDown.ASK)
		for b: Button in talk.panel.choice_buttons():
			if String(b.get_meta(&"choice_id", "")) == ValleyWaysDown.ASK:
				b.pressed.emit()
				break
		await p.frames(10)
	var known: Array = WaysDown.state(v.session, v.local_slot)["known"]
	p.step("asked of old places", "%s known %s" % [rows, known])
	await p.close_all()
	await p.idle(1.5)
	var labels: Array = p.pins().map(func(x: Dictionary) -> String: return String(x["label"]))
	u.check(ValleyWaysDown.ASK in rows and known.has("barrow") and known.has("vault") and "The Sunken Vault" in labels and "Hollowbone Barrow" in labels,
		"WD08 asked, somebody tells of the second way down", [rows, known, labels])


func _vault() -> void:
	var met := await _to("map")
	await p.press_card("take")
	await p.frames(4)
	await p.press_card("close")
	await p.close_all()
	var taken := _state("map")
	var post := ValleyWaysDown.door_pos(v, "vault")
	await p.go(post, 2.2)
	p.look_at(post)
	await p.frames(6)
	var pr: String = p.prompt()
	await p.key(KEY_E)
	await p.frames(12)
	var sign_: Object = p.launcher.get(&"realm_travel_signpost")
	var btn: Button = sign_.call(&"get_depart_button", "dungeon") as Button
	var shown := btn != null and btn.is_visible_in_tree()
	p.step("E at the signpost", "road to the Vault on it: %s" % str(shown))
	node_added.connect(func(n: Node) -> void:        # without a window the Vault opens as a tool's: here a player walks in
		if "player_session_override" in n:
			n.set(&"player_session_override", 1))
	if shown:
		btn.pressed.emit()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 150000:         # he stands there himself, not only his card of the road
		var w: Variant = p.launcher.get(&"active_world")
		if String(p.launcher.get(&"active_scene_id")) == "dungeon" and w is Object and is_instance_valid(w) and (w as Object).get(&"vault_hero") != null and (w as Object).get(&"vault_journey") != null:
			break
		await process_frame
	var there := String(p.launcher.get(&"active_scene_id")) == "dungeon"
	await p.frames(40)
	p.launcher.travel_to_realm("valley")
	t0 = Time.get_ticks_msec()
	while not (p.launcher.get(&"active_world") is LivingValley) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	await p.frames(60)
	v = p.launcher.get(&"active_world") as LivingValley
	p.v = v
	await p.idle(2.0)
	var back := _state("map")
	var coin: int = p.purse()
	var again := await _to("map")
	await p.press_card("true")
	await p.frames(4)
	var words: String = p.card_line()
	await p.press_card("close")
	await p.close_all()
	u.check(met and taken == "taken" and shown and there and back == "found" and again and p.purse() - coin == 30 and _state("map") == "done" and _state("lamp") in ["done", "taken", ""],
		"WD09 the Vault by the signpost's road and home, and the account given", [met, taken, pr, shown, there, back, again, p.purse() - coin, words])


func _world_of(preset: String, own: Dictionary) -> ValleySession:
	var vs := ValleySession.new()
	vs.boot({"preset": preset, "seed": 11, "jump_in_year": 5, "config_overrides": own})
	return vs


func _rules() -> void:
	var oe := _world_of("old_empire", {})
	var own := _world_of("old_empire", RULES)
	var half := _world_of("old_empire", {"world.dungeon_density": 1.2})
	var thin := _world_of("daggerfall_classic", {"world.dungeon_density": 1.0})
	var old := _world_of("daggerfall_classic", {})
	var rows := func(s: ValleySession) -> int: return WaysDown.notices(s, 0).size()
	var had: int = rows.call(old)
	old.journey.erase(WaysDown.KEY)            # a journey saved before there was any of this
	var wo := TownWorld.of_session(oe)
	var n := [rows.call(oe), rows.call(own), rows.call(half), rows.call(thin), had, rows.call(old)]
	u.check(n == [0, 2, 0, 0, 2, 0] and int(wo["deep"]) == 0 and not TownWorld.arrival_key(wo).begins_with("deep") and TownWorld.arrival_key(TownWorld.of_session(own)).begins_with("deep")
		and not TownWorld.arrival_key(TownWorld.of_session(thin)).begins_with("deep"), "WD10 by the rules, never by a name", [n, wo])
	var a := WaysDown.args_of(own, "lamp")
	var names := {}
	for sd in 40:
		own.world_seed = 1000 + sd
		names[String(WaysDown.args_of(own, "lamp")["who"])] = true
	own.world_seed = 11
	u.check(WaysDown.validate().is_empty() and str(a) == str(WaysDown.args_of(own, "lamp")) and names.size() == 3, "WD11 sound data, names drawn by the world's seed", [WaysDown.validate(), names.keys()])

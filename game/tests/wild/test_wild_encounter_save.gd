extends SceneTree
## The encounter standing before the player is in the save (docs/cloud/y/ENCOUNTERS.md, "The live encounter in a save").
## Played as a player: New Journey through the wizard by clicks with the journey's encounter rate at 3, then keys (W held
## with the camera turned, E, Esc, F5, F9) and card buttons.
##   ES0   New Journey boots the valley, and a walk by keys meets an encounter
##   ES1   E speaks to them, Esc leaves them; F5, F9: the same people stand there (id, kind, cast, words, facts, place,
##         age, spoken to), one interact target, the same prompt and the same card
##         ES1p planted fault: another name, another place, another age or a second target is not "the same"
##   ES2   an answer resolves them; F9 to the save before it: they wait again, the purse and the log as they were; the
##         same answer comes off the same way (the odds roll is theirs)
##   ES3   answered, F5, F9: they are not back, nothing to speak to where they stood, one log entry
##         ES3p planted fault: a finished encounter forged back into the road is seen by the same check
##   ES4   the older save loaded twice, with a later encounter standing: the older one stands once, the later is gone, and
##         no body of a road left behind stays
##   ES5   a fight in progress: one down, one hurt, F5, F9, F9: the fight goes on with those who stood, as hurt as they
##         were, one body each; the dead stay dead and no deed, toll or log entry is booked twice
##         ES5b a load that fails changes nothing in the fight; ES5c the fight won, F5, F9: it is not back
##   ES6   Continue from the menu (a new valley from the file) finds the waiting encounter too
##   ES7   a save without the encounter's key, or without the whole section, loads with nobody on the road; each player
##         slot has its own
##   ES8   no SCRIPT ERROR
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_encounter_save.gd   (several minutes)

const QP := preload("res://tests/qa/qa_play_lib.gd")
const ZJ := preload("res://tests/z/z_journey.gd")

var checks := 0
var fails := 0
var p: Variant = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _wild() -> WildEncounters:
	return ValleyLife.of(p.v).provider("wild") as WildEncounters


func _live() -> Dictionary:
	return _wild().live_of(p.v.local_slot)


func _log_n() -> int:
	return WildEncounterLog.of(p.v.session).entries(p.v.local_slot).size()


## Every interact target the wild provider offers now (one encounter: one).
func _targets_n() -> int:
	var at: Vector3 = p.v.player_actor.global_position
	return _wild().interact_candidates(p.v, at, Vector3.FORWARD).size()


## What the player would call "the same people": everything the card, the odds and the log are made from.
func _shot() -> Dictionary:
	var e := _live()
	if e.is_empty():
		return {"live": false, "targets": _targets_n()}
	var out := {"live": true, "targets": _targets_n(), "age": WildEncounters.now_min(p.v) - float(e["born_min"]), "pos": e["pos"]}
	for k: String in ["id", "kind", "state", "road", "met", "cast", "vars", "facts", "hook"]:
		out[k] = e.get(k)
	var odds: Dictionary = {}
	for c: Dictionary in WildEncounterDirector.doc()["kinds"][String(e["kind"])]["choices"]:
		if c.has("odds"):
			var pr := WildEncounterDirector.odds_of(c["odds"], e["facts"], int(e["vars"].get("count", 1)))
			odds[String(c["id"])] = [snappedf(pr, 0.000001), WildEncounterDirector.roll_odds(pr, int(p.v.session.world_seed), p.v.local_slot, int(e["id"]))]
	out["odds"] = odds
	return out


## "" when `b` is the encounter of `a`; what differs otherwise. The clock runs between two looks: the age may be 3 min on.
static func _differs(a: Dictionary, b: Dictionary) -> String:
	for k: Variant in a.keys():
		if not b.has(k):
			return "%s missing" % k
		if k == "pos":
			if (a[k] as Vector3).distance_to(b[k]) > 0.01:
				return "pos %s -> %s" % [a[k], b[k]]
		elif k == "age":
			if absf(float(a[k]) - float(b[k])) > 3.0:
				return "age %.1f -> %.1f" % [a[k], b[k]]
		elif RealmRng.canonical_json(a[k]) != RealmRng.canonical_json(b[k]):
			return "%s %s -> %s" % [k, str(a[k]).left(300), str(b[k]).left(300)]
	return ""


func _save() -> void:
	await p.key("F5")
	await p.frames(4)


func _load() -> void:
	await p.key("F9")
	await p.frames(8)


## Walks by keys round the country outside the town (125-150 m from the green) until an encounter waits.
func _walk_until_met(metres: float) -> bool:
	var walked := 0.0
	var a0: Vector3 = p.v.player_actor.global_position
	var ang := atan2(a0.z, a0.x)
	for i in 80:
		if String(_live().get("state", "")) == "waiting":
			return true
		if walked > metres:
			break
		ang += 0.12
		var r := 125.0 if i % 2 == 0 else 150.0
		var a: Vector3 = p.v.player_actor.global_position
		await p.go(Vector3(cos(ang) * r, 0.0, sin(ang) * r), 2.5, false)
		var b: Vector3 = p.v.player_actor.global_position
		walked += minf(Vector2(b.x - a.x, b.z - a.z).length(), 80.0)
	return String(_live().get("state", "")) == "waiting"


## Up to them by keys until the prompt is theirs, then E. The card's choices ([] when it did not open).
func _speak() -> PackedStringArray:
	await p.close_all()
	var ep: Vector3 = _live()["pos"]
	var want := WildEncounterDirector.fill(String(WildEncounterDirector.doc()["kinds"][String(_live()["kind"])]["texts"]["prompt"]), _live()["vars"])
	for k in 10:
		var ang := float(k) * TAU / 8.0
		await p.go(ep + Vector3(cos(ang), 0.0, sin(ang)) * (1.6 if k < 6 else 3.6), 0.8, false)
		p.look_at(ep)
		await p.frames(6)
		if p.hud_prompt() == want:
			break
	await p.key("E")
	await p.frames(6)
	return p.card_ids()


## A choice that ends it on the card (no fight), one with odds first: its outcome is what a reload must not change.
func _pick(ids: PackedStringArray) -> String:
	var spec: Dictionary = WildEncounterDirector.doc()["kinds"][String(_live()["kind"])]
	var plain := ""
	for c: Dictionary in spec["choices"]:
		var id := String(c["id"])
		if not (id in ids) or bool(c.get("fight", false)) or bool((c.get("win", {}) as Dictionary).get("fight", false)) or bool((c.get("lose", {}) as Dictionary).get("fight", false)):
			continue
		if c.has("odds"):
			return id
		if plain == "" and not c.has("needs"):
			plain = id
	return plain


func _run() -> void:
	p = QP.new(self, "y_encounter_save")
	var wall := Time.get_ticks_msec()
	var knobs: Dictionary = ZJ.ALL_ON.duplicate()
	knobs["travel.encounter_rate"] = 3.0          # the journey's setting, picked in the wizard
	p.j = await ZJ.begin(self, "qa_y_encounter_save", "old_empire", 11, "market_craft", knobs)
	p.v = p.j.get("v")
	if not bool(p.j.get("ok", false)) or p.v == null:
		_gate("ES0", false, "New Journey boots the valley", String(p.j.get("error", "")))
		await _end(wall)
		return
	p.t0_tick = p.tick()
	await p.frames(90)
	p._prev = p.state()
	var met: bool = await _walk_until_met(2500.0)
	_gate("ES0", met, "New Journey by clicks; a walk by keys meets an encounter", "%s, last draw %s" % [str(_live().get("kind", "")), str(_wild().last_draw.get("reason", ""))])
	if not met:
		await _end(wall)
		return
	await _waiting()
	await _fight()
	await _continue()
	_old_saves_and_slots()
	_gate("ES8", p.trap.count == 0, "no SCRIPT ERROR", str(p.trap.lines.slice(0, 4)))
	await _end(wall)


func _waiting() -> void:
	var ids1 := await _speak()
	await p.close_all()
	await p.frames(4)
	var prompt1: String = p.hud_prompt()
	var a := _shot()
	var purse_a: int = p.purse()
	var log_a := _log_n()
	await _save()
	await _load()
	var b := _shot()
	var diff := _differs(a, b)
	p.look_at(a["pos"])
	await p.frames(6)
	var prompt2: String = p.hud_prompt()
	var ids2: PackedStringArray = PackedStringArray() if _live().is_empty() else await _speak()
	_gate("ES1", diff == "" and bool(a["met"]) and int(b["targets"]) == 1 and prompt1 == prompt2 and prompt1 != "" and ids1.size() >= 3 and ids1 == ids2,
		"F5, F9: the same people stand there, one target, the same prompt and card", "%s #%s; %s; '%s' -> '%s'; %s -> %s" % [a.get("kind"), a.get("id"),
		"same" if diff == "" else diff, prompt1, prompt2, ids1, ids2])
	var f1 := a.duplicate(true)
	f1["vars"]["count_word"] = "nine"
	var f2 := a.duplicate(true)
	f2["pos"] += Vector3(0.5, 0.0, 0.0)
	var f3 := a.duplicate(true)
	f3["age"] += 30.0
	var f4 := a.duplicate(true)
	f4["targets"] = 2
	_gate("ES1p", _differs(a, f1) != "" and _differs(a, f2) != "" and _differs(a, f3) != "" and _differs(a, f4) != "" and _differs(a, a) == "",
		"planted fault: other words, another place, another age or a second target are told apart")
	if _live().is_empty():
		return
	# ---- ES2 the answer, and the same answer after going back
	await p.close_all()
	var outs: Array = []
	for _n in 2:
		var ids := await _speak()
		var pick := _pick(ids)
		await p.press_card(pick)
		await p.frames(4)
		var o: Dictionary = _wild().last_outcome
		outs.append([pick, o.get("won"), o.get("money_delta"), o.get("text"), _log_n() - log_a, String(_live().get("state", "gone"))])
		await _load()
		var back := _differs(a, _shot())
		outs[-1].append([back, p.purse() == purse_a, _log_n() == log_a])
	_gate("ES2", outs[0] == outs[1] and String(outs[0][0]) != "" and int(outs[0][4]) == 1 and String(outs[0][5]) != "waiting" and outs[0][6] == ["", true, true],
		"answered, then F9 to the save before: they wait again with purse and log as they were, and the same answer comes off the same", str(outs))
	# ---- ES4 a later encounter standing, the older save loaded twice
	await _speak()
	await p.press_card(_pick(p.card_ids()))
	await p.frames(4)
	var older: String = p.v.quick_save_path()
	var met2: bool = await _walk_until_met(2500.0)
	var later := int(_live().get("id", 0))
	var stale := Node3D.new()                        # a placeholder body of the later road (none are drawn headless)
	if met2:
		p.v.add_child(stale)
		(_live()["nodes"] as Array).append(stale)
	var seen: Array = []
	for _n in 2:
		await _load()
		seen.append([_differs(a, _shot()), _targets_n(), _wild()._live.size(), is_instance_valid(stale)])
	_gate("ES4", met2 and later > int(a["id"]) and seen == [["", 1, 1, false], ["", 1, 1, false]],
		"the older save loaded twice with a later encounter (#%d) standing: the older one once, the later one and its bodies gone" % later, str(seen))
	if is_instance_valid(stale):
		stale.free()
	# ---- ES6's file: the waiting encounter, for Continue
	DirAccess.copy_absolute(older, _continue_path())
	set_meta(&"es_a", a)
	# ---- ES3 finished, saved, loaded
	await _speak()
	await p.press_card(_pick(p.card_ids()))
	await p.frames(4)
	var n1 := _log_n()
	await _save()
	await _load()
	await p.go(a["pos"], 1.4, false)
	p.look_at(a["pos"])
	await p.frames(6)
	var gone := func() -> bool: return String(_live().get("state", "")) != "waiting" and _targets_n() == 0 and int(_live().get("id", 0)) != int(a["id"])
	var rows: Array = WildEncounterLog.of(p.v.session).entries(p.v.local_slot).filter(func(r: Dictionary) -> bool: return int(r["id"]) == int(a["id"]))
	_gate("ES3", n1 == log_a + 1 and _log_n() == n1 and rows.size() == 1 and gone.call(), "answered, F5, F9: they are not back, and the log has them once",
		"log %d -> %d, rows %d, prompt '%s'" % [n1, _log_n(), rows.size(), p.hud_prompt()])
	var forged := {"id": int(a["id"]), "state": "waiting", "kind": a["kind"], "vars": a["vars"], "pos": a["pos"], "born_min": WildEncounters.now_min(p.v), "nodes": [], "fighters": []}
	_wild()._live[p.v.local_slot] = forged
	_gate("ES3p", not gone.call(), "planted fault: a finished encounter put back on the road is seen")
	_wild()._live.erase(p.v.local_slot)


func _field() -> Array:
	var out: Array = []
	for f: Dictionary in p.v.combat_encounters._fighters:
		if String(f["id"]).begins_with("wild_"):
			out.append([String(f["id"]), bool(f["alive"]), snappedf(float(f["hp"]), 0.1), int((f["actor"] as Node).get_instance_id()) != 0])
	return out


func _bodies() -> int:
	var root := (p.v.combat_encounters as Node).find_children("Fighter_wild_*", "", true, false)
	return root.filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()


## The toll-takers set ahead (the draw is the director's and tested elsewhere), "Fight them" pressed on their card.
func _fight() -> void:
	var v: LivingValley = p.v
	var slot := v.local_slot
	var wild := _wild()
	if not wild.live_of(slot).is_empty():
		wild._clear(v, slot)
	var place := wild.place_info(v, v.player_actor.global_position)
	var read := wild.read_world(v, place)
	var e := {}
	for n in range(9001, 9040):                      # three of them at least: one falls, one is hurt, one is whole
		e = wild._make(v, "highwaymen", read, place, {}, n, WildEncounters.now_min(v))
		if int(e["cast"]["count"]) >= 3:
			break
	wild._live[slot] = e
	var ids := await _speak()
	# The hero stands it out: this is about the save, not the blows (the test keeps his health up).
	await p.press_card("fight")
	await p.frames(3)
	var fs: Array = wild.live_of(slot).get("fighters", [])
	if fs.size() < 3 or not ("fight" in ids):
		_gate("ES5", false, "'Fight them' puts them on the road", "%s %s" % [ids, fs])
		return
	var tg: Dictionary = v.combat_encounters._targets_by_id
	tg[String(fs[0])]["alive"] = false                # one falls to the player (the blow's result, as WJ17b)
	tg[String(fs[0])]["hurt_by_slot"] = slot
	tg[String(fs[1])]["hp"] = 21.5
	await p.frames(3)
	var deeds0 := (v.session.deeds.log as Array).size()
	var log0 := _log_n()
	var purse0: int = p.purse()
	await _save()
	var hp1 := snappedf(float(tg[String(fs[1])]["hp"]), 0.1)
	# ES5b: a load that fails (no file) leaves the very same bodies
	var body0: Object = tg[String(fs[2])]["actor"]
	v.quick_save_base = String(p.j["tmp"]).path_join("no_such_save")
	await p.key("F9")
	await p.frames(6)
	v.quick_save_base = ""
	var tg_b: Dictionary = v.combat_encounters._targets_by_id
	_gate("ES5b", String(_live().get("state", "")) == "fighting" and tg_b.has(String(fs[2])) and tg_b[String(fs[2])]["actor"] == body0 and _log_n() == log0,
		"a load that fails leaves the fight as it is, the same bodies", str(_field()))
	var seen: Array = []
	for _n in 2:
		await _load()
		var live := _live()
		var fl := _field()
		var alive := fl.filter(func(r: Array) -> bool: return bool(r[1]))
		var hurt := fl.filter(func(r: Array) -> bool: return String(r[0]) == String(fs[1]))
		seen.append([String(live.get("state", "")), alive.size(), fl.size(), _bodies(), (live.get("dead", {}) as Dictionary).keys(),
			not hurt.is_empty() and absf(float(hurt[0][2]) - hp1) < 0.2, (v.session.deeds.log as Array).size() - deeds0, _log_n() - log0, p.purse() - purse0, _targets_n()])
	var n := fs.size() - 1
	var want := ["fighting", n, n, n, [fs[0]], true, 0, 0, 0, 0]
	_gate("ES5", seen == [want, want], "one down, one hurt, F5, F9, F9: %d fight on, one body each, as hurt as they were; nothing is booked twice" % n, "%s want %s" % [str(seen), str(want)])
	# ES5c: the rest fall; the fight is won once and does not come back
	if String(_live().get("state", "")) != "fighting":
		_gate("ES5c", false, "the fight goes on to its end")
		return
	for fid: Variant in fs.slice(1):
		var f: Dictionary = v.combat_encounters._targets_by_id.get(String(fid), {})
		f["alive"] = false
		f["hurt_by_slot"] = slot
	await p.frames(4)
	var last: Dictionary = WildEncounterLog.of(v.session).entries(slot)[-1]
	var killed := int(wild.last_outcome.get("killed", 0))
	await _save()
	await _load()
	_gate("ES5c", int(last["id"]) == int(e["id"]) and String(last["choice"]) == "fight" and killed == fs.size() and _live().is_empty() and _bodies() == 0 and _log_n() == log0 + 1,
		"the rest fall: won once, all %d counted; F5, F9: the fight is not back" % fs.size(), "%s killed %d live %s bodies %d" % [str(last.get("trace")), killed, str(_live().get("state", "")), _bodies()])


func _continue_path() -> String:
	return String(p.j["tmp"]).path_join("waiting.rlmsav")


## Back to the title and into the saved journey: a new valley, a new session, the first tick far from any other state.
func _continue() -> void:
	var a: Dictionary = get_meta(&"es_a", {})
	if a.is_empty() or not FileAccess.file_exists(_continue_path()):
		_gate("ES6", false, "a save with a waiting encounter to continue from")
		return
	var launcher: RealmLauncher = p.j["launcher"]
	launcher.return_to_menu()
	await process_frame
	var r: Dictionary = launcher.load_world_from_save(_continue_path())
	for _i in 4:
		await process_frame
	p.v = launcher.active_world as LivingValley
	if p.v == null:
		_gate("ES6", false, "Continue opens the valley", str(r.get("error", "")))
		return
	await p.frames(60)
	var diff := _differs(a, _shot())
	var ids := PackedStringArray() if _live().is_empty() else await _speak()
	_gate("ES6", bool(r.get("ok", false)) and diff == "" and ids.size() >= 3, "Continue from the menu: the same people wait, and their card opens", "%s %s" % ["same" if diff == "" else diff, ids])
	await p.close_all()


func _old_saves_and_slots() -> void:
	var lg: WildEncounterLog = WildEncounterLog.of(p.v.session)
	var slot: int = p.v.local_slot
	var d := lg.to_dict(slot)
	var had := d.has("live")
	var o := WildEncounterLog.new()
	o.from_dict(slot, RealmRng.parse_json_safe(RealmRng.canonical_json(d))["value"])
	o.from_dict(slot + 1, WildEncounterLog.blank().merged({"schema_version": 1}))
	var same := RealmRng.canonical_json(o.to_dict(slot)) == RealmRng.canonical_json(d)
	var other := o.to_dict(slot + 1).has("live")
	var old := d.duplicate(true)
	old.erase("live")
	var r := o.from_dict(slot, old)
	var none := not o.to_dict(slot).has("live") and (o.to_dict(slot)["log"] as Array).size() == (d["log"] as Array).size()
	_gate("ES7", had and same and not other and bool(r["ok"]) and none, "the section round-trips; the other slot has nobody; a save without the key loads with nobody on the road, its log kept",
		"had %s same %s other %s none %s" % [had, same, other, none])
	if lg.has_method(&"begin_load"):
		lg.call(&"begin_load", p.v.session)
	_gate("ES7b", lg.has_method(&"begin_load") and not lg.has_slot(slot) and lg.to_dict(slot).is_empty(), "a save without the whole section keeps nothing of the journey being left")


func _end(wall: int) -> void:
	print("test_wild_encounter_save: %d/%d passed; keys %d, step %d, tp %d; %.0f s" % [checks - fails, checks, p.how["keys"], p.how["step"], p.how["tp"], (Time.get_ticks_msec() - wall) / 1000.0])
	if p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)

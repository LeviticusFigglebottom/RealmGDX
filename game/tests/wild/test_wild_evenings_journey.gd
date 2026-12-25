extends SceneTree
## Cloud Y (EJ): the first evening of each world, played (docs/cloud/y/EVENINGS.md). New Journey through the wizard with
## the world picked, then keys (W held with the camera turned, E, Esc, F5, F9) and card buttons: out of town along a road,
## and the first people met are the ones only this world has. For every world:
##   EJ0  New Journey boots it; its rules in the walked valley fit its own meeting
##   EJ1  it is the first thing met on the road, the same evening, past the quiet stretch, ahead of him
##        EJ1p planted fault: an ordinary first meeting, or a second one in the log, fails the same check
##   EJ2  the prompt names them, E opens the card: its words filled, its answers all there
##   EJ3  F5; then every answer in turn by its button, F9 after each: purse, wounds, goods, the realm's regard, the town's
##        book, the rumour and the map move as the table says, and F9 brings all of it and the people back
##        EJ3p planted fault: an answer the card does not hold is refused; a consequence left out is noticed
##   EJ4  the last answer, F5, F9: they are gone for good, the log has them once, nothing is owed any more
##   EJ5  the next people on the road who tell the news tell of it, once
##   EJ6  no SCRIPT ERROR
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_evenings_journey.gd [-- preset=dark_age,free_cities seed=11]
##      (EVENING_WORLDS=... does the same. Without either: two worlds here, the other four in test_wild_evenings_journey_2
##      and _3, so that a suite keeps inside the runner's half hour; a world takes 5 to 10 minutes.)

const QP := preload("res://tests/qa/qa_play_lib.gd")
const EV := preload("res://world/wild/wild_evening.gd")
const JK := preload("res://core/journey_knobs.gd")
const D := preload("res://world/wild/wild_encounter_director.gd")

const WORLDS := {"old_empire": "evening_milestone", "dark_age": "evening_ember", "free_cities": "evening_bill",
	"shattered_provinces": "evening_drums", "frontier_colonies": "evening_frame", "daggerfall_classic": "evening_map"}
## The evening QA walked: 18:00 to 23:30.
const EVENING_MIN := 330.0

var checks := 0
var fails := 0
var world := ""
var p: Variant = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s: %s%s" % ["PASS" if ok else "FAIL", id, world, what, ("  [" + detail + "]") if detail != "" else ""])


## The worlds this suite plays when it is not told which.
func _worlds() -> Array:
	return ["old_empire", "dark_age"]


func _run() -> void:
	var want := OS.get_environment("EVENING_WORLDS")
	var seed_val := 11
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("preset="):
			want = a.trim_prefix("preset=")
		elif a.begins_with("seed="):
			seed_val = int(a.trim_prefix("seed="))
	var list: Array = Array(want.split(",", false)) if want != "" else _worlds()
	for w: String in list:
		world = w
		if not WORLDS.has(w):
			_gate("EJ0", false, "a world of that name")
			continue
		var wall := Time.get_ticks_msec()
		await _evening(String(WORLDS[w]), seed_val)
		if p != null:
			print("walk: keys %d, step %d, tp %d; %.0f s" % [p.how["keys"], p.how["step"], p.how["tp"], (Time.get_ticks_msec() - wall) / 1000.0])
			if p.v != null:
				await p.finish()
			OS.remove_logger(p.trap)
		p = null
	print("test_wild_evenings_journey (%s, seed %d): %d/%d passed" % [",".join(PackedStringArray(list)), seed_val, checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _wild() -> WildEncounters:
	return ValleyLife.of(p.v).provider("wild") as WildEncounters


func _live() -> Dictionary:
	return _wild().live_of(p.v.local_slot)


func _st() -> Dictionary:
	return WildEncounterLog.of(p.v.session).slot(p.v.local_slot)


## The meetings of the slot's journey in order: those in the log, then the one that stands.
func _met_kinds() -> Array:
	var out: Array = WildEncounterLog.of(p.v.session).entries(p.v.local_slot).map(func(e: Dictionary) -> String: return String(e["kind"]))
	if not _live().is_empty() and String(_live()["state"]) != "done":
		out.append(String(_live()["kind"]))
	return out


static func _own_first(kinds: Array, kind: String) -> bool:
	return not kinds.is_empty() and kinds[0] == kind and kinds.count(kind) == 1 and kinds.filter(func(k: String) -> bool: return EV.is_own(k)).size() == 1


func _evening(kind: String, seed_val: int) -> void:
	p = QP.new(self, "y_evening_" + world)
	var ok: bool = await p.boot(false, world, seed_val)
	if not ok:
		_gate("EJ0", false, "New Journey boots the valley")
		return
	var rules := JK.overrides_of(p.v.session)
	_gate("EJ0", EV.fitting(rules) == [kind] and bool((_st()["evening"] as Dictionary).get("due", false)), "New Journey boots; its rules in the valley fit '%s', and it is owed" % kind,
		"%s, seed %d" % [str(EV.fitting(rules)), int(p.v.session.world_seed)])
	await p.close_all()
	var t0 := WildEncounters.now_min(p.v)
	await _walk_out()
	var e := _live()
	var after := WildEncounters.now_min(p.v) - t0
	var from: Vector3 = p.v.player_actor.global_position
	var far := Vector2((e.get("pos", from) as Vector3).x - from.x, (e.get("pos", from) as Vector3).z - from.z).length() if not e.is_empty() else -1.0
	var kinds := _met_kinds()
	_gate("EJ1", _own_first(kinds, kind) and after <= EVENING_MIN and float(_st()["walked_m"]) >= 150.0 and far >= WildEncounters.MIN_AHEAD_M - 4.0,
		"the first people met on the road are its own, the same evening", "%s after %.0f game minutes and %.0f m outside the town, %.0f m ahead on '%s'" % [str(kinds), after,
		float(_st()["walked_m"]), far, String(e.get("road", ""))])
	_gate("EJ1p", not _own_first(["pilgrims", kind], kind) and not _own_first([kind, "hunters", kind], kind), "planted fault: an ordinary first meeting or a second time is told")
	if String(e.get("kind", "")) != kind:
		return
	var ids := await _speak()
	var spec: Dictionary = D.doc()["kinds"][kind]
	var want_ids: Array = (spec["choices"] as Array).map(func(c: Dictionary) -> String: return String(c["id"]))
	var words := _card_words()
	print("  CARD %s\n%s" % [world, words])
	_gate("EJ2", Array(ids) == want_ids and words != "" and not words.contains("{") and words.contains(String(spec["texts"]["title"])),
		"the prompt names them, E opens the card with its words and answers", "%s; prompt '%s'" % [str(ids), WildEncounterDirector.fill(String(spec["texts"]["prompt"]), e["vars"])])
	if Array(ids) != want_ids:
		return
	await _answers(kind, spec)
	await _later(kind)
	_gate("EJ6", p.trap.count == 0, "no SCRIPT ERROR", str(p.trap.lines.slice(0, 4)))


## Out of town along its longest road and to and fro on it, by keys, until somebody waits ahead.
func _walk_out() -> void:
	var wild := _wild()
	var roads := wild.roads(p.v)
	var best := ""
	for id: String in roads:
		if best == "" or float(roads[id]["s1"]) > float(roads[best]["s1"]):
			best = id
	var r: Dictionary = roads[best]
	var hi := float(r["s1"]) - 6.0
	var s := 30.0
	var dir := 1.0
	var t1 := WildEncounters.now_min(p.v)
	for _i in 400:
		if WildEncounters.now_min(p.v) - t1 > EVENING_MIN:            # red at EJ1, and not a clock run out after an hour (GT6)
			print("  nobody met: words up %.0f s ago, a deed %.0f s ago, the road busy with '%s'" % [ValleyLife.of(p.v).quiet.since_words(), ValleyLife.of(p.v).quiet.since_deed(), WildEncounters.road_busy(p.v, 1.0)])
			return
		var xz: Vector2 = wild._road_xz(r, s)
		await _go_until(Vector3(xz.x, 0.0, xz.y))
		if not _live().is_empty():
			return
		s += dir * 25.0
		if s >= hi or (dir < 0.0 and s <= 100.0):
			dir = -dir
			s = clampf(s, 100.0, hi)


func _go_until(to: Vector3) -> void:
	for _n in 6:
		var a: Vector3 = p.v.player_actor.global_position
		if "pay" in p.card_ids() and _live().is_empty():       # the bridge's warden (U) stops whoever comes and waits for his toll: paid, as a traveller does
			await p.press_card("pay")
			await p.close_all()
		if Vector2(to.x - a.x, to.z - a.z).length() < 3.0 or not _live().is_empty():
			return
		await p.go(a.move_toward(Vector3(to.x, a.y, to.z), 12.0), 1.2, false)


## Up to them by keys until the prompt is theirs, then E. The card's answers ([] when it did not open).
func _speak() -> PackedStringArray:
	await p.close_all()
	var e := _live()
	var at: Vector3 = e["pos"]
	var want := WildEncounterDirector.fill(String(D.doc()["kinds"][String(e["kind"])]["texts"]["prompt"]), e["vars"])
	p.look_at(at)                      # after F9 he stands where he stood when he spoke with them: no need to walk round
	await p.frames(4)
	for k in 14:
		if p.hud_prompt() == want:
			break
		var ang := float(k) * TAU / 8.0
		await p.go(at + Vector3(cos(ang), 0.0, sin(ang)) * (1.6 if k < 8 else 3.6), 0.8, false)
		p.look_at(at)
		await p.frames(6)
	await p.key("E")
	await p.frames(6)
	return p.card_ids()


## All the card says: title, body and every button with its hint.
func _card_words() -> String:
	var card: Control = p.v.hud_orchestrator.interaction_card
	if card == null or not bool(card.call(&"is_open")):
		return ""
	var spec: Dictionary = card.get(&"_spec")
	var out: Array = ["  | " + String(spec.get("title", "")), "  | " + String(spec.get("body", ""))]
	for c: Dictionary in spec.get("choices", []):
		out.append("  |  - %s  (%s)" % [String(c.get("text", "")), String(c.get("hint", ""))])
	return "\n".join(PackedStringArray(out))


## What an answer can move.
func _shot() -> Dictionary:
	var s: ValleySession = p.v.session
	var slot: int = p.v.local_slot
	var ps: Dictionary = s.surfaces.player_state(slot)
	return {"purse": p.purse(), "hp": int(ps.get("hp", 0)), "goods": (ps.get("inventory", {}) as Dictionary).duplicate(),
		"regard": str(ValleyRankVerbs.of(s).rep(slot)), "book": (s.deeds.log as Array).size(), "rumours": s.quest_log.get_rumors(slot).size(),
		"marks": MapKnowledge.of(s).open_marks(slot), "log": WildEncounterLog.of(s).entries(slot).size()}


## What `eff` of the table must have moved between two shots, and did not (or moved otherwise).
func _missing(eff: Dictionary, vars: Dictionary, a: Dictionary, b: Dictionary, out: Dictionary) -> Array:
	var bad: Array = []
	var pay := _wild()._amount_of(eff.get("money", 0), vars)
	if int(b["purse"]) - int(a["purse"]) != pay:
		bad.append("purse %+d, wanted %+d" % [int(b["purse"]) - int(a["purse"]), pay])
	if int(b["hp"]) - int(a["hp"]) != int(eff.get("hp", 0)):
		bad.append("health %+d, wanted %+d" % [int(b["hp"]) - int(a["hp"]), int(eff.get("hp", 0))])
	for g: Variant in (eff.get("goods", {}) as Dictionary):
		if int((b["goods"] as Dictionary).get(StringName(String(g)), 0)) - int((a["goods"] as Dictionary).get(StringName(String(g)), 0)) != int(eff["goods"][g]):
			bad.append("goods %s" % g)
	if eff.has("standing") and (a["regard"] == b["regard"] or not bool((out.get("standing", {}) as Dictionary).get("ok", false))):
		bad.append("the realm's regard stood still (%s)" % str(out.get("standing", {})).left(160))
	if eff.has("law"):
		var law: Dictionary = out.get("law", {})
		var dl: ValleyDeeds = p.v.session.deeds
		var who := int(dl.person_by_key(String(law.get("report_to", ""))))
		if int(b["book"]) != int(a["book"]) + 1 or who == 0 or (dl.store.info_row(who, int(law.get("event", 0))) as Dictionary).is_empty():
			bad.append("nobody in town knows of it (%s)" % str(law))
	var rum := 1 if eff.has("rumour") else 0
	var line := 1 if eff.has("place") and int(b["rumours"]) - int(a["rumours"]) == rum + 1 else 0      # the place told is a rumour too
	if int(b["rumours"]) - int(a["rumours"]) != rum + line:
		bad.append("rumours %+d, wanted %+d" % [int(b["rumours"]) - int(a["rumours"]), rum])
	if int(b["log"]) != int(a["log"]) + 1:
		bad.append("log %+d" % (int(b["log"]) - int(a["log"])))
	return bad


func _answers(kind: String, spec: Dictionary) -> void:
	await p.close_all()
	await p.key("F5")
	await p.frames(4)
	var base := _shot()
	var id := int(_live()["id"])
	var vars: Dictionary = (_live()["vars"] as Dictionary).duplicate()
	var odd: Array = []
	var not_back: Array = []
	var last := {}
	for c: Dictionary in spec["choices"]:
		var cid := String(c["id"])
		if cid not in await _speak():
			odd.append("%s: no card" % cid)
			continue
		var a := _shot()
		var pressed: bool = await p.press_card(cid)
		await p.frames(4)
		if bool(c.get("fight", false)):
			var n: int = (_live().get("fighters", []) as Array).size()
			if not pressed or String(_live().get("state", "")) != "fighting" or n != ((spec["fighters"] as Dictionary)["brains"] as Array).size():
				odd.append("%s: %d on the road, %s" % [cid, n, _live().get("state", "")])
			print("  ANSWER %s: %d stand against him" % [cid, n])
		else:
			var out: Dictionary = _wild().last_outcome
			var eff := WildEncounters._base_effects(c)
			if c.has("odds"):
				eff.merge(c["win" if bool(out.get("won", false)) else "lose"], true)
			var b := _shot()
			var bad := _missing(eff, vars, a, b, out)
			if not pressed or String(out.get("choice", "")) != cid or not bad.is_empty() or String(out.get("text", "")).contains("{"):
				odd.append("%s: %s" % [cid, str(bad)])
			last = {"eff": eff, "a": a, "b": b, "out": out}
			print("  ANSWER %s%s: purse %+d, health %+d, marks %+d. %s | %s" % [cid, "" if not c.has("odds") else (" (came off)" if bool(out.get("won", false)) else " (did not)"),
				int(b["purse"]) - int(a["purse"]), int(b["hp"]) - int(a["hp"]), int(b["marks"]) - int(a["marks"]), String(out.get("text", "")), String(out.get("rumour", ""))])
		await p.key("F9")
		await p.frames(8)
		var now := _shot()
		if _live().is_empty() or int(_live()["id"]) != id or String(_live()["state"]) != "waiting" or RealmRng.canonical_json(now["goods"]) != RealmRng.canonical_json(base["goods"]) \
				or ["purse", "hp", "book", "rumours", "marks", "log"].any(func(k: String) -> bool: return now[k] != base[k]):
			not_back.append("%s: %s against %s, %s" % [cid, now, base, str(_live().get("state", "gone"))])
			if _live().is_empty():
				break
	_gate("EJ3", odd.is_empty(), "every answer by its button does what the table says", str(odd))
	_gate("EJ3b", not_back.is_empty(), "F9 after each brings the people, purse, health, goods, book and map back", str(not_back))
	if last.is_empty() or _live().is_empty():
		_gate("EJ4", false, "somebody to answer for good")
		return
	await _speak()
	var refused: bool = not await p.press_card("no_such_answer") and String(_live()["state"]) == "waiting"
	var short := (last["eff"] as Dictionary).duplicate()
	short["money"] = 7
	short["hp"] = -3
	short["goods"] = {"stone": 2}
	_gate("EJ3p", refused and _missing(short, vars, last["a"], last["b"], last["out"]).size() >= 3, "planted fault: an answer the card does not hold is refused, a consequence left out is noticed")
	await p.press_card(String(spec["choices"][0]["id"]))
	await p.frames(4)
	var said := EV.echo_of(_st())
	await p.key("F5")
	await p.frames(4)
	await p.key("F9")
	await p.frames(8)
	var rows: Array = WildEncounterLog.of(p.v.session).entries(p.v.local_slot).filter(func(r: Dictionary) -> bool: return int(r["id"]) == id)
	var gone := String(_live().get("state", "")) != "waiting"
	_gate("EJ4", gone and rows.size() == 1 and _own_first(_met_kinds(), kind) and not bool((_st()["evening"] as Dictionary)["due"]) and said != "" and EV.echo_of(_st()) == said,
		"answered, F5, F9: they are gone for good, the log has them once, what came of it is still to be told", "rows %d; '%s'" % [rows.size(), said])


## The pilgrims set ahead twice (the draw is the director's and tested elsewhere), asked for news by E and the button.
func _later(kind: String) -> void:
	var want := EV.echo_of(_st())
	var heard: Array = []
	for n in 2:
		var v: LivingValley = p.v
		var wild := _wild()
		if not _live().is_empty():
			wild._clear(v, v.local_slot)
		var place := wild.place_info(v, v.player_actor.global_position)
		wild._live[v.local_slot] = wild._make(v, "pilgrims", wild.read_world(v, place), place, {}, 7001 + n, WildEncounters.now_min(v))
		if not ("talk" in await _speak()):
			break
		await p.press_card("talk")
		await p.frames(4)
		heard.append(String(wild.last_outcome.get("text", "")))
		if n == 0:
			await p.key("F5")
			await p.frames(4)
			await p.key("F9")
			await p.frames(8)
	print("  LATER %s" % str(heard))
	_gate("EJ5", want != "" and heard.size() == 2 and String(heard[0]).contains(want) and not String(heard[1]).contains(want) and String(heard[1]) != "",
		"the next people met tell of '%s', once, also over F5 and F9" % kind, str(heard.map(func(t: String) -> String: return t.left(90))))

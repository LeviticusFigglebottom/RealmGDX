extends SceneTree
## Cloud MQ, spec G047: the wishes of the town's own people that somebody stops, asked and ended in their own talk, in the walked
## valley from New Journey (docs/cloud/mq/WISHES.md). By code: the hour, the purse, and which wish is stopped (by the people's own
## situation); WL1 lets it come by the people's own nights. The rest is the talk's own rows.
##   WL1  a wish nobody touches is stopped after days of nights: the board has it, says whom to see and where, and the holder,
##        met by the key where he is, asks for it in his own talk
##   WL2  every wish, every way: taken, both heard, the price written on the row; the purse moves by exactly that, the wish is
##        settled once with his deed as the cause, the situation is closed, the journal and the board say what he did
##   WL3  saved and loaded between hearing the one and deciding with the other
##   WL4  a week later one of the two says what came of it, once, not before the week is out; nobody stands in for anybody
##   WL5  it closes without him: the other comes round, or it is given up: the journal closes with words
##   WL6  who keeps a stall is spoken to from its card; a way he cannot pay is refused and moves nothing
##   WL7  PLANTED: the town as it was: nothing on the board and no row in the talk; a second settle is a second event, and is seen
##   WL8  0 SCRIPT ERROR
##   WL9  the killing (TownDead): who is between a wish he gave his word on is needed by its title, both of them and whose hand it is
##        about; one he has not taken up protects nobody (planted); whoever is dead all the same asks nothing: no row, no notice, the
##        journal closes with words, and whoever has the post of the dead later is asked nothing of it and says nothing of it
##   godot --headless --path game --script res://tests/pleas/test_wishes_live.gd [-- only=far_field]     (exit = failures)

const LJ := preload("res://tests/life/life_journey.gd")
const SP := preload("res://tests/stories/story_play_lib.gd")
const E := preload("res://people/people_enums.gd")

## who wants it, who stops it, and (for a hand in marriage) whose
const WHO := {"far_field": ["wendel_marsh", "ser_aldric"], "next_harvest": ["dain_copper", "wendel_marsh"], "captains_post": ["garren_pike", "torwald_reed"],
	"temple_bell": ["odile_vane", "maelis_coin"], "sick_hall": ["edyth_barrow", "marta_quillfeather"], "watch_men": ["torwald_reed", "ser_aldric"], "marry_above": ["orin_forge", "vela_loom", "marta_quillfeather"]}

var _failed := 0
var _checks := 0
var v: LivingValley
var vp: ValleyPleas
var trap: SP.ErrorTrap


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _initialize() -> void:
	trap = SP.ErrorTrap.new()
	OS.add_logger(trap)
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
	var j := await LJ.begin(self, "wishes", "old_empire", 11)
	if not bool(j.ok):
		_ok("WL0", false, "New Journey", j.error)
	else:
		v = j.v
		vp = ValleyLife.of(v).provider("pleas") as ValleyPleas
		var ori := ValleyOrientation.of(v)       # he goes his own way: while the first evening is on, Marta's own matter is her whole page, and she is needed for it
		if ori.line().offer_pending(v.local_slot):
			ori.choose("begin")
		ori.line().set_fact(v.local_slot, "heard")
		ori.line().set_fact(v.local_slot, "no")
		for _i in 20:
			await process_frame
		(ori.get(&"_pops") as Array).clear()
		ori.call(&"_close_road_choice")
		await _to_hour(10.0)
		ValleyManor.of(v.session).purse_move(v.local_slot, 1200)
		if only == "":
			await _of_itself()
		var ended: Array = []
		for t: String in WHO:
			if only == "" or only == t:
				for w: Dictionary in PleaBook.kind_def(WishPleas.scene_of(t))["ways"]:
					ended.append(await _case(t, w))
		await _week_later(ended)
		await _without_him()
		await _stall_and_poor()
		await _planted()
		await _the_dead()
		await LJ.finish(self, j)
	_ok("WL8", trap.count == 0, "0 SCRIPT ERROR", trap.lines)
	print("WISHES LIVE: %d/%d passed" % [_checks - _failed, _checks])
	quit(_failed)


# ------------------------------------------------------------------ the days, the people

func _st() -> Object:
	return v.session.deeds.ensure()


func _id(key: String) -> int:
	return int(_st().person_by_key(StringName(key)))


func _hour() -> float:
	return float(posmod(int(v.session.chronicle.call(&"get_tick")), 1440)) / 60.0


func _to_hour(hour: float, days := 0) -> void:
	var now := int(v.session.chronicle.call(&"get_tick"))
	var to := (now / 1440 + days) * 1440 + int(hour * 60.0)
	if to <= now:
		to += 1440
	v.living_clock.advance_minutes(to - now)
	v.atmosphere_rig.set_hour(hour, true)
	v.living_clock.flush_jobs()
	for _i in 3:
		await process_frame
	vp.sync(v)


func _book() -> Dictionary:
	return PleaBook.of(v.session).runs(v.local_slot)


func _purse() -> int:
	return ValleyManor.of(v.session).purse_of(v.local_slot)


func _slot_of(t: String, key: String) -> Dictionary:
	for a: Dictionary in _st().persons[_id(key)]["ambitions"]:
		if PeopleAmbitions.template_of(a) == t:
			return a
	return _st().persons[_id(key)]["ambitions"][0]


## The wish as the people lane holds it when somebody stops it: the row far along, the situation open. Its quest id.
func _stop(t: String, due_days := 21) -> String:
	var st := _st()
	var who: Array = WHO[t]
	for sit: Dictionary in st.open_situations():
		if int(sit["kind"]) == E.situation_kind(&"ambition_blocked"):
			sit["state"] = E.S_CLOSED
	var a := _slot_of(t, who[0])
	var third := _id(who[2]) if who.size() > 2 else 0
	a.merge({"template": int(PeopleAmbitions.cfg()["templates"][t]["n"]), "target": third if third != 0 else _id(who[1]), "progress": 800, "since": st.tick - 9 * 1440, "moved": st.tick, "cause": 0}, true)
	a["sit"] = st.open_situation(&"ambition_blocked", [_id(who[0])], [_id(who[1]), third], st.settlement_id, int(0.55 * E.FX_ONE), st.tick + due_days * 1440, E.FX_ONE / 2, [0, 0], StringName(t))
	vp._board_sig = []
	vp.sync(v)
	return WishPleas.qid_of(st.situations[a["sit"]])


func _talk() -> ValleyTalk:
	return ValleyTalk.of(v)


## Opens the talk with `key`: by the interact key where they are out and about, else by its own call (they are within doors).
func _meet(key: String, by_key := false) -> bool:
	_talk().close()
	await process_frame
	var a := v.ai_director.residents.agent(key)
	if by_key:
		for _i in 6:
			LJ.stand(v, a.pos + Vector3(1.3, 0, 0), a.pos)
			LJ.face(v, a.pos)
			for _k in 3:
				await physics_frame
			if LJ.prompt(v).contains(a.speaker.get_slice(" ", 0)):
				break
		await LJ.press(self, v, &"interact")
		await process_frame
		return _talk().is_open() and _talk().talking_key == key
	_talk().talking_key = key
	var opened := not _talk().talk_to(_id(key)).is_empty()
	if _ids().has("scene:row:later"):                    # a matter of their own is their whole page (TalkScenes): he puts it off, and then it is his turn
		_pick("scene:row:later")
		_talk().close()
		await process_frame
		_talk().talking_key = key
		opened = not _talk().talk_to(_id(key)).is_empty()
	return opened


func _ids() -> Array:
	return (_talk().last_response.get("menu", []) as Array).map(func(r: Dictionary) -> String: return String(r["id"]))


func _label(id: String) -> String:
	for r: Dictionary in _talk().last_response.get("menu", []):
		if String(r["id"]) == id:
			return String(r["label"])
	return ""


func _said() -> String:
	return " / ".join((_talk().last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"])))


func _pick(id: String) -> bool:
	if not id in _ids():
		return false
	_talk().choose(id)
	return true


func _ends(t: String, key: String) -> Array:
	return _st().events.values().filter(func(e: Dictionary) -> bool: return E.EVENT_KINDS[int(e["kind"])] in [&"AmbitionFulfilled", &"AmbitionThwarted"] \
			and int(e["actors"][0][0]) == _id(key) and String(_st().token(int(e["subkind"]))) == t)


func _entry(qid: String) -> Dictionary:
	return v.session.quest_log.get_entry(v.local_slot, qid)


func _notice(qid: String) -> Dictionary:
	for n: Dictionary in v.session.quest_board.notices(v.local_slot):
		if String(n["quest_id"]) == qid:
			return n
	return {}


# ------------------------------------------------------------------ WL1

func _of_itself() -> void:
	var early := WishPleas.quests(v.session).size()
	var a := _slot_of("far_field", "wendel_marsh")
	a.merge({"template": 7, "target": _id("ser_aldric"), "progress": 780, "since": _st().tick, "moved": _st().tick, "cause": 0, "sit": 0}, true)
	var qid := ""
	var nights := 0
	while qid == "" and nights < 14:
		await _to_hour(10.0, 1)
		nights += 1
		for q: Dictionary in WishPleas.quests(v.session):
			if String(q["wish"]) == "far_field":
				qid = String(q["quest_id"])
	var n := _notice(qid)
	var met := await _meet("wendel_marsh", true)
	var greet := _said()
	var rows := _ids()
	var asked := _pick(WishPleas.ROW + "hear:" + qid)
	var tells := _said()
	var took := _pick(WishPleas.ROW + "take:" + qid)
	_talk().close()
	vp.sync(v)
	var obj := String(_entry(qid).get("objective", ""))
	_ok("WL1", early == 0 and nights >= 6 and not n.is_empty() and String(n["offer"]).contains("Wendel") and met and asked and took and String(_entry(qid).get("status", "")) == "active" and obj.contains("Aldric"),
		"stopped of itself after %d nights, on the board, and asked by the holder where he works" % nights, [n.get("title", ""), n.get("offer", ""), greet, rows, tells, obj])
	var mk := MapKnowledge.of(v.session).mark_of(v.local_slot, ValleyPleas.PREFIX + qid)
	var at := v.ai_director.residents.agent("ser_aldric").pos
	_ok("WL1", (mk.get("pos", []) as Array).size() == 2 and Vector2(float(mk["pos"][0]) - at.x, float(mk["pos"][1]) - at.z).length() < 8.0, "the pin is where the other one is now", [mk.get("words", ""), mk.get("pos", []), at])


# ------------------------------------------------------------------ WL2, WL3

var _saved := false


func _case(t: String, w: Dictionary) -> Array:
	if _hour() < 8.0 or _hour() > 15.0:
		await _to_hour(9.0)
	var tag := "%s %s" % [t, w["id"]]
	var who: Array = WHO[t]
	var bad: Array = []
	var qid := _stop(t)
	var before := _ends(t, who[0]).size()
	var row := WishPleas.ROW
	if not await _meet(who[0]) or not _pick(row + "hear:" + qid) or not _pick(row + "take:" + qid):
		bad.append("not asked: %s" % str(_ids()))
	var run: Dictionary = _book().get(qid, {})
	if run.is_empty():
		_ok("WL2", false, tag, ["no run", bad])
		return [tag, qid, {}]
	if "met_b" in w.get("if", []) and _label("%sway:%s:%s" % [row, qid, w["id"]]) != "":
		bad.append("offered before the other was heard")
	if "met_b" in w.get("if", []):
		if not await _meet(who[1]) or not _pick(row + "hear:" + qid):
			bad.append("the other has nothing to say: %s" % str(_ids()))
	if not _saved:
		_saved = true
		_talk().close()
		await process_frame
		var was := JSON.stringify(PleaBook.of(v.session).to_dict(v.local_slot))
		var s1: Dictionary = v.action_quick_save(true)
		PleaBook.mark(run, "nonsense")
		var s2: Dictionary = v.action_quick_load(true)
		for _i in 10:
			await process_frame
		vp = ValleyLife.of(v).provider("pleas") as ValleyPleas
		vp.sync(v)
		_ok("WL3", bool(s1.get("ok", false)) and bool(s2.get("ok", false)) and JSON.stringify(PleaBook.of(v.session).to_dict(v.local_slot)) == was and String(_entry(qid).get("status", "")) == "active",
			"saved and loaded between the one and the other", [s1.get("error", ""), s2.get("error", ""), _book()[qid]["marks"]])
		run = _book()[qid]
		before = _ends(t, who[0]).size()
	var at: String = who[0] if String(w["at"]) == "a" else who[1]
	if not await _meet(at) or not _pick(row + "hear:" + qid):
		bad.append("no talk with %s" % at)
	var id := "%sway:%s:%s" % [row, qid, w["id"]]
	var label := _label(id)
	var want := 0
	for m: String in ["cost", "pay"]:
		if w.has(m):
			want += int(run["money"][String(w[m])]) * (-1 if m == "cost" else 1)
			if not label.contains(str(run["money"][String(w[m])])):
				bad.append("the price is not on the row: " + label)
	v.session.deeds.sync()
	v.session.deeds.reconcile_purse(v.local_slot)
	var money := _purse()
	if not _pick(id):
		bad.append("no row %s in %s" % [id, _ids()])
	var words := _said()
	_talk().close()
	await process_frame
	var e: Dictionary = (PleaBook.run_def(run)["ends"] as Dictionary).get(String(w["end"]), {})
	var got := _ends(t, who[0]).slice(before)
	if got.size() != 1 or (E.EVENT_KINDS[int(got[0]["kind"])] == &"AmbitionFulfilled") != bool(e["won"]):
		bad.append("settled %d times: %s" % [got.size(), got])
	elif int(got[0]["causes"][1]) == 0 or int(_st().events[int(got[0]["causes"][1])]["actors"][0][0]) != v.session.deeds.person_of(v.local_slot):
		bad.append("not by his deed: %s" % got[0])
	if _purse() - money != want:
		bad.append("the purse moved %d, not %d" % [_purse() - money, want])
	if String(run["state"]) != "ended" or String(_entry(qid).get("status", "")) != "completed" or String(_entry(qid).get("outcome_note", "")) != String(run["sum"]) or String(run["sum"]) == "":
		bad.append("journal: %s %s" % [run["state"], _entry(qid).get("outcome_note", "")])
	if not _notice(qid).is_empty() or String(WishPleas.quest(v.session, qid).get("state", "")) == "active" or not v.session.quest_board.proclamations.any(func(p: Dictionary) -> bool: return String(p["quest_id"]) == qid):
		bad.append("still on the board, or not proclaimed")
	if words.contains("{") or words.contains("\"") or label.contains("{"):
		bad.append("words: " + words)
	vp.sync(v)
	if _ends(t, who[0]).size() != before + 1:
		bad.append("settled again")
	_ok("WL2", bad.is_empty(), tag, bad if not bad.is_empty() else [label, run["sum"], "purse %+d" % want])
	return [tag, qid, run]


# ------------------------------------------------------------------ WL4

func _week_later(ended: Array) -> void:
	for x: Array in ended:                                          # the book keeps sixteen; here every one is heard out
		if not (x[2] as Dictionary).is_empty():
			_book()[x[1]] = x[2]
	var heard := {}
	var early := false
	for _d in 16:
		await _to_hour(10.0, 1)
		var waits := false
		for x: Array in ended:
			if (x[2] as Dictionary).is_empty() or String(x[2]["state"]) == "said":
				continue
			waits = true
			var a := PleaBook.after(x[2], int(v.session.chronicle.call(&"get_tick")) / 1440)
			if a.is_empty():
				continue
			var key := String(x[2]["people"][String(a["who"])]["key"])
			var money := _purse()
			var n := vp.log.size()
			await _meet(key)
			for l: Dictionary in vp.log.slice(n):
				if String(l["what"]) == "after":
					heard[l["qid"]] = [heard.get(l["qid"], [0])[0] + 1, l["text"], _purse() - money, _said().contains(String(l["text"]))]
					early = early or int(l["day"]) < int(_book()[String(l["qid"])]["end_day"]) + 7
			_talk().close()
			await process_frame
		if not waits:
			break
	for x: Array in ended:
		if not (x[2] as Dictionary).is_empty():
			var h: Array = heard.get(x[1], [])
			_ok("WL4", h.size() == 4 and int(h[0]) == 1 and String(h[1]) != "" and bool(h[3]) and String(x[2]["state"]) == "said", "%s: a week later, once" % x[0], h)
	_ok("WL4", not early and not vp.spots(v).any(func(s: Dictionary) -> bool: return WishPleas.is_wish(String(s["qid"]))), "not before the week is out, and nobody stands in for a resident")


# ------------------------------------------------------------------ WL5

func _without_him() -> void:
	var out: Array = []
	for way_of: String in ["round", "given up"]:
		await _to_hour(10.0)
		var qid := _stop("captains_post" if way_of == "given up" else "far_field", 2 if way_of == "given up" else 21)
		v.session.quest_board.accept(v.local_slot, qid)
		vp.sync(v)
		var on := String(_book()[qid]["state"])
		if way_of == "round":
			_st().nudge_rel(_id("ser_aldric"), _id("wendel_marsh"), 900)
		for _d in 4:
			if String(_entry(qid).get("status", "")) == "active":
				await _to_hour(10.0, 1)
		var e := _entry(qid)
		out.append([way_of, on, _book()[qid]["state"], e.get("status", ""), e.get("outcome_note", ""), e.get("moot_line", ""), e.get("moot_cause", "")])
	_ok("WL5", out[0][1] == "asked" and out[0][2] == "lapsed" and out[0][3] == "moot" and str(out[0]).contains("came round") and out[1][3] == "failed" and out[1][2] == "lapsed" and str(out[1]).contains("given it up"),
		"it closes without him, with words", out)


# ------------------------------------------------------------------ WL6

func _stall_and_poor() -> void:
	await _to_hour(10.0)
	var none := WishPleas.at_stall(v, "dain_copper")
	var qid := _stop("next_harvest")
	var row := ValleyMatters.stall_row(v, "dain_copper")
	_ok("WL6", not none and WishPleas.at_stall(v, "dain_copper") and String(row.get("id", "")) == "talk", "a stall's keeper is spoken to from the stall's card", [none, row])
	var had := _purse()
	await _meet("dain_copper")
	_pick(WishPleas.ROW + "hear:" + qid)
	_pick(WishPleas.ROW + "take:" + qid)
	var first := [WishPleas.first_deg(v, "wendel_marsh"), WishPleas.first_deg(v, "orin_forge")]
	WishPleas.planted_door_first = true
	first.append(WishPleas.first_deg(v, "wendel_marsh"))
	WishPleas.planted_door_first = false
	_ok("WL6", first == [WishPleas.GOAL_FIRST_DEG, 0.0, 0.0], "the one his goal names takes the key before a door they pass, nobody else does (planted: nor they)", first)
	await _meet("wendel_marsh")
	_pick(WishPleas.ROW + "hear:" + qid)
	ValleyManor.of(v.session).purse_move(v.local_slot, -_purse() + 3)
	_talk().close()
	await _meet("wendel_marsh")
	_pick(WishPleas.ROW + "hear:" + qid)
	var id := "%sway:%s:vouch" % [WishPleas.ROW, qid]
	var label := _label(id)
	var tried := _pick(id)
	_ok("WL6", tried and label.contains("not that much") and _purse() == 3 and String(_book()[qid]["state"]) == "asked", "a way he cannot pay is refused and moves nothing", [label, _said(), _purse()])
	_talk().close()
	ValleyManor.of(v.session).purse_move(v.local_slot, had)


# ------------------------------------------------------------------ WL9

func _the_dead() -> void:
	await _to_hour(10.0)
	var qid := _stop("marry_above")
	var keys: Array = WHO["marry_above"]
	var before: Array = keys.map(func(k: String) -> String: return TownDead.needs(v.session, k))
	v.session.quest_board.accept(v.local_slot, qid)
	vp.sync(v)
	var title := String(_entry(qid).get("title", ""))
	var now: Array = keys.map(func(k: String) -> String: return TownDead.needs(v.session, k))
	_ok("WL9", title != "" and not title in before and now == [title, title, title], "who is needed for his word is needed by its name; before he gave it (planted) not for this", [before, now])
	var who := _id(keys[1])                                    # and if one of them dies all the same
	_st().persons[who]["flags"] = int(_st().persons[who]["flags"]) & ~E.P_ALIVE
	vp._board_sig = []
	await _to_hour(10.0, 1)
	v.session.quest_board.on_sync({})
	vp.sync(v)
	var e := _entry(qid)
	var rows: Array = WishPleas._business(v, keys[0])
	_ok("WL9", String(e.get("status", "")) == "moot" and str(e).contains("nobody left to settle") and _notice(qid).is_empty() and rows.is_empty() \
		and not _st().open_situations().any(func(x: Dictionary) -> bool: return who in x["subjects"] and int(x["kind"]) == E.situation_kind(&"ambition_blocked")),
		"one of the two is dead: it is over, with words, and nobody asks", [e.get("status", ""), e.get("moot_cause", ""), rows.size()])
	_st().persons[who]["flags"] = int(_st().persons[who]["flags"]) | E.P_ALIVE
	# a word is owed, and whoever would say it has died: the heir under the same key does not
	var q2 := _stop("captains_post")
	v.session.quest_board.accept(v.local_slot, q2)
	vp.sync(v)
	var run: Dictionary = _book()[q2]
	PleaBook.close(run, "nights", int(v.session.chronicle.call(&"get_tick")) / 1440 - 8, 1)
	var said := not WishPleas._business(v, "torwald_reed").is_empty()
	run["people"]["b"]["id"] = str(_id("garren_pike") + 999)       # (the one it was is gone; Torwald's key has another person now)
	_ok("WL9", said and WishPleas._business(v, "torwald_reed").is_empty(), "the heir of the dead says nothing of it; he himself did (planted)", [said])


# ------------------------------------------------------------------ WL7

func _planted() -> void:
	await _to_hour(10.0)
	WishPleas.planted_none = true
	var qid := _stop("far_field")
	await _meet("wendel_marsh")
	var before := [_notice(qid).is_empty(), not _ids().any(func(i: String) -> bool: return i.begins_with(WishPleas.ROW))]
	WishPleas.planted_none = false
	vp._board_sig = []
	vp.sync(v)
	await _meet("wendel_marsh")
	var now := [not _notice(qid).is_empty(), _ids().any(func(i: String) -> bool: return i.begins_with(WishPleas.ROW))]
	_talk().close()
	_ok("WL7", before == [true, true] and now == [true, true], "PLANTED: as it was, nobody asks and the board is silent", [before, now])
	var n := _ends("far_field", "wendel_marsh").size()
	PeopleAmbitions.settle(_st(), _id("wendel_marsh"), "far_field", true, 0)
	PeopleAmbitions.settle(_st(), _id("wendel_marsh"), "far_field", true, 0)
	_ok("WL7", _ends("far_field", "wendel_marsh").size() == n + 2, "PLANTED: settled twice is two events, which WL2 counts")

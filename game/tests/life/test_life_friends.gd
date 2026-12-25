extends "res://tests/life/test_fix_crime.gd"
## Friends (docs/cloud/x/companions.md; ledger P17, P18, A44): a neighbour asked along, two who judge one theft each in
## their own way, a wish kept, one forgotten and one refused, and the band that goes low when he does. From New Journey by
## the real keys, the talk panel's rows and the cards' own buttons; walking is LifeJourney's step walk. STAGED: how well the
## town thinks of him (weeks of good neighbourliness, put in at once, after FA1 has shown that without it there is no such
## row); the days that pass (the valley's one way of passing time); the watch is put off after the theft; somebody
## to look on in FA11; the quiet days between two wishes; a bandit's death, should that be what is wished for.
##   FA0  New Journey; to somebody who thinks nothing of him the row is not there
##   FA1  one the town leans on is asked: a no with their own reason, and that day no second asking
##   FA2  a carter (or another with free hands) says yes with their terms; the first day's wage leaves the purse, they walk
##        in the band, and nobody of that name is about in the town, at any hour
##   FA3  their card: the terms, what they carry
##   FA4  a theft by the stall's button: one objects aloud, one approves, both approvals move and both cards say so
##   FA5  a companion asks for something that fits them; yes on the card; F5 and F9 keep the word, the terms and the wage
##   FA6  what was asked is done: the bond rises and they say so
##   FA7  the next wish, promised and forgotten: the bond falls and they say so; the one after, refused: it costs nothing
##   FA8  the wage left the purse at each dawn, no more and no less
##   FA9  their days are up: told the day before, they go home, stand at their own work again and think better of him
##   FA10 asked again another day they come again; sent home on the card, the post is theirs the same day
##   FA11 crouched by the key the band goes low with him: the witness's rule counts them as it counts him
##   FA12 the band's keys: told to hold they stay where they stand while he walks off, told to follow they come
##   FA13 PLANTED FAULTS: with the post forgotten the one asked along is in two places; with the wish unheard the deed
##        leaves it open; with the band upright he is seen creeping as if he walked
##   FA14 (after FA2) whoever is out with him is not the night's thief, not on the bench's docket, not in bed at home;
##        planted fault: the town forgets they are away
##   CR12 zero script errors, zero orphan nodes
##   godot --headless --path game --script res://tests/life/test_life_friends.gd

const HANDS := ["harl_tenpenny", "lyra_fenwick", "garren_pike", "baker"]
const KEEPERS := ["torwald_reed", "rowan_ash", "odile_vane", "edyth_barrow", "orin_forge"]
const THIEF := "comp_vespera"

var _asked := ""                  # the key of the one asked along


func _life() -> ValleyCompanionLife:
	return ValleyLife.of(v).provider("companions") as ValleyCompanionLife


func _cp() -> CompanionParty:
	return _life().party(v)


func _res() -> ValleyResidents:
	return v.ai_director.residents


func _today() -> int:
	return tick() / 1440


func _hour(h: float) -> void:
	await _esc()
	ValleyLawLife.pass_minutes(v, posmod(int(h * 60.0) - posmod(tick(), 1440), 1440))
	await _frames(70)
	await _esc()


func _next_day(h: float) -> void:
	await _esc()
	ValleyLawLife.pass_minutes(v, 1440 - posmod(tick(), 1440) + int(h * 60.0))
	await _frames(70)
	await _esc()


func _app(cid: String) -> int:
	return int(_cp().get_companion(slot, cid).get("approval", -999))


func _out(a: ValleyResidents.Agent) -> bool:
	return a != null and (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK)


func _menu() -> Array:
	return (ValleyTalk.of(v).last_response.get("menu", []) as Array).map(func(r: Dictionary) -> String: return String(r["id"]))


## Up to one of `keys` who is out of doors and off the stall, E: the key of who talks to him, "" when nobody was to be had.
func _talk_to(keys: Array, tries := 24) -> String:
	for _t in tries:
		await _esc()
		var here := v.player_actor.global_position
		var list: Array = keys.map(func(k: String) -> ValleyResidents.Agent: return _res().agent(k)).filter(
			func(a: ValleyResidents.Agent) -> bool: return _out(a) and a.activity != "stall_front")
		list.sort_custom(func(a: ValleyResidents.Agent, b: ValleyResidents.Agent) -> bool: return a.pos.distance_to(here) < b.pos.distance_to(here))
		for a: ValleyResidents.Agent in list.slice(0, 2):
			for _s in 5:
				await LJ.walk_to(self, v, a.pos, 0.9)
				if a.pos.distance_to(v.player_actor.global_position) < 1.6:
					break
			LJ.face(v, a.pos)
			await _frames(1)
			await _key(&"interact")
			var tk := ValleyTalk.of(v)
			if tk.is_open() and tk.talking_key == a.key:
				return a.key
			await _esc()
		ValleyLawLife.pass_minutes(v, 20)
		await _frames(40)
	return ""


## One row of the talk pressed; what they say to it.
func _say_row(id: String) -> String:
	var tk := ValleyTalk.of(v)
	if not (id in _menu()):
		return ""
	tk.panel.choice_selected.emit(tk.talking, id)
	await _frames(3)
	var lines: Array = tk.last_response.get("lines", [])
	return String((lines[0] as Dictionary).get("text", "")) if not lines.is_empty() else ""


func _open(cid: String) -> Dictionary:
	for _try in 8:
		await _esc()
		var a := _life()._body_actor(v, slot, cid)
		if a == null:                        # her body stands up again a moment after the hours have run
			print("  (no body of %s yet)" % cid)
			await _frames(30)
			continue
		await LJ.walk_to(self, v, a.global_position, 1.0)
		if String(v.interact_target().get("id", "")) == "comp:card:" + cid:
			await _key(&"interact")
			var card: Control = v.hud_orchestrator.interaction_card
			if card != null and bool(card.call(&"is_open")) and _facts(card.get(&"_spec")).has("Approval"):
				return card.get(&"_spec")
			print("  (E at %s opened no card of theirs: %s, prompt '%s', modal %s)" % [cid, str(LJ.card_ids(v)), LJ.prompt(v), v._is_any_modal_open()])
		await _frames(12)
	print("  (E would use %s near %s)" % [str(v.interact_target().get("id", "nothing")), cid])
	return {}


static func _facts(spec: Dictionary) -> Dictionary:
	var out := {}
	for f: Dictionary in spec.get("facts", []):
		out[String(f["k"])] = String(f["v"])
	return out


func _spoken(from: int, cid: String, kinds: Array) -> String:
	for e: Dictionary in _life().spoken.slice(from):
		if String(e["cid"]) == cid and String(e["kind"]) in kinds:
			return String(e["line"])
	return ""


func _told(from: int, needle: String) -> bool:
	return _life().spoken.slice(from).any(func(e: Dictionary) -> bool: return needle in String(e["line"]))


## The people's rule this feature must keep: whoever walks with him is nowhere else.
func _one_place(key: String) -> bool:
	return not _out(_res().agent(key))


func _vespera() -> bool:
	await _esc()
	var a := _life().candidate_body(THIEF)
	if a == null:
		return false
	await LJ.walk_to(self, v, a.global_position, 1.3)
	await _key(&"interact")
	if "hear" in LJ.card_ids(v):
		await _press_card("hear")
		await _press_card("answer:share")
	await _press_card("join")
	await _esc()
	return not _cp().get_companion(slot, THIEF).is_empty()


func _put_watch_off() -> void:
	law().answer_all(slot)
	await _frames(4)
	await _esc()


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "life_friends")
	v = j.get("v")
	if _gate("FA0a", bool(j.get("ok", false)) and _life() != null, "New Journey boots", String(j.get("error", ""))):
		slot = v.local_slot
		await _frames(40)
		await _live()
	Input.action_release(&"crouch")
	ValleyFriends.planted_no_post = false
	ValleyCompanionHeart.planted_deaf = false
	ValleyWarBand.planted_band_upright = false
	await _end(j, base)


func _live() -> void:
	v.set_live_weather("clear")
	var dl: ValleyDeeds = v.session.deeds
	var pid := dl.join_slot(slot)
	var fr := _life().friends

	# ---- FA0, FA1 ----
	var k0 := await _talk_to(KEEPERS)
	var cold := _menu()
	var op0 := int(dl.store.opinion(dl.person_by_key(k0), pid)) if k0 != "" else 0
	_gate("FA0", k0 != "" and op0 < 150 and not ("friends:ask" in cold), "to one who thinks little of him the row is not there", "%s %d: %s" % [k0, op0, str(cold)])
	for id: int in dl.store.persons.keys():              # STAGED: weeks of good neighbourliness
		if id != pid and String(dl.store.extra[id].get("key", "")) in KEEPERS + HANDS:
			dl.store.nudge_rel(id, pid, 220 - int(dl.store.opinion(id, pid)), 60)
	var k1 := await _talk_to(KEEPERS)
	var row1 := "friends:ask" in _menu()
	var no := await _say_row("friends:ask")
	var a1: Dictionary = fr.answers.back() if not fr.answers.is_empty() else {}
	var pool: Array = ValleyFriends.sec("keepers").get(k1, [])
	_gate("FA1", row1 and not bool(a1.get("yes", true)) and no in pool and not _menu().any(func(i: String) -> bool: return i.begins_with("friends:")),
		"one the town leans on says no with their own reason, and is not asked twice that day", "%s: '%s'" % [k1, no])

	# ---- FA2 ----
	var yes := ""
	for _t in 4:
		_asked = await _talk_to(HANDS.filter(func(k: String) -> bool: return k != _asked))
		if not dl.person_by_key(_asked) or int(dl.store.opinion(dl.person_by_key(_asked), pid)) < 150:
			dl.store.nudge_rel(dl.person_by_key(_asked), pid, 220, 60)      # (a neighbour nobody had met yet)
			await _esc()
			_asked = await _talk_to([_asked])
		yes = await _say_row("friends:ask")
		if "friends:take" in _menu():
			break
	var offer: Dictionary = fr.answers.back()
	var p2 := purse()
	var nm := String(dl.store.display_name(dl.person_by_key(_asked)))
	var went := await _say_row("friends:take")
	await _esc()
	await _frames(30)
	var cid := ValleyFriends.cid_for(v, _asked)
	var m := _cp().get_companion(slot, cid)
	var bm := ValleyWarBand.of(v).band().member(slot, cid)
	var body := _life()._body_actor(v, slot, cid)
	var wage := int(offer.get("wage", 0))
	var empty := _one_place(_asked)
	print("  %s: '%s' / '%s' wage %d, %d days" % [_asked, yes, went, wage, int(offer.get("days", 0))])
	_gate("FA2", not m.is_empty() and wage > 0 and p2 - purse() == wage and int(bm.get("wage_cp", 0)) == wage and body != null and empty
		and ValleyWarBand.of(v).member_person(slot, bm) == dl.person_by_key(_asked) and int(m["traits"]["honest"]) == int(dl.store.persons[dl.person_by_key(_asked)].traits[2]),
		"a yes with terms: the first wage paid, they walk with him as themselves, their place in town is empty", "purse %d -> %d, %s, body %s" % [p2, purse(), nm, body != null])
	if m.is_empty():
		return
	var pid2: int = dl.person_by_key(_asked)
	var mine := func() -> Array:
		var hh := HomeVisits.new().household(v, String(_res().agent(_asked).person.get("home", "")))
		return [pid2 in ValleyNightLife.of(v)._at_home(v), not ValleyCourt.of(v)._busy({"docket": [], "stocks": {}, "gaol": []}, pid2),
			hh.any(func(p: Dictionary) -> bool: return String(p["key"]) == _asked and (String(p["zone"]) == "homes" or bool(p["asleep"])))]
	var gone2: Array = mine.call()
	var lives2 := ValleyLivesLife.lives(v)
	var rec2: Dictionary = lives2["away"]
	lives2["away"] = {}
	ValleyFriends._flag(v, _asked, false)
	var red2: Array = mine.call()
	lives2["away"] = rec2
	ValleyFriends._flag(v, _asked, true)
	_gate("FA14", gone2 == [false, false, false] and red2 == [true, true, true],
		"who is out with him is no thief of the night, stands before no bench and is not in at their door; planted fault: with that forgotten, all three", "%s, planted %s" % [gone2, red2])
	var spec := await _open(cid)
	var f3 := _facts(spec)
	_gate("FA3", VoiceWords.money(wage) in String(f3.get("Terms", "")) and "left" in String(f3.get("Terms", "")) and f3.has("Bond"), "their card has the terms", str(f3))
	await _esc()
	var vb := await _vespera()
	_cp().heart(slot, true)["wish_from"] = _today() + 2      # STAGED: nobody asks for anything before the theft is judged

	# ---- FA4 ----
	await _next_day(10.5)
	empty = empty and _one_place(_asked)
	var st4 := await _manned_stall(func(_r: Dictionary) -> float: return 1.0)
	var before := {cid: _app(cid), THIEF: _app(THIEF)}
	var n4 := _life().spoken.size()
	var rec := await _steal_at(st4) if not st4.is_empty() else {}
	await _esc()
	await _frames(10)
	await _put_watch_off()
	var after := {cid: _app(cid), THIEF: _app(THIEF)}
	var words := [_spoken(n4, cid, ["reaction", "warning_bark"]), _spoken(n4, THIEF, ["reaction", "loyalty_unlocked"])]
	var c1 := String(_facts(await _open(cid)).get("Last judged", ""))
	var c2 := String(_facts(await _open(THIEF)).get("Last judged", ""))
	await _esc()
	_gate("FA4", vb and not rec.is_empty() and int(after[cid]) < int(before[cid]) and int(after[THIEF]) > int(before[THIEF]) and words[0] != "" and words[1] != ""
		and words[0] != words[1] and "worse" in c1 and "better" in c2, "one theft: one objects aloud, the other approves; both cards say it",
		"%s -> %s | %s | %s | %s | %s" % [str(before), str(after), words[0], words[1], c1, c2])

	# ---- FA5 ----
	var h := _life().heart
	await _hour(9.0)
	for _i in 40:
		if not h.wish(_cp(), slot).is_empty():
			break
		await _frames(15)
	var w := h.wish(_cp(), slot).duplicate()
	var who := String(w.get("cid", ""))
	var fits := who != "" and String(w["id"]) in ValleyCompanionHeart.fitting(_cp().get_companion(slot, who)["traits"])
	var s5 := await _open(who) if who != "" else {}
	await _press_card("wish_yes")
	var promised := bool(h.wish(_cp(), slot).get("yes", false))
	await _esc()
	print("  the wish: %s '%s' / card %s" % [str(w.get("id", "")), str(w.get("line", "")), str(_facts(s5).get("Asks of you", ""))])
	var stay0: Dictionary = _cp().get_companion(slot, cid).get("stay", {})
	var wish0 := JSON.stringify(h.wish(_cp(), slot))
	await _key(&"quick_save")
	await _frames(10)
	await _put_watch_off()
	_cp().dismiss_companion(slot, cid)                    # something for the load to undo
	await _frames(40)
	await _key(&"quick_load")
	await _frames(60)
	await _esc()
	h = _life().heart
	fr = _life().friends
	dl = v.session.deeds
	_gate("FA5", fits and promised and _facts(s5).has("Asks of you") and JSON.stringify(h.wish(_cp(), slot)) == wish0 and _cp().get_companion(slot, cid).get("stay", {}) == stay0
		and int(ValleyWarBand.of(v).band().member(slot, cid).get("wage_cp", 0)) == wage and _one_place(_asked) and _life()._body_actor(v, slot, cid) != null,
		"a wish that fits, promised; F5 and F9 keep it, the terms and the wage, and the post still stands empty", "%s | %s" % [wish0, str(stay0)])

	# ---- FA6 ----
	var a6 := _app(who)
	ValleyCompanionHeart.planted_deaf = true
	h.did(v, slot, String((ValleyCompanionHeart.wish_row(String(w["id"]))["wants"] as Array)[0]).get_slice(":", 0), "bandit")
	var deaf := not h.wish(_cp(), slot).is_empty()
	ValleyCompanionHeart.planted_deaf = false
	var n6 := _life().spoken.size()
	await _grant(String(w["id"]), who)
	var gap6 := int(_cp().heart(slot)["wish_from"]) - _today()
	_gate("FA6", gap6 >= 3 and h.wish(_cp(), slot).is_empty() and _app(who) > a6 and _spoken(n6, who, ["wish_kept"]) != "" and _told(n6, "kept your word"),
		"what was asked is done: the bond rises and they say so", "%s %d -> %d '%s'" % [w["id"], a6, _app(who), _spoken(n6, who, ["wish_kept"])])

	# ---- FA7, FA8 ----
	var p8 := purse()
	var d8 := _today()
	var logs: int = ValleyWarBand.of(v).wage_log.size()
	var forgot := await _a_wish()
	var a7 := _app(String(forgot.get("cid", "")))
	var n7 := _life().spoken.size()
	await _open(String(forgot["cid"]))
	await _press_card("wish_yes")
	await _esc()
	for _d in 4:
		await _next_day(9.0)
	var fell := _app(String(forgot["cid"]))
	var said7 := _spoken(n7, String(forgot["cid"]), ["wish_forgot"])
	var paid := 0
	for r: Dictionary in ValleyWarBand.of(v).wage_log.slice(logs):
		paid += int(r["paid"])
	_gate("FA8", _today() > d8 and paid > 0 and paid % wage == 0 and paid <= wage * (_today() - d8) and p8 - purse() >= paid, "the wage leaves the purse at each dawn",
		"%d coppers in %d days, purse %d -> %d" % [paid, _today() - d8, p8, purse()])
	var refused := await _a_wish()
	var b7 := _app(String(refused.get("cid", "")))
	await _open(String(refused.get("cid", "")))
	await _press_card("wish_no")
	await _esc()
	_gate("FA7", fell == a7 + ValleyFriends.num("wish", "forgot") and said7 != "" and not refused.is_empty() and _app(String(refused["cid"])) == b7 and h.wish(_cp(), slot).is_empty(),
		"a word forgotten lowers the bond, a plain no does not", "%d -> %d '%s'; no: %d -> %d" % [a7, fell, said7, b7, _app(String(refused.get("cid", "")))])

	# ---- FA9 ----
	var op9 := int(dl.store.opinion(dl.person_by_key(_asked), pid))
	var n9 := 0
	for _d in 14:
		if _cp().get_companion(slot, cid).is_empty():
			break
		await _next_day(9.5)
	var eve := _told(n9, "goes home tomorrow")
	var home := false
	for _i in 30:
		if _out(_res().agent(_asked)):
			home = true
			break
		ValleyLawLife.pass_minutes(v, 30)
		await _frames(30)
	_gate("FA9", _cp().get_companion(slot, cid).is_empty() and eve and _told(n9, nm + " goes home. ") and home and ValleyFriends.away_of(v).is_empty()
		and int(dl.store.opinion(dl.person_by_key(_asked), pid)) >= op9, "their days up they go home, are about in the town and think no worse of him", "eve %s, home %s, opinion %d -> %d" % [eve, home, op9, int(dl.store.opinion(dl.person_by_key(_asked), pid))])

	# ---- FA10, FA13a ----
	await _next_day(9.0)
	dl.store.nudge_rel(dl.person_by_key(_asked), pid, maxi(0, 220 - int(dl.store.opinion(dl.person_by_key(_asked), pid))), 0)
	if purse() < 60:
		law().pay(slot, 60)                         # STAGED: the wages have emptied a beginner's purse
	var again := await _talk_to([_asked], 40)
	await _say_row("friends:ask")
	ValleyFriends.planted_no_post = true
	await _say_row("friends:take")
	await _esc()
	await _frames(4)
	var red := _one_place(_asked)
	ValleyFriends.planted_no_post = false
	for _i in 60:                                 # (the plant sent them walking home beside themselves)
		if _one_place(_asked):
			break
		await _frames(20)
	var back := _one_place(_asked)
	var joined := not _cp().get_companion(slot, cid).is_empty()
	await _open(cid)
	await _press_card("dismiss")
	await _frames(40)
	_gate("FA10", again != "" and joined and back and _cp().get_companion(slot, cid).is_empty() and ValleyFriends.away_of(v).is_empty() and _told(n9, "Their post is theirs again"),
		"asked again they come again; sent home on the card, the post is theirs", "%s joined %s, one place %s, in party %s, away %s" % [again, joined, back, not _cp().get_companion(slot, cid).is_empty(), str(ValleyFriends.away_of(v))])

	# ---- FA11, FA13b ----
	await _hour(22.5)
	await _low()

	# ---- FA12 ----
	var from := v.player_actor.global_position
	await _key(&"warband_hold")
	await _frames(20)
	var held := _life()._body_actor(v, slot, THIEF).global_position
	await LJ.walk_to(self, v, from + Vector3(-14.0, 0.0, 0.0), 0.0)
	await _frames(60)
	var stayed := _life()._body_actor(v, slot, THIEF).global_position.distance_to(held)
	var gap := _life()._body_actor(v, slot, THIEF).global_position.distance_to(v.player_actor.global_position)
	await _key(&"warband_follow")
	var near := INF
	for _i in 60:
		await _frames(10)
		near = _life()._body_actor(v, slot, THIEF).global_position.distance_to(v.player_actor.global_position)
		if near < 6.0:
			break
	_gate("FA12", stayed < 3.0 and gap > 8.0 and near < 6.0, "told to hold she stays, told to follow she comes, by the band's keys", "moved %.1f, %.1f m apart, then %.1f" % [stayed, gap, near])
	_gate("FA13", not red and deaf, "planted faults: a forgotten post puts them in two places; an unheard deed leaves the wish open", "one place %s, still open %s" % [red, deaf])


## The next thing asked of him ({} when nobody asked within ten days).
func _a_wish() -> Dictionary:
	_cp().heart(slot, true)["wish_from"] = _today()           # STAGED: the four quiet days between two wishes (FA6 reads them)
	for _d in 10:
		for _i in 12:
			var w := _life().heart.wish(_cp(), slot)
			if not w.is_empty() and not bool(w["yes"]):
				return w.duplicate()
			await _frames(10)
		await _next_day(9.0)
	return {}


## Does what was asked, by its own way in the game.
func _grant(id: String, who: String) -> void:
	match id:
		"purse":
			var st := await _manned_stall(func(_r: Dictionary) -> float: return 1.0)
			await _steal_at(st)
			await _esc()
			await _put_watch_off()
		"bread":
			for _t in 6:
				var st := await _manned_stall(func(_r: Dictionary) -> float: return 1.0)
				var kp: Vector3 = st.front
				for o: Dictionary in st.obs:
					if int(o.id) == int(st.keeper):
						kp = o.pos
				await LJ.walk_to(self, v, st.front + (Vector3(kp.x, st.front.y, kp.z) - st.front) * 0.35, 0.0)
				LJ.face(v, kp)
				await _frames(1)
				await _key(&"interact")
				await _press_card("buy_grain")
				await _esc()
				if v.session.surfaces.goods_of(slot, &"grain") > 0:
					break
			await LJ.walk_to(self, v, ValleyDeeds.GRANARY_POS, 2.0)
			await _key(&"interact")
			await _press_card("deliver")
			await _esc()
		"fire":
			await _hour(20.0)
			await _open(who)
			await _press_card("camp")
			await _frames(30)
		"lesson":
			var sk := ValleyLife.of(v).provider("skills")
			await _hour(10.0)
			await LJ.walk_to(self, v, sk.call(&"trainer_pos", v), 1.4)
			await _key(&"interact")
			for c: String in LJ.card_ids(v):
				if c.begins_with("lesson_") and LJ.press_card(v, c):
					break
			await _frames(4)
			await _esc()
		"road":
			v.session.deeds.bandit_slain(slot, "bandit_skirmisher", v.player_actor.global_position, [])
	await _frames(30)


## Crouched by the key, creeping by the keys, with the band behind him: they go low, and the witness's row counts so.
func _low() -> void:
	await LJ.walk_to(self, v, Vector3(6.0, 0.0, -40.0), 0.0)
	await _frames(200)
	var b := _life()._body_actor(v, slot, THIEF)
	var up := b.crouched
	Input.action_press(&"crouch")
	Input.action_press(&"move_forward")
	var low := false
	var share := 1.0
	for _i in 60:
		await _frames(6)
		low = b.crouched and b.global_position.distance_to(v.player_actor.global_position) < 6.0
		if low:
			share = ValleyStealth.share(v)
			break
	ValleyWarBand.planted_band_upright = true
	await _frames(12)
	var red := ValleyStealth.share(v)
	ValleyWarBand.planted_band_upright = false
	Input.action_release(&"move_forward")
	await _frames(20)
	# The same rule a witness is asked by: somebody ten paces off by night, with the share of him there is to see.
	var at := v.player_actor.global_position
	var row := {"id": 1, "pos": at + Vector3(0.0, 1.5, 12.0), "facing": Vector3(0.0, 0.0, -1.0), "awake": true}
	row["sight"] = share
	var unseen := CrimeWitness.notice_pm(row, at, Callable(), "realistic") == 0
	row["sight"] = red
	var seen := CrimeWitness.notice_pm(row, at, Callable(), "realistic") > 0
	Input.action_release(&"crouch")
	await _frames(30)
	_gate("FA11", not up and low and share < 0.99 and red >= 0.99 and unseen and seen and not b.crouched,
		"crouched, she goes low behind him and a witness is asked for both; upright beside him she would give him away", "share %.2f, upright %.2f" % [share, red])

extends "res://tests/pleas/test_pleas_live.gd"
## Cloud MQ, what people ask of him, when it is the Chronicle that opened it (docs/cloud/mq/GENERATED.md): the world is left alone
## until a situation of the kind opens in the town by itself (only the late cart is robbed by the test, a cart being on the road), then the player ends it in the walked
## valley by the key and a card's buttons.
##   PC1  each kind: the situation is resolved in the Chronicle by his deed (player linked), and its people are the Chronicle's own
##   PC2  a way that leaves the matter itself open (one house backed): his journal is Settled, the notice is gone, the
##        Chronicle's feud goes on without him
##   PC3  a week later somebody has a word for him
##   PC5  a robbery that leaves no cart on the road is not on the board (whatever of the kind was passed over had none)
##   PC6  the wolf den emptied after he took the wolves' notice: his part is kept, and the Chronicle calls the threat ended; an hour
##        before, with the den full, nothing of it
##   PC4  a fight for the road: he wins it, the Chronicle calls the threat ended
##   godot --headless --path game --script res://tests/pleas/test_pleas_chronicle.gd   (exit = failures)

## kind, [variant, steps] by variant, "" for any
const WAYS := {
	"feud": {"": [["a", ""], ["b", ""], ["a", "peace_a"]]},
	"debt": {"": [["a", ""], ["b", "pay"]]},
	"missing_person": {"left": [["k", ""], ["x", "home"]], "hurt": [["k", ""], ["x", "carry"]], "held": [["k", ""], ["h", "ransom"]]},
	"caravan_missing": {"stuck": [["g", ""], ["d", "axle"]], "robbed": [["g", ""], ["h", "toll"]]},
	"threat": {"band": [["w", ""], ["s", "draw"]], "": [["w", ""], ["s", "bait"]]},
}
const MOST_DAYS := 700
## Where a debt is waited for, one world after another until it opens. The Chronicle opens one only in a town under pressure
## (prosperity under 0.75, unrest over 0.15, houses in ruins, or famine: situations.cpp, intent_situation_detect), and then on one day
## in two hundred. The row stood on frontier_colonies 4 alone; its history has moved with the game, and the town he begins
## in there is now well off and quiet on all of 700 days: no debt is right. So the row stands on no single history any more.
## It is red, as it was, when none of these opens one; every world passed over says on how many days its town was under pressure.
const DEBT_WORLDS := [["shattered_provinces", 1, "debt"], ["frontier_colonies", 1, "debt"]]


## Worlds whose Chronicle opens one of the kind in the town within the year (-- find).
func _worlds() -> Array:
	if "find" in OS.get_cmdline_user_args():
		var all: Array = []
		for pr: String in ["shattered_provinces", "old_empire", "frontier_colonies"]:
			for sd in [1, 2, 3, 4, 5, 6]:
				all.append([pr, sd])
		return all
	return [["old_empire", 6, "threat,feud,missing_person,caravan_missing"], ["old_empire", 5, "feud, one house"], ["old_empire", 6, "wolves, the den"]] + DEBT_WORLDS


var _debts := [0, false]                     # the worlds waited in, and whether one of them had a debt


func _have(w: Array) -> bool:
	return w.size() > 2 and String(w[2]) == "debt" and bool(_debts[1])


## Has the town he is in cause for a debt today (the Chronicle's own condition)?
func _pressed() -> bool:
	var home := AwayTown.home_of(v.session)
	for s: Dictionary in v.session.chronicle.call(&"get_settlements"):
		if int(s["id"]) == home:
			return float(s["prosperity"]) < 0.75 or float(s["unrest"]) > 0.15 or int(s["ruined"]) > 0 or bool(s["famine"])
	return false


var _pressed_days := 0


func _open_here(kind: String) -> Dictionary:
	for q: Dictionary in v.session.chronicle.call(&"get_active_situations", AwayTown.home_of(v.session)):
		if String(q.get("kind_token", "")) == kind and not _used.has(int(q["id"])):
			return q
	return {}


var _used := {}


func _wait_for(kind: String) -> Dictionary:
	var ch: Object = v.session.chronicle
	_pressed_days = 0
	for d in MOST_DAYS:
		_pressed_days += int(_pressed())
		if kind == "caravan_missing":
			_rob_a_cart()
		var q := _open_here(kind)
		if not q.is_empty() and kind == "caravan_missing" and not _posted(q):      # no cart is left of it: rightly not on the board (PC5)
			_unposted[int(q["id"])] = ValleyPleas._cart_of(v.session, v.session.quest_director.get_quest("q_%d" % int(q["id"])))
			q = {}
		if not q.is_empty() and int(q.get("days_remaining", 0)) >= 1:
			_used[int(q["id"])] = true
			var m := posmod(int(ch.call(&"get_tick")), 1440)
			await _to_hour(10.0 if m < 570 else (14.0 if m < 830 else 9.0))
			v.session.sync_all()
			vp.sync(v)
			if not _open_here_id(int(q["id"])).is_empty():
				return q
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1440)
	return {}


func _posted(sit: Dictionary) -> bool:
	v.session.sync_all()
	return v.session.quest_board.notices(v.local_slot).any(func(n: Dictionary) -> bool: return String(n["quest_id"]) == "q_%d" % int(sit["id"]))


var _unposted := {}


## Setup: a cart bound for this town is robbed while it is on the road (rare enough by itself: once in ten worlds and 120 days).
func _rob_a_cart() -> void:
	var home := AwayTown.home_of(v.session)
	if v.session.chronicle.call(&"get_active_situations", home).any(func(q: Dictionary) -> bool: return String(q.get("kind_token", "")) == "caravan_missing"):
		return
	for c: Dictionary in v.session.chronicle.call(&"view").call(&"get_active_caravans"):
		if int(c["destination"]) == home and String(c["order_token"]) in ["trade", "return"]:
			v.session.perform_deed(v.local_slot, "raid_caravan", {"caravan_id": int(c["id"]), "advance_days": 0})
			return


func _open_here_id(id: int) -> Dictionary:
	for q: Dictionary in v.session.chronicle.call(&"get_active_situations", AwayTown.home_of(v.session)):
		if int(q["id"]) == id:
			return q
	return {}


func _do(qid: String, steps: Array) -> Array:
	var bad: Array = []
	for st: Array in steps:
		var why := await _speak(qid, String(st[0]))
		if why != "":
			bad.append(why)
			break
		if String(st[1]) == "":
			LJ.press_card(v, "close")
			await process_frame
			continue
		if not LJ.press_card(v, String(st[1])):
			bad.append("no button %s in %s" % [st[1], LJ.card_ids(v)])
			break
		await process_frame
		if vp.fight_id() != "":
			if not await _win(vp.fight_id()):
				bad.append("the fight did not end")
			for _i in 6:
				await process_frame
		LJ.press_card(v, "close")
		await process_frame
	return bad


func _run(only: Array) -> void:
	if "find" in OS.get_cmdline_user_args():         # which day each kind first opens in the town: how _worlds was chosen
		var got := {}
		var ch: Object = v.session.chronicle
		for d in 420:
			for q: Dictionary in ch.call(&"get_active_situations", AwayTown.home_of(v.session)):
				var k := "%s/%d" % [q.get("kind_token", ""), int(q.get("subkind", 0))]
				if not got.has(k):
					got[k] = d
			ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1440)
		print("F %s %d %s" % [v.session.preset_name, v.session.world_seed, got])
		return
	var ended: Array = []
	_used.clear()                                        # another world, the same numbers
	for kind: String in String(only[0]).split(","):
		if not WAYS.has(kind) or (String(only[0]) in ["feud, one house", "wolves, the den"]):
			continue
		var t0 := int(v.session.chronicle.call(&"get_tick"))
		var sit := await _wait_for(kind)
		if kind == "debt":
			_debts = [int(_debts[0]) + 1, not sit.is_empty()]
		if sit.is_empty():
			print("  NONE %s: none opened here in %d days, %d of them under pressure (%s %d)" % [kind, MOST_DAYS, _pressed_days, v.session.preset_name, v.session.world_seed])
			if kind == "debt" and int(_debts[0]) < DEBT_WORLDS.size():
				return
			_ok("PC1", false, kind + ": never opened here")
			continue
		var qid := "q_%d" % int(sit["id"])
		var q := v.session.quest_director.get_quest(qid)
		vp.sync(v)
		var run: Dictionary = _book().get(qid, {})
		var on := v.session.quest_board.notices(v.local_slot).any(func(n: Dictionary) -> bool: return String(n["quest_id"]) == qid)
		if run.is_empty() or not on:
			_ok("PC1", false, kind + ": nobody asks", [q.is_empty(), on])
			continue
		v.session.quest_board.accept(v.local_slot, qid)
		vp.sync(v)
		var ways: Dictionary = WAYS[kind]
		var steps: Array = ways.get(String(run["variant"]), ways.get("", []))
		if String(run["scene"]) == "threat_wolves":
			steps = ways[""]
		var bad := await _do(qid, steps)
		run = _book()[qid]
		var row: Dictionary = {}
		for s: Dictionary in v.session.chronicle.call(&"view").call(&"get_all_situations", AwayTown.home_of(v.session)):
			if int(s["id"]) == int(sit["id"]):
				row = s
		var names: Array = (run["people"] as Dictionary).values().map(func(x: Dictionary) -> String: return String(x["name"]))
		_ok("PC1" if String(run["scene"]) != "threat" else "PC4", bad.is_empty() and String(run["state"]) == "ended" and String(row.get("state_token", "")) == "resolved" and bool(row.get("player_linked", false)),
			"%s, open after %d days: %s" % [run["scene"], (int(v.session.chronicle.call(&"get_tick")) - t0) / 1440, run["end"]], [bad, names, row.get("state_token", ""), row.get("why", []), run["sum"]])
		ended.append(qid)
	if String(only[0]) == "feud, one house":
		var sit2 := await _wait_for("feud")
		var qid2 := "q_%d" % int(sit2.get("id", 0))
		if sit2.is_empty():
			_ok("PC2", false, "no feud")
		else:
			v.session.quest_board.accept(v.local_slot, qid2)
			vp.sync(v)
			var bad2 := await _do(qid2, [["a", "back_a"]])
			v.session.sync_all()
			_ok("PC2", bad2.is_empty() and not _open_here_id(int(sit2["id"])).is_empty() and String(v.session.quest_log.get_entry(v.local_slot, qid2).get("status", "")) == "completed"
				and not v.session.quest_board.notices(v.local_slot).any(func(n: Dictionary) -> bool: return String(n["quest_id"]) == qid2), "one house backed: his part is done, the feud is not",
				[bad2, v.session.quest_log.get_entry(v.local_slot, qid2).get("outcome_note", "")])
			ended.append(qid2)
	if String(only[0]) == "wolves, the den":
		var sit3 := await _wait_for("threat")
		var qid3 := "q_%d" % int(sit3.get("id", 0))
		v.session.quest_board.accept(v.local_slot, qid3)
		vp.sync(v)
		var before := String((_book().get(qid3, {}) as Dictionary).get("state", ""))
		WildPlacesStore.of(v.session).nests[ValleyPleas.DEN_ID] = {"n": 0.0}      # setup: the last wolf is dead (test_wild_places_journey fights there)
		vp.sync(v)
		v.session.sync_all()
		var r3: Dictionary = _book().get(qid3, {})
		var st3 := {}
		for s: Dictionary in v.session.chronicle.call(&"view").call(&"get_all_situations", AwayTown.home_of(v.session)):
			if int(s["id"]) == int(sit3.get("id", 0)):
				st3 = s
		_ok("PC6", before == "asked" and String(r3.get("scene", "")) == "threat_wolves" and String(r3.get("end", "")) == "other" and String(st3.get("state_token", "")) == "resolved" and bool(st3.get("player_linked", false)),
			"the den emptied ends the wolves' notice", [before, r3.get("scene", ""), r3.get("sum", ""), st3.get("state_token", ""), st3.get("why", [])])
		ended.append(qid3)
	if not _unposted.is_empty():                         # (the rule itself: test_pleas_board PN6)
		_ok("PC5", _unposted.values().all(func(c: int) -> bool: return c == 0), "what was not posted had no cart left", _unposted)
	var last_id: String = ended[-1] if not ended.is_empty() else ""
	var said := ""
	for _d in 9:
		await _to_hour(10.0, 1)
		for s: Dictionary in vp.spots(v):
			if bool(s["after"]) and String(s["qid"]) == last_id and said == "":
				if await _speak(last_id, String(s["role"]), true) == "":
					said = String(vp.card_spec(v)["body"])
					LJ.press_card(v, LJ.card_ids(v)[0])
	_ok("PC3", said != "", "%s: a week later" % [only], said)

extends SceneTree
## The lead's order: the notice board and the talk (ValleyQuestBoard.notices, hook_quest) never offer an errand that cannot be
## ended from where the player can go, and the board is not empty on the first evening. Ten seeds, two presets, the country
## closed (docs/cloud/mq/GENERATED.md). No scene: the walked half is test_pleas_live.gd and test_pleas_chronicle.gd.
##   PN1  first evening: never an empty board; at most three rows of the town's own; every row, taken, is led to an end by going
##        from one to the next (PleaBook's own ways, the stalls, the granary, the carters), with two ends at least where people ask
##   PN2  what hook_quest hands out is a row of that board
##   PN3  the same seed draws the same work of the town's; saved and read back it stands; a save with the old `ends_state` loads
##   PN4  the town's own work: a good from the stall, handed in: paid once, in the Chronicle's stock, "completed"
##   PN5  PLANTED: a board that lets everything through, and a town that asks for nothing: both are caught
##   PN6  a robbed caravan of the Chronicle's is posted on the days a cart for the town is on the road, and on no other
##   PN7  a dearth whose notice has run its days: the board says whether there is bread, by the market; no notice against people is
##        closed in words for beasts
##   PN8  whoever asks never has the first name of the one who stands in the way (planted: they had)
##   PN9  every notice is on the card within three days however many hang there, and what he has in hand takes nobody's place (planted:
##        the first five for ever, and the sixth is never read)
##   godot --headless --path game --script res://tests/pleas/test_pleas_board.gd      (about two minutes)

const SEEDS := [1, 2, 3, 7, 11, 13, 21, 34, 42, 55]
const PRESETS := ["old_empire", "shattered_provinces"]
const FIRST_EVENING := 17 * 60
const WORLDS: Array[String] = ["chronicle", "m5"]        # the world's own troubles: ours (ValleyPleas) to lead to an end

## The planted fault of PN5: a town that asks for nothing.
class AsksNothing extends ValleyErrands:
	func open_for(_slot: int, _world_n: int = 0) -> Array:
		return []

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	_first_evenings()
	_planted()
	_late_wagons()
	_dearth_over()
	_namesakes()
	_sixth()
	_ok("PN0", _checks >= 7, "every part ran to its end", _checks)      # a script error ends a part without a word
	print("PLEAS BOARD: %d/%d passed in %d s" % [_checks - _failed, _checks, (Time.get_ticks_msec() - t0) / 1000])
	quit(1 if _failed > 0 else 0)


func _sixth() -> void:
	var s := _world("old_empire", 11)
	if s == null:
		return
	var rows: Array = range(8).map(func(i: int) -> Dictionary: return {"quest_id": "n%d" % i, "accepted": i in [0, 3], "ready": i == 3})
	var res: Array = []
	for planted: bool in [false, true]:
		ValleyQuestBoard.planted_first_five = planted
		var seen := {}
		var first: Array = []
		for d in 3:
			var card := s.quest_board.on_card(0, rows)
			first.append(card.size())
			for n: Dictionary in card:
				seen[n["quest_id"]] = true
			s.chronicle.advance_days(1)
		res.append([seen.size(), seen.has("n0"), first])
	ValleyQuestBoard.planted_first_five = false
	var few := s.quest_board.on_card(0, rows.slice(0, 4)).size()
	_ok("PN9", res == [[7, false, [5, 5, 5]], [5, true, [5, 5, 5]]] and few == 4, "seven of eight are read within three days, the one in his hand stands back; planted, five and never more", [res, few])
	s.release()


## Whoever asks never has the first name of the one who stands in the way; planted, they had.
func _namesakes() -> void:
	var s := _world("old_empire", 11)
	if s == null:
		return
	var be: Object = s.quest_board.density.beat_engine
	var same: Array = []
	var moved: Array = []
	var planted := 0
	for sid in range(1, 301):
		var free: Dictionary = be.drawn_names(sid)
		for k: String in ["s0", "s1"]:
			var giver := String(free[k]) + " of Somewhere"
			if String(be.drawn_names(sid, giver)[k]) == String(free[k]):
				same.append([sid, free[k]])
		if be.drawn_names(sid, "Nobody Else") != free:
			moved.append(sid)
	be.get_script().planted_namesakes = true
	for sid in range(1, 301):
		planted += int(String(be.drawn_names(sid, String(be.drawn_names(sid)["s0"]))["s0"]) == String(be.drawn_names(sid)["s0"]))
	be.get_script().planted_namesakes = false
	_ok("PN8", same.is_empty() and moved.is_empty() and planted == 300, "the asker and the one in the way never share a name, and nobody else's changes", [same.slice(0, 5), moved.slice(0, 5), planted])


func _dearth_over() -> void:
	var s := _world("old_empire", 11)
	if s == null:
		return
	var home := s.active_settlement_id
	var said: Array = []
	for k in 2:
		if k == 1:
			s.perform_deed(0, "burn_granary", {"settlement_id": home, "advance_days": 2, "pct": 95})
		s.quest_board._proclaim({"quest_id": "t_dearth_%d" % k, "situation_kind": "shortage", "settlement_id": home, "settlement_name": "Here", "surfaces": {"title": "Bread"}}, "failed", "chronicle")
		said.append([s.deeds.bread_short(home), String(s.quest_board.proclamations[0]["text"])])
	var words := JSON.stringify((DataRoot.load_json("themes/fantasy/quests/text_kinds.json") as Dictionary)).to_lower()
	_ok("PN7", said[1][0] and said.all(func(x: Array) -> bool: return String(x[1]).contains("as short as it was" if x[0] else "grain to be had")) and not words.contains("the pack's moved on"),
		"a dearth's notice comes down with a word on bread, by the market", said)


func _world(preset: String, seed_v: int) -> ValleySession:
	var s := ValleySession.new()
	var b := s.boot({"seed": seed_v, "preset": preset, "player_slots": [0], "jump_in_year": 5})
	if not bool(b.get("ok", false)):
		_ok("PN0", false, "%s %d boots" % [preset, seed_v], b)
		return null
	s.deeds.join_slot(0)
	s.quest_board.roads_shut = true
	s.deeds.advance_to_hour(FIRST_EVENING / 60)
	return s


## What is wrong with a board, as a player would find: nothing on it, or work he takes and then finds nobody and nothing to end
## it with. Takes every row.
func _faults(s: ValleySession, bd: ValleyQuestBoard, rows: Array) -> Array[String]:
	var out: Array[String] = []
	if rows.is_empty():
		out.append("the board is empty")
	for n: Dictionary in rows:
		if not bool(n["accepted"]) and not bool(bd.accept(0, String(n["quest_id"])).get("ok", false)):
			out.append("%s: cannot be taken" % n["title"])
			continue
		var why := _no_end(s, bd, n)
		if why != "":
			out.append("%s (%s): %s" % [n["title"], n["quest_id"], why])
	return out


## Why a taken row has no end ("" when it has one).
func _no_end(s: ValleySession, bd: ValleyQuestBoard, n: Dictionary) -> String:
	var qid := String(n["quest_id"])
	if String(n["source"]) == "errand":
		var g: Dictionary = bd.errand_book().row(qid.trim_prefix(ValleyErrands.ERRAND_PREFIX))["goal"]
		var sold := String(g["good"]) == "grain" or (ValleyRoadTravel.cfg("stalls")["lines"] as Array).any(func(l: Array) -> bool: return g["good"] in l)
		return "" if sold and int(s.surfaces.market.stock.get(StringName(String(g["good"])), 0)) >= int(g["count"]) else "no stall sells %s" % g["good"]
	if String(n["source"]) == "story":                   # a matter of the town itself (cloud PR, lines/halls.json): taken here, met at its first place
		return "" if String(StoryEngine.of(s).run_of(0, qid.trim_prefix(ValleyQuestBoard.STORY_PREFIX)).get("state", "")) == "active" else "the story was not taken up"
	if not (String(n["source"]) in WORLDS):              # the levy's notice, work below (cloud PR, DB): their ends are their own suites'; here: taken, it is his
		return "" if String(s.quest_log.get_entry(0, qid).get("status", "")) == "active" else "taken, and not in his journal"
	var q := ValleyPleas.quest(s, qid)
	if String(q.get("situation_kind", "")) == "shortage":
		if not q.has("subject_ids"):
			return "no stores stand behind it"
		if bool(n["local"]):
			return ""                                    # the granary's card: give your grain
		return "" if bd.far_wants().any(func(w: Dictionary) -> bool: return int(w["settlement_id"]) == int(n["settlement_id"])) else "the carters take nothing there"
	if int(q.get("settlement_id", 0)) != AwayTown.home_of(s):
		return "it lies in another town"
	var run := PleaBook.new().begin(0, q, ValleyPleas._ctx_of(s, q, 0))
	if run.is_empty():
		return "nobody asks"
	run["state"] = "asked"
	var ends := {}
	_ends_from(run, ends, {})
	return "" if ends.size() >= 2 and not ends.has("lost") else "ends: %s" % [ends.keys()]


## Every end that can be come to from `run`, going to whoever the journal names and to all who stand there; "lost" when the
## journal names nobody who is there.
func _ends_from(run: Dictionary, ends: Dictionary, seen: Dictionary) -> void:
	var key := str(run["marks"])
	if seen.has(key):
		return
	seen[key] = true
	var there := PleaBook.present(run)
	var g := PleaBook.goal(run)
	if g.is_empty() or not (String(g["who"]) in there):
		ends["lost"] = true
	for role: String in there:
		var met: Dictionary = run.duplicate(true)
		PleaBook.mark(met, "met_" + role)
		for w: Dictionary in PleaBook.ways(met, role, 100000):
			if not bool(w["enabled"]):
				continue
			var def := PleaBook.way(met, String(w["id"]))
			var e := String((def.get("fight", {}) as Dictionary).get("won", def.get("end", "")))
			if e != "":
				ends[e] = true
				continue
			var next: Dictionary = met.duplicate(true)
			for m: String in def.get("marks", []):
				PleaBook.mark(next, m)
			_ends_from(next, ends, seen)
		_ends_from(met, ends, seen)


func _first_evenings() -> void:
	var bad: Array[String] = []
	var hooks: Array[String] = []
	var counts := {}
	var kinds := {}
	var own_most := 0
	for preset: String in PRESETS:
		for seed_v: int in SEEDS:
			var s := _world(preset, seed_v)
			if s == null:
				continue
			var bd := s.quest_board
			var rows := bd.notices(0)
			var tag := "%s %d: " % [preset, seed_v]
			var own := rows.filter(func(n: Dictionary) -> bool: return String(n["source"]) == "errand").size()
			own_most = maxi(own_most, own)
			if own > 0 and rows.filter(func(n: Dictionary) -> bool: return String(n["source"]) in WORLDS + ["errand"]).size() > 3:
				bad.append(tag + "the town asks beside three of the world's own")
			for giver: String in ["", "Ser Aldric of Belorgard", "Captain Torwald Reed"]:
				var h := bd.hook_quest(0, 0, giver)
				if h.is_empty() or not rows.any(func(n: Dictionary) -> bool: return n["quest_id"] == h["quest_id"]):
					hooks.append(tag + str(h.get("title", "nothing")))
			var work: Array = bd.errand_book().town_rows().duplicate(true)
			for f: String in _faults(s, bd, rows):
				bad.append(tag + f)
			for n: Dictionary in rows:
				var k := "the town's work" if String(n["source"]) == "errand" else (String(n["source"]) if not (String(n["source"]) in WORLDS) else String(ValleyPleas.quest(s, String(n["quest_id"])).get("situation_kind", "?")))
				kinds[k] = int(kinds.get(k, 0)) + 1
			counts[rows.size()] = int(counts.get(rows.size(), 0)) + 1
			if seed_v == 21 and preset == "old_empire":
				_same_and_saved(s, work)
				_town_errand(s)
			s.release()
	_ok("PN1", bad.is_empty() and own_most <= 3 and own_most > 0, "twenty first evenings: no empty board, every row can be ended", [bad, "rows -> boards", counts, "kinds", kinds, "most of the town's own", own_most])
	_ok("PN2", hooks.is_empty(), "what is handed out in talk stands on the board", hooks)


func _same_and_saved(s: ValleySession, work: Array) -> void:
	var twin := _world("old_empire", 21)
	twin.quest_board.notices(0)
	var same := twin.quest_board.errand_book().town_rows() == work
	var d := ValleyPeopleSave.capture_board(s.quest_board)
	d["ends_state"] = ValleyPeopleSave.encode({"0:q_7": {"at": {"a": ["town", 2]}, "done": ["a"], "mode": ""}})["v"]      # a save of 2026-12-23
	twin.quest_board.town_work = {}
	var err := ValleyPeopleSave.restore_board(twin.quest_board, d)
	_ok("PN3", same and not work.is_empty() and err == "" and twin.quest_board.town_work == s.quest_board.town_work and not twin.quest_board.notices(0).is_empty(),
		"the same seed asks for the same, and a save keeps it", [same, work.map(func(r: Dictionary) -> String: return r["id"]), err])
	twin.release()


## PN4, on a board whose rows are taken: buy at the stall's price, hand in.
func _town_errand(s: ValleySession) -> void:
	var bd := s.quest_board
	var r: Dictionary = bd.errand_book().town_rows()[0]
	var qid := ValleyErrands.quest_id_of(String(r["id"]))
	bd.accept(0, qid)
	var good := StringName(String(r["goal"]["good"]))
	var early := bd.turn_in(0, qid)
	var had := s.surfaces.coin_of(0)
	var stock := _stock(s, String(good))
	for i in int(r["goal"]["count"]):
		s.surfaces.submit(0, &"buy", {source = &"market", good = good, qty = 1})
	s.surfaces.flush()
	var spent := had - s.surfaces.coin_of(0)
	var ready := bd.notices(0).any(func(n: Dictionary) -> bool: return n["quest_id"] == qid and bool(n.get("ready", false)))
	var t := bd.turn_in(0, qid)
	var again := bd.turn_in(0, qid)
	var gain := s.surfaces.coin_of(0) - had
	s.deeds.advance_minutes(2)
	var st := String(s.quest_log.get_entry(0, qid).get("status", ""))
	_ok("PN4", not bool(early["ok"]) and ready and bool(t["ok"]) and not bool(again["ok"]) and st == "completed" and gain > 0 and gain < spent and s.surfaces.goods_of(0, good) == 0 and _stock(s, String(good)) > stock,
		"the town's own work, bought at the stall and handed in", [r["title"], "spent", spent, "gain", gain, "stock", stock, _stock(s, String(good)), st])


func _stock(s: ValleySession, good: String) -> int:
	for g: Dictionary in s.price_board()["goods"]:
		if String(g["theme_id"]) == good:
			return int(g["stock"])
	return -1


func _planted() -> void:
	var s := _world("old_empire", 21)
	var bd := s.quest_board
	PleaBook.planted_nobody = true
	bd.density = null                                    # the director as it was: any kind, in any town
	bd._density_joined.clear()
	bd.ensure_density()
	bd.density.director_bypass = true
	bd.density.try_spawn_situation("siege", s.active_settlement_id)
	var rows := bd.notices(0).filter(func(n: Dictionary) -> bool: return String(n["title"]) != "" and String(n["source"]) == "m5" and not bool(n["accepted"]))
	var f1 := _faults(s, bd, rows)
	PleaBook.planted_nobody = false
	var bare := ValleyQuestBoard.new(s)
	bare.errands = AsksNothing.new(s)
	var f2 := _faults(s, bare, bare.errand_book().open_for(0))
	_ok("PN5", not rows.is_empty() and not f1.is_empty() and f2.has("the board is empty"), "planted: an errand without an end, and an empty board, are both caught", [rows.size(), f1, f2])
	s.release()


func _late_wagons() -> void:
	var s := _world("old_empire", 6)
	var home := AwayTown.home_of(s)
	var q := {"quest_id": "q_1", "situation_kind": "caravan_missing", "settlement_id": home, "subject_ids": [0]}
	var seen := {true: 0, false: 0}
	var wrong: Array = []
	for day in 120:
		var cart: bool = (s.chronicle.call(&"view").call(&"get_active_caravans") as Array).any(func(c: Dictionary) -> bool: return int(c["destination"]) == home and String(c["order_token"]) in ["trade", "return"])
		seen[cart] += 1
		if s.quest_board.doable(q, home) != cart:
			wrong.append(day)
		s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + 1440)
	_ok("PN6", wrong.is_empty() and seen[true] > 0 and seen[false] > 0, "late wagons are asked for only while some can come in", [seen, wrong])
	s.release()

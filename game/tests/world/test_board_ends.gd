extends SceneTree
## The lead's order: the notice board and the talk (ValleyQuestBoard.notices, hook_quest) never offer an errand that cannot
## be ended from where the player can go, and the board is not empty on the first evening. Ten seeds, two presets, the
## country closed (docs/cloud/mq/ENDS.md). No scene: the walked half is test_board_ends_walked.gd.
##   BE1  first evening: never an empty board; at most three rows of the town's own; every row, taken, has an act that waits
##   BE2  what hook_quest hands out is a row of that board
##   BE3  the same seed draws the same work; saved and read back it stands as it was
##   BE4  every kind the Chronicle opens at home, waited for in three worlds, ended by its act: the journal says "completed"
##   BE5  every kind of the beat engine's own that is posted, ended by its act; the kinds with no act are not posted
##   BE6  the town's own work: a good from the stall, handed in: paid once, in the Chronicle's stock, "completed"
##   BE7  planted: a siege nobody can end let through, and a board with nothing on it: both are caught
##   godot --headless --path game --script res://tests/world/test_board_ends.gd      (about two minutes)

const SEEDS := [1, 2, 3, 7, 11, 13, 21, 34, 42, 55]
const PRESETS := ["old_empire", "shattered_provinces"]
const FIRST_EVENING := 17 * 60
const OWN_KINDS := ["feud", "ambition_blocked", "debt", "missing_person", "lost_item", "caravan_missing", "threat"]

## The planted faults of BE7: a board that lets everything through, a town that asks for nothing.
class LetsAll extends ValleyQuestBoard:
	func doable(_q: Dictionary, _sid: int) -> bool:
		return true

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
	print("  first evenings: %d s" % ((Time.get_ticks_msec() - t0) / 1000))
	_chronicle_kinds()
	print("  the Chronicle's kinds: %d s" % ((Time.get_ticks_msec() - t0) / 1000))
	_own_kinds()
	print("BOARD ENDS: %d/%d passed in %d s" % [_checks - _failed, _checks, (Time.get_ticks_msec() - t0) / 1000])
	quit(1 if _failed > 0 else 0)


func _world(preset: String, seed_v: int) -> ValleySession:
	var s := ValleySession.new()
	var b := s.boot({"seed": seed_v, "preset": preset, "player_slots": [0], "jump_in_year": 5})
	if not bool(b.get("ok", false)):
		_ok("BE0", false, "%s %d boots" % [preset, seed_v], b)
		return null
	s.deeds.join_slot(0)
	s.quest_board.roads_shut = true
	s.deeds.advance_to_hour(FIRST_EVENING / 60)
	return s


# ------------------------------------------------------------------ the checker (its own reading, not BoardEnds.ends)

## What is wrong with a board, as a player would find: nothing on it, or work he takes and then finds nobody and nothing to
## end it with. Takes every row.
func _faults(s: ValleySession, bd: ValleyQuestBoard, rows: Array) -> Array[String]:
	var out: Array[String] = []
	if rows.is_empty():
		out.append("the board is empty")
	for n: Dictionary in rows:
		if not bool(n["accepted"]) and not bool(bd.accept(0, String(n["quest_id"])).get("ok", false)):
			out.append("%s: cannot be taken" % n["title"])
			continue
		var why := _no_act(s, bd, n)
		if why != "":
			out.append("%s (%s): %s" % [n["title"], n["quest_id"], why])
	return out


## Why a taken row has no act that ends it ("" when it has one).
func _no_act(s: ValleySession, bd: ValleyQuestBoard, n: Dictionary) -> String:
	var qid := String(n["quest_id"])
	if String(n["source"]) == "errand":
		var g: Dictionary = bd.errand_book().row(qid.trim_prefix(ValleyErrands.ERRAND_PREFIX))["goal"]
		var sold := String(g["good"]) == "grain" or (ValleyRoadTravel.cfg("stalls")["lines"] as Array).any(func(l: Array) -> bool: return g["good"] in l)
		return "" if sold and int(s.surfaces.market.stock.get(StringName(String(g["good"])), 0)) >= int(g["count"]) else "no stall sells %s" % g["good"]
	var q: Dictionary = s.quest_director.get_quest(qid)
	if String(q.get("situation_kind", "")) == "shortage":
		if bool(n["local"]):
			return ""                                    # the granary's card: give your grain
		return "" if bd.far_wants().any(func(w: Dictionary) -> bool: return int(w["settlement_id"]) == int(n["settlement_id"])) else "the carters take nothing there"
	for m: Dictionary in bd.ends_book().open(0):
		if String(m["qid"]) != qid:
			continue
		if m["mode"] == "captain":
			return "" if s.deeds.captain_alive() else "the captain is dead already"
		if m["mode"] == "den":
			return "" if not bd.ends_book().den_cleared() else "the den is empty already"
		return "" if (m["stops"] as Array).any(func(st: Dictionary) -> bool: return (st["choices"] as Array).any(func(c: Dictionary) -> bool: return bool(c["enabled"]))) else "nobody waits for him"
	return "nobody to go to"


func _first_evenings() -> void:
	var bad: Array[String] = []
	var hooks: Array[String] = []
	var counts := {}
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
			if own > 0 and rows.size() - own >= 3:
				bad.append(tag + "the town asks beside three of the world's own")
			for giver: String in ["", "Ser Aldric of Belorgard", "Captain Torwald Reed"]:
				var h := bd.hook_quest(0, 0, giver)
				if h.is_empty() or not rows.any(func(n: Dictionary) -> bool: return n["quest_id"] == h["quest_id"]):
					hooks.append(tag + str(h.get("title", "nothing")))
			var work: Array = bd.errand_book().town_rows().duplicate(true)
			for f: String in _faults(s, bd, rows):
				bad.append(tag + f)
			counts[rows.size()] = int(counts.get(rows.size(), 0)) + 1
			if seed_v == 21 and preset == "old_empire":
				_same_and_saved(s, work)
				_town_errand(s)
	_ok("BE1", bad.is_empty() and own_most <= 3 and own_most > 0, "twenty first evenings: no empty board, every row has an act that ends it", [bad, "rows -> boards", counts, "most of the town's own", own_most])
	_ok("BE2", hooks.is_empty(), "what is handed out in talk stands on the board", hooks)


func _same_and_saved(s: ValleySession, work: Array) -> void:
	var twin := _world("old_empire", 21)
	twin.quest_board.notices(0)
	var same := twin.quest_board.errand_book().town_rows() == work
	var d := ValleyPeopleSave.capture_board(s.quest_board)
	twin.quest_board.town_work = {}
	var err := ValleyPeopleSave.restore_board(twin.quest_board, d)
	_ok("BE3", same and work.size() == 3 and err == "" and twin.quest_board.town_work == s.quest_board.town_work and twin.quest_board.ends_state == s.quest_board.ends_state,
		"the same seed asks for the same, and a save keeps it", [same, work.map(func(r: Dictionary) -> String: return r["id"]), err])


## BE6, on a board whose rows are taken: buy at the stall's price, hand in.
func _town_errand(s: ValleySession) -> void:
	var bd := s.quest_board
	var r: Dictionary = bd.errand_book().town_rows()[0]
	var qid := ValleyErrands.quest_id_of(String(r["id"]))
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
	_ok("BE6", not bool(early["ok"]) and ready and bool(t["ok"]) and not bool(again["ok"]) and st == "completed" and gain > 0 and gain < spent and s.surfaces.goods_of(0, good) == 0 and _stock(s, String(good)) > stock,
		"the town's own work, bought at the stall and handed in", [r["title"], "spent", spent, "gain", gain, "stock", stock, _stock(s, String(good)), st])


func _stock(s: ValleySession, good: String) -> int:
	for g: Dictionary in s.price_board()["goods"]:
		if String(g["theme_id"]) == good:
			return int(g["stock"])
	return -1


# ------------------------------------------------------------------ ending one of each kind

## Ends a taken row by its act, going from stop to stop. Returns the journal's status.
func _end(s: ValleySession, qid: String, kind: String) -> String:
	var bd := s.quest_board
	if kind == "shortage":
		s.deeds.advance_to_hour(11)
		s.deeds.deliver_grain(0, ValleyDeeds.GRANARY_POS, [], int(ValleyDeedConsequences.shortage(s, s.active_settlement_id).get("measures", 0)) + 1, true)
		return String(s.quest_log.get_entry(0, qid).get("status", ""))
	for step in 6:
		var mine := bd.ends_book().open(0).filter(func(m: Dictionary) -> bool: return String(m["qid"]) == qid)
		if mine.is_empty():
			break
		var m: Dictionary = mine[0]
		if m["mode"] == "den":
			WildPlacesStore.of(s).nests[BoardEnds.DEN_ID] = {"n": 0.0}      # setup: the last wolf is dead (test_y_places fights it)
			bd.ends_book().sweep(0)
		elif m["mode"] == "captain":
			s.deeds.bandit_slain(0, ValleyDeeds.CAPTAIN_KEY, Vector3(-42, 0, 172))
			bd.ends_book().sweep(0)
		else:
			var st: Dictionary = (m["stops"] as Array)[0]
			var c: Array = (st["choices"] as Array).filter(func(x: Dictionary) -> bool: return bool(x["enabled"]))
			if c.is_empty():
				st = (m["stops"] as Array)[-1]
				c = (st["choices"] as Array).filter(func(x: Dictionary) -> bool: return bool(x["enabled"]))
			if c.is_empty() or not bool(bd.ends_book().pick(0, qid, String(st["id"]), String(c[0]["id"]), {"won": true}).get("ok", false)):
				return "stuck at %s" % st["id"]
	return String(s.quest_log.get_entry(0, qid).get("status", ""))


func _chronicle_kinds() -> void:
	var done := {}
	for w: Array in [["old_empire", 1, ["feud", "threat"]], ["shattered_provinces", 1, ["debt"]], ["shattered_provinces", 13, ["shortage", "missing_person"]]]:
		var s := _world(String(w[0]), int(w[1]))
		if s == null:
			continue
		var bd := s.quest_board
		var want: Array = w[2]
		if not done.has("caravan_missing"):
			want.append("caravan_missing")
		for day in 110:
			if want.is_empty() or want == ["caravan_missing"] and w[1] != 13:
				break
			s.deeds.advance_days(1)
			if "caravan_missing" in want:
				_rob_a_cart(s)
			for q: Dictionary in s.quest_director.get_quests_by_state("active"):
				var k := String(q["situation_kind"])
				if int(q["settlement_id"]) != s.active_settlement_id or not k in want:
					continue
				var row := bd.notices(0).filter(func(n: Dictionary) -> bool: return n["quest_id"] == q["quest_id"])
				if row.is_empty():
					continue
				var said := String(row[0]["way"]) != "" and String(row[0]["offer"]).contains(String(row[0]["way"]))
				bd.accept(0, String(q["quest_id"]))
				var journal := String(s.quest_log.get_entry(0, String(q["quest_id"])).get("objective", ""))
				var st := _end(s, String(q["quest_id"]), k)
				var world := String((s.chronicle.call(&"view").call(&"situation", int(q["situation_id"])) as Dictionary).get("state_token", ""))
				done[k] = "%s, %s, told %s" % [st, world, said and journal == String(row[0]["way"])]
				want.erase(k)
	var good := done.size() == 6 and done.values().all(func(v: String) -> bool: return v == "completed, resolved, told true")
	_ok("BE4", good, "each kind the Chronicle opens at home is ended by the player's act", done)


## Setup: a cart bound for this town is robbed on the road (rare enough by itself: once in ten worlds and 120 days).
func _rob_a_cart(s: ValleySession) -> void:
	if s.quest_director.get_quests_by_state("active").any(func(q: Dictionary) -> bool: return q["situation_kind"] == "caravan_missing" and int(q["settlement_id"]) == s.active_settlement_id):
		return
	for c: Dictionary in s.chronicle.call(&"view").call(&"get_active_caravans"):
		if int(c["destination"]) == s.active_settlement_id and String(c["order_token"]) in ["trade", "return"]:
			s.perform_deed(0, "raid_caravan", {"caravan_id": int(c["id"]), "advance_days": 0})
			print("  a cart is robbed on day ", int(s.chronicle.call(&"get_tick")) / 1440)
			return


func _own_kinds() -> void:
	var s := _world("old_empire", 21)
	var bd := s.quest_board
	bd.notices(0)
	bd.ensure_density()
	bd._ensure_density_slot(0)
	bd.density.director_bypass = true
	var done := {}
	var kept_off: Array[String] = []
	for k: String in ["feud", "ambition_blocked", "debt", "missing_person", "lost_item", "caravan_missing", "threat", "shortage", "succession", "plot_forming", "heresy", "siege", "fire", "opportunity"]:
		var qid := ""
		for tries in 4:                                  # a threat may be goblins, whom the valley does not hold
			qid = String((bd.density.try_spawn_situation(k, s.active_settlement_id).get("quest", {}) as Dictionary).get("quest_id", ""))
			if bd.notices(0).any(func(n: Dictionary) -> bool: return n["quest_id"] == qid):
				break
		var row := bd.notices(0).filter(func(n: Dictionary) -> bool: return n["quest_id"] == qid)
		if row.is_empty():
			kept_off.append(k)
			continue
		var had := s.surfaces.coin_of(0)
		bd.accept(0, qid)
		var st := _end(s, qid, k)
		done[k] = "%s, %s, %+d" % [st, bd.density.beat_engine.get_quest(qid).get("state", ""), s.surfaces.coin_of(0) - had]
	var good := OWN_KINDS.all(func(k: String) -> bool: return String(done.get(k, "")).begins_with("completed, resolved")) and done.size() == OWN_KINDS.size()
	_ok("BE5", good and kept_off.size() == 7, "each kind of the beat engine's own that is posted is ended by the player's act", [done, "never posted", kept_off])

	# planted: the same world, its sieges let through; and a town that asks for nothing
	var lets := LetsAll.new(s)
	lets.density = bd.density
	lets._density_joined = bd._density_joined
	var let_rows := lets.notices(0).filter(func(n: Dictionary) -> bool: return String(n["source"]) == "m5" and not bool(n["accepted"]))
	var f1 := _faults(s, lets, let_rows)
	var bare := ValleyQuestBoard.new(s)
	bare.roads_shut = true
	bare.errands = AsksNothing.new(s)
	var f2 := _faults(s, bare, bare.notices(0).filter(func(n: Dictionary) -> bool: return not bool(n["accepted"])))
	_ok("BE7", not let_rows.is_empty() and f1.size() == let_rows.size() and f2.has("the board is empty"), "planted: an errand without an end, and an empty board, are both caught", [f1, f2])

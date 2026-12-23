extends SceneTree
## The rule behind the notice board (docs/cloud/mq/BOARD_REACH.md): neither the board nor a giver offers work that cannot be
## ended from where the player can go today. Ten seeds, each begun by the wizard's own clicks, the roads to the other towns
## shut (the country closed, as the game ships), DAYS days each.
##   BR01  the first evening's board has work on it that he can take and end, in every seed
##   BR02  every notice names a way (QuestWays) and every way has a walker here; the giver hands out only such work
##   BR03  WALKED: of every kind of notice met, one a seed is taken from the board and ended by its way, as the player's own
##         deed; the journal has it settled
##   BR04  what the roads shut out is not lost: it is counted here by kind (the table BOARD_REACH.md carries)
##   BR05  no day of all those has a bare board
##   godot --headless --path game --script res://tests/errands/test_board_reach.gd -- [seeds=10] [days=8] [--planted-all] [--planted-bare]
## --planted-all: QuestWays.planted_offer_all, --planted-bare: ValleyQuestBoard.planted_bare (the board before 2026-12-23).
## A new way: add its walker to `_walk`.

const EV := preload("res://tests/errands/evening_lib.gd")
const U := preload("res://people/tests/t_util.gd")
const WALKERS: Array[String] = ["granary", "carter", "walk_cart", "board"]

var s: ValleySession = null
var carts: ValleyCaravanParties = null
var roads := EV.Roads.new()
var roll := 0.0                 # how far the carts have rolled


func _initialize() -> void:
	_run.call_deferred()


func _arg(key: String, dflt: int) -> int:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return int(a.trim_prefix(key + "="))
	return dflt


func _roster() -> Array:
	var out: Array = []
	for i in 3:
		out.append({"id": 101 + i, "type": "cart", "pos": Vector3(60.0 + 40.0 * i, 0.0, -5.0), "s": roll, "road": "east_highroad", "wagon": false,
			"names": ["Tam Weller"], "moving": true, "drawn": false, "hired_s": 0.0})
	return out


func _hours(h: int) -> void:
	for _i in h:
		s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + 60)
		ValleyCarter.of(s).tick()


## Ends the taken notice `n` by its way, with what a player has: grain and goods got (credited here: buying is the stalls' own
## tests), the granary, a cart, the board.
func _walk(n: Dictionary) -> String:
	var qid := String(n["quest_id"])
	var sid := int(n["settlement_id"])
	var carter := ValleyCarter.of(s)
	match String(n["way"]):
		"granary":
			var want := maxi(1, int(ValleyDeedConsequences.shortage(s, sid).get("measures", 1)))
			s.surfaces.credit_goods(0, &"grain", want)
			s.deeds.deliver_grain(0, ValleyDeeds.GRANARY_POS, [], want)
		"carter":
			for _try in 4:
				if String(s.quest_log.get_entry(0, qid).get("status", "")) != "active":
					break
				s.surfaces.credit_goods(0, &"grain", carter.measures_wanted(0, sid))
				var r := carter.send(0, qid)
				if not bool(r["ok"]):
					return String(r["error"])
				(r["run"] as Dictionary)["risk"] = 0       # robbed carts are test_carter's CA10
				_hours(ceili(float(int((r["run"] as Dictionary)["arrive"]) - int((r["run"] as Dictionary)["depart"])) / 60.0) + 1)
		"walk_cart":
			var tid := 0
			for p: Dictionary in carts.parties():
				if int(p["destination"]) == sid:
					tid = int(p["traffic_id"])
			if tid == 0:
				return "no cart for %s among %s" % [n["settlement_name"], str(carts.parties().map(func(p: Dictionary) -> int: return int(p["destination"])))]
			carts.begin_escort(0, tid)
			for _i in 40:
				roll += 4.0
				carts.tick({0: Vector3(carts.get_party(tid)["pos"])})
			_hours(1)
			s.sync_all()
		"board":
			var row := s.quest_board.errand_book().row(qid.trim_prefix(ValleyErrands.ERRAND_PREFIX))
			var g: Dictionary = row["goal"]
			s.surfaces.credit_goods(0, StringName(String(g["good"])), int(g["count"]))
			s.quest_board.turn_in(0, qid)
	return ""


func _run() -> void:
	var u: Object = U.new("board_reach")
	QuestWays.planted_offer_all = "--planted-all" in OS.get_cmdline_user_args()
	ValleyQuestBoard.planted_bare = "--planted-bare" in OS.get_cmdline_user_args()
	var seeds := _arg("seeds", 10)
	var days := _arg("days", 8)
	var bare_first: Array = []
	var bare_days: Array = []
	var no_way := {}
	var walked := {}           # "source kind way" -> times ended
	var stuck: Array = []
	var shut_out := {}
	var given_no_way: Array = []
	for seed_val in range(1, seeds + 1):
		s = await EV.open(self, seed_val)
		if s == null:
			u.check(false, "seed %d begins" % seed_val)
			continue
		s.road_gate = roads.why
		roll = 0.0
		carts = ValleyCaravanParties.new(s, _roster)
		var done := {}
		var seen := {}
		for d in days:
			var rows := s.quest_board.notices(0).filter(func(n: Dictionary) -> bool: return not bool(n["accepted"]))
			if rows.is_empty():
				(bare_first if d == 0 else bare_days).append("seed %d day %d" % [seed_val, d])
			var giver := s.quest_board.hook_quest(0, 0, "Ser Aldric")
			if not giver.is_empty() and not (String(giver.get("way", "")) in WALKERS):
				given_no_way.append("seed %d: %s" % [seed_val, giver["title"]])
			for pair: Array in [["chronicle", s.quest_director.get_quests_by_state("active")], ["m5", s.quest_board.density.beat_engine.get_quests_by_state("active") if s.quest_board.density != null else []]]:
				for q: Dictionary in pair[1]:
					if not seen.has(String(q["quest_id"])):
						seen[String(q["quest_id"])] = true
						var k := "%s %s" % [pair[0], QuestWays.kind_of(q)]
						var t: Array = shut_out.get(k, [0, 0])
						shut_out[k] = [int(t[0]) + 1, int(t[1]) + (0 if String(QuestWays.of_quest(s, 0, q, pair[0])["way"]) != "" else 1)]
			for n: Dictionary in rows:
				var q := s.quest_director.get_quest(String(n["quest_id"]))
				if q.is_empty() and s.quest_board.density != null:
					q = s.quest_board.density.beat_engine.get_quest(String(n["quest_id"]))
				var k := "%s %s %s" % [n["source"], QuestWays.kind_of(q), n["way"]]
				if not (String(n["way"]) in WALKERS):
					no_way[k] = "seed %d: %s (%s)" % [seed_val, n["title"], n["settlement_name"]]
					continue
				if done.has(k):
					continue
				done[k] = true
				var acc := s.quest_board.accept(0, String(n["quest_id"]))
				var err := _walk(n) if bool(acc.get("ok", false)) else str(acc.get("error", ""))
				var e := s.quest_log.get_entry(0, String(n["quest_id"]))
				if String(e.get("status", "")) == "completed" and bool(e.get("player_linked", false)):
					walked[k] = int(walked.get(k, 0)) + 1
				else:
					stuck.append("seed %d %s: %s %s" % [seed_val, k, e.get("status", "not taken"), err])
			_hours(12)
			s.deeds.advance_days(1)
		print("seed %d: walked %s" % [seed_val, str(done.keys())])
	u.check(bare_first.is_empty(), "BR01 the first evening's board has work that can be ended, in all %d seeds" % seeds, bare_first)
	u.check(no_way.is_empty() and given_no_way.is_empty(), "BR02 every notice, and all a giver hands out, has a way from here with the roads shut", [no_way, given_no_way])
	u.check(stuck.is_empty() and walked.size() >= 3, "BR03 one of every kind in every seed, taken from the board and ended by its way", [walked, stuck])
	u.check(bare_days.is_empty(), "BR05 no bare board on any of the %d days" % (seeds * days), bare_days)
	var ks := shut_out.keys()
	ks.sort()
	for k: String in ks:
		print("REACH | %s | posted %d | not offered (no way from here) %d" % [k, shut_out[k][0], shut_out[k][1]])
	u.check(not shut_out.is_empty(), "BR04 what is not offered is counted by kind (above)")
	carts = null
	s = null
	quit(u.finish())

extends SceneTree
## Cloud W, ledger row V114 (docs/WORLD_VITALITY.md S6e): in the town a newcomer begins in, at most half the goods stand at
## an edge of the price band (index <= 0.3 or >= 3.7) on more than half the days of his first year. The Chronicle alone,
## no valley and no player's trade; the world is a hundred years old, as New Journey makes it.
##   PM1  each world holds the band
##   PM2  planted: a town whose every good stands at the ceiling is caught
##   PM_PRESETS=old_empire,dark_age PM_SEEDS=1,2,3 PM_YEARS=100 pick others. Exit code = failures.
##   godot --headless --path game --script res://tests/w_travel/test_w_prices_move.gd
const DAYS := 365
const LO := 0.3
const HI := 3.7

var _failed := 0


func _ok(gate: String, cond: bool, label: String, detail := "") -> void:
	_failed += int(not cond)
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, (" -- " + detail) if detail != "" else ""])


func _env(key: String, usual: String) -> PackedStringArray:
	var e := OS.get_environment(key)
	return (e if e != "" else usual).split(",", false)


func _initialize() -> void:
	_run.call_deferred()


## Days on which more than half of `rows` (a day's price ratios each) stood at an edge.
static func edge_days(rows: Array) -> int:
	var n := 0
	for day: Array in rows:
		n += int(day.filter(func(r: float) -> bool: return r <= LO or r >= HI).size() * 2 > day.size())
	return n


func _run() -> void:
	for preset: String in _env("PM_PRESETS", "old_empire,dark_age"):
		for sd: String in _env("PM_SEEDS", "1,11"):
			var s := ValleySession.new()
			var b := s.boot({"seed": int(sd), "preset": preset, "history_years": int(_env("PM_YEARS", "100")[0]), "player_slots": [0]})
			if not bool(b.get("ok", false)):
				_ok("PM1", false, "%s, seed %s boots" % [preset, sd], str(b).left(200))
				continue
			var town := {"settlement_id": s.active_settlement_id}
			var rows: Array = []
			var stuck := {}
			for _d in DAYS:
				s.chronicle.call(&"advance_days", 1)
				var board := SettlementServices.board_ratios(town, s.chronicle)
				rows.append(board.values())
				for g: String in board:
					if float(board[g]) <= LO or float(board[g]) >= HI:
						stuck[g] = int(stuck.get(g, 0)) + 1
			var n := edge_days(rows)
			_ok("PM1", rows[0].size() >= 8 and n * 2 <= DAYS, "%s, seed %s: %s's prices move" % [preset, sd, s.settlement_name(s.active_settlement_id)], "%d of %d days with more than half the goods at an edge; days at an edge by good %s" % [n, DAYS, stuck])
	var flat: Array = []
	for _d in DAYS:
		flat.append([4.0, 4.0, 4.0, 4.0, 4.0, 0.25, 1.0, 1.0])
	_ok("PM2", edge_days(flat) == DAYS, "planted: a market flat at its ceiling is caught")
	print("W_PRICES_MOVE_SUMMARY: failed=%d" % _failed)
	quit(_failed)

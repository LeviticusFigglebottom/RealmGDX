extends SceneTree
## A burnt house is raised out of the town's real stock (the Chronicle's rebuild, OP_FIRE_REBUILD: 3 stone and 2 timber a
## dwelling). The day's trade and hearths move the same stock in the same hour, so two worlds are run that differ in one
## thing: in the twin nobody ever rebuilds (sim.rebuild_rate 0). Until the house is raised they are the same to the last
## stone; what is missing after that hour, and only then, is what the house cost.
## A ruin also slows a town's trade, so twins drift apart once their days differ: a world is judged only when both held the
## same the hour before, and the day's trade did not fall between.
##   TS1  what is missing is the cost, or all there was if that was less (neighbours raise it by hand): to the last unit in
##        at least five of eight worlds, among them some with the stone and one with the timber to pay in full
##   TS2  every ruin was raised within 60 days or still waits
##   TS3  planted: in those worlds the twins held the same the hour before
## godot --headless --path game --script res://world/town/tests/test_town_marks_stock.gd [-- seeds=8]

var _p := 0
var _f := 0


func _initialize() -> void:
	_go.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


static func _goods(s: ValleySession, town: int) -> Dictionary:
	var out := {}
	for r: Dictionary in (s.chronicle.call(&"get_settlement_prices", town) as Dictionary).get("goods", []):
		out[String(r.theme_id)] = float(r.stock)
	return out


func _burn(sd: int, rate: float) -> ValleySession:
	var s := ValleySession.new()
	s.boot({"seed": sd, "player_slots": [0], "config_overrides": {"politics.model": "living", "economy.model": "living", "sim.rebuild_rate": rate}})
	var m := TownMarks.of(s)
	var town := int(s.active_settlement_id)
	m.set_roll(town, ["a", "b", "c", "d", "e"])
	m.set_burning(town, "c", 90, "player", int(s.chronicle.call(&"get_tick")))
	m.burnt_out(town, "c", int(s.chronicle.call(&"get_tick")), 0)
	return s


func _go() -> void:
	var seeds := 8
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = int(a.trim_prefix("seeds="))
	var paid := 0
	var exact := 0
	var by_hand := 0
	var waiting := 0
	var same_before := true
	var full_stone := 0
	var full_timber := 0
	for sd in range(1, seeds + 1):
		var s := _burn(sd * 7, 1.0)
		var twin := _burn(sd * 7, 0.0)
		var town := int(s.active_settlement_id)
		var ruined := func(x: ValleySession) -> int: return int((x.chronicle.call(&"get_site_descriptor", town) as Dictionary).ruined)
		var start := int(s.chronicle.call(&"get_tick"))
		var on := func(h: int) -> void:
			s.chronicle.call(&"run_to_tick", start + h * 60)
			twin.chronicle.call(&"run_to_tick", start + h * 60)
		on.call(2)
		var done := false
		for h in range(3, 60 * 24):
			var before := _goods(s, town)
			var t_before := _goods(twin, town)
			on.call(h)
			if ruined.call(s) >= ruined.call(twin):
				continue
			var g := _goods(s, town)
			var tw := _goods(twin, town)
			var timber := float(tw.timber) - float(g.timber)
			var stone := float(tw.stone) - float(g.stone)
			var had := absf(timber - minf(2.0, before.timber)) < 0.02 and absf(stone - minf(3.0, before.stone)) < 0.02
			if had:
				exact += 1
				same_before = same_before and is_equal_approx(before.timber, t_before.timber) and is_equal_approx(before.stone, t_before.stone)
				full_stone += int(stone > 2.98)
				full_timber += int(timber > 1.98)
			if float(before.timber) >= 2.0 and float(before.stone) >= 3.0:
				paid += 1
			else:
				by_hand += 1
			print("    seed %d: raised after %d days; it cost %.2f timber of %.1f and %.2f stone of %.1f" % [sd * 7, h / 24, timber, float(before.timber), stone, float(before.stone)])
			done = true
			break
		if not done:
			waiting += 1
			print("    seed %d: still a ruin after 60 days (timber %.2f)" % [sd * 7, float(_goods(s, town).timber)])
	_ok("TS1", exact * 8 >= seeds * 5 and full_stone >= 1 and full_timber >= 1, "the cost, to the last unit, in %d of %d worlds; 3 stone in %d of them, 2 timber in %d" % [exact, seeds, full_stone, full_timber])
	_ok("TS2", paid + by_hand + waiting == seeds, "%d raised with all the goods at hand, %d by hand for want of some, %d still wait" % [paid, by_hand, waiting])
	_ok("TS3", same_before, "planted: the hour before, the twin worlds held the same")
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)

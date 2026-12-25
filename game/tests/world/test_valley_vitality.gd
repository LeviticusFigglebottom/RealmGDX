extends SceneTree
## docs/VISION.md section 2.1 and P6/P10 in the walked town: Belorgard's people (ValleyPeople, the PersonStore the
## valley runs) over 60 days of their own lives, with and without one deed of the player's on day 3.
##   VV1  in a quiet town (no war, siege, famine or fire) moods stay in a living band every noon from day 3: the town's mean mood within [-40, 60], moods spread
##        (standard deviation >= 5), at most a quarter of people at an extreme (|mood| >= 95)
##   VV2  no stall: the town's mean mood moves from one noon to the next on at least a third of the days
##   VV3  memory is bounded and alive: nobody holds more facts than their cap (notables 32, others 12), and people
##        learn new facts over the 60 days (rumours travel)
##   VV4  the player is remembered, in proportion, and a petty grudge fades (owner decision 2026-12-21): a theft on
##        day 3 leaves at least two of its three witnesses colder toward the player on day 60 than in the same town
##        without it (by 30 or more on the permille opinion scale), none hates the player for it (above -500), and
##        each witness's grudge has faded by at least a quarter since day 4
##   VV6  big deeds stay: after a killing on day 3, every witness on day 60 still holds at least half of the
##        opinion they formed on day 4
##   VV5  no blow-up: on day 60 the town's mean mood differs from the town without the theft by at most 15
##   godot --headless --path game --script res://tests/world/test_valley_vitality.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const W := preload("res://people/crime_witness.gd")
const E := preload("res://people/people_enums.gd")
const SEED := 4242
const START := 120 * 1440 + 18 * 60
const DAYS := 60
const CRISIS_FROM := 10   # VV7-VV9: the Chronicle's town is besieged and starving, its realm at war, days 11..25
const CRISIS_TO := 25
const SIEGE_ROW := {"besieged": true, "famine": true, "food_security": 0.15, "unrest": 0.6, "prosperity": 0.3}
const QUIET_ROW := {"food_security": 0.8, "unrest": 0.1, "prosperity": 0.5}


func _initialize() -> void:
	_go.call_deferred()


func _residents(s: Object, player: int) -> Array[int]:
	var out: Array[int] = []
	for id_v: Variant in s.persons.keys():
		var id := int(id_v)
		var p: Dictionary = s.persons[id]
		if id != player and (int(p.flags) & E.P_ALIVE) != 0 and (int(p.flags) & E.P_PLAYER) == 0:
			out.append(id)
	out.sort()
	return out


func _moods(s: Object, ids: Array[int]) -> Array[float]:
	var out: Array[float] = []
	for id in ids:
		out.append(float(int((s.persons[id] as Dictionary).get("mood", 0))))
	return out


static func _mean(a: Array[float]) -> float:
	var t := 0.0
	for x in a:
		t += x
	return t / maxf(1.0, float(a.size()))


static func _sd(a: Array[float]) -> float:
	var m := _mean(a)
	var t := 0.0
	for x in a:
		t += (x - m) * (x - m)
	return sqrt(t / maxf(1.0, float(a.size())))


## Runs one town for DAYS days; with `theft` the player lifts a purse in front of three people on day 3.
## {means, sds, extremes, max_over_cap, facts_start, facts_end, witnesses, opinions_end, mean_end}
func _run(theft: bool, deed_kind := "Theft", magnitude := 0.6, crisis := false) -> Dictionary:
	var s: Object = ValleyPeople.build(SEED, START)
	var player: int = s.player_join(0, "Wynn Ashby", {"location": s.venue})
	var ids := _residents(s, player)
	var wit: Array = [ids[0], ids[1], ids[2]] if ids.size() >= 4 else []
	var victim: int = ids[3] if ids.size() >= 4 else 0
	var out := {"means": [], "sds": [], "extremes": [], "max_over_cap": 0, "witnesses": wit, "op_days": []}
	var facts0 := 0
	for id in ids:
		facts0 += s.info_of(id).size()
	out["facts_start"] = facts0
	for day in DAYS:
		if crisis and day == CRISIS_FROM:
			s.town_pressure = int(TownPressure.from_settlement(SIEGE_ROW, true).value)
		if crisis and day == CRISIS_TO:
			s.town_pressure = int(TownPressure.from_settlement(QUIET_ROW, false).value)
		s.advance_to(START + (day + 1) * 1440 - 6 * 60)   # noon of the next day
		if theft and day == 2 and victim != 0:
			s.submit_deed(W.deed(deed_kind, player, [victim], s.venue, magnitude, wit, 2, [5, 0] if deed_kind == "Theft" else [0, 0], 0, "purse" if deed_kind == "Theft" else ""))
			s.advance_ticks(1)
		var m := _moods(s, ids)
		(out.means as Array).append(_mean(m))
		(out.sds as Array).append(_sd(m))
		var ext := 0
		for x in m:
			if absf(x) >= 95.0:
				ext += 1
		(out.extremes as Array).append(float(ext) / maxf(1.0, float(m.size())))
		var opd: Array = []
		for w in wit:
			opd.append(s.opinion(int(w), player))
		(out.op_days as Array).append(opd)
	var facts1 := 0
	for id in ids:
		var n: int = s.info_of(id).size()
		facts1 += n
		var cap := 32 if (int((s.persons[id] as Dictionary).flags) & E.P_NOTABLE) != 0 else 12
		out.max_over_cap = maxi(int(out.max_over_cap), n - cap)
	out["facts_end"] = facts1
	var ops: Array = []
	for w in wit:
		ops.append(s.opinion(int(w), player))
	out["opinions_end"] = ops
	out["mean_end"] = (out.means as Array)[DAYS - 1]
	return out


func _go() -> void:
	var u = U.new("valley_vitality")
	var a := _run(false)
	var b := _run(true)
	var c := _run(true, "Kill", 1.0)
	var k := _run(false, "Theft", 0.6, true)
	var line := ""
	for d in [CRISIS_FROM - 1, CRISIS_FROM, CRISIS_FROM + 1, CRISIS_FROM + 3, CRISIS_TO - 1, CRISIS_TO, CRISIS_TO + 1, CRISIS_TO + 3, CRISIS_TO + 7, CRISIS_TO + 14, DAYS - 1]:
		line += " d%d %.0f/%.0f" % [d + 1, float(k.means[d]), float(a.means[d])]
	print("  siege mean mood (crisis/quiet):" + line)
	print("  siege sd: d%d %.1f, extremes %.2f" % [CRISIS_TO, float(k.sds[CRISIS_TO - 1]), float(k.extremes[CRISIS_TO - 1])])
	for d in [2, 3, 4, 6, 10, 20, 40, 59]:
		print("  witnesses' opinion of the player (permille), day %d: %s (no theft: %s)" % [d + 1, str(b.op_days[d]), str(a.op_days[d])])
	var band_ok := true
	var worst := ""
	for r: Dictionary in [a, b]:
		for d in range(2, DAYS):
			var m := float(r.means[d])
			var sd := float(r.sds[d])
			var ex := float(r.extremes[d])
			if m < -40.0 or m > 60.0 or sd < 5.0 or ex > 0.25:
				band_ok = false
				worst = "day %d: mean %.1f sd %.1f extreme %.2f" % [d + 1, m, sd, ex]
	u.check(band_ok, "VV1: moods stay in a living band for 60 days, with and without the theft %s" % worst,
		"mean %.1f..%.1f, sd from %.1f" % [(a.means as Array).min(), (a.means as Array).max(), (a.sds as Array).min()])
	var moved := 0
	for d in range(3, DAYS):
		if absf(float(a.means[d]) - float(a.means[d - 1])) >= 0.25:
			moved += 1
	u.check(moved * 3 >= DAYS - 3, "VV2: the town's mood moves on %d of %d days" % [moved, DAYS - 3])
	u.check(int(a.max_over_cap) <= 0 and int(b.max_over_cap) <= 0 and int(a.facts_end) > int(a.facts_start),
		"VV3: memory stays within its caps and people learn (%d facts to %d)" % [int(a.facts_start), int(a.facts_end)])
	var lower := 0
	for i in (b.witnesses as Array).size():
		if int(b.opinions_end[i]) <= int(a.opinions_end[i]) - 30:
			lower += 1
	var worst_op: int = (b.opinions_end as Array).min() if not (b.opinions_end as Array).is_empty() else 0
	var faded := true
	for i in (b.witnesses as Array).size():
		if absi(int(b.opinions_end[i])) * 4 > absi(int(b.op_days[3][i])) * 3:
			faded = false
	u.check((b.witnesses as Array).size() == 3 and lower >= 2 and worst_op > -500 and faded,
		"VV4: two months on, %d of 3 witnesses still think worse of the thief, none hates them, the grudge fades (permille day 4 %s, day 60 %s)" % [lower, str(b.op_days[3]), str(b.opinions_end)])
	u.check(absf(float(b.mean_end) - float(a.mean_end)) <= 15.0,
		"VV5: one theft leaves the town's mood within 15 of the town without it (%.1f vs %.1f)" % [float(b.mean_end), float(a.mean_end)])
	var held := (c.witnesses as Array).size() == 3
	for i in (c.witnesses as Array).size():
		if absi(int(c.opinions_end[i])) * 2 < absi(int(c.op_days[3][i])) or int(c.op_days[3][i]) >= 0:
			held = false
	var deep := true
	for d in range(CRISIS_FROM + 2, CRISIS_TO):
		if float(k.means[d]) > -40.0 or float(k.means[d]) > float(a.means[d]) - 30.0:
			deep = false
	u.check(deep, "VV7: a siege and famine push the town's mood out of the quiet band (below -40 and 30 under the quiet town) within two days and keep it there",
		"day %d: %.1f vs %.1f" % [CRISIS_TO, float(k.means[CRISIS_TO - 1]), float(a.means[CRISIS_TO - 1])])
	var fall := float(k.means[CRISIS_FROM - 1]) - float(k.means[CRISIS_FROM])
	var rise := float(k.means[CRISIS_TO]) - float(k.means[CRISIS_TO - 1])
	var back := absf(float(k.means[DAYS - 1]) - float(a.means[DAYS - 1]))
	var mid := float(a.means[CRISIS_TO + 2]) - float(k.means[CRISIS_TO + 2])
	u.check(fall >= 2.0 * rise and rise > 0.0 and mid >= 10.0 and back <= 10.0,
		"VV8: hard times land fast and lift slowly, then the town recovers: first day %.1f down, first day after %.1f up, still %.1f under three days on, %.1f from the quiet town at day 60" % [fall, rise, mid, back])
	var spread := true
	for d in range(CRISIS_FROM + 2, CRISIS_TO):
		if float(k.sds[d]) < 3.0 or float(k.extremes[d]) > 0.75:
			spread = false
	u.check(spread, "VV9: in the siege people still differ (sd >= 3, at most three in four at the extreme)",
		"day %d: sd %.1f, extreme %.2f" % [CRISIS_TO, float(k.sds[CRISIS_TO - 1]), float(k.extremes[CRISIS_TO - 1])])
	u.check(held, "VV6: a killing is still held two months on (permille day 4 %s, day 60 %s)" % [str(c.op_days[3]), str(c.opinions_end)])
	quit(u.finish())

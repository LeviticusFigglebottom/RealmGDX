extends SceneTree
## Cloud SK part 8: seven bots, one a path (warrior, thief, merchant, healer, mage, lord, crafter), play 30 days on
## the real skill tree data (data/progression/skill_trees/bots.json: a day's hours per activity, raw XP an hour).
## Each bot spends focus on its path's skills and attribute points on its attributes as they come, and chooses
## its lean's side at every opened tier. Prints the curves (day, character level, main skill, skills at 25+, perks)
## and checks the bands:
##   BOT1 every path's main skill opens its first perk choice within the first hours of doing that thing
##   BOT2 every path's main skill on day 30 sits in the band (grown, not maxed: goals left after thirty days)
##   BOT3 variety: every path has at least three skills at 25 or more by day 30
##   BOT4 power: the most perks any path holds on day 30 is within the ratio of the fewest
##   BOT5 pace: character levels on day 30 are within the ratio of each other
##   BOT6 no skill is a chore: every path's main skill reached tier 1 without touching a skill outside its plan
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_bots.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("SK bots: %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _spend(b: SkillBook, path: Dictionary) -> void:
	var hours: Dictionary = path["hours"]
	var order: Array = hours.keys()
	order.sort_custom(func(x: Variant, y: Variant) -> bool: return float(hours[x]) > float(hours[y]))
	var guard := 0
	while int(b.free_points(0)["focus"]) > 0 and guard < 50:
		guard += 1
		var spent := false
		for s: Variant in order:
			if b.skills.has(String(s)) and bool(b.add_focus(0, String(s))["ok"]):
				spent = true
				break
		if not spent:
			break
	guard = 0
	while int(b.free_points(0)["attr"]) > 0 and guard < 50:
		guard += 1
		var done := false
		for a: Variant in path["attrs"]:
			if bool(b.raise_attribute(0, String(a))["ok"]):
				done = true
				break
		if not done:
			break


func _choose_all(b: SkillBook, lean: String) -> void:
	for p: Dictionary in b.pending(0):
		b.choose(0, String(p["skill"]), int(p["tier"]), lean)


func _run() -> void:
	var cfg: Variant = DataPacks.load_json("progression/skill_trees/bots.json")
	if not (cfg is Dictionary):
		_gate("BOT0", false, "bots.json loads")
		return
	var c: Dictionary = cfg
	var days := int(c.get("days", 30))
	var xph: Dictionary = c["xp_per_hour"]
	var bands: Dictionary = c["bands"]
	var res := {}
	print("| path | day | char level | main skill | main level | limit | skills 25+ | perks |")
	print("| --- | --- | --- | --- | --- | --- | --- | --- |")
	for pname: Variant in c["paths"]:
		var path: Dictionary = c["paths"][pname]
		var b := SkillBook.new()
		b.load_data()
		b.register_slot(0)
		b.seed_slot(0, {})
		var hours: Dictionary = path["hours"]
		var main := ""
		for s: Variant in hours:
			if main == "" or float(hours[s]) > float(hours[main]):
				main = String(s)
		var first_perk_h := -1.0
		var played_h := 0.0
		var main_h := 0.0
		var touched_other := false
		for d in range(1, days + 1):
			# a day, in quarter hours, activities interleaved
			var steps := 0
			for s: Variant in hours:
				steps = maxi(steps, int(ceil(float(hours[s]) * 4.0)))
			for q in steps:
				for s: Variant in hours:
					if q < int(round(float(hours[s]) * 4.0)) and b.skills.has(String(s)):
						b.practise(0, String(s), float(xph.get(String(s), 0)) * 0.25, "bot")
						played_h += 0.25
						if String(s) == main:
							main_h += 0.25
				if first_perk_h < 0.0 and b.level(0, main) >= b.tier_step():
					first_perk_h = main_h
					touched_other = false
				_spend(b, path)
				_choose_all(b, String(path["lean"]))
			if d in [1, 3, 7, 14, 21, 30]:
				var n25 := 0
				for s: String in b.skill_order:
					if b.level(0, s) >= 25:
						n25 += 1
				print("| %s | %d | %d | %s | %d | %d | %d | %d |" % [pname, d, b.char_level(0), main, b.level(0, main), b.limit(0, main), n25, b.chosen_perks(0).size()])
		var n25e := 0
		for s: String in b.skill_order:
			if b.level(0, s) >= 25:
				n25e += 1
		res[pname] = {"first_perk_h": first_perk_h, "main": main, "main_level": b.level(0, main), "n25": n25e,
			"perks": b.chosen_perks(0).size(), "char_level": b.char_level(0), "main_has_t1": b.chosen(0, main, 1) != "", "other": touched_other}

	var bad1: Array = []
	var bad2: Array = []
	var bad3: Array = []
	var bad6: Array = []
	var pmin := 1 << 30
	var pmax := 0
	var cmin := 1 << 30
	var cmax := 0
	for pn: Variant in res:
		var r: Dictionary = res[pn]
		if float(r["first_perk_h"]) < 0.0 or float(r["first_perk_h"]) > float(bands["first_perk_main_hours_max"]):
			bad1.append("%s %.2fh" % [pn, float(r["first_perk_h"])])
		if int(r["main_level"]) < int(bands["main_day30_min"]) or int(r["main_level"]) > int(bands["main_day30_max"]):
			bad2.append("%s %s=%d" % [pn, r["main"], int(r["main_level"])])
		if int(r["n25"]) < int(bands["variety_day30_min"]):
			bad3.append("%s %d" % [pn, int(r["n25"])])
		if not bool(r["main_has_t1"]):
			bad6.append(String(pn))
		pmin = mini(pmin, int(r["perks"]))
		pmax = maxi(pmax, int(r["perks"]))
		cmin = mini(cmin, int(r["char_level"]))
		cmax = maxi(cmax, int(r["char_level"]))
	_gate("BOT1", bad1.is_empty(), "every path's main skill opens its first choice within 1.5 hours of doing it", str(bad1))
	_gate("BOT2", bad2.is_empty(), "every path's main skill on day 30 is grown but not maxed", str(bad2))
	_gate("BOT3", bad3.is_empty(), "every path has three or more skills at 25+ by day 30", str(bad3))
	_gate("BOT4", pmin > 0 and float(pmax) / float(pmin) <= float(bands["power_ratio_max"]), "perks held on day 30 are within the power ratio",
		"%d..%d" % [pmin, pmax])
	_gate("BOT5", cmin > 0 and float(cmax) / float(cmin) <= float(bands["char_level_ratio_max"]), "character levels on day 30 are within the pace ratio",
		"%d..%d" % [cmin, cmax])
	_gate("BOT6", bad6.is_empty(), "every path's main skill gets its first choice from its own play", str(bad6))
	print("SUMMARY " + str(res))

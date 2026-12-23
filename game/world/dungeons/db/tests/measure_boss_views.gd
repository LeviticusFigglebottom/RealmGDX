extends SceneTree
## A measure, not a gate: every kind of blow of every boss, met by a parry and by a dodge in first and in third person,
## with the SAME weapons, by the player's own rules (CombatProfiles). For the balance paper: how long is a parry open, how
## long does a dodge protect, and how much of the time a blow is shown is left to see it and answer.
## Three ways: `tp` third person, `fp` first person as it is, `eq` first person protecting as long as third (the proposal:
## put into the resolved tables of this run only, no data changed). The hero stays on the spot when he dodges: only the
## roll's own protection counts, not where it takes him.
##   V|boss|phase|blow|shown s|weapon|way|parry from s|to s|dodge from s|to s|chance parry %|chance dodge %
## And the guard, in three ways: `tp`, `was` first person before its table was read (third person's worth), `fp` as its
## table has it; with a sword and heater shield too (--only_guard=1: nothing else):
##   G|boss|phase|blow|weapon|way|what came of it|health lost %|wind lost %
## The chance: a hand that aims at the middle of the open time and errs by HAND_S (one standard deviation) meets it.
##   BV1 (tp and eq) every blow can be dodged            BV2 every blow a guard holds can be parried
##   BV3 the last moment to answer comes REACT_S or more after it is shown
##   BVF planted: with no window at all it is noticed
## godot --headless --path game --script res://world/dungeons/db/tests/measure_boss_views.gd -- [--part=1/6] [--only=<boss>,..]

const A := preload("res://world/dungeons/db/tests/test_db_boss_answers.gd")
const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const ARMS: Array[String] = ["arming_sword", "rondel_dagger", "great_dane_axe", "ash_spear"]
const WAYS: Array[String] = ["tp", "fp", "eq"]
const HAND_S := 0.05
const STEP := 1.0 / 60.0

var _p := 0
var _f := 0
var _bad := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, label: String, detail := "") -> void:
	_p += int(cond)
	_f += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _arg(n: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.substr(n.length() + 3)
	return ""


## The weapon `arch` in his hand, and his tables as `way` has them.
static func arm(bot: DelveBot, arch: String, way: String, shield := "") -> void:
	for _k in 200:                                # out of whatever he was doing: a table changes only at rest
		bot.hero.command(&"block", {"on": false, "dir": &""})
		bot.hero.tick(STEP)
		if bot.hero.fsm.state == ActionFSM.State.IDLE and bot.hero.fsm.dodge_cd <= 0.0:
			break
	var w: Dictionary = bot.cfg["weapon"]
	w["profile"] = "tp" if way == "tp" else "fp"
	bot.loadout.equip_slot(1, arch, String(w.get("tier", "")), shield)
	bot.loadout.select_slot(1)
	CombatProfiles.reload()
	if way == "eq":
		var t := CombatProfiles.resolve(bot._key(), "tp")
		var f := CombatProfiles.resolve(bot._key(), "fp")       # (the kept row itself: this run's copy, not the file's)
		f["parry_f"] = t["parry_f"]
		f["parry_ms"] = t["parry_ms"]
		(f["dodge"] as Dictionary)["iframes_f"] = (t["dodge"] as Dictionary)["iframes_f"]
		(f["dodge"] as Dictionary)["iframes_ms"] = (t["dodge"] as Dictionary)["iframes_ms"]
	if way == "was":
		var b: Dictionary = CombatProfiles.resolve(bot._key(), "fp")["block"]
		b.merge(CombatProfiles.resolve(bot._key(), "tp")["block"] as Dictionary, true)
		b["arc_cos"] = 0.5
	bot.hero.fsm.tuning_key = ""
	bot._tune()


## From when to when (seconds before the blow lands) `how` answers it: [first, last], [] when never.
static func span(bot: DelveBot, bl: DbBossLive, home: Vector3, spot: Vector3, i: int, sh: Dictionary, how: String, most: float) -> Array:
	var out: Array = []
	var misses := 0
	var lead := 0.5 * A.DT
	while lead <= most + A.DT * 2.0:
		var m := A.meet(bot, bl, home, spot, i, sh, how, lead)
		var good := String(m.result) == "parried" if how == "parry" else (bool(m.hit) and float(m.hp) <= 0.0)
		if good:
			if out.is_empty():
				out = [lead, lead]
			out[0] = lead
			misses = 0
		elif not out.is_empty():
			misses += 1
			if misses >= 2:
				break
		lead += A.DT
	return out


static func chance(s: Array) -> float:
	if s.is_empty():
		return 0.0
	var half := (float(s[0]) - float(s[1]) + A.DT) * 0.5
	var x := half / (HAND_S * sqrt(2.0))            # erf by Abramowitz and Stegun 7.1.26
	var t := 1.0 / (1.0 + 0.3275911 * x)
	return 1.0 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * exp(-x * x)


static func _s(a: Array) -> String:
	return "-|-" if a.is_empty() else "%.3f|%.3f" % [float(a[0]), float(a[1])]


func _note(k: String, what: String) -> void:
	(_bad.get_or_add(k, []) as Array).append(what)


func _run() -> void:
	var cfg := (DelveBotRun.config() as Dictionary).duplicate(true)
	var D: Dictionary = cfg.get("duels", {})
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	var knobs := DungeonRoster.resolve_knobs({})
	var only := _arg("only").split(",", false)
	var part := _arg("part").split("/", false)
	var k := -1
	var done := 0
	var none: Array[String] = []
	var sum := {}
	for def: Dictionary in DbBossBook.data().get("bosses", []):
		if String(def.get("host", "")) != "" or (not only.is_empty() and not only.has(String(def.id))):
			continue
		k += 1
		if part.size() == 2 and k % int(part[1]) != int(part[0]) - 1:
			continue
		var id := String(def.id)
		var plan := Duels.plan_for(def, int((D.get("tiers", {}) as Dictionary).get(id, D.get("tier", 2))), knobs)
		var got: Array = [] if plan.is_empty() else A.set_up(world, plan, Duels.open_level(plan, int(DbBossBook.boss_pack(plan).get("level", 0))), cfg)
		if got.is_empty():
			none.append(id)
			continue
		var bot: DelveBot = got[0]
		var bl: DbBossLive = got[1]
		var home := Vector3(bl.boss_rec().cell)
		var spot := bot.hero.global_position
		for i in (def.phases as Array).size():
			for sh: Dictionary in A.shapes(def, i):
				if String(sh.name) == "gaze":
					continue                              # turned from, in either view alike
				var nm := "%s%s" % [sh.name, " (dark)" if bool(sh.dark) else ""]
				for g: Array in [["arming_sword", "shd.heater"], ["arming_sword", ""], ["rondel_dagger", ""], ["great_dane_axe", ""], ["ash_spear", ""]]:
					for way: String in ["tp", "was", "fp"]:
						arm(bot, String(g[0]), way, String(g[1]))
						var r := A.meet(bot, bl, home, spot, i, sh, "guard", 0.45)
						print("G|%s|%d|%s|%s%s|%s|%s|%.1f|%.1f" % [id, i + 1, nm, g[0], "+shield" if String(g[1]) != "" else "", way, r.result, float(r.hp) * 100.0, float(r.get("wind", 0.0)) * 100.0])
				if _arg("only_guard") != "":
					continue
				for arch: String in ARMS:
					for way: String in WAYS:
						arm(bot, arch, way)
						var st := A.meet(bot, bl, home, spot, i, sh, "stand", 0.0)
						var held := not bool(bl.boss_rec().get("guard_break_blow", false))
						var pa := span(bot, bl, home, spot, i, sh, "parry", bot._parry_s()) if held else []
						var dg := span(bot, bl, home, spot, i, sh, "dodge", bot.hero.fsm.iframes_sec())
						print("V|%s|%d|%s|%.2f|%s|%s|%s|%s|%s|%.0f" % [id, i + 1, nm, float(st.tell), arch, way, _s(pa), _s(dg), ("%.0f" % (chance(pa) * 100.0)) if held else "no guard", chance(dg) * 100.0])
						var at := "%s/%d %s, %s" % [id, i + 1, nm, arch]
						if dg.is_empty():
							_note("BV1" + way, at)
						if held and pa.is_empty():
							_note("BV2" + way, at)
						var last := minf(float(dg[1]) if not dg.is_empty() else INF, float(pa[1]) if not pa.is_empty() else INF)
						if not is_finite(last) or float(st.seen) - last < A.REACT_S:
							_note("BV3" + way, at)
						var row: Array = sum.get_or_add("%s|%s" % [arch, way], [0, 0.0, 0, 0.0])
						row[0] += 1
						row[1] += chance(dg)
						if held:
							row[2] += 1
							row[3] += chance(pa)
		if done == 0:
			arm(bot, "arming_sword", "tp")
			(bot.hero.fsm.tuning["dodge"] as Dictionary)["iframes_ms"] = 0
			var sh0: Dictionary = A.shapes(def, 0)[0]
			_ok(span(bot, bl, home, spot, 0, sh0, "dodge", 0.3).is_empty(), "BVF planted: a dodge that protects for no time is noticed")
		done += 1
		print("  %s done" % id)
		CombatProfiles.reload()
		bot._teardown()
	for key: String in sum:
		var r: Array = sum[key]
		print("S|%s|blows %d|dodge met %.0f %%|parry met %.0f %%" % [key, r[0], float(r[1]) / maxf(1.0, float(r[0])) * 100.0, float(r[3]) / maxf(1.0, float(r[2])) * 100.0])
	_ok(none.is_empty() and done > 0, "BV0 the bosses could be stood before (%d)" % done, str(none))
	for b: String in ["BV1", "BV2", "BV3"]:
		for way: String in WAYS:
			var l: Array = _bad.get(b + way, [])
			if way == "fp":
				print("  as it is in first person, %s: %d not answered %s" % [b, l.size(), str(l)])
			else:
				_ok(l.is_empty(), "%s %s" % [b, way], str(l))
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(0 if _f == 0 else 1)

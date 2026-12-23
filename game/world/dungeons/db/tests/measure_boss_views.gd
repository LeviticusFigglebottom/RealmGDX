extends SceneTree
## A measure, not a gate: every kind of blow of every boss, met by a parry and by a dodge in first and in third person,
## with the SAME weapons, by the player's own rules (CombatProfiles). For the balance paper: how long is a parry open, how
## long does a dodge protect, and how much of the time a blow is shown is left to see it and answer.
## Two ways: `tp` third person, `fp` first person (since 2026-12-23 they protect alike; the numbers of before are in the
## balance paper). The hero stays on the spot when he dodges: only the dodge's own protection counts, not where it takes him.
##   V|boss|phase|blow|shown s|weapon|way|parry from s|to s|dodge from s|to s|chance parry %|chance dodge %
## And what a held guard costs by what it is held with (third person; the views have one rule), shield and steel really in
## his hands, --only_guard=1 for nothing else:
##   G|boss|phase|blow|held with|what came of it|health lost %|wind lost %        GS|held with|blows held|broken|means
## The chance: a hand that aims at the middle of the open time and errs by HAND_S (one standard deviation) meets it.
##   BV1 every blow can be dodged                        BV2 every blow a guard holds can be parried
##   BV3 the last moment to answer comes REACT_S or more after it is shown
##   BV4 first person answers every blow from and to the same moment as third (within a tick)
##   BG1 a bare sword's guard costs more than one with a shield, a bare dagger lets more through than the sword
##   BVF planted: with no window at all, and with first person's old table, it is noticed
## godot --headless --path game --script res://world/dungeons/db/tests/measure_boss_views.gd -- [--part=1/6] [--only=<boss>,..]

const A := preload("res://world/dungeons/db/tests/test_db_boss_answers.gd")
const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const ARMS: Array[String] = ["arming_sword", "rondel_dagger", "great_dane_axe", "ash_spear"]
const WAYS: Array[String] = ["tp", "fp"]
const HELD: Array = [["arming_sword", "shd.heater"], ["arming_sword", ""], ["rondel_dagger", ""]]
const Views := preload("res://combat/tests/test_view_defence.gd")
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
static func arm(bot: DelveBot, arch: String, way: String) -> void:
	for _k in 200:                                # out of whatever he was doing: a table changes only at rest
		bot.hero.command(&"block", {"on": false, "dir": &""})
		bot.hero.tick(STEP)
		if bot.hero.fsm.state == ActionFSM.State.IDLE and bot.hero.fsm.dodge_cd <= 0.0:
			break
	var w: Dictionary = bot.cfg["weapon"]
	w["profile"] = "tp" if way == "tp" else "fp"
	bot.loadout.equip_slot(1, arch, String(w.get("tier", "")), "")
	bot.loadout.select_slot(1)
	CombatProfiles.reload()
	bot.hero.fsm.tuning_key = ""
	bot._tune()


## The steel and the shield themselves in his hands: RigActor.caught_on asks them, not the loadout.
static func in_hands(bot: DelveBot, arch: String, shield: String) -> void:
	bot.hero.weapon = WeaponMeshFactory.build_weapon(arch)
	bot.hero.rig.hold(&"weapon_r", bot.hero.weapon)
	bot.hero.rig.hold(&"weapon_l", WeaponMeshFactory.build_shield_item(shield, WeaponMeshFactory.map_shield_id_to_kind(shield)) if shield != "" else null)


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


## Are [parry, dodge] spans the same but for a tick?
static func alike(x: Array, y: Array) -> bool:
	for k in 2:
		var p: Array = x[k]
		var q: Array = y[k]
		if p.is_empty() != q.is_empty() or (not p.is_empty() and (absf(float(p[0]) - float(q[0])) > A.DT * 1.01 or absf(float(p[1]) - float(q[1])) > A.DT * 1.01)):
			return false
	return true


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
	var cost := {}
	var spans := {}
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
				for g: Array in HELD:
					arm(bot, String(g[0]), "tp")
					in_hands(bot, String(g[0]), String(g[1]))
					var with := "%s%s" % [g[0], " and shield" if String(g[1]) != "" else ", bare"]
					var on := bot.hero.caught_on()
					if String(on.get("id", "")) != (String(g[1]) if String(g[1]) != "" else String(WeaponLoadoutController.ARCHETYPE_DEFAULT_WEAPON_ID[g[0]])):
						_note("BG0", "%s caught on %s" % [with, on.get("id", "")])
					var m := A.meet(bot, bl, home, spot, i, sh, "guard", 0.45)
					print("G|%s|%d|%s|%s|%s|%.1f|%.1f" % [id, i + 1, nm, with, m.result, float(m.hp) * 100.0, float(m.wind) * 100.0])
					var c: Array = cost.get_or_add(with, [0, 0, 0.0, 0.0])
					if String(m.result) == "blocked":
						c[0] += 1
						c[2] += float(m.hp) * 100.0
						c[3] += float(m.wind) * 100.0
					else:
						c[1] += 1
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
						spans[way] = [pa, dg]
						if way == "fp" and not alike(spans.tp, spans.fp):
							_note("BV4", "%s: %s" % [at, str(spans)])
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
			var two: Array = []
			for way: String in WAYS:
				arm(bot, "arming_sword", way)
				if way == "fp":
					(bot.hero.fsm.tuning["dodge"] as Dictionary)["iframes_ms"] = roundi(float(Views.WAS.one_hand_shield[1]) * 1000.0 / 60.0)
				two.append([[], span(bot, bl, home, spot, 0, sh0, "dodge", 0.4)])
			_ok(not alike(two[0], two[1]), "BVF planted: first person's old step is told apart from the roll", str(two))
		done += 1
		print("  %s done" % id)
		CombatProfiles.reload()
		bot._teardown()
	for key: String in sum:
		var r: Array = sum[key]
		print("S|%s|blows %d|dodge met %.0f %%|parry met %.0f %%" % [key, r[0], float(r[1]) / maxf(1.0, float(r[0])) * 100.0, float(r[3]) / maxf(1.0, float(r[2])) * 100.0])
	_ok(none.is_empty() and done > 0, "BV0 the bosses could be stood before (%d)" % done, str(none))
	for with: String in cost:
		var c: Array = cost[with]
		print("GS|%s|%d|%d|health %.1f %%|wind %.1f %%" % [with, c[0], c[1], float(c[2]) / maxf(1.0, c[0]), float(c[3]) / maxf(1.0, c[0])])
	_ok((_bad.get("BG0", []) as Array).is_empty(), "BG0 his guard is held with what is in his hands", str(_bad.get("BG0", [])))
	if cost.size() == 3:
		var mean := func(with: String, k: int) -> float: return float(cost[with][k]) / maxf(1.0, float(cost[with][0]))
		_ok(mean.call("arming_sword, bare", 3) > mean.call("arming_sword and shield", 3) and mean.call("rondel_dagger, bare", 2) > mean.call("arming_sword, bare", 2),
			"BG1 what the guard is held with tells")
	if _arg("only_guard") == "":
		for b: String in ["BV1", "BV2", "BV3"]:
			for way: String in WAYS:
				var l: Array = _bad.get(b + way, [])
				_ok(l.is_empty(), "%s %s" % [b, way], str(l))
		_ok((_bad.get("BV4", []) as Array).is_empty(), "BV4 both views answer alike", str(_bad.get("BV4", [])))
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(0 if _f == 0 else 1)

extends SceneTree
## A measure, not a gate: does the longer dodge of third person save him from a blow that first person would take? Every blow
## of every boss, met by a dodge straight back begun 0.04 to 0.68 s before it lands, once with first person's table and once
## with third's, and this time the dodge carries him (measure_boss_views keeps him on the spot).
##   C|boss|phase|blow|weapon|unhurt fp|unhurt tp|of        leads from which each comes away whole
##   P|boss|phase|shortest time from blow to blow            under 0.78 s only third person could dodge both
##   DC1 first person comes away whole as often as third, within one lead in twenty, for every weapon
##   DCF planted, before the warchief, whose arms are long: the short step first person had (0.9 m) comes away less often
## godot --headless --path game --script res://world/dungeons/db/tests/measure_dodge_carry.gd -- [--part=1/6] [--only=<boss>,..]

const A := preload("res://world/dungeons/db/tests/test_db_boss_answers.gd")
const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const Views := preload("res://world/dungeons/db/tests/measure_boss_views.gd")

var _f := 0
var _p := 0


func _ok(cond: bool, label: String, detail := "") -> void:
	_p += int(cond)
	_f += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _arg(n: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.substr(n.length() + 3)
	return ""


## Of how many leads he comes away whole: [whole, of].
func _whole(bot: DelveBot, bl: DbBossLive, home: Vector3, spot: Vector3, i: int, sh: Dictionary) -> Array:
	var n := 0
	var of := 0
	var lead := 0.04
	while lead <= 0.685:
		var m := A.meet(bot, bl, home, spot, i, sh, "dodge", lead)
		of += 1
		n += int(not bool(m.hit) or float(m.hp) <= 0.0)
		lead += 0.04
	return [n, of]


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
	var sum := {}
	A.carries = true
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
			print("  %s could not be stood before" % id)
			continue
		var bot: DelveBot = got[0]
		var bl: DbBossLive = got[1]
		var home := Vector3(bl.boss_rec().cell)
		var spot := bot.hero.global_position
		for i in (def.phases as Array).size():
			var soon := INF
			for sh: Dictionary in A.shapes(def, i):
				if String(sh.name) == "gaze":
					continue
				Views.arm(bot, "arming_sword", "tp")
				var st := A.meet(bot, bl, home, spot, i, sh, "stand", 0.0)
				soon = minf(soon, float(st.tell) + float(bl.boss_rec().get("recover_s", 0.0)))
				for arch: String in Views.ARMS:
					var n := {}
					for way: String in Views.WAYS:
						Views.arm(bot, arch, way)
						n[way] = _whole(bot, bl, home, spot, i, sh)
						var row: Array = sum.get_or_add("%s|%s" % [arch, way], [0, 0])
						row[0] += int(n[way][0])
						row[1] += int(n[way][1])
					print("C|%s|%d|%s%s|%s|%d|%d|%d" % [id, i + 1, sh.name, " (dark)" if bool(sh.dark) else "", arch, n.fp[0], n.tp[0], n.tp[1]])
			print("P|%s|%d|%.2f" % [id, i + 1, soon])
		if id == "goblin_warchief":
			var sh0: Dictionary = A.shapes(def, 0)[-1]
			Views.arm(bot, "arming_sword", "fp")
			var was := _whole(bot, bl, home, spot, 0, sh0)
			(bot.hero.fsm.tuning["dodge"] as Dictionary)["distance_m"] = 0.9
			var near := _whole(bot, bl, home, spot, 0, sh0)
			_ok(int(near[0]) < int(was[0]), "DCF planted: the step of 0.9 m that first person had comes away less often", "%s, %s" % [was, near])
		done += 1
		print("  %s done" % id)
		CombatProfiles.reload()
		bot._teardown()
	for arch: String in Views.ARMS:
		if not sum.has(arch + "|fp"):
			continue
		var fp: Array = sum[arch + "|fp"]
		var tp: Array = sum[arch + "|tp"]
		print("S|%s|first person whole %.1f %%|third %.1f %%" % [arch, 100.0 * float(fp[0]) / float(fp[1]), 100.0 * float(tp[0]) / float(tp[1])])
		_ok(absf(float(fp[0]) / float(fp[1]) - float(tp[0]) / float(tp[1])) <= 0.05, "DC1 %s: the views come away alike" % arch)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)

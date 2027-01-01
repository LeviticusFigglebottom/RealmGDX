extends "res://world/dungeons/db/tests/test_db_lord_bier.gd"
## Who dies by a lord knows why. Every lord with a blow that goes along the floor, in his own hall:
##   LW1  before that blow falls grit runs out over the floor to the end of its reach: it lies there while he winds up, and nobody is found by
##        the blow who stands outside it
##   LW2  whom it fells is told the stroke and what answers it, in the words the fight has for it
##   LW3  a plain blow into the guard that stroke has just broken: he is told of the stroke; ten seconds later it is no longer the cause
##   LW4  over twenty falls a lord (--falls=N, all lords; 3 without it), whole or half dead, each time he is told something, and mostly by which stroke
##   LP1  planted: no grit, and LW1 is red for every one of them
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_why.gd

const Sluice := preload("res://world/dungeons/db/tests/test_db_lord_sluice.gd")
const LORDS: Array[String] = ["bone_lich", "naga_oracle", "grey_lady", "blight_source", "smuggler_queen"]


func _run() -> void:
	RegionSwitch.play(5)
	var knobs := DungeonRoster.resolve_knobs({})
	_cfg = DelveBotRun.config()
	_world = DelveBotWorld.new()
	root.add_child(_world)
	_world.setup(DelveBotRun.boot(""))
	RegionSwitch.play(5)
	for id: String in LORDS:
		_plan = Duels.plan_for(DbBossBook.def_of(id), 2, knobs) if id != "smuggler_queen" else Sluice.sluice_place("qu")      # (her chain belongs to the hall with quays)
		if _plan.is_empty():
			_ok(false, "%s has a place" % id)
			continue
		_prep = Duels.open_level(_plan, int(DbBossBook.boss_pack(_plan).level))
		var got := _low_blow()
		_ok(bool(got.came) and bool(got.rim) and float(got.far) >= float(got.stood), "LW1 %s, %s: the grit runs %.1f m out, he was found at %.1f m" % [id, got.stroke, got.far, got.stood], str(got))
		_ok(bool(got.fell) and String(got.why) != "" and String(got.why).contains(String(got.tell)) and String(got.why).length() > String(got.tell).length() + 8, "LW2 %s: %s" % [id, got.why], str(got))
		_ok(String(got.tell) != "" and String(got.broke).contains(String(got.tell)) and not String(got.late).contains(String(got.tell)), "LW3 %s: felled into a broken guard he is told of the blow that broke it, later not" % id, str(got))
		DbBossLive.planted_no_rim = true
		var bare := _low_blow()
		DbBossLive.planted_no_rim = false
		_ok(bool(bare.came) and not bool(bare.rim), "LP1 %s, planted: no grit is seen" % id)
	var falls := 3
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--falls="):
			falls = a.get_slice("=", 1).to_int()
		if a.begins_with("--lord="):
			only = a.get_slice("=", 1)
	var dumb: Array = []
	var n := Vector2i.ZERO
	for def: Dictionary in DbBossBook.data().bosses:
		if only != "" and String(def.id) != only or falls == 3 and not String(def.id) in LORDS:
			continue
		_plan = Duels.plan_for(def, 2, knobs)
		if _plan.is_empty():
			print("    %s: no place of his own" % def.id)
			continue
		_prep = Duels.open_level(_plan, int(DbBossBook.boss_pack(_plan).level))
		var by := {}
		var fell := 0
		for i in falls:
			var w := _falls(0.12 + 0.88 * float(i) / float(maxi(falls - 1, 1)))
			if not bool(w.fell):
				continue
			fell += 1
			n += Vector2i(1, int(w.named))
			by[w.by] = int(by.get(w.by, 0)) + 1
			if String(w.why) == "":
				dumb.append("%s by %s" % [def.id, w.by])
		print("    %s: %d falls of %d, by %s" % [def.id, fell, falls, by])
		if fell < falls * 3 / 4:
			dumb.append("%s: he fell only %d times of %d" % [def.id, fell, falls])
	_ok(n.x > 0 and dumb.is_empty(), "LW4 %d falls, each told why; %d by a stroke with its name" % [n.x, n.y], str(dumb))
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(1 if _bad > 0 else 0)


## He stands before the lord with `part` of his health and answers nothing, until he falls.
func _falls(part: float) -> Dictionary:
	var bot := _stand()
	var bl := bot.boss_live()
	if bl.event != null:
		_wakes(bot)
	else:
		bl.best._damage_occupant(bl.boss_rec(), 1.0, "cut", 0, Vector3.FORWARD, 0, "melee")
	var mid := _mid(bot) if bl.event != null else bl.best.world_to_cell(bl._centre_world())
	bl.lessons.why = ""
	bot.hero.vitals.hp = bot.hero.vitals.max_hp * part
	var t := 0.0
	var at := mid
	while t < 120.0 and not bot.hero.is_down():
		t += DT
		if fmod(t, 2.0) < DT:
			at = _before(bot, mid)
		bot.hero.global_position = bl.best.cell_to_world(at)
		bot._tick(DT)
	for _i in 12:
		bot._tick(DT)
	var out := {fell = bot.hero.is_down(), why = bl.lessons.why, by = "nothing", named = false}
	for st: String in (bl.card.tx as Dictionary).get("tells", {}):
		var tell := DbBossBook.line(bl.card, "tells/%s" % st)
		if tell != "" and String(out.why).begins_with(tell):
			out.by = st
			out.named = true
	if not bool(out.named) and String(out.why) != "":
		out.by = "plain" if out.why == DbBossBook.line(bl.card, "plain_felled") else String(out.why).left(40)
	bot._teardown()
	return out


## Where he stands: in the middle; before a lord who keeps to a place of his own (a quay), on the floor beside that.
func _before(bot: DelveBot, mid: Vector3) -> Vector3:
	var bl := bot.boss_live()
	var c: Vector3 = bl.boss_rec().cell
	if Vector2(c.x - mid.x, c.z - mid.z).length() * S < 4.0:
		return mid
	var got := mid
	var bd := INF
	for k: Vector3i in bot._nodes:
		var q := Vector3(bot._nodes[k])
		var d := absf(Vector2(q.x - c.x, q.z - c.z).length() * S - 1.6) + absf(q.y - c.y) * S
		if d < bd and (bl.event == null or bl.event.in_hall(q)):
			bd = d
			got = q
	return got


## He stands before the lord, whole, until such a blow is on him, and falls by it.
func _low_blow() -> Dictionary:
	var bot := _stand()
	var bl := bot.boss_live()
	var out := {came = false, rim = false, far = 0.0, stood = 0.0, fell = false, why = "", tell = "", stroke = "", broke = "", late = ""}
	if bl.event != null:
		_wakes(bot)
	else:
		bl.best._damage_occupant(bl.boss_rec(), 1.0, "cut", 0, Vector3.FORWARD, 0, "melee")
	var mid := _mid(bot) if bl.event != null else bl.best.world_to_cell(bl._centre_world())
	var rec := bl.boss_rec()
	var is_low := [false]
	var st := ""
	var t := 0.0
	var fell := [false]
	var hears := func(info: Dictionary) -> void:
		if String(info.get("attacker_id", "")) == bl.boss_id and is_low[0] and String(info.get("result", "")) in ["downed", "killed"]:
			fell[0] = true
			out.stood = Vector2(bot.hero.global_position.x - bl.best.cell_to_world(rec.cell).x, bot.hero.global_position.z - bl.best.cell_to_world(rec.cell).z).length()
	bl.best.enemy_attack_resolved.connect(hears)
	var at := mid
	while t < 120.0 and not fell[0]:
		t += DT
		if fmod(t, 2.0) < DT:
			at = _before(bot, mid)
		bot.hero.global_position = bl.best.cell_to_world(at)
		if int(t / 15.0) >= bl.fight.phase + 1 and bl.fight.phase < bl.fight.phases().size() - 1 and st == "":
			bl._phases(bl.fight.on_hp([0.6, 0.45, 0.25][mini(bl.fight.phase, 2)]), 0)
		var low := bool(bl._cur.get("low", false)) and float(rec.hold_t) > 0.0
		if low and not bool(bl._cur.get("gaze", false)):
			st = String(bl._cur.stroke) if String(bl._cur.stroke) != "" else String(bl._cur.sig)
			is_low[0] = true
			out.came = true
			out.stroke = st
			if is_instance_valid(bl._low):
				out.rim = true
				out.far = bl._low.radius
		bot.hero.vitals.hp = 1.0 if low else bot.hero.vitals.max_hp
		bot._tick(DT)
	for _i in 20:
		bot._tick(DT)
	bl.best.enemy_attack_resolved.disconnect(hears)
	out.fell = fell[0]
	out.why = bl.lessons.why
	out.tell = DbBossBook.line(bl.card, "tells/%s" % st)
	for late: bool in [false, true]:
		bl.lessons.why = ""
		bl.lessons._now = {}
		bl.lessons._broke = {"st": st, "read": "dodge", "at": bl.best.sim_time - (10.0 if late else 1.0)}
		bl.lessons._blow({"attacker_id": bl.boss_id, "result": "downed"})
		out["late" if late else "broke"] = bl.lessons.why
	bot._teardown()
	return out

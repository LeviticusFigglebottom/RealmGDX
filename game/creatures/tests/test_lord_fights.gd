extends SceneTree
## The lords' own bodies in the dungeons' own boss fight: each stands in the hall his plan gives him, against a hero who
## neither moves nor dies, and strikes until every shape he has has been seen.
##   LF1  he wears his own body there                LF2  every stroke lands while its body is at the landing (the
##        drawn stroke), after a wind-up that was shown whole
##   LF3  the body reaches as far as the blow is allowed to hurt, no more than SLACK short of it or beyond it
##   LF4  the hall holds him: his highest moment under its roof, his widest between its walls
##   LF5  a false stroke ends as the shape the rules say it became
## Planted: a stroke judged 0.3 s off the landing, a reach two metres off, and a roof lower than he is are each named.
## godot --headless --path game --script res://creatures/tests/test_lord_fights.gd [-- --only=<boss id>,...]

const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const DT := 1.0 / 60.0
const SLACK := 0.6
const SECONDS := 150.0

var _passed := 0
var _failed := 0
var _landed: Array = []


func _ok(cond: bool, label: String, detail: String = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


static func on_time(phase: float) -> bool:
	return absf(phase - DungeonBestiary.STRIKE_LANDS) <= 0.12


static func reaches(shown: float, allowed: float) -> bool:
	return absf(shown - allowed) <= SLACK


## {top, wide, ahead}: metres. `ahead`: how far before him anything of him is between a man's shin and his crown.
static func outline(arr: Array, m: CreatureMotion, clip: String, phase: float) -> Dictionary:
	for c: Variant in m.clip_list:
		if String(c.name) == clip:
			m.begin()
			m.add(c, phase)
			m.solve()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var out := {top = 0.0, wide = 0.0, ahead = 0.0, around = 0.0}
	for i in vs.size():
		var p := m.xf[bi[i * 4]] * vs[i]
		out.top = maxf(float(out.top), p.y)
		out.wide = maxf(float(out.wide), absf(p.x))
		if p.y > 0.25 and p.y < 2.0:
			out.around = maxf(float(out.around), Vector2(p.x, p.z).length())
			if absf(p.x) < maxf(0.5, p.z * 0.6):
				out.ahead = maxf(float(out.ahead), p.z)
	return out


func _run() -> void:
	print("== test_lord_fights ==")
	var cfg := DelveBotRun.config()
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	var knobs := DungeonRoster.resolve_knobs({})
	var only: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7).split(",", false)
	var n := 0
	print("| boss | hall m (across x high) | he: top x half width | shape: wind-up s, landings, phase at the landing, shown reach / allowed reach |")
	for def: Dictionary in DbBossBook.data().get("bosses", []):
		var body := String(def.get("body", ""))
		if body == "" or CreatureLibrary.spec_of(body).is_empty() or (not only.is_empty() and not only.has(String(def.id))):
			continue
		n += 1
		_one(world, def, body, cfg, knobs)
	_ok(n >= 9 or not only.is_empty(), "every finished body was fought", str(n))
	_ok(not on_time(DungeonBestiary.STRIKE_LANDS - 0.3), "planted: a stroke off its landing is named")
	_ok(not reaches(4.0, 2.0), "planted: a reach two metres off is named")
	_ok(not held({across_m = 14.0, h_m = 2.5}, 3.6, 2.0), "planted: a roof lower than he is, is named")
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)


static func held(hall: Dictionary, top: float, half: float) -> bool:
	return top + 0.1 <= float(hall.h_m) and half * 2.0 + 2.0 <= float(hall.across_m)


func _one(world: DelveBotWorld, def: Dictionary, body: String, cfg: Dictionary, knobs: Dictionary) -> void:
	var id := String(def.id)
	var plan := Duels.plan_for(def, 2, knobs).duplicate(true)
	if plan.is_empty():
		_ok(false, "%s: a plan has him" % id)
		return
	plan.site_id = "lord_" + id
	world.set_sites([{site_id = plan.site_id, plan = plan, slot = 1}])
	var bot := DelveBot.new(world, String(plan.site_id), "duel", cfg.duplicate(true), {}, 7)
	bot._spawn_hero()
	var lv := int(DbBossBook.boss_pack(plan).get("level", 0))
	var pr := Duels.open_level(plan, lv)
	world.site_dungeons._pending[1] = {lv: {level = lv, task = -1, out = [pr], slain = [], steps = null, ctx = {}, ready = false}}
	if world.mount(1, lv) == null:
		_ok(false, "%s: his level stands" % id)
		bot._teardown()
		return
	bot.level = lv
	bot.doors_open = true
	bot.mem[lv] = {visited = {}, peeked = {}, used = {}, searched = {}, spotted = {}, read = {}, dead_ends = {}}
	bot._hook_best()
	var bl := bot.boss_live()
	if bl == null or bl.boss_rec().is_empty():
		_ok(false, "%s: he is there" % id)
		bot._teardown()
		return
	var rec := bl.boss_rec()
	var best := bl.best
	var figure := String(rec.figure)
	if figure != body and String(def.get("body_style", "")) != "":
		print("     %s stands in %s here: this hall is not laid out for his own body (%s)" % [id, figure, String(def.body_style)])
	else:
		_ok(figure == body, "%s: LF1 he wears his own body" % id, "%s, %s" % [String(rec.species), figure])
	if figure != body:
		bot._teardown()
		return
	var sp := CreatureLibrary.spec_of(body)
	var m := CreatureMotion.new(sp)
	var arr: Array = CreatureMesh.new(sp).arrays({})
	var k := float(rec.size_k)
	# his extremes in what he does in a fight
	var top := 0.0
	var half := 0.0
	for c: String in ["stand", "walk", "rear", "strike", "rear2", "strike2", "blow", "feint", "gaze", "breath", "reel", "signature", "dead"]:
		if not (sp.clips as Dictionary).has(c):
			continue
		for i in 9:
			var o := outline(arr, m, c, i / 8.0)
			top = maxf(top, float(o.top) * k)
			half = maxf(half, float(o.wide) * k)
	var hall: Dictionary = bl.arena_check
	_ok(held(hall, top, half), "%s: LF4 his hall holds him" % id, "%.1f x %.1f m; he %.2f high, %.2f to a side (size %.2f)%s" % [float(hall.across_m), float(hall.h_m), top, half, k,
		"" if String(hall.why) == "" else ", " + String(hall.why)])
	# the hero stands before him, whole at every step
	bl.met = true
	_landed.clear()
	best.enemy_attack_resolved.connect(func(e: Dictionary) -> void:
		if String(e.get("attacker_id", rec.id)) == String(rec.id):
			_landed.append(e))
	var seen := {}
	var clock := 0.0
	var shown_from := -1.0
	var last := ["stand", 0.0]
	var last_tell := ""
	var whole := 0.0
	var turned := false
	var shift := 0
	var here := best.cell_to_world(rec.cell)
	var fronts: Array[Vector3] = []
	for a in 8:
		var w := here + Vector3(sin(a * TAU / 8.0), 0.0, cos(a * TAU / 8.0)) * (float(rec.radius) + 1.4)
		if not best.wall_between(best.world_to_cell(w), Vector3(rec.cell)):
			fronts.append(w)
	if fronts.is_empty():
		_ok(false, "%s: there is room to stand before him" % id)
		bot._teardown()
		return
	bot.hero.global_position = fronts[0]
	bot._dirty = true
	bot._refresh()
	var phases := (def.phases as Array).size()
	while clock < SECONDS:
		clock += DT
		bot.hero.vitals.hp = bot.hero.vitals.max_hp
		bot.hero.vitals.stamina = bot.hero.vitals.max_stamina
		(rec.ai as MonsterAI).hp = maxf((rec.ai as MonsterAI).hp, 50.0)
		var want := mini(phases - 1, int(clock / (SECONDS / phases)))
		if want > bl.fight.phase and float(rec.hold_t) <= 0.0:            # his next phase: brought there by his health
			var ai: MonsterAI = rec.ai
			ai.hp = ai.max_hp * (float((def.phases[want] as Dictionary).at) - 0.02)
			bl.on_hit({target_id = bl.boss_id, slot = 0, hp = ai.hp, defeated = false})
		var was := float(rec.hold_t)
		_landed.clear()
		bot._tick(DT)
		var hold := float(rec.hold_t)
		if hold > 0.0 and hold < 50.0:
			if was <= 0.0:
				shown_from = clock
				turned = float(rec.get("turns_s", 0.0)) > 0.0
			whole = clock - shown_from + hold
			var w := best._cur_windup(rec)
			var clip := "rear"
			var phase := clampf((w - hold) / maxf(w - OccupantBody.STRIKE_S, 0.05), 0.0, 1.0)
			if hold <= OccupantBody.STRIKE_S:
				clip = "strike"
				phase = DungeonBestiary.STRIKE_LANDS * (1.0 - hold / OccupantBody.STRIKE_S)
			last = LordShow.stroke(sp, String(rec.get("tell", "")), float(rec.get("turns_s", 0.0)), clip, phase, hold, w, OccupantBody.STRIKE_S)
			last_tell = String(rec.get("tell", ""))
		for e: Dictionary in _landed:
			var key := ("false>" if turned else "") + (last_tell if last_tell != "" else "plain")
			var row: Dictionary = seen.get_or_add(key, {n = 0, whole = 0.0, clip = "", phase = 0.0, reach = 0.0, res = {}, ahead = 0.0})
			row.n = int(row.n) + 1
			row.whole = whole
			row.clip = String(last[0])
			row.phase = float(last[1])
			row.res[String(e.get("result", ""))] = int(row.res.get(String(e.get("result", "")), 0)) + 1
			row.reach = float(rec.reach_m) + float(rec.get("blow_reach_add_m", 0.0)) + best._girth(rec, bot.hero.global_position) + DungeonBestiary.PLAYER_RADIUS_M + 0.35
			shift += 1
			if shift % 3 == 0:
				bot.hero.global_position = fronts[(shift / 3) % fronts.size()]       # he has to turn after him now and then
				bot._dirty = true
	var lines: Array[String] = []
	var late: Array[String] = []
	var off: Array[String] = []
	var wrong: Array[String] = []
	for key: String in seen:
		var row: Dictionary = seen[key]
		var at := DungeonBestiary.STRIKE_LANDS
		var clip := String(row.clip)
		if clip == "blow":
			at = 0.5 + at * 0.5
		if clip == "gaze" or key.ends_with("gaze"):
			lines.append("%s %s: %.2f s, %d, at %.2f" % [key, clip, float(row.whole), int(row.n), float(row.phase)])
			continue
		var o := {}
		for s: float in [-0.06, 0.0, 0.06]:
			var q := outline(arr, m, clip, at + s)
			if o.is_empty() or float(q.ahead) > float(o.ahead):
				o = q
		# drawn, he steps in by up to STEP_MAX_M where the gap asks for it
		var shown := (maxf(float(o.ahead), float(o.around)) if key.ends_with("sweep") else float(o.ahead)) * k + 0.2
		lines.append("%s %s: %.2f s, %d %s, at %.2f, %.1f / %.1f m" % [key, clip, float(row.whole), int(row.n), str(row.res), float(row.phase), shown, float(row.reach)])
		var phase := float(row.phase) if clip != "blow" else (float(row.phase) - 0.5) * 2.0
		if clip != "feint" and not on_time(phase):
			late.append("%s %.2f" % [key, phase])
		if not reaches(shown, float(row.reach)):
			off.append("%s shown %.1f allowed %.1f" % [key, shown, float(row.reach)])
		if key.begins_with("false>"):
			var ends := String((sp.get("feint", {}) as Dictionary).get("hit", "feint"))
			var into := key.get_slice(">", 1)
			if ends != "feint" and ends != ("strike2" if into == "sweep" else "strike"):
				wrong.append("%s ends in %s" % [key, ends])
	print("| %s | %.1f x %.1f | %.2f x %.2f | %s |" % [id, float(hall.across_m), float(hall.h_m), top, half, "; ".join(PackedStringArray(lines))])
	_ok(seen.size() >= 2, "%s: LF2 he strikes, in more than one shape" % id, str(seen.keys()))
	_ok(late.is_empty(), "%s: LF2 each blow lands when the drawn stroke does" % id, str(late))
	_ok(off.is_empty(), "%s: LF3 the drawn stroke reaches as far as the blow hurts" % id, str(off))
	_ok(wrong.is_empty(), "%s: LF5 a false stroke ends as the rules have it" % id, str(wrong))
	bot._teardown()

extends SceneTree
## A lord's hall is heard where it happens, and says before a stone falls that it will (DbBossLive.tells, grit_runs).
##   LS1  a roof: each stone's grit runs from its shadow on, over the place where it will fall, louder and louder, until it falls, and then the fall
##   LS2  the same for the single stones of a room and those he throws; the fight over, no grit runs on
##   LS3  a blow that does nothing (owed move, ward, the turning of his face): one sound of its own, no wound, no shield, no parry, no cry
##   LS4  the pillar: he runs into it, it cracks, it goes, each at the pillar; then he stands stunned; torn out it grates first
##   LS5  the dragon: pushes off, beats its wings, and its feet are heard as they touch; any great leaper by its figure's data
##   LS6  grit and fall are told apart by where they lie: nothing of the grit worth hearing under 400 Hz (tools/audio_synth/tests/test_lord_hall_sounds.py)
## Planted: a fall without its warning, grit at the wrong place, a refused blow told as before, a leap of a body that cannot fly.
##   godot --headless --path game --script res://audio/tests/test_lord_sounds.gd

const SLOT := 1
const Troll := preload("res://world/dungeons/db/tests/test_db_lord_event.gd")
const Roost := preload("res://world/dungeons/db/tests/test_db_lord_roost.gd")


class Scene extends Node3D:
	var audio_bridge: WorldAudioBridge = null
	var player_actor: Node3D = null
	var _hitstop_t := 0.0


var _pass := 0
var _fail := 0
var _s: Scene = null
var _bank: SoundBank = null
var _world: DelveBotWorld = null
var _vs: ValleySession = null
var _hero: RigActor = null
var _n := 0


func _ok(id: String, cond: bool, what: String, got := "") -> void:
	print("  [%s] %s %s%s" % ["PASS" if cond else "FAIL", id, what, "" if got == "" else " -- " + got])
	_pass += int(cond)
	_fail += int(not cond)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(600.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _run() -> void:
	_s = Scene.new()
	root.add_child(_s)
	_bank = SoundBank.new()
	_s.add_child(_bank)
	_bank.setup()
	for m: String in ["moment_sounds", "creature_sounds", "deed_sounds"]:
		_bank.add_manifest("res://audio/%s.json" % m)
	var br := WorldAudioBridge.new()
	br.auto_tick = false
	_s.add_child(br)
	br.setup(_bank, null, 0, 7)
	_s.audio_bridge = br
	_vs = DelveBotRun.boot("")
	_world = DelveBotWorld.new()
	_s.add_child(_world)
	_world.setup(_vs)
	var hall := Troll.troll_place("ls")
	var nest := Roost.roost_place("ls")
	_ok("LS", not hall.is_empty() and not nest.is_empty(), "a hall for the troll, a roost for the dragon")
	if _fail == 0:
		_roof(hall)
		_stones(hall)
		_unhurt(hall)
		_pillar(hall)
		_dragon(nest)
		_leapers()
	_world.release()
	_s.remove_child(_world)
	_world.free()
	_vs.release()
	print("SUMMARY: %d passed, %d failed" % [_pass, _fail])
	br.detach_all()
	_s.queue_free()
	for i in 3:
		await process_frame
	quit(1 if _fail else 0)


# ------------------------------------------------------------------ the hall

func _mount(plan: Dictionary) -> DbBossLive:
	_n += 1
	plan.site_id = "ls_%d" % _n
	_world.set_sites([{site_id = plan.site_id, plan = plan, slot = SLOT}])
	_world.site_dungeons.unmount(SLOT)
	_world.mount(SLOT, int(plan.mission.boss.level))
	if _hero == null:
		var bot := DelveBot.new(_world, String(plan.site_id), "steady", DelveBotRun.config(), {}, 7)
		bot._spawn_hero()
		_hero = bot.hero
		_hero.process_mode = Node.PROCESS_MODE_DISABLED
	_hero.vitals.hp = _hero.vitals.max_hp
	return _world.site_dungeons.state(SLOT).get("boss") as DbBossLive


func _begun(plan: Dictionary) -> DbBossLive:
	var bl := _mount(plan)
	bl.engaged = true
	bl.event._free()
	bl.event._next_charge = 1.0e9
	bl.boss_rec().awake = true
	bl.boss_rec()["db_seated"] = true
	_hero.global_position = bl._centre_world()
	bl.best.tick_combat(1.0 / 30.0, [{slot = 0, actor = _hero, untouchable = false, gait = "walk"}])
	_s.audio_bridge.clear_event_log()
	return bl


func _tick(bl: DbBossLive, secs: float, each := Callable()) -> void:
	for i in int(secs * 30.0):
		_hero.vitals.hp = _hero.vitals.max_hp
		bl.best.tick_combat(1.0 / 30.0, [{slot = 0, actor = _hero, untouchable = false, gait = "walk"}])
		bl.step()
		if each.is_valid() and bool(each.call()):
			return


func _grit(bl: DbBossLive) -> Array:
	return bl.get_children().filter(func(n: Node) -> bool: return n is LoopVoice and (n as LoopVoice).cue == &"roof_grit" and not (n as LoopVoice)._goes)


func _cues() -> Array:
	return _s.audio_bridge.event_log().map(func(r: Dictionary) -> String: return String(r.get("cue", r.get("category", ""))))


func _at(cue: String) -> Vector3:
	for r: Dictionary in _s.audio_bridge.event_log():
		if String(r.get("cue", "")) == cue:
			return r["pos"]
	return Vector3.INF


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length() if a.is_finite() and b.is_finite() else INF


## What is wrong with a warning ("" nothing): `rows` = [[s, places of the grit, its dB]], it began at `t0`, `fell` s, over `where`.
static func _warning_wrong(rows: Array, t0: float, fell: float, where: Vector3) -> String:
	if fell < 0.0:
		return "nothing fell"
	var before := rows.filter(func(r: Array) -> bool: return float(r[0]) < fell - 0.001)
	if before.is_empty() or float(before[0][0]) - t0 > 0.05:
		return "it falls without a sign"
	for r: Array in before:
		if (r[1] as Array).is_empty():
			return "silent %.2f s before the fall" % (fell - float(r[0]))
		if not (r[1] as Array).any(func(p: Vector3) -> bool: return _flat(p, where) < 0.3):
			return "the grit is not where it falls"
	if float(before[-1][2]) < float(before[0][2]) + 3.0:
		return "it comes no nearer"
	if rows.any(func(r: Array) -> bool: return float(r[0]) > fell + 0.001 and not (r[1] as Array).is_empty()):
		return "it runs on after the fall"
	return ""


## The roof comes as single stones since 30 December (LordEvent._stones_of): each has its own grit over its own place, from its shadow on.
func _roof(plan: Dictionary) -> void:
	var bl := _begun(plan)
	var ev := bl.event
	ev._stuns(bl.boss_rec())
	_s.audio_bridge.clear_event_log()
	var rec := bl.boss_rec()
	bl.engaged = true
	ev._break(rec, "p3", "stroke")
	ev._break(rec, "p3", "stroke")
	var stones: Array = ev.pieces.falls.duplicate()      # (the same rows the hall keeps: what puts a stone off is seen in them)
	var spots: Array = stones.map(func(f: Dictionary) -> Vector3: return ev.pieces._spot(f.roof as Array))
	var t0 := bl.best.sim_time
	var rows: Array = []                                  # [s, [[place, dB] of each grit]]
	var landed: Array = []                                # [s, cue, place]
	_s.audio_bridge.clear_event_log()
	_tick(bl, 12.0, func() -> bool:
		for r: Dictionary in _s.audio_bridge.event_log():
			if String(r.get("cue", "")) in ["gallery_fall", "spell_earth_impact"]:
				landed.append([bl.best.sim_time, String(r.cue), r["pos"]])
		_s.audio_bridge.clear_event_log()
		rows.append([bl.best.sim_time, _grit(bl).map(func(v: LoopVoice) -> Array: return [v.global_position, v.db])])
		return ev.pieces.falls.is_empty() and rows.size() > 30 and bl.best.sim_time > float((stones[-1] as Dictionary).at) + 0.5)
	var wrong: Array = []
	for i in stones.size():
		var f: Dictionary = stones[i]
		wrong.append(_stone_wrong(rows, landed, maxf(float(f.from), t0), float(f.at), spots[i], bool(f.heap)))
	_ok("LS1", stones.size() >= 4 and wrong.all(func(w: String) -> bool: return w == ""), "each stone of a roof: grit over its own place from its shadow on, louder and louder, and then its fall, there", "%d stones, %s" % [stones.size(), wrong])
	_ok("LS1", landed.size() == stones.size() and landed.filter(func(l: Array) -> bool: return l[1] == "gallery_fall").size() == 1, "one of them is the great fall, and none is heard twice", str(landed.map(func(l: Array) -> String: return "%.1f %s" % [float(l[0]) - t0, l[1]])))
	var most := 0
	for r: Array in rows:
		most = maxi(most, (r[1] as Array).size())
	_ok("LS1", most <= 5, "at most five places run at once", str(most))
	var last: Dictionary = stones[-1]
	var none := rows.map(func(r: Array) -> Array: return [r[0], []])
	_ok("LS1", _stone_wrong(none, landed, float(last.from), float(last.at), spots[-1], bool(last.heap)) == "it falls without a sign"
		and _stone_wrong(rows, landed, float(last.from), float(last.at), spots[-1] + Vector3(0, 0, 1.0), bool(last.heap)) == "it falls without a sign"
		and _stone_wrong(rows, [], float(last.from), float(last.at), spots[-1], bool(last.heap)) == "its fall is not heard there", "planted: a stone without its sign, grit in another place and a fall nobody hears are found")


## What is wrong with one stone's sign ("" nothing): shadow from `from`, on the floor at `at`, over `where`.
static func _stone_wrong(rows: Array, landed: Array, from: float, at: float, where: Vector3, heap: bool) -> String:
	var heard: Array = []                                 # [s, dB] where grit runs over it
	for r: Array in rows:
		for g: Array in r[1]:
			if _flat(g[0], where) < 0.3:
				heard.append([r[0], g[1]])
				break
	var before := heard.filter(func(h: Array) -> bool: return float(h[0]) < at - 0.001)
	if before.is_empty() or float(before[0][0]) - from > 0.08:
		return "it falls without a sign"
	if before.size() < int((at - from) * 30.0) - 2:
		return "silent for a while before the fall"
	if float(before[-1][1]) < float(before[0][1]) + 2.5:
		return "it comes no nearer"
	if heard.any(func(h: Array) -> bool: return float(h[0]) > at + 0.08):
		return "it runs on after the fall"
	if not landed.any(func(l: Array) -> bool: return absf(float(l[0]) - at) < 0.08 and l[1] == ("gallery_fall" if heap else "spell_earth_impact") and _flat(l[2], where) < 0.3):
		return "its fall is not heard there"
	return ""


func _stones(plan: Dictionary) -> void:
	var bl := _begun(plan)
	var p := bl._centre_world() + Vector3(1.5, 0.0, 1.5)
	var t0 := bl.best.sim_time
	bl.hazards.append({kind = "collapse", at = p, lands = t0 + 1.1, until = t0 + 1.1, hit = false})
	var rows: Array = []
	var fell: Array = [-1.0]
	_s.audio_bridge.clear_event_log()
	_tick(bl, 1.6, func() -> bool:
		var g := _grit(bl)
		rows.append([bl.best.sim_time, g.map(func(v: LoopVoice) -> Vector3: return v.global_position), (g[0] as LoopVoice).db if not g.is_empty() else -99.0])
		if float(fell[0]) < 0.0 and _flat(_at("spell_earth_impact"), p) < 0.3:
			fell[0] = bl.best.sim_time
		return false)
	_ok("LS2", _warning_wrong(rows, t0, fell[0], p) == "", "a single stone: grit where it will fall, then its fall", _warning_wrong(rows, t0, fell[0], p))
	bl.event._shown_own = 0
	var strokes: Dictionary = (bl.card.def as Dictionary).strokes
	var throws := strokes.keys().filter(func(k: String) -> bool: return int((strokes[k] as Dictionary).get("stones", 0)) > 0)
	bl.boss_rec().cell = bl.best.world_to_cell(bl._centre_world() + Vector3(6, 0, 0))
	if not throws.is_empty():
		bl.event._throws_stones(bl.boss_rec(), throws[0], {actor = _hero, slot = 0}, bl.best.sim_time)
	bl.step()
	var n := bl.hazards.size()
	_ok("LS2", n > 0 and _grit(bl).size() == n, "each of the stones he throws up has its grit", "%s: %d stones, %d places" % [throws, n, _grit(bl).size()])
	bl._finish(bl.boss_rec())
	_ok("LS2", _grit(bl).is_empty() and bl.hazards.is_empty(), "the fight is over: nothing comes, and no grit runs")


# ------------------------------------------------------------------ a blow that does nothing

func _struck(bl: DbBossLive, hooks: CombatFeelHooks, with := {}) -> Array:
	var res := bl.best._damage_occupant(bl.boss_rec(), 40.0, "cut", 0, Vector3.FORWARD, 0, "melee", 0.0)
	_s.audio_bridge.clear_event_log()
	hooks.on_player_hit(res.merged(with, true), {"archetype": "arming_sword", "dir": Vector3.FORWARD})
	return _cues()


func _unhurt(plan: Dictionary) -> void:
	var hooks := CombatFeelHooks.new()
	hooks.bind(_s, 0)
	var bl := _begun(plan)
	var rec := bl.boss_rec()
	var ai: MonsterAI = rec.ai
	rec.erase("hp_floor")
	var wound := _struck(bl, hooks)
	_ok("LS3", wound.size() >= 1 and not wound.has("blow_dead"), "a blow that goes in is heard as one", str(wound))
	var got := {}
	rec["hp_floor"] = ai.hp
	got["owed"] = _struck(bl, hooks)
	var as_before := _struck(bl, hooks, {"unhurt": false})
	rec.erase("hp_floor")
	bl.fight.warded = true
	got["ward"] = _struck(bl, hooks)
	bl.fight.warded = false
	bl.turns_until = bl.best.sim_time + 1.0
	got["turns"] = _struck(bl, hooks)
	bl.turns_until = -1.0
	for why: String in got:
		_ok("LS3", got[why] == ["blow_dead"], "%s: one sound, and none of a wound, a shield or a parry" % why, str(got[why]))
	_ok("LS3", as_before != ["blow_dead"] and as_before.has("clang_metal"), "planted: told as before it rings like a shield", str(as_before))
	_ok("LS3", not _struck(bl, hooks).has("blow_dead"), "and the next that goes in is a wound again")
	bl.boss_rec()["hp_floor"] = ai.hp
	bl.best._damage_occupant(rec, 40.0, "cut", 0, Vector3.FORWARD, 0, "room")
	_ok("LS3", not bool(rec.unhurt), "what the room does to him is no blow that fails")
	var v := CreatureVoices.new(1)
	v._ear = Vector3.ZERO
	var row := {"id": "l", "kind": "wolf", "pos": Vector3.ZERO, "state": "idle", "hp": 100.0, "fallen": false}
	v.watch_fighters([row])
	v.now += 1.0
	v.watch_fighters([row.merged({"hp": 98.0, "unhurt": true}, true)])
	var held := v.said.is_empty()
	v.now += 1.0
	v.watch_fighters([row.merged({"hp": 90.0, "unhurt": false}, true)])
	_ok("LS3", held and v.said.size() == 1 and String(v.said[0]["kind"]) == "hurt", "he cries under a blow that goes in, not under one that does not", str(v.said))


# ------------------------------------------------------------------ the pillar

func _pillar(plan: Dictionary) -> void:
	var bl := _begun(plan)
	var rec := bl.boss_rec()
	var ev := bl.event
	var p := ev._middle("p3")
	var mid := bl.best.world_to_cell(bl._centre_world())
	var out := ((p - mid) * Vector3(1, 0, 1)).normalized()
	rec.cell = bl.best.paths.roomy(p - out * 60.0, bl.best._wide(rec))
	rec["db_seated"] = false
	rec.reel_t = 0.0
	rec.hold_t = 0.0
	_hero.global_position = bl.best.cell_to_world(p - out * 26.0)
	ev._scrape(rec, {actor = _hero, slot = 0}, bl.best.sim_time)
	_tick(bl, 6.0, func() -> bool:
		if ev.charging == "run":
			_hero.global_position = bl.best.cell_to_world(p - out * 26.0 + Vector3(ev._dir.z, 0, -ev._dir.x) * 40.0)
		return ev.charging == "")
	var at := bl.best.cell_to_world(p)
	var c := _cues()
	_ok("LS4", c.has("spell_earth_impact") and c.has("pillar_cracks") and c.find("spell_earth_impact") < c.find("pillar_cracks") and c.count("musk_ox_roar") == 1 and _flat(_at("pillar_cracks"), at) < 0.3 and _flat(_at("spell_earth_impact"), at) < 0.3,
		"he runs into it, it cracks, at the pillar, and he stands stunned", str(c))
	_s.audio_bridge.clear_event_log()
	ev._break(rec, "p3", "stroke")
	c = _cues()
	_ok("LS4", c == ["pillar_goes"] and _flat(_at("pillar_goes"), at) < 0.3 and ev.pieces.state.p3 == "down", "it goes: that is heard there, and he is not stunned yet", str(c))
	_tick(bl, 1.75, func() -> bool: return _cues().has("musk_ox_roar"))
	c = _cues()
	_ok("LS4", c.find("gallery_fall") >= 0 and c.find("musk_ox_roar") > c.find("gallery_fall"), "its roof falls, and only then he is stunned", str(c))
	_s.audio_bridge.clear_event_log()
	ev._break(rec, "p3", "stroke")
	_ok("LS4", _cues().is_empty(), "planted: a blow at a pillar that lies there already is no pillar breaking")
	rec["db_seated"] = true
	rec.reel_t = 0.0
	rec.cell = ev._middle("p0") + ((mid - ev._middle("p0")) * Vector3(1, 0, 1)).normalized() * 30.0
	ev._tearing = {id = "p0", way = PackedVector3Array(), i = 0, until = bl.best.sim_time, out = -1.0}
	_tick(bl, 2.5, func() -> bool: return ev._tearing.is_empty())
	c = _cues()
	_ok("LS4", c.find("stone_grate") >= 0 and c.find("pillar_goes") > c.find("stone_grate"), "one he tears out grates first and goes then", str(c))


# ------------------------------------------------------------------ the leap

func _dragon(plan: Dictionary) -> void:
	var bl := _mount(plan)
	var ev := bl.event as LordRoost
	var rec := bl.boss_rec()
	_s.audio_bridge.clear_event_log()
	_hero.global_position = bl.best.cell_to_world(ev._mid)
	var down: Array = [-1.0, Vector3.INF, 0.0]
	_tick(bl, 6.0, func() -> bool:
		if float(down[0]) < 0.0 and _cues().has("beast_falls"):
			down[0] = bl.best.sim_time
			down[1] = _at("beast_falls")
			down[2] = ((rec.cell as Vector3).y - ev._mid.y) / 16.0
		return ev.mode == "offer")
	_ok("LS5", _cues() == ["wings_great", "wings_great", "wings_great", "beast_falls"] and float(down[2]) < 0.6 and _flat(down[1], bl.best.cell_to_world(rec.cell)) < 0.5, "it comes: wings over him (its shadow, and its first words' own), wings as it sinks, and its weight as its feet touch", "%s, %.2f m up" % [_cues(), down[2]])
	_s.audio_bridge.clear_event_log()
	bl.use("offer", 0)
	_ok("LS5", _cues() == ["beast_leaps", "wings_great"], "let go it throws itself off, and beats its wings", str(_cues()))
	_s.audio_bridge.clear_event_log()
	ev._comes_down(rec, {}, true)
	_ok("LS5", _cues() == ["beast_falls"], "struck out of the air it is a body that falls, not a roof", str(_cues()))


## Any great beast that leaps off a ledge (RoostBeast), by its figure: `said` of a leap of LEAP_S.
func _leap(kind: String, h: float) -> Array:
	var v := CreatureVoices.new(1)
	v._ear = Vector3.ZERO
	var row := {"id": "b", "kind": kind, "pos": Vector3(4, 6, 0), "state": "idle", "hp": 100.0, "fallen": false, "height": h, "leaping": false}
	v.watch_fighters([row])
	var n := roundi(RoostBeast.LEAP_S / 0.1)
	for i in n + 2:
		v.now += 0.1
		v.watch_fighters([row.merged({"leaping": i < n, "pos": Vector3(4, maxf(0.0, 6.0 - 6.0 * i / n), 0)}, true)])
	v.now += 0.1
	v._come_down()
	return v.said.map(func(s: Dictionary) -> String: return String(s["kind"]))


func _leapers() -> void:
	for kind: String in ["canyon_wyvern", "river_drake", "roc"]:
		_ok("LS5", RoostBeast.sleeps_high(DungeonBestiary.creature_of(kind)) and _leap(kind, 8.0) == ["off", "wings", "wings", "fall"], "a %s pushes off, beats its wings twice and lands" % kind, str(_leap(kind, 8.0)))
	_ok("LS5", _leap("cave_troll", 3.5) == ["off", "fall"], "planted: a body that cannot fly has no wings to beat", str(_leap("cave_troll", 3.5)))

extends SceneTree
## The king who is carried (LordBier) in the Last Procession, as the numbers go: no picture.
##   LB1  he stands there from country number 5 on, and nowhere else; before it the barrow king does, as in every saved journey
##   LB2  his bearers never step into the light of a burning bowl, whoever stands in it; they shy at its edge, and he stands open
##   LB3  then he sweeps it out: behind the bowl he touches nobody, before it he does, guard or no guard; that bowl stays out
##        and it comes back once: who rolls through the first is still before it
##   LB4  undrawn he goes and sweeps them out by himself, two before his first part can end
##   LB5  in his dark the last bowl kindled brings the bier down; from there he does not move, and from afar little reaches him
##   LB6  the newcomer who stands in the light and steps behind the bowl wins more often than the one who does not
##   BP1  planted: bearers who do not mind the light, and LB2 is red
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_bier.gd [-- --fights=N]

const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const S := 0.0625
const DT := 1.0 / 30.0

var _good := 0
var _bad := 0
var _world: DelveBotWorld
var _cfg: Dictionary
var _prep: Dictionary
var _plan: Dictionary
var _n := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + (" -- " + more if more != "" else ""))
	_good += int(c)
	_bad += int(not c)


## One who stands where he is put, in a fight that has begun.
func _stand() -> DelveBot:
	_n += 1
	var plan := _plan.duplicate(true)
	plan.site_id = "bier_%d" % _n
	_world.set_sites([{site_id = plan.site_id, plan = plan, slot = Duels.SLOT}])
	var bot := DelveBot.new(_world, String(plan.site_id), "duel", _cfg, {}, 7)
	bot._spawn_hero()
	var lv := int(DbBossBook.boss_pack(plan).level)
	var pr := _prep.duplicate()
	for k: String in ["roster", "best_pre", "occupants", "pack_bodies"]:
		if pr.get(k) is Array or pr.get(k) is Dictionary:
			pr[k] = pr[k].duplicate(true)
	_world.site_dungeons._pending[Duels.SLOT] = {lv: {level = lv, plan = plan, task = -1, out = [pr], slain = [], steps = null, ctx = {}, ready = false}}
	if _world.mount(Duels.SLOT, lv) == null:
		return null
	bot.level = lv
	bot.doors_open = true
	bot.mem[lv] = {visited = {}, peeked = {}, used = {}, searched = {}, spotted = {}, read = {}, dead_ends = {}}
	bot._hook_best()
	bot._dirty = true
	bot._refresh()
	return bot


## The floor nearest to the middle of his hall (a pillar may stand in the middle itself).
func _mid(bot: DelveBot) -> Vector3:
	var bl := bot.boss_live()
	var c := bl.best.world_to_cell(bl._centre_world())
	var got := c
	var bd := INF
	for k: Vector3i in bot._nodes:
		var q := Vector3(bot._nodes[k])
		var d := Vector2(q.x - c.x, q.z - c.z).length() + absf(q.y - c.y) * 4.0
		if d < bd and bl.event.in_hall(q):
			bd = d
			got = q
	return got


## Somebody has come near enough, and he has sat up.
func _wakes(bot: DelveBot) -> void:
	var bl := bot.boss_live()
	var by := (bl.boss_rec().cell as Vector3) + ((bl.best.world_to_cell(bl._centre_world()) - (bl.boss_rec().cell as Vector3)) * Vector3(1, 0, 1)).limit_length(70.0)
	_goes_by(bot, 8.0, func() -> Vector3: return by, func() -> bool: return bl.engaged and bl.event.arriving == "")
	if not bl.engaged:                              # (one who does not look up is struck)
		bl.best._damage_occupant(bl.boss_rec(), 1.0, "cut", 0, Vector3.FORWARD, 0, "melee")


## `s` seconds of it, he at `at` (a cell, asked each time); the least distance of the lord from a burning bowl, in metres.
func _goes_by(bot: DelveBot, s: float, at: Callable, until := Callable(), watch := Callable()) -> Dictionary:
	var bl := bot.boss_live()
	var out := {near = INF, hits = [], did = {}, still = 0.0, t = 0.0}
	var hears := func(info: Dictionary) -> void:
		if String(info.get("attacker_id", "")) == bl.boss_id:
			out.hits.append([String(bl.boss_rec().get("stroke", "")), String(info.get("result", ""))])
	bl.best.enemy_attack_resolved.connect(hears)
	var was: Vector3 = bl.boss_rec().cell
	while out.t < s:
		out.t += DT
		bot.hero.global_position = bl.best.cell_to_world(at.call())
		bot.hero.vitals.hp = bot.hero.vitals.max_hp
		bot._tick(DT)
		var rec := bl.boss_rec()
		var ev: LordEvent = bl.event
		if watch.is_valid():
			watch.call()
		var bowls: Variant = ev.get(&"_bowls")
		for i in ((bowls as Array).size() if bowls is Array else 0):
			if bl.bowls.burns(i):
				var q: Vector3 = (bowls as Array)[i]
				out.near = minf(out.near, Vector2(rec.cell.x - q.x, rec.cell.z - q.z).length() * S)
		out.did[str(ev.get(&"doing"))] = float(out.did.get(str(ev.get(&"doing")), 0.0)) + DT
		out.still = maxf(out.still, (rec.cell as Vector3).distance_to(was) * S)
		if until.is_valid() and bool(until.call()):
			break
	bl.best.enemy_attack_resolved.disconnect(hears)
	return out


func _run() -> void:
	var fights := 8
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--fights="):
			fights = a.get_slice("=", 1).to_int()
	RegionSwitch.play(3)
	_plan = Duels._alone(SitePresetProof.plan_for("last_procession"))
	var old := String(DbBossBook.pick(_plan).get("id", ""))
	RegionSwitch.play(5)
	var now := DbBossBook.card(_plan)
	var others: Array = []
	for s in 12:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "b%d" % s, seed = 900 + s * 31, kind = "barrow", tier = 1 + s % 4}), DungeonRoster.resolve_knobs({}))
		if String(DbBossBook.pick(p).get("id", "")) == "last_procession":
			others.append(s)
	_ok(old == "barrow_king" and String(now.get("id", "")) == "last_procession" and (now.def as Dictionary).has("event") and others.is_empty(), "LB1 in the Last Procession from number 5 on, and nowhere else",
		"%s, then %s; others %s" % [old, now.get("id", ""), others])
	_cfg = DelveBotRun.config()
	_world = DelveBotWorld.new()
	root.add_child(_world)
	_world.setup(DelveBotRun.boot(""))
	RegionSwitch.play(5)                            # (the session has just set its own)
	_prep = Duels.open_level(_plan, int(DbBossBook.boss_pack(_plan).level))
	for planted: bool in [false, true]:
		var bot := _stand()
		if bot == null or bot.boss_live() == null or not bot.boss_live().event is LordEvent:
			_ok(false, "LB2 he stands in his hall", "no lord")
			quit(1)
			return
		var bl := bot.boss_live()
		var bowls: Array = bl.event.get(&"_bowls")
		bl.event.get_script().set(&"planted_dark_bearers", planted)
		_wakes(bot)
		# in the light, on the side away from him: he comes to its edge, shies, and sweeps
		var mine := int(bl.event.call(&"light_at", bl.boss_rec().cell as Vector3, 1.0e6))
		var behind := func() -> Vector3:
			var off := ((bowls[mine] as Vector3) - (bl.boss_rec().cell as Vector3)) * Vector3(1, 0, 1)
			return (bowls[mine] as Vector3) + off.normalized() * 26.0
		var a := _goes_by(bot, 40.0, behind, func() -> bool: return not bl.bowls.burns(mine) and String(bl.event.get(&"doing")) != "back")
		if planted:
			_ok(a.near < 2.0, "BP1 planted: bearers who do not mind the light come to %.1f m of it, and LB2 is red" % a.near)
			bl.event.get_script().set(&"planted_dark_bearers", false)
			bot._teardown()
			break
		_ok(a.near >= 2.1 and float(a.did.get("shy", 0.0)) > 1.0, "LB2 his bearers stay %.1f m from a burning bowl and shy for %.1f s" % [a.near, a.did.get("shy", 0.0)], str(a.did))
		_ok(not bl.bowls.burns(mine) and (a.hits as Array).all(func(h: Array) -> bool: return h[0] != "snuff" or h[1] == "missed"), "LB3 behind the bowl the sweep that puts it out touches nobody", str(a.hits))
		var second := int(bl.event.call(&"light_at", bl.boss_rec().cell as Vector3, 1.0e6))
		var before := func() -> Vector3:
			var off := ((bl.boss_rec().cell as Vector3) - (bowls[second] as Vector3)) * Vector3(1, 0, 1)
			return (bowls[second] as Vector3) + off.normalized() * 14.0
		var b := _goes_by(bot, 40.0, before, func() -> bool: return not bl.bowls.burns(second))
		_ok((b.hits as Array).any(func(h: Array) -> bool: return h[0] == "snuff" and h[1] != "missed") and not bl.bowls.burns(mine), "LB3 before it he is struck, and the first stays out", str(b.hits))
		bot._teardown()
	# undrawn: a man in the middle of the hall, out of every light
	var bot2 := _stand()
	var bl2 := bot2.boss_live()
	_wakes(bot2)
	var mid := bl2.best.world_to_cell(bl2._centre_world())
	var c := _goes_by(bot2, 90.0, func() -> Vector3: return mid, func() -> bool: return not bl2.event.owes())
	_ok(bl2.bowls.gone.size() >= 2 and bl2.fight.phase == 0, "LB4 undrawn he sweeps out %d of them in %.0f s" % [bl2.bowls.gone.size(), c.t], str(c.did))
	# his dark, and the last bowl kindled
	var rec := bl2.boss_rec()
	var ai: MonsterAI = rec.ai
	ai.hp = ai.max_hp * 0.6
	bl2._phases(bl2.fight.on_hp(0.6), 0)
	_goes_by(bot2, 3.0, func() -> Vector3: return mid)
	var in_dark: bool = bl2.fight.phase == 1 and bl2.bowls.until >= 0.0 and bl2.bowls.gone.is_empty()
	for i in bl2.bowls.cells.size():
		bl2.use("bowl:%d" % i, 0)
		_goes_by(bot2, 0.5, func() -> Vector3: return mid)
	_goes_by(bot2, 4.0, func() -> Vector3: return mid)
	_ok(in_dark and bl2.fight.phase == 2 and bool(bl2.event.get(&"bier_down")), "LB5 the last bowl kindled in his dark brings the bier down", "phase %d" % bl2.fight.phase)
	var lies: Vector3 = bl2.boss_rec().cell
	var away := Vector3.INF
	for k: Vector3i in bot2._nodes:
		var q := Vector3(bot2._nodes[k])
		if bl2.event.in_hall(q) and q.distance_to(lies) * S > 6.0:
			away = q
			break
	if not away.is_finite():
		_ok(false, "LB5 there is floor six metres off him", str(bot2._nodes.size()))
		quit(1)
		return
	var far := _goes_by(bot2, 5.0, func() -> Vector3: return away)
	_ok(away.is_finite() and far.still < 0.05 and bl2.event.guard_k() < 0.5, "LB5 he lies where it came down (%.2f m), and from afar a blow is worth %.1f" % [far.still, bl2.event.guard_k()])
	bot2._teardown()
	var won := {"answers": 0, "stranger_to_light": 0}
	for i in fights:
		for how: String in won:
			var r := Duels.duel(_world, _plan, how, _cfg, 7 + i * 101, [_prep])
			won[how] += int(bool(r.won))
			var seen: Dictionary = r.get("seen", {})
			print("    fight %d %s: %s in %.0f s, hero %.2f, lord %.2f, taken %d, %s, parts %s" % [i, how, r.ended, r.seconds, float(r.get("hero", 0.0)), r.hp, int(r.get("taken", 0)), str(seen.get("results", {})), str(seen.get("phases", {}))])
	_ok(int(won.answers) > int(won.stranger_to_light),
		"LB6 who stands in the light and goes behind the bowl wins %d of %d, who does not %d" % [won.answers, fights, won.stranger_to_light])
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(1 if _bad > 0 else 0)

extends SceneTree
## Cloud DB, spec ledger P43: the ice wight and the storm eel of the Sunken Vault's crypt (VaultCrypt, VaultColdBestiary).
## Headless, about a minute and a half.
##   VC1  both are there, the eel in real water (live matter), in a crypt that a body reaches on foot from the hall and by the chapel's stair; a line on the
##        stair and one at the water's edge come before either has moved
##   VC2  the eel gathers for its time, seen, and the water strikes who stands in it; who steps out on dry stone meanwhile is
##        not touched
##   VC3  the wight draws the cold for its time, seen; what water lies along that line turns to ice, and thaws by itself; who
##        has stepped aside is not touched
##   VC4  turned on the eel: a breath drawn across the water shuts it in ice, where it neither moves nor gathers and loses
##        health, struck by nobody
##   VC5  turned on the wight: wading after him it is struck by the eel's own storm, and reels
##   VC6  ice carries no charge: what lies behind it is safe
##   planted: VP1 a breath that freezes nothing, VP2 a charge felt on dry stone: the checks of VC3 and VC2 see them
##   godot --headless --path game --script res://scenes/dungeon/tests/test_vault_cold.gd

const WayT := preload("res://scenes/dungeon/tests/test_vault_lodgers.gd")
const DT := 1.0 / 30.0
const B := preload("res://scenes/dungeon/vault_cold_bestiary.gd")

var _passed := 0
var _failed := 0
var d: Node3D = null
var vf: VaultFight = null
var hero: RigActor = null
var best: VaultColdBestiary = null
var wight: Dictionary = {}
var eel: Dictionary = {}


func _ok(tag: String, cond: bool, detail: String) -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", tag, detail])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


## A stand cell at (x, z) of the crypt.
func at(x: int, z: int) -> Vector3:
	return Vector3(best._stand_at(Vector3(x, DungeonChapel.UY - 1, z)))


func _put(rec: Dictionary, c: Vector3, awake := true) -> void:
	rec.cell = c
	(rec.ai as MonsterAI).cell_pos = c
	(rec.ai as MonsterAI).hp = (rec.ai as MonsterAI).max_hp
	(rec.ai as MonsterAI).state = &"idle"
	rec.alive = true
	rec.corpse_t = -1.0
	rec.merge({special = "", hold_t = 0.0, reel_t = 0.0, reel_kind = "", seen_t = -1.0, attack_t = -1.0, awake = awake, breath_cool_t = 0.0 if awake else 1.0e9, hurt_by_slot = 0 if awake else -1}, true)


func _hero(c: Vector3) -> void:
	hero.global_position = best.cell_to_world(c) + Vector3(0.0, 0.02, 0.0)
	hero.vitals.reset()


## The matter as it was: all the pool's water back, warm.
func _thaw() -> void:
	var a: Dictionary = best.arenas[B.ROOM]
	var o: Vector3i = a.origin
	for k: Vector2i in best.wet:
		var q := Vector3i(k.x, int(best.wet[k]), k.y) - o
		a.reactor.sim.set_cell(q, a.reactor.mid("water"), false)
		a.reactor.sim.set_temperature(q, 9.0)
	for y in 2:
		for z in range(0, 64):
			for x in range(0, 64):
				a.reactor.sim.set_temperature(Vector3i(x, y, z), 9.0)
	best.caught = false


## Ticks until `rec` begins its `what`, the others held off. Seconds, or -1.
func _until(rec: Dictionary, what: String, cap := 4.0) -> float:
	var t := 0.0
	while t < cap:
		best.tick_combat(DT, vf.rows())
		t += DT
		if String(rec.special) == what:
			return t
	return -1.0


## Through one drawn breath; half way the hero goes to `aside` when it is finite. {drawn_s, lost, res}
func _through(rec: Dictionary, what: String, aside := Vector3.INF) -> Dictionary:
	var hp0 := hero.hp
	var t := 0.0
	var moved := false
	while String(rec.special) == what and t < 4.0:
		best.tick_combat(DT, vf.rows())
		t += DT
		if aside.is_finite() and not moved and t > 0.7:
			moved = true
			hero.global_position = best.cell_to_world(aside) + Vector3(0.0, 0.02, 0.0)
	return {drawn_s = t, lost = hp0 - hero.hp}


func _wait(s: float, with_hero := false) -> void:
	var t := 0.0
	while t < s:
		best.tick_combat(DT, vf.rows() if with_hero else [])
		t += DT


func ice() -> int:
	return best.count_matter(B.ROOM, "ice")


func _run() -> void:
	print("== test_vault_cold ==")
	d = (load("res://scenes/dungeon/dungeon.tscn") as PackedScene).instantiate() as Node3D
	d.set("player_session_override", 1)
	root.add_child(d)
	var t0 := Time.get_ticks_msec()
	while d.get("vault_hero") == null and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	for _i in 8:
		await process_frame
	d.call("mount_vault_fight", false)
	vf = d.get("vault_fight") as VaultFight
	hero = d.get("vault_hero") as RigActor
	if vf == null or vf.crypt == null or hero == null:
		_ok("VC1", false, "the vault did not open with its crypt")
		_finish()
		return
	vf.set_process(false)
	hero.set_physics_process(false)
	best = vf.crypt.bestiary
	wight = best.the(B.WIGHT)
	eel = best.the(B.EEL)
	# VC1
	var b: DungeonBuilder = d.get("builder")
	# (walked from the crypt's floor outward: up the stair behind the pews, and by the ossuary channel, the drains and the cellar to the hall)
	var met := WayT.way_over(b, Vector3i(300, DungeonChapel.UY, 53), [Vector3i(306, DungeonBuilder.FY - 5, 24), Vector3i(276, DungeonBuilder.FY, 200), Vector3i(wight.cell as Vector3), Vector3i(eel.cell as Vector3)])
	var water := best.count_matter(B.ROOM, "water")
	var lines := vf.lodgers.said
	hero.global_position = best.cell_to_world(Vector3(330, DungeonChapel.UY + 12, 24))
	vf.crypt.tick(DT, vf.rows(), false)
	var first := lines.has(VaultLodgers.line("crypt_clue")) and not bool(wight.awake) and not bool(eel.awake)
	hero.global_position = best.cell_to_world(at(296, 66))
	eel["wake_m"] = 0.5
	vf.crypt.tick(DT, vf.rows(), false)
	eel["wake_m"] = B.EEL_M
	_ok("VC1", not met.has(false) and water > 300 and best.in_water(Vector3(eel.cell)) and not best.in_water(Vector3(wight.cell)) and first and lines.has(VaultLodgers.line("eel_clue")),
		"on foot between the crypt and the stair, the hall, the wight, the eel: %s; %d cells of live water; both asleep and told on the stair %s, the wight at %s, the eel at %s; told: %s" % [str(met), water, first, wight.cell, eel.cell, str(lines)])

	# VC2, VP2
	var mid := at(264, 73)
	var dry := at(262, 64)
	if mid.x < 0 or not best.in_water(mid):
		mid = Vector3(eel.home)
	var wade := mid + Vector3(-14, 0, 0)
	wade = at(int(wade.x), int(wade.z))
	_put(wight, at(330, 40), false)
	_put(eel, mid)
	_hero(wade)
	var began := _until(eel, B.STORM)
	var stay := _through(eel, B.STORM)
	_wait(1.0)
	_put(eel, mid)
	_hero(wade)
	var again := _until(eel, B.STORM)
	var off := at(int(wade.x), 62)
	var stepped := _through(eel, B.STORM, off)
	_ok("VC2", began >= 0.0 and again >= 0.0 and float(stay.drawn_s) >= B.EEL_DRAW_S - 0.1 and float(stay.lost) > 5.0 and is_zero_approx(float(stepped.lost)) and lines.has(VaultLodgers.line("eel_gathers")),
		"gathered %.2f s; in the water %.0f health lost, on dry stone %.0f" % [stay.drawn_s, stay.lost, stepped.lost])
	B.cold_fault = "anywhere"
	_wait(1.0)
	_put(eel, mid)
	_hero(wade)
	_until(eel, B.STORM)
	var bad := _through(eel, B.STORM, off)
	B.cold_fault = ""
	_ok("VP2", float(bad.lost) > 0.0, "planted: a charge that runs over dry stone takes %.0f from him there" % bad.lost)

	# VC3, VP1: the wight on the north side, he on the far brink, the water between
	_put(eel, Vector3(eel.home), false)
	_thaw()
	var from := at(264, 52)
	var to := at(264, 73)
	B.cold_fault = "warm"
	_put(wight, from)
	_hero(to)
	_until(wight, B.COLD)
	_through(wight, B.COLD)
	_wait(1.0)
	var none := ice()
	B.cold_fault = ""
	_ok("VP1", none == 0, "planted: a breath without cold leaves %d cells of ice" % none)
	_put(wight, from)
	_hero(to)
	began = _until(wight, B.COLD)
	var before := ice()
	var hit := _through(wight, B.COLD)
	_put(wight, from, false)
	_wait(1.0)
	var froze := ice()
	var thaw_s := 0.0
	while ice() > froze / 10 and thaw_s < 60.0:
		_wait(1.0)
		thaw_s += 1.0
	_thaw()
	_put(wight, from)
	_hero(to)
	_until(wight, B.COLD)
	var aside := _through(wight, B.COLD, at(290, 60))
	_ok("VC3", began >= 0.0 and before == 0 and float(hit.drawn_s) >= B.WIGHT_DRAW_S - 0.1 and froze >= 40 and thaw_s >= 4.0 and thaw_s < 60.0 and float(hit.lost) > 5.0 and is_zero_approx(float(aside.lost))
			and lines.has(VaultLodgers.line("wight_draws")),
		"drew %.2f s; %d cells of ice where there were %d, gone after %.0f s; in the line %.0f health lost, aside %.0f" % [hit.drawn_s, froze, before, thaw_s, hit.lost, aside.lost])

	# VC4
	_thaw()
	_put(wight, from)
	_put(eel, to)
	eel["breath_cool_t"] = 1.0e9
	_hero(at(264, 82) if at(264, 82).x >= 0 else to)
	_until(wight, B.COLD)
	_through(wight, B.COLD)
	_put(wight, at(330, 40), false)
	eel["breath_cool_t"] = 0.0
	var hp0 := float((eel.ai as MonsterAI).hp)
	var where := Vector3(eel.cell)
	var held := 0.0
	var gathered := false
	var set_in := false
	_hero(at(264, 62))
	while held < 30.0:
		best.tick_combat(DT, vf.rows())
		held += DT
		gathered = gathered or (set_in and best.caught and String(eel.special) == B.STORM)
		if held < 1.0 and best.caught and not set_in:
			set_in = true
			where = Vector3(eel.cell)
		if held > 1.0 and not best.caught or not bool(eel.alive):
			break
	_ok("VC4", set_in and held > 3.0 and not gathered and Vector3(eel.cell).distance_to(where) < 1.5 and hp0 - (eel.ai as MonsterAI).hp >= 15.0 and lines.has(VaultLodgers.line("eel_caught")),
		"shut in ice for %.1f s: %.0f of its %.0f health gone, moved %.1f cells" % [held, hp0 - (eel.ai as MonsterAI).hp, hp0, Vector3(eel.cell).distance_to(where)])

	# VC6
	_thaw()
	var a: Dictionary = best.arenas[B.ROOM]
	var sim: Object = a.reactor.sim
	var o := Vector3(a.origin as Vector3i)
	var west := Vector3(246, best.wet.values()[0], 82)
	var east := Vector3(288, best.wet.values()[0], 82)
	var run_to := func() -> int:
		best.charge_from(east)
		return best.felt("charge", west)
	var through_water: int = run_to.call()
	_wait(3.0)
	for k: Vector2i in best.wet:
		if k.x >= 262 and k.x < 268:
			sim.call(&"set_cell", Vector3i(k.x, int(best.wet[k]), k.y) - Vector3i(o), a.reactor.mid("ice"), false)
			sim.call(&"set_temperature", Vector3i(k.x, int(best.wet[k]), k.y) - Vector3i(o), -40.0)
	for _i in 12:
		sim.call(&"step_once")
	var through_ice: int = run_to.call()
	_ok("VC6", through_water >= B.STRUCK_AT and through_ice < B.STRUCK_AT, "a storm 2.6 m off through water %d, with ice between %d (felt from %d)" % [through_water, through_ice, B.STRUCK_AT])

	# VC5
	_thaw()
	_wait(2.0)
	_put(wight, wade)
	wight["breath_cool_t"] = 1.0e9
	_put(eel, mid)
	_hero(at(int(wade.x), 60))
	var w0 := float((wight.ai as MonsterAI).hp)
	began = _until(eel, B.STORM)
	while String(eel.special) == B.STORM:
		_hero(at(int(wade.x), 60))
		wight.cell = wade
		best.tick_combat(DT, vf.rows())
	_ok("VC5", began >= 0.0 and w0 - (wight.ai as MonsterAI).hp >= B.SHOCK_WIGHT * 0.5 and float(wight.reel_t) > 1.0 and lines.has(VaultLodgers.line("eel_strikes_wight")),
		"the wading wight loses %.0f of %.0f and reels %.1f s; he on the stone %.0f" % [w0 - (wight.ai as MonsterAI).hp, w0, float(wight.reel_t), hero.max_hp - hero.hp])
	_finish()


func _finish() -> void:
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)

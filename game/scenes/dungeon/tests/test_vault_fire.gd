extends SceneTree
## Cloud DB, spec ledger P41: the hearth drake in the straw of the Sunken Vault's question room (VaultBestiary). Headless,
## about a minute and a half.
##   FB1  one drake, with straw pallets of live matter round it, in a room a body reaches on foot from the hall by doors that
##        are not locked; a line before its door warns of it
##   FB2  it draws breath for its attack's own wind-up before anything burns, and says so; then the straw where he stood burns
##   FB3  the fire goes on by itself: with no further breath, more of the straw is gone some seconds later than the breath lit
##   FB4  who stands in the line is burned; who has stepped aside while it drew breath is not
##   FB5  it can be turned against the drake: standing in its own burning straw it loses health and dies of it, struck by nobody
##   FP1  planted: a breath without heat (VaultBestiary.fault "cold") lights nothing, and FB2's own check sees it
##   godot --headless --path game --script res://scenes/dungeon/tests/test_vault_fire.gd

const WayT := preload("res://scenes/dungeon/tests/test_vault_lodgers.gd")
const DT := 1.0 / 30.0
const ROOM := "question"

var _passed := 0
var _failed := 0
var d: Node3D = null
var vf: VaultFight = null
var hero: RigActor = null
var best: VaultBestiary = null
var drake: Dictionary = {}


func _ok(tag: String, cond: bool, detail: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", tag, detail])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func straw() -> int:
	return best.count_matter(ROOM, "thatch")


func fire() -> int:
	return best.count_matter(ROOM, "fire")


## How far from the stand cell `at` straw has burned (cells); 0 when none has.
func world_far(at: Vector3) -> float:
	var a: Dictionary = best.arenas[ROOM]
	var sim: Object = a.reactor.sim
	var thatch: int = a.reactor.mid("thatch")
	var c0 := at - Vector3(a.origin as Vector3i)
	var out := 0.0
	for bx: Array in a.boxes:
		for z in range((bx[0] as Vector3i).z, (bx[1] as Vector3i).z + 1):
			for x in range((bx[0] as Vector3i).x, (bx[1] as Vector3i).x + 1):
				if int(sim.call(&"get_cell", Vector3i(x, 2, z))) != thatch:
					out = maxf(out, Vector2(x - c0.x, z - c0.z).length())
	return out


## The middle of straw pallet `i`, as a stand cell of the vault.
func pallet(i: int) -> Vector3:
	var a: Dictionary = best.arenas[ROOM]
	var bx: Array = a.boxes[i]
	return Vector3(a.origin as Vector3i) + (Vector3(bx[0] as Vector3i) + Vector3(bx[1] as Vector3i)) * 0.5


## Sets the drake and the hero down, both rested; the drake awake, its breath ready.
func _place(drake_at: Vector3, hero_at: Vector3) -> void:
	var st := best._stand_at(drake_at)
	drake.cell = Vector3(drake_at.x, float(st.y) if st.x >= 0 else drake_at.y, drake_at.z)
	(drake.ai as MonsterAI).cell_pos = drake.cell
	drake.special = ""
	drake.hold_t = 0.0
	drake.reel_t = 0.0
	drake.seen_t = -1.0
	drake.awake = true
	drake["breath_cool_t"] = 0.0
	hero.global_position = best.cell_to_world(hero_at) + Vector3(0.0, 0.05, 0.0)
	hero.hp = hero.max_hp


## Ticks until the drake begins to draw breath. Seconds taken, or -1.
func _until_draw(cap_s: float) -> float:
	var t := 0.0
	while t < cap_s:
		best.tick_combat(DT, vf.rows())
		t += DT
		if String(drake.special) == VaultBestiary.BREATH:
			return t
	return -1.0


## Ticks through one breath, the hero moved to `aside` (a cell) half way when it is finite. {drawn_s, hp_lost, burned_before}
func _breath(aside: Vector3 = Vector3.INF) -> Dictionary:
	var hp0 := hero.hp
	var drawn := 0.0
	var early := 0
	var moved := false
	while String(drake.special) == VaultBestiary.BREATH and drawn < 4.0:
		early = maxi(early, fire())
		best.tick_combat(DT, vf.rows())
		drawn += DT
		if aside.is_finite() and not moved and drawn > 0.6:
			moved = true
			hero.global_position = best.cell_to_world(aside) + Vector3(0.0, 0.05, 0.0)
	return {drawn_s = drawn, hp_lost = hp0 - hero.hp, burned_before = early}


## Whether the breath set the straw alight within a second.
func _lit() -> bool:
	var t := 0.0
	while t < 1.5:
		best.tick_combat(DT, [])
		t += DT
		if best.count_matter(ROOM, "fire") > 0:
			return true
	return false


func _run() -> void:
	print("== test_vault_fire ==")
	d = (load("res://scenes/dungeon/dungeon.tscn") as PackedScene).instantiate() as Node3D
	d.set("player_session_override", 1)
	root.add_child(d)
	var t0 := Time.get_ticks_msec()
	while d.get("vault_hero") == null and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	await _frames(8)
	d.call("mount_vault_fight", false)
	vf = d.get("vault_fight") as VaultFight
	hero = d.get("vault_hero") as RigActor
	if vf == null or vf.lodgers == null or hero == null:
		_ok("FB1", false, "the vault did not open with its lodgers")
		_finish()
		return
	vf.set_process(false)
	hero.set_physics_process(false)
	best = vf.lodgers.bestiary
	for rec: Dictionary in best.occupants:
		if String(rec.species) == VaultLodgers.DRAKE:
			drake = rec
	if drake.is_empty() or not best.arenas.has(ROOM):
		_ok("FB1", false, "no drake or no straw: %s" % str(best.layout.get("errors", [])))
		_finish()
		return
	var b: DungeonBuilder = d.get("builder")
	var met := WayT.way_over(b, Vector3i(280, DungeonBuilder.FY, 270), [Vector3i(VaultLodgers.DOOR_VOX), Vector3i(drake.cell as Vector3)])
	var locked := 0
	for dr: Dictionary in b.anchors.doors:
		if Vector2((dr.hinge as Vector3).x, (dr.hinge as Vector3).z).distance_to(Vector2(514, 600)) < 20.0:
			locked += 1 if bool(dr.get("locked", false)) else 0
	hero.global_position = vf.lodgers.to_world(VaultLodgers.DOOR_VOX) + Vector3(0, 0.05, 0)
	vf.lodgers.tick(DT, vf.rows(), false)
	var pallets := (best.arenas[ROOM].boxes as Array).size()
	var whole := straw()
	_ok("FB1", not met.has(false) and locked == 0 and pallets >= 3 and whole > 0 and VaultBestiary.breathes(drake) and vf.lodgers.said.has(VaultLodgers.line("drake_clue")),
		"on foot to its door and to it: %s; %d pallets, %d cells of straw; told: %s" % [str(met), pallets, whole, str(vf.lodgers.said)])

	# planted first, while the straw is whole
	var p0 := pallet(0)
	var off := p0 + _room_side(p0) * 44.0            # 2.75 m from the straw it will breathe at
	VaultBestiary.fault = "cold"
	_place(off, p0)
	var began := _until_draw(3.0)
	_breath()
	var cold := _lit()
	VaultBestiary.fault = ""
	_ok("FP1", began >= 0.0 and not cold and straw() == whole, "planted: a breath without heat drawn after %.1f s lights nothing (%d of %d cells of straw left)" % [began, straw(), whole])

	_place(off, p0)
	began = _until_draw(3.0)
	var told := vf.lodgers.said.has(VaultLodgers.line("drake_draws"))
	var br := _breath()
	var want := best._cur_windup({"special": VaultBestiary.BREATH, "ai": drake.ai})
	var lit := _lit()
	_ok("FB2", began >= 0.0 and told and float(br.drawn_s) >= want - 0.1 and want >= 1.0 and int(br.burned_before) == 0 and lit,
		"it drew breath for %.2f s (%.2f), nothing burned before; then straw burns: %s (%d cells of fire)" % [br.drawn_s, want, str(lit), fire()])
	_ok("FB4", float(br.hp_lost) > 0.0, "standing in the line: %.1f health lost" % br.hp_lost)

	var soon := straw()
	var here := world_far(p0)
	var most := fire()
	var t := 0.0
	drake["breath_cool_t"] = 1.0e9                   # no more breaths: what burns now burns of itself
	hero.global_position = vf.lodgers.to_world(VaultLodgers.DOOR_VOX) + Vector3(0, 0.05, 0)
	while t < 12.0:
		(drake.ai as MonsterAI).hp = (drake.ai as MonsterAI).max_hp      # (the fire is asked about here, and it may reach the drake: FB5 has that)
		best.tick_combat(DT, vf.rows())
		t += DT
		most = maxi(most, fire())
	var reach := VaultBestiary.PUFF_CELLS + VaultBestiary.PAST_VOX + 2.0
	_ok("FB3", here <= reach and world_far(p0) > reach and straw() < soon - 100 and most > 20,
		"straw: %d cells whole, %d a moment after the breath, %d twelve seconds on; burned as far as %.0f cells from where he stood (%.0f by the breath itself, %.0f at most); up to %d cells of fire" % [whole, soon, straw(), world_far(p0), here, reach, most])

	# aside
	var side := Vector3(-_room_side(p0).z, 0.0, _room_side(p0).x) * 24.0
	if best._stand_at(p0 + side).x < 0:
		side = -side
	_place(off, p0)
	began = _until_draw(3.0)
	br = _breath(p0 + side)
	_ok("FB4", began >= 0.0 and is_equal_approx(float(br.hp_lost), 0.0), "stepped 1.5 m aside while it drew breath (drawn after %.1f s, drake alive %s): %.1f health lost" % [began, bool(drake.alive), br.hp_lost])

	# against itself
	var last := (best.arenas[ROOM].boxes as Array).size() - 1
	for i in range(last, -1, -1):
		var c := Vector3i((pallet(i) - Vector3(best.arenas[ROOM].origin as Vector3i)).round())
		if best.arenas[ROOM].reactor.sim.get_cell(Vector3i(c.x, 2, c.z)) == best.arenas[ROOM].reactor.mid("thatch"):
			last = i
			break
	var ai: MonsterAI = drake.ai
	ai.hp = ai.max_hp
	var nest := pallet(last)
	var way := _room_side(nest)
	_place(nest, nest + way * 26.0)                    # he stands so near that it breathes over its own bed
	began = _until_draw(3.0)
	_breath()
	hero.global_position = vf.lodgers.to_world(VaultLodgers.DOOR_VOX) + Vector3(0, 0.05, 0)
	var hp1 := ai.hp
	t = 0.0
	while t < 20.0 and bool(drake.alive):
		(drake.ai as MonsterAI).cell_pos = nest
		drake.cell = nest
		best.tick_combat(DT, [])
		t += DT
	_ok("FB5", began >= 0.0 and ai.hp < hp1 and not bool(drake.alive), "in its own burning straw: health %.0f to %.0f in %.1f s, %s" % [hp1, ai.hp, t, "dead of it" if not bool(drake.alive) else "alive"])
	_finish()


## The level way from `at` toward the middle of the room.
func _room_side(at: Vector3) -> Vector3:
	var r := DungeonPrison.INTERRO
	var mid := (Vector3(r.lo as Vector3i) + Vector3(r.hi as Vector3i)) * 0.5
	var v := Vector3(mid.x - at.x, 0.0, 0.0)
	return v.normalized() if absf(v.x) > 1.0 else Vector3(1.0, 0.0, 0.0)


func _finish() -> void:
	d.queue_free()
	await _frames(4)
	print("SUMMARY test_vault_fire: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

extends "res://scenes/valley/dg/tests/test_dg_ways_ground_e2e.gd"
## Lane DG, a cellar with something in it (docs/cloud/dg/WAYS.md (g)), from New Journey: E and the cards' buttons.
##   CE1  the forgotten one: footings on the grass, laid when he first comes near; a pick opens it (fault: a spade does
##        not); he stands in it three metres down and is not thrown back (fault: the old rule would); coin on the shelf, once
##   CE2  food put by there keeps, the same food in a plain hole has rotted (the fault each is for the other)
##   CE3  under a house he raised: three spells, a stair and a room; not a cell from under a wall (fault: the plan before the
##        guard has some), the house still a house; he can go down and come up (fault: not with the stair filled)
##   CE4  what he put by, and the room, are there after a save and load
##   CE5  zero script errors
## godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_cellar_e2e.gd


func cel() -> EarthWaysCellar:
	return ways().cellar


func good(g: String) -> int:
	return v.session.surfaces.goods_of(slot, StringName(g))


## E where he stands, until the card `title` is open. The choices and whether they are open.
func use_here(title: String) -> Dictionary:
	await close_all()
	for _i in 5:
		await key(KEY_E)
		await frames(3)
		if card_title() == title:
			break
		await close_all()
	var out := {}
	var card: Control = v.hud_orchestrator.interaction_card
	for i in 12:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and card.call(&"is_open"):
			out[String(b.get_meta(&"choice_id", ""))] = not b.disabled
	return out


func put(at: Vector3) -> void:
	v.world.teleport_player(v.player_actor, at)
	await frames(20)


func _run() -> void:
	print("== lane DG: cellars ==")
	var j: Dictionary = await LJ.begin(self, "dg_cellar")
	v = j.get("v")
	launcher = j.get("launcher")
	_ok("BOOT", "New Journey reaches the walked valley", bool(j.get("ok", false)) and ways() != null, String(j.get("error", "")))
	if v == null:
		await _finish()
		quit(_failed)
		return
	v.enable_autosave = false
	slot = v.local_slot
	await frames(30)
	await close_all()
	await wait_until(9, 16)
	var e := ValleyEarth.of(v)
	await _old_one(e)
	await _keeping(e)
	await _house(e)
	_ok("CE5", "zero script errors", trap.count == 0, "\n".join(trap.lines))
	await _finish()
	print("DG_CELLAR_E2E_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)


func _old_one(e: ValleyEarth) -> void:
	var p := cel().old_pos(v)
	_ok("CE1", "the forgotten cellar has its place", p.is_finite(), str(p))
	EarthWays.give_thing(v, slot, "spade")
	await go(p, 0.6)
	await frames(200)
	await settle_ground()
	var foot := 0
	for r: Array in cel().old_cells(v):
		foot += int(int(r[1]) == EarthStrata.SET_STONE and (r[0] as Vector3i).y >= floori(p.y * 4.0) - 3 and e.material(r[0]) == EarthStrata.SET_STONE)
	_ok("CE1", "footings lie in the grass, and the vault is there under whole turf", int(EarthWays.state(v).part("old_cellar").get("made", 0)) == 1 and foot > 30 and e.dug_depth(p.x, p.z) == 0.0, "%d stones" % foot)
	var r0 := await use(p, EarthWays.word("old_title"), 0.6)
	_ok("CE1", "FAULT held: a spade does not open laid stone", r0.get("dig_old", true) == false, str(r0))
	EarthWays.give_thing(v, slot, "quarry_pick")
	var r1 := await use(p, EarthWays.word("old_title"), 0.6)
	await press("dig_old")
	await settle_ground()
	_ok("CE1", "a pick does", r1.get("dig_old", false) and e.dug_depth(p.x, p.z) > 2.0, "%.2f m deep" % e.dug_depth(p.x, p.z))
	var falls: int = v.world.fall_net.respawns
	await put(Vector3(p.x + 0.9, p.y - 3.1, p.z + 0.6))
	await frames(120)
	var here := v.player_actor.global_position
	_ok("CE1", "he stands in it and is not thrown back", here.y < p.y - 2.5 and v.world.fall_net.respawns == falls, "%.2f m under the grass" % (p.y - here.y))
	var keep := e.ledger.plots
	e.ledger.plots = {}
	_ok("CE1", "planted: by the ground as it was made he would be lost", v.world.out_of_world(here) != "", v.world.out_of_world(here))
	e.ledger.plots = keep
	_ok("CE1", "by its shape it is a cellar", not cel().room_at(v, here).is_empty(), str(cel().room_at(v, here)))
	var c0 := purse()
	var r2 := await use_here(EarthWays.word("old_title_in"))
	await press("search")
	var got := purse() - c0
	var r3 := await use_here(EarthWays.word("old_title_in"))
	_ok("CE1", "coin on the shelf, and once only", r2.get("search", false) and got >= 70 and not r3.has("search"), "%d copper; %s" % [got, str(r3.keys())])


func _keeping(e: ValleyEarth) -> void:
	ValleyLand.of(v)._land_catch(slot, 4)
	var f0 := good("meat_fish")
	var r := await use_here(EarthWays.word("old_title_in"))
	await press("food")
	_ok("CE2", "food is put by in the cellar", r.get("food", false) and good("meat_fish") == 0 and f0 >= 4, "%d, then %d" % [f0, good("meat_fish")])
	var up := await use_here(EarthWays.word("old_title_in"))
	await press("climb")
	await frames(20)
	_ok("CE2", "and he is out in the open again", up.get("climb", false) and v.player_actor.global_position.y > cel().old_pos(v).y - 0.6, str(up.keys()))
	# The same food in a plain hole near by.
	ValleyLand.of(v)._land_catch(slot, 4)
	var hp := EarthWays.find_ground(v, "fishing_jetty", [-30.0, 34.0], 1.5)
	EarthWaysEarth.dig(v, -1, EarthWaysEarth.in_ground(v, EarthWaysEarth.slab(hp, Vector3(1, 0, 0), -0.5, 0.5, 0.5, hp.y + 0.5, hp.y - 0.75)), &"spade")
	await settle_ground()
	await go(hp + Vector3(0, 0, 1.4), 0.4)
	await use(hp, EarthWays.word("cache_title"), 1.2)
	await press("goods")
	await settle_ground()
	_ok("CE2", "the same food buried in a plain hole", good("meat_fish") == 0 and ways().cache._caches(v, slot).size() == 2, str(ways().cache._caches(v, slot)))
	ValleyLawLife.pass_minutes(v, 5 * 1440)
	await frames(30)
	await close_all()
	await wait_until(9, 16)
	await use(hp, EarthWays.word("cache_title_own"), 1.2)
	await press("take")
	var bad := good("meat_fish")
	_ok("CE2", "five days on, what lay in wet earth is spoilt", bad == 0 and ways().last_line.begins_with(EarthWays.word("cache_spoilt")), ways().last_line)
	var p := cel().old_pos(v)
	await put(Vector3(p.x + 0.9, p.y - 3.1, p.z + 0.6))
	var r3 := await use_here(EarthWays.word("old_title_in"))
	for id: String in r3:
		if id.begins_with("take:"):
			await press(id)
	_ok("CE2", "and what lay in the cellar is as good as it went in", good("meat_fish") == f0, "%d of %d; %s" % [good("meat_fish"), f0, ways().last_line])


## The middle of the stair's first step or of its last (four columns wide, first in the plan).
func _step_mid(plan: Array[Vector3i], first: bool) -> Vector3:
	var stair := plan.slice(0, EarthWaysCellar.stair_cells(int(EarthWaysCellar.num("floor_cells"))))
	var want := plan[0].y
	for c: Vector3i in stair:
		want = maxi(want, c.y) if first else mini(want, c.y)
	var sum := Vector3.ZERO
	var n := 0
	for c: Vector3i in (plan.slice(0, 4) if first else stair):
		if c.y == want:
			sum += EarthLedger.centre(c)
			n += 1
	return sum / float(maxi(n, 1))


## Level ground nobody holds, asked of the works' own rules.
func _lot(w: ValleyWorks) -> Vector3:
	for ring in range(24, 120, 4):
		for k in 24:
			var a := TAU * float(k) / 24.0
			var p := Vector2(roundf(cos(a) * ring * 4.0) * 0.25, roundf(sin(a) * ring * 4.0) * 0.25)
			w._keep_at = Vector2(INF, INF)
			w._gather_keep(p + Vector2(2, 2))
			var y := v.world.terrain_y_at(p.x + 2.0, p.y + 2.0)
			var ok := true
			for i in range(-3, 20):
				for jj in range(-3, 20):
					var q := p + Vector2(i, jj) * 0.25 + Vector2(0.125, 0.125)
					if ok and (absf(v.world.terrain_y_at(q.x, q.y) - y) > 0.01 or (i % 4 == 0 and jj % 4 == 0 and w.land_why(slot, q) != "")):
						ok = false
			if ok:
				var probe := PhysicsShapeQueryParameters3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(5.5, 3.0, 5.5)
				probe.shape = box
				probe.transform.origin = Vector3(p.x + 2.0, y + 2.0, p.y + 2.0)
				if v.world.get_world_3d().direct_space_state.intersect_shape(probe, 1).is_empty():
					return Vector3(p.x, y, p.y)
	return Vector3.INF


func _house(e: ValleyEarth) -> void:
	var w := ValleyWorks.of(v)
	EarthWays.pay(v, slot, 60)                       # setup: the tools and the goods of a hut; its keys are test_dg_works_e2e's
	w.buy_tool(slot)
	v.session.surfaces.credit_goods(slot, &"timber", 60)
	v.session.surfaces.credit_goods(slot, &"stone", 30)
	v.session.surfaces.credit_goods(slot, &"grain", 20)
	v.session.surfaces.credit_goods(slot, &"cloth", 10)
	EarthWays.pay(v, slot, 0)
	var o := _lot(w)
	_ok("CE3", "there is a lot for a hut", o.is_finite(), str(o))
	if not o.is_finite():
		return
	await put(o + Vector3(2.0, 0.1, 8.0))
	var said := ""
	for q: Array in [["wall", Vector3(1.0, 0, 0.02), 2], ["wall", Vector3(3.0, 0, 0.02), 2], ["wall", Vector3(0.02, 0, 1.0), 3], ["wall", Vector3(0.02, 0, 3.0), 3],
			["wall", Vector3(3.98, 0, 1.0), 1], ["wall", Vector3(3.98, 0, 3.0), 1], ["door", Vector3(1.0, 0, 3.98), 0], ["wall", Vector3(3.0, 0, 3.98), 0],
			["roof", Vector3(1, 0, 1), 0], ["roof", Vector3(3, 0, 1), 0], ["roof", Vector3(1, 0, 3), 0], ["roof", Vector3(3, 0, 3), 0], ["bed", Vector3(1, 0, 1), 0]]:
		var res := w.set_piece(slot, w.record_for(slot, String(q[0]), int(q[2]), o + (q[1] as Vector3)))
		if not bool(res["ok"]):
			said += "%s: %s; " % [q[0], res.get("line", "")]
	var bs := w.buildings(slot)
	_ok("CE3", "a hut stands", bs.size() == 1, said)
	if bs.is_empty():
		return
	var b: Dictionary = bs[0]
	var mid: Vector3 = b["centre"]
	await put(Vector3(mid.x + 0.6, o.y + 0.2, mid.z + 0.6))
	var raw := 0
	for way in 8:
		for c: Vector3i in cel()._plan_way(v, b, way):
			raw += int(not w.guard(slot, c).is_empty())
	var plan := cel().plan(v, slot, b)
	var under := 0
	for c: Vector3i in plan:
		under += int(not w.guard(slot, c).is_empty())
	_ok("CE3", "nothing of the plan is under a wall or the bed", plan.size() > 500 and under == 0, "%d cells, %d refused" % [plan.size(), under])
	_ok("CE3", "planted: before the guard is asked some of it would be", raw > 0, "%d" % raw)
	var spells := 0
	while spells < 6 and EarthWaysEarth.gone(v, plan) < 0.98:
		var r := await use_here(EarthWays.word("cellar_dig_title"))
		if not r.get("dig", false):
			print("    no dig: %s '%s' at %s" % [str(r), card_title(), str(v.player_actor.global_position)])
			break
		await press("dig")
		await settle_ground()
		spells += 1
		print("    spell %d: %.2f; '%s'" % [spells, EarthWaysEarth.gone(v, plan), ways().last_line.left(50)])
	_ok("CE3", "three spells dig it", spells == 3 and EarthWaysEarth.gone(v, plan) >= 0.98, "%d spells" % spells)
	var whole := 0
	for r: Dictionary in w.here(slot):
		if String(r["kind"]) != "roof":
			var rect := WorksRules.rect_of_rec(r).grow(0.2)
			for x in range(floori(rect.position.x), ceili(rect.end.x)):
				for z in range(floori(rect.position.y), ceili(rect.end.y)):
					var c := Vector3i(x, int(r["y"]) - int(r["foot"]) - 1, z)
					whole += int(rect.has_point(Vector2(float(x) + 0.5, float(z) + 0.5)) and not e.solid(c) and c.y < e.ledger.base_top(x, z))
	_ok("CE3", "the walls stand on whole ground, and the house is a house", whole == 0 and w.buildings(slot).size() == 1, "%d cells gone" % whole)
	# Down in it.
	var deep := Vector3.INF
	for c: Vector3i in plan:
		var pc := EarthLedger.centre(c)
		if not cel().room_at(v, Vector3(pc.x, pc.y - 0.1, pc.z)).is_empty():
			deep = Vector3(pc.x, pc.y, pc.z)
	_ok("CE3", "beside the stair is a cellar, by its shape", deep.is_finite(), str(deep))
	if not deep.is_finite():
		return
	var rm := cel().room_at(v, deep)
	var at: Vector3 = rm["at"]
	await put(Vector3(at.x, at.y + 0.1, at.z))
	var out := Vector3(plan[0].x * 0.25 + 0.125, o.y, plan[0].z * 0.25 + 0.125)
	_ok("CE3", "he can go down and come up", e.open_between(v.player_actor.global_position, out, 2) and e.open_between(out, at, 2), "%s to %s" % [str(out), str(at)])
	await close_all()
	var foot := _step_mid(plan, false)
	var head := _step_mid(plan, true)
	var l1 := await walk_keys(Vector3(foot.x, 0.0, foot.z), 0.3, 8.0)
	var p1 := v.player_actor.global_position
	await walk_keys(Vector3(head.x, 0.0, head.z), 0.3, 12.0)
	print("    the stair from %s to %s; to its foot %.2f short at %s, then at %s" % [str(foot), str(head), l1, str(p1), str(v.player_actor.global_position)])
	_ok("CE3", "and by key he walks up the stair", v.player_actor.global_position.y > o.y - 0.6, "%.2f, the floor %.2f" % [v.player_actor.global_position.y, o.y])
	await put(Vector3(at.x, at.y + 0.1, at.z))
	var stair := {}
	for c: Vector3i in plan.slice(0, EarthWaysCellar.stair_cells(int(EarthWaysCellar.num("floor_cells")))):
		if not e.solid(c):
			stair[c] = true
			e.ledger.set_cell(c, EarthStrata.SET_EARTH)
	_ok("CE3", "planted: with the stair filled in he cannot", not e.open_between(v.player_actor.global_position, out, 2))
	for c: Vector3i in stair:
		e.ledger.set_cell(c, EarthStrata.AIR)
	var g0 := good("timber")
	var r4 := await use_here(EarthWays.word("cellar_title"))
	await press("goods")
	_ok("CE4", "his goods are put by", r4.get("goods", false) and g0 > 0 and good("timber") == 0, str(r4.keys()))
	await save_load()
	e = ValleyEarth.of(v)
	await put(Vector3(at.x, at.y + 0.1, at.z))
	var r5 := await use_here(EarthWays.word("cellar_title"))
	for id: String in r5:
		if id.begins_with("take:"):
			await press(id)
	_ok("CE4", "after a load the room is there and the goods in it", good("timber") == g0 and EarthWaysEarth.gone(v, cel().plan(v, slot, ValleyWorks.of(v).buildings(slot)[0])) >= 0.98, "%d of %d; %s" % [good("timber"), g0, ways().last_line])

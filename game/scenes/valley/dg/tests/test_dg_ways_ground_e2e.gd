extends "res://scenes/valley/n/tests/test_n_siege_look_e2e.gd"
## Lane DG ways (d), (e), (f): the burying ground, the leaning cairn, his own cache, and what water and fire make of a
## ditch, from New Journey. Every step at a place is E and a button of its card; the ditch and the hole for the cache are
## dug through ValleyEarth as the hand's own blows dig them (its keys are test_dg_earth_e2e's).
##   GW1  the spade is bought from the box
##   GW2  a grave is dug and the man laid in it (fault: before the hole is deep enough he cannot be); the earth is whole again;
##        his kin hear of it and think better of him
##   GW3  a mound robbed: a crime (Desecrate), coin, an open grave, and each day more people have heard
##   GW4  put back: the grave closed, the coin gone, the talk ended
##   GW5  the cairn: the paper tells of it, two spells find the chest, coin and something wrapped; once only
##   GW6  his own cache: 50 in a hole he dug, the ground closed over it; found again after a save and load, once only
##   GW7  a ditch by the river fills to the river's level (fault: dry before), a swimmer's question says so, a bank keeps
##        it out, and it is wet again after a load
##   GW8  a trench by a house is gone from the house's own matter when it wakes for a fire
##   GW9  zero script errors
## godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_ways_ground_e2e.gd

const StandIn := preload("res://scenes/valley/dg/tests/earth_stand_in.gd")


func ways() -> EarthWays:
	return EarthWays.of(v)


func st() -> EarthWaysSave.State:
	return EarthWaysSave.state_of(v.session)


func purse() -> int:
	return EarthWays.purse(v, slot)


func ground_whole(cells: Array[Vector3i]) -> bool:
	return EarthWaysEarth.gone(v, cells) == 0.0


func settle_ground() -> void:
	var e := EarthWaysEarth.node(v)
	if e != null and e.has_method(&"settle"):
		e.call(&"settle")
	await frames(45)                      # the ways look again twice a second


## Walks up to `at`, looks at it, and presses E until the card `title` is open. The choices and whether they are open.
func use(at: Vector3, title: String, stop := 1.0) -> Dictionary:
	await close_all()
	await go(at, stop)
	for _i in 5:
		look_at(at)
		await frames(2)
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


func press(id: String) -> void:
	LJ.press_card(v, id)
	await frames(6)


func save_load() -> void:
	await close_all()
	await LJ.press(self, v, &"quick_save")
	await frames(3)
	await LJ.press(self, v, &"quick_load")
	await frames(60)
	await settle_ground()


func _run() -> void:
	print("== lane DG: graves, a cairn, a cache, a ditch ==")
	var j: Dictionary = await LJ.begin(self, "dg_ground")
	v = j.get("v")
	launcher = j.get("launcher")
	_ok("BOOT", "New Journey reaches the walked valley", bool(j.get("ok", false)) and ways() != null, String(j.get("error", "")))
	if v == null:
		await _finish()
		quit(_failed)
		return
	v.enable_autosave = false
	slot = v.local_slot
	if EarthWaysEarth.node(v) == null:
		StandIn.under(v)
		print("  (no ValleyEarth in this tree: the stand-in holds the ground)")
	await frames(30)
	await close_all()
	await wait_until(9, 16)
	EarthWays.pay(v, slot, 120)                      # setup: a purse
	var gv := ways().grave
	var pl := gv.places(v)
	print("  the burying ground: %s; the dead %s; his kin %s; the cairn %s" % [str(pl.get("spade")), gv.dead_name(v), v.session.deeds.store.display_name(gv.kin(v)), str(ways().cache.hoard_pos(v))])
	_ok("BOOT", "the burying ground, the dead man's kin and the cairn have their places", not pl.is_empty() and gv.kin(v) != 0 and ways().cache.hoard_pos(v).is_finite())

	# ---- GW1
	var c0 := purse()
	await use(pl.spade, EarthWays.word("ground_title"), 0.7)
	await press("buy")
	_ok("GW1", "the spade is bought from the box", EarthWays.best_tool(v, slot) == "spade" and purse() == c0 - 14, "%d to %d" % [c0, purse()])

	# ---- GW2
	var hole := gv.hole(v, gv.new_grave(v))
	var r := await use(pl.dead, EarthWays.word("dead_title"), 0.9)
	_ok("GW2", "FAULT held: he cannot be laid in ground nobody has opened", r.get("lay", true) == false and r.get("dig", false), str(r))
	await press("look")
	var clue := int(st().of_slot(slot).get("clue", 0)) == 1
	var spells := 0
	while spells < 6 and EarthWaysEarth.gone(v, hole) < 0.95:
		if not ("dig" in LJ.card_ids(v)):
			await use(pl.dead, EarthWays.word("dead_title"), 0.9)
		await press("dig")
		spells += 1
		print("    spell %d: %.2f open; %s; he is %.1f m off; '%s'" % [spells, EarthWaysEarth.gone(v, hole), str(LJ.card_ids(v)), v.player_actor.global_position.distance_to(pl.dead), ways().last_line.left(60)])
	await settle_ground()
	var deep := EarthWaysEarth.gone(v, hole)
	if not ("lay" in LJ.card_ids(v)):
		await use(pl.dead, EarthWays.word("dead_title"), 0.9)
	var k := gv.kin(v)
	var pid: int = v.session.deeds.person_of(slot)
	var op0: int = v.session.deeds.store.opinion(k, pid)
	await press("lay")
	await settle_ground()
	_ok("GW2", "a grave is dug and he is laid in it, and the earth is whole again", deep >= 0.95 and String(st().part("dead").state) == "buried" and ground_whole(hole),
		"%d spells, %d cells, %.2f deep, then %.2f open, state %s" % [spells, hole.size(), deep, EarthWaysEarth.gone(v, hole), st().part("dead").state])
	ValleyLawLife.pass_minutes(v, 420)
	await frames(60)
	var op1: int = v.session.deeds.store.opinion(k, pid)
	_ok("GW2", "his kin hear who did it", op1 - op0 >= 250 and ways().lines.any(func(l: String) -> bool: return l.contains("told who buried")), "%d to %d" % [op0, op1])

	# ---- GW3
	await wait_until(9, 16)
	var m1: Vector3 = (pl.mounds as Array)[1]
	EarthWaysEarth.dig(v, slot, gv.hole(v, m1), &"spade")
	_ok("GW3", "FAULT held: a stray stroke opens no grave", EarthWaysEarth.gone(v, gv.hole(v, m1)) == 0.0)
	var dlog: Array = v.session.deeds.log
	var n0 := dlog.size()
	var c1 := purse()
	await use((pl.mounds as Array)[1], EarthWays.word("mound_title"), 0.8)
	await press("rob")
	await settle_ground()
	var last: Dictionary = v.session.deeds.log[-1]
	var took := purse() - c1
	_ok("GW3", "a mound robbed is a crime, and pays", String(last.kind) == "Desecrate" and v.session.deeds.log.size() > n0 and took >= 18 and took <= 46, "%d coppers, witnesses %d" % [took, (last.witnesses as Array).size()])
	_ok("GW3", "the grave lies open", EarthWaysEarth.gone(v, gv.hole(v, (pl.mounds as Array)[1])) >= 0.95)
	var ev := int(last.event)
	var know0 := _know(ev)
	ValleyLawLife.pass_minutes(v, 1440)
	await frames(60)
	_ok("GW3", "a day on more people have heard who did it", _know(ev) >= know0 + 3, "%d to %d" % [know0, _know(ev)])

	# ---- GW4
	await wait_until(9, 16)
	var c2 := purse()
	await use((pl.mounds as Array)[1], EarthWays.word("mound_title"), 0.8)
	await press("mend")
	await settle_ground()
	_ok("GW4", "put back and closed, and the talk ends", purse() == c2 - took and ground_whole(gv.hole(v, (pl.mounds as Array)[1])) and (st().of_slot(slot).get("curse", {}) as Dictionary).is_empty(),
		"%d to %d (took %d), %.2f open, curse %s, '%s'" % [c2, purse(), took, EarthWaysEarth.gone(v, gv.hole(v, (pl.mounds as Array)[1])), str(st().of_slot(slot).get("curse", {})), ways().last_line.left(50)])
	var know1 := _know(ev)

	# ---- GW5
	var hp := ways().cache.hoard_pos(v)
	var c3 := purse()
	await use(hp, EarthWays.word("hoard_title"))
	await press("dig")
	var first := ways().last_line
	await press("dig")
	await settle_ground()
	var hit := ways().last_line == EarthWays.word("hoard_hit")
	if not ("open" in LJ.card_ids(v)):
		await use(hp, EarthWays.word("hoard_title"))
	await press("open")
	var got := purse() - c3
	_ok("GW5", "the paper told of the cairn; the second spell knocks on wood; the chest pays", clue and first == EarthWays.word("hoard_dug") and hit and got >= 60, "%d coppers: %s" % [got, ways().last_line])
	var c4 := purse()
	var r5 := await use(hp, EarthWays.word("hoard_title"))
	_ok("GW5", "FAULT held: only once", not r5.has("open") and not r5.has("dig") and purse() == c4, str(r5))

	# ---- GW6
	var at := _soft_ground()
	var blows := await _dig_by_hand(at)
	await settle_ground()
	_ok("GW6", "he digs a hole with the spade in his hands (dig_tool, attack)", EarthWaysEarth.dug_depth(v, at.x, at.z) >= 0.49, "%d blows, %.2f m deep" % [blows, EarthWaysEarth.dug_depth(v, at.x, at.z)])
	if EarthWaysEarth.dug_depth(v, at.x, at.z) < 0.49:
		_dig_box(at, 0.4, 0.75)                  # (no hand in this tree)
	var c5 := purse()
	await use(at, EarthWays.word("cache_title"), 1.1)
	await press("coin:50")
	await settle_ground()
	var caches: Array = st().of_slot(slot).get("caches", [])
	_ok("GW6", "50 go into the hole and the earth over them", purse() == c5 - 50 and caches.size() == 1 and EarthWaysEarth.dug_depth(v, at.x, at.z) < 0.01, "%d to %d, %s" % [c5, purse(), str(caches)])
	await save_load()
	var c6 := purse()
	await use(at, EarthWays.word("cache_title_own"), 1.1)
	await press("take")
	await settle_ground()
	_ok("GW6", "after a load he finds it and digs it up again", purse() == c6 + 50 and (st().of_slot(slot).get("caches", [1]) as Array).is_empty(), "%d to %d: %s" % [c6, purse(), ways().last_line])

	# ---- GW7
	var bank := _bank()
	_ok("GW7", "a bank to dig from is found", not bank.is_empty(), str(bank))
	if not bank.is_empty():
		var p: Vector2 = bank.p
		var d: Vector2 = bank.d
		var far := p + d * 2.2
		var dry := _water(far) == -INF
		var lvl: float = bank.level
		var cut := _ditch(p, d, 2.4, lvl - 0.6)
		await settle_ground()
		await frames(60)
		_ok("GW7", "FAULT held: dry before; dug from the river it fills to the river's level", dry and is_equal_approx(_water(far), lvl), "%d cells, level %.2f, at the far end %.2f, %d columns" % [cut, lvl, _water(far), ways().ditch.wet.size()])
		await save_load()
		_ok("GW7", "wet again after a load", is_equal_approx(_water(far), lvl))
		var wall := _ditch_cells(p + d * 1.0, d, 0.6, lvl - 0.6)
		var e := EarthWaysEarth.node(v)
		wall.sort_custom(func(a1: Vector3i, b1: Vector3i) -> bool: return a1.y < b1.y)
		for c: Vector3i in wall:
			e.call(&"set_block", slot, c, EarthWaysEarth.MAT_EARTH)
		await settle_ground()
		await frames(60)
		_ok("GW7", "a bank set across it keeps the river out behind", _water(far) == -INF and ways().ditch.wet.size() > 0, "%d columns still wet" % ways().ditch.wet.size())

	# ---- GW8
	var sp := v._valley_spells()
	sp.sync_build = true
	await frames(40)
	var spot := _yard_spot(sp)
	_ok("GW8", "there is a cottage in whose yard one may dig", not spot.is_empty(), str(spot))
	var yard: Vector3 = spot.get("at", Vector3.ZERO)
	var hx: Transform3D = spot.get("xf", Transform3D.IDENTITY)
	var took8 := _dig_box(yard, 0.5, 0.5)
	await settle_ground()
	await frames(40)
	print("    the trench: %.2f m deep of %d cells" % [EarthWaysEarth.dug_depth(v, yard.x, yard.z), took8])
	var site := sp.ensure_site_near(hx.origin)
	await frames(10)
	var bared := 0
	if site != null:
		var c0m := site.region.cell_of(site.to_local(Vector3(yard.x, EarthWaysEarth.base_y(v, yard.x, yard.z) - 0.1, yard.z)))
		for dx in range(-6, 7):
			if site.region.inside_cell(c0m + Vector3i(dx, 0, 0)) and int(site.region.sim.get_cell(c0m + Vector3i(dx, 0, 0))) == 0:
				bared += 1
		print("    its box %s holds the trench: %s" % [str(EarthWaysDitch._yard(site)), EarthWaysDitch._yard(site).has_point(Vector2(yard.x, yard.z))])
	_ok("GW8", "a trench by a cottage is gone from the cottage's matter when it wakes", site != null and bared >= 12, "%d of 13 cells open, %d taken out, site %s" % [bared, ways().ditch.bared, site.site_id if site != null else "none"])
	_ok("GW4", "nobody new has heard of the grave since it was mended", _know(ev) <= know1 + 2, "%d, %d" % [know1, _know(ev)])
	_ok("GW9", "0 SCRIPT ERROR in the run", trap.count == 0, str(trap.lines))
	await _finish()
	quit(_failed)


## Open ground in a cottage's yard, the side away from its wall, where a player's own spade is let in: {at, xf}.
func _yard_spot(sp: ValleySpellCaster) -> Dictionary:
	var e := EarthWaysEarth.node(v)
	for row: Dictionary in v.world.landscape.site_plan.sites:
		if String(row.type) != "cottage":
			continue
		var hx := sp.site_xf(row)
		for z: float in [5.0, 5.5, 6.0, 6.5, 4.6]:
			for x: float in [0.0, 1.5, -1.5, 3.0, -3.0]:
				var at: Vector3 = hx * Vector3(x, 0.0, z)
				var may := true
				for o: Vector2 in [Vector2(-0.4, -0.4), Vector2(0.4, -0.4), Vector2(-0.4, 0.4), Vector2(0.4, 0.4)]:
					var y := EarthWaysEarth.base_y(v, at.x + o.x, at.z + o.y)
					may = may and bool((e.call(&"may_dig", slot, EarthWaysEarth.cell_of(Vector3(at.x + o.x, y - 0.1, at.z + o.y))) as Dictionary).ok)
				if may:
					return {"at": at, "xf": hx, "id": row.id}
	return {}


func _know(ev: int) -> int:
	var s: Object = v.session.deeds.store
	var n := 0
	for id: int in s.persons.keys():
		if not s.is_player(id) and not (s.info_row(id, ev) as Dictionary).is_empty():
			n += 1
	return n


func _tap(action: StringName) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		ev.strength = 1.0 if down else 0.0
		Input.parse_input_event(ev)
		await frames(1)


## A place west of the quarry where a spade bites as deep as the hole goes, and nobody minds.
func _soft_ground() -> Vector3:
	var e := ValleyEarth.of(v)
	for r in range(0, 60, 4):
		for a in 12:
			var o := Vector2(-26.0, 20.0) + Vector2.from_angle(TAU * float(a) / 12.0) * float(r)
			var p := EarthWays.find_ground(v, "old_quarry", [o.x, o.y], 1.5)
			if not p.is_finite():
				continue
			var c := EarthWaysEarth.cell_of(p)
			var soft := true
			for k in 12:
				var x := c.x - k % 2
				var z := c.z - (k / 2) % 2
				var q := Vector3i(x, e.ledger.top(x, z) - 1 - k / 4, z)
				var may := e.may_dig(slot, q)
				soft = soft and EarthStrata.is_loose(e.material(q)) and bool(may["ok"]) and StringName(may["deed"]) == &""
			if soft:
				return p
	return EarthWays.find_ground(v, "old_quarry", [-26.0, 20.0], 1.5)


## A hole half a metre square and as deep, blow by blow: the tool taken out, the eye on each cell, the attack key.
func _dig_by_hand(at: Vector3, deep := 0.49, rounds := 40) -> int:
	var e := EarthWaysEarth.node(v)
	if e == null or not e.has_method(&"hand") or not InputMap.has_action(&"dig_tool"):
		return 0
	for _i in 5:                             # he robbed a grave today: the captain may walk up and stop him on the way
		await close_all()
		await go(at, 1.5)
		if v.player_ctrl.input_enabled:
			break
		print("  (info) stopped by '%s': %s" % [card_title(), LJ.card_ids(v)])
		await press("arrest:pay")            # and has his answer, or he asks again at the next step
	var h: Object = e.call(&"hand", slot)
	for _i in 4:
		if StringName(h.get(&"held")) == &"spade":
			break
		await _tap(&"dig_tool")
		await frames(20)
	var n0 := int(h.get(&"strokes"))
	var c0 := EarthWaysEarth.cell_of(at)
	var view: StringName = v.player_ctrl.view
	v.player_ctrl.set_view(&"fp")
	await frames(10)
	var last_best := 1 << 20
	var stuck := 0
	for _round in rounds:
		var aim := Vector3i.ZERO
		var best := -1000
		for k in 4:
			var x := c0.x - k % 2
			var z := c0.z - k / 2
			var y := EarthWaysEarth.cell_of(Vector3(0.0, EarthWaysEarth.ground_y(v, (x + 0.5) * 0.25, (z + 0.5) * 0.25) - 0.05, 0.0)).y
			if y > best:
				best = y
				aim = Vector3i(x, y, z)
		if EarthWaysEarth.base_y(v, at.x, at.z) - float(best + 1) * 0.25 >= deep:
			break
		stuck = stuck + 1 if best >= last_best else 0
		last_best = best
		if stuck > 0 and stuck % 8 == 0:             # on a slope the hole's rim hides its floor from one side: he walks round it
			await go(at + Vector3.FORWARD.rotated(Vector3.UP, float(stuck / 8) * PI * 0.5) * 1.0, 0.3)
		for _k in 4:
			var from: Vector3 = v.player_ctrl.aim_ray()["origin"]
			var d := (EarthWaysEarth.centre_of(aim) + Vector3(0.0, 0.12, 0.0) - from).normalized()
			v.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
			v.player_ctrl.cam_pitch = asin(clampf(d.y, -1.0, 1.0))
			await frames(6)
		for _w in 400:
			if not v.player_actor.fsm.is_busy() and v.player_actor.vitals.stamina > 12.0:
				break
			await frames(1)
		var had := int(h.get(&"strokes"))
		await _tap(&"attack")
		for _w in 120:
			if int(h.get(&"strokes")) > had:
				break
			await frames(1)
		await frames(2)
		if _round < 4:
			print("  (info) wanted %s, the eye on %s, struck %s: %s" % [aim, (h.get(&"target") as Dictionary).get("cell"), (h.get(&"_mark") as Dictionary).get("cell"), h.get(&"last")])
	v.player_ctrl.set_view(view)
	var blows := int(h.get(&"strokes")) - n0
	print("  (info) %d blows at %s on %s; he said '%s'" % [blows, at, EarthStrata.NAMES.get(ValleyEarth.of(v).material(c0 + Vector3i.DOWN), "?"), h.get(&"last_line")])
	if blows == 0:
		print("  (info) no blow: at %s, he %s, held '%s', target %s, awake %s, stamina %.0f, said '%s', input %s, stowed %s" % [at, v.player_actor.global_position, h.get(&"held"),
			h.get(&"target"), h.call(&"_awake"), v.player_actor.vitals.stamina, h.get(&"last_line"), v.player_ctrl.input_enabled, v.hands_stowed_by])
	for _i in 4:
		if StringName(h.get(&"held")) == &"":
			break
		await _tap(&"dig_tool")
		await frames(20)
	return blows


func _dig_box(at: Vector3, half: float, deep: float) -> int:
	var y := EarthWaysEarth.base_y(v, at.x, at.z)
	var cells := EarthWaysEarth.in_ground(v, EarthWaysEarth.slab(Vector3(at.x, y, at.z), Vector3(1.0, 0.0, 0.0), -half, half, half, y + 0.5, y - deep))
	EarthWaysEarth.dig(v, slot, cells, &"spade")
	return cells.size()


func _water(p: Vector2) -> float:
	return v.world.query_water_y(Vector3(p.x, 0.0, p.y))


## A place on the river's bank where low ground runs away from the water: {p (the first dry step), d (away), level}.
func _bank() -> Dictionary:
	var w := v.world
	var e_node := EarthWaysEarth.node(v)
	var why := {}
	for ix in range(-240, 241, 4):
		for iz in range(-170, 241, 2):
			var p := Vector2(ix, iz)
			var e := w.river_edge_at(p.x, p.y)
			if e < 0.3 or e > 2.0:
				continue
			var g := Vector2(w.river_edge_at(p.x + 0.5, p.y) - w.river_edge_at(p.x - 0.5, p.y), w.river_edge_at(p.x, p.y + 0.5) - w.river_edge_at(p.x, p.y - 0.5))
			if g.length() < 0.2:
				why["flat"] = int(why.get("flat", 0)) + 1
				continue
			var d := g.normalized()
			for k in 20:                             # back to the last dry column
				if is_finite(_water(p - d * 0.25)):
					break
				p -= d * 0.25
			var lvl := _water(p - d * 0.25)
			if not is_finite(lvl) or is_finite(_water(p)):
				why["dry"] = int(why.get("dry", 0)) + 1
				continue
			var bad := ""
			for s: float in [0.0, 0.8, 1.6, 2.4]:
				var q := p + d * s
				var y := EarthWaysEarth.base_y(v, q.x, q.y)
				if y > lvl + 2.0:
					bad = "high"
				elif s > 0.7 and y <= lvl:
					bad = "low"
				elif s > 0.7 and e_node.has_method(&"may_dig") and not bool((e_node.call(&"may_dig", slot, EarthWaysEarth.cell_of(Vector3(q.x, y - 0.1, q.y))) as Dictionary).ok):
					bad = "may not"
			if bad == "":
				return {"p": p, "d": d, "level": lvl}
			why[bad] = int(why.get(bad, 0)) + 1
	print("    no bank: %s" % str(why))
	return {}


func _ditch_cells(p: Vector2, d: Vector2, length: float, floor_y: float) -> Array[Vector3i]:
	var at := Vector3(p.x, 0.0, p.y)
	return EarthWaysEarth.in_ground(v, EarthWaysEarth.slab(at, Vector3(d.x, 0.0, d.y), -0.1, length, 0.45, floor_y + 3.0, floor_y))


func _ditch(p: Vector2, d: Vector2, length: float, floor_y: float) -> int:
	var cells := _ditch_cells(p, d, length, floor_y)
	EarthWaysEarth.dig(v, -1, cells, &"spade")
	return cells.size()

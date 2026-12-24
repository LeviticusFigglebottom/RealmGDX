extends "res://scenes/valley/dg/tests/dg_alive_base.gd"
## Lane DG alive: walls are walls for all (docs/cloud/dg/BUILD.md). In the walked valley, from New Journey: a house, a
## fence and a pit of the player's own, and the valley's real walkers sent straight at them: Belorgard's residents, foes
## of the encounters, his war band's way of walking, wolves' and deer's, yard hens, his horse.
##   ROUND    residents walk round a house, none is ever inside a wall
##   DOOR     sent into it they go in at the door, which opens before them and shuts after
##   AGAIN    a wall set across a walk under way, and a wall taken down: the way is asked again
##   STAND    a wall put round somebody who stands: he comes out of it
##   SHUT     walled in with no door he calls to be let out, says so when spoken to, and goes when a wall falls
##   FOES     footmen reach a man inside by the door; a shut door stops a beast, and it does not hang in the wall
##   BEASTS   a deer that bolts, hens in the yard
##   HORSE    she comes round the house to who calls her
##   PIT      a dug pit: walked round; whoever stands where it is dug climbs out, on the ground all the while
##   CART     a ditch dug through an arterial road: its cart is never over it (planted: RoadBreaks.off)
##   HITCH    what it costs the main thread
##   SAVE     after save, title and Continue the walls and the pit still stand in their way
## The fault: HandBars.on = false (as it was). A body is inside when its middle is within 0.16 m of a piece's own solid box.
## Run: godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_alive_walls_e2e.gd

const DT := 0.05

var o := Vector3.ZERO
var ai: AiDirector = null


func suite_name() -> String:
	return "DG_ALIVE_WALLS_E2E"


func undo_faults() -> void:
	HandBars.on = true
	RoadBreaks.off = false
	ValleyWorks.planted = &""
	ValleyEarth.planted = &""


func play() -> void:
	o = find_ground(14.0, 14.0, 1.0)
	if not o.is_finite():
		ok("GROUND", "there is ground to build on", false, false)
		return
	await stand(o + Vector3(7.0, 0.0, 26.0))
	lv.set_process(false)
	lv.set_physics_process(false)
	o += Vector3(5.0, 0.0, 5.0)
	print("  building at %s" % o)
	if lv.ai_director == null:
		lv._mount_ai_stack(true)
	ai = lv.ai_director
	ai.clock.set_free_running()
	ai.clock.set_minute(11.0 * 60.0)
	WalkRound.sync(ai.nav)
	while ai.nav.warm(1000000):
		pass
	ai.tick(DT)
	var whole := raise(o)
	w.set_physics_process(true)
	ok("HOUSE", "a house of 4 x 4 m stands, and its walls are known to the walkers", whole and not HandBars.nothing() and HandBars.barred(Vector2(o.x + 2.0, o.z)),
		HandBars.barred(Vector2(o.x + 2.0, o.z + 2.0)), "%d pieces, %d squares" % [w.here(slot).size(), HandBars._near.size()])
	_round()
	await _door()
	_again()
	_stand_in_it()
	_shut_in()
	await _foes()
	_beasts()
	await _horse()
	_pit()
	_cart()
	_hitch()
	await _save()


func _c(x: float, z: float) -> Vector2:
	return Vector2(o.x + x, o.z + z)


func _folk(n: int) -> Array[ValleyResidents.Agent]:
	var out: Array[ValleyResidents.Agent] = []
	for a: ValleyResidents.Agent in ai.residents.agents:
		if out.size() < n and a.age != "child":
			out.append(a)
	return out


## Residents sent from `from` to `to` on their own legs. {inside, arrived, metres, worst_y}: how often one was in a wall.
func _walk(from: Array[Vector2], to: Array[Vector2], most_s := 60.0, midway := Callable()) -> Dictionary:
	var them := _folk(from.size())
	var rects := footprints()
	for i in them.size():
		var a := them[i]
		a.pos = ai.places.ground(from[i])
		a.put = a.pos
		a.base = from[i]
		a.aside = StepAside.new()
		a.seat_id = ""
		a.act = {}
		a.row = []
		a.walk = null
		a.final_phase = ValleyResidents.PH_AT
		ai.residents._route(a, to[i])
	var got := {"inside": 0, "arrived": 0, "metres": 0.0, "off_ground": 0, "steps": 0}
	var was: Array[Vector2] = from.duplicate()
	for k in int(most_s / DT):
		if midway.is_valid() and k == 40:
			midway.call()
			rects = footprints()
		var going := false
		for i in them.size():
			var a := them[i]
			ai.residents._tick_agent(a, DT)
			var p := Vector2(a.pos.x, a.pos.z)
			got["inside"] = int(got["inside"]) + (1 if inside_one(rects, p) else 0)
			got["metres"] = float(got["metres"]) + p.distance_to(was[i])
			was[i] = p
			going = going or a.phase == ValleyResidents.PH_WALK
			if absf(a.pos.y - lv.world.ground_y_at(p.x, p.y)) > 0.3:
				got["off_ground"] = int(got["off_ground"]) + 1
			got["steps"] = int(got["steps"]) + 1
		w._doors()
		if not going:
			break
	for i in them.size():
		if was[i].distance_to(to[i]) < 0.7:
			got["arrived"] = int(got["arrived"]) + 1
	return got


func _round() -> void:
	var from: Array[Vector2] = []
	var to: Array[Vector2] = []
	for i in 6:
		from.append(_c(-0.6 + float(i), 8.0))
		to.append(_c(4.4 - float(i), -4.0))
	var r := _walk(from, to)
	HandBars.on = false
	var f := _walk(from, to)
	HandBars.on = true
	ok("ROUND", "six residents sent straight at the house walk round it and come where they were going", int(r["inside"]) == 0 and int(r["arrived"]) == 6, int(f["inside"]) == 0,
		"%d times in a wall (without: %d), %.0f m walked for %.0f m straight" % [r["inside"], f["inside"], r["metres"], f["metres"]])


func _door_node() -> WorksDoor:
	for k: String in w._door_keys:
		return w._door_node(k)
	return null


func _door() -> void:
	var d := _door_node()
	var from: Array[Vector2] = [_c(9.0, 6.0), _c(2.0, -3.0)]
	var to: Array[Vector2] = [_c(1.5, 1.6), _c(3.0, 2.8)]
	var before := d.is_open
	var r := _walk(from, to)
	var opened := d.is_open and not before
	var in_house := int(r["arrived"]) == 2
	var end := Time.get_ticks_msec() + 4000
	while d.is_open and Time.get_ticks_msec() < end:
		await frames(2)
		w._doors()
	HandBars.on = false
	var f := _walk(from, to)
	HandBars.on = true
	ok("DOOR", "sent into the house they go in at the door, never through a wall", in_house and int(r["inside"]) == 0, int(f["inside"]) == 0,
		"%d of 2 inside, %d times in a wall (without: %d)" % [r["arrived"], r["inside"], f["inside"]])
	ok("DOOR", "the door swung open before them and shut after them", opened and not d.is_open, before)
	# and out again
	var out := _walk([_c(1.5, 1.6)] as Array[Vector2], [_c(2.0, -3.0)] as Array[Vector2])
	ok("DOOR", "and out by it again, round to the back of the house", int(out["arrived"]) == 1 and int(out["inside"]) == 0, float(out["metres"]) < 6.0, "%.1f m" % float(out["metres"]))


func _again() -> void:
	var from: Array[Vector2] = [_c(-3.0, 7.0), _c(-3.4, 8.0)]
	var to: Array[Vector2] = [_c(-3.0, -4.0), _c(-3.4, -4.0)]
	var ids: Array[int] = []
	var set_them := func() -> void:
		for x: float in [-4.0, -2.0]:
			ids.append(put("wall_stone", o + Vector3(x, 0.0, 2.0), 0))
	var r := _walk(from, to, 60.0, set_them)
	var there := ids.size() == 2 and not ids.has(0)
	HandBars.on = false
	var f := _walk(from, to)
	HandBars.on = true
	ok("AGAIN", "a wall is set across their walk: they look for their way again and go round it", there and int(r["arrived"]) == 2 and int(r["inside"]) == 0, int(f["inside"]) == 0,
		"%d times in it (without: %d), %.1f m" % [r["inside"], f["inside"], r["metres"]])
	var down := func() -> void:
		for id in ids:
			w.take_down(slot, id)
	var stood := _walk(from, to)
	var g := _walk(from, to, 60.0, down)
	ok("AGAIN", "taken down while they are on their way round it, it is walked straight through again", int(g["arrived"]) == 2 and float(g["metres"]) < float(stood["metres"]) - 0.2 and w.piece(slot, ids[0]).is_empty(),
		float(g["metres"]) < float(f["metres"]) - 0.5, "%.1f m, round it %.1f m, straight %.1f m" % [g["metres"], stood["metres"], f["metres"]])


func _stand_in_it() -> void:
	var a := _folk(1)[0]
	var out := {}
	for on: bool in [true, false]:
		HandBars.on = on
		var p := _c(-3.0, 2.0)
		a.pos = ai.places.ground(p)
		a.put = a.pos
		a.base = p
		a.target = p
		a.phase = ValleyResidents.PH_AT
		a.act = {}
		a.short_v = -1
		w.planted = &"no_people"
		var id := put("wall", o + Vector3(-3.0, 0.0, 2.0), 0)
		var rects := footprints()
		for _k in 60:
			ai.residents._tick_agent(a, DT)
		out[on] = inside_one(rects, Vector2(a.pos.x, a.pos.z))
		w.planted = &""
		if id != 0:
			w.take_down(slot, id)
		else:
			out[on] = on
	HandBars.on = true
	ok("STAND", "a wall comes up where somebody stands: he steps out of it, and stays out", not bool(out[true]), not bool(out[false]))


## Four bays round a resident, no door.
func _shut_in() -> void:
	var a := _folk(1)[0]
	var mid := _c(-3.0, 1.0)
	a.pos = ai.places.ground(mid)
	a.put = a.pos
	a.base = mid
	a.aside = StepAside.new()
	a.seat_id = ""
	a.act = {}
	a.row = []
	a.walk = null
	a.phase = ValleyResidents.PH_AT
	a.final_phase = ValleyResidents.PH_AT
	a.target = mid
	var ids: Array[int] = []
	var open3 := false
	for side: Array in [[Vector3(-3.0, 0.0, 0.0), 2], [Vector3(-3.0, 0.0, 2.0), 0], [Vector3(-4.0, 0.0, 1.0), 3], [Vector3(-2.0, 0.0, 1.0), 1]]:
		if ids.size() == 3:
			open3 = not HandBars.shut_in(mid)
		ids.append(put("wall_stone", o + (side[0] as Vector3), int(side[1])))
	ok("SHUT", "with one side open he is not shut in", open3, not HandBars.shut_in(mid), "%s" % str(ids))
	var goal := _c(-3.0, 9.0)
	var homeward := func(ticks: int) -> void:
		ai.residents._route(a, goal)
		a.final_phase = ValleyResidents.PH_INDOORS                     # his evening: bound for home
		for _k in ticks:
			ai.residents._tick_agent(a, DT)
	HandBars.on = false                              # planted: as it was, he goes home through the wall
	homeward.call(600)
	var through := a.phase == ValleyResidents.PH_INDOORS
	HandBars.on = true
	a.pos = ai.places.ground(mid)
	a.put = a.pos
	a.base = mid
	a.walk = null
	a.short_v = -1
	a.phase = ValleyResidents.PH_AT
	homeward.call(200)
	var early := a.phase == ValleyResidents.PH_INDOORS
	var gate := ai.residents.gate
	var had := gate.log.size()
	gate.now_s += 60.0
	OS.delay_msec(30)
	for _k in 40:
		ai.residents.tick_barks(DT, a.pos + Vector3(0.0, 0.0, 4.0), Vector3(0, 0, -1))
		OS.delay_msec(1)
	var calls: Array = ValleyWorks.cfg()["words"]["shut_call"]
	var said := func(from: int) -> bool: return gate.log.slice(from).any(func(r: Dictionary) -> bool: return String(r["speaker"]) == a.speaker and calls.has(r["text"]))
	ok("SHUT", "walled in with no door he stays there and calls to be let out", not ids.has(0) and a.phase == ValleyResidents.PH_AT and Vector2(a.pos.x, a.pos.z).distance_to(mid) < 1.0 and said.call(had),
		not through, "phase %s, shut in %s: %s" % [a.phase, a.shut_in, str(gate.log.slice(had).map(func(r: Dictionary) -> String: return String(r["text"])))])
	# spoken to
	var talk := ValleyTalk.of(lv)
	var npc := talk._person_for({"key": a.key, "name": a.speaker, "pos": a.pos, "role": String(a.person.get("role", "")), "age": a.age, "activity": a.activity})
	var words: Array = ValleyWorks.cfg()["words"]["shut_talk"]
	var tells := func() -> bool:
		var resp := {"npc": npc, "lines": []}
		talk._shut_in_line(resp, npc)
		return (resp["lines"] as Array).any(func(l: Dictionary) -> bool: return words.has(l["text"]))
	var told: bool = tells.call()
	# a wall falls
	w.take_down(slot, ids[1])
	var told2: bool = tells.call()
	ok("SHUT", "spoken to, that is what he says; with a wall down he does not", npc != 0 and told and not told2, told == told2)
	for _k in 600:
		ai.residents._tick_agent(a, DT)
	ok("SHUT", "and he goes home", a.phase == ValleyResidents.PH_INDOORS and Vector2(a.base.x, a.base.y).distance_to(goal) < 1.0, early, "%.1f m from where he was bound" % a.base.distance_to(goal))
	for id in ids:
		if not w.piece(slot, id).is_empty():
			w.take_down(slot, id)


# ------------------------------------------------------------------ those who fight

func _footman(id: String, at: Vector2) -> Dictionary:
	return lv.combat_encounters.spawn_battle_fighter({"id": id, "display_name": "Footman", "kind": "soldier", "faction": "realm_9", "role": &"guard", "gear_kit": &"sergeant",
		"archetype": "falchion", "material_tier": "iron", "shield_kind": "heater", "armor_type": "mail", "armor_dr": 0.1, "impact_material": "metal", "person_seed": hash(id) & 0xFFFF,
		"brain_id": "bandit_skirmisher", "hp": 900.0, "poise": 90.0, "attack_damage": 0.0, "attack_poise": 0.0, "windup_sec": 0.44, "active_sec": 0.15, "recover_sec": 0.48,
		"reach_m": 1.6, "move_speed": 3.1, "hostile": true, "side": "b", "friendly": false, "realm": 9, "person_key": "",
		"pos": Vector3(at.x, lv.world.ground_y_at(at.x, at.y), at.y), "patrol_points": []})


func _foes() -> void:
	var enc := lv.combat_encounters
	if enc == null or int(enc.get_encounter_summary().get("bandits", 0)) == 0:
		lv.rebuild_combat_encounters(false)
		enc = lv.combat_encounters
	await stand(Vector3(o.x + 3.0, o.y, o.z + 1.4))
	var rects := footprints()
	var got := {}
	for on: bool in [true, false]:
		HandBars.on = on
		var them: Array = []
		for i in 3:
			var f := _footman("alive_%s_%d" % [on, i], _c(-1.0 + 2.5 * i, -7.0))
			f.erase("side")
			f["aggro"] = true
			f["state"] = "chase"
			them.append(f)
		var n := 0
		var near := INF
		for _k in 500:
			enc.set_player_targets([{"slot": slot, "actor": lv.player_actor, "sprinting": false, "gait": "", "untouchable": true}])
			enc.tick_encounters(DT, lv.player_actor.global_position, false, false, false)
			w._doors()
			for f: Dictionary in them:
				var p := Vector2((f["pos"] as Vector3).x, (f["pos"] as Vector3).z)
				if inside_one(rects, p):
					n += 1
					if on and n < 6:
						print("    in a wall: %s of the house, square %d, over %s, way %s, state %s" % [p - Vector2(o.x, o.z), HandBars.at(p), WalkRound.of(f)._over, WalkRound.of(f).path, f["state"]])
				if Rect2(o.x + 0.2, o.z + 0.2, 3.6, 3.6).has_point(p):
					near = minf(near, p.distance_to(_c(3.0, 1.4)))
		for f: Dictionary in them:
			f["side"] = "b"
			enc.remove_battle_fighter(String(f["id"]))
		got[on] = [n, near]
	HandBars.on = true
	ok("FOES", "footmen after a man in the house come in at the door, never through a wall", int(got[true][0]) == 0 and float(got[true][1]) < 2.5, int(got[false][0]) == 0,
		"%d times in a wall (without: %d), nearest %.1f m from him inside" % [got[true][0], got[false][0], got[true][1]])
	# a beast at a shut door: the same steps the wolves and the stags take
	var d := _door_node()
	var end := Time.get_ticks_msec() + 5000
	while d.is_open and Time.get_ticks_msec() < end:
		await frames(2)
		w._doors()
	var res := {}
	for hands: bool in [false, true]:
		var walk := WalkRound.new()
		walk.hands = hands
		var p := Vector3(o.x + 1.0, 0.0, o.z + 8.0)
		var goal := Vector3(o.x + 1.4, 0.0, o.z + 1.6)
		var bad := 0
		for _k in 300:
			var way := walk.aim(Vector2(p.x, p.z), Vector2(goal.x, goal.z), DT)
			var step := Vector2(p.x, p.z).move_toward(way, 3.0 * DT)
			p = walk.next(p, Vector3(step.x, 0.0, step.y), DT, goal)
			bad += 1 if inside_one(rects, Vector2(p.x, p.z)) else 0
		res[hands] = [Vector2(p.x, p.z).distance_to(Vector2(goal.x, goal.z)), bad]
	HandBars.knocks.clear()
	ok("FOES", "a wolf stands before the shut door; a man goes in", float(res[false][0]) > 1.8 and int(res[false][1]) == 0 and float(res[true][0]) < 0.6, float(res[true][0]) > 1.8,
		"the wolf %.1f m off, the man %.1f m" % [res[false][0], res[true][0]])


func _beasts() -> void:
	var herd := ai.wildlife
	var rects := footprints()
	var got := {}
	for on: bool in [true, false]:
		HandBars.on = on
		var id := herd.add_crossing("deer", 4, _c(2.0, 12.0), _c(2.0, -6.0), 6.0)
		var n := 0
		for _k in 200:
			herd.tick(DT, [{"pos": Vector3(o.x + 200.0, 0.0, o.z), "gait": "walk"}])
			for m: Dictionary in herd.herd_members(id):
				n += 1 if inside_one(rects, Vector2((m["pos"] as Vector3).x, (m["pos"] as Vector3).z)) else 0
		var over := 0
		for m: Dictionary in herd.herd_members(id):
			over += 1 if (m["pos"] as Vector3).z < o.z - 3.0 else 0
		got[on] = [n, over]
		herd.remove_herd(id)
	HandBars.on = true
	ok("BEASTS", "deer that run at the house run round it and on", int(got[true][0]) == 0 and int(got[true][1]) == 4, int(got[false][0]) == 0,
		"%d times in a wall (without: %d), %d of 4 past it" % [got[true][0], got[false][0], got[true][1]])
	var y := ai.yard
	var hen: YardAnimals.Beast = y.beasts[0]
	var keep := [hen.pos, hen.home, hen.pen, hen.radius, hen.ring]
	var in_wall := {}
	for on2: bool in [true, false]:
		HandBars.on = on2
		hen.pos = _c(-1.0, 2.0)
		hen.home = _c(-1.0, 2.0)
		hen.pen = ""
		hen.ring = false
		hen.radius = 6.0
		var n2 := 0
		for k in 3000:
			y._live(hen, DT, 1.0 if k % 200 < 30 else INF, hen.pos + Vector2(-1.0, 0.0), "run")
			n2 += 1 if inside_one(rects, hen.pos) else 0
		in_wall[on2] = n2
	HandBars.on = true
	hen.pos = keep[0]
	hen.home = keep[1]
	hen.pen = keep[2]
	hen.radius = keep[3]
	hen.ring = keep[4]
	ok("BEASTS", "a hen driven at the wall for two minutes and more is never in it", int(in_wall[true]) == 0, int(in_wall[false]) == 0, "without: %d" % in_wall[false])


func _horse() -> void:
	var m := ValleyMounts.of(lv)
	m.grant_horse(slot)
	var hb := m.body(slot)
	if hb == null:
		ok("HORSE", "he has a horse", false, false)
		return
	await stand(Vector3(o.x + 2.0, o.y, o.z - 4.0))
	hb.place(Vector3(o.x + 2.0, lv.world.ground_y_at(o.x + 2.0, o.z + 14.0), o.z + 14.0), PI)
	hb.call_to(lv.player_actor.global_position, lv.player_actor)
	var rects := footprints()
	var n := 0
	var far := INF
	for _k in 60 * 40:
		await physics_frame
		n += 1 if inside_one(rects, Vector2(hb.global_position.x, hb.global_position.z), 0.25) else 0
		if hb.mode != &"called":
			break
	far = Vector2(hb.global_position.x, hb.global_position.z).distance_to(Vector2(lv.player_actor.global_position.x, lv.player_actor.global_position.z))
	ok("HORSE", "called from beyond the house she comes round it and stands by him", n == 0 and far < 3.5, far > 12.0, "%d times in a wall, %.1f m from him" % [n, far])


# ------------------------------------------------------------------ dug ground

func _pit() -> void:
	var e := ValleyEarth.of(lv)
	var a := _folk(1)[0]
	var mid := _c(-3.0, 1.0)
	a.pos = ai.places.ground(mid)
	a.put = a.pos
	a.base = mid
	a.target = mid
	a.phase = ValleyResidents.PH_AT
	a.act = {}
	var c := EarthLedger.cell_of(Vector3(mid.x, 0.0, mid.y))
	var cells: Array[Vector3i] = []
	for x in range(-6, 7):
		for z in range(-6, 7):
			var top := e.ledger.base_top(c.x + x, c.z + z)
			for d in range(1, 8):
				cells.append(Vector3i(c.x + x, top - d, c.z + z))
	var t0 := Time.get_ticks_usec()
	e.dig(-1, cells)
	var dug_us := Time.get_ticks_usec() - t0
	e.settle()
	var worst := 0
	var frames_n := 0
	while not e._lips.is_empty():
		var t1 := Time.get_ticks_usec()
		e._tell_walkers(ValleyEarth.LIPS_US)
		worst = maxi(worst, Time.get_ticks_usec() - t1)
		frames_n += 1
	print("  the pit: %d cells dug in %d us; the walkers told in %d frames, the longest %d us; %d squares of lip" % [cells.size(), dug_us, frames_n, worst, HandBars._edge.size()])
	# the one who stood there
	var air := 0
	for _k in 200:
		ai.residents._tick_agent(a, DT)
		if a.pos.y > lv.world.ground_y_at(a.pos.x, a.pos.z) + 0.3:
			air += 1
	var low := a.pos.y < lv.world.natural_y_at(a.pos.x, a.pos.z) - 1.0
	var fell := air
	# on their way they climb out of it, and nobody goes in
	var from: Array[Vector2] = [mid]
	var up := _walk(from, [_c(-3.0, -4.0)] as Array[Vector2])
	ok("PIT", "the ground is dug from under somebody: he is let down on it, and climbs out when he goes on", low and fell < 30 and int(up["arrived"]) == 1 and int(up["off_ground"]) < 60,
		fell == 0, "%d ticks in the air coming down, %d climbing" % [fell, up["off_ground"]])
	var rim := Rect2(Vector2(c.x - 6, c.z - 6) * 0.25, Vector2.ONE * 13.0 * 0.25).grow(-0.15)
	var got := {}
	for on: bool in [true, false]:
		HandBars.on = on
		var n := 0
		var far := 0
		var them := _folk(3)
		for i in 3:
			var s := _c(-4.0 + float(i), 7.0)
			them[i].pos = ai.places.ground(s)
			them[i].put = them[i].pos
			them[i].base = s
			them[i].walk = null
			them[i].aside = StepAside.new()
			ai.residents._route(them[i], _c(-2.0 - float(i), -5.0))
		for _k in 600:
			for i in 3:
				ai.residents._tick_agent(them[i], DT)
				n += 1 if rim.has_point(Vector2(them[i].pos.x, them[i].pos.z)) else 0
		for i in 3:
			far += 1 if Vector2(them[i].pos.x, them[i].pos.z).distance_to(_c(-2.0 - float(i), -5.0)) < 0.7 else 0
		got[on] = [n, far]
	HandBars.on = true
	ok("PIT", "a pit in the way is walked round", int(got[true][0]) == 0 and int(got[true][1]) == 3, int(got[false][0]) == 0, "%d ticks over it (without: %d)" % [got[true][0], got[false][0]])


## Where the cart is or its team, over ground that was dug away.
func _over_a_hole(g: RoadTraffic.Group, e: ValleyEarth) -> bool:
	var f := Vector2(sin(g.yaw), cos(g.yaw))
	for back: float in [0.0, 1.0, 2.1, 3.2]:
		for u: float in [-0.7, 0.0, 0.7]:
			var q := Vector2(g.pos.x, g.pos.z) - f * back + Vector2(f.y, -f.x) * u
			if e.dug_depth(q.x, q.y) > 0.5:
				return true
	return false


func _cart() -> void:
	var tr := ai.traffic
	var e := ValleyEarth.of(lv)
	var g: RoadTraffic.Group = null
	for x: RoadTraffic.Group in tr.groups:
		if x.is_cart and (g == null or x.road == "north_quarry_road"):
			g = x
	if g == null:
		ok("CART", "there is a cart on the roads", false, false)
		return
	g.moving_rank = -1.0
	var r: Dictionary = tr.roads[g.road]
	var s := (float(r["s0"]) + float(r["s1"])) * 0.5
	var rp := tr.road_point(g.road, s)
	var d: Vector2 = rp["d"]
	var cells: Array[Vector3i] = []
	for i in range(-3, 3):
		for j in range(-14, 14):
			var q := (rp["p"] as Vector2) + d * (float(i) * 0.25) + Vector2(-d.y, d.x) * (float(j) * 0.25)
			var c := Vector3i(floori(q.x * 4.0), 0, floori(q.y * 4.0))
			for y in 4:
				c.y = e.ledger.base_top(c.x, c.z) - 1 - y
				if not cells.has(c):
					cells.append(c)
	e.dig(-1, cells, &"spade")                       # as EarthWays digs: no guard is asked
	e._tell_walkers(-1)
	var got := {}
	for off: bool in [false, true]:
		RoadBreaks.off = off
		var span := float(r["s1"]) - float(r["s0"])
		tr._place(g, 0.0, [])
		var u := (g.s - float(r["s0"])) if g.s_dir > 0.0 else span * 2.0 - (g.s - float(r["s0"]))
		g.s_offset += u - (s - 25.0 - float(r["s0"]))
		g.held = 0.0
		g.turning = false
		g.turned = 0
		g.lat = NAN
		var n := 0
		var held := false
		var far := 0.0
		for _k in 1000:
			g.drawn = true
			tr.tick(DT, [])
			n += int(_over_a_hole(g, e))
			held = held or g.held > 0.0
			far = maxf(far, g.s - s)
		got[off] = [n, held, far]
	RoadBreaks.off = false
	ok("CART", "a ditch through its road does not have the cart: it goes round, or stands before it", int(got[false][0]) == 0 and (bool(got[false][1]) or float(got[false][2]) > 6.0), int(got[true][0]) == 0,
		"%d ticks over it (without: %d); stood %s, %.0f m past; %s, read in %d us" % [got[false][0], got[true][0], got[false][1], got[false][2], str(tr.breaks.by_road.get(g.road, [])), tr.breaks.last_us])


## Measured on this thread's own time (AiDirector.thread_busy_usec: without the wait for a core, which other runs hold).
func _hitch() -> void:
	HandBars.stats = {"ways": 0, "way_us_max": 0, "grids": 0, "grid_us_max": 0}
	# a hamlet of 300 pieces, as the walkers' register alone
	var t0 := AiDirector.thread_busy_usec()
	var n := 0
	var one := 0
	for hx in 5:
		for hz in 5:
			for k in 12:
				var side := k / 3
				var u := 1.0 + 2.0 * (k % 3)
				var c := _c(20.0 + hx * 10.0, hz * 10.0)
				var r: Rect2 = [Rect2(c.x + u - 1.0, c.y - 0.1, 2.0, 0.2), Rect2(c.x + u - 1.0, c.y + 5.9, 2.0, 0.2), Rect2(c.x - 0.1, c.y + u - 1.0, 0.2, 2.0), Rect2(c.x + 5.9, c.y + u - 1.0, 0.2, 2.0)][side]
				var t1 := AiDirector.thread_busy_usec()
				HandBars.stand("test:%d" % n, [[r, false]])
				one = maxi(one, AiDirector.thread_busy_usec() - t1)
				n += 1
	var all := AiDirector.thread_busy_usec() - t0
	var first := AiDirector.thread_busy_usec()
	var path := HandBars.bend(PackedVector2Array([_c(75.0, 48.0)]), _c(16.0, -3.0))
	first = AiDirector.thread_busy_usec() - first
	var later := 0
	for i in 20:
		var t2 := AiDirector.thread_busy_usec()
		HandBars.bend(PackedVector2Array([_c(75.0, 47.0 - i)]), _c(16.0, -3.0 + i))
		later = maxi(later, AiDirector.thread_busy_usec() - t2)
	var none := AiDirector.thread_busy_usec()
	for i in 1000:
		HandBars.bend(PackedVector2Array([Vector2(-200.0, -200.0)]), Vector2(-200.0, 200.0))
	none = (AiDirector.thread_busy_usec() - none) / 1000
	HandBars.clear("test:")
	ok("HITCH", "a piece set costs the walkers' register under 1.5 ms, the first way through a hamlet of 25 houses under 25 ms, every later one under 8", one < 1500 and first < 25000 and later < 8000 and path.size() > 2,
		all < 1500, "%d us the longest piece of %d, %d us the first way (grid %d us), %d us the longest of 20 more, %d us for a walk elsewhere" % [one, n, first, int(HandBars.stats["grid_us_max"]), later, none])


func _save() -> void:
	var near := HandBars._near.size()
	var lip := HandBars._edge.size()
	lv.set_process(true)
	lv.set_physics_process(true)
	if not await round_trip():
		ok("SAVE", "save, title and Continue", false, false)
		return
	var same := HandBars._near.size() == near and HandBars._edge.size() == lip and near > 0 and lip > 0
	print("    at once: %d squares of wall, %d of lip, %d doors, %d pieces" % [HandBars._near.size(), HandBars._edge.size(), w._door_keys.size(), w.here(slot).size()])
	ValleyWorks.planted = &"no_bars"
	w._clear_nodes()
	w._stand(slot)
	var gone := HandBars._near.size() == near and near > 0
	ValleyWorks.planted = &""
	w._clear_nodes()
	w._stand(slot)
	ok("SAVE", "after save, title and Continue the same squares are barred, walls and pit", same, gone, "%d squares of wall (%d before), %d of lip (%d)" % [HandBars._near.size(), near, HandBars._edge.size(), lip])

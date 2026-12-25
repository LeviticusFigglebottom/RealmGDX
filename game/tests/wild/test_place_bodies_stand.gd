extends "res://tests/wild/test_wild_scenic_stand.gd"
## Cloud Y, the bodies of the kinds of place in the living country (REALM_REGION=1, New Journey by clicks): each kind that has one is
## come to by keys over its last metres. The country lays only some kinds in one journey; where a kind is not there, one of the
## country's own places wears it, and that is written. He is set down 30 m off, and that is written too.
##   BS1  it stands: near and solid, on its ground, no tree through it
##   BS2  on foot by day: its prompt, its card, its line
##   BS3  each act at its own thing: the key says the choice's words there, E does it, the store keeps it and the body shows it
##   BS4  its people are at their place by day and gone by night
##   BS5  F5 and F9: it stands as it was left, voxel for voxel
##   BS6  where it has an inside he walks in by keys
##   BS7  no SCRIPT ERROR, never through the floor; the biggest cost of a frame it was set down in is told
##   BS9  a rider ten metres off reads the place's name beside "Dismount"
##   BS11 at a trot the same key reins the horse in and asks; only the next one sets him down
##   BS10 light feet, warm bones, a humble heart: his wind, his horse's, his warmth and a price are other than before
##   BS8  planted: the same reading before any act shows no act done
## Env: Y_COUNTRY_SEED (5), Y_BODIES=<kind,kind> (default all)
## Run: godot --headless --path game --script res://tests/wild/test_place_bodies_stand.gd   (some minutes)


func _dress(pl: ValleyPlaces, v: LivingValley, wear: Dictionary) -> void:
	for r: Dictionary in pl.plan_list:
		if wear.has(String(r["id"])):
			r["poi"] = wear[String(r["id"])]
	pl._stand_bodies(v, v.world)


func _run() -> void:
	var p := QP.new(self, "y_bodies")
	var wall := Time.get_ticks_msec()
	var seed_s := OS.get_environment("Y_COUNTRY_SEED")
	var booted: bool = await p.boot(true, "old_empire", int(seed_s) if seed_s.is_valid_int() else 5)
	var v: LivingValley = p.v if booted else null
	if v == null or v.world == null or v.world.region == null:
		_gate("BS0", false, "New Journey boots with the country on")
		_end(p)
		return
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var only := OS.get_environment("Y_BODIES").split(",", false)
	var kinds: Array = PoiBody.rows().keys().filter(func(k: String) -> bool: return only.is_empty() or k in only)
	var free: Array = pl.country_list.filter(func(r: Dictionary) -> bool: return not String(r["poi"]).contains(":") and String(r["poi"]) not in kinds)
	var wear := {}
	var todo: Array = []
	for k: String in kinds:
		var own: Array = pl.country_list.filter(func(r: Dictionary) -> bool: return String(r["poi"]) == k)
		if own.is_empty() and not free.is_empty():
			var r: Dictionary = free.pop_front()
			print("  %s: none in this country; the place of the %s wears it" % [k, r["poi"]])
			wear[String(r["id"])] = k
			own = [r]
		if not own.is_empty():
			todo.append([k, String(own[0]["id"])])
	_dress(pl, v, wear)
	_gate("BS0", todo.size() == kinds.size(), "every kind asked for has a place in this country", "%d of %d" % [todo.size(), kinds.size()])
	var falls0 := v.world.respawns
	for t: Array in todo:
		await _body(p, String(t[0]), String(t[1]), wear)
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	await _blessings(p, pl)
	_gate("BS7", p.trap.count == 0 and v.world.respawns == falls0, "no SCRIPT ERROR; never through the floor", "%d %s falls %d; %s" % [p.trap.count, str(p.trap.lines.slice(0, 4)), v.world.respawns - falls0, str(pl.bodies.stats)])
	print("  wall %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	_end(p)


## BS10: the blessings he can feel, given by code and read where the game reads them; without one nothing is changed.
func _blessings(p: Variant, pl: ValleyPlaces) -> void:
	var v: LivingValley = p.v
	var slot := int(v.local_slot)
	var boons: Dictionary = pl.store(v).slot(slot)["boons"]
	boons.clear()
	var read := func() -> Array: return [TownBlessing.stamina_mult(v, slot), ValleyPlaces.felt(v, slot, "mount"), ValleyWeRoads.insulation_of(v, slot), TownBlessing.new().price_bp(null, v, {})]
	await p.frames(70)
	var before: Array = read.call()
	for b: String in ["light_feet", "warm_bones", "humble_heart"]:
		boons[b] = ValleyPlaces.today(v)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1200:              # his warmth is read once a second
		await p.frames(5)
	var after: Array = read.call()
	_gate("BS10", float(after[0]) > float(before[0]) and float(after[1]) < float(before[1]) and float(after[2]) > float(before[2]) and int(after[3]) < int(before[3]),
		"wind, his horse's, warmth and a price are felt", "%s -> %s" % [before, after])
	boons.clear()
	# ... and the eight that were all one luck till 25 December: each read where the game reads it.
	var other := {"stone_calm": "calm", "deep_roots": "roots", "careful_step": "footing", "dragon_awe": "awe", "glass_chime": "call", "patience": "patience", "sharp_nose": "nose"}
	var dull: Array[String] = []
	for b: String in other:
		boons.clear()
		var plain := ValleyPlaces.felt(v, slot, other[b])
		boons[b] = ValleyPlaces.today(v)
		if is_equal_approx(ValleyPlaces.felt(v, slot, other[b]), plain):
			dull.append(b)
	boons.clear()
	var hp := v.player_actor.vitals
	var mended: Array[float] = []
	for b: String in ["", "deep_roots"]:
		if b != "":
			boons[b] = ValleyPlaces.today(v)
		hp.hp = hp.max_hp * 0.4
		pl._heal(v, 0.2)
		mended.append(hp.hp / hp.max_hp)
	hp.hp = hp.max_hp
	var we := WeWeatherLife.on(v)
	we.read()
	boons.clear()
	var smell := we.scent()
	boons["stone_calm"] = ValleyPlaces.today(v)
	we.read()
	_gate("BS12", dull.is_empty() and mended[1] > mended[0] + 0.05 and we.scent() < smell * 0.8, "each named blessing does its own thing", "dull %s, a rest mends %s, beasts find him %.2f -> %.2f" % [dull, mended, smell, we.scent()])
	boons.clear()


func _up(p: Variant, pl: ValleyPlaces, id: String) -> bool:
	var n := ""
	for i in 1500:
		if pl.bodies.is_up(id) and not pl.bodies._busy.has(id):
			var d := String(pl.bodies.made_of(id)["vdigest"])
			if i % 40 == 0:
				if n == d and not pl.bodies._ground_moved(pl.bodies.rows[id]):
					return true
				n = d
		await p.frames(1)
	return false


func _beside(p: Variant, to: Vector3, m: float) -> float:
	var left: float = await p.walk_keys(to, m, 20.0, true)
	await p.frames(12)
	if absf(to.y - (p.v as LivingValley).player_actor.global_position.y) >= 2.2:      # the key's own measure (PoiBodyStand.acts_near): he stands under it, or over it: the stair is another way
		return maxf(left, 9.0)
	return left


## What it was grown from, in a few words: to say why it stands otherwise.
func _spec_told(pl: ValleyPlaces, id: String) -> String:
	var s: Dictionary = pl.bodies.made_of(id).get("spec", {})
	return "%s %s %s relief %s" % [s.get("state", ""), s.get("marks", {}), s.get("facts", {}), str(hash(s.get("relief", PackedFloat32Array())))]


## How many of its people ought to stand there now: by their hours, by its state, and by the mark they come for (a shrine's keeper).
func _shift(v: LivingValley, pl: ValleyPlaces, id: String, kind: String) -> int:
	var made := pl.bodies.made_of(id)
	if PoiSky.gone_in(kind, pl.bodies.sky_at(id)):         # a storm sends them in (WE)
		return 0
	return (PoiBody.row(kind).get("people", []) as Array).filter(func(w: Dictionary) -> bool:
		var hs: Array = w.get("hours", [6.0, 19.5])
		return not pl.bodies.hooks_of(id, String(w["hook"])).is_empty() \
			and PoiBodyStand.hour_in(ValleyPlaces.hour(v), float(hs[0]), float(hs[1])) and String(made.get("state", "intact")) in (w.get("states", ["intact", "occupied"]) as Array) \
			and (not w.has("mark") or bool((made.get("marks", {}) as Dictionary).get(String(w["mark"]), false)))).size()


func _clock(p: Variant, hour: int) -> void:
	var v: LivingValley = p.v
	var to_go := posmod(hour * 60 - posmod(int(ValleyPlaces._tick(v)), 1440), 1440)
	v.session.chronicle.call(&"run_to_tick", int(v.session.chronicle.call(&"now_tick")) + to_go if v.session.chronicle.has_method(&"now_tick") else p.chron() + to_go)
	await p.frames(60)


func _body(p: Variant, kind: String, id: String, wear: Dictionary) -> void:
	var v: LivingValley = p.v
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	# A new morning for each kind: the one before may have run into the night.
	var wait_min := posmod(9 * 60 - posmod(int(ValleyPlaces._tick(v)), 1440), 1440)
	if ValleyPlaces.hour(v) < 8.0 or ValleyPlaces.hour(v) > 15.0:
		v.session.chronicle.call(&"run_to_tick", int(v.session.chronicle.call(&"now_tick")) + wait_min if v.session.chronicle.has_method(&"now_tick") else p.chron() + wait_min)
		await p.frames(60)
	if wear.has(id) and String(pl.plan_row(id).get("poi", "")) != kind:      # a new plan (a load, a new day) has taken the borrowed dress off
		_dress(pl, v, wear)
	var at: Vector3 = pl.plan_row(id)["pos"]
	var lie: Dictionary = pl.bodies.rows[id]["lie"]
	var yaw := float(lie["yaw"])
	var rec: Dictionary = pl.wp.places[kind]
	var floor_in := await _stand_near(p, at, yaw, 30.0)
	for more in 5:
		if floor_in:
			break
		floor_in = await ground_ready(p, v.player_actor.global_position, at)
	var up := await _up(p, pl, id)
	var node := pl.bodies.node_of(id)
	var mid: Vector2 = lie["mid"]
	var half := PoiBody.half_of(kind)
	var inside := _trees(v, node, Vector3(mid.x, node.global_position.y if node != null else 0.0, mid.y), minf(half.x, half.y) - 0.5, true, 3.7) if up else -1
	_gate("BS1 " + kind, up and floor_in and (inside == 0 or wear.has(id)), "stands on its ground, no tree through it" + (" (a borrowed place: its woods were sown for another body)" if wear.has(id) else ""), "floor in %s, %d inside, fall under it %.2f m, clear %s, at %s" % [floor_in, inside, lie["fall"], lie["clear"], str(node.global_position.snappedf(0.1)) if node != null else "nowhere"])
	if not up:
		return
	var left := await _come(p, at)
	var prompt: String = p.hud_prompt()
	await p.key("E")
	await p.frames(6)
	var body: String = p.card_text()
	await p.close_all()
	_gate("BS2 " + kind, left <= 4.0 and prompt.ends_with("] " + String(rec["prompt"])) and body.contains(String(rec["line"]).left(30)), "on foot by day", "%.1f m short, '%s'" % [left, prompt])
	var by_day := pl.bodies.people_of(id).size()                  # now: a day's work may last into the evening
	var day_shift := _shift(v, pl, id, kind)
	var look0 := String(pl.bodies.made_of(id)["vdigest"])
	var none: bool = not (pl.store(v).place(id) as Dictionary).keys().any(func(k: String) -> bool: return k.begins_with(ValleyPlaces.DID))
	_gate("BS8 " + kind, none and (pl.body_state(id, v)["marks"]["did"] as Dictionary).is_empty(), "planted: before any act none is told", look0)
	var acts := pl.bodies.hooks_of(id, "act")
	acts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a["pos"].y - at.y) < absf(b["pos"].y - at.y) - 0.5)      # what is up a stair last
	for h: Dictionary in acts:
		var choice := String(h["kind"]).get_slice(":", 1)
		if not pl._choice_open(v, id, choice):
			print("  act %s: not on its card just now" % choice)
			continue
		var words := String(pl._choice_row(v, id, choice)["text"])
		var was := String(pl.bodies.made_of(id)["vdigest"])
		var gone := await _beside(p, h["pos"], 0.7)
		if gone > 1.2:                                    # somebody or something in his way: round it, from the front
			await p.walk_keys(at, 0.6, 15.0, true)
			gone = await _beside(p, h["pos"], 0.7)
			if gone > 1.2:                                # it lies within: by the body's own way in, a stair, a bend
				await p.walk_keys(at, 0.6, 15.0, true)
				for w: Dictionary in pl.bodies.hooks_of(id, "way"):
					await p.walk_keys(w["pos"], 0.5, 12.0, true)
					if Vector2(w["pos"].x - h["pos"].x, w["pos"].z - h["pos"].z).length() < 2.5 and absf(w["pos"].y - h["pos"].y) < 0.8:
						break
				gone = await _beside(p, h["pos"], 0.7)
		var pr: String = p.hud_prompt()
		await p.key("E")
		await p.frames(6)
		var done: bool = (pl.store(v).place(id) as Dictionary).has(ValleyPlaces.DID + choice)
		var said := String(pl.last_outcome.get("text", ""))
		await p.close_all()
		if not done and ValleyPlaces.hour(v) < 21.0:          # an act of the night (the stars above a shrine): once more, after dark
			await _clock(p, 19 if String(rec.get("hours", "")) == "dusk" else 22)
			await _beside(p, h["pos"], 0.7)
			pr = p.hud_prompt()
			await p.key("E")
			await p.frames(6)
			done = (pl.store(v).place(id) as Dictionary).has(ValleyPlaces.DID + choice)
			said += " / after dark: " + String(pl.last_outcome.get("text", ""))
			await p.close_all()
		for i in 600:
			if String(pl.bodies.made_of(id).get("vdigest", was)) != was:
				break
			await p.frames(1)
		_gate("BS3 %s %s" % [kind, choice], pr.ends_with("] " + words) and done and String(pl.bodies.made_of(id)["vdigest"]) != was, "done at the thing, and seen",
			"%.1f m short, '%s' (his words: '%s') | %s | changed %s" % [gone, pr, words, said, String(pl.bodies.made_of(id)["vdigest"]) != was])
	var people: Array = PoiBody.row(kind).get("people", [])
	var ins := pl.bodies.hooks_of(id, "inside")
	if not ins.is_empty():
		var to: Vector3 = ins[0]["pos"]
		await _come(p, at)
		var tries := 0
		var q := v.player_actor.global_position
		while tries < 4 and (Vector2(q.x - to.x, q.z - to.z).length() > 1.2 or absf(q.y - to.y) > 0.6):
			tries += 1
			await p.walk_keys(at, 0.6, 15.0, true)                    # from the front, as one comes to it: not over the log he sat on
			for w: Dictionary in pl.bodies.hooks_of(id, "way"):       # its own way in: the foot of a stair, a door
				await p.walk_keys(w["pos"], 0.5, 12.0, true)
			await p.walk_keys(to, 0.8, 12.0, true)
			q = v.player_actor.global_position
		_gate("BS6 " + kind, tries > 0 and Vector2(q.x - to.x, q.z - to.z).length() <= 1.3 and absf(q.y - to.y) <= 0.6, "he walks in by keys", "at %s, its inside at %s, tries %d" % [str(q.snappedf(0.1)), str(to.snappedf(0.1)), tries])
	# A rider who passes reads where he is (QA AUDIT_8): the horse beside him at the spot, E up, the words, E down.
	var vm := ValleyMounts.of(v)
	vm.grant_horse(v.local_slot, "bramble", "test")
	var hb := vm.body(v.local_slot)
	var off := at + Vector3(sin(yaw), 0, cos(yaw)) * 10.0
	LJ.stand(v, Vector3(off.x, v.world.ground_y_at(off.x, off.z), off.z), at)
	hb.place(Vector3(off.x + 1.5, v.world.ground_y_at(off.x + 1.5, off.z), off.z), yaw)
	hb.mode = &"idle"
	p.look_at(hb.global_position)
	await p.frames(20)
	await p.key("E")
	await p.frames(60)
	for i in 180:                                         # on a slope he steps round her first: nothing is asked of him till he sits
		if v.player_actor.anim == null or not v.player_actor.anim.mount_active():
			break
		await p.frames(1)
	await p.frames(2)
	var in_saddle := vm.is_mounted(v.local_slot)
	var reads: String = p.hud_prompt()
	hb.speed = 4.0                                        # she trots by: the key slows her and asks, it does not throw him down
	await p.frames(2)
	var trots: String = p.hud_prompt()
	await p.key("E")
	for i in 300:                                         # downhill she takes a little longer
		await p.frames(1)
		if i > 60 and absf(hb.speed) < 0.3:
			break
	var asked: bool = vm.is_mounted(v.local_slot) and absf(hb.speed) < 0.3 and String(p.hud_prompt()) == reads
	_gate("BS11 " + kind, trots.contains(String(rec["title"])) and trots != reads and asked, "at a trot the key reins in and asks; the next one sets him down", "'%s' -> '%s', %.1f m/s" % [trots, p.hud_prompt(), hb.speed])
	await p.key("E")
	await p.frames(70)
	if vm.is_mounted(v.local_slot) and not vm.refused.is_empty() and vm.refused.all(func(why: String) -> bool: return why.contains("under or over") or why == "not walkable"):
		print("  she stopped in a ditch, nobody gets down there: he rides on. ", vm.refused)
		for m: float in [16.0, 22.0, 28.0]:
			hb.place(at + Vector3(sin(yaw), 0, cos(yaw)) * m, yaw)
			hb.speed = 0.0
			await p.frames(20)
			await p.key("E")
			await p.frames(70)
			if not vm.is_mounted(v.local_slot):
				break
	hb.place(at + Vector3(sin(yaw), 0, cos(yaw)) * 40.0, yaw)
	_gate("BS9 " + kind, in_saddle and reads.contains(String(rec["title"])) and not vm.is_mounted(v.local_slot), "from the saddle he reads where he is", "'%s'%s" % [reads, "" if not vm.is_mounted(v.local_slot) else " | refused: %s" % str(vm.refused)])
	# F5, away with the marks, F9.
	var keep := String(pl.bodies.made_of(id)["vdigest"])
	var spec0 := _spec_told(pl, id)
	var st0 := str(pl.store(v).place(id))
	await p.key("F5")
	await p.frames(10)
	pl.store(v).places.erase(id)
	await p.key("F9")
	await p.frames(60)
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	_dress(pl, v, wear)
	await _up(p, pl, id)
	for i in 600:
		if String(pl.bodies.made_of(id).get("vdigest", "")) == keep:
			break
		await p.frames(1)
	_gate("BS5 " + kind, pl.bodies.is_up(id) and String(pl.bodies.made_of(id)["vdigest"]) == keep and _same(st0, str(pl.store(v).place(id))), "after a load it stands as it was left", "%s %s | %s %s | floor %.3f; its spec %s | %s" % [st0, keep, str(pl.store(v).place(id)), String(pl.bodies.made_of(id).get("vdigest", "")), float(pl.bodies.rows[id].get("floor", 0.0)), spec0, _spec_told(pl, id)])
	if people.is_empty():
		return
	await _clock(p, 23)
	var by_night: Array = pl.bodies.people_of(id)
	var night_shift := _shift(v, pl, id, kind)
	_gate("BS4 " + kind, by_day == day_shift and by_night.size() == night_shift and (day_shift > 0 or people.all(func(w: Dictionary) -> bool: return w.has("mark") or w.has("states") or w.has("hours"))), "its people keep their hours",
		"%d of %d by day, %d of %d at %02d:00" % [by_day, day_shift, by_night.size(), night_shift, int(ValleyPlaces.hour(v))])


## The same marks, whatever order a save writes them in.
static func _same(a: String, b: String) -> bool:
	var x := a.replace("{", "").replace("}", "").replace(" ", "").split(",")
	var y := b.replace("{", "").replace("}", "").replace(" ", "").split(",")
	x.sort()
	y.sort()
	return x == y


func _end(p: Variant) -> void:
	print("test_place_bodies_stand: %d/%d passed" % [checks - fails, checks])
	if p != null and p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)

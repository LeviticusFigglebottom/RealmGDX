extends "res://scenes/valley/dg/tests/dg_alive_base.gd"
## Lane DG alive: a house the player raised burns as a cottage of the town does (docs/cloud/dg/BUILD.md "Fire"). In the
## walked valley, from New Journey, on the real matter simulation, stepped as the game steps it (on the worker).
##   TORCH   a torch held to a wall sets it alight; to a stone wall it does nothing
##   BURN    wood goes piece by piece, out of the records too; stone and the hearth stand
##   WAY     what burnt is in nobody's way any more
##   ELSE    another house of his, the town's houses and lane N's plots are as they were
##   CREW    settlers near by fetch water; children run
##   MEND    he builds the burnt pieces again, and it is a house
##   SPELL   his own flame lights his own house, and it is no crime
##   SAVE    after save, title and Continue what burnt is gone and what was mended stands
## Run: godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_alive_fire_e2e.gd

var o := Vector3.ZERO
var o2 := Vector3.ZERO
var sp: ValleySpellCaster = null
var lost: Array[Dictionary] = []
var look_us := 0                    # the longest look at a piece, and the longest step in which one went (this thread's own time)
var gone_us := 0
## The one step, once a fire, in which the cold house is let go. It is the caster's own remove_site, as for a cottage of the
## town: the whole simulation is freed there, and on this thread (ValleyMatterSite.dispose says why no other may). So it
## has a bound of its own, 8 ms, half a frame; the bounds of the other steps are what they were.
var end_us := 0
var slow: Array[String] = []       # every step of ours over a millisecond, and what it did


func suite_name() -> String:
	return "DG_ALIVE_FIRE_E2E"


func undo_faults() -> void:
	ValleyWorksFire.planted = &""


func play() -> void:
	o = find_ground(4.0, 4.0, 2.0)
	if not o.is_finite():
		ok("GROUND", "there is ground to build on", false, false)
		return
	await stand(o + Vector3(8.0, 0.0, 2.0))
	lv.set_process(false)
	lv.set_physics_process(false)
	var built := raise(o, 2, "wall", true, "wall_stone")
	o2 = find_ground(4.0, 4.0, 1.5, 45)
	var second := o2.is_finite() and raise(o2)
	ok("HOUSE", "two houses stand, one with a north wall of stone, a hearth and a bed", built and second, not built, "%d pieces at %s and %s" % [w.here(slot).size(), o, o2])
	sp = lv._valley_spells()
	sp.set_physics_process(false)
	sp.after_step = func(c: ValleySpellCaster) -> void:
		var n := lost.size()
		var had := c.sites.size()
		var was := "%d sites, %d torches, %d waking" % [c.sites.size(), w.fire._torches.size(), c._pending.size()]
		var t := AiDirector.thread_busy_usec()
		w.fire._after_step(c)
		t = AiDirector.thread_busy_usec() - t
		if t > 1000:
			slow.append("step %d: %d us, %s -> %d sites, %d torches, %d waking, %d pieces went" % [c.steps, t, was, c.sites.size(), w.fire._torches.size(), c._pending.size(), lost.size() - n])
		if c.sites.size() < had:
			end_us = maxi(end_us, t)
		elif lost.size() == n:
			look_us = maxi(look_us, t)
		else:
			gone_us = maxi(gone_us, t)
	sp.set_process(false)
	sp.prewarm = false
	w.set_physics_process(false)
	lv.player_actor.global_position = o + Vector3(9.0, 0.1, 2.0)
	w.work_removed.connect(func(_s: int, r: Dictionary) -> void: lost.append(r))
	_torch_on_stone()
	await _burn()
	_mend()
	await _spell()
	await _save()
	await _save_alight()


func _id_of(kind: String, mat: String, near: Vector3) -> int:
	var best := 0
	var bd := INF
	for r: Dictionary in w.here(slot):
		if String(r["kind"]) == kind and String(r["mat"]) == mat:
			var d := WorksMatter.box_of(r).get_center().distance_to(near)
			if d < bd:
				bd = d
				best = int(r["id"])
	return best


func _torch_on_stone() -> void:
	ok("TORCH", "a stone wall and the hearth take no fire", not w.fire.set_alight(slot, _id_of("wall", "stone", o)) and not w.fire.set_alight(slot, _id_of("hearth", "stone", o)),
		w.fire._torches.size() > 0)


## Steps the matter as the game does until the fire is out, at most `most` steps. {steps, burnt_at_most, ms}
func _run(most: int, each := Callable()) -> Dictionary:
	var got := {"steps": 0, "fires": 0, "post_ms": 0.0, "out": false}
	var seen := false
	while int(got["steps"]) < most:
		if sp.sites.is_empty():
			w.fire.tick()
			for sid: String in sp._pending.keys():
				sp._finish_pending(sid)
		sp.step_async_once()
		got["steps"] = int(got["steps"]) + 1
		for s: ValleyMatterSite in sp.sites:
			got["fires"] = maxi(int(got["fires"]), s.watch.fires.size())
		seen = seen or w.fire.burning()
		if each.is_valid() and int(got["steps"]) % 3 == 0:
			each.call()
		if seen and not w.fire.burning():
			got["out"] = true
			break
		if int(got["steps"]) % 200 == 0:
			await process_frame
	got["post_ms"] = float((sp.post_parts.get("works", {}) as Dictionary).get("max", 0.0))
	return got


func _settler(at: Vector2, age: String, key: String) -> ValleyHamletPeople.Folk:
	var f := ValleyHamletPeople.Folk.new()
	f.key = key
	f.age = age
	f.seed_v = AiData.key_id(key)
	f.phase = "door"
	f.pos = Vector3(at.x, lv.world.ground_y_at(at.x, at.y), at.y)
	return f


func _burn() -> void:
	var town0 := _town_mark()
	var n0 := w.here(slot).size()
	var others0: Array = w.here(slot).filter(func(r: Dictionary) -> bool: return WorksMatter.box_of(r).get_center().distance_to(o2) < 8.0).map(func(r: Dictionary) -> int: return int(r["id"]))
	var hp := ValleyHamlet.of(lv).people
	hp.set_process(false)
	sp.knobs["sim.fire_response_delay_s"] = 2.0
	var man := _settler(Vector2(o.x + 9.0, o.z + 5.0), "adult", "hamlet:t:1")
	var child := _settler(Vector2(o.x + 6.0, o.z + 7.0), "child", "hamlet:t:2")
	hp.folk.append_array([man, child])
	var did := {}
	var child0 := child.pos
	var crew := func() -> void:
		hp._fire_crew()
		for f: ValleyHamletPeople.Folk in [man, child]:
			if f.water != "":
				did[f.age + ":" + f.water] = true
			hp._move(f, 0.1, Vector3.INF)
	var bed := _id_of("wall", "timber", o + Vector3(4.0, 1.0, 1.0))
	var lit := w.fire.set_alight(slot, bed)
	var r := await _run(9000, crew)
	hp.folk.clear()
	var dead := lost.map(func(d: Dictionary) -> String: return String(d["kind"]) + ":" + String(d["mat"]))
	print("  the fire: %s; gone %s" % [str(r), str(dead)])
	ok("TORCH", "a torch held to a wall sets the house alight", lit and int(r["fires"]) > 0, int(r["fires"]) == 0, "%d fires at once at most" % r["fires"])
	var stones: Array = w.here(slot).filter(func(x: Dictionary) -> bool: return ValleyWorksFire.is_stone(x))
	ok("BURN", "pieces of wood are gone from the records, the stone wall and the hearth stand", lost.size() > 0 and w.here(slot).size() == n0 - lost.size() and stones.size() == 3
		and not dead.any(func(k: String) -> bool: return k.ends_with(":stone") and not k.begins_with("roof")), w.here(slot).size() == n0, "%d of %d gone, %d stones stand; the fire went out by itself: %s" % [lost.size(), n0, stones.size(), r["out"]])
	var free := true
	var stood := 0
	for d: Dictionary in lost:
		if String(d["kind"]) == "wall":
			stood += 1
			free = free and not HandBars.has("%s%d:%d" % [w._bars(), slot, int(d["id"])])
	ok("WAY", "what burnt is in nobody's way", free, HandBars.has("%s%d:%d" % [w._bars(), slot, int((stones[0] as Dictionary)["id"])]) == false, "%d walls" % stood)
	var others1: Array = w.here(slot).filter(func(x: Dictionary) -> bool: return WorksMatter.box_of(x).get_center().distance_to(o2) < 8.0).map(func(x: Dictionary) -> int: return int(x["id"]))
	ok("ELSE", "his other house, the town and the plots are as they were", others1 == others0 and _town_mark() == town0 and others0.size() == 12, others1.size() == 0, town0)
	ok("CREW", "a settler fetches water and throws it; a child runs", did.has("adult:fetch") and did.has("child:flee") and not did.has("child:fetch"), did.has("child:throw"),
		"%s, the child %.1f m" % [str(did.keys()), child.pos.distance_to(child0)])
	print("  slow steps: %s" % "; ".join(slow))
	ok("COST", "looking after the pieces costs the main thread under 2 ms a step, the step in which one goes under 4, and letting the cold house go, once, under 8",
		look_us < 2000 and gone_us > 0 and gone_us < 4000 and end_us > 0 and end_us < 8000, gone_us == 0 or end_us == 0, "%d us, %d us, %d us" % [look_us, gone_us, end_us])


## What the town and lane N have standing, in one word.
func _town_mark() -> String:
	var hs := ValleyHomestead.of(lv)
	return "%d buildings %s, homes %s" % [lv.world.landscape.building_records.size(), str(hash(var_to_str(lv.world.landscape.building_records))), str(hash(var_to_str(hs.state)))]


func _mend() -> void:
	var before := w.buildings(slot).size()
	stock(200)
	var ok_all := true
	for low: bool in [true, false]:                          # walls first, then what leans on them
		for d: Dictionary in lost:
			if (String(d["kind"]) == "roof") == low:
				continue
			var rec := WorksRules.make(int(w._st(slot)["next_id"]), String(d["kind"]), String(d["form"]), String(d["mat"]), roundi(float(d["x"]) * 4.0), roundi(float(d["y"]) * 4.0),
				roundi(float(d["z"]) * 4.0), roundi(float(d["yaw"]) / (PI * 0.5)), 0, 0, 0, lv.world.settlement_id)
			lv.player_actor.global_position = Vector3(float(d["x"]) + 3.4, o.y + 0.1, float(d["z"]) + 0.7)
			var r := w.set_piece(slot, rec)
			if not bool(r["ok"]):
				printerr("    not mended: %s: %s" % [str(d), str(r)])
				ok_all = false
	ok("MEND", "he sets the burnt pieces again, and it is a house as before", ok_all and w.buildings(slot).size() == 2, before == 2, "%d houses before, %d after" % [before, w.buildings(slot).size()])


func _spell() -> void:
	lost.clear()
	var me := lv.player_actor
	me.global_position = o + Vector3(8.0, 0.1, 1.0)
	sp.select_spell(slot, 0)
	sp.wake_near(o + Vector3(3.9, 1.0, 1.0))
	for sid: String in sp._pending.keys():
		sp._finish_pending(sid)
	var deeds0 := sp.chronicle_log.size()
	var hit := false
	for _k in 6:
		sp.will_of(int(sp.players[slot].actor)).cur = 74.0
		var r := sp.cast(slot, me.global_position + Vector3(0, 1.4, 0), o + Vector3(3.95, 0.9, 1.0))
		hit = hit or bool(r["matter"])
		for _i in 40:
			sp.step_async_once()
	var alight := w.fire.burning(slot)
	var site := sp.site_holding(o + Vector3(3.9, 1.0, 1.0))
	ok("SPELL", "his flame lights his own house", hit and alight, site == null)
	ValleyWorksFire.planted = &"never_gone"
	await _run(300)
	var kept := lost.size()
	ValleyWorksFire.planted = &""
	await _run(6000)
	ok("SPELL", "and it burns like any other", lost.size() > 0, kept > 0, "%d pieces" % lost.size())
	# now that it has burnt: the matter saw the damage and laid it to him, and nobody was told of a crime
	var mine := 0
	for d: Dictionary in sp.deed_log:
		if String(d.get("site", "")).begins_with("works:") and int(d["slot"]) == slot and int(d["kind"]) in [MatterDeeds.Kind.ARSON, MatterDeeds.Kind.BUILDING_DAMAGED, MatterDeeds.Kind.VANDALISM]:
			mine += 1
	ok("SPELL", "the burning is laid to him, and is no crime: the house was his", mine > 0 and sp.chronicle_log.size() == deeds0, mine == 0, "%d such deeds, %d told the Chronicle" % [mine, sp.chronicle_log.size() - deeds0])


func _save() -> void:
	var cap := JSON.stringify(w.capture_slot(slot))
	var n := w.here(slot).size()
	lv.set_process(true)
	lv.set_physics_process(true)
	if not await round_trip():
		ok("SAVE", "save, title and Continue", false, false)
		return
	ok("SAVE", "what burnt is gone after save, title and Continue, and the rest stands", JSON.stringify(w.capture_slot(slot)) == cap and w.here(slot).size() == n, w.here(slot).size() == n + lost.size(), "%d pieces" % n)


## The fault: an ember nobody lit in the works' own list. Whether the save would leave it out.
func _unwritten_with_ember(id: int) -> bool:
	w.fire._embers[slot] = [id]
	var none := not w.capture_slot(slot).has("alight")
	w.fire.forget_embers()
	return none


## Saved while his second house burns: after Continue it burns on, from the same pieces, and takes what fire takes.
func _save_alight() -> void:
	lv.set_process(false)
	lv.set_physics_process(false)
	sp = lv._valley_spells()
	sp.set_physics_process(false)
	sp.set_process(false)
	w.set_physics_process(false)
	lost.clear()
	w.work_removed.connect(func(_s: int, r: Dictionary) -> void: lost.append(r))
	lv.player_actor.global_position = o2 + Vector3(9.0, 0.1, 2.0)
	var wall := _id_of("wall", "timber", o2 + Vector3(4.0, 1.0, 1.0))
	ok("EMBERS", "nothing burns: nothing is written of a fire", not w.capture_slot(slot).has("alight"), _unwritten_with_ember(wall))
	w.fire.set_alight(slot, wall)
	var k := 0
	while k < 1500 and w.fire.alight(slot).is_empty():
		await _run(1)
		k += 1
	await _run(60)
	var before := w.fire.alight(slot)
	var n := w.here(slot).size()
	lv.set_process(true)
	lv.set_physics_process(true)
	if before.is_empty() or not await round_trip():
		ok("EMBERS", "saved while it burns, title and Continue", false, false, str(before))
		return
	lv.set_process(false)
	lv.set_physics_process(false)
	var after := w.fire.alight(slot)
	ValleyWorksFire.planted = &"no_embers"
	var kept0: Dictionary = w.fire._embers.duplicate(true)
	var held0: Array = w.fire._torches.duplicate(true)
	w.fire.forget_embers()
	w.fire.relight(slot, before)
	var unread := w.fire.alight(slot)
	ValleyWorksFire.planted = &""
	w.fire._embers = kept0
	w.fire._torches.assign(held0)
	ok("EMBERS", "the save knows which pieces burn", not before.is_empty() and w.here(slot).size() == n and after.size() > 0, unread.size() > 0, "%s, and after Continue %s" % [str(before), str(after)])
	lv.player_actor.global_position = o2 + Vector3(9.0, 0.1, 2.0)
	sp = lv._valley_spells()
	sp.set_physics_process(false)
	sp.set_process(false)
	sp.prewarm = false
	w.set_physics_process(false)
	lost.clear()
	w.work_removed.connect(func(_s: int, r: Dictionary) -> void: lost.append(r))
	# planted: the save's pieces not lit again
	var kept: Dictionary = w.fire._embers.duplicate(true)
	var held: Array = w.fire._torches.duplicate(true)
	ValleyWorksFire.planted = &"no_embers"
	w.fire.forget_embers()
	w.fire.relight(slot, before)
	for _i in 200:
		w.fire.tick()
		sp.step_async_once()
	var dark := w.fire.burning()
	ValleyWorksFire.planted = &""
	w.fire._embers = kept
	w.fire._torches.assign(held)
	var r := await _run(9000)
	ok("EMBERS", "it burns on after Continue, and takes what fire takes", int(r["fires"]) > 0 and lost.size() > 0 and bool(r["out"]), dark, "%s, %d pieces went" % [str(r), lost.size()])
	ok("EMBERS", "and when it is out nothing is written of it", not w.capture_slot(slot).has("alight"), _unwritten_with_ember(int(w.here(slot)[0]["id"])))

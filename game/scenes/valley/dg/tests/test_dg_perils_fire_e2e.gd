extends "res://scenes/valley/dg/tests/dg_perils_base.gd"
## Lane DG perils: a fire of the place, seen (docs/cloud/dg/HAMLET.md "A fire seen"). From New Journey. The Chronicle's
## own fire (Chronicle.debug_ignite writes the same command its fire day does); how long it burns and how many houses it
## has the Chronicle decides. The matter is stepped as the game steps it, on the worker.
##   MET     he is there: one house of the place, not his own, really burns, and he is told
##   CREW    the settlers carry water
##   BUCKET  he fills a bucket at the butt and throws it on the flames, by the interact key's own rows
##   SAVE    a journey saved while it burns finds the same house burning
##   GONE    what burnt is gone from the works' records, and the Chronicle has a house less; the rest stands
##   STORE   a house he saved: the food the Chronicle burnt with it is back in the store
##   SLEPT   he slept at home through all of it: it still burns, and he has his chance
##   AWAY    nobody near: one roof at most, never of his own house, walls standing, told
##   NONE    the Chronicle lost no house: neither does he
##   COST    what looking after it costs the main thread
## Run: godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_perils_fire_e2e.gd

var sp: ValleySpellCaster = null
var cost := 0
var whole := {}


func suite_name() -> String:
	return "DG_PERILS_FIRE_E2E"


func undo_faults() -> void:
	ValleyHamletFire.planted = &""
	ValleyWorksFire.planted = &""


func play() -> void:
	if not await found():
		return
	if not await settle(2, 120):
		ok("PLACE", "two households come", false, false)
		return
	whole = w.capture_slot(slot).duplicate(true)
	await _met()
	await _slept()
	await _away()
	ok("COST", "looking after a fire of the place costs the main thread under 6 ms a look", cost > 0 and cost < 6000, cost == 0, "%d us at most" % cost)


## The Chronicle lights the place; `hours` until anybody fights it there.
func ignite(strength: int, hours: int) -> bool:
	return bool(lv.session.chronicle.call(&"debug_ignite", int(hm.place(slot)["id"]), strength, hours))


func take_spells() -> void:
	sp = lv._valley_spells()
	sp.set_physics_process(false)
	sp.set_process(false)
	sp.prewarm = false
	sp.knobs["sim.fire_response_delay_s"] = 2.0
	w.set_physics_process(false)


func look(dt := 2.0) -> void:
	var t := AiDirector.thread_busy_usec()
	hm.blaze.tick(dt)
	cost = maxi(cost, AiDirector.thread_busy_usec() - t)


## Steps the matter and the fire's keeper until `until` says so or `most` steps are done.
func burn(most: int, until: Callable, each := Callable()) -> int:
	for k in most:
		if sp.sites.is_empty() or not sp._pending.is_empty():
			w.fire.tick()
			for sid: String in sp._pending.keys():
				sp._finish_pending(sid)
		sp.step_async_once()
		look(ValleySpellCaster.STEP_DT)
		if each.is_valid():
			each.call()
		if until.call():
			return k
		if k % 200 == 0:
			await process_frame
	return most


func pieces_of(house: int) -> int:
	for b: Dictionary in w.buildings(slot):
		if int(b["id"]) == house:
			return (b["pieces"] as Array).size()
	return 0


func own_id() -> int:
	return int(String(hm.survey(slot)["own"]).trim_prefix("w:"))


func _met() -> void:
	at_home()
	var lit := ignite(255, 24)
	await pass_time(60)
	hold_still(true)
	take_spells()
	var said := hm.last_toast
	ValleyHamletFire.planted = &"only_told"
	look()
	var none := not hm.blaze.live.is_empty()
	ValleyHamletFire.planted = &""
	look()
	var house := int(hm.blaze.live.get("house", 0))
	ok("MET", "a fire the Chronicle tells of finds one house of the place, and not his own", lit and house != 0 and house != own_id() and said == ValleyHamlet.word("fire_now", {"place": NAME}), none,
		"house %d, his own %d; '%s' then '%s'" % [house, own_id(), said, hm.last_toast])
	if house == 0:
		hold_still(false)
		return
	await burn(1200, func() -> bool: return w.fire.burning(slot))
	ok("MET", "and it burns", w.fire.burning(slot), sp.sites.is_empty())
	# saved while it burns
	hold_still(false)
	if not await round_trip():
		ok("SAVE", "save, title and Continue", false, false)
		return
	hm = ValleyHamlet.of(lv)
	hold_still(true)
	take_spells()
	at_home()
	if hm.blaze.live.is_empty():
		look()
	ok("SAVE", "after save, title and Continue the same house is alight", int(hm.blaze.live.get("house", 0)) == house, house == 0, str(hm.blaze.live.get("house", 0)))
	await burn(1200, func() -> bool: return w.fire.burning(slot))
	# the settlers and he himself
	hm.people.refresh()
	var did := {}
	var tally := {"thrown": 0, "dry": 0}
	var carry := func() -> void:
		hm.people._fire_crew()
		for f: ValleyHamletPeople.Folk in hm.people.folk:
			if f.water != "":
				did[f.water] = true
			hm.people._move(f, ValleySpellCaster.STEP_DT, Vector3.INF)
		if sp.steps % 20 == 0:
			_bucket(tally)
	var before := w.here(slot).size()
	var steps := await burn(9000, func() -> bool: return hm.blaze.live.is_empty(), carry)
	ok("CREW", "the settlers of the place carry water", did.has("fetch"), hm.people.folk.is_empty(), str(did.keys()))
	ok("BUCKET", "he fills a bucket at the butt and throws it on the flames", int(tally["thrown"]) > 2 and int(tally["cells"]) > 0, int(tally["dry"]) > 0, str(tally))
	var stands := pieces_of(house) > 0
	print("  the fire: %d steps, %d of %d pieces gone, the house stands: %s; '%s'" % [steps, before - w.here(slot).size(), before, stands, hm.last_toast])
	hold_still(false)
	hm._dirty = true
	await told_all()
	hm._places_tick = -1
	var homes := int(hm.place(slot)["homes"])
	ok("GONE", "the Chronicle is told of as many houses to let as still stand", hm.blaze.live.is_empty() and homes == (2 if stands else 1), homes == 3, "%d" % homes)
	# the Chronicle's own fire ends: the store
	var store := float(hm.place(slot)["food"])
	var ended := {}
	for _h in 60:
		await pass_time(60)
		var over := events(ValleyHamlet.EK_FIRE_CONTAINED)
		if not over.is_empty():
			ended = over[-1]
			break
	var burnt := float(hm.place(slot)["food"])
	take_spells()
	hm.set_process(false)
	var rec: Dictionary = hm.state[slot]
	print("  the Chronicle: %s; store %.0f then %.0f; record %s" % [str(ended.get("payload0", "-")), store, burnt, str(rec)])
	rec["fire_event"] = 1                                  # as it is for a house that was saved, whatever became of this one
	rec["fire_over"] = 1
	rec["fire_lost"] = maxi(1, int(ended.get("payload0", 0)))
	rec["fire_homes"] = 2
	rec["fire_state"] = ValleyHamletFire.SAVED
	var saved_rec := rec.duplicate()
	ValleyHamletFire.planted = &"store_stays_burnt"
	burnt = float(hm.place(slot)["food"])
	look()
	hm._places_tick = -1
	var still := float(hm.place(slot)["food"]) > burnt + 1.0
	ValleyHamletFire.planted = &""
	rec.merge(saved_rec, true)
	look()
	hm._places_tick = -1
	var back := float(hm.place(slot)["food"])
	ok("STORE", "for a house that was saved the burnt share of the store goes back, once", back > burnt + 1.0 and int(rec["fire_event"]) == 0, still, "%.0f, then %.0f" % [burnt, back])
	hm.set_process(true)
	w.set_physics_process(true)


## His own hand, as the interact key has it: the rows of the works where he stands, and the first of them used.
func _bucket(tally: Dictionary) -> void:
	for site: ValleyMatterSite in sp.sites:
		if not w.fire.burns(site.site_id):
			continue
		var full := w.fire.bucket.has(slot)
		var at := site.to_world(site.butt)
		if full:
			var f := site.watch.nearest_fire(site.to_local(at))
			if f.is_empty():
				return
			at = site.to_world(f["pos"] as Vector3)
		var out := Vector2(at.x - site.xf.origin.x, at.z - site.xf.origin.z).normalized() * 1.2
		lv.player_actor.global_position = Vector3(at.x + out.x, lv.world.ground_y_at(at.x + out.x, at.z + out.y) + 0.05, at.z + out.y)
		for t: Dictionary in w.interact_candidates(lv.player_actor.global_position):
			if not t.has("water"):
				continue
			if not full:
				w.interact(t)
				return
			var n0 := site.fire.throw_log.size()
			if int(tally["thrown"]) == 0 and not tally.has("tried"):
				tally["tried"] = true
				ValleyWorksFire.planted = &"dry_bucket"
				w.interact(t)
				w.fire._pour()
				tally["dry"] = site.fire.throw_log.size() - n0
				ValleyWorksFire.planted = &""
				return
			w.interact(t)
			w.fire._pour()
			if site.fire.throw_log.size() > n0:
				tally["thrown"] = int(tally["thrown"]) + 1
				tally["cells"] = int(tally.get("cells", 0)) + int((site.fire.throw_log[-1] as Dictionary)["cells"])
			return


## Every house whole again: what stood at first, as a load puts it back.
func mend() -> void:
	w.apply_restored(slot, whole.duplicate(true))
	hm._on_work(slot, {})
	await told_all()


func _slept() -> void:
	await mend()
	at_home()
	ignite(255, 24)
	hm.set_process(false)
	var rec: Dictionary = hm.state[slot]
	var from := int(rec["seen_event"])
	ValleyOrientation.pass_minutes(lv, 3 * 1440)
	take_spells()
	var over := events(ValleyHamlet.EK_FIRE_CONTAINED, 400)
	var lost := int((over[-1] as Dictionary)["payload0"]) if not over.is_empty() else 0
	ValleyHamletFire.planted = &"slept_and_lost"
	hm.tell_news(slot)
	var gone := hm.blaze._fall.size() > 0
	hm.blaze._fall.clear()
	ValleyHamletFire.planted = &""
	rec["seen_event"] = from
	hm.tell_news(slot)
	look()
	ok("SLEPT", "who slept at home through all of it finds it burning, and has his chance", lost > 0 and not hm.blaze.live.is_empty() and hm.blaze._fall.is_empty(), not gone,
		"the Chronicle: %d houses; house %s" % [lost, str(hm.blaze.live.get("house", 0))])
	# and he goes away from it
	var roofs: int = (hm.blaze.live.get("roofs", []) as Array).size()
	await burn(1200, func() -> bool: return w.fire.burning(slot))
	far(160.0)
	look()
	ok("SLEPT", "who leaves it burning loses the roof, and is told", hm.blaze.live.is_empty() and sp.sites.is_empty() and hm.blaze._fall.size() == roofs and was_told("fire_left"), roofs == 0, "%d roofs" % roofs)
	for _i in 40:
		look(0.2)
	hm.set_process(true)
	await told_all()


func _away() -> void:
	await mend()
	at_home()
	var own := own_id()
	hm.set_process(false)
	var rec: Dictionary = hm.state[slot]
	rec["fire_event"] = 1
	rec["fire_state"] = ValleyHamletFire.DUE
	ValleyHamletFire.planted = &"takes_his_own"
	look()
	ValleyHamletFire.planted = &""
	var his := hm.blaze._fall.any(func(r: Dictionary) -> bool: return (hm.blaze._house(slot, own)["pieces"] as Array).has(int(r["id"])))
	hm.blaze._fall.clear()
	hm.set_process(true)
	far(260.0)
	var n0 := w.here(slot).size()
	var walls0 := w.here(slot).filter(func(r: Dictionary) -> bool: return String(r["kind"]) != "roof").size()
	ignite(255, 24)
	await pass_time(3 * 1440)
	await frames(90)
	await told_all()
	hm._places_tick = -1
	var lost := n0 - w.here(slot).size()
	var walls := w.here(slot).filter(func(r: Dictionary) -> bool: return String(r["kind"]) != "roof").size()
	ok("AWAY", "nobody near: one house loses its roof and no more, never his own, and he is told", lost == 4 and walls == walls0 and pieces_of(own) > 0 and w.buildings(slot).size() == 2 and was_told("fire_away_roof")
		and int(hm.place(slot)["homes"]) == 1, not his, "%d pieces, '%s'" % [lost, String((hm.told[-1] as Dictionary)["text"])])
	await mend()
	ignite(1, 1)
	await pass_time(2 * 1440)
	await frames(30)
	ok("NONE", "a fire that had no house takes none", w.here(slot).size() == n0 and was_told("fire_away_none") and int((hm.state[slot] as Dictionary)["fire_event"]) == 0, not was_told("fire_away_none"), hm.last_toast)

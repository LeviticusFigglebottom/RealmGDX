extends "res://tests/life/test_fix_crime.gd"
## QA audit 2 #4 and PLAY_2 R3-C4..C8 (docs/cloud/x/law.md, "Charged when it is seen"): two journeys from New Journey,
## by keys and card buttons (the helpers of test_fix_crime.gd).
## Journey A, seen by the light of the fire:
##   CS1  the granary burnt while nobody looks: no charge at that moment, and the player is told so
##   CS2  staying by the blaze: somebody sees them; it is charged there and then (not at the night's report), at what
##        a hungry town asks (GRANARY_MIN_CP..GRANARY_MAX_CP), and the sheet, player_state and Crime screen agree
##   CS3  the watch catches a wanted player who keeps walking (move pace of RigActor.WALK, never standing still)
##   CS4  the arrest card asks the whole fine; going quietly is a long sentence, and nothing is left on the sheet
##   CS5  a late report of an older crime after the cells charges nothing (R3-C8); PLANTED: with the law's memory of
##        what was answered wiped, the same report does charge it
##        after the fire has caught, standing among those who come proves nothing (the window is BLAZE_S)
## Journey B, gone before anyone looked:
##   CS6  nobody saw: no charge that hour nor after the night's report, and the granary's keeper names nobody
##   CS7  a witness speaks up (planted): the assize card lists the arson before the plea, the confession names
##        exactly the card's charges, the granary is paid for in full (or as far as the purse goes) or answered in
##        gaol, and a stocks sentence moves the clock its two hours
##   CS8  PLANTED FAULT: a wanted player who only stands at the assize is taken after COURT_GRACE_S
##   CS9  zero script errors, zero orphan nodes
##   godot --headless --path game --script res://tests/life/test_crime_seen.gd

const WALK_PACE := 2.8         # RigActor.WALK


func _eyes() -> int:
	var dl: ValleyDeeds = v.session.deeds
	return CrimeWitness.witnesses(dl.store, dl.person_of(slot), 0, v.player_actor.global_position, dp().observers(), dp()._los).size()


## Sets the granary alight by its card while the game's own witness rule finds nobody looking. The deed record or {}.
func _burn_unseen(empty_street := false) -> Dictionary:
	await _esc()
	# The far side of the granary from the square.
	var gpos: Vector3 = ValleyDeeds.GRANARY_POS
	await LJ.walk_to(self, v, gpos + Vector3(5.5, 0.0, -2.0), 0.0)
	LJ.face(v, gpos)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 180000:
		# "empty street": the player looks up and down it first and waits while anyone is about within the fire's sight.
		if empty_street and dp().observers().any(func(o: Dictionary) -> bool: return (o.pos as Vector3).distance_to(v.player_actor.global_position) < ValleyLaw.BLAZE_SEEN_M and dp()._los(o.pos, v.player_actor.global_position + Vector3(0, 1.2, 0))):
			ValleyLawLife.pass_minutes(v, 30)
			await _frames(60)
			continue
		if _eyes() == 0:
			LJ.dry_sky(v)                      # this is of fire and witnesses, not of rain
			await _key(&"interact")
			await _frames(1)
			if "burn" in LJ.card_ids(v) and _eyes() == 0:
				var n0: int = v.session.deeds.log.size()
				await _press_card("burn")
				return v.session.deeds.log[-1] if v.session.deeds.log.size() > n0 else {}
			await _esc()
		await _frames(10)
	return {}


func _arson() -> Array:
	return law().open_charges(slot).filter(func(c: Dictionary) -> bool: return String(c.kind) == "Arson")


## Walks round `ring` at walking pace without a pause until the arrest card opens. Real seconds, or -1.
func _walk_until_arrest(ring: Array, limit_s: float) -> float:
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var walked := 0.0
	var i := 0
	while walked < limit_s:
		var p := v.player_actor.global_position
		var to: Vector3 = ring[i % ring.size()]
		var d := Vector2(to.x - p.x, to.z - p.z)
		if d.length() < 0.3:
			i += 1
			continue
		var st := d.normalized() * minf(WALK_PACE * dt, d.length())
		LJ.stand(v, Vector3(p.x + st.x, 0.0, p.z + st.y), to)
		await physics_frame
		walked += dt
		if dp().is_card_open() and "arrest:pay" in LJ.card_ids(v):
			return walked
	return -1.0


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "crime_seen_a")
	v = j.get("v")
	if v != null:
		slot = v.local_slot
		await _journey_a()
	else:
		_gate("CS1", false, "New Journey boots", String(j.get("error", "")))
	await LJ.finish(self, j)
	v = null
	await _frames(5)
	j = await LJ.begin(self, "crime_seen_b")
	v = j.get("v")
	if v != null:
		slot = v.local_slot
		await _journey_b()
	else:
		_gate("CS6", false, "New Journey boots again", String(j.get("error", "")))
	await _end(j, base)


func _journey_a() -> void:
	await _frames(4)
	# An older crime nobody has spoken of yet (for CS5): damage done with no one about.
	var dl: ValleyDeeds = v.session.deeds
	var old: Dictionary = dl.record(slot, &"Vandalism", {"pos": v.player_actor.global_position, "observers": [], "magnitude": 0.5, "place_key": "market"})
	var rec := await _burn_unseen()
	var t_burn := tick()
	_gate("CS1", not rec.is_empty() and (rec.witnesses as Array).is_empty() and _arson().is_empty() and law().blaze_burning(slot),
		"the granary burnt while nobody looked: no charge at that moment, its light can still name them", "%s charges=%s" % [str(rec.get("witnesses", "no deed")), _charges()])
	if rec.is_empty():
		return
	# Staying to watch it burn, on the side the square looks at.
	await LJ.walk_to(self, v, ValleyDeeds.GRANARY_POS + Vector3(-5.5, 0.0, 3.0), 0.0)
	var t1 := Time.get_ticks_msec()
	while _arson().is_empty() and law().blaze_burning(slot) and Time.get_ticks_msec() - t1 < 240000:
		await _frames(5)
	var took_s := float(Time.get_ticks_msec() - t1) / 1000.0
	var ar := _arson()
	var fine := int(ar[0].bounty) if not ar.is_empty() else 0
	var warrant := not dl.arrest_goal(slot).is_empty()
	_gate("CS2", ar.size() == 1 and int(ar[0].ev) == int(rec.event) and took_s <= ValleyLaw.BLAZE_S + 2.0 and fine >= ValleyLaw.GRANARY_MIN_CP
		and fine <= ValleyLaw.GRANARY_MAX_CP and _agree(_readers()) and warrant,
		"seen by the light of the fire: charged there and then at what a hungry town asks; one record; the watch has the warrant",
		"%d min after, '%s', %s, shortage %s, %s" % [tick() - t_burn, ValleyLawLife.of(v).last_line, _charges(), str(ValleyDeedConsequences.shortage(v.session, v.session.active_settlement_id)), str(_readers())])
	if ar.is_empty():
		return
	var y := 0.0
	var ring := [Vector3(8, y, -4), Vector3(-8, y, -4), Vector3(-8, y, 8), Vector3(8, y, 8)]
	var took := await _walk_until_arrest(ring, 180.0)
	_gate("CS3", took >= 0.0, "the watch catches a wanted player who never stands still", "after %.0f s of walking; the guard walked %.0f m" % [took, dp().pursuit.walked_m])
	if took < 0.0:
		return
	var facts := _card_facts()
	var due := law().fine_due(slot)
	await _press_card("arrest:jail")
	await _frames(4)
	var hrs := int(law().sentence(slot).get("hours", 0))
	_gate("CS4", facts.contains("arson") and facts.contains(VoiceWords.money(due)) and due >= fine and hrs >= 24 and hrs <= ValleyLaw.SENTENCE_MAX_H
		and law().open_charges(slot).is_empty() and not bool(_readers().law_wanted), "the card asks the whole fine; going quietly is days in the cell, and the sheet is clean",
		"'%s' due %d, %d h, %s" % [facts, due, hrs, str(_readers())])
	await _key(&"interact")
	await _press_card("wait_out")
	await _frames(20)
	var teller := int(dl.person_by_key("marta_quillfeather"))
	dl.store.add_info(teller, int(old.event), 0, 230, 0, 0, 230)
	dl.store.add_info(teller, int(rec.event), 0, 230, 0, 0, 230)
	var late := law().charge_known(slot)
	ValleyLawLife.pass_minutes(v, 120)
	await _frames(40)
	var clean := late == 0 and law().open_charges(slot).is_empty() and dl.arrest_goal(slot).is_empty()
	(law()._st(slot)["answered"] as Array).clear()                  # PLANTED: the law forgets what was answered
	var planted := law().charge_known(slot)
	_gate("CS5", not law().serving(slot) and clean and planted == 1, "a late report after the cells charges nothing; PLANTED: without the answered list it would",
		"late=%d planted=%d %s" % [late, planted, _charges()])


func _journey_b() -> void:
	await _frames(4)
	var dl: ValleyDeeds = v.session.deeds
	ValleyLawLife.pass_minutes(v, posmod(26 * 60 - posmod(tick(), 1440), 1440))      # two in the morning: the town sleeps
	await _frames(60)
	var rec := await _burn_unseen(true)
	if rec.is_empty():
		_gate("CS6", false, "the granary burnt while nobody looked")
		return
	# Straight out of its light, away from the town.
	var gpos: Vector3 = ValleyDeeds.GRANARY_POS
	var t0 := Time.get_ticks_msec()
	# ... the way that keeps farthest from everyone about.
	var away := Vector3.ZERO
	var far := -1.0
	for k in 16:
		var to := gpos + Vector3(cos(TAU * k / 16.0), 0.0, sin(TAU * k / 16.0)) * 45.0
		var near := 999.0
		for o: Dictionary in dp().observers():
			for f: float in [0.25, 0.5, 1.0]:
				near = minf(near, (o.pos as Vector3).distance_to(gpos.lerp(to, f)))
		if near > far:
			far = near
			away = to
	await LJ.walk_to(self, v, away, 0.0)
	var t_esc := float(Time.get_ticks_msec() - t0) / 1000.0
	var named_early := not _arson().is_empty()
	var n0 := tick()
	ValleyLawLife.pass_minutes(v, 12 * 60)        # past the night's report (03:00) and the watch's next hours
	await _frames(40)
	var wendel := int(dl.person_by_key("wendel_marsh"))
	_gate("CS6", (rec.witnesses as Array).is_empty() and not named_early and _arson().is_empty() and dl.arrest_goal(slot).is_empty()
		and (dl.store.info_row(wendel, int(rec.event)) as Dictionary).is_empty() and not law().blaze_burning(slot),
		"nobody saw: no charge then, nor after the night's report; the granary's keeper names nobody",
		"out of the light in %.0f s (named then: %s); %d min later charges=%s, '%s'" % [t_esc, str(named_early), tick() - n0, _charges(), ValleyLawLife.of(v).last_line])

	# PLANTED witness, then the assize.
	dl.store.add_info(int(dl.person_by_key("marta_quillfeather")), int(rec.event), 0, 230, 0, 0, 230)
	var court: Vector3 = ValleyLawLife.of(v).places(v).court
	await LJ.walk_to(self, v, court, 1.0)
	await _frames(2)
	if dp().is_card_open():
		await _esc()
	await _key(&"interact")
	await _frames(2)
	var facts := _card_facts()
	var fires := int(_arson()[0].bounty) if not _arson().is_empty() else 0
	var words := law().charge_words(slot)
	var c0 := purse()
	var m0 := tick()
	await _press_card("plead_guilty")
	await _frames(4)
	var hist: Array = v.session.hub_cc.trials.trial_history_by_slot.get(slot, [])
	var verdict := String((hist[-1] as Dictionary).verdict) if not hist.is_empty() else ""
	var line := ValleyLawLife.of(v).last_line
	var paid := c0 - purse()
	var ok7 := (verdict == "gaol_sentence" and law().serving(slot)) or (verdict in ["fined", "stocks_pillory"] and paid >= mini(fires, c0))
	if verdict == "stocks_pillory":
		ok7 = ok7 and tick() - m0 >= ValleyLaw.STOCKS_H * 60 - 5 and not law().serving(slot)
	_gate("CS7", facts.contains("arson (%d)" % fires) and fires >= ValleyLaw.GRANARY_MIN_CP and line.contains("You confess to %s before" % words) and ok7,
		"the assize lists the arson before the plea; the confession is the card's charges; the granary is paid for",
		"'%s' -> '%s' paid %d of purse %d, clock +%d" % [facts, line, paid, c0, tick() - m0])
	if law().serving(slot):
		await _key(&"interact")
		await _press_card("wait_out")
		await _frames(10)

	# PLANTED: a new crime with a warrant, and a player who only stands before the court.
	await _esc()
	await LJ.walk_to(self, v, court, 1.0)
	var r8: Dictionary = dl.record(slot, &"Vandalism", {"pos": v.player_actor.global_position, "observers": [], "magnitude": 1.0, "place_key": "market"})
	dl._tell(ValleyDeeds.WATCH_CAPTAIN_KEY, int(r8.event), int(dl.person_by_key("marta_quillfeather")))
	law()._hue[slot] = [{"guard": ValleyDeeds.WATCH_CAPTAIN_KEY, "ev": int(r8.event), "teller": int(dl.person_by_key("marta_quillfeather"))}]
	await _frames(4)
	var had := not dl.arrest_goal(slot).is_empty()
	var waited := 0.0
	while waited < 180.0 and not (dp().is_card_open() and "arrest:pay" in LJ.card_ids(v)):
		await physics_frame
		waited += 1.0 / float(Engine.physics_ticks_per_second)
	_gate("CS8", had and waited < 180.0 and waited >= ValleyDeedsPresenter.COURT_GRACE_S - 1.0, "standing at the assize is no hiding place: the watch waits a while, then comes",
		"warrant=%s card after %.0f s" % [str(had), waited])

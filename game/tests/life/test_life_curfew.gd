extends "res://tests/life/test_fix_crime.gd"
## Cloud X, the night (docs/cloud/x/night.md): a curfew that is kept, and somebody met in the dark. From New Journey, by keys,
## card buttons and walking; time passes by the valley's one way (ValleyLawLife.pass_minutes, what a wait runs).
## PLANTED for the journey: 60 coppers more in the purse. The granary is set alight by its own card, where nobody sees it.
##   BOOT New Journey boots
##   CF1  a night without a curfew: the watch says a word, once, and asks nothing
##   CF2  after the fire a curfew is proclaimed: the board says from when to when, how many nights and which morning ends it;
##        nobody is stopped in its first hour
##   CF2c later that night he goes with the watchman: the lock-up until six, and it costs nothing
##   CF3  the next night a watchman who sees him hails him, walks up and asks; a name nobody knows is no answer; the fine is
##        paid out of the one purse; the night has no second stop
##   CF4  F5 and F9 keep the curfew, its end and the stop
##   CF5  the night after he runs and gets away: known by face, the sum is posted on his name
##   CF6  PLANTED FAULT: a watch that looks past the curfew stops nobody in the same place and time; then he runs too late, is
##        caught, and it costs twice
##   CF7  the last morning: lifted, said, and not proclaimed again within the gap although the town is still troubled
##   CF8  a thief met at night within a week of nights out: E at the shutters, let go on, followed, the hiding place found,
##        the till money brought back to its keeper (the purses add up)
##   CF9  never two nights running, and a sleeper is never stopped
##   CF10 zero script errors, zero orphan nodes
##   godot --headless --path game --script res://tests/life/test_life_curfew.gd

const TAG := "life_curfew"


func night() -> ValleyNightLife:
	return ValleyNightLife.of(v)


func st() -> Dictionary:
	return ValleyNight.state(v.session)


func now() -> int:
	return ValleyOrientation.visible_minute(v)


func store() -> Object:
	return v.session.deeds.store


func wealth(id: int) -> int:
	return int(store().persons[id].wealth) / 65536


## On to `hour`:`minute` (tomorrow when it is past). Whoever rests meanwhile is not out: the body stands behind the Flagon's
## hall for the wait, where a player waits.
func _to(hour: int, minute := 0) -> void:
	await _esc()
	ValleyLawLife.pass_minutes(v, posmod(hour * 60 + minute - now(), 1440))
	await _frames(12)


## Away from the town's eyes (the edge of the meadow) while the clock is moved.
func _aside() -> void:
	LJ.stand(v, Vector3(-60.0, 0.0, 60.0))
	await _frames(4)


## The `n`-th watchman out at his work.
func _watchman(n := 0) -> ValleyResidents.Agent:
	var res := ValleyNightLife.residents_of(v)
	var out: Array[ValleyResidents.Agent] = []
	for a: ValleyResidents.Agent in res.agents:
		if ValleyNightLife.on_duty(a) and (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) and not res.external_hold.has(a.eid):
			out.append(a)
	return out[n % out.size()] if not out.is_empty() else null


## Before one watchman after another until one has walked up and asks. Whether a man notices is thrown once an hour for each
## (CrimeWitness, the law's own rule): when none of them does, the next hour has its own throw.
func _asked() -> bool:
	for _h in 3:
		if await _before_watch(9.0, _stopped):
			return true
		await _aside()
		ValleyLawLife.pass_minutes(v, 60)
		await _frames(12)
	return false


## Into a watchman's way: the player walks up before him, `m` paces off, and stands there until `until` holds (or `secs`).
func _before_watch(m: float, until: Callable, secs := 40.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		if bool(until.call()):
			return true
		var a := _watchman((Time.get_ticks_msec() - t0) / 8000)
		if a != null and night().mode == "":
			for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0]:      # in the open, not in somebody's wall
				var q := a.pos + Vector3(sin(a.yaw + turn), 0.0, cos(a.yaw + turn)) * m
				if ValleyNightLife.residents_of(v).nav.box_index_at(Vector2(q.x, q.z), 0.6) < 0:
					LJ.stand(v, q, a.pos)
					break
		await _frames(20)
	return bool(until.call())


## A way out: along the town's own ways, round its houses, out into the fields and not past the watchman. Looked
## up before he runs (it takes longer than a frame).
func _way_out(foe3: Vector3) -> PackedVector2Array:
	var res := ValleyNightLife.residents_of(v)
	var p := v.player_actor.global_position
	var here := Vector2(p.x, p.z)
	var foe := Vector2(foe3.x, foe3.z)
	var path := PackedVector2Array()
	var best := -INF
	for k in 16:                                  # out of the houses, a sprint of fifteen seconds
		var post := here + Vector2.from_angle(TAU * float(k) / 16.0) * 75.0
		if post.length() > 115.0:
			continue
		var way := res.nav.find_path(here, post)
		if way.is_empty():
			continue
		var long := 0.0                       # a way too short to lose him on is a trap at its end
		for i in range(1, way.size()):
			long += way[i].distance_to(way[i - 1])
		var near := INF                       # how near the way leads past him, but for its first steps
		var at := here
		for q: Vector2 in way:
			if at.distance_to(here) > 3.0 or q.distance_to(here) > 3.0:
				near = minf(near, Geometry2D.get_closest_point_to_segment(foe, at.move_toward(q, 2.5), q).distance_to(foe))
			at = q
		var shut := 0.0                       # something stands in it (the town's ways do not know every cart): he sees it and runs elsewhere
		at = here
		for q: Vector2 in way:
			while shut == 0.0 and at.distance_to(q) > 0.05 and at.distance_to(here) < 48.0:
				var on := at.move_toward(q, 0.8)
				var from3 := LJ.ground(v, Vector3(at.x, 0.0, at.y)) + Vector3(0.0, 0.3, 0.0)
				var to3 := LJ.ground(v, Vector3(on.x, 0.0, on.y)) + Vector3(0.0, 0.3, 0.0)
				if v.player_actor.test_move(Transform3D(v.player_actor.global_basis, from3), to3 - from3):
					shut = 400.0 - 5.0 * at.distance_to(here)
				at = on
		var sc := -shut + post.distance_to(foe) + minf(near, 5.0) * 20.0 + minf(long, 80.0) * 3.0
		if sc > best:
			best = sc
			path = way
	print("    the way out: %.0f points, worth %.0f" % [path.size(), best])
	return path


## Runs it at a sprint (RigActor's 5 m/s) until `until` holds.
func _sprint(path: PackedVector2Array, until: Callable, secs := 40.0) -> void:
	var t0 := Time.get_ticks_msec()
	var told := 0
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0) and not bool(until.call()):
		await process_frame
		var step := 5.0 * v.get_process_delta_time()      # the frame's own time, which the watchman runs by: a full machine drops physics steps
		var p := v.player_actor.global_position
		var here := Vector2(p.x, p.z)
		if path.is_empty():
			path = _way_out(_guard_pos())         # at the end of that street: the next one
		while step > 0.0 and not path.is_empty():
			var d := here.distance_to(path[0])
			if d <= step:
				here = path[0]
				step -= d
				path.remove_at(0)
			else:
				here = here.move_toward(path[0], step)
				step = 0.0
		var ahead := Vector3(path[0].x, 0.0, path[0].y) if not path.is_empty() else Vector3(here.x, 0.0, here.y + 1.0)
		LJ.stand(v, Vector3(here.x, 0.0, here.y), ahead)
		if Time.get_ticks_msec() - t0 > 1000 * (told + 1):
			told += 1
			var g := _guard_pos()
			print("    %d s: at %s, the watchman %.1f m off" % [told, str(here.snapped(Vector2(0.1, 0.1))), here.distance_to(Vector2(g.x, g.z))])


func _stopped() -> bool:
	return night().card_kind() == "stop"


func _journey() -> Dictionary:
	return await LJ.begin(self, TAG)


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await _journey()
	v = j.get("v")
	if _gate("BOOT", bool(j.get("ok", false)) and law() != null and night() != null, "New Journey boots the valley", String(j.get("error", ""))):
		slot = v.local_slot
		await _frames(4)
		law().pay(slot, 60)
		await _live()
	await _end(j, base)


## The granary, set alight by its own card when nobody sees him (the question he answers by looking about).
func _burn_unseen() -> bool:
	LJ.dry_sky(v)      # this is of the curfew after a fire, not of rain: a wet thatch only smokes (cloud WE)
	var gpos: Vector3 = ValleyDeeds.GRANARY_POS
	await LJ.walk_to(self, v, gpos + Vector3(-4.5, 0.0, 0.0), 0.0)
	LJ.face(v, gpos)
	var clear := 0
	for i in 90:                                # till nobody could tell, twice in a row; somebody at his post there: a quarter of an hour on
		var who := CrimeWitness.witnesses(store(), v.session.deeds.person_of(slot), 0, v.player_actor.global_position, dp().observers(), dp()._los)
		clear = clear + 1 if who.is_empty() else 0
		if clear >= 2:
			break
		if i % 15 == 14:
			print("    at the granary, seen by %s" % str(who.map(func(id: int) -> String: return store().first_name(id))))
			ValleyLawLife.pass_minutes(v, 15)
		await _frames(20)
	await _key(&"interact")
	await _frames(2)
	var ok := "burn" in LJ.card_ids(v)
	await _press_card("burn")
	var rec: Dictionary = {}
	for r: Dictionary in v.session.deeds.log:
		if String(r.get("kind", "")) == "Arson":
			rec = r
	print("    burnt after %d looks round; seen by %s" % [clear, str((rec.get("witnesses", []) as Array).map(func(id: int) -> String: return store().first_name(id)))])
	await _aside()                              # and away from the light of it, till it no longer names whom it shows (ValleyLaw.BLAZE_S)
	var t1 := Time.get_ticks_msec()
	while law().blaze_burning(slot) and Time.get_ticks_msec() - t1 < 90000:
		await _frames(20)
	return ok and bool(v.session.get_structure_state(0).get("granary_burned", false))


func _live() -> void:
	# ---- CF1: no curfew ----
	st()["rolled"] = ValleyNight.night_of(now()) + (1 if now() % 1440 >= 720 else 0)      # PLANTED: this first night holds no affair (CF8 wants its own)
	st()["on"] = false
	await _aside()
	await _to(22, 40)
	st()["rolled"] = ValleyNight.night_of(now())
	st()["on"] = false
	night().last_line = ""
	var c1 := purse()
	var said := await _before_watch(4.0, func() -> bool: return int(ValleyNight.slot_of(v.session, slot)["word"]) == ValleyNight.night_of(now()))
	var word1 := night().last_line
	night().last_line = ""
	var again := await _before_watch(4.0, func() -> bool: return night().mode != "" or night().last_line != "", 6.0)
	_gate("CF1", said and word1 != "" and not again and purse() == c1 and not ValleyNight.stands(v.session), "without a curfew the watch says a word, once a night, and asks nothing", word1)

	# ---- CF2: the fire, the proclamation ----
	await _aside()
	var burnt := await _burn_unseen()
	_gate("CF2a", burnt and law().bounty(slot) == 0, "the granary burns and nobody saw whose hand it was", _charges())
	for _i in 24:                               # the town takes it in on its next hour
		if ValleyNight.stands(v.session):
			break
		ValleyLawLife.pass_minutes(v, 5)
		await _frames(40)
	var cf: Dictionary = st()["curfew"]
	var head: Dictionary = (v.session.quest_board.proclamations as Array).filter(func(p: Dictionary) -> bool: return String(p.get("reason", "")) == "curfew").front() if ValleyNight.stands(v.session) else {}
	var text := String(head.get("text", ""))
	_gate("CF2", not cf.is_empty() and "21:00 until 06:00" in text and ValleyNight.date(int(cf.get("until", 0))) in text and "nights" in text and int(cf.get("until", 0)) - now() <= 4 * 1440,
		"a curfew is proclaimed on the board: from when to when, how many nights, which morning it ends", text)
	var grace := now() < int(cf.get("at", 0)) + 60
	var early := await _before_watch(5.0, func() -> bool: return night().mode != "", 6.0)
	_gate("CF2b", grace and not early, "nobody is stopped in the hour after it was read out", "%d min after" % (now() - int(cf.get("at", 0))))
	if cf.is_empty():
		return

	# ---- CF2c: the lock-up, which costs nothing but the night ----
	await _aside()
	ValleyLawLife.pass_minutes(v, 70)
	await _frames(12)
	st()["rolled"] = ValleyNight.night_of(now())
	st()["on"] = false
	var c2 := purse()
	var came2 := await _asked()
	await _press_card("go")
	var cell: Vector3 = ValleyLawLife.of(v).places(v)["cell"]
	var inside := Vector2(v.player_actor.global_position.x - cell.x, v.player_actor.global_position.z - cell.z).length() < 3.0
	var till6 := law().serving(slot) and absi(posmod(int(law().sentence(slot).get("release_tick", 0)), 1440) - 360) <= 60
	await _key(&"interact")
	await _press_card("wait_out")
	await _frames(6)
	_gate("CF2c", came2 and inside and till6 and not law().serving(slot) and purse() == c2 and law().open_charges(slot).is_empty(), "he goes with the watchman: the lock-up until six, no coin, no charge",
		"%s, inside %s, %s, let out %02d:%02d" % [str(came2), str(inside), str(till6), now() % 1440 / 60, now() % 60])

	# ---- CF3: stopped, asked, fined ----
	await _aside()
	await _to(21, 30)
	st()["rolled"] = ValleyNight.night_of(now())
	st()["on"] = false
	var c3 := purse()
	var came := await _asked()
	var ids := LJ.card_ids(v)
	var facts := _card_facts()
	await _press_card("who")
	var ids2 := LJ.card_ids(v)
	_gate("CF3a", came and "who" in ids and "fine" in ids and "bribe" in ids and "run" in ids and "go" in ids and "06:00" in facts and not "who" in ids2 and "fine" in ids2,
		"a watchman who sees him walks up and asks: a word, coin, the lock-up or his heels; an unknown name is no answer", "%s | %s" % [str(ids), facts])
	await _press_card("fine")
	_gate("CF3", purse() == c3 - 15 and night().last_stop == "fine" and night().mode == "" and int(ValleyNight.slot_of(v.session, slot)["stop"]) == ValleyNight.night_of(now()),
		"the fine is paid from the one purse and he is let go", "%d -> %d, %s" % [c3, purse(), night().last_line])
	var twice := await _before_watch(5.0, func() -> bool: return night().mode != "", 10.0)
	_gate("CF3b", not twice, "once a night: before another watchman he is left alone")

	# ---- CF4: F5, F9 ----
	await _esc()
	var until := int(st()["curfew"]["until"])
	await _key(&"quick_save")
	await _frames(6)
	st()["curfew"] = {}                         # PLANTED: what the load must bring back
	ValleyNight.slot_of(v.session, slot)["stop"] = -1
	await _key(&"quick_load")
	await _frames(20)
	_gate("CF4", int((st()["curfew"] as Dictionary).get("until", 0)) == until and ValleyNight.stopped(v.session, slot, now()), "saved and loaded: the curfew, its end and tonight's stop", str(st()["curfew"]))

	# ---- CF6: the planted fault, then caught ----
	await _aside()
	await _to(21, 30)
	st()["rolled"] = ValleyNight.night_of(now())
	st()["on"] = false
	ValleyNightLife.planted_blind_watch = true
	var blind := await _before_watch(9.0, func() -> bool: return night().mode != "", 17.0)
	ValleyNightLife.planted_blind_watch = false
	var c6 := purse()
	var came6 := await _asked()
	_gate("CF6a", not blind and came6, "PLANTED FAULT: a watch that looks past the curfew stops nobody; mended, the same place and hour stop him")
	await _press_card("run")
	var t6 := Time.get_ticks_msec()
	while night().mode != "" and Time.get_ticks_msec() - t6 < 20000:
		await _frames(6)
	_gate("CF6", night().last_stop == "caught" and purse() == c6 - 30, "he runs too late and is caught: twice the fine", "%s, %d -> %d" % [night().last_stop, c6, purse()])

	# ---- CF5: away ----
	await _aside()
	await _to(21, 30)
	st()["rolled"] = ValleyNight.night_of(now())
	st()["on"] = false
	var c5 := purse()
	var came5 := await _asked()
	var way := _way_out(_guard_pos())
	LJ.press_card(v, "run")                     # and off at once
	await _sprint(way, func() -> bool: return night().mode == "")
	_gate("CF5", came5 and night().last_stop == "away" and purse() == c5 and law().posted_fines(slot) == 20 and "posted on your name" in night().last_line,
		"his heels: he gets away with his coin, but his face was known and the sum is posted", "stopped %s, %s; %s" % [str(came5), night().last_stop, night().last_line])

	# ---- CF7: lifted ----
	await _aside()
	for _i in 6:
		if not ValleyNight.stands(v.session):
			break
		await _to(6, 10)
		await _frames(20)
	var over := int(st()["curfew_over"])
	v.session.deeds.store.town_reasons = ["unrest"]       # PLANTED: the town is as troubled as ever
	night()._tick_curfew(v)
	_gate("CF7", over == until and (st()["curfew"] as Dictionary).is_empty(), "on the morning it was to end the curfew is over, and none follows within the gap", "over %d, until %d" % [over, until])

	await _thief()
	# ---- CF9 ----
	var n9 := int(st()["last"])
	st()["rolled"] = -1
	await _aside()
	await _to(23, 0)
	_gate("CF9", ValleyNight.night_of(now()) == n9 + 1 and not ValleyNight.affair_tonight(v.session, now()), "never two nights running")


func _guard_pos() -> Vector3:
	var a := ValleyNightLife.residents_of(v).agent(night()._errand.guard_key)
	return a.pos if a != null else Vector3.ZERO


## Out in the dark near the stalls, night after night, until somebody is about. The affair, {} when a week held none.
func _meet(want: String) -> Dictionary:
	for _n in 9:
		await _aside()
		await _to(0, 15)
		await LJ.walk_to(self, v, dp().stall_front_at(0, 0.0) + Vector3(9.0, 0.0, 6.0), 0.0)
		LJ.face(v, dp().stall_front_at(0, 0.0))
		await _frames(60)
		var af := night().affair(v)
		if af.is_empty() or int(af["night"]) != ValleyNight.night_of(now()):
			var pool := night()._at_home(v)
			print("  night %d: quiet (%s) at %s: abroad %s, modal %s, mode '%s', at home %d, goes %d, minute %d" % [ValleyNight.night_of(now()), str(st()["on"]), str(v.player_actor.global_position),
				str(night()._abroad(v)), str(v._is_any_modal_open()), night().mode, pool.size(), ValleyNight.who_goes(v.session, pool, now()), now() % 1440])
			continue
		print("  night %d: %s by %s" % [int(af["night"]), af["kind"], store().display_name(int(af["who"]))])
		if want != "" and String(af["kind"]) != want:
			continue
		return af
	return {}


func _body(person: int) -> ValleyResidents.Agent:
	return night()._agent(v, person)


## Until the affair's step is one of `steps` (or `secs` have gone).
func _await_step(af: Dictionary, steps: Array, secs := 90.0) -> bool:
	var t0 := Engine.get_physics_frames()          # (the game's seconds, by which the affair goes on: a full machine drops steps)
	while Engine.get_physics_frames() - t0 < int(secs * Engine.physics_ticks_per_second):
		if String(af["step"]) in steps:
			return true
		if String(af["step"]) == "end":
			return false
		await _frames(6)
	return false


## Up to the one in the dark: E under the night's own words, the card open.
func _step_up(af: Dictionary) -> bool:
	for _t in 40:
		var a := _body(int(af["who"]))
		await LJ.walk_to(self, v, a.pos, 1.4)
		await _frames(1)
		if LJ.prompt(v).contains("Step up"):
			await _key(&"interact")
			await _frames(1)
			if night().card_kind() == "affair":
				return true
	print("  no card: prompt '%s' step %s" % [LJ.prompt(v), af["step"]])
	return false


func _thief() -> void:
	var af := await _meet("theft")
	if not _gate("CF8a", not af.is_empty(), "a thief is met within a week of nights out"):
		return
	var victim := int(af["victim"])
	var who := int(af["who"])
	var sum := wealth(victim) + wealth(who)
	var till := wealth(victim)
	await _await_step(af, ["work"])
	var heard := night().last_line
	await _await_step(af, ["carry"], 40.0)
	var coin := int(af["coin"])
	var took := coin > 0 and wealth(victim) == till - coin and wealth(victim) + wealth(who) == sum
	var up := await _step_up(af)
	var ids := LJ.card_ids(v)
	var body := _card_facts()
	await _press_card("follow")
	_gate("CF8b", "shutters" in heard and took and up and "stop" in ids and "watch" in ids and "away" in ids and "share" in ids,
		"heard at the shutters, the till money moved from purse to purse; the card stops, reports, follows or looks away", "%s | %d of %d | %s | %s" % [heard, coin, till, str(ids), body])
	# behind them, some way off
	var t0 := Time.get_ticks_msec()
	while String(af["step"]) in ["carry", "hide"] and Time.get_ticks_msec() - t0 < 90000:
		var a := _body(who)
		var p := v.player_actor.global_position
		if Vector2(a.pos.x - p.x, a.pos.z - p.z).length() > 11.0:
			await LJ.walk_to(self, v, a.pos, 10.0)
		else:
			LJ.face(v, a.pos)
			await _frames(6)
	var shown := String(night().knows(v).get("how", ""))
	var place: Vector3 = night()._spots(v, af)["stash"]
	await LJ.walk_to(self, v, place, 1.0)
	await _frames(2)
	var words := LJ.prompt(v)
	await _key(&"interact")
	await _frames(1)
	var open := night().card_kind() == "stash"
	await _press_card("return")
	_gate("CF8", bool(af.get("hidden", true)) == false and shown == "shown" and "Look where" in words and open and wealth(victim) == till and wealth(who) + wealth(victim) == sum,
		"followed to the hiding place, and the money brought back to its keeper", "%s; '%s'; till %d -> %d; %s" % [shown, words, till, wealth(victim), night().last_line])

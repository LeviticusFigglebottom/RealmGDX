extends SceneTree
## B2 cloud X factions (docs/cloud/x/factions.md): from New Journey, by player commands only (walk, interact, the
## card's buttons, the game's own rest and the hall's bunk), a stranger becomes an Elder of the realm that holds the
## valley, puts motions before its council, lobbies it, sleeps until it sits on the living clock, hears the outcome
## cried in town, and sees the town change; the hall's shut door opens; save and load keep it; the effect fades
## back to nothing and the policy lapses.
##   F1  the realm's hall stands at its door in town: the interact key would use it and the prompt names it
##   F2  a stranger asks to join: refused, the reason spoken (standing); nothing taken
##   F3  planted fault: an outsider cannot put a motion: refused naming the rank it needs; no motion made
##   F4  the members' door is shut to a stranger, the reason spoken
##   F5  standing earned by the player's own deeds at the road watch's checkpoint (the rank verbs), up to the
##       routine ceiling and no further (ValleyRankVerbs.ROUTINE_STANDING_CEILING, cloud P's soak: the watch carries
##       a newcomer to Warden at most)
##   F5r past that, deeds that matter: out on the road, helping whom the road brings (cloud Y's wild encounters)
##   F5n the nights between: the Flagon's door names the rest on the HUD and E takes a room (was a method call)
##   F6  joined at the hall: an oath and dues from the purse
##   F7  promoted at the hall up to Elder, one rank a visit, each when earned
##   F8  the door that was shut opens (Sworn, standing, good name)
##   F9  motions put before the council (lower_tariff, fund_watch); lobbied, each councillor once
##   F10 slept until the council sits: it sat on the living clock, the outcome cried in town and on the notice board
##   F11 the measured town effect: stall prices lower (tariff relief), the watch's shift pays more (funded watch);
##       bounded by the data's peak
##   F12 quick save and quick load keep the rank, the resolved motions and the effect
##   F13 the effect fades to nothing and lapses (the policy may be asked for again)
##   F14 0 orphan nodes
## Keys go through Input.parse_input_event (E, Esc, F5, F9) as QA's player driver sends them; card buttons are
## pressed; walking is LifeJourney's step walk.
## Run: godot --headless --path game --script res://tests/life/test_life_factions.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley = null
var hall: ValleyFactionHall = null
var joined := {}
var promotions: Array = []
var paid_dues := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	TownMatters.planted_silent = true          # cloud MQ: here the player alone puts motions; the town's own (test_valley_matters_2) would lie there first
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _council() -> ValleyCouncil:
	return ValleyCouncil.of(v.session)


func _rep() -> Dictionary:
	return ValleyRankVerbs.of(v.session).rep(v.local_slot)


func _purse() -> int:
	return _council().coin_of(v.local_slot)


func _hall_at() -> Vector3:
	return hall.hall_pos(v)


func _checkpoint_at() -> Vector3:
	for rh: Dictionary in ValleyEconomyBinding.of(v).rehost_points(v.player_actor.global_position):
		if String(rh["id"]) == "road_patrol":
			return rh["pos"]
	return Vector3.INF


## One press and release of a physical key through the whole viewport, as QA's player driver sends it
## (claude/cloud-qa-play1, game/tests/qa/qa_play_lib.gd key()).
func _key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		for _i in 2:
			await process_frame


## Walks up to the hall's door and opens its card with the interact key.
func _open_hall() -> bool:
	await LJ.walk_to(self, v, _hall_at(), 1.0)
	if String(v.interact_target().get("provider", "")) != ValleyFactionHall.NAME:
		return false
	await _key(KEY_E)
	return LJ.card_ids(v).has("rank")


## At the open hall card: ask to be raised, one rank a press, while the hall says yes (up to Elder).
func _rise() -> void:
	for _k in 4:
		var before := _purse()
		if not await _press("rank") or not bool(hall.last_result.get("ok", false)):      # S12: shut when the hall would say no
			break
		paid_dues += before - _purse()
		if bool(hall.last_result.get("joined", false)):
			joined = hall.last_result.duplicate(true)
			joined["paid"] = before - _purse()
		promotions.append(int(hall.last_result.get("rank_index", 0)))
		if int(_rep().get("rank_index", 0)) >= 4:
			break


## True when the slot's standing, trust and good deeds hold what Elder asks (FactionLedger.RANK_LADDER).
func _frames_pass(n: int) -> void:
	for _i in n:
		await process_frame


## The player's own wait (ValleyRest) until the hour the night watch goes out.
func _wait_for_dusk() -> void:
	var now := ValleyOrientation.visible_minute(v)
	if ValleyRankVerbs.watch_minutes(now) <= 0:
		ValleyRest.of(v).wait(ValleyRest.minutes_until(now, ValleyRankVerbs.WATCH_FROM_HOUR))
		await _frames_pass(3)


## `n` more night watches, one a night, by the verb the card's button calls; their hours are not run on the clock.
func _more_nights(n: int) -> void:
	var rv := ValleyRankVerbs.of(v.session)
	var dusk := ValleyRankVerbs.night_of(ValleyOrientation.visible_minute(v)) * 1440 + 20 * 60
	for i in n:
		rv.perform("rank_volunteer_watch", v.local_slot, dusk + (i + 1) * 1440)
	ValleySkillLessons.of(v.session).take_owed_minutes(v.local_slot)


func _elder_earned() -> bool:
	var need: Dictionary = FactionLedger.RANK_LADDER[4]
	var r := _rep()
	return int(r.get("standing", 0)) >= int(need["min_standing"]) and int(r.get("trust", 0)) >= int(need["min_trust"]) \
		and int(r.get("positive_deeds", 0)) >= int(need["min_deeds"])


func _road_pt(wild: WildEncounters, r: Dictionary, s: float) -> Vector3:
	var xz: Vector2 = wild._road_xz(r, s)
	return LJ.ground(v, Vector3(xz.x, 0.0, xz.y))


## Deeds that matter, on the road. Since cloud P's soak (docs/WORLD_VITALITY.md P2) the watch's routine deeds stop
## at Warden's standing; past that a realm raises you for deeds. The player walks out of Belorgard along its longest
## road and back (step walk), meets what the road brings, presses E and helps where the card offers it (a hand to the
## patrol, alms to pilgrims, a wheel for a broken cart); anything else he leaves be ("avoid"), never a fight. Driven as
## cloud Y's test_wild_encounters_journey drives it, with the journey setting travel.encounter_rate at its top (3)
## for the walk so it stays short, then back to what it was. Returns {met, helped, kinds}.
func _road_deeds(max_met: int) -> Dictionary:
	var out := {"met": 0, "helped": 0, "kinds": []}
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	if wild == null:
		return out
	var ov := v.session.game_session.config_overrides as Dictionary
	var had_rate := ov.has("travel.encounter_rate")
	var rate0: Variant = ov.get("travel.encounter_rate", 1.0)
	ov["travel.encounter_rate"] = 3.0
	var roads := wild.roads(v)
	var best := ""
	var best_len := 0.0
	for id: String in roads.keys():
		var span := float((roads[id] as Dictionary)["s1"]) - 95.0
		if span > best_len:
			best_len = span
			best = id
	if best == "":
		return out
	var r0: Dictionary = roads[best]
	var s_lo := 95.0
	var s_hi := float(r0["s1"]) - 4.0
	await LJ.walk_to(self, v, _road_pt(wild, r0, s_lo), 0.0)
	var sc := s_lo
	var dir := 1.0
	var steps := 0
	while int(out["met"]) < max_met and not _elder_earned() and steps < 1200:
		steps += 1
		# Lane Y keeps minutes of real play between two meetings (pacing quiet_play_s); standing is what is tested here, so
		# each stretch of road counts as twenty seconds more of play. Which meeting comes, and where, stays Y's.
		var ws: Dictionary = WildEncounterLog.of(v.session).slot(v.local_slot)
		ws["play_s"] = float(ws.get("play_s", 0.0)) + 20.0
		sc += dir * 8.0
		if sc >= s_hi or sc <= s_lo:
			dir = -dir
			sc = clampf(sc, s_lo, s_hi)
		await LJ.walk_to(self, v, _road_pt(wild, r0, sc), 0.0)
		var e := wild.live_of(v.local_slot)
		if e.is_empty() or String(e.get("state", "")) != "waiting":
			continue
		await LJ.walk_to(self, v, e["pos"], 1.6)
		if String(v.interact_target().get("provider", "")) != "wild":
			continue
		await _key(KEY_E)
		var ids := LJ.card_ids(v)
		out["met"] = int(out["met"]) + 1
		(out["kinds"] as Array).append(String(e.get("kind", "")))
		if ids.has("help") and LJ.press_card(v, "help"):
			out["helped"] = int(out["helped"]) + 1
		elif not (ids.has("avoid") and LJ.press_card(v, "avoid")):
			await _key(KEY_ESCAPE)
		for _i in 4:
			await process_frame
	if had_rate:
		ov["travel.encounter_rate"] = rate0
	else:
		ov.erase("travel.encounter_rate")
	return out


func _press(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await process_frame
	return ok


## The home market's price for `good` without any council relief (the stall's own price board).
func _unrelieved(good: StringName) -> int:
	var sf := v.session.surfaces
	return maxi(1, int(ValleySurfaces.BASE_PRICES.get(good, 10)) * int(sf.market.price_mult_bp.get(good, ValleySurfaces.BP)) / ValleySurfaces.BP)


func _notice_text() -> String:
	return String(hall._notice.get("text", ""))


func _run() -> void:
	var base_orphans := _orphans()
	var j: Dictionary = await LJ.begin(self, "life_factions")
	v = j.get("v")
	_gate("F0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j, base_orphans)
		return
	hall = ValleyLife.of(v).provider(ValleyFactionHall.NAME) as ValleyFactionHall
	var c := _council()
	var fl := c.ledger()
	var slot := v.local_slot
	var fid := c.home(slot)

	# ---- F1 the hall in town
	var at := _hall_at()
	await LJ.walk_to(self, v, at, 1.0)
	var t := v.interact_target()
	_gate("F1", hall != null and at != Vector3.INF and String(t.get("provider", "")) == ValleyFactionHall.NAME
		and LJ.prompt(v).contains(c.realm_name(fid)), "the realm's hall stands at its door; the key would use it", LJ.prompt(v))
	await _key(KEY_E)

	# ---- F2 a stranger asks to join
	var purse0 := _purse()
	var said2 := LJ.hint_of(v, "rank")
	var lit2 := await _press("rank")
	var r2 := c.ask_rank(slot)      # and past the button: the deed asks the same rule and says the same
	_gate("F2", not lit2 and not bool(r2.get("ok", true)) and String(r2.get("reason", "")) == "standing" and said2.contains("standing") and said2 == String(r2["text"])
		and int(_rep().get("rank_index", -1)) == 0 and _purse() == purse0, "a stranger's button is shut, with the reeve's reason; nothing taken", said2)

	# ---- F3 planted fault: an outsider cannot propose
	var motions0 := c.open_motions(fid).size()
	var said3 := LJ.hint_of(v, "motion")
	var lit3 := await _press("motion")
	var r3 := c.propose(slot, ValleyCouncil.wired_motions()[0])
	_gate("F3", not lit3 and not bool(r3.get("ok", true)) and String(r3.get("error", "")) == "rank_too_low" and said3.contains("Elder") and said3 == String(r3["text"])
		and c.open_motions(fid).size() == motions0, "planted fault: an outsider cannot put a motion; the button is shut naming Elder", said3)

	# ---- F4 the members' door is shut
	var said4 := LJ.hint_of(v, "door")
	var lit4 := await _press("door")
	var r4 := c.door_check(slot)
	_gate("F4", not lit4 and not bool(r4.get("ok", true)) and String(r4.get("reason", "")) == "rank" and said4 == String(r4["text"]) and hall._card_kind == "hall",
		"the members' door is shut to a stranger, with the door-ward's reason", said4)
	await _press("leave")

	# ---- F5..F8 earn standing at the checkpoint, join and rise at the hall, the door opens
	var cp := _checkpoint_at()
	var st0 := int(_rep().get("standing", 0))
	var door_open_day := -1
	var door_shut_after_join := false
	var rests := 0
	var rest_prompt := ""
	# QA audit 4 item 5: the unpaid watch goes out at dusk and walks until dawn, once a night, and a night counts for less
	# (24 with the realm, it was 60 at a click by day). So the player waits for dusk, stands it, takes the paid shift in
	# the morning: fourteen nights played so. The thirty after them, up to the ceiling, are asked of the same verb a night
	# apart without the walking (`_more_nights`): played, they took this suite past half an hour.
	for day in 14:
		await _wait_for_dusk()
		await LJ.walk_to(self, v, cp, 1.0)
		await _key(KEY_E)
		await _press("rank_volunteer_watch")
		await _frames_pass(6)          # the night is paid on the valley's next frames
		await _press("rank_watch_shift")
		await _frames_pass(6)
		await _key(KEY_ESCAPE)
		if not await _open_hall():
			break
		await _rise()
		if await _press("door") and bool(hall.last_result.get("ok", false)):
			if door_open_day < 0:
				door_open_day = day
				await _press("sleep")
			await _press("back")
		else:
			if not joined.is_empty():
				door_shut_after_join = true
			await _press("leave")
			if rests > 0:
				continue            # one night at the Flagon shows the door; the others are the watch's
			# The Flagon's room: walk up to its door, where the HUD offers the rest (2 m out: at 1.2 m the door's own
			# "Enter" is the pick, past 3 m the HUD names nothing), and press E, a night at a time, until the day turns.
			await LJ.walk_to(self, v, FlagonDoor.of(v).rest_point(v.world.world_pos(Vector3(v.world.anchors.tavern_door))), 2.0)
			if FlagonDoor.of(v).own_hall():      # a journey of the town's own hall: the bed is asked for at the bar
				await LJ.stand_for_rest(self, v)
			for _i in 4:
				await process_frame
			rest_prompt = v.hud.prompt_text() if v.hud != null and v.hud.is_prompt_visible() else ""
			var d0 := c.today()
			for _n in 4:
				var r0 := int(v.session.surfaces.player_state(slot).get("rest_count", 0))
				await _key(KEY_E)
				await LJ.answer_inn(self, v)   # lane N time: the Flagon asks first (by day "until dusk", then "sleep")
				if int(v.session.surfaces.player_state(slot).get("rest_count", 0)) > r0:
					rests += 1
				if c.today() > d0:
					break
		await _press("leave")
	_more_nights(30)
	var rep := _rep()
	var st_routine := int(rep.get("standing", 0))
	var ceiling := ValleyRankVerbs.ROUTINE_STANDING_CEILING
	_gate("F5", st_routine >= int(FactionLedger.RANK_LADDER[2]["min_standing"]) and st_routine <= ceiling and int(rep.get("positive_deeds", 0)) >= 4,
		"standing earned by the player's own deeds at the watch's checkpoint, up to the routine ceiling and no further",
		"%d -> %d (ceiling %d), %d good deeds" % [st0, st_routine, ceiling, int(rep.get("positive_deeds", 0))])
	_gate("F5n", rests >= 1 and (rest_prompt.contains("Rest") or FlagonDoor.of(v).own_hall() and rest_prompt.contains("bed")), "the nights between were rooms at the Flagon: its door's prompt names the rest and E takes it",
		"%d night(s), prompt '%s'" % [rests, rest_prompt])

	# ---- F5r past the ceiling: deeds that matter, on the road; then back to the hall to be raised
	var road := await _road_deeds(16)
	rep = _rep()
	_gate("F5r", _elder_earned() and int(road["helped"]) >= 1 and int(rep.get("standing", 0)) > ceiling,
		"past the watch's ceiling, standing earned on the road by helping whom it brings",
		"met %d, helped %d %s; standing %d, trust %d, %d good deeds" % [int(road["met"]), int(road["helped"]), str(road["kinds"]),
			int(rep.get("standing", 0)), int(rep.get("trust", 0)), int(rep.get("positive_deeds", 0))])
	if await _open_hall():
		await _rise()
		await _press("leave")
	rep = _rep()
	_gate("F6", not joined.is_empty() and String(joined.get("oath", "")) != "" and int(joined.get("paid", 0)) == ValleyCouncil.dues_for(1)
		and int(joined.get("paid", 0)) > 0, "joined at the hall: the oath sworn, dues paid from the purse", str(joined.get("text", "")))
	_gate("F7", promotions == [1, 2, 3, 4] and int(rep.get("rank_index", 0)) == 4,
		"raised at the hall up to Elder, each rank when earned", "ranks %s, dues %d cp" % [str(promotions), paid_dues])
	_gate("F8", door_shut_after_join and door_open_day >= 0, "the members' door, shut to a stranger and an Initiate, opens to a Sworn member",
		"opened on day %d" % door_open_day)

	# ---- F9 motions and lobbying
	var grain0 := v.session.surfaces.buy_price(&"grain")
	var prices0: Dictionary = {}
	for g: Variant in ValleySurfaces.BASE_PRICES.keys():
		prices0[g] = v.session.surfaces.buy_price(g)
	await _open_hall()
	await _press("motion")
	await _press("motion:lower_tariff")
	var put1 := hall.last_result.duplicate(true)
	await _press("motion")
	await _press("motion:fund_watch")
	var put2 := hall.last_result.duplicate(true)
	var open := c.open_motions(fid)
	var lobbied_n := 0
	var lobby_again_refused := false
	for m: Dictionary in open:
		await _press("lobby")
		for cd: Variant in (fl.factions[fid] as Dictionary).get("councillors", []):
			if await _press("lobby:%s:%d" % [String(m["motion_id"]), int((cd as Dictionary)["id"])]) and bool(hall.last_result.get("ok", false)):
				lobbied_n += 1
		var first_c := int(((fl.factions[fid] as Dictionary)["councillors"] as Array)[0]["id"])
		lobby_again_refused = not LJ.press_card(v, "lobby:%s:%d" % [String(m["motion_id"]), first_c])   # the button is spent
		await _press("back")
	var n_c := ((fl.factions[fid] as Dictionary).get("councillors", []) as Array).size()
	_gate("F9", bool(put1.get("ok", false)) and bool(put2.get("ok", false)) and open.size() == 2 and lobbied_n == 2 * n_c and lobby_again_refused,
		"an Elder puts two motions before the council and lobbies each councillor once", "%s | %s | lobbied %d" % [put1.get("text", ""), put2.get("text", ""), lobbied_n])

	# ---- F10 sleep until the council sits
	var sittings0 := c.sittings
	var shift_pay_before := int(ValleyRankVerbs.of(v.session).slot_state(slot).get("shift_pay_cp", 0))
	await _press("door")
	await _press("wait")
	await process_frame
	var res: Dictionary = {}
	for o: Variant in c.outcomes:
		if String((o as Dictionary).get("kind", "")) == "sitting":
			res[String((o as Dictionary)["motion_kind"])] = o
	var procs: Array = v.session.quest_board.proclamations
	var board_line := String((procs[0] as Dictionary).get("text", "")) if not procs.is_empty() else ""
	_gate("F10", c.sittings == sittings0 + 1 and c.open_motions(fid).is_empty() and res.size() == 2 and hall.last_crier != ""
		and board_line.contains("council") and String((procs[0] as Dictionary).get("source", "")) == "council",
		"slept until the council sat on the living clock; cried in town and nailed to the notice board", hall.last_crier)
	await _press("back")
	await _press("leave")

	# ---- F11 the measured effect in town
	var tariff_passed := bool((res.get("lower_tariff", {}) as Dictionary).get("passed", false))
	var watch_passed := bool((res.get("fund_watch", {}) as Dictionary).get("passed", false))
	grain0 = _unrelieved(&"grain")
	var grain1 := v.session.surfaces.buy_price(&"grain")
	var cheaper := 0
	for g: Variant in prices0.keys():
		if v.session.surfaces.buy_price(g) < _unrelieved(g):
			cheaper += 1
	var relief := v.session.surfaces.policy_buy_relief_bp
	await LJ.walk_to(self, v, cp, 1.0)
	await _key(KEY_E)
	var purse_b := _purse()
	await _press("rank_watch_shift")
	var shift_paid := _purse() - purse_b
	await _key(KEY_ESCAPE)
	var base_pay := int(RankPrivileges.knob(v.session, "player.watch_shift_pay", 18)) * (2 if int((fl.factions[fid] as Dictionary).get("chronicle_wars", 0)) > 0 else 1)
	var tariff_ok := (grain1 < grain0 and cheaper >= 4 and relief > 0 and relief <= 1500) if tariff_passed else (relief == 0 and grain1 == grain0)
	var watch_ok := (shift_paid > base_pay and shift_paid <= base_pay * 3 / 2) if watch_passed else (shift_paid == base_pay)
	_gate("F11", (tariff_passed or watch_passed) and tariff_ok and watch_ok,
		"the town changes, bounded: stall prices and the watch's pay follow what the council passed",
		"tariff %s grain %d->%d (%d goods cheaper, relief %d bp) | watch %s shift %d cp (base %d) | %d before" % [tariff_passed, grain0, grain1, cheaper, relief,
			watch_passed, shift_paid, base_pay, shift_pay_before])

	# ---- F12 save and reload
	var rank_s := int(_rep().get("rank_index", 0))
	var left_s := c.days_left("lower_tariff") if tariff_passed else c.days_left("fund_watch")
	var relief_s := v.session.surfaces.policy_buy_relief_bp
	var enacted_s := fl.get_enacted_policies(fid).size()
	# F5 and F9, the quick save and quick load keys: the save is the file the key writes; the load shows in what it
	# puts back (the days left go back from left_mid to left_s).
	var qpath := v.quick_save_path()
	if FileAccess.file_exists(qpath):
		DirAccess.remove_absolute(qpath)
	await _key(KEY_F5)
	var sv_ok := FileAccess.file_exists(qpath)
	await _open_hall()
	await _press("door")
	await _press("sleep")
	await _press("sleep")
	await _press("back")
	await _press("leave")
	var left_mid := c.days_left("lower_tariff") if tariff_passed else c.days_left("fund_watch")
	await _key(KEY_F9)
	for _i in 4:
		await process_frame
	c = _council()
	fl = c.ledger()
	var left_l := c.days_left("lower_tariff") if tariff_passed else c.days_left("fund_watch")
	_gate("F12", sv_ok and int(_rep().get("rank_index", 0)) == rank_s
		and left_mid < left_s and left_l == left_s and v.session.surfaces.policy_buy_relief_bp == relief_s
		and fl.get_enacted_policies(fid).size() == enacted_s and c.open_motions(fid).is_empty() and c.outcomes.size() >= 2,
		"quick save and quick load keep the rank, the council's outcome and the effect",
		"saved %s; rank %d, days left %d -> %d -> %d after load, relief %d" % [sv_ok, rank_s, left_s, left_mid, left_l, relief_s])

	# ---- F13 the effect fades and lapses
	hall = ValleyLife.of(v).provider(ValleyFactionHall.NAME) as ValleyFactionHall
	await _open_hall()
	await _press("door")
	var fade: Array = []
	for _w in 6:
		await _press("wait")
		fade.append(v.session.surfaces.policy_buy_relief_bp if tariff_passed else c.strength_bp("fund_watch"))
		if c.effects.is_empty():
			break
	await _press("back")
	await _press("leave")
	var lapsed := false
	for o: Variant in c.outcomes:
		lapsed = lapsed or String((o as Dictionary).get("kind", "")) == "lapsed"
	var monotone := true
	for i in range(1, fade.size()):
		monotone = monotone and int(fade[i]) <= int(fade[i - 1])
	_gate("F13", c.effects.is_empty() and lapsed and monotone and v.session.surfaces.policy_buy_relief_bp == 0
		and v.session.surfaces.buy_price(&"grain") == _unrelieved(&"grain") and fl.get_enacted_policies(fid).is_empty(),
		"the effect fades back to nothing and the policy lapses", "fade %s, grain %d" % [str(fade), v.session.surfaces.buy_price(&"grain")])
	await _end(j, base_orphans)


func _end(j: Dictionary, base_orphans: int) -> void:
	hall = null
	v = null
	await LJ.finish(self, j)
	for _i in 4:
		await process_frame
	var orph := _orphans() - base_orphans
	_gate("F14", orph <= 0, "0 orphan nodes after the journey", "delta %d" % orph)
	print("LIFE FACTIONS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)

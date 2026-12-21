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
##   F5  standing earned by the player's own deeds at the road watch's checkpoint (the rank verbs)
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
## Run: godot --headless --path game --script res://tests/life/test_life_factions.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley = null
var hall: ValleyFactionHall = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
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


## Walks up to the hall's door and opens its card with the interact key.
func _open_hall() -> bool:
	await LJ.walk_to(self, v, _hall_at(), 1.0)
	if String(v.interact_target().get("provider", "")) != ValleyFactionHall.NAME:
		return false
	await LJ.press(self, v, &"interact")
	return LJ.card_ids(v).has("rank")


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
	await LJ.press(self, v, &"interact")

	# ---- F2 a stranger asks to join
	var purse0 := _purse()
	await _press("rank")
	var r2 := hall.last_result
	_gate("F2", not bool(r2.get("ok", true)) and String(r2.get("reason", "")) == "standing" and _notice_text().contains("standing")
		and int(_rep().get("rank_index", -1)) == 0 and _purse() == purse0, "a stranger is refused, the reason spoken; nothing taken", _notice_text())

	# ---- F3 planted fault: an outsider cannot propose
	var motions0 := c.open_motions(fid).size()
	await _press("motion")
	var r3 := hall.last_result
	_gate("F3", not bool(r3.get("ok", true)) and String(r3.get("error", "")) == "rank_too_low" and _notice_text().contains("Elder")
		and c.open_motions(fid).size() == motions0, "planted fault: an outsider cannot put a motion; refused naming Elder", _notice_text())

	# ---- F4 the members' door is shut
	await _press("door")
	_gate("F4", not bool(hall.last_result.get("ok", true)) and String(hall.last_result.get("reason", "")) == "rank" and hall._card_kind == "hall",
		"the members' door is shut to a stranger, the reason spoken", _notice_text())
	await _press("leave")

	# ---- F5..F8 earn standing at the checkpoint, join and rise at the hall, the door opens
	var cp := _checkpoint_at()
	var st0 := int(_rep().get("standing", 0))
	var joined := {}
	var promotions: Array = []
	var door_open_day := -1
	var door_shut_after_join := false
	var paid_dues := 0
	for day in 14:
		await LJ.walk_to(self, v, cp, 1.0)
		await LJ.press(self, v, &"interact")
		await _press("rank_volunteer_watch")
		await _press("rank_watch_shift")
		await LJ.press(self, v, &"ui_cancel")
		if not await _open_hall():
			break
		for _k in 4:
			var before := _purse()
			await _press("rank")
			if not bool(hall.last_result.get("ok", false)):
				break
			paid_dues += before - _purse()
			if bool(hall.last_result.get("joined", false)):
				joined = hall.last_result.duplicate(true)
				joined["paid"] = before - _purse()
			promotions.append(int(hall.last_result.get("rank_index", 0)))
			if int(_rep().get("rank_index", 0)) >= 4:
				break
		await _press("door")
		if bool(hall.last_result.get("ok", false)):
			if door_open_day < 0:
				door_open_day = day
			await _press("sleep")
			await _press("back")
		else:
			if not joined.is_empty():
				door_shut_after_join = true
			await _press("leave")
			await LJ.walk_to(self, v, FlagonDoor.of(v).rest_point(v.world.world_pos(Vector3(v.world.anchors.tavern_door))), 3.0)
			var d0 := c.today()
			for _n in 4:   # the Flagon's room, a night at a time, until the day turns
				v.action_rest_tavern()
				await process_frame
				if c.today() > d0:
					break
		await _press("leave")
		if int(_rep().get("rank_index", 0)) >= 4:
			break
	var rep := _rep()
	_gate("F5", int(rep.get("standing", 0)) >= 650 and int(rep.get("positive_deeds", 0)) >= 6,
		"standing earned by the player's own deeds at the watch's checkpoint", "%d -> %d, %d good deeds" % [st0, int(rep.get("standing", 0)), int(rep.get("positive_deeds", 0))])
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
	await LJ.press(self, v, &"interact")
	var purse_b := _purse()
	await _press("rank_watch_shift")
	var shift_paid := _purse() - purse_b
	await LJ.press(self, v, &"ui_cancel")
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
	var sv := v.action_quick_save(true)
	await _open_hall()
	await _press("door")
	await _press("sleep")
	await _press("sleep")
	await _press("back")
	await _press("leave")
	var left_mid := c.days_left("lower_tariff") if tariff_passed else c.days_left("fund_watch")
	var ld := v.action_quick_load(true)
	for _i in 4:
		await process_frame
	c = _council()
	fl = c.ledger()
	var left_l := c.days_left("lower_tariff") if tariff_passed else c.days_left("fund_watch")
	_gate("F12", bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and int(_rep().get("rank_index", 0)) == rank_s
		and left_mid < left_s and left_l == left_s and v.session.surfaces.policy_buy_relief_bp == relief_s
		and fl.get_enacted_policies(fid).size() == enacted_s and c.open_motions(fid).is_empty() and c.outcomes.size() >= 2,
		"quick save and quick load keep the rank, the council's outcome and the effect",
		"rank %d, days left %d -> %d -> %d after load, relief %d" % [rank_s, left_s, left_mid, left_l, relief_s])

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

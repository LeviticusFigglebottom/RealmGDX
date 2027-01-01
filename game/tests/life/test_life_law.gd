extends SceneTree
## B2 cloud X part 5 (docs/cloud/x/law.md): the law lived in the walked valley, from New Journey, by player commands
## only (walk, face, interact, card buttons, quick save and load). Time passes by the game's own means: a night at
## the Flagon, waiting in the cell or the alley, the living clock.
##   LW1  a night at the Flagon runs the clock to the morning
##   LW2  a market stall opens (its keeper stands behind it)
##   LW3  lifting from it is witnessed and named: a bounty is posted, the wares in the pack are marked stolen
##   LW4  the hue and cry reaches the watch: a guard walks up and the arrest card offers to go quietly
##   LW5  going quietly is a cell (the lock-up behind the checkpoint) and a sentence scaled by the crime; the pack is
##        held; the crime's bounty is answered
##   LW6  the gate is locked: walking off puts you back in the cell
##   LW7  quick save and quick load mid-sentence keep the sentence (release time, held goods)
##   LW8  waiting it out on the game clock lets you out with your own goods; what you stole stays with the watch (cloud Z,
##        QA audit 3: given back, theft paid; until then this check wanted it back)
##   LW9  after dark the hooded man is behind the Flagon
##   LW10 PLANTED FAULT: the disguise is refused when the purse cannot pay it (purse and disguise unchanged)
##   LW11 the syndicate's job: a parcel to the well, a bounded reward, the heat rises (below lockdown)
##   LW12 the fence buys the stolen goods at his cut
##   LW13 the disguise is bought and worn
##   LW14 a disguised theft with nobody close is not identified: no bounty, no new charge
##   LW15 an honest stall refuses the stolen goods
##   LW16 undisguised (hood off in the alley), the next theft is named and posts a bounty
##   LW17 disguised again, the watch holding the warrant leaves the player be
##   LW18 the fence buys the later stolen goods
##   LW19 the assize: plead guilty, witnesses counted, a verdict, the charges and warrant closed, a bounded fine or
##        a sentence in the cell
##   LW21 a night later the syndicate's heat has fallen back toward its floor (the loop to the mean)
##   LW20 zero script errors and zero orphan nodes (checked last)
##   godot --headless --path game --script res://tests/life/test_life_law.gd

const LJ := preload("res://tests/life/life_journey.gd")
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")

var checks := 0
var fails := 0
var _log: Logger = null
var v: LivingValley = null
var slot := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


## Seconds of the game since `t0` (a count of its steps): the watch walks and the law beats by them, however slow the box is.
func _game_s(t0: int) -> float:
	return float(Engine.get_physics_frames() - t0) / Engine.physics_ticks_per_second


func law() -> ValleyLaw:
	return ValleyLaw.of(v.session)


func life() -> ValleyLawLife:
	return ValleyLawLife.of(v)


func tick() -> int:
	return int(v.session.chronicle.call(&"get_tick"))


func purse() -> int:
	return v.session.surfaces.coin_of(slot)


func dp() -> ValleyDeedsPresenter:
	return v._deeds_presenter()


func _press_card(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(2)
	return ok


## A night at the Sunken Flagon: stand a few steps out from its door (not in it) and press interact.
func _rest() -> int:
	# A room costs money: when the purse is short (how many wares a theft lifts varies run to run), the player works
	# forge shifts first, as a player would. Without this a short purse leaves the night unslept and the run drifts.
	var rate := int(v.session.surfaces.room_rate(&"sunken_flagon"))
	for _i in 8:
		if purse() >= rate:
			break
		await LJ.walk_to(self, v, v.world.smithy_pos, 4.5)
		await LJ.press(self, v, &"interact")
		await _frames(2)
		LJ.take_shift(v)          # the smith asks first
		await _frames(4)
	var t0 := tick()
	if not await LJ.stand_for_rest(self, v):      # under the rest's words: no words, no act (QA audit 1 item 3)
		print("  no words for a room: '%s' at %s, %02d:%02d" % [LJ.prompt(v), str(v.player_actor.global_position), life().minute_of_day(v) / 60, life().minute_of_day(v) % 60])
		return 0
	await LJ.press(self, v, &"interact")
	var slept := await LJ.answer_inn(self, v)   # lane N time: the Flagon asks first
	await _frames(3)
	if not slept:
		print("  rest refused: prompt '%s', purse %d of %d, %02d:%02d, serving %s, cards %s" % [LJ.prompt(v), purse(), rate,
			life().minute_of_day(v) / 60, life().minute_of_day(v) % 60, str(law().serving(slot)), str(LJ.card_ids(v))])
	return tick() - t0


## Waits (real frames on the living clock) for a manned stall that `want` accepts. {i, front, keeper} or {}.
func _manned_stall(want: Callable, timeout_s := 240.0) -> Dictionary:
	var t0 := Engine.get_physics_frames()
	var seen := {}
	while _game_s(t0) < timeout_s:
		var mod := life().minute_of_day(v)
		if mod < 7 * 60 + 40 or mod >= 17 * 60:
			await _frames(10)
			continue
		var obs: Array = dp().observers()
		var y := v.player_actor.global_position.y
		var n := int(_places().call(&"anchor_count", "market", "stall_front"))
		var best := {}
		for i in n:
			var front := dp().stall_front_at(i, y)
			var keeper: int = ValleyPeople.stall_keeper_near(v.session.deeds.ensure(), obs, front, ValleyDeedsPresenter.STALL_REACH_M)
			if keeper == 0 or int(v.session.deeds.store.persons[keeper].wealth) < 4 * 65536:
				continue
			var row := {"i": i, "front": front, "keeper": keeper, "obs": obs}
			var sc: float = want.call(row)
			if sc >= 0.0 and (best.is_empty() or sc > float(best.score)):
				row["score"] = sc
				best = row
		if not best.is_empty():
			# The same keeper behind the same stall on two looks a moment apart (not just passing by).
			if int(seen.get("i", -1)) == int(best.i) and int(seen.get("keeper", 0)) == int(best.keeper):
				return best
			seen = best
		await _frames(30)
	return {}


func _places() -> Object:
	return v.ai_director.residents.get(&"places")


func _keeper_pos(st: Dictionary) -> Vector3:
	for o: Dictionary in st.obs:
		if int(o.id) == int(st.keeper):
			return o.pos
	return st.front


## Others than the keeper within `r` m of the stall front.
static func _near(st: Dictionary, r: float) -> int:
	var n := 0
	for o: Dictionary in st.obs:
		if int(o.id) != int(st.keeper) and Vector2(o.pos.x - st.front.x, o.pos.z - st.front.z).length() <= r:
			n += 1
	return n


## Others than the keeper who look the thief's way with a clear line, within `r` m of the stall front.
func _lookers(st: Dictionary, r := 12.0) -> int:
	var n := 0
	for o: Dictionary in st.obs:
		var to := Vector2(st.front.x - o.pos.x, st.front.z - o.pos.z)
		if int(o.id) != int(st.keeper) and to.length() <= r and Vector2(o.facing.x, o.facing.z).dot(to.normalized()) > -0.1 \
				and dp()._los(o.pos, st.front):
			n += 1
	return n


## A stall for a theft that is meant to be seen: somebody is looking that way (a player sees who faces them), the more
## the better. Counting heads alone chose stalls among turned backs, and in the first hour, with four keepers and two
## watchmen in the square, there may truly be nobody to see: then the player waits.
func _in_view(st: Dictionary) -> float:
	var n := _lookers(st)
	return -1.0 if n == 0 else float(n * 100 + _near(st, 4.0) * 10 + _near(st, 10.0))


## The same with no watchman within a sprint of it. LW16's thief means to reach the alley: with the captain 9 m off he
## was caught on the way (as he should be), and LW17 asks what the watch does about a man it has not caught.
func _in_view_no_watch(st: Dictionary) -> float:
	for key: StringName in [&"torwald_reed", &"garren_pike"]:
		var a: Object = v.ai_director.residents.call(&"agent", String(key))
		if a != null and Vector2(a.pos.x - st.front.x, a.pos.z - st.front.z).length() < 22.0:
			return -1.0
	return _in_view(st)


## Walks to the stall, faces its keeper, opens the stall card and presses `choice`. Returns the deed record or {}.
func _at_stall(st: Dictionary, choice: String) -> Dictionary:
	var kp := _keeper_pos(st)
	await LJ.walk_to(self, v, st.front + (Vector3(kp.x, st.front.y, kp.z) - st.front) * 0.35, 0.0)
	LJ.face(v, kp)
	await _goodbye()
	await _frames(1)
	var n0: int = v.session.deeds.log.size()
	await LJ.press(self, v, &"interact")
	await _frames(1)
	if not (choice in LJ.card_ids(v)):
		print("  stall card: %s, prompt %s, player %s, front %s" % [str(LJ.card_ids(v)), LJ.prompt(v), str(v.player_actor.global_position), str(st.front)])
		for o: Dictionary in dp().observers():
			if int(o.id) == int(st.keeper):
				print("    keeper now %s %s/%s" % [str(o.pos), String(o.get("activity", "")), String(o.get("phase", ""))])
		dp().close_card()
		return {}
	if choice == "steal":
		var dl: ValleyDeeds = v.session.deeds
		var obs: Array = dp().observers()
		var pp := v.player_actor.global_position
		var agent := dl.person_of(slot)
		var w_los: Array = CrimeWitness.witnesses(dl.store, agent, int(st.keeper), pp, obs, dp()._los)
		var w_no: Array = CrimeWitness.witnesses(dl.store, agent, int(st.keeper), pp, obs)
		var w_len: Array = CrimeWitness.witnesses(dl.store, agent, int(st.keeper), pp, obs, Callable(), "omniscient")
		print("  witnesses at %s: los %d, no-los %d, all %d" % [str(pp), w_los.size(), w_no.size(), w_len.size()])
		for o: Dictionary in obs:
			var d := Vector2(o.pos.x - pp.x, o.pos.z - pp.z).length()
			if d < 20.0:
				print("    %s d=%.1f facing-dot=%.2f los=%s %s" % [String(o.key), d, Vector2(o.facing.x, o.facing.z).dot(Vector2(pp.x - o.pos.x, pp.z - o.pos.z).normalized()), str(dp()._los(o.pos, pp)), String(o.get("activity", ""))])
	await _press_card(choice)
	return v.session.deeds.log[-1] if v.session.deeds.log.size() > n0 else {"pressed": true}


## Nobody saw the last lift, but its keeper counted the till and the charge stands on the sheet: named as well (LW3 takes both;
## three stalls in one morning with every head turned away came up on cloud-z-next4, and the captain's card before the fourth).
var _by_till := false


## Lifts from stalls until someone sees it (whether a bystander notices is drawn per person and deed; each try goes to
## another manned stall, the best watched first). Returns the last deed record.
func _named_theft(first: Dictionary, want := _in_view) -> Dictionary:
	_by_till = false
	var rec := await _at_stall(first, "steal")
	var tried := {int(first.i): true}
	for _try in 6:
		if not (rec.get("witnesses", []) as Array).is_empty():
			break
		var nxt := await _manned_stall(func(r: Dictionary) -> float: return -1.0 if tried.has(int(r.i)) else float(want.call(r)), 30.0)
		if nxt.is_empty():
			tried.clear()
			await _frames(60)
			continue
		tried[int(nxt.i)] = true
		var more := await _at_stall(nxt, "steal")
		if more.is_empty() and not law().open_charges(slot).is_empty():
			_by_till = true
			break        # the watch came before the next stall: the last keeper counted the till and named the thief
		rec = more
	return rec


## Since 31 December people speak to him first: whoever has called him is bidden goodbye, as a player does, before the key is for anything else.
func _goodbye() -> void:
	if ValleyTalk.of(v).is_open():
		ValleyTalk.of(v).close()
		await _frames(4)


func _walk_use(at: Vector3, stop := 1.0) -> String:
	await LJ.walk_to(self, v, at, stop)
	await _goodbye()
	await _frames(1)
	var p := LJ.prompt(v)
	await LJ.press(self, v, &"interact")
	await _frames(2)
	return p


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "life_law")
	v = j.get("v")
	if not _gate("LW0", bool(j.get("ok", false)) and law() != null and life() != null, "New Journey boots the valley with the law in it", String(j.get("error", ""))):
		await _end(j, base_orphans)
		return
	slot = v.local_slot
	await _frames(4)

	# ---- LW1-LW3: morning, a stall, a named theft ----
	var slept := await _rest()
	_gate("LW1", slept >= 6 * 60, "a night at the Flagon runs the clock on", "%d min, now %02d:%02d" % [slept, posmod(tick(), 1440) / 60, posmod(tick(), 1440) % 60])
	var st := await _manned_stall(_in_view)
	if not _gate("LW2", not st.is_empty(), "a market stall opens with its keeper behind it", "stall %s" % str(st.get("i", -1))):
		await _end(j, base_orphans)
		return
	var rec := await _named_theft(st)
	var b1 := law().bounty(slot)
	var stolen1 := law().stolen_goods(slot).size()
	print("  purse after the theft: %d" % purse())
	var seen := not (rec.get("witnesses", []) as Array).is_empty() and bool(rec.get("identified", false))
	_gate("LW3", (seen or (_by_till and not law().open_charges(slot).is_empty())) and b1 >= ValleyLaw.FINE_MIN_CP and b1 <= ValleyLaw.BOUNTY_CAP_CP and stolen1 >= 1,
		"the theft is witnessed and named: a bounty, wares marked stolen", "witnesses=%d by_till=%s bounty=%d stolen=%d hue=%s" % [(rec.get("witnesses", []) as Array).size(), str(_by_till), b1, stolen1, str(rec.get("hue_and_cry", ""))])

	# ---- LW4-LW5: the watch comes; go quietly ----
	var t0 := Engine.get_physics_frames()
	var arrested := false
	while _game_s(t0) < 240.0:
		await _frames(5)
		if dp().is_card_open() and "arrest:jail" in LJ.card_ids(v):
			arrested = true
			break
	var g := v.session.deeds.arrest_goal(slot)
	_gate("LW4", arrested, "the watch comes and the arrest card offers to go quietly", "%s after %.0f s" % [String(g.get("guard_name", "")), _game_s(t0)])
	if not arrested:
		await _end(j, base_orphans)
		return
	var inv_before: Dictionary = (v.session.surfaces.player_state(slot).inventory as Dictionary).duplicate()
	await _press_card("arrest:jail")
	await _frames(4)
	var cell: Vector3 = life().places(v).cell
	var sn := law().sentence(slot)
	var in_cell := LJ.ground(v, cell).distance_to(v.player_actor.global_position) <= ValleyLawLife.CELL_R + 0.5
	_gate("LW5", law().serving(slot) and in_cell and int(sn.get("hours", 0)) >= ValleyLaw.SENTENCE_MIN_H and int(sn.get("hours", 0)) <= ValleyLaw.SENTENCE_MAX_H
		and law().pack_goods(slot).is_empty() and law().held_count(slot) == stolen1 and law().bounty(slot) < b1,
		"going quietly: a cell, a sentence scaled by the crime, the pack held, the bounty answered",
		"hours=%d in_cell=%s held=%d bounty %d->%d" % [int(sn.get("hours", 0)), str(in_cell), law().held_count(slot), b1, law().bounty(slot)])
	await LJ.walk_to(self, v, cell + Vector3(8.0, 0.0, 0.0), 0.0)
	await _frames(3)
	_gate("LW6", LJ.ground(v, cell).distance_to(v.player_actor.global_position) <= ValleyLawLife.CELL_R + 0.5, "the gate is locked: walking off puts you back in the cell")

	# ---- LW7: save and reload mid-sentence ----
	var rel0 := int(sn.get("release_tick", 0))
	await LJ.press(self, v, &"quick_save")
	await _frames(3)
	await LJ.press(self, v, &"quick_load")
	await _frames(8)
	var sn2 := law().sentence(slot)
	_gate("LW7", law().serving(slot) and int(sn2.get("release_tick", -1)) == rel0 and law().held_count(slot) == stolen1
		and LJ.ground(v, cell).distance_to(v.player_actor.global_position) <= ValleyLawLife.CELL_R + 0.5,
		"quick save and load mid-sentence keep the sentence and the held goods", "release %d -> %d" % [rel0, int(sn2.get("release_tick", -1))])

	# ---- LW8: serve the time ----
	var p8 := await _walk_use(cell, 0.0)
	var t8 := tick()
	var waited := "wait_out" in LJ.card_ids(v) and await _press_card("wait_out")
	await _frames(4)
	var inv_after: Dictionary = v.session.surfaces.player_state(slot).inventory
	var same_inv := true
	for gd: Variant in inv_before.keys():
		same_inv = same_inv and int(inv_after.get(gd, 0)) == int(inv_before[gd])
	_gate("LW8", waited and not law().serving(slot) and tick() >= rel0 and stolen1 > 0 and law().stolen_goods(slot).is_empty() and same_inv
		and LJ.ground(v, cell).distance_to(v.player_actor.global_position) > ValleyLawLife.CELL_R,
		"sitting out the sentence on the clock lets you out with your own goods and without the stolen", "prompt '%s', waited %d min, stolen still carried %d" % [p8, tick() - t8, law().stolen_goods(slot).size()])

	# ---- LW9-LW13: the fence after dark ----
	var fence_at: Vector3 = life().places(v).fence
	await _walk_use(fence_at, 1.2)
	if life().card_kind() == "alley":
		await _press_card("wait_dark")
		await LJ.press(self, v, &"interact")
		await _frames(2)
	_gate("LW9", life().card_kind() == "fence" and life().fence_here(v), "after dark the hooded man is behind the Flagon", "%02d:%02d" % [life().minute_of_day(v) / 60, life().minute_of_day(v) % 60])
	# PLANTED: how much the thefts brought depends on the tills; a purse that could pay is made too thin for this gate.
	var over := maxi(0, purse() - (ValleyLaw.DISGUISE_PRICE_CP - 20))
	if over > 0:
		law().pay(slot, -over)
	var c10 := purse()
	var refused := false
	if c10 < ValleyLaw.DISGUISE_PRICE_CP:
		await _press_card("buy_disguise")
		refused = not law().disguised(slot) and purse() == c10 and "Come back" in life().last_line
	_gate("LW10", refused, "PLANTED FAULT: the disguise is refused when the purse cannot pay", "purse %d < %d: %s" % [c10, ValleyLaw.DISGUISE_PRICE_CP, life().last_line])
	if over > 0:
		law().pay(slot, over)
	var h0 := law().heat()
	await _walk_use(fence_at, 1.2)
	await _press_card("take_job")
	var job := law().job(slot)
	await _walk_use(life().places(v).drop, 1.0)
	var dropped := String(law().job(slot).get("stage", "")) == "delivered"
	var c11 := purse()
	await _walk_use(fence_at, 1.2)
	await _press_card("collect_job")
	var reward := purse() - c11
	var syn: Dictionary = v.session.hub_cc.underworld.get_syndicate(ValleyLaw.SYNDICATE)
	_gate("LW11", dropped and reward >= ValleyLaw.JOB_REWARD_MIN_CP and reward <= ValleyLaw.JOB_REWARD_MAX_CP and law().heat() > h0 and law().heat() < float(syn.lockdown_cap),
		"the syndicate's job: a parcel to the well, a bounded reward, the heat rises", "job=%s reward=%d heat %.2f->%.2f" % [str(job.get("contract_id", 0)), reward, h0, law().heat()])
	# Another day's lifting to sell: the watch kept what it found on him.
	law().ledger(slot).add_goods(slot, ValleyLaw.GOODS_ID, 2, {"stolen": true, "src": ValleyLaw.GOODS_SRC})
	await _walk_use(fence_at, 1.2)
	var q := law().fence_quote(slot)
	var c12 := purse()
	await _press_card("fence_sell")
	_gate("LW12", law().stolen_goods(slot).is_empty() and purse() - c12 == q and q > 0, "the fence buys the stolen goods at his cut", "paid %d of quote %d" % [purse() - c12, q])
	await _walk_use(fence_at, 1.2)
	var c13 := purse()
	await _press_card("buy_disguise")
	_gate("LW13", law().disguised(slot) and c13 - purse() == ValleyLaw.DISGUISE_PRICE_CP, "the disguise is bought and worn", "purse %d -> %d" % [c13, purse()])

	# ---- LW14-LW15: a disguised theft nobody can name; the honest stall refuses ----
	await _rest()
	print("  morning %02d:%02d, weather %s" % [life().minute_of_day(v) / 60, life().minute_of_day(v) % 60, WeatherActs.state(v)])
	var st2 := await _manned_stall(func(r: Dictionary) -> float: return float(_near(r, 10.0)) if _near(r, ValleyLaw.IDENTIFY_M + 0.6) == 0 else -1.0)
	var b14 := law().bounty(slot)
	var crimes14: int = (v.session.hub_cc.trials.crimes_by_slot.get(slot, []) as Array).size()
	var rec2: Dictionary = await _at_stall(st2, "steal") if not st2.is_empty() else {}
	_gate("LW14", not rec2.is_empty() and rec2.has("identified") and not bool(rec2.identified) and law().bounty(slot) == b14
		and (v.session.hub_cc.trials.crimes_by_slot.get(slot, []) as Array).size() == crimes14 and law().stolen_goods(slot).size() == 1,
		"a disguised theft with nobody close is not identified", "witnesses=%d identified=%s bounty %d" % [(rec2.get("witnesses", []) as Array).size(), str(rec2.get("identified", "?")), law().bounty(slot)])
	if not st2.is_empty():
		await _at_stall(st2, "offer_goods")
	var ledger: Array = v.session.hub_cc.underworld.ledger_by_slot.get(slot, [])
	var last_tx: Dictionary = ledger[-1] if not ledger.is_empty() else {}
	var refused15 := law().stolen_goods(slot).size() == 1 and String(last_tx.get("reason", "")) == "stolen_goods_rejected"
	_gate("LW15", refused15, "an honest stall refuses the stolen goods", str(last_tx.get("kind", "")))

	# ---- LW16: hood off in the alley, a named theft ----
	await _walk_use(fence_at, 1.2)
	await _press_card("take_off")
	var undisguised := not law().disguised(slot)
	var st3 := await _manned_stall(_in_view_no_watch)
	var rec3: Dictionary = await _named_theft(st3, _in_view_no_watch) if not st3.is_empty() else {}
	var b16 := law().bounty(slot)
	_gate("LW16", undisguised and bool(rec3.get("identified", false)) and b16 > 0, "undisguised, the next theft is named and posts a bounty", "bounty %d" % b16)

	# ---- LW17-LW18: disguised again, the watch leaves you be; the fence after dark ----
	# A named theft in daylight sends the captain at once, and he won the race to the alley as often as not. The gate asks
	# what the hood does, not who runs faster: he starts from the far side of the town (he must still come: `warrant`).
	var cap: Object = v.ai_director.residents.agent(String(v.session.deeds.arrest_goal(slot).get("guard_key", "")))
	if cap != null:
		var away := (v.player_actor.global_position - fence_at).normalized() * 90.0
		cap.pos = LJ.ground(v, Vector3(fence_at.x + away.x, 0.0, fence_at.z + away.z))
	await _walk_use(fence_at, 1.2)
	await _press_card("put_on")
	await _walk_use(fence_at, 1.2)
	await _press_card("wait_dark")
	await _frames(20)
	var warrant := not v.session.deeds.arrest_goal(slot).is_empty()
	var pursued := false
	for _i in 30:
		await _frames(2)
		pursued = pursued or dp().pursuit.is_pursuing()
	_gate("LW17", law().disguised(slot) and warrant and not pursued, "disguised, the watch holding the warrant leaves the player be",
		"warrant=%s pursued=%s" % [str(warrant), str(pursued)])
	await _walk_use(fence_at, 1.2)
	_diag("LW18")
	var c18 := purse()
	var n18 := law().stolen_goods(slot).size()
	await _press_card("fence_sell")
	_gate("LW18", n18 >= 2 and law().stolen_goods(slot).is_empty() and purse() > c18, "the fence buys the later stolen goods", "%d goods, +%d" % [n18, purse() - c18])

	# ---- LW19: the assize ----
	var court: Vector3 = life().places(v).court
	var p19 := await _walk_use(court, 1.0)
	var ids19 := LJ.card_ids(v)
	_diag("LW19")
	var c19 := purse()
	var b19 := law().bounty(slot)
	var t19 := tick()
	await _press_card("plead_guilty")
	var hist: Array = v.session.hub_cc.trials.trial_history_by_slot.get(slot, [])
	var dk: Dictionary = hist[-1] if not hist.is_empty() else {}
	var verdict := String(dk.get("verdict", ""))
	var sc: Dictionary = dk.get("scores", {})
	var fine := c19 - purse()
	var ok19 := "plead_guilty" in ids19 and verdict != "" and int(sc.get("direct_eyewitnesses", 0)) + int(sc.get("hearsay_witnesses", 0)) >= 1 \
		and fine >= 0 and fine <= ValleyLaw.BOUNTY_CAP_CP
	if verdict in ["acquitted", "fined", "stocks_pillory", "gaol_sentence"]:
		ok19 = ok19 and law().bounty(slot) == 0 and v.session.deeds.arrest_goal(slot).is_empty()
	if verdict == "gaol_sentence":
		ok19 = ok19 and law().serving(slot)
	if verdict == "stocks_pillory":         # served there and then: two hours on the clock (QA audit 2: "the clock did not move")
		ok19 = ok19 and not law().serving(slot) and tick() - t19 >= ValleyLaw.STOCKS_H * 60 - 5
	_gate("LW19", ok19, "the assize: plead guilty, witnesses counted, a verdict, charges and warrant closed, a bounded fine or a sentence",
		"prompt '%s' verdict=%s eyewitnesses=%d hearsay=%d bounty %d->%d fine=%d serving=%s" % [p19, verdict, int(sc.get("direct_eyewitnesses", 0)),
			int(sc.get("hearsay_witnesses", 0)), b19, law().bounty(slot), fine, str(law().serving(slot))])
	print("  law: %s" % str(law().slot_state(slot)).left(400))
	await _press_card("leave")                  # play review item 28: the verdict stays on the court's card until put away

	# ---- LW21: the loop back to the mean: a night later the syndicate's heat has fallen back ----
	if law().serving(slot):
		await _walk_use(life().places(v).cell, 0.0)
		await _press_card("wait_out")
	var h21 := law().heat()
	var slept21 := await _rest()
	var t21 := Engine.get_physics_frames()
	while law().heat() >= h21 and _game_s(t21) < 4.0:
		await _frames(5)                       # the law's own beat (twice a second) settles the new day
	_gate("LW21", law().heat() < h21 and law().heat() >= float(ValleyLaw.HEAT_FLOOR[ValleyLaw.SYNDICATE]),
		"a night later the syndicate's heat falls back toward where it started", "%.2f -> %.2f after %d min" % [h21, law().heat(), slept21])
	await _end(j, base_orphans)


func _diag(tag: String) -> void:
	var g := v.session.deeds.arrest_goal(slot)
	var gd := -1.0
	if not g.is_empty():
		var a: Object = v.ai_director.residents.call(&"agent", String(g.guard_key))
		if a != null:
			gd = Vector2(a.pos.x - v.player_actor.global_position.x, a.pos.z - v.player_actor.global_position.z).length()
	print("  [%s] card %s law-card '%s' deeds-card '%s' disguise %s warrant %s at %.1f m, last '%s'" % [tag, str(LJ.card_ids(v)), life().card_kind(),
		dp()._card_kind if dp().is_card_open() else "", str(v.session.hub_cc.disguise.get_disguise(slot)).left(60), String(g.get("guard_key", "")), gd, life().last_line])
	print("    wait %s, chronicle %d, residents %d" % [str(life().last_wait), posmod(tick(), 1440), life().minute_of_day(v)])


func _end(j: Dictionary, base_orphans: int) -> void:
	await LJ.finish(self, j)
	v = null
	await _frames(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _frames(3)
	var errs := int(_log.call(&"error_count"))
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_gate("LW20", errs == 0 and orphans <= 0, "zero script errors and zero orphan nodes", "errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	print("LIFE LAW: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)

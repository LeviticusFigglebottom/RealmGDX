extends SceneTree
## Cloud SK part presence: charm, leadership and trade lived in the walked valley, from New Journey, by player input
## (walk, face, the interact key, the talk panel's and the cards' buttons, the war band's shout key, the stall's buy
## and sell commands as the Market page sends them, quick save / quick load). To save time a skill's level is seeded
## just under or at its first tier with `book.seed_slot` (said in each gate); the rest by the Flagon's door is real.
##   PRES1  charm: E in front of a resident opens talk; pressing Charm raises charm XP (DialogueService -> hooks)
##   PRES2  charm: (charm seeded to 25) a rest by the Flagon's door opens the choice card; Easy Manner is chosen there
##   PRES3  charm: the live chance of Charm with that resident (DialogueService.attitude_p) rises by 8 in a hundred,
##          and the next Charm pressed in talk rolls against it
##   PRES4  charm planted fault: the other side's key (Threaten's chance) is unchanged by the choice
##   PRES5  leadership: E at the yard's muster opens its card; hiring a sword raises leadership XP; a shouted order too
##   PRES6  leadership: (seeded to 25) a rest opens the card; Raise the Standard is chosen
##   PRES7  leadership: the band's cap (WarBand.cap_for, the muster's summary) is 2 higher
##   PRES8  leadership planted fault: a new hire's wage and price (the other side's and tier 3's keys) are unchanged
##   PRES9  trade: buying and selling grain at the stall raise trade XP
##   PRES10 trade: (seeded to 25) a rest opens the card; Sharp Bargainer is chosen
##   PRES11 trade: the Market page shows the slot's lower price, and a real buy takes exactly that from the one purse
##          (a good the board prices at 13 copper or more: grain at the board's floor cannot go lower)
##   PRES12 trade planted fault: what the stall pays (the other side's key) is unchanged; a sale pays the board's price
##   PRES13 save and load: quick save, the choices unpicked, quick load: the three choices come back and the stall's
##          price for the slot is the perk's again
##   PRES14 zero orphan nodes at the end
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_presence.gd

const SN := preload("res://tests/sk/sk_night.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var _base_orphans := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Waits until `cond` holds (or about `max_frames` frames).
func _until(cond: Callable, max_frames := 240) -> bool:
	for _i in max_frames:
		if bool(cond.call()):
			return true
		await process_frame
	return bool(cond.call())


func _sbl(v: LivingValley) -> ValleySkillBookLife:
	return ValleySkillBookLife.of(v)


## Seeds `skill` to at least `lvl` (to save time; said in the gate).
func _seed(b: SkillBook, slot: int, skill: String, lvl: int) -> void:
	if b.level(slot, skill) < lvl:
		b.seed_slot(slot, {"levels": {skill: lvl}})


## Rests by the Flagon's door (the interact key there), then waits for the choice card.
func _key_interact() -> void:
	Input.parse_input_event(LJ.action_event(&"interact", true))
	await _frames(2)
	Input.parse_input_event(LJ.action_event(&"interact", false))
	await _frames(2)


func _rest(v: LivingValley) -> Dictionary:
	var slot := v.local_slot
	var rc0 := int(v.session.surfaces.player_state(slot).get("rest_count", 0))
	# Where the HUD says "Rest" by the Flagon (test_sk_reach_player's way; a follower beside the door may take the key).
	var door := FlagonDoor.of(v).rest_point(v.world.world_pos(Vector3(v.world.anchors.tavern_door)))
	var found: bool = FlagonDoor.of(v).own_hall() and await LJ.stand_for_rest(self, v)      # a journey of the town's own hall: the bed is asked for at the bar
	for r: float in ([] if found else [2.5, 3.5, 4.5, 5.5]):
		for k in 12:
			var a := TAU * float(k) / 12.0
			LJ.stand(v, door + Vector3(cos(a) * r, 0.0, sin(a) * r), door)
			await physics_frame
			await _frames(2)
			if v.interact_prompt().to_lower().contains("rest"):
				found = true
				break
		if found:
			break
	await physics_frame
	await physics_frame
	await _key_interact()
	await _frames(3)
	await SN.answer_inn(self, v)   # the inn asks first (lane N item 8): Sleep, or wait for dusk and then Sleep
	var rc1 := int(v.session.surfaces.player_state(slot).get("rest_count", 0))
	var opened := await _until(func() -> bool: return _sbl(v).card_open(), 120)
	return {"rested": rc1 > rc0, "card": opened, "last_card": _sbl(v).last_card.duplicate()}


func _talk_ctx(v: LivingValley, talk: ValleyTalk, npc: int) -> Dictionary:
	var svc: DialogueService = v.session.deeds.dialogue
	var pid := talk._player_person()
	return ResidentTalk.Ctx.build(talk._store(), npc, pid, svc.memory(pid), svc.overrides_for(pid))


func _p(v: LivingValley, talk: ValleyTalk, verb: String, npc: int) -> float:
	var svc: DialogueService = v.session.deeds.dialogue
	return svc.attitude_p(verb, talk._player_person(), npc, _talk_ctx(v, talk, npc))


## A named resident at their work; returns {agent, at} with the spot 1.5 m in front of them.
func _resident(v: LivingValley, talk: ValleyTalk, skip: Array) -> Dictionary:
	var res := talk._residents()
	if res == null:
		return {}
	for a: ValleyResidents.Agent in res.agents:
		if a.phase != ValleyResidents.PH_AT or a.activity == "stall_front" or v.session.deeds.person_by_key(a.key) == 0 or skip.has(a.key):
			continue
		var face := Vector3(sin(a.yaw), 0.0, cos(a.yaw))
		return {"agent": a, "at": a.pos + face * 1.5}
	return {}


## Opens talk with a resident by the interact key; returns the npc Person id (0 if talk did not open).
func _open_talk(v: LivingValley, talk: ValleyTalk, skip: Array) -> int:
	for _try in 4:
		var r := _resident(v, talk, skip)
		if r.is_empty():
			return 0
		var a: ValleyResidents.Agent = r["agent"]
		await LJ.walk_to(self, v, r["at"] as Vector3, 0.0)
		LJ.stand(v, a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.5, a.pos)
		await physics_frame
		await LJ.press(self, v, &"interact")
		await _frames(3)
		if talk.is_open():
			return talk.talking
		skip.append(a.key)
	return 0


func _press_talk(talk: ValleyTalk, id: String) -> bool:
	talk.panel.reach(id)
	for b: Button in talk.panel.choice_buttons():
		if String(b.get_meta(&"choice_id", "")) == id:
			b.pressed.emit()
			return true
	return false


func _run() -> void:
	await _frames(2)
	_base_orphans = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "sk_presence")
	var v: LivingValley = j.get("v")
	_gate("PRES0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	var slot := v.local_slot
	await _until(func() -> bool: return _sbl(v) != null and _sbl(v).book() != null and _sbl(v).book().is_seeded(slot), 600)
	var sbl := _sbl(v)
	var b := sbl.book()
	# Close any card the start left open (orientation), as the player would.
	if sbl.card_open():
		sbl.choose_on_card("later")
	await _frames(20)

	# ================================================================== charm
	var talk := ValleyTalk.of(v)
	var cx0 := b.xp(slot, "charm")
	var skip: Array = []
	var npc := await _open_talk(v, talk, skip)
	var pressed := npc != 0 and _press_talk(talk, "attitude:charm")
	await _until(func() -> bool: return b.xp(slot, "charm") > cx0, 120)
	var la: Dictionary = v.session.deeds.dialogue.last_attitude.duplicate()
	_gate("PRES1", npc != 0 and pressed and b.xp(slot, "charm") > cx0 and String(la.get("verb", "")) == "charm",
		"E in front of a resident opens talk; pressing Charm raises charm XP", "npc %d pressed %s xp %.1f -> %.1f try %s" % [npc, pressed, cx0, b.xp(slot, "charm"), str(la)])
	talk.close()
	await _frames(4)

	_seed(b, slot, "charm", 25)
	var r2 := await _rest(v)
	var p_charm0 := _p(v, talk, "charm", npc) if npc != 0 else -1.0
	var p_threat0 := _p(v, talk, "threaten", npc) if npc != 0 else -1.0
	sbl.choose_on_card("perk:charm_1a")
	await _frames(3)
	_gate("PRES2", bool(r2["rested"]) and bool(r2["card"]) and b.chosen(slot, "charm", 1) == "charm_1a",
		"(charm seeded to 25) a rest by the Flagon's door opens the choice card; Easy Manner is chosen on it",
		"rested %s card %s first offered %s/%s chosen %s" % [r2["rested"], r2["card"], (r2["last_card"] as Dictionary).get("skill", ""),
			(r2["last_card"] as Dictionary).get("tier", ""), b.chosen(slot, "charm", 1)])
	var p_charm1 := _p(v, talk, "charm", npc) if npc != 0 else -1.0
	var p_threat1 := _p(v, talk, "threaten", npc) if npc != 0 else -1.0
	var want := clampf(p_charm0 + 0.08, 0.0, maxf(p_charm0, 0.97))
	# The next Charm in talk rolls against the perk's chance.
	if sbl.card_open():
		sbl.choose_on_card("later")
	await _frames(4)
	var npc2 := await _open_talk(v, talk, [])
	var p_live := -1.0
	var la2: Dictionary = {}
	if npc2 != 0:
		var p_expect := _p(v, talk, "charm", npc2)
		_press_talk(talk, "attitude:charm")
		await _frames(2)
		la2 = v.session.deeds.dialogue.last_attitude.duplicate()
		p_live = p_expect
	talk.close()
	await _frames(4)
	_gate("PRES3", npc != 0 and absf(p_charm1 - want) < 0.0001 and p_charm1 > p_charm0 and npc2 != 0 and absf(float(la2.get("p", -9.0)) - p_live) < 0.0001,
		"the live chance of Charm (DialogueService.attitude_p) rises by 8 in a hundred, and the next Charm in talk rolls against it",
		"p %.3f -> %.3f (want %.3f); next talk npc %d rolled p %.3f expect %.3f" % [p_charm0, p_charm1, want, npc2, float(la2.get("p", -9.0)), p_live])
	_gate("PRES4", npc != 0 and absf(p_threat1 - p_threat0) < 0.0001 and b.fx(slot, "charm.threaten_add") == 0.0,
		"planted fault: Threaten's chance (the other side's key) is unchanged by choosing Easy Manner",
		"threaten %.3f -> %.3f" % [p_threat0, p_threat1])

	# ================================================================== leadership
	var wb := ValleyWarBand.of(v)
	var band := wb.band()
	await _frames(20)       # the presence hooks pick the band up on their next tick
	var lx0 := b.xp(slot, "leadership")
	await LJ.walk_to(self, v, wb._yard_pos(), 0.6)
	await LJ.press(self, v, &"interact")
	await _frames(3)
	if LJ.card_ids(v).is_empty():
		wb._unhandled_input(LJ.action_event(&"interact"))     # the muster's own read of the key (ValleyKeyGate yields)
		await _frames(3)
	var ids := LJ.card_ids(v)
	var coin0 := v.session.surfaces.coin_of(slot)
	var hired := LJ.press_card(v, "hire:yard_sword")
	await _frames(4)
	var members := band.living(slot).size()
	var lx1 := b.xp(slot, "leadership")
	LJ.press_card(v, "leave")
	await _frames(4)
	wb._unhandled_input(LJ.action_event(&"warband_hold"))
	await _frames(4)
	var lx2 := b.xp(slot, "leadership")
	_gate("PRES5", ids.has("hire:yard_sword") and hired and members >= 1 and lx1 > lx0 and lx2 > lx1,
		"E at the muster opens its card; hiring a sword raises leadership XP, and a shouted order too",
		"ids %s hired %s purse %d -> %d members %d xp %.2f -> %.2f -> %.2f" % [str(ids), hired, coin0, v.session.surfaces.coin_of(slot), members, lx0, lx1, lx2])

	var cap0 := int(band.summary(slot)["cap"])
	var kd := WarBandData.retainer_kind("yard_sword")
	var wage0 := band.wage_for_kind(kd, slot)
	var price0 := band.hire_cost(slot, kd)
	_seed(b, slot, "leadership", 25)
	var r6 := await _rest(v)
	sbl.choose_on_card("perk:leadership_1a")
	await _frames(3)
	_gate("PRES6", bool(r6["rested"]) and bool(r6["card"]) and b.chosen(slot, "leadership", 1) == "leadership_1a",
		"(leadership seeded to 25) a rest opens the choice card; Raise the Standard is chosen", "rested %s card %s chosen %s" % [r6["rested"], r6["card"], b.chosen(slot, "leadership", 1)])
	var cap1 := int(band.summary(slot)["cap"])
	_gate("PRES7", cap1 == mini(cap0 + 2, band.max_size()) and cap1 > cap0, "the band's cap (WarBand.cap_for, the muster's summary) is 2 higher",
		"cap %d -> %d" % [cap0, cap1])
	_gate("PRES8", band.wage_for_kind(kd, slot) == wage0 and wage0 == band.wage_for_kind(kd) and band.hire_cost(slot, kd) == price0 and price0 == int(kd.get("cost_cp", 0)),
		"planted fault: a hire's wage (the other side) and price (tier 3) are the data's", "wage %d price %d" % [band.wage_for_kind(kd, slot), band.hire_cost(slot, kd)])
	if sbl.card_open():
		sbl.choose_on_card("later")
	await _frames(4)

	# ================================================================== trade
	var surf := v.session.surfaces
	var eco := ValleyEconomyBinding.of(v)
	var tx0 := b.xp(slot, "trade")
	if surf.coin_of(slot) < 60:
		surf.credit_coin(slot, 60)       # (only if the hire left the purse too thin to buy; said here)
	surf.submit(slot, &"buy", {"source": &"market", "good": &"grain", "qty": 3})
	surf.flush()
	await _frames(2)
	var tx1 := b.xp(slot, "trade")
	surf.submit(slot, &"sell", {"source": &"market", "good": &"grain", "qty": 2})
	surf.flush()
	await _frames(2)
	var tx2 := b.xp(slot, "trade")
	_gate("PRES9", tx1 > tx0 and tx2 > tx1, "buying and then selling grain at the stall raise trade XP", "xp %.2f -> %.2f -> %.2f" % [tx0, tx1, tx2])

	var board_buy := surf.buy_price(&"grain")
	var board_sell := surf.sell_price(&"grain")
	_seed(b, slot, "trade", 25)
	var r10 := await _rest(v)
	sbl.choose_on_card("perk:trade_1a")
	await _frames(3)
	_gate("PRES10", bool(r10["rested"]) and bool(r10["card"]) and b.chosen(slot, "trade", 1) == "trade_1a",
		"(trade seeded to 25) a rest opens the choice card; Sharp Bargainer is chosen", "rested %s card %s chosen %s" % [r10["rested"], r10["card"], b.chosen(slot, "trade", 1)])
	if sbl.card_open():
		sbl.choose_on_card("later")
	await _frames(4)
	# A good dear enough that 8 in a hundred is at least a copper (grain at the board's floor cannot go lower).
	var good := &"grain"
	for g_v: StringName in ValleySurfaces.BASE_PRICES:
		if surf.buy_price(g_v) >= 13 and surf.buy_price(g_v) <= surf.coin_of(slot) and int(surf.market.stock.get(g_v, 0)) >= 1:
			good = g_v
			break
	board_buy = surf.buy_price(good)
	board_sell = surf.sell_price(good)
	var page_price := -1
	for g: Dictionary in (eco.market_state().get("goods", []) as Array):
		if StringName(String(g.get("id", ""))) == good:
			page_price = int(g.get("price_cp", -1))
	var mine := surf.buy_price_for(slot, good)
	var c0 := surf.coin_of(slot)
	surf.submit(slot, &"buy", {"source": &"market", "good": good, "qty": 1})
	surf.flush()
	await _frames(2)
	var paid := c0 - surf.coin_of(slot)
	_gate("PRES11", mine < board_buy and page_price == mine and paid == mine and mine == maxi(1, roundi(float(board_buy) * 0.92)),
		"the Market page shows the slot's lower price and a real buy takes exactly that from the one purse",
		"%s: board %d mine %d page %d paid %d" % [good, board_buy, mine, page_price, paid])
	board_sell = surf.sell_price(good)
	var sell_mine := surf.sell_price_for(slot, good)
	var c1 := surf.coin_of(slot)
	surf.submit(slot, &"sell", {"source": &"market", "good": good, "qty": 1})
	surf.flush()
	await _frames(2)
	var got := surf.coin_of(slot) - c1
	_gate("PRES12", sell_mine == board_sell and got == board_sell,
		"planted fault: what the stall pays (the other side's key) is unchanged; a sale pays the board's price", "board sell %d mine %d got %d" % [board_sell, sell_mine, got])

	# Where it happened (for the reach doc's photo list).
	var fe := FlagonDoor.of(v).entry()
	print("  places: muster %s; flagon door %s; stall %s" % [str(wb._yard_pos()), str(fe.get("door", Vector3.ZERO)),
		str(v.world.get(&"market_pos")) if v.world != null else "?"])

	# ================================================================== save / load
	await LJ.press(self, v, &"quick_save")
	await _frames(6)
	for sk: String in ["charm", "leadership", "trade"]:
		b.unchoose(slot, sk, 1)
	var gone := b.chosen(slot, "trade", 1) == "" and surf.buy_price_for(slot, good) == surf.buy_price(good)
	await LJ.press(self, v, &"quick_load")
	await _frames(30)
	await _until(func() -> bool: return _sbl(v) != null and _sbl(v).book() != null, 300)
	var b2 := _sbl(v).book()
	await _frames(30)        # the hooks hand the loaded book to the stall on their next tick
	var surf2 := v.session.surfaces
	var back := [b2.chosen(slot, "charm", 1), b2.chosen(slot, "leadership", 1), b2.chosen(slot, "trade", 1)]
	_gate("PRES13", gone and str(back) == str(["charm_1a", "leadership_1a", "trade_1a"]) and surf2.buy_price_for(slot, good) < surf2.buy_price(good),
		"quick save, the choices unpicked, quick load: the three choices come back and the stall's price is the perk's again",
		"unpicked %s back %s price %d board %d" % [gone, str(back), surf2.buy_price_for(slot, good), surf2.buy_price(good)])
	await _end(j)


func _end(j: Dictionary) -> void:
	var launcher: Node = j.get("launcher", null)
	if launcher != null and is_instance_valid(launcher):
		if launcher.has_method(&"return_to_menu"):
			launcher.call(&"return_to_menu")
			await _frames(3)
		if launcher.get_parent() != null:
			launcher.get_parent().remove_child(launcher)
		launcher.free()
		await _frames(3)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - _base_orphans
	_gate("PRES14", orphans <= 0, "zero orphan nodes after the launcher is torn down", str(orphans))
	print("SK PRESENCE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)

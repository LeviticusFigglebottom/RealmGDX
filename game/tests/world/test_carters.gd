extends SceneTree
## QA AUDIT_PLAYTEST_2, fifth round: with the country closed the board's first errand could not be done ("Bread for
## Fenarfell"). In the walked valley, New Journey, old_empire seed 13; a town our carts go to wants grain (its granary burned, setup):
##   CA1  the board posts only what can be done from here; planted: a feud in another town is not posted, and is with the roads open
##   CA2  whoever hands work out in talk hands out that one as well (hook_quest)
##   CA3  taken by the board's card; by the key at the granary "Send your grain to ... with the carters": it is on a real cart, and not there yet
##   CA5  saved and loaded on the way
##   CA6  two raiders at the cart he stands by: a real fight; beaten off, all of it goes on
##   CA4  its hours over it is in that town and not at home, the board says so, the journal closes the errand
##   CA7  somebody of the town comes and tells him
##   CA8  nobody takes grain where none is wanted; brought by hand > walked beside > sent
##   godot --headless --path game --script res://tests/world/test_carters.gd

const LJ := preload("res://tests/life/life_journey.gd")

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(600)])


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "0")      # the carters' own case: a town with no way out (new journeys have the country open)
	_go.call_deferred()


func _go() -> void:
	await _run()
	print("CARTERS: %d/%d passed" % [_checks - _failed, _checks])
	quit(1 if _failed > 0 else 0)


## A foe falls (a player's blows would; the fight itself is test_story_play_war's and the combat suites').
func _fell(v: LivingValley, fid: String) -> void:
	for _k in 12:
		if not bool(v.combat_encounters.get_target_status(fid).get("alive", false)):
			return
		v.combat_encounters.apply_ally_melee_hit(fid, {"damage": 60.0, "poise": 40.0, "base_damage": 60.0, "raw_damage": 60.0})


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Setup: a town the carts of ours go to loses its granary to a fire that is not his (which world has a hungry neighbour in its
## first week moves with every change to history; seed 13 had one, and has none since the carts of next5).
func _hunger(v: LivingValley, bd: ValleyQuestBoard) -> void:
	var home := v.session.active_settlement_id
	var towns: Array = []
	for c: Dictionary in v.session.chronicle.call(&"view").call(&"get_active_caravans"):
		for k: String in ["origin", "destination"]:
			var sid := int(c.get(k, 0))
			if sid != 0 and sid != home and not towns.has(sid) and int(c.get("origin", 0)) in [home, sid] and int(c.get("destination", 0)) in [home, sid]:
				towns.append(sid)
	print("  towns our carts go to: ", towns)
	for sid: int in towns:
		if not bd.far_wants().is_empty():
			return
		var res := v.session.perform_deed(v.local_slot, "burn_granary", {"settlement_id": sid, "advance_days": 0, "pct": 95})
		for d in 4:
			v.living_clock.advance_minutes(1440)
			v.living_clock.flush_jobs()
			await _frames(2)
			if not bd.far_wants().is_empty():
				break
		print("  burned in %d: %s %s, wants %s" % [sid, res.get("ok"), res.get("error", res.get("reason", "")), bd.far_wants()])


func _run() -> void:
	var j := await LJ.begin(self, "carters", "old_empire", 13)
	if not bool(j.ok):
		_ok("CA1", false, "New Journey", j.error)
		return
	var v: LivingValley = j.v
	await _frames(20)
	var slot := v.local_slot
	var bd: ValleyQuestBoard = v.session.quest_board
	var pr: ValleyDeedsPresenter = v.deeds_presenter
	await _hunger(v, bd)
	var titles := func() -> Array: return bd.notices(slot).filter(func(n: Dictionary) -> bool: return not bool(n["local"])).map(func(n: Dictionary) -> String: return String(n["title"]))
	var shut := bd.roads_shut
	var now: Array = titles.call()
	var feud := {"settlement_id": 1, "situation_kind": "feud", "good_theme_id": "grain"}      # planted: work in a town he cannot get to
	var far := bd.doable(feud, v.session.active_settlement_id)
	PleaBook.planted_nobody = true
	var planted := bd.doable(feud, v.session.active_settlement_id)
	PleaBook.planted_nobody = false
	var wants := bd.far_wants()
	_ok("CA1", shut and not now.is_empty() and now.size() == wants.size() and not far and planted and bd.notices(slot).any(func(n: Dictionary) -> bool: return String(n["offer"]).contains("carters")), "only what can be done from here is posted, and its words name the way", [now, far, planted, wants])
	if wants.is_empty():
		return
	var sid := int(wants[0]["settlement_id"])
	var hook := bd.hook_quest(slot, 0, "Ser Aldric of Belorgard")
	_ok("CA2", int(hook.get("settlement_id", 0)) in [sid, v.session.active_settlement_id, 0], "what is handed out in talk can be done too", hook.get("title"))

	var qid := ""
	for n: Dictionary in bd.notices(slot):
		if int(n["settlement_id"]) == sid:
			qid = String(n["quest_id"])
	pr.open_board()
	await _frames(2)
	var took := LJ.press_card(v, "accept:" + qid)
	await _frames(2)
	pr.close_card()
	var n := int(wants[0]["measures"]) + 1
	var stock := func(at: int) -> int: return int(ValleyDeedConsequences.snapshot(v.session, at)["stock"])
	var home_id := v.session.active_settlement_id
	var before: int = stock.call(sid)
	var home0: int = stock.call(home_id)
	v.session.deeds._pack_adjust(slot, 0, n, "", "")          # setup: bought at the stall
	LJ.stand(v, ValleyDeeds.GRANARY_POS + Vector3(-3.0, 0.0, 1.0), ValleyDeeds.GRANARY_POS)
	await _frames(3)
	await LJ.press(self, v, &"interact")
	await _frames(2)
	var ids := LJ.card_ids(v)
	var sent := LJ.press_card(v, "send:%d" % sid)
	await _frames(3)
	var carts := GrainCarts.of(v.session)
	var l: Dictionary = carts.loads[0] if not carts.loads.is_empty() else {}
	var now_there: int = stock.call(sid)
	var rides := v.ai_director.traffic.roster().filter(func(g: Dictionary) -> bool: return int(g["id"]) == int(l.get("carrier", -9)))
	_ok("CA3", took and sent and v.session.deeds.pack_grain(slot) == 0 and int(l.get("sent", 0)) == n and now_there <= before and rides.size() == 1 and String(rides[0]["type"]) in ValleyCaravanParties.CART_TYPES,
		"by the key at the granary it goes on a cart that is on the road; it is not there yet", [ids, l, before, now_there])

	ValleyEconomyBinding.of(v).open_caravan_card(int(l["carrier"]))
	await _frames(2)
	var fact: String = " | ".join(v.hud_orchestrator.interaction_card.find_children("*", "Label", true, false).map(func(b: Node) -> String: return (b as Label).text))
	fact = fact.substr(maxi(0, fact.find(GrainCarts.word("load_fact"))), 60)
	LJ.press_card(v, "leave")
	await _frames(2)
	var was := JSON.stringify(carts.save_shared_dict())
	v.action_quick_save(true)
	carts.loads.clear()
	v.action_quick_load(true)
	await _frames(10)
	carts = GrainCarts.of(v.session)
	bd = v.session.quest_board
	_ok("CA5", JSON.stringify(carts.save_shared_dict()) == was and carts.loads.size() == 1 and fact.contains(String(wants[0]["name"])), "saved and loaded on the way; the cart's own card names the load", [fact, carts.loads])

	# the ambush, with him by: made to come now; the two are real fighters
	l = carts.loads[0]
	var moving := {}
	for tries in 40:
		for g: Dictionary in v.ai_director.traffic.roster():
			if int(g["id"]) == int(l["carrier"]) and bool(g["moving"]):
				moving = g
		if not moving.is_empty():
			break
		await create_timer(0.1).timeout
	var vc := ValleyLife.of(v).provider("carters") as ValleyCarters
	if not moving.is_empty():
		var cp: Vector3 = moving["pos"]
		LJ.stand(v, cp + Vector3(4.0, 0.0, 0.0), cp)
	l["attack"] = ""
	l["with"] = false
	l["attack_at"] = int(v.session.chronicle.call(&"get_tick"))
	await create_timer(2.5).timeout
	var foes: Array = vc._fight.get("foes", [])
	var stood := foes.filter(func(f: String) -> bool: return bool(v.combat_encounters.get_target_status(f).get("alive", false))).size()
	for f: String in foes:
		_fell(v, f)
	await create_timer(2.5).timeout
	_ok("CA6", foes.size() == 2 and stood == 2 and String(l["attack"]) == "held" and int(l["left"]) == n, "two raiders step out at the cart he stands by; beaten off, nothing is lost", [moving.get("id"), foes, stood, l])

	var late := posmod(int(l["due"]), 1440)
	v.living_clock.advance_minutes(int(l["due"]) - int(v.session.chronicle.call(&"get_tick")) + 1)
	v.living_clock.flush_jobs()
	await create_timer(2.5).timeout
	var after: int = stock.call(sid)
	var home1: int = stock.call(home_id)
	var st := ""
	for d in 4:
		st = String(v.session.quest_log.get_entry(slot, qid).get("status", "?"))
		if st != "active":
			break
		v.living_clock.advance_minutes(1440)
		v.living_clock.flush_jobs()
		await _frames(2)
	var cried := v.session.quest_board.proclamations.filter(func(p: Dictionary) -> bool: return String(p.get("source", "")) == "carters")
	_ok("CA4", carts.loads.is_empty() and after > before and home1 <= home0 and cried.size() == 1 and st == "completed", "its hours over it is in THAT town; the board says so and the journal closes the errand",
		[before, after, home0, home1, cried, st, late])

	# whoever it concerns is told
	var vm := ValleyLife.of(v).provider("matters") as ValleyMatters
	var now_h := posmod(int(v.session.chronicle.call(&"get_tick")), 1440)
	v.living_clock.advance_minutes(posmod(12 * 60 - now_h, 1440))
	v.atmosphere_rig.set_hour(12.0, true)
	v.living_clock.flush_jobs()
	LJ.stand(v, Vector3(4.0, 0.0, -5.0))
	# The town comes to him once a day (ValleyMatters._may_come): a quarrel of its own today would have the word wait for tomorrow.
	var tm := TownMatters.of(v.session)
	tm.cur = {}
	tm.ev = {}
	tm.first_day = 1 << 30
	tm.rest_until = 1 << 30
	tm.came = {}
	# While the first evening's line is his, nobody else brings him anything (QUESTS, on purpose): he says no to it first, as in test_valley_matters VM2a.
	var line := ValleyOrientation.of(v)
	if line != null and line.line().is_active(v.local_slot):
		line.choose("skip")
	vm._let_go(v)
	vm._run_cool = 0.0
	Engine.time_scale = 4.0
	for t in 1200:
		if bool(vm.state()["called"]):
			break
		await process_frame
	Engine.time_scale = 1.0
	var told := ""
	if bool(vm.state()["called"]):
		LJ.face(v, v.ai_director.residents.agent(String(vm.state()["runner"])).pos)
		await _frames(2)
		await LJ.press(self, v, &"interact")
		await _frames(2)
		told = String(vm.card_spec(v).get("body", ""))
		LJ.press_card(v, "close")
	_ok("CA7", told.contains(String(wants[0]["name"])) and told.contains("They held"), "somebody of the town brings him the word", told)

	# brought by his own hand to a town that wants it (its talk's row; region off here, so the rule alone): worth more than by cart
	v.session.deeds._pack_adjust(slot, 0, 2, "", "")
	var none := ValleyCarters.far_give(v, slot, home_id)
	_ok("CA8", none == "" and v.session.deeds.pack_grain(slot) == 2 and GrainCarts.rule("standing_brought") > GrainCarts.rule("standing_escorted") and GrainCarts.rule("standing_escorted") > GrainCarts.rule("standing_sent"),
		"where nobody wants for grain nobody takes it; and his own hand counts for more than walking beside it, and that for more than sending it", none)
	await LJ.finish(self, j)

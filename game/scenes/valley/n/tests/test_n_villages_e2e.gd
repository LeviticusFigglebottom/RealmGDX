extends SceneTree
## Lane N, a village by the hour, by keys (docs/cloud/n/VILLAGE_LIFE.md): from New Journey into a village of the near country. The road
## there is other suites'; here he is set down on its green (code), and from then on E, the card's buttons, F5 and F9 are his.
##   VE0 THERE    the village is awake and has its own day (TownCity gave it)
##   VE1 STALL    at ten the keeper stands behind his stall, laid out; E opens his card and a thing is bought
##   VE2 SHUT     at half past eight in the evening the cloth lies over it and its lantern is out; E says who keeps it and opens no card
##   VE3 FIELD    at half past ten people work in the fields, drawn, with a tool in the hand; he walks up to one and E has him speak
##   VE4 MARK     where a quest points at one of them: by day where he is, at night his own door, and the goal line says that he sleeps
##   VE5 KEPT     F5 and F9 at noon: the same hours for everybody
## Planted: N_VILLAGE_PLANT=idle (nobody in the fields): VE3 red. N_VILLAGE_PLANT=lit (the stall as it stood before): VE2 red.
##   REALM_REGION=1 godot --headless --path game --script res://scenes/valley/n/tests/test_n_villages_e2e.gd [-- seed=1 only=stall,field,mark,kept]

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")
const QuestGoal := preload("res://quests/quest_goal.gd")

var D: RefCounted = null
var v: LivingValley = null
var rec := {}
var launcher: Object = null
var passed := 0
var failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _ok(gate: String, cond: bool, label: String, detail := "") -> void:
	passed += 1 if cond else 0
	failed += 0 if cond else 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, "" if detail == "" else " -- " + detail])


func crowd() -> SettlementCrowd:
	return SettlementTalk.crowd_of(v)


func tw() -> SettlementCrowd.Town:
	for t: SettlementCrowd.Town in (crowd().towns if crowd() != null else []):
		if String(t.rec["id"]) == String(rec["id"]):
			return t
	return null


func hour_to(h: float) -> void:
	for _i in 60:
		var d := fposmod(h - TownLife.hour_of(v), 24.0)
		if d < 0.02 or d > 23.9:
			break
		ValleyOrientation.pass_minutes(v, mini(60, maxi(1, roundi(d * 60.0))))
		await D.frames(3)
	await D.frames(90)


func board() -> SettlementStall:
	for b: Variant in tw().boards.values():
		if is_instance_valid(b):
			return b
	return null


func keeper() -> SettlementCrowd.Agent:
	return tw().agents[tw().keeps.keys()[0]]


## Up to the front of the stall, the counter before him.
func to_stall(b: SettlementStall) -> void:
	var f := b.global_transform * Vector3(0.0, 0.0, 1.9)
	await D.run_to(f, b.global_position)
	await D.frames(20)


func _end() -> void:
	print("N_VILLAGES_E2E_SUMMARY: passed=%d failed=%d" % [passed, failed])
	VillageDay.planted = ""
	if launcher != null and is_instance_valid(launcher):
		(launcher as Node).queue_free()
	await process_frame
	await process_frame
	quit(0 if failed == 0 else 1)


func _run() -> void:
	print("test_n_villages_e2e: a day in a village")
	var plant := OS.get_environment("N_VILLAGE_PLANT")
	VillageDay.planted = plant if plant == "idle" else ""
	SettlementStall.planted = plant if plant == "lit" else ""
	CityDay.planted = plant if plant == "shut_stall" else ""      # a matter that calls the keeper to his work has him in the house, and the stall stays shut: VE1 red
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	D = TD.new(self, "n_villages")
	var j := await LJ.begin(self, "n_villages", "old_empire", int(args.get("seed", "1")))
	v = j.get("v")
	D.v = v
	launcher = j.get("launcher")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_ok("VE0", false, "New Journey lays the country", str(j.get("error", "")))
		await _end()
		return
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(20)
	LJ.dry_sky(v)
	for r: Dictionary in v.world.region.design.settlement_recs:
		var stalls := (r["centre_pieces"] as Array).any(func(p: Dictionary) -> bool: return String(p["type"]) == SettlementStall.TYPE)
		if rec.is_empty() and VillageDay.has_day(r) and stalls and int(r["settlement_id"]) != 0:
			rec = r
	if rec.is_empty():
		_ok("VE0", false, "the country has a village with a stall")
		await _end()
		return
	v.session.surfaces.credit_coin(v.local_slot, 900)
	v.session.purse.reconcile(v.local_slot)
	var c: Vector2 = rec["pos"]
	LJ.stand(v, Vector3(c.x, 0, c.y))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 300000 and (v.world.is_held(v.player_actor) or tw() == null or not tw().live):
		await physics_frame
	LJ.stand(v, Vector3(c.x, 0, c.y))
	await D.frames(120)
	_ok("VE0", tw() != null and tw().live and tw().ctx.has("village") and tw().laid.size() == tw().agents.size(), "%s, a %s, is awake and has its own day" % [rec["name"], rec["tier"]],
		"%d people, %d ms, day %s" % [tw().agents.size(), Time.get_ticks_msec() - t0, str(tw().day)])
	for part: String in String(args.get("only", "stall,field,mark,kept")).split(","):
		await call(StringName("_" + part))
	await _end()


func _stall() -> void:
	await hour_to(10.0)
	var b := board()
	var k := keeper()
	var there := k.pos2.distance_to(Vector2(b.global_position.x, b.global_position.z)) if b != null else INF
	if b == null:
		_ok("VE1", false, "the stall has come with its site", "%d boards of %d" % [tw().boards.size(), tw().keeps.size()])
		return
	await to_stall(b)
	var said := v.interact_prompt()
	await D.press(&"interact")
	await D.frames(5)
	var ids := Array(D.card_ids())
	print("NOTE a matter calls him: %s; the card can start a talk: %s" % [tw().called.get(k.key, []), ids.has("talk")])
	var buy := ""
	for id: String in ids:
		if buy == "" and id.begins_with("buy:"):
			buy = id
	var p0: int = v.session.surfaces.coin_of(v.local_slot)
	var got: bool = await D.click(buy)
	var paid: int = p0 - v.session.surfaces.coin_of(v.local_slot)
	await D.click("leave")
	_ok("VE1", b.laid and there < 1.2 and got and paid > 0 and said.contains(k.name), "at ten %s stands behind the stall, laid out, and sells" % k.name, "%.2f m from it, laid %s, prompt \"%s\", %s, paid %d" % [there, b.laid, said, str(ids), paid])
	await hour_to(20.5)
	b = board()
	await to_stall(b)
	var lit := b.find_children("*", "OmniLight3D", true, false).any(func(l: Node) -> bool: return (l as Light3D).is_visible_in_tree())
	var pt := SettlementServices.of(v).point_near(v.player_actor.global_position)
	var line := SettlementServices.of(v).shut_line(pt)
	await D.press(&"interact")
	await D.frames(5)
	var card: Control = v.hud_orchestrator.interaction_card
	_ok("VE2", not b.laid and not lit and not (card != null and bool(card.call(&"is_open"))) and line.contains(k.name), "at half past eight the cloth lies over it, its lantern is out, and E says whose it is", "\"%s\", laid %s, lit %s" % [line, b.laid, lit])


func _field() -> void:
	await hour_to(10.5)
	var hands := tw().agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.phase == SettlementCrowd.PH_AT and a.place_kind == "field")
	if hands.is_empty():
		_ok("VE3", false, "people work in the fields at half past ten")
		return
	var a: SettlementCrowd.Agent = hands[0]
	await D.run_to(Vector3(a.pos2.x, 0.0, a.pos2.y), Vector3.INF, 1.3)
	for _i in 600:
		if a.drawn and (a.rig != null or not crowd().visuals):
			break
		await process_frame
	await D.frames(60)
	var tool := String(a.tool_held)
	var prompt := v.interact_prompt()
	await D.press(&"interact")
	await D.frames(10)
	var open := v._is_any_modal_open()
	_ok("VE3", hands.size() >= 4 and a.drawn and (tool != "" or not crowd().visuals) and open and prompt.contains(a.name.get_slice(" ", 0)), "%d work in the fields; %s, a %s in hand, can be spoken to" % [hands.size(), a.name, tool if tool != "" else "(nothing)"],
		"prompt \"%s\", card %s, drawn %d" % [prompt, open, crowd().drawn_agents().size()])
	for _i in 5:                                        # Esc, out of the talk and its pages
		if v._is_any_modal_open() or v.back_is_taken():
			await D.press(&"menu_back")
			await D.frames(8)
	print("NOTE after the talk a page is open: %s" % v._is_any_modal_open())


func _mark() -> void:
	var sid := int(rec["settlement_id"])
	var one: SettlementCrowd.Agent = null
	for a: SettlementCrowd.Agent in tw().agents:
		if int(a.r.get("person", 0)) != 0 and (one == null or String(a.r["work"]) != ""):
			one = a
	if one == null:
		_ok("VE4", false, "somebody of the Chronicle lives here")
		return
	var pid := int(one.r["person"])
	await hour_to(11.0)
	await D.frames(200)
	var day_at := v.world.place_of(sid, pid, -1.0)
	var off := Vector2(day_at.x, day_at.z).distance_to(one.pos2)
	await hour_to(2.0)
	await D.frames(200)
	var t := SettlementReasons.target(v.session, sid, pid)
	# His true doorway: the grown house's own, which may stand up to three metres from the plan's (SettlementDoors).
	var dw: Vector3 = (tw().doors[String(one.r["home"])] as Dictionary)["threshold"]
	var home := Vector2(dw.x, dw.z)
	var night: float = Vector2((t["pos"] as Vector3).x, (t["pos"] as Vector3).z).distance_to(home)
	# a quest of his, as the board would write it into the journal, tracked
	var ql: PlayerQuestLog = v.session.quest_log
	var qid := ""
	for q: Dictionary in v.session.quest_director.get_quests_by_state("active"):
		if int(q.get("settlement_id", 0)) == sid and int(q.get("giver_id", 0)) == pid:
			qid = String(q["quest_id"])
	var who := crowd().whereabouts(sid, pid)
	var line := UiPanelModel.shared_strings().tr_key("hud.goal.asleep", {"who": String(who["name"]).get_slice(" ", 0), "until": int(who["until"])})
	if qid != "":
		v.session.quest_board.accept(v.local_slot, qid)
		ql.pin_quest(v.local_slot, qid)
		await D.frames(20)
		line = QuestGoal.sleeps(v, v.local_slot)
	_ok("VE4", off < 1.5 and night < 1.0 and bool(who["asleep"]) and line.contains("asleep"), "the mark leads to %s where he is, by night to his own door, and says he sleeps" % one.name,
		"%.2f m off by day, %.2f m from his door at two; \"%s\"%s" % [off, night, line, "" if qid != "" else " (nobody here has a quest today: the words alone)"])


func _kept() -> void:
	await hour_to(12.0)
	var before := {}
	for a: SettlementCrowd.Agent in tw().agents:
		before[a.key] = str(Array(a.hours).map(func(e: int) -> String: return String(a.spots[e]["kind"])))
	await D.press(&"quick_save")
	await D.frames(120)
	print("NOTE saved: card \"%s\", hour %.2f" % [v.interact_prompt(), TownLife.hour_of(v)])
	await hour_to(15.0)
	await D.press(&"quick_load")
	await D.frames(5)
	for _i in 9000:
		await physics_frame
		var w: Variant = launcher.get(&"active_world")
		if not (w is LivingValley) or (w as LivingValley).world == null or (w as LivingValley).world.region == null:
			continue
		v = w
		D.v = v
		if tw() != null and tw().live and not v.world.is_held(v.player_actor) and absf(TownLife.hour_of(v) - 12.0) < 0.6 and tw().laid.size() == tw().agents.size():
			break
	await D.frames(120)
	var same := 0
	for a2: SettlementCrowd.Agent in tw().agents:
		same += int(before.get(a2.key, "") == str(Array(a2.hours).map(func(e: int) -> String: return String(a2.spots[e]["kind"]))))
	_ok("VE5", same == before.size() and absf(TownLife.hour_of(v) - 12.0) < 0.6, "saved and loaded at noon, everybody has the same day", "%d of %d, hour %.2f" % [same, before.size(), TownLife.hour_of(v)])

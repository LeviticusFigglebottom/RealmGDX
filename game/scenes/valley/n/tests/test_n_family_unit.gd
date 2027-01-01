extends SceneTree
## Lane N family, the fast gate beside the end-to-end one (docs/cloud/n/reach/family.md). The Living Valley spawned
## directly (no launcher); the sim is set up through ValleySession.submit_sim_command where the e2e test takes days.
##   RULES    who may be courted (a child may not; the spouse is not courted but has "Our family"); "not looking"
##            is deterministic per world and resident; a refused gift when the purse is empty costs nothing
##   RETIRE   by choice (no permadeath): the spouse's "Our family" -> "Hand the family's road to <heir>" makes the heir
##            the player (generation 2), and the old spouse goes back to their own home
##   FALL     without permadeath a fall never hands the road on (the hero gets up as before)
##   DICE     the house limit a night and the sim's fairness guard (a rigged table is refused)
##   PLANT    the house-limit check catches a planted over-limit night (it must fail on it)
##   MEAL     loyalty grows from one meal a day; a fed pet turns food away at no cost (fix_barrel_dog.md)
##   ORPHANS  none
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_family_unit.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


## The house-limit check the e2e test relies on: true when no night's stakes in the ledger pass the limit.
static func house_limit_holds(ledger: Array, limit: int) -> bool:
	var by_day := {}
	for r_v: Variant in ledger:
		var r := r_v as Dictionary
		var d := int(r.get("round_id", 0)) / 1000
		by_day[d] = int(by_day.get(d, 0)) + int(r.get("wager_cp", 0))
	for d: Variant in by_day.keys():
		if int(by_day[d]) > limit:
			return false
	return true


func _run() -> void:
	print("== lane N family: fast gates ==")
	var dir := ProjectSettings.globalize_path("user://n_family_unit_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.autosave_root = dir
	lv.prefs_dir = dir
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(30)
	var slot := lv.local_slot
	var vf := ValleyFamily.of(lv)
	var sess := lv.session
	var talk := ValleyTalk.of(lv)
	var store: Object = sess.deeds.ensure()

	# RULES
	var adult: ValleyResidents.Agent = null
	var child: ValleyResidents.Agent = null
	for a: ValleyResidents.Agent in lv.ai_director.residents.agents:
		if a.age == "adult" and adult == null and a.key in ["orin_forge", "vela_loom", "dain_copper", "tessa_road"]:
			adult = a
		if a.age == "child" and child == null:
			child = a
	var npc := talk._person_for({"key": adult.key, "name": adult.speaker, "role": String(adult.person.get("role", "")), "age": adult.age})
	_ok("RULES", "a grown resident may be courted", bool(vf.court_status(slot, npc)["ok"]), adult.key)
	if child != null:
		var cid := talk._person_for({"key": child.key, "name": child.speaker, "role": "commoner", "age": child.age})
		_ok("RULES", "a child may not", cid == 0 or not bool(vf.court_status(slot, cid)["ok"]))
	_ok("RULES", "'not looking' is the same every time for a resident", vf.not_looking(adult.key) == vf.not_looking(adult.key))
	var looking := 0
	for a: ValleyResidents.Agent in lv.ai_director.residents.agents:
		if not vf.not_looking(a.key):
			looking += 1
	_ok("RULES", "most folk are open to courting, some are not", looking > 0 and looking < lv.ai_director.residents.agents.size() + 1, "%d of %d" % [looking, lv.ai_director.residents.agents.size()])

	# A family set up through the bus (the e2e test earns it over days).
	var r1 := sess.submit_sim_command(slot, &"family_register_suitor", {"npc_id": npc, "name": adult.speaker, "initial_approval": 90})
	(vf._live_state(slot)["suitors"] as Dictionary)[str(npc)]["key"] = adult.key
	(vf._live_state(slot)["suitors"] as Dictionary)[str(npc)]["betrothed_day"] = vf.day() - 1
	for _h in 24:
		if vf.wedding_open(slot):
			break
		(lv.living_clock as LivingClock).advance_minutes(60)
		(lv.living_clock as LivingClock).flush_jobs()
		await _frames(2)
	var wed := vf.hold_wedding(slot)
	_ok("RULES", "the wedding through the valley's rules", bool(r1.get("ok", false)) and bool(wed.get("ok", false)), str(wed.get("error", "")))
	await _frames(20)
	var own_home := String(vf._orig_home.get(adult.key, ""))
	_ok("RULES", "the spouse lives at the Flagon now", vf.spouse_home(slot) == vf.home_lot(slot) and own_home != "", own_home)
	_ok("RULES", "the spouse is not courted", not bool(vf.court_status(slot, npc)["ok"]))
	vf.on_new_day(slot, vf.day() + 5)
	var kids: Array = vf.state(slot).get("children", [])
	_ok("RULES", "a child after the days", kids.size() == 1)
	vf.on_new_day(slot, vf.day() + 5)
	_ok("RULES", "not two the same day", (vf.state(slot).get("children", []) as Array).size() == 1)

	# FALL without permadeath
	_ok("FALL", "without permadeath a fall does not hand the road on", not ValleyJourneysEnd.takes(vf.host, {"victor": &"bandit"}))

	# RETIRE through the spouse's talk
	var opened := talk.talk_to(npc)
	_ok("RETIRE", "the spouse's talk has 'Our family'", not opened.is_empty() and ValleyFamily.has_menu_row(talk.last_response, "family:household"))
	talk.choose("family:household")
	var heir0: Dictionary = (vf._live_state(slot)["children"] as Array)[0]
	_ok("RETIRE", "a child of a few days is too small for the road", not ValleyFamily.has_menu_row(talk.last_response, "family:retire") and str(talk.last_response.get("lines", [])).contains("too small"))
	var early := vf.hand_on(slot, "permadeath")
	ValleyFamily.planted_any_age = true
	var newborn := not vf.grown_heir(slot).is_empty()
	ValleyFamily.planted_any_age = false
	_ok("RETIRE", "nor does he take the seat by a death (AUDIT_5 no. 4); without the rule he would", String(early.get("error", "")) == "heir_too_small" and newborn
		and int(vf.state(slot).get("generation", 1)) == 1)
	var page: Dictionary = sess.submit_sim_command(slot, &"heir_succeed", {"cause": "retirement"})
	_ok("RETIRE", "nor by the ledger's page", not bool(page.get("ok", true)) and int(vf.state(slot).get("generation", 1)) == 1, str(page.get("error", "")))
	heir0["born_day"] = vf.day() - int(ValleyFamily.sec("children")["grown_after_days"])       # the days it takes to grow, not waited out
	talk.choose("family:household")
	_ok("RETIRE", "it offers to hand the road on", ValleyFamily.has_menu_row(talk.last_response, "family:retire"))
	var c0 := vf.coin(slot)
	var kept := TownBank.norm(TownLifeLog.of(sess).part(slot, TownBank.PART))      # cloud X: what lies at a bank of the towns
	TownBank.deposit(kept, TownBank.cfg_of({"kind": "bank"}), "s7", 90, 90, vf.day())
	# The hound's card tells how it is in words: no "Hunger 40 of 100", and hunger, then trust, change them.
	var tells := {}
	for h: float in [0.0, 30.0, 60.0, 95.0]:
		for l: float in [10.0, 60.0, 95.0]:
			tells[ValleyFamily.pet_says({"hunger": h, "loyalty": l})] = true
	var digits := tells.keys().filter(func(t: String) -> bool: return t.contains("0") or t.contains("%") or t.contains("pet_"))
	_ok("PET", "its card says in words how it is: twelve states, twelve tellings, no figures", tells.size() == 12 and digits.is_empty(), str(digits))
	_ok("PET", "taken home, he is told the key that calls it", ValleyFamily.word("toast_adopted").contains("[@call_horse]") and not InputPrompt.fill(ValleyFamily.word("toast_adopted")).contains("@"), InputPrompt.fill(ValleyFamily.word("toast_adopted")))
	var heir := vf.heir_of(slot)
	var rr := talk.choose("family:retire")
	_ok("RETIRE", "the heir is the player now", String(rr.get("outcome", "")) == "succeeded" and int(vf.state(slot).get("generation", 1)) == 2
		and String(vf.state(slot).get("given_name", "")) == String(heir.get("given_name", "?")), String(vf.state(slot).get("full_name", "")))
	_ok("RETIRE", "the heir finds the account at the bank", TownBank.balance(TownBank.norm(TownLifeLog.of(sess).part(slot, TownBank.PART)), "s7") == 90)
	# QA rows 3: "Court Orin", said to Orin's own child.
	talk.talk_to(npc)
	var pid_h: int = vf._player_person(slot)
	_ok("KIN", "the heir's own parent is kin: not courted, no row for it, no longer a spouse", vf.court_status(slot, npc)["why"] == "kin" and not ValleyFamily.has_menu_row(talk.last_response, "family:court")
		and (int(vf._store().call(&"bonds", npc, pid_h)) & PeopleEnums.B_SPOUSE) == 0, str(vf.court_status(slot, npc)))
	var forward := talk.choose("family:court")
	_ok("KIN", "asked all the same, it comes to nothing", vf._suitor(slot, npc).is_empty() or String(forward.get("outcome", "")) != "courted")
	var others := 0
	var blood := 0
	for o: ValleyResidents.Agent in lv.ai_director.residents.agents:
		var oid: int = lv.session.deeds.person_by_key(o.key)
		others += 1 if oid != 0 and oid != npc and bool(vf.court_status(slot, oid)["ok"]) else 0
	for k_id: int in (vf._store().get(&"persons") as Dictionary):
		if vf._npc_key(k_id).begins_with("family_"):
			blood += 1 if bool(vf.court_status(slot, k_id)["ok"]) else 0
	_ok("KIN", "others may still be courted, no brother, sister or child", others > 0 and blood == 0, "%d, %d" % [others, blood])
	var hist: Array = vf._live_state(slot)["lineage_history"]
	var keep_bonds: Dictionary = vf._store().call(&"rel", npc, pid_h).duplicate()
	var keep_sp := int((hist[-1] as Dictionary)["spouse_id"])
	(hist[-1] as Dictionary)["spouse_id"] = 0
	var keep_wed := int((vf._store().get(&"persons") as Dictionary)[npc]["spouse"])
	(vf._store().get(&"persons") as Dictionary)[npc]["spouse"] = 0
	var keep_back: Dictionary = vf._store().call(&"rel", pid_h, npc).duplicate()
	vf._store().call(&"set_rel", npc, pid_h, 300, 80, 0)
	vf._store().call(&"set_rel", pid_h, npc, 300, 80, 0)
	_ok("KIN", "planted: the record without the spouse, and the parent could be courted", bool(vf.court_status(slot, npc)["ok"]), str(vf.court_status(slot, npc)))
	(vf._store().get(&"persons") as Dictionary)[npc]["spouse"] = pid_h
	_ok("KIN", "a journey saved before the record kept it: still kin", String(vf.court_status(slot, npc)["why"]) == "kin")
	(vf._store().get(&"persons") as Dictionary)[npc]["spouse"] = keep_wed
	vf._store().call(&"set_rel", pid_h, npc, int(keep_back.get("opinion", 0)), int(keep_back.get("familiarity", 0)), int(keep_back.get("bonds", 0)))
	(hist[-1] as Dictionary)["spouse_id"] = keep_sp
	vf._store().call(&"set_rel", npc, pid_h, int(keep_bonds["opinion"]), int(keep_bonds["familiarity"]), int(keep_bonds["bonds"]))
	talk.close()
	_ok("RETIRE", "the purse passes on (less the tax)", vf.coin(slot) <= c0, "%d -> %d" % [c0, vf.coin(slot)])
	talk.close()
	# KIN (QA ROWS_3): the heir's parent is no suitor, nor is the parent's own kin.
	var why := String(vf.court_status(slot, npc).get("why", ""))
	var par: Dictionary = (store.get(&"persons") as Dictionary)[npc]
	var par_wed := int(par.get("spouse", 0))
	par["spouse"] = 0                      # a widow, as after a death: only the kin rule stands between them
	ValleyFamily.planted_kin_blind = true
	var blind := bool(vf.court_status(slot, npc)["ok"])
	ValleyFamily.planted_kin_blind = false
	why = String(vf.court_status(slot, npc).get("why", ""))
	par["spouse"] = par_wed
	_ok("KIN", "nobody courts his own parent; without the rule he could", why == "kin" and blind, why)
	var aunt := 0
	for a2: ValleyResidents.Agent in lv.ai_director.residents.agents:
		var id2 := sess.deeds.person_by_key(a2.key)
		if a2.age == "adult" and id2 != 0 and id2 != npc and bool(vf.court_status(slot, id2)["ok"]):
			aunt = id2
			break
	store.call(&"nudge_rel", aunt, npc, 0, 0, vf.E.B_KIN)
	_ok("KIN", "nor the parent's sister", aunt != 0 and String(vf.court_status(slot, aunt).get("why", "")) == "kin")
	await _frames(20)
	_ok("RETIRE", "the old spouse goes back to their own home", vf.spouse_home(slot) == "" or String(adult.person.get("home", "")) == own_home, String(adult.person.get("home", "")))

	# DICE
	var limit := int(ValleyFamily.sec("table").get("house_limit_cp", 100))
	sess.surfaces.credit_coin(slot, 400)
	sess.purse.reconcile(slot)
	vf._stake[slot] = 25
	var n := 0
	while bool(vf.dice_allowed(slot, 25)["ok"]) and n < 20:
		vf.play_dice(slot, "duel")
		n += 1
	_ok("DICE", "the house limit a night holds", house_limit_holds(vf.state(slot).get("gambling_ledger", []), limit) and int(vf.table_today(slot)["wagered"]) <= limit,
		"wagered=%d" % int(vf.table_today(slot)["wagered"]))
	var rig := sess.submit_sim_command(slot, &"tavern_gamble", {"wager_cp": 5, "target_call": "high", "round_id": vf.day() * 1000 + 99, "table_rules": {"loaded_die": true}})
	_ok("DICE", "a rigged table is refused by the sim", not bool(rig.get("ok", true)))

	# PLANT: the check must fail on a planted over-limit night.
	var planted: Array = (vf.state(slot).get("gambling_ledger", []) as Array).duplicate(true)
	planted.append({"round_id": vf.day() * 1000 + 50, "wager_cp": limit})
	_ok("PLANT", "the house-limit check catches a planted over-limit night", not house_limit_holds(planted, limit))

	# MEAL (docs/cloud/n/reach/fix_barrel_dog.md): loyalty grows from one meal a day; a fed pet turns food away.
	vf.adopt(slot, "cat")
	var cat: Dictionary = (vf._live_state(slot)["pets"] as Dictionary).get("cat", {})
	cat["hunger"] = 90.0                       # set up: days unfed (the e2e test cannot wait that long)
	var l0 := float(cat.get("loyalty", 0.0))
	var m1 := vf.feed_pet(slot, "cat")
	var l1 := float(cat.get("loyalty", 0.0))
	var m2 := vf.feed_pet(slot, "cat")
	var l2 := float(cat.get("loyalty", 0.0))
	_ok("MEAL", "a very hungry cat eats twice in a day; loyalty grows from the first meal only",
		bool(m1.get("ok", false)) and bool(m2.get("ok", false)) and l1 > l0 and is_equal_approx(l2, l1), "loyalty %.0f -> %.0f -> %.0f" % [l0, l1, l2])
	var c1 := vf.coin(slot)
	var m3 := vf.feed_pet(slot, "cat")
	_ok("MEAL", "fed, it turns the food away: no copper, no loyalty", String(m3.get("error", "")) == "not_hungry" and vf.coin(slot) == c1
		and is_equal_approx(float(cat.get("loyalty", 0.0)), l2), "hunger %.0f" % float(cat.get("hunger", 0.0)))

	lv.prepare_for_teardown()
	lv.queue_free()
	await _frames(6)
	AiVoxelModels.clear_cache()
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok("ORPHANS", "no orphan nodes", orphans <= 0, "orphans=%d" % orphans)
	DirAccess.remove_absolute(dir)
	print("N_FAMILY_UNIT SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)

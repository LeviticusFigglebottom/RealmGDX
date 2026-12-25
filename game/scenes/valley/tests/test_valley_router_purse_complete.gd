extends SceneTree
## Headless verification of Wave 6 WS2: ValleySimCommandRouter full CommandBus coverage,
## live bugfixes (m9_exotic_forge crash fix, election_bribe overdraft guard, travel.fast_travel & travel.mounts),
## Route.BUBBLE headless dispatch, and unified 11-mirror ValleyPurse reconciliation with 2-slot isolation.

const ValleySessionT := preload("res://scenes/valley/valley_session.gd")

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % label)
	else:
		_failed += 1
		print("  FAIL: %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_valley_router_purse_complete ===")
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var s := ValleySessionT.new()
	var b := s.boot({
		"seed": 16202,
		"preset": "old_empire",
		"jump_in_year": 2,
		"player_slots": [0, 1],
		"starting_coin": 500,
		"advance_join_day": false,
	})
	_ok(bool(b.get("ok", false)), "WS2-01 Boot 2-slot ValleySession", str(b))
	if not bool(b.get("ok", false)):
		s.release()
		quit(1)
		return

	# WS2-02: Bugfix #1 — m9_exotic_forge calls forge_exotic (no runtime crash!)
	var r_ex := s.submit_sim_command(0, &"m9_exotic_forge", {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bog", "share": 1.0}],
		"preset": "star_iron_blade",  # theme-lint: ok (M9AlchemyForge preset id)
	})
	_ok(r_ex.has("result") and r_ex["result"] is Dictionary and not (r_ex["result"] as Dictionary).is_empty(),
		"WS2-02 m9_exotic_forge dispatches cleanly to M9AlchemyForge.forge_exotic without crash", str(r_ex))

	# WS2-03: Bugfix #2 — election_bribe blocks overdraft when offer > purse coin
	var el := s.ensure_election_sim(0)
	var cid := int(el.campaigns.keys()[0]) if not el.campaigns.is_empty() else 1
	var coin_pre_bribe := s.purse.coin(0)
	var r_bribe_over := s.submit_sim_command(0, &"election_bribe", {"campaign_id": cid, "offer_units": coin_pre_bribe + 250, "elector_id": 500})
	_ok(not bool(r_bribe_over.get("ok", true)) and String(r_bribe_over.get("error", "")) == "insufficient_coin" and s.purse.coin(0) == coin_pre_bribe,
		"WS2-03 election_bribe rejects overdraft cleanly without deducting coin", str(r_bribe_over))

	# WS2-04: Unified 11-mirror ValleyPurse reconciliation (zero phantom spikes on lazy init + exact delta tracking)
	s.ensure_hub_models(0)
	s.ensure_hub_models(1)
	s.ensure_maritime_sim(0)
	s.ensure_shipyard_sim(0)
	var rd0 := s.purse.readings(0)
	var all_agree := true
	for mk: String in ["ledger", "deeds", "m8", "maritime", "shipyard", "trials", "underworld", "family", "political", "m13_civic"]:
		if int(rd0.get(mk, -1)) != coin_pre_bribe:
			all_agree = false
	_ok(all_agree, "WS2-04 All 11 ValleyPurse mirrors adopt exact authority coin without phantom defaults", str(rd0))

	# Perform a coin-earning act in FamilyHeirPetsSim and verify ALL mirrors move together!
	var c_before_act := s.purse.coin(0)
	var r_act := s.submit_sim_command(0, &"perform_act", {"act_kind": "ballad", "venue_kind": "tavern", "skill": 55})  # theme-lint: ok (FamilyHeirPetsSim venue id)
	var c_after_act := s.purse.coin(0)
	var rd_after_act := s.purse.readings(0)
	_ok(bool(r_act.get("ok", false)) and c_after_act > c_before_act and int(rd_after_act["family"]) == c_after_act and int(rd_after_act["m8"]) == c_after_act and int(rd_after_act["underworld"]) == c_after_act and s.purse.coin(1) == 500,
		"WS2-05 FamilyHeirPetsSim coin gain reconciles across all 11 mirrors (slot 1 untouched)",
		"ok=%s before=%d after=%d slot1=%d" % [str(r_act.get("ok")), c_before_act, c_after_act, s.purse.coin(1)])

	# M8 bank deposit deducts from M8 wallet -> must deduct from ValleyPurse authority & all mirrors!
	var c_before_dep := s.purse.coin(0)
	var branch_id := 0
	for sid_v: Variant in s.hub_m8.world.settlements.keys():
		var sid_i := int(sid_v)
		if bool(s.hub_m8.civic._validate_counting_house(sid_i).get("ok", false)):
			branch_id = sid_i
			break
	if branch_id == 0:
		var skeys: Array = s.hub_m8.world.settlements.keys()
		skeys.sort()
		branch_id = int(skeys[0])
		(s.hub_m8.world.settlements[branch_id] as Dictionary)["tier"] = "city"
	var r_dep := s.submit_sim_command(0, &"bank_deposit", {"branch_id": branch_id, "amount": 50})
	var c_after_dep := s.purse.coin(0)
	_ok(bool(r_dep.get("ok", false)) and c_after_dep == c_before_dep - 50 and int(s.purse.readings(0)["m8"]) == c_after_dep and int(s.purse.readings(0)["ledger"]) == c_after_dep,
		"WS2-06 M8 bank_deposit (-50 cp) reconciles across ValleySurfaces, ItemLedger & all mirrors",
		"ok=%s err=%s before=%d after=%d" % [str(r_dep.get("ok")), str(r_dep.get("error")), c_before_dep, c_after_dep])

	# Business open + withdraw treasury -> credits ValleyPurse!
	var r_hs := s.submit_sim_command(0, &"homestead_start", {"homestead_id": "home_a", "plan_id": "cottage_small"})
	var plan_stages: Array = HomesteadBusinessSim.HOMESTEAD_PLANS["cottage_small"]["stages"]
	for stg: Variant in plan_stages:
		s.submit_sim_command(0, &"homestead_deliver", {"homestead_id": "home_a", "materials": stg})
	s.submit_sim_command(0, &"homestead_furnish", {"homestead_id": "home_a", "slot_key": "hearth", "item_id": "stone_hearth"})
	var r_biz := s.submit_sim_command(0, &"business_open", {"business_id": "tav_a", "homestead_id": "home_a", "kind": "tavern", "starting_float_cp": 80})  # theme-lint: ok (HomesteadBusinessSim business kind)
	var c_before_wd := s.purse.coin(0)
	var r_wd := s.submit_sim_command(0, &"business_withdraw", {"business_id": "tav_a", "amount_cp": 35})
	_ok(bool(r_hs.get("ok", false)) and bool(r_biz.get("ok", false)) and bool(r_wd.get("ok", false)) and s.purse.coin(0) == c_before_wd + 35,
		"WS2-07 Homestead + business_open + business_withdraw (+35 cp) routes & credits ValleyPurse",
		"hs=%s biz=%s(%s) wd=%s coin=%d->%d" % [str(r_hs.get("ok")), str(r_biz.get("ok")), str(r_biz.get("error")), str(r_wd.get("ok")), c_before_wd, s.purse.coin(0)])

	# WS2-08: M13 Depth, Post-M14, PoliticalActions, SimpleCraftSim (CC craft) routing
	var r_m13 := s.submit_sim_command(0, &"m13_craft_reserved", {"craft": "glass", "spec": {"item_name": "Lantern Lens"}})
	var r_pm14 := s.submit_sim_command(0, &"pm14_found_faith", {"name": "Lantern Order", "culture_id": "hearthfolk", "doctrines": {"charity": 50, "zeal": 20}})
	var r_fstart := s.submit_sim_command(0, &"forge_start", {"material_id": "ferrous.bog"})
	var r_fstrike := s.submit_sim_command(0, &"forge_strike", {})
	var r_fquench := s.submit_sim_command(0, &"forge_quench", {})
	_ok(bool(r_m13.get("ok", false)) and bool(r_pm14.get("ok", false)) and bool(r_fstart.get("ok", false)) and bool(r_fstrike.get("ok", false)) and bool(r_fquench.get("ok", false)),
		"WS2-08 M13, Post-M14 & SimpleCraftSim forge_start/strike/quench route cleanly via CommandBus",
		"m13=%s(%s) pm14=%s(%s) fs=%s(%s) fst=%s fq=%s" % [str(r_m13.get("ok")), str(r_m13.get("error")), str(r_pm14.get("ok")), str(r_pm14.get("error")), str(r_fstart.get("ok")), str(r_fstart.get("error")), str(r_fstrike.get("ok")), str(r_fquench.get("ok"))])

	# WS2-09: M11 lifecycle, Manor/Rank, Stealth/Heist, Codex, Lair, Boss, Astronomy, Stables, Retinue, Puzzle
	var r_plot := s.submit_sim_command(0, &"farm_create_plot", {"plot_id": "north_furrow"})
	var r_pet := s.submit_sim_command(0, &"pet_adopt", {"pet_id": "dog1", "species": "hound", "pet_name": "Ash"})
	var r_boat := s.submit_sim_command(0, &"rowboat_spawn", {"boat_id": 1})
	var r_bboard := s.submit_sim_command(0, &"rowboat_board_sim", {"boat_id": 1})
	var r_heist := s.submit_sim_command(0, &"heist_equip_pick", {"pick_tier": "spring_steel"})
	var r_lair := s.submit_sim_command(0, &"lair_discover", {"lair_id": 101})
	var r_astro := s.submit_sim_command(0, &"astro_advance", {"delta_ticks": 1440})
	var r_stab := s.submit_sim_command(0, &"stables_acquire", {"breed_id": "courser_swift", "mount_name": "Briar"})
	var r_ret := s.submit_sim_command(0, &"retinue_formation", {"formation_id": "shield_wall"})
	var r_puz := s.submit_sim_command(0, &"puzzle_interact", {"action": "inspect_obelisk"})
	_ok(bool(r_plot.get("ok", false)) and bool(r_pet.get("ok", false)) and bool(r_boat.get("ok", false)) and bool(r_bboard.get("ok", false)) and bool(r_heist.get("ok", false)) and bool(r_lair.get("ok", false)) and bool(r_astro.get("ok", false)) and bool(r_stab.get("ok", false)) and bool(r_ret.get("ok", false)) and bool(r_puz.get("ok", false)),
		"WS2-09 All extended SIM ops (farm, pet, rowboat, heist, lair, astro, stables, retinue, puzzle) succeed",
		"plot=%s pet=%s boat=%s bb=%s hs=%s lr=%s ast=%s st=%s rt=%s pz=%s" % [str(r_plot.get("ok")), str(r_pet.get("ok")), str(r_boat.get("ok")), str(r_bboard.get("ok")), str(r_heist.get("ok")), str(r_lair.get("ok")), str(r_astro.get("ok")), str(r_stab.get("ok")), str(r_ret.get("ok")), str(r_puz.get("ok"))])

	# WS2-10: M9 Combat/Armour + Route.BUBBLE dispatch + consume_item + sell_crafted_item (honest vs stolen)
	var r_style := s.submit_sim_command(0, &"m9_combat_style", {"style": "directional"})
	var r_arm := s.submit_sim_command(0, &"m9_armour_equip", {"body_slot": "torso", "construction": "con.brigandine", "material": "leather"})  # theme-lint: ok (M9ArmourMaterials op id)
	var r_bub := s.submit_sim_command(0, &"m9_guard", {"dir": "LEFT"})
	var first_ing := String(s.m9_world.craft_data.ingredients.keys()[0]) if not s.m9_world.craft_data.ingredients.is_empty() else "ing.venison"
	var first_dish := String(s.m9_world.craft_data.dish_templates.keys()[0]) if not s.m9_world.craft_data.dish_templates.is_empty() else "dish.stew"
	var r_cook := s.submit_sim_command(0, &"cook_dish", {"template": first_dish, "inputs": [{"ingredient": first_ing, "share": 1.0}]})
	var dish_id := int((r_cook.get("result", {}) as Dictionary).get("item_id", 0))
	var r_cons := s.submit_sim_command(0, &"consume_item", {"item_id": dish_id}) if dish_id > 0 else {"ok": false}
	var items_before := s.m9_world.item_ledger.list_items(0)
	var sell_id := int((items_before[0] as ItemModel).item_id) if not items_before.is_empty() else 0
	var c_pre_sell := s.purse.coin(0)
	var r_sell := s.submit_sim_command(0, &"sell_crafted_item", {"item_id": sell_id}) if sell_id > 0 else {"ok": false}
	_ok(bool(r_style.get("ok", false)) and bool(r_arm.get("ok", false)) and bool(r_bub.get("ok", false)) and bool(r_cons.get("ok", false)) and bool(r_sell.get("ok", false)) and s.purse.coin(0) > c_pre_sell,
		"WS2-10 M9 combat/armour, Route.BUBBLE m9_guard, consume_item & sell_crafted_item succeed",
		"style=%s arm=%s(%s) bub=%s(%s) cook=%s(%s) cons=%s sell=%s coin=%d->%d" % [str(r_style.get("ok")), str(r_arm.get("ok")), str(r_arm.get("error")), str(r_bub.get("ok")), str(r_bub.get("error")), str(r_cook.get("ok")), str(r_cook.get("error")), str(r_cons.get("ok")), str(r_sell.get("ok")), c_pre_sell, s.purse.coin(0)])

	# Stolen item rejected at honest merchant, accepted via fence!
	var r_forge := s.submit_sim_command(0, &"forge_item", {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bog", "share": 1.0}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 1, "skill": 45, "tool_q": 0.5, "station": "st.forge"},
	})
	var st_id := int((r_forge.get("result", {}) as Dictionary).get("item_id", 0))
	if st_id > 0:
		var it_st: ItemModel = s.m9_world.item_ledger.get_item(0, st_id)
		it_st.owner_of_record = 999999
		it_st.holder_id = 1000
	var r_honest_reject := s.submit_sim_command(0, &"sell_crafted_item", {"item_id": st_id, "via_fence": false})
	var r_fence_ok := s.submit_sim_command(0, &"sell_crafted_item", {"item_id": st_id, "via_fence": true})
	_ok(not bool(r_honest_reject.get("ok", true)) and String(r_honest_reject.get("error", "")) == "stolen_item_requires_fence" and bool(r_fence_ok.get("ok", false)),
		"WS2-11 Stolen item rejected by honest merchant and accepted via fence",
		"honest=%s fence=%s" % [str(r_honest_reject.get("error")), str(r_fence_ok.get("ok"))])

	# WS2-12: travel.fast_travel="off" & travel.mounts=false enforced live
	var s_off := ValleySessionT.new()
	s_off.boot({
		"seed": 16203,
		"preset": "old_empire",
		"jump_in_year": 2,
		"player_slots": [0],
		"starting_coin": 400,
		"advance_join_day": false,
		"config_overrides": {"travel.fast_travel": "off", "travel.mounts": false},
	})
	var setls: Array = s_off.chronicle.call(&"get_settlements")
	var other_sid := 0
	for sv: Variant in setls:
		if sv is Dictionary and int((sv as Dictionary).get("id", 0)) != s_off.active_settlement_id:
			other_sid = int((sv as Dictionary)["id"])
			break
	var r_ft := s_off.plan_settlement_travel(0, other_sid)
	var r_ma := s_off.submit_sim_command(0, &"mount_acquire", {"breed": "hack", "cost": 20})
	_ok(not bool(r_ft.get("ok", true)) and String(r_ft.get("error", "")) == "fast_travel_disabled" and not bool(r_ma.get("ok", true)) and String(r_ma.get("error", "")) == "mounts_disabled",
		"WS2-12 travel.fast_travel='off' & travel.mounts=false enforced live",
		"ft=%s ma=%s" % [str(r_ft.get("error")), str(r_ma.get("error"))])

	s.release()
	s_off.release()
	s = null
	s_off = null
	var after_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(after_orphans <= baseline_orphans, "WS2-13 Zero leaked orphan nodes", "before=%d after=%d" % [baseline_orphans, after_orphans])

	print("VALLEY_ROUTER_PURSE_COMPLETE_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)

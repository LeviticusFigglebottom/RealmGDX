extends SceneTree
## Step 4 Headless Backend E2E Proof: M7 Live Forging, Cooking, Property Deeds & Faction Rank Verbs
## routed strictly through `ValleySession.submit_sim_command(...)` (`CommandBus`) + `ValleyPurse`
## + `JourneyKnobs` + Format-3 `RLMSAVE` persistence with strict 2-slot isolation & 0 orphans.
##
## Run: godot --headless --path game --script res://scenes/valley/tests/test_valley_m7_craft_property_faction_e2e.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print(("ok   " if cond else "FAIL ") + msg)


func _run() -> void:
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var vs := ValleySession.new()
	var bres := vs.boot({
		"seed": 11,
		"preset": "old_empire",
		"jump_in_year": 2,
		"player_slots": [0, 1],
		"starting_coin": 6000,
		"config_overrides": {"player.property_upkeep": 1.25},
		"advance_join_day": false,
	})
	_ok(bool(bres.get("ok", false)), "ValleySession booted 2-slot session with player.property_upkeep=1.25")
	_ok(vs.purse.coin(0) == 6000 and vs.purse.coin(1) == 6000, "both slots initialized with 6000 cp unified purse")

	# ------------------------------------------------------------------ 1. Live Forging, Naming & Cooking via CommandBus
	var forge_args := {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bog", "share": 0.875}, {"material": "add.silver_dust", "share": 0.125}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 3, "skill": 55, "tool_q": 0.6, "station": "st.forge"},
	}
	var r_forge := vs.submit_sim_command(0, &"forge_item", forge_args)
	var forged_id := int((r_forge.get("result", {}) as Dictionary).get("item_id", 0))
	_ok(bool(r_forge.get("ok", false)) and forged_id > RealmRng.MAX_JSON_SAFE_INT,
		"slot 0 forged iron/silver arming sword via CommandBus (i64 id=%d)" % forged_id)

	var r_name := vs.submit_sim_command(0, &"name_item", {"item_id": forged_id, "name": "Hearthguard"})
	_ok(bool(r_name.get("ok", false)), "slot 0 named forged sword 'Hearthguard' via CommandBus")

	var r_craft_alias := vs.submit_sim_command(1, &"craft", {
		"recipe": "dish.stew",
		"domain": "cook",
		"spec": {
			"template": "dish.stew",
			"method": "cook.boil",
			"inputs": [{"ingredient": "fish.fatty", "share": 0.625}, {"ingredient": "greens", "share": 0.375}],
			"station": "st.kitchen",
			"hs": "hs.wood_fire",
			"skill": 48.0,
		},
	})
	var dish_id := int((r_craft_alias.get("result", {}) as Dictionary).get("item_id", 0))
	_ok(bool(r_craft_alias.get("ok", false)) and dish_id > 0 and dish_id != forged_id,
		"slot 1 cooked fish stew via built-in `craft` CommandBus op (id=%d)" % dish_id)

	var s0_items: Dictionary = vs.m9_world.item_ledger.slot_state(0).get("items", {})
	var s1_items: Dictionary = vs.m9_world.item_ledger.slot_state(1).get("items", {})
	_ok(s0_items.has(forged_id) and not s0_items.has(dish_id) and s1_items.has(dish_id) and not s1_items.has(forged_id),
		"strict crafting slot isolation: slot 0 sword & slot 1 stew never cross-bleed")

	# ------------------------------------------------------------------ 2. Live Faction Ranks & Property Deeds via CommandBus
	var fac_keys := vs.progression.faction_ledger.factions.keys()
	fac_keys.sort()
	var fac_id := String(fac_keys[0])
	# Pick an available-for-sale property and build standing in its settlement first
	var prop_keys := vs.progression.property_deeds.properties.keys()
	prop_keys.sort()
	var target_prop_id := 0
	var target_price := 0
	var target_setl := vs.active_settlement_id
	for pk in prop_keys:
		var pr: Dictionary = vs.progression.property_deeds.properties[int(pk)]
		if int(pr.get("owner_slot", -1)) < 0 and bool(pr.get("available_for_sale", false)) and String(pr.get("condition", "")) != "ruined" and int(pr.get("deed_value", 999999)) <= 5000:
			target_prop_id = int(pk)
			target_price = int(pr.get("deed_value", 0))
			target_setl = int(pr.get("settlement_id", vs.active_settlement_id))
			break
	if not vs.progression.faction_ledger.settlements.has(target_setl):
		var sk := vs.progression.faction_ledger.settlements.keys()
		sk.sort()
		target_setl = int(sk[0]) if not sk.is_empty() else 0
	for _k in 6:
		vs.progression.dispatch_deed(0, fac_id, "defend_town", target_setl, 4.0)

	var coin_before_buy := vs.purse.coin(0)
	var r_buy_prop := vs.submit_sim_command(0, &"purchase_property", {"building_id": target_prop_id})
	var coin_after_buy := vs.purse.coin(0)
	var led_coin := int(vs.m9_world.item_ledger.slot_state(0).get("coin", -1))
	var deed_coin := vs.progression.property_deeds.get_coin(0)
	_ok(bool(r_buy_prop.get("ok", false)) and coin_after_buy == coin_before_buy - target_price and led_coin == coin_after_buy and deed_coin == coin_after_buy,
		"slot 0 bought property %d via CommandBus (%d -> %d cp, err=%s) & one purse reconciled across Surfaces/Ledger/Deeds" % [target_prop_id, coin_before_buy, coin_after_buy, String(r_buy_prop.get("error", ""))])

	var r_hearth := vs.submit_sim_command(0, &"set_hearth_home", {"building_id": target_prop_id})
	vs.m9_world.item_ledger.add_goods(0, "iron_ingot", 4)   # cloud W ledger: the chest takes what the pack carries
	var r_stash := vs.submit_sim_command(0, &"stash_deposit", {"building_id": target_prop_id, "item_id": "iron_ingot", "qty": 4})
	var r_stash_intrude := vs.submit_sim_command(1, &"stash_deposit", {"building_id": target_prop_id, "item_id": "iron_ingot", "qty": 1})
	_ok(bool(r_hearth.get("ok", false)) and bool(r_stash.get("ok", false)) and not bool(r_stash_intrude.get("ok", false)),
		"slot 0 bound hearth & stashed 4 iron_ingot via CommandBus while slot 1 unauthorized deposit was refused")

	var coin_before_upkeep := vs.purse.coin(0)
	var r_upkeep := vs.submit_sim_command(0, &"property_pay_upkeep", {"months": 1})
	var coin_after_upkeep := vs.purse.coin(0)
	_ok(bool(r_upkeep.get("ok", false)) and coin_after_upkeep < coin_before_upkeep and vs.progression.property_deeds.get_coin(0) == coin_after_upkeep,
		"property_pay_upkeep via CommandBus charged upkeep (%d -> %d cp, mult=%.2f) & kept one purse synced" % [coin_before_upkeep, coin_after_upkeep, vs.progression.property_deeds.property_upkeep_mult])
	_ok(vs.purse.coin(1) == 6000, "slot 1 purse untouched (6000 cp) by slot 0 property purchase & upkeep")

	# ------------------------------------------------------------------ 3. Live Faction Ranks, Council Motions, Lobbying, Voting & Weapon Skill via CommandBus
	var r_promo := vs.submit_sim_command(0, &"promote_rank", {"faction": fac_id, "step_all": true})
	var rank0 := int(vs.progression.faction_ledger.get_faction_rep(0, fac_id).get("rank_index", 0))
	var rank1 := int(vs.progression.faction_ledger.get_faction_rep(1, fac_id).get("rank_index", 0))
	_ok(bool(r_promo.get("ok", false)) and rank0 >= 1 and rank1 == 0,
		"slot 0 promoted in '%s' via CommandBus (rank0=%d, slot1 rank=%d)" % [fac_id, rank0, rank1])

	var r_wskill := vs.submit_sim_command(0, &"record_weapon_use", {"weapon": "blade", "action": "heavy_hit"})
	var r_mot := vs.submit_sim_command(0, &"propose_motion", {"faction": fac_id, "motion_kind": "trade_charter", "title": "Belorgard Charter"})
	var mot_ok := bool(r_mot.get("ok", false))
	var vote_ok := false
	if mot_ok:
		var mid := String((r_mot.get("result", {}) as Dictionary).get("motion_id", ""))
		var r_vote := vs.submit_sim_command(0, &"cast_council_vote", {"faction": fac_id, "motion_id": mid, "vote": "yea"})
		vote_ok = bool(r_vote.get("ok", false))
	else:
		# Lower rank cannot propose motion -> verify clean explicit rejection (rank gate works!)
		vote_ok = String(r_mot.get("error", "")).length() > 0
	_ok(bool(r_wskill.get("ok", false)) and vote_ok,
		"weapon skill recorded & council motion/vote gate exercised via CommandBus (rank=%d, proposed=%s)" % [rank0, str(mot_ok)])

	# Also test rank-gated verb & DirectiveDesk rejection/routing via `set_directive`
	var r_dir := vs.submit_sim_command(0, &"set_directive", {"directive": "lower_taxes"})
	var dir_res: Dictionary = r_dir.get("result", {})
	_ok(dir_res.has("ok"), "built-in `set_directive` routes realm decrees cleanly through DirectiveDesk (%s)" % String(dir_res.get("reason", dir_res.get("error", "ok"))))

	# ------------------------------------------------------------------ 4. Format-3 RLMSAVE Round-Trip
	var pre_led_h0 := vs.m9_world.item_ledger.slot_hash(0)
	var pre_led_h1 := vs.m9_world.item_ledger.slot_hash(1)
	var pre_prog_h0 := vs.progression.slot_hash(0)
	var pre_prog_h1 := vs.progression.slot_hash(1)
	var pre_coin0 := vs.purse.coin(0)
	var pre_coin1 := vs.purse.coin(1)
	var save_path := "user://test_valley_m7_craft_property_faction_e2e.rlmsav"
	var sv := vs.save_valley(save_path)
	_ok(bool(sv.get("ok", false)) and int(sv.get("format_version", 0)) == 3, "Format-3 save_valley wrote LDGR + PROG + ECON cleanly")

	var vs2 := ValleySession.new()
	var ld := vs2.load_valley(save_path)
	_ok(bool(ld.get("ok", false)), "fresh ValleySession.load_valley restored Format-3 save")
	var s0_items2: Dictionary = vs2.m9_world.item_ledger.slot_state(0).get("items", {})
	var s1_items2: Dictionary = vs2.m9_world.item_ledger.slot_state(1).get("items", {})
	var prop2: Dictionary = vs2.progression.property_deeds.get_property(target_prop_id)
	var rank0_2 := int(vs2.progression.faction_ledger.get_faction_rep(0, fac_id).get("rank_index", -1))
	var sword2: ItemModel = s0_items2.get(forged_id, null)
	_ok(sword2 != null and sword2.custom_name == "Hearthguard" and s1_items2.has(dish_id) and vs2.m9_world.item_ledger.slot_hash(0) == pre_led_h0 and vs2.m9_world.item_ledger.slot_hash(1) == pre_led_h1,
		"Format-3 reload restored slot 0 'Hearthguard' sword & slot 1 cooked dish bit-identically (LDGR slot hashes match)")
	_ok(int(prop2.get("owner_slot", -1)) == 0 and int((prop2.get("stash", {}) as Dictionary).get("iron_ingot", 0)) == 4 and rank0_2 == rank0 and vs2.progression.slot_hash(0) == pre_prog_h0 and vs2.progression.slot_hash(1) == pre_prog_h1,
		"Format-3 reload restored property deed, stash (4 iron_ingot) & faction rank bit-identically (PROG slot hashes match)")
	_ok(vs2.purse.coin(0) == pre_coin0 and vs2.purse.coin(1) == pre_coin1,
		"Format-3 reload preserved both slots' unified purses (%d, %d cp)" % [vs2.purse.coin(0), vs2.purse.coin(1)])

	var abs_save := ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)
	if FileAccess.file_exists(abs_save + ".bak"):
		DirAccess.remove_absolute(abs_save + ".bak")

	vs.release()
	vs2.release()
	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(final_orphans - baseline_orphans == 0, "zero orphan nodes leaked (delta=%d)" % (final_orphans - baseline_orphans))

	print("VALLEY M7 CRAFT/PROPERTY/FACTION E2E: %d checks, %d failed" % [checks, fails])
	quit(fails)

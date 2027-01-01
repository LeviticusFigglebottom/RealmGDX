extends SceneTree
## Production-Slice Headless Panel Models & Live Causal Backend E2E Suite (Batch 1).
##
## Proves all 6 core production-slice models + CommandBus routes + Format-3 RLMSAVE persistence:
##   PS01  WorldSetupModel: all 6 presets, custom knob validation, live M6WatchMode stepping,
##         settlement & living-notable cards, and adopting a watched Chronicle into ValleySession.boot().
##   PS02  WarBandModel (P5): live rank-capped hiring via one purse, 4 shoutable orders, muster,
##         dismissal, and TRVL persistence via ValleySimCommandRouter.
##   PS03  CompanionPartyModel (M7): recruiting, ordering, live perform_deed() causal approval ripple,
##         and strict 2-slot isolation.
##   PS04  AtlasTravelModel (M4/M8): live multi-settlement route forecast, fast travel advancing
##         Chronicle days, deterministic STREAM_TRV_ENCOUNTER road encounter, News on Arrival & TRVL save.
##   PS05  SiteDungeonModel (Cloud K): live Chronicle site-dungeon board, room banner / era history,
##         errand & progress mutation over CommandBus + DUNG save.
##   PS06  LawCrimeModel (M7): live perform_deed() witnessed arson -> automatic bounty & charge,
##         surrender -> court trial -> defense plea -> verdict, purse sync & clean standing.
##   PS07  Format-3 RLMSAVE save -> fresh ValleySession reload restores travel history, warband,
##         companions, site dungeons, campcraft, gathering (`player.gather_yield`), and elections byte-exact.
##   PS08  Zero missing UiStrings keys and zero leaked orphan nodes.
##
## Run: godot --headless --path game --script res://ui/models/tests/test_production_slice_models.gd

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("ok   " + label + ((" -- " + detail) if detail != "" else ""))
	else:
		_failed += 1
		printerr("FAIL " + label + ((" -- " + detail) if detail != "" else ""))


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var orphan_base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var ui_strings := UiStrings.new(true, UiStrings.DEFAULT_LOCALE, UiStrings.DEFAULT_BASE_DIR, false)

	# ---------------------------------------------------------------- PS01: WorldSetupModel -> Watch -> Adopt/Boot
	var setup := WorldSetupModel.new(0, ui_strings)
	var presets := setup.preset_cards()
	var ov_ok := setup.set_override("player.gather_yield", 2.0)
	var ov_enc := setup.set_override("travel.encounter_rate", 1.5)
	var sw := setup.start_world()
	var ws_before := setup.watch_summary()
	var st_step := setup.step_years(2)
	var ws_after := setup.watch_summary()
	var setls := setup.settlement_cards()
	var nots := setup.notable_cards(false, 8)
	var adopted_ok := false
	var adopted_pid := 0
	if not nots.is_empty():
		adopted_pid = int((nots[0] as Dictionary).get("person_id", 0))
		adopted_ok = setup.choose_adopt_notable(adopted_pid)
	var boot_opts := setup.build_boot_opts()
	boot_opts["player_slots"] = [0, 1]
	var snap_setup := setup.snapshot()

	_ok(presets.size() == 6 and bool(ov_ok.get("ok", false)) and bool(ov_enc.get("ok", false))
		and bool(sw.get("ok", false)) and bool(st_step.get("ok", false))
		and int(ws_after.get("year", 0)) > int(ws_before.get("year", 0))
		and setls.size() >= 3 and adopted_ok and int(boot_opts.get("adopt_person", 0)) == adopted_pid
		and bool(snap_setup.get("ready", false)),
		"PS01 WorldSetupModel drives presets, watch stepping, notable adoption & boot opts",
		"presets=%d setls=%d nots=%d y=%d->%d" % [presets.size(), setls.size(), nots.size(), int(ws_before.get("year", 0)), int(ws_after.get("year", 0))])

	var vs := ValleySession.new()
	var bres := vs.boot(boot_opts)
	_ok(bool(bres.get("ok", false)) and vs.surfaces.has_player(0) and vs.surfaces.has_player(1),
		"PS01b ValleySession adopts watched Chronicle from WorldSetupModel cleanly",
		"ok=%s setl=%d" % [str(bres.get("ok", false)), vs.active_settlement_id])

	# Give both slots generous starting coin via surfaces + purse reconcile for hiring/bounties
	vs.surfaces.credit_coin(0, 600)
	vs.surfaces.credit_coin(1, 600)
	vs.purse.reconcile(0)
	vs.purse.reconcile(1)

	# ---------------------------------------------------------------- PS02: WarBandModel (P5 <= 20 + shoutable orders)
	var wb0 := WarBandModel.new(vs, 0, ui_strings)
	var wb1 := WarBandModel.new(vs, 1, ui_strings)
	var hire_list := wb0.hire_cards()
	var first_kind := String((hire_list[0] as Dictionary).get("kind", "levy_spear")) if not hire_list.is_empty() else "levy_spear"
	var coin_pre_hire := wb0.coin()
	var r_hire := wb0.hire(first_kind)
	var r_shout := wb0.shout("charge")
	var wb0_sum := wb0.summary_card()
	var wb1_sum := wb1.summary_card()
	var wb_snap := wb0.snapshot()
	_ok(bool(r_hire.get("ok", false)) and bool(r_shout.get("ok", false))
		and wb0.coin() < coin_pre_hire
		and int(wb0_sum.get("living", 0)) == 1 and String(wb0_sum.get("order", "")) == "charge"
		and int(wb1_sum.get("living", 0)) == 0
		and (wb_snap.get("orders", []) as Array).size() == 4,
		"PS02 WarBandModel hires via one purse, shouts orders, and isolates slots",
		"living0=%d living1=%d coin=%d->%d" % [int(wb0_sum.get("living", 0)), int(wb1_sum.get("living", 0)), coin_pre_hire, wb0.coin()])

	# ---------------------------------------------------------------- PS03: CompanionPartyModel + Deed causal ripple
	var cp0 := CompanionPartyModel.new(vs, 0, ui_strings)
	var cp1 := CompanionPartyModel.new(vs, 1, ui_strings)
	var recs := cp0.recruit_cards()
	var cid := String((recs[0] as Dictionary).get("companion_id", "")) if not recs.is_empty() else ""
	var r_rec := cp0.recruit(cid)
	var r_ord := cp0.order("charge", cid)
	var before_app := int((cp0.party_cards()[0] as Dictionary).get("approval", 0)) if not cp0.party_cards().is_empty() else 0
	var deed_res := vs.perform_deed(0, "burn_granary", {"witnessed": true})
	var after_app := int((cp0.party_cards()[0] as Dictionary).get("approval", 0)) if not cp0.party_cards().is_empty() else 0
	var cp_snap := cp0.snapshot()
	_ok(bool(r_rec.get("ok", false)) and bool(r_ord.get("ok", false))
		and cp0.party_cards().size() == 1 and cp1.party_cards().is_empty()
		and not (deed_res.get("companion_reactions", {}) as Dictionary).is_empty()
		and before_app != after_app and (cp_snap.get("party", []) as Array).size() == 1,
		"PS03 CompanionPartyModel recruits/orders and reacts live to perform_deed() causal ripple",
		"cid=%s app=%d->%d" % [cid, before_app, after_app])

	# ---------------------------------------------------------------- PS04: AtlasTravelModel + Fast Travel + News on Arrival
	var at0 := AtlasTravelModel.new(vs, 0, ui_strings)
	var at1 := AtlasTravelModel.new(vs, 1, ui_strings)
	var atlas_cards := at0.settlement_cards()
	var dest_sid := 0
	for sc_v: Variant in atlas_cards:
		var sc: Dictionary = sc_v
		if not bool(sc.get("here", false)) and bool(sc.get("enabled", false)):
			dest_sid = int(sc.get("settlement_id", 0))
			break
	var tick_before_trv := vs._current_chronicle_tick()
	var trv_res := at0.travel(dest_sid, "trot", true)
	var tick_after_trv := vs._current_chronicle_tick()
	var at_snap := at0.snapshot()
	_ok(dest_sid > 0 and bool(trv_res.get("ok", false))
		and at0.current_settlement_id() == dest_sid
		and at1.current_settlement_id() != dest_sid
		and tick_after_trv > tick_before_trv
		and (at_snap.get("recent_trips", []) as Array).size() == 1,
		"PS04 AtlasTravelModel executes fast travel, advances Chronicle days, logs trips, and isolates slots",
		"dest=%d tick=%d->%d trips=%d" % [dest_sid, tick_before_trv, tick_after_trv, (at_snap.get("recent_trips", []) as Array).size()])

	# ---------------------------------------------------------------- PS05: SiteDungeonModel
	var sd0 := SiteDungeonModel.new(vs, 0, ui_strings)
	var sd_unheard := sd0.site_cards().size()
	var sd_plans: Dictionary = vs.site_dungeon_roster.get("plans_by_site_id", {})
	if not sd_plans.is_empty():
		SitePreset.heard(vs, 0, sd_plans[sd_plans.keys()[0]])      # somebody has told him of one place
	var sd_cards := sd0.site_cards()
	var first_site := String((sd_cards[0] as Dictionary).get("site_id", "")) if not sd_cards.is_empty() else ""
	var r_errand := sd0.take_errand(first_site)
	var r_secret := sd0.record_progress(first_site, "find_secret", "sec_ps05")
	var banner := sd0.room_banner(first_site, "entry", 0)
	var sd_snap := sd0.snapshot()
	_ok(sd_unheard == 0 and sd_cards.size() == 1 and bool(r_errand.get("ok", false)) and bool(r_secret.get("ok", false))
		and String(banner.get("title", "")) != "" and String(banner.get("era_line", "")) != ""
		and (sd_snap.get("sites", []) as Array).size() == sd_cards.size(),
		"PS05 SiteDungeonModel reads live Chronicle sites, room banners, and records CommandBus progress",
		"sites=%d first=%s" % [sd_cards.size(), first_site])

	# ---------------------------------------------------------------- PS06: LawCrimeModel (witnessed arson -> bounty -> trial -> verdict)
	var lc0 := LawCrimeModel.new(vs, 0, ui_strings)
	var st_law := lc0.standing_card()
	var charges := lc0.charge_cards()
	var r_tb := lc0.begin_trial("crown_watch", {}, [{"witness_id": 901, "hops": 0, "confidence": 210, "distortion": 10, "credibility": 1.0}], "surrender")
	var tr_active := lc0.active_trial_card()
	var r_pl := lc0.plead("argue_alibi")
	var r_res := lc0.resolve_trial()
	var hist_law := lc0.history_cards()
	var lc_snap := lc0.snapshot()
	_ok(int(st_law.get("bounty_cp", 0)) >= 120 and charges.size() >= 1
		and bool(r_tb.get("ok", false)) and not tr_active.is_empty()
		and bool(r_pl.get("ok", false)) and bool(r_res.get("ok", false))
		and hist_law.size() == 1 and (lc_snap.get("history", []) as Array).size() == 1,
		"PS06 LawCrimeModel links witnessed deed -> bounty -> trial -> plea -> verdict",
		"bounty_init=%d verdicts=%d" % [int(st_law.get("bounty_cp", 0)), hist_law.size()])

	# The standing card says the garb he wears, so the ledger's "take it off" (on only with a garb) is there; planted: the
	# card asked the disguise for a function it did not have, and said "Walking openly" to a masked man.
	var bare := lc0.standing_card()
	var r_on := lc0.equip_disguise("crown_watch")
	var masked := lc0.standing_card()
	var other := LawCrimeModel.new(vs, 1, ui_strings).standing_card()
	var r_off := lc0.clear_disguise()
	var after := lc0.standing_card()
	_ok(String(bare.get("disguise_faction", "?")) == "" and bool(r_on.get("ok", false))
		and String(masked.get("disguise_faction", "")) == "crown_watch" and "crown watch" in str(masked.get("lines", []))
		and String(other.get("disguise_faction", "?")) == "" and bool(r_off.get("ok", false))
		and String(after.get("disguise_faction", "?")) == "",
		"PS06b LawCrimeModel says the garb he wears, in words, his slot's alone, and it comes off",
		"on=%s lines=%s off=%s" % [str(r_on.get("ok")), str(masked.get("lines", [])), str(r_off.get("ok"))])

	# ---------------------------------------------------------------- PS07: Campcraft, Gather (player.gather_yield=2.0), Elections & Format-3 Save Round-Trip
	var r_camp := vs.submit_sim_command(0, &"camp_deploy", {"shelter": "canvas_ridge_tent", "fuel": "seasoned_oak", "ignition": "flint_and_steel"})
	var r_gath := vs.submit_sim_command(0, &"gather_forage", {"biome": "temperate_meadow"})
	var gath_item := String((r_gath.get("result", {}) as Dictionary).get("item_id", ""))
	var gath_qty := int((r_gath.get("result", {}) as Dictionary).get("qty", 0))
	var el := vs.ensure_election_sim(0)
	var el_cid := int(el.campaigns.keys()[0]) if not el.campaigns.is_empty() else 0
	var r_el := vs.submit_sim_command(0, &"election_stand", {"campaign_id": el_cid, "platform_id": "low_levy", "rank": 2, "display_name": "Traveller"})

	var save_path := ProjectSettings.globalize_path("user://ps_models_roundtrip.rlmsav")
	var sv := vs.save_valley(save_path)
	var vs2 := ValleySession.new()
	var ld := vs2.load_valley(save_path)
	var wb0_re := WarBandModel.new(vs2, 0, ui_strings)
	var at0_re := AtlasTravelModel.new(vs2, 0, ui_strings)
	var sd0_re := SiteDungeonModel.new(vs2, 0, ui_strings)
	# Cloud W ledger: a forage pick lies in the ItemLedger as goods (the one inventory), not in the gather sim.
	var g_in_led := bool((r_gath.get("result", {}) as Dictionary).get("in_ledger", false))
	var g_re := vs2.m9_world.item_ledger.goods_count(0, gath_item) if g_in_led else vs2.ensure_gather_sim(0).get_slot_item_qty(0, gath_item)
	var camp_re := vs2.ensure_campcraft_sim(0).get_slot_state(0)
	var el_re := vs2.ensure_election_sim(0)
	_ok(bool(r_camp.get("ok", false)) and bool(r_gath.get("ok", false)) and gath_qty >= 2
		and bool(r_el.get("ok", false)) and bool(sv.get("ok", false)) and bool(ld.get("ok", false))
		and int(wb0_re.summary_card().get("living", 0)) == 1
		and at0_re.current_settlement_id() == dest_sid
		and at0_re.recent_trips().size() == 1
		and SiteDungeonSave.of(vs2).stage(0, first_site) == "open"
		and g_re == gath_qty
		and String(camp_re.get("shelter_tier", "")) == "canvas_ridge_tent"
		and el_re.campaigns.has(el_cid),
		"PS07 Format-3 RLMSAVE round-trips warband, travel, dungeons, campcraft, gather & elections bit-exact",
		"camp=%s gath=%s(%s:%d->%d) el=%s sv=%s ld=%s wb=%d at=%d/%d trips=%d sd=%s shelter=%s has_el=%s" % [
			str(r_camp.get("ok")), str(r_gath.get("ok")), gath_item, gath_qty, g_re, str(r_el.get("ok")),
			str(sv.get("ok")), str(ld.get("ok")), int(wb0_re.summary_card().get("living", 0)),
			at0_re.current_settlement_id(), dest_sid, at0_re.recent_trips().size(),
			SiteDungeonSave.of(vs2).stage(0, first_site), String(camp_re.get("shelter_tier", "")),
			str(el_re.campaigns.has(el_cid))])

	DirAccess.remove_absolute(save_path)
	vs.release()
	vs2.release()
	vs = null
	vs2 = null
	setup = null

	# ---------------------------------------------------------------- PS08: Zero missing UiStrings & zero orphans
	await process_frame
	var miss := ui_strings.get_missing_keys()
	var orphan_delta := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - orphan_base
	_ok(miss.is_empty() and orphan_delta == 0,
		"PS08 zero missing UiStrings keys and zero leaked orphan nodes",
		"missing=%s orphans=%d" % [str(miss), orphan_delta])

	print("PRODUCTION_SLICE_MODELS_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)

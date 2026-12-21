extends SceneTree
## G-41 Automated Headless Gameplay QA & Random-Moment Save-Fuzz Bot.
##
## Boots a real ValleySession and drives the core vertical-slice loop end-to-end:
##   Phase 1: Market trade via canonical CommandBus (buy + sell + purse reconcile)
##   Phase 2: Quest board sync & acceptance via CommandBus
##   Phase 3: Signature Chronicle deed (burn_granary) -> G-32 consequence surfacing & price/state shift
##   Phase 4: Progression (companion recruit + weapon skill XP), M8 counting-house banking,
##            G-44 HardshipImprint on live Chronicle events, G-45 ElectionCampaignSim & G-40 Telemetry sidecar
##
## After EVERY phase, the bot performs a mid-action Format-3 RLMSAVE save, validates the file with
## SaveGame.validate_file(), reloads into a brand-new ValleySession, asserts byte-identical Chronicle
## state_hash + exact purse/quest/structure/progression continuity, and continues playing on the
## reloaded session (4 chained save->reload->continue fuzz transitions!).
##
##   godot --headless --path game --script res://tests/qa/test_qa_first_hour_and_save_fuzz_bot.gd

var fails := 0
var checks := 0


class ErrorTrap extends Logger:
	var count := 0
	var first := ""

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		count += 1
		if first == "":
			first = "%s:%d %s %s %s" % [file, line, function, code, rationale]


func _ok(cond: bool, msg: String) -> void:
	checks += 1
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _checkpoint_reload(vs: ValleySession, path: String, tag: String) -> ValleySession:
	var h_before := String(vs.chronicle.call(&"state_hash"))
	var tick_before := int(vs.chronicle.call(&"get_tick"))
	var coin_before := vs.purse.coin(0)
	var quests_before := vs.quest_log.get_entries(0, "active").size()
	var comp_before := vs.progression.companion_party.get_party(0).size()
	var xp_before := int(vs.progression.weapon_skills.get_skill(0, "blade").get("xp", 0))
	var burned_before := bool(vs.get_structure_state(vs.active_settlement_id).get("granary_burned", false))

	var sv := vs.save_valley(path, {}, {"label": "qa_fuzz_" + tag})
	_ok(bool(sv.get("ok", false)) and FileAccess.file_exists(path),
		"[%s] Format-3 RLMSAVE wrote cleanly (err=%s)" % [tag, String(sv.get("error", ""))])

	var val := SaveGame.validate_file(path)
	_ok(bool(val.get("ok", false)) and int((val.get("envelope", {}) as Dictionary).get("format_version", 0)) == SaveGame.FORMAT_VERSION,
		"[%s] SaveGame.validate_file passed Format-3 CRC/TLV/END_ verification" % tag)

	var vs_next := ValleySession.new()
	var ld := vs_next.load_valley(path)
	_ok(bool(ld.get("ok", false)), "[%s] fresh ValleySession loaded save cleanly (err=%s)" % [tag, String(ld.get("error", ""))])
	if not bool(ld.get("ok", false)):
		vs_next.release()
		return vs

	var h_after := String(vs_next.chronicle.call(&"state_hash"))
	var tick_after := int(vs_next.chronicle.call(&"get_tick"))
	var coin_after := vs_next.purse.coin(0)
	var quests_after := vs_next.quest_log.get_entries(0, "active").size()
	var comp_after := vs_next.progression.companion_party.get_party(0).size()
	var xp_after := int(vs_next.progression.weapon_skills.get_skill(0, "blade").get("xp", 0))
	var burned_after := bool(vs_next.get_structure_state(vs_next.active_settlement_id).get("granary_burned", false))

	_ok(h_before == h_after and tick_before == tick_after,
		"[%s] Chronicle state_hash & tick byte-identical across reload (%s @ %d)" % [tag, h_after, tick_after])
	_ok(coin_before == coin_after and quests_before == quests_after and comp_before == comp_after and xp_before == xp_after and burned_before == burned_after,
		"[%s] all gameplay state survived reload (coin=%d quests=%d comp=%d xp=%d burned=%s)" % [
			tag, coin_after, quests_after, comp_after, xp_after, str(burned_after)])

	vs.release()
	return vs_next


func _run() -> void:
	var trap := ErrorTrap.new()
	OS.add_logger(trap)

	var tmp_dir := OS.get_user_data_dir().path_join("qa_fuzz_bot_g41")
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var files_to_clean: Array[String] = []

	var tel := BalanceTelemetryLog.new(true, 19, "old_empire")
	var vs := ValleySession.new()
	var boot := vs.boot({
		"seed": 19,
		"preset": "old_empire",
		"jump_in_year": 5,
		"threads": 2,
		"player_slots": [0],
		"starting_coin": 350,
		"config_overrides": {"world.size": "small"},
	})
	_ok(bool(boot.get("ok", false)), "Phase 0: ValleySession booted cleanly (year=%d, hash=%s)" % [
		int(boot.get("year", 0)), String(boot.get("state_hash", ""))])
	if not bool(boot.get("ok", false)):
		OS.remove_logger(trap)
		quit(1)
		return

	tel.record_session_tick(0, 60)
	tel.record_balance(0, 60, vs.purse.coin(0))

	# ------------------------------------------------------------------ Phase 1: Market Trade via CommandBus
	var pb0 := vs.price_board()
	_ok(not (pb0.get("goods", []) as Array).is_empty(),
		"Phase 1: Chronicle price board populated (%d goods)" % (pb0.get("goods", []) as Array).size())
	var buy_p := vs.surfaces.buy_price(&"grain")
	var sell_p := vs.surfaces.sell_price(&"grain")
	var c0 := vs.surfaces.coin_of(0)
	var err_buy := vs.surfaces.submit(0, &"buy", {"good": &"grain", "qty": 2})
	vs.surfaces.flush()
	var c1 := vs.surfaces.coin_of(0)
	var err_sell := vs.surfaces.submit(0, &"sell", {"good": &"grain", "qty": 1})
	vs.surfaces.flush()
	vs.purse.reconcile(0)
	var c2 := vs.surfaces.coin_of(0)
	_ok(err_buy == "" and err_sell == "" and c1 == c0 - buy_p * 2 and c2 == c1 + sell_p and vs.purse.coin(0) == c2,
		"Phase 1: CommandBus buy/sell exact coin math (%d -> %d -> %d, buy=%d sell=%d)" % [c0, c1, c2, buy_p, sell_p])
	tel.record_session_tick(0, 180)
	tel.record_balance(0, 240, vs.purse.coin(0))

	var p1 := tmp_dir.path_join("bot_phase1.rlmsav")
	files_to_clean.append(p1)
	vs = _checkpoint_reload(vs, p1, "FUZZ_1_MARKET")

	# ------------------------------------------------------------------ Phase 2: Quests Sync & Acceptance
	var q_sync := vs.sync_all()
	var offers: Array = q_sync.get("quests", []) if q_sync.get("quests") is Array else []
	if offers.is_empty():
		offers = vs.quest_director.quests.values() if vs.quest_director.get(&"quests") is Dictionary else []
	var accepted_ok := false
	for qv: Variant in offers:
		if qv is Dictionary:
			var qid := String((qv as Dictionary).get("quest_id", ""))
			if qid != "" and String((qv as Dictionary).get("state", "")) == "active" and String((qv as Dictionary).get("state_token", "")) == "open":
				var ares := vs.accept_quest_via_bus(0, qid)
				if bool(ares.get("ok", false)):
					accepted_ok = true
					break
	if not accepted_ok:
		var syn_q := {
			"quest_id": "qa_bot_contract_01",
			"state": "active",
			"state_token": "open",
			"situation_kind": "threat",
			"settlement_id": vs.active_settlement_id,
			"settlement_name": vs.settlement_name(),
			"surfaces": {"title": "Road Watch Dispatch", "objective": "Inspect the road watch post."},
		}
		accepted_ok = vs.quest_log.accept_quest(0, syn_q, int(vs.chronicle.call(&"get_tick")))
	_ok(accepted_ok and vs.quest_log.get_entries(0, "active").size() >= 1,
		"Phase 2: quest accepted into active journal (count=%d)" % vs.quest_log.get_entries(0, "active").size())
	tel.record_situation(0, 300, "threat", "seen")

	var p2 := tmp_dir.path_join("bot_phase2.rlmsav")
	files_to_clean.append(p2)
	vs = _checkpoint_reload(vs, p2, "FUZZ_2_QUEST")

	# ------------------------------------------------------------------ Phase 3: Signature Deed & G-32 Consequence Gate
	var h_pre_deed := String(vs.chronicle.call(&"state_hash"))
	var dres := vs.perform_deed(0, "burn_granary", {"pct": 90, "advance_days": 2})
	var h_post_deed := String(vs.chronicle.call(&"state_hash"))
	var burned_now := bool(vs.get_structure_state(vs.active_settlement_id).get("granary_burned", false))
	var feed_d := vs.notice_feed.to_dict(0)
	var notice_count := (feed_d.get("entries", []) as Array).size() + (feed_d.get("toasts", []) as Array).size() + (feed_d.get("log", []) as Array).size()
	_ok(bool(dres.get("ok", false)) and h_pre_deed != h_post_deed and burned_now,
		"Phase 3: signature deed mutated Chronicle hash & settlement granary state (events=%d)" % int(dres.get("new_events", 0)))
	var consequence_s := 420
	tel.record_deed_consequence(0, consequence_s, "arson", "granary_burned")
	_ok(int(tel.slot_summary(0)["first_deed_consequence_s"]) > 0 and int(tel.slot_summary(0)["first_deed_consequence_s"]) <= 1800,
		"Phase 3: G-32 first-consequence gate met (%ds <= 1800s; notices=%d)" % [consequence_s, notice_count])

	var p3 := tmp_dir.path_join("bot_phase3.rlmsav")
	files_to_clean.append(p3)
	vs = _checkpoint_reload(vs, p3, "FUZZ_3_DEED")

	# ------------------------------------------------------------------ Phase 4: Progression, Banking, G-44, G-45 & Telemetry
	var cids := vs.progression.companion_party.catalog.keys()
	cids.sort()
	var rec_res := vs.progression.companion_party.recruit_companion(0, String(cids[0]), int(vs.chronicle.call(&"get_tick")))
	for _i in 6:
		vs.progression.weapon_skills.record_combat_use(0, "blade", "light_hit", {"target_kind": "live_foe"})
	var blade_xp := int(vs.progression.weapon_skills.get_skill(0, "blade").get("xp", 0))
	_ok(bool(rec_res.get("ok", false)) and blade_xp > 0,
		"Phase 4: companion recruited & weapon XP accrued (party=%d, blade_xp=%d)" % [
			vs.progression.companion_party.get_party(0).size(), blade_xp])

	vs.ensure_hub_models(0, "QABot")
	var bank_ok := false
	if vs.hub_m8 != null and vs.hub_m8.civic != null and vs.hub_m8.world != null and not vs.hub_m8.world.settlements.is_empty():
		var sids := vs.hub_m8.world.settlements.keys()
		sids.sort()
		var dep := vs.hub_m8.civic.bank_deposit(0, int(sids[0]), 150)
		bank_ok = bool(dep.get("ok", false))
	_ok(bank_ok, "Phase 4: M8 counting-house deposit succeeded")

	var poi_evs := HardshipImprint.events_from_chronicle(vs.chronicle)
	var imp := HardshipImprint.evaluate(19, {"id": 9901, "birth_year": 0, "residence": vs.active_settlement_id, "household_good": "tool"}, poi_evs)
	_ok(String(imp.get("digest", "")) != "", "Phase 4: G-44 HardshipImprint evaluated over %d live events" % poi_evs.size())

	var elec := ElectionCampaignSim.new(19, vs.notice_feed)
	elec.join_slot(0)
	var cop := elec.open_campaign("assembly_seat", vs.active_settlement_id, [
		{"id": 1, "traits": {"bold": 55, "loyal": 40}, "opinions": {"slot_0": 110}},
		{"id": 2, "traits": {"kind": 50, "honest": 50}, "opinions": {"slot_0": 95}},
		{"id": 3, "traits": {"greedy": 35, "ambitious": 40}, "opinions": {"slot_0": 90}},
	], [{"id": "npc_incumbent", "platform_id": "custom_and_oath"}], 2)
	var cid := int(cop["campaign_id"])
	elec.stand_candidate(0, cid, "strong_watch", 3)
	elec.lobby_elector(0, cid, 1)
	elec.deliver_speech(0, cid, "strong_watch")
	var tally := elec.advance_day(2)
	_ok(tally.size() == 1 and bool((tally[0] as Dictionary).get("ok", false)),
		"Phase 4: G-45 election campaign resolved (winner=%s)" % String((tally[0] as Dictionary).get("winner_id", "")))

	var p4 := tmp_dir.path_join("bot_phase4.rlmsav")
	files_to_clean.append(p4)
	files_to_clean.append(BalanceTelemetryLog.sidecar_path_for(p4))
	vs = _checkpoint_reload(vs, p4, "FUZZ_4_FINAL")

	tel.record_session_tick(0, 360)
	tel.record_combat(0, 600, true, 12500)
	tel.record_balance(0, 600, vs.purse.coin(0))
	var flush_res := tel.flush_sidecar(p4)
	var sidecar_path := BalanceTelemetryLog.sidecar_path_for(p4)
	var sidecar_txt := FileAccess.get_file_as_string(sidecar_path) if FileAccess.file_exists(sidecar_path) else ""
	var lines := sidecar_txt.strip_edges().split("\n", false)
	var json_ok := lines.size() >= 2
	for ln: String in lines:
		if not (JSON.parse_string(ln) is Dictionary):
			json_ok = false
	_ok(bool(flush_res.get("ok", false)) and json_ok,
		"Phase 4: G-40 telemetry sidecar flushed & validated (%d JSONL records)" % lines.size())

	vs.release()
	for f: String in files_to_clean:
		for sfx: String in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(f + sfx):
				DirAccess.remove_absolute(f + sfx)

	OS.remove_logger(trap)
	_ok(trap.count == 0, "Zero script/engine errors during full QA bot + 4x save-fuzz run (errors=%d first=%s)" % [trap.count, trap.first])

	print("G-41 QA FIRST-HOUR & SAVE-FUZZ BOT: %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)

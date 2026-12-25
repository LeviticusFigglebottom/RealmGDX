extends SceneTree
## P5 gate: faction rank UNLOCKS VERBS in the live valley session (data/progression/rank_privileges.json).
##   R1 each realm seats its own council (liege == realm id), and the ledger is bound to the valley's realm;
##   R2 an Outsider stands an unpaid watch (a civic deed), and is refused the paid shift with the rank it needs;
##   R3 promoted to Sworn: the paid shift pays the purse, the yard's stores give a real ItemModel, cooldowns hold,
##      the levy and the council seat are refused naming Warden / Elder; max_band_size follows rank and the knob;
##   R4 the standing page's lines show the rank, the next rank's requirement and each verb open or shut;
##   R5 the Council page's PoliticalActions (hub_ctx) is live and gated (Elder);
##   R6 the daily refresh (LivingClock.day_rolled): keeps motions, detects a new ruler (trust falls), is measured;
##   R7 two slots are isolated; save/load keeps the per-slot cooldowns.
##   godot --headless --path game --script res://tests/world/test_m_rank_verbs_live.gd

const U := preload("res://people/tests/t_util.gd")
const SEED := 42


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _boot() -> ValleySession:
	var s := ValleySession.new()
	var r := s.boot({"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0, 1], "threads": 2})
	return s if bool(r.get("ok", false)) else null


func _set_rank(s: ValleySession, slot: int, fid: String, standing: int, trust: int, deeds: int) -> Dictionary:
	var fl := s.progression.faction_ledger
	var rep: Dictionary = (fl._slots[slot]["factions"] as Dictionary)[fid]
	rep["standing"] = standing
	rep["trust"] = trust
	rep["positive_deeds"] = deeds
	return fl.promote_rank(slot, fid, true, 0)


func _run() -> void:
	var u = U.new("m_rank_verbs_live")
	var s := _boot()
	u.check(s != null, "the valley session boots (slots 0 and 1)")
	if s == null:
		quit(u.finish())
		return
	var rv := ValleyRankVerbs.of(s)
	var fl := s.progression.faction_ledger
	var ch: Object = s.chronicle
	u.check(rv != null and s.game_session.get_subsystem("rank_verbs") == rv, "rank_verbs is a session subsystem")

	# ---- R1 councils per realm ----
	var liege_of: Dictionary = {}
	for n_v: Variant in ch.call(&"get_notables", FactionLedger.COUNCIL_NOTABLE_SCAN):
		liege_of[int((n_v as Dictionary)["id"])] = int((n_v as Dictionary)["liege"])
	var realms_checked := 0
	var all_sworn := true
	var seats: Dictionary = {}
	for fid_v: Variant in fl.factions.keys():
		var f: Dictionary = fl.factions[fid_v]
		var rid := int(f.get("chronicle_faction_id", 0))
		if rid == 0:
			continue
		realms_checked += 1
		var ids: Array = []
		for c: Variant in (f["councillors"] as Array):
			ids.append(int((c as Dictionary)["id"]))
			if int(liege_of.get(int((c as Dictionary)["id"]), -1)) != rid:
				all_sworn = false
		ids.sort()
		seats[String(fid_v)] = ids
	var distinct := {}
	for k: Variant in seats.keys():
		if not (seats[k] as Array).is_empty():
			distinct[str(seats[k])] = true
	u.check(realms_checked >= 2 and all_sworn, "every realm's councillors are its own sworn (liege == realm id)", "%d realms" % realms_checked)
	u.check(distinct.size() >= 2, "realms no longer share one council", "%d distinct councils" % distinct.size())

	var fid := rv.home_faction(0)
	u.check(fid.begins_with("chron_realm_"), "slot 0's home realm is the Chronicle realm that holds the valley", fid)

	# ---- R2 outsider ----
	var refused := rv.perform("rank_watch_shift", 0)
	u.check(not bool(refused["ok"]) and String(refused["reason_text"]).contains("Initiate"), "an Outsider is refused the paid shift, naming Initiate", refused.get("reason_text", ""))
	var st0 := int(rv.rep(0)["standing"])
	var vol := rv.perform("rank_volunteer_watch", 0)
	u.check(bool(vol["ok"]) and int(rv.rep(0)["standing"]) > st0, "an unpaid watch is a civic deed: standing rises", "%d -> %d" % [st0, int(rv.rep(0)["standing"])])
	var vol2 := rv.perform("rank_volunteer_watch", 0)
	u.check(not bool(vol2["ok"]) and String(vol2["error"]) == "cooldown", "once a day", vol2.get("reason_text", ""))
	var choices := rv.choices_for("encounter:road_patrol", 0)
	u.check(choices.size() == 2 and String(choices[1]["hint"]).contains("Initiate"), "the road watch's card offers both verbs, the shift naming its rank", choices)

	# ---- R3 sworn ----
	var pr := _set_rank(s, 0, fid, 300, 150, 3)
	u.check(int(pr.get("rank_index", 0)) == 2, "promoted to Sworn", pr.get("rank_id", ""))
	var purse0 := s.purse.coin(0)
	var shift := rv.perform("rank_watch_shift", 0)
	var pay := int((shift.get("sim_result", {}) as Dictionary).get("pay_cp", 0))
	u.check(bool(shift["ok"]) and pay >= 18 and s.purse.coin(0) == purse0 + pay, "the paid shift pays the purse", "%d -> %d (+%d)" % [purse0, s.purse.coin(0), pay])
	u.check(String(shift["detail"]).contains("hostile") and String(shift["detail"]).contains("unrest"), "with the watch's notices (Chronicle numbers)", shift["detail"])
	var led := s.m9_world.item_ledger
	var n_items := led.list_items(0).size()
	var req := rv.perform("rank_requisition_gear", 0)
	u.check(bool(req["ok"]) and led.list_items(0).size() == n_items + 1, "the yard's stores give a real weapon", req.get("detail", ""))
	var req2 := rv.perform("rank_requisition_gear", 0)
	u.check(not bool(req2["ok"]) and String(req2["reason_text"]).contains("7"), "requisition waits player.requisition_days", req2.get("reason_text", ""))
	var lv := ValleyManor.of(s).call_levy(0)
	u.check(not bool(lv["ok"]) and String(lv["reason_text"]).contains("Warden"), "calling the levy is refused, naming Warden", lv.get("reason_text", ""))
	u.check(rv.max_band_size(0) == 4 and rv.max_band_size(1) == 0, "max_band_size follows rank (Sworn 4, Outsider 0)", [rv.max_band_size(0), rv.max_band_size(1)])
	s.game_session.config_overrides["player.war_band_scale"] = 2.0
	u.check(rv.max_band_size(0) == 8, "player.war_band_scale is read live", rv.max_band_size(0))
	s.game_session.config_overrides.erase("player.war_band_scale")
	s.game_session.config_overrides["player.watch_shift_pay"] = 40
	ch.call(&"advance_days", 1)
	var shift2 := rv.perform("rank_watch_shift", 0)
	u.check(bool(shift2["ok"]) and int((shift2["sim_result"] as Dictionary)["pay_cp"]) in [40, 80], "player.watch_shift_pay is read live (next day)", (shift2.get("sim_result", {}) as Dictionary).get("pay_cp", 0))
	s.game_session.config_overrides.erase("player.watch_shift_pay")

	# ---- R4 the standing page ----
	var lines := RankPrivileges.lines_for(fl, 0, fid)
	var joined := "\n".join(PackedStringArray(lines))
	u.check(joined.contains("Sworn · standing 3") and joined.contains("Next: Warden at standing 450"), "the page shows the rank and the next rank's requirement", lines.slice(0, 2))
	u.check(joined.contains("[open] Take a paid guard shift") and joined.contains("[needs Warden] Call on the levy"), "and each verb open or shut, naming the rank", lines.size())

	# ---- R5 the Council page ----
	s.ensure_hub_models(0)
	var bind := ValleyEconomyBindingProbe.ctx(s)
	u.check(bind.get("political_actions") is RankGatedPoliticalActions and bind.get("notables_sim") is NotablesV2Sim, "hub_ctx passes the Council page its PoliticalActions and notables")
	var pol: RankGatedPoliticalActions = s.hub_political
	var target := {}
	for nid: Variant in pol.sim.notables.keys():
		for a: Variant in ((pol.sim.notables[nid] as Dictionary).get("ambitions", []) as Array):
			if target.is_empty() and String((a as Dictionary).get("state", "")) == "active":
				target = {"nid": int(nid), "aid": String((a as Dictionary)["id"])}
	var seat := pol.back_ambition(0, int(target.get("nid", 0)), String(target.get("aid", "")))
	u.check(not bool(seat["ok"]) and String(seat["error"]).contains("Elder"), "backing a notable is refused below Elder, naming it", seat.get("error", ""))
	_set_rank(s, 0, fid, 700, 420, 7)
	var seat2 := pol.back_ambition(0, int(target.get("nid", 0)), String(target.get("aid", "")))
	u.check(not target.is_empty() and bool(seat2.get("ok", false)), "an Elder backs a notable's ambition from the council seat", seat2.get("error", target))

	# ---- R6 the daily refresh ----
	var mot := fl.propose_motion(0, fid, "fund_watch")
	u.check(bool(mot.get("ok", false)), "an Elder puts a motion on the docket", mot.get("error", ""))
	var r_trust := int(rv.rep(0)["trust"])
	(fl.factions[fid] as Dictionary)["chronicle_leader_id"] = 77   # as if yesterday's ruler was another
	ch.call(&"advance_days", 1)
	var day := rv.on_day(0, 1)
	u.check(bool(day["ok"]) and ((day["changes"] as Dictionary)["new_ruler"] as Array).has(fid), "the refresh sees the realm's new ruler", day["changes"])
	u.check(int(rv.rep(0)["trust"]) < r_trust, "the new court trusts you less", "%d -> %d" % [r_trust, int(rv.rep(0)["trust"])])
	u.check(((fl.factions[fid] as Dictionary)["motions"] as Dictionary).has(String(mot.get("motion_id", ""))), "the council's open motion survives the refresh")
	var worst := 0
	for i in 5:
		ch.call(&"advance_days", 1)
		worst = maxi(worst, int(rv.on_day(0, 1)["usec"]))
	print("MEASURE rank refresh usec last=%d max=%d over %d refreshes" % [rv.last_refresh_usec, worst, rv.refresh_count])
	u.check(worst < 50000, "the daily refresh is cheap (< 50 ms)", "%d usec" % worst)

	# ---- R7 isolation and save/load ----
	u.check(not bool(rv.perform("rank_watch_shift", 1)["ok"]) and bool(rv.perform("rank_volunteer_watch", 1)["ok"]), "slot 1 is its own: refused the shift, free to volunteer")
	u.check(rv.slot_state(1).get("shifts", 0) == 0 and int(rv.slot_state(0)["shifts"]) == 2, "per-slot counts", [rv.slot_state(0), rv.slot_state(1)])
	var tmp := OS.get_user_data_dir().path_join("m_rank_verbs_live")
	DirAccess.make_dir_recursive_absolute(tmp)
	var path := tmp.path_join("rank.rlmsav")
	var sv := s.save_valley(path)
	u.check(bool(sv.get("ok", false)), "the journey saves", sv.get("error", ""))
	var before0 := rv.to_dict(0)
	var before1 := rv.to_dict(1)
	var s2 := ValleySession.new()
	var ld := s2.load_valley(path)
	u.check(bool(ld.get("ok", false)), "the journey loads", ld.get("error", ""))
	var rv2 := ValleyRankVerbs.of(s2)
	u.check(rv2.to_dict(0) == before0 and rv2.to_dict(1) == before1, "per-slot verb state survives save/load", rv2.to_dict(0))
	var vol_left := rv.cooldown_left(1, "volunteer_watch", 1)
	u.check(int(rv2.rep(0).get("rank_index", 0)) == 4 and vol_left == 1 and rv2.cooldown_left(1, "volunteer_watch", 1) == vol_left
		and not bool(rv2.perform("rank_volunteer_watch", 1)["ok"]), "rank and cooldown survive: slot 1's watch still waits a day", vol_left)
	s2.release()
	s.release()
	quit(u.finish())


class ValleyEconomyBindingProbe:
	static func ctx(s: ValleySession) -> Dictionary:
		var b := ValleyEconomyBinding.new()
		b.session = s
		var c := b.hub_ctx()
		b.free()
		return c

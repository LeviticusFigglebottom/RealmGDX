class_name LawCrimeModel
extends SessionCardsModel
## M7 Law, Bounties, Court Trials, Disguise & Underworld Model, headless (G-15, G-18, G-19).
##
## Binds live to `ValleySession.hub_cc` (`CcSession`: `TrialSim`, `DisguiseSim`, `UnderworldSim`) and
## routes every verb strictly over `ValleySession.submit_sim_command()` with automatic `ValleyPurse` sync.

const FORMAT := "realm-law-crime-model/1"


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


func _cc() -> CcSession:
	if session == null:
		return null
	if session.has_method(&"ensure_hub_models"):
		session.call(&"ensure_hub_models", player_slot)
	var cc_v: Variant = session.get(&"hub_cc")
	return cc_v as CcSession if cc_v is CcSession else null


func standing_card() -> Dictionary:
	var cc := _cc()
	if cc == null:
		return card("law.standing", t("law.title"), [t("error.action.not_ready")], status("idle"), false)
	var s := cc.trials.get_slot_status(player_slot)
	var bounty := int(s.get("bounty_cp", 0))
	var wanted := bool(s.get("wanted", false))
	var on_trial := bool(s.get("has_active_trial", false))
	var exiled: Array = s.get("exiled_factions", [])
	var active_charges := int(s.get("active_crime_count", 0))
	var gaol := int(s.get("gaol_days_served", 0))
	var lines: Array = [
		t("law.bounty_line", {"amount": bounty}),
		t("law.reputation_line", {"rep": int(s.get("reputation", 0))}),
		tp("law.charges_line", active_charges) if active_charges > 0 else t("law.no_charges"),
	]
	if gaol > 0:
		lines.append(tp("law.gaol_line", gaol))
	var disq_v: Variant = cc.disguise.get_slot_disguise(player_slot) if cc.disguise.has_method(&"get_slot_disguise") else {}
	var disq: Dictionary = disq_v if disq_v is Dictionary else {}
	var garb := String(disq.get("garb_faction", ""))
	lines.append(t("law.disguise.wearing", {"faction": garb}) if garb != "" else t("law.disguise.none"))
	var st := status("ready", "law.clean")
	if on_trial:
		st = status("critical", "law.on_trial")
	elif not exiled.is_empty():
		st = status("critical", "law.exiled")
	elif wanted or bounty > 0:
		st = status("warning", "law.wanted")
	var c := card("law.standing", t("law.title"), lines, st, true)
	c["bounty_cp"] = bounty
	c["disguise_faction"] = garb
	c["wanted"] = wanted
	c["has_active_trial"] = on_trial
	c["active_charges"] = active_charges
	c["reputation"] = int(s.get("reputation", 0))
	c["price_to_clear"] = price_preview(bounty)
	return c


func charge_cards() -> Array:
	var out: Array = []
	var cc := _cc()
	if cc == null:
		return out
	for cv: Variant in (cc.trials.crimes_by_slot.get(player_slot, []) as Array):
		if not (cv is Dictionary):
			continue
		var cr: Dictionary = cv
		if bool(cr.get("resolved", false)):
			continue
		var cid := int(cr.get("crime_id", 0))
		var line := t("law.charge_line", {
			"kind": MagicLaw.sheet_kind(cr),       # cloud SK magic: a cast in words
			"jurisdiction": String(cr.get("faction_id", "")),
			"fine": int(cr.get("fine_cp", 0)),
		})
		var c := card("law.charge.%d" % cid, MagicLaw.sheet_kind(cr), [line], status("warning", "law.wanted"), true)
		c["crime_id"] = cid
		c["faction_id"] = String(cr.get("faction_id", ""))
		c["fine_cp"] = int(cr.get("fine_cp", 0))
		out.append(c)
	return out


func active_trial_card() -> Dictionary:
	var cc := _cc()
	if cc == null or not cc.trials.active_trials_by_slot.has(player_slot):
		return {}
	var tr: Dictionary = cc.trials.active_trials_by_slot[player_slot]
	var judge: Dictionary = tr.get("judge", {}) if tr.get("judge") is Dictionary else {}
	var lines: Array = [
		t("law.trial.judge_line", {"judge": String(judge.get("name", ""))}),
		tp("law.charges_line", (tr.get("charges", []) as Array).size()),
	]
	var c := card("law.trial.active", t("law.trial.title"), lines, status("critical", "law.trial.active"), true)
	c["trial_id"] = int(tr.get("trial_id", 0))
	c["jurisdiction"] = String(tr.get("jurisdiction", ""))
	c["defenses"] = defense_cards()
	return c


func defense_cards() -> Array:
	var out: Array = []
	var cc := _cc()
	var in_trial := cc != null and cc.trials.active_trials_by_slot.has(player_slot)
	for verb: String in TrialSim.VALID_DEFENSE_VERBS:
		var key := "law.defense.%s" % verb
		var c := card("law.defense.%s" % verb, t(key), [], status("ready" if in_trial else "idle"), in_trial)
		c["verb"] = verb
		out.append(c)
	return out


func history_cards() -> Array:
	var out: Array = []
	var cc := _cc()
	if cc == null:
		return out
	var hist: Array = cc.trials.trial_history_by_slot.get(player_slot, [])
	for i in range(hist.size() - 1, -1, -1):
		var h: Dictionary = hist[i]
		var verd := String(h.get("verdict", "fined"))
		var vkey := "law.verdict.%s" % verd if strings.has_key("law.verdict.%s" % verd) else "law.verdict.fined"
		var tone := "ready" if verd == "acquitted" else ("caution" if verd == "fined" else "critical")
		var c := card("law.history.%d" % i, t(vkey), [], status(tone, vkey), true)
		c["verdict"] = verd
		out.append(c)
	return out


func pay_bounty(amount_cp: int = 0, jurisdiction: String = "") -> Dictionary:
	var cc := _cc()
	var use_amt := amount_cp if amount_cp > 0 else (int(cc.trials.bounty_by_slot.get(player_slot, 0)) if cc != null else 0)
	return submit("crime_pay_bounty", {"amount_cp": use_amt, "jurisdiction": jurisdiction})


func begin_trial(jurisdiction: String = "crown_watch", judge: Dictionary = {}, witnesses: Array = [], arrest_mode: String = "surrender") -> Dictionary:  # theme-lint: ok (TrialSim default jurisdiction token)
	var use_judge := judge if not judge.is_empty() else {
		"judge_id": 1, "name": t("law.trial.default_judge"), "culture_id": "hearthfolk",
		"honest": 20, "cruel": -10, "greedy": 0, "lawful": 35,
	}
	var mode := "surrender" if arrest_mode == "surrendered" else arrest_mode
	return submit("trial_begin", {
		"jurisdiction": jurisdiction,
		"judge": use_judge,
		"witnesses": witnesses,
		"arrest_mode": mode,
	})


func plead(verb: String, extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["verb"] = verb
	return submit("trial_plea", args)


func resolve_trial() -> Dictionary:
	return submit("trial_resolve", {})


func equip_disguise(garb_faction: String) -> Dictionary:
	return submit("disguise_equip", {"garb_faction": garb_faction})


func clear_disguise() -> Dictionary:
	return submit("disguise_clear", {})


func snapshot() -> Dictionary:
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"standing": standing_card(),
		"charges": charge_cards(),
		"active_trial": active_trial_card(),
		"history": history_cards(),
	}

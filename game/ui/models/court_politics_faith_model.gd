class_name CourtPoliticsFaithModel
extends SessionCardsModel
## Headless Court, Politics, Faith, Mind-Law, Vassalage, Epoch & Astronomy Panel Model.
##
## Binds duck-typed to `ValleySession` (`hub_notables`, `hub_political`, `post_m14`, `ensure_astronomy_sim`)
## and routes every political, ecclesiastical, mental-law, feudal, epoch, and astronomical verb strictly
## through `ValleySession.submit_sim_command()`.
##
## MULTIPLAYER_READY: strictly per `player_slot`; zero Nodes, zero Controls, zero singletons, zero raw RNG.

const FORMAT := "realm-court-politics-faith-model/1"

var _notables_override: NotablesV2Sim = null
var _political_override: PoliticalActions = null
var _post_m14_override: PostM14Session = null
var _astronomy_override: AstronomyOmensSim = null


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


## Optional standalone backend binder for isolated tests or tooling.
func bind_backends(
	p_notables: NotablesV2Sim = null,
	p_political: PoliticalActions = null,
	p_post_m14: PostM14Session = null,
	p_astronomy: AstronomyOmensSim = null
) -> void:
	_notables_override = p_notables
	_political_override = p_political
	_post_m14_override = p_post_m14
	_astronomy_override = p_astronomy


func _call_ensure(method_name: StringName) -> Variant:
	if session == null or not session.has_method(method_name):
		return null
	var argc := -1
	for m: Dictionary in session.get_method_list():
		if String(m.get("name", "")) == String(method_name):
			argc = (m.get("args", []) as Array).size()
			break
	if argc == 0:
		return session.call(method_name)
	return session.call(method_name, player_slot)


func _ensure_hub() -> void:
	if session == null:
		return
	var hn: Variant = session.get(&"hub_notables")
	if hn == null and session.has_method(&"ensure_hub_models"):
		session.call(&"ensure_hub_models", player_slot)


func _notables() -> NotablesV2Sim:
	if _notables_override != null:
		return _notables_override
	if session == null:
		return null
	_ensure_hub()
	var n: Variant = session.get(&"hub_notables")
	return n as NotablesV2Sim if n is NotablesV2Sim else null


func _political() -> PoliticalActions:
	if _political_override != null:
		return _political_override
	if session == null:
		return null
	_ensure_hub()
	var p: Variant = session.get(&"hub_political")
	return p as PoliticalActions if p is PoliticalActions else null


func _post_m14() -> PostM14Session:
	if _post_m14_override != null:
		return _post_m14_override
	if session == null:
		return null
	if session.has_method(&"ensure_post_m14_seeded"):
		var pm: Variant = session.call(&"ensure_post_m14_seeded", player_slot, false)
		if pm is PostM14Session:
			return pm as PostM14Session
	var raw: Variant = session.get(&"post_m14")
	return raw as PostM14Session if raw is PostM14Session else null


func _astronomy() -> AstronomyOmensSim:
	if _astronomy_override != null:
		return _astronomy_override
	if session == null:
		return null
	var a: Variant = _call_ensure(&"ensure_astronomy_sim")
	if a is AstronomyOmensSim:
		return a as AstronomyOmensSim
	for prop: StringName in [&"astronomy_sim", &"astronomy"]:
		var pv: Variant = session.get(prop)
		if pv is AstronomyOmensSim:
			return pv as AstronomyOmensSim
	return null


func _active_settlement_id() -> int:
	if session == null:
		return 1
	var locs: Variant = session.get(&"slot_locations")
	if locs is Dictionary and (locs as Dictionary).has(player_slot):
		var sid := int((locs as Dictionary)[player_slot])
		if sid > 0:
			return sid
	var active_sid := int(session.get(&"active_settlement_id"))
	return active_sid if active_sid > 0 else 1


func _pick_op(primary: String, fallback: String) -> String:
	if CommandOps.has(StringName(primary)):
		return primary
	if fallback != "" and CommandOps.has(StringName(fallback)):
		return fallback
	return primary


func _key_or_title(prefix: String, raw_id: String) -> String:
	var clean := raw_id.strip_edges().to_lower()
	var k := "%s.%s" % [prefix, clean]
	if clean != "" and strings.has_key(k):
		return t(k)
	return clean.replace("_", " ").capitalize()


# ------------------------------------------------------------------ cards

func summary_card() -> Dictionary:
	var nsim := _notables()
	var pol := _political()
	var pm := _post_m14()
	var astro := _astronomy()

	if nsim == null and pm == null and astro == null:
		return card(
			"court.summary",
			t("court.title"),
			[t("error.action.not_ready")],
			status("idle", "court.status.unavailable"),
			false,
			t("error.action.not_ready")
		)

	var notable_count := 0
	var active_plots := 0
	if nsim != null:
		for nid_v: Variant in nsim.notables.keys():
			var n: Dictionary = nsim.notables[nid_v]
			if bool(n.get("alive", true)):
				notable_count += 1
		for pid_v: Variant in nsim.plots.keys():
			var p: Dictionary = nsim.plots[pid_v]
			if String(p.get("state", "")) == "forming":
				active_plots += 1

	var faith_count := 0
	var vassal_count := 0
	if pm != null:
		if pm.religion != null:
			for fid_v: Variant in pm.religion.faiths.keys():
				if bool((pm.religion.faiths[fid_v] as Dictionary).get("active", true)):
					faith_count += 1
		if pm.culture_feudal != null:
			vassal_count = pm.culture_feudal.vassals.size()

	var pol_st: Dictionary = pol.get_slot_state(player_slot) if pol != null else {}
	var influence := int(round(float(pol_st.get("influence", 0.0))))
	var reputation := int(round(float(pol_st.get("reputation", 0.0))))
	var infamy_pct := int(round(float(pol_st.get("infamy", 0.0)) * 100.0))
	var secrets_n := (pol_st.get("known_secrets", []) as Array).size() if pol_st.get("known_secrets") is Array else 0

	var primary_omen := ""
	if astro != null:
		var eph := astro.get_current_ephemeris()
		var ev: Dictionary = eph.get("events", {}) if eph.get("events") is Dictionary else {}
		primary_omen = String(ev.get("primary_omen", ""))

	var lines: Array = [
		t("court.summary.court_line", {
			"notables": tp("court.count.notable", notable_count),
			"plots": tp("court.count.plot", active_plots),
		}),
		t("court.summary.pillars_line", {
			"faiths": tp("court.count.faith", faith_count),
			"vassals": tp("court.count.vassal", vassal_count),  # theme-lint: ok (UiStrings key & param)
		}),
		t("court.summary.standing_line", {
			"influence": influence,
			"reputation": reputation,
			"secrets": secrets_n,
		}),
		purse_line(),
	]
	if primary_omen != "":
		lines.append(t("court.summary.omen_line", {"omen": _key_or_title("court.astro.omen", primary_omen)}))

	var badge := status("ready", "court.status.steady")
	if primary_omen == "omen_blood_moon" or primary_omen == "omen_solar_eclipse":
		badge = status("warning", "court.status.turbulent")
	elif active_plots > 0:
		badge = status("caution", "court.status.intrigues")

	var cd := card("court.summary", t("court.title"), lines, badge, true)
	cd["notable_count"] = notable_count
	cd["active_plot_count"] = active_plots
	cd["faith_count"] = faith_count
	cd["vassal_count"] = vassal_count  # theme-lint: ok (CultureDriftVassalage summary field)
	cd["influence"] = influence
	cd["reputation"] = reputation
	cd["infamy_pct"] = infamy_pct
	cd["known_secret_count"] = secrets_n
	cd["primary_omen"] = primary_omen
	return cd


func notable_cards(limit: int = 16) -> Array:
	var out: Array = []
	var nsim := _notables()
	if nsim == null or limit <= 0:
		return out
	var pol := _political()
	var pol_st: Dictionary = pol.get_slot_state(player_slot) if pol != null else {}
	var favors: Dictionary = pol_st.get("favors", {}) if pol_st.get("favors") is Dictionary else {}

	var nids: Array = nsim.notables.keys()
	nids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))

	for nid_v: Variant in nids:
		if out.size() >= limit:
			break
		var nid := int(nid_v)
		var n: Dictionary = nsim.notables[nid_v]
		var nname := String(n.get("name", "")).strip_edges()
		if nname == "":
			nname = t("court.notable.unnamed", {"id": nid})
		var role := String(n.get("role", "notable"))
		var alive := bool(n.get("alive", true))
		var nstat := String(n.get("status", "free"))
		var liege := int(n.get("liege", 0))  # theme-lint: ok (NotablesV2Sim field key)
		var res_id := int(n.get("residence", 0))
		var realm_name := String((nsim.realms.get(liege, {}) as Dictionary).get("name", t("court.unknown_realm")))
		var setl_name := String((nsim.settlements.get(res_id, {}) as Dictionary).get("name", t("court.unknown_place")))
		var is_ruler := nsim.realms.has(liege) and int((nsim.realms[liege] as Dictionary).get("leader", 0)) == nid
		var fame_pct := int(round(float(n.get("fame", 0.0)) * 100.0))
		var wealth := int(round(float(n.get("wealth", 0.0))))
		var favor := int(favors.get(RealmRng.to_hex64(nid), 0))

		var ambs_raw: Array = n.get("ambitions", []) if n.get("ambitions") is Array else []
		var amb_rows: Array = []
		var has_blocked_amb := false
		var lead_amb_line := ""
		for av: Variant in ambs_raw:
			if av is Dictionary:
				var ad: Dictionary = av
				var aid := String(ad.get("id", ""))
				var astate := String(ad.get("state", "active"))
				var prog_pct := int(round(float(ad.get("progress", 0.0)) * 100.0))
				if astate == "blocked":
					has_blocked_amb = true
				amb_rows.append({
					"id": aid,
					"state": astate,
					"progress_pct": prog_pct,
					"blocked": astate == "blocked",
				})
				if lead_amb_line == "" and aid != "":
					lead_amb_line = t("court.notable.ambition_line", {
						"ambition": _key_or_title("court.ambition", aid),
						"state": _key_or_title("court.ambition.state", astate),
						"pct": prog_pct,
					})

		var lines: Array = [
			t("court.notable.role_place_line", {
				"role": role.replace("_", " ").capitalize(),
				"realm": realm_name,
				"place": setl_name,
			}),
			t("court.notable.standing_line", {
				"fame": fame_pct,
				"wealth": wealth,
				"favor": favor,
			}),
		]
		if lead_amb_line != "":
			lines.append(lead_amb_line)

		var badge := status("info", "court.notable.status.free")
		if not alive or nstat == "dead":
			badge = status("idle", "court.notable.status.dead")
		elif nstat in ["jailed", "wanted", "exiled"]:
			badge = status("blocked", "court.notable.status.%s" % nstat)
		elif has_blocked_amb:
			badge = status("caution", "court.notable.status.blocked_ambition")
		elif is_ruler:
			badge = status("active", "court.notable.status.ruler")

		var actionable := alive and nstat == "free"
		var why := "" if actionable else t("court.notable.inactive_reason")
		var cd := card("court.notable.%d" % nid, nname, lines, badge, actionable, why)
		cd["notable_id"] = nid
		cd["role"] = role
		cd["realm_id"] = liege
		cd["settlement_id"] = res_id
		cd["alive"] = alive
		cd["notable_status"] = nstat
		cd["is_ruler"] = is_ruler
		cd["age"] = int(n.get("age", 0))
		cd["fame_pct"] = fame_pct
		cd["wealth"] = wealth
		cd["favor"] = favor
		cd["ambitions"] = amb_rows
		out.append(cd)
	return out


func plot_cards() -> Array:
	var out: Array = []
	var nsim := _notables()
	if nsim == null:
		return out
	var pol := _political()
	var pol_st: Dictionary = pol.get_slot_state(player_slot) if pol != null else {}
	var known_ids := {}
	if pol_st.get("known_secrets") is Array:
		for sv: Variant in (pol_st["known_secrets"] as Array):
			if sv is Dictionary:
				known_ids[int((sv as Dictionary).get("plot_id", 0))] = true

	var pids: Array = nsim.plots.keys()
	pids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))

	for pid_v: Variant in pids:
		var pid := int(pid_v)
		var p: Dictionary = nsim.plots[pid_v]
		var kind := String(p.get("kind", ""))
		var state := String(p.get("state", "forming"))
		var prog_pct := int(round(float(p.get("progress", 0.0)) * 100.0))
		var sec_pct := int(round(float(p.get("secrecy", 0.0)) * 100.0))
		var lid := int(p.get("leader_id", 0))
		var tid := int(p.get("target_id", 0))
		var rid := int(p.get("realm_id", 0))
		var sid := int(p.get("settlement_id", 0))
		var leader_name := String((nsim.notables.get(lid, {}) as Dictionary).get("name", t("court.notable.unnamed", {"id": lid})))
		var target_name := String((nsim.notables.get(tid, {}) as Dictionary).get("name", t("court.unknown_target"))) if tid != 0 else t("court.unknown_target")
		var conspirators: Array = p.get("conspirators", []) if p.get("conspirators") is Array else []
		var joined_slots: Array = p.get("joined_slots", []) if p.get("joined_slots") is Array else []
		var warned_slots: Array = p.get("warned_slots", []) if p.get("warned_slots") is Array else []
		var bmail_slots: Array = p.get("blackmailed_slots", []) if p.get("blackmailed_slots") is Array else []
		var secret_known := known_ids.has(pid) or (player_slot in joined_slots)

		var lines: Array = [
			t("court.plot.actors_line", {"leader": leader_name, "target": target_name}),
			t("court.plot.progress_line", {
				"progress": prog_pct,
				"secrecy": sec_pct,
				"conspirators": tp("court.count.conspirator", conspirators.size()),
			}),
			t("court.plot.secret_known") if secret_known else t("court.plot.secret_hidden"),
		]
		var badge := status("warning", "court.plot.status.forming")
		if state == "forming" and prog_pct >= 75:
			badge = status("critical", "court.plot.status.imminent")
		elif state == "exposed":
			badge = status("ready", "court.plot.status.exposed")
		elif state == "executed":
			badge = status("blocked", "court.plot.status.executed")
		elif state == "abandoned":
			badge = status("idle", "court.plot.status.abandoned")

		var is_open := state == "forming"
		var cd := card(
			"court.plot.%d" % pid,
			_key_or_title("court.plot.kind", kind),
			lines,
			badge,
			is_open,
			"" if is_open else t("court.plot.closed_reason")
		)
		cd["plot_id"] = pid
		cd["kind"] = kind
		cd["realm_id"] = rid
		cd["settlement_id"] = sid
		cd["leader_id"] = lid
		cd["target_id"] = tid
		cd["state"] = state
		cd["progress_pct"] = prog_pct
		cd["secrecy_pct"] = sec_pct
		cd["conspirator_count"] = conspirators.size()
		cd["secret_known"] = secret_known
		cd["slot_joined"] = player_slot in joined_slots
		cd["slot_warned"] = player_slot in warned_slots
		cd["slot_blackmailed"] = player_slot in bmail_slots
		out.append(cd)
	return out


func faith_cards() -> Array:
	var out: Array = []
	var pm := _post_m14()
	if pm == null or pm.religion == null:
		return out
	var rel: ReligionMythsSim = pm.religion
	var sl_st := rel.get_slot_state(player_slot)
	var dev_map: Dictionary = sl_st.get("devotion_by_faith", {}) if sl_st.get("devotion_by_faith") is Dictionary else {}

	var fids: Array = rel.faiths.keys()
	fids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))

	for fid_v: Variant in fids:
		var fid := int(fid_v)
		var f: Dictionary = rel.faiths[fid_v]
		var fname := String(f.get("name", "")).strip_edges()
		if fname == "":
			fname = t("court.faith.unnamed")
		var active := bool(f.get("active", true))
		var struct_id := String(f.get("structure", "pantheon"))
		var docs: Dictionary = f.get("doctrines", {}) if f.get("doctrines") is Dictionary else {}
		var sp := int(f.get("schism_pressure", 0))
		var sth := maxi(1, int(f.get("schism_threshold", ReligionMythsSim.DEFAULT_SCHISM_THRESHOLD)))
		var is_sect := bool(f.get("is_schism_sect", false))
		var myth_n := rel.get_myths_for_faith(fid).size()
		var relic_n := 0
		for rid_v: Variant in rel.relics.keys():
			if int((rel.relics[rid_v] as Dictionary).get("faith_id", 0)) == fid:
				relic_n += 1
		var acc_n := 0
		for acc_d: Dictionary in rel.accusations:
			if int(acc_d.get("faith_id", 0)) == fid:
				acc_n += 1
		var devotion := int(dev_map.get(RealmRng.to_hex64(fid), 0))
		var adh_n := (f.get("adherent_settlements", []) as Array).size() if f.get("adherent_settlements") is Array else 0

		var lines: Array = [
			t("court.faith.meta_line", {
				"structure": _key_or_title("court.faith.structure", struct_id),
				"myths": tp("court.count.myth", myth_n),
				"relics": tp("court.count.relic", relic_n),
			}),
			t("court.faith.doctrines_line", {
				"asceticism": int(docs.get("asceticism", 0)),
				"charity": int(docs.get("charity", 0)),
				"zeal": int(docs.get("zeal", 0)),
				"iconoclasm": int(docs.get("iconoclasm", 0)),
				"afterlife": int(docs.get("afterlife", 0)),
			}),
			t("court.faith.schism_line", {
				"pressure": sp,
				"threshold": sth,
				"charges": tp("court.count.charge", acc_n),
				"devotion": devotion,
			}),
		]

		var badge := status("ready", "court.faith.status.orthodox")
		if not active:
			badge = status("idle", "court.faith.status.inactive")
		elif sp >= sth:
			badge = status("critical", "court.faith.status.schism_imminent")
		elif sp * 10 >= sth * 7:
			badge = status("warning", "court.faith.status.strained")
		elif is_sect:
			badge = status("caution", "court.faith.status.sect")

		var cd := card("court.faith.%s" % RealmRng.to_hex64(fid), fname, lines, badge, active)
		cd["faith_id"] = fid
		cd["culture_id"] = String(f.get("culture_id", ""))
		cd["structure"] = struct_id
		cd["doctrines"] = docs.duplicate(true)
		cd["myth_count"] = myth_n
		cd["relic_count"] = relic_n
		cd["accusation_count"] = acc_n
		cd["schism_pressure"] = sp
		cd["schism_threshold"] = sth
		cd["is_schism_sect"] = is_sect
		cd["devotion"] = devotion
		cd["adherent_settlement_count"] = adh_n
		out.append(cd)
	return out


func mind_magic_card() -> Dictionary:
	var pm := _post_m14()
	if pm == null or pm.mind_magic == null:
		return card(
			"court.mind_magic",
			t("court.mind.title"),
			[t("error.action.not_ready")],
			status("idle", "court.status.unavailable"),
			false,
			t("error.action.not_ready")
		)
	var mm: MindMagicSim = pm.mind_magic
	var region_id := _active_settlement_id()
	var regime := mm.get_region_law(region_id)
	var licenced := mm.has_licence(player_slot, region_id)
	var sl_st := mm.get_slot_state(player_slot)
	var strain := int(sl_st.get("mental_strain", 0))
	var stun_ticks := int(sl_st.get("backlash_stun_ticks", 0))
	var backlash_n := int(sl_st.get("backlash_count", 0))
	var cast_n := int(sl_st.get("cast_count", 0))
	var bounty := int(sl_st.get("bounty_accrued", 0))
	var skill := int(sl_st.get("mind_skill", 0))
	var rank := int(sl_st.get("caster_rank", 0))

	var spell_rows: Array = []
	for sid: String in MindMagicSim.SPELL_ORDER:
		var spec: Dictionary = MindMagicSim.SPELL_SPECS[sid]
		var leg := mm.evaluate_legality(sid, region_id, licenced)
		spell_rows.append({
			"id": sid,
			"strain_cost": int(spec.get("strain_cost", 0)),
			"legality_class": String(spec.get("legality_class", "utility")),
			"coercive": bool(spec.get("coercive", false)),
			"is_unlawful": bool(leg.get("is_unlawful", false)),
			"base_fine": int(leg.get("base_fine", 0)),
		})

	var lines: Array = [
		t("court.mind.law_line", {
			"regime": _key_or_title("court.mind.regime", regime),
			"licence": t("court.mind.licence_yes") if licenced else t("court.mind.licence_no"),
		}),
		t("court.mind.strain_line", {
			"strain": strain,
			"skill": skill,
			"rank": rank,
		}),
		t("court.mind.record_line", {
			"casts": cast_n,
			"backlashes": backlash_n,
			"effects": mm.active_effects.size(),
		}),
	]
	if stun_ticks > 0:
		lines.append(tp("court.mind.stun_line", stun_ticks))
	if bounty > 0:
		lines.append(t("court.mind.bounty_line", {"amount": bounty}))

	var badge := status("ready", "court.mind.status.ready")
	var can_cast := true
	var why := ""
	if stun_ticks > 0:
		badge = status("blocked", "court.mind.status.stunned")
		can_cast = false
		why = t("court.mind.stunned_reason")
	elif regime == "banned":
		badge = status("critical", "court.mind.status.banned")
	elif strain >= 70:
		badge = status("warning", "court.mind.status.strained")
	elif regime == "licensed" and not licenced:
		badge = status("caution", "court.mind.status.unlicensed")

	var cd := card("court.mind_magic", t("court.mind.title"), lines, badge, can_cast, why)
	cd["region_id"] = region_id
	cd["law_regime"] = regime
	cd["has_licence"] = licenced
	cd["mind_skill"] = skill
	cd["caster_rank"] = rank
	cd["mental_strain"] = strain
	cd["backlash_stun_ticks"] = stun_ticks
	cd["backlash_count"] = backlash_n
	cd["cast_count"] = cast_n
	cd["bounty_accrued"] = bounty
	cd["active_effect_count"] = mm.active_effects.size()
	cd["spells"] = spell_rows
	return cd


func culture_drift_cards() -> Array:
	var out: Array = []
	var pm := _post_m14()
	if pm == null or pm.culture_feudal == null:
		return out
	var cf: CultureDriftVassalage = pm.culture_feudal
	var sids: Array = cf.settlements.keys()
	sids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))

	for sid_v: Variant in sids:
		var sid := int(sid_v)
		var st: Dictionary = cf.settlements[sid_v]
		var sname := String(st.get("name", "")).strip_edges()
		if sname == "":
			sname = t("court.unknown_place")
		var core := String(st.get("core_lineage", ""))
		var dom := String(st.get("dominant_culture", core))
		var gens := int(st.get("generations_elapsed", 0))
		var shares: Dictionary = st.get("culture_shares_bp", {}) if st.get("culture_shares_bp") is Dictionary else {}
		@warning_ignore("integer_division")
		var core_pct := int(shares.get(core, CultureDriftVassalage.BP_TOTAL)) / 100
		var lw_n := (st.get("loanwords", []) as Array).size() if st.get("loanwords") is Array else 0

		var lines: Array = [
			t("court.culture.lineage_line", {
				"core": core.replace("_", " ").capitalize(),
				"dominant": dom.replace("_", " ").capitalize(),
				"core_pct": core_pct,
			}),
			t("court.culture.drift_line", {
				"generations": tp("court.count.generation", gens),
				"loanwords": tp("court.count.loanword", lw_n),
			}),
		]
		var badge := status("ready", "court.culture.status.rooted")
		if dom != core:
			badge = status("caution", "court.culture.status.drifted")
		elif gens > 0 and core_pct < 80:
			badge = status("info", "court.culture.status.blending")

		var cd := card("court.culture.%d" % sid, t("court.culture.card_title", {"place": sname}), lines, badge, true)
		cd["card_kind"] = "culture_drift"
		cd["settlement_id"] = sid
		cd["core_lineage"] = core
		cd["dominant_culture"] = dom
		cd["core_share_pct"] = core_pct
		cd["generations_elapsed"] = gens
		cd["loanword_count"] = lw_n
		out.append(cd)
	return out


func vassalage_cards() -> Array:
	var out: Array = []
	var pm := _post_m14()
	if pm == null or pm.culture_feudal == null:
		return out
	var cf: CultureDriftVassalage = pm.culture_feudal

	var rows: Array[Dictionary] = []
	for vid_v: Variant in cf.vassals.keys():
		rows.append(cf.vassals[vid_v] as Dictionary)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta := int(a.get("tier", 0))
		var tb := int(b.get("tier", 0))
		if ta != tb:
			return ta < tb
		return int(a.get("vassal_id", 0)) < int(b.get("vassal_id", 0))  # theme-lint: ok (CultureDriftVassalage field key)
	)

	for n: Dictionary in rows:
		var vid := int(n.get("vassal_id", 0))  # theme-lint: ok (CultureDriftVassalage field key)
		var vname := String(n.get("name", "")).strip_edges()
		if vname == "":
			vname = t("court.vassal.unnamed")  # theme-lint: ok (UiStrings key)
		var tier := int(n.get("tier", 0))
		var tier_label := _key_or_title("court.vassal.tier", "t%d" % tier)  # theme-lint: ok (UiStrings key prefix)
		var liege_id := int(n.get("liege_id", 0))  # theme-lint: ok (CultureDriftVassalage field key)
		var liege_name := String((cf.vassals.get(liege_id, {}) as Dictionary).get("name", "")) if liege_id != 0 else ""
		var oath: Dictionary = n.get("homage_oath", {}) if n.get("homage_oath") is Dictionary else {}
		var oath_active := bool(oath.get("active", false))
		var tax_bp := int(oath.get("tax_rate_bp", 0))
		var levy_bp := int(oath.get("levy_rate_bp", 0))
		@warning_ignore("integer_division")
		var tax_pct := tax_bp / 100
		@warning_ignore("integer_division")
		var levy_pct := levy_bp / 100
		var loyalty := int(n.get("loyalty", 0))
		var treasury := int(n.get("treasury", 0))
		var oe_bp := int(n.get("overextension_bp", 0))
		@warning_ignore("integer_division")
		var oe_pct := oe_bp / 100
		var rebellious := bool(n.get("rebellious", false))
		var seceded := bool(n.get("seceded", false))
		var direct_n := (n.get("direct_vassal_ids", []) as Array).size() if n.get("direct_vassal_ids") is Array else 0  # theme-lint: ok (CultureDriftVassalage field key)

		var lines: Array = [
			t("court.vassal.tier_line", {  # theme-lint: ok (UiStrings key)
				"tier": tier_label,
				"liege": liege_name if liege_name != "" else t("court.vassal.independent"),  # theme-lint: ok (UiStrings key & param)
			}),
			t("court.vassal.terms_line", {  # theme-lint: ok (UiStrings key)
				"tax": tax_pct,
				"levy": levy_pct,
				"loyalty": loyalty,
			}),
			t("court.vassal.estate_line", {  # theme-lint: ok (UiStrings key)
				"treasury": treasury,
				"vassals": tp("court.count.vassal", direct_n),  # theme-lint: ok (UiStrings key & param)
				"overextension": oe_pct,
			}),
		]
		var split := {}
		if tier == CultureDriftVassalage.TIER_REEVE:
			split = cf.compute_effective_tier_split_bp(vid)
			if bool(split.get("ok", false)):
				@warning_ignore("integer_division")
				lines.append(t("court.vassal.cascade_line", {  # theme-lint: ok (UiStrings key)
					"t3": int(split.get("reeve_bp", 0)) / 100,  # theme-lint: ok (CultureDriftVassalage split key)
					"t2": int(split.get("baron_bp", 0)) / 100,  # theme-lint: ok (CultureDriftVassalage split key)
					"t1": int(split.get("duke_bp", 0)) / 100,  # theme-lint: ok (CultureDriftVassalage split key)
					"t0": int(split.get("crown_bp", 0)) / 100,  # theme-lint: ok (CultureDriftVassalage split key)
				}))

		var badge := status("caution", "court.vassal.status.unsworn")  # theme-lint: ok (UiStrings key)
		if seceded:
			badge = status("blocked", "court.vassal.status.seceded")  # theme-lint: ok (UiStrings key)
		elif rebellious or loyalty <= CultureDriftVassalage.REBELLION_LOYALTY_THRESHOLD:
			badge = status("critical", "court.vassal.status.rebellious")  # theme-lint: ok (UiStrings key)
		elif oe_bp > 0 or tax_bp >= CultureDriftVassalage.TYRANNICAL_TAX_BP:
			badge = status("warning", "court.vassal.status.strained")  # theme-lint: ok (UiStrings key)
		elif oath_active or tier == CultureDriftVassalage.TIER_CROWN:
			badge = status("ready", "court.vassal.status.sworn")  # theme-lint: ok (UiStrings key)

		var cd := card("court.vassal.%s" % RealmRng.to_hex64(vid), vname, lines, badge, not seceded)  # theme-lint: ok (card id)
		cd["card_kind"] = "vassal"  # theme-lint: ok (card discriminator)
		cd["vassal_id"] = vid  # theme-lint: ok (CultureDriftVassalage field key)
		cd["tier"] = tier
		cd["liege_id"] = liege_id  # theme-lint: ok (CultureDriftVassalage field key)
		cd["oath_active"] = oath_active
		cd["tax_rate_bp"] = tax_bp
		cd["levy_rate_bp"] = levy_bp
		cd["loyalty"] = loyalty
		cd["treasury"] = treasury
		cd["overextension_bp"] = oe_bp
		cd["rebellious"] = rebellious
		cd["seceded"] = seceded
		cd["direct_vassal_count"] = direct_n  # theme-lint: ok (CultureDriftVassalage metadata)
		if not split.is_empty():
			cd["tier_split_bp"] = split
		out.append(cd)

	for cc: Dictionary in culture_drift_cards():
		out.append(cc)
	return out


func epoch_card() -> Dictionary:
	var pm := _post_m14()
	if pm == null or pm.epoch == null:
		return card(
			"court.epoch",
			t("court.epoch.title"),
			[t("error.action.not_ready")],
			status("idle", "court.status.unavailable"),
			false,
			t("error.action.not_ready")
		)
	var ep: EpochScrubber = pm.epoch
	var tl_keys: Array[String] = []
	for k: Variant in ep.timelines.keys():
		tl_keys.append(String(k))
	tl_keys.sort()

	var sl_st := ep.get_slot_state(player_slot)
	var scrub_year := int(sl_st.get("scrub_year", 0))
	var active_tl := ep.get_timeline()
	var kf_count := int(active_tl.get("keyframe_count", 0))
	var target_years := int(active_tl.get("target_years", 0))

	var lines: Array = []
	var diff_summary := {}
	if tl_keys.is_empty():
		lines.append(t("court.epoch.empty_line"))
	else:
		lines.append(t("court.epoch.active_line", {
			"label": String(active_tl.get("label", ep.active_timeline_id)),
			"keyframes": tp("court.count.keyframe", kf_count),
			"years": target_years,
		}))
		lines.append(t("court.epoch.scrub_line", {
			"year": scrub_year,
			"timelines": tp("court.count.timeline", tl_keys.size()),
		}))
		if tl_keys.size() >= 2:
			var diff := ep.diff_timelines(tl_keys[0], tl_keys[1])
			if bool(diff.get("ok", false)):
				diff_summary = {
					"timeline_a": String(diff.get("timeline_a", "")),
					"timeline_b": String(diff.get("timeline_b", "")),
					"identical": bool(diff.get("identical", true)),
					"first_divergence_year": int(diff.get("first_divergence_year", -1)),
					"max_pop_delta": int(diff.get("max_pop_delta", 0)),
				}
				if bool(diff_summary["identical"]):
					lines.append(t("court.epoch.diff_identical"))
				else:
					lines.append(t("court.epoch.diff_diverged", {
						"year": int(diff_summary["first_divergence_year"]),
						"delta": int(diff_summary["max_pop_delta"]),
					}))

	var badge := status("info", "court.epoch.status.uncaptured")
	if not tl_keys.is_empty():
		if not diff_summary.is_empty() and not bool(diff_summary.get("identical", true)):
			badge = status("caution", "court.epoch.status.diverged")
		else:
			badge = status("ready", "court.epoch.status.captured")

	var cd := card("court.epoch", t("court.epoch.title"), lines, badge, true)
	cd["timeline_count"] = tl_keys.size()
	cd["active_timeline_id"] = ep.active_timeline_id
	cd["keyframe_count"] = kf_count
	cd["target_years"] = target_years
	cd["scrub_year"] = scrub_year
	cd["diff_summary"] = diff_summary
	return cd


func astronomy_card() -> Dictionary:
	var astro := _astronomy()
	if astro == null:
		return card(
			"court.astronomy",
			t("court.astro.title"),
			[t("error.action.not_ready")],
			status("idle", "court.status.unavailable"),
			false,
			t("error.action.not_ready")
		)
	var eph := astro.get_current_ephemeris()
	var phase := String(eph.get("lunar_phase", "new_moon"))
	var illum_bp := int(eph.get("lunar_illumination_bps", 0))
	@warning_ignore("integer_division")
	var illum_pct := illum_bp / 100
	var tide_d: Dictionary = eph.get("tide", {}) if eph.get("tide") is Dictionary else {}
	var tide_regime := String(eph.get("tide_regime", "moderate_tide"))
	var tide_mm := int(eph.get("tide_level_mm", 1500))
	var sea_cave := bool(tide_d.get("sea_cave_accessible", false))
	var shallow_bar := bool(tide_d.get("shallow_bar_passable", false))
	var ev: Dictionary = eph.get("events", {}) if eph.get("events") is Dictionary else {}
	var active_omens: Array = ev.get("active_omens", []) if ev.get("active_omens") is Array else []
	var primary_omen := String(ev.get("primary_omen", ""))
	var zenith: Array = eph.get("zenith_constellations", []) if eph.get("zenith_constellations") is Array else []
	var sl_st := astro.get_slot_state(player_slot)
	var charted_n := (sl_st.get("charted_constellations", []) as Array).size() if sl_st.get("charted_constellations") is Array else 0

	var lines: Array = [
		t("court.astro.lunar_line", {
			"phase": _key_or_title("court.astro.phase", phase),
			"illum": illum_pct,
			"day": int(eph.get("lunar_day", 0)),
		}),
		t("court.astro.tide_line", {
			"regime": _key_or_title("court.astro.tide", tide_regime),
			"level_mm": tide_mm,
		}),
		t("court.astro.constellations_line", {
			"charted": charted_n,
			"total": AstronomyOmensSim.CONSTELLATION_ORDER.size(),
			"zenith": zenith.size(),
		}),
	]
	if primary_omen != "":
		lines.append(t("court.astro.omen_active_line", {"omen": _key_or_title("court.astro.omen", primary_omen)}))
	else:
		lines.append(t("court.astro.omen_none"))

	var badge := status("info", "court.astro.status.calm_sky")
	if bool(ev.get("is_blood_moon", false)) or bool(ev.get("is_solar_eclipse", false)):
		badge = status("critical", "court.astro.status.eclipse_omen")
	elif bool(ev.get("is_comet_passage", false)):
		badge = status("warning", "court.astro.status.comet_omen")
	elif sea_cave or shallow_bar:
		badge = status("active", "court.astro.status.tide_window")

	var cd := card("court.astronomy", t("court.astro.title"), lines, badge, true)
	cd["lunar_phase"] = phase
	cd["lunar_illumination_bps"] = illum_bp
	cd["tide_regime"] = tide_regime
	cd["tide_level_mm"] = tide_mm
	cd["sea_cave_accessible"] = sea_cave
	cd["shallow_bar_passable"] = shallow_bar
	cd["active_omens"] = active_omens.duplicate()
	cd["primary_omen"] = primary_omen
	cd["zenith_constellations"] = zenith.duplicate()
	cd["charted_count"] = charted_n
	cd["total_constellations"] = AstronomyOmensSim.CONSTELLATION_ORDER.size()
	return cd


# ------------------------------------------------------------------ actions (CommandBus)

func endorse_candidate(realm_id: int, candidate_id: int, bribe_coin: int = 0) -> Dictionary:
	return submit("endorse_candidate", {
		"realm_id": realm_id,
		"candidate_id": candidate_id,
		"bribe_coin": maxi(0, bribe_coin),  # theme-lint: ok (PoliticalActions CommandOp arg)
	})


func discover_plot_secret(plot_id: int, source: String = "whisper_network") -> Dictionary:
	return submit("discover_plot_secret", {"plot_id": plot_id, "source": source})


func join_plot(plot_id: int) -> Dictionary:
	return submit("join_plot", {"plot_id": plot_id})


func expose_plot(plot_id: int) -> Dictionary:
	return submit("expose_plot", {"plot_id": plot_id})


func warn_plot_target(plot_id: int) -> Dictionary:
	return submit("warn_plot_target", {"plot_id": plot_id})


func blackmail_plotter(plot_id: int) -> Dictionary:
	return submit("blackmail_plotter", {"plot_id": plot_id})


func lobby_policy(realm_id: int, policy_id: String, support: bool = true, coin_spent: int = 0) -> Dictionary:
	return submit("lobby_policy", {
		"realm_id": realm_id,
		"policy_id": policy_id,
		"support": support,
		"coin_spent": maxi(0, coin_spent),  # theme-lint: ok (PoliticalActions CommandOp arg)
	})


func back_ambition(notable_id: int, ambition_id: String, coin_gift: int = 0, clear_blocker: bool = false) -> Dictionary:
	return submit("back_ambition", {
		"notable_id": notable_id,
		"ambition_id": ambition_id,
		"coin_gift": maxi(0, coin_gift),  # theme-lint: ok (PoliticalActions CommandOp arg)
		"clear_blocker": clear_blocker,
	})


func found_faith(faith_name: String, culture_id: String, doctrines: Dictionary = {}) -> Dictionary:
	return submit("pm14_found_faith", {
		"name": faith_name,
		"culture_id": culture_id,
		"doctrines": doctrines.duplicate(true),
	})


func enshrine_relic(faith_id: int, settlement_id: int, relic_name: String, tier: int = 2) -> Dictionary:  # theme-lint: ok (ReligionMythsSim op arg)
	return submit("pm14_enshrine_relic", {  # theme-lint: ok (ReligionMythsSim CommandOp)
		"faith_id": faith_id,
		"settlement_id": settlement_id,
		"relic_name": relic_name,
		"tier": clampi(tier, 1, 3),
	})


func cast_mind_spell(spell_form: String, target: Dictionary, region_id: int, context: Dictionary = {}) -> Dictionary:
	var op := _pick_op("pm14_cast_mind_spell", "pm14_mind_cast")
	return submit(op, {
		"spell_form": spell_form,
		"target": target.duplicate(true),
		"region_id": region_id,
		"context": context.duplicate(true),
	})


func swear_homage(vassal_id: int, liege_id: int, tax_rate_bp: int = 2000, levy_rate_bp: int = 2500) -> Dictionary:  # theme-lint: ok (CultureDriftVassalage op)
	return submit("pm14_swear_homage", {  # theme-lint: ok (CultureDriftVassalage CommandOp)
		"vassal_id": vassal_id,  # theme-lint: ok (CultureDriftVassalage CommandOp arg)
		"liege_id": liege_id,  # theme-lint: ok (CultureDriftVassalage CommandOp arg)
		"tax_rate_bp": clampi(tax_rate_bp, 0, CultureDriftVassalage.BP_TOTAL),
		"levy_rate_bp": clampi(levy_rate_bp, 0, CultureDriftVassalage.BP_TOTAL),
	})


func collect_tax(root_lord_id: int) -> Dictionary:
	var op := _pick_op("pm14_collect_tax", "pm14_collect_taxes")
	return submit(op, {"crown_id": root_lord_id})  # theme-lint: ok (CultureDriftVassalage CommandOp arg)


func capture_epoch(seed_val: int, preset: String = "old_empire", target_years: int = 300, interval_years: int = 10) -> Dictionary:  # theme-lint: ok (EpochScrubber preset id)
	var op := _pick_op("pm14_capture_epoch", "pm14_epoch_capture")
	return submit(op, {
		"seed": seed_val,
		"preset": preset,
		"target_years": target_years,
		"interval_years": interval_years,
	})


func advance_astronomy(delta_ticks: int = 1440, weather: String = "") -> Dictionary:
	var args := {"delta_ticks": maxi(0, delta_ticks)}
	if weather.strip_edges() != "":
		args["weather"] = weather.strip_edges().to_lower()
	return submit("astro_advance", args)


func snapshot(notable_limit: int = 16) -> Dictionary:
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"summary": summary_card(),
		"notables": notable_cards(notable_limit),
		"plots": plot_cards(),
		"faiths": faith_cards(),
		"mind_magic": mind_magic_card(),
		"vassalage": vassalage_cards(),
		"epoch": epoch_card(),
		"astronomy": astronomy_card(),
	}

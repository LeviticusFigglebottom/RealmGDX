class_name StealthHeistModel
extends SessionCardsModel
## Headless Stealth HUD, Lockpicking, Trap Disarming & Pickpocketing Panel Model
## (G-15, G-18, G-33, G-34, G-35).
##
## Binds live (duck-typed, null-safe) to:
##   - `LockpickTrapStealthSim` (via `ensure_heist_sim` / `ensure_lockpick_sim` / `heist_sim`)
##   - `SgSession` (`ensure_gather_sim` -> `StealthSim` + `PickpocketSim` + per-slot stolen ledger)
##
## Every mutation routes strictly through `ValleySession.submit_sim_command()` (`SessionCardsModel.submit()`).
## MULTIPLAYER_READY: strictly per `player_slot`; zero Nodes, zero Controls, zero singletons, zero raw RNG.

const FORMAT := "realm-stealth-heist-model/1"

const GLYPH_STATUS := {
	"closed_crescent_hidden": ["ready", "heist.glyph.hidden"],
	"half_diamond_caution": ["caution", "heist.glyph.caution"],
	"open_eye_spotted": ["critical", "heist.glyph.spotted"],
	"concentric_ear_heard": ["warning", "heist.glyph.heard"],
	"warning_triangle_trap": ["warning", "heist.glyph.trap"],
}

const OBSERVER_RANK := {
	"unaware": 0,
	"suspicious": 1,
	"searching": 2,
	"alerted": 3,
	"alarmed": 3,
}


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


# ------------------------------------------------------------------ backend readers (duck-typed & null-safe)

func _heist() -> LockpickTrapStealthSim:
	if session == null:
		return null
	var h_v: Variant = null
	if session.has_method(&"ensure_heist_sim"):
		h_v = session.call(&"ensure_heist_sim", player_slot)
	elif session.has_method(&"ensure_lockpick_sim"):
		h_v = session.call(&"ensure_lockpick_sim", player_slot)
	else:
		h_v = session.get(&"heist_sim")
		if h_v == null:
			h_v = session.get(&"lockpick_sim")
	return h_v as LockpickTrapStealthSim if h_v is LockpickTrapStealthSim else null


func _gather() -> SgSession:
	if session == null:
		return null
	if session.has_method(&"ensure_gather_sim"):
		var g_v: Variant = session.call(&"ensure_gather_sim", player_slot)
		if g_v is SgSession:
			return g_v as SgSession
	var raw_v: Variant = session.get(&"gather_sim")
	return raw_v as SgSession if raw_v is SgSession else null


func _stealth() -> StealthSim:
	var g := _gather()
	if g != null and g.stealth != null:
		return g.stealth
	if session != null:
		var s_v: Variant = session.get(&"stealth_sim")
		if s_v is StealthSim:
			return s_v as StealthSim
	return null


func _pickpocket() -> PickpocketSim:
	var g := _gather()
	if g != null and g.pickpocket != null:
		return g.pickpocket
	if session != null:
		var p_v: Variant = session.get(&"pickpocket_sim")
		if p_v is PickpocketSim:
			return p_v as PickpocketSim
	return null


func _label_for(prefix: String, token: String) -> String:
	var key := "%s.%s" % [prefix, token]
	if strings.has_key(key):
		return t(key)
	return token.replace("_", " ").capitalize()


func _heist_locks(h: LockpickTrapStealthSim) -> Dictionary:
	if h == null:
		return {}
	var l_v: Variant = h.get(&"_locks")
	return l_v as Dictionary if l_v is Dictionary else {}


func _heist_traps(h: LockpickTrapStealthSim) -> Dictionary:
	if h == null:
		return {}
	var t_v: Variant = h.get(&"_traps")
	return t_v as Dictionary if t_v is Dictionary else {}


func _stealth_observer_summary(st: StealthSim) -> Dictionary:
	var worst_state := "unaware"
	var max_aw := 0.0
	var count := 0
	if st == null:
		return {"state": worst_state, "awareness": 0.0, "observer_count": 0}
	var oids := st.observers_by_id.keys()
	oids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	for oid_v: Variant in oids:
		count += 1
		var row := st.get_observer_alert(int(oid_v), player_slot)
		var aw := clampf(float(row.get("awareness", 0.0)), 0.0, 1.0)
		var st_name := String(row.get("state", "unaware"))
		if aw > max_aw or int(OBSERVER_RANK.get(st_name, 0)) > int(OBSERVER_RANK.get(worst_state, 0)):
			max_aw = maxf(max_aw, aw)
			if int(OBSERVER_RANK.get(st_name, 0)) >= int(OBSERVER_RANK.get(worst_state, 0)):
				worst_state = st_name
	return {"state": worst_state, "awareness": max_aw, "observer_count": count}


# ------------------------------------------------------------------ cards

func stealth_hud_card() -> Dictionary:
	var h := _heist()
	var g := _gather()
	var st := _stealth()
	if h == null and st == null:
		return card("heist.hud", t("heist.hud.title"), [t("error.action.not_ready")], status("idle"), false, t("error.action.not_ready"))

	var ind: Dictionary = h.get_slot_stealth_indicator(player_slot) if h != null else {}
	var h_st: Dictionary = h.get_slot_state(player_slot) if h != null else {}

	var glyph_id := String(ind.get("glyph_id", "closed_crescent_hidden"))
	var glyph_symbol := String(ind.get("symbol", "CRESCENT"))
	var lum_pct := clampi(int(ind.get("luminance_milli", 90)) / 10, 0, 100)
	var exp_pct := clampi(int(ind.get("exposure_milli", 90)) / 10, 0, 100)
	var in_shadow := bool(ind.get("in_shadow", true))
	var noise_db := int(ind.get("noise_db", int(h_st.get("last_noise_db", 0))))
	var obs_state := String(ind.get("guard_state", "unaware"))
	var obs_aw_pct := clampi(int(ind.get("awareness_milli", 0)) / 10, 0, 100)
	var floor_surface := String(h_st.get("surface", "moss_carpet"))
	var stance := String(h_st.get("stance", "crouch_creep"))
	var trap_warn := bool(ind.get("trap_warning", false))
	var det_traps := int(ind.get("detected_trap_count", 0))

	# Merge StealthSim light exposure, floor noise, and observer awareness when mounted
	var floor_noise_mult := 1.0
	if st != null:
		var act := st.get_actor_slot(player_slot)
		if not act.is_empty():
			var linfo := st.compute_light_exposure(player_slot, g.volume if g != null else null)
			var st_exp_pct := clampi(int(round(float(linfo.get("exposure", 0.14)) * 100.0)), 0, 100)
			var st_lum_pct := clampi(int(round(float(linfo.get("raw_light", 0.14)) * 100.0)), 0, 100)
			if ind.is_empty():
				lum_pct = st_lum_pct
				exp_pct = st_exp_pct
				in_shadow = st_lum_pct <= 26
				floor_surface = String(act.get("floor_material", floor_surface))
				stance = String(act.get("posture", stance))
			else:
				exp_pct = maxi(exp_pct, st_exp_pct)
			floor_noise_mult = float(StealthSim.FLOOR_NOISE_MULT.get(String(act.get("floor_material", "stone")), 1.0))
		var osum := _stealth_observer_summary(st)
		var st_obs_state := String(osum["state"])
		var st_obs_pct := clampi(int(round(float(osum["awareness"]) * 100.0)), 0, 100)
		if int(OBSERVER_RANK.get(st_obs_state, 0)) > int(OBSERVER_RANK.get(obs_state, 0)):
			obs_state = st_obs_state
		obs_aw_pct = maxi(obs_aw_pct, st_obs_pct)
		if ind.is_empty():
			if obs_state == "alerted" or obs_state == "searching":
				glyph_id = "open_eye_spotted"
			elif obs_state == "suspicious" or lum_pct >= 50:
				glyph_id = "half_diamond_caution"
			else:
				glyph_id = "closed_crescent_hidden"
			var gdesc := LockpickTrapStealthSim.get_glyph_descriptor(glyph_id)
			glyph_symbol = String(gdesc.get("symbol", glyph_symbol))

	var pick_tier := String(h_st.get("active_pick_tier", "iron_pick"))  # theme-lint: ok (LockpickTrapStealthSim pick tier)
	var pick_dur := int(h_st.get("pick_durability_milli", 0))
	var pick_max := maxi(1, int(h_st.get("pick_max_durability_milli", 1000)))
	var pick_pct := clampi(int(round(100.0 * float(pick_dur) / float(pick_max))), 0, 100) if not h_st.is_empty() else 100

	var g_row: Array = GLYPH_STATUS.get(glyph_id, ["info", "heist.glyph.hidden"])
	var badge := status(String(g_row[0]), String(g_row[1]))

	var lines: Array = [
		t("heist.hud.light_line", {
			"lum_pct": lum_pct,
			"exp_pct": exp_pct,
			"cover": t("heist.hud.in_shadow") if in_shadow else t("heist.hud.exposed"),
		}),
		t("heist.hud.acoustics_line", {
			"surface": _label_for("heist.surface", floor_surface),
			"stance": _label_for("heist.stance", stance),
			"db": noise_db,
		}),
		t("heist.hud.awareness_line", {
			"state": _label_for("heist.watch_state", obs_state),
			"pct": obs_aw_pct,
		}),
	]
	if h != null:
		lines.append(t("heist.hud.pick_line", {
			"pick": _label_for("heist.pick", pick_tier),
			"pct": pick_pct,
		}))
	if trap_warn:
		lines.append(tp("heist.hud.traps_near", det_traps))

	var c := card("heist.hud", t("heist.hud.title"), lines, badge, true)
	c["glyph_id"] = glyph_id
	c["glyph_symbol"] = glyph_symbol
	c["luminance_pct"] = lum_pct
	c["exposure_pct"] = exp_pct
	c["in_shadow"] = in_shadow
	c["noise_db"] = noise_db
	c["floor_surface"] = floor_surface
	c["floor_noise_mult"] = snappedf(floor_noise_mult, 0.01)
	c["stance"] = stance
	c["observer_state"] = obs_state
	c["observer_awareness_pct"] = obs_aw_pct
	c["active_pick_tier"] = pick_tier
	c["pick_durability_pct"] = pick_pct
	c["pick_inventory"] = (h_st.get("pick_inventory", {}) as Dictionary).duplicate(true) if h_st.get("pick_inventory") is Dictionary else {}
	c["trap_warning"] = trap_warn
	c["detected_trap_count"] = det_traps
	return c


func lock_cards() -> Array:
	var out: Array = []
	var h := _heist()
	var h_st: Dictionary = h.get_slot_state(player_slot) if h != null else {}
	var pick_tier := String(h_st.get("active_pick_tier", "iron_pick"))  # theme-lint: ok (LockpickTrapStealthSim pick tier)
	var pick_inv: Dictionary = h_st.get("pick_inventory", {}) if h_st.get("pick_inventory") is Dictionary else {}
	var has_picks := int(pick_inv.get(pick_tier, 0)) > 0

	var live_locks := _heist_locks(h)
	if not live_locks.is_empty():
		var lkeys := live_locks.keys()
		lkeys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
		for lk_v: Variant in lkeys:
			var lid := String(lk_v)
			var lk: Dictionary = live_locks[lk_v]
			var tier := String(lk.get("tier", "padlock_iron"))  # theme-lint: ok (LockpickTrapStealthSim tier id)
			var pin_count := int(lk.get("pin_count", 2))
			var set_pins := mini(pin_count, int(lk.get("active_pin_index", 0)))
			var unlocked := bool(lk.get("unlocked", false))
			var ward_req := bool(lk.get("ward_required", false))
			var ward_disp := bool(lk.get("ward_dispelled", true))
			var torque_pct := clampi(int(lk.get("last_torque_milli", 0)) / 10, 0, 100)
			var tspec: Dictionary = LockpickTrapStealthSim.LOCK_TIERS.get(tier, {})
			var ideal_torque_pct := clampi(int(tspec.get("ideal_torque_milli", 500)) / 10, 0, 100)

			var lines: Array = [
				t("heist.lock.pins_line", {"set": set_pins, "total": pin_count, "pick": _label_for("heist.pick", pick_tier)}),
				t("heist.lock.tension_line", {"torque_pct": torque_pct, "ideal_pct": ideal_torque_pct}),
			]
			if ward_req:
				lines.append(t("heist.lock.ward_dispelled") if ward_disp else t("heist.lock.ward_active", {"dc": int(lk.get("ward_dc_milli", 650)) / 10}))

			var badge := status("ready", "heist.lock.unlocked") if unlocked else (status("warning", "heist.lock.warded") if (ward_req and not ward_disp) else status("active", "heist.lock.locked"))
			var enabled := not unlocked and (has_picks or (ward_req and not ward_disp))
			var why := ""
			if not unlocked and not has_picks and not (ward_req and not ward_disp):
				badge = status("blocked", "heist.lock.no_picks")
				why = t("heist.lock.no_picks_reason")

			var actions: Array[String] = []
			if not unlocked:
				actions.append("heist_lockpick_tension")
				actions.append("heist_equip_pick")
				if ward_req and not ward_disp:
					actions.append("heist_ward_check")

			var c := card("heist.lock.%s" % lid, String(lk.get("label", _label_for("heist.lock_tier", tier))), lines, badge, enabled, why)
			c["live"] = true
			c["lock_id"] = lid
			c["tier"] = tier
			c["pin_count"] = pin_count
			c["pins_set"] = set_pins
			c["pick_tier"] = pick_tier
			c["torque_pct"] = torque_pct
			c["ideal_torque_pct"] = ideal_torque_pct
			c["ward_required"] = ward_req
			c["ward_dispelled"] = ward_disp
			c["unlocked"] = unlocked
			c["value_cp"] = int(lk.get("value_cp", 0))
			c["actions"] = actions
			out.append(c)
		return out

	# No live locks mounted yet: expose the 5 canonical lock tiers as reference cards
	for tier: String in LockpickTrapStealthSim.LOCK_TIER_ORDER:
		var tspec: Dictionary = LockpickTrapStealthSim.LOCK_TIERS.get(tier, {})
		var pin_count := int(tspec.get("pin_count", 2))
		var ward_req := bool(tspec.get("ward_required", false))
		var ideal_torque_pct := clampi(int(tspec.get("ideal_torque_milli", 500)) / 10, 0, 100)
		var lines: Array = [
			t("heist.lock.pins_line", {"set": 0, "total": pin_count, "pick": _label_for("heist.pick", pick_tier)}),
			t("heist.lock.tension_line", {"torque_pct": 0, "ideal_pct": ideal_torque_pct}),
		]
		if ward_req:
			lines.append(t("heist.lock.ward_active", {"dc": int(tspec.get("ward_dc_milli", 650)) / 10}))
		var badge := status("warning", "heist.lock.warded") if ward_req else status("info", "heist.lock.tier_ref")
		var c := card("heist.lock.tier.%s" % tier, _label_for("heist.lock_tier", tier), lines, badge, h != null, "" if h != null else t("error.action.not_ready"))
		c["live"] = false
		c["lock_id"] = ""
		c["tier"] = tier
		c["pin_count"] = pin_count
		c["pins_set"] = 0
		c["pick_tier"] = pick_tier
		c["ideal_torque_pct"] = ideal_torque_pct
		c["ward_required"] = ward_req
		c["ward_dispelled"] = not ward_req
		c["unlocked"] = false
		c["actions"] = ["heist_equip_pick"]
		out.append(c)
	return out


func trap_cards() -> Array:
	var out: Array = []
	var h := _heist()
	if h == null:
		return out
	var h_st := h.get_slot_state(player_slot)
	var salvage: Dictionary = h_st.get("salvage_inventory", {}) if h_st.get("salvage_inventory") is Dictionary else {}
	var traps := _heist_traps(h)
	var tkeys := traps.keys()
	tkeys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))

	for tk_v: Variant in tkeys:
		var tid := String(tk_v)
		var tr: Dictionary = traps[tk_v]
		var ttype := String(tr.get("trap_type", "tripwire_crossbow"))  # theme-lint: ok (LockpickTrapStealthSim trap id)
		var st_str := String(tr.get("state", "armed"))
		var req_steps := maxi(1, int(tr.get("steps_required", 2)))
		var steps_map: Dictionary = tr.get("steps_done_by_slot", {}) if tr.get("steps_done_by_slot") is Dictionary else {}
		var done_steps := int(steps_map.get(player_slot, 0))
		var det_slots: Array = tr.get("detected_by_slots", []) if tr.get("detected_by_slots") is Array else []
		var detected := player_slot in det_slots
		var sp: Dictionary = LockpickTrapStealthSim.TRAP_SPECS.get(ttype, {})
		var salvage_id := String(sp.get("salvage_item", ""))
		var salvage_have := int(salvage.get(salvage_id, 0))

		var lines: Array = [
			t("heist.trap.progress_line", {"done": done_steps, "total": req_steps, "state": _label_for("heist.trap_state", st_str)}),
			t("heist.trap.salvage_line", {"part": _label_for("heist.salvage", salvage_id), "have": salvage_have}),
		]
		var badge := status("caution", "heist.trap.undetected")
		var actions: Array[String] = []
		var enabled := false
		if st_str == "disarmed":
			badge = status("ready", "heist.trap.disarmed")
		elif st_str == "triggered":
			badge = status("critical", "heist.trap.triggered")
		elif detected:
			badge = status("warning", "heist.trap.armed_spotted")
			enabled = true
			actions = ["heist_disarm_trap"]
		else:
			enabled = true
			actions = ["heist_detect_trap"]

		var c := card("heist.trap.%s" % tid, String(tr.get("label", _label_for("heist.trap_type", ttype))), lines, badge, enabled)
		c["trap_id"] = tid
		c["trap_type"] = ttype
		c["state"] = st_str
		c["detected"] = detected
		c["steps_done"] = done_steps
		c["steps_required"] = req_steps
		c["salvage_item"] = salvage_id
		c["salvage_owned"] = salvage_have
		c["actions"] = actions
		out.append(c)
	return out


func pickpocket_card() -> Dictionary:
	var pp := _pickpocket()
	var g := _gather()
	if pp == null and g == null:
		return card("heist.pickpocket", t("heist.pickpocket.title"), [t("error.action.not_ready")], status("idle"), false, t("error.action.not_ready"))

	var pockets_summary: Array = []
	var total_items := 0
	if pp != null:
		var nkeys := pp.pockets_by_npc_id.keys()
		nkeys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
		for nk_v: Variant in nkeys:
			var nid := int(nk_v)
			var arr: Array = pp.pockets_by_npc_id[nk_v]
			if arr.is_empty():
				continue
			total_items += arr.size()
			var item_ids: Array[String] = []
			for it_v: Variant in arr:
				if it_v is Dictionary:
					item_ids.append(String((it_v as Dictionary).get("item_id", "")))
			pockets_summary.append({
				"npc_id": nid,
				"item_count": arr.size(),
				"item_ids": item_ids,
			})

	var ledger: Dictionary = g.get_slot_ledger(player_slot) if g != null else {}
	var stolen_arr: Array = ledger.get("stolen_items", []) if ledger.get("stolen_items") is Array else []
	var stolen_n := stolen_arr.size()
	var heat_bounty := pp.get_slot_bounty(player_slot) if pp != null else 0
	var pp_crimes := pp.get_crimes_for_slot(player_slot).size() if pp != null else 0
	var ledger_crimes := int(ledger.get("crimes_committed", 0))
	var crimes_total := maxi(pp_crimes, ledger_crimes)
	var attempts := int(pp.attempt_seq_by_slot.get(player_slot, 0)) if pp != null else 0

	var lines: Array = [
		t("heist.pickpocket.targets_line", {"targets": pockets_summary.size(), "items": total_items}),
		tp("heist.pickpocket.stolen_count", stolen_n),
		t("heist.pickpocket.heat_line", {"bounty": heat_bounty, "crimes": crimes_total}),
	]
	var badge := status("idle", "heist.pickpocket.no_targets")
	if heat_bounty > 0 or crimes_total > 0:
		badge = status("critical", "heist.pickpocket.hot")
	elif stolen_n > 0:
		badge = status("active", "heist.pickpocket.carrying_loot")
	elif not pockets_summary.is_empty():
		badge = status("ready", "heist.pickpocket.ready")

	var c := card("heist.pickpocket", t("heist.pickpocket.title"), lines, badge, pp != null)
	c["target_count"] = pockets_summary.size()
	c["pocket_item_count"] = total_items
	c["pockets"] = pockets_summary
	c["stolen_count"] = stolen_n
	c["attempts"] = attempts
	c["heat_bounty"] = heat_bounty
	c["crimes_count"] = crimes_total
	c["actions"] = ["stealth_pickpocket", "stealth_plant"]
	return c


# ------------------------------------------------------------------ actions (CommandBus)

func heist_equip_pick(pick_tier: String) -> Dictionary:
	return submit("heist_equip_pick", {"pick_tier": pick_tier})


func heist_lockpick_tension(lock_id: String, pick_angle_mdeg: int, tension_torque_milli: int, extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["lock_id"] = lock_id
	args["pick_angle_mdeg"] = pick_angle_mdeg
	args["tension_torque_milli"] = tension_torque_milli
	return submit("heist_lockpick_tension", args)


func heist_ward_check(lock_id: String, ward_attunement_milli: int = -1) -> Dictionary:
	var args: Dictionary = {"lock_id": lock_id}
	if ward_attunement_milli >= 0:
		args["ward_attunement_milli"] = ward_attunement_milli
	return submit("heist_ward_check", args)


func heist_detect_trap(trap_id: String) -> Dictionary:
	return submit("heist_detect_trap", {"trap_id": trap_id})


func heist_disarm_trap(trap_id: String, extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["trap_id"] = trap_id
	return submit("heist_disarm_trap", args)


func stealth_pickpocket(npc_id: int, item_id: String, skill: int = -1) -> Dictionary:
	var args: Dictionary = {"npc_id": npc_id, "item_id": item_id}
	if skill >= 0:
		args["skill"] = skill
	return submit("stealth_pickpocket", args)


func stealth_plant(npc_id: int, item_id: String, skill: int = -1) -> Dictionary:
	var args: Dictionary = {"npc_id": npc_id, "item_id": item_id}
	if skill >= 0:
		args["skill"] = skill
	return submit("stealth_plant", args)


func snapshot() -> Dictionary:
	var h := _heist()
	var h_st: Dictionary = h.get_slot_state(player_slot) if h != null else {}
	var salvage: Dictionary = (h_st.get("salvage_inventory", {}) as Dictionary).duplicate(true) if h_st.get("salvage_inventory") is Dictionary else {}
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"stealth_hud": stealth_hud_card(),
		"locks": lock_cards(),
		"traps": trap_cards(),
		"pickpocket": pickpocket_card(),
		"salvage_inventory": salvage,
	}

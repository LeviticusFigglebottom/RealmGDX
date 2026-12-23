class_name CraftingWorkshopModel
extends SessionCardsModel
## Headless Crafting Workshop, Interactive Bench, Exotic Hearths, Enchanting, Reserved Crafts &
## Guild Commissions Panel Model (G-1, G-2, G-3, G-6, G-34, G-35).
##
## Binds live (duck-typed, null-safe) to:
##   - `ValleySession.m9_world.item_ledger` (`ItemLedger`: patterns, discovery mode, skills, items)
##   - `ValleySession.m9_world.alchemy_forge` (`M9AlchemyForge`: standard/deep brewing & exotic hearths)
##   - `ValleySession.hub_cc.craft` (`SimpleCraftSim`: live anvil/heat/quench & pot/stir/pull sessions)
##   - `ValleySession.m13_session.crafts` (`EnchantingReservedCrafts`: enchanting, 6 reserved crafts, commissions)
##
## Every mutation routes strictly through `ValleySession.submit_sim_command()` (`SessionCardsModel.submit()`).
## MULTIPLAYER_READY: strictly per `player_slot`; zero Nodes, zero Controls, zero singletons, zero raw RNG.

const FORMAT := "realm-crafting-workshop-model/1"

const STATION_ORDER: Array[String] = [
	"forge",  # theme-lint: ok (canonical station id)
	"cook",
	"alchemy",
	"exotic",
	"enchant",
	"reserved",
]

const STATION_LABEL_KEYS := {
	"forge": "workshop.station.metalwork",  # theme-lint: ok (canonical station id key)
	"cook": "workshop.station.cook",
	"alchemy": "workshop.station.alchemy",
	"exotic": "workshop.station.exotic",
	"enchant": "workshop.station.enchant",
	"reserved": "workshop.station.reserved",
}


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


# ------------------------------------------------------------------ backend readers (duck-typed & null-safe)

func _m9() -> M9WorldState:
	if session == null:
		return null
	var m9_v: Variant = session.get(&"m9_world")
	return m9_v as M9WorldState if m9_v is M9WorldState else null


func _ledger() -> ItemLedger:
	var m9 := _m9()
	if m9 != null and m9.item_ledger != null:
		return m9.item_ledger
	if session != null:
		var led_v: Variant = session.get(&"item_ledger")
		if led_v is ItemLedger:
			return led_v as ItemLedger
	return null


func _alchemy_forge() -> M9AlchemyForge:
	var m9 := _m9()
	return m9.alchemy_forge if (m9 != null and m9.alchemy_forge != null) else null


func _cc() -> CcSession:
	if session == null:
		return null
	if session.has_method(&"ensure_hub_models"):
		session.call(&"ensure_hub_models", player_slot)
	var cc_v: Variant = session.get(&"hub_cc")
	return cc_v as CcSession if cc_v is CcSession else null


func _simple_craft() -> SimpleCraftSim:
	var cc := _cc()
	return cc.craft if (cc != null and cc.craft != null) else null


func _m13_crafts() -> EnchantingReservedCrafts:
	if session == null:
		return null
	var m13_v: Variant = session.get(&"m13_session")
	if m13_v == null and session.has_method(&"ensure_m13_session"):
		m13_v = session.call(&"ensure_m13_session", player_slot)
	if m13_v == null:
		return null
	if m13_v is M13Session:
		return (m13_v as M13Session).crafts
	if m13_v is Object:
		var obj := m13_v as Object
		var c_v: Variant = obj.get(&"crafts")
		if c_v is EnchantingReservedCrafts:
			return c_v as EnchantingReservedCrafts
		var e_v: Variant = obj.get(&"enchanting")
		if e_v is EnchantingReservedCrafts:
			return e_v as EnchantingReservedCrafts
	return null


func _label_for(prefix: String, token: String) -> String:
	var key := "%s.%s" % [prefix, token]
	if strings.has_key(key):
		return t(key)
	return token.replace("_", " ").capitalize()


func _station_title(station_id: String) -> String:
	var key := String(STATION_LABEL_KEYS.get(station_id, "workshop.station.cook"))
	return t(key)


func _cook_stage_for(sess: Dictionary) -> String:
	var temp := float(sess.get("pot_temp_c", 22.0))
	var lo := float(sess.get("cook_lo_c", 95.0))
	var prog := float(sess.get("doneness_progress", 0.0))
	var scorch := float(sess.get("scorch_accum", 0.0))
	if scorch >= 0.85 or prog > 1.22:
		return "burnt"
	if temp < lo * 0.92 or prog < 0.55:
		return "underdone"
	if prog <= 1.00 and scorch < 0.55:
		return "done"
	return "overdone"


# ------------------------------------------------------------------ cards

func summary_card() -> Dictionary:
	var led := _ledger()
	var af := _alchemy_forge()
	var sc := _simple_craft()
	var ec := _m13_crafts()
	if led == null and af == null and sc == null and ec == null:
		return card("workshop.summary", t("workshop.title"), [t("error.action.not_ready")], status("idle"), false, t("error.action.not_ready"))

	var led_st: Dictionary = led.slot_state(player_slot) if (led != null and led.is_slot_active(player_slot)) else {}
	var kn: Dictionary = led_st.get("knowledge", {}) if led_st.get("knowledge") is Dictionary else {}
	var skills_map: Dictionary = kn.get("skills", {}) if kn.get("skills") is Dictionary else {}
	var items_map: Dictionary = led_st.get("items", {}) if led_st.get("items") is Dictionary else {}
	var patterns: Array = kn.get("known_patterns", []) if kn.get("known_patterns") is Array else []
	var quirks: Array = kn.get("discovered_quirks", []) if kn.get("discovered_quirks") is Array else []
	var discovery_mode := String(kn.get("discovery_mode", "journal"))

	var af_st: Dictionary = af.get_slot_state(player_slot) if af != null else {}
	var complexity_mode := String(af_st.get("complexity_mode", af.complexity_mode if af != null else "standard"))
	var brews_done := int(af_st.get("brews_completed", 0))
	var exotic_done := int(af_st.get("forges_completed", 0))  # theme-lint: ok (M9AlchemyForge field)
	var discovered_exotics: Array = (af_st.get("discovered_exotic_forges", []) as Array).duplicate() if af_st.get("discovered_exotic_forges") is Array else []  # theme-lint: ok (M9AlchemyForge field)

	var ec_st: Dictionary = ec.get_slot_state(player_slot) if ec != null else {}
	var enchanted_ids: Array = ec_st.get("enchanted_item_ids", []) if ec_st.get("enchanted_item_ids") is Array else []
	var reserved_ids: Array = ec_st.get("crafted_item_ids", []) if ec_st.get("crafted_item_ids") is Array else []
	var comms: Dictionary = ec_st.get("commissions", {}) if ec_st.get("commissions") is Dictionary else {}
	var cur_tick := ec.current_tick if ec != null else 0
	var active_comms := 0
	var ready_comms := 0
	for cid_v: Variant in comms.keys():
		var cd: Variant = comms[cid_v]
		if cd is Dictionary and String((cd as Dictionary).get("status", "")) != "collected":
			active_comms += 1
			if cur_tick >= int((cd as Dictionary).get("ready_tick", 0)):
				ready_comms += 1

	var forge_sess: Dictionary = sc.get_forge_session(player_slot) if sc != null else {}
	var cook_sess: Dictionary = sc.get_cook_session(player_slot) if sc != null else {}
	var has_live := not forge_sess.is_empty() or not cook_sess.is_empty()

	var lines: Array = [
		purse_line(),
		t("workshop.modes_line", {
			"complexity": _label_for("workshop.complexity", complexity_mode),
			"discovery": _label_for("workshop.discovery", discovery_mode),
		}),
		tp("workshop.items_in_satchel", items_map.size()),
		t("workshop.arcane_reserved_line", {
			"enchanted": enchanted_ids.size(),
			"reserved": reserved_ids.size(),
			"patterns": patterns.size(),
		}),
	]
	if active_comms > 0:
		lines.append(tp("workshop.commissions_active", active_comms))
	if ready_comms > 0:
		lines.append(tp("workshop.commissions_ready", ready_comms))
	if has_live:
		lines.append(t("workshop.bench_live_notice"))

	var badge := status("ready", "workshop.status.ready")
	if has_live:
		badge = status("active", "workshop.status.working")
	elif ready_comms > 0:
		badge = status("active", "workshop.status.pickup_ready")

	var ec_skills: Dictionary = ec_st.get("skills", {}) if ec_st.get("skills") is Dictionary else {}
	var merged_skills := {
		"craft": int(round(float(skills_map.get("craft", af_st.get("craft_skill", 40.0))))),
		"cooking": int(round(float(skills_map.get("cooking", 40.0)))),
		"alchemy": int(round(float(skills_map.get("alchemy", af_st.get("alchemy_skill", 35.0))))),
		"enchanting": int(round(float(ec_skills.get("enchanting", 60.0)))),
	}

	var c := card("workshop.summary", t("workshop.title"), lines, badge, true)
	c["complexity_mode"] = complexity_mode
	c["discovery_mode"] = discovery_mode
	c["skills"] = merged_skills
	c["item_count"] = items_map.size()
	c["known_pattern_count"] = patterns.size()
	c["quirk_count"] = quirks.size()
	c["brews_completed"] = brews_done
	c["forges_completed"] = exotic_done  # theme-lint: ok (M9AlchemyForge field)
	c["enchanted_count"] = enchanted_ids.size()
	c["reserved_crafted_count"] = reserved_ids.size()
	c["active_commissions"] = active_comms
	c["ready_commissions"] = ready_comms
	c["has_interactive_session"] = has_live
	c["discovered_exotic_forges"] = discovered_exotics  # theme-lint: ok (M9AlchemyForge field)
	return c


func station_cards() -> Array:
	var out: Array = []
	var led := _ledger()
	var af := _alchemy_forge()
	var sc := _simple_craft()
	var ec := _m13_crafts()

	var led_st: Dictionary = led.slot_state(player_slot) if (led != null and led.is_slot_active(player_slot)) else {}
	var kn: Dictionary = led_st.get("knowledge", {}) if led_st.get("knowledge") is Dictionary else {}
	var skills_map: Dictionary = kn.get("skills", {}) if kn.get("skills") is Dictionary else {}
	var af_st: Dictionary = af.get_slot_state(player_slot) if af != null else {}
	var ec_st: Dictionary = ec.get_slot_state(player_slot) if ec != null else {}
	var ec_skills: Dictionary = ec_st.get("skills", {}) if ec_st.get("skills") is Dictionary else {}
	var forge_sess: Dictionary = sc.get_forge_session(player_slot) if sc != null else {}
	var cook_sess: Dictionary = sc.get_cook_session(player_slot) if sc != null else {}

	for sid: String in STATION_ORDER:
		var lines: Array = []
		var badge := status("idle")
		var enabled := false
		var why := ""
		var extra: Dictionary = {"station_id": sid}

		match sid:
			"forge":  # theme-lint: ok (canonical station id)
				var sk := int(round(float(skills_map.get("craft", 40.0))))
				var done_n := int(led_st.get("craft_serial", 0))
				var live := not forge_sess.is_empty()
				enabled = led != null or sc != null
				if not enabled:
					why = t("error.action.not_ready")
				else:
					badge = status("active", "workshop.status.working") if live else status("ready", "workshop.status.ready")
				lines = [
					t("workshop.station.skill_line", {"skill": sk}),
					tp("workshop.station.completed_count", done_n),
				]
				if live:
					lines.append(t("workshop.station.session_active"))
				extra["skill"] = sk
				extra["completed_count"] = done_n
				extra["active"] = live
				extra["actions"] = ["forge_item", "forge_start"]  # theme-lint: ok (CommandOps ids)

			"cook":
				var sk := int(round(float(skills_map.get("cooking", 40.0))))
				var done_n := int(led_st.get("meal_serial", 0))
				var live := not cook_sess.is_empty()
				enabled = led != null or sc != null
				if not enabled:
					why = t("error.action.not_ready")
				else:
					badge = status("active", "workshop.status.working") if live else status("ready", "workshop.status.ready")
				lines = [
					t("workshop.station.skill_line", {"skill": sk}),
					tp("workshop.station.completed_count", done_n),
				]
				if live:
					lines.append(t("workshop.station.session_active"))
				extra["skill"] = sk
				extra["completed_count"] = done_n
				extra["active"] = live
				extra["actions"] = ["cook_dish", "cook_start"]

			"alchemy":
				var sk := int(round(float(skills_map.get("alchemy", af_st.get("alchemy_skill", 35.0)))))
				var brews := int(af_st.get("brews_completed", 0))
				var hazards := int(af_st.get("hazards_triggered", 0))
				var mode := String(af_st.get("complexity_mode", af.complexity_mode if af != null else "standard"))
				enabled = led != null or af != null
				if not enabled:
					why = t("error.action.not_ready")
				else:
					badge = status("warning", "workshop.status.hazard_logged") if hazards > 0 else status("ready", "workshop.status.ready")
				lines = [
					t("workshop.station.skill_line", {"skill": sk}),
					t("workshop.station.alchemy_line", {"brews": brews, "mode": _label_for("workshop.complexity", mode)}),
				]
				if hazards > 0:
					lines.append(tp("workshop.station.hazards_count", hazards))
				var archs: Array[String] = []
				for ak: Variant in M9AlchemyForge.BREW_ARCHETYPES.keys():
					archs.append(String(ak))
				archs.sort()
				extra["skill"] = sk
				extra["completed_count"] = brews
				extra["hazards_triggered"] = hazards
				extra["complexity_mode"] = mode
				extra["archetypes"] = archs
				extra["active"] = false
				extra["actions"] = ["brew_potion", "m9_brew"]  # theme-lint: ok (CommandOps id)

			"exotic":
				var sk := int(round(float(af_st.get("craft_skill", skills_map.get("craft", 40.0)))))
				var ex_done := int(af_st.get("forges_completed", 0))  # theme-lint: ok (M9AlchemyForge field)
				var disc: Array = (af_st.get("discovered_exotic_forges", []) as Array).duplicate() if af_st.get("discovered_exotic_forges") is Array else []  # theme-lint: ok (M9AlchemyForge field)
				var presets: Array[String] = []
				for pk: Variant in M9AlchemyForge.EXOTIC_FORGE_PRESETS.keys():
					presets.append(String(pk))
				presets.sort()
				enabled = af != null
				if not enabled:
					why = t("error.action.not_ready")
				else:
					badge = status("active", "workshop.status.discovered") if not disc.is_empty() else status("info", "workshop.status.site_gated")
				lines = [
					t("workshop.station.skill_line", {"skill": sk}),
					t("workshop.station.exotic_line", {"discovered": disc.size(), "total": presets.size()}),
					tp("workshop.station.completed_count", ex_done),
				]
				extra["skill"] = sk
				extra["completed_count"] = ex_done
				extra["discovered_exotics"] = disc
				extra["preset_ids"] = presets
				extra["active"] = not disc.is_empty()
				extra["actions"] = ["m9_exotic_forge"]  # theme-lint: ok (CommandOps id)

			"enchant":
				var sk := int(round(float(ec_skills.get("enchanting", 60.0))))
				var eids: Array = ec_st.get("enchanted_item_ids", []) if ec_st.get("enchanted_item_ids") is Array else []
				var rmap: Dictionary = ec_st.get("reagents", {}) if ec_st.get("reagents") is Dictionary else {}
				var total_reagents := 0
				for rv: Variant in rmap.values():
					total_reagents += int(rv)
				var backlash := int(ec_st.get("backlash_count", 0))
				enabled = ec != null
				if not enabled:
					why = t("error.action.not_ready")
				elif total_reagents <= 0:
					badge = status("caution", "workshop.status.low_reagents")
				elif backlash > 0:
					badge = status("warning", "workshop.status.backlash_seen")
				else:
					badge = status("ready", "workshop.status.ready")
				lines = [
					t("workshop.station.skill_line", {"skill": sk}),
					t("workshop.station.enchant_line", {"bound": eids.size(), "reagents": total_reagents}),
				]
				if backlash > 0:
					lines.append(tp("workshop.station.backlash_count", backlash))
				extra["skill"] = sk
				extra["completed_count"] = eids.size()
				extra["reagents"] = rmap.duplicate(true)
				extra["total_reagents"] = total_reagents
				extra["backlash_count"] = backlash
				extra["active"] = not eids.is_empty()
				extra["actions"] = ["m13_enchant_item"]

			"reserved":
				var cids: Array = ec_st.get("crafted_item_ids", []) if ec_st.get("crafted_item_ids") is Array else []
				var avg_sk := 0.0
				var sub_skills: Dictionary = {}
				for ck: String in EnchantingReservedCrafts.RESERVED_CRAFTS:
					var val := float(ec_skills.get(ck, 58.0))
					sub_skills[ck] = int(round(val))
					avg_sk += val
				var mean_sk := int(round(avg_sk / float(maxi(1, EnchantingReservedCrafts.RESERVED_CRAFTS.size()))))
				enabled = ec != null
				if not enabled:
					why = t("error.action.not_ready")
				else:
					badge = status("active", "workshop.status.stocked") if not cids.is_empty() else status("ready", "workshop.status.ready")
				lines = [
					t("workshop.station.reserved_crafts_line", {"crafts": EnchantingReservedCrafts.RESERVED_CRAFTS.size(), "skill": mean_sk}),
					tp("workshop.station.completed_count", cids.size()),
				]
				extra["skill"] = mean_sk
				extra["completed_count"] = cids.size()
				extra["craft_skills"] = sub_skills
				extra["reserved_crafts"] = EnchantingReservedCrafts.RESERVED_CRAFTS.duplicate()
				extra["active"] = not cids.is_empty()
				extra["actions"] = ["m13_craft_reserved", "m13_place_commission"]

		var c := card("workshop.station.%s" % sid, _station_title(sid), lines, badge, enabled, why)
		for k: Variant in extra.keys():
			c[k] = extra[k]
		out.append(c)
	return out


func interactive_session_card() -> Dictionary:
	var sc := _simple_craft()
	if sc == null:
		return card("workshop.interactive", t("workshop.interactive.title"), [t("error.action.not_ready")], status("idle"), false, t("error.action.not_ready"))

	var forge_sess := sc.get_forge_session(player_slot)
	var cook_sess := sc.get_cook_session(player_slot)
	var done_forges := (sc.completed_forges_by_slot.get(player_slot, []) as Array).size()
	var done_cooks := (sc.completed_cooks_by_slot.get(player_slot, []) as Array).size()

	if not forge_sess.is_empty():
		var temp := snappedf(float(forge_sess.get("billet_temp_c", 25.0)), 1.0)
		var lo := snappedf(float(forge_sess.get("work_c_lo", 750.0)), 1.0)
		var hi := snappedf(float(forge_sess.get("work_c_hi", 1100.0)), 1.0)
		var in_win := temp >= lo and temp <= hi
		var gauge_pct := clampi(int(round(float(forge_sess.get("gauge_pos", 0.0)) * 100.0)), 0, 100)
		var strikes := (forge_sess.get("strikes", []) as Array).size()
		var target := int(forge_sess.get("target_strikes", 5))
		var phase := String(forge_sess.get("phase", "heating"))
		var reheats := int(forge_sess.get("reheat_count", 0))

		var badge := status("active", "workshop.interactive.in_window")
		if temp > hi:
			badge = status("warning", "workshop.interactive.overheated")
		elif not in_win:
			badge = status("caution", "workshop.interactive.heating")

		var lines: Array = [
			t("workshop.interactive.metal_temp_line", {
				"temp": int(round(temp)),
				"lo": int(round(lo)),
				"hi": int(round(hi)),
				"heat": t(_heat_key(temp, lo, hi)),
			}),
			t("workshop.interactive.metal_strikes_line", {
				"done": strikes,
				"target": target,
				"gauge_pct": gauge_pct,
			}),
			t("workshop.interactive.metal_phase_line", {
				"phase": _label_for("workshop.phase", phase),
				"reheats": reheats,
			}),
		]
		var c := card("workshop.interactive", t("workshop.interactive.metal_title"), lines, badge, true)
		c["active_kind"] = "forge"  # theme-lint: ok (SimpleCraftSim session kind)
		c["in_heat_window"] = in_win
		c["billet_temp_c"] = temp
		c["work_c_lo"] = lo
		c["work_c_hi"] = hi
		c["gauge_pos"] = float(forge_sess.get("gauge_pos", 0.0))
		c["strikes_done"] = strikes
		c["target_strikes"] = target
		c["phase"] = phase
		c["reheat_count"] = reheats
		c["forge_session"] = forge_sess  # theme-lint: ok (SimpleCraftSim state key)
		c["cook_session"] = {}
		c["completed_forges"] = done_forges  # theme-lint: ok (SimpleCraftSim state key)
		c["completed_cooks"] = done_cooks
		c["actions"] = ["forge_step", "forge_strike", "forge_quench"]  # theme-lint: ok (CommandOps ids)
		return c

	if not cook_sess.is_empty():
		var temp := snappedf(float(cook_sess.get("pot_temp_c", 22.0)), 1.0)
		var lo := snappedf(float(cook_sess.get("cook_lo_c", 95.0)), 1.0)
		var hi := snappedf(float(cook_sess.get("cook_hi_c", 100.0)), 1.0)
		var done_pct := clampi(int(round(float(cook_sess.get("doneness_progress", 0.0)) * 100.0)), 0, 200)
		var scorch_pct := clampi(int(round(float(cook_sess.get("scorch_accum", 0.0)) * 100.0)), 0, 200)
		var stirs := int(cook_sess.get("stir_count", 0))
		var ings := (cook_sess.get("ingredients", []) as Array).size()
		var stage := _cook_stage_for(cook_sess)

		var badge := status("active", "workshop.cook_stage.underdone")
		if stage == "done":
			badge = status("ready", "workshop.cook_stage.done")
		elif stage == "overdone":
			badge = status("warning", "workshop.cook_stage.overdone")
		elif stage == "burnt":
			badge = status("critical", "workshop.cook_stage.burnt")

		var lines: Array = [
			t("workshop.interactive.cook_temp_line", {
				"temp": int(round(temp)),
				"lo": int(round(lo)),
				"hi": int(round(hi)),
				"heat": t(_heat_key(temp, lo, hi)),
			}),
			t("workshop.interactive.cook_progress_line", {
				"done_pct": done_pct,
				"scorch_pct": scorch_pct,
				"stirs": stirs,
			}),
			tp("workshop.interactive.cook_ingredients", ings),
		]
		var c := card("workshop.interactive", t("workshop.interactive.cook_title"), lines, badge, true)
		c["active_kind"] = "cook"
		c["pot_temp_c"] = temp
		c["cook_lo_c"] = lo
		c["cook_hi_c"] = hi
		c["doneness_pct"] = done_pct
		c["scorch_pct"] = scorch_pct
		c["stir_count"] = stirs
		c["ingredient_count"] = ings
		c["cook_stage"] = stage
		c["forge_session"] = {}  # theme-lint: ok (SimpleCraftSim state key)
		c["cook_session"] = cook_sess
		c["completed_forges"] = done_forges  # theme-lint: ok (SimpleCraftSim state key)
		c["completed_cooks"] = done_cooks
		c["actions"] = ["cook_step", "cook_stir", "cook_pull"]
		return c

	var idle_lines: Array = [
		t("workshop.interactive.idle_line"),
		t("workshop.interactive.history_line", {"metal": done_forges, "dishes": done_cooks}),
	]
	var c0 := card("workshop.interactive", t("workshop.interactive.title"), idle_lines, status("idle", "workshop.interactive.idle_badge"), true)
	c0["active_kind"] = ""
	c0["forge_session"] = {}  # theme-lint: ok (SimpleCraftSim state key)
	c0["cook_session"] = {}
	c0["completed_forges"] = done_forges  # theme-lint: ok (SimpleCraftSim state key)
	c0["completed_cooks"] = done_cooks
	c0["actions"] = ["forge_start", "cook_start"]  # theme-lint: ok (CommandOps id)
	return c0


func commission_cards() -> Array:
	var out: Array = []
	var ec := _m13_crafts()
	var ec_st: Dictionary = ec.get_slot_state(player_slot) if ec != null else {}
	var comms: Dictionary = ec_st.get("commissions", {}) if ec_st.get("commissions") is Dictionary else {}
	var cur_tick := ec.current_tick if ec != null else 0

	var cids := comms.keys()
	cids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	for cid_v: Variant in cids:
		var cid := int(cid_v)
		var cm: Dictionary = comms[cid_v]
		var st_str := String(cm.get("status", "in_progress"))
		var ready_tick := int(cm.get("ready_tick", 0))
		var ticks_left := maxi(0, ready_tick - cur_tick)
		var hours_left := int(ceil(float(ticks_left) / 60.0))
		var craft_k := String(cm.get("craft", "weaving"))
		var master_name := String(cm.get("master_name", ""))
		var place := String(cm.get("settlement", ""))
		var fee_paid := int(cm.get("fee_paid", 0))
		var inscr := String(cm.get("inscription", ""))

		var lines: Array = [
			t("workshop.commission.craft_line", {
				"craft": _label_for("workshop.reserved", craft_k),
				"place": place,
			}),
			t("workshop.commission.fee_paid_line", {"fee": VoiceWords.money(int(fee_paid))}),
		]
		var badge := status("active", "workshop.commission.in_progress")
		var can_collect := false
		if st_str == "collected":
			badge = status("info", "workshop.commission.collected")
			lines.append(t("workshop.commission.collected_line"))
		elif ticks_left <= 0:
			badge = status("ready", "workshop.commission.ready")
			can_collect = EnchantingReservedCrafts.GUILD_MASTERS.has(String(cm.get("master_id", "")))   # else it is fetched where it was ordered
			lines.append(t("workshop.commission.ready_line"))
		else:
			lines.append(tp("workshop.commission.hours_left", maxi(1, hours_left)))
		if inscr != "":
			lines.append(t("workshop.commission.inscription_line", {"text": inscr}))

		var c := card("workshop.commission.%d" % cid, master_name, lines, badge, can_collect or st_str != "collected")
		c["card_kind"] = "commission"
		c["commission_id"] = cid
		c["master_id"] = String(cm.get("master_id", ""))
		c["master_name"] = master_name
		c["craft"] = craft_k
		c["status_raw"] = st_str
		c["ticks_remaining"] = ticks_left
		c["ready_to_collect"] = can_collect
		c["collected_item_id"] = int(cm.get("collected_item_id", 0))
		c["actions"] = ["m13_collect_commission"] if can_collect else []
		out.append(c)

	# Available master artisan commission offers (sorted deterministically)
	var mkeys := EnchantingReservedCrafts.GUILD_MASTERS.keys()
	mkeys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	for mk_v: Variant in mkeys:
		var mid := String(mk_v)
		var gm: Dictionary = EnchantingReservedCrafts.GUILD_MASTERS[mid]
		var craft_k := String(gm.get("craft", "weaving"))
		var fee := int(gm.get("fee_coin", 20))  # theme-lint: ok (EnchantingReservedCrafts field name)
		var lead_hrs := maxi(1, int(gm.get("lead_ticks", 1440)) / 60)
		var pp := price_preview(fee)
		var can_order := ec != null and bool(pp["affordable"])
		var lines: Array = [
			t("workshop.master.craft_place_line", {
				"craft": _label_for("workshop.reserved", craft_k),
				"place": String(gm.get("settlement", "")),
			}),
			String(pp["text"]),
			tp("workshop.master.lead_hours", lead_hrs),
		]
		var badge := status("ready", "workshop.master.accepting")
		var why := ""
		if ec == null:
			badge = status("idle")
			why = t("error.action.not_ready")
		elif not bool(pp["affordable"]):
			badge = status("blocked", "card.short_of_funds")
			why = t("error.action.short_of_funds")
		var c := card("workshop.master.%s" % mid, String(gm.get("name", mid)), lines, badge, can_order, why)
		c["card_kind"] = "master_offer"
		c["master_id"] = mid
		c["craft"] = craft_k
		c["fee"] = fee
		c["lead_ticks"] = int(gm.get("lead_ticks", 1440))
		c["skill"] = float(gm.get("skill", 80.0))
		c["price"] = pp
		c["actions"] = ["m13_place_commission"]
		out.append(c)

	return out


func reserved_craft_cards() -> Array:
	var out: Array = []
	var ec := _m13_crafts()
	var ec_st: Dictionary = ec.get_slot_state(player_slot) if ec != null else {}
	var ec_skills: Dictionary = ec_st.get("skills", {}) if ec_st.get("skills") is Dictionary else {}
	for ck: String in EnchantingReservedCrafts.RESERVED_CRAFTS:
		var sk := int(round(float(ec_skills.get(ck, 58.0))))
		var lines: Array = [
			t("workshop.station.skill_line", {"skill": sk}),
			t("workshop.reserved.ready_line"),
		]
		var enabled := ec != null
		var c := card(
			"workshop.reserved.%s" % ck,
			_label_for("workshop.reserved", ck),
			lines,
			status("ready", "workshop.status.ready") if enabled else status("idle"),
			enabled,
			"" if enabled else t("error.action.not_ready")
		)
		c["craft"] = ck
		c["skill"] = sk
		c["actions"] = ["m13_craft_reserved"]
		out.append(c)
	return out


func known_pattern_cards() -> Array:
	var out: Array = []
	var led := _ledger()
	if led == null or not led.is_slot_active(player_slot):
		return out
	var st := led.slot_state(player_slot)
	var kn: Dictionary = st.get("knowledge", {}) if st.get("knowledge") is Dictionary else {}
	var mode := String(kn.get("discovery_mode", "journal"))
	var patterns: Array = kn.get("known_patterns", []) if kn.get("known_patterns") is Array else []
	for i in patterns.size():
		var pv: Variant = patterns[i]
		if not (pv is Dictionary):
			continue
		var p: Dictionary = pv
		var lbl := String(p.get("label", "")).strip_edges()
		var pkey := String(p.get("pattern_key", ""))
		var src := String(p.get("source", "experimentation"))
		var tick := int(p.get("tick", 0))
		var lines: Array = [
			t("workshop.pattern.source_line", {"source": _label_for("workshop.pattern_src", src)}),
			t("workshop.pattern.mode_line", {"mode": _label_for("workshop.discovery", mode)}),
		]
		var title := lbl if lbl != "" else t("workshop.pattern.untitled")
		var c := card("workshop.pattern.%d" % i, title, lines, status("ready", "workshop.pattern.recorded"), true)
		c["pattern_key"] = pkey
		c["label"] = title
		c["source"] = src
		c["tick"] = tick
		c["discovery_mode"] = mode
		out.append(c)
	return out


# ------------------------------------------------------------------ actions (CommandBus)

func forge_item(base: String, inputs: Array, extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["base"] = base
	args["inputs"] = inputs.duplicate(true)
	return submit("forge_item", args)  # theme-lint: ok (ItemLedger CommandOp)


func cook_dish(template: String, inputs: Array, extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["template"] = template
	args["inputs"] = inputs.duplicate(true)
	return submit("cook_dish", args)


func brew_potion(base: String, inputs: Array, extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["base"] = base
	args["inputs"] = inputs.duplicate(true)
	return submit("brew_potion", args)  # theme-lint: ok (ItemLedger CommandOp)


func m9_brew(inputs: Array, extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["inputs"] = inputs.duplicate(true)
	return submit("m9_brew", args)


func m9_exotic_forge(base: String, inputs: Array, exotic_forge: String = "", extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["base"] = base
	args["inputs"] = inputs.duplicate(true)
	if exotic_forge != "":
		args["exotic_forge"] = exotic_forge  # theme-lint: ok (M9AlchemyForge spec key)
	return submit("m9_exotic_forge", args)  # theme-lint: ok (M9AlchemyForge CommandOp)


func forge_start(material_id: String, extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["material_id"] = material_id
	return submit("forge_start", args)  # theme-lint: ok (CcSession CommandOp)


func forge_step(dt_s: float = 2.0, action: String = "heat") -> Dictionary:
	return submit("forge_step", {"dt_s": dt_s, "action": action})  # theme-lint: ok (CcSession CommandOp)


func forge_strike(gauge_pos_override: float = -1.0) -> Dictionary:
	var args: Dictionary = {}
	if gauge_pos_override >= 0.0:
		args["gauge_pos_override"] = gauge_pos_override
	return submit("forge_strike", args)  # theme-lint: ok (CcSession CommandOp)


func forge_quench(quench_id: String = "", temper_id: String = "") -> Dictionary:
	var args: Dictionary = {}
	if quench_id != "":
		args["quench_id"] = quench_id
	if temper_id != "":
		args["temper_id"] = temper_id
	return submit("forge_quench", args)  # theme-lint: ok (CcSession CommandOp)


func cook_start(template_id: String = "dish.stew", extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["template_id"] = template_id
	return submit("cook_start", args)


func cook_step(dt_s: float = 3.0, heat_level: float = 0.72) -> Dictionary:
	return submit("cook_step", {"dt_s": dt_s, "heat_level": heat_level})


func cook_stir() -> Dictionary:
	return submit("cook_stir", {})


func cook_pull(ambient_c: float = 20.0, container_id: String = "open") -> Dictionary:
	return submit("cook_pull", {"ambient_c": ambient_c, "container_id": container_id})


func m13_enchant_item(item_id: int, school: String, form: String = "rune", extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["item_id"] = item_id
	args["school"] = school
	args["form"] = form
	return submit("m13_enchant_item", args)


func m13_craft_reserved(craft: String, spec: Dictionary = {}) -> Dictionary:
	return submit("m13_craft_reserved", {
		"craft": craft,
		"spec": spec.duplicate(true),
	})


func m13_place_commission(master_id: String, craft: String, spec: Dictionary = {}, inscription: String = "") -> Dictionary:
	return submit("m13_place_commission", {
		"master_id": master_id,
		"craft": craft,
		"spec": spec.duplicate(true),
		"inscription": inscription,
	})


func m13_collect_commission(commission_id: int) -> Dictionary:
	return submit("m13_collect_commission", {"commission_id": commission_id})


func save_pattern(label: String, craft_key_hex: String) -> Dictionary:
	return submit("save_pattern", {"label": label, "craft_key_hex": craft_key_hex})


func consume_item(item_id: int, extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["item_id"] = item_id
	return submit("consume_item", args)


func sell_crafted_item(item_id: int, extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["item_id"] = item_id
	return submit("sell_crafted_item", args)


func snapshot() -> Dictionary:
	var led := _ledger()
	var led_st: Dictionary = led.slot_state(player_slot) if (led != null and led.is_slot_active(player_slot)) else {}
	var kn: Dictionary = led_st.get("knowledge", {}) if led_st.get("knowledge") is Dictionary else {}
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"summary": summary_card(),
		"stations": station_cards(),
		"interactive": interactive_session_card(),
		"commissions": commission_cards(),
		"reserved_crafts": reserved_craft_cards(),
		"patterns": known_pattern_cards(),
		"discovery_mode": String(kn.get("discovery_mode", "journal")),
	}


## A heat in words, against the window the work wants (no degrees on the page: docs/cloud/ct/LEDGER.md).
static func _heat_key(temp: float, lo: float, hi: float) -> String:
	if temp > hi:
		return "workshop.heat.too_hot"
	if temp >= lo:
		return "workshop.heat.right"
	if temp >= lo * 0.6:
		return "workshop.heat.warming"
	return "workshop.heat.cold"

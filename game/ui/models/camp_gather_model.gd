class_name CampGatherModel
extends SessionCardsModel
## Wilderness Campcraft, Hearth-Cooking, Gear Care, 3-Watch Night Rotation & Gathering Model, headless (G-1, G-2, G-3, G-6).
##
## Binds live to `ValleySession.ensure_campcraft_sim(player_slot)` (`CampcraftHearthSim`) and
## `ValleySession.ensure_gather_sim(player_slot)` (`SgSession`) and routes every verb strictly through
## `ValleySession.submit_sim_command()` (`camp_deploy`, `camp_cook`, `camp_sharpen`, `camp_night_watch`,
## `gather_forage`, `gather_mine`, `gather_hunt`) with automatic `ValleyPurse` reconciliation.
##
## MULTIPLAYER_READY: strictly per `player_slot`; zero Nodes, zero Controls, zero singletons, zero raw RNG.

const FORMAT := "realm-camp-gather-model/1"

const EXPOSURE_STATUS := {
	"hypothermia": "critical",
	"exposure_risk": "warning",
	"chilly": "caution",
	"comfortable": "ready",
	"cozy": "active",
}


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


func _camp() -> CampcraftHearthSim:
	if session == null or not session.has_method(&"ensure_campcraft_sim"):
		return null
	var c: Variant = session.call(&"ensure_campcraft_sim", player_slot)
	return c as CampcraftHearthSim if c is CampcraftHearthSim else null


func _gather() -> SgSession:
	if session == null or not session.has_method(&"ensure_gather_sim"):
		return null
	var g: Variant = session.call(&"ensure_gather_sim", player_slot)
	return g as SgSession if g is SgSession else null


func _resolve_biome(biome: String) -> String:
	var norm := biome.strip_edges()
	if norm != "":
		return norm
	if session != null and session.has_method(&"active_hamlet_biome"):
		var active := String(session.call(&"active_hamlet_biome")).strip_edges()
		if active != "":
			return active
	return "temperate_meadow"


func _shelter_label(tier: String) -> String:
	var key := "camp.shelter.%s" % tier
	if strings.has_key(key):
		return t(key)
	var spec: Dictionary = CampcraftHearthSim.SHELTER_SPECS.get(tier, {})
	var lbl := t(String(spec.get("label", "")))
	return lbl if lbl != "" else tier.replace("_", " ").capitalize()


func _fuel_label(fuel: String) -> String:
	var key := "camp.fuel.%s" % fuel
	if strings.has_key(key):
		return t(key)
	var spec: Dictionary = CampcraftHearthSim.FUEL_WOOD_SPECS.get(fuel, {})
	var lbl := t(String(spec.get("label", "")))
	return lbl if lbl != "" else fuel.replace("_", " ").capitalize()


func _recipe_label(recipe_id: String) -> String:
	var key := "camp.recipe.%s" % recipe_id
	if strings.has_key(key):
		return t(key)
	var spec: Dictionary = CampcraftHearthSim.RECIPE_SPECS.get(recipe_id, {})
	var lbl := t(String(spec.get("label", "")))
	return lbl if lbl != "" else recipe_id.replace("_", " ").capitalize()


func _exposure_label(exposure: String) -> String:
	var key := "camp.exposure.%s" % exposure
	if strings.has_key(key):
		return t(key)
	return t("camp.exposure.chilly")


func _season_label(season: String) -> String:
	var key := "calendar.season_%s" % season
	if strings.has_key(key):
		return t(key)
	return season.replace("_", " ").capitalize()


# ------------------------------------------------------------------ cards

func camp_summary_card() -> Dictionary:
	var camp := _camp()
	if camp == null:
		return card("camp.summary", t("camp.title"), [t("error.action.not_ready")], status("idle"), false, t("error.action.not_ready"))
	var st := camp.get_slot_state(player_slot)
	if st.is_empty():
		var c0 := card("camp.summary", t("camp.title"), [t("camp.unpitched")], status("idle", "camp.status.unpitched"), true)
		c0["shelter_tier"] = "none"
		c0["shelter_pitched"] = false
		c0["fire_lit"] = false
		c0["guarded_watches"] = 0
		c0["fresh_meals"] = 0
		return c0

	var shelter_tier := String(st.get("shelter_tier", "none"))
	var shelter_pitched := bool(st.get("shelter_pitched", false))
	var fire_lit := bool(st.get("fire_lit", false))
	var fire_fuel := String(st.get("fire_fuel_wood", "seasoned_oak"))
	var fire_hours_milli := int(st.get("fire_hours_left_milli", 0))
	var moisture_milli := int(st.get("tinder_moisture_milli", 0))
	var radius_mm := int(st.get("detection_radius_mm", 55000))
	var thermal: Dictionary = st.get("thermal", {}) if st.get("thermal") is Dictionary else {}
	var net_temp := int(thermal.get("net_camp_temp_milli_c", 0))
	var exposure := String(thermal.get("exposure_status", "chilly"))
	var roster: Dictionary = st.get("watch_roster", {}) if st.get("watch_roster") is Dictionary else {}
	var gear: Dictionary = st.get("gear", {}) if st.get("gear") is Dictionary else {}
	var supplies: Dictionary = st.get("supplies", {}) if st.get("supplies") is Dictionary else {}
	var buffs: Dictionary = st.get("buffs", {}) if st.get("buffs") is Dictionary else {}
	var pack_meals: Array = st.get("pack_meals", []) if st.get("pack_meals") is Array else []
	var stats: Dictionary = st.get("stats", {}) if st.get("stats") is Dictionary else {}
	var last_night: Dictionary = st.get("last_night_report", {}) if st.get("last_night_report") is Dictionary else {}

	var guarded := 0
	for ws: String in CampcraftHearthSim.WATCH_SLOTS:
		var w_v: Variant = roster.get(ws, {})
		if w_v is Dictionary and String((w_v as Dictionary).get("assignee_id", "")) != "":
			guarded += 1

	var fresh_meals := 0
	for mv: Variant in pack_meals:
		if mv is Dictionary and not bool((mv as Dictionary).get("spoiled", false)):
			fresh_meals += 1

	var blade_pct := int(gear.get("blade_durability_milli", 0)) / CampcraftHearthSim.MILLI
	var guard_pct := int(gear.get("armour_durability_milli", 0)) / CampcraftHearthSim.MILLI  # theme-lint: ok (CampcraftHearthSim gear state key)

	var lines: Array = [
		t("camp.shelter_line", {"shelter": _shelter_label(shelter_tier)}),
		t("camp.thermal_line", {
			"temp": CampcraftHearthSim.format_milli_c(net_temp),
			"exposure": _exposure_label(exposure),
		}),
	]
	if fire_lit:
		lines.append(t("camp.fire_lit_line", {
			"fuel": _fuel_label(fire_fuel),
			"hours": snappedf(float(fire_hours_milli) / float(CampcraftHearthSim.MILLI), 0.1),
			"radius_m": radius_mm / CampcraftHearthSim.MILLI,
		}))
	else:
		lines.append(t("camp.fire_unlit_line", {"moisture_pct": moisture_milli / 10}))
	lines.append(t("camp.watch_line", {"guarded": guarded, "total": CampcraftHearthSim.WATCH_SLOTS.size()}))
	lines.append(t("camp.gear_line", {"blade_pct": blade_pct, "guard_pct": guard_pct}))
	if fresh_meals > 0:
		lines.append(tp("camp.pack_meals", fresh_meals))
	var buff_hrs_milli := int(buffs.get("hours_left_milli", 0))
	if buff_hrs_milli > 0:
		lines.append(t("camp.buff_active_line", {
			"hours": snappedf(float(buff_hrs_milli) / float(CampcraftHearthSim.MILLI), 0.1),
		}))

	var exp_key := "camp.exposure.%s" % exposure if strings.has_key("camp.exposure.%s" % exposure) else "camp.exposure.chilly"
	var st_id := String(EXPOSURE_STATUS.get(exposure, "caution"))
	var badge := status(st_id, exp_key)
	var c := card("camp.summary", t("camp.title"), lines, badge, true)
	c["shelter_tier"] = shelter_tier
	c["shelter_pitched"] = shelter_pitched
	c["biome"] = String(st.get("biome", "highland"))
	c["weather"] = String(st.get("weather", "clear"))
	c["moon_phase"] = String(st.get("moon_phase", "crescent"))
	c["fire_lit"] = fire_lit
	c["fire_fuel_wood"] = fire_fuel
	c["fire_hours_left_milli"] = fire_hours_milli
	c["tinder_moisture_milli"] = moisture_milli
	c["smoke_plume_milli"] = int(st.get("smoke_plume_milli", 0))
	c["detection_radius_mm"] = radius_mm
	c["net_temp_milli_c"] = net_temp
	c["exposure_status"] = exposure
	c["guarded_watches"] = guarded
	c["fresh_meals"] = fresh_meals
	c["blade_durability_pct"] = blade_pct
	c["guard_durability_pct"] = guard_pct
	c["whetstone_uses"] = int(supplies.get("whetstone_uses", 0))
	c["nights_camped"] = int(stats.get("nights_camped", 0))
	c["last_night_ambush"] = String(last_night.get("ambush_outcome", ""))
	return c


func shelter_cards() -> Array:
	var out: Array = []
	var camp := _camp()
	var st := camp.get_slot_state(player_slot) if camp != null else {}
	var active_tier := String(st.get("shelter_tier", "none"))
	var active_pitched := bool(st.get("shelter_pitched", false))
	for tier: String in CampcraftHearthSim.SHELTER_TIERS:
		var spec: Dictionary = CampcraftHearthSim.SHELTER_SPECS.get(tier, {})
		var insul := int(spec.get("insulation_milli_c", 0))
		var wind_pct := int(spec.get("wind_block_milli", 0)) / 10
		var rain_pct := int(spec.get("rain_block_milli", 0)) / 10
		var comfort_pct := int(spec.get("sleep_comfort_milli", 0)) / 10
		var pitch_min := int(spec.get("pitch_minutes", 0))
		var pitched := active_pitched and active_tier == tier
		var lines: Array = [
			t("camp.shelter.stats_line", {
				"warmth": CampcraftHearthSim.format_milli_c(insul),
				"wind_pct": wind_pct,
				"rain_pct": rain_pct,
			}),
			t("camp.shelter.comfort_line", {
				"comfort_pct": comfort_pct,
				"minutes": pitch_min,
			}),
		]
		var badge := status("idle")
		var enabled := false
		var why := ""
		if camp == null:
			why = t("error.action.not_ready")
		elif pitched:
			badge = status("active", "camp.shelter.pitched")
			enabled = true
		else:
			badge = status("ready", "camp.shelter.available")
			enabled = true
		var c := card("camp.shelter.%s" % tier, _shelter_label(tier), lines, badge, enabled, why)
		c["shelter_tier"] = tier
		c["pitched"] = pitched
		c["insulation_milli_c"] = insul
		c["wind_block_pct"] = wind_pct
		c["rain_block_pct"] = rain_pct
		c["hearth_retention_pct"] = int(spec.get("hearth_retention_milli", 0)) / 10
		c["sleep_comfort_pct"] = comfort_pct
		c["pitch_minutes"] = pitch_min
		out.append(c)
	return out


func recipe_cards() -> Array:
	var out: Array = []
	var camp := _camp()
	var st := camp.get_slot_state(player_slot) if camp != null else {}
	var fire_lit := bool(st.get("fire_lit", false))
	var pantry: Dictionary = st.get("pantry", {}) if st.get("pantry") is Dictionary else {}

	for rid: String in CampcraftHearthSim.RECIPES:
		var spec: Dictionary = CampcraftHearthSim.RECIPE_SPECS.get(rid, {})
		var req_ings: Dictionary = spec.get("ingredients", {}) if spec.get("ingredients") is Dictionary else {}
		var ing_keys := req_ings.keys()
		ing_keys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
		var missing: Array[String] = []
		var total_units := 0
		for ik_v: Variant in ing_keys:
			var ik := String(ik_v)
			var need := int(req_ings[ik])
			total_units += need
			if int(pantry.get(ik, 0)) < need:
				missing.append(ik)

		var warmth := int(spec.get("warmth_milli_c", 0))
		var stam_pct := int(spec.get("stamina_buff_milli", 0)) / 10
		var poison_pct := int(spec.get("poison_resist_milli", 0)) / 10
		var morale_pct := int(spec.get("morale_buff_milli", 0)) / 10
		var shelf_hrs := int(spec.get("shelf_life_hours_milli", 0)) / CampcraftHearthSim.MILLI
		var needs_fire := bool(spec.get("requires_fire", true))

		var lines: Array = [
			t("camp.recipe.buffs_line", {
				"warmth": CampcraftHearthSim.format_milli_c(warmth),
				"stamina_pct": stam_pct,
				"morale_pct": morale_pct,
			}),
			t("camp.recipe.shelf_line", {"hours": shelf_hrs}),
			tp("camp.recipe.ingredients_count", total_units),
		]

		var badge := status("ready", "camp.recipe.ready")
		var can_cook := true
		var why := ""
		if camp == null:
			can_cook = false
			badge = status("idle")
			why = t("error.action.not_ready")
		elif needs_fire and not fire_lit:
			can_cook = false
			badge = status("blocked", "camp.recipe.needs_fire")
			why = t("camp.recipe.needs_fire_reason")
		elif not missing.is_empty():
			can_cook = false
			badge = status("blocked", "camp.recipe.missing_stock")
			why = t("camp.recipe.missing_stock_reason")

		var c := card("camp.recipe.%s" % rid, _recipe_label(rid), lines, badge, can_cook, why)
		c["recipe_id"] = rid
		c["ingredients"] = req_ings.duplicate(true)
		c["missing_ingredients"] = missing
		c["requires_fire"] = needs_fire
		c["warmth_milli_c"] = warmth
		c["stamina_buff_pct"] = stam_pct
		c["poison_resist_pct"] = poison_pct
		c["morale_buff_pct"] = morale_pct
		c["shelf_life_hours"] = shelf_hrs
		out.append(c)
	return out


func gather_ledger_card() -> Dictionary:
	var gather := _gather()
	if gather == null:
		return card("gather.ledger", t("gather.title"), [t("error.action.not_ready")], status("idle"), false, t("error.action.not_ready"))

	var ledger := gather.get_slot_ledger(player_slot)
	var items: Dictionary = (ledger.get("items", {}) as Dictionary).duplicate() if ledger.get("items") is Dictionary else {}
	# Cloud W ledger: the forage's picks lie in the ItemLedger (the one inventory); the card shows them from there.
	var led := StationCraft._ledger(session) if session != null else null
	if led != null and led.is_slot_active(player_slot):
		for fid: String in StationCraft.FORAGE_FLORA:
			var fq := led.goods_count(player_slot, fid)
			if fq > 0:
				items[fid] = int(items.get(fid, 0)) + fq
	var stolen: Array = ledger.get("stolen_items", []) if ledger.get("stolen_items") is Array else []
	var crimes := int(ledger.get("crimes_committed", 0))

	var ikeys := items.keys()
	ikeys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	var item_rows: Array = []
	var total_qty := 0
	for ik_v: Variant in ikeys:
		var ik := String(ik_v)
		var qty := int(items[ik])
		if qty > 0:
			total_qty += qty
			item_rows.append({"item_id": ik, "qty": qty})

	var dug := 0
	var mined := 0
	var strikes := 0
	if gather.dig_mine != null:
		var dstats: Dictionary = gather.dig_mine.stats_by_slot.get(player_slot, {})
		dug = int(dstats.get("dug", 0))
		mined = int(dstats.get("mined", 0))
		strikes = int(dstats.get("strikes", 0))

	var season := "autumn"
	var forage_ops := 0
	var tracks_known := 0
	var game_downed := 0
	var game_dressed := 0
	if gather.forage_hunt != null:
		season = String(gather.forage_hunt.season)
		forage_ops = int(gather.forage_hunt.op_serial_by_slot.get(player_slot, 0))
		var seen_tracks: Variant = gather.forage_hunt.inspected_tracks_by_slot.get(player_slot, [])
		if seen_tracks is Array:
			tracks_known = (seen_tracks as Array).size()
		var wids := gather.forage_hunt.wildlife_by_id.keys()
		wids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
		for wid_v: Variant in wids:
			var w: Dictionary = gather.forage_hunt.wildlife_by_id[wid_v]
			if int(w.get("downed_by_slot", -1)) == player_slot:
				game_downed += 1
			if int(w.get("dressed_by_slot", -1)) == player_slot:
				game_dressed += 1

	var game_taken := game_dressed if game_dressed > 0 else game_downed
	var lines: Array = [
		tp("gather.items_total", total_qty) if total_qty > 0 else t("gather.empty"),
		t("gather.excavation_line", {"dug": dug, "mined": mined}),
		t("gather.forage_hunt_line", {"forages": forage_ops, "game": game_taken}),
		t("gather.season_line", {"season": _season_label(season)}),
	]
	if crimes > 0:
		lines.append(tp("gather.crimes_line", crimes))

	var badge := status("idle", "gather.status.empty")
	if crimes > 0:
		badge = status("warning", "gather.status.poaching_risk")
	elif total_qty > 0 or dug + mined + forage_ops + game_downed > 0:
		badge = status("active", "gather.status.stocked")

	var c := card("gather.ledger", t("gather.title"), lines, badge, true)
	c["items"] = items.duplicate(true)
	c["item_rows"] = item_rows
	c["total_qty"] = total_qty
	c["distinct_items"] = item_rows.size()
	c["stolen_count"] = stolen.size()
	c["crimes_committed"] = crimes
	c["dug"] = dug
	c["mined"] = mined
	c["strikes"] = strikes
	c["forage_ops"] = forage_ops
	c["tracks_known"] = tracks_known
	c["game_downed"] = game_downed
	c["game_dressed"] = game_dressed
	c["season"] = season
	return c


# ------------------------------------------------------------------ actions (CommandBus)

func deploy_camp(shelter: String = "bivouac_lean_to", fuel: String = "seasoned_oak", ignition: String = "flint_and_steel") -> Dictionary:  # theme-lint: ok (CampcraftHearthSim ignition tool id)
	return submit("camp_deploy", {
		"shelter": shelter,
		"fuel": fuel,
		"ignition": ignition,
	})


func cook_meal(recipe: String, ingredients: Variant = null) -> Dictionary:
	var use_ingredients: Variant = {}
	if ingredients == null:
		var spec: Dictionary = CampcraftHearthSim.RECIPE_SPECS.get(recipe.strip_edges().to_lower(), {})
		var req: Variant = spec.get("ingredients", {})
		use_ingredients = (req as Dictionary).duplicate(true) if req is Dictionary else {}
	elif ingredients is Dictionary:
		use_ingredients = (ingredients as Dictionary).duplicate(true)
	elif ingredients is Array:
		use_ingredients = (ingredients as Array).duplicate(true)
	return submit("camp_cook", {
		"recipe": recipe,
		"ingredients": use_ingredients,
	})


func sharpen_gear(weapon_id: String = "blade", stone: String = "whetstone") -> Dictionary:
	return submit("camp_sharpen", {
		"weapon_id": weapon_id,
		"stone": stone,
	})


func run_night_watches(watch_plan: Dictionary = {}) -> Dictionary:
	return submit("camp_night_watch", {
		"watch_plan": watch_plan.duplicate(true),
	})


func forage(biome: String = "") -> Dictionary:
	return submit("gather_forage", {
		"biome": _resolve_biome(biome),
	})


func mine(biome: String = "", tool_tier: Variant = 1) -> Dictionary:
	return submit("gather_mine", {
		"biome": _resolve_biome(biome),
		"tool_tier": tool_tier if tool_tier != null else 1,
	})


func hunt(biome: String = "", weapon_family: String = "bow") -> Dictionary:
	return submit("gather_hunt", {
		"biome": _resolve_biome(biome),
		"weapon_family": weapon_family,
	})


func snapshot() -> Dictionary:
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"camp": camp_summary_card(),
		"shelters": shelter_cards(),
		"recipes": recipe_cards(),
		"gather": gather_ledger_card(),
	}

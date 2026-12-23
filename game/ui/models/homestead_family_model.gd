class_name HomesteadFamilyModel
extends SessionCardsModel
## Headless Homestead, Farming, Fishing, Business, Estate, Family, Pets, Rowboats & Pastimes
## Panel Model (G-1, G-2, G-4, G-9, G-20, G-21, G-22, G-25, G-34, G-35).
##
## Binds live (duck-typed, null-safe) to:
##   - `ValleySession.livelihoods` (`LivelihoodsSession`: `farming_fishing`, `homesteads`, `family`, `rowboats`)
##   - `ValleyManor.of(session)` (`ValleyManor`: personal estate deed, retainers, treasury, levy)
##
## Every mutation routes strictly through `ValleySession.submit_sim_command()` (`SessionCardsModel.submit()`).
## MULTIPLAYER_READY: strictly per `player_slot`; zero Nodes, zero Controls, zero singletons, zero raw RNG.

const PlayerWords := preload("res://ui/kit/player_words.gd")
const FORMAT := "realm-homestead-family-model/1"


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


# ------------------------------------------------------------------ backend readers (duck-typed & null-safe)

func _liv() -> LivelihoodsSession:
	if session == null:
		return null
	var l_v: Variant = session.get(&"livelihoods")
	if l_v == null and session.has_method(&"ensure_livelihoods"):
		l_v = session.call(&"ensure_livelihoods", player_slot)
	return l_v as LivelihoodsSession if l_v is LivelihoodsSession else null


func _manor() -> ValleyManor:
	if session == null:
		return null
	if session.get(&"game_session") == null:
		return null
	return ValleyManor.of(session)


func _resolve_biome(biome_id: String) -> String:
	var norm := biome_id.strip_edges()
	if norm != "":
		return norm
	if session != null and session.has_method(&"active_hamlet_biome"):
		var b := String(session.call(&"active_hamlet_biome")).strip_edges()
		if b != "":
			return b
	return "temperate_meadow"


func _label_for(prefix: String, token: String) -> String:
	var key := "%s.%s" % [prefix, token]
	if strings.has_key(key):
		return t(key)
	return token.replace("_", " ").capitalize()


func _season_label(season: String) -> String:
	var key := "calendar.season_%s" % season
	return t(key) if strings.has_key(key) else season.capitalize()


func _slot_boats(liv: LivelihoodsSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if liv == null or liv.rowboats == null:
		return out
	for bid: int in liv.rowboats.boat_ids():
		var b := liv.rowboats.state_of_boat(bid)
		if b.is_empty():
			continue
		var pax: Array = b.get("passenger_slots", []) if b.get("passenger_slots") is Array else []
		if int(b.get("owner_slot", -1)) == player_slot or int(b.get("rower_slot", -1)) == player_slot or (player_slot in pax):
			out.append(b)
	return out


# ------------------------------------------------------------------ cards

func summary_card() -> Dictionary:
	var liv := _liv()
	var m := _manor()
	if liv == null and m == null:
		return card("homestead.summary", t("homestead.title"), [t("error.action.not_ready")], status("idle"), false, t("error.action.not_ready"))

	var ff: Dictionary = liv.farming_fishing.state_of(player_slot) if liv != null else {}
	var hb: Dictionary = liv.homesteads.state_of(player_slot) if liv != null else {}
	var fm: Dictionary = liv.family.state_of(player_slot) if liv != null else {}
	var boats := _slot_boats(liv)

	var plots_n := (ff.get("plots", {}) as Dictionary).size() if ff.get("plots") is Dictionary else 0
	var creel_n := (ff.get("fish_creel", []) as Array).size() if ff.get("fish_creel") is Array else 0
	var led_creel := ValleyLand.ledger_creel(session, player_slot)   # cloud W: in the valley the catch is in the ledger
	creel_n += int(led_creel["fresh"]) + int(led_creel["salted"])
	var homes_n := (hb.get("homesteads", {}) as Dictionary).size() if hb.get("homesteads") is Dictionary else 0
	var biz_n := (hb.get("businesses", {}) as Dictionary).size() if hb.get("businesses") is Dictionary else 0
	var spouse: Dictionary = fm.get("spouse", {}) if fm.get("spouse") is Dictionary else {}
	var children_n := (fm.get("children", []) as Array).size() if fm.get("children") is Array else 0
	var pets_n := (fm.get("pets", {}) as Dictionary).size() if fm.get("pets") is Dictionary else 0
	var full_name := String(fm.get("full_name", ""))
	if PlayerWords.hero_name(player_slot) != "" and int(fm.get("generation", 1)) <= 1:   # the founder is the hero, not the family table's stand-in
		full_name = PlayerWords.hero_name(player_slot)
	var gen := int(fm.get("generation", 1))
	var season := liv.season_now() if liv != null else "spring"
	var estate_ids: Array[int] = []
	if m != null and m.sim != null:
		estate_ids = m.estates_of(player_slot)
	var has_estate := not estate_ids.is_empty()

	var lines: Array = [
		purse_line(),
		t("homestead.summary.lineage_line", {
			"name": full_name if full_name != "" else t("homestead.family.unnamed"),
			"gen": gen,
			"season": _season_label(season),
		}),
		t("homestead.summary.land_line", {
			"plots": plots_n,
			"homes": homes_n,
			"businesses": biz_n,
		}),
		t("homestead.summary.household_line", {
			"children": children_n,
			"pets": pets_n,
			"boats": boats.size(),
		}),
	]
	if has_estate:
		lines.append(tp("homestead.summary.estates_held", estate_ids.size()))

	var total_assets := plots_n + homes_n + biz_n + boats.size() + estate_ids.size()
	var badge := status("active", "homestead.status.thriving") if total_assets > 0 else status("idle", "homestead.status.unsettled")
	var c := card("homestead.summary", t("homestead.title"), lines, badge, true)
	c["full_name"] = full_name
	c["generation"] = gen
	c["married"] = not spouse.is_empty()
	c["children_count"] = children_n
	c["pets_count"] = pets_n
	c["plots_count"] = plots_n
	c["creel_count"] = creel_n
	c["homestead_count"] = homes_n
	c["business_count"] = biz_n
	c["rowboat_count"] = boats.size()
	c["has_estate"] = has_estate
	c["season"] = season
	return c


func farm_cards() -> Array:
	var out: Array = []
	var liv := _liv()
	if liv == null:
		return out
	var ff := liv.farming_fishing.state_of(player_slot)
	var plots: Dictionary = ff.get("plots", {}) if ff.get("plots") is Dictionary else {}
	var pkeys := plots.keys()
	pkeys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))

	for pk_v: Variant in pkeys:
		var pid := String(pk_v)
		var p: Dictionary = plots[pk_v]
		var crop_id := String(p.get("crop_id", ""))
		var tilled := bool(p.get("tilled", false))
		var alive := bool(p.get("alive", false))
		var frost_killed := bool(p.get("frost_killed", false))
		var blighted := bool(p.get("blighted", false))
		var stage := int(p.get("stage", -1))
		var prog_pct := clampi(int(round(float(p.get("growth_progress", 0.0)) * 100.0)), 0, 100)
		var fert_pct := clampi(int(round(float(p.get("soil_fertility", 0.5)) * 100.0)), 0, 100)
		var moist_pct := clampi(int(round(float(p.get("soil_moisture", 0.5)) * 100.0)), 0, 100)
		var health_pct := clampi(int(round(float(p.get("health", 1.0)) * 100.0)), 0, 100)

		var crop_name := t("homestead.farm.fallow")
		if crop_id != "":
			var cdef: Dictionary = FarmingFishingSim.CROPS.get(crop_id, {})
			crop_name = String(cdef.get("name", crop_id.replace("_", " ").capitalize()))

		var badge := status("idle", "homestead.farm.status.fallow")
		var actions: Array[String] = []
		if frost_killed:
			badge = status("critical", "homestead.farm.status.frost_killed")
			actions = ["farm_plant"]
		elif alive and stage >= 3:
			badge = status("ready", "homestead.farm.status.mature")
			actions = ["farm_harvest"]
		elif alive and blighted:
			badge = status("warning", "homestead.farm.status.blighted")
			actions = ["farm_water"]
		elif alive:
			badge = status("active", "homestead.farm.status.growing")
			actions = ["farm_water"]
		elif tilled:
			badge = status("info", "homestead.farm.status.tilled")
			actions = ["farm_plant", "farm_water"]
		else:
			actions = ["farm_plant"]

		var lines: Array = [
			t("homestead.farm.crop_line", {"crop": crop_name, "pct": prog_pct}),
			t("homestead.farm.soil_line", {"fert_pct": fert_pct, "moist_pct": moist_pct, "health_pct": health_pct}),
		]
		var c := card("homestead.farm.plot.%s" % pid, t("homestead.farm.plot_title", {"plot": pid}), lines, badge, true)
		c["card_kind"] = "plot"
		c["plot_id"] = pid
		c["biome_id"] = String(p.get("biome_id", ""))
		c["crop_id"] = crop_id
		c["tilled"] = tilled
		c["alive"] = alive
		c["stage"] = stage
		c["growth_pct"] = prog_pct
		c["fertility_pct"] = fert_pct
		c["moisture_pct"] = moist_pct
		c["health_pct"] = health_pct
		c["frost_killed"] = frost_killed
		c["blighted"] = blighted
		c["actions"] = actions
		out.append(c)

	# Creel & harvest pantry summary card
	var pantry: Dictionary = ff.get("harvest_pantry", {}) if ff.get("harvest_pantry") is Dictionary else {}
	var pantry_total := 0
	for pv: Variant in pantry.values():
		pantry_total += int(pv)
	var creel: Array = ff.get("fish_creel", []) if ff.get("fish_creel") is Array else []
	var fresh_fish := 0
	var salted_fish := 0
	var spoiled_fish := 0
	var creel_value := 0
	for fv: Variant in creel:
		if fv is Dictionary:
			var fd: Dictionary = fv
			if bool(fd.get("spoiled", false)):
				spoiled_fish += 1
			elif bool(fd.get("salted", false)):
				salted_fish += 1
				creel_value += int(fd.get("value_cp", 0))
			else:
				fresh_fish += 1
				creel_value += int(fd.get("value_cp", 0))
	var led_fish := ValleyLand.ledger_creel(session, player_slot)    # cloud W: in the valley the catch is in the ledger
	fresh_fish += int(led_fish["fresh"])
	salted_fish += int(led_fish["salted"])
	var farm_sk := int(ff.get("farming_skill", 1))
	var fish_sk := int(ff.get("fishing_skill", 1))
	var creel_lines: Array = [
		t("homestead.farm.skills_line", {"farm": farm_sk, "fish": fish_sk}),
		tp("homestead.farm.pantry_units", pantry_total),
		t("homestead.farm.creel_line", {"fresh": fresh_fish, "salted": salted_fish, "spoiled": spoiled_fish}),
	]
	var creel_badge := status("warning", "homestead.farm.creel_spoiled") if spoiled_fish > 0 else (status("active", "homestead.farm.creel_stocked") if (fresh_fish + salted_fish + pantry_total) > 0 else status("idle", "homestead.farm.creel_empty"))
	var cc := card("homestead.farm.creel", t("homestead.farm.creel_title"), creel_lines, creel_badge, true)
	cc["card_kind"] = "creel"
	cc["farming_skill"] = farm_sk
	cc["fishing_skill"] = fish_sk
	cc["pantry"] = pantry.duplicate(true)
	cc["pantry_total"] = pantry_total
	cc["creel"] = creel.duplicate(true)
	if int(led_fish["fresh"]) > 0:      # the page's "salt the catch" takes a fresh fish of the ledger
		(cc["creel"] as Array).append({"catch_id": ValleyLand.LEDGER_CATCH, "salted": false, "spoiled": false})
	cc["fresh_fish"] = fresh_fish
	cc["salted_fish"] = salted_fish
	cc["spoiled_fish"] = spoiled_fish
	cc["creel_value"] = creel_value
	cc["actions"] = ["fish_cast", "fish_salt"]
	out.append(cc)
	return out


func homestead_cards() -> Array:
	var out: Array = []
	var liv := _liv()
	if liv == null:
		return out
	var hb := liv.homesteads.state_of(player_slot)

	var homes: Dictionary = hb.get("homesteads", {}) if hb.get("homesteads") is Dictionary else {}
	var hkeys := homes.keys()
	hkeys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	for hk_v: Variant in hkeys:
		var hid := String(hk_v)
		var h: Dictionary = homes[hk_v]
		var plan_id := String(h.get("plan_id", "cottage_small"))
		var pdef: Dictionary = HomesteadBusinessSim.HOMESTEAD_PLANS.get(plan_id, {})
		var completed := bool(h.get("completed", false))
		var stage_name := String(h.get("stage_name", "surveyed"))
		var prog_pct := clampi(int(round(float(h.get("build_progress", 0.0)) * 100.0)), 0, 100)
		var comfort := int(h.get("comfort_score", 0))
		var storage := int(h.get("storage_capacity", 40))
		var furn: Dictionary = h.get("furnishings", {}) if h.get("furnishings") is Dictionary else {}
		var furn_filled := 0
		for fv: Variant in furn.values():
			if String(fv) != "":
				furn_filled += 1

		var lines: Array = [
			t("homestead.home.stage_line", {
				"stage": _label_for("homestead.stage", stage_name),
				"pct": prog_pct,
			}),
			t("homestead.home.comfort_line", {
				"comfort": comfort,
				"furnished": furn_filled,
				"slots": furn.size(),
				"storage": storage,
			}),
		]
		var badge := status("ready", "homestead.home.complete") if completed else status("active", "homestead.home.building")
		var title := String(h.get("site_name", "")).strip_edges()
		if title == "":
			title = String(pdef.get("name", hid))
		var c := card("homestead.home.%s" % hid, title, lines, badge, true)
		c["card_kind"] = "homestead"
		c["homestead_id"] = hid
		c["plan_id"] = plan_id
		c["stage"] = int(h.get("stage", 0))
		c["stage_name"] = stage_name
		c["completed"] = completed
		c["build_progress_pct"] = prog_pct
		c["comfort_score"] = comfort
		c["furnishings"] = furn.duplicate(true)
		c["furnished_count"] = furn_filled
		c["furnishing_slot_count"] = furn.size()
		c["storage_capacity"] = storage
		c["delivered_materials"] = (h.get("delivered_materials", {}) as Dictionary).duplicate(true)
		c["required_materials"] = (h.get("required_materials", {}) as Dictionary).duplicate(true)
		c["actions"] = ["homestead_furnish", "business_open"] if completed else ["homestead_deliver"]
		out.append(c)

	var biz_map: Dictionary = hb.get("businesses", {}) if hb.get("businesses") is Dictionary else {}
	var bkeys := biz_map.keys()
	bkeys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	for bk_v: Variant in bkeys:
		var bid := String(bk_v)
		var b: Dictionary = biz_map[bk_v]
		var kind := String(b.get("kind", "farmstall"))
		var is_open := bool(b.get("open", true))
		var staff: Array = b.get("staff", []) if b.get("staff") is Array else []
		var treasury := int(b.get("treasury_cp", 0))
		var profit := int(b.get("cumulative_profit_cp", 0))
		var stock := int(b.get("stock_units", 0))
		var price := int(b.get("unit_price_cp", 0))
		var rep := int(round(float(b.get("reputation", 35.0))))

		var lines: Array = [
			t("homestead.biz.treasury_line", {"treasury": treasury, "profit": profit}),
			t("homestead.biz.ops_line", {"price": price, "stock": stock, "rep": rep}),
			tp("homestead.biz.staff_count", staff.size()),
		]
		var badge := status("active", "homestead.biz.open") if is_open else status("idle", "homestead.biz.closed")
		var c := card("homestead.biz.%s" % bid, String(b.get("name", bid)), lines, badge, true)
		c["card_kind"] = "business"
		c["business_id"] = bid
		c["homestead_id"] = String(b.get("homestead_id", ""))
		c["kind"] = kind
		c["open"] = is_open
		c["unit_price_cp"] = price
		c["stock_units"] = stock
		c["staff_count"] = staff.size()
		c["staff"] = staff.duplicate(true)
		c["treasury_cp"] = treasury
		c["cumulative_profit_cp"] = profit
		c["reputation"] = rep
		c["actions"] = ["business_hire", "business_collect", "business_withdraw"]
		out.append(c)

	return out


func manor_card() -> Dictionary:
	var m := _manor()
	if m == null:
		return card("homestead.estate", t("homestead.estate.title"), [t("error.action.not_ready")], status("idle"), false, t("error.action.not_ready"))

	var eid := m.estate_here(player_slot)
	if eid == 0:
		var owned := m.estates_of(player_slot)
		if not owned.is_empty():
			eid = owned[0]

	if eid == 0 or m.sim == null or not m.sim.estates.has(eid):
		var tiers: Array = []
		var cheapest := -1
		for tid: String in ManorEstateSim.TIER_ORDER:
			var td: Dictionary = ManorEstateSim.ESTATE_TIERS.get(tid, {})
			var dp := int(td.get("deed_price_cp", 0))
			if cheapest < 0 or dp < cheapest:
				cheapest = dp
			tiers.append({
				"tier_id": tid,
				"name": String(td.get("name", tid)),
				"deed_price_cp": dp,
				"base_upkeep_cp": int(td.get("base_upkeep_cp", 0)),
				"max_retainers": int(td.get("max_retainers", 2)),
			})
		var pp := price_preview(maxi(0, cheapest))
		var lines: Array = [
			t("homestead.estate.none_held"),
			String(pp["text"]),
		]
		var c0 := card("homestead.estate", t("homestead.estate.title"), lines, status("idle", "homestead.estate.unclaimed"), true)
		c0["has_estate"] = false
		c0["estate_id"] = 0
		c0["available_tiers"] = tiers
		c0["actions"] = ["manor_acquire"]  # theme-lint: ok (CommandOps id)
		return c0

	var est: Dictionary = m.sim.estates[eid]
	var meta_row: Dictionary = m.meta.get(eid, {}) if m.meta.get(eid) is Dictionary else {}
	var last_wk: Dictionary = meta_row.get("last", {}) if meta_row.get("last") is Dictionary else {}
	var treasury := int(est.get("treasury_cp", 0))
	var upkeep := int(est.get("base_upkeep_cp", 0))
	var tax_bp := int(est.get("tax_rate_bp", 0))
	var risk_bp := int(meta_row.get("risk_bp", 0))
	var roof_bp := int(est.get("roof_integrity_bp", ManorEstateSim.BPS_MAX))
	var levy_until := int(meta_row.get("levy_until_day", -1))
	var levy_on := levy_until >= m.today()
	var active_staff: Array[Dictionary] = []
	for rid_v: Variant in (est.get("retainer_ids", []) as Array):
		var rr := m.sim.get_retainer(int(rid_v))
		if bool(rr.get("active", false)):
			active_staff.append(rr)

	var lines: Array = [
		t("homestead.estate.treasury_upkeep_line", {"treasury": treasury, "upkeep": upkeep}),
		t("homestead.estate.tax_risk_line", {
			"tax_pct": snappedf(float(tax_bp) / 100.0, 0.1),
			"risk_pct": snappedf(float(risk_bp) / 100.0, 0.1),
		}),
		tp("homestead.estate.retainers_count", active_staff.size()),
		t("homestead.estate.levy_active_line", {"day": levy_until}) if levy_on else t("homestead.estate.levy_inactive_line"),
	]
	if not last_wk.is_empty():
		lines.append(t("homestead.estate.last_week_line", {"net": int(last_wk.get("net_cp", 0))}))

	var badge := status("active", "homestead.estate.held")
	if roof_bp < 5000:
		badge = status("critical", "homestead.estate.failing")
	elif risk_bp >= 1500 and not levy_on:
		badge = status("warning", "homestead.estate.raid_threat")
	elif levy_on:
		badge = status("ready", "homestead.estate.levy_guarded")

	var c := card("homestead.estate", String(est.get("name", t("homestead.estate.title"))), lines, badge, true)
	c["has_estate"] = true
	c["estate_id"] = eid
	c["tier_id"] = String(est.get("tier_id", ""))
	c["settlement_name"] = String(est.get("settlement_name", ""))
	c["treasury_cp"] = treasury
	c["base_upkeep_cp"] = upkeep
	c["tax_rate_bp"] = tax_bp
	c["risk_bp"] = risk_bp
	c["roof_pct"] = roof_bp / 100
	c["levy_active"] = levy_on
	c["levy_until_day"] = levy_until
	c["retainer_count"] = active_staff.size()
	c["max_retainers"] = int(est.get("max_retainers", 2))
	c["actions"] = ["manor_hire", "manor_collect", "manor_call_levy"]  # theme-lint: ok (CommandOps ids)
	return c


func family_cards() -> Array:
	var out: Array = []
	var liv := _liv()
	if liv == null:
		return out
	var fm := liv.family.state_of(player_slot)
	var full_name := String(fm.get("full_name", t("homestead.family.unnamed")))
	var gen := int(fm.get("generation", 1))
	var renown := int(fm.get("renown", 0))
	var spouse: Dictionary = fm.get("spouse", {}) if fm.get("spouse") is Dictionary else {}
	var suitors: Dictionary = fm.get("suitors", {}) if fm.get("suitors") is Dictionary else {}
	var children: Array = fm.get("children", []) if fm.get("children") is Array else []
	var designated := String(fm.get("designated_heir_id", ""))
	var heirlooms: Array = fm.get("heirlooms", []) if fm.get("heirlooms") is Array else []
	var pets: Dictionary = fm.get("pets", {}) if fm.get("pets") is Dictionary else {}

	# 1. Lineage & spouse card
	var lin_lines: Array = [
		t("homestead.family.gen_renown_line", {"gen": gen, "renown": renown}),
		t("homestead.family.spouse_line", {"name": String(spouse.get("name", ""))}) if not spouse.is_empty() else t("homestead.family.unmarried"),
		tp("homestead.family.heirlooms_count", heirlooms.size()),
	]
	var lin_badge := status("active", "homestead.family.married") if not spouse.is_empty() else status("info", "homestead.family.single")
	var lc := card("homestead.family.lineage", full_name, lin_lines, lin_badge, true)
	lc["card_kind"] = "lineage"
	lc["generation"] = gen
	lc["renown"] = renown
	lc["married"] = not spouse.is_empty()
	lc["spouse"] = spouse.duplicate(true)
	lc["designated_heir_id"] = designated
	lc["heirlooms"] = heirlooms.duplicate(true)
	lc["heirloom_count"] = heirlooms.size()
	lc["actions"] = ["heir_succeed"] if not children.is_empty() else []
	out.append(lc)

	# 2. Suitors (if not yet married)
	if spouse.is_empty():
		var skeys := suitors.keys()
		skeys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(String(a)) < int(String(b)))
		for sk_v: Variant in skeys:
			var sr: Dictionary = suitors[sk_v]
			var npc_id := int(sr.get("npc_id", 0))
			var app := int(sr.get("approval", 0))
			var stage := String(sr.get("stage", "acquaintance"))
			var can_marry := app >= 80
			var slines: Array = [
				t("homestead.suitor.approval_line", {"approval": app, "stage": _label_for("homestead.courtship", stage)}),
				tp("homestead.suitor.gifts_given", int(sr.get("gifts_given", 0))),
			]
			var sbadge := status("ready", "homestead.suitor.ready_vows") if can_marry else status("info", "homestead.suitor.courting")
			var sc := card("homestead.family.suitor.%d" % npc_id, String(sr.get("name", "")), slines, sbadge, true)
			sc["card_kind"] = "suitor"
			sc["npc_id"] = npc_id
			sc["approval"] = app
			sc["stage"] = stage
			sc["can_marry"] = can_marry
			sc["actions"] = ["family_marry"] if can_marry else []
			out.append(sc)

	# 3. Children & designated heir
	for ch_v: Variant in children:
		if not (ch_v is Dictionary):
			continue
		var ch: Dictionary = ch_v
		var hid := String(ch.get("heir_id", ""))
		var is_heir := hid != "" and hid == designated
		var cname := "%s %s" % [String(ch.get("given_name", "")), String(ch.get("surname", ""))]
		var clines: Array = [
			t("homestead.child.designated_line") if is_heir else t("homestead.child.not_heir_line"),
			t("homestead.child.birth_line", {"day": int(ch.get("birth_day", 0))}),
		]
		var cbadge := status("ready", "homestead.child.heir_badge") if is_heir else status("info", "homestead.child.kin_badge")
		var cc := card("homestead.family.child.%s" % hid, cname.strip_edges(), clines, cbadge, true)
		cc["card_kind"] = "child"
		cc["heir_id"] = hid
		cc["is_designated_heir"] = is_heir
		cc["birth_day"] = int(ch.get("birth_day", 0))
		cc["traits"] = (ch.get("traits", {}) as Dictionary).duplicate(true)
		cc["actions"] = ["heir_succeed"] if is_heir else ["family_designate_heir"]
		out.append(cc)

	# 4. Pets
	var pkeys := pets.keys()
	pkeys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	for pk_v: Variant in pkeys:
		var pid := String(pk_v)
		var pt: Dictionary = pets[pk_v]
		var sp := String(pt.get("species", "hound"))
		var hunger_pct := clampi(int(round(float(pt.get("hunger", 0.0)))), 0, 100)
		var loyalty_pct := clampi(int(round(float(pt.get("loyalty", 60.0)))), 0, 100)
		var plines: Array = [
			t("homestead.pet.species_line", {"species": _label_for("homestead.pet_species", sp)}),
			t("homestead.pet.care_line", {"loyalty_pct": loyalty_pct, "hunger_pct": hunger_pct}),
		]
		var pbadge := status("warning", "homestead.pet.hungry") if hunger_pct >= 75 else status("active", "homestead.pet.loyal")
		var pc := card("homestead.family.pet.%s" % pid, String(pt.get("name", pid)), plines, pbadge, true)
		pc["card_kind"] = "pet"
		pc["pet_id"] = pid
		pc["species"] = sp
		pc["hunger_pct"] = hunger_pct
		pc["loyalty_pct"] = loyalty_pct
		pc["actions"] = ["pet_feed"]
		out.append(pc)

	return out


func rowboat_cards() -> Array:
	var out: Array = []
	var liv := _liv()
	if liv == null or liv.rowboats == null:
		return out
	for b: Dictionary in _slot_boats(liv):
		var bid := int(b.get("boat_id", 0))
		var hull := float(b.get("hull", 100.0))
		var hull_max := maxf(1.0, float(b.get("hull_max", 100.0)))
		var hull_pct := clampi(int(round(100.0 * clampf(hull / hull_max, 0.0, 1.0))), 0, 100)
		var cargo_kg := snappedf(float(b.get("cargo_kg", 0.0)), 0.1)
		var max_kg := snappedf(float(b.get("max_cargo_kg", 160.0)), 0.1)
		var moored := bool(b.get("moored", false))
		var sunk := bool(b.get("sunk", false))
		var dock_id := String(b.get("dock_id", ""))
		var dist_m := int(round(float(b.get("distance_rowed_m", 0.0))))

		var lines: Array = [
			t("homestead.boat.hull_cargo_line", {"hull_pct": hull_pct, "cargo_kg": cargo_kg, "max_kg": max_kg}),
			t("homestead.boat.moored_line", {"dock": dock_id}) if moored else t("homestead.boat.unmoored_line", {"meters": dist_m}),
		]
		var badge := status("ready", "homestead.boat.afloat")
		if sunk:
			badge = status("critical", "homestead.boat.sunk")
		elif hull_pct < 50:
			badge = status("warning", "homestead.boat.damaged")
		elif moored:
			badge = status("info", "homestead.boat.moored")

		var c := card("homestead.boat.%d" % bid, String(b.get("name", t("homestead.boat.untitled"))), lines, badge, not sunk)
		c["boat_id"] = bid
		c["hull_pct"] = hull_pct
		c["cargo_kg"] = cargo_kg
		c["max_cargo_kg"] = max_kg
		c["moored"] = moored
		c["dock_id"] = dock_id
		c["sunk"] = sunk
		c["distance_rowed_m"] = dist_m
		c["actions"] = ["rowboat_moor"] if not sunk else []
		out.append(c)
	return out


func pastime_cards() -> Array:
	var out: Array = []
	var liv := _liv()
	if liv == null:
		return out
	var fm := liv.family.state_of(player_slot)

	# 1. Bone-dice pastime card
	var ledger: Array = fm.get("gambling_ledger", []) if fm.get("gambling_ledger") is Array else []
	var wins := 0
	var net_cp := 0
	for rv: Variant in ledger:
		if rv is Dictionary:
			var r: Dictionary = rv
			if String(r.get("outcome", "")) == "win":
				wins += 1
			net_cp += int(r.get("net_cp", 0))
	var dlines: Array = [
		tp("homestead.pastime.dice_rounds", ledger.size()),
		t("homestead.pastime.dice_record_line", {"wins": wins, "net": net_cp, "limit": FamilyHeirPetsSim.MAX_TABLE_WAGER_CP}),
	]
	var dbadge := status("active", "homestead.pastime.dice_ahead") if net_cp > 0 else (status("caution", "homestead.pastime.dice_down") if net_cp < 0 else status("ready", "homestead.pastime.ready"))
	var dc := card("homestead.pastime.dice", t("homestead.pastime.dice_title"), dlines, dbadge, true)
	dc["pastime_id"] = "bone_dice"
	dc["rounds_played"] = ledger.size()
	dc["wins"] = wins
	dc["net_cp"] = net_cp
	dc["max_wager_cp"] = FamilyHeirPetsSim.MAX_TABLE_WAGER_CP
	dc["actions"] = ["gamble_dice"]
	out.append(dc)

	# 2. Busking & performance pastime card
	var perfs: Array = fm.get("performances", []) if fm.get("performances") is Array else []
	var total_tips := 0
	var total_renown := 0
	for pv: Variant in perfs:
		if pv is Dictionary:
			total_tips += int((pv as Dictionary).get("tips_cp", 0))
			total_renown += int((pv as Dictionary).get("renown_gain", 0))
	var acts: Array[String] = []
	for ak: Variant in FamilyHeirPetsSim.PERFORM_ACTS.keys():
		acts.append(String(ak))
	acts.sort()
	var plines: Array = [
		tp("homestead.pastime.perf_count", perfs.size()),
		t("homestead.pastime.perf_earnings_line", {"tips": total_tips, "renown": total_renown}),
	]
	var pbadge := status("active", "homestead.pastime.acclaimed") if not perfs.is_empty() else status("ready", "homestead.pastime.ready")
	var pc := card("homestead.pastime.perform", t("homestead.pastime.perform_title"), plines, pbadge, true)
	pc["pastime_id"] = "performance"
	pc["performances_count"] = perfs.size()
	pc["total_tips_cp"] = total_tips
	pc["total_renown_gain"] = total_renown
	pc["act_kinds"] = acts
	pc["actions"] = ["perform_act"]
	out.append(pc)
	return out


# ------------------------------------------------------------------ actions (CommandBus)

func farm_create_plot(plot_id: String, biome_id: String = "", fertility: float = -1.0) -> Dictionary:
	var args: Dictionary = {
		"plot_id": plot_id,
		"biome_id": _resolve_biome(biome_id),
	}
	if fertility >= 0.0:
		args["fertility"] = fertility
	return submit("farm_create_plot", args)


func farm_plant(plot_id: String, crop_id: String, season: String = "") -> Dictionary:
	var args: Dictionary = {"plot_id": plot_id, "crop_id": crop_id}
	if season != "":
		args["season"] = season
	return submit("farm_plant", args)


func farm_water(plot_id: String, amount: float = 0.45) -> Dictionary:
	return submit("farm_water", {"plot_id": plot_id, "amount": amount})


func farm_harvest(plot_id: String) -> Dictionary:
	return submit("farm_harvest", {"plot_id": plot_id})


func fish_cast(biome_id: String = "", water_body: String = "river", gear_id: String = "rod_worm", extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["biome_id"] = _resolve_biome(biome_id)
	args["water_body"] = water_body
	args["gear_id"] = gear_id
	return submit("fish_cast", args)


func fish_salt(catch_id: int) -> Dictionary:
	return submit("fish_salt", {"catch_id": catch_id})


func homestead_start(homestead_id: String, plan_id: String = "cottage_small", site_name: String = "", extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["homestead_id"] = homestead_id
	args["plan_id"] = plan_id
	if site_name != "":
		args["site_name"] = site_name
	return submit("homestead_start", args)


func homestead_deliver(homestead_id: String, materials: Dictionary) -> Dictionary:
	return submit("homestead_deliver", {
		"homestead_id": homestead_id,
		"materials": materials.duplicate(true),
	})


func homestead_furnish(homestead_id: String, slot_key: String, item_id: String) -> Dictionary:
	return submit("homestead_furnish", {
		"homestead_id": homestead_id,
		"slot_key": slot_key,
		"item_id": item_id,
	})


func business_open(business_id: String, homestead_id: String, kind: String, business_name: String = "", extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["business_id"] = business_id
	args["homestead_id"] = homestead_id
	args["kind"] = kind
	if business_name != "":
		args["business_name"] = business_name
	return submit("business_open", args)


func business_hire(business_id: String, staff_name: String, role: String = "hand", skill: int = 2, daily_wage_cp: int = -1) -> Dictionary:
	var args: Dictionary = {
		"business_id": business_id,
		"staff_name": staff_name,
		"role": role,
		"skill": skill,
	}
	if daily_wage_cp > 0:
		args["daily_wage_cp"] = daily_wage_cp
	return submit("business_hire", args)


func business_collect(business_id: String) -> Dictionary:
	if CommandOps.has(&"business_collect"):
		return submit("business_collect", {"business_id": business_id})
	return submit("business_withdraw", {"business_id": business_id})


func business_withdraw(business_id: String, amount_cp: int = 0) -> Dictionary:
	var args: Dictionary = {"business_id": business_id}
	if amount_cp > 0:
		args["amount_cp"] = amount_cp
	return submit("business_withdraw", args)


func family_marry(npc_id: int, vow_text: String = "") -> Dictionary:
	var args: Dictionary = {"npc_id": npc_id}
	if vow_text != "":
		args["vow_text"] = vow_text
	return submit("family_marry", args)


func family_designate_heir(heir_id: String) -> Dictionary:
	return submit("family_designate_heir", {"heir_id": heir_id})


func heir_succeed(cause: String = "retirement") -> Dictionary:
	return submit("heir_succeed", {"cause": cause})


func pet_adopt(pet_id: String, species: String = "hound", pet_name: String = "") -> Dictionary:
	return submit("pet_adopt", {
		"pet_id": pet_id,
		"species": species,
		"pet_name": pet_name,
	})


func gamble_dice(wager_cp: int, target_call: String = "high", round_id: int = 0, extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["wager_cp"] = wager_cp
	args["target_call"] = target_call
	args["round_id"] = round_id
	if CommandOps.has(&"gamble_dice"):
		return submit("gamble_dice", args)
	return submit("tavern_gamble", args)  # theme-lint: ok (LivelihoodsSession CommandOp id)


func perform_act(act_kind: String = "lute", venue_kind: String = "square", skill_level: int = 2, crowd_size: int = 12) -> Dictionary:
	return submit("perform_act", {
		"act_kind": act_kind,
		"venue_kind": venue_kind,
		"skill_level": skill_level,
		"crowd_size": crowd_size,
	})


func rowboat_spawn(boat_id: int = 0, boat_name: String = "", extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	if boat_id > 0:
		args["boat_id"] = boat_id
	if boat_name != "":
		args["boat_name"] = boat_name
	return submit("rowboat_spawn", args)


func rowboat_moor(boat_id: int, dock_id: String = "harbor_pier", extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["boat_id"] = boat_id
	args["dock_id"] = dock_id
	return submit("rowboat_moor", args)


func manor_acquire(tier_id: String = "rustic_cottage") -> Dictionary:
	return submit("manor_acquire", {"tier_id": tier_id})  # theme-lint: ok (CommandOps id)


func manor_hire(role: String = "steward") -> Dictionary:
	return submit("manor_hire", {"role": role})  # theme-lint: ok (CommandOps id)


func manor_collect() -> Dictionary:
	return submit("manor_collect", {})  # theme-lint: ok (CommandOps id)


func manor_call_levy() -> Dictionary:
	return submit("manor_call_levy", {})  # theme-lint: ok (CommandOps id)


func snapshot() -> Dictionary:
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"summary": summary_card(),
		"farm": farm_cards(),
		"homesteads": homestead_cards(),
		"manor": manor_card(),  # theme-lint: ok (snapshot field matching manor_card)
		"family": family_cards(),
		"rowboats": rowboat_cards(),
		"pastimes": pastime_cards(),
	}

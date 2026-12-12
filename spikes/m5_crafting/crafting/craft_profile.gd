class_name CraftProfile
extends RefCounted
## Pure, deterministic CraftProfile derivation engine (docs/CRAFTING.md §§3-11).
## Derives real physical & gameplay stats directly from data/crafting/*.json:
##   - Forging: full 17-step pipeline (derivation.json, properties.json, processes.json,
##              quirks.json, parts.json, palettes.json) for weapons, tools, bows & armour.
##   - Settlement CraftProfile: cached 8-product regional profile (npc_profiles.json).
##   - Cooking: ingredient mix, method physics, doneness, cuisine harmony, buffs & spoilage.
##   - Alchemy: bases (water/spirit/oil/holy_water/milk), 6 processes, essence soft-cap,
##              toxicity cutting, stability/shelf life, volatility & delivery ops.
## ZERO hardcoded per-item stat tables. ZERO raw randf()/randi().

const COLD_METHODS := ["knap", "grind", "carve", "lace", "sew", "tan"]
const FLUX_IDS := ["add.lime", "add.bone_ash", "add.salt"]
const FLAVOUR_AXES := ["sweet", "salty", "sour", "bitter", "savoury", "pungent"]
const TIER_MULT := {1: 1.0, 2: 1.8, 3: 4.0, 4: 8.0}
const REF_DENSITY := {
	"metal": 7.8,
	"wood": 0.7,
	"bone": 1.9,
	"stone": 2.6,
	"scale": 1.8,
	"chitin": 1.8,
	"fibre": 0.4,
	"hide": 1.0,
	"fur": 0.4,
	"crystal": 2.6,
}


static func essence_soft(x: float) -> float:
	if x <= 0.0:
		return 0.0
	return (x * 0.6) / (x + 0.6)


static func quality_band_of(q_u8: int) -> String:
	if q_u8 < 64:
		return "crude"
	if q_u8 < 160:
		return "common"
	if q_u8 < 224:
		return "fine"
	return "masterwork"


static func _round_n(v: float, decimals: int) -> float:
	var p := pow(10.0, float(decimals))
	return round(v * p) / p


static func _get_axis(data: CraftingData, mat_row: Dictionary, matter_props: Dictionary, axis: String) -> float:
	var craft_blk: Dictionary = mat_row.get("craft", {})
	if craft_blk.has(axis):
		return float(craft_blk[axis])
	return float(matter_props.get(axis, 0.0))


## Compute deterministic 64-bit craft_key from quantised inputs + process + base + technique.
static func compute_craft_key(domain: String, base_id: String, quantised_inputs: Array, proc: Dictionary, technique: String = "") -> int:
	var canon_inps: Array = []
	for pair: Array in quantised_inputs:
		canon_inps.append([String(pair[0]), int(round(float(pair[1]) * 16.0))])
	canon_inps.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]) < String(b[0]))
	var payload := {
		"domain": domain,
		"base": base_id,
		"inputs": canon_inps,
		"process": proc,
		"technique": technique,
	}
	return CraftRng.hash_variant(payload)


# ==============================================================================
# 1. FORGING / WEAPON / TOOL / ARMOUR DERIVATION (17-step pipeline)
# ==============================================================================

static func derive_forge(data: CraftingData, spec: Dictionary) -> Dictionary:
	var val := data.validate_forge_spec(spec)
	if not val.ok:
		return {"ok": false, "errors": val.errors}

	var base_id := String(spec.get("base", ""))
	var is_armour := data.armour_pieces.has(base_id)
	var base_row: Dictionary = data.armour_pieces[base_id] if is_armour else data.weapons[base_id]
	var family := "armour" if is_armour else String(base_row.get("family", "blade"))
	var proc: Dictionary = spec.get("process", {})
	var technique := String(spec.get("technique", "")) if spec.get("technique") != null else ""
	var measured: Variant = spec.get("measured", null)
	var culture := String(spec.get("culture", "hearthfolk"))
	var creature_ess: Dictionary = spec.get("creature_essence", {})
	var notable_creature := String(spec.get("notable_creature", ""))
	var max_quirks := clampi(int(spec.get("max_quirks", 2)), 0, 2)
	var power_cap_knob := clampf(float(spec.get("power_cap", 1.0)), 0.7, 1.3)
	var variance_knob := clampf(float(spec.get("variance_knob", 0.0)), 0.0, 2.0)
	var world_seed := int(spec.get("world_seed", 1))
	var crafter_id := int(spec.get("crafter_id", 0))
	var craft_serial := int(spec.get("craft_serial", 0))
	var perk_infusion := bool(spec.get("perk_essence_infusion", false))
	var use_fit_formula := bool(spec.get("compute_fit", false))
	var notes: Array[String] = []

	# ------------------------------------------------------------------
	# Step 1: quantise shares to 1/16
	# ------------------------------------------------------------------
	var raw_inputs: Array = []   # [{id, row, matter, share}]
	var key_inputs: Array = []
	for entry: Variant in spec.get("inputs", []):
		var ed: Dictionary = entry
		var mid := String(ed["material"])
		var sh := maxf(1.0 / 16.0, round(float(ed["share"]) * 16.0) / 16.0)
		var mrow: Dictionary = data.materials[mid]
		var mp := data.resolve_material_matter(mid)
		raw_inputs.append({"id": mid, "row": mrow, "matter": mp, "share": sh})
		key_inputs.append([mid, sh])

	var bases: Array = []
	var adds: Array = []
	var base_sum := 0.0
	for item: Dictionary in raw_inputs:
		if String(item.row.get("kind", "")) == "additive":
			adds.append(item)
		else:
			bases.append(item)
			base_sum += float(item.share)
	if base_sum <= 0.0:
		return {"ok": false, "errors": ["no non-additive base material"]}
	for item: Dictionary in bases:
		item["norm_share"] = float(item.share) / base_sum

	# Dominant base input (by share, ties by listed order)
	var dom_base: Dictionary = bases[0]
	for item: Dictionary in bases:
		if float(item.norm_share) > float(dom_base.norm_share):
			dom_base = item

	# ------------------------------------------------------------------
	# Step 2: mix base inputs per properties.json combine rules
	# ------------------------------------------------------------------
	var tbl: Dictionary = {}
	for axis: String in data.property_rules:
		var rule: String = data.property_rules[axis]
		var mean := 0.0
		var vals: Array = []
		for item: Dictionary in bases:
			var v := _get_axis(data, item.row, item.matter, axis)
			var s := float(item.norm_share)
			mean += v * s
			vals.append([v, s])
		match rule:
			"mean":
				tbl[axis] = mean
			"weakest_link":
				var mx := -1e18
				var found := false
				for vs: Array in vals:
					if float(vs[1]) >= (1.0 / 16.0) - 1e-9:
						mx = maxf(mx, float(vs[0])) if found else float(vs[0])
						found = true
				tbl[axis] = mean + 0.5 * ((mx if found else mean) - mean)
			"taint":
				var neg := false
				for vs: Array in vals:
					if float(vs[1]) >= (1.0 / 8.0) - 1e-9 and float(vs[0]) < 0.0:
						neg = true
				tbl[axis] = minf(mean, 0.0) if neg else mean
			"min_share":
				var mn := 1e18
				var found := false
				for vs: Array in vals:
					if float(vs[1]) >= (1.0 / 8.0) - 1e-9:
						mn = minf(mn, float(vs[0])) if found else float(vs[0])
						found = true
				tbl[axis] = mn if found else mean
			"max_share":
				var mx := -1e18
				var found := false
				for vs: Array in vals:
					if float(vs[1]) >= (1.0 / 16.0) - 1e-9:
						mx = maxf(mx, float(vs[0])) if found else float(vs[0])
						found = true
				tbl[axis] = mx if found else mean
			"lustre":
				var mx := float(vals[0][0])
				for vs: Array in vals:
					mx = maxf(mx, float(vs[0]))
				tbl[axis] = mean + 0.3 * (mx - mean)
			"mean_plus_pair":
				var high_cnt := 0
				for vs: Array in vals:
					if float(vs[0]) >= 0.5:
						high_cnt += 1
				tbl[axis] = mean + (0.1 if high_cnt >= 2 else 0.0)
			_:
				tbl[axis] = mean

	var ess_raw: Dictionary = {}
	for eax: String in data.essence_axes:
		ess_raw[eax] = 0.0
	for item: Dictionary in bases:
		var m_ess: Dictionary = item.row.get("essence", {})
		for ek: Variant in m_ess:
			var eks := String(ek)
			ess_raw[eks] = float(ess_raw.get(eks, 0.0)) + float(item.norm_share) * float(m_ess[ek])

	# ------------------------------------------------------------------
	# Step 3: alloy rules (in derivation.json listed order)
	# ------------------------------------------------------------------
	var snapped_alloy := ""
	var alloy_label_mat := String(dom_base.id)
	var electrum_val_mult := 1.0

	# 3a. alloy.carburised: non-steel ferrous + add.carbon
	var has_nonsteel_ferrous := false
	for item: Dictionary in bases:
		var mid := String(item.id)
		if mid.begins_with("ferrous.") and mid != "ferrous.steel":
			has_nonsteel_ferrous = true
	var carbon_share := 0.0
	for item: Dictionary in adds:
		if String(item.id) == "add.carbon":
			carbon_share += float(item.share)
	if has_nonsteel_ferrous and carbon_share > 0.0:
		var t_carb := minf(carbon_share / 0.125, 1.0) * (0.6 + 0.4 * float(tbl["purity"]))
		var st_row: Dictionary = data.materials["ferrous.steel"]
		var st_mp := data.resolve_material_matter("ferrous.steel")
		for ax: String in ["hardness", "toughness", "edge", "flex", "hardenability", "lustre"]:
			var tv := _get_axis(data, st_row, st_mp, ax)
			tbl[ax] = float(tbl[ax]) + (tv - float(tbl[ax])) * (0.9 * t_carb)
		notes.append("alloy.carburised: t=%.2f toward steel" % t_carb)
		if t_carb >= 0.75:
			snapped_alloy = "ferrous.steel"
			alloy_label_mat = "ferrous.steel"

	# 3b. alloy.bronze: cuprous.copper + cuprous.tin
	var cu_share := 0.0
	var sn_share := 0.0
	for item: Dictionary in bases:
		if String(item.id) == "cuprous.copper":
			cu_share += float(item.norm_share)
		elif String(item.id) == "cuprous.tin":
			sn_share += float(item.norm_share)
	if cu_share > 0.0 and sn_share > 0.0:
		var tin_f := sn_share / (sn_share + cu_share)
		var w_br := 0.0
		if tin_f >= (1.0 / 16.0) - 1e-9 and tin_f <= (3.0 / 16.0) + 1e-9:
			w_br = 1.0
		elif tin_f < (1.0 / 16.0):
			w_br = clampf(tin_f / (1.0 / 16.0), 0.0, 1.0)
		else:
			w_br = clampf(1.0 - (tin_f - (3.0 / 16.0)) / (1.0 / 8.0), 0.0, 1.0)
		var br_row: Dictionary = data.materials["cuprous.bronze"]
		var br_mp := data.resolve_material_matter("cuprous.bronze")
		for ax: String in data.property_rules:
			var tv := _get_axis(data, br_row, br_mp, ax)
			tbl[ax] = float(tbl[ax]) + (tv - float(tbl[ax])) * w_br
		var br_ess: Dictionary = br_row.get("essence", {})
		for eax: String in data.essence_axes:
			var te := float(br_ess.get(eax, 0.0))
			ess_raw[eax] = float(ess_raw[eax]) + (te - float(ess_raw[eax])) * w_br
		if tin_f > (3.0 / 16.0):
			tbl["brittle"] = float(tbl["brittle"]) + 2.0 * (tin_f - (3.0 / 16.0))
		notes.append("alloy.bronze: tin %.3f, snap weight %.2f" % [tin_f, w_br])
		if w_br >= 0.75:
			snapped_alloy = "cuprous.bronze"
			alloy_label_mat = "cuprous.bronze"

	# 3c. alloy.electrum: noble.gold + noble.silver, each >= 1/4
	var au_share := 0.0
	var ag_share := 0.0
	for item: Dictionary in bases:
		if String(item.id) == "noble.gold":
			au_share += float(item.norm_share)
		elif String(item.id) == "noble.silver":
			ag_share += float(item.norm_share)
	if au_share >= 0.25 - 1e-9 and ag_share >= 0.25 - 1e-9:
		tbl["lustre"] = float(tbl["lustre"]) + 0.05
		tbl["hardness"] = float(tbl["hardness"]) + 0.05
		electrum_val_mult = 1.1
		snapped_alloy = "electrum"
		notes.append("alloy.electrum: gold+silver >= 1/4")

	# 3d. alloy.crucible: st.guild_forge with recipe 'crucible'
	if String(proc.get("station", "")) == "st.guild_forge" and String(spec.get("recipe", "")) == "crucible" and has_nonsteel_ferrous and carbon_share > 0.0:
		tbl["purity"] = float(tbl["purity"]) + 0.10
		snapped_alloy = "ferrous.steel"
		alloy_label_mat = "ferrous.steel"
		notes.append("alloy.crucible: purity +0.10 steel bar")

	# ------------------------------------------------------------------
	# Step 4: additives (saturation + overdose penalties)
	# ------------------------------------------------------------------
	var additive_patterns: Array[String] = []
	for item: Dictionary in adds:
		var ad: Dictionary = item.row.get("additive", {})
		var ms := float(ad.get("max_share", 0.0625))
		var sh := float(item.share)
		var frac := minf(sh / ms, 1.0)
		var at_sat: Dictionary = ad.get("at_saturation", {})
		for k: Variant in at_sat:
			var ks := String(k)
			if ks == "alloy":
				continue
			if ks.begins_with("essence."):
				var ek := ks.substr(8)
				ess_raw[ek] = float(ess_raw.get(ek, 0.0)) + float(at_sat[k]) * frac
			else:
				tbl[ks] = float(tbl.get(ks, 0.0)) + float(at_sat[k]) * frac
		var pat := String(ad.get("pattern", "none"))
		if pat != "none" and not (pat in additive_patterns):
			additive_patterns.append(pat)
		if sh > ms + 1e-9:
			var over_steps := int(round((sh - ms) * 16.0))
			tbl["purity"] = float(tbl["purity"]) - 0.08 * float(over_steps)
			tbl["brittle"] = float(tbl["brittle"]) + 0.05 * float(over_steps)
			notes.append("overdose(%s): too much (+%d/16 -> purity -%.2f, brittle +%.2f)" % [
				String(item.id), over_steps, 0.08 * float(over_steps), 0.05 * float(over_steps)])

	# ------------------------------------------------------------------
	# Step 5: heat (cold methods skip steps 5-9 with W = 1)
	# ------------------------------------------------------------------
	var hs_id := String(proc.get("hs", "hs.charcoal"))
	var hs_row: Dictionary = data.heat_sources[hs_id]
	var q_id := String(proc.get("quench", "q.air"))
	var q_row: Dictionary = data.quench_media[q_id]
	var t_id := String(proc.get("temper", "t.none"))
	var t_row: Dictionary = data.tempers[t_id]
	var st_id := String(proc.get("station", "st.forge"))
	var st_row: Dictionary = data.stations[st_id]
	var folds := clampi(int(proc.get("folds", 0)), 0, 12)
	var skill := clampf(float(proc.get("skill", 40.0)), 0.0, 100.0)
	var tool_q := clampf(float(proc.get("tool_q", 0.5)), 0.0, 1.0)
	var use_bellows := bool(proc.get("bellows", false))
	var soak_ratio := clampf(float(proc.get("soak_ratio", 1.0)), 0.0, 4.0)

	var base_peak_raw: Variant = hs_row.get("base_peak_c", 1500)
	var base_peak_c := float(base_peak_raw) if (base_peak_raw is int or base_peak_raw is float) else 1500.0
	var bellows_skill := 0.5 + 0.5 * (skill / 100.0)
	var src_max_c := base_peak_c + (float(hs_row.get("bellows_c", 0.0)) * bellows_skill if use_bellows else 0.0)

	var dom_proc: Dictionary = dom_base.row.get("process", {})
	var craft_method := String(dom_proc.get("method", "forge"))
	var is_cold := (craft_method in COLD_METHODS) or (st_id == "st.knapping_stone")

	var working_W := 1.0
	var peak_c: Variant = null
	var work_c: Variant = null
	var evenness := float(hs_row.get("evenness", 0.7))
	var hg := 0.0
	var hairline_crack := false

	if is_cold:
		working_W = 1.0
		notes.append("cold method (%s): no heat, quench or temper; W = 1" % craft_method)
	else:
		var lo := 0.0
		var hi := 9999.0
		if snapped_alloy == "cuprous.bronze":
			var bw: Array = (data.materials["cuprous.bronze"] as Dictionary).get("craft", {}).get("work_c", [600, 850])
			lo = float(bw[0])
			hi = float(bw[1])
			tbl["melt"] = float(data.resolve_material_matter("cuprous.bronze").get("melt", 950.0))
		else:
			var found_w := false
			for item: Dictionary in bases:
				var cb: Dictionary = item.row.get("craft", {})
				if cb.has("work_c") and float(item.norm_share) >= (1.0 / 8.0) - 1e-9:
					var wc: Array = cb["work_c"]
					lo = maxf(lo, float(wc[0])) if found_w else float(wc[0])
					hi = minf(hi, float(wc[1])) if found_w else float(wc[1])
					found_w = true
			if not found_w:
				lo = 850.0
				hi = 1200.0
		var disjoint_window := lo > hi
		work_c = null if disjoint_window else [int(round(lo)), int(round(hi))]
		if disjoint_window:
			notes.append("disjoint metal work windows (max_lo %.0f > min_hi %.0f C)" % [lo, hi])

		if measured is Dictionary:
			var md: Dictionary = measured
			var def_target := 0.5 * (lo + hi) if disjoint_window else (lo + 0.6 * (hi - lo))
			peak_c = float(md.get("peak_c", def_target)) if md.get("peak_c") != null else def_target
			evenness = clampf(float(md.get("evenness", evenness)) if md.get("evenness") != null else evenness, 0.0, 1.0)
			if md.has("soak_ratio") and md["soak_ratio"] != null:
				soak_ratio = clampf(float(md["soak_ratio"]), 0.0, 4.0)
		else:
			var target := 0.5 * (lo + hi) if disjoint_window else (lo + 0.6 * (hi - lo))
			var ctrl := float(hs_row.get("control", 0.9))
			peak_c = minf(src_max_c, target + maxf(0.0, src_max_c - target) * (1.0 - ctrl * (0.5 + 0.5 * skill / 100.0)))

		var p_val := float(peak_c)
		var h := 1.0
		if p_val < lo:
			var h_lo := clampf(1.0 - (lo - p_val) / 200.0, 0.0, 1.0)
			h = minf(h, h_lo)
			tbl["brittle"] = float(tbl["brittle"]) + 0.1 * (1.0 - h_lo)
			notes.append("below work window (%.0f < %.0f C): cold-worked brittle penalty" % [p_val, lo])
		if p_val > hi:
			var h_hi := clampf(1.0 - (p_val - hi) / 300.0, 0.2, 1.0)
			h = minf(h, h_hi)
			tbl["purity"] = float(tbl["purity"]) - (p_val - hi) / 1000.0
			notes.append("above work window (%.0f > %.0f C): overheated purity loss" % [p_val, hi])

		working_W = h * (0.6 + 0.4 * evenness * minf(1.0, soak_ratio))

		# Over-soak penalty (processes.json time.soak)
		if soak_ratio > 2.0:
			var extra_steps := soak_ratio - 2.0
			tbl["purity"] = float(tbl["purity"]) - 0.02 * extra_steps
			if snapped_alloy == "ferrous.steel" or String(dom_base.id) == "ferrous.steel":
				tbl["edge"] = float(tbl["edge"]) - 0.03 * extra_steps

		# ------------------------------------------------------------------
		# Step 6: fuel (impurity minus flux + heat-source transfers x uptake)
		# ------------------------------------------------------------------
		var flux_share := 0.0
		for item: Dictionary in adds:
			if String(item.id) in FLUX_IDS:
				flux_share += float(item.share)
		var impurity := float(hs_row.get("impurity", 0.0))
		tbl["purity"] = float(tbl["purity"]) - impurity * (1.0 - minf(flux_share / 0.0625, 1.0))

		var uptake := 1.0 if perk_infusion else (0.5 + 0.5 * clampf(float(tbl["resonance"]), 0.0, 1.0))
		var hs_tr: Dictionary = hs_row.get("transfer", {})
		for k: Variant in hs_tr:
			var ks := String(k)
			if ks.begins_with("essence."):
				var ek := ks.substr(8)
				ess_raw[ek] = float(ess_raw.get(ek, 0.0)) + float(hs_tr[k]) * uptake
			else:
				tbl[ks] = float(tbl.get(ks, 0.0)) + float(hs_tr[k]) * uptake

		# ------------------------------------------------------------------
		# Step 7: folds (or cold work_hammer for non-hardenable copper/bronze/noble)
		# ------------------------------------------------------------------
		var can_work_hammer := (technique == "work_hammer" and float(tbl["hardenability"]) <= 0.15 + 1e-9)
		if technique == "work_hammer" and not can_work_hammer:
			notes.append("work_hammer skipped: requires non-hardenable metal (bronze/copper/noble)")
		if folds > 0:
			var f_flt := float(folds)
			if can_work_hammer:
				tbl["hardness"] = float(tbl["hardness"]) + 0.15 * f_flt / (f_flt + 3.0)
			else:
				tbl["purity"] = float(tbl["purity"]) + (1.0 - float(tbl["purity"])) * 0.35 * f_flt / (f_flt + 3.0)
			tbl["edge"] = float(tbl["edge"]) + 0.04 * f_flt / (f_flt + 3.0)

		# ------------------------------------------------------------------
		# Step 8: quench
		# ------------------------------------------------------------------
		var sev := float(q_row.get("severity", 0.1))
		hg = float(tbl["hardenability"]) * sev * 0.35
		tbl["hardness"] = float(tbl["hardness"]) + hg
		tbl["brittle"] = float(tbl["brittle"]) + float(tbl["hardenability"]) * (sev * sev) * 0.40
		uptake = 1.0 if perk_infusion else (0.5 + 0.5 * clampf(float(tbl["resonance"]), 0.0, 1.0))
		var q_tr: Dictionary = q_row.get("transfer", {})
		for k: Variant in q_tr:
			var ks := String(k)
			if ks == "creature_essence":
				for ce: Variant in creature_ess:
					var cek := String(ce)
					ess_raw[cek] = float(ess_raw.get(cek, 0.0)) + float(creature_ess[ce]) * float(q_tr[k]) * uptake
			elif ks.begins_with("essence."):
				var ek := ks.substr(8)
				ess_raw[ek] = float(ess_raw.get(ek, 0.0)) + float(q_tr[k]) * uptake
			else:
				tbl[ks] = float(tbl.get(ks, 0.0)) + float(q_tr[k]) * uptake
		if q_id == "q.water" and float(tbl["brittle"]) > 0.30 and evenness < 0.60 and bool(spec.get("apply_water_crack", false)):
			hairline_crack = true
			tbl["brittle"] = float(tbl["brittle"]) + 0.05
			notes.append("quench hazard: deterministic water hairline crack (brittle +0.05)")
		elif q_id == "q.oil" or q_id == "q.fat":
			notes.append("quench hazard: %s flare above 180-200 C" % String(q_row.get("material", q_id)))

		# ------------------------------------------------------------------
		# Step 9: temper
		# ------------------------------------------------------------------
		var tk := float(t_row.get("k", 0.0))
		tbl["brittle"] = float(tbl["brittle"]) * (1.0 - 0.6 * tk)
		tbl["hardness"] = float(tbl["hardness"]) - 0.4 * tk * hg
		tbl["toughness"] = float(tbl["toughness"]) + 0.25 * tk * (1.0 - float(tbl["toughness"]))

	# ------------------------------------------------------------------
	# Step 10: technique
	# ------------------------------------------------------------------
	var ferrous_bases: Array = []
	for item: Dictionary in bases:
		if String(item.id).begins_with("ferrous."):
			ferrous_bases.append(item)
	var tech_applied := ""
	var tech_val_mult := 1.0
	if technique == "pattern_weld" and folds >= 3 and ferrous_bases.size() >= 2:
		var min_h := 1e9
		var max_h := -1e9
		for fb: Dictionary in ferrous_bases:
			var hb := _get_axis(data, fb.row, fb.matter, "hardenability")
			min_h = minf(min_h, hb)
			max_h = maxf(max_h, hb)
		if (max_h - min_h) >= 0.1 - 1e-9:
			tbl["toughness"] = float(tbl["toughness"]) + 0.08
			tbl["edge"] = float(tbl["edge"]) + 0.04
			tech_applied = "pattern_weld"
	elif technique == "differential":
		tbl["toughness"] = float(tbl["toughness"]) + 0.08
		tbl["brittle"] = float(tbl["brittle"]) * 0.8
		tech_applied = "differential"
	elif technique == "inlay":
		var inlay_mat := String(spec.get("inlay_material", "noble.gold"))
		var inlay_share := clampf(float(spec.get("inlay_share", 0.0625)), 0.0625, 0.125)
		if data.materials.has(inlay_mat):
			var im_row: Dictionary = data.materials[inlay_mat]
			var im_mp := data.resolve_material_matter(inlay_mat)
			var il := _get_axis(data, im_row, im_mp, "lustre")
			var isanc := _get_axis(data, im_row, im_mp, "sanctity")
			tech_val_mult *= (1.0 + 2.0 * il * inlay_share)
			tbl["sanctity"] = float(tbl["sanctity"]) + 0.5 * isanc
			tech_applied = "inlay"
	elif technique == "etch":
		tech_val_mult *= 1.2
		tech_applied = "etch"
	elif technique == "work_hammer":
		if float(tbl["hardenability"]) <= 0.15 + 1e-9:
			tech_applied = "work_hammer"

	# ------------------------------------------------------------------
	# Step 11: precision
	# ------------------------------------------------------------------
	var precision := clampf(0.20 * working_W + 0.60 * (skill / 100.0) + 0.20 * tool_q, 0.0, 1.0)
	if bool(spec.get("rock_hammer", false)):
		precision = minf(precision, 0.6)
	tbl["edge"] = float(tbl["edge"]) * (0.75 + 0.25 * precision) + 0.1 * float(tbl["purity"])

	# ------------------------------------------------------------------
	# Step 12: clamp all axes + essence_soft
	# ------------------------------------------------------------------
	for ax: String in data.property_clamps:
		var cl: Array = data.property_clamps[ax]
		tbl[ax] = clampf(float(tbl.get(ax, 0.0)), float(cl[0]), float(cl[1]))

	var ess_soft: Dictionary = {}
	var ess_out: Dictionary = {}
	for eax: String in data.essence_axes:
		var sv := essence_soft(float(ess_raw.get(eax, 0.0)))
		ess_soft[eax] = sv
		if sv > 0.0005:
			ess_out[eax] = _round_n(sv, 3)

	# ------------------------------------------------------------------
	# Steps 13 & 14: quality & deterministic CRF_Variance
	# ------------------------------------------------------------------
	var hn := float(tbl["hardness"]) / 1.6
	var dn := float(tbl["density"]) / 8.0
	var fit_val := 1.0
	if use_fit_formula:
		fit_val = _compute_fit(family, tbl, hn, dn)
	var variance := 0.0
	if variance_knob > 0.0 and crafter_id != 0:
		variance = CraftRng.draw_bell(world_seed, crafter_id, CraftRng.STREAM_CRF_VARIANCE, craft_serial, 0.01 * variance_knob)
	var st_score := float(st_row.get("score", 0.5))
	var q01 := clampf(0.15 * working_W + 0.40 * precision + 0.20 * float(tbl["purity"]) + 0.15 * st_score + 0.10 * fit_val + variance, 0.0, 1.0)
	var quality_u8 := int(round(255.0 * q01))
	var band := quality_band_of(quality_u8)
	var qb: Dictionary = data.quality_bands.get(band, {"dmg": 1.0, "durability": 1.0, "value": 1.0})

	# ------------------------------------------------------------------
	# Step 15: combat / physical stats & matter_props
	# ------------------------------------------------------------------
	var dmg_mult := 1.0
	if family == "blunt":
		dmg_mult = clampf(0.70 + 0.35 * minf(dn, 1.2) + 0.10 * hn, 0.6, 1.25)
	else:
		dmg_mult = clampf(0.75 + 0.30 * float(tbl["edge"]) + 0.15 * hn + 0.05 * minf(dn, 1.0), 0.6, 1.25)
	var dur_mult := clampf(0.3 + 1.2 * float(tbl["toughness"]) * (1.0 - float(tbl["brittle"])) + 0.2 * hn, 0.25, 2.0)
	var armour_mult := clampf(0.70 + 0.25 * hn + 0.25 * float(tbl["toughness"]) - 0.20 * float(tbl["brittle"]), 0.6, 1.3)

	var part_role := String(dom_base.row.get("kind", "metal"))
	var ref_d := float(REF_DENSITY.get(part_role, 7.8))
	if part_role == "stone" or part_role == "crystal":
		# Weapon blade/head mass reference in derivation.json examples uses metal reference 7.8 for blades/knives
		if not is_armour and family in ["blade", "short", "heavy", "blunt", "polearm"]:
			ref_d = 7.8
	var mass_mult := clampf((float(tbl["density"]) / ref_d) * pow(0.97, float(folds)), 0.3, 2.5)
	var base_mass_kg := float(base_row.get("mass_kg", 1.0))
	var grip_mass_mult := float(spec.get("secondary_mass_mult", 1.0))
	var mass_kg := base_mass_kg * (mass_mult if is_armour else (0.70 * mass_mult + 0.30 * grip_mass_mult))

	var max_tier := 1
	for item: Dictionary in raw_inputs:
		max_tier = maxi(max_tier, int(item.row.get("tier", 1)))
	var tier_m := float(TIER_MULT.get(max_tier, 1.0))
	var base_value_mult := (0.5 + float(tbl["lustre"])) * tier_m * electrum_val_mult * tech_val_mult

	# ------------------------------------------------------------------
	# Step 16: quirks + near-miss hints
	# ------------------------------------------------------------------
	var quirk_eval := _evaluate_quirks(data, raw_inputs, bases, adds, ferrous_bases, dom_base, snapped_alloy,
			tbl, ess_soft, mass_mult, dur_mult, folds, q_id, notable_creature, family, max_tier, max_quirks)
	var chosen_quirks: Array[String] = quirk_eval.quirks
	var eligible_quirks: Array[String] = quirk_eval.eligible
	var near_misses: Array[Dictionary] = quirk_eval.near_misses

	# Quirk value multipliers for full economy pricing (base value_mult preserved separately for reference parity)
	var quirk_val_mult := 1.0
	if "pattern_bloom" in chosen_quirks:
		quirk_val_mult *= 1.5
	if "vain" in chosen_quirks:
		quirk_val_mult *= 1.3
	var economy_value_mult := base_value_mult * float(qb.get("value", 1.0)) * quirk_val_mult

	var stats: Dictionary = {
		"dmg_mult": _round_n(dmg_mult, 3),
		"durability_mult": _round_n(dur_mult, 3),
		"mass_mult": _round_n(mass_mult, 3),
		"value_mult": _round_n(base_value_mult, 3),
		"economy_value_mult": _round_n(economy_value_mult, 3),
		"quality": quality_u8,
		"band": band,
		"mass_kg": _round_n(mass_kg, 2),
	}

	if is_armour:
		var con_id := String(spec.get("construction", (base_row.get("constructions", ["con.plate"]) as Array)[0]))
		var con_row: Dictionary = data.armour_constructions.get(con_id, {"reduce": {"cut": 0.5, "pierce": 0.4, "crush": 0.2}, "poise_per_kg": 1.8})
		var red: Dictionary = con_row.get("reduce", {})
		stats["armour_mult"] = _round_n(armour_mult, 3)
		stats["construction"] = con_id
		stats["cut_reduce"] = _round_n(clampf(float(red.get("cut", 0.5)) * armour_mult, 0.0, 0.95), 3)
		stats["pierce_reduce"] = _round_n(clampf(float(red.get("pierce", 0.4)) * armour_mult, 0.0, 0.95), 3)
		stats["crush_reduce"] = _round_n(clampf(float(red.get("crush", 0.2)) * armour_mult, 0.0, 0.95), 3)
		stats["poise"] = _round_n(mass_kg * float(con_row.get("poise_per_kg", 1.8)), 2)
		stats["durability_hits"] = int(round(300.0 * dur_mult * float(qb.get("durability", 1.0))))
	else:
		var base_light := _weapon_base_light(base_row)
		var raw_light := base_light * dmg_mult * float(qb.get("dmg", 1.0))
		var capped_light := minf(raw_light, base_light * 1.40 * power_cap_knob)
		var base_dur := float(base_row.get("durability", 300))
		var capped_dur := minf(base_dur * dur_mult * float(qb.get("durability", 1.0)), base_dur * 3.0)
		stats["light_damage"] = _round_n(capped_light, 1)
		stats["durability_hits"] = int(round(capped_dur))
		stats["block_eff"] = _round_n(float(base_row.get("block_eff", 0.5)) * (0.9 + 0.2 * float(tbl["toughness"])), 3)
		if family == "ranged":
			stats["bow_draw_mult"] = _round_n(clampf(0.6 + 0.6 * float(tbl["flex"]), 0.6, 1.3), 3)

	# ------------------------------------------------------------------
	# Step 17: ItemLook plan + craft_key + matter_props
	# ------------------------------------------------------------------
	var craft_key := compute_craft_key("forge", base_id, key_inputs, {
		"hs": hs_id, "bellows": use_bellows, "quench": q_id, "temper": t_id,
		"folds": folds, "skill": int(round(skill)), "tool_q": _round_n(tool_q, 2), "station": st_id,
	}, technique)
	var look_seed := CraftRng.draw_u32(world_seed, craft_key, CraftRng.STREAM_CNT_ITEM_LOOK, 0)
	var look := _build_item_look(data, base_id, base_row, family, dom_base, alloy_label_mat,
			q_row, t_row, tbl, precision, mass_mult, craft_method, culture, folds,
			additive_patterns, tech_applied, chosen_quirks, look_seed, world_seed)

	# MatterSim gear props (head/plate mix + corrosion/burn target)
	var dom_matter: Dictionary = dom_base.matter
	var corrode_target := String(dom_matter.get("corrode_into", ""))
	if snapped_alloy == "cuprous.bronze":
		corrode_target = String(data.resolve_material_matter("cuprous.bronze").get("corrode_into", "verdigris"))
	var burn_target := String(dom_matter.get("burn_into", ""))
	var matter_props := {
		"density": _round_n(float(tbl["density"]), 3),
		"hardness": _round_n(float(tbl["hardness"]), 3),
		"brittle": _round_n(float(tbl["brittle"]), 3),
		"resist": _round_n(float(tbl["resist"]), 3),
		"electric": _round_n(float(tbl["electric"]), 3),
		"conductivity": _round_n(float(tbl["conductivity"]), 3),
		"sanctity": _round_n(float(tbl["sanctity"]), 3),
		"melt": _round_n(float(tbl["melt"]), 1),
		"ignite": float(tbl["ignite"]),
		"fuel": _round_n(float(tbl["fuel"]), 3),
		"porosity": _round_n(float(tbl["porosity"]), 3),
		"emission": _round_n(float(tbl["emission"]), 3),
		"gear_class": String(dom_base.row.get("gear_class", "gear.ferrous")),
		"corrode_into": corrode_target,
		"burn_into": burn_target,
	}

	var prop_table := {
		"density": _round_n(float(tbl["density"]), 3),
		"hardness": _round_n(float(tbl["hardness"]), 3),
		"brittle": _round_n(float(tbl["brittle"]), 3),
		"resist": _round_n(float(tbl["resist"]), 3),
		"electric": _round_n(float(tbl["electric"]), 3),
		"conductivity": _round_n(float(tbl["conductivity"]), 3),
		"sanctity": _round_n(float(tbl["sanctity"]), 3),
		"melt": _round_n(float(tbl["melt"]), 1),
		"toughness": _round_n(float(tbl["toughness"]), 3),
		"edge": _round_n(float(tbl["edge"]), 3),
		"flex": _round_n(float(tbl["flex"]), 3),
		"workability": _round_n(float(tbl["workability"]), 3),
		"purity": _round_n(float(tbl["purity"]), 3),
		"lustre": _round_n(float(tbl["lustre"]), 3),
		"resonance": _round_n(float(tbl["resonance"]), 3),
		"essence": ess_out,
	}

	var process_summary := _format_forge_summary(data, is_cold, craft_method, hs_id, q_id, t_id, folds, st_id, tech_applied)

	return {
		"ok": true,
		"domain": "forge",
		"base": base_id,
		"family": family,
		"dominant_material": alloy_label_mat,
		"snapped_alloy": snapped_alloy,
		"craft_key": craft_key,
		"craft_key_hex": CraftRng.to_hex64(craft_key),
		"look_seed": look_seed,
		"heat": {
			"source_max_c": int(round(src_max_c)),
			"peak_c": int(round(float(peak_c))) if peak_c != null else null,
			"work_c": work_c,
			"evenness": _round_n(evenness, 3),
			"working_factor_W": _round_n(working_W, 3),
		},
		"precision": _round_n(precision, 3),
		"notes": notes,
		"hairline_crack": hairline_crack,
		"property_table": prop_table,
		"stats": stats,
		"quirks": chosen_quirks,
		"quirks_eligible": eligible_quirks,
		"near_misses": near_misses,
		"look": look,
		"matter_props": matter_props,
		"process_summary": process_summary,
	}


static func _compute_fit(family: String, tbl: Dictionary, hn: float, dn: float) -> float:
	match family:
		"blade", "polearm":
			return clampf(0.5 * float(tbl["edge"]) + 0.3 * float(tbl["toughness"]) + 0.2 * (1.0 - float(tbl["brittle"])), 0.0, 1.0)
		"short":
			return clampf(0.7 * float(tbl["edge"]) + 0.3 * float(tbl["toughness"]), 0.0, 1.0)
		"heavy":
			return clampf(0.4 * hn + 0.4 * float(tbl["toughness"]) + 0.2 * float(tbl["edge"]), 0.0, 1.0)
		"blunt":
			return clampf(0.6 * minf(dn, 1.0) + 0.4 * float(tbl["toughness"]), 0.0, 1.0)
		"ranged":
			return clampf(0.7 * float(tbl["flex"]) + 0.3 * float(tbl["toughness"]), 0.0, 1.0)
		"armour":
			return clampf(0.4 * hn + 0.4 * float(tbl["toughness"]) + 0.2 * (1.0 - float(tbl["brittle"])), 0.0, 1.0)
		_:
			return 1.0


static func _weapon_base_light(wpn_row: Dictionary) -> float:
	var fam := String(wpn_row.get("family", "blade"))
	var sw: Dictionary = wpn_row.get("swing", {})
	var th: Dictionary = wpn_row.get("thrust", {})
	var best_sw := 0.0
	for k: Variant in sw:
		best_sw = maxf(best_sw, float(sw[k]))
	var best_th := 0.0
	for k: Variant in th:
		best_th = maxf(best_th, float(th[k]))
	if fam == "polearm" and best_th > 0.0:
		return best_th
	if best_sw > 0.0:
		return best_sw
	if best_th > 0.0:
		return best_th
	var dmg_blk: Variant = wpn_row.get("dmg", {})
	if dmg_blk is Dictionary:
		var best_d := 0.0
		for k: Variant in (dmg_blk as Dictionary):
			best_d = maxf(best_d, float((dmg_blk as Dictionary)[k]))
		if best_d > 0.0:
			return best_d
	if fam == "ranged":
		return 14.0 * float(wpn_row.get("dmg_mult", 1.0))
	return 14.0


static func _evaluate_quirks(
	data: CraftingData,
	raw_inputs: Array,
	bases: Array,
	adds: Array,
	ferrous_bases: Array,
	dom_base: Dictionary,
	snapped_alloy: String,
	tbl: Dictionary,
	ess_soft: Dictionary,
	mass_mult: float,
	dur_mult: float,
	folds: int,
	q_id: String,
	notable_creature: String,
	family: String,
	max_tier: int,
	max_quirks: int
) -> Dictionary:
	var eligible: Array[String] = []
	var near_misses: Array[Dictionary] = []

	var sanc := float(tbl["sanctity"])
	if sanc >= 0.20 - 1e-9:
		eligible.append("holy_edge")
	elif sanc >= 0.10 - 1e-9:
		near_misses.append({"quirk": "holy_edge", "axis": "sanctity", "value": _round_n(sanc, 3), "threshold": 0.20, "hint": "The silver almost took; a harsher quench or more dust."})
	if sanc <= -0.20 + 1e-9:
		eligible.append("grave_touched")
	elif sanc <= -0.10 + 1e-9:
		near_misses.append({"quirk": "grave_touched", "axis": "sanctity", "value": _round_n(sanc, 3), "threshold": -0.20, "hint": "Faintly tainted; darker dust or profane water would turn it."})

	var eh := float(ess_soft.get("heat", 0.0))
	if eh >= 0.25 - 1e-9:
		eligible.append("ember_veined")
	elif eh >= 0.125 - 1e-9:
		near_misses.append({"quirk": "ember_veined", "axis": "essence.heat", "value": _round_n(eh, 3), "threshold": 0.25, "hint": "Warm to the palm; hotter essence or ember dust would awaken veins."})

	var ec := float(ess_soft.get("cold", 0.0))
	if ec >= 0.25 - 1e-9:
		eligible.append("rime_bitten")
	elif ec >= 0.125 - 1e-9:
		near_misses.append({"quirk": "rime_bitten", "axis": "essence.cold", "value": _round_n(ec, 3), "threshold": 0.25, "hint": "Chilled metal; frost dust or snow quench would bite deeper."})

	var ech := float(ess_soft.get("charge", 0.0))
	if ech >= 0.25 - 1e-9 and float(tbl["electric"]) >= 0.5:
		eligible.append("storm_touched")
	elif ech >= 0.125 - 1e-9 and float(tbl["electric"]) >= 0.5:
		near_misses.append({"quirk": "storm_touched", "axis": "essence.charge", "value": _round_n(ech, 3), "threshold": 0.25, "hint": "Static hums faintly; storm dust would let it arc."})

	var ee := float(ess_soft.get("earth", 0.0))
	if ee >= 0.20 - 1e-9:
		eligible.append("earthbound")
	elif ee >= 0.10 - 1e-9:
		near_misses.append({"quirk": "earthbound", "axis": "essence.earth", "value": _round_n(ee, 3), "threshold": 0.20, "hint": "Heavy-footed balance; deeper ore would root it to the hand."})

	var bog_share := 0.0
	for item: Dictionary in raw_inputs:
		if String(item.id) == "ferrous.bog":
			bog_share += float(item.share)
	if bog_share >= 0.5 - 1e-9 and float(tbl["brittle"]) >= 0.2 - 1e-9:
		eligible.append("cold_short")

	if float(tbl["brittle"]) >= 0.45:
		eligible.append("brittle_warning")
	if float(tbl["resist"]) <= 0.15:
		eligible.append("rusts_fast")
	if float(tbl["resist"]) >= 0.80 - 1e-9:
		eligible.append("rust_proof")
	elif float(tbl["resist"]) >= 0.75 - 1e-9:
		near_misses.append({"quirk": "rust_proof", "axis": "resist", "value": _round_n(float(tbl["resist"]), 3), "threshold": 0.80, "hint": "Nearly stainless; slightly cleaner resist seals it."})

	if float(tbl["edge"]) >= 0.80 - 1e-9:
		eligible.append("keen")
	elif float(tbl["edge"]) >= 0.75 - 1e-9:
		near_misses.append({"quirk": "keen", "axis": "edge", "value": _round_n(float(tbl["edge"]), 3), "threshold": 0.80, "hint": "Almost keen; higher precision or purity sharpens the bevel."})

	if float(tbl["edge"]) >= 0.90 - 1e-9 and float(tbl["brittle"]) >= 0.60 - 1e-9:
		eligible.append("razor")

	if float(tbl["flex"]) >= 0.50 - 1e-9 and float(tbl["resonance"]) >= 0.50 - 1e-9:
		eligible.append("singing")
	elif float(tbl["flex"]) >= 0.45 and float(tbl["resonance"]) >= 0.45:
		near_misses.append({"quirk": "singing", "axis": "resonance", "value": _round_n(float(tbl["resonance"]), 3), "threshold": 0.50, "hint": "A dull chime; higher resonance and flex will make it sing."})

	if mass_mult <= 0.6 + 1e-9 and dur_mult >= 0.8 - 1e-9:
		eligible.append("featherweight")

	if float(tbl["electric"]) >= 0.95 - 1e-9 and float(tbl["conductivity"]) >= 20.0 - 1e-9:
		eligible.append("lightning_rod")

	var has_meteoric := false
	for item: Dictionary in bases:
		if String(item.id) == "ferrous.meteoric":
			has_meteoric = true
	if (folds >= 6 and ferrous_bases.size() >= 2) or has_meteoric:
		eligible.append("pattern_bloom")

	if q_id == "q.blood" and notable_creature != "":
		eligible.append("blood_quenched")

	if float(tbl["melt"]) >= 1300.0 - 1e-9 and float(tbl["conductivity"]) <= 0.1 + 1e-9 and float(tbl["ignite"]) >= 1e9:
		eligible.append("fireproof")

	if String(dom_base.id).begins_with("cuprous.") and snapped_alloy != "cuprous.bronze" and float(tbl["resist"]) >= 0.5 - 1e-9:
		eligible.append("green_patina")

	for item: Dictionary in adds:
		if String(item.id) == "add.sulfur":
			eligible.append("brimstone_reek")
			break

	if float(tbl["lustre"]) >= 0.85 - 1e-9 and max_tier >= 2:
		eligible.append("vain")

	if float(tbl["flex"]) >= 0.80 - 1e-9 and family in ["ranged", "polearm"]:
		eligible.append("supple")

	eligible.sort_custom(func(a: String, b: String) -> bool:
		var pa := int((data.quirks.get(a, {}) as Dictionary).get("priority", 0))
		var pb := int((data.quirks.get(b, {}) as Dictionary).get("priority", 0))
		if pa != pb:
			return pa > pb
		return a < b
	)

	var chosen: Array[String] = []
	var used_excl: Dictionary = {}
	for qid: String in eligible:
		if chosen.size() >= max_quirks:
			break
		var grp := String((data.quirks.get(qid, {}) as Dictionary).get("group", ""))
		if grp == "sanctity" and used_excl.has(grp):
			continue
		chosen.append(qid)
		if grp == "sanctity":
			used_excl[grp] = true

	return {"quirks": chosen, "eligible": eligible, "near_misses": near_misses}


static func _build_item_look(
	data: CraftingData,
	base_id: String,
	base_row: Dictionary,
	family: String,
	dom_base: Dictionary,
	alloy_label_mat: String,
	q_row: Dictionary,
	t_row: Dictionary,
	tbl: Dictionary,
	precision: float,
	mass_mult: float,
	craft_method: String,
	culture: String,
	folds: int,
	additive_patterns: Array[String],
	tech_applied: String,
	chosen_quirks: Array[String],
	look_seed: int,
	world_seed: int
) -> Dictionary:
	var parts_doc: Dictionary = data.raw_crafting.get("parts", {})
	var layouts: Dictionary = parts_doc.get("layouts", {})
	var layout: Array = layouts.get(family, ["pommel", "grip", "guard", "blade"])
	var cult_row: Dictionary = data.cuisines.get(culture, {})
	var shape_w: Dictionary = cult_row.get("shape_weights", {})

	var mat_for_ramp: Dictionary = data.materials.get(alloy_label_mat, dom_base.row)
	var dom_ramp := String((mat_for_ramp.get("palette", {}) as Dictionary).get("ramp", "metal.iron"))
	var quench_var := String(q_row.get("palette_variant", "")) if q_row.get("palette_variant") != null else ""
	var temper_var := String(t_row.get("palette_variant", "")) if t_row.get("palette_variant") != null else ""
	var active_variant := temper_var if temper_var != "" else (quench_var if quench_var != "" else "bright")

	var hn := float(tbl["hardness"]) / 1.6
	var dn := float(tbl["density"]) / 8.0
	var axis_ctx := {
		"edge": float(tbl["edge"]),
		"toughness": float(tbl["toughness"]),
		"workability": float(tbl["workability"]),
		"hardness_n": hn,
		"flex": float(tbl["flex"]),
		"precision": precision,
		"density_n": dn,
		"brittle": float(tbl["brittle"]),
	}

	var part_variants: Dictionary = {}
	# Blade profile selection (parts.json)
	if family in ["blade", "short"]:
		if craft_method == "knap":
			part_variants["blade"] = "scalloped"
		elif base_id == "wpn.blade.curved":
			part_variants["blade"] = "curved"
		else:
			part_variants["blade"] = _pick_variant(
				(data.part_templates.get("blade", {}) as Dictionary).get("profiles", []),
				axis_ctx, shape_w.get("blade", {}), precision, mass_mult, craft_method, world_seed, look_seed, 1)
		part_variants["guard"] = _pick_weighted_variant(
			(data.part_templates.get("guard", {}) as Dictionary).get("variants", []),
			shape_w.get("guard", {}), "none" if family == "short" else "bar")
		part_variants["pommel"] = _pick_weighted_variant(
			(data.part_templates.get("pommel", {}) as Dictionary).get("variants", []),
			shape_w.get("pommel", {}), "disc")
		part_variants["grip"] = _pick_weighted_variant(
			(data.part_templates.get("grip", {}) as Dictionary).get("variants", []),
			shape_w.get("grip", {}), "wrap_leather")
	elif family in ["heavy", "blunt", "polearm"]:
		var head_cands: Array = []
		for v: Dictionary in (data.part_templates.get("head", {}) as Dictionary).get("variants", []):
			if String(v.get("family", "")) == family:
				head_cands.append(v)
		part_variants["head"] = _pick_variant(head_cands, axis_ctx, shape_w.get("head", {}),
				precision, mass_mult, craft_method, world_seed, look_seed, 2)
		part_variants["haft"] = "grain_line"
	elif family == "ranged":
		part_variants["limb_lower"] = "stave"
		part_variants["limb_upper"] = "stave"
		part_variants["grip"] = _pick_weighted_variant(
			(data.part_templates.get("grip", {}) as Dictionary).get("variants", []),
			shape_w.get("grip", {}), "wrap_leather")
		part_variants["string"] = "cord"

	var patterns: Array[String] = []
	for p: String in additive_patterns:
		patterns.append(p)
	if (folds >= 6 or tech_applied == "pattern_weld" or "pattern_bloom" in chosen_quirks) and not ("banding" in patterns):
		patterns.append("banding")
	if tech_applied == "inlay" and not ("inlay" in patterns):
		patterns.append("inlay")
	if tech_applied == "differential" and not ("hamon" in patterns):
		patterns.append("hamon")

	var reach_m := float(base_row.get("reach_m", 0.95))
	var length_vox := int(round(reach_m * 16.0 * (0.8 if family == "polearm" else 0.95)))
	var width_vox := 2 if "featherweight" in chosen_quirks else 3

	var ramp_row: Dictionary = data.palettes.get(dom_ramp, {})
	var ramp_vars: Dictionary = ramp_row.get("variants", {})
	var swatch_hex: Array = ramp_vars.get(active_variant, ramp_row.get("hex", ["#c4c8cc", "#9aa0a6", "#70767c", "#4a4f54"]))

	return {
		"base": base_id,
		"layout": layout,
		"ramp": dom_ramp,
		"variant": active_variant,
		"quench_variant": quench_var,
		"temper_variant": temper_var,
		"swatch_hex": swatch_hex,
		"part_variants": part_variants,
		"patterns": patterns,
		"dims": {"length_vox": length_vox, "width_vox": width_vox},
		"markers": {"Base": [0, 0, 5], "Tip": [0, 0, maxi(6, length_vox)]},
		"look_seed": look_seed,
	}


static func _pick_variant(
	candidates: Array,
	axis_ctx: Dictionary,
	cult_weights: Dictionary,
	precision: float,
	mass_mult: float,
	craft_method: String,
	world_seed: int,
	look_seed: int,
	salt: int
) -> String:
	var best_id := ""
	var best_score := -1e18
	for idx in candidates.size():
		var c: Dictionary = candidates[idx]
		var cid := String(c.get("id", ""))
		if bool(c.get("culture_only", false)) and not cult_weights.has(cid):
			continue
		var req := String(c.get("requires", ""))
		if req == "precision >= 0.75" and precision < 0.75:
			continue
		if req == "method knap or grind" and not (craft_method in ["knap", "grind"]):
			continue
		if req == "mass_mult <= 0.6" and mass_mult > 0.6:
			continue
		var sc := 0.0
		var aff: Dictionary = c.get("affinity", {})
		for ax: Variant in aff:
			sc += float(aff[ax]) * float(axis_ctx.get(String(ax), 0.0))
		if cult_weights.has(cid):
			sc += log(maxf(0.1, float(cult_weights[cid])))
		sc += 0.1 * CraftRng.draw_bell(world_seed, look_seed, CraftRng.STREAM_CNT_ITEM_LOOK, salt, 0.5, idx)
		if sc > best_score:
			best_score = sc
			best_id = cid
	return best_id if best_id != "" else "straight_taper"


static func _pick_weighted_variant(candidates: Array, cult_weights: Dictionary, fallback: String) -> String:
	var best_id := fallback
	var best_w := -1.0
	for c: Dictionary in candidates:
		var cid := String(c.get("id", ""))
		if cult_weights.has(cid):
			var w := float(cult_weights[cid])
			if w > best_w:
				best_w = w
				best_id = cid
	return best_id


static func _format_forge_summary(
	data: CraftingData,
	is_cold: bool,
	craft_method: String,
	hs_id: String,
	q_id: String,
	t_id: String,
	folds: int,
	st_id: String,
	tech_applied: String
) -> String:
	if is_cold:
		return "%s at %s" % [craft_method, data.process_noun("stations", st_id)]
	var parts_s: Array[String] = [
		data.process_noun("heat_sources", hs_id),
		data.process_noun("quench_media", q_id),
		data.process_noun("tempers", t_id),
	]
	if folds > 0:
		parts_s.append("%d folds" % folds)
	if tech_applied != "":
		parts_s.append(tech_applied.replace("_", "-"))
	return ", ".join(parts_s)


# ==============================================================================
# 2. SETTLEMENT REGIONAL CRAFTPROFILE (npc_profiles.json — 8 product classes)
# ==============================================================================

static func derive_settlement_profile(data: CraftingData, settlement_spec: Dictionary) -> Dictionary:
	var settlement_id := String(settlement_spec.get("settlement_id", "harrow_fen"))
	var biome := String(settlement_spec.get("biome", "fen"))
	var biome_row: Dictionary = data.biome_profiles.get(biome, data.biome_profiles.get("temperate_meadow", {}))
	var culture := String(settlement_spec.get("culture", biome_row.get("culture", "hearthfolk")))
	var skill := float(settlement_spec.get("smith_skill", biome_row.get("typical_smith_skill", 40.0)))
	var hs_id := String(settlement_spec.get("heat_source", biome_row.get("heat_source", data.biome_fuel.get(biome, "hs.charcoal"))))
	var station := String(settlement_spec.get("station", biome_row.get("station", "st.forge")))
	var quench := String(settlement_spec.get("quench", biome_row.get("quench", "q.water")))
	var temper := String(settlement_spec.get("temper", biome_row.get("temper", "t.straw")))
	var folds := int(settlement_spec.get("folds", biome_row.get("folds", 2)))
	var rev := int(settlement_spec.get("rev", 1))

	var inputs: Array = []
	if settlement_spec.has("inputs"):
		inputs = settlement_spec["inputs"]
	else:
		for pair: Variant in biome_row.get("inputs", [["ferrous.bloom", 1.0]]):
			inputs.append({"material": String((pair as Array)[0]), "share": float((pair as Array)[1])})

	var proc := {
		"hs": hs_id,
		"bellows": true,
		"quench": quench,
		"temper": temper,
		"folds": folds,
		"skill": skill,
		"tool_q": 0.5,
		"station": station,
	}

	var products: Dictionary = {}
	var metal_classes := {
		"blade": "wpn.blade.arming",
		"heavy": "wpn.heavy.axe",
		"polearm": "wpn.polearm.spear",
		"armour_metal": "arm.mail_shirt",
	}
	for cls: String in metal_classes:
		products[cls] = derive_forge(data, {
			"base": metal_classes[cls],
			"inputs": inputs,
			"process": proc,
			"culture": culture,
			"enforce_station_heat": true,
		})

	# Soft armour & bow from regional leather/wood
	var grip_mat := String(biome_row.get("grip", "hide.tanned"))
	var haft_mat := String(biome_row.get("haft", "wood.ash"))
	products["armour_soft"] = derive_forge(data, {
		"base": "arm.jerkin",
		"inputs": [{"material": grip_mat, "share": 1.0}],
		"process": {"hs": "hs.wood_fire", "bellows": false, "quench": "q.air", "temper": "t.none", "folds": 0, "skill": skill, "tool_q": 0.5, "station": "st.tannery"},
		"culture": culture,
		"enforce_station_heat": false,
	})
	products["bow"] = derive_forge(data, {
		"base": "wpn.ranged.shortbow",
		"inputs": [{"material": haft_mat, "share": 1.0}],
		"process": {"hs": "hs.wood_fire", "bellows": false, "quench": "q.air", "temper": "t.none", "folds": 0, "skill": skill, "tool_q": 0.5, "station": "st.workbench"},
		"culture": culture,
		"enforce_station_heat": false,
	})

	# Staple dish from cuisine
	var cult_row: Dictionary = data.cuisines.get(culture, data.cuisines.get("hearthfolk", {}))
	var staples: Array = cult_row.get("staples", ["grain.hardy", "meat.domestic"])
	var dish_inps: Array = []
	var n_st := mini(staples.size(), 3)
	for i in n_st:
		dish_inps.append({"ingredient": String(staples[i]), "share": 1.0 / float(n_st)})
	var sig_list: Array = cult_row.get("signature", ["dish.stew"])
	var sig_dish := String(sig_list[0])
	var dish_tmpl: Dictionary = data.dish_templates.get(sig_dish, data.dish_templates.get("dish.stew", {}))
	var d_meth := String(dish_tmpl.get("method", "cook.boil")).split("|")[0]
	products["staple_dish"] = derive_cook(data, {
		"template": sig_dish,
		"method": d_meth,
		"inputs": dish_inps,
		"hs": hs_id if hs_id in ["hs.wood_fire", "hs.charcoal", "hs.peat", "hs.dung"] else "hs.wood_fire",
		"station": "st.kitchen",
		"eater_culture": culture,
		"biome": biome,
		"skill": skill,
	})

	# Regional folk remedy
	products["remedy"] = derive_alchemy(data, {
		"base": "base.milk" if biome in ["steppe", "tundra", "alpine", "temperate_meadow"] else "base.water",
		"process": "alch.steep",
		"inputs": [
			{"ingredient": "herb.bitter", "share": 0.625},
			{"ingredient": "honey", "share": 0.375},
		],
		"delivery": "drink",
		"station": "st.hearth",
		"skill": skill,
	})

	var cuisine_q := float((products["staple_dish"] as Dictionary).get("quality_01", 0.5))
	return {
		"ok": true,
		"settlement_id": settlement_id,
		"biome": biome,
		"culture": culture,
		"rev": rev,
		"heat_source": hs_id,
		"station": station,
		"quench": quench,
		"temper": temper,
		"folds": folds,
		"cuisine_quality": _round_n(cuisine_q, 3),
		"look_signature": biome_row.get("look", {}),
		"products": products,
	}


# ==============================================================================
# 3. COOKING DERIVATION (cooking.json, cuisines.json, ingredients.json)
# ==============================================================================

static func derive_cook(data: CraftingData, spec: Dictionary) -> Dictionary:
	var errs: Array[String] = []
	var tmpl_id := String(spec.get("template", "dish.stew"))
	var is_drink := data.drink_templates.has(tmpl_id)
	var tmpl: Dictionary = data.drink_templates[tmpl_id] if is_drink else data.dish_templates.get(tmpl_id, {})
	if tmpl.is_empty():
		errs.append("unknown dish/drink template '%s'" % tmpl_id)
	var method_id := String(spec.get("method", String(tmpl.get("method", "cook.boil")).split("|")[0]))
	if not data.cook_methods.has(method_id):
		errs.append("unknown cooking method '%s'" % method_id)
	var station_id := String(spec.get("station", "st.kitchen"))
	if not data.stations.has(station_id):
		errs.append("unknown cooking station '%s'" % station_id)
	elif data.cook_methods.has(method_id) and not data.is_station_method_legal(station_id, method_id):
		errs.append("cooking method '%s' not allowed at station '%s'" % [method_id, station_id])
	var hs_id := String(spec.get("hs", "hs.wood_fire"))
	if not data.heat_sources.has(hs_id):
		errs.append("unknown cooking heat source '%s'" % hs_id)
	var culture := String(spec.get("eater_culture", "hearthfolk"))
	if not data.cuisines.has(culture):
		errs.append("unknown eater_culture '%s'" % culture)
	var skill_v: Variant = spec.get("skill", 45.0)
	if not CraftingData.is_finite_number(skill_v) or float(skill_v) < 0.0 or float(skill_v) > 100.0:
		errs.append("cooking skill %s out of range [0, 100]" % str(skill_v))
	var buff_v: Variant = spec.get("buff_strength", 1.0)
	if not CraftingData.is_finite_number(buff_v) or float(buff_v) < 0.0 or float(buff_v) > 2.0:
		errs.append("cooking buff_strength %s out of range [0, 2]" % str(buff_v))
	var has_core_temp := spec.has("core_temp_c") and spec["core_temp_c"] != null
	if has_core_temp:
		var ct_v: Variant = spec["core_temp_c"]
		if not CraftingData.is_finite_number(ct_v) or float(ct_v) < -273.15 or float(ct_v) > 3000.0:
			errs.append("invalid core_temp_c %s (must be in [-273.15, 3000])" % str(ct_v))
	var inputs_v: Variant = spec.get("inputs", [])
	if not (inputs_v is Array) or (inputs_v as Array).is_empty():
		errs.append("cooking inputs must be non-empty")
	else:
		var seen_ings: Dictionary = {}
		var raw_sum := 0.0
		var shares_ok := true
		for entry: Variant in (inputs_v as Array):
			if not (entry is Dictionary):
				errs.append("cooking input entry must be Dictionary")
				shares_ok = false
				continue
			var ed: Dictionary = entry
			var iid := String(ed.get("ingredient", ""))
			var sh_v: Variant = ed.get("share", 0.0)
			if seen_ings.has(iid):
				errs.append("duplicate ingredient '%s'" % iid)
			seen_ings[iid] = true
			if not data.ingredients.has(iid):
				errs.append("unknown ingredient '%s'" % iid)
			if not CraftingData.is_finite_number(sh_v) or float(sh_v) <= 0.0 or float(sh_v) > 1.0 + 1e-6:
				errs.append("invalid ingredient share %s for '%s' (must be in (0, 1])" % [str(sh_v), iid])
				shares_ok = false
			else:
				raw_sum += float(sh_v)
			if ed.has("freshness"):
				var fr_v: Variant = ed["freshness"]
				if not CraftingData.is_finite_number(fr_v) or float(fr_v) < 0.0 or float(fr_v) > 1.0:
					errs.append("invalid freshness %s for '%s' (must be in [0, 1])" % [str(fr_v), iid])
		if shares_ok and absf(raw_sum - 1.0) > 0.02:
			errs.append("cooking ingredient shares must sum to 1.0, got %.4f" % raw_sum)
	if not errs.is_empty():
		return {"ok": false, "errors": errs}

	var method_row: Dictionary = data.cook_methods[method_id]
	var effects: Dictionary = method_row.get("effects", {})
	var biome := String(spec.get("biome", "temperate_meadow"))
	var skill := clampf(float(skill_v), 0.0, 100.0)
	var buff_strength := clampf(float(buff_v), 0.0, 2.0)

	# Normalise shares to 1/16
	var inps: Array = []
	var sum_s := 0.0
	var key_inps: Array = []
	for entry: Variant in (inputs_v as Array):
		var ed: Dictionary = entry
		var iid := String(ed["ingredient"])
		var sh := maxf(1.0 / 16.0, round(float(ed["share"]) * 16.0) / 16.0)
		var fresh := clampf(float(ed.get("freshness", 1.0)), 0.0, 1.0)
		inps.append({"id": iid, "row": data.ingredients[iid], "share": sh, "freshness": fresh})
		key_inps.append([iid, sh])
		sum_s += sh
	for item: Dictionary in inps:
		item["norm_share"] = float(item.share) / sum_s

	# Mix food axes
	var nutrition := 0.0
	var fat := 0.0
	var moisture := 0.0
	var max_tox := 0.0
	var potency := 0.0
	var avg_freshness := 0.0
	var spoiled_penalty := 0.0
	var min_spoil_days := 99999.0
	var flav: Dictionary = {}
	for fa: String in FLAVOUR_AXES:
		flav[fa] = 0.0
	var ess_raw: Dictionary = {}
	for eax: String in data.essence_axes:
		ess_raw[eax] = 0.0

	var win_lo := 0.0
	var win_hi := 9999.0
	var has_win := false
	for item: Dictionary in inps:
		var s := float(item.norm_share)
		var fb: Dictionary = item.row.get("food", {})
		nutrition += s * float(fb.get("nutrition", 0.0))
		fat += s * float(fb.get("fat", 0.0))
		moisture += s * float(fb.get("moisture", 0.0))
		potency += s * float(fb.get("potency", 0.0))
		if s >= (1.0 / 16.0) - 1e-9:
			max_tox = maxf(max_tox, float(fb.get("toxicity", 0.0)))
		avg_freshness += s * float(item.freshness)
		if float(item.freshness) < 0.25:
			spoiled_penalty = maxf(spoiled_penalty, 0.3)
		min_spoil_days = minf(min_spoil_days, float(item.row.get("spoil_days", 7.0)))
		for fa: String in FLAVOUR_AXES:
			flav[fa] = float(flav[fa]) + s * float(fb.get(fa, 0.0))
		var iess: Dictionary = item.row.get("essence", {})
		for ek: Variant in iess:
			var eks := String(ek)
			ess_raw[eks] = float(ess_raw.get(eks, 0.0)) + s * float(iess[ek])
		if item.row.has("cook_window_c"):
			var cw: Array = item.row["cook_window_c"]
			win_lo = maxf(win_lo, float(cw[0])) if has_win else float(cw[0])
			win_hi = minf(win_hi, float(cw[1])) if has_win else float(cw[1])
			has_win = true

	# Method effects
	moisture = clampf(moisture + float(effects.get("moisture", 0.0)), 0.0, 1.0)
	fat = clampf(fat + float(effects.get("fat", 0.0)), 0.0, 1.0)
	potency = clampf((potency + float(effects.get("potency", 0.0))) * float(effects.get("potency_x", 1.0)), 0.0, 1.0)
	nutrition *= float(effects.get("nutrition_density", 1.0))
	for fa: String in FLAVOUR_AXES:
		if effects.has(fa):
			flav[fa] = float(flav[fa]) + float(effects[fa])

	# Smoke fuel flavours (cooking.json smoke_flavours)
	var flavour_quirks: Array[String] = []
	if method_id == "cook.smoke":
		var sm_map: Dictionary = method_row.get("smoke_flavours", {})
		if sm_map.has(hs_id):
			var sf: Dictionary = sm_map[hs_id]
			for fa: Variant in sf:
				var fas := String(fa)
				flav[fas] = float(flav.get(fas, 0.0)) + float(sf[fa])
			flavour_quirks.append("smoked_%s" % hs_id.replace("hs.", ""))

	# Boil flavour blending (50% toward dish mean)
	if effects.has("flavour_blend"):
		var blend := float(effects["flavour_blend"])
		var f_mean := 0.0
		for fa: String in FLAVOUR_AXES:
			f_mean += float(flav[fa])
		f_mean /= float(FLAVOUR_AXES.size())
		for fa: String in FLAVOUR_AXES:
			flav[fa] = lerpf(float(flav[fa]), f_mean, blend)

	# Doneness evaluation
	var heat_band: Variant = method_row.get("heat_c", null)
	var core_temp_c: float = 20.0
	if has_core_temp:
		core_temp_c = float(spec["core_temp_c"])
	elif heat_band is Array and (heat_band as Array).size() == 2:
		core_temp_c = 0.5 * (float((heat_band as Array)[0]) + float((heat_band as Array)[1]))
	elif has_win:
		core_temp_c = 0.5 * (win_lo + win_hi)

	var doneness := "done"
	var doneness_score := 1.0
	if method_id == "cook.raw":
		doneness = "raw"
		doneness_score = 0.85
	elif has_win and heat_band is Array:
		if core_temp_c < win_lo:
			doneness = "underdone"
			doneness_score = 0.45
			flavour_quirks.append("underdone")
		elif core_temp_c > win_hi * 1.40:
			doneness = "burnt"
			doneness_score = 0.15
			nutrition *= 0.5
			flav["bitter"] = float(flav["bitter"]) + 0.4
			flavour_quirks.append("burnt_char")
		elif core_temp_c > win_hi * 1.25:
			doneness = "overdone"
			doneness_score = 0.65
			flav["savoury"] = maxf(0.0, float(flav["savoury"]) - 0.2)
			moisture = maxf(0.0, moisture - 0.2)
			flavour_quirks.append("overdone_dry")

	for fa: String in FLAVOUR_AXES:
		flav[fa] = _round_n(clampf(float(flav[fa]), 0.0, 1.0), 3)

	# Toxicity: method toxicity_x only applies when cooked (done/overdone/burnt)
	var tox_x := float(effects.get("toxicity_x", 1.0)) if (doneness in ["done", "overdone", "burnt"]) else 1.0
	var toxicity := clampf(max_tox * tox_x + spoiled_penalty, 0.0, 1.0)

	# Essence extraction
	var extract_f := float(effects.get("essence_extract", 0.4))
	var ess_out: Dictionary = {}
	for eax: String in data.essence_axes:
		var ev := essence_soft(float(ess_raw.get(eax, 0.0)) * extract_f)
		if ev > 0.0005:
			ess_out[eax] = _round_n(ev, 3)

	# Cuisine harmony (1 - euclidean_distance / sqrt(6))
	var harmony := compute_cuisine_harmony(data, flav, culture)
	var st_score := float((data.stations[station_id] as Dictionary).get("score", 0.5))
	var precision := clampf(0.2 + 0.8 * (skill / 100.0), 0.0, 1.0)
	var q01 := clampf(0.35 * harmony + 0.20 * doneness_score + 0.20 * precision + 0.15 * avg_freshness + 0.10 * st_score, 0.0, 1.0)
	var quality_u8 := int(round(255.0 * q01))
	var band := quality_band_of(quality_u8)

	# Spoilage days
	var tmpl_keeps := float(tmpl.get("keeps_days", 2.0))
	var spoil_x := float(effects.get("spoil_x", 1.0))
	var spoil_days := maxf(0.5, tmpl_keeps / maxf(0.05, spoil_x) if spoil_x < 1.0 else tmpl_keeps)
	if method_id == "cook.salt":
		spoil_days = maxf(spoil_days, min_spoil_days / 0.1)
	elif method_id == "cook.smoke":
		spoil_days = maxf(spoil_days, min_spoil_days / 0.2)
	elif method_id == "cook.dry":
		spoil_days = maxf(spoil_days, min_spoil_days / 0.15)
	spoil_days = minf(spoil_days, 99999.0)

	# Derived buffs (cooking.json buffs[])
	var buffs: Array[Dictionary] = []
	var has_ing := func(target_id: String, min_s: float = 0.0) -> bool:
		for item: Dictionary in inps:
			if String(item.id) == target_id and float(item.norm_share) >= min_s - 1e-9:
				return true
		return false

	if not is_drink and nutrition >= 0.30:
		buffs.append({"id": "buff.fed", "slot": "meal", "minutes": 360, "stamina_regen_mult": _round_n(1.0 + 0.15 * q01 * buff_strength, 3)})
	if float(ess_out.get("heat", 0.0)) >= 0.15 or has_ing.call("spice.hot", 0.125) or (tmpl_id in ["dish.stew", "dish.soup", "drink.tea"] and core_temp_c >= 70.0):
		var cold_offset_c := (10.0 + 30.0 * float(ess_out.get("heat", 0.0))) * buff_strength
		buffs.append({"id": "buff.warming", "slot": "meal", "minutes": 240, "cold_offset_c": _round_n(cold_offset_c, 1)})
	if float(ess_out.get("cold", 0.0)) >= 0.15 or has_ing.call("herb.cooling", 0.0625):
		var heat_offset_c := (10.0 + 30.0 * float(ess_out.get("cold", 0.0))) * buff_strength
		buffs.append({"id": "buff.cooling", "slot": "meal", "minutes": 240, "heat_offset_c": _round_n(heat_offset_c, 1)})
	if nutrition >= 0.70 and fat >= 0.40:
		buffs.append({"id": "buff.hearty", "slot": "meal", "minutes": 480, "max_stamina_bonus": _round_n(0.10 * q01 * buff_strength, 3)})
	if float(ess_out.get("earth", 0.0)) >= 0.15:
		buffs.append({"id": "buff.fortified", "slot": "meal", "minutes": 240, "poise_bonus": _round_n(0.10 * q01 * buff_strength, 3)})
	if tmpl_id == "drink.tea" or float(flav["bitter"]) >= 0.40:
		buffs.append({"id": "buff.clear_head", "slot": "drink", "minutes": 180, "will_regen_mult": _round_n(1.0 + 0.15 * buff_strength, 3)})
	if is_drink and method_id in ["cook.ferment", "cook.distil"] and potency >= 0.30:
		buffs.append({"id": "buff.bracing", "slot": "drink", "minutes": 120, "speech_bonus": 5})
	if has_ing.call("honey") or has_ing.call("milk") or has_ing.call("herb.mild"):
		buffs.append({"id": "buff.soothing", "slot": "meal", "minutes": 360, "bleed_stop": true})
	if has_ing.call("mushroom.dream"):
		buffs.append({"id": "buff.visions", "slot": "drink", "minutes": 60, "mind_cast_bonus": true})
		flavour_quirks.append("dream_visions")

	# Dominant ingredient noun for dish name
	var dom_ing: Dictionary = inps[0]
	for item: Dictionary in inps:
		if float(item.norm_share) > float(dom_ing.norm_share):
			dom_ing = item
	var base_ing_noun := data.ingredient_noun(String(dom_ing.id), biome)
	var display_name := data.dish_noun(tmpl_id, culture, base_ing_noun)
	var craft_key := compute_craft_key("cook", tmpl_id, key_inps, {
		"method": method_id, "hs": hs_id, "station": station_id, "culture": culture,
		"core_temp_c": int(round(core_temp_c / 10.0) * 10.0), "skill": int(round(skill)),
	})

	return {
		"ok": true,
		"domain": "cook",
		"template": tmpl_id,
		"is_drink": is_drink,
		"method": method_id,
		"heat_source": hs_id,
		"station": station_id,
		"eater_culture": culture,
		"display_name": display_name,
		"craft_key": craft_key,
		"craft_key_hex": CraftRng.to_hex64(craft_key),
		"doneness": doneness,
		"core_temp_c": _round_n(core_temp_c, 1),
		"nutrition": _round_n(nutrition, 3),
		"fat": _round_n(fat, 3),
		"moisture": _round_n(moisture, 3),
		"toxicity": _round_n(toxicity, 3),
		"potency": _round_n(potency, 3),
		"flavours": flav,
		"essence": ess_out,
		"harmony": _round_n(harmony, 3),
		"quality_01": _round_n(q01, 3),
		"quality": quality_u8,
		"band": band,
		"spoil_days": _round_n(spoil_days, 1),
		"portion_kg": float(tmpl.get("portion_kg", 0.35)),
		"buffs": buffs,
		"quirks": flavour_quirks,
		"process_summary": "%s over %s (%s)" % [method_id.replace("cook.", ""), data.process_noun("heat_sources", hs_id), doneness],
	}


static func compute_cuisine_harmony(data: CraftingData, flav: Dictionary, culture: String) -> float:
	var crow: Dictionary = data.cuisines.get(culture, data.cuisines.get("hearthfolk", {}))
	var tgt: Array = crow.get("target", [0.25, 0.3, 0.15, 0.15, 0.5, 0.15])
	var sq := 0.0
	for i in FLAVOUR_AXES.size():
		var d := float(flav.get(FLAVOUR_AXES[i], 0.0)) - float(tgt[i])
		sq += d * d
	return clampf(1.0 - sqrt(sq) / sqrt(6.0), 0.0, 1.0)


## Closed-form spoilage calculation (cooking.json spoilage.model — no per-tick work!).
static func compute_freshness(
	data: CraftingData,
	spoil_days: float,
	elapsed_days: float,
	ambient_c: float = 15.0,
	container_key: String = "open",
	spoilage_knob: float = 1.0
) -> Dictionary:
	if is_nan(spoil_days) or is_inf(spoil_days) or spoil_days <= 0.0 or is_nan(elapsed_days) or is_inf(elapsed_days) or is_nan(ambient_c) or is_inf(ambient_c) or is_nan(spoilage_knob) or is_inf(spoilage_knob) or spoilage_knob < 0.0:
		return {"ok": false, "error": "invalid non-finite or non-positive spoilage parameters", "freshness_u8": 0, "freshness": 0.0, "state": "spoiled", "temp_mult": 1.0, "container_mult": 1.0}
	var sp_doc: Dictionary = (data.raw_crafting.get("cooking", {}) as Dictionary).get("spoilage", {})
	var cm_map: Dictionary = sp_doc.get("container_mult", {})
	var c_mult := float(cm_map.get(container_key, 1.0))
	var eff_ambient := 10.0 if container_key == "cellar" else (0.0 if container_key == "ice_house" else ambient_c)
	var temp_mult := maxf(0.1, 1.0 + 0.07 * (eff_ambient - 10.0))
	var rate := (255.0 / maxf(0.1, spoil_days)) * temp_mult * c_mult * maxf(0.0, spoilage_knob)
	var fresh_u8 := clampi(int(round(255.0 - rate * maxf(0.0, elapsed_days))), 0, 255)
	var frac := float(fresh_u8) / 255.0
	var state := "fresh" if frac >= 0.75 else ("stale" if frac >= 0.50 else ("turning" if frac >= 0.25 else "spoiled"))
	return {"ok": true, "freshness_u8": fresh_u8, "freshness": _round_n(frac, 3), "state": state, "temp_mult": _round_n(temp_mult, 3), "container_mult": c_mult}


# ==============================================================================
# 4. ALCHEMY DERIVATION (alchemy.json, ingredients.json, magic/materials.json)
# ==============================================================================

static func derive_alchemy(data: CraftingData, spec: Dictionary) -> Dictionary:
	var errs: Array[String] = []
	var base_id := String(spec.get("base", "base.water"))
	if not data.alchemy_bases.has(base_id):
		errs.append("unknown alchemy base '%s'" % base_id)
	var proc_id := String(spec.get("process", "alch.steep"))
	if not data.alchemy_processes.has(proc_id):
		errs.append("unknown alchemy process '%s'" % proc_id)
	var delivery := String(spec.get("delivery", "drink"))
	if not (delivery in ["drink", "throw", "coat", "burn"]):
		errs.append("unknown alchemy delivery '%s'" % delivery)
	var station_id := String(spec.get("station", "st.alembic"))
	if not data.stations.has(station_id):
		errs.append("unknown alchemy station '%s'" % station_id)
	elif data.alchemy_processes.has(proc_id):
		var calcine_forge := (proc_id == "alch.calcine" and station_id in ["st.forge", "st.guild_forge"])
		if not calcine_forge and not data.is_station_method_legal(station_id, proc_id):
			errs.append("alchemy process '%s' not allowed at station '%s'" % [proc_id, station_id])
	if spec.has("skill"):
		var sk_v: Variant = spec["skill"]
		if not CraftingData.is_finite_number(sk_v) or float(sk_v) < 0.0 or float(sk_v) > 100.0:
			errs.append("alchemy skill %s out of range [0, 100]" % str(sk_v))
	var inputs_v: Variant = spec.get("inputs", [])
	if not (inputs_v is Array) or (inputs_v as Array).is_empty():
		errs.append("alchemy requires 1..4 reagent/ingredient inputs")
	elif (inputs_v as Array).size() > 4:
		errs.append("alchemy max_inputs is 4 (got %d)" % (inputs_v as Array).size())
	else:
		var seen_ings: Dictionary = {}
		var raw_sum := 0.0
		var shares_ok := true
		for entry: Variant in (inputs_v as Array):
			if not (entry is Dictionary):
				errs.append("alchemy input entry must be Dictionary")
				shares_ok = false
				continue
			var ed: Dictionary = entry
			var iid := String(ed.get("ingredient", ""))
			var sh_v: Variant = ed.get("share", 0.0)
			if seen_ings.has(iid):
				errs.append("duplicate alchemy ingredient '%s'" % iid)
			seen_ings[iid] = true
			if not data.ingredients.has(iid):
				errs.append("unknown alchemy ingredient '%s'" % iid)
			if not CraftingData.is_finite_number(sh_v) or float(sh_v) <= 0.0 or float(sh_v) > 1.0 + 1e-6:
				errs.append("invalid alchemy share %s for '%s' (must be in (0, 1])" % [str(sh_v), iid])
				shares_ok = false
			else:
				raw_sum += float(sh_v)
		if shares_ok and absf(raw_sum - 1.0) > 0.02:
			errs.append("alchemy ingredient shares must sum to 1.0, got %.4f" % raw_sum)
	if not errs.is_empty():
		return {"ok": false, "errors": errs}

	var base_row: Dictionary = data.alchemy_bases[base_id]
	var proc_row: Dictionary = data.alchemy_processes[proc_id]
	var base_mat_name := String(base_row.get("material", "water")).split(" ")[0]
	var base_matter := data.resolve_matter_by_name(base_mat_name)
	var solubility := float(base_row.get("solubility", 0.6))
	var base_vol := float(base_row.get("volatility", 0.0))
	var base_sanctity := float(base_row.get("sanctity", float(base_matter.get("sanctity", 0.0))))
	var extract := float(proc_row.get("extract", 0.5))
	var concentrate := float(proc_row.get("concentrate", 1.0))

	# Normalise shares
	var inps: Array = []
	var sum_s := 0.0
	var key_inps: Array = []
	for entry: Variant in (inputs_v as Array):
		var ed: Dictionary = entry
		var iid := String(ed["ingredient"])
		var sh := maxf(1.0 / 16.0, round(float(ed["share"]) * 16.0) / 16.0)
		inps.append({"id": iid, "row": data.ingredients[iid], "share": sh})
		key_inps.append([iid, sh])
		sum_s += sh
	for item: Dictionary in inps:
		item["norm_share"] = float(item.share) / sum_s

	# Holy-water curdling check (alchemy.json bases[base.holy_water])
	if base_id == "base.holy_water":
		for item: Dictionary in inps:
			var iid := String(item.id)
			var iess: Dictionary = item.row.get("essence", {})
			if iid == "reagent.grave" or float(iess.get("rot", 0.0)) >= 0.4:
				return {
					"ok": false,
					"errors": ["holy_water curdled: profane/rot input '%s' spoils a sanctified base" % iid],
					"curdled": true,
				}

	# Accumulate substance essences, healing hook, sanctity, toxicity, stability, volatility
	var raw_subs: Dictionary = {}
	for eax: String in data.essence_axes:
		raw_subs[eax] = 0.0
	raw_subs["sanctity"] = maxf(0.0, base_sanctity * 0.5)
	raw_subs["healing"] = 0.0

	var mean_tox := 0.0
	var mean_stab := 0.0
	var max_vol := base_vol
	var bitter_share := 0.0
	var hazards: Array[String] = []
	var side_notes: Array[String] = []

	for item: Dictionary in inps:
		var s := float(item.norm_share)
		var iid := String(item.id)
		var ab: Dictionary = item.row.get("alchemy", {})
		var fb: Dictionary = item.row.get("food", {})
		var ipot := float(ab.get("potency", maxf(0.25, float(fb.get("potency", 0.25)))))
		var itox := float(ab.get("toxicity", float(fb.get("toxicity", 0.0))))
		var istab := float(ab.get("stability", 0.6))
		var ivol := float(ab.get("volatility", 0.0))
		var isol := float(ab.get("solubility", 0.6))

		var decoct_mult := (1.0 - 0.5 * ivol) if (proc_id == "alch.decoct" and ivol >= 0.5) else 1.0
		var sol_factor := clampf(0.5 + 0.5 * ((solubility + isol) * 0.5), 0.4, 1.15)
		var iess: Dictionary = item.row.get("essence", {})
		for ek: Variant in iess:
			var eks := String(ek)
			raw_subs[eks] = float(raw_subs.get(eks, 0.0)) + s * float(iess[ek]) * ipot * extract * concentrate * decoct_mult * sol_factor

		# Healing hooks (herb.bitter, reagent.troll_blood) & relic sanctity
		var hooks: Array = item.row.get("quirk_hooks", [])
		if "healing" in hooks or "regeneration" in hooks:
			var heal_base := 0.9 if "regeneration" in hooks else 0.55
			raw_subs["healing"] = float(raw_subs["healing"]) + s * heal_base * ipot * extract * concentrate * sol_factor
		if iid == "reagent.relic" or iid == "reagent.sanctified_water":
			raw_subs["sanctity"] = float(raw_subs["sanctity"]) + s * 0.6 * ipot * extract * concentrate
		if iid == "herb.bitter":
			bitter_share += s
		if base_id == "base.milk" and ("soothing" in hooks or iid == "honey" or iid == "herb.mild"):
			raw_subs["healing"] = float(raw_subs["healing"]) + s * 0.25 * extract
			side_notes.append("milk_soothing")

		mean_tox += s * itox
		mean_stab += s * istab
		if s >= (1.0 / 16.0) - 1e-9:
			max_vol = maxf(max_vol, ivol)
		if proc_id == "alch.calcine" and (iid == "reagent.grave" or float(iess.get("rot", 0.0)) >= 0.4):
			if not ("rot_fumes" in hazards):
				hazards.append("rot_fumes")

	if proc_id == "alch.distil" and base_id == "base.spirit":
		hazards.append("still_fire_risk")
	if base_id == "base.milk":
		side_notes.append("folk_remedy_milk_base")

	# Soft-cap every substance at asymptote 0.6
	var sub_scores: Array = []
	var effects_soft: Dictionary = {}
	for sk: String in raw_subs:
		var ev := essence_soft(float(raw_subs[sk]))
		if ev > 0.005:
			effects_soft[sk] = _round_n(ev, 3)
			sub_scores.append([sk, ev])
	sub_scores.sort_custom(func(a: Array, b: Array) -> bool:
		if absf(float(a[1]) - float(b[1])) > 1e-9:
			return float(a[1]) > float(b[1])
		return String(a[0]) < String(b[0])
	)

	var dominant := String(sub_scores[0][0]) if not sub_scores.is_empty() else "healing"
	var potency := minf(0.6, float(sub_scores[0][1])) if not sub_scores.is_empty() else 0.1
	var active_effects: Array[Dictionary] = []
	var alch_eff_tbl: Dictionary = (data.raw_crafting.get("alchemy", {}) as Dictionary).get("effects", {})
	if not sub_scores.is_empty():
		var e0 := float(sub_scores[0][1])
		var dom_row: Dictionary = alch_eff_tbl.get(dominant, {})
		active_effects.append({
			"substance": dominant,
			"strength": _round_n(e0, 3),
			"role": "primary",
			"delivery_op": String(dom_row.get(delivery, "inert for %s" % delivery)) if dom_row.get(delivery) != null else "none",
		})
		if sub_scores.size() >= 2 and float(sub_scores[1][1]) >= 0.5 * e0:
			var sec := String(sub_scores[1][0])
			var sec_row: Dictionary = alch_eff_tbl.get(sec, {})
			active_effects.append({
				"substance": sec,
				"strength": _round_n(float(sub_scores[1][1]), 3),
				"role": "side_effect",
				"delivery_op": String(sec_row.get(delivery, "inert for %s" % delivery)) if sec_row.get(delivery) != null else "none",
			})

	# Toxicity cut by bitter herbs & calcine; stability -> shelf_life_days
	var tox_cut := 1.0 - 0.5 * clampf(bitter_share * 4.0, 0.0, 1.0)
	var toxicity := mean_tox * tox_cut * (0.7 if proc_id == "alch.calcine" else 1.0)
	if base_id == "base.milk":
		toxicity *= 0.75
	toxicity = clampf(toxicity, 0.0, 1.0)

	var base_stab := 0.45 if base_id == "base.milk" else (0.9 if base_id == "base.oil" else 0.75)
	var stability := clampf(mean_stab * base_stab, 0.0, 1.0)
	var shelf_life_days := int(round(30.0 + 330.0 * stability))
	var burst_radius_mult := 1.5 if max_vol >= 0.6 else 1.0
	if max_vol >= 0.6:
		side_notes.append("volatile_burst_1.5x")

	var legality := "profane" if dominant == "rot" else ("utility" if dominant != "mind" else "restricted")
	var craft_key := compute_craft_key("alchemy", base_id + ":" + delivery, key_inps, {
		"base": base_id, "process": proc_id, "delivery": delivery, "station": station_id,
	})
	var form_word := "powder" if proc_id == "alch.calcine" else ("oil" if delivery == "coat" else ("flask" if delivery == "throw" else "draught"))

	return {
		"ok": true,
		"domain": "alchemy",
		"base": base_id,
		"base_material": base_mat_name,
		"base_matter_props": base_matter,
		"process": proc_id,
		"delivery": delivery,
		"station": station_id,
		"dominant_substance": dominant,
		"display_name": "%s %s (%s)" % [dominant.capitalize(), form_word, base_mat_name.replace("_", " ")],
		"craft_key": craft_key,
		"craft_key_hex": CraftRng.to_hex64(craft_key),
		"potency": _round_n(potency, 3),
		"toxicity": _round_n(toxicity, 3),
		"stability": _round_n(stability, 3),
		"shelf_life_days": shelf_life_days,
		"volatility": _round_n(max_vol, 3),
		"burst_radius_mult": burst_radius_mult,
		"essences": effects_soft,
		"effects": active_effects,
		"side_effects": side_notes,
		"hazards": hazards,
		"legality": legality,
		"portion_kg": 0.25,
		"process_summary": "%s in %s (%s)" % [proc_id.replace("alch.", ""), base_mat_name.replace("_", " "), delivery],
	}

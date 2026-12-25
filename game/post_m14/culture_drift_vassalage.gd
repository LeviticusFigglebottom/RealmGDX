class_name CultureDriftVassalage
extends RefCounted
## Post-M14 Pillar 4: Culture Drift & Deep 3-Tier Feudal Vassalage (`game/post_m14/culture_drift_vassalage.gd`).
##
## Part A — Multi-Generation Settlement Culture Drift:
##   - Loads canonical cultures from `data/cultures/_index.json` + individual `data/cultures/<id>.json`
##     (8-axis `trait_means`, `language_family`, `style_family`, `heraldry.tinctures`).
##   - Models multi-generation drift across `trade_route`, `conquest_occupation`, and `migration`
##     pressures: shifts integer trait weights (`-100..+100`), adopts authentic loanwords & dialect
##     markers, and shifts secondary banner accent weights (`10000` bp exact conservation) while
##     ALWAYS preserving immutable `core_lineage` heritage!
##
## Part B — Deep 3-Tier Feudal Vassalage (`Crown -> Duke -> Baron -> Reeve`):
##   - 4 exact feudal tiers (`TIER_CROWN=0`, `TIER_DUKE=1`, `TIER_BARON=2`, `TIER_REEVE=3` — 3 vassal
##     tiers beneath the Crown!).
##   - Sworn homage oaths with fixed-point integer basis points (`0..10000`) tax & levy rates.
##   - Recursive tax-split cascade (`collect_tax_cascade`) guaranteeing:
##       1. Exact 10000 bp (100.00%) tier-share conservation per leaf Reeve (`reeve+baron+duke+crown == 10000`).
##       2. Exact integer coin conservation across the entire realm (`sum(retained) == sum(gross_income)`).
##   - Recursive liege-levy muster obligations (`muster_liege_levies`).
##   - Overextension loyalty decay & tyrannical tax rebellion/secession triggers bridged to `NoticeFeed` (`event.Revolt`).
##   - Per-slot isolation (`slot 0` vs `slot 1`) & lossless `$i64` `export_state_dict()` / `import_state_dict()`.
## ZERO raw RNG, ZERO `var_to_bytes`, ZERO player singletons.

const SCHEMA_FORMAT := "post_m14_culture_drift_vassalage/1"
const MAX_SLOT := 254
const BP_TOTAL := 10000
const CORE_LINEAGE_FLOOR_BP := 1500  # 15.00% immutable heritage root floor

const TIER_CROWN := 0
const TIER_DUKE := 1
const TIER_BARON := 2
const TIER_REEVE := 3

const TIER_NAMES := {
	TIER_CROWN: "Crown",
	TIER_DUKE: "Duke",
	TIER_BARON: "Baron",
	TIER_REEVE: "Reeve",
}

const VASSAL_ID_TAG := 0x81 << 56  # > 2^53 for $i64 verification
const OATH_ID_TAG := 0x82 << 56
const REALM_ID_TAG := 0x83 << 56

const REBELLION_LOYALTY_THRESHOLD := 200
const TYRANNICAL_TAX_BP := 4500
const DEFAULT_ADMIN_VASSAL_CAP := 3

const CULTURE_LOANWORDS := {
	"hearthfolk": ["hearth-right", "shire-reeve", "wainwright", "ale-scot", "plough-share"],
	"imperial": ["census-roll", "forum-toll", "praetor", "viaduct", "denarius"],
	"fjordfolk": ["thing-moot", "long-keel", "skald-oath", "fjord-watch", "huskarl"],
	"clanfolk": ["cairn-bond", "tartan-tally", "high-steward", "glen-ward", "torc-pledge"],
	"fenfolk": ["reed-causeway", "silt-weir", "fen-lantern", "peat-tithe", "marsh-warden"],
	"hedgefolk": ["thorn-compact", "glade-mark", "briar-truce", "moss-rune", "hollow-bell"],
	"forgefolk": ["slag-charter", "bellows-guild", "anvil-weight", "ore-tithe", "quench-mark"],
	"wellfolk": ["cistern-share", "qanat-measure", "oasis-pact", "caravan-seal", "dune-guide"],
	"steppe_riders": ["stirrup-levy", "yurt-banner", "horse-tally", "kurultai", "steppe-post"],
	"canopy_kin": ["bough-bridge", "sap-seal", "canopy-watch", "vine-measure", "leaf-tally"],
	"goblin_warren": ["tunnel-toll", "scrap-scrip", "rat-watch", "pit-bargain", "soot-mark"],
}

const PRESSURE_WEIGHTS_BP := {
	"trade_route": 450,
	"migration": 750,
	"conquest_occupation": 1100,
}

const COMMAND_OPS := {
	&"pm14_step_culture_drift": {
		"req": ["settlement_id", "pressures"],
		"types": {"settlement_id": TYPE_INT, "pressures": TYPE_ARRAY},
	},
	&"pm14_swear_homage": {
		"req": ["vassal_id", "liege_id", "tax_rate_bp", "levy_rate_bp"],
		"types": {"vassal_id": TYPE_INT, "liege_id": TYPE_INT, "tax_rate_bp": TYPE_INT, "levy_rate_bp": TYPE_INT},
	},
	&"pm14_set_vassal_tax": {
		"req": ["vassal_id", "tax_rate_bp"],
		"types": {"vassal_id": TYPE_INT, "tax_rate_bp": TYPE_INT},
	},
	&"pm14_collect_taxes": {
		"req": ["crown_id"],
		"types": {"crown_id": TYPE_INT},
	},
	&"pm14_muster_levies": {
		"req": ["requester_id"],
		"types": {"requester_id": TYPE_INT},
	},
	&"pm14_step_feudal_season": {
		"req": ["crown_id"],
		"types": {"crown_id": TYPE_INT},
	},
}

var world_seed: int = 1404
var current_tick: int = 0
var notice_feed: NoticeFeed = null

# Canonical culture catalog loaded from data/cultures/*.json
var culture_specs: Dictionary = {}    # culture_id -> Dictionary

# Part A: Settlement culture drift records keyed by int settlement_id
var settlements: Dictionary = {}

# Part B: Feudal hierarchy nodes keyed by int vassal_id
var vassals: Dictionary = {}
var rebellion_log: Array[Dictionary] = []
var tax_cascade_log: Array[Dictionary] = []

# Per-slot patronage/feudal standing (strictly isolated: slot 0 vs slot 1)
var _slots: Dictionary = {}
var _next_vassal_serial: int = 1
var _next_oath_serial: int = 1
var _next_realm_serial: int = 1
var _notice_seq: int = 1


func _init(p_world_seed: int = 1404, p_notice_feed: NoticeFeed = null) -> void:
	world_seed = p_world_seed
	notice_feed = p_notice_feed
	_load_canonical_cultures()
	register_command_ops()


static func register_command_ops() -> bool:
	var all_ok := true
	for op_name: StringName in COMMAND_OPS.keys():
		var spec: Dictionary = COMMAND_OPS[op_name]
		if not CommandOps.register(op_name, CommandOps.Route.SIM, spec["req"], spec["types"]):
			all_ok = false
	return all_ok


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


func _load_canonical_cultures() -> void:
	culture_specs.clear()
	var idx_doc: Variant = DataRoot.load_json("cultures/_index.json")
	if idx_doc is Dictionary and (idx_doc as Dictionary).get("cultures") is Array:
		for cv in ((idx_doc as Dictionary)["cultures"] as Array):
			if not (cv is Dictionary):
				continue
			var cd: Dictionary = cv
			var cid := String(cd.get("id", ""))
			if cid == "":
				continue
			var full: Variant = DataRoot.load_json("cultures/%s.json" % cid)
			var tinctures: Array[String] = ["linen", "gold"]
			if full is Dictionary:
				var her: Dictionary = (full as Dictionary).get("heraldry", {})
				if her.get("tinctures") is Array and not (her["tinctures"] as Array).is_empty():
					tinctures.clear()
					for tv in (her["tinctures"] as Array):
						tinctures.append(String(tv))
			var tm_raw: Array = cd.get("trait_means", [0, 0, 0, 0, 0, 0, 0, 0])
			var trait_map := {}
			for i in NotablesV2Sim.TRAIT_NAMES.size():
				trait_map[NotablesV2Sim.TRAIT_NAMES[i]] = int(tm_raw[i]) if i < tm_raw.size() else 0
			culture_specs[cid] = {
				"id": cid,
				"style_family": String(cd.get("style_family", "anglo")),
				"language_family": String(cd.get("language_family", "lowland")),
				"trait_means": trait_map,
				"tinctures": tinctures,
				"primary_tincture": tinctures[0] if not tinctures.is_empty() else "linen",
			}


# ==============================================================================
# SLOT LIFECYCLE
# ==============================================================================

func register_slot(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slots.has(slot):
		return {"ok": true, "slot": slot, "already_registered": true}
	_slots[slot] = {
		"slot": slot,
		"patron_settlements": [],    # Array[int]
		"sworn_vassal_id": 0,
		"taxes_collected_total": 0,
		"levies_mustered_total": 0,
		"cultural_edicts_issued": 0,
	}
	return {"ok": true, "slot": slot}


func unregister_slot(slot: int) -> void:
	_slots.erase(slot)


func has_slot(slot: int) -> bool:
	return _slots.has(slot)


func active_slots() -> Array[int]:
	return _sorted_int_keys(_slots)


func get_slot_state(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	return (_slots[slot] as Dictionary).duplicate(true)


func slot_hash(slot: int) -> String:
	if not _slots.has(slot):
		return ""
	return RealmRng.hash_variant(_slots[slot])


# ==============================================================================
# PART A: MULTI-GENERATION SETTLEMENT CULTURE DRIFT
# ==============================================================================

func register_settlement_culture(settlement_id: int, name: String, core_lineage: String) -> Dictionary:
	var cid := core_lineage.strip_edges().to_lower()
	if not culture_specs.has(cid):
		return {"ok": false, "error": "unknown_culture:%s" % cid}
	var spec: Dictionary = culture_specs[cid]
	var primary_tinc := String(spec["primary_tincture"])
	var banner_key := "%s:%s" % [cid, primary_tinc]
	var rec := {
		"settlement_id": settlement_id,
		"name": name.strip_edges(),
		"core_lineage": cid,                      # IMMUTABLE founding lineage!
		"dominant_culture": cid,
		"generations_elapsed": 0,
		"trait_weights": (spec["trait_means"] as Dictionary).duplicate(true),
		"culture_shares_bp": {cid: BP_TOTAL},     # Exact sum == 10000 bp
		"loanwords": [],                          # Array[String]
		"dialect_markers": ["%s:%s" % [cid, String(spec["language_family"])]],
		"banner_accent_weights_bp": {banner_key: BP_TOTAL},  # Exact sum == 10000 bp
		"drift_history": [],
	}
	settlements[settlement_id] = rec
	return {"ok": true, "settlement_id": settlement_id, "settlement": rec.duplicate(true)}


## Advances a settlement's culture across one generation under external pressures:
## each pressure is `{source_culture: String, kind: "trade_route"|"conquest_occupation"|"migration", intensity_bp: int}`.
## Shifts trait weights, adopts loanwords/dialect markers, shifts secondary banner accent weights,
## conserves exact 10000 bp totals, and NEVER overwrites `core_lineage`!
func step_culture_generation(settlement_id: int, pressures: Array, slot: int = -1) -> Dictionary:
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown_settlement_id"}

	var st: Dictionary = settlements[settlement_id]
	var core := String(st["core_lineage"])
	var gen := int(st["generations_elapsed"]) + 1
	st["generations_elapsed"] = gen

	# Sort pressures deterministically by (source_culture, kind)
	var valid_p: Array[Dictionary] = []
	for pv in pressures:
		if not (pv is Dictionary):
			continue
		var pd: Dictionary = pv
		var src := String(pd.get("source_culture", "")).strip_edges().to_lower()
		var kind := String(pd.get("kind", "trade_route")).strip_edges().to_lower()
		var inten := clampi(int(pd.get("intensity_bp", 0)), 0, BP_TOTAL)
		if src == "" or not culture_specs.has(src) or not PRESSURE_WEIGHTS_BP.has(kind) or inten <= 0:
			continue
		valid_p.append({"source_culture": src, "kind": kind, "intensity_bp": inten})
	valid_p.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if String(a["source_culture"]) != String(b["source_culture"]):
			return String(a["source_culture"]) < String(b["source_culture"])
		return String(a["kind"]) < String(b["kind"])
	)

	var shares: Dictionary = (st["culture_shares_bp"] as Dictionary).duplicate(true)
	var traits: Dictionary = (st["trait_weights"] as Dictionary).duplicate(true)
	var banner: Dictionary = (st["banner_accent_weights_bp"] as Dictionary).duplicate(true)
	var loanwords: Array = st["loanwords"]
	var dialects: Array = st["dialect_markers"]
	var adopted_this_gen: Array[String] = []

	for p_idx in valid_p.size():
		var pd: Dictionary = valid_p[p_idx]
		var src := String(pd["source_culture"])
		var kind := String(pd["kind"])
		var inten := int(pd["intensity_bp"])
		var base_rate := int(PRESSURE_WEIGHTS_BP[kind])
		# Effective generational shift in basis points (capped at 1600 bp per source per gen)
		var shift_bp := clampi(int((base_rate * inten) / BP_TOTAL), 25, 1600)

		if src != core:
			# Pull share from existing cultures while strictly respecting core_lineage floor!
			var cur_core := int(shares.get(core, 0))
			var max_pull_core := maxi(0, cur_core - CORE_LINEAGE_FLOOR_BP)
			var actual_pull := mini(shift_bp, max_pull_core)
			if actual_pull > 0:
				shares[core] = cur_core - actual_pull
				shares[src] = int(shares.get(src, 0)) + actual_pull

			# Shift 8-axis integer trait weights toward source culture means (bounded, deterministic)
			var src_spec: Dictionary = culture_specs[src]
			var src_means: Dictionary = src_spec["trait_means"]
			var trait_step_bp := clampi(int(shift_bp * 2), 100, 2200)
			for ax: String in NotablesV2Sim.TRAIT_NAMES:
				var cur_t := int(traits.get(ax, 0))
				var tgt_t := int(src_means.get(ax, 0))
				var delta_t := int(((tgt_t - cur_t) * trait_step_bp) / BP_TOTAL)
				if delta_t == 0 and tgt_t != cur_t and shift_bp >= 250:
					delta_t = 1 if tgt_t > cur_t else -1
				traits[ax] = clampi(cur_t + delta_t, -100, 100)

			# Shift secondary banner accent weights (primary core banner stays >= CORE_LINEAGE_FLOOR_BP!)
			var core_bkey := "%s:%s" % [core, String((culture_specs[core] as Dictionary)["primary_tincture"])]
			var src_bkey := "%s:%s" % [src, String(src_spec["primary_tincture"])]
			var b_shift := mini(int((shift_bp * 8) / 10), maxi(0, int(banner.get(core_bkey, 0)) - CORE_LINEAGE_FLOOR_BP))
			if b_shift > 0:
				banner[core_bkey] = int(banner.get(core_bkey, 0)) - b_shift
				banner[src_bkey] = int(banner.get(src_bkey, 0)) + b_shift

			# Adopt deterministic loanwords & dialect markers when contact is meaningful
			var stream := RealmRng.STREAM_ECO_TRADE if kind == "trade_route" else (RealmRng.STREAM_DEM_MIGRATION if kind == "migration" else RealmRng.STREAM_WG_CULTURES)
			var bank: Array = CULTURE_LOANWORDS.get(src, [])
			if not bank.is_empty() and shift_bp >= 180:
				var w_idx := RealmRng.draw_int_range(world_seed, settlement_id ^ gen, stream, RealmRng.hash_string(src) ^ p_idx, 0, 0, bank.size() - 1)
				var lw := "%s:%s" % [src, String(bank[w_idx])]
				if not (lw in loanwords):
					loanwords.append(lw)
					adopted_this_gen.append(lw)
			var dmark := "%s:%s(%s)" % [src, String(src_spec["language_family"]), kind]
			if shift_bp >= 300 and not (dmark in dialects):
				dialects.append(dmark)

	# Re-normalize exact 10000 bp sums (zero rounding drift guarantee!)
	shares = _conserve_bp_map(shares, core)
	banner = _conserve_bp_map(banner, "%s:%s" % [core, String((culture_specs[core] as Dictionary)["primary_tincture"])])

	# Compute dominant culture (ties broken by core_lineage first, then lexical order)
	var dom := core
	var best_bp := int(shares.get(core, 0))
	var skeys: Array[String] = []
	for k in shares.keys():
		skeys.append(String(k))
	skeys.sort()
	for k: String in skeys:
		var v := int(shares[k])
		if v > best_bp:
			best_bp = v
			dom = k

	st["culture_shares_bp"] = shares
	st["trait_weights"] = traits
	st["banner_accent_weights_bp"] = banner
	st["dominant_culture"] = dom
	loanwords.sort()
	dialects.sort()

	var hist_row := {
		"generation": gen,
		"core_lineage": core,
		"dominant_culture": dom,
		"core_share_bp": int(shares.get(core, 0)),
		"loanwords_adopted": adopted_this_gen,
		"loanword_count": loanwords.size(),
		"pressures_applied": valid_p.size(),
	}
	(st["drift_history"] as Array).append(hist_row)

	if slot >= 0 and _slots.has(slot):
		var sl: Dictionary = _slots[slot]
		sl["cultural_edicts_issued"] = int(sl["cultural_edicts_issued"]) + 1
		var ps: Array = sl["patron_settlements"]
		if not (settlement_id in ps):
			ps.append(settlement_id)
			ps.sort()

	return {
		"ok": true,
		"settlement_id": settlement_id,
		"generation": gen,
		"core_lineage": core,
		"dominant_culture": dom,
		"culture_shares_bp": shares.duplicate(true),
		"banner_accent_weights_bp": banner.duplicate(true),
		"trait_weights": traits.duplicate(true),
		"loanwords": loanwords.duplicate(),
		"dialect_markers": dialects.duplicate(),
	}


static func _conserve_bp_map(m: Dictionary, anchor_key: String) -> Dictionary:
	var out := {}
	var sum := 0
	var keys: Array[String] = []
	for k in m.keys():
		keys.append(String(k))
	keys.sort()
	for k: String in keys:
		var v := maxi(0, int(m[k]))
		out[k] = v
		sum += v
	var diff := BP_TOTAL - sum
	if diff != 0:
		out[anchor_key] = maxi(0, int(out.get(anchor_key, 0)) + diff)
	return out


# ==============================================================================
# PART B: DEEP 3-TIER FEUDAL VASSALAGE (Crown -> Duke -> Baron -> Reeve)
# ==============================================================================

func create_feudal_node(
	name: String,
	tier: int,
	gross_income: int,
	manpower_pool: int = 200,
	opts: Dictionary = {}
) -> Dictionary:
	var clean_name := name.strip_edges()
	if clean_name.is_empty():
		return {"ok": false, "error": "empty_node_name"}
	if tier < TIER_CROWN or tier > TIER_REEVE:
		return {"ok": false, "error": "invalid_feudal_tier"}
	if gross_income < 0 or manpower_pool < 0:
		return {"ok": false, "error": "negative_income_or_manpower"}

	var vid := VASSAL_ID_TAG | _next_vassal_serial
	_next_vassal_serial += 1
	var realm_id := int(opts.get("realm_id", 0))
	if tier == TIER_CROWN and realm_id == 0:
		realm_id = REALM_ID_TAG | _next_realm_serial
		_next_realm_serial += 1

	var setl_ids: Array[int] = []
	if opts.get("settlement_ids") is Array:
		for sv in (opts["settlement_ids"] as Array):
			setl_ids.append(int(sv))
		setl_ids.sort()

	var node := {
		"vassal_id": vid,
		"name": clean_name,
		"title": String(opts.get("title", TIER_NAMES[tier])),
		"tier": tier,
		"realm_id": realm_id,
		"liege_id": 0,
		"direct_vassal_ids": [],       # Array[int]
		"settlement_ids": setl_ids,
		"base_gross_income": gross_income,
		"treasury": int(opts.get("starting_treasury", 0)),
		"manpower_pool": manpower_pool,
		"loyalty": clampi(int(opts.get("loyalty", 720)), 0, 1000),
		"admin_vassal_cap": clampi(int(opts.get("admin_vassal_cap", DEFAULT_ADMIN_VASSAL_CAP)), 1, 12),
		"overextension_bp": 0,
		"rebellious": false,
		"seceded": false,
		"seceded_realm_id": 0,
		"homage_oath": {
			"oath_id": 0,
			"active": false,
			"sworn_tick": 0,
			"tax_rate_bp": 0,
			"levy_rate_bp": 0,
			"broken_reason": "",
		},
	}
	vassals[vid] = node
	return {"ok": true, "vassal_id": vid, "node": node.duplicate(true)}


## Swears a binding feudal homage oath linking a subordinate tier strictly to its immediate
## superior tier (`Duke -> Crown`, `Baron -> Duke`, `Reeve -> Baron`).
func swear_homage(vassal_id: int, liege_id: int, tax_rate_bp: int, levy_rate_bp: int, slot: int = -1) -> Dictionary:
	if not vassals.has(vassal_id) or not vassals.has(liege_id):
		return {"ok": false, "error": "unknown_vassal_or_liege"}
	if vassal_id == liege_id:
		return {"ok": false, "error": "cannot_swear_to_self"}
	if tax_rate_bp < 0 or tax_rate_bp > BP_TOTAL or levy_rate_bp < 0 or levy_rate_bp > BP_TOTAL:
		return {"ok": false, "error": "rate_bp_out_of_range"}

	var v: Dictionary = vassals[vassal_id]
	var l: Dictionary = vassals[liege_id]
	if int(v["tier"]) != int(l["tier"]) + 1:
		return {"ok": false, "error": "tier_hierarchy_mismatch", "vassal_tier": int(v["tier"]), "liege_tier": int(l["tier"])}

	# Detach from previous liege if re-swearing
	var prev_liege := int(v["liege_id"])
	if prev_liege != 0 and vassals.has(prev_liege):
		((vassals[prev_liege] as Dictionary)["direct_vassal_ids"] as Array).erase(vassal_id)

	var oid := OATH_ID_TAG | _next_oath_serial
	_next_oath_serial += 1
	v["liege_id"] = liege_id
	v["realm_id"] = int(l["realm_id"])
	v["seceded"] = false
	v["rebellious"] = false
	v["homage_oath"] = {
		"oath_id": oid,
		"active": true,
		"sworn_tick": current_tick,
		"tax_rate_bp": tax_rate_bp,
		"levy_rate_bp": levy_rate_bp,
		"broken_reason": "",
	}
	var dv: Array = l["direct_vassal_ids"]
	if not (vassal_id in dv):
		dv.append(vassal_id)
		dv.sort()
	_propagate_realm_id(vassal_id, int(l["realm_id"]))
	_recompute_overextension(liege_id)

	if slot >= 0 and _slots.has(slot):
		(_slots[slot] as Dictionary)["sworn_vassal_id"] = vassal_id

	return {
		"ok": true,
		"oath_id": oid,
		"vassal_id": vassal_id,
		"liege_id": liege_id,
		"tax_rate_bp": tax_rate_bp,
		"levy_rate_bp": levy_rate_bp,
	}


func set_vassal_tax_rate(vassal_id: int, new_tax_rate_bp: int) -> Dictionary:
	if not vassals.has(vassal_id):
		return {"ok": false, "error": "unknown_vassal_id"}
	if new_tax_rate_bp < 0 or new_tax_rate_bp > BP_TOTAL:
		return {"ok": false, "error": "tax_rate_bp_out_of_range"}
	var v: Dictionary = vassals[vassal_id]
	var oath: Dictionary = v["homage_oath"]
	if not bool(oath["active"]):
		return {"ok": false, "error": "no_active_homage_oath"}
	oath["tax_rate_bp"] = new_tax_rate_bp
	return {"ok": true, "vassal_id": vassal_id, "tax_rate_bp": new_tax_rate_bp}


func _propagate_realm_id(root_id: int, realm_id: int) -> void:
	if not vassals.has(root_id):
		return
	var node: Dictionary = vassals[root_id]
	node["realm_id"] = realm_id
	for cid in (node["direct_vassal_ids"] as Array):
		_propagate_realm_id(int(cid), realm_id)


func _collect_subtree_ids(root_id: int, out: Array[int]) -> void:
	if not vassals.has(root_id):
		return
	out.append(root_id)
	var kids: Array = (vassals[root_id] as Dictionary)["direct_vassal_ids"]
	var sorted_kids: Array[int] = []
	for c in kids:
		sorted_kids.append(int(c))
	sorted_kids.sort()
	for cid: int in sorted_kids:
		_collect_subtree_ids(cid, out)


func _recompute_overextension(node_id: int) -> int:
	if not vassals.has(node_id):
		return 0
	var n: Dictionary = vassals[node_id]
	var direct_cnt := (n["direct_vassal_ids"] as Array).size()
	var sub_ids: Array[int] = []
	_collect_subtree_ids(node_id, sub_ids)
	var total_subs := maxi(0, sub_ids.size() - 1)
	var cap := int(n.get("admin_vassal_cap", DEFAULT_ADMIN_VASSAL_CAP))
	var excess_direct := maxi(0, direct_cnt - cap)
	var excess_total := maxi(0, total_subs - cap * 3)
	var oe_bp := clampi(excess_direct * 1200 + excess_total * 450, 0, BP_TOTAL)
	n["overextension_bp"] = oe_bp
	return oe_bp


## Computes exact effective 4-tier tax split in basis points (`reeve + baron + duke + crown == 10000` EXACT!)
## for any leaf Reeve (or node in the feudal chain). Zero floating point, zero rounding drift!
func compute_effective_tier_split_bp(leaf_vassal_id: int) -> Dictionary:
	if not vassals.has(leaf_vassal_id):
		return {"ok": false, "error": "unknown_vassal_id"}
	var shares := {
		"crown_bp": 0,
		"duke_bp": 0,
		"baron_bp": 0,
		"reeve_bp": 0,
	}
	var tier_key := {
		TIER_CROWN: "crown_bp",
		TIER_DUKE: "duke_bp",
		TIER_BARON: "baron_bp",
		TIER_REEVE: "reeve_bp",
	}
	var remaining := BP_TOTAL
	var cur_id := leaf_vassal_id
	var chain: Array[int] = []
	var safety := 0
	while cur_id != 0 and vassals.has(cur_id) and safety < 8:
		safety += 1
		chain.append(cur_id)
		var node: Dictionary = vassals[cur_id]
		var t := int(node["tier"])
		var oath: Dictionary = node["homage_oath"]
		var liege := int(node["liege_id"])
		if liege == 0 or not bool(oath["active"]) or not vassals.has(liege):
			shares[tier_key[t]] = int(shares[tier_key[t]]) + remaining
			remaining = 0
			break
		var rate := clampi(int(oath["tax_rate_bp"]), 0, BP_TOTAL)
		var remitted := int((remaining * rate) / BP_TOTAL)
		var kept := remaining - remitted  # Exact integer conservation: kept + remitted == remaining!
		shares[tier_key[t]] = int(shares[tier_key[t]]) + kept
		remaining = remitted
		cur_id = liege

	if remaining > 0:
		shares["crown_bp"] = int(shares["crown_bp"]) + remaining

	var total_bp := int(shares["crown_bp"]) + int(shares["duke_bp"]) + int(shares["baron_bp"]) + int(shares["reeve_bp"])
	return {
		"ok": true,
		"vassal_id": leaf_vassal_id,
		"chain_depth": chain.size(),
		"reeve_bp": int(shares["reeve_bp"]),
		"baron_bp": int(shares["baron_bp"]),
		"duke_bp": int(shares["duke_bp"]),
		"crown_bp": int(shares["crown_bp"]),
		"sum_bp": total_bp,
	}


## Recursive bottom-up integer tax-split cascade from Reeves -> Barons -> Dukes -> Crown.
## Guarantees EXACT integer conservation: `sum(net_retained) == sum(base_gross_income)` with ZERO drift!
func collect_tax_cascade(crown_id: int, slot: int = -1) -> Dictionary:
	if not vassals.has(crown_id):
		return {"ok": false, "error": "unknown_crown_id"}

	var ledger: Dictionary = {}  # int vid -> {gross, tribute_in, pool, remitted, net_retained, tier}
	var res := _cascade_node_tax(crown_id, ledger)

	var total_gross := 0
	var total_retained := 0
	var by_tier_retained := {"crown": 0, "duke": 0, "baron": 0, "reeve": 0}
	var tier_map := {TIER_CROWN: "crown", TIER_DUKE: "duke", TIER_BARON: "baron", TIER_REEVE: "reeve"}

	var rows: Array[Dictionary] = []
	for vid: int in _sorted_int_keys(ledger):
		var r: Dictionary = ledger[vid]
		total_gross += int(r["gross_own"])
		total_retained += int(r["net_retained"])
		var tname := String(tier_map[int(r["tier"])])
		by_tier_retained[tname] = int(by_tier_retained[tname]) + int(r["net_retained"])
		# Credit node treasury losslessly
		(vassals[vid] as Dictionary)["treasury"] = int((vassals[vid] as Dictionary)["treasury"]) + int(r["net_retained"])
		rows.append(r)

	# Also compute exact 10000-bp conservation check on every leaf Reeve
	var leaf_splits: Array[Dictionary] = []
	var all_splits_exact := true
	for vid: int in _sorted_int_keys(ledger):
		if int((vassals[vid] as Dictionary)["tier"]) == TIER_REEVE:
			var sp := compute_effective_tier_split_bp(vid)
			if int(sp["sum_bp"]) != BP_TOTAL:
				all_splits_exact = false
			leaf_splits.append(sp)

	if slot >= 0 and _slots.has(slot):
		(_slots[slot] as Dictionary)["taxes_collected_total"] = int((_slots[slot] as Dictionary)["taxes_collected_total"]) + total_retained

	var summary := {
		"ok": true,
		"crown_id": crown_id,
		"tick": current_tick,
		"total_gross_income": total_gross,
		"total_net_retained": total_retained,
		"conservation_error": total_gross - total_retained,
		"crown_net_received": int(res["net_retained"]),
		"by_tier_retained": by_tier_retained,
		"all_leaf_splits_exact_10000_bp": all_splits_exact,
		"leaf_splits": leaf_splits,
		"node_ledger": rows,
	}
	tax_cascade_log.append({
		"crown_id": crown_id,
		"tick": current_tick,
		"total_gross": total_gross,
		"total_retained": total_retained,
		"crown_net": int(res["net_retained"]),
	})
	if tax_cascade_log.size() > 64:
		tax_cascade_log.pop_front()
	return summary


func _cascade_node_tax(node_id: int, ledger: Dictionary) -> Dictionary:
	var n: Dictionary = vassals[node_id]
	var own := int(n["base_gross_income"])
	var tribute_in := 0
	var kids: Array[int] = []
	for c in (n["direct_vassal_ids"] as Array):
		kids.append(int(c))
	kids.sort()
	for cid: int in kids:
		if not vassals.has(cid):
			continue
		var child_oath: Dictionary = (vassals[cid] as Dictionary)["homage_oath"]
		if not bool(child_oath["active"]):
			continue
		var cr := _cascade_node_tax(cid, ledger)
		tribute_in += int(cr["remitted"])

	var pool := own + tribute_in
	var oath: Dictionary = n["homage_oath"]
	var remitted := 0
	if int(n["liege_id"]) != 0 and bool(oath["active"]):
		var rate_bp := clampi(int(oath["tax_rate_bp"]), 0, BP_TOTAL)
		remitted = int((pool * rate_bp) / BP_TOTAL)
	var net_retained := pool - remitted  # Exact integer split: net_retained + remitted == pool!

	var row := {
		"vassal_id": node_id,
		"name": String(n["name"]),
		"tier": int(n["tier"]),
		"gross_own": own,
		"tribute_in": tribute_in,
		"pool": pool,
		"remitted": remitted,
		"net_retained": net_retained,
	}
	ledger[node_id] = row
	return row


## Recursively musters liege-levy banner obligations across all sworn sub-tiers.
func muster_liege_levies(requester_id: int, slot: int = -1) -> Dictionary:
	if not vassals.has(requester_id):
		return {"ok": false, "error": "unknown_requester_id"}
	var breakdown: Array[Dictionary] = []
	var total := _muster_recursive(requester_id, true, breakdown)
	if slot >= 0 and _slots.has(slot):
		(_slots[slot] as Dictionary)["levies_mustered_total"] = int((_slots[slot] as Dictionary)["levies_mustered_total"]) + total
	return {
		"ok": true,
		"requester_id": requester_id,
		"total_levies": total,
		"contributors": breakdown,
	}


func _muster_recursive(node_id: int, is_root: bool, breakdown: Array[Dictionary]) -> int:
	var n: Dictionary = vassals[node_id]
	var contributed := 0
	if is_root:
		contributed = int(n["manpower_pool"])
	else:
		var oath: Dictionary = n["homage_oath"]
		if not bool(oath["active"]) or bool(n["seceded"]):
			return 0
		var levy_bp := clampi(int(oath["levy_rate_bp"]), 0, BP_TOTAL)
		var loy := int(n["loyalty"])
		# Low-loyalty vassals send reduced banners (50% floor if still formally sworn)
		var loy_mult_bp := BP_TOTAL if loy >= 500 else clampi(5000 + loy * 10, 5000, BP_TOTAL)
		contributed = int((((int(n["manpower_pool"]) * levy_bp) / BP_TOTAL) * loy_mult_bp) / BP_TOTAL)
		# Muster strain mildly dips vassal loyalty
		n["loyalty"] = maxi(0, loy - 18)

	breakdown.append({
		"vassal_id": node_id,
		"name": String(n["name"]),
		"tier": int(n["tier"]),
		"troops": contributed,
		"is_root": is_root,
	})

	var total := contributed
	var kids: Array[int] = []
	for c in (n["direct_vassal_ids"] as Array):
		kids.append(int(c))
	kids.sort()
	for cid: int in kids:
		if vassals.has(cid):
			total += _muster_recursive(cid, false, breakdown)
	return total


## Advances feudal loyalty across `seasons` seasons, applying overextension decay and
## tyrannical tax penalties, and deterministically firing secession/rebellion triggers!
func step_feudal_season(crown_id: int, seasons: int = 1, slot: int = -1) -> Dictionary:
	if not vassals.has(crown_id):
		return {"ok": false, "error": "unknown_crown_id"}
	if seasons < 1:
		return {"ok": false, "error": "seasons_must_be_positive"}

	var secessions: Array[Dictionary] = []
	for _s in seasons:
		var sub_ids: Array[int] = []
		_collect_subtree_ids(crown_id, sub_ids)
		# Recompute overextension for all nodes in subtree first
		for vid: int in sub_ids:
			_recompute_overextension(vid)

		# Evaluate every subordinate vassal deterministically (sorted by vassal_id)
		var subs_only: Array[int] = []
		for vid: int in sub_ids:
			if vid != crown_id:
				subs_only.append(vid)
		subs_only.sort()

		for vid: int in subs_only:
			if not vassals.has(vid):
				continue
			var v: Dictionary = vassals[vid]
			var oath: Dictionary = v["homage_oath"]
			if not bool(oath["active"]) or bool(v["seceded"]):
				continue
			var liege_id := int(v["liege_id"])
			if not vassals.has(liege_id):
				continue
			var liege: Dictionary = vassals[liege_id]
			var tax_bp := int(oath["tax_rate_bp"])
			var liege_oe_bp := int(liege["overextension_bp"])

			# Loyalty delta per season (pure integer):
			# - Fair tax <= 2000 bp (+15 loyalty)
			# - Moderate tax 2001..4499 bp (-5 to -25)
			# - Tyrannical tax >= 4500 bp (harsh -110 to -260 loyalty per season!)
			# - Liege overextension drains an additional 0..120 loyalty per season
			var delta := 0
			if tax_bp <= 2000:
				delta += 15
			elif tax_bp < TYRANNICAL_TAX_BP:
				delta -= int(((tax_bp - 2000) * 25) / 2500)
			else:
				delta -= 110 + int(((tax_bp - TYRANNICAL_TAX_BP) * 150) / (BP_TOTAL - TYRANNICAL_TAX_BP))

			var oe_drain := int((liege_oe_bp * 120) / BP_TOTAL)
			delta -= oe_drain
			var new_loy := clampi(int(v["loyalty"]) + delta, 0, 1000)
			v["loyalty"] = new_loy
			v["rebellious"] = new_loy <= REBELLION_LOYALTY_THRESHOLD + 80

			if new_loy <= REBELLION_LOYALTY_THRESHOLD:
				# Trigger deterministic secession / rebellion!
				var reason := "tyranny_rebellion" if tax_bp >= TYRANNICAL_TAX_BP else "overextension_secession"
				oath["active"] = false
				oath["broken_reason"] = reason
				((liege["direct_vassal_ids"]) as Array).erase(vid)
				_recompute_overextension(liege_id)

				var new_realm_id := REALM_ID_TAG | _next_realm_serial
				_next_realm_serial += 1
				v["liege_id"] = 0
				v["tier"] = TIER_CROWN
				v["seceded"] = true
				v["rebellious"] = true
				v["seceded_realm_id"] = new_realm_id
				_propagate_realm_id(vid, new_realm_id)

				var ev := {
					"tick": current_tick,
					"vassal_id": vid,
					"vassal_name": String(v["name"]),
					"former_liege_id": liege_id,
					"former_liege_name": String(liege["name"]),
					"seceded_realm_id": new_realm_id,
					"reason": reason,
					"tax_rate_bp": tax_bp,
					"liege_overextension_bp": liege_oe_bp,
					"loyalty_at_revolt": new_loy,
				}
				secessions.append(ev)
				rebellion_log.append(ev)

				# Bridge Revolt event to NoticeFeed
				var setl_id := int((v["settlement_ids"] as Array)[0]) if not (v["settlement_ids"] as Array).is_empty() else 1
				var msg := "%s raised banners in %s against %s (tax %d.%02d%%, loyalty %d)." % [
					String(v["name"]), reason.replace("_", " "), String(liege["name"]), tax_bp / 100, tax_bp % 100, new_loy
				]
				if slot >= 0:
					_push_revolt_notice(slot, setl_id, msg, true)
				else:
					for s_id: int in active_slots():
						_push_revolt_notice(s_id, setl_id, msg, false)

	return {
		"ok": true,
		"crown_id": crown_id,
		"seasons_stepped": seasons,
		"secession_count": secessions.size(),
		"secessions": secessions,
	}


func _push_revolt_notice(slot: int, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_event(slot, "Revolt", {
		"event_id": (0x84 << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 5) * 1000,
		"importance": 0.90,
		"player_caused": player_caused,
		"text": text,
		"toast_when_override": true,
	})
	return String(res.get("routed", "failed"))


# ==============================================================================
# CommandOps DISPATCH
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	var args: Dictionary = cmd.args
	match cmd.op:
		&"pm14_step_culture_drift":
			return step_culture_generation(int(args["settlement_id"]), args["pressures"] as Array, cmd.slot)
		&"pm14_swear_homage":
			return swear_homage(int(args["vassal_id"]), int(args["liege_id"]), int(args["tax_rate_bp"]), int(args["levy_rate_bp"]), cmd.slot)
		&"pm14_set_vassal_tax":
			return set_vassal_tax_rate(int(args["vassal_id"]), int(args["tax_rate_bp"]))
		&"pm14_collect_taxes":
			return collect_tax_cascade(int(args["crown_id"]), cmd.slot)
		&"pm14_muster_levies":
			return muster_liege_levies(int(args["requester_id"]), cmd.slot)
		&"pm14_step_feudal_season":
			return step_feudal_season(int(args["crown_id"]), int(args.get("seasons", 1)), cmd.slot)
		_:
			return {"ok": false, "error": "unsupported_culture_vassal_op:%s" % String(cmd.op)}


# ==============================================================================
# DETERMINISTIC HASH & LOSSLESS $i64 PERSISTENCE (export_state_dict / import_state_dict)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var setls_out: Array = []
	for sid: int in _sorted_int_keys(settlements):
		var s: Dictionary = settlements[sid]
		setls_out.append({
			"settlement_id_i64": RealmRng.to_hex64(sid),
			"name": String(s["name"]),
			"core_lineage": String(s["core_lineage"]),
			"dominant_culture": String(s["dominant_culture"]),
			"generations_elapsed": int(s["generations_elapsed"]),
			"trait_weights": (s["trait_weights"] as Dictionary).duplicate(true),
			"culture_shares_bp": (s["culture_shares_bp"] as Dictionary).duplicate(true),
			"loanwords": (s["loanwords"] as Array).duplicate(),
			"dialect_markers": (s["dialect_markers"] as Array).duplicate(),
			"banner_accent_weights_bp": (s["banner_accent_weights_bp"] as Dictionary).duplicate(true),
			"drift_history": (s["drift_history"] as Array).duplicate(true),
		})

	var vas_out: Array = []
	for vid: int in _sorted_int_keys(vassals):
		var v: Dictionary = vassals[vid]
		var dv_hex: Array = []
		for c in (v["direct_vassal_ids"] as Array):
			dv_hex.append(RealmRng.to_hex64(int(c)))
		var st_hex: Array = []
		for sid in (v["settlement_ids"] as Array):
			st_hex.append(RealmRng.to_hex64(int(sid)))
		var o: Dictionary = v["homage_oath"]
		vas_out.append({
			"vassal_id_i64": RealmRng.to_hex64(vid),
			"name": String(v["name"]),
			"title": String(v["title"]),
			"tier": int(v["tier"]),
			"realm_id_i64": RealmRng.to_hex64(int(v["realm_id"])),
			"liege_id_i64": RealmRng.to_hex64(int(v["liege_id"])),
			"direct_vassal_ids_i64": dv_hex,
			"settlement_ids_i64": st_hex,
			"base_gross_income": int(v["base_gross_income"]),
			"treasury": int(v["treasury"]),
			"manpower_pool": int(v["manpower_pool"]),
			"loyalty": int(v["loyalty"]),
			"admin_vassal_cap": int(v["admin_vassal_cap"]),
			"overextension_bp": int(v["overextension_bp"]),
			"rebellious": bool(v["rebellious"]),
			"seceded": bool(v["seceded"]),
			"seceded_realm_id_i64": RealmRng.to_hex64(int(v["seceded_realm_id"])),
			"homage_oath": {
				"oath_id_i64": RealmRng.to_hex64(int(o["oath_id"])),
				"active": bool(o["active"]),
				"sworn_tick_i64": RealmRng.to_hex64(int(o["sworn_tick"])),
				"tax_rate_bp": int(o["tax_rate_bp"]),
				"levy_rate_bp": int(o["levy_rate_bp"]),
				"broken_reason": String(o["broken_reason"]),
			},
		})

	var reb_out: Array = []
	for r: Dictionary in rebellion_log:
		reb_out.append({
			"tick_i64": RealmRng.to_hex64(int(r["tick"])),
			"vassal_id_i64": RealmRng.to_hex64(int(r["vassal_id"])),
			"vassal_name": String(r["vassal_name"]),
			"former_liege_id_i64": RealmRng.to_hex64(int(r["former_liege_id"])),
			"former_liege_name": String(r["former_liege_name"]),
			"seceded_realm_id_i64": RealmRng.to_hex64(int(r["seceded_realm_id"])),
			"reason": String(r["reason"]),
			"tax_rate_bp": int(r["tax_rate_bp"]),
			"liege_overextension_bp": int(r["liege_overextension_bp"]),
			"loyalty_at_revolt": int(r["loyalty_at_revolt"]),
		})

	var tax_out: Array = []
	for t: Dictionary in tax_cascade_log:
		tax_out.append({
			"crown_id_i64": RealmRng.to_hex64(int(t["crown_id"])),
			"tick_i64": RealmRng.to_hex64(int(t["tick"])),
			"total_gross": int(t["total_gross"]),
			"total_retained": int(t["total_retained"]),
			"crown_net": int(t["crown_net"]),
		})

	var slots_out := {}
	for s: int in active_slots():
		var st: Dictionary = _slots[s]
		var ps_hex: Array = []
		for sid in (st["patron_settlements"] as Array):
			ps_hex.append(RealmRng.to_hex64(int(sid)))
		slots_out[str(s)] = {
			"slot": s,
			"patron_settlements_i64": ps_hex,
			"sworn_vassal_id_i64": RealmRng.to_hex64(int(st["sworn_vassal_id"])),
			"taxes_collected_total": int(st["taxes_collected_total"]),
			"levies_mustered_total": int(st["levies_mustered_total"]),
			"cultural_edicts_issued": int(st["cultural_edicts_issued"]),
		}

	var body := {
		"format": SCHEMA_FORMAT,
		"world_seed_i64": RealmRng.to_hex64(world_seed),
		"current_tick_i64": RealmRng.to_hex64(current_tick),
		"next_vassal_serial": _next_vassal_serial,
		"next_oath_serial": _next_oath_serial,
		"next_realm_serial": _next_realm_serial,
		"notice_seq": _notice_seq,
		"settlements": setls_out,
		"vassals": vas_out,
		"rebellion_log": reb_out,
		"tax_cascade_log": tax_out,
		"slots": slots_out,
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_culture_vassal_format"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	var p_seed := RealmRng.from_hex64(d.get("world_seed_i64", null))
	var p_tick := RealmRng.from_hex64(d.get("current_tick_i64", null))
	if not bool(p_seed["ok"]) or not bool(p_tick["ok"]) or int(p_tick["value"]) < 0:
		return {"ok": false, "error": "invalid_header_hex64"}

	var new_setls: Dictionary = {}
	if not (d.get("settlements") is Array):
		return {"ok": false, "error": "missing_settlements"}
	for sv in (d["settlements"] as Array):
		var sd: Dictionary = sv
		var psid := RealmRng.from_hex64(sd.get("settlement_id_i64", null))
		if not bool(psid["ok"]):
			return {"ok": false, "error": "invalid_settlement_hex64"}
		var sid := int(psid["value"])
		var lws: Array[String] = []
		for lw in (sd.get("loanwords", []) as Array):
			lws.append(String(lw))
		var dms: Array[String] = []
		for dm in (sd.get("dialect_markers", []) as Array):
			dms.append(String(dm))
		new_setls[sid] = {
			"settlement_id": sid,
			"name": String(sd.get("name", "")),
			"core_lineage": String(sd.get("core_lineage", "hearthfolk")),
			"dominant_culture": String(sd.get("dominant_culture", "hearthfolk")),
			"generations_elapsed": int(sd.get("generations_elapsed", 0)),
			"trait_weights": (sd.get("trait_weights", {}) as Dictionary).duplicate(true),
			"culture_shares_bp": (sd.get("culture_shares_bp", {}) as Dictionary).duplicate(true),
			"loanwords": lws,
			"dialect_markers": dms,
			"banner_accent_weights_bp": (sd.get("banner_accent_weights_bp", {}) as Dictionary).duplicate(true),
			"drift_history": (sd.get("drift_history", []) as Array).duplicate(true),
		}

	var new_vas: Dictionary = {}
	if not (d.get("vassals") is Array):
		return {"ok": false, "error": "missing_vassals"}
	for vv in (d["vassals"] as Array):
		var vd: Dictionary = vv
		var pvid := RealmRng.from_hex64(vd.get("vassal_id_i64", null))
		var prid := RealmRng.from_hex64(vd.get("realm_id_i64", null))
		var plid := RealmRng.from_hex64(vd.get("liege_id_i64", null))
		var psrid := RealmRng.from_hex64(vd.get("seceded_realm_id_i64", null))
		var od: Dictionary = vd.get("homage_oath", {}) as Dictionary
		var poid := RealmRng.from_hex64(od.get("oath_id_i64", null))
		var post := RealmRng.from_hex64(od.get("sworn_tick_i64", null))
		if not (bool(pvid["ok"]) and bool(prid["ok"]) and bool(plid["ok"]) and bool(psrid["ok"]) and bool(poid["ok"]) and bool(post["ok"])):
			return {"ok": false, "error": "invalid_vassal_hex64"}
		var dv_ids: Array[int] = []
		for ch in (vd.get("direct_vassal_ids_i64", []) as Array):
			var pch := RealmRng.from_hex64(ch)
			if not bool(pch["ok"]):
				return {"ok": false, "error": "invalid_direct_vassal_hex64"}
			dv_ids.append(int(pch["value"]))
		var s_ids: Array[int] = []
		for sh in (vd.get("settlement_ids_i64", []) as Array):
			var psh := RealmRng.from_hex64(sh)
			if not bool(psh["ok"]):
				return {"ok": false, "error": "invalid_vassal_setl_hex64"}
			s_ids.append(int(psh["value"]))
		var vid := int(pvid["value"])
		new_vas[vid] = {
			"vassal_id": vid,
			"name": String(vd.get("name", "")),
			"title": String(vd.get("title", "")),
			"tier": int(vd.get("tier", TIER_REEVE)),
			"realm_id": int(prid["value"]),
			"liege_id": int(plid["value"]),
			"direct_vassal_ids": dv_ids,
			"settlement_ids": s_ids,
			"base_gross_income": int(vd.get("base_gross_income", 0)),
			"treasury": int(vd.get("treasury", 0)),
			"manpower_pool": int(vd.get("manpower_pool", 0)),
			"loyalty": int(vd.get("loyalty", 500)),
			"admin_vassal_cap": int(vd.get("admin_vassal_cap", DEFAULT_ADMIN_VASSAL_CAP)),
			"overextension_bp": int(vd.get("overextension_bp", 0)),
			"rebellious": bool(vd.get("rebellious", false)),
			"seceded": bool(vd.get("seceded", false)),
			"seceded_realm_id": int(psrid["value"]),
			"homage_oath": {
				"oath_id": int(poid["value"]),
				"active": bool(od.get("active", false)),
				"sworn_tick": int(post["value"]),
				"tax_rate_bp": int(od.get("tax_rate_bp", 0)),
				"levy_rate_bp": int(od.get("levy_rate_bp", 0)),
				"broken_reason": String(od.get("broken_reason", "")),
			},
		}

	var new_reb: Array[Dictionary] = []
	for rv in (d.get("rebellion_log", []) as Array):
		var rd: Dictionary = rv
		var pt := RealmRng.from_hex64(rd.get("tick_i64", null))
		var pv := RealmRng.from_hex64(rd.get("vassal_id_i64", null))
		var pl := RealmRng.from_hex64(rd.get("former_liege_id_i64", null))
		var pr := RealmRng.from_hex64(rd.get("seceded_realm_id_i64", null))
		if not (bool(pt["ok"]) and bool(pv["ok"]) and bool(pl["ok"]) and bool(pr["ok"])):
			return {"ok": false, "error": "invalid_rebellion_hex64"}
		new_reb.append({
			"tick": int(pt["value"]),
			"vassal_id": int(pv["value"]),
			"vassal_name": String(rd.get("vassal_name", "")),
			"former_liege_id": int(pl["value"]),
			"former_liege_name": String(rd.get("former_liege_name", "")),
			"seceded_realm_id": int(pr["value"]),
			"reason": String(rd.get("reason", "")),
			"tax_rate_bp": int(rd.get("tax_rate_bp", 0)),
			"liege_overextension_bp": int(rd.get("liege_overextension_bp", 0)),
			"loyalty_at_revolt": int(rd.get("loyalty_at_revolt", 0)),
		})

	var new_tax: Array[Dictionary] = []
	for tv in (d.get("tax_cascade_log", []) as Array):
		var td: Dictionary = tv
		var pc := RealmRng.from_hex64(td.get("crown_id_i64", null))
		var pt := RealmRng.from_hex64(td.get("tick_i64", null))
		if not (bool(pc["ok"]) and bool(pt["ok"])):
			return {"ok": false, "error": "invalid_tax_log_hex64"}
		new_tax.append({
			"crown_id": int(pc["value"]),
			"tick": int(pt["value"]),
			"total_gross": int(td.get("total_gross", 0)),
			"total_retained": int(td.get("total_retained", 0)),
			"crown_net": int(td.get("crown_net", 0)),
		})

	var new_slots: Dictionary = {}
	if not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_slots"}
	for sk in (d["slots"] as Dictionary).keys():
		var sks := String(sk)
		if not sks.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key"}
		var s := sks.to_int()
		if not is_valid_slot(s):
			return {"ok": false, "error": "slot_out_of_range"}
		var sd: Dictionary = (d["slots"] as Dictionary)[sk]
		var psv := RealmRng.from_hex64(sd.get("sworn_vassal_id_i64", null))
		if not bool(psv["ok"]):
			return {"ok": false, "error": "invalid_slot_vassal_hex64"}
		var psetls: Array[int] = []
		for sh in (sd.get("patron_settlements_i64", []) as Array):
			var psh := RealmRng.from_hex64(sh)
			if not bool(psh["ok"]):
				return {"ok": false, "error": "invalid_slot_patron_hex64"}
			psetls.append(int(psh["value"]))
		new_slots[s] = {
			"slot": s,
			"patron_settlements": psetls,
			"sworn_vassal_id": int(psv["value"]),
			"taxes_collected_total": int(sd.get("taxes_collected_total", 0)),
			"levies_mustered_total": int(sd.get("levies_mustered_total", 0)),
			"cultural_edicts_issued": int(sd.get("cultural_edicts_issued", 0)),
		}

	# Atomic commit
	world_seed = int(p_seed["value"])
	current_tick = int(p_tick["value"])
	_next_vassal_serial = maxi(1, int(d.get("next_vassal_serial", 1)))
	_next_oath_serial = maxi(1, int(d.get("next_oath_serial", 1)))
	_next_realm_serial = maxi(1, int(d.get("next_realm_serial", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	settlements = new_setls
	vassals = new_vas
	rebellion_log = new_reb
	tax_cascade_log = new_tax
	_slots = new_slots
	return {"ok": true, "error": ""}

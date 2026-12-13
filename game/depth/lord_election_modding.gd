class_name LordElectionModding
extends RefCounted
## M13 Depth & Breadth — Lord Play, Standing for Election, Free Voxel Building & Sandboxed Mod Loader
## (native in `game/depth/`).
## Features:
##   - Lord Play: tax policy knobs, garrison upkeep, building charters & edicts integrated with
##     live `Chronicle` + `NotablesV2Sim` + `PoliticalActions`.
##   - Standing for Election: player candidacy in municipal/council elections, campaigning,
##     patronage, deterministic elector ballot tally, and cryptographic ballot tampering rejection.
##   - Free Voxel Building: player-owned lots with material inventory consumption, `VOXD` delta export,
##     structural support validation & floating-block collapse guard (0 floaters invariant!).
##   - Sandboxed Mod Pack Loader (`ModManifest`): strict data-only JSON schema validator (0 arbitrary
##     code execution!), dependency DAG topological sort + cycle rejection, and override conflict diagnostics.
## Strictly `slot: int`-keyed (`MULTIPLAYER_READY.md`) with lossless `$i64` persistence via `RealmRng`.

const SCHEMA_FORMAT := "m13_lord_election_modding/1"
const MOD_SCHEMA_VERSION := "realm-mod/1"
const MAX_SLOT := 254
const MAX_CANTILEVER := 4
const GARRISON_DAILY_WAGE := 2.5

const CHARTER_CATALOG := {
	"market_hall": {"label": "Chartered Market Hall", "cost": 120, "daily_rev": 18.0, "prosperity": 0.08, "security": 0.0},
	"shipyard_slip": {"label": "Harbor Shipyard Slipway", "cost": 160, "daily_rev": 22.0, "prosperity": 0.07, "security": 0.02},
	"glassworks": {"label": "Guild Glassworks Furnace", "cost": 140, "daily_rev": 20.0, "prosperity": 0.06, "security": 0.0},
	"dyehouse": {"label": "Culture Dyehouse Vats", "cost": 110, "daily_rev": 15.0, "prosperity": 0.05, "security": 0.0},
	"watchtower": {"label": "Stone Watchtower", "cost": 130, "daily_rev": 0.0, "prosperity": 0.01, "security": 0.16},
	"granary": {"label": "Municipal Stone Granary", "cost": 100, "daily_rev": 8.0, "prosperity": 0.06, "security": 0.04},
}

const MUNICIPAL_EDICTS := {
	"fair_weights": {"label": "Assize of Fair Weights", "unrest_delta": -0.05, "tax_mult": 1.04, "prosperity_delta": 0.04},
	"harbor_watch": {"label": "Harbor Lantern & Watch", "unrest_delta": -0.03, "tax_mult": 0.98, "prosperity_delta": 0.03},
	"timber_quota": {"label": "Forest Timber Conservation", "unrest_delta": 0.04, "tax_mult": 1.02, "prosperity_delta": 0.02},
	"night_lanterns": {"label": "Street Lantern Ordinance", "unrest_delta": -0.04, "tax_mult": 0.97, "prosperity_delta": 0.02},
}

const CAMPAIGN_THEMES := {
	"low_tax": {"label": "Lighten Market Tolls", "traits": {"greedy": 0.65, "kind": 0.55}},
	"trade_charter": {"label": "Expand Guild Charters", "traits": {"ambitious": 0.70, "greedy": 0.50}},
	"strong_watch": {"label": "Fortify the Town Watch", "traits": {"loyal": 0.75, "bold": 0.55}},
	"guild_patronage": {"label": "Patronage for Master Crafts", "traits": {"honest": 0.60, "kind": 0.45}},
	"sanctuary_piety": {"label": "Endow the Stone Sanctuary", "traits": {"pious": 0.85, "loyal": 0.40}},
}

const BUILD_MATERIALS := {
	"stone": {"palette_group": &"stone", "label": "Dressed Stone"},
	"ashlar": {"palette_group": &"ashlar", "label": "Cut Ashlar"},
	"timber": {"palette_group": &"oak", "label": "Oak Timber"},
	"plank": {"palette_group": &"plank", "label": "Sawn Plank"},
	"thatch": {"palette_group": &"thatch", "label": "Roof Thatch"},
	"brick": {"palette_group": &"brick", "label": "Kiln Brick"},
	"plaster": {"palette_group": &"whitewash", "label": "Limewash Plaster"},
	"glass": {"palette_group": &"pane", "label": "Blown Glass Pane"},
	"iron": {"palette_group": &"iron", "label": "Forged Iron"},
	"slate": {"palette_group": &"slate", "label": "Roof Slate"},
	"clay": {"palette_group": &"tile", "label": "Clay Tile"},
}

const ALLOWED_MOD_SCOPES: Array[String] = [
	"crafting", "cultures", "themes", "structures", "policies", "dialogue", "ui_skins", "ships", "mounts",
]

const FORBIDDEN_MOD_KEYS: Array[String] = [
	"script", "scripts", "code", "eval", "gdscript", "exec", "shell", "command", "library", "native_lib", "preload_script", "expression",
]

const FORBIDDEN_MOD_EXTS: Array[String] = [
	".gd", ".cs", ".dll", ".so", ".dylib", ".exe", ".bat", ".ps1", ".sh", ".py", ".pck", ".gdc",
]


## Sandboxed Data-Only Mod Pack Manifest Validator & Load-Order Resolver (ZERO arbitrary code execution!).
class ModManifest extends RefCounted:
	var mod_id: String = ""
	var display_name: String = ""
	var version: String = "1.0.0"
	var author: String = ""
	var schema_version: String = MOD_SCHEMA_VERSION
	var asset_scopes: Array[String] = []
	var dependencies: Array[Dictionary] = []
	var overrides: Dictionary = {}

	static func parse_and_validate(raw_v: Variant) -> Dictionary:
		var raw: Variant = raw_v
		if raw_v is String:
			var parsed := RealmRng.parse_json_safe(String(raw_v))
			if not bool(parsed["ok"]):
				return {"ok": false, "error": "malformed_mod_json:" + String(parsed["error"])}
			raw = parsed["value"]
		if not (raw is Dictionary):
			return {"ok": false, "error": "manifest_must_be_dict"}
		var d: Dictionary = raw

		# 1. Strict sandbox scan: reject ANY executable key or file extension anywhere in the manifest tree!
		var sec_err := _scan_forbidden_exec(d, 0)
		if sec_err != "":
			return {"ok": false, "error": "forbidden_executable_content:" + sec_err}

		# 2. Schema & identity validation
		if String(d.get("schema_version", "")) != MOD_SCHEMA_VERSION:
			return {"ok": false, "error": "unsupported_mod_schema_version"}
		var mid := String(d.get("mod_id", "")).strip_edges()
		if not _is_valid_mod_id(mid):
			return {"ok": false, "error": "invalid_mod_id", "mod_id": mid}
		var ver := String(d.get("version", "")).strip_edges()
		if not _is_valid_semver(ver):
			return {"ok": false, "error": "invalid_semver", "version": ver}
		var name_s := String(d.get("name", mid)).strip_edges()
		var author_s := String(d.get("author", "unknown")).strip_edges()
		if name_s.is_empty() or author_s.is_empty():
			return {"ok": false, "error": "empty_name_or_author"}

		# 3. Asset scopes
		var scopes_v: Variant = d.get("asset_scopes", [])
		if not (scopes_v is Array) or (scopes_v as Array).is_empty():
			return {"ok": false, "error": "asset_scopes_required"}
		var clean_scopes: Array[String] = []
		for sv in (scopes_v as Array):
			var sc := String(sv).strip_edges().to_lower()
			if not (sc in ALLOWED_MOD_SCOPES):
				return {"ok": false, "error": "disallowed_asset_scope", "scope": sc}
			if not (sc in clean_scopes):
				clean_scopes.append(sc)
		clean_scopes.sort()

		# 4. Dependencies
		var deps_v: Variant = d.get("dependencies", [])
		if not (deps_v is Array):
			return {"ok": false, "error": "dependencies_must_be_array"}
		var clean_deps: Array[Dictionary] = []
		var seen_dep: Dictionary = {}
		for dv in (deps_v as Array):
			if not (dv is Dictionary):
				return {"ok": false, "error": "dependency_entry_must_be_dict"}
			var dd: Dictionary = dv
			var dep_id := String(dd.get("mod_id", "")).strip_edges()
			var min_v := String(dd.get("min_version", "0.0.0")).strip_edges()
			if not _is_valid_mod_id(dep_id) or not _is_valid_semver(min_v):
				return {"ok": false, "error": "invalid_dependency_entry", "dep_id": dep_id}
			if dep_id == mid:
				return {"ok": false, "error": "self_dependency_cycle", "mod_id": mid}
			if seen_dep.has(dep_id):
				return {"ok": false, "error": "duplicate_dependency", "dep_id": dep_id}
			seen_dep[dep_id] = true
			clean_deps.append({"mod_id": dep_id, "min_version": min_v})

		# 5. Data-only overrides
		var ov_v: Variant = d.get("overrides", {})
		if not (ov_v is Dictionary):
			return {"ok": false, "error": "overrides_must_be_dict"}
		var clean_ov: Dictionary = {}
		for ok_k in (ov_v as Dictionary):
			var target := String(ok_k).strip_edges()
			if target.is_empty() or target.contains("..") or target.begins_with("/") or target.contains("\\"):
				return {"ok": false, "error": "unsafe_override_target", "target": target}
			var entry_v: Variant = (ov_v as Dictionary)[ok_k]
			if not (entry_v is Dictionary):
				return {"ok": false, "error": "override_entry_must_be_dict", "target": target}
			var ed: Dictionary = entry_v
			var mode := String(ed.get("mode", "merge")).strip_edges().to_lower()
			if not (mode in ["merge", "replace"]):
				return {"ok": false, "error": "invalid_override_mode", "mode": mode}
			if not (ed.get("data", null) is Dictionary):
				return {"ok": false, "error": "override_data_must_be_dict", "target": target}
			clean_ov[target] = {"mode": mode, "data": (ed["data"] as Dictionary).duplicate(true)}

		var m := ModManifest.new()
		m.mod_id = mid
		m.display_name = name_s
		m.version = ver
		m.author = author_s
		m.schema_version = MOD_SCHEMA_VERSION
		m.asset_scopes = clean_scopes
		m.dependencies = clean_deps
		m.overrides = clean_ov
		return {"ok": true, "manifest": m}

	func to_dict() -> Dictionary:
		return {
			"schema_version": schema_version,
			"mod_id": mod_id,
			"name": display_name,
			"version": version,
			"author": author,
			"asset_scopes": asset_scopes.duplicate(),
			"dependencies": dependencies.duplicate(true),
			"overrides": overrides.duplicate(true),
		}

	static func _scan_forbidden_exec(v: Variant, depth: int) -> String:
		if depth > 48:
			return "nesting_limit"
		if v is String or v is StringName:
			var low := String(v).strip_edges().to_lower()
			for ext: String in FORBIDDEN_MOD_EXTS:
				if low.ends_with(ext):
					return "forbidden_extension:%s" % ext
			return ""
		if v is Array:
			for it in (v as Array):
				var e := _scan_forbidden_exec(it, depth + 1)
				if e != "":
					return e
			return ""
		if v is Dictionary:
			for k in (v as Dictionary):
				var kl := String(k).strip_edges().to_lower()
				if kl in FORBIDDEN_MOD_KEYS:
					return "forbidden_key:%s" % kl
				var e := _scan_forbidden_exec((v as Dictionary)[k], depth + 1)
				if e != "":
					return e
		return ""

	static func _is_valid_mod_id(s: String) -> bool:
		if s.length() < 2 or s.length() > 48:
			return false
		var c0 := s.unicode_at(0)
		if c0 < 97 or c0 > 122:
			return false
		for i in s.length():
			var c := s.unicode_at(i)
			var ok := (c >= 97 and c <= 122) or (c >= 48 and c <= 57) or c == 95 or c == 45
			if not ok:
				return false
		return true

	static func _is_valid_semver(s: String) -> bool:
		var parts := s.split(".")
		if parts.size() != 3:
			return false
		for p: String in parts:
			if p.is_empty() or not p.is_valid_int() or p.to_int() < 0:
				return false
		return true

	static func compare_semver(a: String, b: String) -> int:
		var pa := a.split(".")
		var pb := b.split(".")
		for i in 3:
			var ia := pa[i].to_int()
			var ib := pb[i].to_int()
			if ia != ib:
				return -1 if ia < ib else 1
		return 0


var world_seed: int = 1313
var current_tick: int = 1440
var current_day: int = 1

var notables_sim: NotablesV2Sim = null
var political_actions: PoliticalActions = null

var _next_election_id: int = 81001
var _next_seq: int = 1
var _slots: Dictionary = {}      # int slot -> { "slot", "coin", "held_settlements", "build_materials", "owned_lots", "elections_entered" }
var _holdings: Dictionary = {}   # int settlement_id -> lord holding dict
var _elections: Dictionary = {}  # int election_id -> election dict
var _lots: Dictionary = {}       # String lot_id -> free voxel build lot dict
var _active_mods: Dictionary = {} # String mod_id -> manifest dict
var _resolved_mod_plan: Dictionary = {"load_order": [], "conflicts": [], "effective_overrides": {}}


func _init(
	p_seed: int = 1313,
	p_notables: NotablesV2Sim = null,
	p_political: PoliticalActions = null
) -> void:
	world_seed = p_seed
	notables_sim = p_notables
	political_actions = p_political
	register_command_ops()


static func register_command_ops() -> void:
	CommandOps.register(&"m13_lord_tax", CommandOps.Route.SIM, ["settlement_id", "tax_rate"])
	CommandOps.register(&"m13_lord_garrison", CommandOps.Route.SIM, ["settlement_id", "delta_troops"])
	CommandOps.register(&"m13_lord_charter", CommandOps.Route.SIM, ["settlement_id", "charter_id"])
	CommandOps.register(&"m13_lord_edict", CommandOps.Route.SIM, ["settlement_id", "edict_id"])
	CommandOps.register(&"m13_stand_election", CommandOps.Route.SIM, ["election_id", "platform"])
	CommandOps.register(&"m13_campaign_speech", CommandOps.Route.SIM, ["election_id", "theme"])
	CommandOps.register(&"m13_election_patronage", CommandOps.Route.SIM, ["election_id", "elector_id", "coin_gift"])
	CommandOps.register(&"m13_voxel_place", CommandOps.Route.BUBBLE, ["lot_id", "cell", "material"])
	CommandOps.register(&"m13_voxel_remove", CommandOps.Route.BUBBLE, ["lot_id", "cell"])


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func is_valid_finite(v: Variant) -> bool:
	return (v is int or v is float) and not (v is bool) and is_finite(float(v))


static func _parse_slot_key(k: Variant) -> Dictionary:
	if k is int and not (k is bool):
		var iv := int(k)
		return {"ok": iv >= 0 and iv <= MAX_SLOT, "slot": iv}
	if k is String or k is StringName:
		var s := String(k).strip_edges()
		if s.is_valid_int():
			var iv := s.to_int()
			return {"ok": iv >= 0 and iv <= MAX_SLOT, "slot": iv}
	return {"ok": false, "slot": -1}


# ==============================================================================
# SLOT LIFECYCLE
# ==============================================================================

func register_slot(slot: int, opts: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slots.has(slot):
		return {"ok": false, "error": "slot_already_registered"}
	var start_coin := int(opts.get("coin", 300))
	if start_coin < 0:
		return {"ok": false, "error": "invalid_start_coin"}
	_slots[slot] = {
		"slot": slot,
		"name": String(opts.get("name", "Citizen_%d" % slot)),
		"coin": start_coin,
		"held_settlements": [],
		"owned_lots": [],
		"elections_entered": [],
		"build_materials": {
			"stone": 120,
			"ashlar": 80,
			"timber": 120,
			"plank": 120,
			"thatch": 80,
			"brick": 80,
			"plaster": 80,
			"glass": 24,
			"iron": 24,
			"slate": 80,
			"clay": 60,
		},
	}
	return {"ok": true, "slot": slot}


func unregister_slot(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	_slots.erase(slot)
	return {"ok": true}


func has_slot(slot: int) -> bool:
	return _slots.has(slot)


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k in _slots:
		out.append(int(k))
	out.sort()
	return out


func get_slot_state(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	return (_slots[slot] as Dictionary).duplicate(true)


# ==============================================================================
# 1. LORD PLAY (TAXES, GARRISON UPKEEP, BUILDING CHARTERS, EDICTS)
# ==============================================================================

func grant_lordship(
	slot: int,
	realm_id: int,
	settlement_id: int,
	title: String = "Lord of the Borough",
	initial_treasury: float = 350.0
) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not is_valid_finite(initial_treasury) or initial_treasury < 0.0:
		return {"ok": false, "error": "invalid_treasury"}

	var s_name := "Settlement %d" % settlement_id
	var pop := 180
	var pros := 0.55
	var unr := 0.14
	if notables_sim != null and notables_sim.settlements.has(settlement_id):
		var ns: Dictionary = notables_sim.settlements[settlement_id]
		s_name = String(ns.get("name", s_name))
		pop = int(ns.get("population", pop))
		pros = float(ns.get("prosperity", pros))
		unr = float(ns.get("unrest", unr))

	_holdings[settlement_id] = {
		"settlement_id": settlement_id,
		"realm_id": realm_id,
		"owner_slot": slot,
		"title": title,
		"name": s_name,
		"population": pop,
		"treasury": snappedf(initial_treasury, 0.01),
		"tax_rate": 0.12,
		"market_toll": 0.04,
		"hearth_levy": false,
		"garrison_troops": 12,
		"garrison_morale": 85.0,
		"security": 0.55,
		"prosperity": snappedf(pros, 0.001),
		"unrest": snappedf(unr, 0.001),
		"charters": [],
		"edicts": [],
		"days_ruled": 0,
	}
	var held: Array = _slots[slot]["held_settlements"]
	if not (settlement_id in held):
		held.append(settlement_id)
	return {"ok": true, "settlement_id": settlement_id, "holding": get_holding(settlement_id)}


func get_holding(settlement_id: int) -> Dictionary:
	if not _holdings.has(settlement_id):
		return {}
	return (_holdings[settlement_id] as Dictionary).duplicate(true)


func _require_lord(slot: int, settlement_id: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not _holdings.has(settlement_id):
		return {"ok": false, "error": "unknown_holding"}
	var h: Dictionary = _holdings[settlement_id]
	if int(h["owner_slot"]) != slot:
		return {"ok": false, "error": "not_holding_lord"}
	return {"ok": true, "holding": h}


func set_tax_policy(slot: int, settlement_id: int, tax_rate: float, market_toll: float = 0.04, hearth_levy: bool = false) -> Dictionary:
	var chk := _require_lord(slot, settlement_id)
	if not bool(chk["ok"]):
		return chk
	if not is_valid_finite(tax_rate) or tax_rate < 0.0 or tax_rate > 0.45:
		return {"ok": false, "error": "tax_rate_out_of_range"}
	if not is_valid_finite(market_toll) or market_toll < 0.0 or market_toll > 0.25:
		return {"ok": false, "error": "market_toll_out_of_range"}
	var h: Dictionary = chk["holding"]
	h["tax_rate"] = snappedf(tax_rate, 0.001)
	h["market_toll"] = snappedf(market_toll, 0.001)
	h["hearth_levy"] = hearth_levy
	return {
		"ok": true,
		"settlement_id": settlement_id,
		"tax_rate": float(h["tax_rate"]),
		"market_toll": float(h["market_toll"]),
		"hearth_levy": hearth_levy,
		"projected_daily_net": snappedf(_project_daily_net(h), 0.01),
	}


func manage_garrison(slot: int, settlement_id: int, delta_troops: int) -> Dictionary:
	var chk := _require_lord(slot, settlement_id)
	if not bool(chk["ok"]):
		return chk
	var h: Dictionary = chk["holding"]
	var cur := int(h["garrison_troops"])
	var next_t := cur + delta_troops
	if next_t < 0 or next_t > 200:
		return {"ok": false, "error": "garrison_out_of_bounds"}
	if delta_troops > 0:
		var recruit_cost := float(delta_troops) * 8.0
		if float(h["treasury"]) < recruit_cost:
			return {"ok": false, "error": "insufficient_treasury_for_recruits", "need": recruit_cost, "treasury": float(h["treasury"])}
		h["treasury"] = snappedf(float(h["treasury"]) - recruit_cost, 0.01)
	h["garrison_troops"] = next_t
	h["security"] = snappedf(clampf(0.25 + float(next_t) * 0.025, 0.1, 1.0), 0.001)
	return {
		"ok": true,
		"garrison_troops": next_t,
		"daily_upkeep": snappedf(float(next_t) * GARRISON_DAILY_WAGE, 0.01),
		"security": float(h["security"]),
		"treasury": float(h["treasury"]),
	}


func grant_building_charter(slot: int, settlement_id: int, charter_id: String) -> Dictionary:
	var chk := _require_lord(slot, settlement_id)
	if not bool(chk["ok"]):
		return chk
	if not CHARTER_CATALOG.has(charter_id):
		return {"ok": false, "error": "unknown_charter_id", "charter_id": charter_id}
	var h: Dictionary = chk["holding"]
	var active_c: Array = h["charters"]
	if charter_id in active_c:
		return {"ok": false, "error": "charter_already_granted"}
	var crow: Dictionary = CHARTER_CATALOG[charter_id]
	var cost := float(crow["cost"])
	if float(h["treasury"]) < cost:
		return {"ok": false, "error": "insufficient_treasury_for_charter", "cost": cost, "treasury": float(h["treasury"])}
	h["treasury"] = snappedf(float(h["treasury"]) - cost, 0.01)
	active_c.append(charter_id)
	h["prosperity"] = snappedf(clampf(float(h["prosperity"]) + float(crow["prosperity"]), 0.0, 1.0), 0.001)
	h["security"] = snappedf(clampf(float(h["security"]) + float(crow["security"]), 0.0, 1.0), 0.001)
	return {
		"ok": true,
		"charter_id": charter_id,
		"label": String(crow["label"]),
		"treasury": float(h["treasury"]),
		"prosperity": float(h["prosperity"]),
		"charters": active_c.duplicate(),
	}


func issue_lord_edict(slot: int, settlement_id: int, edict_id: String, repeal: bool = false) -> Dictionary:
	var chk := _require_lord(slot, settlement_id)
	if not bool(chk["ok"]):
		return chk
	var h: Dictionary = chk["holding"]
	var edicts: Array = h["edicts"]
	var is_notables_pol := NotablesV2Sim.POLICY_CATALOG.has(edict_id)
	var is_muni_edict := MUNICIPAL_EDICTS.has(edict_id)
	if not is_notables_pol and not is_muni_edict:
		return {"ok": false, "error": "unknown_edict_id", "edict_id": edict_id}

	if repeal:
		if not (edict_id in edicts):
			return {"ok": false, "error": "edict_not_active"}
		edicts.erase(edict_id)
		if is_notables_pol and notables_sim != null and notables_sim.realms.has(int(h["realm_id"])):
			notables_sim.repeal_policy(int(h["realm_id"]), edict_id, 800000 + slot, true)
		return {"ok": true, "repealed": true, "edict_id": edict_id, "active_edicts": edicts.duplicate()}

	if edict_id in edicts:
		return {"ok": false, "error": "edict_already_active"}
	if is_notables_pol and notables_sim != null and notables_sim.realms.has(int(h["realm_id"])):
		var er := notables_sim.enact_policy(int(h["realm_id"]), edict_id, 800000 + slot, true)
		if not bool(er["ok"]):
			return er
	elif is_muni_edict:
		var erow: Dictionary = MUNICIPAL_EDICTS[edict_id]
		h["unrest"] = snappedf(clampf(float(h["unrest"]) + float(erow["unrest_delta"]), 0.0, 1.0), 0.001)
		h["prosperity"] = snappedf(clampf(float(h["prosperity"]) + float(erow["prosperity_delta"]), 0.0, 1.0), 0.001)

	edicts.append(edict_id)
	return {"ok": true, "enacted": true, "edict_id": edict_id, "active_edicts": edicts.duplicate()}


func _project_daily_net(h: Dictionary) -> float:
	var pop := float(int(h["population"]))
	var tax_mult := 1.0
	for eid_v in (h["edicts"] as Array):
		var eid := String(eid_v)
		if MUNICIPAL_EDICTS.has(eid):
			tax_mult *= float((MUNICIPAL_EDICTS[eid] as Dictionary)["tax_mult"])
	var tax_rev := (pop * 0.42 * float(h["tax_rate"]) + pop * 0.30 * float(h["market_toll"]) + (12.0 if bool(h["hearth_levy"]) else 0.0)) * (0.65 + float(h["prosperity"])) * tax_mult
	var charter_rev := 0.0
	for cid_v in (h["charters"] as Array):
		if CHARTER_CATALOG.has(String(cid_v)):
			charter_rev += float((CHARTER_CATALOG[String(cid_v)] as Dictionary)["daily_rev"])
	var upkeep := float(int(h["garrison_troops"])) * GARRISON_DAILY_WAGE
	return tax_rev + charter_rev - upkeep


func tick_lord_day(settlement_id: int) -> Dictionary:
	if not _holdings.has(settlement_id):
		return {"ok": false, "error": "unknown_holding"}
	var h: Dictionary = _holdings[settlement_id]
	var net := snappedf(_project_daily_net(h), 0.01)
	var next_t := float(h["treasury"]) + net
	var underfunded := false
	if next_t < 0.0:
		underfunded = true
		h["treasury"] = 0.0
		h["garrison_morale"] = snappedf(maxf(10.0, float(h["garrison_morale"]) - 14.0), 0.1)
		h["security"] = snappedf(maxf(0.1, float(h["security"]) - 0.08), 0.001)
	else:
		h["treasury"] = snappedf(next_t, 0.01)
		h["garrison_morale"] = snappedf(minf(100.0, float(h["garrison_morale"]) + 3.0), 0.1)

	var unrest_delta := (float(h["tax_rate"]) - 0.14) * 0.25 + (0.04 if bool(h["hearth_levy"]) else 0.0) - (float(h["security"]) - 0.45) * 0.08
	h["unrest"] = snappedf(clampf(float(h["unrest"]) + unrest_delta, 0.0, 1.0), 0.001)
	h["days_ruled"] = int(h["days_ruled"]) + 1
	current_day += 1
	current_tick += 1440

	if notables_sim != null and notables_sim.settlements.has(settlement_id):
		notables_sim.settlements[settlement_id]["unrest"] = float(h["unrest"])

	return {
		"ok": true,
		"settlement_id": settlement_id,
		"daily_net": net,
		"treasury": float(h["treasury"]),
		"underfunded_garrison": underfunded,
		"garrison_morale": float(h["garrison_morale"]),
		"unrest": float(h["unrest"]),
		"days_ruled": int(h["days_ruled"]),
	}


# ==============================================================================
# 2. STANDING FOR ELECTION (CAMPAIGN, PATRONAGE, SIGNED BALLOTS, TAMPER GUARD)
# ==============================================================================

func open_election(realm_id: int, settlement_id: int, seat_title: String = "Council Magistrate", chronicle_obj: Object = null) -> Dictionary:
	var eid := _next_election_id
	_next_election_id += 1
	if chronicle_obj != null and chronicle_obj.has_method("get_tick"):
		current_tick = maxi(current_tick, int(chronicle_obj.call("get_tick")))

	var electors: Array[int] = []
	var npc_candidates: Array[Dictionary] = []

	if notables_sim != null and notables_sim.realms.has(realm_id):
		var n_ids: Array[int] = []
		for nid_v in notables_sim.notables:
			var nid := int(nid_v)
			var n: Dictionary = notables_sim.notables[nid]
			if bool(n.get("alive", true)) and int(n.get("liege", 0)) == realm_id:
				n_ids.append(nid)
		n_ids.sort()
		for nid: int in n_ids:
			if electors.size() < 9:
				electors.append(nid)
		for i in mini(2, n_ids.size()):
			var nc: Dictionary = notables_sim.notables[n_ids[i]]
			npc_candidates.append({
				"candidate_id": int(nc["id"]),
				"name": String(nc["name"]),
				"is_player": false,
				"slot": -1,
				"platform": "strong_watch" if i == 0 else "trade_charter",
				"campaign_bonus": 0.0,
				"patronage_by_elector": {},
			})

	# Ensure at least 5 deterministic synthetic electors & 2 NPC rivals if NotablesV2Sim is sparsely populated
	var syn_id := 780001
	while electors.size() < 5:
		electors.append(syn_id)
		syn_id += 1
	while npc_candidates.size() < 2:
		var cid := 790001 + npc_candidates.size()
		npc_candidates.append({
			"candidate_id": cid,
			"name": "Alderman %s" % ("Bramwell" if npc_candidates.size() == 0 else "Isolde"),
			"is_player": false,
			"slot": -1,
			"platform": "strong_watch" if npc_candidates.size() == 0 else "trade_charter",
			"campaign_bonus": 0.0,
			"patronage_by_elector": {},
		})

	var cands_map := {}
	for c: Dictionary in npc_candidates:
		cands_map[int(c["candidate_id"])] = c

	_elections[eid] = {
		"election_id": eid,
		"realm_id": realm_id,
		"settlement_id": settlement_id,
		"seat_title": seat_title,
		"opened_tick": current_tick,
		"status": "open",  # open | certified
		"electors": electors,
		"candidates": cands_map,
		"ballots": [],
		"vote_tally": {},
		"winner_id": 0,
		"winner_slot": -1,
		"election_seal_sha256": "",
	}
	return {
		"ok": true,
		"election_id": eid,
		"elector_count": electors.size(),
		"candidate_count": cands_map.size(),
	}


func stand_for_election(slot: int, election_id: int, platform: String = "trade_charter", deposit_coin: int = 25) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not _elections.has(election_id):
		return {"ok": false, "error": "unknown_election_id"}
	if not CAMPAIGN_THEMES.has(platform):
		return {"ok": false, "error": "unknown_platform", "platform": platform}
	if deposit_coin < 0:
		return {"ok": false, "error": "negative_deposit"}
	var el: Dictionary = _elections[election_id]
	if String(el["status"]) != "open":
		return {"ok": false, "error": "election_closed"}
	var st: Dictionary = _slots[slot]
	if int(st["coin"]) < deposit_coin:
		return {"ok": false, "error": "insufficient_coin_for_filing"}
	var cand_id := 900000 + slot
	var cands: Dictionary = el["candidates"]
	if cands.has(cand_id):
		return {"ok": false, "error": "already_standing_in_election"}

	st["coin"] = int(st["coin"]) - deposit_coin
	cands[cand_id] = {
		"candidate_id": cand_id,
		"name": String(st["name"]),
		"is_player": true,
		"slot": slot,
		"platform": platform,
		"campaign_bonus": 6.0,
		"patronage_by_elector": {},
	}
	(st["elections_entered"] as Array).append(election_id)
	return {"ok": true, "election_id": election_id, "candidate_id": cand_id, "platform": platform, "coin_left": int(st["coin"])}


func campaign_speech(slot: int, election_id: int, theme: String) -> Dictionary:
	if not _slots.has(slot) or not _elections.has(election_id):
		return {"ok": false, "error": "invalid_slot_or_election"}
	if not CAMPAIGN_THEMES.has(theme):
		return {"ok": false, "error": "unknown_campaign_theme"}
	var el: Dictionary = _elections[election_id]
	if String(el["status"]) != "open":
		return {"ok": false, "error": "election_closed"}
	var cand_id := 900000 + slot
	var cands: Dictionary = el["candidates"]
	if not cands.has(cand_id):
		return {"ok": false, "error": "slot_not_candidate"}
	var cand: Dictionary = cands[cand_id]
	var gain := 12.5 if String(cand["platform"]) == theme else 7.5
	cand["campaign_bonus"] = snappedf(minf(45.0, float(cand["campaign_bonus"]) + gain), 0.1)
	return {"ok": true, "candidate_id": cand_id, "theme": theme, "campaign_bonus": float(cand["campaign_bonus"])}


func grant_patronage(slot: int, election_id: int, elector_id: int, coin_gift: int) -> Dictionary:
	if not _slots.has(slot) or not _elections.has(election_id):
		return {"ok": false, "error": "invalid_slot_or_election"}
	if coin_gift <= 0:
		return {"ok": false, "error": "invalid_patronage_coin"}
	var el: Dictionary = _elections[election_id]
	if String(el["status"]) != "open":
		return {"ok": false, "error": "election_closed"}
	if not (elector_id in (el["electors"] as Array)):
		return {"ok": false, "error": "not_an_elector"}
	var cand_id := 900000 + slot
	var cands: Dictionary = el["candidates"]
	if not cands.has(cand_id):
		return {"ok": false, "error": "slot_not_candidate"}
	var st: Dictionary = _slots[slot]
	if int(st["coin"]) < coin_gift:
		return {"ok": false, "error": "insufficient_coin_for_patronage"}

	st["coin"] = int(st["coin"]) - coin_gift
	var pat_map: Dictionary = (cands[cand_id] as Dictionary)["patronage_by_elector"]
	pat_map[str(elector_id)] = int(pat_map.get(str(elector_id), 0)) + coin_gift

	# Honesty backlash check against real NotablesV2Sim elector traits
	var honesty_backlash := false
	if notables_sim != null and notables_sim.notables.has(elector_id):
		var traits: Array = (notables_sim.notables[elector_id] as Dictionary).get("traits", [])
		if traits.size() > NotablesV2Sim.T_HONEST and int(traits[NotablesV2Sim.T_HONEST]) >= 65:
			honesty_backlash = true

	return {
		"ok": true,
		"elector_id": elector_id,
		"total_patronage": int(pat_map[str(elector_id)]),
		"honesty_backlash": honesty_backlash,
		"coin_left": int(st["coin"]),
	}


func compute_ballot_seal(election_id: int, ballot: Dictionary) -> String:
	return RealmRng.hash_variant({
		"seed": world_seed,
		"election_id": election_id,
		"elector_id": int(ballot.get("elector_id", 0)),
		"candidate_id": int(ballot.get("candidate_id", 0)),
		"score": snappedf(float(ballot.get("score", 0.0)), 0.001),
		"tick": int(ballot.get("tick", 0)),
	})


func tally_election(election_id: int, chronicle_obj: Object = null) -> Dictionary:
	if not _elections.has(election_id):
		return {"ok": false, "error": "unknown_election_id"}
	var el: Dictionary = _elections[election_id]
	if String(el["status"]) != "open":
		return {"ok": false, "error": "election_already_certified"}
	if chronicle_obj != null and chronicle_obj.has_method("get_tick"):
		current_tick = maxi(current_tick, int(chronicle_obj.call("get_tick")))

	var electors: Array = el["electors"]
	var cands: Dictionary = el["candidates"]
	var cand_ids: Array[int] = []
	for k in cands:
		cand_ids.append(int(k))
	cand_ids.sort()

	var ballots: Array = []
	var tally: Dictionary = {}
	var score_sums: Dictionary = {}
	for cid: int in cand_ids:
		tally[str(cid)] = 0
		score_sums[str(cid)] = 0.0

	for eid_v in electors:
		var eid := int(eid_v)
		var best_cid := cand_ids[0]
		var best_score := -999999.0
		var traits: Array = []
		if notables_sim != null and notables_sim.notables.has(eid):
			traits = (notables_sim.notables[eid] as Dictionary).get("traits", [])

		for cid: int in cand_ids:
			var cand: Dictionary = cands[cid]
			var sc := 20.0 + float(cand["campaign_bonus"])
			# Platform alignment against elector's real NotablesV2Sim traits
			var p_info: Dictionary = CAMPAIGN_THEMES.get(String(cand["platform"]), {})
			var t_weights: Dictionary = p_info.get("traits", {})
			for tn: String in t_weights:
				var idx := NotablesV2Sim.TRAIT_NAMES.find(tn)
				if idx >= 0 and idx < traits.size():
					sc += float(int(traits[idx])) * float(t_weights[tn]) * 0.16
			# Patronage gift effect (honest electors penalize bribes!)
			var gift := int((cand["patronage_by_elector"] as Dictionary).get(str(eid), 0))
			if gift > 0:
				var hon := int(traits[NotablesV2Sim.T_HONEST]) if traits.size() > NotablesV2Sim.T_HONEST else 0
				sc += (-minf(18.0, float(gift) * 0.25)) if hon >= 65 else minf(38.0, float(gift) * 0.55)
			sc += RealmRng.draw_bell(world_seed, eid, RealmRng.STREAM_POL_SUCCESSION, election_id * 31 + cid, 4.0, 0)
			score_sums[str(cid)] = snappedf(float(score_sums[str(cid)]) + sc, 0.001)
			if sc > best_score:
				best_score = sc
				best_cid = cid

		var b := {
			"elector_id": eid,
			"candidate_id": best_cid,
			"candidate_name": String((cands[best_cid] as Dictionary)["name"]),
			"score": snappedf(best_score, 0.001),
			"tick": current_tick,
		}
		b["seal_sha256"] = compute_ballot_seal(election_id, b)
		ballots.append(b)
		tally[str(best_cid)] = int(tally[str(best_cid)]) + 1

	var cert := verify_and_certify_ballots(election_id, ballots)
	if not bool(cert["ok"]):
		return cert
	el["ballots"] = ballots
	el["vote_tally"] = tally
	el["status"] = "certified"
	el["winner_id"] = int(cert["winner_id"])
	el["winner_slot"] = int((cands[int(cert["winner_id"])] as Dictionary)["slot"])
	el["election_seal_sha256"] = String(cert["election_seal_sha256"])

	# If a player slot won the election, grant lordship over the settlement automatically!
	var w_slot := int(el["winner_slot"])
	if w_slot >= 0 and _slots.has(w_slot):
		grant_lordship(w_slot, int(el["realm_id"]), int(el["settlement_id"]), String(el["seat_title"]), 350.0)

	return {
		"ok": true,
		"election_id": election_id,
		"winner_id": int(el["winner_id"]),
		"winner_name": String((cands[int(el["winner_id"])] as Dictionary)["name"]),
		"winner_slot": w_slot,
		"vote_tally": tally.duplicate(true),
		"ballots": ballots.duplicate(true),
		"election_seal_sha256": String(el["election_seal_sha256"]),
	}


## Cryptographic & Roll Integrity Verifier — rejects ballot stuffing, forged seals, ineligible electors!
func verify_and_certify_ballots(election_id: int, submitted_ballots: Array) -> Dictionary:
	if not _elections.has(election_id):
		return {"ok": false, "error": "unknown_election_id"}
	var el: Dictionary = _elections[election_id]
	var electors: Array = el["electors"]
	var cands: Dictionary = el["candidates"]
	if submitted_ballots.is_empty():
		return {"ok": false, "error": "empty_ballot_box"}

	var seen_electors := {}
	var tally := {}
	for k in cands:
		tally[int(k)] = 0

	for b_v in submitted_ballots:
		if not (b_v is Dictionary):
			return {"ok": false, "error": "ballot_tampering_detected:non_dict_ballot"}
		var b: Dictionary = b_v
		var eid := int(b.get("elector_id", -1))
		var cid := int(b.get("candidate_id", -1))
		if not (eid in electors):
			return {"ok": false, "error": "ballot_tampering_detected:ineligible_elector", "elector_id": eid}
		if seen_electors.has(eid):
			return {"ok": false, "error": "ballot_tampering_detected:duplicate_ballot_stuffing", "elector_id": eid}
		if not cands.has(cid):
			return {"ok": false, "error": "ballot_tampering_detected:unknown_candidate", "candidate_id": cid}
		var expected_seal := compute_ballot_seal(election_id, b)
		if String(b.get("seal_sha256", "")) != expected_seal:
			return {"ok": false, "error": "ballot_tampering_detected:forged_ballot_seal", "elector_id": eid}
		seen_electors[eid] = true
		tally[cid] = int(tally[cid]) + 1

	var ranked: Array[int] = []
	for cid: int in tally:
		ranked.append(cid)
	ranked.sort_custom(func(a: int, b: int) -> bool:
		var va := int(tally[a])
		var vb := int(tally[b])
		if va != vb:
			return va > vb
		return a < b
	)
	var seal := RealmRng.hash_variant({"election_id": election_id, "ballots": submitted_ballots})
	return {
		"ok": true,
		"winner_id": ranked[0],
		"ballot_count": submitted_ballots.size(),
		"election_seal_sha256": seal,
	}


# ==============================================================================
# 3. FREE VOXEL BUILDING (OWNED LOTS, MATERIAL CONSUMPTION, 0-FLOATER GUARD, VOXD)
# ==============================================================================

func claim_build_lot(slot: int, lot_id: String, size_xyz: Vector3i, ground_y: int = 0) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var lid := lot_id.strip_edges()
	if lid.is_empty() or _lots.has(lid):
		return {"ok": false, "error": "invalid_or_taken_lot_id", "lot_id": lid}
	if size_xyz.x <= 0 or size_xyz.y <= 0 or size_xyz.z <= 0 or size_xyz.x > 64 or size_xyz.y > 64 or size_xyz.z > 64:
		return {"ok": false, "error": "invalid_lot_dimensions"}
	if ground_y < 0 or ground_y >= size_xyz.y:
		return {"ok": false, "error": "invalid_ground_y"}

	_lots[lid] = {
		"lot_id": lid,
		"owner_slot": slot,
		"size_x": size_xyz.x,
		"size_y": size_xyz.y,
		"size_z": size_xyz.z,
		"ground_y": ground_y,
		"voxd": {},  # "x,y,z" -> material string
		"placements": 0,
		"removals": 0,
		"collapses": 0,
	}
	(_slots[slot]["owned_lots"] as Array).append(lid)
	return {"ok": true, "lot_id": lid, "owner_slot": slot}


func grant_build_materials(slot: int, materials: Dictionary) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var inv: Dictionary = _slots[slot]["build_materials"]
	for mk in materials:
		var ms := String(mk)
		if not BUILD_MATERIALS.has(ms):
			return {"ok": false, "error": "unknown_build_material", "material": ms}
		var qty := int(materials[mk])
		if qty < 0:
			return {"ok": false, "error": "negative_material_qty"}
		inv[ms] = int(inv.get(ms, 0)) + qty
	return {"ok": true, "build_materials": inv.duplicate(true)}


static func _cell_key(c: Vector3i) -> String:
	return "%d,%d,%d" % [c.x, c.y, c.z]


static func _parse_cell_key(s: String) -> Vector3i:
	var p := s.split(",")
	if p.size() != 3:
		return Vector3i(-1, -1, -1)
	return Vector3i(p[0].to_int(), p[1].to_int(), p[2].to_int())


func _in_lot(lot: Dictionary, c: Vector3i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.z >= 0 and c.x < int(lot["size_x"]) and c.y < int(lot["size_y"]) and c.z < int(lot["size_z"])


func _has_structural_support(lot: Dictionary, c: Vector3i) -> bool:
	var gy := int(lot["ground_y"])
	if c.y == gy:
		return true
	var voxd: Dictionary = lot["voxd"]
	var dirs := [
		Vector3i(0, -1, 0), Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
		Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0),
	]
	var has_neighbor := false
	for d: Vector3i in dirs:
		if voxd.has(_cell_key(c + d)):
			has_neighbor = true
			break
	if not has_neighbor:
		return false
	# Also enforce cantilever reach limit: horizontal BFS along solid cells to find a grounded column within MAX_CANTILEVER!
	if voxd.has(_cell_key(c + Vector3i(0, -1, 0))):
		return true
	var q: Array = [[c, 0]]
	var seen := {_cell_key(c): true}
	var head := 0
	while head < q.size():
		var item: Array = q[head]
		head += 1
		var cur: Vector3i = item[0]
		var dist: int = int(item[1])
		if cur.y == gy:
			return true
		if cur != c and voxd.has(_cell_key(cur + Vector3i(0, -1, 0))):
			return true
		if dist >= MAX_CANTILEVER:
			continue
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			var nxt := cur + d
			var nk := _cell_key(nxt)
			if voxd.has(nk) and not seen.has(nk):
				seen[nk] = true
				q.append([nxt, dist + 1])
	return false


func place_voxel(slot: int, lot_id: String, cell: Vector3i, material: String) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not _lots.has(lot_id):
		return {"ok": false, "error": "unknown_lot_id"}
	var lot: Dictionary = _lots[lot_id]
	if int(lot["owner_slot"]) != slot:
		return {"ok": false, "error": "not_lot_owner"}
	if not _in_lot(lot, cell):
		return {"ok": false, "error": "cell_out_of_lot_bounds"}
	if not BUILD_MATERIALS.has(material):
		return {"ok": false, "error": "unknown_build_material", "material": material}
	var voxd: Dictionary = lot["voxd"]
	var ck := _cell_key(cell)
	if voxd.has(ck):
		return {"ok": false, "error": "cell_already_occupied"}
	var inv: Dictionary = _slots[slot]["build_materials"]
	if int(inv.get(material, 0)) < 1:
		return {"ok": false, "error": "insufficient_build_material", "material": material}
	if not _has_structural_support(lot, cell):
		return {"ok": false, "error": "unsupported_floating_voxel", "cell": [cell.x, cell.y, cell.z]}

	inv[material] = int(inv[material]) - 1
	voxd[ck] = material
	lot["placements"] = int(lot["placements"]) + 1
	return {
		"ok": true,
		"lot_id": lot_id,
		"cell": [cell.x, cell.y, cell.z],
		"material": material,
		"remaining_material": int(inv[material]),
		"voxel_count": voxd.size(),
	}


func remove_voxel(slot: int, lot_id: String, cell: Vector3i, allow_collapse: bool = true) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not _lots.has(lot_id):
		return {"ok": false, "error": "unknown_lot_id"}
	var lot: Dictionary = _lots[lot_id]
	if int(lot["owner_slot"]) != slot:
		return {"ok": false, "error": "not_lot_owner"}
	var voxd: Dictionary = lot["voxd"]
	var ck := _cell_key(cell)
	if not voxd.has(ck):
		return {"ok": false, "error": "cell_empty"}

	var prev_mat := String(voxd[ck])
	voxd.erase(ck)
	var unsupported := _find_floating_keys(lot)
	if not unsupported.is_empty() and not allow_collapse:
		voxd[ck] = prev_mat
		return {"ok": false, "error": "removal_would_leave_floating_blocks", "floating_count": unsupported.size()}

	var inv: Dictionary = _slots[slot]["build_materials"]
	inv[prev_mat] = int(inv.get(prev_mat, 0)) + 1
	var collapsed_cells: Array = []
	for fk: String in unsupported:
		var c_mat := String(voxd[fk])
		voxd.erase(fk)
		var cc := _parse_cell_key(fk)
		collapsed_cells.append([cc.x, cc.y, cc.z])
		# Salvage 1 material for every 2 collapsed blocks (deterministic collapse loss!)
		if collapsed_cells.size() % 2 == 1:
			inv[c_mat] = int(inv.get(c_mat, 0)) + 1
	if not collapsed_cells.is_empty():
		lot["collapses"] = int(lot["collapses"]) + collapsed_cells.size()
	lot["removals"] = int(lot["removals"]) + 1
	return {
		"ok": true,
		"lot_id": lot_id,
		"removed_material": prev_mat,
		"collapsed_count": collapsed_cells.size(),
		"collapsed_cells": collapsed_cells,
		"voxel_count": voxd.size(),
	}


func _find_floating_keys(lot: Dictionary) -> Array[String]:
	var voxd: Dictionary = lot["voxd"]
	var gy := int(lot["ground_y"])
	var visited := {}
	var q: Array[Vector3i] = []
	for k: String in voxd:
		var c := _parse_cell_key(k)
		if c.y == gy:
			visited[k] = true
			q.append(c)
	var dirs := [
		Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0),
		Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1),
	]
	var head := 0
	while head < q.size():
		var cur := q[head]
		head += 1
		for d: Vector3i in dirs:
			var nxt := cur + d
			var nk := _cell_key(nxt)
			if voxd.has(nk) and not visited.has(nk):
				visited[nk] = true
				q.append(nxt)
	var floating: Array[String] = []
	for k: String in voxd:
		if not visited.has(k):
			floating.append(k)
	floating.sort()
	return floating


func audit_lot_floaters(lot_id: String) -> Dictionary:
	if not _lots.has(lot_id):
		return {"ok": false, "error": "unknown_lot_id"}
	var flt := _find_floating_keys(_lots[lot_id])
	return {"ok": flt.is_empty(), "voxel_count": (_lots[lot_id]["voxd"] as Dictionary).size(), "floating_count": flt.size()}


func export_voxd_deltas() -> Dictionary:
	var out := {}
	var lids := _lots.keys()
	lids.sort()
	for lid: String in lids:
		var l: Dictionary = _lots[lid]
		out[lid] = {
			"owner_slot": int(l["owner_slot"]),
			"size": [int(l["size_x"]), int(l["size_y"]), int(l["size_z"])],
			"ground_y": int(l["ground_y"]),
			"cells": (l["voxd"] as Dictionary).duplicate(true),
		}
	return out


## Realizes a player-built free-voxel lot's `VOXD` deltas directly into a `VoxelVolume` (with deterministic palette shading!).
func apply_lot_to_volume(lot_id: String, vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i) -> Dictionary:
	if not _lots.has(lot_id):
		return {"ok": false, "error": "unknown_lot_id"}
	var lot: Dictionary = _lots[lot_id]
	var voxd: Dictionary = lot["voxd"]
	var vsz := vol.get_size()
	var written := 0
	var keys := voxd.keys()
	keys.sort()
	for k: String in keys:
		var c := _parse_cell_key(k)
		var mat := String(voxd[k])
		var gname: StringName = (BUILD_MATERIALS.get(mat, {"palette_group": &"stone"}) as Dictionary)["palette_group"]
		var ids: Array = pal.groups.get(gname, pal.groups.get(&"stone", [1]))
		var pick := int(ids[posmod(c.x * 7 + c.y * 13 + c.z * 5, ids.size())]) if not ids.is_empty() else 1
		var wp := origin + c
		if wp.x >= 0 and wp.y >= 0 and wp.z >= 0 and wp.x < vsz.x and wp.y < vsz.y and wp.z < vsz.z:
			vol.set_voxel(wp.x, wp.y, wp.z, pick)
			written += 1
	return {"ok": true, "lot_id": lot_id, "voxels_written": written}


# ==============================================================================
# 4. MODDING PACK LOADER (SANDBOXED JSON MANIFEST + DAG LOAD ORDER + CONFLICTS)
# ==============================================================================

func resolve_mod_pack_set(raw_manifests: Array) -> Dictionary:
	var by_id: Dictionary = {}
	var manifest_order: Array[String] = []
	for rm in raw_manifests:
		var pr := ModManifest.parse_and_validate(rm)
		if not bool(pr["ok"]):
			return pr
		var m: ModManifest = pr["manifest"]
		if by_id.has(m.mod_id):
			return {"ok": false, "error": "duplicate_mod_id", "mod_id": m.mod_id}
		by_id[m.mod_id] = m
		manifest_order.append(m.mod_id)
	manifest_order.sort()

	# Validate dependency presence & semver constraints, build adjacency + in-degree
	var in_deg: Dictionary = {}
	var adj: Dictionary = {}
	for mid: String in manifest_order:
		in_deg[mid] = 0
		adj[mid] = []
	for mid: String in manifest_order:
		var m: ModManifest = by_id[mid]
		for dep: Dictionary in m.dependencies:
			var did := String(dep["mod_id"])
			var min_v := String(dep["min_version"])
			if not by_id.has(did):
				return {"ok": false, "error": "missing_dependency", "mod_id": mid, "missing": did}
			var dm: ModManifest = by_id[did]
			if ModManifest.compare_semver(dm.version, min_v) < 0:
				return {"ok": false, "error": "dependency_version_too_low", "mod_id": mid, "dependency": did, "have": dm.version, "need": min_v}
			(adj[did] as Array).append(mid)
			in_deg[mid] = int(in_deg[mid]) + 1

	# Deterministic Kahn topological sort with lexicographic tie-breaking
	var ready: Array[String] = []
	for mid: String in manifest_order:
		if int(in_deg[mid]) == 0:
			ready.append(mid)
	ready.sort()

	var load_order: Array[String] = []
	while not ready.is_empty():
		var cur: String = ready.pop_front()
		load_order.append(cur)
		var nexts: Array = adj[cur]
		nexts.sort()
		for nxt_v in nexts:
			var nxt := String(nxt_v)
			in_deg[nxt] = int(in_deg[nxt]) - 1
			if int(in_deg[nxt]) == 0:
				ready.append(nxt)
				ready.sort()

	if load_order.size() < manifest_order.size():
		var cycle := _extract_dependency_cycle(by_id, manifest_order)
		return {
			"ok": false,
			"error": "dependency_cycle_detected",
			"cycle": cycle,
		}

	# Override conflict diagnostics & effective merged override map
	var target_history: Dictionary = {}  # target -> Array[{mod_id, mode}]
	var effective_overrides: Dictionary = {}
	for mid: String in load_order:
		var m: ModManifest = by_id[mid]
		var tkeys := m.overrides.keys()
		tkeys.sort()
		for tgt: String in tkeys:
			var ov: Dictionary = m.overrides[tgt]
			var mode := String(ov["mode"])
			var data: Dictionary = (ov["data"] as Dictionary).duplicate(true)
			if not target_history.has(tgt):
				target_history[tgt] = []
			(target_history[tgt] as Array).append({"mod_id": mid, "mode": mode})
			if not effective_overrides.has(tgt) or mode == "replace":
				effective_overrides[tgt] = data
			else:
				var merged: Dictionary = (effective_overrides[tgt] as Dictionary).duplicate(true)
				merged.merge(data, true)
				effective_overrides[tgt] = merged

	var conflicts: Array[Dictionary] = []
	var all_tgts := target_history.keys()
	all_tgts.sort()
	for tgt: String in all_tgts:
		var hist: Array = target_history[tgt]
		if hist.size() >= 2:
			var mod_names: Array[String] = []
			var replace_cnt := 0
			for h_v in hist:
				var hd: Dictionary = h_v
				mod_names.append(String(hd["mod_id"]))
				if String(hd["mode"]) == "replace":
					replace_cnt += 1
			conflicts.append({
				"target": tgt,
				"mods": mod_names,
				"winner": mod_names[mod_names.size() - 1],
				"severity": "hard_replace_conflict" if replace_cnt >= 2 else "layered_override",
			})

	# Commit validated active mod set
	_active_mods.clear()
	for mid: String in load_order:
		_active_mods[mid] = (by_id[mid] as ModManifest).to_dict()
	_resolved_mod_plan = {
		"load_order": load_order.duplicate(),
		"conflicts": conflicts.duplicate(true),
		"effective_overrides": effective_overrides.duplicate(true),
	}
	return {
		"ok": true,
		"load_order": load_order,
		"conflict_count": conflicts.size(),
		"conflicts": conflicts,
		"effective_overrides": effective_overrides,
	}


static func _extract_dependency_cycle(by_id: Dictionary, sorted_ids: Array[String]) -> Array[String]:
	var state: Dictionary = {}  # 0=unvisited, 1=visiting, 2=done
	var stack: Array[String] = []
	for start: String in sorted_ids:
		if int(state.get(start, 0)) != 0:
			continue
		var found := _dfs_cycle(start, by_id, state, stack)
		if not found.is_empty():
			return found
	return []


static func _dfs_cycle(cur: String, by_id: Dictionary, state: Dictionary, stack: Array[String]) -> Array[String]:
	state[cur] = 1
	stack.append(cur)
	var m: ModManifest = by_id[cur]
	for dep: Dictionary in m.dependencies:
		var nxt := String(dep["mod_id"])
		var st := int(state.get(nxt, 0))
		if st == 1:
			var idx := stack.find(nxt)
			var cyc: Array[String] = []
			for i in range(idx, stack.size()):
				cyc.append(stack[i])
			cyc.append(nxt)
			return cyc
		elif st == 0:
			var sub := _dfs_cycle(nxt, by_id, state, stack)
			if not sub.is_empty():
				return sub
	stack.pop_back()
	state[cur] = 2
	return []


func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	var err := CommandOps.check_args(cmd.op, cmd.args)
	if err != "":
		return {"ok": false, "error": err}
	var a: Dictionary = cmd.args
	match cmd.op:
		&"m13_lord_tax":
			return set_tax_policy(cmd.slot, int(a["settlement_id"]), float(a["tax_rate"]), float(a.get("market_toll", 0.04)), bool(a.get("hearth_levy", false)))
		&"m13_lord_garrison":
			return manage_garrison(cmd.slot, int(a["settlement_id"]), int(a["delta_troops"]))
		&"m13_lord_charter":
			return grant_building_charter(cmd.slot, int(a["settlement_id"]), String(a["charter_id"]))
		&"m13_lord_edict":
			return issue_lord_edict(cmd.slot, int(a["settlement_id"]), String(a["edict_id"]), bool(a.get("repeal", false)))
		&"m13_stand_election":
			return stand_for_election(cmd.slot, int(a["election_id"]), String(a["platform"]), int(a.get("deposit_coin", 25)))
		&"m13_campaign_speech":
			return campaign_speech(cmd.slot, int(a["election_id"]), String(a["theme"]))
		&"m13_election_patronage":
			return grant_patronage(cmd.slot, int(a["election_id"]), int(a["elector_id"]), int(a["coin_gift"]))
		&"m13_voxel_place":
			var ca: Array = a["cell"] as Array
			return place_voxel(cmd.slot, String(a["lot_id"]), Vector3i(int(ca[0]), int(ca[1]), int(ca[2])), String(a["material"]))
		&"m13_voxel_remove":
			var ca: Array = a["cell"] as Array
			return remove_voxel(cmd.slot, String(a["lot_id"]), Vector3i(int(ca[0]), int(ca[1]), int(ca[2])), bool(a.get("allow_collapse", true)))
		_:
			return {"ok": false, "error": "unsupported_civic_op:%s" % String(cmd.op)}


# ==============================================================================
# DETERMINISTIC HASHING & LOSSLESS $i64 PERSISTENCE
# ==============================================================================

func _serialize_slot(slot: int) -> Dictionary:
	var st: Dictionary = _slots[slot]
	var held_hex: Array[String] = []
	for sid_v in (st["held_settlements"] as Array):
		held_hex.append(RealmRng.to_hex64(int(sid_v)))
	held_hex.sort()
	var el_hex: Array[String] = []
	for eid_v in (st["elections_entered"] as Array):
		el_hex.append(RealmRng.to_hex64(int(eid_v)))
	el_hex.sort()
	var owned_lots: Array = (st["owned_lots"] as Array).duplicate()
	owned_lots.sort()
	return {
		"slot_i64": RealmRng.to_hex64(slot),
		"name": String(st["name"]),
		"coin": int(st["coin"]),
		"held_settlements_i64": held_hex,
		"elections_entered_i64": el_hex,
		"owned_lots": owned_lots,
		"build_materials": (st["build_materials"] as Dictionary).duplicate(true),
	}


func slot_hash(slot: int) -> String:
	if not _slots.has(slot):
		return ""
	var own_lots_ser := {}
	for lid_v in (_slots[slot]["owned_lots"] as Array):
		var lid := String(lid_v)
		if _lots.has(lid):
			own_lots_ser[lid] = (_lots[lid] as Dictionary).duplicate(true)
	var own_holds_ser := {}
	for sid_v in (_slots[slot]["held_settlements"] as Array):
		var sid := int(sid_v)
		if _holdings.has(sid):
			own_holds_ser[str(sid)] = (_holdings[sid] as Dictionary).duplicate(true)
	return RealmRng.hash_variant({
		"slot": _serialize_slot(slot),
		"lots": own_lots_ser,
		"holdings": own_holds_ser,
	})


func state_hash() -> String:
	return RealmRng.hash_variant(to_dict())


func to_dict() -> Dictionary:
	var slots_out := {}
	for s: int in active_slots():
		slots_out[str(s)] = _serialize_slot(s)

	var holds_out := {}
	var hids: Array[int] = []
	for k in _holdings:
		hids.append(int(k))
	hids.sort()
	for hid: int in hids:
		var hd: Dictionary = (_holdings[hid] as Dictionary).duplicate(true)
		hd["settlement_id_i64"] = RealmRng.to_hex64(hid)
		hd["realm_id_i64"] = RealmRng.to_hex64(int(hd["realm_id"]))
		hd["owner_slot_i64"] = RealmRng.to_hex64(int(hd["owner_slot"]))
		holds_out[str(hid)] = hd

	var els_out := {}
	var eids: Array[int] = []
	for k in _elections:
		eids.append(int(k))
	eids.sort()
	for eid: int in eids:
		var ed: Dictionary = (_elections[eid] as Dictionary).duplicate(true)
		var cands_ser := {}
		var cids: Array[int] = []
		for ck in (ed["candidates"] as Dictionary):
			cids.append(int(ck))
		cids.sort()
		for cid: int in cids:
			var cd: Dictionary = ((ed["candidates"] as Dictionary)[cid] as Dictionary).duplicate(true)
			cd["candidate_id_i64"] = RealmRng.to_hex64(cid)
			cands_ser[str(cid)] = cd
		ed["candidates"] = cands_ser
		ed["election_id_i64"] = RealmRng.to_hex64(eid)
		ed["realm_id_i64"] = RealmRng.to_hex64(int(ed["realm_id"]))
		ed["settlement_id_i64"] = RealmRng.to_hex64(int(ed["settlement_id"]))
		ed["opened_tick_i64"] = RealmRng.to_hex64(int(ed["opened_tick"]))
		ed["winner_id_i64"] = RealmRng.to_hex64(int(ed["winner_id"]))
		els_out[str(eid)] = ed

	var lots_out := {}
	var lids := _lots.keys()
	lids.sort()
	for lid: String in lids:
		var ld: Dictionary = (_lots[lid] as Dictionary).duplicate(true)
		ld["owner_slot_i64"] = RealmRng.to_hex64(int(ld["owner_slot"]))
		lots_out[lid] = ld

	return {
		"format": SCHEMA_FORMAT,
		"world_seed_i64": RealmRng.to_hex64(world_seed),
		"current_tick_i64": RealmRng.to_hex64(current_tick),
		"current_day": current_day,
		"next_election_id_i64": RealmRng.to_hex64(_next_election_id),
		"next_seq_i64": RealmRng.to_hex64(_next_seq),
		"slots": slots_out,
		"holdings": holds_out,
		"elections": els_out,
		"lots": lots_out,
		"active_mods": _active_mods.duplicate(true),
		"resolved_mod_plan": _resolved_mod_plan.duplicate(true),
	}


func from_dict(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = snap
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_lord_mod_format"}
	var p_seed := RealmRng.from_hex64(d.get("world_seed_i64", null))
	var p_tick := RealmRng.from_hex64(d.get("current_tick_i64", null))
	var p_neid := RealmRng.from_hex64(d.get("next_election_id_i64", null))
	var p_nseq := RealmRng.from_hex64(d.get("next_seq_i64", null))
	if not (bool(p_seed["ok"]) and bool(p_tick["ok"]) and bool(p_neid["ok"]) and bool(p_nseq["ok"])):
		return {"ok": false, "error": "invalid_lord_mod_hex64"}

	var new_slots := {}
	for k in (d.get("slots", {}) as Dictionary):
		var pk := _parse_slot_key(k)
		if not bool(pk["ok"]):
			return {"ok": false, "error": "invalid_slot_key"}
		var sd: Dictionary = (d["slots"] as Dictionary)[k]
		var slot_i := int(pk["slot"])
		var p_sh := RealmRng.from_hex64(sd.get("slot_i64", null))
		if not bool(p_sh["ok"]) or int(p_sh["value"]) != slot_i:
			return {"ok": false, "error": "slot_hex_mismatch"}
		var held: Array = []
		for hh in (sd.get("held_settlements_i64", []) as Array):
			var ph := RealmRng.from_hex64(hh)
			if not bool(ph["ok"]):
				return {"ok": false, "error": "held_hex_invalid"}
			held.append(int(ph["value"]))
		var ent: Array = []
		for eh in (sd.get("elections_entered_i64", []) as Array):
			var pe := RealmRng.from_hex64(eh)
			if not bool(pe["ok"]):
				return {"ok": false, "error": "entered_hex_invalid"}
			ent.append(int(pe["value"]))
		var mats_out := {}
		for mk in (sd.get("build_materials", {}) as Dictionary):
			mats_out[String(mk)] = int((sd["build_materials"] as Dictionary)[mk])
		new_slots[slot_i] = {
			"slot": slot_i,
			"name": String(sd.get("name", "")),
			"coin": int(sd.get("coin", 0)),
			"held_settlements": held,
			"elections_entered": ent,
			"owned_lots": (sd.get("owned_lots", []) as Array).duplicate(),
			"build_materials": mats_out,
		}

	var new_holds := {}
	for k in (d.get("holdings", {}) as Dictionary):
		var hd: Dictionary = ((d["holdings"] as Dictionary)[k] as Dictionary).duplicate(true)
		var p_sid := RealmRng.from_hex64(hd.get("settlement_id_i64", null))
		var p_rid := RealmRng.from_hex64(hd.get("realm_id_i64", null))
		var p_own := RealmRng.from_hex64(hd.get("owner_slot_i64", null))
		if not (bool(p_sid["ok"]) and bool(p_rid["ok"]) and bool(p_own["ok"])):
			return {"ok": false, "error": "holding_hex_invalid"}
		var sid := int(p_sid["value"])
		hd.erase("settlement_id_i64")
		hd.erase("realm_id_i64")
		hd.erase("owner_slot_i64")
		hd["settlement_id"] = sid
		hd["realm_id"] = int(p_rid["value"])
		hd["owner_slot"] = int(p_own["value"])
		hd["population"] = int(hd.get("population", 100))
		hd["garrison_troops"] = int(hd.get("garrison_troops", 0))
		hd["days_ruled"] = int(hd.get("days_ruled", 0))
		new_holds[sid] = hd

	var new_els := {}
	for k in (d.get("elections", {}) as Dictionary):
		var ed: Dictionary = ((d["elections"] as Dictionary)[k] as Dictionary).duplicate(true)
		var p_eid := RealmRng.from_hex64(ed.get("election_id_i64", null))
		var p_rid := RealmRng.from_hex64(ed.get("realm_id_i64", null))
		var p_sid := RealmRng.from_hex64(ed.get("settlement_id_i64", null))
		var p_ot := RealmRng.from_hex64(ed.get("opened_tick_i64", null))
		var p_wid := RealmRng.from_hex64(ed.get("winner_id_i64", null))
		if not (bool(p_eid["ok"]) and bool(p_rid["ok"]) and bool(p_sid["ok"]) and bool(p_ot["ok"]) and bool(p_wid["ok"])):
			return {"ok": false, "error": "election_hex_invalid"}
		var eid := int(p_eid["value"])
		ed.erase("election_id_i64")
		ed.erase("realm_id_i64")
		ed.erase("settlement_id_i64")
		ed.erase("opened_tick_i64")
		ed.erase("winner_id_i64")
		ed["election_id"] = eid
		ed["realm_id"] = int(p_rid["value"])
		ed["settlement_id"] = int(p_sid["value"])
		ed["opened_tick"] = int(p_ot["value"])
		ed["winner_id"] = int(p_wid["value"])
		ed["winner_slot"] = int(ed.get("winner_slot", -1))
		var elect_arr: Array[int] = []
		for ev in (ed.get("electors", []) as Array):
			elect_arr.append(int(ev))
		ed["electors"] = elect_arr
		var cands_out := {}
		for ck in (ed.get("candidates", {}) as Dictionary):
			var cd: Dictionary = ((ed["candidates"] as Dictionary)[ck] as Dictionary).duplicate(true)
			var p_cid := RealmRng.from_hex64(cd.get("candidate_id_i64", null))
			if not bool(p_cid["ok"]):
				return {"ok": false, "error": "candidate_hex_invalid"}
			var cid := int(p_cid["value"])
			cd.erase("candidate_id_i64")
			cd["candidate_id"] = cid
			cd["slot"] = int(cd.get("slot", -1))
			cands_out[cid] = cd
		ed["candidates"] = cands_out
		new_els[eid] = ed

	var new_lots := {}
	for lid in (d.get("lots", {}) as Dictionary):
		var ld: Dictionary = ((d["lots"] as Dictionary)[lid] as Dictionary).duplicate(true)
		var p_own := RealmRng.from_hex64(ld.get("owner_slot_i64", null))
		if not bool(p_own["ok"]):
			return {"ok": false, "error": "lot_hex_invalid"}
		ld.erase("owner_slot_i64")
		ld["owner_slot"] = int(p_own["value"])
		ld["size_x"] = int(ld.get("size_x", 16))
		ld["size_y"] = int(ld.get("size_y", 16))
		ld["size_z"] = int(ld.get("size_z", 16))
		ld["ground_y"] = int(ld.get("ground_y", 0))
		ld["placements"] = int(ld.get("placements", 0))
		ld["removals"] = int(ld.get("removals", 0))
		ld["collapses"] = int(ld.get("collapses", 0))
		new_lots[String(lid)] = ld

	world_seed = int(p_seed["value"])
	current_tick = int(p_tick["value"])
	current_day = int(d.get("current_day", 1))
	_next_election_id = int(p_neid["value"])
	_next_seq = int(p_nseq["value"])
	_slots = new_slots
	_holdings = new_holds
	_elections = new_els
	_lots = new_lots
	_active_mods = (d.get("active_mods", {}) as Dictionary).duplicate(true)
	_resolved_mod_plan = (d.get("resolved_mod_plan", {"load_order": [], "conflicts": [], "effective_overrides": {}}) as Dictionary).duplicate(true)
	return {"ok": true}

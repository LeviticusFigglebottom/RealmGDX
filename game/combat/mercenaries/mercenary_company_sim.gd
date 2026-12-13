class_name MercenaryCompanySim
extends RefCounted
## Pure Fixed-Point Integer Mercenary Companies, Standing Armies, Banner Regiments &
## Warband Supply Logistics Simulation (`game/combat/mercenaries/`) for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Charter & customize named Free Companies with 100% Rule-of-Tincture `HeraldryGenerator`
##     war banners, 4 unit arms (`pikemen`, `crossbowmen`, `heavy_lancers`, `sappers`),
##     4 veterancy tiers, morale (`0..10000 bp`), and fixed-point daily payroll & ration burn.
##   - Live C++ `Chronicle` war & garrison contract board (`garrison_duty`, `caravan_screen`,
##     `pitched_battle`, `siege_assault`) anchored to real warring Chronicle realms & settlements.
##   - Baggage train logistics (`CaravanRouteSim`), `WeatherClimateSim` winter/blizzard 2x ration
##     burn, `FullNeedsDiseaseSim` `camp_pox` outbreak & field-hospital silverleaf cure coupling,
##     `WarbandBattle` pitched engagements, and `M8EconomySiege` wall-assault synergy.
##   - Negative controls:
##       * Skipping payroll or starving to `0` rations crashes morale -> triggers Mercenary Mutiny /
##         Desertion (`company_mutinied`, voids contract, turns brigand, emits `NoticeFeed` scandal).
##       * Rival turncoat bribery: underpaid/starving companies defect (`turncoat_defected`), while
##         loyal well-paid veterans reject bribes (`loyal_company_refused`).
##   - 5 slot-scoped `CommandOps` (`merc_charter_company`, `merc_sign_contract`,
##     `merc_march_resupply`, `merc_fight_engagement`, `merc_pay_and_collect`) with strict
##     2-player (`slot 0` vs `slot 1`) rival-captain isolation.
##   - Lossless `$i64` persistence (`export_state_dict` / `import_state_dict`) round-tripped through
##     `SaveGame` Format-3 `.rlmsav` binary envelopes (`pack_format3_envelope` / `unpack_format3_envelope`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-mercenary-companies/1"
const SCHEMA_VERSION := 1
const BPS_SCALE := 10000
const TICKS_PER_DAY := 1440

const MUTINY_THRESHOLD_BP := 2500
const MAX_MORALE_BP := 10000
const DEFAULT_START_MORALE_BP := 7800
const RATION_UNIT_PRICE_CP := 4
const MEDICAL_SUPPLY_PACK_CP := 110

const MERC_COMMANDS := [
	[&"merc_charter_company",  CommandOps.Route.SIM, ["company_name", "culture_id"]],
	[&"merc_sign_contract",    CommandOps.Route.SIM, ["company_id", "contract_id"]],
	[&"merc_march_resupply",   CommandOps.Route.SIM, ["company_id", "days"]],
	[&"merc_fight_engagement", CommandOps.Route.SIM, ["company_id", "tactical_order"]],
	[&"merc_pay_and_collect",  CommandOps.Route.SIM, ["company_id", "action"]],
]

const UNIT_ARM_ORDER: Array[String] = [
	"pikemen",
	"crossbowmen",
	"heavy_lancers",
	"sappers",
]

const UNIT_ARM_SPECS := {
	"pikemen": {
		"id": "pikemen",
		"label": "Pike Phalanx",
		"daily_pay_cp": 12,
		"daily_rations": 2,
		"hire_cost_cp": 32,
		"offense_bp": 10200,
		"defense_bp": 13800,
		"siege_bp": 8800,
	},
	"crossbowmen": {
		"id": "crossbowmen",
		"label": "Pavise Crossbowmen",
		"daily_pay_cp": 15,
		"daily_rations": 2,
		"hire_cost_cp": 38,
		"offense_bp": 12400,
		"defense_bp": 11400,
		"siege_bp": 11600,
	},
	"heavy_lancers": {
		"id": "heavy_lancers",
		"label": "Heavy Lancers",
		"daily_pay_cp": 24,
		"daily_rations": 4,
		"hire_cost_cp": 64,
		"offense_bp": 16800,
		"defense_bp": 11800,
		"siege_bp": 6800,
	},
	"sappers": {
		"id": "sappers",
		"label": "Siege Sappers",
		"daily_pay_cp": 18,
		"daily_rations": 2,
		"hire_cost_cp": 46,
		"offense_bp": 9400,
		"defense_bp": 10900,
		"siege_bp": 18800,
	},
}

const VETERANCY_TIERS := [
	{"tier": 0, "id": "green_levies",       "label": "Green Levies",       "min_xp": 0,   "combat_mult_bp": 9400,  "loyalty_bonus_bp": 0},
	{"tier": 1, "id": "blooded_sellswords", "label": "Blooded Sellswords", "min_xp": 100, "combat_mult_bp": 11000, "loyalty_bonus_bp": 1100},
	{"tier": 2, "id": "seasoned_veterans",  "label": "Seasoned Veterans",  "min_xp": 260, "combat_mult_bp": 12600, "loyalty_bonus_bp": 2200},
	{"tier": 3, "id": "iron_banner_elite",  "label": "Iron Banner Elite",  "min_xp": 520, "combat_mult_bp": 14400, "loyalty_bonus_bp": 3400},
]

const CONTRACT_TYPES: Array[String] = [
	"garrison_duty",
	"caravan_screen",
	"pitched_battle",
	"siege_assault",
]

const CONTRACT_SPECS := {
	"garrison_duty": {
		"label": "Frontier Garrison Duty",
		"base_retainer_cp": 520,
		"base_spoils_cp": 240,
		"duration_days": 14,
		"enemy_stance": "skirmish_raiders",
		"enemy_base_strength": 12,
		"xp_reward": 110,
	},
	"caravan_screen": {
		"label": "Baggage Train Screen",
		"base_retainer_cp": 640,
		"base_spoils_cp": 320,
		"duration_days": 10,
		"enemy_stance": "skirmish_raiders",
		"enemy_base_strength": 14,
		"xp_reward": 125,
	},
	"pitched_battle": {
		"label": "Pitched Field Engagement",
		"base_retainer_cp": 880,
		"base_spoils_cp": 680,
		"duration_days": 12,
		"enemy_stance": "shieldwall",
		"enemy_base_strength": 16,
		"xp_reward": 160,
	},
	"siege_assault": {
		"label": "Curtain-Wall Siege Assault",
		"base_retainer_cp": 1050,
		"base_spoils_cp": 920,
		"duration_days": 16,
		"enemy_stance": "braced_spears",
		"enemy_base_strength": 18,
		"xp_reward": 195,
	},
}

const VALID_PAY_ACTIONS: Array[String] = [
	"pay_wages",
	"collect_retainer",
	"collect_spoils",
	"settle_all",
	"skip_payroll",
]

# ---- Authoritative fixed-point simulation state (losslessly serialized via export_state_dict!) ----
var world_seed: int = 1
var current_tick: int = 1440
var campaign_day: int = 1
var chronicle_bound: bool = false
var chronicle_year: int = 1
var chronicle_date: String = "Year 1"

var next_company_seq: int = 1
var next_contract_seq: int = 1
var next_engagement_seq: int = 1
var next_bribe_seq: int = 1
var next_notice_seq: int = 1

var realms: Dictionary = {}              # int realm_id -> Dictionary
var settlements: Dictionary = {}         # int settlement_id -> Dictionary
var slots: Dictionary = {}               # int player_slot -> Dictionary
var companies: Dictionary = {}           # int company_id (> 2^53) -> Dictionary
var contracts: Dictionary = {}           # int contract_id (> 2^53) -> Dictionary

var engagement_log: Array[Dictionary] = []
var mutiny_log: Array[Dictionary] = []
var turncoat_log: Array[Dictionary] = []
var logistics_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# ---- Live optional cross-subsystem references (non-serialized; re-attached at runtime) ----
var notice_feed: NoticeFeed = null
var weather_sim: WeatherClimateSim = null
var disease_sim: FullNeedsDiseaseSim = null
var warband_battle: WarbandBattle = null
var economy_siege: M8EconomySiege = null
var caravan_sim: CaravanRouteSim = null


func _init(p_world_seed: int = 1, p_start_tick: int = 1440) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	@warning_ignore("integer_division")
	campaign_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> void:
	for row: Array in MERC_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_weather: WeatherClimateSim = null,
	p_disease: FullNeedsDiseaseSim = null,
	p_warband: WarbandBattle = null,
	p_economy_siege: M8EconomySiege = null,
	p_caravans: CaravanRouteSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_weather != null:
		weather_sim = p_weather
	if p_disease != null:
		disease_sim = p_disease
		for sl: int in _sorted_int_keys(slots):
			if FullNeedsDiseaseSim.is_valid_slot(sl) and not disease_sim.has_slot(sl):
				disease_sim.register_slot(sl)
	if p_warband != null:
		warband_battle = p_warband
		if notice_feed != null and warband_battle.notice_feed == null:
			warband_battle.attach_notice_feed(notice_feed)
	if p_economy_siege != null:
		economy_siege = p_economy_siege
	if p_caravans != null:
		caravan_sim = p_caravans


# ===================================================================== Integer & ID Helpers

static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in d.keys():
		out.append(String(k))
	out.sort()
	return out


func _alloc_company_id(player_slot: int, company_name: String) -> int:
	var seq := next_company_seq
	next_company_seq += 1
	var mix := RealmRng.draw_u64(world_seed, RealmRng.hash_string(company_name) ^ (player_slot * 104729), RealmRng.STREAM_POL_WAR, seq, current_tick)
	# Bit 58 set (> 2^53) so every Format-3 save genuinely exercises lossless $i64!
	return (1 << 58) | (mix & 0x03FFFFFFFFFFFFFF)


func _alloc_contract_id(employer_id: int, enemy_id: int, ctype: String) -> int:
	var seq := next_contract_seq
	next_contract_seq += 1
	var mix := RealmRng.draw_u64(world_seed, employer_id ^ enemy_id ^ RealmRng.hash_string(ctype), RealmRng.STREAM_POL_WAR, 100 + seq, current_tick)
	return (1 << 57) | (mix & 0x01FFFFFFFFFFFFFF)


func _alloc_engagement_id(company_id: int, contract_id: int) -> int:
	var seq := next_engagement_seq
	next_engagement_seq += 1
	var mix := RealmRng.draw_u64(world_seed, company_id ^ contract_id, RealmRng.STREAM_POL_BATTLE, seq, current_tick)
	return (1 << 56) | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_bribe_id(company_id: int, rival_realm_id: int) -> int:
	var seq := next_bribe_seq
	next_bribe_seq += 1
	var mix := RealmRng.draw_u64(world_seed, company_id ^ rival_realm_id, RealmRng.STREAM_POL_DIPLOMACY, seq, current_tick)
	return (1 << 55) | (mix & 0x007FFFFFFFFFFFFF)


static func veterancy_spec_for_xp(xp: int) -> Dictionary:
	var best: Dictionary = VETERANCY_TIERS[0]
	for row: Dictionary in VETERANCY_TIERS:
		if xp >= int(row["min_xp"]):
			best = row
	return best


static func compute_roster_totals(arms_counts: Dictionary) -> Dictionary:
	var headcount := 0
	var daily_pay_cp := 0
	var daily_rations := 0
	var off_weighted := 0
	var def_weighted := 0
	var siege_weighted := 0
	for arm: String in UNIT_ARM_ORDER:
		var cnt := maxi(0, int(arms_counts.get(arm, 0)))
		var sp: Dictionary = UNIT_ARM_SPECS[arm]
		headcount += cnt
		daily_pay_cp += cnt * int(sp["daily_pay_cp"])
		daily_rations += cnt * int(sp["daily_rations"])
		off_weighted += cnt * int(sp["offense_bp"])
		def_weighted += cnt * int(sp["defense_bp"])
		siege_weighted += cnt * int(sp["siege_bp"])
	@warning_ignore("integer_division")
	var avg_off_bp := (off_weighted / headcount) if headcount > 0 else BPS_SCALE
	@warning_ignore("integer_division")
	var avg_def_bp := (def_weighted / headcount) if headcount > 0 else BPS_SCALE
	@warning_ignore("integer_division")
	var avg_siege_bp := (siege_weighted / headcount) if headcount > 0 else BPS_SCALE
	return {
		"headcount": headcount,
		"daily_pay_cp": daily_pay_cp,
		"daily_rations": daily_rations,
		"avg_offense_bp": avg_off_bp,
		"avg_defense_bp": avg_def_bp,
		"avg_siege_bp": avg_siege_bp,
	}


# ===================================================================== Player Slot Lifecycle (Strict 2P Isolation)

func join_slot(player_slot: int, person_id: int, captain_name: String, start_treasury_cp: int = 3200) -> Dictionary:
	if player_slot < 0 or player_slot >= SaveGame.SHARED_SECTION:
		return {"ok": false, "error": "invalid_player_slot"}
	if start_treasury_cp < 0:
		return {"ok": false, "error": "negative_treasury"}
	var clean := captain_name.strip_edges()
	if clean.is_empty():
		clean = "Captain_%d" % player_slot
	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"captain_name": clean,
		"treasury_cp": start_treasury_cp,
		"company_ids": [],
		"contracts_completed": 0,
		"contracts_voided": 0,
		"battles_won": 0,
		"battles_lost": 0,
		"total_wages_paid_cp": 0,
		"total_retainers_earned_cp": 0,
		"total_spoils_earned_cp": 0,
		"reputation_bp": 5000,
		"infamy_bp": 0,
		"bounty_cp": 0,
		"realm_standing": {},      # str(realm_id) -> int standing (-100..100)
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	if disease_sim != null and FullNeedsDiseaseSim.is_valid_slot(player_slot) and not disease_sim.has_slot(player_slot):
		disease_sim.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot}


func is_slot_active(player_slot: int) -> bool:
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_company(company_id: int) -> Dictionary:
	if not companies.has(company_id):
		return {}
	return (companies[company_id] as Dictionary).duplicate(true)


func get_contract(contract_id: int) -> Dictionary:
	if not contracts.has(contract_id):
		return {}
	return (contracts[contract_id] as Dictionary).duplicate(true)


func list_contracts(status_filter: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cid: int in _sorted_int_keys(contracts):
		var c: Dictionary = contracts[cid]
		if status_filter == "" or String(c["status"]) == status_filter:
			out.append(c.duplicate(true))
	return out


func list_companies_for_slot(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cid: int in _sorted_int_keys(companies):
		var comp: Dictionary = companies[cid]
		if int(comp["owner_slot"]) == player_slot:
			out.append(comp.duplicate(true))
	return out


# ===================================================================== Live C++ Chronicle War & Garrison Contracts

## Syncs live warring realms, settlements & seasonal mercenary contracts directly from a live C++ `Chronicle`.
func sync_from_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_realms") or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "chronicle_unavailable"}

	var raw_realms_v: Variant = chronicle.call(&"get_realms")
	var raw_setls_v: Variant = chronicle.call(&"get_settlements")
	if not (raw_realms_v is Array) or (raw_realms_v as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_realms"}
	if not (raw_setls_v is Array) or (raw_setls_v as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}

	chronicle_bound = true
	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
		@warning_ignore("integer_division")
		campaign_day = maxi(1, current_tick / TICKS_PER_DAY)
	if chronicle.has_method(&"get_year"):
		chronicle_year = int(chronicle.call(&"get_year"))
	if chronicle.has_method(&"get_date"):
		chronicle_date = String(chronicle.call(&"get_date")).strip_edges()

	realms.clear()
	settlements.clear()

	var realm_rows: Array[Dictionary] = []
	for rv in (raw_realms_v as Array):
		if rv is Dictionary and (rv as Dictionary).has("id"):
			realm_rows.append(rv as Dictionary)
	realm_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	for r: Dictionary in realm_rows:
		var rid := int(r["id"])
		var cap_id := int(r.get("capital", 0))
		var cid := "imperial"
		if cap_id != 0 and chronicle.has_method(&"get_site_descriptor"):
			var sd_v: Variant = chronicle.call(&"get_site_descriptor", cap_id)
			if sd_v is Dictionary and (sd_v as Dictionary).has("culture"):
				cid = HeraldryGenerator.culture_id_from_index(int((sd_v as Dictionary)["culture"]), data_dir)
		realms[rid] = {
			"id": rid,
			"name": String(r.get("name", "Realm #%d" % (rid & 0xFFFF))),
			"leader_name": String(r.get("leader_name", "Marshal")),
			"capital": cap_id,
			"wars": int(r.get("wars", 0)),
			"alive": bool(r.get("alive", true)),
			"settlement_count": int(r.get("settlements", 1)),
			"population": maxi(100, int(r.get("population", 400))),
			"culture_id": cid,
		}

	var setl_rows: Array[Dictionary] = []
	for sv in (raw_setls_v as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			setl_rows.append(sv as Dictionary)
	setl_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	for s: Dictionary in setl_rows:
		var sid := int(s["id"])
		settlements[sid] = {
			"id": sid,
			"name": String(s.get("name", "Keep #%d" % (sid & 0xFFFF))),
			"owner_realm": int(s.get("owner", 0)),
			"tier": clampi(int(s.get("tier", 1)), 0, 4),
			"population": maxi(60, int(s.get("population", 150))),
			"besieged": bool(s.get("besieged", false)),
			"x_vox": int(s.get("x", 0)),
			"z_vox": int(s.get("z", 0)),
		}

	var gen_res := _generate_seasonal_contracts()
	return {
		"ok": true,
		"chronicle_bound": true,
		"realm_count": realms.size(),
		"settlement_count": settlements.size(),
		"contracts_generated": int(gen_res["generated"]),
		"chronicle_year": chronicle_year,
		"chronicle_date": chronicle_date,
	}


func _generate_seasonal_contracts() -> Dictionary:
	var rids := _sorted_int_keys(realms)
	var sids := _sorted_int_keys(settlements)
	if rids.is_empty() or sids.is_empty():
		return {"ok": false, "generated": 0}

	# Prefer alive realms with active wars first (deterministic tie-break by id)
	var active_rids: Array[int] = []
	for rid: int in rids:
		if bool((realms[rid] as Dictionary).get("alive", true)):
			active_rids.append(rid)
	if active_rids.is_empty():
		active_rids = rids.duplicate()
	active_rids.sort_custom(func(a: int, b: int) -> bool:
		var wa := int((realms[a] as Dictionary).get("wars", 0))
		var wb := int((realms[b] as Dictionary).get("wars", 0))
		if wa != wb:
			return wa > wb
		return a < b
	)

	var generated := 0
	# Generate 2 full seasonal boards (8 contracts covering all 4 types across rival Chronicle realms!)
	for board_idx in 2:
		for ti in CONTRACT_TYPES.size():
			var ctype: String = CONTRACT_TYPES[ti]
			var cspec: Dictionary = CONTRACT_SPECS[ctype]
			var emp_rid := active_rids[(board_idx * 2 + ti) % active_rids.size()]
			var ene_rid := active_rids[(board_idx * 2 + ti + 1) % active_rids.size()]
			if ene_rid == emp_rid and active_rids.size() >= 2:
				ene_rid = active_rids[0 if emp_rid != active_rids[0] else 1]
			var emp_r: Dictionary = realms[emp_rid]
			var ene_r: Dictionary = realms[ene_rid]

			# Anchor to an authentic Chronicle settlement belonging to enemy (for siege/battle) or employer (for garrison/screen)
			var target_sid := sids[(board_idx * 3 + ti) % sids.size()]
			var want_owner := ene_rid if (ctype == "siege_assault" or ctype == "pitched_battle") else emp_rid
			for sid: int in sids:
				if int((settlements[sid] as Dictionary)["owner_realm"]) == want_owner:
					target_sid = sid
					break
			var tsetl: Dictionary = settlements[target_sid]

			var cid := _alloc_contract_id(emp_rid, ene_rid, "%s:%d" % [ctype, board_idx])
			var war_bonus_pct := 20 if int(emp_r.get("wars", 0)) > 0 else 0
			var jitter_pct := RealmRng.draw_int_range(world_seed, cid, RealmRng.STREAM_POL_WAR, 11 + ti, board_idx, -6, 14)
			@warning_ignore("integer_division")
			var retainer_cp := (int(cspec["base_retainer_cp"]) * (100 + war_bonus_pct + jitter_pct)) / 100
			@warning_ignore("integer_division")
			var spoils_cp := (int(cspec["base_spoils_cp"]) * (100 + war_bonus_pct + jitter_pct)) / 100

			contracts[cid] = {
				"contract_id": cid,
				"contract_type": ctype,
				"label": String(cspec["label"]),
				"employer_realm_id": emp_rid,
				"employer_realm_name": String(emp_r["name"]),
				"employer_leader": String(emp_r["leader_name"]),
				"enemy_realm_id": ene_rid,
				"enemy_realm_name": String(ene_r["name"]),
				"target_settlement_id": target_sid,
				"target_settlement_name": String(tsetl["name"]),
				"chronicle_wars_active": int(emp_r.get("wars", 0)),
				"retainer_cp": retainer_cp,
				"victory_spoils_cp": spoils_cp,
				"duration_days": int(cspec["duration_days"]),
				"days_served": 0,
				"enemy_stance": String(cspec["enemy_stance"]),
				"enemy_base_strength": int(cspec["enemy_base_strength"]),
				"xp_reward": int(cspec["xp_reward"]),
				"status": "open",
				"assigned_company_id": 0,
				"assigned_slot": -1,
				"retainer_collected": false,
				"spoils_collected": false,
				"battle_won": false,
				"signed_day": 0,
			}
			generated += 1
	return {"ok": true, "generated": generated}


# ===================================================================== Unified Slot-Scoped CommandOps Dispatcher

func submit_command(player_slot: int, op: StringName, args: Dictionary) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var res: Dictionary
	match op:
		&"merc_charter_company":
			res = charter_company(player_slot, args)
		&"merc_sign_contract":
			res = sign_contract(player_slot, int(args["company_id"]), int(args["contract_id"]))
		&"merc_march_resupply":
			res = march_and_resupply(player_slot, int(args["company_id"]), int(args["days"]), args)
		&"merc_fight_engagement":
			res = fight_engagement(player_slot, int(args["company_id"]), String(args["tactical_order"]), args)
		&"merc_pay_and_collect":
			res = pay_and_collect(player_slot, int(args["company_id"]), String(args["action"]), args)
		_:
			res = {"ok": false, "error": "unsupported_merc_op:%s" % String(op)}

	if bool(res.get("ok", false)):
		var sl: Dictionary = slots[player_slot]
		sl["command_seq"] = int(sl["command_seq"]) + 1
		command_history.append({
			"op": String(op),
			"player_slot": player_slot,
			"tick": current_tick,
			"day": campaign_day,
			"seq": int(sl["command_seq"]),
			"company_id": int(res.get("company_id", args.get("company_id", 0))),
		})
	return res


# ===================================================================== 1. merc_charter_company

func charter_company(player_slot: int, args: Dictionary) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var cname := String(args.get("company_name", "")).strip_edges()
	if cname == "":
		return {"ok": false, "error": "empty_company_name"}
	var cid_cult := String(args.get("culture_id", "imperial")).strip_edges().to_lower()
	if cid_cult == "":
		cid_cult = "imperial"

	var arms_counts := {
		"pikemen": clampi(int(args.get("pikemen", 12)), 0, 120),
		"crossbowmen": clampi(int(args.get("crossbowmen", 8)), 0, 120),
		"heavy_lancers": clampi(int(args.get("heavy_lancers", 4)), 0, 80),
		"sappers": clampi(int(args.get("sappers", 4)), 0, 60),
	}
	var totals := compute_roster_totals(arms_counts)
	if int(totals["headcount"]) < 6:
		return {"ok": false, "error": "company_too_small_min_6"}

	# Charter muster cost: modest mustering fee + starting 7-day ration pack (or custom initial_rations_days)
	var init_rat_days := clampi(int(args.get("initial_ration_days", 7)), 0, 30)
	var init_rations := int(totals["daily_rations"]) * init_rat_days
	var muster_cost := 220 + int(totals["headcount"]) * 12 + init_rations * (RATION_UNIT_PRICE_CP / 2)
	var sl: Dictionary = slots[player_slot]
	if int(sl["treasury_cp"]) < muster_cost:
		return {"ok": false, "error": "insufficient_treasury_for_charter", "needed_cp": muster_cost, "have_cp": int(sl["treasury_cp"])}

	var comp_id := _alloc_company_id(player_slot, cname)
	var arms_opts: Dictionary = (args.get("arms_options", {}) as Dictionary).duplicate(true) if args.get("arms_options") is Dictionary else {}
	arms_opts["entity_kind"] = "free_company"
	arms_opts["entity_name"] = cname
	var banner_arms := HeraldryGenerator.generate_arms(world_seed, comp_id, cid_cult, arms_opts)
	var rot_val := HeraldryGenerator.validate_arms(banner_arms)
	if not bool(rot_val["rule_of_tincture_ok"]):
		return {"ok": false, "error": "heraldry_rule_of_tincture_failed"}

	sl["treasury_cp"] = int(sl["treasury_cp"]) - muster_cost
	(sl["company_ids"] as Array).append(comp_id)

	var motto := String(args.get("motto", "Steel & Coin Hold the Line")).strip_edges()
	var comp := {
		"company_id": comp_id,
		"owner_slot": player_slot,
		"captain_name": String(sl["captain_name"]),
		"name": cname,
		"motto": motto,
		"culture_id": cid_cult,
		"status": "active",
		"allegiance": "free_company",
		"company_mutinied": false,
		"deserted": false,
		"arms": banner_arms,
		"blazon": String(banner_arms["blazon"]),
		"arms_hash": String(banner_arms["arms_hash"]),
		"rule_of_tincture_ok": true,
		"roster": arms_counts,
		"headcount": int(totals["headcount"]),
		"daily_payroll_cp": int(totals["daily_pay_cp"]),
		"daily_rations": int(totals["daily_rations"]),
		"veterancy_xp": 0,
		"veterancy_tier": 0,
		"veterancy_id": "green_levies",
		"veterancy_label": "Green Levies",
		"morale_bp": DEFAULT_START_MORALE_BP,
		"rations_units": init_rations,
		"unpaid_wages_cp": 0,
		"missed_pay_cycles": 0,
		"starvation_days": 0,
		"camp_pox_active": false,
		"camp_pox_cases": 0,
		"medical_tended": false,
		"active_contract_id": 0,
		"employer_realm_id": 0,
		"employer_realm_name": "",
		"pending_retainer_cp": 0,
		"pending_spoils_cp": 0,
		"battles_won": 0,
		"battles_lost": 0,
		"total_casualties": 0,
		"bribes_refused": 0,
		"turncoat_defections": 0,
		"last_supply_convoy_id": 0,
		"chartered_day": campaign_day,
		"morale_history": [
			{
				"day": campaign_day,
				"morale_bp": DEFAULT_START_MORALE_BP,
				"rations_units": init_rations,
				"unpaid_wages_cp": 0,
				"weather": "clear",
				"season": "Spring",
				"camp_pox_cases": 0,
				"headcount": int(totals["headcount"]),
				"status": "active",
				"note": "Chartered",
			}
		],
	}
	companies[comp_id] = comp

	if notice_feed != null and notice_feed.has_slot(player_slot):
		var home_sid := _first_settlement_id()
		var msg := "Free Company chartered: %s (%d soldiers, arms: %s)." % [cname, int(totals["headcount"]), String(banner_arms["blazon"])]
		notice_feed.push_event(player_slot, "ArmyRaised", _make_notice_ctx(player_slot, home_sid, 0.78, msg, true))
		notice_feed.push_deed(player_slot, "Recruit", _make_notice_ctx(player_slot, home_sid, 0.72, msg, true))

	return {
		"ok": true,
		"company_id": comp_id,
		"muster_cost_cp": muster_cost,
		"remaining_treasury_cp": int(sl["treasury_cp"]),
		"blazon": String(banner_arms["blazon"]),
		"rule_of_tincture_ok": true,
		"company": comp.duplicate(true),
	}


# ===================================================================== 2. merc_sign_contract

func sign_contract(player_slot: int, company_id: int, contract_id: int) -> Dictionary:
	var chk := _verify_company_control(player_slot, company_id, true)
	if not bool(chk["ok"]):
		return chk
	if not contracts.has(contract_id):
		return {"ok": false, "error": "unknown_contract_id"}

	var comp: Dictionary = companies[company_id]
	var con: Dictionary = contracts[contract_id]
	if String(con["status"]) != "open":
		return {"ok": false, "error": "contract_not_open", "status": String(con["status"])}
	if int(comp["active_contract_id"]) != 0:
		return {"ok": false, "error": "company_already_under_contract"}

	con["status"] = "active"
	con["assigned_company_id"] = company_id
	con["assigned_slot"] = player_slot
	con["signed_day"] = campaign_day

	comp["active_contract_id"] = contract_id
	comp["employer_realm_id"] = int(con["employer_realm_id"])
	comp["employer_realm_name"] = String(con["employer_realm_name"])
	# Sign-on retainer half-advance credited directly to pending retainer (collected via merc_pay_and_collect!)
	@warning_ignore("integer_division")
	var advance_retainer := int(con["retainer_cp"]) / 2
	comp["pending_retainer_cp"] = int(comp["pending_retainer_cp"]) + advance_retainer
	comp["morale_bp"] = clampi(int(comp["morale_bp"]) + 250, 0, MAX_MORALE_BP)

	if notice_feed != null and notice_feed.has_slot(player_slot):
		var msg := "%s signed %s contract with %s against %s (%dcp retainer)." % [
			String(comp["name"]), String(con["label"]),
			String(con["employer_realm_name"]), String(con["enemy_realm_name"]), int(con["retainer_cp"])
		]
		notice_feed.push_event(player_slot, "WarDeclared", _make_notice_ctx(player_slot, int(con["target_settlement_id"]), 0.80, msg, true))

	return {
		"ok": true,
		"company_id": company_id,
		"contract_id": contract_id,
		"contract_type": String(con["contract_type"]),
		"employer_realm_name": String(con["employer_realm_name"]),
		"enemy_realm_name": String(con["enemy_realm_name"]),
		"advance_retainer_cp": advance_retainer,
		"retainer_cp": int(con["retainer_cp"]),
		"victory_spoils_cp": int(con["victory_spoils_cp"]),
	}


# ===================================================================== 3. merc_march_resupply (Logistics, Weather, Camp Pox & Mutiny)

func march_and_resupply(player_slot: int, company_id: int, days: int, args: Dictionary = {}) -> Dictionary:
	var chk := _verify_company_control(player_slot, company_id, true)
	if not bool(chk["ok"]):
		return chk
	if days < 1 or days > 60:
		return {"ok": false, "error": "days_out_of_range"}

	var comp: Dictionary = companies[company_id]
	var sl: Dictionary = slots[player_slot]

	# 1. Optional ration resupply purchase & baggage-train caravan dispatch
	var buy_rations := maxi(0, int(args.get("buy_rations", 0)))
	var ration_cost_cp := buy_rations * RATION_UNIT_PRICE_CP
	var buy_medical := bool(args.get("medical_supplies", false))
	var med_cost_cp := MEDICAL_SUPPLY_PACK_CP if buy_medical else 0
	var total_supply_cost := ration_cost_cp + med_cost_cp
	if total_supply_cost > int(sl["treasury_cp"]):
		return {"ok": false, "error": "insufficient_treasury_for_supplies", "needed_cp": total_supply_cost, "have_cp": int(sl["treasury_cp"])}

	if total_supply_cost > 0:
		sl["treasury_cp"] = int(sl["treasury_cp"]) - total_supply_cost
		comp["rations_units"] = int(comp["rations_units"]) + buy_rations
		if buy_medical:
			comp["medical_tended"] = true
			if bool(comp["camp_pox_active"]):
				comp["camp_pox_active"] = false
				comp["camp_pox_cases"] = 0
				comp["morale_bp"] = clampi(int(comp["morale_bp"]) + 450, 0, MAX_MORALE_BP)
				if disease_sim != null and disease_sim.has_slot(player_slot):
					var dst := disease_sim.state_of(player_slot)
					if (dst.get("diseases", {}) as Dictionary).has("camp_pox"):
						disease_sim.apply_remedy(player_slot, "silverleaf_draught", "camp_pox", current_tick, _company_settlement_id(comp))

	# Optional live CaravanRouteSim baggage-train supply convoy dispatch!
	var supply_convoy_id := 0
	if buy_rations > 0 and caravan_sim != null and caravan_sim.settlements.size() >= 2:
		var csids := CaravanRouteSim._sorted_int_keys(caravan_sim.settlements)
		var d_res := caravan_sim.dispatch_caravan(csids[0], csids[1], "covered_trade_wagon", ["grain", "salt"], 18)
		if bool(d_res.get("ok", false)):
			supply_convoy_id = int(d_res["caravan_id"])
			comp["last_supply_convoy_id"] = supply_convoy_id

	# 2. Resolve live WeatherClimateSim state (or explicit campaign weather/season arguments)
	var w_state := String(args.get("weather_state", "")).strip_edges().to_lower()
	var w_season := String(args.get("season", "")).strip_edges()
	var w_temp_dc := 140
	if weather_sim != null:
		var snap := weather_sim.get_snapshot()
		if w_state == "":
			w_state = String(snap.get("weather_state", "clear"))
		if w_season == "":
			w_season = String(snap.get("season", "Spring"))
		w_temp_dc = int(snap.get("ambient_temp_dc", 140))
	else:
		if w_state == "":
			w_state = "clear"
		if w_season == "":
			w_season = "Spring"
		if w_state == "blizzard":
			w_temp_dc = -140
		elif w_state == "snow" or w_season == "Winter":
			w_temp_dc = -40

	# Weather ration multiplier (fixed-point integer basis points):
	# Blizzard OR Winter strictly DOUBLES daily ration burn (20000 bp = 2.0x)!
	var is_winter_or_blizzard := (w_state == "blizzard") or (w_season == "Winter")
	var ration_mult_bp := 20000 if is_winter_or_blizzard else (15000 if (w_state == "snow" or w_state == "storm") else 10000)

	var pay_wages := bool(args.get("pay_wages", true))
	var total_rations_consumed := 0
	var total_wages_paid := 0
	var total_attrition := 0
	var camp_pox_triggered := false
	var mutiny_triggered := false
	var target_sid := _company_settlement_id(comp)

	for d_idx in days:
		if bool(comp["company_mutinied"]):
			break
		campaign_day += 1
		current_tick += TICKS_PER_DAY
		if weather_sim != null and bool(args.get("step_weather_sim", false)):
			weather_sim.step_day(1)

		var totals := compute_roster_totals(comp["roster"] as Dictionary)
		comp["headcount"] = int(totals["headcount"])
		comp["daily_payroll_cp"] = int(totals["daily_pay_cp"])
		comp["daily_rations"] = int(totals["daily_rations"])

		# A. Daily ration burn (doubled in Winter / Blizzard!)
		@warning_ignore("integer_division")
		var day_burn := maxi(1, (int(comp["daily_rations"]) * ration_mult_bp) / BPS_SCALE)
		var avail_rat := int(comp["rations_units"])
		if avail_rat >= day_burn:
			comp["rations_units"] = avail_rat - day_burn
			total_rations_consumed += day_burn
			if int(comp["starvation_days"]) > 0:
				comp["starvation_days"] = maxi(0, int(comp["starvation_days"]) - 1)
			comp["morale_bp"] = clampi(int(comp["morale_bp"]) + 120, 0, MAX_MORALE_BP)
		else:
			total_rations_consumed += avail_rat
			comp["rations_units"] = 0
			comp["starvation_days"] = int(comp["starvation_days"]) + 1
			var starve_drop := 1800 if is_winter_or_blizzard else 1400
			comp["morale_bp"] = clampi(int(comp["morale_bp"]) - starve_drop, 0, MAX_MORALE_BP)
			# Starvation attrition loss
			var lost_s := _inflict_casualties(comp, 1 + (1 if is_winter_or_blizzard else 0))
			total_attrition += lost_s

		# B. Winter / Blizzard `camp_pox` risk (prevented by field-hospital medical supplies + rations!)
		var sappers_cnt := int((comp["roster"] as Dictionary).get("sappers", 0))
		var exposed_winter := is_winter_or_blizzard and (not bool(comp["medical_tended"])) and (int(comp["rations_units"]) == 0 or d_idx >= 1)
		if exposed_winter:
			var pox_risk_bp := 4800 + (3200 if int(comp["rations_units"]) == 0 else 0) - mini(1200, sappers_cnt * 150)
			var roll_bp := RealmRng.draw_int_range(world_seed, company_id, RealmRng.STREAM_PLR_DISEASE, campaign_day, d_idx, 0, BPS_SCALE - 1)
			if int(comp["rations_units"]) == 0 or roll_bp < pox_risk_bp:
				comp["camp_pox_active"] = true
				comp["camp_pox_cases"] = int(comp["camp_pox_cases"]) + maxi(1, int(comp["headcount"]) / 10)
				camp_pox_triggered = true
				comp["morale_bp"] = clampi(int(comp["morale_bp"]) - 850, 0, MAX_MORALE_BP)
				total_attrition += _inflict_casualties(comp, 1)
				if disease_sim != null and disease_sim.has_slot(player_slot):
					disease_sim.expose_slot(player_slot, "camp_pox", 1.0, current_tick, target_sid)
		elif bool(comp["medical_tended"]) and is_winter_or_blizzard:
			# Well-supplied field hospital keeps winter morale steady & wards off camp_pox!
			comp["morale_bp"] = clampi(int(comp["morale_bp"]) + 80, 0, MAX_MORALE_BP)

		# C. Daily Payroll Settlement vs Missed Payroll
		var wage_due := int(comp["daily_payroll_cp"])
		if pay_wages and int(sl["treasury_cp"]) >= wage_due:
			sl["treasury_cp"] = int(sl["treasury_cp"]) - wage_due
			sl["total_wages_paid_cp"] = int(sl["total_wages_paid_cp"]) + wage_due
			total_wages_paid += wage_due
			comp["morale_bp"] = clampi(int(comp["morale_bp"]) + 100, 0, MAX_MORALE_BP)
		else:
			comp["unpaid_wages_cp"] = int(comp["unpaid_wages_cp"]) + wage_due
			comp["missed_pay_cycles"] = int(comp["missed_pay_cycles"]) + 1
			comp["morale_bp"] = clampi(int(comp["morale_bp"]) - 1250, 0, MAX_MORALE_BP)

		# D. Contract service progress
		var act_cid := int(comp["active_contract_id"])
		if act_cid != 0 and contracts.has(act_cid):
			var con: Dictionary = contracts[act_cid]
			if String(con["status"]) == "active":
				con["days_served"] = int(con["days_served"]) + 1

		# E. Mutiny / Desertion Evaluation!
		var note := "Winter Resupply" if (is_winter_or_blizzard and buy_rations > 0) else ("Winter March" if is_winter_or_blizzard else "Campaign March")
		if int(comp["rations_units"]) == 0:
			note = "Starvation & Pox" if bool(comp["camp_pox_active"]) else "Starvation"
		if int(comp["morale_bp"]) <= MUTINY_THRESHOLD_BP and (int(comp["unpaid_wages_cp"]) > 0 or int(comp["starvation_days"]) > 0):
			_trigger_mutiny(comp, sl, "unpaid_and_starving" if (int(comp["unpaid_wages_cp"]) > 0 and int(comp["starvation_days"]) > 0) else ("starvation" if int(comp["starvation_days"]) > 0 else "unpaid_wages"))
			mutiny_triggered = true
			note = "MUTINY!"

		_record_morale_point(comp, w_state, w_season, note)

	# Surface camp_pox warning if contracted
	if camp_pox_triggered and notice_feed != null and notice_feed.has_slot(player_slot):
		var pmsg := "Camp Pox outbreak in %s during %s (%d cases, %d rations left)!" % [
			String(comp["name"]), w_state, int(comp["camp_pox_cases"]), int(comp["rations_units"])
		]
		notice_feed.push_event(player_slot, "Plague", _make_notice_ctx(player_slot, target_sid, 0.86, pmsg, true))

	var log_row := {
		"company_id": company_id,
		"player_slot": player_slot,
		"days": days,
		"weather_state": w_state,
		"season": w_season,
		"ambient_temp_dc": w_temp_dc,
		"ration_mult_bp": ration_mult_bp,
		"rations_bought": buy_rations,
		"rations_consumed": total_rations_consumed,
		"rations_remaining": int(comp["rations_units"]),
		"medical_supplies": buy_medical,
		"wages_paid_cp": total_wages_paid,
		"unpaid_wages_cp": int(comp["unpaid_wages_cp"]),
		"camp_pox_active": bool(comp["camp_pox_active"]),
		"camp_pox_cases": int(comp["camp_pox_cases"]),
		"attrition_casualties": total_attrition,
		"morale_bp": int(comp["morale_bp"]),
		"mutiny_triggered": mutiny_triggered,
		"supply_convoy_id": supply_convoy_id,
		"day": campaign_day,
	}
	logistics_log.append(log_row)

	var out := log_row.duplicate(true)
	out["ok"] = true
	return out


# ===================================================================== 4. merc_fight_engagement (`WarbandBattle` + `M8EconomySiege`)

func fight_engagement(player_slot: int, company_id: int, tactical_order: String, args: Dictionary = {}) -> Dictionary:
	var chk := _verify_company_control(player_slot, company_id, true)
	if not bool(chk["ok"]):
		return chk
	var order := tactical_order.strip_edges().to_upper()
	if not (order in WarbandBattle.VALID_ORDERS):
		return {"ok": false, "error": "invalid_tactical_order:%s" % tactical_order}

	var comp: Dictionary = companies[company_id]
	var act_cid := int(comp["active_contract_id"])
	if act_cid == 0 or not contracts.has(act_cid):
		return {"ok": false, "error": "no_active_contract"}
	var con: Dictionary = contracts[act_cid]
	if String(con["status"]) != "active":
		return {"ok": false, "error": "contract_not_active"}

	var sl: Dictionary = slots[player_slot]
	var ctype := String(con["contract_type"])
	var enemy_stance := String(args.get("enemy_stance", con["enemy_stance"]))
	if not (enemy_stance in WarbandBattle.VALID_ENEMY_STANCES):
		enemy_stance = String(con["enemy_stance"])

	# Compute integer combat strength & effective WarbandBattle headcount
	var totals := compute_roster_totals(comp["roster"] as Dictionary)
	var vet := veterancy_spec_for_xp(int(comp["veterancy_xp"]))
	var vet_mult_bp := int(vet["combat_mult_bp"])
	var morale_bp := int(comp["morale_bp"])
	var pox_pen_bp := 1800 if bool(comp["camp_pox_active"]) else 0
	var starve_pen_bp := 2200 if int(comp["starvation_days"]) > 0 else 0
	var eff_readiness_bp := clampi((morale_bp * vet_mult_bp) / BPS_SCALE - pox_pen_bp - starve_pen_bp, 3500, 15000)

	# Map company size + readiness into real WarbandBattle squad count [12..26]
	@warning_ignore("integer_division")
	var ally_squad := clampi((int(totals["headcount"]) * eff_readiness_bp) / 14000, 10, 26)
	var enemy_squad := clampi(int(args.get("enemy_strength", con["enemy_base_strength"])), 8, 26)

	var wb := warband_battle if warband_battle != null else WarbandBattle.new(world_seed)
	if notice_feed != null and wb.notice_feed == null:
		wb.attach_notice_feed(notice_feed)
	var bseed := int(RealmRng.draw_u64(world_seed, company_id ^ act_cid, RealmRng.STREAM_POL_BATTLE, campaign_day, next_engagement_seq) & 0x7FFFFFFF)
	var cr := wb.create_battle(player_slot, int(con["target_settlement_id"]), ally_squad, enemy_squad, enemy_stance, bseed)
	if not bool(cr.get("ok", false)):
		return {"ok": false, "error": "warband_create_failed:%s" % String(cr.get("error", ""))}
	var bid := int(cr["battle_id"])
	var bres := wb.resolve_with_order(player_slot, bid, order, 8, current_tick)
	if not bool(bres.get("ok", false)):
		return {"ok": false, "error": "warband_resolve_failed:%s" % String(bres.get("error", ""))}

	var outcome := String(bres["outcome"])
	var won := outcome.begins_with("victory")
	var wb_casualties := int(bres["ally_casualties"])
	var enemy_casualties := int(bres["enemy_casualties"])
	# Mitigate permanent losses via medical field-hospital prep & pikemen armour
	@warning_ignore("integer_division")
	var perm_losses := maxi(0, wb_casualties / (3 if bool(comp["medical_tended"]) else 2))
	var actual_lost := _inflict_casualties(comp, perm_losses)

	# Optional live M8EconomySiege bombardment when executing a `siege_assault` contract!
	var siege_breached := false
	var wall_hp_after_pct := 1000  # deci-percent
	if ctype == "siege_assault" and economy_siege != null:
		var tsid := int(con["target_settlement_id"])
		var sappers_n := int((comp["roster"] as Dictionary).get("sappers", 0))
		var volleys := clampi(2 + sappers_n / 3, 2, 5)
		if economy_siege.fortifications.has(tsid) and bool((economy_siege.fortifications[tsid] as Dictionary).get("has_walls", false)):
			economy_siege.start_siege(tsid, int(con["employer_realm_id"]), "trebuchet", player_slot)
			var bomb := economy_siege.bombard_wall(tsid, "north_wall", "trebuchet", volleys, player_slot)
			if bool(bomb.get("ok", false)):
				siege_breached = bool(bomb.get("wall_breached", false))
				wall_hp_after_pct = int(round(float(bomb.get("hp_after", 0.0)) * 10.0))

	var prev_tier := int(comp["veterancy_tier"])
	var xp_gain := int(con["xp_reward"]) if won else maxi(25, int(con["xp_reward"]) / 4)
	var spoils_awarded := 0
	var retainer_unlocked := 0

	comp["veterancy_xp"] = int(comp["veterancy_xp"]) + xp_gain
	var new_vet := veterancy_spec_for_xp(int(comp["veterancy_xp"]))
	comp["veterancy_tier"] = int(new_vet["tier"])
	comp["veterancy_id"] = String(new_vet["id"])
	comp["veterancy_label"] = String(new_vet["label"])
	var promoted := int(comp["veterancy_tier"]) > prev_tier

	if won:
		comp["battles_won"] = int(comp["battles_won"]) + 1
		sl["battles_won"] = int(sl["battles_won"]) + 1
		con["battle_won"] = true
		spoils_awarded = int(con["victory_spoils_cp"]) + enemy_casualties * 14
		@warning_ignore("integer_division")
		retainer_unlocked = int(con["retainer_cp"]) - (int(con["retainer_cp"]) / 2)
		comp["pending_spoils_cp"] = int(comp["pending_spoils_cp"]) + spoils_awarded
		comp["pending_retainer_cp"] = int(comp["pending_retainer_cp"]) + retainer_unlocked
		comp["morale_bp"] = clampi(int(comp["morale_bp"]) + 750, 0, MAX_MORALE_BP)
		sl["reputation_bp"] = clampi(int(sl["reputation_bp"]) + 450, 0, BPS_SCALE)
		_adjust_realm_standing(sl, int(con["employer_realm_id"]), 18)
	else:
		comp["battles_lost"] = int(comp["battles_lost"]) + 1
		sl["battles_lost"] = int(sl["battles_lost"]) + 1
		comp["morale_bp"] = clampi(int(comp["morale_bp"]) - 950, 0, MAX_MORALE_BP)

	_record_morale_point(comp, "clear", "Winter" if weather_sim != null and weather_sim.season == "Winter" else "Spring", "Victory!" if won else "Setback")

	var eng_id := _alloc_engagement_id(company_id, act_cid)
	var eng_rec := {
		"engagement_id": eng_id,
		"company_id": company_id,
		"contract_id": act_cid,
		"player_slot": player_slot,
		"contract_type": ctype,
		"tactical_order": order,
		"enemy_stance": enemy_stance,
		"warband_battle_id": bid,
		"warband_outcome": outcome,
		"warband_battle_hash": String(bres["battle_hash"]),
		"won": won,
		"ally_squad": ally_squad,
		"enemy_squad": enemy_squad,
		"company_casualties": actual_lost,
		"enemy_casualties": enemy_casualties,
		"xp_gain": xp_gain,
		"veterancy_tier": int(comp["veterancy_tier"]),
		"veterancy_label": String(comp["veterancy_label"]),
		"promoted": promoted,
		"spoils_awarded_cp": spoils_awarded,
		"retainer_unlocked_cp": retainer_unlocked,
		"siege_breached": siege_breached,
		"wall_hp_after_deci_pct": wall_hp_after_pct,
		"morale_bp": int(comp["morale_bp"]),
		"day": campaign_day,
		"tick": current_tick,
	}
	engagement_log.append(eng_rec)

	if notice_feed != null and notice_feed.has_slot(player_slot):
		var tsid := int(con["target_settlement_id"])
		var bmsg := "%s %s against %s at %s (%s; -%d soldiers, +%d XP)." % [
			String(comp["name"]), "triumphed" if won else "fell back",
			String(con["enemy_realm_name"]), String(con["target_settlement_name"]),
			order, actual_lost, xp_gain
		]
		notice_feed.push_event(player_slot, "Battle", _make_notice_ctx(player_slot, tsid, 0.88, bmsg, true))
		notice_feed.push_deed(player_slot, "Defeat" if won else "Yield", _make_notice_ctx(player_slot, tsid, 0.88, bmsg, true))
		if promoted:
			var pmsg := "%s promoted to %s after battlefield glory!" % [String(comp["name"]), String(comp["veterancy_label"])]
			notice_feed.push_event(player_slot, "Promoted", _make_notice_ctx(player_slot, tsid, 0.86, pmsg, true))
			notice_feed.push_event(player_slot, "TechniqueLearned", _make_notice_ctx(player_slot, tsid, 0.86, pmsg, true))

	var out := eng_rec.duplicate(true)
	out["ok"] = true
	return out


# ===================================================================== 5. merc_pay_and_collect

func pay_and_collect(player_slot: int, company_id: int, action: String, _args: Dictionary = {}) -> Dictionary:
	var act := action.strip_edges().to_lower()
	if not (act in VALID_PAY_ACTIONS):
		return {"ok": false, "error": "invalid_pay_action:%s" % action}
	var chk := _verify_company_control(player_slot, company_id, true)
	if not bool(chk["ok"]):
		return chk

	var comp: Dictionary = companies[company_id]
	var sl: Dictionary = slots[player_slot]
	var retainer_collected := 0
	var spoils_collected := 0
	var wages_paid := 0
	var contract_completed := false
	var mutiny_triggered := false

	if act == "skip_payroll":
		# Explicit payroll default negative control: skip a full 3-day pay muster!
		var skipped_cp := int(comp["daily_payroll_cp"]) * 3
		comp["unpaid_wages_cp"] = int(comp["unpaid_wages_cp"]) + skipped_cp
		comp["missed_pay_cycles"] = int(comp["missed_pay_cycles"]) + 1
		comp["morale_bp"] = clampi(int(comp["morale_bp"]) - 2400, 0, MAX_MORALE_BP)
		var note := "Skipped Payroll"
		if int(comp["morale_bp"]) <= MUTINY_THRESHOLD_BP:
			_trigger_mutiny(comp, sl, "skipped_payroll")
			mutiny_triggered = true
			note = "MUTINY!"
		_record_morale_point(comp, "clear", "Winter", note)
		return {
			"ok": true,
			"company_id": company_id,
			"action": act,
			"skipped_cp": skipped_cp,
			"unpaid_wages_cp": int(comp["unpaid_wages_cp"]),
			"morale_bp": int(comp["morale_bp"]),
			"company_mutinied": bool(comp["company_mutinied"]),
			"mutiny_triggered": mutiny_triggered,
		}

	if act == "collect_retainer" or act == "settle_all":
		retainer_collected = int(comp["pending_retainer_cp"])
		if retainer_collected > 0:
			comp["pending_retainer_cp"] = 0
			sl["treasury_cp"] = int(sl["treasury_cp"]) + retainer_collected
			sl["total_retainers_earned_cp"] = int(sl["total_retainers_earned_cp"]) + retainer_collected

	if act == "collect_spoils" or act == "settle_all":
		spoils_collected = int(comp["pending_spoils_cp"])
		if spoils_collected > 0:
			comp["pending_spoils_cp"] = 0
			sl["treasury_cp"] = int(sl["treasury_cp"]) + spoils_collected
			sl["total_spoils_earned_cp"] = int(sl["total_spoils_earned_cp"]) + spoils_collected
			var act_cid := int(comp["active_contract_id"])
			if act_cid != 0 and contracts.has(act_cid):
				var con: Dictionary = contracts[act_cid]
				if bool(con.get("battle_won", false)) and String(con["status"]) == "active":
					con["status"] = "completed"
					con["retainer_collected"] = true
					con["spoils_collected"] = true
					comp["active_contract_id"] = 0
					sl["contracts_completed"] = int(sl["contracts_completed"]) + 1
					contract_completed = true

	if act == "pay_wages" or act == "settle_all":
		var due := int(comp["unpaid_wages_cp"])
		if due > 0:
			if int(sl["treasury_cp"]) < due:
				return {"ok": false, "error": "insufficient_treasury_for_wages", "due_cp": due, "have_cp": int(sl["treasury_cp"])}
			sl["treasury_cp"] = int(sl["treasury_cp"]) - due
			sl["total_wages_paid_cp"] = int(sl["total_wages_paid_cp"]) + due
			comp["unpaid_wages_cp"] = 0
			comp["missed_pay_cycles"] = 0
			wages_paid = due
			comp["morale_bp"] = clampi(int(comp["morale_bp"]) + 500, 0, MAX_MORALE_BP)
			_record_morale_point(comp, "clear", "Spring", "Payroll Paid")

	return {
		"ok": true,
		"company_id": company_id,
		"action": act,
		"retainer_collected_cp": retainer_collected,
		"spoils_collected_cp": spoils_collected,
		"wages_paid_cp": wages_paid,
		"contract_completed": contract_completed,
		"treasury_cp": int(sl["treasury_cp"]),
		"morale_bp": int(comp["morale_bp"]),
		"unpaid_wages_cp": int(comp["unpaid_wages_cp"]),
	}


# ===================================================================== Turncoat Betrayal Contract & Loyal Veteran Refusal

## Rival employer attempts to bribe a contracted Free Company mid-campaign!
## Well-paid loyal veterans strictly refuse (`loyal_company_refused`); underpaid/starving/low-morale companies defect!
func attempt_turncoat_bribe(company_id: int, rival_realm_id: int, bribe_cp: int, offering_slot: int = -1) -> Dictionary:
	if not companies.has(company_id):
		return {"ok": false, "accepted": false, "error": "unknown_company_id"}
	if bribe_cp <= 0:
		return {"ok": false, "accepted": false, "error": "invalid_bribe_amount"}

	var comp: Dictionary = companies[company_id]
	if bool(comp["company_mutinied"]):
		return {"ok": false, "accepted": false, "error": "company_mutinied"}
	var act_cid := int(comp["active_contract_id"])
	if act_cid == 0 or not contracts.has(act_cid):
		return {"ok": false, "accepted": false, "error": "no_active_contract"}
	var con: Dictionary = contracts[act_cid]
	if String(con["status"]) != "active":
		return {"ok": false, "accepted": false, "error": "contract_not_active"}

	var owner_slot := int(comp["owner_slot"])
	var sl: Dictionary = slots[owner_slot]
	var rival_name := String((realms.get(rival_realm_id, {}) as Dictionary).get("name", "Rival Realm #%d" % (rival_realm_id & 0xFFFF)))
	var old_emp_id := int(con["employer_realm_id"])
	var old_emp_name := String(con["employer_realm_name"])
	var vet_tier := int(comp["veterancy_tier"])
	var morale_bp := int(comp["morale_bp"])
	var unpaid_cp := int(comp["unpaid_wages_cp"])
	var missed := int(comp["missed_pay_cycles"])
	var starved := int(comp["starvation_days"])
	var well_fed := int(comp["rations_units"]) >= int(comp["daily_rations"]) * 2

	# Deterministic loyalty vs bribe pressure score (pure integer basis points)
	var loyalty_score_bp := morale_bp + vet_tier * 1300
	if unpaid_cp == 0 and missed == 0:
		loyalty_score_bp += 2200
	else:
		loyalty_score_bp -= maxi(1, missed) * 2600 + mini(2000, unpaid_cp * 2)
	if starved == 0 and well_fed:
		loyalty_score_bp += 1000
	elif starved > 0:
		loyalty_score_bp -= starved * 1800

	var bribe_pressure_bp := 4600 + mini(4800, bribe_cp * 3)
	var is_loyal_well_paid := (unpaid_cp == 0 and missed == 0 and starved == 0 and morale_bp >= 6500 and loyalty_score_bp >= bribe_pressure_bp)
	var bribe_id := _alloc_bribe_id(company_id, rival_realm_id)

	if is_loyal_well_paid:
		comp["bribes_refused"] = int(comp["bribes_refused"]) + 1
		comp["morale_bp"] = clampi(morale_bp + 250, 0, MAX_MORALE_BP)
		sl["reputation_bp"] = clampi(int(sl["reputation_bp"]) + 200, 0, BPS_SCALE)
		var ref_rec := {
			"bribe_id": bribe_id,
			"company_id": company_id,
			"owner_slot": owner_slot,
			"offering_slot": offering_slot,
			"rival_realm_id": rival_realm_id,
			"rival_realm_name": rival_name,
			"bribe_cp": bribe_cp,
			"accepted": false,
			"reason": "loyal_company_refused",
			"loyalty_score_bp": loyalty_score_bp,
			"bribe_pressure_bp": bribe_pressure_bp,
			"day": campaign_day,
		}
		turncoat_log.append(ref_rec)
		return {
			"ok": false,
			"accepted": false,
			"reason": "loyal_company_refused",
			"error": "loyal_company_refused",
			"bribe_id": bribe_id,
			"loyalty_score_bp": loyalty_score_bp,
			"bribe_pressure_bp": bribe_pressure_bp,
		}

	# Underpaid / disgruntled company accepts the turncoat bribe!
	con["status"] = "betrayed_turncoat"
	comp["active_contract_id"] = 0
	comp["employer_realm_id"] = rival_realm_id
	comp["employer_realm_name"] = rival_name
	comp["allegiance"] = "turncoat"
	comp["turncoat_defections"] = int(comp["turncoat_defections"]) + 1
	comp["unpaid_wages_cp"] = 0
	comp["missed_pay_cycles"] = 0
	comp["morale_bp"] = clampi(morale_bp + 800, 0, MAX_MORALE_BP)
	sl["treasury_cp"] = int(sl["treasury_cp"]) + bribe_cp
	sl["contracts_voided"] = int(sl["contracts_voided"]) + 1
	sl["infamy_bp"] = clampi(int(sl["infamy_bp"]) + 650, 0, BPS_SCALE)
	_adjust_realm_standing(sl, old_emp_id, -45)
	_adjust_realm_standing(sl, rival_realm_id, 20)

	var def_rec := {
		"bribe_id": bribe_id,
		"company_id": company_id,
		"owner_slot": owner_slot,
		"offering_slot": offering_slot,
		"old_employer_id": old_emp_id,
		"old_employer_name": old_emp_name,
		"rival_realm_id": rival_realm_id,
		"rival_realm_name": rival_name,
		"bribe_cp": bribe_cp,
		"accepted": true,
		"reason": "turncoat_defected",
		"loyalty_score_bp": loyalty_score_bp,
		"bribe_pressure_bp": bribe_pressure_bp,
		"day": campaign_day,
	}
	turncoat_log.append(def_rec)
	_record_morale_point(comp, "clear", "Winter", "Turncoat Defection")

	if notice_feed != null and notice_feed.has_slot(owner_slot):
		var tsid := int(con["target_settlement_id"])
		var bmsg := "Turncoat scandal! %s took %dcp from %s and betrayed %s mid-campaign!" % [
			String(comp["name"]), bribe_cp, rival_name, old_emp_name
		]
		notice_feed.push_deed(owner_slot, "Betray", _make_notice_ctx(owner_slot, tsid, 0.92, bmsg, true))
		notice_feed.push_deed(owner_slot, "Bribe", _make_notice_ctx(owner_slot, tsid, 0.85, bmsg, true))

	return {
		"ok": true,
		"accepted": true,
		"reason": "turncoat_defected",
		"bribe_id": bribe_id,
		"bribe_cp": bribe_cp,
		"new_employer_realm_id": rival_realm_id,
		"new_employer_realm_name": rival_name,
		"loyalty_score_bp": loyalty_score_bp,
		"bribe_pressure_bp": bribe_pressure_bp,
	}


# ===================================================================== Internal Helpers: Mutiny, Casualties, Control & Notices

func _verify_company_control(player_slot: int, company_id: int, require_non_mutinied: bool) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not companies.has(company_id):
		return {"ok": false, "error": "unknown_company_id"}
	var comp: Dictionary = companies[company_id]
	if int(comp["owner_slot"]) != player_slot:
		return {"ok": false, "error": "not_company_captain"}
	if require_non_mutinied and bool(comp["company_mutinied"]):
		return {"ok": false, "error": "company_mutinied"}
	return {"ok": true}


func _trigger_mutiny(comp: Dictionary, sl: Dictionary, cause: String) -> void:
	if bool(comp["company_mutinied"]):
		return
	var owner_slot := int(comp["owner_slot"])
	var comp_id := int(comp["company_id"])
	comp["status"] = "mutinied"
	comp["company_mutinied"] = true
	comp["deserted"] = true
	comp["allegiance"] = "brigand"

	var voided_cid := int(comp["active_contract_id"])
	var emp_name := String(comp["employer_realm_name"])
	var emp_id := int(comp["employer_realm_id"])
	var target_sid := _company_settlement_id(comp)
	if voided_cid != 0 and contracts.has(voided_cid):
		var con: Dictionary = contracts[voided_cid]
		con["status"] = "voided_mutiny"
		comp["active_contract_id"] = 0
		sl["contracts_voided"] = int(sl["contracts_voided"]) + 1

	comp["pending_retainer_cp"] = 0
	comp["pending_spoils_cp"] = 0
	sl["reputation_bp"] = clampi(int(sl["reputation_bp"]) - 2200, 0, BPS_SCALE)
	sl["infamy_bp"] = clampi(int(sl["infamy_bp"]) + 1400, 0, BPS_SCALE)
	sl["bounty_cp"] = int(sl["bounty_cp"]) + 280
	if emp_id != 0:
		_adjust_realm_standing(sl, emp_id, -40)

	var mrec := {
		"company_id": comp_id,
		"company_name": String(comp["name"]),
		"owner_slot": owner_slot,
		"cause": cause,
		"voided_contract_id": voided_cid,
		"employer_realm_name": emp_name,
		"morale_bp": int(comp["morale_bp"]),
		"unpaid_wages_cp": int(comp["unpaid_wages_cp"]),
		"rations_units": int(comp["rations_units"]),
		"camp_pox_cases": int(comp["camp_pox_cases"]),
		"new_allegiance": "brigand",
		"day": campaign_day,
		"tick": current_tick,
	}
	mutiny_log.append(mrec)

	if notice_feed != null and notice_feed.has_slot(owner_slot):
		var msg := "MUTINY & DESERTION! %s abandoned %s (%s) and turned brigand!" % [
			String(comp["name"]), emp_name if emp_name != "" else "their captain", cause
		]
		notice_feed.push_event(owner_slot, "ArmyDisbanded", _make_notice_ctx(owner_slot, target_sid, 0.94, msg, true))
		notice_feed.push_event(owner_slot, "Revolt", _make_notice_ctx(owner_slot, target_sid, 0.92, msg, true))
		notice_feed.push_deed(owner_slot, "Betray", _make_notice_ctx(owner_slot, target_sid, 0.90, msg, true))


func _inflict_casualties(comp: Dictionary, count: int) -> int:
	var roster: Dictionary = comp["roster"]
	var lost := 0
	for _i in range(maxi(0, count)):
		var picked := ""
		var best_cnt := 1
		for arm: String in UNIT_ARM_ORDER:
			var c := int(roster.get(arm, 0))
			if c > best_cnt:
				best_cnt = c
				picked = arm
		if picked == "":
			break
		roster[picked] = int(roster[picked]) - 1
		lost += 1
	if lost > 0:
		var totals := compute_roster_totals(roster)
		comp["headcount"] = int(totals["headcount"])
		comp["daily_payroll_cp"] = int(totals["daily_pay_cp"])
		comp["daily_rations"] = int(totals["daily_rations"])
		comp["total_casualties"] = int(comp["total_casualties"]) + lost
	return lost


func _adjust_realm_standing(sl: Dictionary, realm_id: int, delta: int) -> void:
	if realm_id == 0:
		return
	var smap: Dictionary = sl["realm_standing"]
	var rk := str(realm_id)
	smap[rk] = clampi(int(smap.get(rk, 0)) + delta, -100, 100)


func _record_morale_point(comp: Dictionary, w_state: String, w_season: String, note: String) -> void:
	(comp["morale_history"] as Array).append({
		"day": campaign_day,
		"morale_bp": int(comp["morale_bp"]),
		"rations_units": int(comp["rations_units"]),
		"unpaid_wages_cp": int(comp["unpaid_wages_cp"]),
		"weather": w_state,
		"season": w_season,
		"camp_pox_cases": int(comp["camp_pox_cases"]),
		"headcount": int(comp["headcount"]),
		"status": String(comp["status"]),
		"note": note,
	})


func _first_settlement_id() -> int:
	var sids := _sorted_int_keys(settlements)
	return sids[0] if not sids.is_empty() else 1


func _company_settlement_id(comp: Dictionary) -> int:
	var act_cid := int(comp.get("active_contract_id", 0))
	if act_cid != 0 and contracts.has(act_cid):
		return int((contracts[act_cid] as Dictionary).get("target_settlement_id", _first_settlement_id()))
	return _first_settlement_id()


func _make_notice_ctx(player_slot: int, settlement_id: int, importance: float, text: String, player_caused: bool) -> Dictionary:
	var eid := (15 << 56) | next_notice_seq
	next_notice_seq += 1
	return {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"is_actor": true,
		"witnessed": true,
		"discovered": true,
		"toast_when_override": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 6) * 1000,
		"importance": importance,
		"player_caused": player_caused,
		"text": text,
	}


# ===================================================================== Deterministic Hash & Lossless $i64 Persistence

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var r_out := {}
	for rid: int in _sorted_int_keys(realms):
		r_out[str(rid)] = (realms[rid] as Dictionary).duplicate(true)

	var s_out := {}
	for sid: int in _sorted_int_keys(settlements):
		s_out[str(sid)] = (settlements[sid] as Dictionary).duplicate(true)

	var sl_out := {}
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var c_out := {}
	for cid: int in _sorted_int_keys(companies):
		c_out[str(cid)] = (companies[cid] as Dictionary).duplicate(true)

	var con_out := {}
	for cid: int in _sorted_int_keys(contracts):
		con_out[str(cid)] = (contracts[cid] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"campaign_day": campaign_day,
		"chronicle_bound": chronicle_bound,
		"chronicle_year": chronicle_year,
		"chronicle_date": chronicle_date,
		"next_company_seq": next_company_seq,
		"next_contract_seq": next_contract_seq,
		"next_engagement_seq": next_engagement_seq,
		"next_bribe_seq": next_bribe_seq,
		"next_notice_seq": next_notice_seq,
		"realms": r_out,
		"settlements": s_out,
		"slots": sl_out,
		"companies": c_out,
		"contracts": con_out,
		"engagement_log": engagement_log.duplicate(true),
		"mutiny_log": mutiny_log.duplicate(true),
		"turncoat_log": turncoat_log.duplicate(true),
		"logistics_log": logistics_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Restores exact `MercenaryCompanySim` state from `export_state_dict`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_merc_sim_format"}
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	world_seed = int(d.get("world_seed", 1))
	current_tick = int(d.get("current_tick", 1440))
	campaign_day = int(d.get("campaign_day", 1))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_year = int(d.get("chronicle_year", 1))
	chronicle_date = String(d.get("chronicle_date", "Year 1"))
	next_company_seq = int(d.get("next_company_seq", 1))
	next_contract_seq = int(d.get("next_contract_seq", 1))
	next_engagement_seq = int(d.get("next_engagement_seq", 1))
	next_bribe_seq = int(d.get("next_bribe_seq", 1))
	next_notice_seq = int(d.get("next_notice_seq", 1))

	realms.clear()
	for rk: String in (d.get("realms", {}) as Dictionary).keys():
		var rd: Dictionary = ((d["realms"] as Dictionary)[rk] as Dictionary).duplicate(true)
		realms[int(rd["id"])] = rd

	settlements.clear()
	for sk: String in (d.get("settlements", {}) as Dictionary).keys():
		var sd: Dictionary = ((d["settlements"] as Dictionary)[sk] as Dictionary).duplicate(true)
		settlements[int(sd["id"])] = sd

	slots.clear()
	for slk: String in (d.get("slots", {}) as Dictionary).keys():
		var sld: Dictionary = ((d["slots"] as Dictionary)[slk] as Dictionary).duplicate(true)
		slots[int(sld["player_slot"])] = sld

	companies.clear()
	for ck: String in (d.get("companies", {}) as Dictionary).keys():
		var cd: Dictionary = ((d["companies"] as Dictionary)[ck] as Dictionary).duplicate(true)
		companies[int(cd["company_id"])] = cd

	contracts.clear()
	for conk: String in (d.get("contracts", {}) as Dictionary).keys():
		var cond: Dictionary = ((d["contracts"] as Dictionary)[conk] as Dictionary).duplicate(true)
		contracts[int(cond["contract_id"])] = cond

	engagement_log.clear()
	for r in (d.get("engagement_log", []) as Array):
		if r is Dictionary:
			engagement_log.append((r as Dictionary).duplicate(true))
	mutiny_log.clear()
	for r in (d.get("mutiny_log", []) as Array):
		if r is Dictionary:
			mutiny_log.append((r as Dictionary).duplicate(true))
	turncoat_log.clear()
	for r in (d.get("turncoat_log", []) as Array):
		if r is Dictionary:
			turncoat_log.append((r as Dictionary).duplicate(true))
	logistics_log.clear()
	for r in (d.get("logistics_log", []) as Array):
		if r is Dictionary:
			logistics_log.append((r as Dictionary).duplicate(true))
	command_history.clear()
	for r in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs `MercenaryCompanySim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
## (`KNOB`, `PSLT`, per-slot `PLYR`, world `WARB` with lossless `$i64` JSON & CRC-32, `END_`).
func pack_format3_envelope(active_slots: Array = [0, 1]) -> Dictionary:
	var slots_clean: Array[int] = []
	for sv: Variant in active_slots:
		var si := int(sv)
		if si >= 0 and not (si in slots_clean):
			slots_clean.append(si)
	slots_clean.sort()
	if slots_clean.is_empty():
		slots_clean.append(0)

	var max_slot := slots_clean[-1]
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-mercenaries",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "mercenary_companies_state",
	}

	var plyr_sections: Array = []
	for s: int in slots_clean:
		plyr_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
		SaveGame.make_sectioned_chunk("PLYR", plyr_sections, 1, SaveGame.F_OPTIONAL),
		SaveGame.make_json_chunk("WARB", export_state_dict(true), 1, SaveGame.F_OPTIONAL),
	]
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `MercenaryCompanySim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {"ok": false, "error": String(read_res.get("error", "read_envelope_failed")), "code": String(read_res.get("code", ""))}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("WARB"):
		return {"ok": false, "error": "missing_WARB_chunk"}
	var warb: Dictionary = by_tag["WARB"]
	var warb_json: Variant = warb.get("json", null)
	if not (warb_json is Dictionary):
		return {"ok": false, "error": "missing_WARB_json_payload"}

	var sim := MercenaryCompanySim.new(1, 1440)
	var imp := sim.import_state_dict(warb_json, true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}
	return {
		"ok": true,
		"sim": sim,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}

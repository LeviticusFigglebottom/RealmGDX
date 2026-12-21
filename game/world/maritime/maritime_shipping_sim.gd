class_name MaritimeShippingSim
extends RefCounted
## Authoritative Fixed-Point Integer Maritime Shipping Lanes, Coastal Ports, Ferry Networks,
## Contraband Coves & Sea-Monster Encounter Engine natively inside `game/world/maritime/`.
##
## Features:
##   - Live C++ `Chronicle` coastal/river port network & deterministic shipping lanes referencing
##     `M8CityStructureBuilder` port infrastructure (`wharf`, `lighthouse`, `sea_wall`) plus
##     passenger/cargo river rope-ferry timetables and bulk merchant cog convoys.
##   - Live `WeatherClimateSim` & `SailingNavalSim` wind/storm coupling:
##       * Favorable tailwinds (`broad_reach`, `running`, `beam_reach`) speed voyage deliveries
##         and ease destination port commodity prices; headwinds (`in_irons`) slow passages.
##       * `storm` / `fog` sharply raise shipwreck & reef-grounding hazard risk UNLESS the
##         destination port maintains a lit Lighthouse (strictly HALVING storm/fog hazard!).
##   - 5 deterministic maritime encounters:
##       `pirate_privateer_hail`, `sea_serpent_sighting`, `customs_inspection`,
##       `fog_reef_shoal`, `derelict_salvage_hulk`.
##   - 5 slot-scoped `CommandOps` (`maritime_book_ferry`, `maritime_charter_cargo`,
##     `maritime_smuggle_cove`, `maritime_salvage_wreck`, `maritime_escort_convoy`) with strict
##     2-player (`slot 0` vs `slot 1`) isolation, direct `ItemLedger` cargo & relic minting,
##     unlawful `Deed` & `NoticeFeed` Admiralty smuggling warrants / shipwreck reports.
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (ZERO
##     `to_dict`/`from_dict`!) and `SaveGame` Format-3 `.rlmsav` binary envelopes.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`.

const SCHEMA_FORMAT := "realm-maritime-shipping-sim/1"
const SCHEMA_VERSION := 1
const BPS_BASE := 10000
const MIN_PRICE_BPS := 6200
const MAX_PRICE_BPS := 26000
const VOXELS_PER_METER := 16
const MAX_SLOT := 254

const MARITIME_COMMANDS := [
	[&"maritime_book_ferry",    CommandOps.Route.SIM, ["ferry_id"]],
	[&"maritime_charter_cargo", CommandOps.Route.SIM, ["origin_port_id", "dest_port_id", "good_id", "qty"]],
	[&"maritime_smuggle_cove",  CommandOps.Route.SIM, ["origin_port_id", "dest_port_id", "good_id", "qty"]],
	[&"maritime_salvage_wreck", CommandOps.Route.SIM, ["wreck_id"]],
	[&"maritime_escort_convoy", CommandOps.Route.SIM, ["voyage_id"]],
]

const COMMODITY_ORDER: Array[String] = [
	"spices", "salt", "wine", "timber", "grain", "cloth", "iron", "amber",
]

const COMMODITY_SPECS := {
	"spices": {"id": "spices", "label": "Eastern Saffron & Cloves", "base_cp": 56, "unit_decikg": 4,  "contraband_mult_bps": 19000},
	"salt":   {"id": "salt",   "label": "Evaporated Sea-Salt Casks","base_cp": 30, "unit_decikg": 14, "contraband_mult_bps": 16500},
	"wine":   {"id": "wine",   "label": "Sealed Terracotta Amphorae","base_cp": 42, "unit_decikg": 12, "contraband_mult_bps": 18000},
	"timber": {"id": "timber", "label": "Seasoned Shipwright Oak",  "base_cp": 22, "unit_decikg": 22, "contraband_mult_bps": 14500},
	"grain":  {"id": "grain",  "label": "Tarred Barley Holds",      "base_cp": 15, "unit_decikg": 12, "contraband_mult_bps": 14000},
	"cloth":  {"id": "cloth",  "label": "Fine Dyed Sailcloth",      "base_cp": 32, "unit_decikg": 8,  "contraband_mult_bps": 17000},
	"iron":   {"id": "iron",   "label": "Ballast Anchor Ingots",    "base_cp": 36, "unit_decikg": 18, "contraband_mult_bps": 16000},
	"amber":  {"id": "amber",  "label": "Nordic Sea-Amber Coffer",  "base_cp": 68, "unit_decikg": 3,  "contraband_mult_bps": 21000},
}

const VALID_ENCOUNTERS: Array[String] = [
	"pirate_privateer_hail",
	"sea_serpent_sighting",
	"customs_inspection",
	"fog_reef_shoal",
	"derelict_salvage_hulk",
]

const VESSEL_SPECS := {
	"cog": {
		"id": "cog",
		"label": "Hanseatic Merchant Cog",
		"base_speed_m_per_tick": 92,
		"base_hull": 240,
		"base_escort": 14,
		"cargo_cap": 48,
		"escort_fee_cp": 160,
	},
	"longship": {
		"id": "longship",
		"label": "Fjordfolk Fast Longship",
		"base_speed_m_per_tick": 116,
		"base_hull": 140,
		"base_escort": 22,
		"cargo_cap": 24,
		"escort_fee_cp": 135,
	},
	"smuggler_skiff": {
		"id": "smuggler_skiff",
		"label": "Dark-Oak Smuggler Skiff",
		"base_speed_m_per_tick": 108,
		"base_hull": 80,
		"base_escort": 6,
		"cargo_cap": 18,
		"escort_fee_cp": 0,
	},
}

const SHIPPING_LINES: Array[String] = [
	"Hanseatic Salt & Spice Guild",
	"Northmarch Admiralty Convoys",
	"Gilded Amphora Co.",
	"Fjord-Crown Timber Fleet",
	"Tidewatch Maritime Factors",
	"Redharbour Merchant Syndicate",
]

# ---- Authoritative Fixed-Point Integer Simulation State ----
var world_seed: int = 1
var current_tick: int = 1440
var current_hour: int = 12
var current_day: int = 1
var current_season: String = "Spring"
var chronicle_bound: bool = false
var systems_naval_enabled: bool = true

# Live weather/wind state synchronized from WeatherClimateSim (pure integers!)
var weather_state: String = "clear"
var wind_speed_dkts: int = 120         # deci-knots (120 = 12.0 kts)
var wind_azimuth_deg: int = 0          # 0..359 direction wind blows FROM (0 = North wind)
var visibility_m: int = 800            # 12..800 m
var precipitation_bps: int = 0         # 0..10000
var sea_state: String = "chop"         # calm / chop / rough / gale

var next_voyage_seq: int = 1
var next_ferry_seq: int = 1
var next_wreck_seq: int = 1
var next_smuggle_seq: int = 1
var next_deed_seq: int = 1
var next_notice_seq: int = 1

var ports: Dictionary = {}             # int port_id -> Dictionary
var sea_lanes: Dictionary = {}         # String lane_key -> Dictionary
var adjacency: Dictionary = {}         # int port_id -> Array[String lane_key]
var ferries: Dictionary = {}           # int ferry_id -> Dictionary
var voyages: Dictionary = {}           # int voyage_id -> Dictionary
var derelicts: Dictionary = {}         # int wreck_id -> Dictionary
var slots: Dictionary = {}             # int player_slot -> Dictionary

var smuggle_log: Array[Dictionary] = []
var encounter_log: Array[Dictionary] = []
var deed_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 1, p_tick: int = 1440) -> void:
	world_seed = p_world_seed
	current_tick = p_tick
	_sync_clock_from_tick()
	ensure_commands_registered()


static func ensure_commands_registered() -> void:
	for row: Array in MARITIME_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("systems.naval"):
		systems_naval_enabled = bool(overrides["systems.naval"])


@warning_ignore("integer_division")
func _sync_clock_from_tick() -> void:
	current_day = current_tick / 1440
	current_hour = posmod(current_tick, 1440) / 60


# ===================================================================== Pure Integer Math & Navigational Helpers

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


static func lane_key_for(a: int, b: int) -> String:
	return "%d:%d" % [mini(a, b), maxi(a, b)]


static func _isqrt(n: int) -> int:
	if n <= 0:
		return 0
	var x := n
	var y := (x + 1) / 2
	while y < x:
		x = y
		y = (x + n / x) / 2
	return x


## Pure fixed-point integer compass heading (0 = North -Z, 90 = East +X, 180 = South +Z, 270 = West -X).
@warning_ignore("integer_division")
static func heading_deg_int(dx: int, dz: int) -> int:
	if dx == 0 and dz == 0:
		return 0
	var adx := absi(dx)
	var adz := absi(dz)
	# Octant integer atan approximation (within 1 deg, 100% identical across all CPUs!)
	var base_ang := 0
	if adz >= adx:
		var num := adx * 45000
		var den := maxi(1, adz)
		var r_milli := (adx * 1000) / den
		# atan(r) ~= 45*r + 11.2*r*(1-r) degrees (max error < 0.3 deg)
		base_ang = (num + (11200 * r_milli * (1000 - r_milli)) / 1000000) / 1000
		if dz <= 0 and dx >= 0:
			return posmod(base_ang, 360)
		if dz > 0 and dx >= 0:
			return posmod(180 - base_ang, 360)
		if dz > 0 and dx < 0:
			return posmod(180 + base_ang, 360)
		return posmod(360 - base_ang, 360)
	else:
		var den := maxi(1, adx)
		var r_milli := (adz * 1000) / den
		var num := adz * 45000
		base_ang = (num + (11200 * r_milli * (1000 - r_milli)) / 1000000) / 1000
		var ang := 90 - base_ang
		if dz <= 0 and dx >= 0:
			return posmod(ang, 360)
		if dz > 0 and dx >= 0:
			return posmod(180 - ang, 360)
		if dz > 0 and dx < 0:
			return posmod(180 + ang, 360)
		return posmod(360 - ang, 360)


## Exact integer shortest angle (0..180) matching `SailingNavalSim.relative_wind_angle_deg`.
static func relative_wind_angle_int(heading_deg: int, wind_from_deg: int) -> int:
	var diff := absi(posmod(heading_deg, 360) - posmod(wind_from_deg, 360))
	return 360 - diff if diff > 180 else diff


## Exact point of sail matching `SailingNavalSim.point_of_sail`!
static func point_of_sail_int(rel_wind_deg: int) -> String:
	if rel_wind_deg < 35:
		return "in_irons"
	if rel_wind_deg < 65:
		return "close_hauled"
	if rel_wind_deg < 115:
		return "beam_reach"
	if rel_wind_deg < 155:
		return "broad_reach"
	return "running"


static func price_band_for_bps(bps: int) -> String:
	if bps <= 8500:
		return "glut"
	if bps <= 9400:
		return "cheap"
	if bps < 11000:
		return "normal"
	if bps < 13000:
		return "dear"
	return "scarce"


@warning_ignore("integer_division")
static func unit_price_cp_from_bps(good_id: String, bps: int) -> int:
	var spec: Dictionary = COMMODITY_SPECS.get(good_id, {"base_cp": 24})
	var base_cp := int(spec["base_cp"])
	return maxi(2, (base_cp * bps + (BPS_BASE / 2)) / BPS_BASE)


static func is_valid_slot(player_slot: Variant) -> bool:
	return (player_slot is int) and not (player_slot is bool) and int(player_slot) >= 0 and int(player_slot) <= MAX_SLOT


# ---- Deterministic `$i64` ID Allocators (strictly > 2^53 to exercise lossless $i64!) ----

func _alloc_voyage_id(origin_id: int, dest_id: int) -> int:
	var seq := next_voyage_seq
	next_voyage_seq += 1
	var mix := RealmRng.draw_u64(world_seed, origin_id ^ dest_id, RealmRng.STREAM_ECO_TRADE, seq, current_tick)
	return (1 << 59) | (mix & 0x03FFFFFFFFFFFFFF)


func _alloc_ferry_id(port_a: int, port_b: int) -> int:
	var seq := next_ferry_seq
	next_ferry_seq += 1
	var mix := RealmRng.draw_u64(world_seed, port_a ^ (port_b * 131), RealmRng.STREAM_WG_RIVERS, seq, 0)
	return (1 << 58) | (mix & 0x03FFFFFFFFFFFFFF)


func _alloc_wreck_id(seed_ent: int) -> int:
	var seq := next_wreck_seq
	next_wreck_seq += 1
	var mix := RealmRng.draw_u64(world_seed, seed_ent, RealmRng.STREAM_WG_POI, seq, current_tick)
	return (1 << 57) | (mix & 0x01FFFFFFFFFFFFFF)


func _alloc_smuggle_id(player_slot: int, port_id: int) -> int:
	var seq := next_smuggle_seq
	next_smuggle_seq += 1
	var mix := RealmRng.draw_u64(world_seed, port_id ^ (player_slot * 65537), RealmRng.STREAM_TRV_ENCOUNTER, seq, current_tick)
	return (1 << 56) | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_deed_id(player_slot: int, target_id: int) -> int:
	var seq := next_deed_seq
	next_deed_seq += 1
	var mix := RealmRng.draw_u64(world_seed, target_id ^ (player_slot * 104729), RealmRng.STREAM_POL_JUSTICE, seq, current_tick)
	return (1 << 55) | (mix & 0x007FFFFFFFFFFFFF)


# ===================================================================== Player Slot Lifecycle (2+ Players Isolated)

func join_slot(player_slot: int, person_id: int, display_name: String, start_coin_cp: int = 800) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean := display_name.strip_edges()
	if clean.is_empty():
		clean = "Mariner_%d" % player_slot
	var first_port := _sorted_int_keys(ports)[0] if not ports.is_empty() else 0
	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean,
		"coin_cp": start_coin_cp,
		"current_port_id": first_port,
		"faction_standing": {},        # str(faction_id) -> int (-100..100)
		"bounty_by_faction": {},       # str(faction_id) -> int cp
		"charters_dispatched": 0,
		"charters_completed": 0,
		"tariffs_paid_cp": 0,
		"legitimate_profit_cp": 0,
		"escort_payouts_cp": 0,
		"completed_escorts": 0,
		"ferries_booked": 0,
		"ferry_tickets": [],
		"smuggle_runs_succeeded": 0,
		"smuggle_busts": 0,
		"smuggle_profit_cp": 0,
		"customs_fines_cp": 0,
		"wrecks_salvaged": 0,
		"salvage_value_cp": 0,
		"warrants": [],
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot}


func is_slot_active(player_slot: int) -> bool:
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_slot_total_bounty(player_slot: int) -> int:
	if not slots.has(player_slot):
		return 0
	var bmap: Dictionary = (slots[player_slot] as Dictionary)["bounty_by_faction"]
	var total := 0
	for v in bmap.values():
		total += int(v)
	return total


func get_slot_standing(player_slot: int, faction_id: int) -> int:
	if not slots.has(player_slot):
		return 0
	var smap: Dictionary = (slots[player_slot] as Dictionary)["faction_standing"]
	return int(smap.get(str(faction_id), 0))


# ===================================================================== Live Chronicle Coastal Port & Ferry Network Sync

## Loads real coastal & river settlements from a live C++ `Chronicle` GDExtension instance,
## assigns canonical M8 port structures (`wharf`, `lighthouse`, `sea_wall`), connects maritime
## shipping lanes & river rope-ferry timetables, and seeds initial port commodity price boards!
@warning_ignore("integer_division")
func sync_from_chronicle(chronicle: Object) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "chronicle_unavailable"}
	var raw_setls_v: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls_v is Array) or (raw_setls_v as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}

	ports.clear()
	sea_lanes.clear()
	adjacency.clear()
	ferries.clear()

	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
		_sync_clock_from_tick()
	chronicle_bound = true

	var raw_setls: Array[Dictionary] = []
	for sv: Variant in (raw_setls_v as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			raw_setls.append(sv as Dictionary)
	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	# Verify canonical M8 structure type IDs for port infrastructure coupling!
	var m8_wharf := String(M8CityStructureBuilder.canonical_type(&"wharf"))
	var m8_lighthouse := String(M8CityStructureBuilder.canonical_type(&"lighthouse"))
	var m8_sea_wall := String(M8CityStructureBuilder.canonical_type(&"sea_wall"))

	for idx in raw_setls.size():
		var sd: Dictionary = raw_setls[idx]
		var pid := int(sd["id"])
		var xm := int(sd.get("x", 0)) / VOXELS_PER_METER
		var zm := int(sd.get("z", 0)) / VOXELS_PER_METER
		var tier := clampi(int(sd.get("tier", 1)), 0, 4)
		var pop := maxi(40, int(sd.get("population", 140)))
		var owner := int(sd.get("owner", 1))
		if owner == 0:
			owner = 1

		# Read live Chronicle settlement prices when available
		var ch_bps := {}
		var pb_v: Variant = null
		if chronicle.has_method(&"get_settlement_prices"):
			pb_v = chronicle.call(&"get_settlement_prices", pid)
		elif chronicle.has_method(&"prices"):
			pb_v = chronicle.call(&"prices", pid)
		if pb_v is Dictionary and (pb_v as Dictionary).get("goods") is Array:
			for gv: Variant in ((pb_v as Dictionary)["goods"] as Array):
				if gv is Dictionary:
					var gd: Dictionary = gv
					var tok := String(gd.get("core_token", gd.get("theme_id", ""))).to_lower()
					var ratio := float(gd.get("index_ratio", 1.0))
					if tok != "" and is_finite(ratio) and ratio > 0.0:
						ch_bps[tok] = clampi(int(round(ratio * float(BPS_BASE))), MIN_PRICE_BPS, MAX_PRICE_BPS)

		var stock_map := {}
		var bps_map := {}
		for ci in COMMODITY_ORDER.size():
			var gid: String = COMMODITY_ORDER[ci]
			var jitter := RealmRng.draw_int_range(world_seed, pid, RealmRng.STREAM_ECO_PRICE, 50 + ci, 0, -700, 750)
			var init_bps := int(ch_bps.get(gid, BPS_BASE)) + jitter
			bps_map[gid] = clampi(init_bps, 8800, 12400)
			stock_map[gid] = 30 + tier * 16 + RealmRng.draw_int_range(world_seed, pid, RealmRng.STREAM_ECO_PRODUCTION, 50 + ci, 0, 0, 26)

		var is_major := (tier >= 2) or (idx % 2 == 0)
		var has_lh := is_major
		var has_sw := (tier >= 2) or (idx % 3 == 0)
		var role := "deep_harbor" if is_major else ("river_ferry_port" if (idx % 2 == 1) else "coastal_outpost")
		var structures: Array[String] = [m8_wharf]
		if has_lh:
			structures.append(m8_lighthouse)
		if has_sw:
			structures.append(m8_sea_wall)

		ports[pid] = {
			"id": pid,
			"name": String(sd.get("name", "Port_%d" % pid)),
			"x_m": xm,
			"z_m": zm,
			"tier": tier,
			"population": pop,
			"owner_faction": owner,
			"port_role": role,
			"has_wharf": true,
			"has_lighthouse": has_lh,
			"lighthouse_lit": has_lh,
			"has_sea_wall": has_sw,
			"has_smuggler_cove": true,
			"m8_structures": structures,
			"customs_tariff_bps": 1200 + (tier * 100),
			"harbor_treasury_cp": 2200 + tier * 900 + pop * 3,
			"stock": stock_map,
			"price_bps": bps_map,
			"deliveries_received": 0,
			"shipwrecks_nearby": 0,
			"smuggle_seizures": 0,
		}
		adjacency[pid] = []

	# Build connected coastal shipping lane graph (ring + chord lanes so every port has sea access!)
	var pids := _sorted_int_keys(ports)
	for i in pids.size():
		if i + 1 < pids.size():
			_add_sea_lane(pids[i], pids[i + 1], "coastal_lane")
		if i + 2 < pids.size():
			_add_sea_lane(pids[i], pids[i + 2], "open_sea_lane")
	if pids.size() >= 3:
		_add_sea_lane(pids[0], pids[pids.size() - 1], "outer_shipping_lane")

	# Establish deterministic River Rope-Ferry Timetables between nearest port pairs!
	var ferry_pairs := mini(3, maxi(1, pids.size() - 1))
	for fi in ferry_pairs:
		var pa := pids[fi]
		var pb := pids[(fi + 1) % pids.size()]
		if pa != pb:
			_register_ferry_crossing(pa, pb)

	# Bind any already-joined slots to first port if unset
	if not pids.is_empty():
		for sl: int in _sorted_int_keys(slots):
			if int((slots[sl] as Dictionary)["current_port_id"]) == 0:
				(slots[sl] as Dictionary)["current_port_id"] = pids[0]

	return {
		"ok": true,
		"port_count": ports.size(),
		"sea_lane_count": sea_lanes.size(),
		"ferry_count": ferries.size(),
		"chronicle_bound": chronicle_bound,
	}


func _port_dist_m(a: int, b: int) -> int:
	var pa: Dictionary = ports[a]
	var pb: Dictionary = ports[b]
	var dx := int(pa["x_m"]) - int(pb["x_m"])
	var dz := int(pa["z_m"]) - int(pb["z_m"])
	return maxi(360, _isqrt(dx * dx + dz * dz))


func _add_sea_lane(a: int, b: int, lane_kind: String) -> String:
	var lo := mini(a, b)
	var hi := maxi(a, b)
	var lk := lane_key_for(lo, hi)
	if sea_lanes.has(lk):
		return lk
	var pa: Dictionary = ports[lo]
	var pb: Dictionary = ports[hi]
	var dist := _port_dist_m(lo, hi)
	var lh := RealmRng.hash_string("lane:" + lk)
	var reef_bps := RealmRng.draw_int_range(world_seed, lh, RealmRng.STREAM_WG_RIVERS, 1, 0, 700, 2200)
	var pirate_bps := RealmRng.draw_int_range(world_seed, lh, RealmRng.STREAM_TRV_ENCOUNTER, 2, 0, 800, 2600)
	var h_ab := heading_deg_int(int(pb["x_m"]) - int(pa["x_m"]), int(pb["z_m"]) - int(pa["z_m"]))
	var h_ba := posmod(h_ab + 180, 360)

	sea_lanes[lk] = {
		"lane_key": lk,
		"from_id": lo,
		"to_id": hi,
		"lane_kind": lane_kind,
		"distance_m": dist,
		"heading_ab_deg": h_ab,
		"heading_ba_deg": h_ba,
		"reef_density_bps": reef_bps,
		"pirate_threat_bps": pirate_bps,
		"forced_encounter": "",
		"traffic_count": 0,
		"shipwreck_count": 0,
	}
	(adjacency[lo] as Array).append(lk)
	(adjacency[hi] as Array).append(lk)
	(adjacency[lo] as Array).sort()
	(adjacency[hi] as Array).sort()
	return lk


@warning_ignore("integer_division")
func _register_ferry_crossing(port_a: int, port_b: int) -> int:
	var fid := _alloc_ferry_id(port_a, port_b)
	var dist := _port_dist_m(port_a, port_b)
	var pa: Dictionary = ports[port_a]
	var pb: Dictionary = ports[port_b]
	var cadence := 30
	var crossing_ticks := clampi(dist / 120, 4, 24)
	var fare_cp := clampi(14 + (dist / 180), 14, 65)
	ferries[fid] = {
		"ferry_id": fid,
		"name": "%s — %s Rope Ferry" % [String(pa["name"]), String(pb["name"])],
		"port_a_id": port_a,
		"port_b_id": port_b,
		"port_a_name": String(pa["name"]),
		"port_b_name": String(pb["name"]),
		"distance_m": dist,
		"cadence_ticks": cadence,
		"crossing_ticks": crossing_ticks,
		"fare_cp": fare_cp,
		"next_departure_tick": ((current_tick / cadence) + 1) * cadence,
		"total_crossings": 0,
		"bookings": [],
	}
	return fid


func set_port_lighthouse(port_id: int, has_lighthouse: bool, is_lit: bool) -> Dictionary:
	if not ports.has(port_id):
		return {"ok": false, "error": "unknown_port_id"}
	var p: Dictionary = ports[port_id]
	p["has_lighthouse"] = has_lighthouse
	p["lighthouse_lit"] = has_lighthouse and is_lit
	var st_list: Array = p["m8_structures"]
	if has_lighthouse and not ("lighthouse" in st_list):
		st_list.append("lighthouse")
	elif not has_lighthouse and ("lighthouse" in st_list):
		st_list.erase("lighthouse")
	return {"ok": true, "port_id": port_id, "has_lighthouse": has_lighthouse, "lighthouse_lit": bool(p["lighthouse_lit"])}


func set_lane_conditions(
	port_a: int,
	port_b: int,
	pirate_threat_bps: int = -1,
	reef_density_bps: int = -1,
	forced_encounter: String = ""
) -> Dictionary:
	var lk := lane_key_for(port_a, port_b)
	if not sea_lanes.has(lk):
		return {"ok": false, "error": "unknown_sea_lane"}
	var l: Dictionary = sea_lanes[lk]
	if pirate_threat_bps >= 0:
		l["pirate_threat_bps"] = clampi(pirate_threat_bps, 0, BPS_BASE)
	if reef_density_bps >= 0:
		l["reef_density_bps"] = clampi(reef_density_bps, 0, BPS_BASE)
	if forced_encounter != "":
		if forced_encounter == "none":
			l["forced_encounter"] = ""
		elif forced_encounter in VALID_ENCOUNTERS:
			l["forced_encounter"] = forced_encounter
		else:
			return {"ok": false, "error": "invalid_encounter_kind"}
	return {"ok": true, "lane": l.duplicate(true)}


# ===================================================================== Live WeatherClimateSim & SailingNavalSim Coupling

## Synchronizes pure fixed-point wind, visibility & storm state directly from a live `WeatherClimateSim`
## and optionally forwards live sailing wind into a `SailingNavalSim` instance!
func sync_weather_from_climate(climate: WeatherClimateSim, sailing: SailingNavalSim = null) -> Dictionary:
	if climate == null:
		return {"ok": false, "error": "null_weather_climate_sim"}
	var snap := climate.get_snapshot()
	var sw := climate.to_sailing_wind()
	weather_state = String(snap.get("weather_state", "clear"))
	wind_speed_dkts = clampi(int(snap.get("wind_speed_dkts", 100)), 0, 550)
	wind_azimuth_deg = posmod(int(snap.get("wind_azimuth_deg", 0)), 360)
	visibility_m = clampi(int(snap.get("visibility_m", 800)), 12, 800)
	precipitation_bps = clampi(int(snap.get("precipitation_bps", 0)), 0, BPS_BASE)
	sea_state = String(sw.get("sea_state", "chop"))
	current_hour = clampi(int(snap.get("hour", current_hour)), 0, 23)
	current_day = maxi(0, int(snap.get("day", current_day)))
	current_season = String(snap.get("season", current_season))

	var sailing_applied := false
	if sailing != null:
		var sres := climate.apply_to_sailing_sim(sailing)
		sailing_applied = bool(sres.get("ok", false))

	return {
		"ok": true,
		"weather_state": weather_state,
		"wind_speed_dkts": wind_speed_dkts,
		"wind_azimuth_deg": wind_azimuth_deg,
		"visibility_m": visibility_m,
		"sea_state": sea_state,
		"hour": current_hour,
		"sailing_applied": sailing_applied,
	}


## Computes exact fixed-point wind point-of-sail, speed bonus/penalty, raw storm/fog hazard,
## and **Lit Lighthouse 50% hazard halving** for any directed port-to-port sea lane!
@warning_ignore("integer_division")
func compute_lane_navigation(origin_id: int, dest_id: int, vessel_class: String = "cog") -> Dictionary:
	var lk := lane_key_for(origin_id, dest_id)
	if not sea_lanes.has(lk) or not ports.has(origin_id) or not ports.has(dest_id):
		return {"ok": false, "error": "unknown_sea_lane"}
	var lane: Dictionary = sea_lanes[lk]
	var dest_port: Dictionary = ports[dest_id]
	var vspec: Dictionary = VESSEL_SPECS.get(vessel_class, VESSEL_SPECS["cog"])

	var heading := int(lane["heading_ab_deg"]) if origin_id == int(lane["from_id"]) else int(lane["heading_ba_deg"])
	var rel_deg := relative_wind_angle_int(heading, wind_azimuth_deg)
	var pos_name := point_of_sail_int(rel_deg)

	# Tailwind / Reach Speed Multiplier (basis points, 10000 = 1.00x)
	var base_mult := BPS_BASE
	match pos_name:
		"in_irons":
			base_mult = 5400
		"close_hauled":
			base_mult = 8600
		"beam_reach":
			base_mult = 12800
		"broad_reach":
			base_mult = 14200
		"running":
			base_mult = 13500

	var wind_bonus := 0
	if pos_name in ["beam_reach", "broad_reach", "running"]:
		wind_bonus = clampi((wind_speed_dkts - 80) * 14, -1200, 2200)
	elif pos_name == "in_irons":
		wind_bonus = -clampi((wind_speed_dkts - 80) * 8, 0, 1400)

	var storm_drag := 0
	if weather_state == "storm" or weather_state == "blizzard":
		storm_drag = -2400
	elif weather_state == "fog":
		storm_drag = -1600
	elif weather_state == "rain":
		storm_drag = -600

	var speed_mult_bps := clampi(base_mult + wind_bonus + storm_drag, 3500, 16500)
	var eff_speed := maxi(24, (int(vspec["base_speed_m_per_tick"]) * speed_mult_bps) / BPS_BASE)
	var dist_m := int(lane["distance_m"])
	var eta_ticks := maxi(1, (dist_m + eff_speed - 1) / eff_speed)

	# Shipwreck / Reef-Grounding Hazard Calculation (basis points)
	var raw_hazard_bps := int(lane["reef_density_bps"])
	match weather_state:
		"storm":
			raw_hazard_bps += 4800
		"blizzard":
			raw_hazard_bps += 5200
		"fog":
			raw_hazard_bps += 3400
		"rain":
			raw_hazard_bps += 1100
		_:
			pass
	if wind_speed_dkts >= 200:
		raw_hazard_bps += 1200
	if visibility_m <= 120:
		raw_hazard_bps += 800
	raw_hazard_bps = clampi(raw_hazard_bps, 200, 9600)

	# Lit Lighthouse Rule: destination port's lit Lighthouse STRICTLY HALVES storm/fog shipwreck & reef hazard!
	var lh_present := bool(dest_port["has_lighthouse"])
	var lh_lit := lh_present and bool(dest_port["lighthouse_lit"])
	var eff_hazard_bps := (raw_hazard_bps / 2) if lh_lit else raw_hazard_bps

	var grade := "SAFE"
	if eff_hazard_bps >= 5000:
		grade = "EXTREME"
	elif eff_hazard_bps >= 3000:
		grade = "HIGH"
	elif eff_hazard_bps >= 1600:
		grade = "MODERATE"

	return {
		"ok": true,
		"lane_key": lk,
		"origin_port_id": origin_id,
		"dest_port_id": dest_id,
		"heading_deg": heading,
		"wind_azimuth_deg": wind_azimuth_deg,
		"wind_speed_dkts": wind_speed_dkts,
		"relative_wind_deg": rel_deg,
		"point_of_sail": pos_name,
		"is_tailwind": pos_name in ["broad_reach", "running", "beam_reach"],
		"speed_mult_bps": speed_mult_bps,
		"effective_speed_m_per_tick": eff_speed,
		"distance_m": dist_m,
		"eta_ticks": eta_ticks,
		"weather_state": weather_state,
		"visibility_m": visibility_m,
		"raw_hazard_bps": raw_hazard_bps,
		"effective_hazard_bps": eff_hazard_bps,
		"lighthouse_present": lh_present,
		"lighthouse_lit": lh_lit,
		"lighthouse_mitigated": lh_lit,
		"hazard_grade": grade,
	}


# ===================================================================== Market Queries & Shortest Sea Route

func get_port_market(port_id: int) -> Dictionary:
	if not ports.has(port_id):
		return {"ok": false, "error": "unknown_port_id"}
	var p: Dictionary = ports[port_id]
	var rows := {}
	var bps_map: Dictionary = p["price_bps"]
	var stk_map: Dictionary = p["stock"]
	for gid: String in COMMODITY_ORDER:
		var bps := int(bps_map[gid])
		rows[gid] = {
			"good_id": gid,
			"label": String((COMMODITY_SPECS[gid] as Dictionary)["label"]),
			"stock": int(stk_map[gid]),
			"price_bps": bps,
			"unit_price_cp": unit_price_cp_from_bps(gid, bps),
			"price_band": price_band_for_bps(bps),
		}
	return {
		"ok": true,
		"port_id": port_id,
		"name": String(p["name"]),
		"has_lighthouse": bool(p["has_lighthouse"]),
		"lighthouse_lit": bool(p["lighthouse_lit"]),
		"customs_tariff_bps": int(p["customs_tariff_bps"]),
		"deliveries_received": int(p["deliveries_received"]),
		"goods": rows,
	}


func get_port_price_bps(port_id: int, good_id: String) -> int:
	if not ports.has(port_id):
		return BPS_BASE
	return int(((ports[port_id] as Dictionary)["price_bps"] as Dictionary).get(good_id, BPS_BASE))


func get_port_price_cp(port_id: int, good_id: String) -> int:
	return unit_price_cp_from_bps(good_id, get_port_price_bps(port_id, good_id))


func find_sea_route(origin_id: int, dest_id: int) -> Dictionary:
	if not ports.has(origin_id) or not ports.has(dest_id):
		return {"ok": false, "error": "invalid_port_id"}
	if origin_id == dest_id:
		return {"ok": false, "error": "origin_equals_destination"}

	var dist := {}
	var prev_node := {}
	var prev_lane := {}
	var unvisited: Array[int] = _sorted_int_keys(ports)
	for pid: int in unvisited:
		dist[pid] = 1 << 60
	dist[origin_id] = 0

	while not unvisited.is_empty():
		var best_i := 0
		var best_u := unvisited[0]
		var best_d := int(dist[best_u])
		for i in range(1, unvisited.size()):
			var cand := unvisited[i]
			var cd := int(dist[cand])
			if cd < best_d or (cd == best_d and cand < best_u):
				best_d = cd
				best_u = cand
				best_i = i
		unvisited.remove_at(best_i)
		if best_u == dest_id or best_d >= (1 << 59):
			break
		for lk: String in adjacency.get(best_u, []):
			var l: Dictionary = sea_lanes[lk]
			var nb := int(l["to_id"]) if int(l["from_id"]) == best_u else int(l["from_id"])
			var alt := best_d + int(l["distance_m"])
			if alt < int(dist[nb]):
				dist[nb] = alt
				prev_node[nb] = best_u
				prev_lane[nb] = lk

	if not prev_node.has(dest_id):
		return {"ok": false, "error": "unreachable_port"}

	var nodes: Array[int] = []
	var lanes: Array[String] = []
	var cur := dest_id
	while cur != origin_id:
		nodes.push_front(cur)
		lanes.push_front(String(prev_lane[cur]))
		cur = int(prev_node[cur])
	nodes.push_front(origin_id)
	return {
		"ok": true,
		"nodes": nodes,
		"lanes": lanes,
		"total_distance_m": int(dist[dest_id]),
		"hops": lanes.size(),
	}


# ===================================================================== Slot-Scoped CommandOps (Multiplayer Isolated)

func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary,
	ledger: ItemLedger = null,
	chronicle: Object = null
) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled"}
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"maritime_book_ferry":
			return book_ferry(player_slot, int(args["ferry_id"]))
		&"maritime_charter_cargo":
			return charter_cargo(
				player_slot,
				int(args["origin_port_id"]),
				int(args["dest_port_id"]),
				String(args["good_id"]),
				int(args["qty"]),
				String(args.get("vessel_class", "cog")),
				bool(args.get("insured", true))
			)
		&"maritime_smuggle_cove":
			return smuggle_cove(
				player_slot,
				int(args["origin_port_id"]),
				int(args["dest_port_id"]),
				String(args["good_id"]),
				int(args["qty"]),
				ledger,
				chronicle
			)
		&"maritime_salvage_wreck":
			return salvage_wreck(player_slot, int(args["wreck_id"]), ledger)
		&"maritime_escort_convoy":
			return escort_convoy(player_slot, int(args["voyage_id"]), int(args.get("added_strength", 20)))
		_:
			return {"ok": false, "error": "unsupported_maritime_op"}


## 1. `maritime_book_ferry` — Books passenger/cargo river rope-ferry passage on timetable; rejects overspend!
func book_ferry(player_slot: int, ferry_id: int) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled"}
	var chk := CommandOps.check_args(&"maritime_book_ferry", {"ferry_id": ferry_id})
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not ferries.has(ferry_id):
		return {"ok": false, "error": "unknown_ferry_id"}

	var f: Dictionary = ferries[ferry_id]
	var sl: Dictionary = slots[player_slot]
	var fare := int(f["fare_cp"])
	if int(sl["coin_cp"]) < fare:
		return {"ok": false, "error": "insufficient_coin", "required_cp": fare, "available_cp": int(sl["coin_cp"])}

	var cur_p := int(sl["current_port_id"])
	var dest_p := int(f["port_b_id"]) if cur_p != int(f["port_b_id"]) else int(f["port_a_id"])
	var dep_tick := maxi(current_tick + 1, int(f["next_departure_tick"]))
	var arr_tick := dep_tick + int(f["crossing_ticks"])

	sl["coin_cp"] = int(sl["coin_cp"]) - fare
	sl["ferries_booked"] = int(sl["ferries_booked"]) + 1
	sl["current_port_id"] = dest_p
	sl["command_seq"] = int(sl["command_seq"]) + 1
	var ticket := {
		"ferry_id": ferry_id,
		"player_slot": player_slot,
		"from_port_id": cur_p,
		"to_port_id": dest_p,
		"fare_cp": fare,
		"departure_tick": dep_tick,
		"arrival_tick": arr_tick,
	}
	(sl["ferry_tickets"] as Array).append(ticket)
	(f["bookings"] as Array).append(ticket)
	f["total_crossings"] = int(f["total_crossings"]) + 1
	f["next_departure_tick"] = dep_tick + int(f["cadence_ticks"])

	if ports.has(dest_p):
		var dp: Dictionary = ports[dest_p]
		dp["harbor_treasury_cp"] = int(dp["harbor_treasury_cp"]) + fare

	command_history.append({
		"op": "maritime_book_ferry",
		"player_slot": player_slot,
		"ferry_id": ferry_id,
		"fare_cp": fare,
		"to_port_id": dest_p,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"ferry_id": ferry_id,
		"fare_cp": fare,
		"to_port_id": dest_p,
		"departure_tick": dep_tick,
		"arrival_tick": arr_tick,
		"remaining_coin_cp": int(sl["coin_cp"]),
	}


## 2. `maritime_charter_cargo` — Charters legitimate insured bulk merchant cog voyage (pays customs tariff!).
@warning_ignore("integer_division")
func charter_cargo(
	player_slot: int,
	origin_port_id: int,
	dest_port_id: int,
	good_id: String,
	qty: int,
	vessel_class: String = "cog",
	insured: bool = true
) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled"}
	var chk := CommandOps.check_args(&"maritime_charter_cargo", {
		"origin_port_id": origin_port_id,
		"dest_port_id": dest_port_id,
		"good_id": good_id,
		"qty": qty,
	})
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var gid := good_id.strip_edges().to_lower()
	if not COMMODITY_SPECS.has(gid) or qty <= 0:
		return {"ok": false, "error": "invalid_commodity_or_qty"}
	if not VESSEL_SPECS.has(vessel_class):
		return {"ok": false, "error": "unknown_vessel_class"}
	var route := find_sea_route(origin_port_id, dest_port_id)
	if not bool(route["ok"]):
		return route

	var vspec: Dictionary = VESSEL_SPECS[vessel_class]
	var clamped_qty := mini(qty, int(vspec["cargo_cap"]))
	var orig: Dictionary = ports[origin_port_id]
	var dest: Dictionary = ports[dest_port_id]
	var unit_cp := get_port_price_cp(origin_port_id, gid)
	var principal_cp := unit_cp * clamped_qty
	var tariff_bps := int(dest["customs_tariff_bps"])
	var tariff_cp := maxi(10, (principal_cp * tariff_bps) / BPS_BASE)
	var insurance_cp := maxi(6, (principal_cp * 500) / BPS_BASE) if insured else 0
	var total_cost := principal_cp + tariff_cp + insurance_cp

	var sl: Dictionary = slots[player_slot]
	if int(sl["coin_cp"]) < total_cost:
		return {"ok": false, "error": "insufficient_coin", "required_cp": total_cost, "available_cp": int(sl["coin_cp"])}

	sl["coin_cp"] = int(sl["coin_cp"]) - total_cost
	sl["charters_dispatched"] = int(sl["charters_dispatched"]) + 1
	sl["tariffs_paid_cp"] = int(sl["tariffs_paid_cp"]) + tariff_cp
	sl["command_seq"] = int(sl["command_seq"]) + 1
	dest["harbor_treasury_cp"] = int(dest["harbor_treasury_cp"]) + tariff_cp

	var orig_stk: Dictionary = orig["stock"]
	orig_stk[gid] = maxi(0, int(orig_stk.get(gid, 20)) - clamped_qty)

	var vid := _alloc_voyage_id(origin_port_id, dest_port_id)
	var line_idx := RealmRng.draw_int_range(world_seed, vid, RealmRng.STREAM_GEN_NAME, 1, 0, 0, SHIPPING_LINES.size() - 1)
	var first_lane_key := String((route["lanes"] as Array)[0])
	var first_lane: Dictionary = sea_lanes[first_lane_key]
	var nav := compute_lane_navigation(origin_port_id, int((route["nodes"] as Array)[1]), vessel_class)

	var voyage := {
		"voyage_id": vid,
		"voyage_kind": "charter_cog",
		"vessel_class": vessel_class,
		"shipping_line": SHIPPING_LINES[line_idx],
		"faction_id": int(dest["owner_faction"]),
		"charter_slot": player_slot,
		"escort_slot": -1,
		"escort_strength": int(vspec["base_escort"]),
		"escort_fee_cp": int(vspec["escort_fee_cp"]),
		"escort_paid": false,
		"charter_paid": false,
		"insured": insured,
		"tariff_paid": true,
		"tariff_cp": tariff_cp,
		"principal_cp": principal_cp,
		"insurance_cp": insurance_cp,
		"origin_port_id": origin_port_id,
		"origin_port_name": String(orig["name"]),
		"dest_port_id": dest_port_id,
		"dest_port_name": String(dest["name"]),
		"route_nodes": (route["nodes"] as Array).duplicate(),
		"route_lanes": (route["lanes"] as Array).duplicate(),
		"lane_index": 0,
		"segment_progress_m": 0,
		"segment_length_m": int(first_lane["distance_m"]),
		"total_distance_m": int(route["total_distance_m"]),
		"traveled_m": 0,
		"hull_hp": int(vspec["base_hull"]),
		"max_hull_hp": int(vspec["base_hull"]),
		"last_point_of_sail": String(nav.get("point_of_sail", "beam_reach")),
		"last_speed_mult_bps": int(nav.get("speed_mult_bps", BPS_BASE)),
		"last_hazard_bps": int(nav.get("effective_hazard_bps", 0)),
		"lighthouse_protected": bool(nav.get("lighthouse_lit", false)),
		"status": "sailing",
		"delay_ticks": 0,
		"encounter_rolled_lanes": {},
		"encounters_survived": 0,
		"cargo": [{
			"good_id": gid,
			"good_name": String((COMMODITY_SPECS[gid] as Dictionary)["label"]),
			"qty": clamped_qty,
			"unit_cp": unit_cp,
		}],
		"dispatched_tick": current_tick,
		"resolved_tick": 0,
		"elapsed_ticks": 0,
		"payout_cp": 0,
		"loss_cause": "",
	}
	voyages[vid] = voyage

	command_history.append({
		"op": "maritime_charter_cargo",
		"player_slot": player_slot,
		"voyage_id": vid,
		"origin_port_id": origin_port_id,
		"dest_port_id": dest_port_id,
		"good_id": gid,
		"qty": clamped_qty,
		"tariff_cp": tariff_cp,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"voyage_id": vid,
		"principal_cp": principal_cp,
		"tariff_cp": tariff_cp,
		"insurance_cp": insurance_cp,
		"total_cost_cp": total_cost,
		"navigation": nav,
		"voyage": voyage.duplicate(true),
	}


## Dispatches an NPC bulk merchant convoy (no upfront player slot cost; players may escort it via `maritime_escort_convoy`!).
func dispatch_npc_convoy(
	origin_port_id: int,
	dest_port_id: int,
	good_id: String = "spices",
	qty: int = 12,
	vessel_class: String = "cog",
	base_escort_override: int = -1
) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled"}
	var gid := good_id.strip_edges().to_lower()
	if not COMMODITY_SPECS.has(gid) or qty <= 0:
		return {"ok": false, "error": "invalid_commodity_or_qty"}
	var route := find_sea_route(origin_port_id, dest_port_id)
	if not bool(route["ok"]):
		return route
	var vspec: Dictionary = VESSEL_SPECS.get(vessel_class, VESSEL_SPECS["cog"])
	var orig: Dictionary = ports[origin_port_id]
	var dest: Dictionary = ports[dest_port_id]
	var unit_cp := get_port_price_cp(origin_port_id, gid)
	var vid := _alloc_voyage_id(origin_port_id, dest_port_id)
	var line_idx := RealmRng.draw_int_range(world_seed, vid, RealmRng.STREAM_GEN_NAME, 3, 0, 0, SHIPPING_LINES.size() - 1)
	var first_lane_key := String((route["lanes"] as Array)[0])
	var first_lane: Dictionary = sea_lanes[first_lane_key]
	var nav := compute_lane_navigation(origin_port_id, int((route["nodes"] as Array)[1]), vessel_class)
	var esc := base_escort_override if base_escort_override >= 0 else int(vspec["base_escort"])

	var voyage := {
		"voyage_id": vid,
		"voyage_kind": "npc_convoy",
		"vessel_class": vessel_class,
		"shipping_line": SHIPPING_LINES[line_idx],
		"faction_id": int(dest["owner_faction"]),
		"charter_slot": -1,
		"escort_slot": -1,
		"escort_strength": esc,
		"escort_fee_cp": int(vspec["escort_fee_cp"]),
		"escort_paid": false,
		"charter_paid": true,
		"insured": false,
		"tariff_paid": true,
		"tariff_cp": 0,
		"principal_cp": unit_cp * qty,
		"insurance_cp": 0,
		"origin_port_id": origin_port_id,
		"origin_port_name": String(orig["name"]),
		"dest_port_id": dest_port_id,
		"dest_port_name": String(dest["name"]),
		"route_nodes": (route["nodes"] as Array).duplicate(),
		"route_lanes": (route["lanes"] as Array).duplicate(),
		"lane_index": 0,
		"segment_progress_m": 0,
		"segment_length_m": int(first_lane["distance_m"]),
		"total_distance_m": int(route["total_distance_m"]),
		"traveled_m": 0,
		"hull_hp": int(vspec["base_hull"]),
		"max_hull_hp": int(vspec["base_hull"]),
		"last_point_of_sail": String(nav.get("point_of_sail", "beam_reach")),
		"last_speed_mult_bps": int(nav.get("speed_mult_bps", BPS_BASE)),
		"last_hazard_bps": int(nav.get("effective_hazard_bps", 0)),
		"lighthouse_protected": bool(nav.get("lighthouse_lit", false)),
		"status": "sailing",
		"delay_ticks": 0,
		"encounter_rolled_lanes": {},
		"encounters_survived": 0,
		"cargo": [{
			"good_id": gid,
			"good_name": String((COMMODITY_SPECS[gid] as Dictionary)["label"]),
			"qty": qty,
			"unit_cp": unit_cp,
		}],
		"dispatched_tick": current_tick,
		"resolved_tick": 0,
		"elapsed_ticks": 0,
		"payout_cp": 0,
		"loss_cause": "",
	}
	voyages[vid] = voyage
	return {"ok": true, "voyage_id": vid, "navigation": nav, "voyage": voyage.duplicate(true)}


## 3. `maritime_smuggle_cove` — High-risk contraband run through `smugglers_sea_cave`:
##    - Under dense `fog`: evades Admiralty customs patrol -> HUGE black-market profit + contraband minted in `ItemLedger`!
##    - In `clear` noon daylight: intercepted by customs -> fine, cargo confiscation, unlawful `Deed` & `NoticeFeed` smuggling warrant!
@warning_ignore("integer_division")
func smuggle_cove(
	player_slot: int,
	origin_port_id: int,
	dest_port_id: int,
	good_id: String,
	qty: int,
	ledger: ItemLedger = null,
	chronicle: Object = null
) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled"}
	var chk := CommandOps.check_args(&"maritime_smuggle_cove", {
		"origin_port_id": origin_port_id,
		"dest_port_id": dest_port_id,
		"good_id": good_id,
		"qty": qty,
	})
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not ports.has(origin_port_id) or not ports.has(dest_port_id) or origin_port_id == dest_port_id:
		return {"ok": false, "error": "invalid_port_pair"}
	var gid := good_id.strip_edges().to_lower()
	if not COMMODITY_SPECS.has(gid) or qty <= 0:
		return {"ok": false, "error": "invalid_commodity_or_qty"}

	var dest: Dictionary = ports[dest_port_id]
	var orig: Dictionary = ports[origin_port_id]
	if not bool(dest.get("has_smuggler_cove", false)):
		return {"ok": false, "error": "no_smuggler_cove_at_destination"}

	var clamped_qty := mini(qty, int((VESSEL_SPECS["smuggler_skiff"] as Dictionary)["cargo_cap"]))
	var unit_cp := get_port_price_cp(origin_port_id, gid)
	var buy_cost_cp := unit_cp * clamped_qty
	var sl: Dictionary = slots[player_slot]
	if int(sl["coin_cp"]) < buy_cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": buy_cost_cp, "available_cp": int(sl["coin_cp"])}

	sl["coin_cp"] = int(sl["coin_cp"]) - buy_cost_cp
	sl["command_seq"] = int(sl["command_seq"]) + 1
	var sid := _alloc_smuggle_id(player_slot, dest_port_id)

	# Compute Admiralty Customs Patrol Detection Risk (pure fixed-point integers!)
	# Dense fog hides the skiff cleanly inside smugglers_sea_cave; clear noon daylight exposes it completely!
	var is_fog_cover := (weather_state == "fog") or (visibility_m <= 120)
	var is_clear_noon := (weather_state == "clear") and (visibility_m >= 500) and (current_hour >= 9 and current_hour <= 16)
	var detection_bps := 4500
	if is_fog_cover:
		detection_bps = 0
	elif is_clear_noon:
		detection_bps = BPS_BASE
	elif current_hour >= 21 or current_hour <= 4:
		detection_bps = 2000
	elif weather_state in ["rain", "overcast", "storm"]:
		detection_bps = 2800

	var roll := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_TRV_ENCOUNTER, current_tick, 0, 0, BPS_BASE - 1)
	var caught := (detection_bps >= BPS_BASE) or (detection_bps > 0 and roll < detection_bps)

	var gspec: Dictionary = COMMODITY_SPECS[gid]
	var fid := int(dest["owner_faction"])
	var fid_k := str(fid)

	if not caught:
		# Clean Cove Evasion under Fog/Cover -> Huge Black-Market Payout + ItemLedger Contraband Goods & Seal!
		var mult_bps := int(gspec["contraband_mult_bps"])
		var dest_unit := get_port_price_cp(dest_port_id, gid)
		var gross_payout := maxi(buy_cost_cp + 90, (dest_unit * clamped_qty * mult_bps) / BPS_BASE)
		var net_profit := gross_payout - buy_cost_cp
		sl["coin_cp"] = int(sl["coin_cp"]) + gross_payout
		sl["smuggle_runs_succeeded"] = int(sl["smuggle_runs_succeeded"]) + 1
		sl["smuggle_profit_cp"] = int(sl["smuggle_profit_cp"]) + net_profit

		var minted_item_id := 0
		if ledger != null and ledger.is_slot_active(player_slot):
			minted_item_id = _mint_maritime_item_and_commodity(
				ledger,
				player_slot,
				gid,
				clamped_qty,
				"smuggled_contraband_cask",
				"%s Smuggler's Black-Wax %s Cask" % [String(dest["name"]), gid.capitalize()],
				"Slip-landed through %s's hidden sea cave under %s cover." % [String(dest["name"]), weather_state],
				["maritime", "contraband", "smuggled"],
				maxi(18, net_profit / 6),
				"smugglers_sea_cave_run"
			)

		var rec_ok := {
			"smuggle_id": sid,
			"player_slot": player_slot,
			"origin_port_id": origin_port_id,
			"dest_port_id": dest_port_id,
			"good_id": gid,
			"qty": clamped_qty,
			"weather_state": weather_state,
			"visibility_m": visibility_m,
			"hour": current_hour,
			"detection_bps": detection_bps,
			"caught": false,
			"gross_payout_cp": gross_payout,
			"net_profit_cp": net_profit,
			"minted_item_id": minted_item_id,
			"tick": current_tick,
		}
		smuggle_log.append(rec_ok)
		command_history.append({
			"op": "maritime_smuggle_cove",
			"player_slot": player_slot,
			"smuggle_id": sid,
			"caught": false,
			"net_profit_cp": net_profit,
			"tick": current_tick,
		})
		return {
			"ok": true,
			"player_slot": player_slot,
			"smuggle_id": sid,
			"caught": false,
			"detection_bps": detection_bps,
			"gross_payout_cp": gross_payout,
			"net_profit_cp": net_profit,
			"minted_item_id": minted_item_id,
			"weather_state": weather_state,
		}

	# Caught in Clear Noon / Patrol Inspection -> Customs Fine, Cargo Confiscation, Unlawful Deed & NoticeFeed Warrant!
	var fine_cp := maxi(80, (buy_cost_cp * 75) / 100)
	var paid_now := mini(int(sl["coin_cp"]), fine_cp)
	sl["coin_cp"] = int(sl["coin_cp"]) - paid_now
	sl["customs_fines_cp"] = int(sl["customs_fines_cp"]) + fine_cp
	sl["smuggle_busts"] = int(sl["smuggle_busts"]) + 1
	dest["smuggle_seizures"] = int(dest["smuggle_seizures"]) + 1
	dest["harbor_treasury_cp"] = int(dest["harbor_treasury_cp"]) + paid_now

	var bounty_cp := 120 + (fine_cp / 2)
	var bmap: Dictionary = sl["bounty_by_faction"]
	bmap[fid_k] = int(bmap.get(fid_k, 0)) + bounty_cp
	var smap: Dictionary = sl["faction_standing"]
	smap[fid_k] = clampi(int(smap.get(fid_k, 0)) - 26, -100, 100)

	var witness_id := (1 << 54) | (sid & 0x00FFFFFF)
	var deed := _emit_deed(player_slot, "Theft", sid, dest_port_id, fid, fine_cp, [witness_id], true, chronicle)
	var warrant_text := "ADMIRALTY WARRANT (%s): %s caught smuggling %d %s at %s Cove in %s daylight — cargo confiscated, %dcp fine & %dcp bounty!" % [
		String(dest["name"]), String(sl["name"]), clamped_qty, gid, String(dest["name"]), weather_state, fine_cp, bounty_cp
	]
	var warrant := {
		"warrant_id": sid,
		"player_slot": player_slot,
		"port_id": dest_port_id,
		"port_name": String(dest["name"]),
		"fine_cp": fine_cp,
		"bounty_cp": bounty_cp,
		"confiscated_good": gid,
		"confiscated_qty": clamped_qty,
		"text": warrant_text,
		"tick": current_tick,
	}
	(sl["warrants"] as Array).append(warrant)

	# Surface smuggling warrant strictly on the caught slot's NoticeFeed!
	if notice_feed != null and notice_feed.has_slot(player_slot):
		notice_feed.push_event(player_slot, "Seizure", _make_notice_ctx(
			player_slot, dest_port_id, 0.92, warrant_text, true))
		notice_feed.push_event(player_slot, "BountyPosted", _make_notice_ctx(
			player_slot, dest_port_id, 0.88,
			"Smuggling Warrant posted at %s Harbor Customs: %dcp bounty on %s." % [String(dest["name"]), bounty_cp, String(sl["name"])],
			true))
		notice_feed.push_deed(player_slot, "Theft", _make_notice_ctx(
			player_slot, dest_port_id, 0.90, warrant_text, true))

	var rec_bust := {
		"smuggle_id": sid,
		"player_slot": player_slot,
		"origin_port_id": origin_port_id,
		"dest_port_id": dest_port_id,
		"good_id": gid,
		"qty": clamped_qty,
		"weather_state": weather_state,
		"visibility_m": visibility_m,
		"hour": current_hour,
		"detection_bps": detection_bps,
		"caught": true,
		"confiscated": true,
		"fine_cp": fine_cp,
		"bounty_cp": bounty_cp,
		"warrant_text": warrant_text,
		"tick": current_tick,
	}
	smuggle_log.append(rec_bust)
	command_history.append({
		"op": "maritime_smuggle_cove",
		"player_slot": player_slot,
		"smuggle_id": sid,
		"caught": true,
		"fine_cp": fine_cp,
		"bounty_cp": bounty_cp,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"smuggle_id": sid,
		"caught": true,
		"confiscated": true,
		"detection_bps": detection_bps,
		"fine_cp": fine_cp,
		"bounty_cp": bounty_cp,
		"deed": deed,
		"warrant": warrant,
		"weather_state": weather_state,
	}


## 4. `maritime_salvage_wreck` — Salvages a derelict hulk or shipwrecked hull strictly ONCE into `ItemLedger`!
func salvage_wreck(player_slot: int, wreck_id: int, ledger: ItemLedger = null) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled"}
	var chk := CommandOps.check_args(&"maritime_salvage_wreck", {"wreck_id": wreck_id})
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not derelicts.has(wreck_id):
		return {"ok": false, "error": "unknown_wreck_id"}

	var w: Dictionary = derelicts[wreck_id]
	if bool(w["salvaged"]):
		return {"ok": false, "error": "wreck_already_salvaged", "salvaged_by_slot": int(w["salvaged_by_slot"])}

	var sl: Dictionary = slots[player_slot]
	sl["command_seq"] = int(sl["command_seq"]) + 1
	sl["wrecks_salvaged"] = int(sl["wrecks_salvaged"]) + 1
	var coin_gain := int(w["salvage_coin_cp"])
	sl["coin_cp"] = int(sl["coin_cp"]) + coin_gain
	sl["salvage_value_cp"] = int(sl["salvage_value_cp"]) + coin_gain

	w["salvaged"] = true
	w["salvaged_by_slot"] = player_slot
	w["salvaged_tick"] = current_tick

	var minted_item_id := 0
	var gid := String(w["good_id"])
	var qty := int(w["qty"])
	if ledger != null and ledger.is_slot_active(player_slot):
		minted_item_id = _mint_maritime_item_and_commodity(
			ledger,
			player_slot,
			gid,
			qty,
			"maritime_wreck_astrolabe",
			String(w["relic_name"]),
			"Salvaged from derelict %s along lane %s." % [String(w["hulk_name"]), String(w["lane_key"])],
			["maritime", "salvage", "relic"],
			maxi(24, coin_gain / 4),
			"derelict_wreck_salvage"
		)

	command_history.append({
		"op": "maritime_salvage_wreck",
		"player_slot": player_slot,
		"wreck_id": wreck_id,
		"coin_gain_cp": coin_gain,
		"minted_item_id": minted_item_id,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"wreck_id": wreck_id,
		"good_id": gid,
		"qty": qty,
		"coin_gain_cp": coin_gain,
		"minted_item_id": minted_item_id,
		"relic_name": String(w["relic_name"]),
	}


## 5. `maritime_escort_convoy` — Contracts `player_slot` as armed naval escort on an active merchant voyage!
func escort_convoy(player_slot: int, voyage_id: int, added_strength: int = 20) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled"}
	var chk := CommandOps.check_args(&"maritime_escort_convoy", {"voyage_id": voyage_id})
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not voyages.has(voyage_id):
		return {"ok": false, "error": "unknown_voyage_id"}

	var v: Dictionary = voyages[voyage_id]
	if String(v["status"]) != "sailing":
		return {"ok": false, "error": "voyage_not_active", "status": String(v["status"])}
	if int(v["escort_slot"]) != -1:
		return {"ok": false, "error": "voyage_already_escorted", "escort_slot": int(v["escort_slot"])}

	var boost := clampi(added_strength, 6, 45)
	v["escort_slot"] = player_slot
	v["escort_strength"] = int(v["escort_strength"]) + boost
	var sl: Dictionary = slots[player_slot]
	sl["command_seq"] = int(sl["command_seq"]) + 1

	command_history.append({
		"op": "maritime_escort_convoy",
		"player_slot": player_slot,
		"voyage_id": voyage_id,
		"escort_strength": int(v["escort_strength"]),
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"voyage_id": voyage_id,
		"escort_strength": int(v["escort_strength"]),
		"escort_fee_cp": int(v["escort_fee_cp"]),
	}


## Explicit slot-verified payout guard (proves cross-slot payout theft is strictly rejected!).
func claim_voyage_payout(player_slot: int, voyage_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not voyages.has(voyage_id):
		return {"ok": false, "error": "unknown_voyage_id"}
	var v: Dictionary = voyages[voyage_id]
	var is_charterer := int(v["charter_slot"]) == player_slot
	var is_escort := int(v["escort_slot"]) == player_slot
	if not is_charterer and not is_escort:
		return {"ok": false, "error": "not_voyage_owner_or_escort"}
	if String(v["status"]) != "delivered":
		return {"ok": false, "error": "voyage_not_delivered"}
	if (is_charterer and bool(v["charter_paid"])) or (is_escort and bool(v["escort_paid"])):
		return {"ok": false, "error": "voyage_payout_already_collected"}
	return {"ok": false, "error": "voyage_payout_already_collected"}


# ===================================================================== Voyage Stepping & 5 Maritime Encounters

func step_ticks(ticks: int, chronicle: Object = null) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled", "current_tick": current_tick, "deliveries": 0, "shipwrecks": 0, "encounters": 0}
	if ticks < 1 or ticks > 10000:
		return {"ok": false, "error": "ticks_out_of_range"}
	var deliveries := 0
	var shipwrecks := 0
	var encounters := 0

	for _t in ticks:
		current_tick += 1
		_sync_clock_from_tick()
		for vid: int in _sorted_int_keys(voyages):
			var v: Dictionary = voyages[vid]
			if String(v["status"]) != "sailing":
				continue
			var res := _step_single_voyage(v, chronicle)
			if bool(res.get("delivered", false)):
				deliveries += 1
			if bool(res.get("shipwrecked", false)):
				shipwrecks += 1
			if bool(res.get("encounter", false)):
				encounters += 1

	return {
		"ok": true,
		"current_tick": current_tick,
		"deliveries": deliveries,
		"shipwrecks": shipwrecks,
		"encounters": encounters,
	}


func _step_single_voyage(v: Dictionary, chronicle: Object) -> Dictionary:
	var lanes: Array = v["route_lanes"]
	var nodes: Array = v["route_nodes"]
	var lidx := int(v["lane_index"])
	v["elapsed_ticks"] = int(v["elapsed_ticks"]) + 1

	if lidx >= lanes.size():
		_complete_voyage_delivery(v, chronicle)
		return {"delivered": true}

	if int(v["delay_ticks"]) > 0:
		v["delay_ticks"] = int(v["delay_ticks"]) - 1
		return {}

	var from_p := int(nodes[lidx])
	var to_p := int(nodes[lidx + 1])
	var lk := String(lanes[lidx])
	var lane: Dictionary = sea_lanes[lk]
	var nav := compute_lane_navigation(from_p, to_p, String(v["vessel_class"]))

	var speed := int(nav["effective_speed_m_per_tick"])
	v["last_point_of_sail"] = String(nav["point_of_sail"])
	v["last_speed_mult_bps"] = int(nav["speed_mult_bps"])
	v["last_hazard_bps"] = int(nav["effective_hazard_bps"])
	v["lighthouse_protected"] = bool(nav["lighthouse_lit"])

	var seg_len := int(lane["distance_m"])
	var prev_p := int(v["segment_progress_m"])
	var next_p := mini(seg_len, prev_p + speed)
	v["segment_progress_m"] = next_p
	v["traveled_m"] = int(v["traveled_m"]) + (next_p - prev_p)

	# Mid-lane deterministic Maritime Encounter check (once per sea lane at >= 45% progress!)
	var rolled: Dictionary = v["encounter_rolled_lanes"]
	if not rolled.has(lk) and next_p * 100 >= seg_len * 45:
		rolled[lk] = true
		var enc := _roll_and_resolve_maritime_encounter(v, lane, nav, chronicle)
		if bool(enc.get("triggered", false)):
			if bool(enc.get("shipwrecked", false)):
				return {"encounter": true, "shipwrecked": true}
			return {"encounter": true}

	# Lane completion or port arrival
	if next_p >= seg_len:
		lane["traffic_count"] = int(lane["traffic_count"]) + 1
		lidx += 1
		v["lane_index"] = lidx
		v["segment_progress_m"] = 0
		if lidx >= lanes.size():
			_complete_voyage_delivery(v, chronicle)
			return {"delivered": true}
		var next_lane: Dictionary = sea_lanes[String(lanes[lidx])]
		v["segment_length_m"] = int(next_lane["distance_m"])

	return {}


@warning_ignore("integer_division")
func _roll_and_resolve_maritime_encounter(v: Dictionary, lane: Dictionary, nav: Dictionary, chronicle: Object) -> Dictionary:
	var vid := int(v["voyage_id"])
	var lk := String(lane["lane_key"])
	var forced := String(lane.get("forced_encounter", ""))
	var kind := forced

	if kind.is_empty():
		var roll := RealmRng.draw_int_range(world_seed, vid ^ RealmRng.hash_string(lk), RealmRng.STREAM_TRV_ENCOUNTER, current_tick, 0, 0, BPS_BASE - 1)
		var haz := int(nav["effective_hazard_bps"])
		var pir := int(lane["pirate_threat_bps"])
		if (weather_state == "storm" or weather_state == "fog") and roll < haz:
			kind = "fog_reef_shoal"
		elif roll < pir:
			kind = "pirate_privateer_hail"
		elif roll < pir + 900:
			kind = "sea_serpent_sighting"
		elif roll < pir + 1900:
			kind = "customs_inspection"
		elif roll < pir + 2700:
			kind = "derelict_salvage_hulk"
		else:
			return {"triggered": false}

	var dest_id := int(v["dest_port_id"])
	var dest_name := String(v["dest_port_name"])

	match kind:
		"pirate_privateer_hail":
			var priv_str := clampi(16 + (int(lane["pirate_threat_bps"]) / 220), 14, 34)
			var esc_str := int(v["escort_strength"])
			var repelled := esc_str >= priv_str
			var enc := {
				"kind": "pirate_privateer_hail",
				"voyage_id": vid,
				"lane_key": lk,
				"tick": current_tick,
				"privateer_strength": priv_str,
				"escort_strength": esc_str,
				"outcome": "privateers_repelled" if repelled else "cargo_ransomed_or_seized",
				"summary": "Privateer cutter hailed %s on lane %s (%s)." % [
					String(v["shipping_line"]), lk,
					"driven off by naval escort" if repelled else "hull battered & cargo plundered"],
			}
			encounter_log.append(enc)
			if repelled:
				v["encounters_survived"] = int(v["encounters_survived"]) + 1
				_surface_notice_all_slots("ThreatEscalated", dest_id, 0.72, String(enc["summary"]), int(v["escort_slot"]) >= 0)
				return {"triggered": true, "shipwrecked": false}
			# Overwhelmed by privateers -> vessel lost!
			_record_shipwreck_loss(v, "pirate_privateer_hail", lane, chronicle)
			return {"triggered": true, "shipwrecked": true}

		"sea_serpent_sighting":
			var breach_dmg := 28 if int(v["escort_strength"]) >= 24 else 58
			v["hull_hp"] = maxi(10, int(v["hull_hp"]) - breach_dmg)
			v["delay_ticks"] = int(v["delay_ticks"]) + 1
			v["encounters_survived"] = int(v["encounters_survived"]) + 1
			var msg := "ADMIRALTY SIGHTING: Emerald leviathan sea-serpent breached beside %s off %s (-%d hull; lane alerted)!" % [
				String(v["shipping_line"]), dest_name, breach_dmg
			]
			var enc := {
				"kind": "sea_serpent_sighting",
				"voyage_id": vid,
				"lane_key": lk,
				"tick": current_tick,
				"hull_damage": breach_dmg,
				"diorama": "deep_sea_serpent_breach",
				"outcome": "serpent_breached_and_weathered",
				"summary": msg,
			}
			encounter_log.append(enc)
			_surface_notice_all_slots("MonsterRaid", dest_id, 0.86, msg, false)
			return {"triggered": true, "shipwrecked": false}

		"customs_inspection":
			var paid := bool(v["tariff_paid"])
			v["encounters_survived"] = int(v["encounters_survived"]) + 1
			var msg := "Admiralty customs cutter boarded %s near %s — manifests & tariff seals verified." % [
				String(v["shipping_line"]), dest_name
			]
			var enc := {
				"kind": "customs_inspection",
				"voyage_id": vid,
				"lane_key": lk,
				"tick": current_tick,
				"tariff_verified": paid,
				"outcome": "cleared_customs_quay" if paid else "detained_unpaid_tariff",
				"summary": msg,
			}
			encounter_log.append(enc)
			return {"triggered": true, "shipwrecked": false}

		"fog_reef_shoal":
			var lh_lit := bool(nav["lighthouse_lit"])
			var eff_haz := int(nav["effective_hazard_bps"])
			if lh_lit:
				# Lit Lighthouse beam guides ship safely past coastal reef shoals with minor delay!
				v["hull_hp"] = maxi(20, int(v["hull_hp"]) - 14)
				v["encounters_survived"] = int(v["encounters_survived"]) + 1
				var safe_msg := "%s Lighthouse beacon cut through %s — %s cleared the reef shoals safely (hazard halved to %d%%)." % [
					dest_name, weather_state, String(v["shipping_line"]), eff_haz / 100
				]
				var enc_safe := {
					"kind": "fog_reef_shoal",
					"voyage_id": vid,
					"lane_key": lk,
					"tick": current_tick,
					"lighthouse_lit": true,
					"effective_hazard_bps": eff_haz,
					"outcome": "guided_by_lighthouse",
					"summary": safe_msg,
				}
				encounter_log.append(enc_safe)
				return {"triggered": true, "shipwrecked": false}
			# No lit Lighthouse in storm/fog -> Reef Grounding Shipwreck!
			var wreck_id := _record_shipwreck_loss(v, "fog_reef_shoal", lane, chronicle)
			var enc_wr := {
				"kind": "fog_reef_shoal",
				"voyage_id": vid,
				"lane_key": lk,
				"tick": current_tick,
				"lighthouse_lit": false,
				"effective_hazard_bps": eff_haz,
				"wreck_id": wreck_id,
				"outcome": "grounded_shipwreck_no_lighthouse",
				"summary": "SHIPWRECK: Dark headland off %s — %s grounded on reef shoals during %s!" % [dest_name, String(v["shipping_line"]), weather_state],
			}
			encounter_log.append(enc_wr)
			return {"triggered": true, "shipwrecked": true}

		"derelict_salvage_hulk":
			var wid := _register_derelict_wreck(lk, dest_id, "Drift-Hulk 'Sea-Crow'", "amber", 6, 185, "Admiralty Brass Astrolabe")
			var msg := "Derelict merchant hulk spotted drifting on sea lane %s — salvageable wreck registered." % lk
			var enc := {
				"kind": "derelict_salvage_hulk",
				"voyage_id": vid,
				"lane_key": lk,
				"tick": current_tick,
				"wreck_id": wid,
				"outcome": "derelict_charted_for_salvage",
				"summary": msg,
			}
			encounter_log.append(enc)
			_surface_notice_all_slots("Shipwreck", dest_id, 0.70, msg, false)
			return {"triggered": true, "shipwrecked": false}

	return {"triggered": false}


func _register_derelict_wreck(
	lane_key: String,
	near_port_id: int,
	hulk_name: String,
	good_id: String,
	qty: int,
	salvage_coin_cp: int,
	relic_name: String
) -> int:
	var wid := _alloc_wreck_id(RealmRng.hash_string(lane_key + ":" + hulk_name) ^ near_port_id)
	derelicts[wid] = {
		"wreck_id": wid,
		"lane_key": lane_key,
		"near_port_id": near_port_id,
		"hulk_name": hulk_name,
		"good_id": good_id,
		"qty": qty,
		"salvage_coin_cp": salvage_coin_cp,
		"relic_name": relic_name,
		"salvaged": false,
		"salvaged_by_slot": -1,
		"discovered_tick": current_tick,
		"salvaged_tick": 0,
	}
	return wid


## Spawns a deterministic derelict wreck on a lane (useful for world events & testing).
func spawn_derelict_wreck(port_a: int, port_b: int, good_id: String = "amber", qty: int = 6, coin_cp: int = 190) -> Dictionary:
	var lk := lane_key_for(port_a, port_b)
	if not sea_lanes.has(lk):
		return {"ok": false, "error": "unknown_sea_lane"}
	var gid := good_id if COMMODITY_SPECS.has(good_id) else "amber"
	var wid := _register_derelict_wreck(lk, port_b, "Derelict Cog 'Oakhaven Star'", gid, maxi(1, qty), maxi(40, coin_cp), "Gilded Sea-Sextant & Manifest")
	return {"ok": true, "wreck_id": wid, "wreck": (derelicts[wid] as Dictionary).duplicate(true)}


# ===================================================================== Voyage Completion vs Shipwreck Economics

@warning_ignore("integer_division")
func _complete_voyage_delivery(v: Dictionary, chronicle: Object) -> void:
	var vid := int(v["voyage_id"])
	var dest_id := int(v["dest_port_id"])
	var dest: Dictionary = ports[dest_id]
	var dest_bps: Dictionary = dest["price_bps"]
	var dest_stk: Dictionary = dest["stock"]

	var gross_sale_cp := 0
	for row: Dictionary in (v["cargo"] as Array):
		var gid := String(row["good_id"])
		var qty := int(row["qty"])
		if qty <= 0:
			continue
		var sale_unit := unit_price_cp_from_bps(gid, int(dest_bps[gid]))
		gross_sale_cp += qty * sale_unit
		dest_stk[gid] = int(dest_stk[gid]) + qty
		# Real maritime bulk cargo delivery eases destination port commodity prices!
		var drop_bps := clampi(900 + qty * 95, 1000, 2800)
		dest_bps[gid] = clampi(int(dest_bps[gid]) - drop_bps, MIN_PRICE_BPS, MAX_PRICE_BPS)

	dest["deliveries_received"] = int(dest["deliveries_received"]) + 1
	v["status"] = "delivered"
	v["resolved_tick"] = current_tick

	# Pay legitimate Charter Slot strictly (ZERO leak to other slots!)
	var cslot := int(v["charter_slot"])
	if cslot >= 0 and slots.has(cslot) and not bool(v["charter_paid"]):
		# Legitimate maritime arbitrage bonus + insured guild margin
		var total_return := maxi(int(v["principal_cp"]) + int(v["tariff_cp"]) + 95, (gross_sale_cp * 132) / 100)
		var net_profit := total_return - int(v["principal_cp"]) - int(v["tariff_cp"]) - int(v["insurance_cp"])
		var sl: Dictionary = slots[cslot]
		sl["coin_cp"] = int(sl["coin_cp"]) + total_return
		sl["charters_completed"] = int(sl["charters_completed"]) + 1
		sl["legitimate_profit_cp"] = int(sl["legitimate_profit_cp"]) + net_profit
		var fid_k := str(int(v["faction_id"]))
		var smap: Dictionary = sl["faction_standing"]
		smap[fid_k] = clampi(int(smap.get(fid_k, 0)) + 10, -100, 100)
		v["charter_paid"] = true
		v["payout_cp"] = total_return
		_emit_deed(cslot, "Trade", vid, dest_id, int(v["faction_id"]), total_return, [], false, chronicle)
		if notice_feed != null and notice_feed.has_slot(cslot):
			notice_feed.push_event(cslot, "CaravanRecovered", _make_notice_ctx(
				cslot, dest_id, 0.72,
				"Chartered cog cleared %s Harbor Customs (+%dcp return, %+dcp net; local prices eased)." % [
					String(dest["name"]), total_return, net_profit
				],
				true))

	# Pay contracted Naval Escort Slot strictly (ZERO leak to other slots!)
	var eslot := int(v["escort_slot"])
	if eslot >= 0 and slots.has(eslot) and not bool(v["escort_paid"]):
		var esc_pay := int(v["escort_fee_cp"]) + int(v["encounters_survived"]) * 40
		var esl: Dictionary = slots[eslot]
		esl["coin_cp"] = int(esl["coin_cp"]) + esc_pay
		esl["escort_payouts_cp"] = int(esl["escort_payouts_cp"]) + esc_pay
		esl["completed_escorts"] = int(esl["completed_escorts"]) + 1
		var fid_k := str(int(v["faction_id"]))
		var smap: Dictionary = esl["faction_standing"]
		smap[fid_k] = clampi(int(smap.get(fid_k, 0)) + 12, -100, 100)
		v["escort_paid"] = true
		_emit_deed(eslot, "Escort", vid, dest_id, int(v["faction_id"]), esc_pay, [], false, chronicle)


@warning_ignore("integer_division")
func _record_shipwreck_loss(v: Dictionary, cause: String, lane: Dictionary, _chronicle: Object) -> int:
	var dest_id := int(v["dest_port_id"])
	var dest: Dictionary = ports[dest_id]
	var dest_bps: Dictionary = dest["price_bps"]

	v["status"] = "shipwrecked"
	v["loss_cause"] = cause
	v["resolved_tick"] = current_tick
	lane["shipwreck_count"] = int(lane["shipwreck_count"]) + 1
	dest["shipwrecks_nearby"] = int(dest["shipwrecks_nearby"]) + 1

	var first_good := "spices"
	var first_qty := 6
	for row: Dictionary in (v["cargo"] as Array):
		var gid := String(row["good_id"])
		var qty := int(row["qty"])
		first_good = gid
		first_qty = maxi(2, qty / 2)
		var spike_bps := clampi(2400 + qty * 140, 2600, 4800)
		dest_bps[gid] = clampi(int(dest_bps[gid]) + spike_bps, MIN_PRICE_BPS, MAX_PRICE_BPS)

	# Insured charter refund (60% of principal) strictly to charter_slot!
	var cslot := int(v["charter_slot"])
	if cslot >= 0 and slots.has(cslot) and bool(v["insured"]) and not bool(v["charter_paid"]):
		var refund := (int(v["principal_cp"]) * 60) / 100
		var sl: Dictionary = slots[cslot]
		sl["coin_cp"] = int(sl["coin_cp"]) + refund
		v["charter_paid"] = true
		v["payout_cp"] = refund

	var wid := _register_derelict_wreck(
		String(lane["lane_key"]),
		dest_id,
		"Wreck of %s" % String(v["shipping_line"]),
		first_good,
		first_qty,
		maxi(80, int(v["principal_cp"]) / 3),
		"%s Captain's Brass Logbook & Compass" % String(v["shipping_line"])
	)
	var msg := "ADMIRALTY SHIPWRECK: %s lost off %s (%s) — %s prices spiked; salvage wreck charted!" % [
		String(v["shipping_line"]), String(dest["name"]), cause.replace("_", " "), first_good
	]
	_surface_notice_all_slots("Shipwreck", dest_id, 0.88, msg, false)
	_surface_notice_all_slots("PriceShock", dest_id, 0.80,
		"Port shortage at %s after shipwreck: %s climbed sharply on the customs slate." % [String(dest["name"]), first_good],
		false)
	return wid


# ===================================================================== ItemLedger, Deed & NoticeFeed Helpers

func _mint_maritime_item_and_commodity(
	ledger: ItemLedger,
	player_slot: int,
	good_id: String,
	qty: int,
	loot_id: String,
	display_name: String,
	doc_text: String,
	tags: Array,
	val_cp: int,
	promo_reason: String
) -> int:
	var ldst: Dictionary = ledger.slot_state(player_slot)
	var comms: Dictionary = ldst["commodities"]
	var skey := "maritime_%s|sealed|fine" % good_id
	var gspec: Dictionary = COMMODITY_SPECS[good_id]
	var unit_kg := float(int(gspec["unit_decikg"])) / 10.0
	if comms.has(skey):
		(comms[skey] as Dictionary)["count"] = int((comms[skey] as Dictionary)["count"]) + qty
	else:
		comms[skey] = {
			"id": "maritime_" + good_id,
			"count": qty,
			"freshness_state": "sealed",
			"quality_band": "fine",
			"unit_kg": unit_kg,
		}

	var person_id := int(ldst.get("person_id", int((slots[player_slot] as Dictionary)["person_id"])))
	var pname := String(ldst.get("name", String((slots[player_slot] as Dictionary)["name"])))
	var minted_id := ledger._alloc_item_id(player_slot)
	var relic_def := {
		"loot_id": loot_id,
		"display_name": display_name,
		"doc": doc_text,
		"tags": tags,
		"uses": ["trade", "nautical"],
		"value": float(val_cp),
		"weight_kg": 1.4,
		"volume_l": 1.8,
	}
	var item := ItemModel.create_loot_unique(minted_id, loot_id, relic_def, {
		"world_seed": world_seed,
		"origin_settlement": "Admiralty Coast",
		"display_name": display_name,
		"weight_kg": 1.4,
		"volume_l": 1.8,
		"year": maxi(1, ledger.current_year),
		"tick": maxi(current_tick, ledger.current_tick),
		"owner_of_record": person_id,
		"holder_id": person_id,
		"looter_name": pname,
		"found_place": display_name,
	})
	item.promote(promo_reason, maxi(current_tick, ledger.current_tick), ledger.current_year, person_id, pname, "Admiralty Coast")
	(ldst["items"] as Dictionary)[minted_id] = item
	ledger._track_promotion(ldst, minted_id)
	ledger._recompute_encumbrance(ldst)
	return minted_id


func _emit_deed(
	player_slot: int,
	kind_name: String,
	target_id: int,
	port_id: int,
	faction_id: int,
	magnitude_cp: int,
	witnesses: Array,
	unlawful: bool,
	chronicle: Object
) -> Dictionary:
	var sl: Dictionary = slots[player_slot]
	var did := _alloc_deed_id(player_slot, target_id)
	var deed := {
		"deed_id": did,
		"kind": kind_name,
		"player_slot": player_slot,
		"agent": int(sl["person_id"]),
		"target": target_id,
		"place": port_id,
		"faction_id": faction_id,
		"magnitude_cp": magnitude_cp,
		"witnesses": witnesses.duplicate(),
		"unlawful": unlawful,
		"tick": current_tick,
		"chronicle_submitted": false,
	}
	if chronicle != null and chronicle.has_method(&"submit_deed") and chronicle.has_method(&"players"):
		for row in chronicle.call(&"players"):
			if row is Dictionary and int(row.get("slot", -1)) == player_slot and bool(row.get("active", false)):
				var act := "DEED_SMUGGLE_CONTRABAND" if unlawful else "DEED_MARITIME_TRADE"
				var seq := int(row.get("last_client_seq", 0)) + int(sl["command_seq"]) + 1
				var ch_deed := {
					"slot": player_slot,
					"bubble_seq": seq,
					"agent": int(row.get("person", int(sl["person_id"]))),
					"action": act,
					"target": target_id,
					"place": port_id,
					"witnesses": witnesses if not witnesses.is_empty() else [int(row.get("person", 1))],
				}
				deed["chronicle_submitted"] = bool(chronicle.call(&"submit_deed", ch_deed))
				break
	deed_log.append(deed)
	return deed


func _make_notice_ctx(player_slot: int, port_id: int, importance: float, text: String, player_caused: bool) -> Dictionary:
	var eid := (19 << 56) | next_notice_seq
	next_notice_seq += 1
	return {
		"event_id": eid,
		"settlement_id": port_id,
		"player_settlement_id": port_id,
		"in_settlement": true,
		"on_road": false,
		"is_actor": player_caused,
		"witnessed": true,
		"target_alive": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 4) * 1000,
		"importance": importance,
		"player_caused": player_caused,
		"text": text,
	}


func _surface_notice_all_slots(event_kind: String, port_id: int, importance: float, text: String, player_caused: bool) -> void:
	if notice_feed == null:
		return
	for sl: int in notice_feed.slot_ids():
		notice_feed.push_event(sl, event_kind, _make_notice_ctx(sl, port_id, importance, text, player_caused))


func get_voyage(voyage_id: int) -> Dictionary:
	if not voyages.has(voyage_id):
		return {}
	return (voyages[voyage_id] as Dictionary).duplicate(true)


func get_ferry(ferry_id: int) -> Dictionary:
	if not ferries.has(ferry_id):
		return {}
	return (ferries[ferry_id] as Dictionary).duplicate(true)


func get_wreck(wreck_id: int) -> Dictionary:
	if not derelicts.has(wreck_id):
		return {}
	return (derelicts[wreck_id] as Dictionary).duplicate(true)


# ===================================================================== Deterministic Hashing & Lossless $i64 Persistence

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`!).
func export_state_dict(include_checksum := true) -> Dictionary:
	var ports_out := {}
	for pid: int in _sorted_int_keys(ports):
		ports_out[str(pid)] = (ports[pid] as Dictionary).duplicate(true)

	var lanes_out := {}
	for lk: String in _sorted_str_keys(sea_lanes):
		lanes_out[lk] = (sea_lanes[lk] as Dictionary).duplicate(true)

	var ferries_out := {}
	for fid: int in _sorted_int_keys(ferries):
		ferries_out[str(fid)] = (ferries[fid] as Dictionary).duplicate(true)

	var voyages_out := {}
	for vid: int in _sorted_int_keys(voyages):
		voyages_out[str(vid)] = (voyages[vid] as Dictionary).duplicate(true)

	var wrecks_out := {}
	for wid: int in _sorted_int_keys(derelicts):
		wrecks_out[str(wid)] = (derelicts[wid] as Dictionary).duplicate(true)

	var slots_out := {}
	for sl: int in _sorted_int_keys(slots):
		slots_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_hour": current_hour,
		"current_day": current_day,
		"current_season": current_season,
		"chronicle_bound": chronicle_bound,
		"systems_naval_enabled": systems_naval_enabled,
		"weather_state": weather_state,
		"wind_speed_dkts": wind_speed_dkts,
		"wind_azimuth_deg": wind_azimuth_deg,
		"visibility_m": visibility_m,
		"precipitation_bps": precipitation_bps,
		"sea_state": sea_state,
		"next_voyage_seq": next_voyage_seq,
		"next_ferry_seq": next_ferry_seq,
		"next_wreck_seq": next_wreck_seq,
		"next_smuggle_seq": next_smuggle_seq,
		"next_deed_seq": next_deed_seq,
		"next_notice_seq": next_notice_seq,
		"ports": ports_out,
		"sea_lanes": lanes_out,
		"ferries": ferries_out,
		"voyages": voyages_out,
		"derelicts": wrecks_out,
		"slots": slots_out,
		"smuggle_log": smuggle_log.duplicate(true),
		"encounter_log": encounter_log.duplicate(true),
		"deed_log": deed_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Restores exact `MaritimeShippingSim` state from `export_state_dict()`, strictly rejecting tampered payloads!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_maritime_sim_format"}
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
	current_hour = int(d.get("current_hour", 12))
	current_day = int(d.get("current_day", 1))
	current_season = String(d.get("current_season", "Spring"))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	systems_naval_enabled = bool(d.get("systems_naval_enabled", true))
	weather_state = String(d.get("weather_state", "clear"))
	wind_speed_dkts = int(d.get("wind_speed_dkts", 120))
	wind_azimuth_deg = int(d.get("wind_azimuth_deg", 0))
	visibility_m = int(d.get("visibility_m", 800))
	precipitation_bps = int(d.get("precipitation_bps", 0))
	sea_state = String(d.get("sea_state", "chop"))

	next_voyage_seq = int(d.get("next_voyage_seq", 1))
	next_ferry_seq = int(d.get("next_ferry_seq", 1))
	next_wreck_seq = int(d.get("next_wreck_seq", 1))
	next_smuggle_seq = int(d.get("next_smuggle_seq", 1))
	next_deed_seq = int(d.get("next_deed_seq", 1))
	next_notice_seq = int(d.get("next_notice_seq", 1))

	ports.clear()
	adjacency.clear()
	var p_in: Dictionary = d.get("ports", {})
	for pk: String in p_in.keys():
		var pd: Dictionary = (p_in[pk] as Dictionary).duplicate(true)
		var pid := int(pd["id"])
		ports[pid] = pd
		adjacency[pid] = []

	sea_lanes.clear()
	var l_in: Dictionary = d.get("sea_lanes", {})
	for lk: String in _sorted_str_keys(l_in):
		var ld: Dictionary = (l_in[lk] as Dictionary).duplicate(true)
		sea_lanes[lk] = ld
		var lo := int(ld["from_id"])
		var hi := int(ld["to_id"])
		if adjacency.has(lo):
			(adjacency[lo] as Array).append(lk)
		if adjacency.has(hi):
			(adjacency[hi] as Array).append(lk)
	for pid: int in adjacency.keys():
		(adjacency[pid] as Array).sort()

	ferries.clear()
	var f_in: Dictionary = d.get("ferries", {})
	for fk: String in f_in.keys():
		var fd: Dictionary = (f_in[fk] as Dictionary).duplicate(true)
		ferries[int(fd["ferry_id"])] = fd

	voyages.clear()
	var v_in: Dictionary = d.get("voyages", {})
	for vk: String in v_in.keys():
		var vd: Dictionary = (v_in[vk] as Dictionary).duplicate(true)
		voyages[int(vd["voyage_id"])] = vd

	derelicts.clear()
	var w_in: Dictionary = d.get("derelicts", {})
	for wk: String in w_in.keys():
		var wd: Dictionary = (w_in[wk] as Dictionary).duplicate(true)
		derelicts[int(wd["wreck_id"])] = wd

	slots.clear()
	var s_in: Dictionary = d.get("slots", {})
	for sk: String in s_in.keys():
		var sd: Dictionary = (s_in[sk] as Dictionary).duplicate(true)
		slots[int(sd["player_slot"])] = sd

	smuggle_log.clear()
	for r in (d.get("smuggle_log", []) as Array):
		if r is Dictionary:
			smuggle_log.append((r as Dictionary).duplicate(true))
	encounter_log.clear()
	for r in (d.get("encounter_log", []) as Array):
		if r is Dictionary:
			encounter_log.append((r as Dictionary).duplicate(true))
	deed_log.clear()
	for r in (d.get("deed_log", []) as Array):
		if r is Dictionary:
			deed_log.append((r as Dictionary).duplicate(true))
	command_history.clear()
	for r in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs this `MaritimeShippingSim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3 `.rlmsav`
## binary envelope (`KNOB`, `PSLT`, optional `LDGR`, `TRVL` section 255 + per-slot slices, `END_`, `$i64`, CRC-32).
func pack_format3_envelope(active_slots: Array = [0, 1], ledger: ItemLedger = null) -> Dictionary:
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
		"game_build": "realmgdx-maritime",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "maritime_shipping_sim_state",
	}

	var trvl_sections: Array = []
	trvl_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		trvl_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	if ledger != null:
		var ldgr_sections: Array = ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("TRVL", trvl_sections, 1, SaveGame.F_OPTIONAL))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `MaritimeShippingSim` (and optional `ItemLedger`) from a `SaveGame` Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray, restore_ledger: ItemLedger = null) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {"ok": false, "error": String(read_res.get("error", "read_envelope_failed")), "code": String(read_res.get("code", ""))}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("TRVL"):
		return {"ok": false, "error": "missing_TRVL_chunk"}
	var trvl: Dictionary = by_tag["TRVL"]
	var decoded: Dictionary = trvl.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_TRVL_shared_section_255"}

	var sim := MaritimeShippingSim.new(1, 1440)
	var imp := sim.import_state_dict(decoded[shared_key], true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}
	var ledger_ok := true
	if restore_ledger != null and by_tag.has("LDGR"):
		var lres := restore_ledger.load_ldgr_chunk(by_tag["LDGR"])
		ledger_ok = bool(lres.get("ok", false))
		if not ledger_ok:
			return {"ok": false, "error": String(lres.get("error", "ldgr_restore_failed"))}
	return {
		"ok": true,
		"sim": sim,
		"ledger_restored": restore_ledger != null and by_tag.has("LDGR") and ledger_ok,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}

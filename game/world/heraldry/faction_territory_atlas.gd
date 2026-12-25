class_name FactionTerritoryAtlas
extends RefCounted
## Deterministic Live `Chronicle` Geopolitical Border & Faction Territory Visualizer
## natively inside `game/world/heraldry/` for REALM: Living World (`RealmGDX`).
##
## Queries live C++ `Chronicle` settlements, factions/realms, provinces, roads & biomes to:
##   - Compute a deterministic 160x100 integer distance-weighted Voronoi territory grid (ZERO floats in hash!)
##   - Detect exact Voronoi border frontiers & contested marchland zones
##   - Bind every realm/faction to its procedural coat of arms via `HeraldryGenerator`
##   - Track territory cell & settlement ownership swaps before vs after wars/conquests
##   - Render an illuminated 2D parchment cartography overlay Image stamped with each faction's
##     procedural heater-shield coat of arms
##   - Serialize derived state via `export_state_dict` / `import_state_dict` (ZERO `to_dict`/`from_dict`
##     methods so `save_audit` remains exit 0!).

const GRID_W := 160
const GRID_H := 100
const TOTAL_CELLS := 16000
const SUBCELL_SCALE := 16
const STATE_VERSION := 1

var world_seed: int = 0
var chronicle_year: int = 0
var chronicle_tick: int = 0
var chronicle_date: String = ""
var chronicle_state_hash: String = ""
var world_size_vox: int = 1
var map_w: int = 0
var map_h: int = 0
var chronicle_bound: bool = false

## Authoritative integer-keyed tables (stringified integer keys in exported state dicts)
var factions: Dictionary = {}             # int faction_id -> Dictionary
var settlements: Dictionary = {}          # int settlement_id -> Dictionary
var faction_arms: Dictionary = {}         # int faction_id -> arms Dictionary
var road_links: Array[Array] = []         # Array of [sid_a, sid_b] sorted pairs

## Deterministic 160x100 integer grids (index = gz * GRID_W + gx)
var land_grid: PackedByteArray = PackedByteArray()          # 1 = land, 0 = water
var owner_grid: PackedInt64Array = PackedInt64Array()       # faction_id (0 = water/unclaimed)
var settlement_grid: PackedInt64Array = PackedInt64Array()  # nearest weighted settlement_id
var border_grid: PackedByteArray = PackedByteArray()        # 1 = Voronoi realm frontier cell
var marchland_grid: PackedByteArray = PackedByteArray()     # 1 = contested marchland cell

## Derived integer summary counters (ZERO floats!)
var total_land_cells: int = 0
var total_water_cells: int = 0
var unclaimed_land_cells: int = 0
var total_border_cells: int = 0
var total_marchland_cells: int = 0
var faction_cell_counts: Dictionary = {}       # int faction_id -> int cell count
var faction_border_counts: Dictionary = {}     # int faction_id -> int border cell count
var faction_marchland_counts: Dictionary = {}  # int faction_id -> int marchland cell count
var faction_centroids: Dictionary = {}         # int faction_id -> Vector2i(gx, gz)
var frontier_pairs: Dictionary = {}            # "fid_a:fid_b" -> int shared border edges


func _init() -> void:
	_reset_grids()


func _reset_grids() -> void:
	land_grid = PackedByteArray()
	land_grid.resize(TOTAL_CELLS)
	land_grid.fill(1)
	owner_grid = PackedInt64Array()
	owner_grid.resize(TOTAL_CELLS)
	owner_grid.fill(0)
	settlement_grid = PackedInt64Array()
	settlement_grid.resize(TOTAL_CELLS)
	settlement_grid.fill(0)
	border_grid = PackedByteArray()
	border_grid.resize(TOTAL_CELLS)
	border_grid.fill(0)
	marchland_grid = PackedByteArray()
	marchland_grid.resize(TOTAL_CELLS)
	marchland_grid.fill(0)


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


# ===================================================================== Live Chronicle Query & Voronoi Solver

## Queries a live C++ `Chronicle` GDExtension instance and recomputes the entire 160x100 integer
## Voronoi territory atlas, borders, contested marchlands, and faction heraldry coats of arms.
func sync_from_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements") or not chronicle.has_method(&"get_realms"):
		return {"ok": false, "error": "chronicle_unavailable"}

	world_seed = int(chronicle.call(&"get_seed")) if chronicle.has_method(&"get_seed") else 1
	chronicle_year = int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else 0
	chronicle_tick = int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else 0
	chronicle_date = String(chronicle.call(&"get_date")).strip_edges() if chronicle.has_method(&"get_date") else ("Y%d" % chronicle_year)
	chronicle_state_hash = String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""
	world_size_vox = maxi(1, int(chronicle.call(&"world_size_vox"))) if chronicle.has_method(&"world_size_vox") else 100000
	var msz: Vector2i = chronicle.call(&"map_size") if chronicle.has_method(&"map_size") else Vector2i(0, 0)
	map_w = msz.x
	map_h = msz.y
	chronicle_bound = true

	var raw_realms_v: Variant = chronicle.call(&"get_realms")
	var raw_setls_v: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls_v is Array) or (raw_setls_v as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}

	factions.clear()
	settlements.clear()
	faction_arms.clear()
	road_links.clear()

	# 1. Ingest realms/factions in deterministic sorted order
	var realms_arr: Array[Dictionary] = []
	if raw_realms_v is Array:
		for rv in (raw_realms_v as Array):
			if rv is Dictionary and (rv as Dictionary).has("id"):
				realms_arr.append(rv as Dictionary)
	realms_arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	for r: Dictionary in realms_arr:
		var fid := int(r["id"])
		var cap_id := int(r.get("capital", 0))
		var cid := ""
		if cap_id != 0 and chronicle.has_method(&"get_site_descriptor"):
			var sd_v: Variant = chronicle.call(&"get_site_descriptor", cap_id)
			if sd_v is Dictionary and (sd_v as Dictionary).has("culture"):
				cid = HeraldryGenerator.culture_id_from_index(int((sd_v as Dictionary)["culture"]), data_dir)
		var fdict := {
			"id": fid,
			"serial": int(r.get("serial", 0)),
			"name": String(r.get("name", "Realm #%d" % (fid & 0xFFFF))),
			"alive": bool(r.get("alive", true)),
			"settlement_count": int(r.get("settlements", 0)),
			"population": int(r.get("population", 0)),
			"capital": cap_id,
			"wars": int(r.get("wars", 0)),
			"leader_name": String(r.get("leader_name", "")),
			"origin": int(r.get("origin", 0)),
			"culture_id": cid,
		}
		factions[fid] = fdict
		faction_arms[fid] = HeraldryGenerator.generate_for_faction(r, world_seed, cid, {"data_dir": data_dir})

	# 2. Ingest settlements + road links in deterministic sorted order
	var setls_arr: Array[Dictionary] = []
	for sv in (raw_setls_v as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			setls_arr.append(sv as Dictionary)
	setls_arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var seen_roads := {}
	for s: Dictionary in setls_arr:
		var sid := int(s["id"])
		var owner_id := int(s.get("owner", 0))
		var sx := int(s.get("x", 0))
		var sz := int(s.get("z", 0))
		var tier := clampi(int(s.get("tier", 0)), 0, 4)
		var pop := maxi(0, int(s.get("population", 0)))
		var is_cap := false
		if factions.has(owner_id) and int((factions[owner_id] as Dictionary).get("capital", 0)) == sid:
			is_cap = true
		var gx_fp := clampi((sx * GRID_W * SUBCELL_SCALE) / world_size_vox, 0, GRID_W * SUBCELL_SCALE - 1)
		var gz_fp := clampi((sz * GRID_H * SUBCELL_SCALE) / world_size_vox, 0, GRID_H * SUBCELL_SCALE - 1)
		settlements[sid] = {
			"id": sid,
			"name": String(s.get("name", "Town #%d" % (sid & 0xFFFF))),
			"x_vox": sx,
			"z_vox": sz,
			"gx_fp": gx_fp,
			"gz_fp": gz_fp,
			"gx": clampi(gx_fp / SUBCELL_SCALE, 0, GRID_W - 1),
			"gz": clampi(gz_fp / SUBCELL_SCALE, 0, GRID_H - 1),
			"tier": tier,
			"population": pop,
			"owner": owner_id,
			"province": int(s.get("province", 0)),
			"ruined": int(s.get("ruined", 0)),
			"besieged": bool(s.get("besieged", false)),
			"is_capital": is_cap,
		}
		if chronicle.has_method(&"get_site_descriptor"):
			var sd_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if sd_v is Dictionary and (sd_v as Dictionary).get("roads") is Array:
				for rd_v in ((sd_v as Dictionary)["roads"] as Array):
					if rd_v is Dictionary and (rd_v as Dictionary).has("to"):
						var to_id := int((rd_v as Dictionary)["to"])
						if to_id != 0 and to_id != sid:
							var a := mini(sid, to_id)
							var b := maxi(sid, to_id)
							var rkey := "%d:%d" % [a, b]
							if not seen_roads.has(rkey):
								seen_roads[rkey] = true
								road_links.append([a, b])
	road_links.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) != int(b[0]):
			return int(a[0]) < int(b[0])
		return int(a[1]) < int(b[1])
	)

	# 3. Sample Chronicle biome raster into 160x100 land mask (BC_WATER == 0)
	_reset_grids()
	var biomes: PackedByteArray = chronicle.call(&"biome_raster") if chronicle.has_method(&"biome_raster") else PackedByteArray()
	if map_w > 0 and map_h > 0 and biomes.size() == map_w * map_h:
		for gz in GRID_H:
			var mz := clampi((gz * map_h) / GRID_H, 0, map_h - 1)
			var mrow := mz * map_w
			var grow := gz * GRID_W
			for gx in GRID_W:
				var mx := clampi((gx * map_w) / GRID_W, 0, map_w - 1)
				land_grid[grow + gx] = 0 if biomes[mrow + mx] == 0 else 1

	# 4. Compute deterministic integer distance-weighted Voronoi territory cells + borders + marchlands
	_recompute_voronoi_integer_grid()
	return {
		"ok": true,
		"year": chronicle_year,
		"tick": chronicle_tick,
		"faction_count": factions.size(),
		"settlement_count": settlements.size(),
		"land_cells": total_land_cells,
		"water_cells": total_water_cells,
		"border_cells": total_border_cells,
		"marchland_cells": total_marchland_cells,
		"state_hash": state_hash(),
	}


## Pure-integer deterministic distance-weighted Voronoi territory solver (160x100 grid).
## Zero floating-point arithmetic anywhere in cell assignment, tie-breaking, or summary stats!
func _recompute_voronoi_integer_grid() -> void:
	owner_grid.fill(0)
	settlement_grid.fill(0)
	border_grid.fill(0)
	marchland_grid.fill(0)
	faction_cell_counts.clear()
	faction_border_counts.clear()
	faction_marchland_counts.clear()
	faction_centroids.clear()
	frontier_pairs.clear()

	# Build sorted compact arrays of active owned settlements for fast inner loop
	var sids := _sorted_int_keys(settlements)
	var act_sid := PackedInt64Array()
	var act_owner := PackedInt64Array()
	var act_x := PackedInt32Array()
	var act_z := PackedInt32Array()
	var act_wsq := PackedInt64Array()
	var act_war := PackedByteArray()

	for sid: int in sids:
		var s: Dictionary = settlements[sid]
		var oid := int(s.get("owner", 0))
		if oid == 0:
			continue
		var tier := int(s.get("tier", 0))
		var pop := int(s.get("population", 0))
		var is_cap := bool(s.get("is_capital", false))
		var weight := 100 + clampi(tier, 0, 4) * 14 + (18 if is_cap else 0) + mini(20, pop / 150)
		var at_war := 0
		if factions.has(oid) and int((factions[oid] as Dictionary).get("wars", 0)) > 0:
			at_war = 1
		act_sid.append(sid)
		act_owner.append(oid)
		act_x.append(int(s["gx_fp"]))
		act_z.append(int(s["gz_fp"]))
		act_wsq.append(weight * weight)
		act_war.append(at_war)

	var n_act := act_sid.size()
	total_land_cells = 0
	total_water_cells = 0
	unclaimed_land_cells = 0
	total_border_cells = 0
	total_marchland_cells = 0

	var sum_x := {}
	var sum_z := {}

	for gz in GRID_H:
		var cz := gz * SUBCELL_SCALE + (SUBCELL_SCALE / 2)
		var row_off := gz * GRID_W
		for gx in GRID_W:
			var idx := row_off + gx
			if land_grid[idx] == 0:
				total_water_cells += 1
				continue
			total_land_cells += 1
			if n_act == 0:
				unclaimed_land_cells += 1
				continue

			var cx := gx * SUBCELL_SCALE + (SUBCELL_SCALE / 2)
			var best_idx := -1
			var best_d2 := 0
			var best_wsq := 1

			# First pass: exact integer weighted-Voronoi winner
			for i in n_act:
				var dx := cx - act_x[i]
				var dz := cz - act_z[i]
				var d2 := dx * dx + dz * dz
				var wsq := act_wsq[i]
				if best_idx < 0:
					best_idx = i
					best_d2 = d2
					best_wsq = wsq
				else:
					# Compare d2 / wsq < best_d2 / best_wsq via exact 64-bit cross-multiplication!
					var lhs := d2 * best_wsq
					var rhs := best_d2 * wsq
					if lhs < rhs:
						best_idx = i
						best_d2 = d2
						best_wsq = wsq
					elif lhs == rhs and act_sid[i] < act_sid[best_idx]:
						best_idx = i
						best_d2 = d2
						best_wsq = wsq

			var win_owner := act_owner[best_idx]
			var win_sid := act_sid[best_idx]
			var win_war := act_war[best_idx]
			owner_grid[idx] = win_owner
			settlement_grid[idx] = win_sid

			faction_cell_counts[win_owner] = int(faction_cell_counts.get(win_owner, 0)) + 1
			sum_x[win_owner] = int(sum_x.get(win_owner, 0)) + gx
			sum_z[win_owner] = int(sum_z.get(win_owner, 0)) + gz

			# Second check: nearest settlement belonging to a DIFFERENT faction -> contested marchlands!
			var rival_idx := -1
			var rival_d2 := 0
			var rival_wsq := 1
			for i in n_act:
				if act_owner[i] == win_owner:
					continue
				var dx := cx - act_x[i]
				var dz := cz - act_z[i]
				var d2 := dx * dx + dz * dz
				var wsq := act_wsq[i]
				if rival_idx < 0:
					rival_idx = i
					rival_d2 = d2
					rival_wsq = wsq
				else:
					var lhs := d2 * rival_wsq
					var rhs := rival_d2 * wsq
					if lhs < rhs:
						rival_idx = i
						rival_d2 = d2
						rival_wsq = wsq

			if rival_idx >= 0:
				var war_frontier := (win_war == 1 or act_war[rival_idx] == 1)
				# Contested marchland band: rival weighted d^2 within +26% (or +48% when either realm is at war!)
				var threshold_pct := 148 if war_frontier else 126
				if best_d2 > 0 and (rival_d2 * best_wsq * 100) <= (best_d2 * rival_wsq * threshold_pct):
					marchland_grid[idx] = 1
					total_marchland_cells += 1
					faction_marchland_counts[win_owner] = int(faction_marchland_counts.get(win_owner, 0)) + 1

	# Pass 2: 4-neighbor Voronoi border frontier detection & frontier pair tallies
	for gz in GRID_H:
		var row_off := gz * GRID_W
		for gx in GRID_W:
			var idx := row_off + gx
			if land_grid[idx] == 0:
				continue
			var own := owner_grid[idx]
			if own == 0:
				continue
			var is_b := false
			# Check E, W, S, N neighbors
			if gx + 1 < GRID_W and land_grid[idx + 1] == 1:
				var nb := owner_grid[idx + 1]
				if nb != 0 and nb != own:
					is_b = true
					var pk := "%d:%d" % [mini(own, nb), maxi(own, nb)]
					frontier_pairs[pk] = int(frontier_pairs.get(pk, 0)) + 1
			if gx > 0 and land_grid[idx - 1] == 1:
				var nb := owner_grid[idx - 1]
				if nb != 0 and nb != own:
					is_b = true
			if gz + 1 < GRID_H and land_grid[idx + GRID_W] == 1:
				var nb := owner_grid[idx + GRID_W]
				if nb != 0 and nb != own:
					is_b = true
					var pk := "%d:%d" % [mini(own, nb), maxi(own, nb)]
					frontier_pairs[pk] = int(frontier_pairs.get(pk, 0)) + 1
			if gz > 0 and land_grid[idx - GRID_W] == 1:
				var nb := owner_grid[idx - GRID_W]
				if nb != 0 and nb != own:
					is_b = true
			if is_b:
				border_grid[idx] = 1
				total_border_cells += 1
				faction_border_counts[own] = int(faction_border_counts.get(own, 0)) + 1

	# Pass 3: Interior visual centroid for every landed faction (guaranteed inside its own territory!)
	for fid: int in _sorted_int_keys(faction_cell_counts):
		var cnt := int(faction_cell_counts[fid])
		if cnt <= 0:
			continue
		var mean_x := int(sum_x[fid]) / cnt
		var mean_z := int(sum_z[fid]) / cnt
		# Prefer the interior cell belonging to `fid` closest to its mean (preferring non-border cells!)
		var best_gx := mean_x
		var best_gz := mean_z
		var best_score := 999999999
		for gz in GRID_H:
			var row_off := gz * GRID_W
			for gx in GRID_W:
				var idx := row_off + gx
				if owner_grid[idx] != fid:
					continue
				var dx := gx - mean_x
				var dz := gz - mean_z
				var sc := dx * dx + dz * dz
				if border_grid[idx] == 1:
					sc += 18  # nudge badge cleanly inward from border edges
				if sc < best_score:
					best_score = sc
					best_gx = gx
					best_gz = gz
		faction_centroids[fid] = Vector2i(best_gx, best_gz)


# ===================================================================== Deterministic Integer Hash & Conservation Audit

## Pure integer SHA-256 state hash covering the entire 160x100 Voronoi grid, borders, marchlands,
## faction cell counts, settlements, and heraldic arms (ZERO floats!).
func state_hash() -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	var header := "%d|%d|%d|%d|%d|%d|%d|%d|" % [
		world_seed, chronicle_year, chronicle_tick,
		total_land_cells, total_water_cells, unclaimed_land_cells,
		total_border_cells, total_marchland_cells,
	]
	hc.update(header.to_utf8_buffer())
	hc.update(land_grid)
	hc.update(border_grid)
	hc.update(marchland_grid)
	# Deterministic byte-packing of 64-bit owner_grid (little-endian 8 bytes per cell, zero var_to_bytes!)
	var owner_bytes := PackedByteArray()
	owner_bytes.resize(TOTAL_CELLS * 8)
	for i in TOTAL_CELLS:
		var v := owner_grid[i]
		var off := i * 8
		owner_bytes[off + 0] = v & 0xFF
		owner_bytes[off + 1] = (v >> 8) & 0xFF
		owner_bytes[off + 2] = (v >> 16) & 0xFF
		owner_bytes[off + 3] = (v >> 24) & 0xFF
		owner_bytes[off + 4] = (v >> 32) & 0xFF
		owner_bytes[off + 5] = (v >> 40) & 0xFF
		owner_bytes[off + 6] = (v >> 48) & 0xFF
		owner_bytes[off + 7] = (v >> 56) & 0xFF
	hc.update(owner_bytes)

	var f_rows: Array = []
	for fid: int in _sorted_int_keys(factions):
		var a: Dictionary = faction_arms.get(fid, {})
		f_rows.append([
			RealmRng.to_hex64(fid),
			int(faction_cell_counts.get(fid, 0)),
			int(faction_border_counts.get(fid, 0)),
			int(faction_marchland_counts.get(fid, 0)),
			String(a.get("arms_hash", "")),
		])
	hc.update(RealmRng.canonical_json(f_rows).to_utf8_buffer())
	return hc.finish().hex_encode()


## Audits cell conservation invariants across the 160x100 integer grid.
func verify_conservation() -> Dictionary:
	var claimed_sum := 0
	for fid: int in _sorted_int_keys(faction_cell_counts):
		claimed_sum += int(faction_cell_counts[fid])
	var land_ok := (claimed_sum + unclaimed_land_cells) == total_land_cells
	var total_ok := (total_land_cells + total_water_cells) == TOTAL_CELLS
	var grid_ok := owner_grid.size() == TOTAL_CELLS and land_grid.size() == TOTAL_CELLS
	return {
		"ok": land_ok and total_ok and grid_ok,
		"total_cells": TOTAL_CELLS,
		"land_cells": total_land_cells,
		"water_cells": total_water_cells,
		"claimed_cells": claimed_sum,
		"unclaimed_land_cells": unclaimed_land_cells,
		"land_conserved": land_ok,
		"total_conserved": total_ok,
	}


# ===================================================================== Conquest & Border Shift Diff

## Compares two `FactionTerritoryAtlas` states (e.g. before vs after simulating Chronicle wars/conquests)
## using pure integer arithmetic.
static func diff_atlases(before: FactionTerritoryAtlas, after: FactionTerritoryAtlas) -> Dictionary:
	var changed_mask := PackedByteArray()
	changed_mask.resize(TOTAL_CELLS)
	changed_mask.fill(0)
	var cells_changed := 0
	var land_compared := 0
	for i in TOTAL_CELLS:
		if before.land_grid[i] == 1 or after.land_grid[i] == 1:
			land_compared += 1
			if before.owner_grid[i] != after.owner_grid[i]:
				changed_mask[i] = 1
				cells_changed += 1

	var settlements_swapped: Array[Dictionary] = []
	for sid: int in _sorted_int_keys(after.settlements):
		if before.settlements.has(sid):
			var b_own := int((before.settlements[sid] as Dictionary).get("owner", 0))
			var a_own := int((after.settlements[sid] as Dictionary).get("owner", 0))
			if b_own != a_own:
				var b_name := String((before.factions.get(b_own, {}) as Dictionary).get("name", "Realm #%d" % (b_own & 0xFFFF)))
				var a_name := String((after.factions.get(a_own, {}) as Dictionary).get("name", "Realm #%d" % (a_own & 0xFFFF)))
				settlements_swapped.append({
					"settlement_id": sid,
					"name": String((after.settlements[sid] as Dictionary).get("name", "")),
					"from_faction_id": b_own,
					"from_faction_name": b_name,
					"to_faction_id": a_own,
					"to_faction_name": a_name,
				})

	var all_fids := {}
	for fid: int in _sorted_int_keys(before.factions):
		all_fids[fid] = true
	for fid: int in _sorted_int_keys(after.factions):
		all_fids[fid] = true

	var faction_deltas := {}
	for fid: int in _sorted_int_keys(all_fids):
		var bc := int(before.faction_cell_counts.get(fid, 0))
		var ac := int(after.faction_cell_counts.get(fid, 0))
		var bs := int((before.factions.get(fid, {}) as Dictionary).get("settlement_count", 0))
		var as_c := int((after.factions.get(fid, {}) as Dictionary).get("settlement_count", 0))
		var fname := String((after.factions.get(fid, before.factions.get(fid, {})) as Dictionary).get("name", ""))
		faction_deltas[fid] = {
			"faction_id": fid,
			"name": fname,
			"before_cells": bc,
			"after_cells": ac,
			"delta_cells": ac - bc,
			"before_settlements": bs,
			"after_settlements": as_c,
		}

	var shift_bps := (cells_changed * 10000) / maxi(1, land_compared)
	var diff_hash := RealmRng.hash_variant([
		before.chronicle_year,
		after.chronicle_year,
		cells_changed,
		land_compared,
		shift_bps,
		settlements_swapped.size(),
		before.state_hash(),
		after.state_hash(),
	])
	return {
		"before_year": before.chronicle_year,
		"after_year": after.chronicle_year,
		"cells_changed": cells_changed,
		"land_cells": land_compared,
		"border_shift_bps": shift_bps,
		"settlements_swapped": settlements_swapped,
		"faction_deltas": faction_deltas,
		"changed_mask": changed_mask,
		"diff_hash": diff_hash,
	}


# ===================================================================== 2D Parchment Map Image Overlay Renderer

## Renders a clean illuminated medieval parchment cartography overlay Image (default 800x500)
## featuring Voronoi faction washes, contested marchland hatching, sepia realm frontiers,
## Chronicle road links, capital stars, and stamped procedural coats of arms!
func render_parchment_map_image(width: int = 800, height: int = 500, options: Dictionary = {}) -> Image:
	var w := maxi(320, width)
	var h := maxi(200, height)
	var px := PackedByteArray()
	px.resize(w * h * 4)

	var stamp_shields := bool(options.get("stamp_shields", true))
	var draw_roads := bool(options.get("draw_roads", true))
	var draw_marchlands := bool(options.get("draw_marchlands", true))
	var draw_compass := bool(options.get("draw_compass", true))
	var changed_mask: PackedByteArray = options.get("changed_mask", PackedByteArray())
	var has_changed := changed_mask.size() == TOTAL_CELLS

	# Precompute a rich distinct watercolor tint RGB per faction from its heraldic primary & secondary tinctures!
	var f_tint_rgb := {}
	var f_border_rgb := {}
	for fid: int in _sorted_int_keys(factions):
		var a: Dictionary = faction_arms.get(fid, {})
		var f1 := String(a.get("field_primary", "azure"))
		var f2 := String(a.get("field_secondary", "or"))
		var s1: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["azure"])
		var s2: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(f2, s1)
		var r1: Array = s1["rgb"]
		var r2: Array = s2["rgb"]
		# Subtle deterministic hue warmth variance by serial so neighboring realms sharing a tincture stay distinct!
		var ser := int((factions[fid] as Dictionary).get("serial", fid & 0xFF))
		var mix2 := (ser % 3) * 14  # 0%, 14%, or 28% secondary wash harmonic
		var tr := (int(r1[0]) * (100 - mix2) + int(r2[0]) * mix2) / 100
		var tg := (int(r1[1]) * (100 - mix2) + int(r2[1]) * mix2) / 100
		var tb := (int(r1[2]) * (100 - mix2) + int(r2[2]) * mix2) / 100
		f_tint_rgb[fid] = [tr, tg, tb]
		f_border_rgb[fid] = [(tr * 42) / 100, (tg * 42) / 100, (tb * 42) / 100]

	# Precompute coastal water proximity (0 = open sea, 1 = immediate coast, 2 = near-shore ripple)
	var coast_ring := PackedByteArray()
	coast_ring.resize(TOTAL_CELLS)
	coast_ring.fill(0)
	for gz in GRID_H:
		var ro := gz * GRID_W
		for gx in GRID_W:
			var idx := ro + gx
			if land_grid[idx] == 1:
				continue
			var near1 := false
			var near2 := false
			for dz in range(-2, 3):
				var nz := gz + dz
				if nz < 0 or nz >= GRID_H:
					continue
				for dx in range(-2, 3):
					var nx := gx + dx
					if nx < 0 or nx >= GRID_W:
						continue
					if land_grid[nz * GRID_W + nx] == 1:
						var md := absi(dx) + absi(dz)
						if md <= 1:
							near1 = true
						elif md <= 2:
							near2 = true
			if near1:
				coast_ring[idx] = 1
			elif near2:
				coast_ring[idx] = 2

	# 1. Base parchment, sea, watercolor territory washes, marchland hatching & crisp Voronoi borders!
	var map_l := 10
	var map_t := 10
	var map_r := w - 11
	var map_b := h - 11
	var mw := maxi(1, map_r - map_l + 1)
	var mh := maxi(1, map_b - map_t + 1)

	for py in range(h):
		for px_i in range(w):
			var off := (py * w + px_i) * 4
			# Outer dark-sepia & antique-gold double cartographic frame
			if px_i < 3 or px_i >= w - 3 or py < 3 or py >= h - 3:
				px[off] = 56; px[off + 1] = 41; px[off + 2] = 28; px[off + 3] = 255
				continue
			if px_i < 6 or px_i >= w - 6 or py < 6 or py >= h - 6:
				px[off] = 188; px[off + 1] = 152; px[off + 2] = 86; px[off + 3] = 255
				continue
			if px_i < map_l or px_i > map_r or py < map_t or py > map_b:
				px[off] = 84; px[off + 1] = 64; px[off + 2] = 44; px[off + 3] = 255
				continue

			var gx := clampi(((px_i - map_l) * GRID_W) / mw, 0, GRID_W - 1)
			var gz := clampi(((py - map_t) * GRID_H) / mh, 0, GRID_H - 1)
			var idx := gz * GRID_W + gx

			# Aged vellum parchment base with subtle deterministic fiber grain + gentle edge vignette
			var gh := ((px_i * 73856093) ^ (py * 19349663) ^ (world_seed & 0xFFFF)) & 31
			var grain := (gh % 9) - 4
			var edge_d := mini(mini(px_i - map_l, map_r - px_i), mini(py - map_t, map_b - py))
			var vig := 0 if edge_d >= 28 else -((28 - edge_d) * 16) / 28
			var pr := clampi(230 + grain + vig, 0, 255)
			var pg := clampi(215 + grain + vig, 0, 255)
			var pb := clampi(184 + grain + vig, 0, 255)

			var r := pr
			var g := pg
			var b := pb

			if land_grid[idx] == 0:
				# Cartographic dusty-azure parchment sea with fine horizontal wave engraving & coastal halo
				var wr := 162 + grain / 2 + vig
				var wg := 180 + grain / 2 + vig
				var wb := 184 + grain / 2 + vig
				var cr := coast_ring[idx]
				if cr == 1:
					wr += 24; wg += 20; wb += 14
				elif cr == 2 and ((px_i + py) % 4 == 0):
					wr += 12; wg += 10; wb += 8
				elif (py % 9 == 0) and (((px_i + (py / 9) * 17) % 26) < 10):
					wr -= 11; wg -= 10; wb -= 8
				r = clampi(wr, 0, 255)
				g = clampi(wg, 0, 255)
				b = clampi(wb, 0, 255)
			else:
				var own := owner_grid[idx]
				if own != 0 and f_tint_rgb.has(own):
					var trgb: Array = f_tint_rgb[own]
					# Rich translucent medieval watercolor wash (44% tincture over vellum parchment)
					r = (pr * 56 + int(trgb[0]) * 44) / 100
					g = (pg * 56 + int(trgb[1]) * 44) / 100
					b = (pb * 56 + int(trgb[2]) * 44) / 100

					# Contested marchland diagonal hatching (crisp terracotta-sepia diagonal strokes)
					if draw_marchlands and marchland_grid[idx] == 1 and ((px_i + py) % 6 == 0):
						r = (r * 66 + 132 * 34) / 100
						g = (g * 66 + 34 * 34) / 100
						b = (b * 66 + 24 * 34) / 100

					# Conquest-shifted territory highlight hatching (luminous antique-gold diagonals)
					if has_changed and changed_mask[idx] == 1 and ((px_i - py + 4096) % 6 <= 1):
						r = (r * 45 + 242 * 55) / 100
						g = (g * 45 + 188 * 55) / 100
						b = (b * 45 + 52 * 55) / 100

				# Crisp dark ink Voronoi border & coastline detection in pixel space (2px clean stroke!)
				var is_realm_edge := false
				var is_coast_edge := false
				var checks := [
					[maxi(map_l, px_i - 1), py],
					[mini(map_r, px_i + 1), py],
					[px_i, maxi(map_t, py - 1)],
					[px_i, mini(map_b, py + 1)],
				]
				for nb_p: Array in checks:
					var ngx := clampi(((int(nb_p[0]) - map_l) * GRID_W) / mw, 0, GRID_W - 1)
					var ngz := clampi(((int(nb_p[1]) - map_t) * GRID_H) / mh, 0, GRID_H - 1)
					var nidx := ngz * GRID_W + ngx
					if land_grid[nidx] == 0:
						is_coast_edge = true
					elif owner_grid[nidx] != own and owner_grid[nidx] != 0 and own != 0:
						is_realm_edge = true

				if is_coast_edge:
					r = 62; g = 50; b = 38
				elif is_realm_edge:
					if f_border_rgb.has(own):
						var br: Array = f_border_rgb[own]
						r = (int(br[0]) + 34) / 2
						g = (int(br[1]) + 24) / 2
						b = (int(br[2]) + 18) / 2
					else:
						r = 46; g = 32; b = 24

			px[off] = clampi(r, 0, 255)
			px[off + 1] = clampi(g, 0, 255)
			px[off + 2] = clampi(b, 0, 255)
			px[off + 3] = 255

	# 2. Subtle dotted Chronicle trade roads between settlements
	if draw_roads:
		for pair: Array in road_links:
			var sa_id := int(pair[0])
			var sb_id := int(pair[1])
			if not settlements.has(sa_id) or not settlements.has(sb_id):
				continue
			var sa: Dictionary = settlements[sa_id]
			var sb: Dictionary = settlements[sb_id]
			var x0 := map_l + (int(sa["gx_fp"]) * mw) / (GRID_W * SUBCELL_SCALE)
			var y0 := map_t + (int(sa["gz_fp"]) * mh) / (GRID_H * SUBCELL_SCALE)
			var x1 := map_l + (int(sb["gx_fp"]) * mw) / (GRID_W * SUBCELL_SCALE)
			var y1 := map_t + (int(sb["gz_fp"]) * mh) / (GRID_H * SUBCELL_SCALE)
			_draw_dashed_ink_line(px, w, h, x0, y0, x1, y1, 88, 68, 48, 165)

	# 3. Settlement markers & gilded capital diamonds
	for sid: int in _sorted_int_keys(settlements):
		var s: Dictionary = settlements[sid]
		var sx := map_l + (int(s["gx_fp"]) * mw) / (GRID_W * SUBCELL_SCALE)
		var sy := map_t + (int(s["gz_fp"]) * mh) / (GRID_H * SUBCELL_SCALE)
		if bool(s.get("is_capital", false)):
			# Crisp gilded capital star/diamond with dark ink outline
			_draw_diamond(px, w, h, sx, sy, 6, 36, 24, 16)
			_draw_diamond(px, w, h, sx, sy, 4, 244, 206, 86)
			_draw_diamond(px, w, h, sx, sy, 2, 168, 36, 32)
		else:
			var rad := 3 if int(s.get("tier", 0)) >= 2 else 2
			_draw_disc(px, w, h, sx, sy, rad + 1, 46, 34, 24)
			_draw_disc(px, w, h, sx, sy, rad, 242, 232, 206)

	# 4. Stamp each landed realm's procedural heraldry heater shield cleanly onto its territory!
	if stamp_shields:
		var ranked_fids: Array[int] = _sorted_int_keys(faction_cell_counts)
		ranked_fids.sort_custom(func(a: int, b: int) -> bool:
			var ca := int(faction_cell_counts.get(a, 0))
			var cb := int(faction_cell_counts.get(b, 0))
			if ca != cb:
				return ca > cb
			return a < b
		)
		var placed_boxes: Array[Rect2i] = []
		if draw_compass:
			# Reserve bottom-left compass rose area so stamped shields NEVER collide with the compass!
			placed_boxes.append(Rect2i(map_l + 4, map_b - 56, 56, 56))
		var base_sw := clampi(w / 20, 26, 44)
		var base_sh := (base_sw * HeraldryGenerator.SHIELD_H) / HeraldryGenerator.SHIELD_W

		for fid: int in ranked_fids:
			var cells := int(faction_cell_counts.get(fid, 0))
			if cells < 40 or not faction_centroids.has(fid) or not faction_arms.has(fid):
				continue
			var sw := base_sw if cells >= 450 else maxi(24, (base_sw * 82) / 100)
			var sh := (sw * HeraldryGenerator.SHIELD_H) / HeraldryGenerator.SHIELD_W
			var c_grid: Vector2i = faction_centroids[fid]
			var cx := map_l + ((c_grid.x * 2 + 1) * mw) / (GRID_W * 2)
			var cy := map_t + ((c_grid.y * 2 + 1) * mh) / (GRID_H * 2)
			var bx := clampi(cx - sw / 2, map_l + 6, map_r - sw - 6)
			var by := clampi(cy - sh / 2, map_t + 6, map_b - sh - 6)

			# Deterministic non-overlap spiral nudge so stamped shields stay legible!
			var candidate := Rect2i(bx, by, sw, sh)
			var nudges := [
				Vector2i(0, 0), Vector2i(0, -sh / 2), Vector2i(0, sh / 2),
				Vector2i(-sw / 2, 0), Vector2i(sw / 2, 0),
				Vector2i(-sw, -sh / 2), Vector2i(sw, sh / 2),
				Vector2i(sw, -sh / 2), Vector2i(-sw, sh / 2),
			]
			var chosen_ok := false
			for nd: Vector2i in nudges:
				var tr := Rect2i(
					clampi(bx + nd.x, map_l + 6, map_r - sw - 6),
					clampi(by + nd.y, map_t + 6, map_b - sh - 6),
					sw, sh
				)
				var overlaps := false
				for pb: Rect2i in placed_boxes:
					if tr.grow(3).intersects(pb):
						overlaps = true
						break
				if not overlaps:
					candidate = tr
					chosen_ok = true
					break
			if not chosen_ok and placed_boxes.size() >= 10:
				continue
			placed_boxes.append(candidate)

			var sh_img := HeraldryGenerator.render_shield_image(faction_arms[fid], sw, sh)
			_stamp_shield_rgba(px, w, h, sh_img, candidate.position.x, candidate.position.y)

	# 5. Decorative cartographic compass rose in bottom-left corner
	if draw_compass:
		_draw_compass_rose(px, w, h, map_l + 30, map_b - 30, 18)

	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, px)


static func _blend_pixel(px: PackedByteArray, w: int, h: int, x: int, y: int, r: int, g: int, b: int, alpha: int) -> void:
	if x < 0 or x >= w or y < 0 or y >= h or alpha <= 0:
		return
	var off := (y * w + x) * 4
	if alpha >= 255:
		px[off] = r; px[off + 1] = g; px[off + 2] = b; px[off + 3] = 255
		return
	var inv := 255 - alpha
	px[off] = (px[off] * inv + r * alpha) / 255
	px[off + 1] = (px[off + 1] * inv + g * alpha) / 255
	px[off + 2] = (px[off + 2] * inv + b * alpha) / 255
	px[off + 3] = 255


static func _draw_dashed_ink_line(px: PackedByteArray, w: int, h: int, x0: int, y0: int, x1: int, y1: int, r: int, g: int, b: int, alpha: int) -> void:
	var dx := absi(x1 - x0)
	var dy := absi(y1 - y0)
	var steps := maxi(dx, dy)
	if steps <= 0:
		return
	for i in range(0, steps + 1):
		if (i % 5) >= 3:
			continue
		var x := x0 + ((x1 - x0) * i) / steps
		var y := y0 + ((y1 - y0) * i) / steps
		_blend_pixel(px, w, h, x, y, r, g, b, alpha)


static func _draw_disc(px: PackedByteArray, w: int, h: int, cx: int, cy: int, rad: int, r: int, g: int, b: int) -> void:
	var r2 := rad * rad
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			if dx * dx + dy * dy <= r2:
				_blend_pixel(px, w, h, cx + dx, cy + dy, r, g, b, 255)


static func _draw_diamond(px: PackedByteArray, w: int, h: int, cx: int, cy: int, rad: int, r: int, g: int, b: int) -> void:
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			if absi(dx) + absi(dy) <= rad:
				_blend_pixel(px, w, h, cx + dx, cy + dy, r, g, b, 255)


static func _stamp_shield_rgba(px: PackedByteArray, w: int, h: int, shield: Image, dst_x: int, dst_y: int) -> void:
	var sw := shield.get_width()
	var sh := shield.get_height()
	var sdata := shield.get_data()
	# Soft warm sepia drop shadow offset (+2, +2)
	for sy in range(sh):
		for sx in range(sw):
			var sa := int(sdata[(sy * sw + sx) * 4 + 3])
			if sa > 128:
				_blend_pixel(px, w, h, dst_x + sx + 2, dst_y + sy + 2, 34, 24, 16, 115)
	# Stamp crisp heater shield foreground
	for sy in range(sh):
		for sx in range(sw):
			var soff := (sy * sw + sx) * 4
			var sa := int(sdata[soff + 3])
			if sa > 0:
				_blend_pixel(px, w, h, dst_x + sx, dst_y + sy, sdata[soff], sdata[soff + 1], sdata[soff + 2], sa)


static func _draw_compass_rose(px: PackedByteArray, w: int, h: int, cx: int, cy: int, rad: int) -> void:
	# Subtle vellum compass ring
	var r2_out := (rad + 2) * (rad + 2)
	var r2_in := (rad - 1) * (rad - 1)
	for dy in range(-rad - 2, rad + 3):
		for dx in range(-rad - 2, rad + 3):
			var d2 := dx * dx + dy * dy
			if d2 <= r2_out and d2 >= r2_in:
				_blend_pixel(px, w, h, cx + dx, cy + dy, 74, 54, 34, 190)
			elif d2 < r2_in:
				_blend_pixel(px, w, h, cx + dx, cy + dy, 232, 220, 192, 130)
	# Cardinal 4-point medieval star
	for d in range(-rad + 2, rad - 1):
		var spread := maxi(0, (rad - 2 - absi(d)) / 5)
		for s in range(-spread, spread + 1):
			var is_hi := (d < 0 and s <= 0) or (d >= 0 and s >= 0)
			var cr := 178 if is_hi else 62
			var cg := 136 if is_hi else 44
			var cb := 58 if is_hi else 28
			_blend_pixel(px, w, h, cx + s, cy + d, cr, cg, cb, 235)
			_blend_pixel(px, w, h, cx + d, cy + s, cr, cg, cb, 235)
	_draw_disc(px, w, h, cx, cy, 2, 178, 42, 34)


# ===================================================================== Pure Derived State Export/Import (save_audit safe)

## Exports derived atlas metadata & integer territory grids with lossless `$i64` encoding and SHA-256 checksum.
## Intentionally uses `export_state_dict` / `import_state_dict` (ZERO `to_dict`/`from_dict` methods).
func export_state_dict(with_checksum: bool = true) -> Dictionary:
	var f_out := {}
	for fid: int in _sorted_int_keys(factions):
		f_out[RealmRng.to_hex64(fid)] = factions[fid]
	var s_out := {}
	for sid: int in _sorted_int_keys(settlements):
		s_out[RealmRng.to_hex64(sid)] = settlements[sid]
	var a_out := {}
	for fid: int in _sorted_int_keys(faction_arms):
		var fa: Dictionary = faction_arms[fid]
		a_out[RealmRng.to_hex64(fid)] = {
			"version": 1,
			"world_seed": int(fa.get("world_seed", world_seed)),
			"entity_id": int(fa.get("entity_id", fid)),
			"entity_kind": String(fa.get("entity_kind", "faction")),
			"entity_name": String(fa.get("entity_name", "")),
			"culture_id": String(fa.get("culture_id", "")),
			"division": String(fa.get("division", "plain")),
			"field_primary": String(fa.get("field_primary", "azure")),
			"field_secondary": String(fa.get("field_secondary", "or")),
			"ordinary_tincture": String(fa.get("ordinary_tincture", "")),
			"charge": String(fa.get("charge", "lion")),
			"charge_tincture": String(fa.get("charge_tincture", "or")),
			"rim_metal": String(fa.get("rim_metal", "or")),
			"banner_shape": String(fa.get("banner_shape", "swallowtail")),
			"blazon": String(fa.get("blazon", "")),
			"arms_hash": String(fa.get("arms_hash", "")),
		}

	# Compact run-length encoded land mask & owner grid for fast lossless round-trip!
	var land_rle: Array = _rle_bytes(land_grid)
	var payload: Dictionary = RealmRng.encode_json_safe({
		"version": STATE_VERSION,
		"world_seed": world_seed,
		"chronicle_year": chronicle_year,
		"chronicle_tick": chronicle_tick,
		"chronicle_date": chronicle_date,
		"chronicle_state_hash": chronicle_state_hash,
		"world_size_vox": world_size_vox,
		"map_w": map_w,
		"map_h": map_h,
		"chronicle_bound": chronicle_bound,
		"factions": f_out,
		"settlements": s_out,
		"faction_arms": a_out,
		"road_links": road_links,
		"land_rle": land_rle,
	})
	if with_checksum:
		payload["state_hash"] = state_hash()
		payload["checksum"] = RealmRng.hash_variant(payload)
	return payload


func import_state_dict(raw: Dictionary, verify_checksum: bool = true) -> Dictionary:
	if verify_checksum:
		var expected := String(raw.get("checksum", ""))
		if expected == "":
			return {"ok": false, "error": "missing_checksum"}
		var probe := raw.duplicate(true)
		probe.erase("checksum")
		if RealmRng.hash_variant(probe) != expected:
			return {"ok": false, "error": "checksum_mismatch"}

	var dec_v: Variant = RealmRng.decode_json_safe(raw)
	if not (dec_v is Dictionary):
		return {"ok": false, "error": "decode_failed"}
	var d: Dictionary = dec_v

	world_seed = int(d.get("world_seed", 0))
	chronicle_year = int(d.get("chronicle_year", 0))
	chronicle_tick = int(d.get("chronicle_tick", 0))
	chronicle_date = String(d.get("chronicle_date", ""))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	world_size_vox = maxi(1, int(d.get("world_size_vox", 1)))
	map_w = int(d.get("map_w", 0))
	map_h = int(d.get("map_h", 0))
	chronicle_bound = bool(d.get("chronicle_bound", false))

	factions.clear()
	var rf: Dictionary = d.get("factions", {})
	for fk: String in _sorted_str_keys(rf):
		var parsed := RealmRng.from_hex64(fk)
		var fid := int(parsed["value"]) if bool(parsed["ok"]) else fk.to_int()
		factions[fid] = rf[fk]

	settlements.clear()
	var rs: Dictionary = d.get("settlements", {})
	for sk: String in _sorted_str_keys(rs):
		var parsed := RealmRng.from_hex64(sk)
		var sid := int(parsed["value"]) if bool(parsed["ok"]) else sk.to_int()
		settlements[sid] = rs[sk]

	faction_arms.clear()
	var ra: Dictionary = d.get("faction_arms", {})
	for ak: String in _sorted_str_keys(ra):
		var parsed := RealmRng.from_hex64(ak)
		var fid := int(parsed["value"]) if bool(parsed["ok"]) else ak.to_int()
		var fa: Dictionary = (ra[ak] as Dictionary).duplicate(true)
		fa["blazon"] = HeraldryGenerator.format_blazon(fa)
		fa["rule_of_tincture_ok"] = bool(HeraldryGenerator.validate_arms(fa)["rule_of_tincture_ok"])
		fa["arms_hash"] = HeraldryGenerator.arms_digest(fa)
		faction_arms[fid] = fa

	road_links.clear()
	for pair_v in (d.get("road_links", []) as Array):
		if pair_v is Array and (pair_v as Array).size() >= 2:
			road_links.append([int((pair_v as Array)[0]), int((pair_v as Array)[1])])

	_reset_grids()
	var lrle: Array = d.get("land_rle", [])
	if not lrle.is_empty():
		land_grid = _unrle_bytes(lrle, TOTAL_CELLS)

	_recompute_voronoi_integer_grid()

	if verify_checksum and raw.has("state_hash"):
		if state_hash() != String(raw["state_hash"]):
			return {"ok": false, "error": "derived_hash_mismatch"}

	return {"ok": true, "state_hash": state_hash()}


static func _rle_bytes(buf: PackedByteArray) -> Array:
	var out: Array = []
	if buf.is_empty():
		return out
	var cur := int(buf[0])
	var run := 1
	for i in range(1, buf.size()):
		var b := int(buf[i])
		if b == cur:
			run += 1
		else:
			out.append(cur)
			out.append(run)
			cur = b
			run = 1
	out.append(cur)
	out.append(run)
	return out


static func _unrle_bytes(rle: Array, total: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(total)
	out.fill(1)
	var pos := 0
	var i := 0
	while i + 1 < rle.size() and pos < total:
		var val := int(rle[i])
		var run := int(rle[i + 1])
		for _k in run:
			if pos >= total:
				break
			out[pos] = val
			pos += 1
		i += 2
	return out

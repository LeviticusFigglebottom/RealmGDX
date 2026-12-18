class_name HamletSchedule
extends RefCounted
## Full-day deterministic resident schedules over the hamlet's VoxelNav graph & road network:
##   Stop 0: Home (inside dwelling; upstairs floor for multi-storey sleepers so stairs are walked up & down!)
##   Stop 1: Active work location (intact non-abandoned barn, wayside shrine, active farmstead/craft yard,
##           active market stall, or guard patrol / burned-ruin inspection — never abandoned ruins/barns!)
##   Stop 2: Village green (spaced well plaza, stall customer stands, or seated on 7-voxel wooden benches)
##   Stop 3: Return home (through door and back upstairs for multi-storey sleepers)
##
## Features:
##   - Per-phase & cross-phase stand reservation (>= 12 vox spacing) eliminates inter-NPC overlaps/stacks.
##   - Road-guided centerline routing keeps outdoor commutes predominantly on roads/lanes/plaza.
##   - Distance-based realistic walk speeds (~1.15-1.55 m/s) over a 300 s day cycle + raw-voxel ground sampling.
##   - Meaningful idle facing (hearths, tables, well, stalls, shrine, benches) + seated bench postures.
##   - Pure & deterministic, zero singletons, batched via VoxelNav.find_paths().

const LEG_NAMES := ["home_to_work", "work_to_market", "market_to_home"]
const DAY_SECONDS := 480.0        # 8-minute canonical cycle so realistic 1.18-1.52 m/s road walks never clamp
const VOX_PER_M := 16.0
const STAND_MIN_SEP := 13.0       # >= 13 vox keeps 9-vox capsules + shoulders cleanly separated
const CROSS_PHASE_SEP := 11.0
## At most this many residents share one work site (one barn, one stall, one yard).
const WORK_SITE_CAP := 4
## The evening gathering (market phase) spreads: at most this many residents stand in one GATHER_CELL x GATHER_CELL
## voxel cell (4 m), and the gathering includes doorsteps and the tavern or longhouse, not the green alone.
const GATHER_CELL := 64
const GATHER_CELL_CAP := 4
## ... and at most GATHER_AREA_CAP in one GATHER_AREA x GATHER_AREA voxel area (8 m), so neighbouring cells round the
## stalls cannot all fill (round eleven).
const GATHER_AREA := 128
const GATHER_AREA_CAP := 8
const GATHER_HALLS := ["tavern", "tavern_hall", "longhouse"]
## Where each trade works, in order of preference ("yard" = any farmstead or craft yard).
const WORK_ORDER := {
	&"farmer": ["barn", "farm", "yard", "stall"],
	&"herder": ["barn", "farm", "yard", "stall"],
	&"woodcutter": ["yard", "barn", "stall"],
	&"hunter": ["yard", "barn", "stall"],
	&"fisher": ["stall", "yard", "barn"],
	&"baker": ["stall", "craft", "yard", "barn"],
	&"merchant": ["stall", "craft", "yard", "barn"],
	&"trader": ["stall", "craft", "yard", "barn"],
	&"weaver": ["stall", "craft", "yard", "barn"],
	&"tailor": ["stall", "craft", "yard", "barn"],
	&"innkeep": ["stall", "craft", "yard", "barn"],
	&"artisan": ["craft", "stall", "yard", "barn"],
	&"smith": ["craft", "stall", "yard", "barn"],
	&"healer": ["craft", "yard", "stall", "barn"],
	&"bard": ["stall", "yard", "barn"],
}
const WORK_ORDER_DEFAULT := ["yard", "stall", "barn"]


static func plan_day(hamlet: Dictionary, residents_info: Dictionary, nav_info: Dictionary,
		threads := 4, opts := {}) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var nav: VoxelNav = nav_info.nav
	var vol: VoxelVolume = hamlet.volume
	var pal: VoxelPalette = hamlet.palette
	var door_boxes: Array = nav_info.door_boxes
	var avoid_rects: Array = nav_info.get("prop_avoid_rects", HamletNav.collect_prop_avoid_rects(hamlet))
	var road_graph: Dictionary = nav_info.get("road_graph", {})
	var use_roads: bool = bool(opts.get("use_roads", true))
	var reserve_stands: bool = bool(opts.get("reserve_stands", true))
	var homeward_spread: bool = bool(opts.get("homeward_spread", true))
	var agent := {open_doors = true, climb = true, door_cost = 40, smooth = true}

	# Canonical connected hub stand on the village green/road (guarantees every chosen stop is mutually reachable!).
	var sp: Vector3i = hamlet.anchors.spawn_road
	var hub_sn := nav.nearest_stand(Vector3(float(sp.x) + 0.5, float(sp.y), float(sp.z) + 0.5), 10)
	if hub_sn == HamletNav.INVALID_STAND:
		var gc: Vector3i = hamlet.anchors.green_centre
		hub_sn = nav.nearest_stand(Vector3(float(gc.x) + 0.5, float(gc.y), float(gc.z) + 0.5), 16)
	var hub := Vector3(float(hub_sn.x) + 0.5, float(hub_sn.y), float(hub_sn.z) + 0.5)
	var gc_v: Vector3i = hamlet.anchors.get("green_centre", sp)
	var green_focus := Vector3(float(gc_v.x) + 0.5, hub.y, float(gc_v.z) + 0.5)

	# Index placed buildings by slot and classify strictly ACTIVE (non-abandoned) landmarks & ruins.
	var by_slot := {}
	var active_barns: Array[Dictionary] = []
	var active_farms: Array[Dictionary] = []
	var active_crafts: Array[Dictionary] = []
	var ruined_slots: Array[Dictionary] = []
	var shrine_rec: Dictionary = {}
	var well_rec: Dictionary = {}

	for rec: Dictionary in hamlet.placed:
		var slot := int(rec.slot)
		by_slot[slot] = rec
		var btype := String(rec.get("type", ""))
		var st: Dictionary = rec.get("state", {})
		var kind: StringName = st.get("kind", &"standing")
		var is_abn := bool(st.get("abandoned", false))
		if btype == "well":
			well_rec = rec
		elif btype == "wayside_shrine":
			shrine_rec = rec
		elif kind == &"ruin":
			ruined_slots.append(rec)
		elif btype == "barn" and kind in [&"standing", &"rebuilt"] and not is_abn:
			active_barns.append(rec)
		elif kind in [&"standing", &"rebuilt"] and not is_abn:
			if btype == "farmstead":
				active_farms.append(rec)
			if btype in ["smithy", "smithy_house", "shop_house", "trading_post", "general_store", "cottage", "farmstead", "longhouse"]:
				active_crafts.append(rec)

	var res_list: Array = residents_info.get("residents", [])
	var n_res := res_list.size()

	# Per-phase reservation lists (empty when reserve_stands == false for negative-control testing).
	var res_home: Array[Vector3] = []
	var res_work: Array[Vector3] = []
	var res_market: Array[Vector3] = []
	var missing_upper_access: Array[Dictionary] = []

	# Pre-collect green bench seating spots (1 resident per wooden bench, seated flush at seat_h = 7.0 vox!).
	var bench_spots := _build_bench_spots(hamlet, nav, vol, hub, green_focus, agent)
	var bench_used := PackedByteArray()
	bench_used.resize(bench_spots.size())

	# Build a rich, well-spaced pool of market stands around stalls, well plaza, and green perimeter.
	var market_pool := _build_market_pool(hamlet, nav, well_rec, hub, green_focus, agent, avoid_rects,
			maxi(n_res + 28, 60), reserve_stands)

	# Pass 1: resolve every resident's Home stand FIRST so work/market stands never collide with someone's home stand!
	var home_data: Array[Dictionary] = []
	for ri in n_res:
		var r: Dictionary = res_list[ri]
		var home_slot := int(r.home_slot)
		var home_rec: Dictionary = by_slot.get(home_slot, {})
		var want_floor := int(r.home_floor)
		var excl_h: Array = res_home if reserve_stands else []
		var sep_h := STAND_MIN_SEP if reserve_stands else 0.0

		var home_pos := HamletNav.pick_building_stand(nav, home_rec, want_floor, hub, int(r.member_index), agent, excl_h, sep_h, true)
		var actual_floor := want_floor
		if home_pos == Vector3.INF and want_floor > 0:
			# Check whether upper floor is genuinely unreachable (e.g., stairless multi-storey dwelling!).
			var raw_up := HamletNav.pick_building_stand(nav, home_rec, want_floor, hub, 0, agent, [], 0.0, false)
			var floors: Array = home_rec.get("info", {}).get("floors", [])
			if raw_up == Vector3.INF and floors.size() >= 2:
				missing_upper_access.append({resident_id = String(r.resident_id), home_slot = home_slot})
			home_pos = HamletNav.pick_building_stand(nav, home_rec, 0, hub, int(r.member_index), agent, excl_h, sep_h, true)
			actual_floor = 0
		if home_pos == Vector3.INF:
			home_pos = HamletNav.pick_exterior_stand(nav, home_rec, hub, int(r.member_index), agent, excl_h, sep_h, avoid_rects)
			actual_floor = 0
		if home_pos == Vector3.INF:
			# Ghost-town / notable fallback: reserve a reachable stand near the village hub so home_pos is NEVER Vector3.INF.
			var hub_v := Vector3i(roundi(hub.x), roundi(hub.y), roundi(hub.z))
			home_pos = HamletNav.pick_near_point(nav, hub_v, hub, [0, 14, 24, 36, 48, 64], agent, excl_h, sep_h, avoid_rects, ri)
			if home_pos == Vector3.INF:
				home_pos = hub
			actual_floor = 0

		if reserve_stands:
			res_home.append(home_pos)
		var h_face := HamletNav.find_facing_target(home_rec, actual_floor, home_pos)
		home_data.append({
			home_rec = home_rec,
			home_slot = home_slot,
			home_floor = actual_floor,
			home_pos = home_pos,
			home_yaw = _yaw_toward(home_pos, h_face),
		})

	# Pass 2a: resolve ALL Work stands first (clear of res_work + res_home) so no later worker ever lands on an earlier market spot!
	var work_data: Array[Dictionary] = []
	var work_load := {}                      # work label -> residents already sent there (WORK_SITE_CAP)
	for ri in n_res:
		var r: Dictionary = res_list[ri]
		var hd: Dictionary = home_data[ri]
		var excl_w: Array = []
		if reserve_stands:
			excl_w.append_array(res_work)
			excl_w.append_array(res_home)
		var work := _pick_work_target(hamlet, nav, r, hd.home_rec as Dictionary, active_barns, active_farms, active_crafts,
				ruined_slots, shrine_rec, hub, green_focus, agent, ri, excl_w, avoid_rects, reserve_stands, work_load)
		work_load[String(work.label)] = int(work_load.get(String(work.label), 0)) + 1
		if reserve_stands:
			res_work.append(work.pos as Vector3)
		work_data.append(work)

	# Pass 2b: resolve ALL Market stands & bench seats (clear of res_market + res_home + ALL res_work) and queue road-guided legs!
	var plans: Array[Dictionary] = []
	var batch_from := PackedVector3Array()
	var batch_to := PackedVector3Array()
	var leg_meta: Array[Dictionary] = []

	for ri in n_res:
		var r: Dictionary = res_list[ri]
		var hd: Dictionary = home_data[ri]
		var home_slot: int = int(hd.home_slot)
		var home_pos: Vector3 = hd.home_pos
		var work: Dictionary = work_data[ri]

		var mkt := _assign_market_spot(r, ri, bench_spots, bench_used, market_pool, res_market, res_home, res_work,
				nav, hub, green_focus, agent, avoid_rects, reserve_stands)
		if reserve_stands:
			res_market.append(mkt.pos as Vector3)
			if bool(mkt.get("sitting", false)):
				res_market.append(mkt.seat_pos as Vector3)

		var spd_mps := _walk_speed_mps(r)
		# Stagger departures deterministically across residents so commuters stream naturally along lanes.
		var stag := float(posmod(ri * 5 + home_slot, maxi(1, n_res))) / float(maxi(1, n_res))
		var dep0 := 0.10 + stag * 0.05
		var dep1 := 0.50 + stag * 0.04
		var dep2 := 0.80 + stag * 0.03

		plans.append({
			resident_id = String(r.resident_id),
			name = String(r.name),
			role = r.role,
			age_band = r.get("age_band", &"adult"),
			is_notable = bool(r.is_notable),
			household_id = int(r.household_id),
			home_slot = home_slot,
			home_floor = int(hd.home_floor),
			home_pos = home_pos,
			home_yaw = float(hd.home_yaw),
			work_slot = int(work.slot),
			work_label = String(work.label),
			work_pos = work.pos as Vector3,
			work_yaw = _yaw_toward(work.pos as Vector3, work.face_target as Vector3),
			market_label = String(mkt.label),
			market_pos = mkt.pos as Vector3,
			market_seat_pos = mkt.get("seat_pos", mkt.pos) as Vector3,
			market_yaw = _yaw_toward(mkt.pos as Vector3, mkt.face_target as Vector3),
			market_sitting = bool(mkt.get("sitting", false)),
			market_seat_h = float(mkt.get("seat_h", 7.0)),
			walk_speed_mps = spd_mps,
			depart_t = [dep0, dep1, dep2],
			legs = [],
			arrived_all = false,
			valid_all = false,
			door_links = 0,
			stair_links = 0,
			total_cost = 0,
			total_dist_vox = 0.0,
		})

		# Queue all 3 daily legs (with road-centerline intermediate waypoints when use_roads == true).
		var leg_defs := [
			[home_pos, work.pos as Vector3, home_slot, int(work.slot)],
			[work.pos as Vector3, mkt.pos as Vector3, int(work.slot), int(mkt.get("slot", 0))],
			[mkt.pos as Vector3, home_pos, int(mkt.get("slot", 0)), home_slot],
		]
		for ldi in leg_defs.size():
			var ld: Array = leg_defs[ldi]
			var a: Vector3 = ld[0]
			var b: Vector3 = ld[1]
			var wps: Array[Vector3] = HamletNav.plan_road_waypoints(road_graph, a, b, int(ld[2]), int(ld[3])) if use_roads else ([] as Array[Vector3])
			# Homeward at dusk (round twelve): leave the green by the rim on the side of one's own home, not by the one
			# road across it, so the walk home fans out instead of making the green a highway.
			if ldi == 2 and homeward_spread:
				# no road waypoint in the green's middle for anyone walking home (the doorstep ones' roads too)
				var kept: Array[Vector3] = []
				for wq: Vector3 in wps:
					if Vector2(wq.x - green_focus.x, wq.z - green_focus.z).length() >= HOMEWARD_CORE:
						kept.append(wq)
				wps = kept
				var rim := _homeward_rim(nav, green_focus, a, b)
				if not rim.is_empty():
					var rest: Array[Vector3] = HamletNav.plan_road_waypoints(road_graph, rim[-1], b, -1, int(ld[3])) if use_roads else ([] as Array[Vector3])
					wps = rim
					for wq: Vector3 in rest:
						if Vector2(wq.x - green_focus.x, wq.z - green_focus.z).length() >= HOMEWARD_CORE:
							wps.append(wq)
			var seg_start := batch_from.size()
			var prev_p := a
			for wp: Vector3 in wps:
				batch_from.append(prev_p)
				batch_to.append(wp)
				prev_p = wp
			batch_from.append(prev_p)
			batch_to.append(b)
			leg_meta.append({
				start = seg_start,
				count = batch_from.size() - seg_start,
				from_pos = a,
				to_pos = b,
				road_guided = not wps.is_empty(),
			})

	var seg_results: Array = nav.find_paths(batch_from, batch_to, agent, threads)

	var legs_total := leg_meta.size()
	var legs_ok := 0
	var legs_valid := 0
	var stuck := 0
	var total_doors := 0
	var total_stairs := 0
	var res_with_doors := 0
	var res_with_stairs := 0
	var bad_details: Array[String] = []
	var spd_min := 1e9
	var spd_max := 0.0

	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)

	for ri in plans.size():
		var pl: Dictionary = plans[ri]
		var all_ok := true
		var all_valid := true
		var r_doors := 0
		var r_stairs := 0
		var r_cost := 0
		var r_dist := 0.0
		var leg_arr: Array[Dictionary] = []
		var spd_mps: float = float(pl.walk_speed_mps)
		var spd_vox := spd_mps * VOX_PER_M
		var dep_arr: Array = pl.depart_t
		var max_end := [0.45, 0.71, 0.97]

		for li in 3:
			var lm: Dictionary = leg_meta[ri * 3 + li]
			var s0: int = int(lm.start)
			var cnt: int = int(lm.count)
			var res: Dictionary
			if cnt == 1:
				res = seg_results[s0]
			else:
				var sub: Array = []
				for k in cnt:
					sub.append(seg_results[s0 + k])
				res = HamletNav.stitch_path_segments(sub)

			var ok := bool(res.get("ok", false))
			var val := NavHelpers.validate_path(nav, res, vol, pal, door_boxes) if ok else {ok = false, why = str(res.get("why", "no path"))}
			# Automatic fallback to direct single-query VoxelNav A* if a road waypoint was obstructed.
			if (not ok or not bool(val.ok)) and cnt > 1:
				var direct: Dictionary = nav.find_path(lm.from_pos as Vector3, lm.to_pos as Vector3, agent)
				var d_ok := bool(direct.get("ok", false))
				var d_val := NavHelpers.validate_path(nav, direct, vol, pal, door_boxes) if d_ok else {ok = false, why = str(direct.get("why", "no path"))}
				if d_ok and bool(d_val.ok):
					res = direct
					ok = d_ok
					val = d_val

			if ok:
				legs_ok += 1
			else:
				all_ok = false
			if bool(val.ok):
				legs_valid += 1
			else:
				all_valid = false
				if bad_details.size() < 12:
					bad_details.append("%s %s: %s" % [pl.resident_id, LEG_NAMES[li], str(val.why)])

			var d_cnt := 0
			var s_cnt := 0
			for lk: Dictionary in res.get("links", []):
				var k := str(lk.get("kind", ""))
				if k == "door":
					d_cnt += 1
				elif k == "stair":
					s_cnt += 1
			r_doors += d_cnt
			r_stairs += s_cnt
			r_cost += int(res.get("cost", 0))
			var pts: PackedVector3Array = res.get("points", PackedVector3Array())
			var raw_pts: PackedVector3Array = res.get("raw_points", PackedVector3Array())
			var ldist := _polyline_len(raw_pts) if raw_pts.size() >= 2 else _polyline_len(pts)
			r_dist += ldist

			# Distance-based realistic duration over DAY_SECONDS so walk speed stays tightly around 1.15-1.55 m/s.
			var t_start := float(dep_arr[li])
			var dur_dt := ldist / maxf(1.0, spd_vox * DAY_SECONDS)
			var max_dt := maxf(0.015, float(max_end[li]) - t_start)
			var eff_dt := clampf(dur_dt, 0.004, max_dt)
			var eff_spd_mps := (ldist / VOX_PER_M) / maxf(0.5, eff_dt * DAY_SECONDS)
			if ldist >= 32.0:
				spd_min = minf(spd_min, eff_spd_mps)
				spd_max = maxf(spd_max, eff_spd_mps)

			leg_arr.append({
				name = LEG_NAMES[li],
				ok = ok,
				valid = bool(val.ok),
				why = str(val.why),
				points = pts,
				raw_points = raw_pts,
				links = res.get("links", []),
				cost = int(res.get("cost", 0)),
				dist_vox = ldist,
				doors = d_cnt,
				stairs = s_cnt,
				t_start = t_start,
				t_end = t_start + eff_dt,
				speed_mps = eff_spd_mps,
			})

			# Canonical waypoint hash update (millivoxel quantized for exact determinism).
			var buf := PackedInt32Array()
			buf.resize(pts.size() * 3 + 2)
			buf[0] = ri
			buf[1] = li
			for pi in pts.size():
				var p := pts[pi]
				buf[2 + pi * 3 + 0] = roundi(p.x * 1000.0)
				buf[2 + pi * 3 + 1] = roundi(p.y * 1000.0)
				buf[2 + pi * 3 + 2] = roundi(p.z * 1000.0)
			hc.update(buf.to_byte_array())

		pl.legs = leg_arr
		pl.arrived_all = all_ok
		pl.valid_all = all_valid
		pl.door_links = r_doors
		pl.stair_links = r_stairs
		pl.total_cost = r_cost
		pl.total_dist_vox = r_dist
		total_doors += r_doors
		total_stairs += r_stairs
		if r_doors > 0:
			res_with_doors += 1
		if r_stairs > 0:
			res_with_stairs += 1
		if not all_ok or not all_valid:
			stuck += 1

	# Deterministic departure micro-stagger so two commuters sharing a road/lane (or passing a stationary
	# neighbor during commute windows) never occupy the same voxel at the same instant (keeps walk speed identical!).
	if reserve_stands and plans.size() > 1:
		var check_ts := [0.15, 0.22, 0.55, 0.85]
		var leg_caps := [0.45, 0.71, 0.97]
		for _pass in 8:
			var nudged := false
			for tt: float in check_ts:
				for ri in plans.size():
					var si := sample_at(plans[ri], tt)
					var pi: Vector3 = si.pos
					for rj in ri:
						var sj := sample_at(plans[rj], tt)
						var pj: Vector3 = sj.pos
						if absf(pi.y - pj.y) <= 8.0 and Vector2(pi.x - pj.x, pi.z - pj.z).length() < 7.0:
							var mover := ri if bool(si.moving) else (rj if bool(sj.moving) else -1)
							if mover < 0:
								continue
							var sm := si if mover == ri else sj
							var li := 0 if sm.phase == "to_work" else (1 if sm.phase == "to_market" else 2)
							var lg: Dictionary = plans[mover].legs[li]
							var dur := float(lg.t_end) - float(lg.t_start)
							var ns := float(lg.t_start) + 0.004
							if ns + dur <= float(leg_caps[li]):
								lg["t_start"] = ns
								lg["t_end"] = ns + dur
								nudged = true
								break
			if not nudged:
				break

	var digest := hc.finish()
	var seated_count := 0
	for pl: Dictionary in plans:
		if bool(pl.get("market_sitting", false)):
			seated_count += 1
	return {
		schedules = plans,
		hub = hub,
		legs_total = legs_total,
		legs_ok = legs_ok,
		legs_valid = legs_valid,
		stuck = stuck,
		total_door_links = total_doors,
		total_stair_links = total_stairs,
		residents_with_doors = res_with_doors,
		residents_with_stairs = res_with_stairs,
		seated_count = seated_count,
		missing_upper_access = missing_upper_access,
		speed_min_mps = spd_min if spd_min < 1e8 else 0.0,
		speed_max_mps = spd_max,
		bad_details = bad_details,
		hash = digest.decode_s64(0),
		sha256 = digest.hex_encode(),
		elapsed_ms = Time.get_ticks_msec() - t0,
	}


## Sample a resident's ground-snapped voxel position, facing yaw, walk state, and seated bench state at `day_t in [0, 1)`.
## Returns `{pos, yaw, moving, phase, sitting, seat_h}`.
static func sample_at(plan: Dictionary, day_t: float) -> Dictionary:
	var t := fposmod(day_t, 1.0)
	var legs: Array = plan.get("legs", [])
	var h_yaw := float(plan.get("home_yaw", 0.0))
	var w_yaw := float(plan.get("work_yaw", PI * 0.5))
	var m_yaw := float(plan.get("market_yaw", PI))
	if legs.size() < 3:
		return {pos = plan.home_pos, yaw = h_yaw, moving = false, phase = "home", sitting = false, seat_h = 0.0}
	var l0: Dictionary = legs[0]
	var l1: Dictionary = legs[1]
	var l2: Dictionary = legs[2]
	var t0s := float(l0.get("t_start", 0.10))
	var t0e := float(l0.get("t_end", 0.25))
	var t1s := float(l1.get("t_start", 0.50))
	var t1e := float(l1.get("t_end", 0.65))
	var t2s := float(l2.get("t_start", 0.80))
	var t2e := float(l2.get("t_end", 0.94))

	if t < t0s:
		return {pos = plan.home_pos, yaw = h_yaw, moving = false, phase = "morning_home", sitting = false, seat_h = 0.0}
	if t < t0e:
		return _sample_leg(l0, (t - t0s) / maxf(0.0001, t0e - t0s), "to_work")
	if t < t1s:
		return {pos = plan.work_pos, yaw = w_yaw, moving = false, phase = "work", sitting = false, seat_h = 0.0}
	if t < t1e:
		return _sample_leg(l1, (t - t1s) / maxf(0.0001, t1e - t1s), "to_market")
	if t < t2s:
		var is_sit := bool(plan.get("market_sitting", false))
		var m_pos: Vector3 = plan.get("market_seat_pos", plan.market_pos) if is_sit else plan.market_pos
		return {pos = m_pos, yaw = m_yaw, moving = false, phase = "market", sitting = is_sit, seat_h = float(plan.get("market_seat_h", 7.0)) if is_sit else 0.0}
	if t < t2e:
		return _sample_leg(l2, (t - t2s) / maxf(0.0001, t2e - t2s), "to_home")
	return {pos = plan.home_pos, yaw = h_yaw, moving = false, phase = "evening_home", sitting = false, seat_h = 0.0}


static func _sample_leg(leg: Dictionary, u: float, phase: String) -> Dictionary:
	# Sample along raw_points (exact per-voxel floor y -> <= 0.5 vox vertical error) with 4-step lookahead yaw!
	var pts: PackedVector3Array = leg.get("raw_points", PackedVector3Array())
	if pts.size() < 2:
		pts = leg.get("points", PackedVector3Array())
	if pts.is_empty():
		return {pos = Vector3.ZERO, yaw = 0.0, moving = false, phase = phase, sitting = false, seat_h = 0.0}
	if pts.size() == 1:
		return {pos = pts[0], yaw = 0.0, moving = false, phase = phase, sitting = false, seat_h = 0.0}
	var total := _polyline_len(pts)
	var target := clampf(u, 0.0, 1.0) * total
	var acc := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		if acc + seg >= target or i == pts.size() - 2:
			var frac := clampf((target - acc) / maxf(0.001, seg), 0.0, 1.0)
			var p := a.lerp(b, frac)
			# On steep 2-4 vox stair risers, step crisply onto the tread at cell midpoint so sample y stays <= 0.5 vox of true floor.
			if absf(b.y - a.y) >= 1.5:
				p.y = a.y if frac < 0.5 else b.y
			var look_i := mini(pts.size() - 1, i + 4)
			var d := pts[look_i] - a
			if Vector2(d.x, d.z).length_squared() < 1e-4:
				d = b - a
			var yaw := atan2(d.x, d.z) if Vector2(d.x, d.z).length_squared() > 1e-4 else 0.0
			return {pos = p, yaw = yaw, moving = true, phase = phase, sitting = false, seat_h = 0.0}
		acc += seg
	return {pos = pts[pts.size() - 1], yaw = 0.0, moving = false, phase = phase, sitting = false, seat_h = 0.0}


## Measure outdoor road/lane/verge/plaza/footpath share across all planned schedule legs.
static func measure_road_share(hamlet: Dictionary, sch: Dictionary) -> Dictionary:
	var nx := int(hamlet.nx)
	var nz := int(hamlet.nz)
	var surf: PackedByteArray = hamlet.get("surface_kind", PackedByteArray())
	var bldg_fps: Array[Rect2i] = []
	for rec: Dictionary in hamlet.placed:
		var fp: Rect2i = rec.get("info", {}).get("footprint", Rect2i())
		if fp.size != Vector2i.ZERO:
			bldg_fps.append(fp)

	var outdoor := 0
	var road_like := 0     # main road (1), village lane (2), verge (3), green plaza (4), front footpath (8)
	var main_lane_plaza := 0  # strictly surface_kind in [1, 2, 3, 4]
	var grass := 0
	var pad_garden := 0

	for pl: Dictionary in sch.schedules:
		for leg: Dictionary in pl.legs:
			var raw: PackedVector3Array = leg.get("raw_points", leg.get("points", PackedVector3Array()))
			for p: Vector3 in raw:
				var x := clampi(floori(p.x), 0, nx - 1)
				var z := clampi(floori(p.z), 0, nz - 1)
				var inside_b := false
				for fp: Rect2i in bldg_fps:
					if fp.has_point(Vector2i(x, z)):
						inside_b = true
						break
				if inside_b:
					continue
				outdoor += 1
				var sk := surf[z * nx + x] if not surf.is_empty() else 0
				if sk in [1, 2, 3, 4]:
					main_lane_plaza += 1
					road_like += 1
				elif sk == 8:
					road_like += 1
				elif sk == 0:
					grass += 1
				else:
					pad_garden += 1

	var denom := float(maxi(1, outdoor))
	return {
		outdoor_vox = outdoor,
		road_and_walk_pct = 100.0 * float(road_like) / denom,
		road_lane_plaza_pct = 100.0 * float(main_lane_plaza) / denom,
		grass_pct = 100.0 * float(grass) / denom,
		pad_pct = 100.0 * float(pad_garden) / denom,
	}


# ================================================================== Stand Pools & Target Selection

static func _walk_speed_mps(r: Dictionary) -> float:
	match r.get("age_band", &"adult"):
		&"child":
			return 1.25
		&"youth":
			return 1.52
		&"elder":
			return 1.18
		_:
			return 1.44


static func _yaw_toward(from_p: Vector3, to_p: Vector3) -> float:
	var dx := to_p.x - from_p.x
	var dz := to_p.z - from_p.z
	if dx * dx + dz * dz < 1e-4:
		return 0.0
	return atan2(dx, dz)


static func _build_bench_spots(hamlet: Dictionary, nav: VoxelNav, vol: VoxelVolume, hub: Vector3,
		green_focus: Vector3, agent: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var gc: Vector3i = hamlet.anchors.get("green_centre", Vector3i.ZERO)
	var benches: Array = hamlet.anchors.get("benches", [])
	for bi in benches.size():
		var bp: Vector3i = benches[bi]
		# Prefer benches on the central village green (within 95 vox of green_centre).
		if Vector2(float(bp.x - gc.x), float(bp.z - gc.z)).length() > 95.0:
			continue
		# Detect bench long axis (horizontal along X vs vertical along Z) from voxel plank top at y + 6.
		var plank_y := bp.y + 6
		var is_horiz := vol.get_voxel(bp.x + 5, plank_y, bp.z) != 0 and vol.get_voxel(bp.x - 5, plank_y, bp.z) != 0
		var normal: Vector3
		var along: Vector3
		if is_horiz:
			normal = Vector3(0.0, 0.0, -1.0 if float(gc.z) < float(bp.z) else 1.0)
			along = Vector3(1.0, 0.0, 0.0)
		else:
			normal = Vector3(-1.0 if float(gc.x) < float(bp.x) else 1.0, 0.0, 0.0)
			along = Vector3(0.0, 0.0, 1.0)
		var bc := Vector3(float(bp.x) + 0.5, float(bp.y), float(bp.z) + 0.5)
		var placed_bench := false
		for n_dir: Vector3 in [normal, -normal]:
			if placed_bench:
				break
			for a_off: float in [0.0, 4.0, -4.0]:
				var stand_try := bc + along * a_off + n_dir * 8.0
				var sn := nav.nearest_stand(stand_try, 6)
				if sn == HamletNav.INVALID_STAND:
					continue
				var stand_p := Vector3(float(sn.x) + 0.5, float(sn.y), float(sn.z) + 0.5)
				if not nav.capsule_clear(stand_p):
					continue
				if not bool(nav.find_path(hub, stand_p, agent).get("ok", false)):
					continue
				var seat_p := Vector3(bc.x + along.x * a_off + n_dir.x * 4.5, float(sn.y), bc.z + along.z * a_off + n_dir.z * 4.5)
				out.append({
					label = "green_bench_%d" % bi,
					slot = 0,
					pos = stand_p,
					seat_pos = seat_p,
					face_target = stand_p + n_dir * 24.0,
					sitting = true,
					seat_h = 7.0,
				})
				placed_bench = true
				break
	return out


static func _build_market_pool(hamlet: Dictionary, nav: VoxelNav, well_rec: Dictionary, hub: Vector3,
		green_focus: Vector3, agent: Dictionary, avoid_rects: Array, want_count: int,
		enforce_sep: bool) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	var used_pts: Array[Vector3] = []
	var min_sep := STAND_MIN_SEP if enforce_sep else 0.0

	var try_add := func(cand: Vector3, lbl: String, sl: int, face_t: Vector3) -> bool:
		var sn := nav.nearest_stand(cand, 6)
		if sn == HamletNav.INVALID_STAND:
			return false
		var p := Vector3(float(sn.x) + 0.5, float(sn.y), float(sn.z) + 0.5)
		if not nav.capsule_clear(p):
			return false
		if not HamletNav._stand_allowed(p, used_pts, min_sep, avoid_rects):
			return false
		if not bool(nav.find_path(hub, p, agent).get("ok", false)):
			return false
		used_pts.append(p)
		pool.append({label = lbl, slot = sl, pos = p, face_target = face_t, sitting = false, seat_h = 0.0})
		return true

	# 1. Well plaza inner & outer rings (facing toward the central stone well).
	if not well_rec.is_empty():
		var wc := (well_rec.lot as Rect2i).get_center()
		var wf := Vector3(float(wc.x) + 0.5, hub.y, float(wc.y) + 0.5)
		var py := float(int(well_rec.pad_h) + 1)
		for rad: float in [24.0, 38.0]:
			for k in 12:
				var ang := float(k) * (TAU / 12.0) + (0.26 if rad > 30.0 else 0.0)
				try_add.call(Vector3(wf.x + cos(ang) * rad, py, wf.z + sin(ang) * rad),
						"well", int(well_rec.slot), wf)

	# 1b. Doorsteps: one stand outside each standing house (four at a tavern or longhouse), facing its door, so the
	# evening is also spent at home doors and the hall, not all on the green (lane scenes, round ten).
	for rec: Dictionary in hamlet.get("placed", []):
		var btype := String(rec.get("type", ""))
		var st: Dictionary = rec.get("state", {})
		if btype in ["well", "barn", "wayside_shrine"] or bool(st.get("abandoned", false)) \
				or not (st.get("kind", &"standing") in [&"standing", &"rebuilt"]):
			continue
		var info: Dictionary = rec.get("info", {})
		var door_v: Vector3i = info.get("street", Vector3i.ZERO)
		var face := Vector3(float(door_v.x) + 0.5, float(door_v.y), float(door_v.z) + 0.5)
		var n_steps := 4 if btype in GATHER_HALLS else 1
		for v in n_steps:
			var dp := HamletNav.pick_exterior_stand(nav, rec, hub, v + 1, agent, used_pts, min_sep, avoid_rects)
			if dp == Vector3.INF:
				continue
			used_pts.append(dp)
			pool.append({label = "hall" if btype in GATHER_HALLS else "doorstep", slot = int(rec.get("slot", 0)), pos = dp,
					face_target = face, sitting = false, seat_h = 0.0})

	# 2. Active market stalls: customer stands cleanly outside stall_rects.grow(6), facing the counter!
	var stalls: Array = hamlet.anchors.get("stalls", [])
	for si in stalls.size():
		var sv: Vector3i = stalls[si]
		var sf := Vector3(float(sv.x) + 0.5, float(sv.y), float(sv.z) + 0.5)
		for k in 12:
			var ang := float(k) * (TAU / 12.0)
			for rad: float in [26.0, 34.0]:
				if try_add.call(Vector3(sf.x + cos(ang) * rad, float(sv.y), sf.z + sin(ang) * rad),
						"market_stall_%d" % si, 0, sf):
					break

	# 3. Broader village green perimeter stands so large hamlets never run out of spaced market spots.
	var gc: Vector3i = hamlet.anchors.get("green_centre", Vector3i(roundi(hub.x), roundi(hub.y), roundi(hub.z)))
	for rad: float in [48.0, 62.0, 76.0, 92.0, 110.0]:
		if pool.size() >= want_count:
			break
		for k in 18:
			if pool.size() >= want_count:
				break
			var ang := float(k) * (TAU / 18.0) + rad * 0.03
			try_add.call(Vector3(float(gc.x) + cos(ang) * rad, float(gc.y), float(gc.z) + sin(ang) * rad),
					"green_plaza", 0, green_focus)

	if pool.is_empty():
		pool.append({label = "green", slot = 0, pos = hub, face_target = green_focus, sitting = false, seat_h = 0.0})
	return pool


static func _assign_market_spot(r: Dictionary, ri: int, bench_spots: Array[Dictionary], bench_used: PackedByteArray,
		market_pool: Array[Dictionary], res_market: Array[Vector3], res_home: Array[Vector3], res_work: Array[Vector3],
		nav: VoxelNav, hub: Vector3, green_focus: Vector3, agent: Dictionary, avoid_rects: Array,
		reserve_stands: bool) -> Dictionary:
	# Non-reserving negative control: modulo over only the first 5 spots to reproduce multi-resident stacks!
	if not reserve_stands:
		var small_n := mini(5, market_pool.size())
		return market_pool[(ri * 3 + int(r.home_slot)) % maxi(1, small_n)]

	var all_excl: Array[Vector3] = []
	all_excl.append_array(res_market)
	all_excl.append_array(res_home)
	all_excl.append_array(res_work)

	# Assign elders, priests, or resting residents to available wooden green benches (1 resident per bench).
	var want_bench: bool = (r.get("age_band", &"adult") == &"elder" or r.role in [&"priest", &"elder", &"scholar", &"weaver"] or (ri % 6 == 2))
	if want_bench:
		for bi in bench_spots.size():
			if bench_used[bi] == 1:
				continue
			var bs: Dictionary = bench_spots[bi]
			if HamletNav._stand_allowed(bs.pos as Vector3, res_market, STAND_MIN_SEP, []) \
					and HamletNav._stand_allowed(bs.seat_pos as Vector3, all_excl, CROSS_PHASE_SEP, []) \
					and not gather_full(bs.pos as Vector3, res_market):
				bench_used[bi] = 1
				return bs

	var n := market_pool.size()
	# Pass 1: strictly clear of all phases (>= CROSS_PHASE_SEP) and market phase (>= STAND_MIN_SEP).
	for k in n:
		var idx := posmod(ri * 3 + int(r.home_slot) + k, n)
		var cand: Dictionary = market_pool[idx]
		var cp: Vector3 = cand.pos
		if HamletNav._stand_allowed(cp, res_market, STAND_MIN_SEP, avoid_rects) \
				and HamletNav._stand_allowed(cp, res_home, CROSS_PHASE_SEP, []) \
				and HamletNav._stand_allowed(cp, res_work, CROSS_PHASE_SEP, []) \
				and not gather_full(cp, res_market):
			return cand

	# Pass 2: clear of market phase (>= STAND_MIN_SEP) and cross-phase (>= 6.0, zero exact stacks!).
	for k in n:
		var idx := posmod(ri * 3 + k, n)
		var cand: Dictionary = market_pool[idx]
		var cp: Vector3 = cand.pos
		if HamletNav._stand_allowed(cp, res_market, STAND_MIN_SEP, avoid_rects) \
				and HamletNav._stand_allowed(cp, res_home, 6.0, []) \
				and HamletNav._stand_allowed(cp, res_work, 6.0, []) \
				and not gather_full(cp, res_market):
			return cand

	# Pass 3: expand search around green_centre for an unreserved stand clear of all phases.
	var hub_v := Vector3i(roundi(green_focus.x), roundi(green_focus.y), roundi(green_focus.z))
	var extra := Vector3.INF
	for vi in 8:                                     # (a variant whose 4 m cell is not already full)
		extra = HamletNav.pick_near_point(nav, hub_v, hub, [20, 34, 48, 64, 80, 96, 116, 136, 160], agent, all_excl, CROSS_PHASE_SEP, avoid_rects, ri + vi * 5)
		if extra != Vector3.INF and not gather_full(extra, res_market):
			break
		extra = Vector3.INF
	if extra == Vector3.INF:
		extra = HamletNav.pick_near_point(nav, hub_v, hub, [20, 34, 48, 64, 80, 96, 116], agent, res_market, STAND_MIN_SEP, avoid_rects, ri)
	if extra != Vector3.INF:
		return {label = "green_plaza", slot = 0, pos = extra, face_target = green_focus, sitting = false, seat_h = 0.0}
	return market_pool[ri % n]


## How a resident leaving the green at `a` for home `b` steps off it without crossing its middle: out to the rim
## (HOMEWARD_RIM voxels from the green's centre) on their own side, round the rim in steps of at most 60 degrees, and off
## it on the bearing of home, each point a free stand (a few voxels' jitter per resident so the rim is no single file).
## Empty when home is inside the rim or the straight walk home keeps clear of the middle (HOMEWARD_CORE) anyway.
const HOMEWARD_RIM := 118.0
const HOMEWARD_CORE := 70.0

static func _homeward_rim(nav: VoxelNav, centre: Vector3, a: Vector3, b: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var c2 := Vector2(centre.x, centre.z)
	var b2 := Vector2(b.x, b.z)
	var a2 := Vector2(a.x, a.z)
	if b2.distance_to(c2) <= HOMEWARD_RIM:
		return out
	# (only someone leaving from the green itself; the roads would take them back through its middle, the plaza
	# portal, whatever the straight line does)
	if a2.distance_to(c2) > HOMEWARD_RIM + 20.0:
		return out
	var a_ang := (a2 - c2).angle() if a2.distance_to(c2) > 4.0 else (b2 - c2).angle()
	var b_ang := (b2 - c2).angle()
	var sweep := angle_difference(a_ang, b_ang)
	var steps := maxi(1, ceili(absf(sweep) / deg_to_rad(60.0)))
	var jitter := (float(int(absf(a.x * 7.0 + a.z * 13.0)) % 5) - 2.0) * 6.0
	for k in steps + 1:
		var ang := a_ang + sweep * float(k) / float(steps)
		var p := c2 + Vector2(cos(ang), sin(ang)) * (HOMEWARD_RIM + jitter)
		var sn := nav.nearest_stand(Vector3(p.x, b.y, p.y), 10)
		if sn == HamletNav.INVALID_STAND:
			continue
		var q := Vector3(float(sn.x) + 0.5, float(sn.y), float(sn.z) + 0.5)
		if out.is_empty() or out[-1].distance_to(q) > 6.0:
			out.append(q)
	return out


## True when the GATHER_CELL cell or the GATHER_AREA area of `p` already holds its cap of `pts`.
static func gather_full(p: Vector3, pts: Array) -> bool:
	return gather_cell_count(p, pts) >= GATHER_CELL_CAP or gather_cell_count(p, pts, GATHER_AREA) >= GATHER_AREA_CAP


## How many of `pts` stand in the `cell`-voxel square of `p` (same storey).
static func gather_cell_count(p: Vector3, pts: Array, cell: int = GATHER_CELL) -> int:
	var cx := floori(p.x / float(cell))
	var cz := floori(p.z / float(cell))
	var n := 0
	for q_v: Variant in pts:
		if q_v is Vector3:
			var q: Vector3 = q_v
			if floori(q.x / float(cell)) == cx and floori(q.z / float(cell)) == cz and absf(q.y - p.y) <= 8.0:
				n += 1
	return n


## Keep every stand clear of fire, forge, hearth and hazard props placed after the day was planned (the scene's
## stations and fair). `zones`: [{centre: Vector2 (voxel x, z), r: float (voxels)}]. A home, work or gathering stand
## inside a zone moves to the nearest free stand outside every zone, on the side away from the zone's centre, and
## the legs that end or start there gain that last step (so they still join). A seat inside a zone is given up.
## Returns the number of stands moved.
static func keep_clear(schedule_info: Dictionary, zones: Array, nav: VoxelNav) -> int:
	var moved := 0
	var plans: Array = schedule_info.get("schedules", [])
	var taken: Array[Vector3] = []
	for pl: Dictionary in plans:
		for k: String in ["home_pos", "work_pos", "market_pos"]:
			if pl.get(k) is Vector3:
				taken.append(pl[k] as Vector3)
	for pl: Dictionary in plans:
		if bool(pl.get("market_sitting", false)) and pl.get("market_seat_pos") is Vector3 \
				and in_zone(pl.market_seat_pos as Vector3, zones) >= 0:
			pl["market_sitting"] = false
		for k: String in ["home_pos", "work_pos", "market_pos"]:
			if not (pl.get(k) is Vector3):
				continue
			var p: Vector3 = pl[k]
			var zi := in_zone(p, zones)
			if zi < 0:
				continue
			var mk: Array[Vector3] = []
			if k == "market_pos":
				for o: Dictionary in plans:
					if o != pl and o.get("market_pos") is Vector3:
						mk.append(o.market_pos as Vector3)
			var np := _clear_of_zones(p, zones[zi] as Dictionary, zones, nav, taken, mk)
			if np == Vector3.INF:
				continue
			pl[k] = np
			taken.append(np)
			moved += 1
			var legs: Array = pl.get("legs", [])
			if legs.size() < 3:
				continue
			# home: start of leg 0, end of leg 2; work: end of 0, start of 1; market: end of 1, start of 2.
			var ends := {"home_pos": [[0, true], [2, false]], "work_pos": [[0, false], [1, true]], "market_pos": [[1, false], [2, true]]}
			for e: Array in ends[k]:
				var lg: Dictionary = legs[int(e[0])]
				for key: String in ["raw_points", "points"]:
					var pts: PackedVector3Array = lg.get(key, PackedVector3Array())
					if pts.is_empty():
						continue
					if bool(e[1]):
						pts.insert(0, np)
					else:
						pts.append(np)
					lg[key] = pts
	return moved


## The index of the zone `p` stands in, or -1.
static func in_zone(p: Vector3, zones: Array) -> int:
	for i in zones.size():
		var z: Dictionary = zones[i]
		if Vector2(p.x, p.z).distance_to(z.centre as Vector2) < float(z.r):
			return i
	return -1


static func _clear_of_zones(p: Vector3, z: Dictionary, zones: Array, nav: VoxelNav, taken: Array[Vector3], gathered: Array[Vector3] = []) -> Vector3:
	var c: Vector2 = z.centre
	var out := Vector2(p.x, p.z) - c
	var base := atan2(out.y, out.x) if out.length() > 0.5 else 0.0
	for extra: float in [4.0, 10.0, 18.0, 28.0]:
		for k in 9:
			var ang := base + float((k + 1) / 2) * 0.45 * (1.0 if k % 2 == 0 else -1.0)
			var rr := float(z.r) + extra
			var cand := Vector3(c.x + cos(ang) * rr, p.y, c.y + sin(ang) * rr)
			var sn := nav.nearest_stand(cand, 4)
			if sn == HamletNav.INVALID_STAND:
				continue
			var q := Vector3(float(sn.x) + 0.5, float(sn.y), float(sn.z) + 0.5)
			if in_zone(q, zones) >= 0 or not nav.capsule_clear(q):
				continue
			if not HamletNav._stand_allowed(q, taken, CROSS_PHASE_SEP, []):
				continue
			if not gathered.is_empty() and gather_full(q, gathered):
				continue
			return q
	return Vector3.INF


static func _pick_work_target(hamlet: Dictionary, nav: VoxelNav, r: Dictionary, home_rec: Dictionary,
		active_barns: Array[Dictionary], active_farms: Array[Dictionary], active_crafts: Array[Dictionary],
		ruined_slots: Array[Dictionary], shrine_rec: Dictionary, hub: Vector3, green_focus: Vector3,
		agent: Dictionary, idx: int, excl_w: Array, avoid_rects: Array, reserve_stands: bool,
		site_load: Dictionary = {}) -> Dictionary:
	var role: StringName = r.role
	var home_slot := int(r.home_slot)
	var home_c := Vector2((home_rec.lot as Rect2i).get_center()) if home_rec.has("lot") else Vector2(hub.x, hub.z)
	var sep := STAND_MIN_SEP if reserve_stands else 0.0

	# 1. Priests tend the wayside shrine (each priest gets a distinct stand facing the shrine).
	if role == &"priest" and not shrine_rec.is_empty():
		var sp := HamletNav.pick_exterior_stand(nav, shrine_rec, hub, idx, agent, excl_w, sep, avoid_rects)
		if sp != Vector3.INF:
			return {
				slot = int(shrine_rec.slot),
				label = "shrine_slot_%d" % int(shrine_rec.slot),
				pos = sp,
				face_target = HamletNav.find_facing_target(shrine_rec, 0, sp),
			}

	# 2. Guards patrol active settlement approaches — and inspect burned ruins when fire struck the hamlet!
	if role == &"guard":
		if not ruined_slots.is_empty():
			var ruin_r: Dictionary = ruined_slots[idx % ruined_slots.size()]
			var rp := HamletNav.pick_exterior_stand(nav, ruin_r, hub, idx, agent, excl_w, sep, avoid_rects)
			if rp != Vector3.INF:
				return {
					slot = int(ruin_r.slot),
					label = "guard_ruin_slot_%d" % int(ruin_r.slot),
					pos = rp,
					face_target = HamletNav.find_facing_target(ruin_r, 0, rp),
				}
		var patrol_pool: Array[Dictionary] = active_barns if not active_barns.is_empty() else (active_farms if not active_farms.is_empty() else active_crafts)
		if not patrol_pool.is_empty():
			var b_r: Dictionary = patrol_pool[idx % patrol_pool.size()]
			var bp := HamletNav.pick_exterior_stand(nav, b_r, hub, idx, agent, excl_w, sep, avoid_rects)
			if bp != Vector3.INF:
				return {
					slot = int(b_r.slot),
					label = "guard_patrol_slot_%d" % int(b_r.slot),
					pos = bp,
					face_target = HamletNav.find_facing_target(b_r, 0, bp),
				}

	# 3. Children play near the shrine grove or an active neighbor's front yard.
	if r.get("age_band", &"adult") == &"child":
		if not shrine_rec.is_empty() and idx % 2 == 0:
			var sp := HamletNav.pick_exterior_stand(nav, shrine_rec, hub, idx + 3, agent, excl_w, sep, avoid_rects)
			if sp != Vector3.INF:
				return {
					slot = int(shrine_rec.slot),
					label = "play_shrine",
					pos = sp,
					face_target = HamletNav.find_facing_target(shrine_rec, 0, sp),
				}
		for k in active_crafts.size():
			var cr: Dictionary = active_crafts[(idx + k) % active_crafts.size()]
			if int(cr.slot) != home_slot:
				var cp := HamletNav.pick_exterior_stand(nav, cr, hub, idx + k, agent, excl_w, sep, avoid_rects)
				if cp != Vector3.INF:
					return {
						slot = int(cr.slot),
						label = "play_yard_slot_%d" % int(cr.slot),
						pos = cp,
						face_target = HamletNav.find_facing_target(cr, 0, cp),
					}

	# 4. Working adults/youth go where their trade is, and no work site takes more than WORK_SITE_CAP of them
	#    (before this, every working adult went to the nearest barn: 15, 18 and 7 people stood in rows at three barns).
	#    farmers/herders: barns, then farmsteads; sellers: the market stalls; makers: the craft yards; the rest: any.
	var cx := {hamlet = hamlet, nav = nav, home_c = home_c, home_slot = home_slot, hub = hub, idx = idx,
			agent = agent, excl_w = excl_w, sep = sep, avoid_rects = avoid_rects, site_load = site_load}
	var order: Array = WORK_ORDER.get(role, WORK_ORDER_DEFAULT)
	var none: Array[Dictionary] = []
	for kind: String in order:
		var got := {}
		match kind:
			"barn":
				got = _work_at_barn(cx, active_barns)
			"stall":
				got = _work_at_stall(cx)
			"farm":
				got = _work_at_yard(cx, active_farms, none)
			"craft":
				got = _work_at_yard(cx, none, active_crafts)
			"yard":
				got = _work_at_yard(cx, active_farms, active_crafts)
		if not got.is_empty():
			return got

	# 5. Fallback: spaced stand on the village green/road hub.
	var hub_v := Vector3i(roundi(hub.x), roundi(hub.y), roundi(hub.z))
	var fb := HamletNav.pick_near_point(nav, hub_v, hub, [12, 24, 36, 48, 64, 0], agent, excl_w, sep, avoid_rects, idx)
	if fb == Vector3.INF:
		fb = hub
	return {slot = 0, label = "green_work", pos = fb, face_target = green_focus}


static func _site_free(cx: Dictionary, label: String) -> bool:
	return int((cx.site_load as Dictionary).get(label, 0)) < WORK_SITE_CAP


## The nearest active barn with room, a stand inside it (or by its doors) facing into it.
static func _work_at_barn(cx: Dictionary, active_barns: Array[Dictionary]) -> Dictionary:
	if active_barns.is_empty():
		return {}
	var home_c: Vector2 = cx.home_c
	var sorted_barns := active_barns.duplicate()
	sorted_barns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := home_c.distance_squared_to(Vector2((a.lot as Rect2i).get_center()))
		var db := home_c.distance_squared_to(Vector2((b.lot as Rect2i).get_center()))
		return da < db if absf(da - db) > 1.0 else int(a.slot) < int(b.slot))
	for br: Dictionary in sorted_barns:
		var label := "barn_slot_%d" % int(br.slot)
		if not _site_free(cx, label):
			continue
		var bp := HamletNav.pick_building_stand(cx.nav, br, 0, cx.hub, cx.idx, cx.agent, cx.excl_w, cx.sep, true)
		if bp == Vector3.INF:
			bp = HamletNav.pick_exterior_stand(cx.nav, br, cx.hub, cx.idx, cx.agent, cx.excl_w, cx.sep, cx.avoid_rects)
		if bp != Vector3.INF:
			return {slot = int(br.slot), label = label, pos = bp, face_target = HamletNav.find_facing_target(br, 0, bp)}
	return {}


## A market stall with room (starting from this resident's own turn through the stalls), facing the stall.
static func _work_at_stall(cx: Dictionary) -> Dictionary:
	var stalls: Array = (cx.hamlet as Dictionary).anchors.get("stalls", [])
	for k in stalls.size():
		var si := (int(cx.idx) + k) % stalls.size()
		var label := "stall_work_%d" % si
		if not _site_free(cx, label):
			continue
		var st_v: Vector3i = stalls[si]
		var mp := HamletNav.pick_near_point(cx.nav, st_v, cx.hub, [26, 32, 38, 22], cx.agent, cx.excl_w, cx.sep,
				cx.avoid_rects, cx.idx)
		if mp != Vector3.INF:
			return {slot = 0, label = label, pos = mp, face_target = Vector3(float(st_v.x) + 0.5, mp.y, float(st_v.z) + 0.5)}
	return {}


## The nearest other occupied farmstead or craft yard with room (never an abandoned building, never the worker's own
## home), an exterior stand facing the building.
static func _work_at_yard(cx: Dictionary, farms: Array[Dictionary], crafts: Array[Dictionary]) -> Dictionary:
	var home_slot := int(cx.home_slot)
	var home_c: Vector2 = cx.home_c
	var pool: Array[Dictionary] = []
	for cr: Dictionary in farms:
		if int(cr.slot) != home_slot:
			pool.append(cr)
	for cr: Dictionary in crafts:
		if int(cr.slot) != home_slot and not pool.has(cr):
			pool.append(cr)
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_farm := 0 if String(a.get("type", "")) in ["farmstead", "smithy", "smithy_house", "shop_house"] else 1
		var b_farm := 0 if String(b.get("type", "")) in ["farmstead", "smithy", "smithy_house", "shop_house"] else 1
		if a_farm != b_farm:
			return a_farm < b_farm
		var da := home_c.distance_squared_to(Vector2((a.lot as Rect2i).get_center()))
		var db := home_c.distance_squared_to(Vector2((b.lot as Rect2i).get_center()))
		return da < db if absf(da - db) > 1.0 else int(a.slot) < int(b.slot))
	for cr: Dictionary in pool:
		var prefix := "farm_slot_%d" if String(cr.get("type", "")) == "farmstead" else "craft_slot_%d"
		var label := prefix % int(cr.slot)
		if not _site_free(cx, label):
			continue
		var cp := HamletNav.pick_exterior_stand(cx.nav, cr, cx.hub, cx.idx, cx.agent, cx.excl_w, cx.sep, cx.avoid_rects)
		if cp != Vector3.INF:
			return {slot = int(cr.slot), label = label, pos = cp, face_target = HamletNav.find_facing_target(cr, 0, cp)}
	return {}


static func _polyline_len(pts: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(pts.size() - 1):
		total += pts[i].distance_to(pts[i + 1])
	return total

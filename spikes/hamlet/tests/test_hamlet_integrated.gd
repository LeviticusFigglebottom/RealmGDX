extends SceneTree
## M3 Integrated Hamlet Exit Gates + Negative Controls (all 4 tracks wired together + Fix-Pass Verification Gates):
##   I1.  M3 Exit History Contrast (CTL vs IGN fire: CottageGrammar dwellings, voxel diff, pop/hh, nav/schedule diff)
##   I2.  Integrated CottageGrammar Quality (15/15 dwellings, 0 escapes, W>=16 stairs, furnished/abn, 64-bit plan_seed)
##   I3.  Integrated Chronicle Residents & Family Resemblance (31 CTL / 18 IGN, 3 real notables, within vs between kin)
##   I4.  Full-Day VoxelNav Resident Schedule (147/147 legs valid, 0 stuck, doors + stairs + live CharacterBody3D walk)
##   I5.  Fire Scenario Route Change (CTL vs IGN active-workplace reroute + real solid-rubble dynamic VoxelNav update)
##   I6.  Whole-Hamlet Determinism (byte-identical voxel SHA-256 + resident looks + nav hash + schedule waypoint hash)
##   I7.  Recursive Multiplayer & Determinism Static Lint across ALL runtime scripts in spikes/hamlet/
##   I8.  Unseen Post-Fire Multi-Storey Stair Access (Toriven IGN slot 17 stairs + upper-floor VoxelNav reachability)
##   I9.  JSON SiteSource & All-Abandoned Ghost-Town Notable Safety (0 crashes, 0 INF stands, 0 stuck legs)
##   I10. Zero Inter-NPC Stacks / Overlaps & Prop Keep-Clear + Bench Seating across full day (CTL + IGN)
##   I11. Physical HamletNpcActor Collision, Idle Yaw Variety & SCALE.md §10 N1 Make-Way Yield
##   I12. Road-Following Commutes (>= 65% road/lane/plaza/walk), Realistic Speed Spread (<= 2.2x) & Grounding (<= 1.0v)
##   I13. Narrative Coherence (bed_cap >= residents on every occupied home, 0 landlocked fishers, 0 abandoned-barn work)
##   I14. Playable Demo Scene Boot, Warm Interior Lighting & 3rd-Person Stair Camera Sweep
##
## Run:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path spikes/hamlet --script res://tests/test_hamlet_integrated.gd

const S := 1.0 / 16.0

var _fails := 0
var _rows: Array[Dictionary] = []
var _report: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print(s)
	_report.append(s)


func _check(id: String, ok: bool, detail: String, neg_ok: bool, neg_detail: String) -> void:
	var both := ok and neg_ok
	if not both:
		_fails += 1
	var line := "[%s] %-34s | %s | negctl: %s (%s)" % [
		"PASS" if both else "FAIL", id, detail, "CAUGHT" if neg_ok else "MISSED", neg_detail
	]
	_log(line)
	_rows.append({
		id = id,
		ok = both,
		gate_ok = ok,
		neg_ok = neg_ok,
		detail = detail,
		neg_detail = neg_detail,
	})


static func _sha256(data: PackedByteArray) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(data)
	return hc.finish().hex_encode()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var t0 := Time.get_ticks_msec()
	_log("=== M3 INTEGRATED HAMLET EXIT GATES (GRAMMAR + VILLAGERS + NAV + STAMP + FIX PASS) ===")

	var cfg_ctl := {preset = "old_empire", seed = 1, settlement = 4, years = 40, ignite_year = -1}
	var cfg_ign := {preset = "old_empire", seed = 1, settlement = 4, years = 40, ignite_year = 20, intensity = 200, delay_h = 6}

	# Build Run 1 of CTL and IGN end-to-end.
	var site_ctl := SiteSource.from_chronicle(cfg_ctl)
	var h_ctl := HamletStamper.new().stamp(site_ctl)
	var data_ctl := (h_ctl.volume as VoxelVolume).get_data()
	var sha_ctl := _sha256(data_ctl)
	var res_ctl := HamletResidents.populate(h_ctl)
	var nav_ctl := HamletNav.build_for_hamlet(h_ctl, 4)
	var sch_ctl := HamletSchedule.plan_day(h_ctl, res_ctl, nav_ctl, 4)
	_log("CTL built: stamp=%dms nav=%dms sch=%dms | vox_sha=%s res_sha=%s nav_h=%d sch_sha=%s" % [
		h_ctl.elapsed_ms, nav_ctl.build_ms, sch_ctl.elapsed_ms,
		sha_ctl.substr(0, 16), res_ctl.sha256.substr(0, 16), nav_ctl.hash, sch_ctl.sha256.substr(0, 16)
	])

	var site_ign := SiteSource.from_chronicle(cfg_ign)
	var h_ign := HamletStamper.new().stamp(site_ign)
	var data_ign := (h_ign.volume as VoxelVolume).get_data()
	var sha_ign := _sha256(data_ign)
	var res_ign := HamletResidents.populate(h_ign)
	var nav_ign := HamletNav.build_for_hamlet(h_ign, 4)
	var sch_ign := HamletSchedule.plan_day(h_ign, res_ign, nav_ign, 4)
	_log("IGN built: stamp=%dms nav=%dms sch=%dms | vox_sha=%s res_sha=%s nav_h=%d sch_sha=%s" % [
		h_ign.elapsed_ms, nav_ign.build_ms, sch_ign.elapsed_ms,
		sha_ign.substr(0, 16), res_ign.sha256.substr(0, 16), nav_ign.hash, sch_ign.sha256.substr(0, 16)
	])

	# Build Run 2 of CTL from scratch for whole-hamlet determinism + I1 identical-history negative control.
	var site_ctl2 := SiteSource.from_chronicle(cfg_ctl)
	var h_ctl2 := HamletStamper.new().stamp(site_ctl2)
	var data_ctl2 := (h_ctl2.volume as VoxelVolume).get_data()
	var sha_ctl2 := _sha256(data_ctl2)
	var res_ctl2 := HamletResidents.populate(h_ctl2)
	var nav_ctl2 := HamletNav.build_for_hamlet(h_ctl2, 4)
	var sch_ctl2 := HamletSchedule.plan_day(h_ctl2, res_ctl2, nav_ctl2, 4)

	# ---- I1. M3 Exit History Contrast (CTL vs IGN) ----
	var diff_vox := 0
	var non_air := 0
	var n_vox := mini(data_ctl.size(), data_ign.size())
	var sxz := int(h_ctl.nx) * int(h_ctl.nz)
	var per_y: Array = []
	per_y.resize(int(h_ctl.ny))
	var cmp_y := func(y: int) -> void:
		var base := y * sxz
		var ld := 0
		var ls := 0
		for i in range(base, mini(n_vox, base + sxz)):
			var a := data_ctl[i]
			var b := data_ign[i]
			if a != 0 or b != 0:
				ls += 1
			if a != b:
				ld += 1
		per_y[y] = [ld, ls]
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(cmp_y, int(h_ctl.ny)))
	for y in int(h_ctl.ny):
		diff_vox += int(per_y[y][0])
		non_air += int(per_y[y][1])
	var pct_non_air := 100.0 * float(diff_vox) / float(maxi(1, non_air))

	var changed_lots := 0
	var ruined_ign := 0
	var rebuilt_ign := 0
	var abandoned_ctl := 0
	var abandoned_ign := 0
	for i in mini(h_ctl.placed.size(), h_ign.placed.size()):
		var rc: Dictionary = h_ctl.placed[i]
		var ri: Dictionary = h_ign.placed[i]
		if bool(rc.state.get("abandoned", false)):
			abandoned_ctl += 1
		if ri.state.get("kind") == &"ruin":
			ruined_ign += 1
		if ri.state.get("kind") == &"rebuilt":
			rebuilt_ign += 1
		if bool(ri.state.get("abandoned", false)):
			abandoned_ign += 1
		if int(rc.info.get("hash", 0)) != int(ri.info.get("hash", 0)) or rc.type != ri.type or rc.state != ri.state:
			changed_lots += 1

	var i1_ok: bool = (diff_vox > 100000 and sha_ctl != sha_ign and changed_lots >= 5 and ruined_ign >= 1 and rebuilt_ign >= 1
			and int(res_ctl.stats.total_residents) != int(res_ign.stats.total_residents)
			and int(res_ctl.stats.family_count) != int(res_ign.stats.family_count)
			and int(nav_ctl.hash) != int(nav_ign.hash) and sch_ctl.sha256 != sch_ign.sha256)
	var i1_neg_ok: bool = (sha_ctl == sha_ctl2 and res_ctl.sha256 == res_ctl2.sha256 and sch_ctl.sha256 == sch_ctl2.sha256)
	_check("I1_history_contrast", i1_ok,
			"lots=%d/20 ruin=%d rebuilt=%d abn=%d->%d diff_vox=%d(%.3f%%) pop=%d(%dhh)->%d(%dhh)" % [
				changed_lots, ruined_ign, rebuilt_ign, abandoned_ctl, abandoned_ign, diff_vox, pct_non_air,
				res_ctl.stats.total_residents, res_ctl.stats.family_count,
				res_ign.stats.total_residents, res_ign.stats.family_count
			],
			i1_neg_ok, "identical CTL run1==run2: 0 diff across vox/res/nav/sch")

	# ---- I2. Integrated CottageGrammar Quality + 64-bit plan_seed ----
	var cg_ctl := 0
	var cg_ign := 0
	var cg_escapes := 0
	var cg_bad_stairs := 0
	var cg_stairs_checked := 0
	var cg_occ_unfurn := 0
	var cg_abn_furn := 0
	for pair: Array in [[h_ctl, "CTL"], [h_ign, "IGN"]]:
		var hh: Dictionary = pair[0]
		for rec: Dictionary in hh.placed:
			if str(rec.info.get("builder_source", "")) != "CottageGrammar":
				continue
			if pair[1] == "CTL":
				cg_ctl += 1
			else:
				cg_ign += 1
			var lot: Rect2i = rec.lot
			var fp: Rect2i = rec.info.get("footprint", Rect2i())
			if not lot.encloses(fp):
				cg_escapes += 1
			var floors: Array = rec.info.get("floors", [])
			var stairs: Array = rec.info.get("anchors", {}).get(&"stairs", [])
			if floors.size() >= 2:
				cg_stairs_checked += 1
				if stairs.is_empty() or int(stairs[0].get("width", 0)) < 16:
					cg_bad_stairs += 1
			var pcs: Array = rec.info.get("anchors", {}).get(&"pieces", [])
			var is_abn: bool = bool(rec.state.get("abandoned", false)) or rec.state.get("kind") in [&"ruin", &"cleared"]
			if is_abn and not pcs.is_empty():
				cg_abn_furn += 1
			elif not is_abn and pcs.is_empty():
				cg_occ_unfurn += 1
	var ga_neg := GrammarAdapter.new(HamletPalette.new())
	var ref_temple := ga_neg.plan_for({type = "temple", lot = [0, 0, 224, 224], plan_seed = 7}, {culture = "imperial", biome = "pine_upland", wealth = 1, era = "growth"})
	var ref_tiny := ga_neg.plan_for({type = "cottage", lot = [0, 0, 48, 48], plan_seed = 7}, {culture = "imperial", biome = "pine_upland", wealth = 1, era = "growth"})
	var p_lo64 := CottageGrammar.plan_for({type = "cottage", lot = [0, 0, 224, 224], storeys = 1, plan_seed = 77}, {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1})
	var p_hi64 := CottageGrammar.plan_for({type = "cottage", lot = [0, 0, 224, 224], storeys = 1, plan_seed = 77 | (1 << 40)}, {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1})
	var bit40_distinct := p_lo64.to_dict() != p_hi64.to_dict()
	var i2_ok := cg_ctl == 15 and cg_ign == 15 and cg_escapes == 0 and cg_bad_stairs == 0 and cg_occ_unfurn == 0 and cg_abn_furn == 0 and bit40_distinct
	var i2_neg_ok := ref_temple.refused != "" and ref_tiny.refused != ""
	_check("I2_integrated_grammar", i2_ok,
			"dwellings=CTL:%d/15,IGN:%d/15 escapes=%d stairs>=16=%d/%d occ_unfurn=%d abn_furn=%d bit40=%s" % [
				cg_ctl, cg_ign, cg_escapes, cg_stairs_checked - cg_bad_stairs, cg_stairs_checked, cg_occ_unfurn, cg_abn_furn, str(bit40_distinct)
			],
			i2_neg_ok, "temple refused=%s; 48x48 refused=%s" % [str(ref_temple.refused != ""), str(ref_tiny.refused != "")])

	# ---- I3. Integrated Chronicle Residents & Family Resemblance ----
	var sc: Dictionary = res_ctl.stats
	var si: Dictionary = res_ign.stats
	var scale_bad := 0
	for rr: Dictionary in res_ctl.residents + res_ign.residents:
		var hv := int(rr.height_vox)
		var wv := int(rr.width_vox)
		if hv < 19 or hv > 29 or wv < 10 or wv > 16:
			scale_bad += 1
	var shuf_within := 0.0
	var shuf_wn := 0
	var shuf_between := 0.0
	var shuf_bn := 0
	var shuf_looks: Array = []
	for ri in res_ctl.residents.size():
		var r: Dictionary = res_ctl.residents[ri]
		if bool(r.is_notable):
			continue
		var pm: Dictionary = (r.person as Dictionary).duplicate(true)
		pm["lineage_seed"] = int(r.person.person_seed) ^ 0x5A5A5A5A
		var lm := NpcAssembler.look_for(pm, {culture = r.culture, wealth = r.wealth, variety = 1.0, gore = "low"})
		shuf_looks.append({hh = int(r.household_id), look = lm})
	for a in shuf_looks.size():
		for b in range(a + 1, shuf_looks.size()):
			var fd := NpcAssembler.family_distance(shuf_looks[a].look, shuf_looks[b].look)
			if int(shuf_looks[a].hh) == int(shuf_looks[b].hh):
				shuf_within += fd; shuf_wn += 1
			else:
				shuf_between += fd; shuf_bn += 1
	var shuf_margin := (shuf_between / float(maxi(1, shuf_bn))) - (shuf_within / float(maxi(1, shuf_wn)))

	var i3_ok := (int(sc.total_residents) == 31 and int(sc.family_count) == 10 and int(sc.notable_count) == 3
			and int(si.total_residents) == 18 and int(si.family_count) == 5 and int(si.notable_count) == 3
			and int(sc.detached_total) == 0 and int(si.detached_total) == 0
			and int(sc.dup_hashes) == 0 and int(si.dup_hashes) == 0 and scale_bad == 0
			and float(sc.resemblance_margin) >= 0.18 and float(si.resemblance_margin) >= 0.18
			and float(sc.min_stranger_look_dist) >= 0.16 and float(si.min_stranger_look_dist) >= 0.16)
	var i3_neg_ok := shuf_margin < 0.12
	_check("I3_residents_and_families", i3_ok,
			"CTL=%d(10fam+3not, in=%.3f out=%.3f d=+%.3f str_min=%.3f) IGN=%d(5fam+3not, in=%.3f out=%.3f d=+%.3f) det=0 dup=0 scale_bad=%d" % [
				sc.total_residents, sc.within_family_dist, sc.between_family_dist, sc.resemblance_margin, sc.min_stranger_look_dist,
				si.total_residents, si.within_family_dist, si.between_family_dist, si.resemblance_margin, scale_bad
			],
			i3_neg_ok, "shuffled lineage margin=%.3f (<0.12)" % shuf_margin)

	# ---- I4. Full-Day VoxelNav Resident Schedule + Real CharacterBody3D Physics Walk ----
	var total_legs := int(sch_ctl.legs_total) + int(sch_ign.legs_total)
	var ok_legs := int(sch_ctl.legs_ok) + int(sch_ign.legs_ok)
	var valid_legs := int(sch_ctl.legs_valid) + int(sch_ign.legs_valid)
	var stuck_total := int(sch_ctl.stuck) + int(sch_ign.stuck)
	var door_links_total := int(sch_ctl.total_door_links) + int(sch_ign.total_door_links)
	var stair_links_total := int(sch_ctl.total_stair_links) + int(sch_ign.total_stair_links)
	var miss_up_total := (sch_ctl.missing_upper_access as Array).size() + (sch_ign.missing_upper_access as Array).size()

	# Real CharacterBody3D physics walk over live HamletWorld collision meshes for rebuilt 2-storey resident hh244_m0!
	var phys_walk := await _run_physics_resident_day(h_ign, sch_ign, "hh244_m0")

	var s8_doors: Array = nav_ign.door_by_slot.get(8, [])
	var i4_neg_ok := false
	var i4_neg_msg := "no front door on slot 8"
	if not s8_doors.is_empty():
		var did := int(s8_doors[0].id)
		var orig_st := int(s8_doors[0].state)
		var pl244: Dictionary = {}
		for pl: Dictionary in sch_ign.schedules:
			if String(pl.resident_id) == "hh244_m0":
				pl244 = pl
				break
		(nav_ign.nav as VoxelNav).set_door_state(did, VoxelNav.LOCKED)
		var blocked_res: Dictionary = (nav_ign.nav as VoxelNav).find_path(pl244.home_pos, pl244.work_pos, {open_doors = true, climb = true})
		(nav_ign.nav as VoxelNav).set_door_state(did, orig_st)
		var restored_res: Dictionary = (nav_ign.nav as VoxelNav).find_path(pl244.home_pos, pl244.work_pos, {open_doors = true, climb = true})
		i4_neg_ok = (not bool(blocked_res.ok)) and bool(restored_res.ok)
		i4_neg_msg = "locked_door=%d blocked_ok=%s restored_ok=%s" % [did, str(blocked_res.ok), str(restored_res.ok)]

	var i4_ok := (ok_legs == total_legs and valid_legs == total_legs and stuck_total == 0
			and miss_up_total == 0 and door_links_total >= 100 and stair_links_total >= 30
			and bool(phys_walk.ok))
	_check("I4_schedule_and_phys_walk", i4_ok,
			"legs=%d/%d valid=%d/%d stuck=%d miss_up=%d doors=%d stairs=%d | phys(hh244_m0)=%d/3 arr falls=%d mantles=%d" % [
				ok_legs, total_legs, valid_legs, total_legs, stuck_total, miss_up_total, door_links_total, stair_links_total,
				int(phys_walk.arrived_legs), int(phys_walk.falls), int(phys_walk.mantles)
			],
			i4_neg_ok, i4_neg_msg)

	# ---- I5. Fire Scenario Route Change + REAL Solid-Rubble Dynamic Mid-Day VoxelNav Update (V1-F5) ----
	var ctl_by_id := {}
	for pl: Dictionary in sch_ctl.schedules:
		ctl_by_id[String(pl.resident_id)] = pl
	var surviving_n := 0
	var changed_routes := 0
	var work_rerouted := 0
	var max_delta_vox := 0.0
	for pl_i: Dictionary in sch_ign.schedules:
		var rid := String(pl_i.resident_id)
		if not ctl_by_id.has(rid):
			continue
		surviving_n += 1
		var pl_c: Dictionary = ctl_by_id[rid]
		var w_diff := String(pl_c.work_label) != String(pl_i.work_label)
		var d_delta := absf(float(pl_i.total_dist_vox) - float(pl_c.total_dist_vox))
		max_delta_vox = maxf(max_delta_vox, d_delta)
		if w_diff or d_delta >= 40.0:
			changed_routes += 1
		if w_diff:
			work_rerouted += 1

	# Real solid-rubble dynamic fire edit on CTL slot 8 front door:
	#   1) Fill doorway with REAL solid stone rubble (> 100 non-air voxels!) + update_volume -> route BLOCKS!
	#   2) Carve rubble back to air (> 100 voxels modified!) WITHOUT calling update_volume -> stale nav STAYS blocked!
	#   3) Call update_volume + remove_doors_in_box -> route REOPENS cleanly!
	var dyn_ok := false
	var dyn_neg_ok := false
	var dyn_msg := ""
	var s8_c_doors: Array = nav_ctl.door_by_slot.get(8, [])
	if not s8_c_doors.is_empty():
		var d8: Dictionary = s8_c_doors[0]
		var pl_c244: Dictionary = ctl_by_id.get("hh244_m0", {})
		var nav_c: VoxelNav = nav_ctl.nav
		var vol_c: VoxelVolume = h_ctl.volume
		var stone_id: int = (h_ctl.palette as HamletPalette).groups[&"stone"][0]
		var db8: Dictionary = d8.box
		var f8: Vector3i = db8.from
		var t8: Vector3i = db8.to
		# Step 1: Place real solid stone rubble filling the doorway + lock door!
		var rubble_filled := 0
		for z in range(f8.z, t8.z):
			for y in range(f8.y, t8.y):
				for x in range(f8.x, t8.x):
					if vol_c.get_voxel(x, y, z) == 0:
						vol_c.set_voxel(x, y, z, stone_id)
						rubble_filled += 1
		nav_c.update_volume(vol_c, f8 - Vector3i(4, 4, 4), t8 + Vector3i(4, 4, 4), Vector3i.ZERO, 4)
		nav_c.set_door_state(int(d8.id), VoxelNav.LOCKED)
		var blk := nav_c.find_path(pl_c244.home_pos, pl_c244.work_pos, {open_doors = true, climb = true})
		# Step 2 (Negative control): carve solid rubble back to air + remove door, WITHOUT calling update_volume!
		var carved := 0
		for z in range(f8.z, t8.z):
			for y in range(f8.y, t8.y):
				for x in range(f8.x, t8.x):
					if vol_c.get_voxel(x, y, z) != 0:
						vol_c.set_voxel(x, y, z, 0)
						carved += 1
		var rem_cnt := nav_c.remove_doors_in_box(f8, t8, 4)
		var stale_no_upd := nav_c.find_path(pl_c244.home_pos, pl_c244.work_pos, {open_doors = true, climb = true})
		dyn_neg_ok = rubble_filled > 100 and carved > 100 and (not bool(blk.ok)) and (not bool(stale_no_upd.ok))
		# Step 3: Call update_volume so carved opening is reflected in the 3D nav graph -> route reopens!
		nav_c.update_volume(vol_c, f8 - Vector3i(4, 4, 4), t8 + Vector3i(4, 4, 4), Vector3i.ZERO, 4)
		var reopened := nav_c.find_path(pl_c244.home_pos, pl_c244.work_pos, {open_doors = true, climb = true})
		dyn_ok = rem_cnt >= 1 and bool(reopened.ok)
		dyn_msg = "rubble=%d carved=%d blk=%s stale=%s rem=%d reopened=%s" % [
			rubble_filled, carved, str(blk.ok), str(stale_no_upd.ok), rem_cnt, str(reopened.ok)
		]

	var i5_ok := surviving_n >= 15 and changed_routes >= 8 and work_rerouted >= 6 and max_delta_vox >= 120.0 and dyn_ok
	_check("I5_fire_route_change", i5_ok,
			"surviving=%d changed=%d work_rerouted=%d max_delta=%.0fvox %s" % [
				surviving_n, changed_routes, work_rerouted, max_delta_vox, dyn_msg
			],
			dyn_neg_ok, "real solid rubble (>100 vox) stays blocked even after remove_doors if update_volume skipped")

	# ---- I6. Whole-Hamlet Determinism ----
	var look_eq: bool = res_ctl.residents.size() == res_ctl2.residents.size()
	if look_eq:
		for i in res_ctl.residents.size():
			if res_ctl.residents[i].look_json != res_ctl2.residents[i].look_json or int(res_ctl.residents[i].voxel_hash) != int(res_ctl2.residents[i].voxel_hash):
				look_eq = false
				break
	var i6_ok: bool = (sha_ctl == sha_ctl2 and res_ctl.sha256 == res_ctl2.sha256 and look_eq
			and int(nav_ctl.hash) == int(nav_ctl2.hash) and sch_ctl.sha256 == sch_ctl2.sha256)
	var i6_neg_ok: bool = (sha_ctl != sha_ign and res_ctl.sha256 != res_ign.sha256
			and int(nav_ctl.hash) != int(nav_ign.hash) and sch_ctl.sha256 != sch_ign.sha256)
	_check("I6_whole_hamlet_determinism", i6_ok,
			"vox=%s==%s res=%s==%s nav=%d==%d sch=%s==%s" % [
				sha_ctl.substr(0, 10), sha_ctl2.substr(0, 10),
				res_ctl.sha256.substr(0, 10), res_ctl2.sha256.substr(0, 10),
				nav_ctl.hash, nav_ctl2.hash,
				sch_ctl.sha256.substr(0, 10), sch_ctl2.sha256.substr(0, 10)
			],
			i6_neg_ok, "CTL vs IGN diverges across all 4 hashes")

	# ---- I7. Recursive Multiplayer & Determinism Static Lint across ALL runtime scripts (V1-P1) ----
	var all_runtime_gd: Array[String] = []
	_collect_runtime_gd("res://", all_runtime_gd)
	all_runtime_gd.sort()
	var lint_hits: Array[String] = []
	for path: String in all_runtime_gd:
		for hit: String in _lint_source(path, FileAccess.get_file_as_string(path)):
			lint_hits.append(hit)
	var neg_lint := _lint_source("bad.gd", "func f():\n\trandomize()\n\tvar p = Player.instance\n\tvar x = randf()\n\tvar y = get_tree().get_first_node_in_group(\"player\")\n")
	_check("I7_recursive_mp_det_lint", all_runtime_gd.size() >= 115 and lint_hits.is_empty(),
			"scanned=%d runtime scripts recursively across spikes/hamlet, hits=%d %s" % [all_runtime_gd.size(), lint_hits.size(), str(lint_hits.slice(0, 4))],
			neg_lint.size() >= 4, "synthetic bad file -> %d violations caught" % neg_lint.size())

	# ---- I8. Unseen Post-Fire Multi-Storey Stair Access: Toriven IGN slot 17 (V1-F3) ----
	var site_tor := SiteSource.from_chronicle({preset = "shattered_provinces", seed = 21, settlement = 42, years = 40, ignite_year = 20, intensity = 200, delay_h = 6})
	var h_tor := HamletStamper.new().stamp(site_tor)
	var res_tor := HamletResidents.populate(h_tor)
	var nav_tor := HamletNav.build_for_hamlet(h_tor, 4)
	var sch_tor := HamletSchedule.plan_day(h_tor, res_tor, nav_tor, 4)
	var tor_multi := 0
	var tor_stairless := 0
	var tor_s17_rec: Dictionary = {}
	var tor_s17_stairs := 0
	var tor_s17_up := Vector3.INF
	for rec: Dictionary in h_tor.placed:
		var fls: Array = rec.info.get("floors", [])
		var sts: Array = rec.info.get("anchors", {}).get(&"stairs", [])
		if fls.size() >= 2:
			tor_multi += 1
			if sts.is_empty() or int(sts[0].get("width", 0)) < 16:
				tor_stairless += 1
		if int(rec.slot) == 17:
			tor_s17_rec = rec
			tor_s17_stairs = sts.size()
	var tor_hub: Vector3 = sch_tor.hub
	if not tor_s17_rec.is_empty():
		tor_s17_up = HamletNav.pick_building_stand(nav_tor.nav, tor_s17_rec, 1, tor_hub, 0)
	# Negative control: brick up slot 17's stair box -> upper stand MUST become unreachable!
	var i8_neg_ok := false
	var i8_neg_msg := "no stair on slot 17"
	var s17_nav_stairs: Array = nav_tor.stair_by_slot.get(17, [])
	if not s17_nav_stairs.is_empty():
		var sb17: Dictionary = s17_nav_stairs[0].box
		var tv: VoxelVolume = h_tor.volume
		var tid: int = (h_tor.palette as HamletPalette).groups[&"stone"][0]
		tv.fill_box(sb17.from, sb17.to, tid)
		(nav_tor.nav as VoxelNav).update_volume(tv, sb17.from - Vector3i(4, 4, 4), sb17.to + Vector3i(4, 4, 4), Vector3i.ZERO, 4)
		var blk_up := HamletNav.pick_building_stand(nav_tor.nav, tor_s17_rec, 1, tor_hub, 0)
		i8_neg_ok = blk_up == Vector3.INF
		i8_neg_msg = "bricked slot17 stair -> upper_stand=%s" % str(blk_up)
	var i8_ok := (tor_multi >= 5 and tor_stairless == 0 and tor_s17_stairs >= 1
			and tor_s17_up != Vector3.INF and (sch_tor.missing_upper_access as Array).is_empty() and int(sch_tor.stuck) == 0)
	_check("I8_toriven_stairs_and_upper_nav", i8_ok,
			"multi=%d stairless=%d s17_stairs=%d s17_up_ok=%s miss_up=%d stuck=%d" % [
				tor_multi, tor_stairless, tor_s17_stairs, str(tor_s17_up != Vector3.INF),
				(sch_tor.missing_upper_access as Array).size(), int(sch_tor.stuck)
			],
			i8_neg_ok, i8_neg_msg)

	# ---- I9. JSON SiteSource & Ghost-Town Notable Safety (V1-F1 + V1-F4) ----
	var site_json := SiteSource.from_json_text(String(site_ctl.get("json", "")))
	var json_has_notables := site_json.has("notables") and site_json.notables is Array
	var h_json_small := {
		volume = h_ctl.volume, palette = h_ctl.palette, nx = h_ctl.nx, ny = h_ctl.ny, nz = h_ctl.nz,
		placed = h_ctl.placed, anchors = h_ctl.anchors, site = site_json,
	}
	var res_json := HamletResidents.populate(h_json_small)
	var syn_no_notables := site_json.duplicate(true)
	syn_no_notables.erase("notables")
	var h_syn_no_not := h_json_small.duplicate()
	h_syn_no_not["site"] = syn_no_notables
	var res_no_not := HamletResidents.populate(h_syn_no_not)

	# Ghost town: all dwellings abandoned + 2 living notables (no occupied homes, no slot 1!).
	var ghost_site := {
		centre = [0, 0], footprint = [-384, -384, 384, 384], biome = "temperate_meadow", biome_class = "meadow",
		culture = 2, wealth_tier = 1, name_seed = 909, population = 2,
		roads = [{from = [0, 0], end = [0, 384]}],
		buildings = [
			{slot = 0, type = "well", lot = [-24, -24, 24, 24], storeys = 1, plan_seed = 1},
			{slot = 2, type = "cottage", lot = [144, -112, 368, 112], storeys = 1, plan_seed = 42,
			 flags = ["abandoned"], history = [{tick = 0, change = "founded"}, {tick = 200, change = "abandoned"}]},
		],
		notables = [
			{id = 9001, name = "Orla", role = "priest", age = 50, sex = "f", alive = true},
			{id = 9002, name = "Bram", role = "guard", age = 44, sex = "m", alive = true},
		],
	}
	var h_ghost := HamletStamper.new().stamp(ghost_site)
	var res_ghost := HamletResidents.populate(h_ghost)
	var nav_ghost := HamletNav.build_for_hamlet(h_ghost, 4)
	var sch_ghost := HamletSchedule.plan_day(h_ghost, res_ghost, nav_ghost, 4)
	var ghost_inf := 0
	for pl: Dictionary in sch_ghost.schedules:
		if not (pl.home_pos as Vector3).is_finite() or not (pl.work_pos as Vector3).is_finite() or not (pl.market_pos as Vector3).is_finite():
			ghost_inf += 1
		for tt: float in [0.05, 0.35, 0.72]:
			var s_g := HamletSchedule.sample_at(pl, tt)
			if not (s_g.pos as Vector3).is_finite():
				ghost_inf += 1
	var neg_inf_path := (nav_ghost.nav as VoxelNav).find_path(Vector3.INF, sch_ghost.hub, {open_doors = true, climb = true})
	var i9_ok := (json_has_notables and int(res_json.stats.total_residents) >= 28 and int(res_json.notables.size()) == 0
			and int(res_no_not.stats.total_residents) >= 28 and int(res_no_not.notables.size()) == 0
			and int(res_ghost.stats.total_residents) == 2 and ghost_inf == 0
			and int(sch_ghost.stuck) == 0 and int(sch_ghost.legs_valid) == int(sch_ghost.legs_total))
	var i9_neg_ok := not bool(neg_inf_path.ok)
	_check("I9_json_and_ghost_town_safety", i9_ok,
			"json_notables=%s json_pop=%d no_not_pop=%d ghost_pop=%d inf=%d ghost_legs=%d/%d" % [
				str(json_has_notables), int(res_json.stats.total_residents), int(res_no_not.stats.total_residents),
				int(res_ghost.stats.total_residents), ghost_inf, int(sch_ghost.legs_valid), int(sch_ghost.legs_total)
			],
			i9_neg_ok, "INF start path cleanly rejected (ok=%s)" % str(neg_inf_path.ok))

	# ---- I10. Zero Inter-NPC Stacks / Overlaps & Prop Keep-Clear + Bench Seating (V2-F1) ----
	var ov_ctl := _audit_overlaps(h_ctl, nav_ctl, sch_ctl)
	var ov_ign := _audit_overlaps(h_ign, nav_ign, sch_ign)
	# Negative control: disable stand reservation -> exact stacks MUST appear at market hour!
	var sch_no_res := HamletSchedule.plan_day(h_ctl, res_ctl, nav_ctl, 4, {reserve_stands = false})
	var ov_neg := _audit_overlaps(h_ctl, nav_ctl, sch_no_res)
	var i10_ok := (int(ov_ctl.exact_stacks) == 0 and int(ov_ign.exact_stacks) == 0
			and int(ov_ctl.static_overlaps) == 0 and int(ov_ign.static_overlaps) == 0
			and int(ov_ctl.prop_clips) == 0 and int(ov_ign.prop_clips) == 0
			and int(sch_ctl.seated_count) >= 1 and int(sch_ign.seated_count) >= 1)
	var i10_neg_ok := int(ov_neg.exact_stacks) >= 10
	_check("I10_no_npc_overlaps_and_props", i10_ok,
			"CTL(stacks=%d static_ov=%d prop=%d seated=%d) IGN(stacks=%d static_ov=%d prop=%d seated=%d)" % [
				ov_ctl.exact_stacks, ov_ctl.static_overlaps, ov_ctl.prop_clips, int(sch_ctl.seated_count),
				ov_ign.exact_stacks, ov_ign.static_overlaps, ov_ign.prop_clips, int(sch_ign.seated_count)
			],
			i10_neg_ok, "reserve_stands=false -> %d exact stacks (%d static overlaps)" % [ov_neg.exact_stacks, ov_neg.static_overlaps])

	# ---- I11. Physical HamletNpcActor Collision, Idle Yaws & SCALE.md §10 N1 Make-Way (V2-F2) ----
	var mw_res := await _test_physical_npc_makeway(h_ctl, res_ctl, sch_ctl)
	var bare_rig := NpcAssembler.spawn(res_ctl.residents[0].look, null)
	var bare_has_col := bare_rig is CollisionObject3D
	bare_rig.free()
	var i11_ok := (bool(mw_res.ok) and int(mw_res.make_way_ticks) > 0
			and float(mw_res.npc_lateral_m) >= 0.20 and int(mw_res.distinct_idle_yaws) >= 8
			and bool(mw_res.bench_sit_ok))
	var i11_neg_ok := not bare_has_col
	_check("I11_physical_npc_makeway", i11_ok,
			"actor_layer=%s make_way_ticks=%d lateral=%.2fm passed=%s idle_yaws=%d bench_sit=%s" % [
				str(mw_res.actor_layer_ok), int(mw_res.make_way_ticks), float(mw_res.npc_lateral_m),
				str(mw_res.player_passed), int(mw_res.distinct_idle_yaws), str(mw_res.bench_sit_ok)
			],
			i11_neg_ok, "bare visual VoxelRig has CollisionObject3D=%s" % str(bare_has_col))

	# ---- I12. Road-Following Routes, Realistic Speed Spread & Grounding (V2-F3) ----
	var rs_ctl := HamletSchedule.measure_road_share(h_ctl, sch_ctl)
	var rs_ign := HamletSchedule.measure_road_share(h_ign, sch_ign)
	var sch_no_roads := HamletSchedule.plan_day(h_ctl, res_ctl, nav_ctl, 4, {use_roads = false})
	var rs_neg := HamletSchedule.measure_road_share(h_ctl, sch_no_roads)
	var spd_ratio_c := float(sch_ctl.speed_max_mps) / maxf(0.01, float(sch_ctl.speed_min_mps))
	var spd_ratio_i := float(sch_ign.speed_max_mps) / maxf(0.01, float(sch_ign.speed_min_mps))
	var max_float_c := _measure_sample_float(nav_ctl.nav, sch_ctl)
	var max_float_i := _measure_sample_float(nav_ign.nav, sch_ign)
	var i12_ok := (float(rs_ctl.road_and_walk_pct) >= 65.0 and float(rs_ign.road_and_walk_pct) >= 65.0
			and spd_ratio_c <= 2.2 and spd_ratio_i <= 2.2
			and max_float_c <= 1.0 and max_float_i <= 1.0)
	var i12_neg_ok := float(rs_neg.road_and_walk_pct) <= float(rs_ctl.road_and_walk_pct) - 12.0
	_check("I12_road_routes_speed_grounding", i12_ok,
			"road+walk CTL=%.1f%%(rd=%.1f%%) IGN=%.1f%%(rd=%.1f%%) spd_ratio=%.2fx/%.2fx max_float=%.2f/%.2fv" % [
				rs_ctl.road_and_walk_pct, rs_ctl.road_lane_plaza_pct,
				rs_ign.road_and_walk_pct, rs_ign.road_lane_plaza_pct,
				spd_ratio_c, spd_ratio_i, max_float_c, max_float_i
			],
			i12_neg_ok, "use_roads=false drops road+walk to %.1f%% (rd=%.1f%%)" % [rs_neg.road_and_walk_pct, rs_neg.road_lane_plaza_pct])

	# ---- I13. Narrative Coherence: Bed Cap, Biome-Valid Roles, No Abandoned-Building Work (V2-F4) ----
	var coh_ctl := _audit_coherence(h_ctl, res_ctl, sch_ctl)
	var coh_ign := _audit_coherence(h_ign, res_ign, sch_ign)
	# Negctl 1: forcing household=1 produces bed_cap < 3 for a 3-person household!
	var ga_c := GrammarAdapter.new(HamletPalette.new())
	var p_small_hh := ga_c.plan_for({type = "cottage", lot = [0, 0, 224, 224], storeys = 1, plan_seed = 42, household = 1},
			{culture = "imperial", biome = "pine_upland", wealth = 1, era = "growth"})
	var pf_small := CottageGrammar.prefab(p_small_hh)
	var cap_small := HamletResidents._building_bed_capacity({info = {anchors = pf_small.c.anchors}, state = {kind = &"standing"}})
	# Negctl 2: coastal biome still allows &"fisher" role across seeds!
	var coastal_fishers := 0
	for s_i in range(1, 30):
		var cp := CottageGrammar.plan_for({type = "cottage", lot = [0, 0, 224, 224], storeys = 1, plan_seed = s_i * 13},
				{culture = "fenfolk", biome = "coastal_cliffs", wealth = 1})
		if cp.interior.get("role", &"") == &"fisher":
			coastal_fishers += 1
	var i13_ok := (int(coh_ctl.bed_shortfalls) == 0 and int(coh_ign.bed_shortfalls) == 0
			and int(coh_ctl.landlocked_fishers) == 0 and int(coh_ign.landlocked_fishers) == 0
			and int(coh_ctl.abn_work) == 0 and int(coh_ign.abn_work) == 0)
	var i13_neg_ok := cap_small < 3 and coastal_fishers >= 1
	_check("I13_narrative_coherence", i13_ok,
			"CTL(bed_short=%d/%d fishers=%d abn_work=%d) IGN(bed_short=%d/%d fishers=%d abn_work=%d)" % [
				coh_ctl.bed_shortfalls, coh_ctl.occ_checked, coh_ctl.landlocked_fishers, coh_ctl.abn_work,
				coh_ign.bed_shortfalls, coh_ign.occ_checked, coh_ign.landlocked_fishers, coh_ign.abn_work
			],
			i13_neg_ok, "forced hh=1 -> cap=%d (<3); coastal_cliffs fishers=%d/29" % [cap_small, coastal_fishers])

	# ---- I14. Playable Demo Scene Boot, Warm Interior Lighting & TP Stair Camera Sweep (V2-F5) ----
	var demo_res := await _test_demo_lighting_and_tp(h_ign)
	var unlit_w := HamletWorld.new().setup(h_ign, false, false)
	var unlit_cnt := unlit_w.interior_light_count
	unlit_w.free()
	var i14_ok := (bool(demo_res.ok) and int(demo_res.interior_lights) >= 10 and int(demo_res.npcs) == 31
			and int(demo_res.falls) == 0 and float(demo_res.tp_stair_min_dist) >= 0.32)
	var i14_neg_ok := unlit_cnt == 0
	_check("I14_demo_lighting_and_tp_cam", i14_ok,
			"demo_boot=%s npcs=%d int_lights=%d ext_lights=%d falls=%d tp_stair_min=%.2fm" % [
				str(demo_res.ok), int(demo_res.npcs), int(demo_res.interior_lights),
				int(demo_res.ext_lights), int(demo_res.falls), float(demo_res.tp_stair_min_dist)
			],
			i14_neg_ok, "HamletWorld without build_lighting() has interior_lights=%d" % unlit_cnt)

	var elapsed := float(Time.get_ticks_msec() - t0) / 1000.0
	_log("=== INTEGRATED SUMMARY: %s (%d/%d passed, %.1fs) ===" % [
		"ALL PASS" if _fails == 0 else "FAIL", _rows.size() - _fails, _rows.size(), elapsed
	])

	var out_dir := ProjectSettings.globalize_path("res://results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var ft := FileAccess.open(out_dir.path_join("integrated_gates.txt"), FileAccess.WRITE)
	if ft != null:
		ft.store_string("\n".join(_report) + "\n")
		ft.close()
	var fj := FileAccess.open(out_dir.path_join("integrated_gates.json"), FileAccess.WRITE)
	if fj != null:
		fj.store_string(JSON.stringify({
			passed = _rows.size() - _fails,
			failed = _fails,
			elapsed_s = elapsed,
			gates = _rows,
		}, "  ") + "\n")
		fj.close()
	quit(0 if _fails == 0 else 1)


# ================================================================== Gate Helpers

func _run_physics_resident_day(hamlet: Dictionary, sch: Dictionary, resident_id: String) -> Dictionary:
	var target: Dictionary = {}
	for pl: Dictionary in sch.schedules:
		if String(pl.resident_id) == resident_id:
			target = pl
			break
	if target.is_empty():
		return {ok = false, arrived_legs = 0, falls = 1, mantles = 0}

	var world := HamletWorld.new().setup(hamlet, false, false)
	root.add_child(world)
	await physics_frame
	await physics_frame

	var off := world.off
	var arrived_legs := 0
	var falls := 0
	var total_mantles := 0
	var walker := NavPhysicsWalker.new()
	world.add_child(walker)
	walker.configure(Vector3.ZERO, true)

	for li in (target.legs as Array).size():
		var leg: Dictionary = target.legs[li]
		var pts_v: PackedVector3Array = leg.points
		var pts_w := PackedVector3Array()
		pts_w.resize(pts_v.size())
		for i in pts_v.size():
			pts_w[i] = pts_v[i] + off
		if pts_w.size() < 2:
			continue
		walker.global_position = (pts_w[0] + Vector3(0.0, 0.25, 0.0)) * S
		walker.velocity = Vector3.ZERO
		var wr := await walker.walk_path(self, pts_w, NavPhysicsWalker.SPRINT, 4800)
		total_mantles += int(wr.mantles)
		if world.out_of_world(walker.global_position) != "":
			falls += 1
		if bool(wr.arrived):
			arrived_legs += 1
		else:
			_log("  PHYS WALK FAIL %s leg %d (%s): wp=%d/%d end=%s" % [
				resident_id, li, leg.name, int(wr.wp), int(wr.wp_total), str(wr.end_vox - off)
			])

	walker.queue_free()
	world.queue_free()
	await physics_frame
	await physics_frame
	return {
		ok = arrived_legs == 3 and falls == 0,
		arrived_legs = arrived_legs,
		falls = falls,
		mantles = total_mantles,
	}


static func _audit_overlaps(hamlet: Dictionary, nav_info: Dictionary, sch: Dictionary) -> Dictionary:
	var static_times := [0.05, 0.35, 0.72, 0.98]
	var all_times := [0.05, 0.15, 0.22, 0.35, 0.55, 0.72, 0.85, 0.98]
	var exact_stacks := 0
	var static_overlaps := 0
	var prop_clips := 0
	var stall_rects: Array = hamlet.anchors.get("stall_rects", [])
	var avoid_props: Array[Rect2i] = []
	for sr: Variant in stall_rects:
		if sr is Rect2i:
			avoid_props.append((sr as Rect2i).grow(3))
	for sp: Variant in hamlet.anchors.get("signs", []):
		if sp is Vector3i:
			var v: Vector3i = sp
			avoid_props.append(Rect2i(v.x - 4, v.z - 4, 9, 9))
	for lp: Variant in hamlet.anchors.get("green_lanterns", []):
		if lp is Vector3i:
			var v: Vector3i = lp
			avoid_props.append(Rect2i(v.x - 3, v.z - 3, 8, 7))

	var plans: Array = sch.schedules
	for tt: float in all_times:
		var is_static := tt in static_times
		var pts: Array[Vector3] = []
		for pl: Dictionary in plans:
			var s := HamletSchedule.sample_at(pl, tt)
			var p: Vector3 = s.pos
			pts.append(p)
			if tt == 0.72:
				var p2 := Vector2i(floori(p.x), floori(p.z))
				for ar: Rect2i in avoid_props:
					if ar.has_point(p2):
						prop_clips += 1
						break
		for i in pts.size():
			for j in range(i + 1, pts.size()):
				var a := pts[i]
				var b := pts[j]
				if absf(a.y - b.y) > 8.0:
					continue
				var d := Vector2(a.x - b.x, a.z - b.z).length()
				if d < 1.0:
					exact_stacks += 1
				if is_static and d < 9.0:
					static_overlaps += 1
	return {exact_stacks = exact_stacks, static_overlaps = static_overlaps, prop_clips = prop_clips}


static func _measure_sample_float(nav: VoxelNav, sch: Dictionary) -> float:
	var max_err := 0.0
	for tt: float in [0.15, 0.20, 0.55, 0.60, 0.84, 0.88]:
		for pl: Dictionary in sch.schedules:
			var s := HamletSchedule.sample_at(pl, tt)
			if not bool(s.moving):
				continue
			var p: Vector3 = s.pos
			var sn := nav.nearest_stand(p, 4)
			if sn != HamletNav.INVALID_STAND:
				max_err = maxf(max_err, absf(p.y - float(sn.y)))
	return max_err


static func _audit_coherence(hamlet: Dictionary, res_info: Dictionary, sch: Dictionary) -> Dictionary:
	var by_slot := {}
	for rec: Dictionary in hamlet.placed:
		by_slot[int(rec.slot)] = rec
	var assigned := {}
	var landlocked_fishers := 0
	for r: Dictionary in res_info.residents:
		var sl := int(r.home_slot)
		assigned[sl] = int(assigned.get(sl, 0)) + 1
		if r.role == &"fisher":
			landlocked_fishers += 1
	var occ_checked := 0
	var bed_shortfalls := 0
	for rec: Dictionary in hamlet.placed:
		var st: Dictionary = rec.get("state", {})
		var kind: StringName = st.get("kind", &"standing")
		var btype := String(rec.get("type", ""))
		if btype in ["well", "wayside_shrine", "barn"] or kind in [&"cleared", &"ruin"] or bool(st.get("abandoned", false)):
			continue
		occ_checked += 1
		var sl := int(rec.slot)
		var cap := HamletResidents._building_bed_capacity(rec)
		var cnt := int(assigned.get(sl, 0))
		if cap < cnt:
			bed_shortfalls += 1
		var p: BuildingPlan = rec.get("plan")
		if p != null and p.interior.get("role", &"") == &"fisher":
			landlocked_fishers += 1
	var abn_work := 0
	for pl: Dictionary in sch.schedules:
		var wlbl := String(pl.work_label)
		if wlbl.begins_with("guard_ruin_"):
			continue
		var ws := int(pl.work_slot)
		if ws > 0 and by_slot.has(ws):
			var wr: Dictionary = by_slot[ws]
			if bool(wr.state.get("abandoned", false)):
				abn_work += 1
	return {
		occ_checked = occ_checked,
		bed_shortfalls = bed_shortfalls,
		landlocked_fishers = landlocked_fishers,
		abn_work = abn_work,
	}


func _test_physical_npc_makeway(hamlet: Dictionary, res_info: Dictionary, sch: Dictionary) -> Dictionary:
	var world := HamletWorld.new().setup(hamlet, false, false)
	root.add_child(world)
	await physics_frame
	await physics_frame

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var style: RigStyle = load("res://rig/styles/default.tres")

	# Measure distinct idle yaws across all residents at market hour (0.72) and bench seating presence.
	var yaw_buckets := {}
	var bench_sit_ok := false
	for pl: Dictionary in sch.schedules:
		var sm := HamletSchedule.sample_at(pl, 0.72)
		yaw_buckets[roundi(float(sm.yaw) * 10.0)] = true
		if bool(sm.get("sitting", false)):
			bench_sit_ok = true

	# Spawn a standing physical HamletNpcActor on the open village green road and walk a player RigActor right toward them!
	var sp: Vector3i = hamlet.anchors.spawn_road
	var npc_v := Vector3(float(sp.x) + 0.5, float(sp.y), float(sp.z) + 0.5)
	var plr_v := Vector3(float(sp.x) + 0.5, float(world.gh(sp.x, sp.z + 28) + 1), float(sp.z + 28) + 0.5)
	var fake_plan := {
		home_pos = npc_v, work_pos = npc_v, market_pos = npc_v,
		home_yaw = 0.0, work_yaw = 0.0, market_yaw = 0.0,
		market_sitting = false, walk_speed_mps = 1.44, legs = [],
	}
	var npc := HamletResidents.spawn_physical_resident(world, res_info.residents[0], fake_plan, world, style, mat, glow, 0.05, 0.0)
	var actor_layer_ok := (npc.collision_layer & RigActor.ACTOR_LAYER) != 0 and npc.get_node_or_null("CollisionShape3D") != null or npc._shape != null

	var p_start := world.world_pos(plr_v + Vector3(0.0, 0.2, 0.0))
	var player := RigWorld.spawn_actor(world, p_start, PI, mat, glow, RigParts.villager(), &"", 2001)
	player.slot = 0
	world.add_player_body(player)

	for _s in 6:
		await physics_frame
	var npc_init := npc.global_position
	var goal_w := world.world_pos(npc_v - Vector3(0.0, 0.0, 26.0))
	var max_lat := 0.0
	for _f in 120:
		var to_g := Vector3(goal_w.x - player.global_position.x, 0.0, goal_w.z - player.global_position.z)
		if to_g.length() < 0.35:
			break
		player.command(&"move", {dir = to_g.normalized(), sprint = false})
		player.command(&"look", {yaw = atan2(to_g.x, to_g.z), rate = 14.0})
		await physics_frame
		max_lat = maxf(max_lat, absf(npc.global_position.x - npc_init.x))

	var player_passed := player.global_position.z < npc_init.z - 0.5
	var ticks := npc.make_way_ticks
	world.queue_free()
	await physics_frame
	await physics_frame
	return {
		ok = actor_layer_ok and player_passed,
		actor_layer_ok = actor_layer_ok,
		make_way_ticks = ticks,
		npc_lateral_m = max_lat,
		player_passed = player_passed,
		distinct_idle_yaws = yaw_buckets.size(),
		bench_sit_ok = bench_sit_ok,
	}


func _test_demo_lighting_and_tp(hamlet_ign: Dictionary) -> Dictionary:
	# 1. Boot res://scenes/hamlet_demo.tscn cleanly in headless mode (visual meshes off for speed).
	var packed: PackedScene = load("res://scenes/hamlet_demo.tscn")
	if packed == null:
		return {ok = false, npcs = 0, interior_lights = 0, ext_lights = 0, falls = 1, tp_stair_min_dist = 0.0}
	var demo: HamletDemo = packed.instantiate()
	demo.build_visual_meshes = false
	demo.live_clock = false
	root.add_child(demo)
	await physics_frame
	await physics_frame
	var falls := 0
	for _f in 15:
		await physics_frame
		if demo.world.out_of_world(demo.player_actor.global_position) != "":
			falls += 1
	var int_l := demo.world.interior_light_count
	var ext_l := demo.world.light_count - int_l
	var n_npcs := demo.npc_actors.size()
	var boot_ok := demo.player_actor != null and demo.player_ctrl != null and falls == 0
	demo.queue_free()
	await physics_frame
	await physics_frame

	# 2. Verify PlayerController 3rd-person shoulder sweep on rebuilt slot 8 boxed stairs!
	var world := HamletWorld.new().setup(hamlet_ign, false, false)
	root.add_child(world)
	await physics_frame
	await physics_frame
	var s8: Dictionary = {}
	for rec: Dictionary in hamlet_ign.placed:
		if int(rec.slot) == 8:
			s8 = rec
			break
	var min_tp_d := 99.0
	if not s8.is_empty():
		var st_arr: Array = s8.info.get("anchors", {}).get(&"stairs", [])
		if not st_arr.is_empty():
			var spath: Array = st_arr[0].get("path", [])
			var mat := StandardMaterial3D.new()
			var glow := StandardMaterial3D.new()
			var p0: Vector3i = spath[0]
			var pa := RigWorld.spawn_actor(world, world.world_pos(Vector3(p0) + Vector3(0.5, 0.2, 0.5)), 0.0, mat, glow, RigParts.villager(), &"", 3001)
			pa.slot = 0
			var pc := PlayerController.new()
			pc.cameras = true
			world.add_child(pc)
			pc.attach(pa, null, 0)
			pc.set_view(&"tp")
			for si in spath.size():
				var sv: Vector3i = spath[si]
				pa.global_position = world.world_pos(Vector3(sv) + Vector3(0.5, 0.2, 0.5))
				if si + 1 < spath.size():
					var dv: Vector3i = spath[si + 1] - sv
					if dv.x != 0 or dv.z != 0:
						pc.cam_yaw = atan2(-float(dv.x), -float(dv.z))
				pc.update_camera()
				min_tp_d = minf(min_tp_d, pc.cam_hit_distance)
	world.queue_free()
	await physics_frame
	await physics_frame
	return {
		ok = boot_ok,
		npcs = n_npcs,
		interior_lights = int_l,
		ext_lights = ext_l,
		falls = falls,
		tp_stair_min_dist = min_tp_d if min_tp_d < 50.0 else 0.0,
	}


static func _collect_runtime_gd(dir_path: String, out: Array[String]) -> void:
	var da := DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var fn := da.get_next()
	while fn != "":
		if fn.begins_with("."):
			fn = da.get_next()
			continue
		var full := dir_path.path_join(fn)
		if da.current_is_dir():
			if fn not in ["tests", "tools", "results", "bin", ".godot"]:
				_collect_runtime_gd(full, out)
		elif fn.ends_with(".gd"):
			out.append(full)
		fn = da.get_next()


static func _lint_source(path: String, txt: String) -> Array[String]:
	var bad: Array[String] = []
	var patterns := [
		["player_singleton", RegEx.create_from_string("\\b(Player\\.instance|GlobalPlayer|get_node\\(\"/root/Player\"|get_tree\\(\\)\\.get_first_node_in_group\\(&?\"player\")")],
		["global_rng", RegEx.create_from_string("(?<!\\.)\\b(randomize|randf|randi|randf_range|randi_range)\\s*\\(")],
	]
	var lines := txt.split("\n")
	for li in lines.size():
		var code := lines[li].get_slice("#", 0)
		for pat: Array in patterns:
			if (pat[1] as RegEx).search(code) != null:
				bad.append("%s:%d [%s] %s" % [path, li + 1, pat[0], code.strip_edges()])
	return bad

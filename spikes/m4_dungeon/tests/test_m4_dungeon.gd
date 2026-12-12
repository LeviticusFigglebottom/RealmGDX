extends SceneTree
## M4 Procedural Small Dungeon Gate Suite + Negative Controls
## Run:
##   godot --headless --fixed-fps 60 --path spikes/m4_dungeon --script res://tests/test_m4_dungeon.gd
## Exit code = number of failed checks (0 = PASS).

const S := 1.0 / 16.0
const SEEDS := [
	{seed = 4001, biome = &"lakeland",         theme = &"reliquary"},
	{seed = 4002, biome = &"mixed_forest",     theme = &"crypt"},
	{seed = 4003, biome = &"pine_upland",      theme = &"strongroom"},
	{seed = 4004, biome = &"deepwood",         theme = &"reliquary"},
	{seed = 4005, biome = &"temperate_meadow", theme = &"crypt"},
	{seed = 4006, biome = &"underdeep",        theme = &"strongroom"},
]

var checks: Array = []
var summary: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	checks.append({ok = ok, msg = msg})
	print(("  [PASS] " if ok else "  [FAIL] ") + msg)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("=== M4 PROCEDURAL DUNGEON GATES ===")
	var t0 := Time.get_ticks_msec()

	var built_list: Array = []
	var lint_list: Array = []
	var hashes := {}
	var topologies := {}

	# ------------------------------------------------------------------
	# Gate 1: Determinism, Canonical Biomes, JSON Plan Round-Trip & VoxelWorld Non-Zero Origins
	# ------------------------------------------------------------------
	print("-- Gate 1: Determinism, 6 Canonical Biomes, JSON Round-Trip & VoxelWorld Origins --")
	var det_ok := true
	for cfg: Dictionary in SEEDS:
		var sd: int = cfg.seed
		var p1 := DungeonGrammar.generate(sd, cfg.biome, cfg.theme)
		var b1 := DungeonGrammar.build(p1, null, Vector3i.ZERO)
		var p2 := DungeonGrammar.generate(sd, cfg.biome, cfg.theme)
		var b2 := DungeonGrammar.build(p2, null, Vector3i.ZERO)

		var same_hash: bool = b1.hash == b2.hash and b1.hash != 0
		var same_bytes: bool = (b1.volume as VoxelVolume).get_data() == (b2.volume as VoxelVolume).get_data()
		var same_plan: bool = JSON.stringify(p1.to_dict()) == JSON.stringify(p2.to_dict())
		if not (same_hash and same_bytes and same_plan):
			det_ok = false
			check(false, "Seed %d determinism failed (hash=%s bytes=%s plan=%s)" % [sd, same_hash, same_bytes, same_plan])

		var n_rooms: int = (b1.rooms as Dictionary).size()
		var n_loops := 0
		for c: Dictionary in b1.corridors:
			if bool(c.is_loop):
				n_loops += 1
		var has_hero := (b1.rooms as Dictionary).has(&"hero_room")
		var has_vest := (b1.rooms as Dictionary).has(&"vestibule")
		var has_stair := not (b1.stair_links as Array).is_empty()
		var room_count_ok := n_rooms >= 5 and n_rooms <= 8
		check(room_count_ok and has_hero and has_vest and has_stair and n_loops >= 1 and p1.biome == cfg.biome,
			"Seed %d (%s/%s): rooms=%d loops=%d stairs=%d doors=%d hash=%d" % [
				sd, p1.biome, cfg.theme, n_rooms, n_loops,
				(b1.stair_links as Array).size(), (b1.doors as Array).size(), b1.hash])

		hashes[b1.hash] = sd
		var rgrid := []
		for rid: StringName in p1.rooms:
			rgrid.append("%s:%s" % [rid, str((p1.rooms[rid] as Dictionary).get("grid", []))])
		rgrid.sort()
		var topo_sig := "%s|%s|%s|%s" % [
			str(p1.entrance_pos), str(p1.hero_room_pos), String(p1.theme_kind), ",".join(rgrid)
		]
		topologies[topo_sig] = sd
		built_list.append(b1)

	check(det_ok, "All 6 seeds reproduce byte-exact volumes, hashes, and serialized DungeonPlans")
	check(hashes.size() == SEEDS.size(), "All 6 seeds produce distinct voxel hashes (%d/%d)" % [hashes.size(), SEEDS.size()])
	check(topologies.size() == SEEDS.size(), "All 6 seeds produce distinct dungeon topologies (%d/%d)" % [topologies.size(), SEEDS.size()])

	# Legacy biome alias compatibility + canonical resolution.
	var p_alias_m := DungeonGrammar.generate(4005, &"meadow", &"crypt")
	var p_alias_c := DungeonGrammar.generate(4006, &"cave", &"strongroom")
	check(p_alias_m.biome == &"temperate_meadow" and p_alias_c.biome == &"underdeep",
		"Canonical biome IDs resolved cleanly (meadow->%s, cave->%s)" % [p_alias_m.biome, p_alias_c.biome])

	# JSON.stringify -> JSON.parse_string -> DungeonPlan.from_dict() lossless round-trip!
	var p_rt_src := DungeonGrammar.generate(4001, &"lakeland", &"reliquary")
	var json_txt := JSON.stringify(p_rt_src.to_dict())
	var parsed: Dictionary = JSON.parse_string(json_txt)
	var p_rt := DungeonPlan.from_dict(parsed)
	var b_rt := DungeonGrammar.build(p_rt, null, Vector3i.ZERO)
	check(typeof(p_rt.size) == TYPE_VECTOR3I and b_rt.hash == built_list[0].hash,
		"DungeonPlan JSON stringify/parse round-trip rebuilds exact hash (%d == %d)" % [b_rt.hash, built_list[0].hash])

	# VoxelWorld realizer integration: BOTH aligned (64,0,64) AND unaligned (10,0,10) into empty VoxelWorlds + lint!
	var vw_al := VoxelWorld.new()
	var org_al := Vector3i(64, 0, 64)
	var p_vw := DungeonGrammar.generate(4001, &"lakeland", &"reliquary")
	var b_vw := DungeonGrammar.build(p_vw, vw_al, org_al)
	var ent_vw: Vector3i = b_vw.entrance_pos
	var floor_al := vw_al.get_voxel(ent_vw.x, ent_vw.y - 1, ent_vw.z)
	var air_al := vw_al.get_voxel(ent_vw.x, ent_vw.y, ent_vw.z)
	var lr_al := DungeonWalkability.lint(b_vw)
	check(floor_al != 0 and air_al == 0 and ent_vw == p_vw.entrance_pos + org_al and lr_al.ok,
		"VoxelWorld aligned origin %s: floor=%d air=%d & DungeonWalkability.lint passes (reached=%d)" % [org_al, floor_al, air_al, lr_al.reached_cells])

	var vw_un := VoxelWorld.new()
	var org_un := Vector3i(10, 0, 10)
	var b_un := DungeonGrammar.build(p_vw, vw_un, org_un)
	var ent_un: Vector3i = b_un.entrance_pos
	var floor_un := vw_un.get_voxel(ent_un.x, ent_un.y - 1, ent_un.z)
	var air_un := vw_un.get_voxel(ent_un.x, ent_un.y, ent_un.z)
	var lr_un := DungeonWalkability.lint(b_un)
	check(floor_un != 0 and air_un == 0 and lr_un.ok,
		"VoxelWorld unaligned origin %s into empty VoxelWorld: floor=%d air=%d & lint passes" % [org_un, floor_un, air_un])

	# ------------------------------------------------------------------
	# Gate 2: Human-scale reachability lint (SCALE.md) + 4 Negative Controls
	# ------------------------------------------------------------------
	print("-- Gate 2: Reachability lint (SCALE.md) + 4 failing negative controls --")
	for i in built_list.size():
		var b: Dictionary = built_list[i]
		var cfg: Dictionary = SEEDS[i]
		var lr := DungeonWalkability.lint(b)
		lint_list.append(lr)
		check(lr.ok, "Seed %d (%s): reachable=%d cells, rooms=%d/%d, min_head=%d, path=%d pts | %s" % [
			cfg.seed, cfg.theme, lr.reached_cells, (lr.reached_rooms as Dictionary).size(),
			(b.rooms as Dictionary).size(), lr.min_headroom, (lr.path_to_hero as Array).size(),
			"OK" if lr.ok else ", ".join(lr.violations)])

	# Neg 1: Wall off Hero Room corridors -> MUST FAIL!
	var b_neg1 := DungeonGrammar.build(DungeonGrammar.generate(4001, &"lakeland", &"reliquary"), null, Vector3i.ZERO)
	var wall_id: int = (b_neg1.pal as VoxelPalette).groups[&"dcobble"][1]
	for c: Dictionary in b_neg1.corridors:
		if c.from == &"hero_room" or c.to == &"hero_room":
			(b_neg1.volume as VoxelVolume).fill_box(c.lo, c.hi - Vector3i.ONE, wall_id)
	var lr_neg1 := DungeonWalkability.lint(b_neg1)
	check(not lr_neg1.ok and _has_violation(lr_neg1.violations, "HERO"),
		"Neg control 1 (walled-off hero room): lint FAILS (%s)" % ", ".join(lr_neg1.violations))

	# Neg 2 (H1 Headroom): Lower vestibule ceiling to +27 (< 32) -> MUST FAIL with HEADROOM_LOW!
	var b_neg2 := DungeonGrammar.build(DungeonGrammar.generate(4001, &"lakeland", &"reliquary"), null, Vector3i.ZERO)
	var vr: Dictionary = b_neg2.rooms[&"vestibule"]
	(b_neg2.volume as VoxelVolume).fill_box(Vector3i(vr.lo.x, int(vr.floor_y) + 27, vr.lo.z), Vector3i(vr.hi.x - 1, int(vr.floor_y) + 30, vr.hi.z - 1), wall_id)
	var lr_neg2 := DungeonWalkability.lint(b_neg2)
	check(not lr_neg2.ok and _has_violation(lr_neg2.violations, "HEADROOM_LOW"),
		"Neg control 2 (H1 ceiling lowered to +27): lint FAILS (%s)" % ", ".join(lr_neg2.violations))

	# Neg 3 (S3 Stair width): Narrow stair_1 in voxels from 22 to 10 wide (< 16) -> MUST FAIL with STAIR_VOXEL_WIDTH!
	var b_neg3 := DungeonGrammar.build(DungeonGrammar.generate(4001, &"lakeland", &"reliquary"), null, Vector3i.ZERO)
	var st0: Dictionary = b_neg3.stair_links[0]
	var slo: Vector3i = st0.lo
	var shi: Vector3i = st0.hi
	if int(st0.axis) == 0:
		(b_neg3.volume as VoxelVolume).fill_box(slo, Vector3i(shi.x - 1, shi.y - 1, slo.z + 11), wall_id)
	else:
		(b_neg3.volume as VoxelVolume).fill_box(slo, Vector3i(slo.x + 11, shi.y - 1, shi.z - 1), wall_id)
	var lr_neg3 := DungeonWalkability.lint(b_neg3)
	check(not lr_neg3.ok and _has_violation(lr_neg3.violations, "STAIR_VOXEL_WIDTH"),
		"Neg control 3 (S3 stair narrowed to 10 vox): lint FAILS (%s)" % ", ".join(lr_neg3.violations))

	# Neg 4 (D1 Mid-height barred doorway): Bar door_1 across y=18..21 for all s != 0 -> MUST FAIL!
	var b_neg4 := DungeonGrammar.build(DungeonGrammar.generate(4001, &"lakeland", &"reliquary"), null, Vector3i.ZERO)
	var dr0: Dictionary = b_neg4.doors[0]
	var dn: Vector3i = dr0.n
	var dside := Vector3i(absi(dn.z), 0, absi(dn.x))
	if dn.x > 0 or dn.z < 0:
		dside = -dside
	for s in range(-int(dr0.w) / 2, int(dr0.w) - int(dr0.w) / 2):
		if s == 0:
			continue
		for y in range(18, 22):
			var bp: Vector3i = (dr0.base as Vector3i) + dside * s + Vector3i(0, y, 0)
			(b_neg4.volume as VoxelVolume).set_voxel(bp.x, bp.y, bp.z, wall_id)
	var lr_neg4 := DungeonWalkability.lint(b_neg4)
	check(not lr_neg4.ok and _has_violation(lr_neg4.violations, "DOOR_BLOCKED"),
		"Neg control 4 (D1 mid-height barred door leaving s=0 open): lint FAILS (%s)" % ", ".join(lr_neg4.violations))

	# ------------------------------------------------------------------
	# Gate 3: content.gore (off / low / full) Isolation, Wall Spatter & Zero Floating Iron
	# ------------------------------------------------------------------
	print("-- Gate 3: content.gore (off / low / full) isolation, wall spatter & grounding --")
	var p_off := DungeonGrammar.generate(4002, &"mixed_forest", &"crypt", &"off")
	var p_low := DungeonGrammar.generate(4002, &"mixed_forest", &"crypt", &"low")
	var p_full := DungeonGrammar.generate(4002, &"mixed_forest", &"crypt", &"full")
	var b_off := DungeonGrammar.build(p_off, null, Vector3i.ZERO)
	var b_low := DungeonGrammar.build(p_low, null, Vector3i.ZERO)
	var b_full := DungeonGrammar.build(p_full, null, Vector3i.ZERO)

	check(b_off.hash != b_low.hash and b_low.hash != b_full.hash and b_off.hash != b_full.hash,
		"Gore variants produce 3 distinct voxel hashes (off=%d, low=%d, full=%d)" % [b_off.hash, b_low.hash, b_full.hash])

	var diff_ol := _diff_outside_anchors(b_off.volume, b_low.volume, b_low.dark_anchors)
	var diff_lf := _diff_outside_anchors(b_low.volume, b_full.volume, b_full.dark_anchors)
	var diff_of := _diff_outside_anchors(b_off.volume, b_full.volume, b_full.dark_anchors)
	check(diff_ol.inside > 0 and diff_ol.outside == 0,
		"Gore off vs low: %d voxel diffs inside dark_anchors, %d outside" % [diff_ol.inside, diff_ol.outside])
	check(diff_lf.inside > 0 and diff_lf.outside == 0,
		"Gore low vs full: %d voxel diffs inside dark_anchors, %d outside" % [diff_lf.inside, diff_lf.outside])
	check(diff_of.inside > 0 and diff_of.outside == 0,
		"Gore off vs full: %d voxel diffs inside dark_anchors, %d outside" % [diff_of.inside, diff_of.outside])

	var gore_audit := _audit_gore_anchors(b_off, b_low, b_full)
	check(gore_audit.off_stains == 0 and gore_audit.low_floating_iron == 0 and gore_audit.full_wall_spatter > 0,
		"Gore quality: off_stains=%d, low_floating_iron=%d, full_wall_spatter=%d" % [
			gore_audit.off_stains, gore_audit.low_floating_iron, gore_audit.full_wall_spatter])

	# ------------------------------------------------------------------
	# Gate 4: Architectural & Visual Integrity Audit (Crypt contrast, Reliquary water, Props grounding)
	# ------------------------------------------------------------------
	print("-- Gate 4: Design & Prop Grounding Audit (Crypt 20-seed sweep, Reliquary basins, 0 floating props) --")
	# 4a. 20-seed Crypt sweep: 100% warm squatter camp + >= 95% intact ossuary wall!
	var crypt_camps := 0
	var crypt_min_ossuary := 100.0
	for csd in range(4000, 4020):
		var cp := DungeonGrammar.generate(csd, &"mixed_forest", &"crypt")
		var cb := DungeonGrammar.build(cp, null, Vector3i.ZERO)
		var chr: Dictionary = cb.rooms[&"hero_room"]
		var has_warm := false
		for bp: Vector3 in cb.anchors.get("braziers", []):
			if bp.x >= chr.lo.x and bp.x <= chr.hi.x and bp.z >= chr.lo.z and bp.z <= chr.hi.z:
				has_warm = true
				break
		if has_warm:
			crypt_camps += 1
		var oss_pct := _measure_ossuary_intact_pct(cb)
		if oss_pct < crypt_min_ossuary:
			crypt_min_ossuary = oss_pct
	check(crypt_camps == 20 and crypt_min_ossuary >= 95.0,
		"20-seed Crypt sweep (4000..4019): warm squatter camp=%d/20, min ossuary intact=%.1f%%" % [crypt_camps, crypt_min_ossuary])

	# 4b. Reliquary flooded water basin coverage (4001, 4004) >= 25% of floor area!
	for ridx: int in [0, 3]:
		var rb: Dictionary = built_list[ridx]
		var rhr: Dictionary = rb.rooms[&"hero_room"]
		var area_total: int = (int(rhr.hi.x) - int(rhr.lo.x)) * (int(rhr.hi.z) - int(rhr.lo.z))
		var wf := DungeonGrammar.build_water_field(rb)
		var wcells := 0
		for v: float in wf.levels:
			if v > 0.0:
				wcells += 1
		var pct := float(wcells) * 100.0 / float(area_total)
		check(pct >= 25.0,
			"Seed %d Reliquary water basin coverage: %d/%d cells (%.1f%% >= 25%%)" % [SEEDS[ridx].seed, wcells, area_total, pct])

	# 4c. All 6 seeds prop grounding (0 floating torches, 0 floating lanterns, 0 hanging life on plank ceilings, Strongroom portcullis & clear hero_room_pos)
	var float_torches := 0
	var float_lanterns := 0
	var plank_roots := 0
	var hero_pos_blocked := 0
	var strongroom_bars_ok := true
	for i in built_list.size():
		var b: Dictionary = built_list[i]
		var vol: VoxelVolume = b.volume
		var pal: VoxelPalette = b.pal
		# Check all torches & lanterns have solid attachment
		for tp: Vector3 in b.anchors.get("torches", []):
			# Torch flame is at h + (0, 3.5, 0), iron bracket at h.y - 6; verify bracket connects to solid wall within 3 vox
			if not _torch_grounded(vol, tp):
				float_torches += 1
		for lp: Vector3 in b.anchors.get("lamps", []):
			if not _lantern_grounded(vol, lp):
				float_lanterns += 1
		for cp: Vector3 in b.anchors.get("cold", []):
			if not _lantern_grounded(vol, cp):
				float_lanterns += 1
		# Check plank-ceiling rooms have 0 hmoss/root voxels
		var hm_ids: Array = pal.groups[&"hmoss"]
		var rt_ids: Array = pal.groups[&"root"]
		for rid: StringName in b.rooms:
			var rm: Dictionary = b.rooms[rid]
			if rm.get("ceiling_style", &"") == &"plank":
				for z in range(int(rm.lo.z), int(rm.hi.z)):
					for x in range(int(rm.lo.x), int(rm.hi.x)):
						for y in range(int(rm.hi.y) - 10, int(rm.hi.y)):
							var vid := vol.get_voxel(x, y, z)
							if vid in hm_ids or vid in rt_ids:
								plank_roots += 1
		# Check hero_room_pos standing capsule clear of SOLID voxels (ignoring walk-through swaying grass tufts)
		var hp: Vector3i = b.hero_room_pos
		var entries: Array = pal.get("_entries")
		var blocked := false
		for dy in range(0, 26):
			for dz in range(-4, 5):
				for dx in range(-4, 5):
					if dx * dx + dz * dz <= 16:
						var vid := vol.get_voxel(hp.x + dx, hp.y + dy, hp.z + dz)
						if vid != 0 and float(entries[vid][1]) <= 0.0:
							blocked = true
							break
				if blocked:
					break
			if blocked:
				break
		if blocked:
			hero_pos_blocked += 1
		# Strongrooms must have >= 1 &"bars" portcullis door
		if SEEDS[i].theme == &"strongroom":
			var bars := 0
			for d: Dictionary in b.doors:
				if d.style == &"bars":
					bars += 1
			if bars == 0:
				strongroom_bars_ok = false
	check(float_torches == 0 and float_lanterns == 0 and plank_roots == 0 and hero_pos_blocked == 0 and strongroom_bars_ok,
		"6-seed architectural audit: float_torches=%d float_lanterns=%d plank_roots=%d hero_pos_blocked=%d strongroom_bars=%s" % [
			float_torches, float_lanterns, plank_roots, hero_pos_blocked, strongroom_bars_ok])

	# ------------------------------------------------------------------
	# Gate 5: Collision Coverage + Real CharacterBody3D Walkthrough ALL 6 SEEDS (Forward & Reverse!) + Negative Control
	# ------------------------------------------------------------------
	print("-- Gate 5: Collision Coverage + CharacterBody3D Walkthrough ALL 6 SEEDS (Fwd & Rev) --")
	for idx in built_list.size():
		var b: Dictionary = built_list[idx]
		var lr: Dictionary = lint_list[idx]
		var cfg: Dictionary = SEEDS[idx]
		var phys_res: Dictionary = await _physics_walkthrough(b, lr, cfg.seed, true)
		check(phys_res.coverage_missing == 0,
			"Seed %d (%s) collision coverage: 0/%d room floor probes missing" % [cfg.seed, cfg.theme, phys_res.coverage_total])
		check(phys_res.reached_hero and phys_res.reached_ent_rev and phys_res.falls == 0 and phys_res.fall_guards == 0 and phys_res.stair_mantles == 0,
			"Seed %d (%s) RigActor Fwd+Rev walkthrough: hero=%s rev_ent=%s falls=%d fall_guards=%d stair_mantles=%d steps=%d" % [
				cfg.seed, cfg.theme, phys_res.reached_hero, phys_res.reached_ent_rev, phys_res.falls,
				phys_res.fall_guards, phys_res.stair_mantles, phys_res.ground_steps])

	var neg_phys: Dictionary = await _physics_walkthrough(built_list[0], lint_list[0], 4001, false)
	check(neg_phys.falls > 0 and neg_phys.coverage_missing > 0,
		"Negative control (no collision): FAILS as intended (falls=%d, missing_probes=%d)" % [
			neg_phys.falls, neg_phys.coverage_missing])

	var fails := 0
	for c: Dictionary in checks:
		if not c.ok:
			fails += 1
	var elapsed := Time.get_ticks_msec() - t0
	summary = {
		total = checks.size(),
		failed = fails,
		elapsed_ms = elapsed,
		checks = checks,
	}
	var out_f := FileAccess.open("res://results/dungeon_gates.json", FileAccess.WRITE)
	if out_f:
		out_f.store_string(JSON.stringify(summary, "  "))
	print("M4 DUNGEON GATES: %s (%d/%d passed, %d ms)" % ["PASS" if fails == 0 else "FAIL", checks.size() - fails, checks.size(), elapsed])
	quit(fails)


static func _has_violation(viols: Array, needle: String) -> bool:
	for v: String in viols:
		if v.contains(needle):
			return true
	return false


func _diff_outside_anchors(va: VoxelVolume, vb: VoxelVolume, anchors: Array) -> Dictionary:
	var da := va.get_data()
	var db := vb.get_data()
	var sz := va.get_size()
	var sx := sz.x
	var szz := sz.z
	var inside_c := 0
	var outside_c := 0
	for i in da.size():
		if da[i] == db[i]:
			continue
		var x := i % sx
		var rem := i / sx
		var z := rem % szz
		var y := rem / szz
		var in_any := false
		for a: Dictionary in anchors:
			var lo: Vector3i = a.bounds_lo
			var hi: Vector3i = a.bounds_hi
			if x >= lo.x and x < hi.x and y >= lo.y and y < hi.y and z >= lo.z and z < hi.z:
				in_any = true
				break
		if in_any:
			inside_c += 1
		else:
			outside_c += 1
	return {inside = inside_c, outside = outside_c}


func _audit_gore_anchors(b_off: Dictionary, b_low: Dictionary, b_full: Dictionary) -> Dictionary:
	var pal: VoxelPalette = b_low.pal
	var stain_ids: Array = pal.groups[&"stain"]
	var iron_ids: Array = pal.groups[&"iron"]
	var off_stains := 0
	var v_off: VoxelVolume = b_off.volume
	for b_id: int in v_off.get_data():
		if b_id in stain_ids:
			off_stains += 1
	var v_low: VoxelVolume = b_low.volume
	var low_floating_iron := 0
	for da: Dictionary in b_low.dark_anchors:
		var blo: Vector3i = da.bounds_lo
		var bhi: Vector3i = da.bounds_hi
		var fy: int = blo.y + 1
		var iron_set := {}
		for y in range(fy, bhi.y):
			for z in range(blo.z, bhi.z):
				for x in range(blo.x, bhi.x):
					if v_low.get_voxel(x, y, z) in iron_ids:
						iron_set[Vector3i(x, y, z)] = true
		var visited_i := {}
		for start_p: Vector3i in iron_set:
			if visited_i.has(start_p):
				continue
			var comp: Array[Vector3i] = [start_p]
			visited_i[start_p] = true
			var qi := 0
			var grounded := false
			while qi < comp.size():
				var cur := comp[qi]
				qi += 1
				for d: Vector3i in [Vector3i(1,0,0), Vector3i(-1,0,0), Vector3i(0,1,0), Vector3i(0,-1,0), Vector3i(0,0,1), Vector3i(0,0,-1)]:
					var nb := cur + d
					if iron_set.has(nb):
						if not visited_i.has(nb):
							visited_i[nb] = true
							comp.append(nb)
					elif nb.x >= 0 and nb.y >= 0 and nb.z >= 0 and v_low.get_voxel(nb.x, nb.y, nb.z) != 0:
						grounded = true
			if not grounded:
				low_floating_iron += comp.size()
	var v_full: VoxelVolume = b_full.volume
	var full_wall_spatter := 0
	for da: Dictionary in b_full.dark_anchors:
		var blo: Vector3i = da.bounds_lo
		var bhi: Vector3i = da.bounds_hi
		var fy: int = blo.y + 1
		for y in range(fy + 1, bhi.y):
			for z in range(blo.z, bhi.z):
				for x in range(blo.x, bhi.x):
					if v_full.get_voxel(x, y, z) in stain_ids:
						full_wall_spatter += 1
	return {off_stains = off_stains, low_floating_iron = low_floating_iron, full_wall_spatter = full_wall_spatter}


func _measure_ossuary_intact_pct(cb: Dictionary) -> float:
	var hr: Dictionary = cb.rooms[&"hero_room"]
	var vol: VoxelVolume = cb.volume
	var lo: Vector3i = hr.lo
	var hi: Vector3i = hr.hi
	var fy: int = hr.floor_y
	var along_x: bool = int(hr.hero_axis) == 0
	var oss_end: int = int(hr.get("ossuary_end", 1))
	var total := 0
	var solid_c := 0
	if along_x:
		var ox := hi.x - 1 if oss_end > 0 else lo.x
		for z in range(lo.z + 6, hi.z - 6):
			for y in range(fy + 4, hi.y - 8):
				total += 1
				if vol.get_voxel(ox, y, z) != 0:
					solid_c += 1
	else:
		var oz := hi.z - 1 if oss_end > 0 else lo.z
		for x in range(lo.x + 6, hi.x - 6):
			for y in range(fy + 4, hi.y - 8):
				total += 1
				if vol.get_voxel(x, y, oz) != 0:
					solid_c += 1
	return float(solid_c) * 100.0 / float(maxi(1, total))


func _torch_grounded(vol: VoxelVolume, anchor: Vector3) -> bool:
	# Torch head is at h = anchor - (0.5, 3.5, 0.5); bracket extends 2 vox toward wall at y = h.y - 6.
	var hx := int(floor(anchor.x))
	var hy := int(floor(anchor.y - 3.0)) - 6
	var hz := int(floor(anchor.z))
	for dir: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		var p1 := Vector3i(hx, hy, hz) + dir
		var p2 := Vector3i(hx, hy, hz) + dir * 2
		var p3 := Vector3i(hx, hy, hz) + dir * 3
		if vol.get_voxel(p1.x, p1.y, p1.z) != 0 and vol.get_voxel(p2.x, p2.y, p2.z) != 0 and vol.get_voxel(p3.x, p3.y, p3.z) != 0:
			return true
	return false


func _lantern_grounded(vol: VoxelVolume, anchor: Vector3) -> bool:
	# Walk straight up from lantern body top (anchor.y + 3.5) to ceiling; alternating chain links may offset +1 in X!
	var lx := int(floor(anchor.x))
	var ly := int(floor(anchor.y)) + 4
	var lz := int(floor(anchor.z))
	var sz := vol.get_size()
	for y in range(ly, mini(sz.y - 1, ly + 22)):
		var cur := vol.get_voxel(lx, y, lz)
		var alt := vol.get_voxel(lx + 1, y, lz)
		if cur == 0 and alt == 0:
			return false
		if cur != 0 and vol.get_voxel(lx + 1, y, lz) != 0 and vol.get_voxel(lx - 1, y, lz) != 0 and vol.get_voxel(lx, y, lz + 1) != 0:
			return true
	return true


func _physics_walkthrough(built: Dictionary, lr: Dictionary, seed_val: int, with_collision: bool) -> Dictionary:
	var scene := Node3D.new()
	root.add_child(scene)
	var vol: VoxelVolume = built.volume
	if with_collision:
		for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, true):
			var faces: PackedVector3Array = ch.faces
			if not faces.is_empty():
				RigWorld.add_collision(scene, faces)
	await physics_frame
	await physics_frame

	var space := scene.get_world_3d().direct_space_state
	var cov_total := 0
	var cov_missing := 0
	for rid: StringName in built.rooms:
		var r: Dictionary = built.rooms[rid]
		var cx: int = (r.lo.x + r.hi.x) / 2
		var cz: int = (r.lo.z + r.hi.z) / 2
		var fy: int = r.floor_y
		if rid == &"hero_room":
			var hp: Vector3i = built.hero_room_pos
			cx = hp.x
			cz = hp.z
		cov_total += 1
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			Vector3(cx + 0.5, fy + 8.0, cz + 0.5) * S,
			Vector3(cx + 0.5, fy - 4.0, cz + 0.5) * S, 1))
		if hit.is_empty():
			cov_missing += 1

	var mat := StandardMaterial3D.new()
	var slots := PlayerSlots.new()
	var bus := CommandBus.new(slots)
	var ent: Vector3i = built.entrance_pos
	var start_pos := Vector3(ent.x + 0.5, ent.y + 0.5, ent.z + 0.5) * S
	var actor := RigWorld.spawn_actor(scene, start_pos, 0.0, mat, mat, RigParts.villager(), &"", 1000 + seed_val)
	actor.standalone = false
	actor.slot = slots.join(actor.actor_id)
	bus.register_actor(actor.actor_id, actor.execute)
	var src := CommandSource.new(bus, actor.actor_id, actor.slot)

	await physics_frame
	for i in 12:
		bus.step(i)
		actor.tick(1.0 / 60.0)
		await physics_frame

	var min_floor_m := float(mini(built.plan.floor_y, built.plan.upper_floor_y) - 6) * S
	var falls := 0
	if actor.global_position.y < min_floor_m:
		falls += 1

	var reached_hero := false
	var reached_ent_rev := false
	var tick_n := 20
	if with_collision and not (lr.path_to_hero as Array).is_empty():
		var hero_v: Vector3i = built.hero_room_pos
		var hero_m := Vector3(hero_v.x + 0.5, hero_v.y, hero_v.z + 0.5) * S
		var ent_m := Vector3(ent.x + 0.5, ent.y, ent.z + 0.5) * S

		# Forward walk: Entrance -> Stairs -> Hero Room
		var res_fwd := await _walk_path(actor, src, bus, lr.path_to_hero, tick_n, min_floor_m)
		tick_n = int(res_fwd.tick_n)
		falls += int(res_fwd.falls)
		var fp := actor.global_position
		reached_hero = Vector2(fp.x - hero_m.x, fp.z - hero_m.z).length() < 18.0 * S and absf(fp.y - hero_m.y) < 5.0 * S

		# Reverse walk: Hero Room -> Stairs (ascending/descending reverse!) -> Entrance
		var path_rev: Array = lr.get("path_from_hero", [])
		if not path_rev.is_empty():
			var res_rev := await _walk_path(actor, src, bus, path_rev, tick_n, min_floor_m)
			tick_n = int(res_rev.tick_n)
			falls += int(res_rev.falls)
			var ep := actor.global_position
			reached_ent_rev = Vector2(ep.x - ent_m.x, ep.z - ent_m.z).length() < 18.0 * S and absf(ep.y - ent_m.y) < 5.0 * S

		# 0-fall drop sweep across every room center.
		for rid: StringName in built.rooms:
			var r: Dictionary = built.rooms[rid]
			var rx: int = (r.lo.x + r.hi.x) / 2 if rid != &"hero_room" else int(built.hero_room_pos.x)
			var rz: int = (r.lo.z + r.hi.z) / 2 if rid != &"hero_room" else int(built.hero_room_pos.z)
			var ry: int = r.floor_y
			actor.global_position = Vector3(rx + 0.5, ry + 10.0, rz + 0.5) * S
			actor.velocity = Vector3.ZERO
			for f in 45:
				bus.step(tick_n)
				tick_n += 1
				actor.tick(1.0 / 60.0)
				await physics_frame
			if actor.global_position.y < float(ry - 4) * S:
				falls += 1
	else:
		for f in 60:
			bus.step(tick_n)
			tick_n += 1
			actor.tick(1.0 / 60.0)
			await physics_frame
		if actor.global_position.y < min_floor_m:
			falls += 1

	var res := {
		coverage_total = cov_total,
		coverage_missing = cov_missing,
		reached_hero = reached_hero,
		reached_ent_rev = reached_ent_rev,
		falls = falls,
		fall_guards = actor.fall_guards,
		stair_mantles = actor.air_steps,
		ground_steps = actor.ground_steps,
	}
	scene.queue_free()
	await physics_frame
	await physics_frame
	return res


func _walk_path(actor: RigActor, src: CommandSource, bus: CommandBus, path: Array, tick_n: int, min_floor_m: float) -> Dictionary:
	var falls := 0
	for wp_i in range(1, path.size()):
		var wp: Vector3i = path[wp_i]
		var target := Vector3(wp.x + 0.5, wp.y, wp.z + 0.5) * S
		for f in 180:
			var pos := actor.global_position
			if pos.y < min_floor_m:
				falls += 1
			var delta := Vector3(target.x - pos.x, 0.0, target.z - pos.z)
			if delta.length() < 4.0 * S and absf(pos.y - target.y) < 6.0 * S:
				break
			var dnorm := delta.normalized()
			src.send(&"move", {"dir": dnorm})
			src.send(&"look", {"yaw": atan2(dnorm.x, dnorm.z), "pitch": 0.0})
			bus.step(tick_n)
			tick_n += 1
			actor.tick(1.0 / 60.0)
			await physics_frame
	src.send(&"move", {"dir": Vector3.ZERO})
	for f in 10:
		bus.step(tick_n)
		tick_n += 1
		actor.tick(1.0 / 60.0)
		await physics_frame
	return {tick_n = tick_n, falls = falls}

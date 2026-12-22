class_name GrammarAdapter
extends HamletPlanAdapter
## Integrated M3 HamletPlanAdapter backed by Track GRAMMAR (`CottageGrammar` + `CottageCondition`) for all
## dwellings, with `HamletPalette` byte remapping (zero flipped sway/collision/glow flags) and `CottageAdapter`
## fallback for non-dwelling hamlet structures (`well`, `wayside_shrine`, `barn`) and `cleared` footing plots.
##
## Thread-safe: `build()` reads only the precomputed immutable `_remap` LUT and writes strictly inside disjoint
## `plan.lot` rects, leaving `plan` completely unmutated.

var palette: HamletPalette
var fallback: CottageAdapter
var _cottage_pal: VoxelPalette
var _remap: PackedByteArray


func _init(p_palette: HamletPalette = null) -> void:
	palette = p_palette if p_palette != null else HamletPalette.new()
	fallback = CottageAdapter.new(palette)
	_cottage_pal = VoxelPalette.new(&"cottage")
	_remap = HamletPalette.build_remap(_cottage_pal, palette)


func is_thread_safe() -> bool:
	return true


func label() -> String:
	return "GrammarAdapter (CottageGrammar + CottageCondition -> HamletPalette, fallback: well/shrine/barn/cleared)"


func plan_for(b: Dictionary, ctx: Dictionary) -> BuildingPlan:
	var pal: VoxelPalette = ctx.get("palette", palette)
	if pal is HamletPalette and pal != palette:
		palette = pal as HamletPalette
		fallback = CottageAdapter.new(palette)
		_remap = HamletPalette.build_remap(_cottage_pal, palette)
	var tick_now := int(ctx.get("tick_now", int(b.get("built", 0))))
	var st: BuildingState = ctx.get("state") if ctx.has("state") else BuildingState.of(b, tick_now)

	# Cleared plots render robbed stone footings + hearth base + rubble + clumped weeds via HamletRealizer.
	if st.kind == &"cleared":
		var p_clr := fallback.plan_for(b, ctx)
		return p_clr

	# Prepare Chronicle entry & context with canonical String culture IDs and state-driven condition overrides.
	var b_g := b.duplicate(true)
	var ctx_g := ctx.duplicate()
	var site_cult := String(HamletPlanAdapter.culture_id(ctx.get("culture", "hearthfolk")))
	ctx_g["culture"] = site_cult
	var sc_raw: Variant = b.get("style_culture", null)
	if sc_raw != null and not ((sc_raw is String or sc_raw is StringName) and String(sc_raw).strip_edges() == ""):
		b_g["style_culture"] = String(HamletPlanAdapter.culture_id(sc_raw))
	else:
		b_g["style_culture"] = site_cult

	var flags_g: Array = []
	var raw_fl: Variant = b_g.get("flags", [])
	if raw_fl is Array:
		flags_g = (raw_fl as Array).duplicate()
	if st.abandoned and not flags_g.has("abandoned"):
		flags_g.append("abandoned")
	b_g["flags"] = flags_g

	# Drive CottageGrammar condition cleanly from BuildingState (covers demolished->rebuilt, rebuilt+abandoned, etc.).
	if st.kind == &"rebuilt":
		b_g["condition"] = "rebuilt"
		ctx_g["era"] = "rebuild"
	elif st.kind == &"ruin":
		b_g["condition"] = "burned" if st.scorched else "ruined"
		if st.scorched:
			b_g["burn"] = maxi(200, int(b_g.get("burn", 0)))
	elif st.abandoned or st.worn:
		b_g["condition"] = "worn"

	# Sync dwelling sleeping capacity deterministically from immutable building attributes so every occupied
	# Chronicle dwelling has bed_cap >= resident_count (household kin + any homed notable) while preserving
	# 0-diff history continuity on untouched lots across CTL vs IGN!
	var is_occ := not st.abandoned and st.kind in [&"standing", &"rebuilt"]
	if is_occ and not b_g.has("household"):
		var want_st := int(b_g.get("storeys", 1))
		var b_type := String(b_g.get("type", "cottage"))
		var exp_hh := int(ctx.get("household_size", 0))
		if exp_hh > 0:
			b_g["household"] = exp_hh
		else:
			b_g["household"] = 4 if (want_st >= 2 or b_type in ["farmstead", "longhouse"]) else 3

	var plan := CottageGrammar.plan_for(b_g, ctx_g)
	if CottageGrammar.plan_refused(plan) != "":
		var raw_t := StringName(String(b.get("type", "")))
		if raw_t in [&"well", &"wayside_shrine", &"barn"]:
			return fallback.plan_for(b, ctx)
		return plan

	CottageGrammar.set_plan_meta(plan, &"state_info", st.to_dict())
	return plan


func build(plan: BuildingPlan, world: VoxelVolume, origin: Vector3i, opts := {}) -> Dictionary:
	if not is_instance_valid(plan) or CottageGrammar.plan_refused(plan) != "":
		return {refused = CottageGrammar.plan_refused(plan) if is_instance_valid(plan) else "null plan"}
	if plan.kit != &"cottage" or plan.type != &"house":
		return fallback.build(plan, world, origin, opts)

	var pf := CottageGrammar.prefab(plan, opts)
	var vol: VoxelVolume = pf.vol
	var vdata := vol.get_data()
	var lo: Vector3i = pf.lo
	var hi: Vector3i = pf.hi
	var sz_pf: Vector3i = pf.size
	var sx := sz_pf.x
	var sz := sz_pf.z
	var sxz := sx * sz
	for y in range(lo.y, hi.y + 1):
		var y_off := y * sxz
		for z in range(lo.z, hi.z + 1):
			var row_off := y_off + z * sx
			for x in range(lo.x, hi.x + 1):
				var v := vdata[row_off + x]
				if v != 0:
					vdata[row_off + x] = _remap[v]
	vol.set_data(vdata)
	palette.apply_to(vol)

	# Preserve biome-tinted solid top-surface voxels outside the building footprint after pad levelling.
	var lot_r := CottageGrammar.plan_lot(plan)
	var lot := Rect2i(origin.x, origin.z, lot_r.size.x, lot_r.size.y)
	var wsz := world.get_size()
	var x0 := maxi(0, lot.position.x)
	var z0 := maxi(0, lot.position.y)
	var x1 := mini(wsz.x, lot.end.x)
	var z1 := mini(wsz.z, lot.end.y)
	var sw := maxi(0, x1 - x0)
	var sh := maxi(0, z1 - z0)
	var saved_top := PackedByteArray()
	if origin.y > 0 and sw > 0 and sh > 0:
		saved_top.resize(sw * sh)
		for z in range(z0, z1):
			var row := (z - z0) * sw
			for x in range(x0, x1):
				saved_top[row + (x - x0)] = world.get_voxel(x, origin.y - 1, z)

	var stamp_opts := opts.duplicate()
	if not stamp_opts.has("ground_id"):
		stamp_opts["ground_id"] = palette.groups[&"dirt"][0]
	var info := CottageGrammar.stamp(plan, pf, world, origin, stamp_opts)
	if info.has("refused"):
		return info

	# Restore natural biome grass/cobble surface on exposed pad cells (keeping >= 10 deep solid fill underneath!).
	if not saved_top.is_empty():
		for z in range(z0, z1):
			var row := (z - z0) * sw
			for x in range(x0, x1):
				var prev := saved_top[row + (x - x0)]
				if prev != 0 and world.get_voxel(x, origin.y, z) == 0:
					world.set_voxel(x, origin.y - 1, z, prev)

	# Compute ground-level footprint bbox (walls + plinth + wing/lean-to, excluding roof eaves) for yard fencing.
	var W := maxi(1, hi.x - lo.x + 1)
	var D := maxi(1, hi.z - lo.z + 1)
	var loc: Dictionary = info.local
	var base: Vector2i = loc.base
	var facing: StringName = info.facing
	var y0 := int(pf.y0)
	var gx0 := 1 << 20
	var gz0 := 1 << 20
	var gx1 := -(1 << 20)
	var gz1 := -(1 << 20)
	for y in range(maxi(lo.y, y0), mini(hi.y + 1, y0 + 9)):
		for z in range(lo.z, hi.z + 1):
			var r_off := sx * (z + sz * y)
			for x in range(lo.x, hi.x + 1):
				if vdata[r_off + x] != 0:
					var q := CottageGrammar.rot(facing, x - lo.x, z - lo.z, W, D)
					var wx := base.x + q.x
					var wz := base.y + q.y
					if wx >= lot.position.x and wx < lot.end.x and wz >= lot.position.y and wz < lot.end.y:
						gx0 = mini(gx0, wx)
						gz0 = mini(gz0, wz)
						gx1 = maxi(gx1, wx)
						gz1 = maxi(gz1, wz)
	var ground_fp: Rect2i = info.footprint
	if gx1 >= gx0 and gz1 >= gz0:
		ground_fp = Rect2i(gx0, gz0, gx1 - gx0 + 1, gz1 - gz0 + 1).intersection(lot)

	# Clamp street stand strictly inside the lot.
	var st_v: Vector3i = info.street
	st_v.x = clampi(st_v.x, lot.position.x + 1, lot.end.x - 2)
	st_v.z = clampi(st_v.z, lot.position.y + 1, lot.end.y - 2)
	info["street"] = st_v
	info["ground_footprint"] = ground_fp
	info["has_door"] = true
	var sinfo := CottageGrammar.plan_state_info(plan)
	var bstate := BuildingState.from_dict(sinfo)
	info["kind"] = bstate.kind
	info["state"] = sinfo
	info["hash"] = HamletRealizer.fnv64(vdata)
	info["builder_source"] = "CottageGrammar"
	return info

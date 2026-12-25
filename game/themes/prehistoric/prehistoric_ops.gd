class_name PrehistoricOps
extends RefCounted
## Prehistoric Theme Pack Voxel Operations Module.
## Dynamically registers brand-new prehistoric operations through `ThemeOpRegistry` without
## modifying a single line of core `Masonry`, `VoxelPalette`, `VoxelVolume`, or `ThemePlannerCore`:
##   1. `rib_arch`           — Sweeping curved mammoth-rib vault / portal arch with sinew lashing joints
##   2. `hearth_stones`      — Ringed boulder firepit with ash bed, crossed fuel logs, and glowing embers
##   3. `flint_knap_pit`     — Sunken flint-knapping workshop lined with Masonry.flint nodules & obsidian blades
##   4. `bone_lodge`         — Mammoth-bone rib vaulted lodge draped in ochre-stitched hides (walkable 16x34 portal)
##   5. `pit_dwelling_shell` — Semi-subterranean Masonry.flint/rubble winter pit shelter with walkable steps & rib roof
##   6. `totem_ring`         — Megalithic standing-stone trilithons, ochre/chalk/charcoal totems & mammoth-rib gate
##   7. `cave_paint`         — Hands (and a walking beast) in ochre and chalk on the front of whatever already stands: it
##                             colours the outermost voxel of each column it meets and adds none
##
## Every op guarantees: 0 floating voxels (100% 6-connected to ground pad), 0 lot overflow,
## 4-way facing support via `ThemeOpRegistry.VoxelCanvas`, and RigActor-walkable openings.

const PACK_ID := "prehistoric"
const _Self := preload("res://themes/prehistoric/prehistoric_ops.gd")


static func register_into(registry: ThemeOpRegistry) -> Dictionary:
	var specs := [
		[&"rib_arch", "op_rib_arch", "Curved mammoth-rib bone vault arch with sinew lashing joints and grounded plinths."],
		[&"hearth_stones", "op_hearth_stones", "Ringed hearth boulders, ash bed, charred fuel logs, glowing ember core, and firelight."],
		[&"flint_knap_pit", "op_flint_knap_pit", "Sunken flint-knapping work-pit using unchanged Masonry.flint nodules, anvil stone, and obsidian flakes."],
		[&"bone_lodge", "op_bone_lodge", "Upper Paleolithic mammoth-rib & stitched-hide dome lodge with walkable 16x34 rib-arch portal and drying rack."],
		[&"pit_dwelling_shell", "op_pit_dwelling_shell", "Semi-subterranean winter pit dwelling with Masonry.rubble/flint walls, walkable 2-vox steps, and mammoth-rib sod roof."],
		[&"totem_ring", "op_totem_ring", "Ceremonial standing-stone trilithons, ochre/chalk/charcoal clan totems, mammoth-rib archway, and bone-drum altar."],
		[&"cave_paint", "op_cave_paint", "Hand marks and a beast painted on the front of what stands already; no voxel is added."],
	]
	var ok_all := true
	var names: Array[String] = []
	for s: Array in specs:
		var res := registry.register_op(s[0] as StringName, Callable(_Self, String(s[1])), {
			"pack_id": PACK_ID,
			"doc": String(s[2]),
		})
		if not bool(res.get("ok", false)):
			ok_all = false
		else:
			names.append(String(s[0]))
	return {
		"ok": ok_all,
		"pack_id": PACK_ID,
		"registered": names,
	}


static func unregister_from(registry: ThemeOpRegistry) -> int:
	return registry.unregister_pack(PACK_ID)


# ===================================================================== OP 1: rib_arch (Brand-new curved bone-rib op)

## Builds a sweeping, grounded parabolic ivory mammoth-rib arch spanning across X (axis="x") or Z (axis="z").
## Anchors both feet into ground/base plinth stones and steps strictly 6-connected for 0 floating voxels.
static func op_rib_arch(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var cx := int(p.get("cx", c.lot_size.x / 2))
	var cy := c.ground_y + int(p.get("y_offset", 0))
	var cz := int(p.get("cz", c.lot_size.z / 2))
	var half_span := int(p.get("half_span", 12))
	var arch_h := int(p.get("height", 36))
	var thickness := clampi(int(p.get("thickness", 1)), 0, 2)
	var axis := String(p.get("axis", "x"))  # "x" spans along X at fixed cz; "z" spans along Z at fixed cx
	var rib_role := String(p.get("rib_role", "bone_ivory"))
	var lash_role := String(p.get("lash_role", "lashing"))
	var with_foot_stones := bool(p.get("with_foot_stones", true))

	var pts: Array[Vector3i] = []
	var segs := maxi(16, half_span * 2)
	for i in range(segs + 1):
		var u := -1.0 + 2.0 * (float(i) / float(segs))  # -1 .. +1
		# Slightly pointed mammoth-rib parabolic profile: steep sides for wide RigActor head clearance, graceful crest!
		var curve_y := pow(maxf(0.0, 1.0 - u * u), 0.72) * float(arch_h)
		var span_off := int(round(u * float(half_span)))
		var py := cy + int(round(curve_y))
		if axis == "z":
			pts.append(Vector3i(cx, py, cz + span_off))
		else:
			pts.append(Vector3i(cx + span_off, py, cz))

	# Grounded foot plinth boulders on both sides (connects rib feet solidly into y = cy)
	if with_foot_stones:
		for end_pt: Vector3i in [pts[0], pts[pts.size() - 1]]:
			c.fill_box(end_pt.x - 1, cy, end_pt.z - 1, end_pt.x + 1, cy + 2, end_pt.z + 1, "hearth_stone", "stone_primary")

	var cells_before := c.voxels_written
	for i in range(pts.size() - 1):
		c.draw_line3d(pts[i], pts[i + 1], rib_role, thickness, "bone_ivory")

	# Sinew lashing collar at apex crest + red ochre clan band just below crest
	var apex: Vector3i = pts[pts.size() / 2]
	c.fill_box(apex.x - 1, apex.y - 1, apex.z - 1, apex.x + 1, apex.y + 1, apex.z + 1, lash_role, "wood_dark")
	c.set_role(apex.x, mini(c.lot_size.y - 1, apex.y + 1), apex.z, "pigment_ochre", "accent")

	return {
		"ok": true,
		"arch_apex": apex,
		"span": half_span * 2,
		"height": arch_h,
		"rib_voxels_written": c.voxels_written - cells_before,
	}


# ===================================================================== OP 2: hearth_stones

static func op_hearth_stones(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var cx := int(p.get("cx", c.lot_size.x / 2))
	var cy := c.ground_y + 1 + int(p.get("y_offset", 0))
	var cz := int(p.get("cz", c.lot_size.z / 2))
	var radius := float(p.get("radius", 5.5))
	var seed_val := int(ctx.get("seed", 1))

	var ri := int(ceil(radius + 1.5))
	for dz in range(-ri, ri + 1):
		for dx in range(-ri, ri + 1):
			var d := sqrt(float(dx * dx + dz * dz))
			var h := RealmRng.draw_u64(seed_val, 3, RealmRng.STREAM_CNT_BUILDING_PLAN, (cx + dx) * 73856093 ^ (cz + dz) * 83492791, 0) & 0x7fffffff
			if d >= radius - 1.4 and d <= radius + 0.8:
				# Solid hearth boulder rim seated on floor
				c.set_role(cx + dx, cy - 1, cz + dz, "hearth_stone", "stone_primary")
				c.set_role(cx + dx, cy, cz + dz, "hearth_stone", "stone_primary")
				if (h % 3) != 0:
					c.set_role(cx + dx, cy + 1, cz + dz, "hearth_stone", "stone_primary")
			elif d < radius - 1.4:
				c.set_role(cx + dx, cy - 1, cz + dz, "ash", "soil")
				c.set_role(cx + dx, cy, cz + dz, "ash", "soil")
				if d < radius * 0.62:
					c.set_role(cx + dx, cy, cz + dz, "ember", "accent")
					if d < radius * 0.38 and (h & 1) == 0:
						c.set_role(cx + dx, cy + 1, cz + dz, "ember", "accent")

	# Crossed charred logs sitting directly on embers/ash (6-connected)
	for k in range(-2, 3):
		c.set_role(cx + k, cy + 1, cz, "wood_dark", "wood_primary")
		c.set_role(cx, cy + 1, cz + k, "wood_dark", "wood_primary")
	c.set_role(cx, cy + 2, cz, "ember", "accent")

	c.set_anchor("hearth", Vector3i(cx, cy, cz))
	c.add_light(Vector3(cx, cy + 6, cz), &"FIRE", float(p.get("light_energy", 2.4)), float(p.get("light_range", 8.0)))
	return {
		"ok": true,
		"hearth_center": Vector3i(cx, cy, cz),
		"ember_voxels": c.count_role_voxels("ember"),
	}


# ===================================================================== OP 3: flint_knap_pit

## Sunken Paleolithic flint & obsidian knapping pit built on unchanged core `Masonry.flint`.
static func op_flint_knap_pit(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var cx := int(p.get("cx", 18))
	var cy := c.ground_y
	var cz := int(p.get("cz", 74))
	var radius := clampi(int(p.get("radius", 6)), 4, 10)
	var depth := clampi(int(p.get("depth", 2)), 1, 4)

	# Excavate shallow working basin + line floor & rim with Masonry.flint nodules
	for dz in range(-radius - 1, radius + 2):
		for dx in range(-radius - 1, radius + 2):
			var d := sqrt(float(dx * dx + dz * dz))
			if d <= float(radius) - 1.2:
				c.clear_box(cx + dx, cy - depth + 1, cz + dz, cx + dx, cy + 4, cz + dz)
				c.set_masonry(cx + dx, cy - depth, cz + dz, &"flint", &"flint")
			elif d <= float(radius) + 0.6:
				for yy in range(cy - depth, cy + 2):
					c.set_masonry(cx + dx, yy, cz + dz, &"flint", &"flint")

	# Central hammerstone anvil boulder + obsidian blade core + bone-antler flaking billet
	c.fill_box(cx - 1, cy - depth + 1, cz - 1, cx + 1, cy - depth + 3, cz + 1, "stone_dark", "stone_primary")
	c.set_role(cx, cy - depth + 4, cz, "obsidian_glass", "flint")
	c.set_role(cx + 1, cy - depth + 4, cz, "obsidian_glass", "flint")
	# Bone-antler billet resting beside anvil
	c.fill_box(cx - 3, cy - depth + 1, cz, cx - 2, cy - depth + 1, cz + 1, "bone_ivory", "bone_ivory")
	# Knapped obsidian flake & ochre pigment bowl on rim
	c.set_role(cx + radius - 1, cy + 2, cz, "obsidian_glass", "flint")
	c.set_role(cx - radius + 1, cy + 2, cz + 1, "pigment_ochre", "accent")

	return {
		"ok": true,
		"pit_center": Vector3i(cx, cy - depth, cz),
		"flint_voxels": c.count_role_voxels("flint"),
		"obsidian_voxels": c.count_role_voxels("obsidian_glass"),
	}


# ===================================================================== OP 4: bone_lodge (Building Type 1: mammoth_bone_lodge)

static func op_bone_lodge(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var cx := int(p.get("cx", 48))
	var cy := c.ground_y
	var cz := int(p.get("cz", 44))
	var rx := float(p.get("rx", 26.0))
	var rz := float(p.get("rz", 24.0))
	var arch_h := int(p.get("arch_h", 44))
	var seed_val := int(ctx.get("seed", 1))
	var with_rack := bool(p.get("with_drying_rack", true))

	# 1. Compacted lodge floor & fur sleeping pelts along the rear arc (-Z)
	var ri_x := int(ceil(rx))
	var ri_z := int(ceil(rz))
	for dz in range(-ri_z, ri_z + 1):
		for dx in range(-ri_x, ri_x + 1):
			var nd := sqrt(pow(float(dx) / rx, 2.0) + pow(float(dz) / rz, 2.0))
			if nd <= 0.96:
				c.set_role(cx + dx, cy, cz + dz, "soil", "ground")
				# Cozy thick fur bedding along rear/side crescent (clear of hearth & walking path!)
				if nd >= 0.48 and nd <= 0.84 and dz < -4:
					c.set_role(cx + dx, cy + 1, cz + dz, "fur_pelt", "hide_dark")

	# 2. Stitched mammoth-hide dome shell stretched over the bone vault (with walkable 16x34 +Z portal!)
	# Thickened in voxel space near the upper curvature so consecutive rings always overlap 6-connectedly.
	for y in range(1, arch_h + 1):
		var t := float(y) / float(arch_h)
		var scale := pow(maxf(0.08, 1.0 - t * t * 0.90), 0.62)
		var cur_rx := rx * scale
		var cur_rz := rz * scale
		var sx := int(ceil(cur_rx + 1.5))
		var sz := int(ceil(cur_rz + 1.5))
		var inner_frac := clampf(0.86 - t * t * 0.28, 0.52, 0.86)
		for dz in range(-sz, sz + 1):
			for dx in range(-sx, sx + 1):
				var nd := sqrt(pow(float(dx) / maxf(1.5, cur_rx), 2.0) + pow(float(dz) / maxf(1.5, cur_rz), 2.0))
				if nd < inner_frac or nd > 1.02:
					continue
				# Smoke hole opening at top apex (y >= arch_h - 3)
				if y >= arch_h - 3 and sqrt(float(dx * dx + dz * dz)) < 4.5:
					continue
				# Wide walkable entrance archway facing +Z (dx in -8..+8, dz > 0, y <= 34)
				if dz > 0 and y <= 34:
					var door_half := 8.6 if y <= 24 else maxf(0.0, 8.6 * sqrt(maxf(0.0, 1.0 - pow(float(y - 24) / 10.0, 2.0))))
					if absf(float(dx)) <= door_half:
						continue
				var ang := atan2(float(dz), float(dx)) + PI
				var sec := int(floor(ang / (TAU / 8.0)))
				var sec_pos := fmod(ang, TAU / 8.0) / (TAU / 8.0)
				var role := "hide_tanned"
				if y <= 3:
					role = "hearth_stone"  # heavy turf-and-boulder base weights pinning hides down
				elif y >= arch_h - 6:
					role = "hide_dark"
				elif sec_pos < 0.09 or sec_pos > 0.91:
					role = "lashing" if ((y % 4) == 0) else "hide_dark"
				elif y == 14 or y == 26:
					role = "pigment_ochre" if (((dx + dz) & 3) == 0) else "lashing"
				elif (sec & 1) == 1:
					var hh := RealmRng.draw_u64(seed_val, 5, RealmRng.STREAM_CNT_BUILDING_PLAN, (cx + dx) * 73856093 ^ (cy + y) * 19349663 ^ (cz + dz) * 83492791, 0) % 5
					if hh == 0:
						role = "hide_dark"
				c.set_role(cx + dx, cy + y, cz + dz, role, "hide_tanned")

	# 3. Structural exterior mammoth-rib vault arches built via the brand-new `rib_arch` op!
	var reg: ThemeOpRegistry = ctx.get("registry", null)
	var rib_z_offsets: Array[int] = [-10, 0, 10]
	var ribs_built := 0
	for zoff: int in rib_z_offsets:
		var span_scale := sqrt(maxf(0.25, 1.0 - pow(float(zoff) / (rz + 2.0), 2.0)))
		var r_params := {
			"cx": cx,
			"cz": cz + zoff,
			"half_span": int(round((rx + 1.0) * span_scale)),
			"height": int(round(float(arch_h + 2) * (0.94 if zoff != 0 else 1.0))),
			"thickness": 1,
			"axis": "x",
			"rib_role": "bone_ivory",
			"lash_role": "lashing",
			"with_foot_stones": true,
		}
		var r_ctx := ctx.duplicate(false)
		r_ctx["params"] = r_params
		if reg != null and reg.has_op(&"rib_arch"):
			reg.execute_op(&"rib_arch", r_ctx)
		else:
			op_rib_arch(r_ctx)
		ribs_built += 1

	# 4. Grand curved mammoth-rib entrance portal tunnel on +Z face (two twin rib_arch frames!)
	var portal_z0 := cz + int(round(rz)) - 1
	var portal_z1 := portal_z0 + 7
	var portal_span := 12
	var portal_h := 38
	for pz: int in [portal_z0, portal_z1]:
		var p_ctx := ctx.duplicate(false)
		p_ctx["params"] = {
			"cx": cx,
			"cz": pz,
			"half_span": portal_span,
			"height": portal_h,
			"thickness": 1,
			"axis": "x",
			"rib_role": "bone_ivory",
			"lash_role": "lashing",
			"with_foot_stones": true,
		}
		if reg != null and reg.has_op(&"rib_arch"):
			reg.execute_op(&"rib_arch", p_ctx)
		else:
			op_rib_arch(p_ctx)
		ribs_built += 1

	# 6-connected hide awning connecting the two portal rib arches overhead + draped side curtains
	for tz in range(portal_z0, portal_z1 + 1):
		var prev_pt := Vector3i(cx - portal_span, cy + 1, tz)
		for tx in range(cx - portal_span, cx + portal_span + 1):
			var u := float(tx - cx) / float(portal_span)
			var ay := cy + int(round(pow(maxf(0.0, 1.0 - u * u), 0.72) * float(portal_h)))
			var cur_pt := Vector3i(tx, ay, tz)
			if absf(u) > 0.82:
				for yy in range(cy + 1, ay + 1):
					c.set_role(tx, yy, tz, "hide_dark", "hide_tanned")
			else:
				c.draw_line3d(prev_pt, cur_pt, "hide_tanned", 0, "hide_tanned")
				c.set_role(tx, ay + 1, tz, "hide_dark", "hide_tanned")
			prev_pt = cur_pt

	# Red-ochre clan chevron painted on front portal crest
	c.fill_box(cx - 2, cy + portal_h + 1, portal_z1, cx + 2, cy + portal_h + 3, portal_z1 + 1, "pigment_ochre", "accent")
	c.set_role(cx, cy + portal_h + 2, portal_z1 + 1, "pigment_chalk", "bone_ivory")

	# Guarantee unobstructed RigActor walking corridor strictly underneath the portal rib curve
	c.clear_box(cx - 6, cy + 1, cz + 8, cx + 6, cy + 28, portal_z1 + 6)

	# 5. Exterior smoked-meat & mammoth-hide A-frame drying rack on +X side
	if with_rack:
		var rx0 := cx + int(round(rx)) + 10
		var rz0 := cz - 8
		var rack_len := 18
		for end_z: int in [rz0, rz0 + rack_len]:
			c.draw_line3d(Vector3i(rx0 - 4, cy, end_z), Vector3i(rx0, cy + 16, end_z), "birch_bark", 0, "wood_primary")
			c.draw_line3d(Vector3i(rx0 + 4, cy, end_z), Vector3i(rx0, cy + 16, end_z), "birch_bark", 0, "wood_primary")
			c.set_role(rx0, cy + 15, end_z, "lashing", "lashing")
		c.draw_line3d(Vector3i(rx0, cy + 15, rz0), Vector3i(rx0, cy + 15, rz0 + rack_len), "wood_primary", 0, "wood_primary")
		c.draw_line3d(Vector3i(rx0, cy + 9, rz0), Vector3i(rx0, cy + 9, rz0 + rack_len), "wood_dark", 0, "wood_primary")
		for kz in range(rz0 + 2, rz0 + 8):
			var slen := 5 if (kz & 1) == 0 else 6
			for ky in range(slen):
				c.set_role(rx0, cy + 14 - ky, kz, "jerky_meat", "accent")
		for hz in range(rz0 + 9, rz0 + rack_len - 1):
			for hy in range(cy + 6, cy + 15):
				c.set_role(rx0, hy, hz, "lashing" if (hy == cy + 14) else "hide_tanned", "hide_tanned")

	c.set_anchor("door", Vector3i(cx, cy + 1, portal_z1))
	c.set_anchor("interior", Vector3i(cx, cy + 1, cz + 12))
	c.set_anchor("walk_start", Vector3i(cx, cy + 1, mini(c.lot_size.z - 6, portal_z1 + 12)))
	c.set_anchor("walk_target", Vector3i(cx, cy + 1, cz + 10))

	return {
		"ok": true,
		"lodge_center": Vector3i(cx, cy, cz),
		"ribs_built": ribs_built,
		"bone_voxels": c.count_role_voxels("bone_ivory"),
		"hide_voxels": c.count_role_voxels("hide_tanned") + c.count_role_voxels("hide_dark"),
	}


# ===================================================================== OP 5: pit_dwelling_shell (Building Type 2: pit_dwelling)

static func op_pit_dwelling_shell(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var cx := int(p.get("cx", 48))
	var gy := c.ground_y
	var cz := int(p.get("cz", 42))
	var radius := float(p.get("radius", 24.0))
	var pit_depth := clampi(int(p.get("pit_depth", 6)), 2, gy - 2)
	var roof_h := int(p.get("roof_h", 44))
	var floor_y := gy - pit_depth  # e.g. 10 - 6 = 4 (still 4 solid earth layers 0..3 beneath!)

	var ri := int(ceil(radius + 3.0))

	# 1. Excavate sunken circular winter pit & line perimeter retaining wall with Masonry.rubble + Masonry.flint
	for dz in range(-ri, ri + 1):
		for dx in range(-ri, ri + 1):
			var d := sqrt(float(dx * dx + dz * dz))
			if d <= radius - 2.0:
				# Excavate interior cavity cleanly down to floor_y + 1
				c.clear_box(cx + dx, floor_y + 1, cz + dz, cx + dx, gy + 4, cz + dz)
				c.set_role(cx + dx, floor_y, cz + dz, "soil", "ground")
				# Warm fur sleeping bench around rear half (clear of hearth and step corridor)
				if d >= radius - 8.5 and d <= radius - 3.2 and dz < -4:
					c.set_role(cx + dx, floor_y + 1, cz + dz, "fur_pelt", "hide_dark")
			elif d <= radius + 1.5:
				# Dug-in drystone & knapped-flint retaining wall rising from floor_y to gy + 8
				for yy in range(floor_y, gy + 9):
					if yy <= gy + 2:
						c.set_masonry(cx + dx, yy, cz + dz, &"rubble", &"stone_primary")
					else:
						c.set_masonry(cx + dx, yy, cz + dz, &"flint", &"flint")
			elif d <= radius + 4.0:
				# Earthen sod berm banked cleanly against outside of retaining wall
				var berm_h := int(round((radius + 4.0 - d) * 2.2))
				for yy in range(gy, gy + berm_h + 1):
					var role := "ground" if yy == gy + berm_h else "soil"
					c.set_role(cx + dx, yy, cz + dz, role, "soil")

	# 2. Conical turf, timber & hide dome roof springing from retaining wall (y = gy + 6 .. floor_y + roof_h)
	var roof_y0 := gy + 6
	var roof_y1 := mini(c.lot_size.y - 3, floor_y + roof_h)
	var roof_span := maxi(1, roof_y1 - roof_y0)
	for yy in range(roof_y0, roof_y1 + 1):
		var t := float(yy - roof_y0) / float(roof_span)
		var r_out := (radius + 2.5) * (1.0 - t * 0.78)
		var r_in := maxf(4.0, r_out - 2.5)
		var sr := int(ceil(r_out + 1.0))
		for dz in range(-sr, sr + 1):
			for dx in range(-sr, sr + 1):
				var d := sqrt(float(dx * dx + dz * dz))
				if d < r_in or d > r_out:
					continue
				# Leave front entrance tunnel cutout on +Z face (abs(dx) <= 9, dz > 0, yy <= gy + 32)
				if dz > 0 and yy <= gy + 32 and absf(float(dx)) <= 9.0:
					continue
				var role := "ground" if (t < 0.55 and d >= r_out - 1.3) else ("hide_tanned" if d >= r_out - 1.5 else "wood_primary")
				if yy >= roof_y1 - 2:
					role = "hearth_stone"  # stone smoke-hole ring collar
				c.set_role(cx + dx, yy, cz + dz, role, "ground")

	# 3. Structural curved mammoth-rib roof rafters (via `rib_arch` op!) spanning East-West across the pit rim
	var reg: ThemeOpRegistry = ctx.get("registry", null)
	for zoff: int in [-8, 6]:
		var span_scale := sqrt(maxf(0.4, 1.0 - pow(float(zoff) / (radius + 1.0), 2.0)))
		var r_ctx := ctx.duplicate(false)
		r_ctx["params"] = {
			"cx": cx,
			"cz": cz + zoff,
			"y_offset": 4,
			"half_span": int(round(radius * span_scale)),
			"height": roof_y1 - (gy + 4),
			"thickness": 1,
			"axis": "x",
			"rib_role": "bone_ivory",
			"lash_role": "lashing",
			"with_foot_stones": false,
		}
		if reg != null and reg.has_op(&"rib_arch"):
			reg.execute_op(&"rib_arch", r_ctx)
		else:
			op_rib_arch(r_ctx)

	# Clear central smoke hole at apex (so roof ribs form an authentic ringed smokehole)
	c.clear_cylinder(cx, roof_y1 - 3, roof_y1 + 2, cz, 3.6)

	# 4. Walkable stepped earthen entry trench & rib-arch porch tunnel on +Z face!
	# 3 wide gentle steps descending 2 voxels per step (riser = 2 <= MAX_STEP=4, going = 6 vox):
	#   exterior ground: z >= cz + 30 at y = gy (10)
	#   step 1: z in [cz+24 .. cz+29] at y = gy - 2 (8)
	#   step 2: z in [cz+18 .. cz+23] at y = gy - 4 (6)
	#   pit floor: z <= cz + 17 at y = floor_y (4)
	var tunnel_half_w := 9
	var tunnel_z0 := cz + 16
	var tunnel_z1 := cz + 32
	# Side cheek walls along entry ramp using Masonry.flint
	for tz in range(tunnel_z0, tunnel_z1 + 1):
		for side: int in [-1, 1]:
			var wx := cx + side * (tunnel_half_w + 1)
			for yy in range(floor_y, gy + 18):
				c.set_masonry(wx, yy, tz, &"flint", &"flint")
				c.set_masonry(wx + side, yy, tz, &"rubble", &"stone_primary")
	# Carve clean 18-wide, 34-tall walkthrough corridor from pit floor up through entry steps
	for tz in range(tunnel_z0 - 4, tunnel_z1 + 6):
		var step_floor := floor_y
		if tz >= cz + 30:
			step_floor = gy
		elif tz >= cz + 24:
			step_floor = gy - 2
		elif tz >= cz + 18:
			step_floor = gy - 4
		for tx in range(cx - tunnel_half_w, cx + tunnel_half_w + 1):
			# Solid stepped floor beneath walking surface
			for fy in range(0, step_floor + 1):
				var frole := "wood_primary" if (fy == step_floor and tz >= cz + 18 and tz < cz + 30) else "soil"
				c.set_role(tx, fy, tz, frole, "soil")
			# Clear 34 voxels of headroom above the local step floor!
			c.clear_box(tx, step_floor + 1, tz, tx, mini(c.lot_size.y - 2, step_floor + 34), tz)

	# Mammoth-rib porch entry arches framing the stepped entrance tunnel (`rib_arch` op!)
	for pz: int in [cz + 22, cz + 31]:
		var a_ctx := ctx.duplicate(false)
		a_ctx["params"] = {
			"cx": cx,
			"cz": pz,
			"y_offset": 0,
			"half_span": tunnel_half_w + 2,
			"height": 36,
			"thickness": 1,
			"axis": "x",
			"rib_role": "bone_ivory",
			"lash_role": "lashing",
			"with_foot_stones": true,
		}
		if reg != null and reg.has_op(&"rib_arch"):
			reg.execute_op(&"rib_arch", a_ctx)
		else:
			op_rib_arch(a_ctx)

	# Hide canopy bridging the porch arches overhead (high above head clearance)
	for tz in range(cz + 22, cz + 32):
		for tx in range(cx - tunnel_half_w - 2, cx + tunnel_half_w + 3):
			var u := float(tx - cx) / float(tunnel_half_w + 2)
			var ay := gy + int(round(pow(maxf(0.0, 1.0 - u * u), 0.72) * 36.0))
			c.set_role(tx, ay, tz, "hide_tanned", "hide_tanned")
			c.set_role(tx, mini(c.lot_size.y - 1, ay + 1), tz, "hide_dark", "hide_tanned")

	c.set_anchor("door", Vector3i(cx, gy + 1, cz + 31))
	c.set_anchor("interior", Vector3i(cx, floor_y + 1, cz + 10))
	c.set_anchor("walk_start", Vector3i(cx, gy + 1, mini(c.lot_size.z - 6, cz + 42)))
	c.set_anchor("walk_target", Vector3i(cx, floor_y + 1, cz + 10))

	return {
		"ok": true,
		"pit_center": Vector3i(cx, floor_y, cz),
		"pit_depth": pit_depth,
		"floor_y": floor_y,
		"flint_voxels": c.count_role_voxels("flint"),
	}


# ===================================================================== OP 6: totem_ring (Building Type 3: totem_hearth_ring)

static func op_totem_ring(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var cx := int(p.get("cx", 52))
	var cy := c.ground_y
	var cz := int(p.get("cz", 48))
	var radius := float(p.get("radius", 33.0))
	var pillar_h := int(p.get("pillar_height", 34))
	var seed_val := int(ctx.get("seed", 1))

	# 1. Flagged ceremonial stone ring & compacted inner plaza floor
	var ri := int(ceil(radius + 4.0))
	for dz in range(-ri, ri + 1):
		for dx in range(-ri, ri + 1):
			var d := sqrt(float(dx * dx + dz * dz))
			var h := RealmRng.draw_u64(seed_val, 7, RealmRng.STREAM_CNT_BUILDING_PLAN, (cx + dx) * 73856093 ^ (cz + dz) * 83492791, 0) & 0x7fffffff
			if d >= radius - 4.0 and d <= radius + 3.5:
				c.set_role(cx + dx, cy, cz + dz, "stone_primary" if ((h % 3) != 0) else "soil", "stone_primary")
			elif d < radius - 4.0 and d > 8.0:
				c.set_role(cx + dx, cy, cz + dz, "soil" if ((h % 7) != 0) else "stone_dark", "soil")

	# 2. Three Cardinal Megalithic Standing-Stone Trilithons (North -Z, West -X, East +X)
	var trilithons: Array[Dictionary] = [
		{"ang": -PI * 0.5, "tangent": Vector3(1.0, 0.0, 0.0)},
		{"ang": PI, "tangent": Vector3(0.0, 0.0, 1.0)},
		{"ang": 0.0, "tangent": Vector3(0.0, 0.0, 1.0)},
	]
	var standing_stones := 0
	for tri: Dictionary in trilithons:
		var ang := float(tri["ang"])
		var tang: Vector3 = tri["tangent"]
		var mid_x := float(cx) + cos(ang) * radius
		var mid_z := float(cz) + sin(ang) * radius
		var span := 7.5
		var p1 := Vector3i(int(round(mid_x - tang.x * span)), cy + 1, int(round(mid_z - tang.z * span)))
		var p2 := Vector3i(int(round(mid_x + tang.x * span)), cy + 1, int(round(mid_z + tang.z * span)))
		_build_standing_stone(c, p1, pillar_h, seed_val + standing_stones * 17)
		_build_standing_stone(c, p2, pillar_h, seed_val + standing_stones * 17 + 7)
		standing_stones += 2
		# Massive stone lintel spanning cleanly atop both monoliths
		var l1 := Vector3i(p1.x - int(round(tang.x * 3.0)), cy + 1 + pillar_h, p1.z - int(round(tang.z * 3.0)))
		var l2 := Vector3i(p2.x + int(round(tang.x * 3.0)), cy + 1 + pillar_h, p2.z + int(round(tang.z * 3.0)))
		for ly in range(5):
			c.draw_line3d(
				Vector3i(l1.x, l1.y + ly, l1.z),
				Vector3i(l2.x, l2.y + ly, l2.z),
				"stone_primary" if ly < 4 else "moss",
				2,
				"stone_primary"
			)
		var lmx := (p1.x + p2.x) / 2
		var lmz := (p1.z + p2.z) / 2
		c.fill_box(lmx - 2, cy + 2 + pillar_h, lmz - 2, lmx + 2, cy + 4 + pillar_h, lmz + 2, "pigment_ochre", "accent")

	# 3. South (+Z) Ceremonial Mammoth-Rib Portal Archway (via `rib_arch` op!) flanked by carved totems
	var gate_z := cz + int(round(radius))
	var reg: ThemeOpRegistry = ctx.get("registry", null)
	var gate_ctx := ctx.duplicate(false)
	gate_ctx["params"] = {
		"cx": cx,
		"cz": gate_z,
		"y_offset": 0,
		"half_span": 12,
		"height": 42,
		"thickness": 2,
		"axis": "x",
		"rib_role": "bone_ivory",
		"lash_role": "lashing",
		"with_foot_stones": true,
	}
	if reg != null and reg.has_op(&"rib_arch"):
		reg.execute_op(&"rib_arch", gate_ctx)
	else:
		op_rib_arch(gate_ctx)

	for side: int in [-1, 1]:
		_build_carved_totem_post(c, Vector3i(cx + side * 14, cy + 1, gate_z), pillar_h - 2, true, seed_val + side * 31)

	# 4. Four Diagonal Carved Ochre/Chalk/Charcoal Clan Totem Posts (NE, NW, SE, SW)
	var diag_angles: Array[float] = [PI * 0.25, PI * 0.75, -PI * 0.25, -PI * 0.75]
	var totems_built := 0
	for da: float in diag_angles:
		var tx := cx + int(round(cos(da) * radius))
		var tz := cz + int(round(sin(da) * radius))
		_build_carved_totem_post(c, Vector3i(tx, cy + 1, tz), pillar_h + 4, false, seed_val + totems_built * 53)
		totems_built += 1

	# 5. Inner Communal Log Benches (on N, W, E, NW, NE — keeping South +Z walkway wide open!)
	var bench_angles: Array[float] = [-PI * 0.5, PI, 0.0, -PI * 0.25, -PI * 0.75]
	for ba: float in bench_angles:
		var bx := float(cx) + cos(ba) * 18.0
		var bz := float(cz) + sin(ba) * 18.0
		var tang_x := -sin(ba)
		var tang_z := cos(ba)
		var b1 := Vector3i(int(round(bx - tang_x * 5.0)), cy + 2, int(round(bz - tang_z * 5.0)))
		var b2 := Vector3i(int(round(bx + tang_x * 5.0)), cy + 2, int(round(bz + tang_z * 5.0)))
		c.draw_line3d(b1, b2, "wood_dark", 1, "wood_primary")
		c.fill_box(b1.x, cy + 1, b1.z, b1.x, cy + 2, b1.z, "stone_dark", "stone_primary")
		c.fill_box(b2.x, cy + 1, b2.z, b2.x, cy + 2, b2.z, "stone_dark", "stone_primary")

	# 6. Shaman's Bone-Drum Ritual Stand (NE inside circle)
	var dx0 := cx + 11
	var dz0 := cz - 11
	c.fill_box(dx0 - 2, cy + 1, dz0 - 2, dx0 + 2, cy + 6, dz0 + 2, "wood_primary", "wood_primary")
	c.fill_box(dx0 - 2, cy + 7, dz0 - 2, dx0 + 2, cy + 7, dz0 + 2, "hide_tanned", "hide_tanned")
	c.fill_box(dx0 - 1, cy + 7, dz0 - 1, dx0 + 1, cy + 7, dz0 + 1, "pigment_ochre", "accent")
	c.fill_box(dx0 + 3, cy + 1, dz0, dx0 + 3, cy + 5, dz0, "bone_ivory", "bone_ivory")

	c.set_anchor("door", Vector3i(cx, cy + 1, gate_z))
	c.set_anchor("interior", Vector3i(cx, cy + 1, cz + 16))
	c.set_anchor("walk_start", Vector3i(cx, cy + 1, mini(c.lot_size.z - 6, gate_z + 12)))
	c.set_anchor("walk_target", Vector3i(cx, cy + 1, cz + 14))

	return {
		"ok": true,
		"ring_center": Vector3i(cx, cy, cz),
		"standing_stones": standing_stones,
		"totem_posts": totems_built + 2,
	}


static func _build_standing_stone(c: ThemeOpRegistry.VoxelCanvas, base: Vector3i, h: int, seed_val: int) -> void:
	for y in range(h):
		var rx := 3 if y < h - 8 else 2
		var rz := 3 if y < h - 4 else 2
		for dz in range(-rz, rz + 1):
			for dx in range(-rx, rx + 1):
				if abs(dx) == rx and abs(dz) == rz:
					var hh := RealmRng.draw_u64(seed_val, 9, RealmRng.STREAM_CNT_BUILDING_PLAN, (base.x + dx) * 73856093 ^ (base.y + y) * 19349663 ^ (base.z + dz) * 83492791, 0) % 3
					if hh == 0:
						continue
				if y >= 3 and y < h - 2 and (y % 5) != 0:
					c.set_masonry(base.x + dx, base.y + y, base.z + dz, &"rubble", &"stone_primary")
				else:
					var role := "stone_dark" if (y < 3 or (y % 5) == 0) else ("moss" if y == h - 1 else "stone_primary")
					c.set_role(base.x + dx, base.y + y, base.z + dz, role, "stone_primary")


static func _build_carved_totem_post(c: ThemeOpRegistry.VoxelCanvas, base: Vector3i, h: int, is_gate: bool, seed_val: int) -> void:
	for y in range(h):
		var r := 2 if y < 5 else 2
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if abs(dx) == 2 and abs(dz) == 2:
					continue
				var role := "wood_primary"
				if y == 8 or y == 17 or y == h - 6:
					role = "pigment_ochre"
				elif y == 10 or y == 19:
					role = "pigment_chalk"
				elif y == 13 or y == 22:
					role = "pigment_charcoal"
				else:
					var hh := RealmRng.draw_u64(seed_val, 11, RealmRng.STREAM_CNT_BUILDING_PLAN, (base.x + dx) * 73856093 ^ (base.y + y) * 19349663 ^ (base.z + dz) * 83492791, 0) & 3
					if hh == 0:
						role = "wood_dark"
				c.set_role(base.x + dx, base.y + y, base.z + dz, role, "wood_primary")
	# Grounded antler/skull crest & cross-wings (strictly 6-connected to totem shaft!)
	if not is_gate:
		c.fill_box(base.x - 5, base.y + h - 8, base.z - 1, base.x + 5, base.y + h - 6, base.z + 1, "wood_dark", "wood_primary")
		c.fill_box(base.x - 5, base.y + h - 5, base.z, base.x - 4, base.y + h - 4, base.z, "bone_ivory", "bone_ivory")
		c.fill_box(base.x + 4, base.y + h - 5, base.z, base.x + 5, base.y + h - 4, base.z, "bone_ivory", "bone_ivory")
		c.fill_box(base.x - 2, base.y + h, base.z - 1, base.x + 2, base.y + h + 3, base.z + 1, "bone_ivory", "bone_ivory")
		c.draw_line3d(Vector3i(base.x - 2, base.y + h + 2, base.z), Vector3i(base.x - 5, base.y + h + 5, base.z), "bone_ivory", 0, "bone_ivory")
		c.draw_line3d(Vector3i(base.x + 2, base.y + h + 2, base.z), Vector3i(base.x + 5, base.y + h + 5, base.z), "bone_ivory", 0, "bone_ivory")
		c.set_role(base.x, base.y + h + 1, base.z + 1, "pigment_ochre", "accent")


# ===================================================================== OP 7: cave_paint (colour on what stands)

const _HAND: Array[String] = [".x.x.", "xx.xx", "xxxxx", ".xxxx", ".xxx.", "..x.."]
const _BEAST: Array[String] = ["....xxxx....x", "..xxxxxxxxx.x", ".xxxxxxxxxxxx", "xxxxxxxxxxx.x", ".xxxxxxxxx...", ".x.x...x.x...", ".x.x...x.x..."]


## params: "hands": [[x, y, role], ...] (each hand's lower left corner in the lot), "beast": [x, y, role] (optional).
## Paints toward +z: each mark takes the colour of the front-most solid voxel behind it; over open air there is no mark.
static func op_cave_paint(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var painted := 0
	for h: Array in p.get("hands", []):
		painted += _paint(c, _HAND, int(h[0]), int(h[1]), String(h[2]))
	var beast: Array = p.get("beast", [])
	if beast.size() == 3:
		painted += _paint(c, _BEAST, int(beast[0]), int(beast[1]), String(beast[2]))
	return {"ok": painted > 0, "error": "" if painted > 0 else "nothing to paint on", "painted": painted}


static func _paint(c: ThemeOpRegistry.VoxelCanvas, shape: Array[String], x0: int, y0: int, role: String) -> int:
	var n := 0
	for row in shape.size():
		for col in shape[row].length():
			if shape[row][col] != "x":
				continue
			var x := x0 + col
			var y := c.ground_y + y0 + shape.size() - 1 - row
			for z in range(c.lot_size.z - 1, -1, -1):
				if c.in_canonical_lot(x, y, z) and c._cells.has(c.local_to_world(x, y, z)):
					c.set_role(x, y, z, role, "accent")
					n += 1
					break
	return n

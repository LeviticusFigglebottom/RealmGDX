class_name SteampunkOps
extends RefCounted
## Post-M14 Steampunk Theme Pack #3 Voxel Operations Module (`game/themes/steampunk/`).
## Registers 6 reusable, 6-connected, asymmetric Victorian-industrial architectural ops
## plus 3 walkable multi-room steampunk building shells directly into `ThemeOpRegistry`
## with ZERO edits to core `Masonry`, `VoxelPalette`, `VoxelVolume`, or `ThemePlannerCore`:
##
##   6 Reusable Asymmetric Ops:
##     1. `riveted_boiler`      — Riveted iron/brass steam boiler, glowing firebox, pressure gauge & coal chute
##     2. `pressure_pipe_run`   — L-routed copper steam conduit, brass flanges, stanchions & crimson valve wheel
##     3. `brass_flywheel`      — Spoked brass flywheel on cast-iron A-frames with offset copper drive piston
##     4. `copper_vent_stack`   — Tapered brick/iron smokestack, copper hoops, side flue & directional exhaust cowl
##     5. `clockwork_orrery`    — Brass armillary & toothed cog pedestal with offset orbital globes & lamp core
##     6. `gaslamp_post`        — Fluted cast-iron streetlamp, cantilevered scrolled bracket & glowing gas mantle
##
##   3 Multi-Room Walkable Building Shells:
##     7. `boiler_tenement_shell`       — Red-brick & riveted-iron worker tenement with mansard slate roof & dormers
##     8. `clockwork_foundry_shell`     — Cathedral-arch industrial engine hall with clerestory skylight & gear gable
##     9. `airship_mooring_mast_shell`  — Octagonal terminal, ballast tanks, lattice iron-brass spire & boarding gantry
##
## Every op guarantees: 0 floating voxels (100% 6-connected), 0 lot overflow, 4-way facing
## rotation asymmetry (`rot_diff == 4`), palette < 255, and real `RigActor` walkability (`0` falls).

const PACK_ID := "steampunk"
const _Self := preload("res://themes/steampunk/steampunk_ops.gd")

const REUSABLE_OPS := [
	"riveted_boiler",
	"pressure_pipe_run",
	"brass_flywheel",
	"copper_vent_stack",
	"clockwork_orrery",
	"gaslamp_post",
]


static func register_into(registry: ThemeOpRegistry) -> Dictionary:
	var specs := [
		[&"riveted_boiler", "op_riveted_boiler", "Riveted cast-iron & brass steam boiler with glowing firebox grate, offset copper dome, pressure dial, and coal hopper."],
		[&"pressure_pipe_run", "op_pressure_pipe_run", "6-connected elevated copper steam conduit with brass flange collars, grounded stanchions, and crimson shutoff valve wheel."],
		[&"brass_flywheel", "op_brass_flywheel", "Spoked Victorian brass flywheel on cast-iron A-frame pedestals with asymmetric eccentric copper drive piston."],
		[&"copper_vent_stack", "op_copper_vent_stack", "Tapering brick-and-iron industrial vent stack banded in copper with cleanout hatch, side flue, and directional cowl."],
		[&"clockwork_orrery", "op_clockwork_orrery", "Octagonal brass astrolabe pedestal with interlocked cogs, armillary meridian ring, glowing core, and asymmetric orbital arms."],
		[&"gaslamp_post", "op_gaslamp_post", "Fluted cast-iron Victorian gaslamp post with regulator valve box, scrolled cantilevered arm, and glowing gaslight cowl."],
		[&"boiler_tenement_shell", "op_boiler_tenement_shell", "Multi-room red-brick and iron-riveted worker tenement with mansard slate roof, copper dormers, and 16x32 portal."],
		[&"clockwork_foundry_shell", "op_clockwork_foundry_shell", "Multi-room cathedral-arch industrial workshop with ribbed vault, clerestory monitor, gear rose-gable, and 18x34 portal."],
		[&"airship_mooring_mast_shell", "op_airship_mooring_mast_shell", "Multi-room customs terminal, pressurized ballast tanks, battered iron-brass lattice spire, boarding gantry, and signal beacons."],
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


# ===================================================================== OP 1: riveted_boiler

static func op_riveted_boiler(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var cx := int(p.get("cx", c.lot_size.x / 2))
	var by := c.ground_y + int(p.get("y_offset", 0))
	var cz := int(p.get("cz", c.lot_size.z / 2))
	var length := clampi(int(p.get("length", 14)), 10, 22)
	var radius := clampi(int(p.get("radius", 4)), 3, 6)
	var half_len := length / 2
	var cy := by + 4 + radius

	# 1. Brick firebox plinth & twin iron cradle saddles seated directly onto ground_y
	c.fill_box(cx - half_len - 1, by, cz - radius - 1, cx + half_len + 1, by + 1, cz + radius + 1, "stone_dark", "stone_primary")
	c.fill_box(cx - half_len, by + 1, cz - radius, cx + half_len, by + 2, cz + radius, "brick", "stone_primary")
	for sx: int in [cx - half_len + 2, cx + half_len - 2]:
		c.fill_box(sx - 1, by + 1, cz - radius, sx + 1, by + 5, cz + radius, "iron_cast", "stone_dark")

	# Glowing ember firebox grate nestled under boiler belly (visible on +Z side!)
	c.fill_box(cx - half_len + 3, by + 2, cz - 1, cx + half_len - 3, by + 3, cz + radius, "ember", "accent")
	for gx in range(cx - half_len + 3, cx + half_len - 2, 2):
		c.set_role(gx, by + 3, cz + radius, "iron_cast", "stone_dark")

	# 2. Horizontal riveted iron pressure drum along X
	var r2 := float(radius) * float(radius) + 0.35
	for x in range(cx - half_len, cx + half_len + 1):
		var is_band := (x == cx - half_len) or (x == cx) or (x == cx + half_len)
		for dy in range(-radius, radius + 1):
			for dz in range(-radius, radius + 1):
				if float(dy * dy + dz * dz) <= r2:
					var role := "brass_polished" if is_band else ("iron_plate" if ((x + dy + dz) & 3) == 0 else "iron_cast")
					c.set_role(x, cy + dy, cz + dz, role, "iron_cast")

	# 3. +X End-Cap: Brass Pressure Gauge Dial + Crimson Needle (asymmetry #1)
	var gx_face := cx + half_len + 1
	for dy in range(-2, 3):
		for dz in range(-2, 3):
			if dy * dy + dz * dz <= 5:
				var grole := "brass_polished" if (dy * dy + dz * dz >= 3) else "wall_infill"
				c.set_role(gx_face, cy + dy, cz + dz, grole, "brass_polished")
	c.set_role(gx_face, cy, cz, "iron_cast", "stone_dark")
	c.set_role(gx_face, cy + 1, cz + 1, "accent", "accent")

	# 4. -X, +Z Corner: Grounded Anthracite Coal-Coke Stoking Hopper Chute (asymmetry #2)
	var hx := cx - half_len - 2
	c.fill_box(hx - 1, by + 1, cz - 1, cx - half_len, by + 5, cz + radius + 1, "iron_cast", "stone_dark")
	c.fill_box(hx, by + 5, cz, cx - half_len - 1, by + 6, cz + radius, "coal_coke", "soot")
	c.fill_box(hx - 1, by + 2, cz + radius, hx, by + 4, cz + radius + 1, "brass_aged", "iron_cast")

	# 5. Offset Top Copper Steam Dome & Relief Valve Lever on -X side (asymmetry #3)
	var dome_x := cx - maxi(2, half_len / 2)
	var dome_top := mini(c.lot_size.y - 3, cy + radius + 5)
	c.fill_cylinder(dome_x, cy + radius - 1, dome_top - 1, cz, 2.2, "copper_pipe", "brass_aged")
	c.fill_cylinder(dome_x, dome_top, dome_top, cz, 1.4, "brass_polished", "brass_aged")
	# Brass relief lever arm extending toward +Z (strictly 6-connected!)
	c.fill_box(dome_x, dome_top, cz, dome_x, dome_top, cz + 3, "brass_polished", "brass_aged")
	c.set_role(dome_x, mini(c.lot_size.y - 2, dome_top + 1), cz + 3, "accent", "accent")

	# 6. Rear Flue Pipe Collar rising on +X, -Z side
	var flue_x := cx + maxi(2, half_len / 2)
	c.fill_box(flue_x - 1, cy + radius - 1, cz - 2, flue_x + 1, mini(c.lot_size.y - 2, cy + radius + 4), cz, "iron_cast", "stone_dark")
	c.fill_box(flue_x - 1, mini(c.lot_size.y - 2, cy + radius + 3), cz - 2, flue_x + 1, mini(c.lot_size.y - 2, cy + radius + 3), cz, "copper_pipe", "brass_aged")

	c.set_anchor("boiler", Vector3i(cx, by + 1, cz))
	if not c.anchors.has("hearth"):
		c.set_anchor("hearth", Vector3i(cx, by + 2, cz))
	c.add_light(Vector3(cx, by + 4, cz + radius + 2), &"FIRE", float(p.get("light_energy", 2.0)), float(p.get("light_range", 6.5)))
	return {
		"ok": true,
		"boiler_center": Vector3i(cx, cy, cz),
		"iron_voxels": c.count_role_voxels("iron_cast"),
		"brass_voxels": c.count_role_voxels("brass_polished"),
	}


# ===================================================================== OP 2: pressure_pipe_run

static func op_pressure_pipe_run(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var cx := c.lot_size.x / 2
	var cz := c.lot_size.z / 2
	var x0 := int(p.get("x0", cx - 10))
	var z0 := int(p.get("z0", cz - 6))
	var x1 := int(p.get("x1", cx + 10))
	var z1 := int(p.get("z1", z0))
	var z_branch := int(p.get("z_branch", z1 + 12))
	var gy := c.ground_y + int(p.get("y_offset", 0))
	var py := mini(c.lot_size.y - 6, gy + clampi(int(p.get("pipe_y_off", 14)), 6, 36))
	var pipe_role := String(p.get("pipe_role", "copper_pipe"))
	var flange_role := String(p.get("flange_role", "brass_polished"))

	# 1. Grounded cast-iron riser manifold plinth & vertical copper riser at (x0, gy..py, z0)
	c.fill_box(x0 - 2, gy, z0 - 2, x0 + 2, gy + 2, z0 + 2, "iron_cast", "stone_dark")
	for y in range(gy + 1, py + 2):
		var is_flange := ((y - gy) % 5) == 0
		var r := flange_role if is_flange else pipe_role
		c.fill_box(x0 - 1, y, z0 - 1, x0, y, z0, r, "copper_pipe")
		if is_flange:
			c.set_role(x0 + 1, y, z0, flange_role, "brass_aged")
			c.set_role(x0 - 1, y, z0 + 1, flange_role, "brass_aged")

	# 2. Horizontal copper steam main along X from (x0, py, z0) to (x1, py, z0)
	var ax := mini(x0, x1)
	var bx := maxi(x0, x1)
	for x in range(ax - 1, bx + 1):
		var is_flange := ((x - ax) % 5) == 0
		c.fill_box(x, py, z0 - 1, x, py + 1, z0, flange_role if is_flange else pipe_role, "copper_pipe")

	# Midpoint grounded cast-iron A-stanchion supporting the main pipe
	var mx := (ax + bx) / 2
	c.fill_box(mx - 1, gy, z0 - 2, mx + 1, gy + 1, z0 + 1, "stone_dark", "stone_primary")
	c.fill_box(mx, gy + 1, z0 - 1, mx, py, z0, "iron_cast", "stone_dark")
	c.fill_box(mx - 1, py - 1, z0 - 2, mx + 1, py + 1, z0 + 1, "iron_plate", "iron_cast")

	# Asymmetric crimson shutoff valve wheel projecting on +Z side of main pipe
	var vx := mx + (2 if (bx - ax) >= 6 else 0)
	c.fill_box(vx, py, z0 + 1, vx, py, z0 + 2, flange_role, "brass_aged")
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var d2 := dx * dx + dy * dy
			if d2 >= 3 and d2 <= 5:
				c.set_role(vx + dx, py + dy, z0 + 2, "accent", "accent")
			elif d2 <= 1:
				c.set_role(vx + dx, py + dy, z0 + 2, flange_role, "brass_aged")

	# 3. 90-degree brass elbow at (x1, py, z0) turning along Z to (x1, py, z_branch)
	c.fill_box(x1 - 2, py - 1, z0 - 2, x1 + 1, py + 2, z0 + 1, flange_role, "brass_aged")
	var az := mini(z0, z_branch)
	var bz := maxi(z0, z_branch)
	for z in range(az, bz + 1):
		var is_flange := ((z - az) % 5) == 0
		c.fill_box(x1 - 1, py, z, x1, py + 1, z, flange_role if is_flange else pipe_role, "copper_pipe")

	# 4. Vertical copper downcomer at (x1, gy..py, z_branch) into grounded brass pressure-trap box
	for y in range(gy + 1, py + 2):
		var is_flange := ((y - gy) % 5) == 0
		c.fill_box(x1 - 1, y, z_branch - 1, x1, y, z_branch, flange_role if is_flange else pipe_role, "copper_pipe")
	c.fill_box(x1 - 2, gy, z_branch - 2, x1 + 2, gy + 3, z_branch + 2, "iron_cast", "stone_dark")
	# Asymmetric brass manifold pressure dial protruding on +X face of trap box
	c.fill_box(x1 + 2, gy + 2, z_branch - 1, x1 + 3, gy + 4, z_branch + 1, flange_role, "brass_aged")
	c.set_role(x1 + 3, gy + 3, z_branch, "wall_infill", "wall_infill")

	return {
		"ok": true,
		"pipe_y": py,
		"copper_voxels": c.count_role_voxels("copper_pipe"),
	}


# ===================================================================== OP 3: brass_flywheel

static func op_brass_flywheel(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var cx := int(p.get("cx", c.lot_size.x / 2))
	var cz := int(p.get("cz", c.lot_size.z / 2))
	var gy := c.ground_y + int(p.get("y_offset", 0))
	var radius := clampi(int(p.get("radius", 8)), 6, 12)
	var hub_y := gy + maxi(radius + 4, int(p.get("hub_y_off", radius + 5)))

	# 1. Heavy stone & cast-iron engine bedplate grounded on y = gy
	var bed_x0 := cx - radius - 2
	var bed_x1 := cx + radius + 5
	c.fill_box(bed_x0, gy, cz - 4, bed_x1, gy + 1, cz + 4, "stone_dark", "stone_primary")
	c.fill_box(bed_x0 + 1, gy + 1, cz - 3, bed_x1 - 1, gy + 2, cz + 3, "iron_cast", "stone_dark")

	# 2. Twin cast-iron A-frame pillow-block stanchions on front (+Z) and rear (-Z)
	for side_z: int in [-2, 2]:
		var pz := cz + side_z
		c.draw_line3d(Vector3i(cx - 5, gy + 2, pz), Vector3i(cx, hub_y, pz), "iron_cast", 1, "iron_cast")
		c.draw_line3d(Vector3i(cx + 5, gy + 2, pz), Vector3i(cx, hub_y, pz), "iron_cast", 1, "iron_cast")
		c.fill_box(cx - 2, hub_y - 1, pz - 1, cx + 2, hub_y + 2, pz + 1, "brass_aged", "brass_polished")

	# Central steel drive axle spanning Z
	c.fill_box(cx - 1, hub_y - 1, cz - 3, cx + 1, hub_y + 1, cz + 3, "iron_plate", "iron_cast")
	c.fill_box(cx - 2, hub_y - 2, cz - 1, cx + 2, hub_y + 2, cz + 1, "brass_polished", "brass_aged")

	# 3. Solid 6-connected Victorian spoked brass flywheel rim in the XY plane
	var r_out := float(radius) + 0.45
	var r_in := float(radius) - 1.95
	for dy in range(-radius - 1, radius + 2):
		for dx in range(-radius - 1, radius + 2):
			var d := sqrt(float(dx * dx + dy * dy))
			if d >= r_in and d <= r_out:
				var is_outer := d >= float(radius) - 0.85
				var role := "brass_polished" if is_outer else "brass_aged"
				for dz in range(-1, 2):
					if dz == 0 or is_outer:
						c.set_role(cx + dx, hub_y + dy, cz + dz, role, "brass_polished")

	# 6 radial 6-connected spokes connecting hub cleanly into rim
	for si in range(6):
		var ang := float(si) * TAU / 6.0
		var rx := cx + int(round(cos(ang) * float(radius - 1)))
		var ry := hub_y + int(round(sin(ang) * float(radius - 1)))
		c.draw_line3d(Vector3i(cx, hub_y, cz), Vector3i(rx, ry, cz), "brass_polished", 0, "brass_polished")
		c.draw_line3d(Vector3i(cx, hub_y, cz - 1), Vector3i(rx, ry, cz - 1), "brass_aged", 0, "brass_aged")

	# 4. Asymmetric horizontal copper steam-piston drive cylinder & eccentric crank arm (+X, +Z side!)
	var px0 := cx + radius + 1
	var px1 := cx + radius + 5
	var py := gy + 5
	c.fill_box(px0, gy + 2, cz, px1, py - 1, cz + 3, "iron_cast", "stone_dark")
	c.fill_box(px0, py, cz + 1, px1, py + 3, cz + 3, "copper_pipe", "brass_aged")
	c.fill_box(px0, py, cz + 1, px0, py + 3, cz + 3, "brass_polished", "brass_aged")
	c.fill_box(px1, py, cz + 1, px1, py + 3, cz + 3, "brass_polished", "brass_aged")
	# Eccentric crank pin on front wheel face + 6-connected connecting rod
	var crank_pt := Vector3i(cx + radius / 2, hub_y + 2, cz + 2)
	c.fill_box(crank_pt.x, crank_pt.y, cz + 1, crank_pt.x, crank_pt.y, cz + 2, "accent", "brass_polished")
	c.draw_line3d(Vector3i(px0, py + 2, cz + 2), crank_pt, "iron_plate", 0, "iron_cast")

	return {
		"ok": true,
		"hub": Vector3i(cx, hub_y, cz),
		"radius": radius,
		"brass_voxels": c.count_role_voxels("brass_polished") + c.count_role_voxels("brass_aged"),
	}


# ===================================================================== OP 4: copper_vent_stack

static func op_copper_vent_stack(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var cx := int(p.get("cx", c.lot_size.x / 2))
	var cz := int(p.get("cz", c.lot_size.z / 2))
	var gy := c.ground_y + int(p.get("y_offset", 0))
	var base_r := clampi(int(p.get("base_r", 4)), 3, 6)
	var height := clampi(int(p.get("height", 46)), 20, c.lot_size.y - gy - 4)
	var top_y := mini(c.lot_size.y - 3, gy + height)

	# 1. Square granite & iron base pedestal grounded on y = gy
	for y in range(gy, gy + 9):
		var br := base_r + (1 if y <= gy + 2 else 0)
		for dz in range(-br, br + 1):
			for dx in range(-br, br + 1):
				if y <= gy + 2:
					c.set_masonry(cx + dx, y, cz + dz, &"ashlar", &"stone_primary")
				else:
					c.set_masonry(cx + dx, y, cz + dz, &"brick", &"brick")

	# Asymmetric arched iron soot-cleanout door on +Z base face
	c.fill_box(cx - 2, gy + 2, cz + base_r, cx + 2, gy + 6, cz + base_r + 1, "iron_cast", "stone_dark")
	c.set_role(cx + 1, gy + 4, cz + base_r + 1, "brass_polished", "brass_aged")

	# Asymmetric grounded intake flue box projecting from -X side
	c.fill_box(cx - base_r - 4, gy, cz - 2, cx - base_r, gy + 8, cz + 2, "iron_cast", "stone_dark")
	c.fill_box(cx - base_r - 4, gy + 7, cz - 2, cx - base_r - 1, gy + 8, cz + 2, "copper_pipe", "brass_aged")

	# 2. Tapering brick-and-iron chimney shaft with riveted copper compression hoops
	var shaft_h := maxi(1, top_y - (gy + 9))
	for y in range(gy + 9, top_y + 1):
		var t := float(y - (gy + 9)) / float(shaft_h)
		var cur_r := maxf(2.1, float(base_r) * (1.0 - t * 0.38))
		var ri := int(ceil(cur_r))
		var is_hoop := ((y - gy) % 7) == 0
		var is_crown := y >= top_y - 3
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var d := sqrt(float(dx * dx + dz * dz))
				if d > cur_r + (0.9 if is_crown else 0.25):
					continue
				if is_crown and d < cur_r - 1.1 and y >= top_y - 1:
					continue
				if is_hoop:
					c.set_role(cx + dx, y, cz + dz, "copper_pipe" if (y & 1) == 0 else "brass_polished", "copper_pipe")
				elif is_crown:
					c.set_role(cx + dx, y, cz + dz, "copper_verdigris" if y == top_y - 2 else "soot", "iron_cast")
				elif t < 0.65:
					c.set_masonry(cx + dx, y, cz + dz, &"brick", &"brick")
				else:
					c.set_role(cx + dx, y, cz + dz, "iron_cast" if ((dx + dz + y) & 3) != 0 else "iron_plate", "iron_cast")

	# 3. Asymmetric directional exhaust hood & 6-connected curling steam/flue cap pointing +X
	var cowl_y := mini(c.lot_size.y - 2, top_y + 1)
	c.fill_box(cx - 2, top_y, cz - 2, cx + 1, cowl_y, cz + 2, "iron_cast", "stone_dark")
	c.fill_box(cx + 1, cowl_y, cz - 1, cx + 3, cowl_y, cz + 1, "copper_pipe", "brass_aged")
	# Connected light steam wisp curling off the +X exhaust mouth
	c.set_role(cx + 3, cowl_y, cz, "steam_plume", "wall_infill")
	if cowl_y + 1 < c.lot_size.y:
		c.set_role(cx + 3, cowl_y + 1, cz, "steam_plume", "wall_infill")
		c.set_role(cx + 4, cowl_y + 1, cz, "steam_plume", "wall_infill")

	return {
		"ok": true,
		"stack_top": Vector3i(cx, top_y, cz),
		"copper_voxels": c.count_role_voxels("copper_pipe") + c.count_role_voxels("copper_verdigris"),
	}


# ===================================================================== OP 5: clockwork_orrery

static func op_clockwork_orrery(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var cx := int(p.get("cx", c.lot_size.x / 2))
	var cz := int(p.get("cz", c.lot_size.z / 2))
	var gy := c.ground_y + int(p.get("y_offset", 0))
	var height := clampi(int(p.get("height", 22)), 16, 30)

	# 1. Stepped octagonal granite & brass astrolabe pedestal grounded on y = gy
	for y in range(gy, gy + 7):
		var rad := 4.4 if y <= gy + 1 else (3.4 if y <= gy + 5 else 3.8)
		var ri := int(ceil(rad))
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				if abs(dx) + abs(dz) <= int(round(rad * 1.45)) and maxi(abs(dx), abs(dz)) <= ri:
					var role := "brass_aged" if (y == gy + 2 or y == gy + 6) else ("stone_dark" if y <= gy + 1 else "iron_cast")
					c.set_role(cx + dx, y, cz + dz, role, "stone_dark")

	# Asymmetric brass vernier control console protruding on +Z pedestal face
	c.fill_box(cx - 2, gy + 3, cz + 4, cx + 2, gy + 6, cz + 5, "brass_polished", "brass_aged")
	c.set_role(cx - 1, gy + 5, cz + 5, "wall_infill", "wall_infill")
	c.set_role(cx + 1, gy + 5, cz + 5, "accent", "accent")

	# 2. Central fluted brass gear-column with two horizontal toothed cogwheels
	var core_y := mini(c.lot_size.y - 7, gy + height - 7)
	c.fill_box(cx - 1, gy + 6, cz - 1, cx + 1, core_y + 5, cz + 1, "brass_aged", "brass_polished")
	for gear_y: int in [gy + 8, gy + 11]:
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				var d2 := dx * dx + dz * dz
				if d2 <= 9 or (d2 <= 13 and ((dx == 0) or (dz == 0) or (abs(dx) == abs(dz)))):
					c.set_role(cx + dx, gear_y, cz + dz, "brass_polished", "brass_aged")

	# 3. Vertical copper meridian armillary ring (XY plane) fused cleanly to central spindle
	var ring_r := 5
	for dy in range(-ring_r, ring_r + 1):
		for dx in range(-ring_r, ring_r + 1):
			var d := sqrt(float(dx * dx + dy * dy))
			if d >= float(ring_r) - 1.55 and d <= float(ring_r) + 0.35:
				c.set_role(cx + dx, core_y + dy, cz, "copper_pipe", "brass_aged")
	# Glowing amber lantern sun-core seated inside the armillary center
	c.fill_box(cx - 1, core_y - 1, cz - 1, cx + 1, core_y + 1, cz + 1, "gaslamp_glow", "ember")
	# Spire finial crowning top of meridian ring
	c.fill_box(cx, core_y + ring_r, cz, cx, mini(c.lot_size.y - 2, core_y + ring_r + 2), cz, "brass_polished", "brass_aged")

	# 4. Two Asymmetric 6-Connected Orbital Planet Arms!
	# Long arm projecting toward (+X, +Z) carrying a patinated verdigris planet sphere
	var p1 := Vector3i(cx + 6, core_y + 2, cz + 5)
	c.draw_line3d(Vector3i(cx + 1, core_y - 2, cz + 1), p1, "copper_pipe", 0, "brass_aged")
	c.fill_box(p1.x - 1, p1.y - 1, p1.z - 1, p1.x + 1, p1.y + 1, p1.z + 1, "copper_verdigris", "copper_pipe")
	# Short upper counterweight pinion arm projecting toward (-X, -Z) with crimson enamel moon
	var p2 := Vector3i(cx - 5, core_y + 4, cz - 3)
	c.draw_line3d(Vector3i(cx - 1, core_y + 1, cz), p2, "brass_polished", 0, "brass_aged")
	c.fill_box(p2.x - 1, p2.y, p2.z - 1, p2.x, p2.y + 1, p2.z, "accent", "brass_polished")

	c.add_light(Vector3(cx, core_y, cz), &"LAMP", float(p.get("light_energy", 1.8)), float(p.get("light_range", 6.5)))
	return {
		"ok": true,
		"orrery_core": Vector3i(cx, core_y, cz),
		"brass_voxels": c.count_role_voxels("brass_polished") + c.count_role_voxels("brass_aged"),
	}


# ===================================================================== OP 6: gaslamp_post

static func op_gaslamp_post(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var cx := int(p.get("cx", c.lot_size.x / 2))
	var cz := int(p.get("cz", c.lot_size.z / 2))
	var gy := c.ground_y + int(p.get("y_offset", 0))
	var height := clampi(int(p.get("height", 28)), 18, 40)
	var top_y := mini(c.lot_size.y - 4, gy + height)

	# 1. Stepped granite & cast-iron streetlamp base plinth grounded on y = gy
	c.fill_box(cx - 2, gy, cz - 2, cx + 2, gy + 1, cz + 2, "stone_dark", "stone_primary")
	c.fill_box(cx - 1, gy + 2, cz - 1, cx + 1, gy + 5, cz + 1, "iron_cast", "stone_dark")
	c.fill_box(cx - 1, gy + 5, cz - 1, cx + 1, gy + 5, cz + 1, "brass_aged", "brass_polished")

	# 2. Fluted cast-iron column shaft
	c.fill_box(cx, gy + 6, cz, cx + 1, top_y - 4, cz, "iron_cast", "stone_dark")
	c.fill_box(cx, gy + 13, cz - 1, cx + 1, gy + 14, cz + 1, "brass_polished", "brass_aged")
	c.fill_box(cx - 1, top_y - 5, cz - 1, cx + 1, top_y - 4, cz + 1, "brass_aged", "iron_cast")

	# Asymmetric brass gas-regulator valve box on -Z side at waist height
	c.fill_box(cx, gy + 7, cz - 2, cx + 1, gy + 10, cz - 1, "brass_polished", "brass_aged")
	c.set_role(cx, gy + 8, cz - 2, "accent", "accent")

	# 3. Cantilevered curved wrought-iron bracket arm sweeping +5 along +Z + asymmetric +X scroll brace!
	var lamp_z := cz + 5
	c.draw_line3d(Vector3i(cx, top_y - 4, cz), Vector3i(cx, top_y, cz + 2), "iron_cast", 0, "iron_cast")
	c.draw_line3d(Vector3i(cx, top_y, cz + 2), Vector3i(cx, top_y, lamp_z), "iron_cast", 0, "iron_cast")
	c.draw_line3d(Vector3i(cx + 1, top_y - 6, cz), Vector3i(cx + 1, top_y - 1, cz + 3), "brass_polished", 0, "brass_aged")
	c.set_role(cx + 1, top_y, cz + 3, "brass_polished", "brass_aged")

	# 4. Suspended copper cowl hood & glowing gaslamp mantle lantern cage (100% 6-connected!)
	c.fill_box(cx - 2, top_y - 1, lamp_z - 2, cx + 2, top_y - 1, lamp_z + 2, "copper_pipe", "brass_aged")
	c.fill_box(cx - 1, top_y, lamp_z - 1, cx + 1, top_y, lamp_z + 1, "copper_verdigris", "copper_pipe")
	c.set_role(cx, mini(c.lot_size.y - 1, top_y + 1), lamp_z, "brass_polished", "brass_aged")

	# Glowing gaslight mantle glass body + corner cast-iron muntins
	c.fill_box(cx - 1, top_y - 5, lamp_z - 1, cx + 1, top_y - 2, lamp_z + 1, "gaslamp_glow", "ember")
	for dx: int in [-1, 1]:
		for dz: int in [-1, 1]:
			c.fill_box(cx + dx, top_y - 5, lamp_z + dz, cx + dx, top_y - 2, lamp_z + dz, "iron_cast", "stone_dark")
	# Tapered brass lower bowl & finial beneath glowing mantle
	c.fill_box(cx - 1, top_y - 6, lamp_z - 1, cx + 1, top_y - 6, lamp_z + 1, "brass_aged", "brass_polished")
	c.set_role(cx, top_y - 7, lamp_z, "brass_polished", "brass_aged")

	c.add_light(Vector3(cx, top_y - 4, lamp_z), &"LAMP", float(p.get("light_energy", 2.2)), float(p.get("light_range", 8.5)))
	return {
		"ok": true,
		"lamp_pos": Vector3i(cx, top_y - 4, lamp_z),
		"glow_voxels": c.count_role_voxels("gaslamp_glow"),
	}


# ===================================================================== BUILDING SHELL 1: boiler_tenement_shell

static func op_boiler_tenement_shell(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var bx := int(p.get("x", 22))
	var by := c.ground_y
	var bz := int(p.get("z", 16))
	var w := int(p.get("w", 52))
	var d := int(p.get("d", 48))
	var wall_h := int(p.get("wall_h", 34))
	var mansard_h := int(p.get("mansard_h", 14))
	var mid_x := bx + w / 2

	# 1. Dressed granite ashlar plinth & oiled factory-oak ground floor (y = by + 1)
	for y in range(by, by + 3):
		for z in range(bz - 1, bz + d + 1):
			for x in range(bx - 1, bx + w + 1):
				if y <= by + 1 or x <= bx or x >= bx + w - 1 or z <= bz or z >= bz + d - 1:
					c.set_masonry(x, y, z, &"ashlar", &"stone_primary")
	c.fill_box(bx + 1, by + 1, bz + 1, bx + w - 2, by + 1, bz + d - 2, "wood_primary", "wood_primary")

	# 2. Exterior Victorian red-brick walls with riveted cast-iron pilasters & girder belt courses
	var wall_y0 := by + 2
	var wall_y1 := wall_y0 + wall_h - 1
	for y in range(wall_y0, wall_y1 + 1):
		var is_dado := y < wall_y0 + 5
		var is_girder := (y == wall_y0 + 16) or (y == wall_y0 + 17)
		var is_cornice := y >= wall_y1 - 1
		for x in range(bx, bx + w):
			for side_z: int in [bz, bz + d - 1]:
				var inner_z := bz + 1 if side_z == bz else bz + d - 2
				if is_girder:
					var r := "brass_polished" if ((x % 4) == 0 and y == wall_y0 + 16) else "iron_cast"
					c.set_role(x, y, side_z, r, "iron_cast")
				elif is_cornice:
					c.set_role(x, y, side_z, "iron_plate" if y == wall_y1 else "stone_primary", "stone_primary")
				elif is_dado:
					c.set_masonry(x, y, side_z, &"ashlar", &"stone_dark")
				else:
					c.set_masonry(x, y, side_z, &"brick", &"brick")
				c.set_role(x, y, inner_z, "wall_infill", "stone_primary")
		for z in range(bz, bz + d):
			for side_x: int in [bx, bx + w - 1]:
				var inner_x := bx + 1 if side_x == bx else bx + w - 2
				if is_girder:
					var r := "brass_polished" if ((z % 4) == 0 and y == wall_y0 + 16) else "iron_cast"
					c.set_role(side_x, y, z, r, "iron_cast")
				elif is_cornice:
					c.set_role(side_x, y, z, "iron_plate" if y == wall_y1 else "stone_primary", "stone_primary")
				elif is_dado:
					c.set_masonry(side_x, y, z, &"ashlar", &"stone_dark")
				else:
					c.set_masonry(side_x, y, z, &"brick", &"brick")
				c.set_role(inner_x, y, z, "wall_infill", "stone_primary")

	# Riveted cast-iron vertical corner & bay pilasters
	for px: int in [bx, bx + w - 2]:
		for pz: int in [bz, bz + d - 2]:
			c.fill_box(px, wall_y0, pz, px + 1, wall_y1, pz + 1, "iron_cast", "stone_dark")
			for ry in range(wall_y0 + 2, wall_y1, 4):
				c.set_role(px, ry, pz, "brass_polished", "brass_aged")
				c.set_role(px + 1, ry, pz + 1, "brass_polished", "brass_aged")
	for px_bay: int in [bx + 15, bx + w - 16]:
		c.fill_box(px_bay, wall_y0, bz + d - 1, px_bay, wall_y1, bz + d, "iron_cast", "stone_dark")

	# 3. Multi-Room Interior Layout (Front Hall + Rear Hearth Parlor + Side Pantry Alcove)
	var part_z := bz + d / 2
	c.fill_box(bx + 2, wall_y0, part_z, bx + w - 3, wall_y1, part_z + 1, "brick", "stone_primary")
	# Wide walkable interior iron-framed archway between Room 1 and Room 2 (16 wide x 30 tall!)
	c.clear_box(mid_x - 8, wall_y0, part_z - 1, mid_x + 7, wall_y0 + 29, part_z + 2)
	c.fill_box(mid_x - 9, wall_y0, part_z, mid_x - 9, wall_y0 + 30, part_z + 1, "iron_cast", "stone_dark")
	c.fill_box(mid_x + 8, wall_y0, part_z, mid_x + 8, wall_y0 + 30, part_z + 1, "iron_cast", "stone_dark")
	c.fill_box(mid_x - 9, wall_y0 + 30, part_z, mid_x + 8, wall_y0 + 31, part_z + 1, "brass_aged", "iron_cast")
	# Side Room 3 partition in rear-west wing (x = bx + 15, clear of central walk!)
	c.fill_box(bx + 15, wall_y0, bz + 2, bx + 15, wall_y1, part_z - 1, "wood_dark", "wood_primary")
	c.clear_box(bx + 14, wall_y0, bz + 8, bx + 16, wall_y0 + 26, bz + 19)
	# Rear steam radiator bank mounted against back wall inside Room 2
	for rx in range(mid_x - 6, mid_x + 7, 2):
		c.fill_box(rx, wall_y0, bz + 2, rx, wall_y0 + 7, bz + 3, "copper_pipe", "brass_aged")
	c.fill_box(mid_x - 6, wall_y0 + 7, bz + 2, mid_x + 6, wall_y0 + 7, bz + 3, "brass_polished", "brass_aged")

	# 4. Walkable 16x32 Riveted Iron Portal on +Z face with stepped stone threshold
	c.clear_box(mid_x - 8, wall_y0, bz + d - 3, mid_x + 7, wall_y0 + 31, bz + d + 1)
	c.fill_box(mid_x - 9, by + 1, bz + d - 1, mid_x - 9, wall_y0 + 32, bz + d, "iron_cast", "stone_dark")
	c.fill_box(mid_x + 8, by + 1, bz + d - 1, mid_x + 8, wall_y0 + 32, bz + d, "iron_cast", "stone_dark")
	c.fill_box(mid_x - 10, wall_y0 + 32, bz + d - 1, mid_x + 9, wall_y0 + 33, bz + d + 1, "brass_polished", "brass_aged")
	c.fill_box(mid_x - 9, by, bz + d, mid_x + 8, by + 1, bz + d + 4, "stone_primary", "stone_dark")
	# Overhead iron transom fanlight bar above portal
	c.fill_box(mid_x - 8, wall_y0 + 31, bz + d - 1, mid_x + 7, wall_y0 + 31, bz + d - 1, "iron_cast", "stone_dark")

	# 5. Glowing Arched Victorian Mullioned Windows (Ground & Upper Storeys)
	for wx: int in [bx + 5, bx + w - 12]:
		for wy: int in [wall_y0 + 6, wall_y0 + 21]:
			c.fill_box(wx, wy, bz + d - 1, wx + 6, wy + 8, bz + d - 1, "gaslamp_glow", "glass_amber")
			c.fill_box(wx - 1, wy - 1, bz + d, wx + 7, wy - 1, bz + d, "stone_primary", "stone_dark")
			c.fill_box(wx - 1, wy + 9, bz + d, wx + 7, wy + 9, bz + d, "iron_cast", "stone_dark")
			c.fill_box(wx + 3, wy, bz + d - 1, wx + 3, wy + 8, bz + d - 1, "iron_cast", "stone_dark")
			c.fill_box(wx, wy + 4, bz + d - 1, wx + 6, wy + 4, bz + d - 1, "iron_cast", "stone_dark")
	# Side windows along +X east facade
	for wz: int in [bz + 10, bz + 28]:
		for wy: int in [wall_y0 + 6, wall_y0 + 21]:
			c.fill_box(bx + w - 1, wy, wz, bx + w - 1, wy + 8, wz + 6, "gaslamp_glow", "glass_amber")
			c.fill_box(bx + w, wy - 1, wz - 1, bx + w, wy - 1, wz + 7, "stone_primary", "stone_dark")
			c.fill_box(bx + w - 1, wy, wz + 3, bx + w - 1, wy + 8, wz + 3, "iron_cast", "stone_dark")

	# 6. Victorian Steep Mansard Slate Roof with Copper Eaves, Brass Cresting & Twin Front Dormers
	var roof_y := wall_y1 + 1
	for ry in range(mansard_h + 1):
		var inset := (ry * 2) / 3
		var x0 := bx - 2 + inset
		var x1 := bx + w + 1 - inset
		var z0 := bz - 2 + inset
		var z1 := bz + d + 1 - inset
		if x0 >= x1 or z0 >= z1:
			break
		var rrole := "copper_verdigris" if (ry == 0 or ry == mansard_h) else "slate_roof"
		if ry == mansard_h:
			c.fill_box(x0, roof_y + ry, z0, x1, roof_y + ry, z1, "slate_roof", "stone_dark")
			# Decorative brass rooftop crest rail around mansard deck perimeter
			for rx in range(x0, x1 + 1):
				c.set_role(rx, roof_y + ry + 1, z0, "brass_polished" if ((rx & 1) == 0) else "iron_cast", "brass_aged")
				c.set_role(rx, roof_y + ry + 1, z1, "brass_polished" if ((rx & 1) == 0) else "iron_cast", "brass_aged")
			for rz in range(z0, z1 + 1):
				c.set_role(x0, roof_y + ry + 1, rz, "brass_polished" if ((rz & 1) == 0) else "iron_cast", "brass_aged")
				c.set_role(x1, roof_y + ry + 1, rz, "brass_polished" if ((rz & 1) == 0) else "iron_cast", "brass_aged")
		else:
			for thick in range(2):
				c.fill_box(x0, roof_y + ry, z0 + thick, x1, roof_y + ry, z0 + thick, rrole, "slate_roof")
				c.fill_box(x0, roof_y + ry, z1 - thick, x1, roof_y + ry, z1 - thick, rrole, "slate_roof")
				c.fill_box(x0 + thick, roof_y + ry, z0, x0 + thick, roof_y + ry, z1, rrole, "slate_roof")
				c.fill_box(x1 - thick, roof_y + ry, z0, x1 - thick, roof_y + ry, z1, rrole, "slate_roof")

	# Two projecting copper-trimmed mansard dormer windows on +Z slope (strictly 6-connected to roof!)
	for dcx: int in [bx + 12, bx + w - 13]:
		c.fill_box(dcx - 4, roof_y + 1, bz + d - 6, dcx + 4, roof_y + 10, bz + d + 1, "iron_cast", "stone_dark")
		c.fill_box(dcx - 2, roof_y + 3, bz + d + 1, dcx + 2, roof_y + 8, bz + d + 1, "gaslamp_glow", "glass_amber")
		c.fill_box(dcx, roof_y + 3, bz + d + 1, dcx, roof_y + 8, bz + d + 1, "iron_cast", "stone_dark")
		c.fill_box(dcx - 5, roof_y + 10, bz + d - 6, dcx + 5, roof_y + 11, bz + d + 2, "copper_pipe", "brass_aged")
		c.fill_box(dcx - 3, roof_y + 12, bz + d - 5, dcx + 3, roof_y + 12, bz + d + 1, "copper_verdigris", "copper_pipe")

	c.set_anchor("door", Vector3i(mid_x, wall_y0, bz + d - 1))
	c.set_anchor("interior", Vector3i(mid_x, wall_y0, bz + 16))
	c.set_anchor("walk_start", Vector3i(mid_x, by + 1, mini(c.lot_size.z - 6, bz + d + 14)))
	c.set_anchor("walk_target", Vector3i(mid_x, wall_y0, bz + 16))
	c.add_light(Vector3(mid_x, wall_y0 + 16, bz + d + 5), &"LAMP", 1.8, 7.5)
	return {"ok": true, "rooms": 3}


# ===================================================================== BUILDING SHELL 2: clockwork_foundry_shell

static func op_clockwork_foundry_shell(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var bx := int(p.get("x", 20))
	var by := c.ground_y
	var bz := int(p.get("z", 14))
	var w := int(p.get("w", 60))
	var d := int(p.get("d", 54))
	var wall_h := int(p.get("wall_h", 38))
	var vault_h := int(p.get("vault_h", 18))
	var mid_x := bx + w / 2

	# 1. Heavy dark-granite foundry pad & riveted iron crane-rail floor slab
	for y in range(by, by + 3):
		for z in range(bz - 1, bz + d + 1):
			for x in range(bx - 1, bx + w + 1):
				if y <= by + 1 or x <= bx or x >= bx + w - 1 or z <= bz or z >= bz + d - 1:
					c.set_masonry(x, y, z, &"ashlar", &"stone_dark")
	c.fill_box(bx + 1, by + 1, bz + 1, bx + w - 2, by + 1, bz + d - 2, "stone_primary", "stone_primary")
	c.fill_box(mid_x - 6, by + 1, bz + 2, mid_x - 5, by + 1, bz + d - 2, "iron_plate", "iron_cast")
	c.fill_box(mid_x + 5, by + 1, bz + 2, mid_x + 6, by + 1, bz + d - 2, "iron_plate", "iron_cast")

	# 2. Cathedral-Arch Victorian Red-Brick Perimeter Walls + Projecting Buttress Piers
	var wall_y0 := by + 2
	var wall_y1 := wall_y0 + wall_h - 1
	for y in range(wall_y0, wall_y1 + 1):
		var is_plinth := y < wall_y0 + 6
		var is_belt := (y == wall_y0 + 18) or (y == wall_y1)
		for x in range(bx, bx + w):
			for side_z: int in [bz, bz + d - 1]:
				var in_z := bz + 1 if side_z == bz else bz + d - 2
				if is_belt:
					c.set_role(x, y, side_z, "iron_cast" if ((x % 5) != 0) else "brass_polished", "iron_cast")
				elif is_plinth:
					c.set_masonry(x, y, side_z, &"ashlar", &"stone_dark")
				else:
					c.set_masonry(x, y, side_z, &"brick", &"brick")
				c.set_role(x, y, in_z, "brick" if not is_plinth else "stone_dark", "stone_primary")
		for z in range(bz, bz + d):
			for side_x: int in [bx, bx + w - 1]:
				var in_x := bx + 1 if side_x == bx else bx + w - 2
				if is_belt:
					c.set_role(side_x, y, z, "iron_cast" if ((z % 5) != 0) else "brass_polished", "iron_cast")
				elif is_plinth:
					c.set_masonry(side_x, y, z, &"ashlar", &"stone_dark")
				else:
					c.set_masonry(side_x, y, z, &"brick", &"brick")
				c.set_role(in_x, y, z, "brick" if not is_plinth else "stone_dark", "stone_primary")

	# Heavy projecting brick-and-iron cathedral buttresses along East & West flanks
	for tz: int in [bz + 3, bz + 19, bz + 35, bz + d - 4]:
		c.fill_box(bx - 2, by + 1, tz - 2, bx, wall_y1, tz + 2, "iron_cast", "stone_dark")
		c.fill_box(bx + w - 1, by + 1, tz - 2, bx + w + 1, wall_y1, tz + 2, "iron_cast", "stone_dark")
		c.fill_box(bx - 2, wall_y1 + 1, tz - 1, bx, wall_y1 + 2, tz + 1, "brass_aged", "brass_polished")
		c.fill_box(bx + w - 1, wall_y1 + 1, tz - 1, bx + w + 1, wall_y1 + 2, tz + 1, "brass_aged", "brass_polished")

	# 3. Tall Arched Cathedral Industrial Clerestory Windows on East & West Walls + Front Flanking Bays
	for wz_mid: int in [bz + 11, bz + 27, bz + 43]:
		for side_x: int in [bx, bx + w - 1]:
			for wy in range(wall_y0 + 7, wall_y0 + 31):
				var half_w := 4
				if wy > wall_y0 + 25:
					half_w = maxi(1, 4 - (wy - (wall_y0 + 25)))
				for dz in range(-half_w, half_w + 1):
					var is_mullion := (dz == 0) or (wy == wall_y0 + 15) or (wy == wall_y0 + 23)
					c.set_role(side_x, wy, wz_mid + dz, "iron_cast" if is_mullion else "gaslamp_glow", "glass_amber")
	# Front tall flanking arched windows
	for wx_mid: int in [bx + 10, bx + w - 11]:
		for wy in range(wall_y0 + 7, wall_y0 + 29):
			var half_w := 4 if wy <= wall_y0 + 24 else maxi(1, 4 - (wy - (wall_y0 + 24)))
			for dx in range(-half_w, half_w + 1):
				var is_mullion := (dx == 0) or (wy == wall_y0 + 15) or (wy == wall_y0 + 22)
				c.set_role(wx_mid + dx, wy, bz + d - 1, "iron_cast" if is_mullion else "gaslamp_glow", "glass_amber")

	# 4. Multi-Room Interior: Front Assembly Hall + Rear Turbine Bay + Foreman Office Alcove
	var bulk_z := bz + d / 2
	c.fill_box(bx + 2, wall_y0, bulk_z, bx + w - 3, wall_y1, bulk_z + 1, "iron_cast", "stone_dark")
	# Wide 18x32 interior iron-and-brass truss archway connecting Room 1 & Room 2
	c.clear_box(mid_x - 9, wall_y0, bulk_z - 1, mid_x + 8, wall_y0 + 31, bulk_z + 2)
	c.fill_box(mid_x - 10, wall_y0 + 32, bulk_z, mid_x + 9, wall_y0 + 33, bulk_z + 1, "brass_polished", "brass_aged")
	# Foreman's side office enclosure on front-west corner (clear of walk corridor)
	c.fill_box(bx + 16, wall_y0, bulk_z + 2, bx + 16, wall_y0 + 28, bz + d - 3, "wood_primary", "wood_dark")
	c.clear_box(bx + 15, wall_y0, bulk_z + 8, bx + 17, wall_y0 + 26, bulk_z + 18)
	# Built-in rear brass stamping press & turbine manifold inside Room 2 (against z = bz + 3..7)
	c.fill_box(mid_x - 8, wall_y0, bz + 3, mid_x + 8, wall_y0 + 10, bz + 7, "iron_cast", "stone_dark")
	c.fill_box(mid_x - 6, wall_y0 + 11, bz + 4, mid_x + 6, wall_y0 + 14, bz + 6, "copper_pipe", "brass_aged")
	c.fill_box(mid_x - 2, wall_y0 + 3, bz + 7, mid_x + 2, wall_y0 + 7, bz + 7, "ember", "accent")

	# 5. Grand Walkable 18x34 Riveted Iron Cathedral Loading Portal (+Z) + Overhead Gantry Beam
	c.clear_box(mid_x - 9, wall_y0, bz + d - 3, mid_x + 8, wall_y0 + 30, bz + d + 1)
	c.clear_box(mid_x - 7, wall_y0 + 31, bz + d - 3, mid_x + 6, wall_y0 + 33, bz + d + 1)
	c.clear_box(mid_x - 4, wall_y0 + 34, bz + d - 3, mid_x + 3, wall_y0 + 35, bz + d + 1)
	c.fill_box(mid_x - 10, by + 1, bz + d - 1, mid_x - 10, wall_y0 + 35, bz + d, "iron_cast", "stone_dark")
	c.fill_box(mid_x + 9, by + 1, bz + d - 1, mid_x + 9, wall_y0 + 35, bz + d, "iron_cast", "stone_dark")
	c.fill_box(mid_x - 10, wall_y0 + 35, bz + d - 1, mid_x + 9, wall_y0 + 36, bz + d + 1, "brass_polished", "brass_aged")
	# Projecting hoist I-beam & crane hook above portal (strictly 6-connected!)
	c.fill_box(mid_x - 1, wall_y0 + 36, bz + d, mid_x + 1, wall_y0 + 37, bz + d + 6, "iron_cast", "stone_dark")
	c.fill_box(mid_x, wall_y0 + 34, bz + d + 5, mid_x, wall_y0 + 36, bz + d + 5, "brass_polished", "brass_aged")
	# Granite loading apron outside front portal
	c.fill_box(mid_x - 10, by, bz + d, mid_x + 9, by + 1, bz + d + 5, "stone_primary", "stone_dark")

	# 6. Ribbed Barrel-Vault Industrial Roof + Raised Glowing Clerestory Skylight Monitor
	var roof_y := wall_y1 + 1
	var half_w_f := float(w) * 0.5 + 2.0
	for rz in range(bz - 1, bz + d + 1):
		var is_rib := (rz == bz) or (rz == bz + d - 1) or (((rz - bz) % 9) == 0)
		var prev_pt := Vector3i(bx - 2, roof_y, rz)
		for rx in range(bx - 2, bx + w + 2):
			var u := (float(rx) - float(mid_x)) / half_w_f
			var arch_y := roof_y + int(round(pow(maxf(0.0, 1.0 - u * u), 0.78) * float(vault_h)))
			var cur_pt := Vector3i(rx, arch_y, rz)
			var rrole := "iron_cast" if is_rib else ("copper_verdigris" if ((rx + rz) % 6) == 0 else "slate_roof")
			c.draw_line3d(prev_pt, cur_pt, rrole, 0, "slate_roof")
			c.set_role(rx, mini(c.lot_size.y - 2, arch_y + 1), rz, "brass_aged" if is_rib else rrole, "slate_roof")
			# Fill front & rear brick gable tympanum walls cleanly underneath the vault arch
			if rz == bz or rz == bz + d - 1:
				if rx >= bx and rx < bx + w:
					for gy_fill in range(roof_y, arch_y):
						c.set_masonry(rx, gy_fill, rz, &"brick", &"brick")
			prev_pt = cur_pt

	# Monumental Riveted Brass Gear Rose-Medallion on Front Gable Tympanum (+Z)!
	var med_y := roof_y + vault_h / 2
	for dy in range(-5, 6):
		for dx in range(-5, 6):
			var d2 := dx * dx + dy * dy
			if d2 <= 25:
				var mrole := "gaslamp_glow" if d2 <= 4 else ("iron_cast" if d2 <= 10 else "brass_polished")
				c.set_role(mid_x + dx, med_y + dy, bz + d - 1, mrole, "brass_polished")
				if d2 >= 18 and ((dx == 0) or (dy == 0) or (abs(dx) == abs(dy))):
					c.set_role(mid_x + dx, med_y + dy, bz + d, "brass_polished", "brass_aged")

	# Raised Clerestory Skylight Monitor along the Vault Spine (6-connected down into vault!)
	var mon_base := roof_y + vault_h - 1
	var mon_top := mini(c.lot_size.y - 3, mon_base + 7)
	for rz in range(bz + 4, bz + d - 4):
		var is_post := ((rz - bz) % 6) == 0
		for mx: int in [mid_x - 7, mid_x + 7]:
			for my in range(mon_base - 1, mon_top):
				var mr := "iron_cast" if (is_post or my <= mon_base or my == mon_top - 1) else "gaslamp_glow"
				c.set_role(mx, my, rz, mr, "iron_cast")
		# Sloped copper monitor cap roof
		c.fill_box(mid_x - 8, mon_top, rz, mid_x + 8, mon_top, rz, "copper_pipe", "brass_aged")
		c.fill_box(mid_x - 5, mini(c.lot_size.y - 2, mon_top + 1), rz, mid_x + 5, mini(c.lot_size.y - 2, mon_top + 1), rz, "copper_verdigris", "copper_pipe")
		c.fill_box(mid_x - 1, mini(c.lot_size.y - 1, mon_top + 2), rz, mid_x + 1, mini(c.lot_size.y - 1, mon_top + 2), rz, "brass_polished", "brass_aged")
	# Monitor front & rear end caps
	for ez: int in [bz + 4, bz + d - 5]:
		c.fill_box(mid_x - 7, mon_base, ez, mid_x + 7, mon_top - 1, ez, "iron_cast", "stone_dark")

	c.set_anchor("door", Vector3i(mid_x, wall_y0, bz + d - 1))
	c.set_anchor("interior", Vector3i(mid_x, wall_y0, bz + 18))
	c.set_anchor("walk_start", Vector3i(mid_x, by + 1, mini(c.lot_size.z - 6, bz + d + 16)))
	c.set_anchor("walk_target", Vector3i(mid_x, wall_y0, bz + 18))
	c.add_light(Vector3(mid_x, wall_y0 + 20, bz + d + 6), &"LAMP", 2.1, 9.0)
	return {"ok": true, "rooms": 3}


# ===================================================================== BUILDING SHELL 3: airship_mooring_mast_shell

static func op_airship_mooring_mast_shell(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var cx := int(p.get("cx", 48))
	var by := c.ground_y
	var cz := int(p.get("cz", 44))
	var half := clampi(int(p.get("base_half", 20)), 16, 24)
	var gantry_y := by + clampi(int(p.get("gantry_y_off", 52)), 38, 60)
	var spire_top := mini(c.lot_size.y - 4, by + int(p.get("spire_top_off", 84)))

	# 1. Ground-Floor Stone & Brick Customs Boarding Terminal (y = by .. by + 33, 31+ vox headroom!)
	var term_h := 33
	var term_top := by + term_h
	# Solid foundation & level terminal floor at y = by + 1
	for z in range(cz - half - 1, cz + half + 2):
		for x in range(cx - half - 1, cx + half + 2):
			if absi(x - cx) + absi(z - cz) <= half * 2 - 4:
				c.set_masonry(x, by, z, &"ashlar", &"stone_dark")
				c.set_role(x, by + 1, z, "stone_primary", "stone_primary")

	# Octagonal/chamfered terminal outer walls (2 voxels thick)
	for y in range(by + 2, term_top + 1):
		var is_belt := (y == by + 17) or (y == term_top)
		for z in range(cz - half, cz + half + 1):
			for x in range(cx - half, cx + half + 1):
				var dx := absi(x - cx)
				var dz := absi(z - cz)
				var manh := dx + dz
				if manh > half * 2 - 5:
					continue
				var on_edge := (dx >= half - 1) or (dz >= half - 1) or (manh >= half * 2 - 7)
				if not on_edge:
					continue
				if is_belt:
					c.set_role(x, y, z, "brass_polished" if (((x + z) & 3) == 0) else "iron_cast", "iron_cast")
				elif y <= by + 6:
					c.set_masonry(x, y, z, &"ashlar", &"stone_dark")
				else:
					c.set_masonry(x, y, z, &"brick", &"brick")

	# Heavy terminal ceiling deck at y = term_top (supports the lattice spire!)
	for z in range(cz - half, cz + half + 1):
		for x in range(cx - half, cx + half + 1):
			if absi(x - cx) + absi(z - cz) <= half * 2 - 5:
				c.set_role(x, term_top, z, "iron_cast", "stone_dark")
				c.set_role(x, term_top + 1, z, "iron_plate", "iron_cast")

	# Multi-Room Interior: Customs Bulkhead Partition at z = cz separating Concourse (Room 1) & Ballast Vault (Room 2)
	c.fill_box(cx - half + 2, by + 2, cz, cx + half - 2, term_top - 1, cz + 1, "iron_cast", "stone_dark")
	# Walkable 16x30 interior customs archway along x = cx!
	c.clear_box(cx - 8, by + 2, cz - 1, cx + 7, by + 31, cz + 2)
	c.fill_box(cx - 9, by + 32, cz, cx + 8, by + 33, cz + 1, "brass_polished", "brass_aged")

	# Walkable 16x32 Front Arched Boarding Portal (+Z) & Side Viewing Arches (-X / +X)
	c.clear_box(cx - 8, by + 2, cz + half - 3, cx + 7, by + 32, cz + half + 2)
	c.fill_box(cx - 9, by + 1, cz + half - 1, cx - 9, by + 33, cz + half + 1, "iron_cast", "stone_dark")
	c.fill_box(cx + 8, by + 1, cz + half - 1, cx + 8, by + 33, cz + half + 1, "iron_cast", "stone_dark")
	c.fill_box(cx - 10, by + 33, cz + half - 1, cx + 9, by + 34, cz + half + 1, "brass_polished", "brass_aged")
	c.fill_box(cx - 9, by, cz + half + 1, cx + 8, by + 1, cz + half + 5, "stone_primary", "stone_dark")
	# Warm glowing porthole windows on side walls
	for side_x: int in [cx - half, cx + half]:
		for wz: int in [cz - 8, cz + 8]:
			for dy in range(-3, 4):
				for dz in range(-3, 4):
					var d2 := dy * dy + dz * dz
					if d2 <= 10:
						c.set_role(side_x, by + 12 + dy, wz + dz, "brass_polished" if d2 >= 7 else "gaslamp_glow", "brass_aged")

	# 2. Four Pressurized Vertical Copper/Brass Ballast Tanks Mounted on Terminal Corners!
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			var tx := cx + sx * (half - 4)
			var tz := cz + sz * (half - 4)
			c.fill_cylinder(tx, by + 1, by + 28, tz, 3.2, "copper_pipe", "brass_aged")
			for band_y: int in [by + 6, by + 14, by + 22, by + 28]:
				c.fill_cylinder(tx, band_y, band_y, tz, 3.5, "brass_polished", "brass_aged")
			c.fill_cylinder(tx, by + 29, by + 31, tz, 2.2, "copper_verdigris", "copper_pipe")
			# Pipe connecting ballast tank top solidly into terminal ceiling
			c.fill_cylinder(tx, by + 31, term_top, tz, 1.2, "iron_cast", "stone_dark")

	# 3. Four Battered Riveted Iron & Brass Lattice Tower Legs + X-Bracing up to Boarding Gantry!
	var leg_bot_r := half - 5   # 15
	var leg_mid_r := 7
	var corners := [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]
	var bot_pts: Array[Vector3i] = []
	var top_pts: Array[Vector3i] = []
	for co: Vector2i in corners:
		var bp := Vector3i(cx + co.x * leg_bot_r, term_top, cz + co.y * leg_bot_r)
		var tp := Vector3i(cx + co.x * leg_mid_r, gantry_y, cz + co.y * leg_mid_r)
		bot_pts.append(bp)
		top_pts.append(tp)
		c.draw_line3d(bp, tp, "iron_cast", 1, "iron_cast")
		# Brass collar joints at foot & head of each lattice leg
		c.fill_box(bp.x - 1, bp.y, bp.z - 1, bp.x + 1, bp.y + 2, bp.z + 1, "brass_polished", "brass_aged")
		c.fill_box(tp.x - 1, tp.y - 2, tp.z - 1, tp.x + 1, tp.y, tp.z + 1, "brass_polished", "brass_aged")

	# 6-connected diagonal X-bracing struts between adjacent legs!
	for i in 4:
		var j := (i + 1) % 4
		c.draw_line3d(bot_pts[i], top_pts[j], "iron_plate", 0, "iron_cast")
		c.draw_line3d(bot_pts[j], top_pts[i], "brass_aged", 0, "iron_cast")

	# Central lift-shaft column connecting terminal ceiling up through boarding gantry
	c.fill_cylinder(cx, term_top, gantry_y + 1, cz, 3.0, "iron_cast", "stone_dark")
	for ring_y in range(term_top + 3, gantry_y, 4):
		c.fill_cylinder(cx, ring_y, ring_y, cz, 3.3, "brass_polished", "brass_aged")

	# 4. Elevated Circular Dirigible Boarding Gantry Platform (y = gantry_y) + Cantilevered Gangway Arm!
	var gantry_r := 15.5
	var gr_i := int(ceil(gantry_r))
	for dz in range(-gr_i, gr_i + 1):
		for dx in range(-gr_i, gr_i + 1):
			var d := sqrt(float(dx * dx + dz * dz))
			if d <= gantry_r:
				c.set_role(cx + dx, gantry_y, cz + dz, "iron_cast", "stone_dark")
				var deck_role := "brass_polished" if (d >= gantry_r - 1.3) else "wood_primary"
				c.set_role(cx + dx, gantry_y + 1, cz + dz, deck_role, "wood_primary")
	# 6-connected brass safety guardrail ring & vertical stanchion posts anchored directly into deck
	var r_rail := gantry_r - 0.8
	for a_i in range(48):
		var a0 := float(a_i) * TAU / 48.0
		var a1 := float(a_i + 1) * TAU / 48.0
		var p0 := Vector3i(cx + int(round(cos(a0) * r_rail)), gantry_y + 5, cz + int(round(sin(a0) * r_rail)))
		var p1 := Vector3i(cx + int(round(cos(a1) * r_rail)), gantry_y + 5, cz + int(round(sin(a1) * r_rail)))
		if (a_i % 3) == 0:
			c.fill_box(p0.x, gantry_y + 1, p0.z, p0.x, gantry_y + 5, p0.z, "iron_cast", "stone_dark")
		c.draw_line3d(p0, p1, "brass_polished", 0, "brass_aged")

	# Cantilevered Airship Boarding Gangway Arm extending +11 toward +Z (strictly 6-connected!)
	var gw_z0 := cz + int(gantry_r) - 2
	var gw_z1 := mini(c.lot_size.z - 5, gw_z0 + 11)
	c.fill_box(cx - 3, gantry_y, gw_z0, cx + 3, gantry_y + 1, gw_z1, "wood_primary", "iron_cast")
	c.fill_box(cx - 3, gantry_y + 2, gw_z0, cx - 3, gantry_y + 5, gw_z1, "brass_aged", "iron_cast")
	c.fill_box(cx + 3, gantry_y + 2, gw_z0, cx + 3, gantry_y + 5, gw_z1, "brass_aged", "iron_cast")
	# Glowing amber boarding beacon lantern at the gangway tip
	c.fill_box(cx - 1, gantry_y + 2, gw_z1 - 1, cx + 1, gantry_y + 4, gw_z1, "gaslamp_glow", "ember")
	c.fill_box(cx - 1, gantry_y + 5, gw_z1 - 1, cx + 1, gantry_y + 5, gw_z1, "copper_pipe", "brass_aged")

	# 5. Upper Tapering Copper & Brass Docking Spire, Lattice Stays, Signal Yardarms & Beacon Crown!
	var spire_span := maxi(1, spire_top - (gantry_y + 2))
	for y in range(gantry_y + 2, spire_top + 1):
		var t := float(y - (gantry_y + 2)) / float(spire_span)
		var sr := maxf(1.2, 4.2 * (1.0 - t * 0.65))
		var srole := "brass_polished" if ((y % 5) == 0) else ("copper_pipe" if t < 0.72 else "brass_aged")
		c.fill_cylinder(cx, y, y, cz, sr, srole, "copper_pipe")

	# Four upper lattice stays from gantry deck up to the docking collar
	var collar_y := gantry_y + (spire_span * 2) / 3
	for co: Vector2i in corners:
		var g_pt := Vector3i(cx + co.x * 9, gantry_y + 1, cz + co.y * 9)
		var c_pt := Vector3i(cx + co.x * 2, collar_y, cz + co.y * 2)
		c.draw_line3d(g_pt, c_pt, "iron_cast", 0, "iron_cast")

	# Crossed Brass Signal Yardarms at collar_y with Hanging Glowing Signal Beacons!
	c.fill_box(cx - 11, collar_y, cz, cx + 11, collar_y + 1, cz, "brass_polished", "brass_aged")
	c.fill_box(cx, collar_y, cz - 9, cx, collar_y + 1, cz + 9, "brass_aged", "iron_cast")
	for sx: int in [-10, 10]:
		c.fill_box(cx + sx, collar_y - 3, cz, cx + sx, collar_y, cz, "iron_cast", "stone_dark")
		c.fill_box(cx + sx - 1, collar_y - 4, cz - 1, cx + sx + 1, collar_y - 2, cz + 1, "gaslamp_glow" if sx > 0 else "accent", "ember")

	# Dirigible Nose-Cone Docking Ring & Glowing Apex Beacon Finial
	c.fill_cylinder(cx, spire_top - 2, spire_top - 1, cz, 3.2, "brass_polished", "brass_aged")
	c.fill_box(cx - 1, spire_top, cz - 1, cx + 1, mini(c.lot_size.y - 2, spire_top + 2), cz + 1, "gaslamp_glow", "ember")
	c.set_role(cx, mini(c.lot_size.y - 1, spire_top + 3), cz, "brass_polished", "brass_aged")

	c.set_anchor("door", Vector3i(cx, by + 2, cz + half))
	c.set_anchor("interior", Vector3i(cx, by + 2, cz - 8))
	c.set_anchor("walk_start", Vector3i(cx, by + 1, mini(c.lot_size.z - 6, cz + half + 16)))
	c.set_anchor("walk_target", Vector3i(cx, by + 2, cz - 8))
	c.add_light(Vector3(cx, spire_top + 1, cz), &"LAMP", 2.4, 12.0)
	c.add_light(Vector3(cx, gantry_y + 4, gw_z1), &"LAMP", 2.0, 9.0)
	return {"ok": true, "rooms": 2, "gantry_y": gantry_y, "spire_top": spire_top}

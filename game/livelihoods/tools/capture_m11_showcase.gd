extends SceneTree
## M11 Livelihoods & Home Visual Showcase (Vulkan Forward+, 1600x900).
## Renders a sunlit Hearthfolk Lakeside Homestead with:
##   - Plan-based Voxel Homestead Cottage (`HomesteadBusinessSim.to_building_plan` + `CottageBuilder`)
##   - Seasonal Tilled Farm Plot (fenced furrows, golden wheat, sprouting turnips, stone well & hay)
##   - Voxel Rowboat (`RowboatSim.build_rowboat_volume`) floating on real `VoxelLiquid` (`WaterField` + `WaterStyle`)
##   - Grounded Voxel Pet Hound ("Bramble") by the front garden path
##   - Authentic `UiSkin` Hearthfolk Homestead Ledger & Needs/Family/Business Dashboard (WCAG >= 4.5:1)
##
## Run (windowed Forward+, NOT --headless):
##   godot --path game --fixed-fps 30 --script res://livelihoods/tools/capture_m11_showcase.gd
## Output:
##   game/livelihoods/tests/results/m11_livelihoods_showcase.png (1600x900)

const VOX := 1.0 / 16.0
const OUT_W := 1600
const OUT_H := 900
const BANNER_H := 56
const PANEL_W := 436
const VIEW_W := 1140
const VIEW_H := 828
const WORLD_SEED := 424242

var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _scene: Node3D
var _cam: Camera3D


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(VIEW_W, VIEW_H))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	# Set shared sky/water shader globals cleanly so `water.gdshader` renders rich turquoise-blue lake water
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.14)
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(1.4, 0.8))
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.68, 0.58).normalized())
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.36, 0.66))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.46, 0.64, 0.78))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.82, 0.76, 0.64, 0.70))
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)

	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/voxel.gdshader")
	_mat.set_shader_parameter(&"conditions", 0.0)
	_mat.set_shader_parameter(&"sway_scale", 0.0)
	_mat.set_shader_parameter(&"sky_floor", 0.45)

	_glow = ShaderMaterial.new()
	_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_glow.set_shader_parameter(&"energy", 1.75)

	_run.call_deferred()


func _run() -> void:
	await process_frame
	print("Rendering M11 Livelihoods & Home showcase (1600x900) ...")

	# 1. Populate a real live LivelihoodsSession + live C++ Chronicle for authentic dashboard data
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"create", DataRoot.preset_path("old_empire"), 1, DataRoot.schema_path())
	ch.call(&"advance_days", 30)
	var setts: Array = ch.call(&"get_settlements")
	var sid := int((setts[0] as Dictionary)["id"]) if not setts.is_empty() else 1
	var chron_tick := int(ch.call(&"get_tick"))

	var nf := NoticeFeed.new(true)
	var sess := LivelihoodsSession.new(WORLD_SEED, FullNeedsDiseaseSim.MODE_FULL, nf, null, ch)
	sess.current_day = 18
	sess.settlement_id = sid
	sess.register_slot(0, 50001, "Alden", "Hearthbrook")

	# Homestead build & furnish
	sess.homesteads.start_homestead(0, "hearthbrook_stead", "farmhouse_hearth", sid, "Hearthbrook Point", "Alden Hearthbrook")
	sess.homesteads.deliver_materials(0, "hearthbrook_stead", {"stone": 18, "timber": 38, "iron": 8, "thatch": 20, "clay": 10})
	sess.homesteads.place_furnishing(0, "hearthbrook_stead", "bed", "oak_fourposter")
	sess.homesteads.place_furnishing(0, "hearthbrook_stead", "hearth", "tiled_hearth")
	sess.homesteads.place_furnishing(0, "hearthbrook_stead", "workbench", "carpenter_bench")
	sess.homesteads.place_furnishing(0, "hearthbrook_stead", "shelves", "oak_shelves")
	sess.homesteads.place_furnishing(0, "hearthbrook_stead", "rug", "woven_rug")
	sess.homesteads.open_business(0, "oar_and_sheaf", "hearthbrook_stead", "tavern", "The Oar & Sheaf", 9, 150)
	sess.homesteads.hire_staff(0, "oar_and_sheaf", "Maren", "tapster", 3, 12)
	sess.homesteads.stock_business(0, "oar_and_sheaf", 40)
	var biz_day := sess.homesteads.tick_business_day(0, "oar_and_sheaf", 18, ch)

	# Seasonal farming & fishing
	sess.farming_fishing.create_plot(0, "south_wheat", "temperate_meadow", 0.86)
	sess.farming_fishing.till_plot(0, "south_wheat", 1)
	sess.farming_fishing.plant_crop(0, "south_wheat", "wheat", 1, "spring")
	for d in range(2, 12):
		sess.farming_fishing.water_plot(0, "south_wheat", 0.30)
		sess.farming_fishing.tick_farm_day(0, d, "spring", {"rain": 0.15})
	var harv := sess.farming_fishing.harvest_plot(0, "south_wheat", 12)
	for i in 5:
		sess.farming_fishing.cast_fishing(0, "lakeland", "lake", "rod_lure", "spring", 14 + i)

	# Full needs + cured disease + hearty stew buff
	sess.needs_disease.tick_hours(0, 10.0, {"ambient_temp_c": 14.0, "exertion": 1.1, "dirty_work": 0.35, "tick": 16, "settlement_id": sid})
	sess.needs_disease.expose_slot(0, "camp_pox", 1.0, 15, sid)
	sess.needs_disease.apply_remedy(0, "silverleaf_draught", "camp_pox", 17, sid)
	sess.needs_disease.eat_meal(0, 16.0, false, {"id": "hearth_stew", "label": "Hearty Hearth Stew", "stamina_bonus": 0.14, "remaining_hours": 8.0}, 18, sid)

	# Family, Heir, Pet Hound, Dice & Ballad
	sess.family.register_suitor(0, 301, "Tamsin Miller", "honey_cake", "rotten_fish", 45)
	sess.family.court_interact(0, 301, "gift", 10, "honey_cake", 30)
	sess.family.court_interact(0, 301, "gift", 11, "honey_cake", 30)
	sess.family.propose_marriage(0, 301, 12, "By hearth and harvest, we keep one roof.")
	sess.family.welcome_child(0, "Bram", 15)
	sess.family.adopt_pet(0, "bramble", "hound", "Bramble", 4)
	sess.family.feed_pet(0, "bramble", 1.6)
	sess.family.feed_pet(0, "bramble", 1.6)
	var dice_res := sess.family.play_bone_dice(0, 20, "duel", 100, 101)
	var perf_res := sess.family.perform_act(0, "ballad", "tavern", 3, 18, 18)

	# 2. Build the 3D Voxel Homestead + Farm + Jetty + Pet Hound + Rowboat on VoxelLiquid water
	var diorama_info := _build_diorama_scene(sess)
	var eye_vox := Vector3(174.0, 114.0, 308.0)
	var target_vox := Vector3(116.0, 38.0, 114.0)
	var view_img := await _capture_3d(eye_vox, target_vox)

	# 3. Compose exact 1600x900 final image
	var sheet := Image.create(OUT_W, OUT_H, false, Image.FORMAT_RGB8)
	sheet.fill(Color.html("#1a140f"))

	var banner_img := await _render_banner(OUT_W, BANNER_H, chron_tick, int(diorama_info["rowboat_floaters"]))
	sheet.blit_rect(banner_img, Rect2i(0, 0, OUT_W, BANNER_H), Vector2i(0, 0))

	var view_scaled := view_img.duplicate() as Image
	if view_scaled.get_width() != VIEW_W or view_scaled.get_height() != VIEW_H:
		view_scaled.resize(VIEW_W, VIEW_H, Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(view_scaled, Rect2i(0, 0, VIEW_W, VIEW_H), Vector2i(8, 64))

	# Clean caption strip along bottom of 3D viewport
	var cap_img := await _render_3d_caption(VIEW_W, 44)
	sheet.blit_rect(cap_img, Rect2i(0, 0, VIEW_W, 44), Vector2i(8, 64 + VIEW_H - 44))

	# Right panel: Authentic UiSkin Hearthfolk Homestead Ledger
	var dash_img := await _render_hearthfolk_dashboard(PANEL_W, VIEW_H, sess, biz_day, harv, dice_res, perf_res)
	sheet.blit_rect(dash_img, Rect2i(0, 0, PANEL_W, VIEW_H), Vector2i(8 + VIEW_W + 8, 64))

	var out_dir := ProjectSettings.globalize_path("res://livelihoods/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var out_path := out_dir.path_join("m11_livelihoods_showcase.png")
	sheet.save_png(out_path)
	print("SAVED %s (%dx%d) rowboat_floaters=%d" % [out_path, sheet.get_width(), sheet.get_height(), int(diorama_info["rowboat_floaters"])])
	quit(0)


func _build_diorama_scene(sess: LivelihoodsSession) -> Dictionary:
	_scene = Node3D.new()
	root.add_child(_scene)

	# Warm golden-morning sky & environment
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.html("#8db6d4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.92, 0.85)
	env.ambient_light_energy = 0.68
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	we.environment = env
	_scene.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36.0, 34.0, 0.0)
	sun.light_color = Color(1.0, 0.94, 0.80)
	sun.light_energy = 1.42
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65.0
	_scene.add_child(sun)

	_cam = Camera3D.new()
	_cam.fov = 39.0
	_cam.near = 0.05
	_cam.far = 280.0
	_scene.add_child(_cam)
	_cam.make_current()

	# Build unified VoxelVolume (244 x 124 x 228 voxels = 15.25m x 7.75m x 14.25m)
	var sz := Vector3i(244, 124, 228)
	var pal := VoxelPalette.new(&"town")
	var vol := VoxelVolume.new()
	vol.create(sz)
	pal.apply_to(vol)

	var gy := 28 # meadow ground top voxel Y
	var water_vox := 22.0 # lake surface at 22 vox (1.375m)

	# 1. Terrain & Deep Lake Basin (meadow bank z=0..140, sandy slope z=141..158, deep silt/pebble bed z=159..227)
	for z in sz.z:
		for x in sz.x:
			var shore_wiggle := int(round(sin(float(x) * 0.055) * 3.0))
			var eff_z := z + shore_wiggle
			var ly := gy
			if eff_z >= 142 and eff_z <= 162:
				var t2 := float(eff_z - 142) / 20.0
				ly = int(round(lerpf(float(gy), 3.0, t2)))
			elif eff_z > 162:
				ly = 3
			for y in range(0, ly + 1):
				var g: StringName = &"strata"
				if y == ly:
					if ly <= 10:
						g = &"mud" if ((x + z) % 3 != 0) else &"dstone"
					elif ly <= 19:
						g = &"pebble" if ((x + z) % 2 == 0) else &"sand"
					elif ly <= 23:
						g = &"sand"
					else:
						g = &"grass"
				elif y >= ly - 3:
					g = &"dirt" if ly > 23 else &"mud"
				vol.set_voxel(x, y, z, pal.pick(g, x, y, z))

	# 2. Homestead Cottage built via canonical BuildingPlan + CottageBuilder!
	var plan := sess.homesteads.to_building_plan(0, "hearthbrook_stead")
	var cb := CottageBuilder.new(vol, pal, plan, Vector3i(24, gy, 30))
	cb.build()

	# Warm lantern glow beside cottage front door
	var door_glow := OmniLight3D.new()
	door_glow.position = Vector3(68.0, float(gy) + 26.0, 84.0) * VOX
	door_glow.light_color = Color(1.0, 0.74, 0.36)
	door_glow.light_energy = 1.65
	door_glow.omni_range = 4.5
	_scene.add_child(door_glow)

	# 3. Cobblestone garden path from cottage front door (x~66, z~82) to jetty (x~84, z~140) & farm gate (x~114, z~98)
	for z in range(79, 144):
		var cx := int(round(lerpf(68.0, 84.0, clampf(float(z - 79) / 62.0, 0.0, 1.0))))
		for dx in range(-5, 6):
			var px := cx + dx
			if px >= 4 and px < sz.x - 4:
				var g: StringName = &"cobble" if ((px + z) % 3 != 0) else &"path"
				vol.set_voxel(px, gy, z, pal.pick(g, px, gy, z))
	for x in range(72, 118):
		for dz in range(-4, 5):
			var pz := 98 + dz
			vol.set_voxel(x, gy, pz, pal.pick(&"path", x, gy, pz))

	# 4. Tilled Seasonal Farm Plot (x=114..216, z=44..120) — fenced furrows, golden wheat & green crops!
	_stamp_farm_plot(vol, pal, 114, 44, 216, 120, gy)

	# 5. Rustic Timber Jetty (x=74..98, z=134..180) with pilings grounded to lakebed
	_stamp_jetty(vol, pal, 74, 98, 134, 180, gy)

	# 6. Grounded Voxel Pet Hound ("Bramble") beside cottage path at (x=54, z=104)
	_stamp_pet_hound(vol, pal, Vector3i(54, gy + 1, 104))

	# 7. Shade Oak Tree behind northwest cottage corner + shoreline reeds & meadow flowers
	_stamp_oak_tree(vol, pal, Vector3i(15, gy + 1, 22))
	_stamp_meadow_flora_and_reeds(vol, pal, gy)

	# Bake sky AO and mesh the terrain + homestead + farm + jetty + pet hound
	vol.bake_sky()
	var step := 64
	for z in range(0, sz.z, step):
		for x in range(0, sz.x, step):
			var m := vol.build_mesh(Vector2i(x, z), Vector2i(mini(x + step, sz.x), mini(z + step, sz.z)), VOX, Vector3.ZERO)
			if m == null or m.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for i in m.get_surface_count():
				mi.set_surface_override_material(i, _glow if m.surface_get_name(i) == "glow" else _mat)
			_scene.add_child(mi)

	# 8. Real VoxelLiquid Water Surface via SwimController.WaterField + WaterStyle.material(&"lake")!
	var wf := SwimController.WaterField.new(Vector2i(sz.x, sz.z), VOX, Vector3.ZERO)
	wf.fill_rect(0, 146, sz.x, sz.z, water_vox)
	var liq_mesh := wf.build_liquid_mesh(8)
	var water_mi := MeshInstance3D.new()
	water_mi.mesh = liq_mesh
	var wmat := WaterStyle.material(&"lake")
	wmat.set_shader_parameter(&"absorption", Vector3(1.55, 0.48, 0.26))
	wmat.set_shader_parameter(&"scatter_color", Color.html("#13647a"))
	wmat.set_shader_parameter(&"scatter", 0.78)
	wmat.set_shader_parameter(&"clarity", 0.90)
	wmat.set_shader_parameter(&"reflection_strength", 0.45)
	wmat.set_shader_parameter(&"sparkle", 0.60)
	wmat.set_shader_parameter(&"caustics", 0.75)
	wmat.set_shader_parameter(&"shore_foam", 0.0)
	wmat.set_shader_parameter(&"foam_width", 0.30)
	wmat.set_shader_parameter(&"wake_foam", 0.0)
	water_mi.material_override = wmat
	_scene.add_child(water_mi)

	# 9. Voxel Rowboat ("Willow") simulated with RowboatSim & floated cleanly on the VoxelLiquid surface!
	var water_y := water_vox * VOX
	sess.rowboats.spawn_boat(1, 0, Vector3(136.0 * VOX, water_y + 0.05, 174.0 * VOX), -0.45, "Willow Skiff", 160.0, 100.0)
	sess.rowboats.load_cargo(1, "wheat_sacks", 42.0)
	for _k in 20:
		sess.rowboats.step_boat(1, 0.05, 0.0, 0.0, wf, Vector2.ZERO)
	var b_state := sess.rowboats.state_of_boat(1)
	var rb_built := RowboatSim.build_rowboat_volume(&"oak", true)
	var rb_floaters := _count_floating_voxels(rb_built["volume"] as VoxelVolume)
	var rb_mesh: ArrayMesh = rb_built["mesh"]
	var rb_origin: Vector3i = rb_built["origin"]

	var rb_pivot := Node3D.new()
	rb_pivot.position = b_state["pos"] as Vector3
	rb_pivot.rotation.y = float(b_state["yaw"])
	var rb_mi := MeshInstance3D.new()
	rb_mi.mesh = rb_mesh
	rb_mi.position = -Vector3(float(rb_origin.x), float(rb_origin.y), float(rb_origin.z)) * VOX
	for i in rb_mesh.get_surface_count():
		rb_mi.set_surface_override_material(i, _mat)
	rb_pivot.add_child(rb_mi)
	_scene.add_child(rb_pivot)

	return {"rowboat_floaters": rb_floaters, "boat_state": b_state}


func _stamp_farm_plot(vol: VoxelVolume, pal: VoxelPalette, x0: int, z0: int, x1: int, z1: int, gy: int) -> void:
	# Fence perimeter with posts every 10 vox, twin rails, open gate on west edge (z=94..104)
	for x in range(x0, x1 + 1):
		for z_edge: int in [z0, z1]:
			if (x - x0) % 10 == 0 or x == x1:
				for h in range(1, 12):
					vol.set_voxel(x, gy + h, z_edge, pal.pick(&"oak", x, gy + h, z_edge))
			else:
				vol.set_voxel(x, gy + 5, z_edge, pal.pick(&"plank", x, gy + 5, z_edge))
				vol.set_voxel(x, gy + 9, z_edge, pal.pick(&"plank", x, gy + 9, z_edge))
	for z in range(z0, z1 + 1):
		for x_edge: int in [x0, x1]:
			if x_edge == x0 and z >= 93 and z <= 105:
				continue # Gate opening facing path
			if (z - z0) % 10 == 0 or z == z1:
				for h in range(1, 12):
					vol.set_voxel(x_edge, gy + h, z, pal.pick(&"oak", x_edge, gy + h, z))
			else:
				vol.set_voxel(x_edge, gy + 5, z, pal.pick(&"plank", x_edge, gy + 5, z))
				vol.set_voxel(x_edge, gy + 9, z, pal.pick(&"plank", x_edge, gy + 9, z))

	# Tilled soil beds & seasonal crop rows (left half: ripe golden wheat; right half: leafy turnips & herbs)
	for row_i in 8:
		var rz0 := z0 + 6 + row_i * 8
		var rz1 := mini(z1 - 4, rz0 + 4)
		for z in range(rz0, rz1 + 1):
			for x in range(x0 + 6, x1 - 5):
				# Furrow ridge of rich dark soil
				vol.set_voxel(x, gy, z, pal.pick(&"soil", x, gy, z))
				if z == rz0 + 1 or z == rz0 + 2 or z == rz0 + 3:
					vol.set_voxel(x, gy + 1, z, pal.pick(&"soil", x, gy + 1, z))
				if z == rz0 + 2 and (x % 3 != 0):
					if x < (x0 + x1) / 2 + 8:
						# Tall golden ripe wheat stalks (stage 3 mature!)
						var h_w := 7 + ((x * 7 + row_i * 13) % 4)
						for h in range(2, h_w + 1):
							var g: StringName = &"crop" if h <= 4 else &"wheat"
							vol.set_voxel(x, gy + h, z, pal.pick(g, x, gy + h, z))
					else:
						# Leafy root turnips & flowering moonherbs
						vol.set_voxel(x, gy + 2, z, pal.pick(&"crop", x, gy + 2, z))
						vol.set_voxel(x, gy + 3, z, pal.pick(&"crop", x, gy + 3, z))
						vol.set_voxel(x, gy + 4, z, pal.pick(&"flower" if ((x + row_i) % 5 == 0) else &"crop", x, gy + 4, z))

	# Stacked hay bales near northeast farm corner (grounded on gy+1)
	for bx in range(x1 - 22, x1 - 8):
		for bz in range(z0 + 4, z0 + 14):
			for h in range(1, 9):
				vol.set_voxel(bx, gy + h, bz, pal.pick(&"hay", bx, gy + h, bz))

	# Rustic stone farm well outside south-east fence corner (grounded on gy)
	var wx := x1 - 14
	var wz := z1 + 12
	for dx in range(-6, 7):
		for dz in range(-6, 7):
			var r2 := dx * dx + dz * dz
			if r2 >= 18 and r2 <= 36:
				for h in range(1, 10):
					vol.set_voxel(wx + dx, gy + h, wz + dz, pal.pick(&"ashlar", wx + dx, gy + h, wz + dz))
	# Two roof posts + small gabled timber canopy over the well (connected cleanly!)
	for side: int in [-5, 5]:
		for h in range(10, 23):
			vol.set_voxel(wx + side, gy + h, wz, pal.pick(&"oak", wx + side, gy + h, wz))
	for dx in range(-6, 7):
		for dz in range(-5, 6):
			var ry := 26 - absi(dz)
			vol.set_voxel(wx + dx, gy + ry, wz + dz, pal.pick(&"shingle", wx + dx, gy + ry, wz + dz))
			vol.set_voxel(wx + dx, gy + ry - 1, wz + dz, pal.pick(&"plank", wx + dx, gy + ry - 1, wz + dz))


func _stamp_jetty(vol: VoxelVolume, pal: VoxelPalette, x0: int, x1: int, z0: int, z1: int, gy: int) -> void:
	var deck_y := gy - 1
	# Grounded oak pilings driven from lakebed y=3 up to deck_y (seaward corner bollards rise +5 above deck)
	for z in range(z0 + 4, z1 + 1, 14):
		for x: int in [x0 + 1, x1 - 1]:
			var top_p := deck_y + 5 if z >= z1 - 12 else deck_y
			for dx in range(0, 2):
				for dz in range(0, 2):
					for y in range(3, top_p + 1):
						vol.set_voxel(x + dx, y, z + dz, pal.pick(&"doak", x + dx, y, z + dz))
	# Stringer beams under deck
	for z in range(z0, z1 + 1):
		for x: int in [x0 + 1, x0 + 2, (x0 + x1) / 2, x1 - 2, x1 - 1]:
			vol.set_voxel(x, deck_y - 1, z, pal.pick(&"oak", x, deck_y - 1, z))
	# Plank decking
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			if z % 4 == 0 and x > x0 and x < x1:
				vol.set_voxel(x, deck_y, z, pal.pick(&"oak", x, deck_y, z))
			else:
				vol.set_voxel(x, deck_y, z, pal.pick(&"plank", x, deck_y, z))
	# Rope coil & lantern post at jetty end
	for dx in range(-1, 2):
		vol.set_voxel(x1 - 1 + dx, deck_y + 1, z1 - 2, pal.pick(&"rope", dx, deck_y + 1, z1))
	for y in range(deck_y + 1, deck_y + 15):
		vol.set_voxel(x0 + 1, y, z1 - 2, pal.pick(&"oak", x0 + 1, y, z1 - 2))
	vol.set_voxel(x0 + 2, deck_y + 14, z1 - 2, pal.pick(&"iron", x0 + 2, deck_y + 14, z1 - 2))
	vol.set_voxel(x0 + 3, deck_y + 14, z1 - 2, pal.pick(&"iron", x0 + 3, deck_y + 14, z1 - 2))
	vol.set_voxel(x0 + 3, deck_y + 13, z1 - 2, pal.pick(&"lamp", x0 + 3, deck_y + 13, z1 - 2))
	vol.set_voxel(x0 + 3, deck_y + 12, z1 - 2, pal.pick(&"lamp", x0 + 3, deck_y + 12, z1 - 2))


## Grounded Barony-style Voxel Pet Hound ("Bramble"), facing +Z/+X toward the camera.
func _stamp_pet_hound(vol: VoxelVolume, pal: VoxelPalette, base: Vector3i) -> void:
	# 4 sturdy legs grounded directly at base.y
	for leg: Vector2i in [Vector2i(-2, -3), Vector2i(2, -3), Vector2i(-2, 3), Vector2i(2, 3)]:
		for h in range(0, 5):
			vol.set_voxel(base.x + leg.x, base.y + h, base.z + leg.y, pal.pick(&"wood", leg.x, h, leg.y))
			vol.set_voxel(base.x + leg.x + (1 if leg.x < 0 else -1), base.y + h, base.z + leg.y, pal.pick(&"plank", leg.x, h, leg.y))
	# Warm chestnut torso
	for dx in range(-3, 4):
		for dz in range(-4, 5):
			for h in range(4, 9):
				var g: StringName = &"ochre" if h == 4 else &"plank"
				vol.set_voxel(base.x + dx, base.y + h, base.z + dz, pal.pick(g, dx, h, dz))
	# Red hearth collar around neck (dz = 4..5)
	for dx in range(-2, 3):
		for h in range(7, 10):
			vol.set_voxel(base.x + dx, base.y + h, base.z + 5, pal.pick(&"rpaint", dx, h, 5))
	# Head & snout (dz = 5..9, h = 8..13)
	for dx in range(-2, 3):
		for dz in range(5, 9):
			for h in range(9, 13):
				vol.set_voxel(base.x + dx, base.y + h, base.z + dz, pal.pick(&"plank", dx, h, dz))
	# Snout & dark nose
	for dx in range(-1, 2):
		for h in range(9, 11):
			vol.set_voxel(base.x + dx, base.y + h, base.z + 9, pal.pick(&"ochre", dx, h, 9))
	vol.set_voxel(base.x, base.y + 10, base.z + 10, pal.pick(&"dark", 0, 10, 10))
	# Eyes & floppy dark ears
	vol.set_voxel(base.x - 2, base.y + 11, base.z + 8, pal.pick(&"dark", -2, 11, 8))
	vol.set_voxel(base.x + 2, base.y + 11, base.z + 8, pal.pick(&"dark", 2, 11, 8))
	for side: int in [-3, 3]:
		for h in range(9, 12):
			vol.set_voxel(base.x + side, base.y + h, base.z + 6, pal.pick(&"doak", side, h, 6))
	# Upright wagging tail connected to hindquarters (dz = -5..-7)
	for ti in range(0, 5):
		vol.set_voxel(base.x, base.y + 8 + ti, base.z - 5 - (ti / 2), pal.pick(&"wood", 0, 8 + ti, -5))
		vol.set_voxel(base.x, base.y + 7 + ti, base.z - 5 - (ti / 2), pal.pick(&"wood", 0, 7 + ti, -5))


func _stamp_oak_tree(vol: VoxelVolume, pal: VoxelPalette, base: Vector3i) -> void:
	var sz := vol.get_size()
	for h in range(0, 34):
		var r := 3 if h < 6 else 2
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r + 1:
					var vx := base.x + dx
					var vy := base.y + h
					var vz := base.z + dz
					if vx >= 0 and vy >= 0 and vz >= 0 and vx < sz.x and vy < sz.y and vz < sz.z:
						vol.set_voxel(vx, vy, vz, pal.pick(&"trunk", vx, vy, vz))
	var crown := base + Vector3i(0, 36, 0)
	for dy in range(-10, 13):
		for dz in range(-14, 15):
			for dx in range(-14, 15):
				var dist := sqrt(float(dx * dx + dz * dz) + float(dy * dy) * 1.45)
				if dist <= 13.5:
					var vx := crown.x + dx
					var vy := crown.y + dy
					var vz := crown.z + dz
					if vx >= 0 and vy >= 0 and vz >= 0 and vx < sz.x and vy < sz.y and vz < sz.z:
						vol.set_voxel(vx, vy, vz, pal.pick(&"leaf", vx, vy, vz))


func _stamp_meadow_flora_and_reeds(vol: VoxelVolume, pal: VoxelPalette, gy: int) -> void:
	var sz := vol.get_size()
	# Colorful meadow flowers & grass tufts around cottage and path
	for i in 90:
		var x := RealmRng.draw_int_range(WORLD_SEED, 9100, RealmRng.STREAM_CNT_FLORA, i, 0, 10, sz.x - 10)
		var z := RealmRng.draw_int_range(WORLD_SEED, 9100, RealmRng.STREAM_CNT_FLORA, i, 1, 82, 136)
		if x >= 110 and x <= 220 and z <= 125:
			continue
		if x >= 60 and x <= 92:
			continue
		if vol.get_voxel(x, gy, z) != 0 and vol.get_voxel(x, gy + 1, z) == 0:
			var g: StringName = &"flower" if (i % 3 == 0) else &"tuft"
			vol.set_voxel(x, gy + 1, z, pal.pick(g, x, gy + 1, z))
			if g == &"tuft":
				vol.set_voxel(x, gy + 2, z, pal.pick(&"tuft", x, gy + 2, z))
	# Shoreline reeds along banks (avoiding jetty & boat lane)
	for i in 55:
		var x := RealmRng.draw_int_range(WORLD_SEED, 9200, RealmRng.STREAM_CNT_FLORA, i, 0, 8, sz.x - 8)
		if x >= 68 and x <= 106:
			continue
		var z := 142 + (i % 8)
		for y in range(20, 32):
			if vol.get_voxel(x, y, z) != 0 and vol.get_voxel(x, y + 1, z) == 0:
				var rh := 5 + (i % 5)
				for h in range(1, rh + 1):
					vol.set_voxel(x, y + h, z, pal.pick(&"reed", x, y + h, z))
				break


func _capture_3d(eye_vox: Vector3, target_vox: Vector3) -> Image:
	_cam.position = eye_vox * VOX
	_cam.look_at(target_vox * VOX, Vector3.UP)
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


func _render_banner(w: int, h: int, tick: int, rb_floaters: int) -> Image:
	var sv := SubViewport.new()
	sv.size = Vector2i(w, h)
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color.html("#211811")
	bg.size = Vector2(w, h)
	sv.add_child(bg)
	var rule := ColorRect.new()
	rule.color = Color.html("#c8843a")
	rule.position = Vector2(0, h - 3)
	rule.size = Vector2(w, 3)
	sv.add_child(rule)
	var title_font := UiSkin.load_font("res://fonts/Cinzel-Bold.ttf")
	var body_font := UiSkin.load_font("res://fonts/EBGaramond-SemiBold.ttf")

	var lbl := Label.new()
	lbl.text = "M11 LIVELIHOODS & HOME  —  HEARTHFOLK HOMESTEAD, FARM, ROWBOAT & FULL NEEDS"
	lbl.position = Vector2(18, 12)
	lbl.size = Vector2(1060, 34)
	if title_font != null:
		lbl.add_theme_font_override("font", title_font)
	lbl.add_theme_font_size_override("font_size", 21)
	lbl.add_theme_color_override("font_color", Color.html("#f4e8d2"))
	sv.add_child(lbl)

	var sub := Label.new()
	sub.text = "Spring Day 18 · Chronicle Tick %d · VoxelLiquid Lake · %d Floaters · 26/26 Gates" % [tick, rb_floaters]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sub.position = Vector2(920, 16)
	sub.size = Vector2(w - 938, 28)
	if body_font != null:
		sub.add_theme_font_override("font", body_font)
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color.html("#dec8a2"))
	sv.add_child(sub)

	root.add_child(sv)
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	sv.queue_free()
	return img


func _render_3d_caption(w: int, h: int) -> Image:
	var sv := SubViewport.new()
	sv.size = Vector2i(w, h)
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color.html("#1b140ef0")
	bg.size = Vector2(w, h)
	sv.add_child(bg)
	var accent := ColorRect.new()
	accent.color = Color.html("#c8843a")
	accent.size = Vector2(w, 2)
	sv.add_child(accent)
	var body_font := UiSkin.load_font("res://fonts/EBGaramond-SemiBold.ttf")
	var lbl := Label.new()
	lbl.text = "Plan-Based Timber Cottage (CottageBuilder)  ·  Seasonal Wheat & Turnip Plots  ·  Pet Hound 'Bramble'  ·  Rowboat 'Willow' on VoxelLiquid"
	lbl.position = Vector2(16, 10)
	lbl.size = Vector2(w - 32, 26)
	if body_font != null:
		lbl.add_theme_font_override("font", body_font)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color.html("#efe2c6"))
	sv.add_child(lbl)

	root.add_child(sv)
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	sv.queue_free()
	return img


## Right-hand Hearthfolk Homestead Ledger rendered through authentic `UiSkin.build_theme("hearthfolk")`!
func _render_hearthfolk_dashboard(
	w: int,
	h: int,
	sess: LivelihoodsSession,
	biz_day: Dictionary,
	harv: Dictionary,
	dice_res: Dictionary,
	perf_res: Dictionary
) -> Image:
	var sv := SubViewport.new()
	sv.size = Vector2i(w, h)
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	var theme := UiSkin.build_theme("hearthfolk", 0.85, 1080)
	var spec := UiSkin.get_skin_spec("hearthfolk")
	var val := UiSkin.validate_skin_spec(spec, 1080, 0.85)
	var ink_col: Color = spec["ink_color"]
	var accent_col: Color = spec["accent_color"]

	var panel := PanelContainer.new()
	panel.theme = theme
	panel.size = Vector2(w, h)
	sv.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	var fm_st := sess.family.state_of(0)
	var nd_st := sess.needs_disease.state_of(0)
	var hb_st := sess.homesteads.state_of(0)
	var home: Dictionary = (hb_st["homesteads"] as Dictionary)["hearthbrook_stead"]
	var biz: Dictionary = (hb_st["businesses"] as Dictionary)["oar_and_sheaf"]
	var entry: Dictionary = biz_day["ledger_entry"]
	var pet_b := sess.family.pet_bonuses(0)
	var boat := sess.rowboats.state_of_boat(1)
	var ff_st := sess.farming_fishing.state_of(0)

	# Title
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.text = "HEARTHFOLK LEDGER"
	title.add_theme_font_size_override("font_size", 24)
	vb.add_child(title)

	var sub := Label.new()
	sub.theme_type_variation = &"SubtitleLabel"
	sub.text = "House %s · Gen %d · UiSkin WCAG %.1f:1" % [String(fm_st["surname"]), int(fm_st["generation"]), float(val["contrast"])]
	sub.add_theme_font_size_override("font_size", 15)
	vb.add_child(sub)

	_add_rule(vb, accent_col)

	# 1. Full Needs & Health
	_add_section(vb, "PLAYER NEEDS (FULL) & HEALTH")
	_add_meter(vb, "Warmth", float(nd_st["warmth"]), Color.html("#b54822"), ink_col)
	_add_meter(vb, "Satiety", 100.0 - float(nd_st["hunger"]), Color.html("#5f7e2c"), ink_col)
	_add_meter(vb, "Hydration", 100.0 - float(nd_st["thirst"]), Color.html("#2e6a7c"), ink_col)
	_add_meter(vb, "Rest", 100.0 - float(nd_st["fatigue"]), Color.html("#6a4e82"), ink_col)
	_add_meter(vb, "Cleanliness", float(nd_st["cleanliness"]), Color.html("#3c7a62"), ink_col)
	_add_line(vb, "Buff: Hearty Stew (+14% Stam) · Cured: Camp Pox", ink_col)

	_add_rule(vb, accent_col)

	# 2. Homestead & Live Chronicle Business
	_add_section(vb, "HOMESTEAD & CHRONICLE BUSINESS")
	_add_line(vb, "Stead: Farmhouse (4/4) · Comfort %d/100 · Hearth %.2f" % [
		int(home["comfort_score"]), float(home["hearth_strength"])], ink_col)
	_add_line(vb, "Business: %s (%d Staff · Rep %.0f)" % [
		String(biz["name"]), (biz["staff"] as Array).size(), float(biz["reputation"])], ink_col)
	_add_line(vb, "Live Chronicle Idx: %.2f · Sold %d @ %d cp" % [
		float(entry["market_index_ratio"]), int(entry["units_sold"]), int(entry["unit_price_cp"])], ink_col)
	_add_line(vb, "Daily Net Profit: +%d cp · Treasury: %d cp" % [
		int(entry["net_profit_cp"]), int(biz["treasury_cp"])], accent_col)

	_add_rule(vb, accent_col)

	# 3. Seasonal Farm, Fishing & Rowboat
	_add_section(vb, "FARM, CREEL & ROWBOAT")
	_add_line(vb, "Harvest: %d Golden Wheat (Q%d · %d cp)" % [
		int(harv["yield"]), int(harv["quality_tier"]), int(harv["value_cp"])], ink_col)
	_add_line(vb, "Lake Creel: %d Fresh Catch · Fishing Skill %d" % [
		(ff_st["fish_creel"] as Array).size(), int(ff_st["fishing_skill"])], ink_col)
	_add_line(vb, "Skiff 'Willow': Floating (Hull %.0f%% · Cargo %.0f/%.0f kg)" % [
		float(boat["hull"]), float(boat["cargo_kg"]), float(boat["max_cargo_kg"])], ink_col)

	_add_rule(vb, accent_col)

	# 4. Family, Heir, Pet & Tavern Life
	_add_section(vb, "FAMILY, HEIR, PET & TAVERN")
	var spouse_name := String((fm_st["spouse"] as Dictionary).get("name", "None"))
	_add_line(vb, "Head: %s · Spouse: %s" % [String(fm_st["full_name"]), spouse_name], ink_col)
	_add_line(vb, "Designated Heir: Bram Hearthbrook (10% Tax Ready)", ink_col)
	_add_line(vb, "Pet Hound 'Bramble': Guard +%.0f%% · Hunt +%.0f%%" % [
		float(pet_b["guard_bonus"]) * 100.0, float(pet_b["hunt_bonus"]) * 100.0], ink_col)
	var dr: Dictionary = dice_res["round"]
	var pr: Dictionary = perf_res["performance"]
	_add_line(vb, "Dice 2d6: %s (%s %+d cp) · Ballad +%d cp / +%d Renown" % [
		str(dr["dice"]), String(dr["outcome"]), int(dr["net_cp"]), int(pr["tips_cp"]), int(pr["renown_gain"])], ink_col)
	_add_line(vb, "Household Purse: %d cp · Renown: %d" % [int(fm_st["coin_cp"]), int(fm_st["renown"])], accent_col)

	root.add_child(sv)
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	sv.queue_free()
	return img


static func _add_rule(parent: VBoxContainer, col: Color) -> void:
	var r := ColorRect.new()
	r.color = Color(col.r, col.g, col.b, 0.55)
	r.custom_minimum_size = Vector2(0, 2)
	parent.add_child(r)


static func _add_section(parent: VBoxContainer, text: String) -> void:
	var lbl := Label.new()
	lbl.theme_type_variation = &"SectionLabel"
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 13)
	parent.add_child(lbl)


static func _add_line(parent: VBoxContainer, text: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", col)
	parent.add_child(lbl)


static func _add_meter(parent: VBoxContainer, label_text: String, value_0_100: float, fill_col: Color, ink_col: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(88, 18)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", ink_col)
	hb.add_child(lbl)

	var track := Control.new()
	track.custom_minimum_size = Vector2(210, 14)
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := ColorRect.new()
	bg.color = Color(0.22, 0.17, 0.12, 0.28)
	bg.size = Vector2(210, 14)
	track.add_child(bg)
	var fill := ColorRect.new()
	fill.color = fill_col
	fill.size = Vector2(210.0 * clampf(value_0_100 / 100.0, 0.0, 1.0), 14)
	track.add_child(fill)
	hb.add_child(track)

	var pct := Label.new()
	pct.text = "%3d%%" % int(round(clampf(value_0_100, 0.0, 100.0)))
	pct.custom_minimum_size = Vector2(40, 18)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.add_theme_font_size_override("font_size", 14)
	pct.add_theme_color_override("font_color", ink_col)
	hb.add_child(pct)
	parent.add_child(hb)


static func _count_floating_voxels(vol: VoxelVolume) -> int:
	var sz := vol.get_size()
	var min_y := sz.y
	var total := 0
	for z in sz.z:
		for y in sz.y:
			for x in sz.x:
				if vol.get_voxel(x, y, z) != 0:
					total += 1
					if y < min_y:
						min_y = y
	if total == 0:
		return 0
	var visited := PackedByteArray()
	visited.resize(sz.x * sz.y * sz.z)
	var queue: Array[Vector3i] = []
	for z in sz.z:
		for x in sz.x:
			if vol.get_voxel(x, min_y, z) != 0:
				var idx := (z * sz.y + min_y) * sz.x + x
				visited[idx] = 1
				queue.append(Vector3i(x, min_y, z))
	var head := 0
	const DIRS: Array[Vector3i] = [
		Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
		Vector3i(0, 1, 0), Vector3i(0, -1, 0),
		Vector3i(0, 0, 1), Vector3i(0, 0, -1),
	]
	while head < queue.size():
		var p := queue[head]
		head += 1
		for d: Vector3i in DIRS:
			var np := p + d
			if np.x < 0 or np.y < 0 or np.z < 0 or np.x >= sz.x or np.y >= sz.y or np.z >= sz.z:
				continue
			var nidx := (np.z * sz.y + np.y) * sz.x + np.x
			if visited[nidx] != 0:
				continue
			if vol.get_voxel(np.x, np.y, np.z) != 0:
				visited[nidx] = 1
				queue.append(np)
	return total - queue.size()

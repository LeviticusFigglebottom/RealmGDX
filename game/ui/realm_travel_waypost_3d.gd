class_name RealmTravelWaypost3D
extends Node3D
## Wave 9B — Grounded 4-Arm Timber-and-Iron Cross-Realm Waypost Signpost (3D Prop).
##
## Spawns a handcrafted voxel-aesthetic directional fingerpost signpost with:
##   - Stepped cut-stone plinth & mossy verge curbstone seated flush on terrain/floor Y
##   - Heavy chamfered oak mast with forged iron collar bands, rivets & finial weathervane
##   - 4 staggered carved timber directional fingerpost arms pointing to all 4 playable realms
##     (The Living Valley, Belorgard Hamlet, The Sunken Flagon Inn, The Sunken Vault Dungeon)
##   - Wrought-iron lantern bracket with warm glowing amber wayfarer lantern & soft fill light
##   - Waist-height parchment carriage schedule box & brass crossroads plaque
##
## Strictly visual (ZERO physics collision bodies — never alters scene collision counts or nav),
## strictly deterministic (ZERO raw RNG, ZERO player singletons, ZERO raw input tokens),
## and 100% idempotent 0-orphan teardown via `teardown()`.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PropBakerT := preload("res://world/prop_baker.gd")

const WAYPOST_ARMS: Array[Dictionary] = [
	{
		"scene_id": "valley",
		"title": "travel.the_living_valley_2",
		"sub": "travel.open_world_meadow_road",
		"y": 2.46,
		"yaw_deg": -24.0,
		"length": 1.04,
		"crest_hex": "#c8963e",
		"dark_crest_hex": "#b0863a",
	},
	{
		"scene_id": "hamlet",
		"title": "",  # filled from RealmTravelSignpost.HAMLET_TITLE by _arm_title()
		"sub": "travel.n_3_leagues_village_green",
		"y": 2.14,
		"yaw_deg": 28.0,
		"length": 1.00,
		"crest_hex": "#4a8052",
		"dark_crest_hex": "#4f7a58",
	},
	{
		"scene_id": "inn",
		"title": "travel.the_sunken_flagon",
		"sub": "travel.n_2_leagues_taproom_hearth",
		"y": 1.82,
		"yaw_deg": -152.0,
		"length": 0.98,
		"crest_hex": "#b8562e",
		"dark_crest_hex": "#a8522d",
	},
	{
		"scene_id": "dungeon",
		"title": "travel.the_sunken_vault",
		"sub": "travel.n_5_leagues_dark_crypt",
		"y": 1.50,
		"yaw_deg": 146.0,
		"length": 0.96,
		"crest_hex": "#8c3330",
		"dark_crest_hex": "#a43e3a",
	},
]

const INTERACT_RADIUS_M := 3.6
## The valley's waypost (world metres): Belorgard square's east edge, on the highroad's north verge.
const VALLEY_POST_XZ := Vector2(23.5, -7.75)
const VALLEY_POST_YAW_DEG := 0.0
const VAULT_POST_VOX := Vector2i(52, 246)     # the Sunken Vault: entrance tunnel, north side, past the stair foot
const VAULT_POST_YAW_DEG := 90.0

var current_scene_id: String = "valley"
var dark_register: bool = false
var grounded_position: Vector3 = Vector3.ZERO
var grounded_ok: bool = false

var _prop_root: Node3D = null
var _world_labels: Array[Label3D] = []
var _lantern_light: OmniLight3D = null
var _built: bool = false


func _ready() -> void:
	name = "RealmTravelWaypost3D"


func _exit_tree() -> void:
	teardown()


## Computes a verified, non-blocking, grounded perimeter position for the 3D Waypost in any realm.
static func compute_grounded_placement(scene_id: String, world_inst: Node) -> Dictionary:
	var sid := scene_id.strip_edges().to_lower()
	if world_inst == null or not is_instance_valid(world_inst):
		return {"ok": false, "position": Vector3.ZERO, "yaw_deg": 0.0, "grounded": false, "scene_id": sid}

	match sid:
		"valley":
			# P1 perf/declutter (owner playtest 12-16): not in the middle of Belorgard's square any more. A grounded
			# signpost on the north verge of the East Caravan Highroad where it leaves the square, 2 m off the road's
			# edge, clear of stall_b, the granary and cottage_e; the player walks to it.
			var vw: Variant = world_inst.get("world")
			if vw != null and is_instance_valid(vw) and vw.has_method(&"ground_y_at"):
				var px := VALLEY_POST_XZ.x
				var pz := VALLEY_POST_XZ.y
				var wpos := Vector3(px, float(vw.call(&"ground_y_at", px, pz)), pz)
				return {
					"ok": wpos.is_finite(),
					"position": wpos,
					"yaw_deg": VALLEY_POST_YAW_DEG,
					"grounded": wpos.is_finite(),
					"scene_id": sid,
				}
			return {"ok": true, "position": Vector3(VALLEY_POST_XZ.x, 2.3125, VALLEY_POST_XZ.y), "yaw_deg": VALLEY_POST_YAW_DEG, "grounded": true, "scene_id": sid}

		"hamlet":
			var hw: Variant = world_inst.get("world")
			var hdict: Variant = world_inst.get("hamlet")
			if hw != null and is_instance_valid(hw) and hw.has_method(&"world_pos"):
				var base_sp := Vector3i(256, 37, 256)
				if hdict is Dictionary and (hdict as Dictionary).get("anchors") is Dictionary:
					var anch: Dictionary = (hdict as Dictionary)["anchors"] as Dictionary
					if anch.get("spawn_road") is Vector3i:
						base_sp = anch["spawn_road"] as Vector3i
				var hnx := int(hw.get("nx")) if hw.get("nx") != null else 512
				var hnz := int(hw.get("nz")) if hw.get("nz") != null else 512
				var hcell := hamlet_post_cell(base_sp)
				var hx := clampi(hcell.x, 16, maxi(16, hnx - 16))
				var hz := clampi(hcell.y, 16, maxi(16, hnz - 16))
				var hy := base_sp.y
				var hground: Variant = hw.get("ground")
				if hground is PackedInt32Array and not (hground as PackedInt32Array).is_empty():
					var hidx := hz * hnx + hx
					if hidx >= 0 and hidx < (hground as PackedInt32Array).size():
						var sy := int((hground as PackedInt32Array)[hidx])
						if sy > 0:
							hy = sy + 1
				var wpos_h: Vector3 = hw.call(&"world_pos", Vector3(float(hx) + 0.5, float(hy), float(hz) + 0.5))
				return {
					"ok": wpos_h.is_finite(),
					"position": wpos_h,
					"yaw_deg": -24.0,
					"grounded": wpos_h.is_finite(),
					"scene_id": sid,
					"voxel": Vector3i(hx, hy, hz),
				}
			return {"ok": true, "position": Vector3(2.2, 2.3125, 1.8), "yaw_deg": -24.0, "grounded": true, "scene_id": sid}

		"inn":
			# P1 declutter (owner playtest 12-16): no waypost inside the Sunken Flagon; travel from the inn is by its
			# door (F7 still opens the route overlay).
			return {"ok": false, "position": Vector3.ZERO, "yaw_deg": 0.0, "grounded": false, "scene_id": sid, "reason": "travel_by_door"}

		"dungeon":
			# At the stair head: in the entrance tunnel (DungeonBuilder.TUNNEL_A) a few steps on from where the
			# stair lets the player down, against its north wall, so it reads as the way-marker of the way in and
			# not as a prop in the hall (lane scenes, round seven).
			if world_inst.has_method(&"vpos"):
				var floor_y := 48.0
				var scfg: Variant = world_inst.get("scene_config")
				if scfg != null and scfg.get("floor_y") != null:
					floor_y = float(scfg.get("floor_y"))
				var wpos_d: Vector3 = world_inst.call(&"vpos", Vector3(VAULT_POST_VOX.x + 0.5, floor_y, VAULT_POST_VOX.y + 0.5))
				return {
					"ok": wpos_d.is_finite(),
					"position": wpos_d,
					"yaw_deg": VAULT_POST_YAW_DEG,
					"grounded": wpos_d.is_finite(),
					"scene_id": sid,
					"voxel": Vector3i(VAULT_POST_VOX.x, int(floor_y), VAULT_POST_VOX.y),
				}
			return {"ok": true, "position": Vector3(-2.4, 3.0, 0.4), "yaw_deg": -36.0, "grounded": true, "scene_id": sid}

		_:
			return {"ok": false, "position": Vector3.ZERO, "yaw_deg": 0.0, "grounded": false, "scene_id": sid}


## Builds and grounds the 4-arm Cross-Realm Waypost at `world_pos` with the active realm register.
func build_waypost(
	scene_id: String,
	world_pos: Vector3,
	yaw_deg: float = 0.0,
	build_visuals: bool = true
) -> Dictionary:
	teardown()
	current_scene_id = scene_id.strip_edges().to_lower()
	dark_register = (current_scene_id == "dungeon")
	grounded_position = world_pos
	grounded_ok = world_pos.is_finite()
	position = world_pos
	rotation_degrees = Vector3(0.0, yaw_deg, 0.0)

	if build_visuals:
		_build_geometry()

	_built = true
	return {
		"ok": grounded_ok,
		"scene_id": current_scene_id,
		"dark_register": dark_register,
		"position": grounded_position,
		"yaw_deg": yaw_deg,
		"arm_count": WAYPOST_ARMS.size(),
		"visuals_built": build_visuals,
	}


## The hamlet post's cell (x, z) beside the road's spawn point; the hamlet's stations keep clear of it.
static func hamlet_post_cell(spawn_road: Vector3i) -> Vector2i:
	return Vector2i(spawn_road.x + 22, spawn_road.z + 18)


## Returns true if `query_pos` is within interaction reach of the grounded Waypost.
func is_near_point(query_pos: Vector3, radius_m: float = INTERACT_RADIUS_M) -> bool:
	if not grounded_ok:
		return false
	var d := Vector2(query_pos.x - grounded_position.x, query_pos.z - grounded_position.z).length()
	return d <= radius_m and absf(query_pos.y - grounded_position.y) <= 3.0


func get_world_position() -> Vector3:
	return grounded_position


func set_world_labels_visible(vis: bool) -> void:
	for lbl: Label3D in _world_labels:
		if is_instance_valid(lbl):
			lbl.visible = vis


func set_lantern_energy(energy: float) -> void:
	if _lantern_light != null and is_instance_valid(_lantern_light):
		_lantern_light.light_energy = maxf(0.0, energy)


## Idempotent 0-orphan teardown freeing every procedural mesh, label, and light immediately.
func teardown() -> void:
	_world_labels.clear()
	_lantern_light = null
	if _prop_root != null and is_instance_valid(_prop_root):
		if _prop_root.get_parent() != null:
			_prop_root.get_parent().remove_child(_prop_root)
		_prop_root.free()
	_prop_root = null
	for ch: Node in get_children():
		remove_child(ch)
		ch.free()
	_built = false


# ==============================================================================
# Handcrafted 4-Arm Timber & Iron Waypost Geometry Construction
# ==============================================================================

func _build_geometry() -> void:
	_prop_root = Node3D.new()
	_prop_root.name = "WaypostVisualRoot"
	add_child(_prop_root)

	var mat_stone_base := _make_mat(
		Color("#44474e") if dark_register else Color("#787166"),
		0.94, 0.02
	)
	var mat_stone_trim := _make_mat(
		Color("#5a5d66") if dark_register else Color("#958c7d"),
		0.90, 0.03
	)
	var mat_moss := _make_mat(
		Color("#2e3e36") if dark_register else Color("#4f6b3a"),
		0.96, 0.0
	)
	var mat_oak := _make_mat(
		Color("#3c3029") if dark_register else Color("#5e3f27"),
		0.86, 0.02
	)
	var mat_oak_plank := _make_mat(
		Color("#4c3c31") if dark_register else Color("#7a5434"),
		0.84, 0.02
	)
	var mat_oak_dark := _make_mat(
		Color("#2c221d") if dark_register else Color("#422b19"),
		0.88, 0.04
	)
	var mat_iron := _make_mat(Color("#2a2c30"), 0.56, 0.78)
	var mat_brass := _make_mat(Color("#c49a45"), 0.42, 0.72)
	var mat_parchment := _make_mat(Color("#e8dbc0"), 0.88, 0.0)
	var mat_lantern_glow := _make_mat(
		Color("#ffb454") if not dark_register else Color("#f28b3c"),
		0.25, 0.0, 2.6
	)

	# 1. Stepped Cut-Stone Plinth & Cobble Verge Apron (seated flush at y = 0.0!)
	_add_box(_prop_root, Vector3(0.84, 0.10, 0.84), Vector3(0.0, 0.05, 0.0), mat_stone_base)
	_add_box(_prop_root, Vector3(0.62, 0.24, 0.62), Vector3(0.0, 0.22, 0.0), mat_stone_trim)
	_add_box(_prop_root, Vector3(0.68, 0.07, 0.68), Vector3(0.0, 0.375, 0.0), mat_stone_base)
	# Corner mossy verge stones flanking the plinth
	_add_box(_prop_root, Vector3(0.24, 0.14, 0.22), Vector3(-0.44, 0.07, 0.30), mat_stone_base, Vector3(0.0, 14.0, 0.0))
	_add_box(_prop_root, Vector3(0.20, 0.10, 0.18), Vector3(0.42, 0.05, -0.28), mat_stone_trim, Vector3(0.0, -22.0, 0.0))
	_add_box(_prop_root, Vector3(0.16, 0.04, 0.16), Vector3(-0.34, 0.12, 0.34), mat_moss)
	_add_box(_prop_root, Vector3(0.14, 0.04, 0.14), Vector3(0.32, 0.12, 0.32), mat_moss)

	# Forged iron corner anchor straps & brass crossroads plaque on plinth
	for sx: float in [-0.26, 0.26]:
		for sz: float in [-0.26, 0.26]:
			_add_box(_prop_root, Vector3(0.05, 0.28, 0.05), Vector3(sx, 0.24, sz), mat_iron)
	_add_box(_prop_root, Vector3(0.34, 0.14, 0.03), Vector3(0.0, 0.22, 0.325), mat_brass)
	_add_box(_prop_root, Vector3(0.34, 0.14, 0.03), Vector3(0.0, 0.22, -0.325), mat_brass)

	# 2. Chamfered Heavy Oak Mast & Forged Iron Collar Bands
	_add_box(_prop_root, Vector3(0.20, 2.46, 0.20), Vector3(0.0, 1.64, 0.0), mat_oak)
	# Vertical chamfered corner strips for handcrafted timber profile
	_add_box(_prop_root, Vector3(0.22, 0.34, 0.22), Vector3(0.0, 0.58, 0.0), mat_oak_dark)
	for collar_y: float in [0.46, 0.78, 1.32, 2.66, 2.86]:
		_add_box(_prop_root, Vector3(0.23, 0.055, 0.23), Vector3(0.0, collar_y, 0.0), mat_iron)
	# Finial timber cap & brass compass-needle finial
	_add_box(_prop_root, Vector3(0.28, 0.06, 0.28), Vector3(0.0, 2.91, 0.0), mat_oak_dark)
	_add_box(_prop_root, Vector3(0.22, 0.08, 0.22), Vector3(0.0, 2.98, 0.0), mat_iron)
	_add_box(_prop_root, Vector3(0.07, 0.22, 0.07), Vector3(0.0, 3.12, 0.0), mat_brass)
	_add_box(_prop_root, Vector3(0.30, 0.03, 0.03), Vector3(0.0, 3.16, 0.0), mat_brass)
	_add_box(_prop_root, Vector3(0.03, 0.03, 0.30), Vector3(0.0, 3.16, 0.0), mat_brass)

	# 3. Waist-Height Carriage Schedule Notice Box on Post Front
	var box_holder := Node3D.new()
	box_holder.name = "CarriageScheduleBox"
	box_holder.position = Vector3(0.0, 1.06, 0.14)
	_prop_root.add_child(box_holder)
	_add_box(box_holder, Vector3(0.32, 0.36, 0.08), Vector3(0.0, 0.0, 0.0), mat_oak_dark)
	_add_box(box_holder, Vector3(0.26, 0.28, 0.03), Vector3(0.0, 0.0, 0.042), mat_parchment)
	_add_box(box_holder, Vector3(0.38, 0.05, 0.14), Vector3(0.0, 0.20, 0.02), mat_iron, Vector3(14.0, 0.0, 0.0))
	_add_box(box_holder, Vector3(0.05, 0.05, 0.02), Vector3(0.0, -0.09, 0.058), _make_mat(Color("#8a2622"), 0.55, 0.05))

	# 4. Wrought-Iron Lantern Bracket & Hanging Amber Wayfarer Lantern
	var lantern_arm := Node3D.new()
	lantern_arm.name = "WayfarerLanternArm"
	lantern_arm.position = Vector3(0.0, 2.74, 0.0)
	lantern_arm.rotation_degrees = Vector3(0.0, -162.0, 0.0)
	_prop_root.add_child(lantern_arm)
	_add_box(lantern_arm, Vector3(0.56, 0.045, 0.045), Vector3(0.28, 0.0, 0.0), mat_iron)
	_add_box(lantern_arm, Vector3(0.34, 0.035, 0.035), Vector3(0.16, -0.11, 0.0), mat_iron, Vector3(0.0, 0.0, 34.0))
	_add_box(lantern_arm, Vector3(0.03, 0.14, 0.03), Vector3(0.52, -0.09, 0.0), mat_iron)
	# Lantern cap, base, corner mullions & glowing amber glass core
	_add_box(lantern_arm, Vector3(0.20, 0.05, 0.20), Vector3(0.52, -0.18, 0.0), mat_iron)
	_add_box(lantern_arm, Vector3(0.14, 0.04, 0.14), Vector3(0.52, -0.14, 0.0), mat_brass)
	_add_box(lantern_arm, Vector3(0.14, 0.22, 0.14), Vector3(0.52, -0.31, 0.0), mat_lantern_glow)
	_add_box(lantern_arm, Vector3(0.19, 0.04, 0.19), Vector3(0.52, -0.43, 0.0), mat_iron)
	for lx: float in [-0.075, 0.075]:
		for lz: float in [-0.075, 0.075]:
			_add_box(lantern_arm, Vector3(0.022, 0.24, 0.022), Vector3(0.52 + lx, -0.31, lz), mat_iron)

	_lantern_light = OmniLight3D.new()
	_lantern_light.name = "WayfarerLanternGlow"
	_lantern_light.light_color = Color("#ffbd66") if not dark_register else Color("#f29648")
	_lantern_light.light_energy = 1.65
	_lantern_light.omni_range = 5.5
	_lantern_light.shadow_enabled = false
	_lantern_light.position = Vector3(0.52, -0.31, 0.0)
	lantern_arm.add_child(_lantern_light)

	# 5. Four Carved Pointed Timber Fingerpost Arms (One Per Playable Realm!)
	var label_font := UiSkin.load_font(UiSkin.FONT_TITLE_CINZEL)
	for arm_spec: Dictionary in ScreenWords.said(WAYPOST_ARMS):
		_build_fingerpost_arm(arm_spec, mat_oak_plank, mat_oak_dark, mat_iron, mat_brass, label_font)
	_bake_boxes(_prop_root)


## The post is authored as ~80 boxes, each its own material. As separate MeshInstance3Ds that is one draw per
## box per pass, plus one per shadow cascade it falls in: about 395 draw calls at the Belorgard crossroads
## (docs/visual-audit/BASELINE.md section 5). world/prop_baker.gd merges every box into one mesh with one surface
## whose vertices carry each box's own material (colour, roughness, metallic, glow), so the whole post costs a
## handful of draws and looks as authored. The labels and the lantern light stay as they are.
func _bake_boxes(root: Node3D) -> void:
	PropBakerT.bake_owned(root, self)
	for lbl: Label3D in _world_labels:
		lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_fingerpost_arm(
	spec: Dictionary,
	mat_plank: StandardMaterial3D,
	mat_trim: StandardMaterial3D,
	mat_iron: StandardMaterial3D,
	mat_brass: StandardMaterial3D,
	label_font: Font
) -> void:
	var arm_id := String(spec["scene_id"])
	var is_here := (arm_id == current_scene_id)
	var arm_len := float(spec["length"])
	var arm_y := float(spec["y"])
	var yaw_deg := float(spec["yaw_deg"])
	var crest_hex := String(spec["dark_crest_hex"] if dark_register else spec["crest_hex"])
	var mat_crest := _make_mat(Color.html(crest_hex), 0.72, 0.12)

	var arm_node := Node3D.new()
	arm_node.name = "WaypostArm_%s" % arm_id
	arm_node.position = Vector3(0.0, arm_y, 0.0)
	arm_node.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	_prop_root.add_child(arm_node)

	# Iron mounting bracket strap around mast
	_add_box(arm_node, Vector3(0.24, 0.22, 0.24), Vector3(0.0, 0.0, 0.0), mat_iron)

	# Main carved wooden signpost blade extending along +X
	var blade_x := 0.10 + arm_len * 0.5
	_add_box(arm_node, Vector3(arm_len, 0.21, 0.055), Vector3(blade_x, 0.0, 0.0), mat_plank)
	# Top & bottom dark timber rails for crisp silhouette
	_add_box(arm_node, Vector3(arm_len - 0.04, 0.025, 0.068), Vector3(blade_x, 0.105, 0.0), mat_trim)
	_add_box(arm_node, Vector3(arm_len - 0.04, 0.025, 0.068), Vector3(blade_x, -0.105, 0.0), mat_trim)

	# Colour-coded realm crest strip near mast end + iron bracket rivets
	_add_box(arm_node, Vector3(0.09, 0.19, 0.064), Vector3(0.18, 0.0, 0.0), mat_crest)
	_add_box(arm_node, Vector3(0.04, 0.16, 0.072), Vector3(0.11, 0.0, 0.0), mat_brass if is_here else mat_iron)

	# Pointed stepped wooden arrowhead tip at +X end
	var tip_base_x := 0.10 + arm_len
	_add_box(arm_node, Vector3(0.10, 0.16, 0.052), Vector3(tip_base_x + 0.04, 0.0, 0.0), mat_crest if is_here else mat_plank)
	_add_box(arm_node, Vector3(0.09, 0.10, 0.048), Vector3(tip_base_x + 0.11, 0.0, 0.0), mat_crest)
	_add_box(arm_node, Vector3(0.07, 0.045, 0.044), Vector3(tip_base_x + 0.17, 0.0, 0.0), mat_brass if is_here else mat_iron)

	# Crisp double-sided upright Label3D carved into front (+Z) & back (-Z) faces of plank
	var badge_suffix := ", here" if is_here else ""
	var label_txt := "%s%s\n%s" % [_arm_title(spec), badge_suffix, _arm_sub(spec)]
	for side_sign: float in [1.0, -1.0]:
		var lbl := Label3D.new()
		lbl.name = "ArmLabel_%s_%s" % [arm_id, "F" if side_sign > 0.0 else "B"]
		lbl.text = label_txt
		lbl.pixel_size = 0.0020
		lbl.font_size = 24
		lbl.outline_size = 6
		lbl.modulate = Color("#fff3d4") if is_here else Color("#f2e5c8")
		lbl.outline_modulate = Color("#1e150e")
		if label_font != null:
			lbl.font = label_font
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.position = Vector3(blade_x + 0.04, 0.0, side_sign * 0.036)
		lbl.rotation_degrees = Vector3(0.0, 0.0 if side_sign > 0.0 else 180.0, 0.0)
		lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		arm_node.add_child(lbl)
		_world_labels.append(lbl)


## The arm's second line with the distance counted from where this post stands (RealmTravelSignpost's road legs),
## not from the valley: in the hamlet the Flagon is 4 leagues off; the arm of the place itself (marked [HERE]) gives no distance.
## The hamlet's arm takes its name from the one field in RealmTravelSignpost; the others carry their own.
func _arm_title(spec: Dictionary) -> String:
	if String(spec["scene_id"]) == "hamlet":
		return RealmTravelSignpost.HAMLET_TITLE.to_upper()
	return String(spec["title"])


func _arm_sub(spec: Dictionary) -> String:
	var sub := String(spec["sub"])
	var parts := sub.split(" · ", true, 1)
	var place := parts[1] if parts.size() > 1 else sub
	var arm_id := String(spec["scene_id"])
	if arm_id == current_scene_id:
		return place
	var legs: Dictionary = ScreenWords.said(RealmTravelSignpost.ROUTE_LEG_SPECS)
	var leg: Dictionary = legs.get("%s:%s" % [current_scene_id, arm_id], legs.get("%s:%s" % [arm_id, current_scene_id], {}))
	if leg.is_empty():
		return sub
	var n := int(leg.get("leagues", 0))
	return ScreenWords.w("travel.league", {"n": n, "n2": "" if n == 1 else "s", "place": place})


static func _make_mat(col: Color, rough: float = 0.88, metal: float = 0.0, emit_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_energy
	return m


static func _add_box(
	parent: Node3D,
	sz: Vector3,
	pos: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = sz
	mi.mesh = bx
	mi.material_override = mat
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

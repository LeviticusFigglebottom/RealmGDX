extends Node3D
## Everything that can appear suddenly in play, met once behind the loading card, so that no frame of play waits while the
## driver builds a pipeline for it.
##
## What the engine does by itself (4.4 and later): it builds the pipelines of whatever stands in the scene, seen or hidden, in the
## background, as soon as a 3D frame is drawn. It cannot know of a drop of blood that is made at the first blow: that frame waits.
## And it foresees one number of samples, the project's: a view with another (the doll of the inventory, 4 against the game's 2)
## is built in the frame that first draws it.
## So: one sample of each kind (mesh format x material, as the effect's own code makes it) stands here hidden for as long as the
## journey runs. It must stay: with the last material of its kind the shader goes, and its pipelines with it. When the player
## changes the smoothing in the settings, the engine builds the pipelines of all that stands in the scene again, these samples
## included, while the settings page is open. The doll keeps its own samples whatever the setting.
##
## A new effect belongs into KINDS; tests/perf/test_first_looks.gd fails for a file that draws and is not accounted for.

const GROUP := &"first_looks"
const DOLL_FRAMES_MAX := 24
const SCHOOL_FORMS := ["touch", "bolt", "cone", "wave", "rune", "ward", "aura"]
## Planted fault: nothing is met ahead (the first blow, bolt and opened page wait again).
static var planted_none := OS.get_cmdline_user_args().has("first_looks_none")
## name -> the files whose looks it stands for
const KINDS := {
	"doll": ["res://ui/items/paper_doll.gd", "res://scenes/menu/creator/hero_preview.gd"],
	"carpet": ["res://world/nature/ground_carpet.gd", "res://shaders/nature_flier.gdshader", "res://shaders/nature_shaft.gdshader", "res://shaders/nature_plant.gdshader"],
	"blood": ["res://combat/vfx/blood.gd", "res://combat/vfx/blood.gdshader"],
	"shots": ["res://combat/ranged_arrow_projectile.gd"],
	"spells": ["res://magic/fx/spell_form_vfx.gd", "res://magic/fx/spell_body.gd", "res://magic/fx/spell_cubes.gdshader", "res://magic/fx/spell_ribbon.gdshader",
		"res://magic/fx/spell_shard.gdshader", "res://magic/fx/spell_soft.gdshader"],
	"matter": ["res://matter/shaders/matter_gas.gdshader", "res://matter/shaders/matter_gas_add.gdshader", "res://matter/shaders/matter_liquid.gdshader"],
	"scorch": ["res://magic/spell_traces.gd"],
	"sparks": ["res://combat/vfx/weapon_trail_vfx.gd", "res://combat/vfx/combat_feedback_vfx.gd"],
	"dust": ["res://mounts/hoof_dust.gd"],
	"wake": ["res://surfaces/swim_wake.gd", "res://shaders/swim_ring.gdshader", "res://shaders/swim_vee.gdshader"],
	"boss_signs": ["res://world/dungeons/db/boss_signs.gd", "res://world/dungeons/db/db_lord_thing.gd",
		"res://world/dungeons/db/lord_roost.gd", "res://world/dungeons/db/lord_ship.gd"],
	"far_houses": ["res://world/region/far_site.gdshader", "res://world/grammar/voxel_smoke.gdshader"],
	"camp_smoke": ["res://world/wayside/camp_smoke.gdshader"],
	"front_air": ["res://scenes/valley/we/we_front_air.gd", "res://scenes/valley/we/we_front_air.gdshader"],
	"moments": ["res://world/wild/moments/place_moments.gd", "res://world/wild/moments/kinds/hanging_tree.gd", "res://world/wild/moments/kinds/lighthouse.gd",
		"res://world/wild/moments/kinds/sinkhole.gd", "res://world/wild/moments/kinds/blight_heart.gd", "res://world/wild/moments/kinds/cave_mouth.gd",
		"res://world/wild/moments/kinds/geode_grotto.gd", "res://world/wild/moments/kinds/sunken_temple.gd"],
}

var _lv: Node = null
var _kept := {}                    # the kinds that stand here: signature -> name of the entry it came from
var _doll: PaperDoll = null
var _layer: CanvasLayer = null
var _done := false
var told := {}                     # {kinds, doll_frames, ms}: for the clocks and the tests


static func put(lv: Node) -> Node3D:
	var n: Node3D = (load("res://scenes/valley/first_looks.gd") as GDScript).new()
	n.name = "FirstLooks"
	n.visible = false
	n._lv = lv
	lv.add_child(n)
	n.add_to_group(GROUP)
	return n


## Called by the loading card before it goes (LoadingVeil.lower), when the 3D world is drawn again behind it.
func draw_once() -> void:
	if _done or planted_none or not is_inside_tree():
		return
	_done = true
	var t0 := Time.get_ticks_msec()
	for k: String in KINDS:
		if has_method("_make_" + k):
			var src: Node = call("_make_" + k)
			if src != null:
				_keep(src, k)
				src.free()
	told = {"kinds": _kept.size(), "doll_frames": 0, "make_ms": Time.get_ticks_msec() - t0}
	if DisplayServer.get_name() != "headless":
		await _draw_doll()
	told["ms"] = Time.get_ticks_msec() - t0
	print("FIRST_LOOKS ", told)


# ------------------------------------------------------------------ one sample of each kind

## Keeps one hidden sample of every kind of drawn thing below `src` that does not stand here yet.
func _keep(src: Node, entry: String) -> void:
	var all: Array[Node] = [src]
	all.append_array(src.find_children("*", "GeometryInstance3D", true, false))
	for n: Node in all:
		var mesh := (n as MeshInstance3D).mesh if n is MeshInstance3D else ((n as MultiMeshInstance3D).multimesh.mesh if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null else null)
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var sig := signature(n as GeometryInstance3D, mesh)
		if _kept.has(sig):
			continue
		_kept[sig] = entry
		var to: GeometryInstance3D
		if n is MultiMeshInstance3D:
			var was := (n as MultiMeshInstance3D).multimesh
			var mm := MultiMesh.new()
			mm.transform_format = was.transform_format
			mm.use_colors = was.use_colors
			mm.use_custom_data = was.use_custom_data
			mm.mesh = mesh
			mm.instance_count = 1
			to = MultiMeshInstance3D.new()
			(to as MultiMeshInstance3D).multimesh = mm
		else:
			to = MeshInstance3D.new()
			(to as MeshInstance3D).mesh = mesh
			for i in mesh.get_surface_count():
				(to as MeshInstance3D).set_surface_override_material(i, (n as MeshInstance3D).get_surface_override_material(i))
		var g := n as GeometryInstance3D
		to.name = "%s_%d" % [entry, _kept.size()]
		to.material_override = g.material_override
		to.material_overlay = g.material_overlay
		to.cast_shadow = g.cast_shadow
		add_child(to)


## What chooses the pipelines: single or many, the mesh's formats, each material's shader (or the makings that write it).
static func signature(g: GeometryInstance3D, mesh: Mesh) -> String:
	var out := "%s %d" % [g.get_class(), g.cast_shadow]
	if g is MultiMeshInstance3D:
		var mm := (g as MultiMeshInstance3D).multimesh
		out += " %d%d%d" % [mm.transform_format, int(mm.use_colors), int(mm.use_custom_data)]
	for i in mesh.get_surface_count():
		var m := g.material_override
		if m == null and g is MeshInstance3D:
			m = (g as MeshInstance3D).get_surface_override_material(i)
		if m == null:
			m = mesh.surface_get_material(i)
		out += " | %s %s" % [("%x %d" % [(mesh as ArrayMesh).surface_get_format(i), (mesh as ArrayMesh).surface_get_primitive_type(i)]) if mesh is ArrayMesh else mesh.get_class(), _makings(m)]
	return out + (" + " + _makings(g.material_overlay) if g.material_overlay != null else "")


static func _makings(m: Material) -> String:
	if m == null:
		return "-"
	var out := ""
	if m is ShaderMaterial:
		var sh := (m as ShaderMaterial).shader
		out = "none" if sh == null else (sh.resource_path if sh.resource_path != "" else str(hash(sh.code)))
	else:
		out = m.get_class()
		for p: Dictionary in m.get_property_list():       # switches and choices write the shader; numbers and colours do not
			if (int(p["usage"]) & PROPERTY_USAGE_STORAGE) == 0:
				continue
			var v: Variant = m.get(p["name"])
			if v is bool or v is int:
				out += " %s=%d" % [p["name"], int(v)] if int(v) != 0 else ""
			elif v is Texture:
				out += " " + String(p["name"])
	return out + (" > " + _makings(m.next_pass) if m.next_pass != null else "")


# ------------------------------------------------------------------ the entries: each made by the effect's own code

func _make_carpet() -> Node:
	var world: Variant = _lv.get(&"world")
	var c: Variant = (world as Object).get(&"ground_carpet") if world is Object else null
	if not c is GroundCarpet or not is_instance_valid(c):
		return null
	var out := Node3D.new()
	for kind: String in (c as GroundCarpet)._meshes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true                           # as GroundCarpet._node makes them
		mm.mesh = (c as GroundCarpet)._meshes[kind]
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(mi)
	return out


func _make_blood() -> Node:
	return Blood.new()


func _make_shots() -> Node:
	var out := Node3D.new()
	for e: String in RangedArrowProjectile.SPELL_COLORS:
		_shot(out, "spell_bolt", e)
	for v: String in ["arrow", "fire_arrow", "bolt"] + Throwing.ROWS.keys():
		_shot(out, v, "arcane")
	return out


func _shot(to: Node, variant: String, element: String) -> void:
	var p := RangedArrowProjectile.new(variant, "steel", element)
	p._ensure_visual()
	to.add_child(p.get_node(^"MeshRoot").duplicate(0))
	p.free()


## Every school in every form, by a caster of its own that nobody hears or sees.
func _make_spells() -> Node:
	var fx := SpellFormVfx.new()
	fx.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(fx)
	for school: String in SpellFormVfx.looks():
		for form: String in SCHOOL_FORMS:
			fx.play(school, form, Vector3.ZERO, Vector3(0.0, -1.0, 3.0), {quiet = true})
			_keep(fx, "spells")                           # after each: the caster lets the oldest go
	fx.clear()
	remove_child(fx)
	return fx


func _make_matter() -> Node:
	var out := Node3D.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arr[Mesh.ARRAY_COLOR] = PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	arr[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([Vector2(0.002, 0.0), Vector2(0.002, 0.0), Vector2(0.002, 0.0), Vector2(0.002, 0.0)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	for path: String in KINDS["matter"]:
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := ShaderMaterial.new()
		m.shader = load(path)
		am.surface_set_material(0, m)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(mi)
	return out


func _make_scorch() -> Node:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = SpellTraces.tiles(null, {}, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _make_sparks() -> Node:
	var out := Node3D.new()
	var t := WeaponTrailVfx.new()
	t._ensure_built()
	out.add_child(t)
	out.add_child(CombatFeedbackVfx.new())
	return out


func _make_dust() -> Node:
	return HoofDust.new()


func _make_wake() -> Node:
	var out := Node3D.new()
	add_child(out)                                          # it is built as it enters the tree
	SwimWake.of(out)
	remove_child(out)
	return out


## What a lord's room throws at the hero (a stone on its way down, ground that will burn), and the one thing a lord has on him.
func _make_boss_signs() -> Node:
	var out := Node3D.new()
	add_child(out)                                          # they are put at a place of the world
	BossSigns.stone(out, Vector3.ZERO, Vector2.ONE, 3.0, 1.0, Color.GRAY, 1)
	BossSigns.stone(out, Vector3.ZERO, Vector2.ONE, 3.0, 1.0, Color.GRAY, 1, true)
	BossSigns.fire(out, Vector3.ZERO, 1.0, 1)
	var shade := MeshInstance3D.new()                       # the dragon's shadow and the falling mast's: as LordRoost._draw_shade makes them
	shade.mesh = PlaneMesh.new()
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.material_override = dark
	out.add_child(shade)
	for item: String in DbLordThing.doc().get("forms", {}):
		var thing := DbLordThing.node(item)
		if thing != null:
			out.add_child(thing)
	remove_child(out)
	return out


## A page's distant houses and their chimneys' smoke, put together as RegionPager._far_sites_task does: they first come into
## view from a stair's head or a hill, long after the card.
func _make_far_houses() -> Node:
	var tri := []
	tri.resize(Mesh.ARRAY_MAX)
	tri[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	tri[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	tri[Mesh.ARRAY_COLOR] = PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK])
	tri[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	var mats: Array[ShaderMaterial] = []
	for path: String in KINDS["far_houses"]:
		var m := ShaderMaterial.new()
		m.shader = load(path)
		mats.append(m)
	var out := Node3D.new()
	var mi := MeshInstance3D.new()
	RegionPager.pend_mesh(mi, [[RegionSites.far_page([{"arrays": tri}], PackedInt32Array([0])), mats[0]]], null)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.add_child(mi)
	out.add_child(RegionPager.site_smoke_node([Vector3.ZERO] as Array[Vector3], mats[1], "Smoke"))      # l10n: ok (a node's name)
	return out


## The smoke of a scene beside the road, as its own code makes it; the engine draws such particles as a multimesh with colours and data of their own.
func _make_camp_smoke() -> Node:
	var at := Node3D.new()
	WaysideLife.new()._smoke(at, false)
	var p := at.get_node(^"Smoke") as CPUParticles3D
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = p.mesh
	mm.instance_count = 1
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = p.cast_shadow
	at.free()
	return mi


func _make_front_air() -> Node:
	var air := WeFrontAir.new()
	air._build()
	return air


## What the places' moments set down: one thing many times over, in the country's own material (what they set down singly is made as the places'
## bodies are, which stand before); a shadow that lies on the grass; the light in the air.
func _make_moments() -> Node:
	var n := Node3D.new()
	var c := PoiCanvas.new(PoiStyle.make("hearthfolk", "temperate_meadow"), Vector2(0.5, 0.5), 0.6, 0.5, 1, "intact", "low")      # land: ok, the material is the same in every land
	c.fill("stone", c.cx, c.gy, c.cz, c.cx, c.gy, c.cz)
	var mesh := PoiBody._shape(c, true, Vector3.ZERO, false)["mesh"] as ArrayMesh
	var world: Variant = _lv.get(&"world") if is_instance_valid(_lv) else null
	var ow: Variant = (world as Object).get(&"overworld") if world is Object and is_instance_valid(world) else null
	if ow is VoxelOverworld and is_instance_valid(ow):
		for si in mesh.get_surface_count():
			mesh.surface_set_material(si, (ow as VoxelOverworld).material())
	var many := MultiMeshInstance3D.new()
	many.multimesh = MultiMesh.new()
	many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	many.multimesh.mesh = mesh
	n.add_child(many)
	var none := ImageTexture.create_from_image(Image.create_empty(2, 2, false, Image.FORMAT_RGBA8))
	n.add_child((load("res://world/wild/moments/kinds/hanging_tree.gd") as GDScript).call(&"shade_node", none))
	n.add_child((load("res://world/wild/moments/kinds/blight_heart.gd") as GDScript).call(&"look_node", none))
	n.add_child((load("res://world/wild/moments/kinds/cave_mouth.gd") as GDScript).call(&"look_node", none))
	n.add_child((load("res://world/wild/moments/kinds/geode_grotto.gd") as GDScript).call(&"look_node", Color(1.0, 1.0, 1.0, 0.5)))      # theme-lint: ok (any will do: the shader is the same)
	n.add_child(PoiBody.Water.sheet(Rect2(-1.0, -1.0, 2.0, 2.0), func(_x: float, _z: float) -> Array: return [1.5, 0.0, 0.0]))      # (the sunken temple's basin)
	n.add_child((load("res://world/wild/moments/kinds/lighthouse.gd") as GDScript).call(&"cone_node"))
	n.add_child((load("res://world/wild/moments/kinds/sinkhole.gd") as GDScript).call(&"deep_node", PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.BACK]), PackedFloat32Array([0.0, 0.5, 1.0])))
	return n


# ------------------------------------------------------------------ the doll: a view of its own, with samples of its own

## The hero on the inventory's page is drawn under the card as the page draws him, until the renderer builds nothing more for it.
func _draw_doll() -> void:
	var s: Variant = _lv.get(&"session")
	if not s is Object:
		return
	var gear := PlayerGear.of(s as Object, int(_lv.get(&"local_slot")))
	if gear == null:
		return
	_layer = CanvasLayer.new()
	_layer.layer = -100                                     # under everything; the card covers it
	add_child(_layer)
	_doll = PaperDoll.new()
	_doll.size = Vector2(212, 330)
	_layer.add_child(_doll)
	_doll.mouse_filter = Control.MOUSE_FILTER_IGNORE        # (after: he takes the mouse as he enters)
	_doll.focus_mode = Control.FOCUS_NONE
	_doll.show_gear(gear)
	var still := 0
	var was := -1
	while still < 3 and int(told["doll_frames"]) < DOLL_FRAMES_MAX and is_inside_tree():
		await RenderingServer.frame_post_draw
		told["doll_frames"] += 1
		var now := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))
		still = still + 1 if now == was else 0
		was = now
	if is_instance_valid(_layer):
		_layer.visible = false                              # kept, not drawn: with his materials the pipelines would go

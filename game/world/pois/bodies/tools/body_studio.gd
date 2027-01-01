extends SceneTree
## Draws any kind's body on any land, by itself, to judge its outline before it is walked to. Needs a display.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##     --script res://world/pois/bodies/tools/body_studio.gd -- kinds=windmill [out=<dir>] [n=3] [lands=temperate_meadow:hearthfolk,taiga:fjordfolk]
##     [state=intact|occupied|abandoned|ruined] [did=help,buy] [marks=tended] [rites=wake] [hours=day,dusk,night] [slope=0.08] [prosperity=0.1] [far=1] [size=1280x720]
## Each kind: `n` seeds (each on the next of `lands`) from three quarters, from a man's eyes at its spot, and from 80 m (as the
## player sees it there: what must tell him what it is); far=1 also draws the half-metre body that stands beyond 110 m, near by.
## close=1: once more from two metres before its wall, where grain, joints and wear show.
## road=80,150: and from a road so many metres before it.
## beside=1: and once with a town's house and a figure next to that wall: they must look like one game.
## hours: a word or an hour of the clock, more than one with commas; sun, sky and lamps come from the game's own AtmosphereRig, so a
## lamp is lit here when it is lit there (day 10:00, dusk 19:30, night 22:00: at 19:00 the game still burns no lamp).
## lands=own: two lands whose own list of places (data/biomes) names the kind, with a people that builds there.
## seeds=8: `n` is 8, every one on the SAME land, seen from the SAME side; and one contact sheet a land, `<kind>_seeds_<land>.jpg`:
## eight plans must stand there, not one plan in eight colours. sheet=1: `<kind>_sheet.jpg`, a row a land: near, from the eyes, 80 m, each hour.
## A picture from Mesa's llvmpipe is NOT GPU-verified: say so where you show it.

const HOURS := {"day": 10.0, "dusk": 19.5, "night": 22.0}
const TILE := Vector2i(640, 360)

var _a := {}
var _label: Label
var _tiles: Array[Image] = []       # what goes on the next contact sheet


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		_a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var out := String(_a.get("out", ProjectSettings.globalize_path("user://bodies")))
	DirAccess.make_dir_recursive_absolute(out)
	var sz := String(_a.get("size", "1280x720")).split("x")
	root.size = Vector2i(int(sz[0]), int(sz[1]))
	var hours := String(_a.get("hours", _a.get("hour", "day"))).split(",", false)
	var rig := AtmosphereRig.new()
	root.add_child(rig)
	rig.apply_snapshot({"weather_state": "clear", "season": String(_a.get("season", "Summer")), "hour": 10, "minute": 0, "cloud_coverage_bps": 1200,
		"visibility_m": 2000, "world_seed": 1})
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", int(root.size.y / 24.0))
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 10)
	_label.position = Vector2(12, 6)
	root.add_child(_label)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	var ow := VoxelOverworld.new()
	var lands := String(_a.get("lands", "temperate_meadow:hearthfolk,highland_moor:clanfolk,taiga:fjordfolk")).split(",")
	var only := String(_a.get("kinds", "")).split(",", false)
	PoiBody.warm()
	for kind: String in PoiBody.rows():
		if not only.is_empty() and kind not in only:
			continue
		if String(_a.get("lands", "")) == "own":
			lands = _own_lands(kind)
		var seeds := int(_a.get("seeds", "0"))
		var many := seeds * lands.size() if seeds > 0 else int(_a.get("n", str(lands.size()) if _a.has("sheet") else "3"))
		_tiles.clear()
		for i in many:
			var land := String(lands[i / seeds if seeds > 0 else i % lands.size()])
			var nth := i % seeds if seeds > 0 else i
			var marks := {"did": {}}
			for d: String in String(_a.get("did", "")).split(",", false):
				marks["did"][d] = 0
			if _a.has("rites"):                          # what an old rite left (OldRites): rites=wake
				marks["rites"] = Array(String(_a["rites"]).split(",", false))
			for m: String in String(_a.get("marks", "")).split(",", false):
				marks[m] = true
			var spec := PoiBody.spec_of(kind, hash([kind, 101 + nth]) & 0xFFFFF, land.get_slice(":", 0), land.get_slice(":", 1), {"state": String(_a.get("state", "intact")), "marks": marks, "sky": _sky(), "facts": {"war": false, "famine": false, "prosperity": float(_a.get("prosperity", "1.0")), "years": -1}})
			var slope := float(_a.get("slope", "0.0"))
			var half := PoiBody.half_of(kind)
			spec["relief"] = PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, func(x: float, _z: float) -> float: return minf(0.0, (x - half.x) * slope))
			var made := PoiBody.make(spec)
			var u := PoiBodyStand.build(made, true, ow.material(), ow.glow_material(), PoiBody.seen_m(kind), ow.tree_material())
			var node: Node3D = u["node"]
			root.add_child(node)
			node.position.y = PoiBodyStand.LIFT_M
			_ground(node, spec, slope, half)
			var tall := PoiBody.tall_m(kind)
			var tris := 0
			for s2 in (made["mesh"] as ArrayMesh).get_surface_count():
				tris += (made["mesh"] as ArrayMesh).surface_get_array_index_len(s2) / 3
			var ftris := 0
			for s3 in (made["far"] as ArrayMesh).get_surface_count():
				ftris += (made["far"] as ArrayMesh).surface_get_array_index_len(s3) / 3
			print("BODY %s %d %s: %.0f ms, %d triangles near, %d far, %d solid, %d parts, hooks %s, %d floated" % [kind, i, land, float(made["ms"]), tris, ftris,
				(made["faces"] as PackedVector3Array).size() / 3, (made["parts"] as Array).size(), ", ".join((made["hooks"] as Array).map(func(h: Dictionary) -> String: return String(h["kind"]))), int(made["floaters"])])
			var spot := PoiBody.spot_of(kind)
			var r := maxf(half.length(), tall * 0.8)
			var mid := Vector3(0, tall * 0.42, 0)
			var tag := ""
			for hour: String in hours:
				_light(rig, ow, u, hour)
				tag = "%s_%s%d%s%s" % [kind, land.get_slice(":", 0) + "_" if seeds > 0 else "", nth, "_" + String(_a["state"]) if _a.has("state") else "", "_" + hour if hour != "day" else ""]
				_label.text = "%s  %s  seed %d  %s" % [kind, land, 101 + nth, hour]
				await _shot(cam, 45.0, mid + Vector3(0.75, 0.35, 1.0).normalized() * r * 2.1, mid, out.path_join(tag + ".jpg"))
				if seeds > 0:
					continue
				await _shot(cam, 70.0, Vector3(spot.x, 1.65, spot.y + 1.5), Vector3(0, clampf(tall * 0.4, 1.0, 4.0), 0), out.path_join(tag + "_eye.jpg"))
				await _shot(cam, 70.0, Vector3(-38.0, 1.65 - (38.0 + half.x) * slope, 70.0), Vector3(0, tall * 0.4, 0), out.path_join(tag + "_80m.jpg"))
				if _a.has("road"):                                 # road=80,150: as he sees it from a road that passes so far before it
					for m2: String in String(_a["road"]).split(","):
						await _shot(cam, 70.0, Vector3(-0.25 * m2.to_float(), 1.65, m2.to_float()), Vector3(0, tall * 0.3, 0), out.path_join("%s_road%s.jpg" % [tag, m2]))
				if _a.has("close"):
					var from := Vector3(spot.x, 1.65, spot.y + 1.5)
					var wall := _wall(made["faces"], from, tall)
					await _shot(cam, 60.0, wall + (from - wall).slide(Vector3.UP).normalized() * 2.0, wall, out.path_join(tag + "_close.jpg"))
					if _a.has("beside"):
						await _beside(node, cam, ow, land, from, Vector3(wall.x, 0.0, wall.z), out.path_join(tag + "_beside.jpg"))
			if seeds > 0 and nth == seeds - 1:
				_sheet(out.path_join("%s_seeds_%s.jpg" % [kind, land.get_slice(":", 0)]), 4)
			if _a.has("far"):
				for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
					mi.visible = mi.name == "Far" or mi.name == "Floor"
					mi.visibility_range_begin = 0.0
				await _shot(cam, 45.0, mid + Vector3(0.75, 0.35, 1.0).normalized() * r * 2.1, mid, out.path_join(tag + "_far.jpg"))
			node.queue_free()
			await process_frame
		if _a.has("sheet") and seeds == 0:
			_sheet(out.path_join(kind + "_sheet.jpg"), (4 if _a.has("close") else 3) * hours.size())
	ow.free()
	quit()


func _ground(node: Node3D, spec: Dictionary, slope: float, half: Vector2) -> void:
	var bj := PoiStyle.biome_json(String(spec["biome"]))
	var hx := PoiStyle.group_hexes(String(((bj.get("palette", {}) as Dictionary).get("roles", {}) as Dictionary).get("top", "grass")), bj)
	var col := (Color.html(String(hx[0])) if not hx.is_empty() else Color("#6a7a48")).srgb_to_linear() * VoxelOverworld.ALBEDO_GAIN * 0.4
	col.a = 1.0
	var fm := StandardMaterial3D.new()
	fm.albedo_color = col.linear_to_srgb()
	fm.roughness = 1.0
	var mi := MeshInstance3D.new()
	mi.name = "Floor"
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	mi.mesh = pm
	mi.material_override = fm
	node.add_child(mi)
	mi.rotation.z = atan(slope)
	mi.position.y = -half.x * slope - PoiBodyStand.LIFT_M


func _shot(cam: Camera3D, fov: float, at: Vector3, to: Vector3, path: String) -> void:
	cam.fov = fov
	cam.look_at_from_position(at, to, Vector3.UP)
	for _f in 3:
		await process_frame
	RenderingServer.force_draw()
	var im := root.get_texture().get_image()
	im.save_jpg(path, 0.9)
	if (_a.has("sheet") or _a.has("seeds")) and not path.ends_with("_far.jpg") and not path.ends_with("_beside.jpg"):
		im.convert(Image.FORMAT_RGB8)
		im.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
		_tiles.append(im)


func _beside(node: Node3D, cam: Camera3D, ow: VoxelOverworld, land: String, from: Vector3, wall: Vector3, path: String) -> void:
	var back := (from - wall).slide(Vector3.UP).normalized()
	var right := Vector3.UP.cross(back).normalized()
	var pf: Dictionary = load("res://world/grammar/voxel_craft.gd").new().build_structure("cottage", 7, {"biome": land.get_slice(":", 0), "culture": land.get_slice(":", 1), "wealth": 2})
	var mi := MeshInstance3D.new()
	mi.mesh = pf["mesh"]
	for si in mi.mesh.get_surface_count():
		mi.set_surface_override_material(si, ow.glow_material() if (mi.mesh as ArrayMesh).surface_get_name(si) == "glow" else ow.material())
	node.add_child(mi)
	mi.rotation.y = atan2(back.x, back.z)
	var bb := mi.mesh.get_aabb()
	mi.position = wall + right * (2.6 - bb.position.x) - back * bb.end.z
	FigureModel.enabled = true
	var who := VoxelRig.new()
	who.build(NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = 5, role = &"smith", age_band = &"adult"})), null, null)
	node.add_child(who)
	who.position = wall + right * 1.5 + back * 1.3
	who.rotation.y = atan2(back.x, back.z)
	for _f in 40:
		await process_frame
	await _shot(cam, 60.0, wall + right * 1.6 + back * 5.2 + Vector3.UP * 1.65, wall + right * 1.8 + Vector3.UP * 1.5, path)
	who.queue_free()
	mi.queue_free()


## Where his look meets the body from `from`, the largest thing first: to its middle, else past it on either side.
func _wall(faces: PackedVector3Array, from: Vector3, tall: float) -> Vector3:
	for high: float in [minf(tall * 0.5, 6.0), 2.2, 1.0]:                # (what stands high is no barrel in the yard)
		for turn: float in [0.0, 0.2, -0.2, 0.4, -0.4, 0.6, -0.6]:
			var at := Vector3(from.x, high, from.z)
			var dir := Vector3(-from.x, 0.0, -from.z).normalized().rotated(Vector3.UP, turn)
			var best := INF
			for t in range(0, faces.size(), 3):
				var hit: Variant = Geometry3D.ray_intersects_triangle(at, dir, faces[t], faces[t + 1], faces[t + 2])
				if hit != null:
					best = minf(best, at.distance_to(hit))
			if best < 60.0:
				return at + dir * best
	return Vector3(0.0, 1.2, 0.0)


## The hour as the game's own rig lights it, and the lamps as PoiBodyStand.tend lights them.
func _light(rig: AtmosphereRig, ow: VoxelOverworld, u: Dictionary, hour: String) -> void:
	rig.set_hour(float(HOURS.get(hour, hour.to_float())), true)
	var night := rig.get_night_factor()
	ow.set_night(night, true)
	for h: Node in (u["node"] as Node3D).find_children("*", "BeastHome", true, false):      # nobody else tells the beasts the hour here
		h.set(&"hour", float(HOURS.get(hour, hour.to_float())))
	for l: Dictionary in u["lights"]:
		var om: OmniLight3D = l["light"]
		om.visible = night > 0.02
		om.light_energy = float(l["energy"]) * night


## Two lands that name the kind among their places, the likeliest first, each with a people whose houses know that land.
static func _own_lands(kind: String) -> PackedStringArray:
	var found: Array = []
	for b: Dictionary in PoiStyle._json("biomes/_index.json")["biomes"]:
		for p: Dictionary in PoiStyle.biome_json(String(b["id"])).get("pois", []):
			if String(p.get("poi", "")) == kind:
				found.append([-float(p.get("weight", 1.0)), found.size(), String(b["id"])])
	found.sort()
	var out := PackedStringArray()
	for f: Array in found.slice(0, 2):
		var people := "hearthfolk"
		for c: Dictionary in PoiStyle._json("cultures/_index.json")["cultures"]:
			if String(f[2]) in (c.get("top_biomes", []) as Array):
				people = String(c["id"])
				break
		out.append("%s:%s" % [f[2], people])
	return out if not out.is_empty() else PackedStringArray(["temperate_meadow:hearthfolk", "highland_moor:clanfolk"])


func _sheet(path: String, columns: int) -> void:
	if _tiles.is_empty():
		return
	var im := Image.create(TILE.x * columns, TILE.y * ceili(float(_tiles.size()) / columns), false, Image.FORMAT_RGB8)
	for i in _tiles.size():
		im.blit_rect(_tiles[i], Rect2i(Vector2i.ZERO, TILE), Vector2i(i % columns, i / columns) * TILE)
	im.save_jpg(path, 0.88)
	print("SHEET ", path.get_file())
	_tiles.clear()


## The weather that lies on it (PoiSky): sky=snow:3,frost:1,wet:2 ("" the mild day of a spec made by hand).
func _sky() -> Dictionary:
	var said := String(_a.get("sky", ""))
	if said == "":
		return PoiSky.MILD
	var out := PoiSky.MILD.duplicate()
	out["live"] = true
	for t: String in said.split(",", false):
		var n := int(t.get_slice(":", 1))
		out[t.get_slice(":", 0)] = n if out[t.get_slice(":", 0)] is int else n > 0
	return out

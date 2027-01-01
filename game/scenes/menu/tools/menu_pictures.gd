extends "res://world/region/tools/country_tour.gd"
## The menu's pictures (the title, the six worlds, the ways a hero was raised), taken in the real game: a New Journey in that very world, the
## game's own light, people and weather, no HUD. What is taken stands in res://scenes/menu/pictures/pictures.json; run it again, world by
## world, when the looks change. In a window; the country's own switch must be on.
##   REALM_REGION=1 godot --path game --script res://scenes/menu/tools/menu_pictures.gd -- world=<preset> out=<dir> --saves-root=<dir>
##     --prefs-dir=<dir> [ids=a,b] [list=<file>] [draft=1]   (another list; draft: small and without the nearness, to choose from)
##   survey=1 (headless is enough): writes <out>/survey_<preset>.json, every settlement (size, people, walls, water), place and land of that
##     world, to choose from.
## Each picture is drawn in a viewport of its own, twice as large as it is kept (PNG in <out>, <id>.png), and with it how near everything is
##   (<id>_near.png, white = at the lens), by which the title moves its foreground against its distance. tools/menu_pictures/pack.py makes the game's files of them.
## A row of pictures.json: {id, world, of, view, hour, weather, sizes ...}; `of` says what is looked at, by rule and not by a spot, so it is
##   found again in a world that has been planned anew: {settlement: largest|smallest|<tier>, people, n} or {place: <kind>, n} or {land: <biome>}.
##   view: of a settlement one of tier_frames.views_of (road, gate, square, across, street, compound, wall, above ...), else near|side|road,
##   people: who is in the picture besides those who live there, at their work: [{look: {role, culture, sex, age_band, person_seed}, pose (ResidentPoses),
##   t, right, left (AiProps), at: [metres to the right, metres from the lens], face: degrees from looking at the lens}].
##   eye|high. {settlement, building: <type>, n} looks at that house's door from the way before it. beasts: [{kind: cow, clip, t, at, face, coat, size, outfit}].
##   things: [{model: one of AiVoxelModels.names(), at, face, lift}], set down beside them.
##   right/left "weapon:<archetype>" is a weapon. turn, back, up, lift, fov, aside move the eye from there. What is not found is named: "MISS <id>".

const Tier := preload("res://world/settlement/tools/tier_frames.gd")
const LIST := "res://scenes/menu/pictures/pictures.json"

const KEPT := Vector2i(2560, 1440)
const NEAR_SHADER := """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_test_disabled, shadows_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
void fragment() {
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	ALBEDO = vec3(clamp(3.0 / max(-p.z / p.w, 3.0), 0.0, 1.0));
}"""

var _ids: PackedStringArray = []
var _shot_id := ""
var _row := {}
var _staged: Array[Node] = []
var _world_of: ValleyWorld = null
var _survey := false
var _draft := false
var _list := LIST


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("ids="):
			_ids = a.trim_prefix("ids=").split(",", false)
		elif a == "survey=1":
			_survey = true
		elif a == "draft=1":
			_draft = true
		elif a.begins_with("list="):
			_list = a.trim_prefix("list=")
	await super._run()


func _shot(lv: Node, world: ValleyWorld, pc: PlayerController, s: Dictionary, hour: float, dir_out := "") -> Dictionary:
	_shot_id = String(s["name"])
	_row = s.get("row", {})
	_world_of = world
	return await super._shot(lv, world, pc, s, hour, dir_out)


## The people of the row, set on the ground before the lens as it stands now, each caught at the moment `t` of the work.
func _set_people() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/voxel.gdshader") as Shader
	mat.set_shader_parameter(&"conditions", 0.0)
	mat.set_shader_parameter(&"sky_occlusion", 0.0)
	var glow := ShaderMaterial.new()
	glow.shader = load("res://shaders/voxel_glow.gdshader") as Shader
	var factory := CrowdRigFactory.new(false)
	var ahead := -_cam.global_basis.z
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	var i := 0
	for e: Dictionary in _row.get("people", []):
		i += 1
		var person := {"person_seed": 4242 + i * 97, "lineage_seed": 3 + i, "culture": &"hearthfolk", "role": &"commoner", "wealth": &"common", "sex": &"m", "age_band": &"adult"}
		for k: String in e.get("look", {}):
			person[k] = StringName(e["look"][k]) if e["look"][k] is String else int(e["look"][k])
		factory.begin_frame()
		factory.request(i, person, {"culture": person["culture"], "wealth": person["wealth"], "variety": 1.0, "gore": "off"})
		var got := factory.take(i, mat, glow)
		var rig := got["rig"] as CrowdRig
		root.add_child(rig)
		_staged.append(rig)
		var at := _cam.global_position + ahead * float(e["at"][1]) + ahead.cross(Vector3.UP) * float(e["at"][0])
		rig.global_position = Vector3(at.x, _world_of.ground_y_at(at.x, at.z) + float(e.get("lift", 0.0)), at.z)
		var to_lens := _cam.global_position - rig.global_position
		rig.rotation.y = atan2(to_lens.x, to_lens.z) + deg_to_rad(float(e.get("face", 0.0)))
		for side: Array in [["right", &"weapon_r"], ["left", &"weapon_l"]]:
			if String(e.get(side[0], "")) != "":
				var held := String(e[side[0]])
				rig.hold(side[1], WeaponMeshFactory.build_weapon(held.trim_prefix("weapon:")) if held.begins_with("weapon:") else AiProps.make_prop(StringName(held)))
		var anim := RigAnimator.new(load("res://rig/styles/default.tres") as RigStyle)
		anim.on_floor = true
		var pose := {}
		for k2 in 30:
			pose = anim.evaluate(1.0 / 60.0)
		pose = NpcAssembler.apply_posture(pose, got["look"] as NpcLook, false, 7.0)
		if String(e.get("pose", "")) != "":
			ResidentPoses.apply(pose, StringName(e["pose"]), float(e.get("t", 0.5)), rig.leg_drop_m)
		for k3 in 40:                        # the sculpted body and the full meshes come in over some frames
			rig.set_pose(pose)
			await process_frame
	factory.close()
	var crowds := {}
	var plays: Array = []
	for b: Dictionary in _row.get("beasts", []):
		var kind := String(b["kind"])
		var worn: Array = b.get("outfit", [])
		if not crowds.has(kind):
			crowds[kind] = CreatureCrowd.make("Picture_" + kind, kind, worn, 24, true)
			(crowds[kind] as CreatureCrowd).begin()
			root.add_child(crowds[kind])
			_staged.append(crowds[kind])
		var herd: CreatureCrowd = crowds[kind]
		var at2 := _cam.global_position + ahead * float(b["at"][1]) + ahead.cross(Vector3.UP) * float(b["at"][0])
		at2.y = _world_of.ground_y_at(at2.x, at2.z)
		var turn := atan2(_cam.global_position.x - at2.x, _cam.global_position.z - at2.z) + deg_to_rad(float(b.get("face", 90.0)))
		var fwd := Vector3(sin(turn), 0.0, cos(turn)) * 0.5
		var tilt := atan2(_world_of.ground_y_at(at2.x + fwd.x, at2.z + fwd.z) - _world_of.ground_y_at(at2.x - fwd.x, at2.z - fwd.z), 1.0)
		var play := CreatureCrowd.Play.new()
		plays.append(play)
		herd.advance(play, String(b.get("clip", "stand")), float(b.get("t", 0.4)), float(b.get("t", 0.4)), 0.0)
		herd.add(Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -tilt) * Basis.from_scale(Vector3.ONE * float(b.get("size", 1.0))), at2), play, int(b.get("coat", plays.size() % 3)))
	for th: Dictionary in _row.get("things", []):
		var mi := AiVoxelModels.make(String(th["model"]), true)
		if mi == null:
			print("MISS thing ", th["model"])
			continue
		root.add_child(mi)
		_staged.append(mi)
		var at3 := _cam.global_position + ahead * float(th["at"][1]) + ahead.cross(Vector3.UP) * float(th["at"][0])
		mi.global_position = Vector3(at3.x, _world_of.ground_y_at(at3.x, at3.z) + float(th.get("lift", 0.0)), at3.z)
		mi.rotation.y = atan2(_cam.global_position.x - at3.x, _cam.global_position.z - at3.z) + deg_to_rad(float(th.get("face", 0.0)))
	for k4 in 240:                           # a mesh still being laid by a worker comes in when it is there
		var left := 0
		for c: CreatureCrowd in crowds.values():
			c.finish()
			left += int(c.multimesh.mesh == null)
		if left == 0:
			break
		await process_frame


func _save(_name: String) -> void:
	await _set_people()
	var vp := SubViewport.new()
	vp.size = KEPT if _draft else KEPT * 2
	vp.world_3d = root.world_3d
	vp.msaa_3d = Viewport.MSAA_2X
	vp.positional_shadow_atlas_size = root.positional_shadow_atlas_size
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.fov = _cam.fov
	cam.near = _cam.near
	cam.far = _cam.far
	cam.attributes = _cam.attributes
	vp.add_child(cam)
	cam.global_transform = _cam.global_transform
	cam.make_current()
	await _frames(12)                        # the light and the shadows of a new viewport settle
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if _draft:
		img.resize(KEPT.x / 2, KEPT.y / 2, Image.INTERPOLATE_LANCZOS)
		img.save_jpg(_out.path_join(_shot_id + ".jpg"), 0.86)
		_put_away(vp)
		return
	img.resize(KEPT.x, KEPT.y, Image.INTERPOLATE_LANCZOS)
	img.save_png(_out.path_join(_shot_id + ".png"))
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	plain.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam.environment = plain
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = NEAR_SHADER
	mat.render_priority = 127
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	quad.material_override = mat
	quad.extra_cull_margin = 16384.0
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(quad)
	quad.position = Vector3(0, 0, -1)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var near := vp.get_texture().get_image()
	near.resize(KEPT.x / 2, KEPT.y / 2, Image.INTERPOLATE_BILINEAR)
	near.convert(Image.FORMAT_L8)
	near.save_png(_out.path_join(_shot_id + "_near.png"))
	_put_away(vp)


func _put_away(vp: SubViewport) -> void:
	vp.queue_free()
	for n: Node in _staged:
		n.queue_free()
	_staged.clear()
	print("menu_pictures: TAKEN ", _shot_id)


## region_tour's hook for a list made in the running game.
func _water_shots(d: RegionDesign, _n: int) -> Array:
	_hours = [12.0]                          # each row has its own hour
	if _survey:
		_write_survey(d)
		return []
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_list))
	var out: Array = []
	for r: Dictionary in doc["pictures"]:
		if String(r["world"]) != _world or (not _ids.is_empty() and not _ids.has(String(r["id"]))):
			continue
		var s := _shot_of(d, r)
		if s.is_empty():
			print("menu_pictures: MISS %s: this world has no %s" % [r["id"], str(r["of"])])
		else:
			out.append(s)
	return out


func _shot_of(d: RegionDesign, r: Dictionary) -> Dictionary:
	var of: Dictionary = r["of"]
	var v: Array = []                        # [eye, target, eye height, target height]
	var view := String(r.get("view", "near"))
	if of.has("settlement"):
		var rec := _settlement(d, of)
		if rec.is_empty():
			return {}
		if of.has("building"):
			var houses := (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b["type"]) == String(of["building"]))
			if houses.size() <= int(of.get("n", 0)):
				return {}
			var h: Dictionary = houses[int(of.get("n", 0))]
			var door: Vector2 = h["door"]
			v = [door + (door - (h["pos"] as Vector2)).normalized() * 7.0, door, EYE, 1.9]
		for w: Array in Tier.views_of(d, rec):
			if String(w[0]) == view:
				v = [w[1], w[2], w[3], w[4]]
	elif of.has("land"):
		for b: Dictionary in biome_shots(d):
			if String(b["name"]) == "%s_%s" % [of["land"], view]:
				v = [b["at"], b["look"], b["h"], 1.6]
	else:
		var rows := _rows().filter(func(x: Dictionary) -> bool: return String(x["kind"]) == String(of["place"]))
		if rows.size() > int(of.get("n", 0)):
			var p3: Vector3 = rows[int(of.get("n", 0))]["pos"]
			var p := Vector2(p3.x, p3.z)
			var way := _road_point(d, p)
			var toward := (way - p).normalized() if way.distance_to(p) > 1.0 else Vector2(0, 1)
			var far: Array = {"near": [0.45, NEAR_M], "side": [2.3, SIDE_M]}.get(view, [0.0, clampf(way.distance_to(p), 30.0, 60.0)])
			v = [p + toward.rotated(float(far[0])) * float(far[1]), p, EYE, 2.2]
	if v.is_empty():
		return {}
	var look: Vector2 = v[1]
	var off: Vector2 = (v[0] as Vector2) - look
	off = off.rotated(deg_to_rad(float(r.get("turn", 0.0)))) * float(r.get("back", 1.0))
	var at := look + off
	look += Vector2(-off.y, off.x).normalized() * float(r.get("aside", 0.0))
	return {"name": r["id"], "at": at, "look": look, "h": float(v[2]) + float(r.get("up", 0.0)), "lh": float(v[3]) + float(r.get("lift", 0.0)), "fov": float(r.get("fov", 60.0)),
		"hour": float(r.get("hour", 12.0)), "weather": String(r.get("weather", "clear")), "settle": float(r.get("settle", 6.0)), "wait": 5.0, "exact": bool(r.get("exact", false)), "note": str(of), "row": r}


func _settlement(d: RegionDesign, of: Dictionary) -> Dictionary:
	var want := String(of["settlement"])
	var list := d.settlement_recs.filter(func(x: Dictionary) -> bool:
		return (want in ["largest", "smallest"] or String(x.get("tier", "hamlet")) == want) and (not of.has("people") or String(x["culture"]) == String(of["people"])))
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var na := (a["buildings"] as Array).size()
		var nb := (b["buildings"] as Array).size()
		return (na > nb if want != "smallest" else na < nb) if na != nb else String(a["id"]) < String(b["id"]))
	return list[int(of.get("n", 0))] if list.size() > int(of.get("n", 0)) else {}


func _write_survey(d: RegionDesign) -> void:
	var towns: Array = d.settlement_recs.map(func(r: Dictionary) -> Dictionary:
		var c: Vector2 = r["pos"]
		return {"id": r["id"], "name": r.get("name", ""), "tier": r.get("tier", "hamlet"), "people": r["culture"], "buildings": (r["buildings"] as Array).size(),
			"walls": (r.get("walls", []) as Array).size(), "shape": r.get("shape", ""), "jetty": not ((r.get("space", {}) as Dictionary).get("jetty", {}) as Dictionary).is_empty(),
			"at": [c.x, c.y], "land": d.biome_at(c.x, c.y), "types": (r["buildings"] as Array).map(func(b: Dictionary) -> String: return String(b["type"])),
			"views": Tier.views_of(d, r).map(func(v: Array) -> String: return String(v[0]))})
	var places := {}
	for p: Dictionary in _rows():
		if p.has("radius"):
			continue
		var at: Vector3 = p["pos"]
		(places.get_or_add(String(p["kind"]), []) as Array).append({"at": [at.x, at.z], "land": d.biome_at(at.x, at.z)})
	_write("survey_%s.json" % _world, {"world": _world, "seed": d.seed_val, "lands": d.biome_ids, "half": d.half, "lakes": d.lakes.size(), "falls": d.falls.size(),
		"towns": towns, "places": places})
	print("menu_pictures: surveyed %s: %d settlements, %d kinds of places, lands %s" % [_world, towns.size(), places.size(), str(d.biome_ids)])

extends SceneTree
## Lane creatures: monsters of one group in a line beside a man of the game's own people, all at one scale, under the
## valley's kind of daylight; then the same line as black shapes against the sky; then what they do. For judging looks.
##   godot --path game --script res://tools/creatures/monster_sheet.gd -- out=<dir> job=<name>:<species[:coat]>,<...> [job=...]
##       [mode=line,shape,acts,face,strip,felt,deaths] [clips=<clip>:<phase>,...] [baked=1] [size=1920x1080] [dark=0] [people=1]
## A species may say its age (salamander_drake:slag@young). Human foes are drawn as the game draws them near: the people's
## figures (PersonFoe); people=0 shows the crowd bodies that stand in for them far off.
## Writes <dir>/<name>_<mode>.png.

var _moments := [["stand", 0.1], ["walk", 0.12], ["run", 0.2], ["notice", 0.5], ["rear", 1.0], ["strike", 0.58], ["rear2", 1.0], ["strike2", 0.58], ["hurt", 0.35], ["dead", 1.0], ["rest", 0.0], ["feed", 0.0]]

var _a := {"out": "user://", "mode": "line,shape", "baked": "1", "size": "1920x1080", "dark": "0", "yaw": "28", "people": "1"}
var _near_mesh := false
var _folk := {}                       # a CrowdRig -> its PersonFoe
var _jobs: Array = []
var _vp: SubViewport = null
var _world: Node3D = null
var _cam: Camera3D = null
var _env: Environment = null


func _initialize() -> void:
	for s: String in OS.get_cmdline_user_args():
		var i := s.find("=")
		if i > 0:
			if s.substr(0, i) == "job":
				_jobs.append([s.substr(i + 1).get_slice(":", 0), Array(s.substr(i + 1).substr(s.substr(i + 1).find(":") + 1).split(","))])
			else:
				_a[s.substr(0, i)] = s.substr(i + 1)
	if _a.has("clips"):
		_moments = Array(String(_a["clips"]).split(",")).map(func(m: String) -> Array: return [m.get_slice(":", 0), float(m.get_slice(":", 1))])
	_run.call_deferred()


func _run() -> void:
	CreatureLibrary.use_baked = _a["baked"] == "1"
	var size := Vector2i(int(String(_a["size"]).split("x")[0]), int(String(_a["size"]).split("x")[1]))
	_vp = SubViewport.new()
	_vp.size = size
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	_world = Node3D.new()
	_vp.add_child(_world)
	var dark: bool = _a["dark"] == "1"
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-44, 36, 0)
	key.light_energy = 1.15 if not dark else 0.5
	key.light_color = Color("#fff0d8") if not dark else Color("#a8c0e0")
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 160.0
	_world.add_child(key)
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("#9db3c4") if not dark else Color("#20262e")
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("#a8b8cc") if not dark else Color("#5a6a80")
	_env.ambient_light_energy = 0.55
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = _env
	_world.add_child(we)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 300)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("#5c7a3c") if not dark else Color("#3f423c")
	gm.roughness = 1.0
	ground.material_override = gm
	_world.add_child(ground)
	_cam = Camera3D.new()
	_cam.fov = 24.0
	_cam.far = 600.0
	_world.add_child(_cam)
	_cam.make_current()
	for j: Array in _jobs:
		for m: String in String(_a["mode"]).split(","):
			match m:
				"acts":
					await _acts(j)
				"face":
					await _faces(j)
				"strip":
					await _strip(j)
				"felt":
					await _felt(j)
				"deaths":
					await _deaths(j)
				_:
					ground.visible = m != "shape"
					await _line(j, m)
					ground.visible = true
	_vp.queue_free()
	await process_frame
	quit(0)


## A villager of the game as it is now (the sculpted figure), 1.7 m, to measure by.
func _man() -> Node3D:
	var got := PersonFoe._describe({"person": {"role": "farmer", "culture": "hearthfolk"}, "kit": FigureSpec.NPC_KITS[&"working"], "acc": {}}, 77)
	var r := CrowdRig.from_desc(got["desc"] as Dictionary, RigBake.material(), null)
	_world.add_child(r)
	var an := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
	an.on_floor = true
	an.leg_k = r.leg_k
	r.set_pose(an.evaluate(0.1))
	return r


func _size_of(what: String) -> float:
	var sp := what.get_slice("@", 0).get_slice(":", 0)
	return float(MonsterLook.ages(sp).get(what.get_slice("@", 1), 1.0)) if what.contains("@") else 1.0


func _drop(f: Node3D) -> void:
	_world.remove_child(f)
	_folk.erase(f)
	f.free()


func _head(f: Node3D) -> Vector3:
	return (f as CrowdRig).head_global() if f is CrowdRig else _bone_of(f as CreatureCrowd, "head")


## Where a bone of one of a crowd is now.
func _bone_of(c: CreatureCrowd, bone: String) -> Vector3:
	var mo := CreatureMotion.new(CreatureLibrary.spec_of(c.model.key.get_slice("+", 0)))
	var i := -1
	for b in mo.names.size():
		if String(mo.names[b]) == bone:
			i = b
	if i < 0:
		return Vector3.ZERO
	mo.begin()
	mo.add(mo.clips["stand"], 0.0)
	mo.solve()
	return c.transform * (mo.xf[i] as Transform3D).origin


func _person(sp: String, look: String, clip: String, phase: float) -> Node3D:
	var p := PersonFoe.make(_world, sp, look, 3, 11)
	if p == null:
		return null
	PersonFoe._style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	if PersonFoe._warm == null:
		PersonFoe._warm = CrowdRigFactory.new(false)
	p._got[0] = PersonFoe._describe(p.row, int(p._got[1]))
	p._raise()
	if p.rig == null:
		return null
	_folk[p.rig] = p
	if _near_mesh and p.rig.figure != null:                  # a face is judged as he is seen from close by
		p.rig.figure.bake_full([PackedInt32Array(range(RigParts.BONES.size()))])
		p.rig._use_full(true)
	p.rig.visible = true
	for i in 30:
		p.show(Transform3D.IDENTITY, "stand" if i < 8 and clip != "dead" else clip, phase, 0.58, 0.04, 1.4 if clip == "walk" else (4.0 if clip == "run" else 0.0), 1, Vector3.ZERO, 5.0)
	return p.rig


func _figure(what_in: String, clip := "stand", phase := 0.1) -> Node3D:
	var what := what_in.get_slice("@", 0)
	var sp := what.get_slice(":", 0)
	if _a["people"] == "1" and PersonFoe.has(sp):
		var look := what.get_slice(":", 1) if what.contains(":") else String((PersonFoe.rows()[sp] as Dictionary).keys()[0])
		var pn := _person(sp, look, clip, phase)
		if pn != null:
			return pn
	# As the game draws it: one of a crowd, by the crowd's shader (its stuffs move there, not on a skeleton).
	var c := CreatureCrowd.make("One", sp, [], 1, true)
	_world.add_child(c)
	var pl := CreatureCrowd.Play.new()
	c.set_meta(&"play", pl)
	c.set_meta(&"coat", maxi(0, c.model.coats.find(what.get_slice(":", 1))) if what.contains(":") else 0)
	_show(c, clip, phase)
	c.scale = Vector3.ONE * _size_of(what_in)
	return c


func _show(f: Node3D, clip: String, phase: float) -> void:
	var c := f as CreatureCrowd
	var pl: CreatureCrowd.Play = c.get_meta(&"play")
	pl.clip = maxi(0, c.model.clip_index(clip))
	pl.last = pl.clip
	pl.phase = phase
	pl.fade = 0.0
	c.begin()
	c.add(Transform3D.IDENTITY, pl, int(c.get_meta(&"coat")))
	c.finish()


## A strip: what one does in time, ten pictures a row, a person beside it: [clip, seconds between, metres a second].
## `moment`: four of what it does when nobody is about, then six of the way it greets you.
const STRIPS := [["moment", 0.14, 0.0], ["walk", 0.12, 1.3], ["fight", 0.13, 0.0], ["dead", 0.12, 0.0]]


func _strip(j: Array) -> void:
	var cell := Vector2i(384, 330)
	var n := 10
	for w: String in j[1]:
		var st := MonsterLook.stature(w.get_slice("@", 0).get_slice(":", 0))
		var k := _size_of(w)
		var h := maxf(1.8, float(st.get("height", 1.4)) * k)
		var l := maxf(0.8, float(st.get("length", 1.0)) * k)
		var span := maxf(h * 1.45, l * 0.95 + 1.6)
		var sheet := Image.create_empty(cell.x * n, cell.y * STRIPS.size(), false, Image.FORMAT_RGB8)
		var was := _vp.size
		_vp.size = cell
		var man := _man()
		man.position = Vector3(-l * 0.36 - 0.75, 0.0, l * 0.18)
		var dist := span * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) + 0.5
		_cam.position = Vector3(-0.3, span * 0.36 + dist * 0.12, dist)
		_cam.look_at(Vector3(-0.3, span * 0.36, 0.0))
		for r in STRIPS.size():
			var what: Array = STRIPS[r]
			var f := _figure(w, "stand" if what[0] in ["fight", "moment"] else String(what[0]), 0.0)
			f.rotation.y = deg_to_rad(52.0)
			var stood := f.transform                    # (a person's own size goes on top of this: handed back, it would grow)
			if _folk.has(f) and what[0] == "dead":     # one first seen dead lies there already: let him stand first
				for i in 6:
					(_folk[f] as PersonFoe).show(stood, "stand", 0.0, 0.58, 0.1, 0.0, 1, Vector3.ZERO, 5.0)
			var t := 0.0
			for c in n:
				if f is CreatureCrowd:
					var cw := f as CreatureCrowd
					var d: Dictionary = cw.motion_clips.get(what[0], {"cycle_s": 1.0, "stride": 0.0})
					if what[0] == "moment":
						var own := "idle" if c < 4 else "signature"
						if not cw.motion_clips.has(own):
							own = "stand" if c < 4 else "notice"
						_show(f, own, 0.25 + 0.15 * c if c < 4 else 0.15 + 0.15 * (c - 4))
					elif what[0] == "fight":
						_show(f, "rear" if c < 5 else "strike", c / 4.0 if c < 5 else (c - 5) / 4.0)
					elif float(d["stride"]) > 0.0:
						_show(f, String(what[0]), fposmod(t * maxf(1.0, k * h * 0.6) * float(what[2]) / (float(d["stride"]) * k), 1.0))
					elif bool(d.get("loop", false)):
						_show(f, String(what[0]), fposmod(t / float(d["cycle_s"]), 1.0))
					else:
						_show(f, String(what[0]), minf(1.0, float(c) / (n - 1)))
				else:
					(_folk[f] as PersonFoe).show(stood, "rear" if what[0] == "fight" and c < 5 else ("strike" if what[0] == "fight" else ("stand" if what[0] == "moment" else String(what[0]))),
						(c / 4.0 if c < 5 else (c - 5) / 4.0) if what[0] == "fight" else float(c) / (n - 1), 0.58, float(what[1]), float(what[2]), 1, Vector3.ZERO, 5.0)
				await create_timer(float(what[1])).timeout
				var im := await _grab()
				im.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i(c * cell.x, r * cell.y))
				t += float(what[1])
			_drop(f)
		_drop(man)
		_vp.size = was
		sheet.save_jpg(String(_a["out"]).path_join("%s_strip.jpg" % w.replace(":", "_").replace("@", "_")), 0.9)
		print("saved %s_strip" % w)


## What the ground and the air have of it (MonsterPresence): two steps, the blow, the signature, the fall, two moments of
## each, from a man's height ten metres off or so. A row a species.
func _felt(j: Array) -> void:
	var cell := Vector2i(640, 400)
	var whens: Array = [["walk", 0.05], ["walk", 0.3], ["strike", 0.12], ["strike", 0.4], ["signature", 0.15], ["dead", 0.2]]
	var sheet := Image.create_empty(cell.x * whens.size() / 2, cell.y * 2 * (j[1] as Array).size(), false, Image.FORMAT_RGB8)
	var was := _vp.size
	_vp.size = cell
	for r in (j[1] as Array).size():
		var w := String(j[1][r])
		var sp := w.get_slice("@", 0).get_slice(":", 0)
		var h := maxf(1.8, float(MonsterLook.stature(sp).get("height", 1.4)) * _size_of(w))
		var man := _man()
		man.position = Vector3(-h * 0.55 - 0.8, 0.0, h * 0.2)
		var dist := h * 0.62 / tan(deg_to_rad(_cam.fov * 0.5))
		_cam.position = Vector3(0.0, 1.7, dist)
		_cam.look_at(Vector3(0.0, h * 0.42, 0.0))
		for c in whens.size():
			var clip := String(whens[c][0])
			var f := _figure(w, clip, 0.0)
			f.rotation.y = deg_to_rad(40.0)
			var air := MonsterPresence.new()
			_world.add_child(air)
			var cyc := float(((f as CreatureCrowd).motion_clips[clip] as Dictionary)["cycle_s"]) if clip != "walk" else 1.6
			var lands: float = {"walk": 0.5, "strike": MonsterPresence.LANDS, "signature": 0.62, "dead": float((MonsterPresence.falls_of(sp) + [[0.7]])[0][0])}[clip]
			if clip == "strike":
				cyc = 0.36
			var stop: float = lands * cyc + float(whens[c][1])
			for i in (300 if clip == "walk" else 0):
				air.feel(1, sp, "stand", 0.0, Vector3.ZERO, f.rotation.y, _size_of(w), 0.02, [man])      # a while of standing: leaves are down already
				air.settle(0.02)
			for i in int(stop / 0.02) + 1:
				var ph := minf(1.0, i * 0.02 / cyc)
				air.feel(1, sp, clip, ph, Vector3.ZERO, f.rotation.y, _size_of(w), 0.02, [man])
				air.settle(0.02)
				_show(f, clip, ph)
			var im := await _grab()
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i(c % 3 * cell.x, (r * 2 + c / 3) * cell.y))
			_drop(f)
			_world.remove_child(air)
			air.free()
		_drop(man)
	_vp.size = was
	sheet.save_jpg(String(_a["out"]).path_join("%s_felt.jpg" % j[0]), 0.92)
	print("saved %s_felt" % j[0])


## How each dies, with the dust and with what it leaves: five moments, above from the side with a man by, below from the
## eyes of who killed it, four metres before it. A picture a species. One without a body is shown long after as well.
func _deaths(j: Array) -> void:
	var cell := Vector2i(640, 420)
	var was := _vp.size
	var fov := _cam.fov
	for w: String in j[1]:
		var sp := w.get_slice("@", 0).get_slice(":", 0)
		var spec := CreatureLibrary.spec_of(sp)
		var st := MonsterLook.stature(sp)
		var k := _size_of(w)
		var h := float(st.get("height", 1.4)) * k
		var front := maxf(float(st.get("length", 0.8)) * 0.5, float(st.get("radius", 0.4))) * k
		var takes := float((MonsterLook.clips(sp)["dead"] as Dictionary).get("cycle_s", 1.2))
		var whens: Array = [0.1, 0.34, 0.54, 0.72, 1.6] if not bool(spec.get("sinks", false)) else [0.1, 0.5, 0.9, 2.0, 24.0 / takes]
		var sheet := Image.create_empty(cell.x * 5, cell.y * 2, false, Image.FORMAT_RGB8)
		_vp.size = cell
		for r in 2:
			for c in 5:
				var man := _man() if r == 0 else Node3D.new()
				if r == 1:
					_world.add_child(man)
				man.position = Vector3(front * 1.1 + 1.0, 0.0, -0.6) if r == 0 else Vector3(0.0, 0.0, front + 4.0)
				var span := maxf(maxf(h * 1.25, 2.2), (front * 2.0 + 4.2) / (float(cell.x) / cell.y))
				_cam.fov = 24.0 if r == 0 else 70.0
				if r == 0:
					_cam.position = Vector3(0.4, span * 0.62, span * 0.5 / tan(deg_to_rad(12.0)) + 1.0)
					_cam.look_at(Vector3(0.4, span * 0.36, 0.0))
				else:
					_cam.position = Vector3(0.0, 1.68, front + 4.0)
					_cam.look_at(Vector3(0.0, 0.9 if c > 1 else minf(h * 0.6, 3.0), 0.0))
				var f := _figure(w, "hurt", 0.4)
				f.rotation.y = PI * 0.5 if r == 0 else 0.0
				var air := MonsterPresence.new()
				_world.add_child(air)
				var left := MonsterRemains.new()
				_world.add_child(left)
				if MonsterRemains.kind_of(sp) != "":
					left.leave(1, sp, Vector3.ZERO, h, 5, func(_p: Vector3) -> float: return 0.0, takes)
				air.feel(1, sp, "hurt", 0.9, Vector3.ZERO, f.rotation.y, k, 0.02, [man])
				var ph := 0.0
				for i in int(float(whens[c]) * takes / 0.02) + 1:
					ph = minf(1.0, i * 0.02 / takes)
					air.feel(1, sp, "dead", ph, Vector3.ZERO, f.rotation.y, k, 0.02, [man])
					air.settle(0.02)
					left.settle(0.02, {1: 0.0})
				_show(f, "dead", ph)
				var im := await _grab()
				im.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i(c * cell.x, r * cell.y))
				_drop(f)
				_drop(man)
				_world.remove_child(air)
				air.free()
				_world.remove_child(left)
				left.free()
		sheet.save_jpg(String(_a["out"]).path_join("death_%s.jpg" % w.replace(":", "_").replace("@", "_")), 0.92)
		print("saved death_%s" % w)
	_vp.size = was
	_cam.fov = fov


## All in a row, a man at the left end, one scale.
func _line(j: Array, mode: String) -> void:
	var things: Array[Node3D] = []
	var x := 0.0
	var top := 1.9
	var man := _man()
	man.rotation.y = deg_to_rad(float(_a["yaw"]))
	things.append(man)
	x = 0.9
	for w: String in j[1]:
		var st := MonsterLook.stature(w.get_slice(":", 0))
		var k := _size_of(w)
		var half := maxf(float(st.get("radius", 0.4)) + 0.25, float(st.get("length", 0.8)) * 0.36) * k + 0.2
		var f := _figure(w)
		x += half
		f.position.x = x
		f.rotation.y = deg_to_rad(float(_a["yaw"]))
		x += half
		top = maxf(top, float(st.get("height", 1.6)) * k * 1.12)
		things.append(f)
	var asp := float(_vp.size.x) / float(_vp.size.y)
	var span := maxf(top * 1.12, (x + 1.2) / asp)
	var dist := span * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) + 2.0
	var at := Vector3((x - 0.6) * 0.5, span * 0.42 if top * 1.12 >= (x + 1.2) / asp else top * 0.46, 0.0)
	_cam.position = at + Vector3(0.0, dist * 0.07, dist)
	_cam.look_at(at)
	if mode == "shape":
		_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		var black := StandardMaterial3D.new()
		black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		black.albedo_color = Color("#14161a")
		await _grab()
		var im := await _grab()
		im.convert(Image.FORMAT_RGB8)
		var bg := im.get_pixel(3, 3)
		for y in im.get_height():
			for px in im.get_width():
				var c := im.get_pixel(px, y)
				im.set_pixel(px, y, Color("#14161a") if absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b) > 0.05 else Color("#d8d4c8"))
		im.save_png(String(_a["out"]).path_join("%s_shape.png" % j[0]))
		_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	else:
		await _grab()
		(await _grab()).save_png(String(_a["out"]).path_join("%s_%s.png" % [j[0], mode]))
	print("saved %s_%s" % [j[0], mode])
	for t in things:
		_drop(t)


## A row a species: every act of it.
func _acts(j: Array) -> void:
	var cell := Vector2i(320, 300)
	var sheet := Image.create_empty(cell.x * _moments.size(), cell.y * (j[1] as Array).size(), false, Image.FORMAT_RGB8)
	var was := _vp.size
	_vp.size = cell
	for r in (j[1] as Array).size():
		var w := String(j[1][r])
		var st := MonsterLook.stature(w.get_slice(":", 0))
		var span := maxf(float(st.get("height", 1.4)) * 1.5, float(st.get("length", 1.0)) * 1.05)
		var dist := span * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) + 0.5
		for c in _moments.size():
			var f := _figure(w, String(_moments[c][0]), float(_moments[c][1]))
			f.rotation.y = deg_to_rad(-58.0)
			_cam.position = Vector3(0.0, span * 0.36 + dist * 0.12, dist)
			_cam.look_at(Vector3(0.0, span * 0.34, 0.0))
			var im := await _grab()
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i(c * cell.x, r * cell.y))
			_drop(f)
	_vp.size = was
	sheet.save_png(String(_a["out"]).path_join("%s_acts.png" % j[0]))
	print("saved %s_acts" % j[0])


func _faces(j: Array) -> void:
	_near_mesh = true
	var cell := Vector2i(480, 440)
	var cols := mini(4, (j[1] as Array).size())
	var rows := int(ceil(float((j[1] as Array).size()) / cols))
	var sheet := Image.create_empty(cell.x * cols, cell.y * rows, false, Image.FORMAT_RGB8)
	var was := _vp.size
	_vp.size = cell
	for i in (j[1] as Array).size():
		var w := String(j[1][i])
		var st := MonsterLook.stature(w.get_slice(":", 0))
		var f := _figure(w)
		f.rotation.y = deg_to_rad(20.0)
		var hp := _head(f)
		var at := hp if hp.length() > 0.2 else Vector3(0.0, float(st.get("height", 1.6)) * 0.88, 0.0)
		var span := maxf(0.5, float(st.get("height", 1.6)) * 0.34)
		var dist := span * 0.5 / tan(deg_to_rad(_cam.fov * 0.5))
		_cam.position = at + Vector3(0.0, dist * 0.04, dist)
		_cam.look_at(at)
		await _grab()
		var im := await _grab()
		im.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i(i % cols * cell.x, i / cols * cell.y))
		_drop(f)
	_vp.size = was
	sheet.save_png(String(_a["out"]).path_join("%s_face.png" % j[0]))
	_near_mesh = false
	print("saved %s_face" % j[0])


func _grab() -> Image:
	for _i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	return _vp.get_texture().get_image()

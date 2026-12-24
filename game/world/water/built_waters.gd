extends Node3D
## Living water in built things: fountains, basins, tubs. One node for a world, made by VoxelOverworld from what its prefabs say of
## their water (VoxelCraft.Pen.water). Each pool is a sheet over a real bed (built_pool.gdshader), its jets fall in an arc (built_jet)
## and throw drops where they land (built_spray). Still water too small for that (troughs, buckets, canals drawn in voxels) is
## VoxelPalette.Surface.WATER in voxel.gdshader; both take rain, frost and touches from the same four numbers (built_water.gdshaderinc).
##   what stands in it   level_at: ValleyWorld.query_water_y asks here first, so a swimmer's, a foe's and a horse's step is wet, and
##                       whoever moves in it draws rings behind him
##   a touch             touch(at, strength): an arrow, a thrown thing, a hand that drinks
##   frost               the one rule for ice on still water (WeatherActs: the millpond's, ValleyWeIce), or a land of deep winter
##                       (VoxelOverworld, stats ice_boxes): the jets hang, the basin freezes from the rim, and at last it bears
##   drought             the Chronicle's own (ValleyWeRoads.drought_at): the basin stands lower, the jets thin out
## A record: {pos: the water's middle, r: its radius (m) or half: Vector2, bed: the floor's height, core: the pier's radius,
##   jets: [[from, way: Vector2, speed m/s, land: height it falls to]]}, all in the prefab's metres; `at_world` turns it.
## Cost: the bed is seen through it to FAR_M, beyond that it is a plain sheet; the jets to JETS_M, the drops and the wet stone to SPRAY_M.

const FAR_M := 34.0                    # from here on a still, bright sheet (built_far.gdshader)
const SEEN_M := 500.0
const JETS_M := 80.0
const SPRAY_M := 22.0
const TOUCHES := 4
const TOUCH_S := 3.0
const STEP_M := 0.24                   # a ring each so many metres of wading
const LOW_M := 0.16                    # how far a drought lets a basin down
const DROPS := 22                      # a jet's, thrown up
const FALLING := 12                    # and those it tears into
const SOUND := "res://audio/amb/pl_fountain.ogg"
const TICK_S := 0.5

var pools: Array[Dictionary] = []      # records in the world's metres, `sheet`, `body`, `voice` added
var session_fn: Callable = Callable()  # -> ValleySession, or none
var overworld: Node = null
var rain := 0.0
var frost := 0.0
var low := 0.0
var splashes := 0                      # tests: how many touches it has taken
var fault := ""                        # a planted fault (tests)
var _touch: Array[Vector4] = []        # x, z, age, strength
var _wake := {}                        # Vector2i of half metres -> [the last ring's place, when]
var _t := TICK_S
var _clock := 0.0
var _set := Vector4(-1.0, 0.0, 0.0, 0.0)
var _sent := false


## `rec` of a prefab standing at `xf`, as a record in the world.
static func at_world(rec: Dictionary, xf: Transform3D) -> Dictionary:
	var out := rec.duplicate(true)
	out["pos"] = xf * (rec["pos"] as Vector3)
	out["bed"] = (xf * Vector3(0.0, float(rec["bed"]), 0.0)).y
	out["turn"] = xf.basis.get_euler().y
	var jets: Array = []
	for j: Array in rec.get("jets", []):
		var way := xf.basis * Vector3((j[1] as Vector2).x, 0.0, (j[1] as Vector2).y)
		jets.append([xf * (j[0] as Vector3), Vector2(way.x, way.z).normalized(), float(j[2]), (xf * Vector3(0.0, float(j[3]), 0.0)).y])
	out["jets"] = jets
	return out


func add(rec: Dictionary, visuals: bool) -> void:
	pools.append(rec)
	rec["ice"] = _ice_body(rec)
	if visuals:
		_draw_pool(rec)


# ------------------------------------------------------------------ what it is for bodies

## The water's height in the pool over `p`, or -INF: none there, or ice that bears. Whoever asks from in the water leaves rings.
func level_at(p: Vector3) -> float:
	for rec: Dictionary in pools:
		var c: Vector3 = rec["pos"]
		if absf(p.x - c.x) > 8.0 or absf(p.z - c.z) > 8.0 or p.y < float(rec["bed"]) - 0.4 or p.y > c.y + 2.5:
			continue
		if from_rim(rec, p.x, p.z) < 0.0:
			continue
		if frost >= 1.0:
			return -INF
		var y := c.y - low * LOW_M
		if p.y < y - 0.03 and is_inside_tree():
			_wade(p, y)
		return y
	return -INF


## Metres from (x, z) to the pool's wall, less than nothing outside.
static func from_rim(rec: Dictionary, x: float, z: float) -> float:
	var c: Vector3 = rec["pos"]
	if rec.has("half"):
		var d := Vector2(x - c.x, z - c.z).rotated(float(rec.get("turn", 0.0)))
		var h: Vector2 = rec["half"]
		return minf(h.x - absf(d.x), h.y - absf(d.y))
	return float(rec["r"]) - Vector2(x - c.x, z - c.z).length()


func _wade(p: Vector3, y: float) -> void:
	var here := Vector2(p.x, p.z)
	var best: Variant = null
	for k: Variant in _wake:
		if ((_wake[k] as Array)[0] as Vector2).distance_to(here) < 0.9:
			best = k
			break
	if best == null:
		_wake[_wake.size() + int(_clock * 1000.0)] = [here, _clock]
		touch(Vector3(p.x, y, p.z), 1.0)
		return
	var w: Array = _wake[best]
	if (w[0] as Vector2).distance_to(here) > STEP_M:
		w[0] = here
		w[1] = _clock
		touch(Vector3(p.x, y, p.z), 0.45)
	elif _clock - float(w[1]) < 1.0:
		pass
	else:
		w[1] = _clock                    # he stands: his place is kept, the water comes to rest


## Something strikes the water at `at`. True where there is water to strike.
func touch(at: Vector3, strength := 0.7) -> bool:
	if frost >= 1.0 or fault == "still":
		return false
	for rec: Dictionary in pools:
		if from_rim(rec, at.x, at.z) >= 0.0 and at.y > float(rec["bed"]) - 0.3 and at.y < (rec["pos"] as Vector3).y + 0.35:
			if _touch.size() >= TOUCHES:
				_touch.remove_at(0)
			_touch.append(Vector4(at.x, at.z, 0.0, clampf(strength, 0.05, 1.0)))
			splashes += 1
			return true
	return false


## The pool within `reach` metres of `p`, or {}.
func near(p: Vector3, reach: float) -> Dictionary:
	for rec: Dictionary in pools:
		if from_rim(rec, p.x, p.z) > -reach and absf(p.y - (rec["pos"] as Vector3).y) < 3.0:
			return rec
	return {}


## Where one who stands at `p` dips his hand: a hand inside the rim of the big pool beside him, or INF: none in reach, or ice.
func drink_at(p: Vector3, reach := 1.3) -> Vector3:
	if frost >= 0.6:
		return Vector3.INF
	for rec: Dictionary in pools:
		var c: Vector3 = rec["pos"]
		var out := -from_rim(rec, p.x, p.z)
		if out < reach and c.y - p.y < 1.4 and c.y - p.y > -0.6:
			if out <= 0.0:
				return Vector3(p.x, c.y, p.z)
			var to := Vector3(c.x - p.x, 0.0, c.z - p.z).normalized() * (out + 0.18)
			return Vector3(p.x + to.x, c.y, p.z + to.z)
	return Vector3.INF


func _ice_body(rec: Dictionary) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 0
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	if rec.has("half"):
		var bx := BoxShape3D.new()
		bx.size = Vector3((rec["half"] as Vector2).x * 2.0, 0.08, (rec["half"] as Vector2).y * 2.0)
		cs.shape = bx
	else:
		var cy := CylinderShape3D.new()
		cy.radius = float(rec["r"])
		cy.height = 0.08
		cs.shape = cy
	b.add_child(cs)
	b.position = (rec["pos"] as Vector3) - Vector3(0.0, 0.04, 0.0)
	b.rotation.y = float(rec.get("turn", 0.0))
	add_child(b)
	return b


# ------------------------------------------------------------------ the weather's part

## Frost, rain and drought as they stand now. Tests and films set them by hand with `set_weather`.
func _ask() -> void:
	if not session_fn.is_valid():
		return
	var s: Object = session_fn.call()
	if s == null:
		return
	var ws := WeatherActs.sim_of(s)
	var f := 0.0
	if ws != null and WeatherActs.strength(ws) > 0.0:
		var ice: Dictionary = WeatherActs.rules().get("ice", {})
		f = clampf(inverse_lerp(float(ice.get("shows", 0.12)), float(ice.get("man", 0.3)), float(ws.ground_ice_bps) / 10000.0), 0.0, 1.0)
		if not WeatherActs.ice_bears(ws):
			f = minf(f, 0.98)
	if overworld != null and int((overworld.get(&"stats") as Dictionary).get("ice_boxes", 0)) > 0:
		f = 1.0
	var ch: Variant = s.get(&"chronicle")
	var dry := ch is Object and ValleyWeRoads.drought_at(ch, int(s.get(&"active_settlement_id")))
	set_weather(WeatherActs.rain01(s), f, 1.0 if dry else 0.0)


func set_weather(p_rain: float, p_frost: float, p_low: float) -> void:
	rain = clampf(p_rain, 0.0, 1.0)
	frost = clampf(p_frost, 0.0, 1.0)
	low = clampf(p_low, 0.0, 1.0)
	for rec: Dictionary in pools:
		var b: StaticBody3D = rec["ice"]
		b.collision_layer = 1 if frost >= 1.0 else 0
		var down := low * LOW_M * (1.0 - floorf(frost))
		b.position.y = (rec["pos"] as Vector3).y - 0.04
		if rec.get("sheet") is Node3D:
			(rec["sheet"] as Node3D).position.y = (rec["pos"] as Vector3).y - down
		if rec.get("spray") is Node3D:
			(rec["spray"] as Node3D).visible = frost < 0.6
		if rec.get("voice") is AudioStreamPlayer3D:
			var v: AudioStreamPlayer3D = rec["voice"]
			v.volume_db = -6.0 - 8.0 * low
			var on := frost < 0.6
			if on != v.playing:
				v.playing = on
	_push()


func _push() -> void:
	var now := Vector4(rain, frost, low, 0.0)
	if now != _set:
		_set = now
		RenderingServer.global_shader_parameter_set(&"built_water", now)


func _process(dt: float) -> void:
	_clock += dt
	_t += dt
	if _t >= TICK_S:
		_t = 0.0
		_ask()
		for k: Variant in _wake.keys():
			if _clock - float((_wake[k] as Array)[1]) > 3.0:
				_wake.erase(k)
	if _touch.is_empty() and not _sent:
		return
	for i in range(_touch.size() - 1, -1, -1):
		_touch[i].z += dt
		if _touch[i].z > TOUCH_S:
			_touch.remove_at(i)
	for i in TOUCHES:
		RenderingServer.global_shader_parameter_set(StringName("water_touch_%d" % i), _touch[i] if i < _touch.size() else Vector4.ZERO)
	_sent = not _touch.is_empty()


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(&"built_water", Vector4.ZERO)
	for i in TOUCHES:
		RenderingServer.global_shader_parameter_set(StringName("water_touch_%d" % i), Vector4.ZERO)


# ------------------------------------------------------------------ drawing

func _draw_pool(rec: Dictionary) -> void:
	var jets: Array = rec["jets"]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/water/built_pool.gdshader")
	var lands: Array[Vector4] = []
	for j: Array in jets:
		var at := landing(j)
		if from_rim(rec, at.x, at.z) > 0.0 and lands.size() < 8 and absf(at.y - (rec["pos"] as Vector3).y) < 0.5:
			lands.append(Vector4(at.x, at.z, 1.0, float(lands.size()) * 1.7))
	var n := lands.size()
	while lands.size() < 8:
		lands.append(Vector4.ZERO)
	mat.set_shader_parameter(&"land", lands)
	mat.set_shader_parameter(&"land_n", n)
	var pm := pool_mesh(rec)
	var sheet := _mesh("Sheet", pm, mat, FAR_M)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://world/water/built_far.gdshader")
	var far := _mesh("Far", pm, fm, SEEN_M)
	far.visibility_range_begin = FAR_M
	remove_child(far)
	sheet.add_child(far)                   # it goes up and down with it
	sheet.position = rec["pos"]
	sheet.rotation.y = float(rec.get("turn", 0.0))
	rec["sheet"] = sheet
	if jets.is_empty():
		return
	var jm := ShaderMaterial.new()
	jm.shader = load("res://world/water/built_jet.gdshader")
	jm.render_priority = 1                 # the sheet draws the bed over itself: what stands before it comes after
	rec["falls"] = _mesh("Jets", jet_mesh(jets), jm, JETS_M)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://world/water/built_spray.gdshader")
	sm.render_priority = 2
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = sm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = box
	mm.instance_count = jets.size() * (DROPS + FALLING)
	var all := AABB(landing(jets[0]), Vector3.ZERO)
	for ji in jets.size():
		var at := landing(jets[ji])
		all = all.expand(at)
		var j: Array = jets[ji]
		var turned := Basis(Vector3.UP, -atan2((j[1] as Vector2).y, (j[1] as Vector2).x))
		for k in FALLING:
			var i := jets.size() * DROPS + ji * FALLING + k
			mm.set_instance_transform(i, Transform3D(turned, at))
			mm.set_instance_custom_data(i, Color(float(k) / float(FALLING), fposmod(float(k) * 0.618 + float(ji) * 0.3, 1.0), -1.0, 0.012 + 0.012 * fposmod(float(k) * 0.467, 1.0)))
		if ji == 0:
			sm.set_shader_parameter(&"land_v", sqrt(2.0 * 9.8 * maxf((j[0] as Vector3).y - float(j[3]), 0.0)))
			sm.set_shader_parameter(&"out_v", float(j[2]))
		for k in DROPS:
			var i := ji * DROPS + k
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
			mm.set_instance_custom_data(i, Color(fposmod(float(k) * 0.618 + float(ji) * 0.21, 1.0), fposmod(float(k) * 0.381, 1.0), 0.5 + 0.5 * fposmod(float(k) * 0.733, 1.0), 0.010 + 0.014 * fposmod(float(k) * 0.467, 1.0)))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Spray"
	mi.multimesh = mm
	mi.custom_aabb = all.grow(0.6)
	mi.visibility_range_end = SPRAY_M
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	rec["spray"] = mi
	_wet_stone(rec, lands, n)
	var v := AudioStreamPlayer3D.new()
	v.name = "Voice"
	v.stream = load(SOUND)
	if v.stream is AudioStreamOggVorbis:
		(v.stream as AudioStreamOggVorbis).loop = true
	v.bus = SoundBank.BUS_AMBIENCE if AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE) >= 0 else &"Master"
	v.unit_size = 4.0
	v.max_distance = 32.0
	v.volume_db = -6.0
	v.position = rec["pos"]
	add_child(v)
	v.play()
	rec["voice"] = v


## The coping and the step are dark with wet where the jets splash over: a patch by each, thin between.
func _wet_stone(rec: Dictionary, lands: Array[Vector4], n: int) -> void:
	const PX := 96
	var c: Vector3 = rec["pos"]
	var r := float(rec["r"]) if rec.has("r") else (rec["half"] as Vector2).length()
	var wide := r + 0.75
	var im := Image.create(PX, PX, false, Image.FORMAT_RGBA8)
	var ns := FastNoiseLite.new()
	ns.seed = 5
	ns.frequency = 0.09
	for y in PX:
		for x in PX:
			var q := (Vector2(x + 0.5, y + 0.5) / float(PX) * 2.0 - Vector2.ONE) * wide
			var a := 0.0
			var out := -from_rim(rec, c.x + q.x, c.z + q.y)
			if out > -0.02:
				for i in n:
					var by := Vector2(lands[i].x - c.x, lands[i].y - c.z)
					a = maxf(a, smoothstep(1.35, 0.55, q.distance_to(by)))
				a = clampf(a + 0.25 * smoothstep(0.35, 0.0, out) + ns.get_noise_2d(x, y) * 0.7, 0.0, 1.0) * smoothstep(0.75, 0.45, out)
				a = smoothstep(0.25, 0.6, a) * 0.52
			im.set_pixel(x, y, Color(0.03, 0.035, 0.04, a))  # theme-lint: ok (the wet of any stone, a mask)
	var d := Decal.new()
	d.name = "WetStone"
	d.texture_albedo = ImageTexture.create_from_image(im)
	d.size = Vector3(wide * 2.0, 1.1, wide * 2.0)
	d.position = c - Vector3(0.0, 0.18, 0.0)
	d.upper_fade = 0.05
	d.lower_fade = 0.6
	d.distance_fade_enabled = true
	d.distance_fade_begin = SPRAY_M
	d.distance_fade_length = 8.0
	add_child(d)
	rec["wet"] = d


func _mesh(nm: String, m: Mesh, mat: Material, far: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = far
	add_child(mi)
	return mi


## Where jet `j` comes down.
static func landing(j: Array) -> Vector3:
	var from: Vector3 = j[0]
	var way: Vector2 = j[1]
	var t := sqrt(2.0 * maxf(from.y - float(j[3]), 0.0) / 9.8)
	return Vector3(from.x + way.x * float(j[2]) * t, float(j[3]), from.z + way.y * float(j[2]) * t)


## The sheet, about its own middle: UV.x the metres to the wall.
static func pool_mesh(rec: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	if rec.has("half"):
		var h: Vector2 = rec["half"]
		var deep := minf(h.x, h.y)
		var inner := h - Vector2(deep, deep)
		var o: Array[Vector2] = [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]
		var ins: Array[Vector2] = [Vector2(-inner.x, -inner.y), Vector2(inner.x, -inner.y), Vector2(inner.x, inner.y), Vector2(-inner.x, inner.y)]
		for k in 4:
			var l := (k + 1) % 4
			for v: Array in [[o[k], 0.0], [o[l], 0.0], [ins[l], deep], [o[k], 0.0], [ins[l], deep], [ins[k], deep]]:
				st.set_uv(Vector2(float(v[1]), 0.0))
				st.add_vertex(Vector3((v[0] as Vector2).x, 0.0, (v[0] as Vector2).y))
	else:
		var r := float(rec["r"])
		for k in 48:
			var a := TAU * float(k) / 48.0
			var b := TAU * float(k + 1) / 48.0
			for v: Array in [[Vector2.ZERO, r], [Vector2(cos(a), sin(a)) * r, 0.0], [Vector2(cos(b), sin(b)) * r, 0.0]]:
				st.set_uv(Vector2(float(v[1]), 0.0))
				st.add_vertex(Vector3((v[0] as Vector2).x, 0.0, (v[0] as Vector2).y))
	return st.commit()


## The jets of one fountain as one mesh: each a tube along its fall, a flat tongue at the lip that draws together and thins.
static func jet_mesh(jets: Array) -> ArrayMesh:
	const ROUND := 10
	const LONG := 22
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ji in jets.size():
		var j: Array = jets[ji]
		var from: Vector3 = j[0]
		var way: Vector2 = j[1]
		var speed := float(j[2])
		var fall := maxf(from.y - float(j[3]), 0.05)
		var whole := sqrt(2.0 * fall / 9.8)
		var side := Vector3(-way.y, 0.0, way.x)
		var ahead := Vector3(way.x, 0.0, way.y)
		var rows: Array = []
		for i in LONG + 1:
			var u := float(i) / float(LONG)
			var t := whole * lerpf(u, sqrt(u), 0.35)
			var at := from + ahead * speed * t + Vector3.DOWN * 4.9 * t * t
			var run := (ahead * speed + Vector3.DOWN * 9.8 * t).normalized()
			var over := side.cross(run).normalized()
			var broad := lerpf(0.062, 0.030, smoothstep(0.0, 0.35, u))      # side to side
			var thick := lerpf(0.018, 0.028, smoothstep(0.0, 0.35, u))
			var row: Array = []
			for k in ROUND + 1:
				var a := TAU * float(k) / float(ROUND)
				row.append([at + side * cos(a) * broad + over * sin(a) * thick, (side * cos(a) / broad + over * sin(a) / thick).normalized(),
					Vector2(float(k) / float(ROUND), clampf((from.y - at.y) / fall, 0.0, 1.0))])
			rows.append(row)
		for i in LONG:
			for k in ROUND:
				for q: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
					var v: Array = ((rows[i + q.x] as Array)[k + q.y])
					st.set_color(Color(float(ji) / 8.0, 0.0, 0.0))
					st.set_normal(v[1])
					st.set_uv(v[2])
					st.set_uv2(Vector2(side.x, side.z))
					st.add_vertex(v[0])
	st.index()
	return st.commit()

class_name SpellFormVfx
extends Node3D
## The look of the seven spell forms (touch, bolt, cone, wave, rune, ward, aura) in the seven schools.
##
## Each school has a body of its own (SpellBody: flame, ice, lightning, water, stone, tendrils, light); the cubes here are
## what flies off it, its marks and the plates of its wards.
##
## The form says how the cubes move and the school says what they are (data/magic/form_looks.json: colour ramp, weight,
## drift, cube shape, light, a 9 x 9 mark): fire climbs and breaks into tongues, ice flies as splinters and sinks, storm
## snaps about in long white threads, water leaps and falls, earth is lit rubble, rot crawls and hangs, sanctity rises as
## gold motes. The mark is set into every rune, ward and aura, so a school reads by shape as well as by colour.
## One cast is one MultiMesh (one draw call) moved on the GPU by fx/spell_cubes.gdshader, one light without shadows and,
## where it lands, a patch of ground left scorched, frosted or wet for RESIDUE_S. No raw random numbers: the cubes read a
## fixed table (RealmRng), so the same cast draws the same.
##
## Nothing here touches the simulation: play() is told of a cast that has already been made. Runes and wards are drawn
## from the bridge's own records (sync_standing), so a loaded game shows the runes it holds, and one that is sprung,
## broken or run out goes with its record.
##
## Sound: `staged(school, form, stage, pos)`; stage is "cast", "impact", "arm", "spring", "raise", "turn", "end".

signal staged(school: String, form: String, stage: String, pos: Vector3)

const VOXEL := 1.0 / 16.0
const LOOKS_REL := "magic/form_looks.json"
const FORMS := {"touch": 0, "bolt": 1, "cone": 2, "wave": 3, "rune": 4, "ward": 5, "aura": 6}
const RESIDUE := 7
const BURST := 8
const CHARGE := 9
## Cubes of a moving form before the school's own `count`.
const COUNT := {0: 110, 1: 220, 2: 260, 3: 420, 6: 150, 8: 90, 9: 26}
## How long each moving form is drawn, past its flight (s).
const LIFE := {0: 0.85, 1: 0.8, 2: 1.0, 3: 0.75, 8: 0.8}
const BOLT_MPS := 24.0               # data/magic/forms.json speed_mps
const WAVE_MPS := 9.0
const AURA_S := 6.0
const RESIDUE_S := 14.0
const RUNE_R := 0.86                 # m; the bridge springs a rune at 0.85 m
const WARD_R := 1.6                  # m; the ward's own radius in the bridge
const MAX_LIVE := 24                 # casts drawn at once; the oldest moving one goes first
const TABLE := 1024
const SEEN_OFF_M := 2.0              # a start further from the true one than an arm and a staff is no staff's head

static var _looks: Dictionary = {}
static var _table: PackedColorArray = []
static var _shader: Shader
static var _box: BoxMesh

var _live: Array[Dictionary] = []    # {id, form, school, node, mat, t, end, light, land, follow, ...}
var _standing := {}                  # "rune:3" / "ward:2" -> live id
var _next := 1
var _hand := {}                      # player slot -> live entry of the charge in the hand


static func looks() -> Dictionary:
	if _looks.is_empty():
		var d: Variant = DataRoot.load_json(LOOKS_REL)
		if d is Dictionary:
			_looks = (d as Dictionary).get("schools", {})
	return _looks


## The look of a school (its own id, or an element of the valley's three spells); heat when unknown.
static func look_of(school: String) -> Dictionary:
	var k := WorldAudioBridge.normalize_spell_school(school)
	return looks().get(k, looks().get("heat", {}))


static func _rand(i: int) -> Color:
	if _table.is_empty():
		var key := RealmRng.hash_string("spell_form_vfx")
		_table.resize(TABLE)
		for k in TABLE:
			_table[k] = Color(RealmRng.draw_f01(1, key, RealmRng.STREAM_MAG_SURGE, k, 0), RealmRng.draw_f01(1, key, RealmRng.STREAM_MAG_SURGE, k, 1),
				RealmRng.draw_f01(1, key, RealmRng.STREAM_MAG_SURGE, k, 2), RealmRng.draw_f01(1, key, RealmRng.STREAM_MAG_SURGE, k, 3))
	return _table[posmod(i, TABLE)]


func _ready() -> void:
	# the pipelines the schools share are built now, not at the first cast: spent bursts, drawn for a few frames
	if DisplayServer.get_name() != "headless":
		for k: String in ["heat", "cold", "water"]:
			var e := _spawn(k, BURST, Vector3.ZERO, 4)
			SpellBody.dress(e, look_of(k), {aim = Vector3.ZERO, radius = 0.01}, _rand)
			e["t"] = 0.0
			e["end"] = 0.5
			(e.mat as ShaderMaterial).set_shader_parameter(&"radius", 0.0)
			(e.node as Node3D).scale = Vector3.ONE * 0.001


# ------------------------------------------------------------------ casting

## Draws a cast of `form` in `school` from `origin` (the hand or the staff's head) to `point` (what it struck, the end of
## a cone or wave, or the ground under a rune, ward or aura). opts: normal (the struck surface, up), follow (Node3D an
## aura goes with), life (s, standing forms), scale (1), speed (bolt m/s), quiet (no `staged`),
## seen_from (Callable -> where a touch or bolt is seen to start, the staff's head: it joins the true line within the first
## metre or two; a stroke or a jet hangs on it while the staff swings on, a flame keeps the place it was let go at),
## marks (false: it struck a body or nothing at all, and leaves no scorch lying there).
## Returns the id spring(), turn_blow() and end() take, or 0.
func play(school: String, form: String, origin: Vector3, point: Vector3, opts: Dictionary = {}) -> int:
	if not FORMS.has(form) or not origin.is_finite() or not point.is_finite():
		return 0
	var k := WorldAudioBridge.normalize_spell_school(school)
	var f := int(FORMS[form])
	var n: Vector3 = opts.get("normal", Vector3.UP)
	n = n.normalized() if n.length_squared() > 0.01 else Vector3.UP
	var sc := float(opts.get("scale", 1.0))
	var look := look_of(k)
	var out: Dictionary
	match f:
		4:
			out = _stand(k, f, point, _rune_tiles(look, n, true), float(opts.get("life", -1.0)))
			if n.y > 0.7:
				SpellBody.dress(out, look, {radius = RUNE_R, life = out.end}, _rand)
		5:
			out = _stand(k, f, point, _ward_tiles(look, point - origin), float(opts.get("life", -1.0)))
			SpellBody.dress(out, look, {aim = point - origin, radius = WARD_R, life = out.end}, _rand)
		6:
			var life := float(opts.get("life", AURA_S))
			var ring := _stand(k, 4, point, _rune_tiles(look, Vector3.UP, false), life)
			ring["follow"] = opts.get("follow", null)
			out = _spawn(k, f, point, int(COUNT[6] * float(look.get("count", 1.0)) * float(look.get("debris", 0.45))))
			out["end"] = life
			out["follow"] = opts.get("follow", null)
			(out.mat as ShaderMaterial).set_shader_parameter(&"life", life)
			(out.mat as ShaderMaterial).set_shader_parameter(&"radius", 1.05 * sc)
			SpellBody.dress(out, look, {radius = 1.0 * sc, life = life}, _rand)
		_:
			out = _spawn(k, f, origin, int(COUNT[f] * float(look.get("count", 1.0)) * float(look.get("debris", 0.45))))
			var m: ShaderMaterial = out.mat
			var aim := point - origin
			var flight := 0.0
			if f == 1:
				flight = clampf(aim.length() / maxf(1.0, float(opts.get("speed", BOLT_MPS))), 0.04, 2.0)
			elif f == 3:
				flight = clampf(aim.length() / WAVE_MPS, 0.25, 1.4)
			var off: Vector3 = ((opts["seen_from"] as Callable).call() as Vector3) - origin if f <= 1 and opts.has("seen_from") else Vector3.ZERO
			if not off.is_finite() or off.length() > SEEN_OFF_M:
				off = Vector3.ZERO
			m.set_shader_parameter(&"aim", aim)
			m.set_shader_parameter(&"seen_from", off)
			out["off"] = off
			if k != "heat" and opts.has("seen_from"):
				out["staff_head"] = opts["seen_from"]
			m.set_shader_parameter(&"up_n", n)
			m.set_shader_parameter(&"flight", maxf(flight, 0.01))
			m.set_shader_parameter(&"radius", {0: 0.45, 1: 1.0, 2: 1.0, 3: 0.95}[f] * sc)
			m.set_shader_parameter(&"floor_y", point.y - origin.y - 0.02 if n.y > 0.7 else -1000.0)
			out["aim"] = aim
			out["fly"] = flight
			out["land"] = flight if f == 1 else (0.07 if f == 0 else flight * 0.6)
			var floor_at := point.y - origin.y - 0.02 if n.y > 0.7 else -1000.0
			SpellBody.dress(out, look, {aim = aim, seen_from = off, normal = n, flight = flight if f in [1, 3] else (0.07 if f == 0 else 0.01),
				radius = {0: 0.45, 1: 1.0, 2: 1.0, 3: 0.95}[f] * sc, floor_y = floor_at, ring = bool(opts.get("ring", true))}, _rand)
			out["end"] = flight + maxf(float(LIFE[f]), SpellBody.SHARD_S + 0.1 if k in ["cold", "earth"] else 1.9)
			out["normal"] = n
			out["leaves"] = {0: 0.3, 1: 0.55, 2: 0.0, 3: 0.0}[f] * sc if bool(opts.get("marks", true)) else 0.0
			if f == 3:
				out["trail"] = true
	if not bool(opts.get("quiet", false)):
		staged.emit(k, form, "arm" if f == 4 else ("raise" if f >= 5 else "cast"), point if f >= 4 else origin)
	return int(out.id)


## A rune is stepped on, or a ward breaks: its tiles leap up and burn out.
func spring(id: int) -> void:
	var e := _entry(id)
	if e.is_empty() or float(e.get("spent", -1.0)) >= 0.0:
		return
	e["spent"] = e.t
	e["end"] = float(e.t) + 1.0
	for mt: ShaderMaterial in e.mats:
		mt.set_shader_parameter(&"spent_t", e.t)
	var at: Vector3 = (e.node as Node3D).position
	if int(e.form) == 4:
		var b := _spawn(String(e.school), BURST, at + Vector3.UP * 0.05, int(COUNT[8] * float(look_of(String(e.school)).get("count", 1.0))))
		b["end"] = float(LIFE[8])
		(b.mat as ShaderMaterial).set_shader_parameter(&"radius", 1.1)
		SpellBody.dress(b, look_of(String(e.school)), {aim = Vector3.ZERO, radius = 1.1, floor_y = -0.06}, _rand)
		b["end"] = SpellBody.SHARD_S + 0.1
		_leave(String(e.school), at, Vector3.UP, 0.8)
	staged.emit(String(e.school), "rune" if int(e.form) == 4 else "ward", "spring", at)


## A blow or a spell at `pos` is turned aside by ward `id`: a ring runs out over its plates from there.
func turn_blow(id: int, pos: Vector3) -> void:
	var e := _entry(id)
	if e.is_empty() or int(e.form) != 5:
		return
	(e.mat as ShaderMaterial).set_shader_parameter(&"hit", Vector4(pos.x, pos.y, pos.z, e.t))
	e["flare"] = 0.35
	staged.emit(String(e.school), "ward", "turn", pos)


## Lets a standing form go out (over half a second).
func end(id: int) -> void:
	var e := _entry(id)
	if e.is_empty() or (float(e.end) >= 0.0 and float(e.end) - float(e.t) < 0.5):
		return
	e["end"] = float(e.t) + 0.5
	for mt: ShaderMaterial in e.mats:
		mt.set_shader_parameter(&"life", e.end)
	staged.emit(String(e.school), String(FORMS.find_key(int(e.form))), "end", (e.node as Node3D).position)


## The spell gathering at the staff's head while the cast is held: amount 0..1 (0 lets it go).
func charge(player_slot: int, school: String, at: Vector3, amount: float) -> void:
	var e: Dictionary = _hand.get(player_slot, {})
	if amount <= 0.01:
		if not e.is_empty():
			e["end"] = minf(float(e.t) + 0.12, float(e.end)) if float(e.end) >= 0.0 else float(e.t) + 0.12
			_hand.erase(player_slot)
		return
	var k := WorldAudioBridge.normalize_spell_school(school)
	if e.is_empty() or String(e.school) != k or not is_instance_valid(e.node):
		if not e.is_empty():
			e["end"] = e.t
		e = _spawn(k, CHARGE, at, COUNT[CHARGE])
		_hand[player_slot] = e
	(e.node as Node3D).position = at
	(e.mat as ShaderMaterial).set_shader_parameter(&"radius", amount)
	e["glow"] = amount * 0.5


## Draws every armed rune and standing ward the bridge holds on the sites in `xf_of` {site id: Transform3D}, and lets go
## of those it no longer holds. Call a few times a second.
func sync_standing(bridge: ValleyM9SpellBridge, xf_of: Dictionary) -> void:
	if bridge == null:
		return
	var want := {}
	for kind: String in ["rune", "ward"]:
		for rec: Dictionary in bridge.standing(kind):
			var sid := String(rec.site_id)
			if not xf_of.has(sid):
				continue
			var key := "%s:%d" % [kind, int(rec.id)]
			want[key] = true
			if _standing.has(key) and not _entry(int(_standing[key])).is_empty():
				continue
			var xf: Transform3D = xf_of[sid]
			var at: Vector3 = xf * (rec.pos as Vector3)
			var face: Vector3 = xf.basis * (rec.get("dir", Vector3.BACK) as Vector3)
			_standing[key] = play(String(rec.substance), kind, at - face, at, {quiet = _standing.has(key)})
	for key: String in _standing.keys():
		if want.has(key):
			continue
		var id := int(_standing[key])
		_standing.erase(key)
		var parts := key.split(":")
		if bridge.was_spent(parts[0], int(parts[1])):
			spring(id)
		else:
			end(id)


func standing_id(kind: String, id: int) -> int:
	return int(_standing.get("%s:%d" % [kind, id], 0))


func live_count() -> int:
	return _live.size()


func clear() -> void:
	for e: Dictionary in _live:
		_free(e)
	_live.clear()
	_standing.clear()
	_hand.clear()


# ------------------------------------------------------------------ drawing

func _entry(id: int) -> Dictionary:
	for e: Dictionary in _live:
		if int(e.id) == id:
			return e
	return {}


func _spawn(school: String, form: int, at: Vector3, count: int, tiles: Array = []) -> Dictionary:
	if _shader == null:
		_shader = load("res://magic/fx/spell_cubes.gdshader")
		_box = BoxMesh.new()
		_box.size = Vector3.ONE * VOXEL
	var look := look_of(school)
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter(&"form", form)
	var ramp: Array = look.get("ramp", ["#ffffff", "#ffffff", "#808080", "#202020"])
	if form == RESIDUE:
		ramp = [look.residue, look.residue, look.residue, look.residue]
	for i in 4:
		m.set_shader_parameter(StringName("c%d" % i), Color.html(String(ramp[i])))
	m.set_shader_parameter(&"boost", float(look.get("boost", 1.0)) if form != RESIDUE else 1.0)
	m.set_shader_parameter(&"glow", float(look.get("glow", 1.0)) if form != RESIDUE else 0.0)
	for p: String in ["rise", "gravity", "swirl", "jag", "drag"]:
		m.set_shader_parameter(StringName(p), float(look.get(p, 0.0)))
	var c: Array = look.get("cube", [1.5, 1.5])
	m.set_shader_parameter(&"cube", Vector2(float(c[0]), float(c[1])))
	m.set_shader_parameter(&"life", -1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _box
	mm.instance_count = tiles.size() if not tiles.is_empty() else count
	var off := _next * 131
	for i in mm.instance_count:
		var r := _rand(i + off)
		if tiles.is_empty():
			mm.set_instance_transform(i, Transform3D.IDENTITY)
		else:
			var tl: Array = tiles[i]                     # [place, basis, order 0..1]
			mm.set_instance_transform(i, Transform3D(tl[1] as Basis, tl[0] as Vector3))
			r.r = float(tl[2])
		mm.set_instance_custom_data(i, r)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-32, -8, -32), Vector3(64, 24, 64))
	mi.position = at
	add_child(mi)
	var e := {id = _next, form = form, school = school, node = mi, mat = m, mats = [m], t = 0.0, end = -1.0, light = null}
	_next += 1
	var li: Array = look.get("light", ["#ffffff", 0.0, 4.0])
	if form != RESIDUE and float(li[1]) > 0.0:
		var o := OmniLight3D.new()
		o.light_color = Color.html(String(li[0]))
		o.omni_range = float(li[2])
		o.omni_attenuation = 1.5
		o.light_specular = 0.3
		o.shadow_enabled = false
		o.light_energy = 0.0
		mi.add_child(o)
		e["light"] = o
		e["power"] = float(li[1])
	_live.append(e)
	if _live.size() > MAX_LIVE:
		for i in _live.size():
			if float(_live[i].end) >= 0.0:
				_free(_live[i])
				_live.remove_at(i)
				break
	return e


func _stand(school: String, form: int, at: Vector3, tiles: Array, life: float) -> Dictionary:
	var e := _spawn(school, form, at, 0, tiles)
	e["end"] = life
	(e.mat as ShaderMaterial).set_shader_parameter(&"life", life)
	return e


func _leave(school: String, at: Vector3, n: Vector3, r: float) -> void:
	if r <= 0.0 or n.y < 0.7:                    # on the ground only: a wall keeps its own stone
		return
	var tiles: Array = []
	var cells := int(ceil(r / VOXEL))
	for z in range(-cells, cells + 1):
		for x in range(-cells, cells + 1):
			var d := Vector2(x, z).length() / cells
			var q := _rand(x * 71 + z * 13 + _next)
			if d + q.r * 0.75 > 1.0:
				continue
			tiles.append([Vector3(x * VOXEL, 0.012, z * VOXEL), Basis.from_scale(Vector3(1.0, 0.5 + q.g * 0.4, 1.0)), d])
	if tiles.is_empty():
		return
	var e := _spawn(school, RESIDUE, at.snapped(Vector3(VOXEL, 0.001, VOXEL)), 0, tiles)
	e["end"] = RESIDUE_S
	(e.mat as ShaderMaterial).set_shader_parameter(&"life", RESIDUE_S)


## The rune's tiles on a surface of normal `n`: a ring of two courses with eight notches, set round in turn, then the
## school's mark (`mark`; an aura keeps the ring alone, his feet stand on the rest).
static func _rune_tiles(look: Dictionary, n: Vector3, mark: bool) -> Array:
	var up := n
	var tx := (Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK)
	tx = (tx - up * tx.dot(up)).normalized()
	var tz := tx.cross(up)
	var b := Basis(tx, up, tz)
	var out: Array = []
	var cells := int(RUNE_R / VOXEL) + 1
	for z in range(-cells, cells + 1):
		for x in range(-cells, cells + 1):
			var p := Vector2(x, z) * VOXEL
			var d := p.length()
			var a := fposmod(atan2(p.y, p.x), TAU) / TAU
			var eighth := absf(fposmod(a * 8.0, 1.0) - 0.5)           # 0.5 on a notch
			var on := absf(d - RUNE_R) < VOXEL * 0.5 or (absf(d - (RUNE_R - 0.15)) < VOXEL * 0.5 and eighth < 0.36) \
				or (d > RUNE_R - 0.15 and d < RUNE_R + 0.1 and eighth > 0.47)
			if on:
				out.append([b * Vector3(p.x, 0.02 / 1.0, p.y), b, a * (0.6 if mark else 1.0)])
	if mark:
		var g: Array = look.get("glyph", [])
		for z in g.size():
			for x in String(g[z]).length():
				if String(g[z])[x] == "#":
					var p := Vector3((x - 4) * VOXEL * 2.0, 0.02, (z - 4) * VOXEL * 2.0)
					out.append([b * p, b * Basis.from_scale(Vector3(1.9, 1.3, 1.9)), 0.62 + 0.38 * float(z * 9 + x) / 81.0])
	return out


## The ward's plates: a bowed wall 2.1 m high across `way`, a lattice of courses between a sill and a crown, the mark in
## the middle at breast height.
static func _ward_tiles(look: Dictionary, way: Vector3) -> Array:
	var f := Vector3(way.x, 0.0, way.z)
	f = f.normalized() if f.length_squared() > 0.001 else Vector3.BACK
	var out: Array = []
	var span := 0.92                                      # rad to each side
	var r := WARD_R
	var nx := int(span * r / VOXEL)
	var ny := 34
	var yaw := atan2(f.x, f.z)
	var g: Array = look.get("glyph", [])
	for y in ny:
		for x in range(-nx, nx + 1):
			var edge := absi(x) >= nx - 1 or y < 2 or y >= ny - 2
			var arch := float(y) > float(ny) * (1.0 - 0.32 * pow(float(x) / nx, 2.0))
			if arch:
				continue
			var crown := float(y + 2) > float(ny) * (1.0 - 0.32 * pow(float(x) / nx, 2.0))
			var gx := int(floor((x + 9.0) / 2.0))
			var gy := int(floor((y - 11.0) / 2.0))
			var in_mark := gx >= 0 and gx < 9 and gy >= 0 and gy < 9
			var lat := posmod(x + y, 8) == 0 or posmod(x - y, 8) == 0
			var on := edge or crown or lat
			var big := 1.0
			if in_mark:
				on = g.size() == 9 and String(g[8 - gy])[gx] == "#"
				big = 1.15
			if not on:
				continue
			var a := yaw + float(x) * VOXEL / r
			var p := Vector3(sin(a) * r, float(y) * VOXEL + 0.03, cos(a) * r) - f * r
			out.append([p, Basis(Vector3.UP, a) * Basis.from_scale(Vector3(big, big, 0.5 if not in_mark else 1.0)), float(y) / ny])
	return out


func _free(e: Dictionary) -> void:
	if is_instance_valid(e.node):
		(e.node as Node).queue_free()


func _process(dt: float) -> void:
	for i in range(_live.size() - 1, -1, -1):
		var e := _live[i]
		if not is_instance_valid(e.node):
			_live.remove_at(i)
			continue
		var t := float(e.t) + dt
		e["t"] = t
		for mt: ShaderMaterial in e.mats:
			mt.set_shader_parameter(&"t", t)
		var f: Variant = e.get("follow", null)
		if f is Node3D and is_instance_valid(f):
			(e.node as Node3D).position = (f as Node3D).global_position
		if e.has("staff_head") and (e["staff_head"] as Callable).is_valid() and t < float(e.get("fly", 0.0)) + 0.5:
			var o := ((e["staff_head"] as Callable).call() as Vector3) - (e.node as Node3D).position
			if o.is_finite() and o.length() <= SEEN_OFF_M:
				e["off"] = o
				for mt: ShaderMaterial in e.mats:
					mt.set_shader_parameter(&"seen_from", o)
		if e.has("land") and t >= float(e.land):
			var at: Vector3 = (e.node as Node3D).position + (e.aim as Vector3)
			e.erase("land")
			staged.emit(String(e.school), String(FORMS.find_key(int(e.form))), "impact", at)
			_leave(String(e.school), at, e.normal, float(e.leaves))
		_shine(e, t)
		if float(e.end) >= 0.0 and t >= float(e.end):
			_free(e)
			_live.remove_at(i)


func _shine(e: Dictionary, t: float) -> void:
	var o: OmniLight3D = e.light
	if o == null:
		return
	var p := float(e.power)
	var k := 0.0
	var end_t := float(e.end)
	var flick := 1.0 + 0.12 * sin(t * 23.0) + 0.08 * sin(t * 37.0 + 1.0)
	match int(e.form):
		0, 8:
			k = exp(-t * 4.5)
			o.position = (e.get("aim", Vector3.ZERO) as Vector3) + Vector3.UP * 0.25
		1:
			var fl := float(e.fly)
			o.position = (e.aim as Vector3) * clampf(t / maxf(fl, 0.01), 0.0, 1.0) + (e.normal as Vector3) * 0.2
			o.position += (e.get("off", Vector3.ZERO) as Vector3) * (1.0 - smoothstep(0.0, 1.8, (e.aim as Vector3).length() * t / maxf(fl, 0.01)))
			k = 0.55 if t < fl else 1.25 * exp(-(t - fl) * 5.0)
		2:
			o.position = (e.aim as Vector3) * clampf(t * 2.2, 0.1, 0.7)
			k = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.35, 0.95, t))
		3:
			var fl3 := float(e.fly)
			end_t = fl3 + float(LIFE[3])
			o.position = (e.aim as Vector3) * clampf(t / maxf(fl3, 0.01), 0.0, 1.0) + Vector3.UP * 0.5
			k = 0.8 * (1.0 - smoothstep(fl3, end_t, t))
		4:
			o.position = Vector3.UP * 0.3
			k = 0.16 + 0.05 * sin(t * 1.6)
			if float(e.get("spent", -1.0)) >= 0.0:
				k = 1.4 * exp(-(t - float(e.spent)) * 4.0)
		5:
			o.position = Vector3.UP * 1.1
			var fr := float(e.get("flare", 0.0))
			e["flare"] = maxf(0.0, fr - get_process_delta_time())
			k = 0.28 + fr * 2.0
			if float(e.get("spent", -1.0)) >= 0.0:
				k *= exp(-(t - float(e.spent)) * 4.0)
		6:
			o.position = Vector3.UP * 0.9
			k = 0.35 * smoothstep(0.0, 0.5, t)
		9:
			k = float(e.get("glow", 0.0)) * 0.5
	if int(e.form) in [4, 5, 6] and end_t >= 0.0:
		k *= clampf((end_t - t) / 0.5, 0.0, 1.0)
	o.light_energy = p * k * flick

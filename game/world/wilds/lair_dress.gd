class_name LairDress
extends MultiMeshInstance3D
## The place a great beast keeps: a trodden ring of broken trunks, the ribs of what it ate, loose bones, and the scales it
## sheds, laid on the world's own ground. One draw call. All of it is low and lies flat enough to walk over, so it needs no
## body of its own and never stands between a hero and the beast. The same at every visit.

const FROM_M := 8.0                    # a beast this long keeps a roost; smaller ones have their lairs' own ground
const PIECES := 114

static var _colors: Dictionary = {}

var laid: Array = []


## A colour of the lairs, from data/monsters/wilds.json.
static func color_of(what: String) -> Color:
	if _colors.is_empty():
		_colors = (DataRoot.load_json("monsters/wilds.json") as Dictionary).get("colors", {})
	return Color(String(_colors.get(what, "white")))


static func wanted(creature: String) -> bool:
	return float(MonsterLook.stature(creature).get("length", 0.0)) >= FROM_M


## How far out its ring lies: room to turn round in.
static func ring_m(creature: String) -> float:
	return clampf(float(MonsterLook.stature(creature).get("length", 0.0)) * 0.62, 6.0, 14.0)


static func make(world: Object, at: Vector3, creature: String, p_seed: int, coat := 0) -> LairDress:
	var d := LairDress.new()
	d.name = "Roost"
	d.top_level = true
	d.position = at
	var body := CylinderMesh.new()
	body.top_radius = 0.36
	body.bottom_radius = 0.5
	body.height = 1.0
	body.radial_segments = 6
	body.rings = 0
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	body.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = body
	mm.instance_count = PIECES
	d.multimesh = mm
	d.laid = lay_out(world, at, creature, p_seed, coat)
	for i in d.laid.size():
		mm.set_instance_transform(i, d.laid[i][0] as Transform3D)
		mm.set_instance_color(i, d.laid[i][1] as Color)
	mm.visible_instance_count = d.laid.size()
	var r := ring_m(creature)
	d.custom_aabb = AABB(Vector3(-r - 4.0, -8.0, -r - 4.0), Vector3(2.0 * r + 8.0, 16.0, 2.0 * r + 8.0))
	d.visibility_range_end = WildBestiary.DRAW_M
	return d


## Every piece of it as [Transform3D from the middle, Color]: from the seed and the ground alone.
static func lay_out(world: Object, at: Vector3, creature: String, p_seed: int, coat := 0) -> Array:
	var out: Array = []
	var cur := RealmRng.Cursor.new(p_seed, hash(creature) & 0x7fffffff, RealmRng.STREAM_MON_SPAWN, 9100)
	var burns := false                                     # one with fire in it chars what it breaks
	for k: Variant in (CreatureLibrary.spec_of(creature).get("mats", {}) as Dictionary):
		burns = burns or String(k) == "glowin"
	var wood := color_of("charred") if burns else color_of("wood")
	var r := ring_m(creature)
	# trunks, torn up and pushed out into a ring, lying along it, with one way in
	var way := cur.next_range(0.0, TAU)
	for i in 26:
		var a := way + 0.35 + (TAU - 0.7) * (float(i) + cur.next_range(-0.3, 0.3)) / 26.0
		var p := Vector2(cos(a), sin(a)) * (r + cur.next_range(-0.9, 0.9))
		_lay(out, world, at, p, -a + cur.next_range(-0.35, 0.35), cur.next_range(2.2, 4.6), cur.next_range(0.22, 0.42), wood.lerp(color_of("wood_dry"), cur.next_range(0.0, 0.25)))
	# two carcasses inside: a spine, and ribs that stand out of the ground
	for k in 2:
		var a := way + PI * 0.6 + k * 1.9
		var c := Vector2(cos(a), sin(a)) * r * 0.66
		var along := a + 1.2 + k
		_lay(out, world, at, c, along, 2.6, 0.16, color_of("spine"))
		for i in 6:
			var o := Vector2(sin(along), cos(along)) * (float(i) - 2.5) * 0.4
			for side: float in [-1.0, 1.0]:
				_rib(out, world, at, c + o, along, side, 0.75 - absf(float(i) - 2.5) * 0.1)
	while out.size() < PIECES - 34:                                 # gnawed bones, anyhow
		var a := cur.next_range(0.0, TAU)
		var q := cur.next_range(0.45, 0.9) * r
		a = way + PI * 0.6 + (0.0 if cur.next_f01() < 0.5 else 1.9) + (a - PI) * 0.22      # most of them by the carcasses
		_lay(out, world, at, Vector2(cos(a), sin(a)) * q, cur.next_range(0.0, TAU), cur.next_range(0.2, 0.55), cur.next_range(0.08, 0.15), color_of("bone").darkened(cur.next_range(0.0, 0.35)))
	var hide := _hide_of(creature, coat)
	while out.size() < PIECES:                                      # shed scales, flat, and its own colour
		var a := cur.next_range(0.0, TAU)
		var q := cur.next_range(0.1, 1.0) * r
		var p := Vector2(cos(a), sin(a)) * q
		var y := float(world.call(&"ground_y_at", at.x + p.x, at.z + p.y)) - at.y
		var s := cur.next_range(0.18, 0.34)
		out.append([Transform3D(Basis(Vector3.UP, a * 3.0) * Basis.from_scale(Vector3(s, 0.03, s * 1.3)), Vector3(p.x, y + 0.02, p.y)), hide.lightened(cur.next_range(0.0, 0.2))])
	return out


## The colour of its hide in the coat it wears.
static func _hide_of(creature: String, coat: int) -> Color:
	var spec := CreatureLibrary.spec_of(creature)
	var own := (spec.get("colors", {}) as Dictionary).duplicate()
	var coats := spec.get("coats", {}) as Dictionary
	if coat >= 0 and coat < coats.size():
		own.merge(((coats.values()[coat] as Dictionary).get("colors", {}) as Dictionary), true)
	for m: String in ["coat", "skin", "scale"]:
		if own.get(m) is String:
			return Color(String(own[m]))
	return color_of("hide")


## A length lying on the ground, sunk in by a third of its thickness. It lies on what is under all of it: the line through
## its ends is let down until no part of it stands more than a hand clear, so that no end hangs in the air over a hollow.
static func _lay(out: Array, world: Object, at: Vector3, p: Vector2, turn: float, length: float, thick: float, tint: Color) -> void:
	var half := Vector2(sin(turn), cos(turn)) * length * 0.5
	var g := PackedFloat32Array()
	for i in 5:
		var q := p + half * (float(i) * 0.5 - 1.0)
		g.append(float(world.call(&"ground_y_at", at.x + q.x, at.z + q.y)) - at.y)
	var down := 0.0
	for i in 5:
		down = maxf(down, lerpf(g[0], g[4], float(i) * 0.25) - g[i] - 0.1)
	var up := thick * 0.2 - minf(down, thick)
	out.append([_between(Vector3(p.x - half.x, g[0] + up, p.y - half.y), Vector3(p.x + half.x, g[4] + up, p.y + half.y), thick), tint])


static func _rib(out: Array, world: Object, at: Vector3, p: Vector2, along: float, side: float, h: float) -> void:
	var off := Vector3(cos(along), 0.0, -sin(along)) * side
	var foot := Vector3(p.x, float(world.call(&"ground_y_at", at.x + p.x, at.z + p.y)) - at.y, p.y) + off * 0.28
	out.append([_between(foot, foot + off * 0.16 + Vector3.UP * h, 0.09), color_of("rib")])


static func _between(a: Vector3, b: Vector3, thick: float) -> Transform3D:
	var up := (b - a).normalized()
	var x := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(x * thick, up * a.distance_to(b), x.cross(up) * thick), (a + b) * 0.5)

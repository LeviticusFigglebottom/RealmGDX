class_name RoadTraffic
extends Node3D
## People and carts on the valley's six roads (AI spec 3, data/ai/road_traffic.json). Every group rides a slot on its
## road; the slot's place is a pure function of the valley time, so traffic is the same on every run of a seed and
## exists whether or not anybody is drawn (tier C). Groups inside the spawn ring are drawn: a walker is one CrowdRig
## draw call, every cart in the valley is one MultiMesh draw call and every mule another.
##
## Decisions recorded in AI_BEHAVIOR_AUDIT_SPEC.md (D-12..D-15): groups ping-pong along the road instead of handing
## over at the map edge; one cart per arterial road (3 carts, cap 4); the switchback is cut 80 m short of the bandit
## camp until the camp is cleared; the deepwood trail is cut 40 m short of the wolf den; roads start 30 m from the
## market cross so a cart never drives through the square.

const TOWN_START_M := 30.0
const ROAD_END_MARGIN_M := 12.0
const TIER_A_M := 40.0
const SHADOW_CASTERS := 1
const GROUP_WEIGHTS := {
	"arterial": [["traveller", 5], ["mule_train", 2], ["pilgrim", 2], ["hunter", 1]],
	"lane": [["traveller", 5], ["pilgrim", 1], ["hunter", 2]],
	"trail": [["hunter", 3], ["traveller", 2]],
}


class Group extends RefCounted:
	var id := 0
	var road := ""
	var klass := ""
	var type := ""
	var dir := 1
	var slot := 0
	var speed := 1.2
	var lane := 0.9
	var phase := 0.0
	var moving_rank := 0.0     # the group moves while rank < the hour's moving share
	var people := 1
	var mules := 0
	var is_cart := false
	var names: Array[String] = []
	var s := 0.0
	var s_dir := 1.0
	var pos := Vector3.ZERO
	var yaw := 0.0
	var moving := true
	var drawn := false
	var slow := 1.0            # 1 = full speed, 0 = stopped for a player
	var s_offset := 0.0        # distance lost to slowing for players
	var aside := 0.0
	var rigs: Array[CrowdRig] = []
	var anims: Array[RigAnimator] = []
	var looks: Array[NpcLook] = []
	var near_last := false
	var dist := INF
	var t := 0.0
	var pose_accum := 0.0


var world: Object = null
var clock: ValleyClock = null
var gate: AmbientBarkGate = null
var world_seed := 1
var visuals := true
var culture: StringName = &"hearthfolk"
var bandits_cleared := false
var groups: Array[Group] = []
var roads: Dictionary = {}      # id -> {pts: PackedVector2Array, cum: PackedFloat32Array, s0, s1, klass}
var counts := {"groups": 0, "moving": 0, "drawn_groups": 0, "drawn_people": 0, "drawn_carts": 0, "drawn_mules": 0, "camped": 0}
var keep_out: Array = []        # [{c: Vector2, r: float, road: String}] for tests

var _doc: Dictionary = {}
var _types: Dictionary = {}
var _spawn_ring := 160.0
var _despawn := 200.0
var _max_carts := 4
var _max_people := 12
var _cart_slow := 8.0
var _cart_stop := 4.0
var _aside_m := 1.2
var _cart_mm: MultiMeshInstance3D = null
var _mule_mm: MultiMeshInstance3D = null
var _rig_root: Node3D = null
var _mat: Material = null
var _glow: Material = null
var _style: RigStyle = null
var _time_s := 0.0
var _last_min := -1.0
var _torn_down := false


func setup(p_world: Object, p_clock: ValleyClock, p_gate: AmbientBarkGate, opts: Dictionary = {}) -> void:
	world = p_world if (p_world != null and is_instance_valid(p_world)) else null
	clock = p_clock
	gate = p_gate
	world_seed = int(opts.get("world_seed", 1))
	visuals = bool(opts.get("visuals", true))
	culture = StringName(String(opts.get("culture", "hearthfolk")))
	bandits_cleared = bool(opts.get("bandits_cleared", false))
	_mat = opts.get("npc_mat", null) as Material
	_glow = opts.get("npc_glow", null) as Material
	_doc = AiData.load_doc("road_traffic")
	for t_v: Variant in (_doc.get("group_types", []) as Array):
		_types[String((t_v as Dictionary)["id"])] = t_v
	var sp: Dictionary = _doc.get("spawn", {}) as Dictionary
	_spawn_ring = float(sp.get("spawn_ring_m", 160.0))
	_despawn = float(sp.get("despawn_m", 200.0))
	_max_carts = int(sp.get("max_carts", 4))
	_max_people = int(sp.get("max_road_people", 12))
	var pl: Dictionary = _doc.get("player", {}) as Dictionary
	_cart_slow = float(pl.get("cart_slow_m", 8.0))
	_cart_stop = float(pl.get("cart_stop_m", 4.0))
	_aside_m = float(pl.get("traveller_step_aside_m", 1.2))
	_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	_build_roads(opts.get("road_splines", {}) as Dictionary)
	_build_groups()
	if visuals:
		_rig_root = Node3D.new()
		_rig_root.name = "RoadPeople"
		add_child(_rig_root)
		_cart_mm = _make_mm("Carts", _cart_mesh(), 8, true)
		_mule_mm = _make_mm("Mules", _mule_mesh(), 16, false)
	_time_s = clock.minute_f() * 60.0 / maxf(clock.time_scale, 0.001) if clock != null else 0.0
	tick(0.0, [])


func teardown() -> void:
	if _torn_down:
		return
	_torn_down = true
	for g: Group in groups:
		g.rigs.clear()
		g.anims.clear()
		g.looks.clear()
	groups.clear()
	for c in get_children():
		remove_child(c)
		c.free()
	_cart_mm = null
	_mule_mm = null
	_rig_root = null
	world = null
	_mat = null
	_glow = null
	_style = null


func _exit_tree() -> void:
	teardown()


func _make_mm(n: String, mesh: Mesh, cap: int, shadow: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.name = n
	mi.multimesh = mm
	mi.material_override = AiProps.material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-300, -40, -300), Vector3(600, 120, 600))
	add_child(mi)
	return mi


static func _cart_mesh() -> ArrayMesh:
	# A covered trade wagon on the voxel grid: bed, sides, four wheels, hoops and a linen tilt. Origin: axle centre on the ground, +z forward.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := AiProps.WOOD
	var dark := AiProps.WOOD_DARK
	var linen := Color(0.80, 0.75, 0.62)
	AiProps.add_box(st, Vector3(0, 13, 0), Vector3(26, 2, 50), wood)
	AiProps.add_box(st, Vector3(-12.5, 18, 0), Vector3(1, 8, 50), dark)
	AiProps.add_box(st, Vector3(12.5, 18, 0), Vector3(1, 8, 50), dark)
	AiProps.add_box(st, Vector3(0, 18, -24.5), Vector3(24, 8, 1), dark)
	AiProps.add_box(st, Vector3(0, 16, 24.5), Vector3(24, 4, 1), dark)
	for wz: float in [-15.0, 15.0]:
		for wx: float in [-15.0, 15.0]:
			AiProps.add_box(st, Vector3(wx, 8, wz), Vector3(2, 16, 6), dark)
			AiProps.add_box(st, Vector3(wx, 8, wz), Vector3(2, 6, 16), dark)
			AiProps.add_box(st, Vector3(wx, 8, wz), Vector3(2.5, 11, 11), wood)
			AiProps.add_box(st, Vector3(wx * 1.05, 8, wz), Vector3(1, 3, 3), AiProps.IRON)
	# The tilt: stepped linen arch.
	AiProps.add_box(st, Vector3(-11, 27, -2), Vector3(2, 10, 40), linen)
	AiProps.add_box(st, Vector3(11, 27, -2), Vector3(2, 10, 40), linen)
	AiProps.add_box(st, Vector3(-8, 34, -2), Vector3(6, 4, 40), linen)
	AiProps.add_box(st, Vector3(8, 34, -2), Vector3(6, 4, 40), linen)
	AiProps.add_box(st, Vector3(0, 37, -2), Vector3(12, 2, 40), linen)
	# Shafts to the mule.
	AiProps.add_box(st, Vector3(-6, 12, 38), Vector3(1, 1, 28), wood)
	AiProps.add_box(st, Vector3(6, 12, 38), Vector3(1, 1, 28), wood)
	# Cargo seen under the tilt.
	AiProps.add_box(st, Vector3(-4, 18, 12), Vector3(8, 8, 8), AiProps.WOOD_PALE)
	AiProps.add_box(st, Vector3(5, 17, 2), Vector3(7, 6, 9), AiProps.CLOTH)
	return st.commit()


static func _mule_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var coat := Color(0.36, 0.29, 0.23)
	var dark := Color(0.22, 0.17, 0.14)
	var muzzle := Color(0.62, 0.56, 0.48)
	AiProps.add_box(st, Vector3(0, 17, 0), Vector3(7, 8, 20), coat)
	for lz: float in [-8.0, 8.0]:
		for lx: float in [-2.5, 2.5]:
			AiProps.add_box(st, Vector3(lx, 6.5, lz), Vector3(2, 13, 2), dark)
	AiProps.add_box(st, Vector3(0, 22, 11), Vector3(4, 9, 5), coat)
	AiProps.add_box(st, Vector3(0, 26, 15), Vector3(4, 5, 8), coat)
	AiProps.add_box(st, Vector3(0, 24.5, 19.5), Vector3(3, 3, 2), muzzle)
	AiProps.add_box(st, Vector3(-1.5, 30.5, 12.5), Vector3(1, 4, 1), dark)
	AiProps.add_box(st, Vector3(1.5, 30.5, 12.5), Vector3(1, 4, 1), dark)
	AiProps.add_box(st, Vector3(0, 16, -10.5), Vector3(1, 7, 1), dark)
	# Pack saddle and two panniers.
	AiProps.add_box(st, Vector3(0, 21.5, -1), Vector3(8, 1, 9), AiProps.LEATHER)
	AiProps.add_box(st, Vector3(-5, 17, -1), Vector3(3, 6, 8), AiProps.CLOTH)
	AiProps.add_box(st, Vector3(5, 17, -1), Vector3(3, 6, 8), AiProps.CLOTH)
	return st.commit()


# ------------------------------------------------------------------ roads and slots

func _build_roads(given: Dictionary) -> void:
	var splines: Dictionary = given
	if splines.is_empty() and world != null:
		var ls: Variant = world.get(&"landscape")
		if ls != null:
			splines = (ls as Object).get(&"road_splines") as Dictionary
	var wl: Dictionary = AiData.load_doc("wildlife")
	var camp := Vector2(-42.0, 172.0)
	var den := Vector2(108.0, 136.0)
	for k_v: Variant in ((wl.get("placement", {}) as Dictionary).get("keep_out", []) as Array):
		var k := k_v as Dictionary
		if String(k.get("what", "")) == "bandit camp":
			camp = AiData.v2(k["xz"])
		elif String(k.get("what", "")) == "wolf den":
			den = AiData.v2(k["xz"])
	keep_out = [{"c": den, "r": 40.0, "road": "deepwood_glade_trail"}]
	if not bandits_cleared:
		keep_out.append({"c": camp, "r": 80.0, "road": "south_watchtower_switchback"})
	for r_v: Variant in (_doc.get("roads", []) as Array):
		var r := r_v as Dictionary
		var id := String(r["id"])
		var pts: PackedVector2Array = splines.get(id, PackedVector2Array())
		if pts.size() < 2:
			continue
		var cum := PackedFloat32Array()
		cum.resize(pts.size())
		cum[0] = 0.0
		for i in range(1, pts.size()):
			cum[i] = cum[i - 1] + pts[i].distance_to(pts[i - 1])
		var total := cum[cum.size() - 1]
		var s0 := 0.0
		# Roads that leave the market cross start outside the square.
		if pts[0].length() < 1.0:
			s0 = TOWN_START_M
		var s1 := total - ROAD_END_MARGIN_M
		for ko: Dictionary in keep_out:
			if String(ko["road"]) != id:
				continue
			for i in pts.size():
				if pts[i].distance_to(ko["c"] as Vector2) < float(ko["r"]):
					s1 = minf(s1, cum[maxi(0, i - 1)])
					break
		if s1 - s0 < 20.0:
			continue
		roads[id] = {"pts": pts, "cum": cum, "s0": s0, "s1": s1, "klass": String(r["class"]), "len": total}


func road_point(id: String, s: float) -> Dictionary:
	var r: Dictionary = roads[id]
	var pts: PackedVector2Array = r["pts"]
	var cum: PackedFloat32Array = r["cum"]
	var lo := 0
	var hi := cum.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if cum[mid] <= s:
			lo = mid
		else:
			hi = mid
	var seg := maxf(cum[hi] - cum[lo], 0.0001)
	var f := clampf((s - cum[lo]) / seg, 0.0, 1.0)
	var d := (pts[hi] - pts[lo]) / seg
	return {"p": pts[lo].lerp(pts[hi], f), "d": d}


func _build_groups() -> void:
	var classes: Dictionary = _doc.get("classes", {}) as Dictionary
	var gid := 0
	for id: String in roads.keys():
		var r: Dictionary = roads[id]
		var klass := String(r["klass"])
		var spacing := float((classes.get(klass, {}) as Dictionary).get("spacing_m", 300.0))
		var n := maxi(1, int(floor(float(r["len"]) / spacing)))
		var rid := AiData.key_id(id)
		for dir in 2:
			for slot in n:
				var g := Group.new()
				gid += 1
				g.id = (rid & 0xFFFFF) * 16 + dir * 8 + slot
				g.road = id
				g.klass = klass
				g.dir = dir
				g.slot = slot
				# One cart per arterial road (the outbound slot 0); everything else is on foot.
				if klass == "arterial" and dir == 0 and slot == 0:
					g.type = "cart"
				else:
					var weights: Array = GROUP_WEIGHTS.get(klass, GROUP_WEIGHTS["lane"])
					var total := 0
					for w: Array in weights:
						total += int(w[1])
					var roll := RealmRng.draw_int_range(world_seed, g.id, RealmRng.STREAM_TRV_ENCOUNTER, 0, 0, 0, total - 1)
					for w: Array in weights:
						roll -= int(w[1])
						if roll < 0:
							g.type = String(w[0])
							break
				var td: Dictionary = _types.get(g.type, {}) as Dictionary
				g.is_cart = bool(td.get("is_cart", false))
				g.speed = float(td.get("speed_mps", 1.2))
				g.lane = float(td.get("lane_offset_m", 0.9))
				var ppl: Array = td.get("people", [1, 1]) as Array
				var stream := RealmRng.STREAM_ECO_CARAVAN if g.is_cart else RealmRng.STREAM_TRV_ENCOUNTER
				g.people = RealmRng.draw_int_range(world_seed, g.id, stream, 1, 0, int(ppl[0]), int(ppl[1]))
				if g.is_cart:
					g.mules = 1
				elif td.has("mules"):
					var mr: Array = td["mules"] as Array
					g.mules = RealmRng.draw_int_range(world_seed, g.id, stream, 2, 0, int(mr[0]), int(mr[1]))
				g.phase = RealmRng.draw_f01(world_seed, g.id, stream, 3, 0)
				g.moving_rank = RealmRng.draw_f01(world_seed, g.id, stream, 4, 0)
				for k in g.people:
					g.names.append(gate.road_name(g.id * 4 + k) if gate != null else "Aldous Reeve")
				groups.append(g)
	counts["groups"] = groups.size()


## Share of groups on the move at an hour (spec 3.3).
func moving_share(minute: float) -> float:
	for b_v: Variant in ((_doc.get("time_of_day", {}) as Dictionary).get("bands", []) as Array):
		var b := b_v as Dictionary
		var from := AiData.parse_hm(String(b["from"]))
		var to := AiData.parse_hm(String(b["to"]))
		if AiData.in_window(int(minute), from, to):
			var m: Variant = b["moving"]
			if m is Array:
				var span := float(posmod(to - from, 1440))
				var f := clampf(float(posmod(int(minute) - from, 1440)) / maxf(span, 1.0), 0.0, 1.0)
				return lerpf(float(m[0]), float(m[1]), f)
			return float(m)
	return 1.0


# ------------------------------------------------------------------ tick

func tick(dt: float, players: Array) -> void:
	if _torn_down or clock == null:
		return
	_time_s += dt
	var minute := clock.minute_f()
	var share := moving_share(minute)
	var night := clock.is_night()
	var c := {"groups": groups.size(), "moving": 0, "drawn_groups": 0, "drawn_people": 0, "drawn_carts": 0, "drawn_mules": 0, "camped": 0}
	var carts := 0
	var mules := 0
	var people := 0
	var shadows := 0
	var order: Array = []
	for g: Group in groups:
		g.t += dt
		g.moving = g.moving_rank < share
		if not g.moving:
			c["camped"] += 1
			g.dist = INF
			_set_drawn(g, false)
			continue
		c["moving"] += 1
		_place(g, dt, players)
		order.append(g)
	order.sort_custom(func(a: Group, b: Group) -> bool: return a.dist < b.dist)
	for g: Group in order:
		var lim := _despawn if g.drawn else _spawn_ring
		var want := visuals and g.dist <= lim and people + g.people <= _max_people
		if want and g.is_cart and carts >= _max_carts:
			want = false
		_set_drawn(g, want)
		if not want:
			continue
		c["drawn_groups"] += 1
		people += g.people
		_draw_group(g, dt, night, shadows < SHADOW_CASTERS and g.dist <= TIER_A_M)
		if g.dist <= TIER_A_M:
			shadows += 1
		var fwd := Vector3(sin(g.yaw), 0.0, cos(g.yaw))
		if g.is_cart and carts < 8:
			var cart_pos := g.pos - fwd * 3.4
			cart_pos.y = _ground(cart_pos.x, cart_pos.z)
			_cart_mm.multimesh.set_instance_transform(carts, Transform3D(Basis(Vector3.UP, g.yaw), cart_pos))
			carts += 1
		for m in g.mules:
			if mules >= 16:
				break
			var back := 0.0 if g.is_cart else 1.8 + 2.6 * float(m)
			var mp := g.pos - fwd * back
			mp.y = _ground(mp.x, mp.z) + absf(sin(g.t * 5.0 + float(m))) * 0.015 * g.slow
			_mule_mm.multimesh.set_instance_transform(mules, Transform3D(Basis(Vector3.UP, g.yaw), mp))
			mules += 1
	if visuals and _cart_mm != null:
		_cart_mm.multimesh.visible_instance_count = carts
		_cart_mm.visible = carts > 0
		_mule_mm.multimesh.visible_instance_count = mules
		_mule_mm.visible = mules > 0
	c["drawn_people"] = people
	c["drawn_carts"] = carts
	c["drawn_mules"] = mules
	counts = c


func _ground(x: float, z: float) -> float:
	if world != null and world.has_method(&"ground_y_at"):
		return float(world.call(&"ground_y_at", x, z))
	return 0.0


## Where the group is now: a ping-pong along its stretch of road from the valley time, less what it lost to players.
func _place(g: Group, dt: float, players: Array) -> void:
	var r: Dictionary = roads[g.road]
	var s0 := float(r["s0"])
	var s1 := float(r["s1"])
	var span := s1 - s0
	var n := float(_slots_on(g))
	var base := (float(g.slot) + g.phase * 0.6) / n * span * 2.0 + (span if g.dir == 1 else 0.0)
	if g.slow < 1.0:
		g.s_offset += g.speed * (1.0 - g.slow) * dt
	var u := fposmod(base + g.speed * _time_s - g.s_offset, span * 2.0)
	g.s_dir = 1.0 if u < span else -1.0
	g.s = s0 + (u if u < span else span * 2.0 - u)
	var rp := road_point(g.road, g.s)
	var d: Vector2 = (rp["d"] as Vector2) * g.s_dir
	var right := Vector2(-d.y, d.x)
	# Nearest player: slow and stop a cart, step a walker aside.
	var p2: Vector2 = (rp["p"] as Vector2) + right * (g.lane if not g.is_cart else 0.6)
	var nearest := INF
	var want_slow := 1.0
	var want_aside := 0.0
	for p_v: Variant in players:
		var pp := p_v as Vector3
		var to := Vector2(pp.x, pp.z) - p2
		var dist := to.length()
		nearest = minf(nearest, dist)
		var ahead := to.dot(d)
		if g.is_cart or g.mules > 0:
			if ahead > -1.0 and absf(to.dot(right)) < 2.4:
				if ahead < _cart_stop:
					want_slow = 0.0
				elif ahead < _cart_slow:
					want_slow = minf(want_slow, (ahead - _cart_stop) / (_cart_slow - _cart_stop))
		elif dist < _aside_m * 2.5 and ahead > -0.5:
			want_aside = _aside_m * (1.0 if to.dot(right) <= 0.0 else -1.0)
	g.slow = move_toward(g.slow, want_slow, dt / (0.4 if want_slow < g.slow else 1.5))
	g.aside = move_toward(g.aside, want_aside, dt * 1.6)
	p2 += right * g.aside
	g.dist = nearest
	g.yaw = lerp_angle(g.yaw, atan2(d.x, d.y), clampf(dt * 4.0, 0.0, 1.0)) if dt > 0.0 else atan2(d.x, d.y)
	g.pos = Vector3(p2.x, _ground(p2.x, p2.y), p2.y)


func _slots_on(g: Group) -> int:
	var classes: Dictionary = _doc.get("classes", {}) as Dictionary
	var spacing := float((classes.get(g.klass, {}) as Dictionary).get("spacing_m", 300.0))
	return maxi(1, int(floor(float((roads[g.road] as Dictionary)["len"]) / spacing)))


func _set_drawn(g: Group, on: bool) -> void:
	if g.drawn == on:
		return
	g.drawn = on
	for rig: CrowdRig in g.rigs:
		rig.visible = on


func _draw_group(g: Group, dt: float, night: bool, shadow: bool) -> void:
	if g.rigs.is_empty():
		_build_people(g)
	var fwd := Vector3(sin(g.yaw), 0.0, cos(g.yaw))
	var right := Vector3(fwd.z, 0.0, -fwd.x)
	g.pose_accum += dt
	var do_pose := g.dist <= TIER_A_M or g.pose_accum >= 0.1
	var pdt := g.pose_accum
	if do_pose:
		g.pose_accum = 0.0
	for i in g.rigs.size():
		var rig := g.rigs[i]
		var off := Vector3.ZERO
		if g.is_cart:
			off = right * -1.3 + fwd * -1.2       # the carter walks at the mule's near side
		elif g.mules > 0:
			off = fwd * 1.4
		else:
			off = fwd * (-1.1 * float(i)) + right * (0.5 * float(i % 2))
		var p := g.pos + off
		p.y = _ground(p.x, p.z)
		rig.position = p
		rig.rotation.y = g.yaw
		rig.set_casts_shadow(shadow and i == 0)
		if do_pose:
			var anim := g.anims[i]
			anim.speed = g.speed * g.slow
			anim.local_vel = Vector3(0.0, 0.0, g.speed * g.slow)
			anim.on_floor = true
			var pose := anim.evaluate(pdt)
			pose = NpcAssembler.apply_posture(pose, g.looks[i], false, 7.0)
			if g.type == "hunter":
				ResidentPoses.apply(pose, &"patrol", g.t)
			elif g.type == "pilgrim" and night:
				ResidentPoses.apply(pose, &"lantern", g.t)
			rig.set_pose(pose)


func _build_people(g: Group) -> void:
	if _mat == null:
		var sm := ShaderMaterial.new()
		sm.shader = ResourceLoader.load("res://shaders/voxel.gdshader") as Shader
		sm.set_shader_parameter(&"conditions", 0.0)
		sm.set_shader_parameter(&"sky_occlusion", 0.0)
		_mat = sm
	if _glow == null:
		var gm := ShaderMaterial.new()
		gm.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader") as Shader
		_glow = gm
	var role := {"cart": &"merchant", "mule_train": &"merchant", "pilgrim": &"priest", "hunter": &"hunter"}.get(g.type, &"commoner") as StringName
	for i in g.people:
		var pid := g.id * 4 + i
		var look := NpcAssembler.look_for({
			person_seed = world_seed * 6151 + pid,
			lineage_seed = pid + 1,
			culture = culture,
			role = role,
			wealth = &"common",
			sex = &"m" if RealmRng.draw_chance(world_seed, pid, RealmRng.STREAM_GEN_NAME, 2, 0, 0.5) else &"f",
			age_band = &"adult",
		}, {culture = culture, wealth = &"common", variety = 1.0, gore = "off"})
		var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), _mat, _glow)
		if rig == null:
			continue
		rig.name = "Road_%d_%d" % [g.id, i]
		rig.set_meta(&"speaker", g.names[i])
		_rig_root.add_child(rig)
		if g.type == "hunter":
			rig.hold(&"weapon_r", AiProps.make_prop(&"spear"))
		elif g.type == "traveller" and i == 0:
			rig.hold(&"weapon_r", AiProps.make_prop(&"sack"))
		g.rigs.append(rig)
		g.anims.append(RigAnimator.new(_style))
		g.looks.append(look)


## A greeting when a player passes a walker (spec 3.4), through the gate under the walker's own name.
func tick_barks(listener_pos: Vector3, listener_forward: Vector3) -> void:
	if gate == null:
		return
	for g: Group in groups:
		if not g.moving:
			continue
		var near := g.pos.distance_to(listener_pos) <= 4.0
		if near and not g.near_last and not g.names.is_empty():
			if RealmRng.draw_chance(world_seed, g.id, RealmRng.STREAM_CNT_TEXT, int(clock.minute_of_day()), 0, 0.5):
				var line := gate.pick_road_line(g.names[0], g.type, g.id)
				if line != "":
					gate.say(g.names[0], line, {"speaker_pos": g.pos, "listener_pos": listener_pos, "listener_forward": listener_forward})
		g.near_last = near


func snapshot() -> Array:
	var out: Array = []
	for g: Group in groups:
		out.append({"id": g.id, "road": g.road, "type": g.type, "dir": g.dir, "s": g.s, "pos": g.pos, "moving": g.moving,
			"drawn": g.drawn, "people": g.people, "mules": g.mules, "names": g.names, "slow": g.slow})
	return out


func drawn_mesh_count() -> int:
	var n := 0
	for g: Group in groups:
		if g.drawn:
			n += g.rigs.size()
	if _cart_mm != null and _cart_mm.visible:
		n += 1
	if _mule_mm != null and _mule_mm.visible:
		n += 1
	return n

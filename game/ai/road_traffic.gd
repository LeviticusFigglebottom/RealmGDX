class_name RoadTraffic
extends Node3D
## People and carts on the valley's six roads (AI spec 3, data/ai/road_traffic.json). Every group rides a slot on its
## road; the slot's place is a pure function of the valley time, so traffic is the same on every run of a seed and
## exists whether or not anybody is drawn (tier C). Groups inside the spawn ring are drawn: a walker is one rig draw
## call; carts, their wheels and each mule pose frame are voxel models (AiVoxelModels), one MultiMesh each.
##
## Wayside stops: a walker passing one of World's roadside vignettes may leave the road for it: stand or crouch at a
## campfire, kneel at a shrine, lean by a milestone, read a signpost. The group's slot waits for it (s_offset), so
## the conveyor stays a function of time plus what each group has lost to players and stops.
##
## Decisions recorded in AI_BEHAVIOR_AUDIT_SPEC.md (D-12..D-15): groups ping-pong along the road instead of handing
## over at the map edge; one cart per arterial road (3 carts, cap 4); the switchback is cut 80 m short of the bandit
## camp until the camp is cleared; the deepwood trail is cut 40 m short of the wolf den; roads start 30 m from the
## market cross so a cart never drives through the square.

const WALK_MOST := 2.0           # m/s: the briskest a road person walks to get back to their place in the group
const TOWN_START_M := 30.0
const ROAD_END_MARGIN_M := 12.0
const TIER_A_M := 40.0
const SHADOW_CASTERS := 1
const CART_BEHIND_M := 2.1          # cart origin (axle) behind the mule in its shafts
const WAGON_BEHIND_M := 3.15        # wagon origin behind its pair (the pole runs between them)
const PAIR_HALF_M := 0.48           # a wagon's two mules stand this far either side of the pole
const VEHICLE_CAP := 4
const STOP_BLEND_S := 2.2           # walking off the road to the spot, and back
## Per stop kind: who may stop, the chance per pass, how long (real seconds), and the pose of each person.
const STOP_KINDS := {
	"campfire": {"chance": 0.6, "dwell": [30.0, 55.0], "poses": [&"warm_hands", &"crouch_fire"]},
	"shrine": {"chance": 0.4, "pilgrim_chance": 1.0, "dwell": [20.0, 40.0], "poses": [&"kneel", &"kneel", &"idle_look"]},
	"milestone": {"chance": 0.4, "dwell": [12.0, 24.0], "poses": [&"lean_rest", &"idle_look"]},
	"signpost": {"chance": 0.35, "dwell": [8.0, 14.0], "poses": [&"idle_look", &"talk"]},
}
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
	var solid: StaticBody3D = null     # a cart's own (_stand_solid)
	var solid_box := AABB()
	var speed := 1.2
	var lane := 0.9
	var phase := 0.0
	var moving_rank := 0.0     # the group moves while rank < the hour's moving share
	var people := 1
	var mules := 0
	var is_cart := false
	var wagon := false         # a four-wheel tilt wagon behind a pair (one of the arterial carts)
	var names: Array[String] = []
	var s := 0.0
	var s_dir := 1.0
	var pos := Vector3.ZERO
	var yaw := 0.0
	var moving := true
	var drawn := false
	var beasts_fresh := true
	var fresh := true          # not drawn a moment ago: its people stand where the group is
	var slow := 1.0            # 1 = full speed, 0 = stopped for a player
	var s_offset := 0.0        # distance lost to slowing for players
	var aside := 0.0
	var rigs: Array[CrowdRig] = []
	var anims: Array[RigAnimator] = []
	var looks: Array[NpcLook] = []
	var beasts := GroupWalk.new()       # pack mules, each after the one before along the road
	var walkers := GroupWalk.new()      # each person walks to their place in the group on their own legs
	var near_last := false
	var dist := INF
	var t := 0.0
	var pose_accum := 0.0
	var travel := 0.0          # metres rolled (wheel turn, mule stride)
	var stop_i := -1           # index into the road's stops while at one
	var stop_t := 0.0
	var stop_dwell := 0.0
	var last_stop := -1        # the stop just passed or used (one decision per pass)
	var stop_n := 0
	var plays: Array[CreatureCrowd.Play] = []   # one a mule
	var mule_at := 0.0         # `travel` when the mules were last drawn
	var held := 0.0            # lane DG: seconds a cart has stood before a road dug through
	var told := false          # ... and said so to whoever is near
	var turned := 0            # ... and how often it has turned back at one
	var turning := false       # ... and is going about now
	var light: Node3D = null   # cloud WE: the lantern of the first of them, after dark
	var yields := false        # cloud WE: a cart keeps to its right, or goes round whoever stands before it
	var side := 1.0            # ... 1 to the right, -1 to the left
	var waited := 0.0          # ... after it has stood this long (s)
	var spoke := false         # ... and its carter has said so
	var lat := NAN             # ... where across the road it drives while its road is cut (NAN: its lane)


var world: Object = null
var clock: ValleyClock = null
var gate: AmbientBarkGate = null
var world_seed := 1
var visuals := true
var culture: StringName = &"hearthfolk"
var bandits_cleared := false
var groups: Array[Group] = []
var roads: Dictionary = {}      # id -> {pts: PackedVector2Array, cum: PackedFloat32Array, s0, s1, klass}
var counts := {"groups": 0, "moving": 0, "drawn_groups": 0, "drawn_people": 0, "drawn_carts": 0, "drawn_mules": 0, "camped": 0, "stopped": 0}
var stops: Dictionary = {}      # road id -> [{kind, s, pos: Vector3, yaw, spots: [{pos, yaw}], busy: group id or 0, id}]
var stops_made := 0
var keep_out: Array = []        # [{c: Vector2, r: float, road: String}] for tests
var parked: Dictionary = {}     # group id -> true: never drawn (a raided cart stands wrecked by the verge, ValleyGroundedProps)

var held: Dictionary = {}       # group id -> true: stands where it is (men across its road, ValleyShare)

var _doc: Dictionary = {}
var _types: Dictionary = {}
var _spawn_ring := 160.0
var _despawn := 200.0
var _max_carts := 4
var _max_people := 12
var _cart_slow := 8.0
var _cart_stop := 4.0
var _aside_m := 1.2
var _meet := {}                 # road_traffic.json `player`.`meet`: how a cart gives way
var meets := true               # tests: false = nobody gives way, as it was
var _were: Array = []           # where the players stood at the last tick, for the way they are going
var _veh_mm: Dictionary = {}    # model ("cart_body", "cart_wheel", "wagon_body", "wagon_wheel_front") -> MultiMeshInstance3D
var _veh_n: Dictionary = {}
var _assemblies: Dictionary = {}   # "cart" | "wagon" -> [{model, at: Vector3 metres, radius}] (body first)
var _mule_mm: Dictionary = {}   # outfit ("cart_harness" | "pack_load") -> CreatureCrowd
var _rig_root: Node3D = null
var _mat: Material = null
var _glow: Material = null
var _style: RigStyle = null
var _rigs: CrowdRigFactory = null
var _own_rigs := false
var breaks := RoadBreaks.new()     # lane DG: where hands have cut a road
var _time_s := 0.0
var _last_min := -1.0
var _torn_down := false
var _fs := {}


## Cloud WE: what the ground leaves of their pace to those who walk and those who drive (WeatherActs.pace).
var pace_foot := 1.0
var pace_cart := 1.0


func setup(p_world: Object, p_clock: ValleyClock, p_gate: AmbientBarkGate, opts: Dictionary = {}) -> void:
	var _qt := ValleyLife.QB()
	setup_q25(p_world, p_clock, p_gate, opts)
	ValleyLife.QE("road_traffic.setup", _qt)


func setup_q25(p_world: Object, p_clock: ValleyClock, p_gate: AmbientBarkGate, opts: Dictionary = {}) -> void:
	world = p_world if (p_world != null and is_instance_valid(p_world)) else null
	clock = p_clock
	gate = p_gate
	world_seed = int(opts.get("world_seed", 1))
	visuals = bool(opts.get("visuals", true))
	culture = StringName(String(opts.get("culture", "hearthfolk")))
	bandits_cleared = bool(opts.get("bandits_cleared", false))
	_mat = opts.get("npc_mat", null) as Material
	_glow = opts.get("npc_glow", null) as Material
	_rigs = opts.get("rigs", null) as CrowdRigFactory
	if _rigs == null and visuals:
		_rigs = CrowdRigFactory.new(false, culture)
		_own_rigs = true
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
	_meet = pl.get("meet", {}) as Dictionary
	_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	_build_roads(opts.get("road_splines", {}) as Dictionary)
	_build_groups()
	_build_stops(opts.get("vignettes", null))
	if visuals:
		_rig_root = Node3D.new()
		_rig_root.name = "RoadPeople"
		add_child(_rig_root)
		# Vehicles are assemblies from the data (voxel_props.json assemblies): a body and its wheels at the hub
		# markers. Each model is one mesh shared by every cart through one MultiMesh.
		for an: String in ["cart", "wagon"]:
			var parts: Array = []
			for p_v: Variant in ((AiVoxelModels.doc().get("assemblies", {}) as Dictionary).get(an, []) as Array):
				var pd := p_v as Dictionary
				var model := String(pd["model"])
				var at: Array = pd["at"]
				var is_body := parts.is_empty()
				parts.append({"model": model, "at": Vector3(float(at[0]), float(at[1]), float(at[2])) * AiVoxelModels.S,
					"radius": 0.0 if is_body else AiVoxelModels.size_m(model).y * 0.5})
				if not _veh_mm.has(model):
					_veh_mm[model] = _make_mm("Vehicle_" + model, model, VEHICLE_CAP * (1 if is_body else 4), is_body)
					_veh_n[model] = 0
			_assemblies[an] = parts
		for outfit: String in ["cart_harness", "pack_load"]:
			var crowd := CreatureCrowd.make("Mules_" + outfit, "mule", [outfit], 16, true)
			add_child(crowd)
			_mule_mm[outfit] = crowd
	_time_s = clock.minute_f() * 60.0 / maxf(clock.time_scale, 0.001) if clock != null else 0.0
	tick(0.0, [])


func teardown() -> void:
	var _qt := ValleyLife.QB()
	teardown_q25()
	ValleyLife.QE("road_traffic.teardown", _qt)


func teardown_q25() -> void:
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
	_veh_mm.clear()
	_veh_n.clear()
	_assemblies.clear()
	_mule_mm.clear()
	stops.clear()
	if _own_rigs and _rigs != null:
		_rigs.close()
	_rigs = null
	_rig_root = null
	world = null
	_mat = null
	_glow = null
	_style = null


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q25()
	ValleyLife.QE("road_traffic._exit_tree", _qt)


func _exit_tree_q25() -> void:
	teardown()


func _make_mm(n: String, model: String, cap: int, shadow: bool) -> MultiMeshInstance3D:
	var _qt := ValleyLife.QB()
	var _qr: MultiMeshInstance3D = _make_mm_q25(n, model, cap, shadow)
	ValleyLife.QE("road_traffic._make_mm", _qt)
	return _qr


func _make_mm_q25(n: String, model: String, cap: int, shadow: bool) -> MultiMeshInstance3D:
	var mi := AiVoxelModels.make_multimesh(n, model, cap, shadow)
	mi.custom_aabb = AABB(Vector3(-300, -40, -300), Vector3(600, 120, 600))
	add_child(mi)
	return mi


# ------------------------------------------------------------------ roads and slots

func _build_roads(given: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_build_roads_q25(given)
	ValleyLife.QE("road_traffic._build_roads", _qt)


func _build_roads_q25(given: Dictionary) -> void:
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


## The wayside stops on each road, from World's vignette anchors (WorldGrammar.get_vignette_anchors, contract W-1)
## or a test's own list. A stop's place along the road is the nearest point of the road line to the vignette.
func _build_stops(given: Variant) -> void:
	var _qt := ValleyLife.QB()
	_build_stops_q25(given)
	ValleyLife.QE("road_traffic._build_stops", _qt)


func _build_stops_q25(given: Variant) -> void:
	var anchors: Array = []
	if given is Array:
		anchors = given as Array
	elif world != null:
		var ls: Variant = world.get(&"landscape")
		var plan: Variant = (ls as Object).get(&"site_plan") if ls != null else null
		var grammar: Variant = (plan as Object).get(&"grammar") if plan != null else null
		if grammar != null and (grammar as Object).has_method(&"get_vignette_anchors"):
			anchors = (grammar as Object).call(&"get_vignette_anchors") as Array
		if ls != null:
			var lm: Dictionary = (ls as Object).get(&"landmarks") as Dictionary
			if lm.has("wayside_shrine"):
				var sp: Vector3 = lm["wayside_shrine"]
				var have := false
				for a_v: Variant in anchors:
					var ap: Vector3 = (a_v as Dictionary)["pos"]
					if String((a_v as Dictionary).get("type", "")) in ["shrine", "wayside_shrine"] and ap.distance_to(sp) < 12.0:
						have = true
				if not have:
					anchors = anchors.duplicate()
					anchors.append({"id": "wayside_shrine", "type": "shrine", "pos": sp, "yaw": INF})
	var sid := 0
	for a_v: Variant in anchors:
		var a := a_v as Dictionary
		var kind := ""
		match String(a.get("type", "")):
			"campfire", "roadside_campfire", "cart_rest": kind = "campfire"
			"shrine", "wayside_shrine": kind = "shrine"
			"milestone": kind = "milestone"
			"junction_signpost": kind = "signpost"
		if kind == "" or (kind == "campfire" and a.get("fire", null) == null and String(a.get("type", "")) != "campfire"):
			continue
		var ap: Vector3 = a["pos"]
		var a2 := Vector2(ap.x, ap.z)
		# The nearest road (the anchor names one, but a junction's vignette may sit nearer another).
		var best_road := ""
		var best_s := 0.0
		var best_d := 14.0
		for rid: String in roads.keys():
			var r: Dictionary = roads[rid]
			var pts: PackedVector2Array = r["pts"]
			var cum: PackedFloat32Array = r["cum"]
			for i in range(1, pts.size()):
				var q := Geometry2D.get_closest_point_to_segment(a2, pts[i - 1], pts[i])
				var d := q.distance_to(a2)
				var sq := cum[i - 1] + q.distance_to(pts[i - 1])
				if d < best_d and sq > float(r["s0"]) + 3.0 and sq < float(r["s1"]) - 3.0:
					best_d = d
					best_road = rid
					best_s = sq
		if best_road == "":
			continue
		var rp := road_point(best_road, best_s)
		var to_road := (rp["p"] as Vector2) - a2
		var fwd2 := to_road.normalized() if to_road.length() > 0.2 else Vector2(0, 1)
		var fwd := Vector3(fwd2.x, 0.0, fwd2.y)             # from the vignette toward the road
		var right := Vector3(fwd.z, 0.0, -fwd.x)
		var face_in := atan2(-fwd.x, -fwd.z)               # looking at the vignette from the road side
		var spots: Array = []
		match kind:
			"campfire":
				var fire: Vector3 = a["fire"] if a.get("fire", null) is Vector3 else ap
				for off: Vector2 in [Vector2(0.55, 1.75), Vector2(-0.95, 1.5)]:
					var sp := fire + right * off.x + fwd * off.y
					spots.append({"pos": sp, "yaw": atan2(fire.x - sp.x, fire.z - sp.z)})
			"shrine":
				for off: Vector2 in [Vector2(0.0, 1.25), Vector2(0.8, 1.55), Vector2(-0.9, 2.0)]:
					var sp := ap + right * off.x + fwd * off.y
					spots.append({"pos": sp, "yaw": atan2(ap.x - sp.x, ap.z - sp.z)})
			"milestone":
				spots.append({"pos": ap + right * 0.62 + fwd * 0.1, "yaw": atan2(fwd.x, fwd.z) + 0.35})
				spots.append({"pos": ap - right * 0.9 + fwd * 0.7, "yaw": atan2(fwd.x, fwd.z) - 0.6})
			"signpost":
				spots.append({"pos": ap + fwd * 1.0 + right * 0.3, "yaw": face_in})
				spots.append({"pos": ap + fwd * 1.3 - right * 0.6, "yaw": face_in + 0.5})
		for sp_d: Dictionary in spots:
			var sp: Vector3 = sp_d["pos"]
			sp.y = _ground(sp.x, sp.z)
			sp_d["pos"] = sp
		sid += 1
		if not stops.has(best_road):
			stops[best_road] = []
		(stops[best_road] as Array).append({"kind": kind, "s": best_s, "pos": ap, "spots": spots, "busy": 0, "id": sid, "anchor": String(a.get("id", ""))})


## Starts and ends wayside stops for a group on foot.
func _tick_stop(g: Group, dt: float, minute: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_stop_q25(g, dt, minute)
	ValleyLife.QE("road_traffic._tick_stop", _qt)


func _tick_stop_q25(g: Group, dt: float, minute: float) -> void:
	var list: Array = stops.get(g.road, []) as Array
	if g.stop_i >= 0:
		g.stop_t += dt
		if g.stop_t >= g.stop_dwell or g.stop_i >= list.size():
			_end_stop(g)
		return
	if g.is_cart or g.mules > 0 or list.is_empty():
		return
	for i in list.size():
		var st: Dictionary = list[i]
		var d := absf(g.s - float(st["s"]))
		if g.last_stop == i:
			if d > 8.0:
				g.last_stop = -1
			continue
		if d > maxf(1.0, g.speed * dt * 1.5) or int(st["busy"]) != 0:
			continue
		g.last_stop = i
		g.stop_n += 1
		var k: Dictionary = STOP_KINDS[String(st["kind"])]
		var chance := float(k["chance"])
		if g.type == "pilgrim" and k.has("pilgrim_chance"):
			chance = float(k["pilgrim_chance"])
		if String(st["kind"]) == "campfire" and (minute >= 17.0 * 60.0 or minute < 8.0 * 60.0):
			chance = 0.9                               # a fire draws people in the cold hours
		if not RealmRng.draw_chance(world_seed, g.id, RealmRng.STREAM_TRV_ENCOUNTER, 100 + g.stop_n, i, chance):
			continue
		var dw: Array = k["dwell"]
		g.stop_i = i
		g.stop_t = 0.0
		g.stop_dwell = RealmRng.draw_float_range(world_seed, g.id, RealmRng.STREAM_TRV_ENCOUNTER, 100 + g.stop_n, i + 64, float(dw[0]), float(dw[1]))
		st["busy"] = g.id
		stops_made += 1
		return


func _end_stop(g: Group) -> void:
	var _qt := ValleyLife.QB()
	_end_stop_q25(g)
	ValleyLife.QE("road_traffic._end_stop", _qt)


func _end_stop_q25(g: Group) -> void:
	var list: Array = stops.get(g.road, []) as Array
	if g.stop_i >= 0 and g.stop_i < list.size():
		(list[g.stop_i] as Dictionary)["busy"] = 0
	g.stop_i = -1
	g.stop_t = 0.0


## 0 on the road .. 1 at the spot.
func _stop_blend(g: Group) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _stop_blend_q25(g)
	ValleyLife.QE("road_traffic._stop_blend", _qt)
	return _qr


func _stop_blend_q25(g: Group) -> float:
	if g.stop_i < 0:
		return 0.0
	return smoothstep(0.0, 1.0, minf(g.stop_t, g.stop_dwell - g.stop_t) / STOP_BLEND_S)


## What a test or a capture needs to find a stop: [{road, kind, pos, s, busy}].
func stop_roster() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = stop_roster_q25()
	ValleyLife.QE("road_traffic.stop_roster", _qt)
	return _qr


func stop_roster_q25() -> Array:
	var out: Array = []
	for rid: String in stops.keys():
		for st: Dictionary in (stops[rid] as Array):
			out.append({"road": rid, "kind": st["kind"], "pos": st["pos"], "s": st["s"], "busy": st["busy"], "anchor": st["anchor"]})
	return out


func road_point(id: String, s: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = road_point_q25(id, s)
	ValleyLife.QE("road_traffic.road_point", _qt)
	return _qr


func road_point_q25(id: String, s: float) -> Dictionary:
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
	var _qt := ValleyLife.QB()
	_build_groups_q25()
	ValleyLife.QE("road_traffic._build_groups", _qt)


func _build_groups_q25() -> void:
	var classes: Dictionary = _doc.get("classes", {}) as Dictionary
	var gid := 0
	var arterial_carts := 0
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
				# One cart per arterial road (the outbound slot 0); everything else is on foot. The second arterial
				# road's is a four-wheel tilt wagon behind a pair.
				if klass == "arterial" and dir == 0 and slot == 0:
					g.type = "cart"
					g.wagon = arterial_carts == 1
					arterial_carts += 1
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
					g.mules = 2 if g.wagon else 1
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
	var _qt := ValleyLife.QB()
	var _qr: float = moving_share_q25(minute)
	ValleyLife.QE("road_traffic.moving_share", _qt)
	return _qr


func moving_share_q25(minute: float) -> float:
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
	var _qt := ValleyLife.QB()
	tick_q25(dt, players)
	ValleyLife.QE("road_traffic.tick", _qt)


func tick_q25(dt: float, players: Array) -> void:
	if _torn_down or clock == null:
		return
	_time_s += dt
	if _own_rigs:
		_rigs.begin_frame()
	_fs = {"build": 0, "build_us": 0, "place_us": 0, "draw_us": 0}
	var tpl := Time.get_ticks_usec()
	var minute := clock.minute_f()
	var share := moving_share(minute)
	var night := clock.is_night()
	var c := {"groups": groups.size(), "moving": 0, "drawn_groups": 0, "drawn_people": 0, "drawn_carts": 0, "drawn_mules": 0, "camped": 0, "stopped": 0}
	for o: String in _mule_mm:
		(_mule_mm[o] as CreatureCrowd).begin()
	for f: String in _veh_n.keys():
		_veh_n[f] = 0
	var carts := 0
	var mules := 0
	var people := 0
	var shadows := 0
	var order: Array = []
	breaks.tick(self, roads, dt)
	for g: Group in groups:
		g.t += dt
		g.moving = g.moving_rank < share
		if not g.moving:
			c["camped"] += 1
			g.dist = INF
			if g.stop_i >= 0:
				_end_stop(g)
			_set_drawn(g, false)
			continue
		c["moving"] += 1
		_place(g, dt, players)
		_tick_stop(g, dt, minute)
		if g.stop_i >= 0:
			c["stopped"] += 1
		order.append(g)
	if dt > 0.0:
		_were = players.duplicate()
	order.sort_custom(func(a: Group, b: Group) -> bool: return a.dist < b.dist)
	_fs["place_us"] = Time.get_ticks_usec() - tpl
	tpl = Time.get_ticks_usec()
	for g: Group in order:
		var lim := _despawn if g.drawn else _spawn_ring
		var want := visuals and g.dist <= lim and people + g.people <= _max_people
		if want and g.is_cart and carts >= _max_carts:
			want = false
		if visuals and g.rigs.size() < g.people and g.dist <= _despawn:
			# Its people are described on the worker as it nears the ring and built one a frame; it is drawn once
			# all of them are there.
			if want:
				var tb := Time.get_ticks_usec()
				var had := g.rigs.size()
				_build_people(g)
				_fs["build"] = int(_fs["build"]) + g.rigs.size() - had
				_fs["build_us"] = int(_fs["build_us"]) + Time.get_ticks_usec() - tb
			else:
				_request_people(g)
			if g.rigs.size() < g.people:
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
		if g.is_cart and carts < VEHICLE_CAP:
			var cart_pos := g.pos - fwd * (WAGON_BEHIND_M if g.wagon else CART_BEHIND_M)
			cart_pos.y = _ground(cart_pos.x, cart_pos.z)
			# The bed follows the slope between where the team stands and where the wheels are.
			var rise := g.pos.y - cart_pos.y
			var tilt := -atan2(rise, WAGON_BEHIND_M if g.wagon else CART_BEHIND_M)
			var cb := Basis(Vector3.UP, g.yaw) * Basis(Vector3.RIGHT, clampf(tilt, -0.3, 0.3))
			_stand_solid(g, Transform3D(cb, cart_pos), players)
			var first := true
			for part: Dictionary in (_assemblies["wagon" if g.wagon else "cart"] as Array):
				var model := String(part["model"])
				var k := int(_veh_n[model])
				var mm := (_veh_mm[model] as MultiMeshInstance3D).multimesh
				if k >= mm.instance_count:
					continue
				if first:
					mm.set_instance_transform(k, Transform3D(cb, cart_pos))
					first = false
				else:
					# A wheel on its hub marker; wheel turn = distance rolled / its own radius.
					var roll := Basis(Vector3.RIGHT, g.travel / maxf(float(part["radius"]), 0.1))
					mm.set_instance_transform(k, Transform3D(cb * roll, cart_pos + cb * (part["at"] as Vector3)))
				_veh_n[model] = k + 1
			carts += 1
		var right_v := Vector3(fwd.z, 0.0, -fwd.x)
		for m in g.mules:
			if mules >= 16:
				break
			var back := 0.0 if g.is_cart else 1.8 + 2.6 * float(m)
			var mp := g.pos - fwd * back
			if g.wagon:
				mp += right_v * (PAIR_HALF_M if m == 0 else -PAIR_HALF_M)
			var beast_yaw := g.yaw
			var rolled := clampf(g.travel - g.mule_at, 0.0, 1.0)
			var stands := g.slow <= 0.08
			if not g.is_cart:
				# A train follows its road: each mule goes where the one before it went, not swung round behind the leader.
				var rp := road_point(g.road, clampf(g.s - back * g.s_dir, 0.0, float((roads[g.road] as Dictionary)["len"])))
				var rd := (rp["d"] as Vector2) * g.s_dir
				var spot := (rp["p"] as Vector2) + Vector2(-rd.y, rd.x) * (g.lane + g.aside)
				g.beasts.step(m, dt, spot, rd * g.speed * g.slow, atan2(rd.x, rd.y), WALK_MOST, g.beasts_fresh)
				mp = Vector3(g.beasts.at[m].x, 0.0, g.beasts.at[m].y)
				beast_yaw = g.beasts.face[m]
				rolled = g.beasts.travelled[m]
				stands = g.beasts.speed(m) <= 0.0
			mp.y = _ground(mp.x, mp.z)
			# The feet go by the metres the group has rolled; standing when it has stopped for somebody.
			while g.plays.size() <= m:
				g.plays.append(CreatureCrowd.Play.new())
				g.plays[-1].phase = fmod(float(g.plays.size()) * 0.37, 1.0)
			var crowd := _mule_mm["cart_harness" if g.is_cart else "pack_load"] as CreatureCrowd
			crowd.advance(g.plays[m], "stand" if stands else "walk", dt, rolled, 0.35)
			var bf := Vector3(sin(beast_yaw), 0.0, cos(beast_yaw))
			var ahead := mp + bf * 0.7
			var behind := mp - bf * 0.7
			var climb := -atan2(_ground(ahead.x, ahead.z) - _ground(behind.x, behind.z), 1.4)
			crowd.add(Transform3D(Basis(Vector3.UP, beast_yaw) * Basis(Vector3.RIGHT, clampf(climb, -0.3, 0.3)), mp), g.plays[m], (m + g.people) % 2)
			mules += 1
		g.mule_at = g.travel
		g.beasts_fresh = false
	if visuals:
		for f: String in _veh_mm.keys():
			var vmi := _veh_mm[f] as MultiMeshInstance3D
			vmi.multimesh.visible_instance_count = int(_veh_n[f])
			vmi.visible = int(_veh_n[f]) > 0
		for o: String in _mule_mm:
			(_mule_mm[o] as CreatureCrowd).finish()
	_fs["draw_us"] = Time.get_ticks_usec() - tpl - int(_fs["build_us"])
	c["drawn_people"] = people
	c["drawn_carts"] = carts
	c["drawn_mules"] = mules
	counts = c


## A cart is solid to whoever walks into it: one box round its body, carried along with it, and only once nobody stands
## where it is (it closes round nobody).
func _stand_solid(g: Group, xf: Transform3D, players: Array) -> void:
	var _qt := ValleyLife.QB()
	_stand_solid_q25(g, xf, players)
	ValleyLife.QE("road_traffic._stand_solid", _qt)


func _stand_solid_q25(g: Group, xf: Transform3D, players: Array) -> void:
	if g.solid == null or not is_instance_valid(g.solid):
		var model := String(((_assemblies["wagon" if g.wagon else "cart"] as Array)[0] as Dictionary)["model"])
		g.solid = StaticBody3D.new()
		g.solid.name = "CartSolid"
		g.solid.collision_layer = 0
		g.solid.collision_mask = 0
		g.solid_box = AABB()
		for a: AABB in PropSolids.boxes(model):
			g.solid_box = a if g.solid_box.size == Vector3.ZERO else g.solid_box.merge(a)
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		(cs.shape as BoxShape3D).size = g.solid_box.size
		cs.position = g.solid_box.get_center()
		g.solid.add_child(cs)
		add_child(g.solid)
	g.solid.transform = xf
	var clear := true
	var reach := g.solid_box.grow(0.34)
	for p_v: Variant in players:
		var l := xf.affine_inverse() * (p_v as Vector3)
		if l.x > reach.position.x and l.x < reach.end.x and l.z > reach.position.z and l.z < reach.end.z:
			clear = false
	if clear:
		g.solid.collision_layer = 1
	elif g.solid.collision_layer == 1 and g.slow > 0.02:
		g.solid.collision_layer = 0             # it rolls onto somebody: it lets go of them


func _ground(x: float, z: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _ground_q25(x, z)
	ValleyLife.QE("road_traffic._ground", _qt)
	return _qr


func _ground_q25(x: float, z: float) -> float:
	if world != null and world.has_method(&"ground_y_at"):
		return float(world.call(&"ground_y_at", x, z))
	return 0.0


## Where the group is now: a ping-pong along its stretch of road from the valley time, less what it lost to players.
func _place(g: Group, dt: float, players: Array) -> void:
	var _qt := ValleyLife.QB()
	_place_q25(g, dt, players)
	ValleyLife.QE("road_traffic._place", _qt)


func _place_q25(g: Group, dt: float, players: Array) -> void:
	var r: Dictionary = roads[g.road]
	var s0 := float(r["s0"])
	var s1 := float(r["s1"])
	var span := s1 - s0
	var n := float(_slots_on(g))
	var base := (float(g.slot) + g.phase * 0.6) / n * span * 2.0 + (span if g.dir == 1 else 0.0)
	if g.slow < 1.0:
		g.s_offset += g.speed * (1.0 - g.slow) * dt
	if g.stop_i >= 0:
		g.s_offset += g.speed * g.slow * dt          # the slot waits while its people are at a wayside stop
	else:
		g.travel += g.speed * g.slow * dt
	var u := fposmod(base + g.speed * _time_s - g.s_offset, span * 2.0)
	g.s_dir = 1.0 if u < span else -1.0
	g.s = s0 + (u if u < span else span * 2.0 - u)
	var rp := road_point(g.road, g.s)
	var d: Vector2 = (rp["d"] as Vector2) * g.s_dir
	var right := Vector2(-d.y, d.x)
	# Nearest player: slow and stop a cart, step a walker aside.
	var p2: Vector2 = (rp["p"] as Vector2) + right * (g.lane if not g.is_cart else 0.6)
	var hold := false
	if g.is_cart and (breaks.by_road.has(g.road) or not is_nan(g.lat)):      # lane DG: round a road dug through, or not on
		hold = _at_break(g, dt)
		var lane := 0.6 * g.s_dir                      # to the right going out
		var lat := breaks.lateral(g.road, g.s, lane)
		var next := breaks.lateral(g.road, g.s + g.s_dir * 0.5, lane)
		g.lat = move_toward(g.lat, lat, 1.4 * dt) if g.drawn and not is_nan(g.lat) and dt > 0.0 else lat
		p2 = (rp["p"] as Vector2) + right * (g.lat * g.s_dir)
		d = (d + right * ((next - lat) * 2.0 * g.s_dir)).normalized()
		if not breaks.by_road.has(g.road) and absf(g.lat - lane) < 0.01:
			g.lat = NAN
	var nearest := INF
	var want_slow := pace_cart if g.is_cart or g.mules > 0 else pace_foot
	var want_aside := 0.0
	var give := 0.0
	var met := false
	for pi in players.size():
		var pp := players[pi] as Vector3
		var to := Vector2(pp.x, pp.z) - p2
		var dist := to.length()
		nearest = minf(nearest, dist)
		var ahead := to.dot(d)
		if g.is_cart or g.mules > 0:
			var over := to.dot(right)
			var came := (pp - (_were[pi] as Vector3)) / dt if dt > 0.0 and pi < _were.size() else Vector3.ZERO
			var comes := -Vector2(came.x, came.z).dot(d)            # m/s: a gallop is given way to from further off
			if comes > 40.0:
				comes = 0.0                                         # set down there, not ridden
			if meets and ahead > -_num("tail_m") and ahead < maxf(_num("see_m"), comes * _num("see_s")) and absf(over) < _num("lane_m"):
				if g.yields or ahead > _cart_stop and comes > 0.5 or g.waited > _num("stand_s"):
					met = true
					if not g.yields:                             # to its right, unless he is there already
						g.side = 1.0 if over < 0.6 else -1.0
					var turn_out := _room(g, p2, d, right * g.side, clampf(over * g.side + _num("clear_m"), 0.0, _num("over_m")))
					if turn_out > absf(give):
						give = turn_out * g.side
				if g.slow < 0.1 and ahead > 0.0 and ahead < _cart_stop + 1.0:
					g.waited += dt
			if ahead > -1.0 and absf(over - g.aside) < (2.4 if not met else _num("clear_m") - 0.15):
				if met and ahead > _num("nose_m") and absf(give) > absf(g.aside) + 0.05:
					want_slow = minf(want_slow, 0.35 if ahead < _cart_stop else (0.7 if ahead < _cart_slow else 1.0))      # turning out, still on the roll
				elif ahead < _cart_stop:
					want_slow = 0.0
				elif ahead < _cart_slow:
					want_slow = minf(want_slow, (ahead - _cart_stop) / (_cart_slow - _cart_stop))
		elif dist < _aside_m * 2.5 and ahead > -0.5:
			want_aside = _aside_m * (1.0 if to.dot(right) <= 0.0 else -1.0)
	if hold or held.has(g.id):
		want_slow = 0.0
	if g.is_cart or g.mules > 0:
		if met and not g.yields:
			g.spoke = false
		elif not met and nearest > _cart_slow:
			g.waited = 0.0
		g.yields = met
		want_aside = give
	g.slow = move_toward(g.slow, want_slow, dt / (0.4 if want_slow < g.slow else 1.5))
	var was := g.aside
	var wheels := g.is_cart or g.mules > 0
	g.aside = move_toward(g.aside, want_aside, dt * (1.6 if not wheels else 0.9 * g.slow + 0.05 * float(g.yields)))      # a cart turns out as it rolls
	p2 += right * g.aside
	if wheels and dt > 0.0 and absf(g.aside - was) > 0.0001:
		d = (d * maxf(g.speed * g.slow, 0.5) + right * ((g.aside - was) / dt)).normalized()
	g.dist = nearest
	if g.turning and dt > 0.0 and g.drawn:            # lane DG: a cart turned back goes about slowly
		g.yaw = rotate_toward(g.yaw, atan2(d.x, d.y), dt * 0.7)
	else:
		g.yaw = lerp_angle(g.yaw, atan2(d.x, d.y), clampf(dt * 4.0, 0.0, 1.0)) if dt > 0.0 else atan2(d.x, d.y)
	if absf(angle_difference(g.yaw, atan2(d.x, d.y))) < 0.4:
		g.turning = false
	g.pos = Vector3(p2.x, _ground(p2.x, p2.y), p2.y)
	if parked.has(g.id):
		g.dist = INF                 # out of every draw ring: its wreck is drawn where it was raided


func _num(key: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _num_q25(key)
	ValleyLife.QE("road_traffic._num", _qt)
	return _qr


func _num_q25(key: String) -> float:
	return float(_meet.get(key, {"see_m": 26.0, "see_s": 4.5, "tail_m": 6.0, "lane_m": 3.2, "clear_m": 2.0, "over_m": 1.8, "nose_m": 2.2, "stand_s": 10.0, "say_m": 14.0}[key]))


## How far to its right (m, at most `want`) a team can go here: nothing solid, no water and no bank beside the road.
func _room(g: Group, p2: Vector2, d: Vector2, right: Vector2, want: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _room_q25(g, p2, d, right, want)
	ValleyLife.QE("road_traffic._room", _qt)
	return _qr


func _room_q25(g: Group, p2: Vector2, d: Vector2, right: Vector2, want: float) -> float:
	if want <= 0.0 or breaks.by_road.has(g.road) or not is_nan(g.lat) or world == null or not world.has_method(&"is_walkable"):
		return want if want <= 0.0 or world == null or not world.has_method(&"is_walkable") else 0.0
	var y0 := _ground(p2.x, p2.y)
	var out := 0.0
	while out < want:
		var next := minf(want, out + 0.4)
		for along: float in [0.0, 2.5]:
			var q := p2 + right * (next + 0.9) + d * along         # the wheel's own outer edge
			var y := _ground(q.x, q.y)
			if absf(y - y0) > 0.6 or not bool(world.call(&"is_walkable", Vector3(q.x, y, q.y))):
				return out
		out = next
	return out


## lane DG: a cart before a cut in its road that has no way round stands off it (true), backs away when it was dug too near
## its feet, and turns back when it has waited long enough.
func _at_break(g: Group, dt: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _at_break_q25(g, dt)
	ValleyLife.QE("road_traffic._at_break", _qt)
	return _qr


func _at_break_q25(g: Group, dt: float) -> bool:
	if g.turning:
		return true
	var br := breaks.ahead(g.road, g.s, g.s_dir)
	var stop := RoadBreaks.num("stop_m")
	if br.is_empty() or not is_nan(float(br["side"])) or float(br["gap"]) > stop + 0.5:
		g.held = 0.0
		g.told = false
		return false
	var gap := float(br["gap"])
	if gap < stop - 1.0:
		var back := stop - gap
		if g.drawn and gap > 0.0:
			back = minf(back, RoadBreaks.num("back_mps") * dt)
		g.s_offset += back
	g.held += dt
	if g.held >= RoadBreaks.num("wait_s") and gap >= stop - 1.0:
		var r: Dictionary = roads[g.road]
		var gone := (g.s - float(r["s0"])) if g.s_dir > 0.0 else (float(r["s1"]) - g.s)      # since its last end of the road
		g.s_offset += 2.0 * gone - (float(r["s1"]) - float(r["s0"])) * 2.0 if g.s_dir > 0.0 else 2.0 * gone
		g.held = 0.0
		g.told = false
		g.turned += 1
		g.turning = true
	return true


func _slots_on(g: Group) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slots_on_q25(g)
	ValleyLife.QE("road_traffic._slots_on", _qt)
	return _qr


func _slots_on_q25(g: Group) -> int:
	var classes: Dictionary = _doc.get("classes", {}) as Dictionary
	var spacing := float((classes.get(g.klass, {}) as Dictionary).get("spacing_m", 300.0))
	return maxi(1, int(floor(float((roads[g.road] as Dictionary)["len"]) / spacing)))


func _set_drawn(g: Group, on: bool) -> void:
	var _qt := ValleyLife.QB()
	_set_drawn_q25(g, on)
	ValleyLife.QE("road_traffic._set_drawn", _qt)


func _set_drawn_q25(g: Group, on: bool) -> void:
	if g.drawn == on:
		return
	g.drawn = on
	g.fresh = true
	g.beasts_fresh = true
	if not on and g.solid != null and is_instance_valid(g.solid):
		g.solid.collision_layer = 0
	for rig: CrowdRig in g.rigs:
		rig.visible = on


func _draw_group(g: Group, dt: float, night: bool, shadow: bool) -> void:
	var _qt := ValleyLife.QB()
	_draw_group_q25(g, dt, night, shadow)
	ValleyLife.QE("road_traffic._draw_group", _qt)


func _draw_group_q25(g: Group, dt: float, night: bool, shadow: bool) -> void:
	var fwd := Vector3(sin(g.yaw), 0.0, cos(g.yaw))
	var right := Vector3(fwd.z, 0.0, -fwd.x)
	g.pose_accum += dt
	var wait := ValleyResidents.pose_step(g.dist, true)
	var do_pose := g.pose_accum >= wait
	var pdt := g.pose_accum
	if do_pose:
		g.pose_accum = 0.0
	var blend := _stop_blend(g)
	var stop: Dictionary = {}
	if g.stop_i >= 0:
		stop = (stops[g.road] as Array)[g.stop_i]
	for i in g.rigs.size():
		var rig := g.rigs[i]
		var off := Vector3.ZERO
		if g.is_cart:
			off = right * (-1.75 if g.wagon else -1.3) + fwd * -1.2       # the carter walks at the team's near side
		elif g.mules > 0:
			off = fwd * 1.4
		else:
			off = fwd * (-1.1 * float(i)) + right * (0.5 * float(i % 2))
		var p := g.pos + off
		var yaw := g.yaw
		var pace := Vector2(fwd.x, fwd.z) * (g.speed * g.slow if g.stop_i < 0 else 0.0)
		var stop_pose: StringName = &""
		if blend > 0.0:
			var spots: Array = stop["spots"]
			var spot: Dictionary = spots[i % spots.size()]
			var sp: Vector3 = spot["pos"]
			if i >= spots.size():
				sp += Vector3(0.7, 0.0, 0.5)
			if blend >= 0.999:
				yaw = float(spot["yaw"])
				var poses: Array = (STOP_KINDS[String(stop["kind"])] as Dictionary)["poses"]
				stop_pose = poses[i % poses.size()]
			p = p.lerp(sp, blend)
		g.walkers.step(i, dt, Vector2(p.x, p.z), pace, yaw, WALK_MOST, g.fresh)
		var here := g.walkers.at[i]
		var walk := g.walkers.speed(i)
		p = Vector3(here.x, _ground(here.x, here.y), here.y)
		rig.position = p
		rig.rotation.y = g.walkers.face[i]
		rig.set_casts_shadow(shadow and i == 0)
		if do_pose:              # (the whole group at one rate)
			var anim := g.anims[i]
			anim.speed = walk
			anim.local_vel = g.walkers.local_vel(i)
			anim.on_floor = true
			var pose := anim.evaluate(pdt)
			pose = NpcAssembler.apply_posture(pose, g.looks[i], false, 7.0)
			if stop_pose != &"":
				ResidentPoses.apply(pose, stop_pose, g.t + float(i) * 1.7, rig.leg_drop_m)
			elif g.type == "traveller" and i == 0:
				ResidentPoses.apply(pose, &"sack", g.t)
			elif g.type == "hunter":
				ResidentPoses.apply(pose, &"patrol", g.t)
			elif g.type == "pilgrim":
				if i == 0:
					ResidentPoses.apply(pose, &"staff", anim.phase)
			if i == 0 and g.light != null and is_instance_valid(g.light):      # who is abroad after dark carries a light
				g.light.visible = night
				if night and stop_pose == &"":
					ResidentPoses.apply(pose, &"lantern", g.t)
			rig.set_pose(pose)
		elif walk > 0.0 and wait < ValleyResidents.LEGS_BEYOND_S:
			g.anims[i].legs_on(rig, dt)
	g.fresh = false


func _person_role(g: Group) -> StringName:
	var _qt := ValleyLife.QB()
	var _qr: StringName = _person_role_q25(g)
	ValleyLife.QE("road_traffic._person_role", _qt)
	return _qr


func _person_role_q25(g: Group) -> StringName:
	return {"cart": &"merchant", "mule_train": &"merchant", "pilgrim": &"priest", "hunter": &"hunter"}.get(g.type, &"commoner") as StringName


func _look_person(g: Group, i: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _look_person_q25(g, i)
	ValleyLife.QE("road_traffic._look_person", _qt)
	return _qr


func _look_person_q25(g: Group, i: int) -> Dictionary:
	var pid := g.id * 4 + i
	return {
		person_seed = world_seed * 6151 + pid,
		lineage_seed = pid + 1,
		culture = culture,
		role = _person_role(g),
		wealth = &"common",
		sex = &"m" if RealmRng.draw_chance(world_seed, pid, RealmRng.STREAM_GEN_NAME, 2, 0, 0.5) else &"f",
		age_band = &"adult",
	}


func _request_people(g: Group) -> void:
	var _qt := ValleyLife.QB()
	_request_people_q25(g)
	ValleyLife.QE("road_traffic._request_people", _qt)


func _request_people_q25(g: Group) -> void:
	for i in range(g.rigs.size(), g.people):
		_rigs.request("road:%d:%d" % [g.id, i], _look_person(g, i), {culture = culture, wealth = &"common", variety = 1.0, gore = "off"})


## Takes the group's figures from the rig factory, in order, as far as they are ready and this frame's budget goes.
func _build_people(g: Group) -> void:
	var _qt := ValleyLife.QB()
	_build_people_q25(g)
	ValleyLife.QE("road_traffic._build_people", _qt)


func _build_people_q25(g: Group) -> void:
	if _mat == null:
		_mat = RigBake.material()      # the rig material: what the camera's actor fade dithers
	_request_people(g)
	for i in range(g.rigs.size(), g.people):
		var got := _rigs.take("road:%d:%d" % [g.id, i], _mat, _glow)
		if got.is_empty():
			return
		var rig := got["rig"] as CrowdRig
		if rig == null:
			return
		rig.name = "Road_%d_%d" % [g.id, i]
		rig.set_meta(&"speaker", g.names[i])
		rig.visible = g.drawn
		_rig_root.add_child(rig)
		if g.type == "hunter":
			rig.hold(&"weapon_r", AiProps.make_prop(&"spear"))
		elif g.type == "traveller" and i == 0:
			rig.hold(&"weapon_r", AiProps.make_prop(&"sack"))
		elif g.type == "pilgrim" and i == 0:
			rig.hold(&"weapon_r", AiProps.make_prop(&"staff"))
		if i == 0:
			g.light = AiProps.make_prop(&"lantern")
			g.light.visible = false
			rig.hold(&"weapon_l", g.light)
		g.rigs.append(rig)
		g.anims.append(RigAnimator.new(_style).fit(rig))
		g.looks.append(got["look"] as NpcLook)
		g.anims[-1].walk = WalkStyle.of(g.looks[-1], g.id * 4 + i)
		if g.type == "traveller" and i == 0:
			g.anims[-1].load_k = 0.7            # his sack


## A greeting when a player passes a walker (spec 3.4), through the gate under the walker's own name.
func tick_barks(listener_pos: Vector3, listener_forward: Vector3) -> void:
	var _qt := ValleyLife.QB()
	tick_barks_q25(listener_pos, listener_forward)
	ValleyLife.QE("road_traffic.tick_barks", _qt)


func tick_barks_q25(listener_pos: Vector3, listener_forward: Vector3) -> void:
	if gate == null:
		return
	for g: Group in groups:
		if not g.moving:
			continue
		if g.held > 1.5 and not g.told and not g.names.is_empty() and g.pos.distance_to(listener_pos) <= RoadBreaks.num("say_m"):      # lane DG
			g.told = gate.say(g.names[0], RoadBreaks.words(g.id + g.turned), {"speaker_pos": g.pos, "listener_pos": listener_pos, "listener_forward": listener_forward,
				"head_node": g.rigs[0] if g.drawn and not g.rigs.is_empty() else null, "head_height": g.rigs[0].height if g.drawn and not g.rigs.is_empty() else 1.7})
		if g.yields and not g.spoke and not g.names.is_empty() and g.pos.distance_to(listener_pos) <= _num("say_m"):
			var lines: Array = _meet.get("words_stood" if g.waited > 1.0 else "words", [])
			g.spoke = lines.is_empty() or gate.say(g.names[0], String(lines[posmod(g.id + int(clock.minute_of_day()), lines.size())]), {"speaker_pos": g.pos, "listener_pos": listener_pos, "listener_forward": listener_forward,
				"head_node": g.rigs[0] if g.drawn and not g.rigs.is_empty() else null, "head_height": g.rigs[0].height if g.drawn and not g.rigs.is_empty() else 1.7})
		var near := g.pos.distance_to(listener_pos) <= 4.0
		if near and not g.near_last and not g.names.is_empty():
			if RealmRng.draw_chance(world_seed, g.id, RealmRng.STREAM_CNT_TEXT, int(clock.minute_of_day()), 0, 0.5):
				var line := gate.pick_road_line(g.names[0], g.type, g.id, g.road, g.s_dir)
				if line != "":
					var head: CrowdRig = g.rigs[0] if (g.drawn and not g.rigs.is_empty()) else null
					gate.say(g.names[0], line, {"speaker_pos": g.pos, "listener_pos": listener_pos, "listener_forward": listener_forward,
						"head_node": head, "head_height": head.height if head != null else 1.7})
		g.near_last = near


## Where every moving cart and wagon team is (wildlife looks up at them as they pass).
func vehicle_points() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = vehicle_points_q25()
	ValleyLife.QE("road_traffic.vehicle_points", _qt)
	return _qr


func vehicle_points_q25() -> Array:
	var out: Array = []
	for g: Group in groups:
		if g.is_cart and g.moving:
			out.append(g.pos)
	return out


## The last tick's work, for AiDirector's slow-frame notes.
func frame_note() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = frame_note_q25()
	ValleyLife.QE("road_traffic.frame_note", _qt)
	return _qr


func frame_note_q25() -> String:
	var bits: Array[String] = []
	for k: String in _fs.keys():
		if int(_fs[k]) != 0:
			bits.append("%s %s" % [k, ("%.1fms" % (float(_fs[k]) / 1000.0)) if k.ends_with("_us") else str(_fs[k])])
	return " ".join(bits)


## Lane N (ValleyShare): the cart of `road` sets out from the town's end now, outward bound. Its id, 0 when none is about.
func send_off(road: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = send_off_q25(road)
	ValleyLife.QE("road_traffic.send_off", _qt)
	return _qr


func send_off_q25(road: String) -> int:
	if clock == null:
		return 0
	for g: Group in groups:
		if g.road != road or not g.is_cart or parked.has(g.id) or g.moving_rank >= moving_share(clock.minute_f()):
			continue
		if g.stop_i >= 0:
			_end_stop(g)
		var r: Dictionary = roads[road]
		var span := float(r["s1"]) - float(r["s0"])
		var base := (float(g.slot) + g.phase * 0.6) / float(_slots_on(g)) * span * 2.0 + (span if g.dir == 1 else 0.0)
		g.s_offset = base + g.speed * _time_s - 0.5
		g.moving = true
		_place(g, 0.0, [])
		return g.id
	return 0


func group_pos(id: int) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = group_pos_q25(id)
	ValleyLife.QE("road_traffic.group_pos", _qt)
	return _qr


func group_pos_q25(id: int) -> Vector3:
	for g: Group in groups:
		if g.id == id:
			return g.pos
	return Vector3.INF


## The road `ahead_m` before group `id`, the way it is going: {pos, dir}.
func point_ahead(id: int, ahead_m: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = point_ahead_q25(id, ahead_m)
	ValleyLife.QE("road_traffic.point_ahead", _qt)
	return _qr


func point_ahead_q25(id: int, ahead_m: float) -> Dictionary:
	for g: Group in groups:
		if g.id == id:
			var r: Dictionary = roads[g.road]
			var rp := road_point(g.road, clampf(g.s + ahead_m * g.s_dir, 0.0, float(r["len"])))
			var p: Vector2 = rp["p"]
			var d: Vector2 = (rp["d"] as Vector2) * g.s_dir
			return {"pos": Vector3(p.x, _ground(p.x, p.y), p.y), "dir": Vector3(d.x, 0.0, d.y)}
	return {"pos": Vector3.ZERO, "dir": Vector3.FORWARD}


func roster() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = roster_q25()
	ValleyLife.QE("road_traffic.roster", _qt)
	return _qr


func roster_q25() -> Array:
	var out: Array = []
	for g: Group in groups:
		out.append({"id": g.id, "road": g.road, "type": g.type, "dir": g.dir, "s": g.s, "pos": g.pos, "moving": g.moving, "stop": g.stop_i,
			"drawn": g.drawn, "people": g.people, "mules": g.mules, "names": g.names, "slow": g.slow, "wagon": g.wagon, "yaw": g.yaw, "held": g.held > 0.0})
	return out


func drawn_mesh_count() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = drawn_mesh_count_q25()
	ValleyLife.QE("road_traffic.drawn_mesh_count", _qt)
	return _qr


func drawn_mesh_count_q25() -> int:
	var n := 0
	for g: Group in groups:
		if g.drawn:
			n += g.rigs.size()
	for f: String in _veh_mm.keys():
		if (_veh_mm[f] as MultiMeshInstance3D).visible:
			n += 1
	for f: String in _mule_mm.keys():
		if (_mule_mm[f] as MultiMeshInstance3D).visible:
			n += 1
	return n

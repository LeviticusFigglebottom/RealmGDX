class_name ValleySight
extends RefCounted
## Lane N review (INBOX_Z 03:00 ET, "Seen by me in the pictures"; docs/cloud/n/reach/review_band.md): a wild place is
## found only when it is in view, and every place has room to be seen.
##   sees      line of sight from an eye to a place over the walked ground and whatever is solid (trees, craft,
##             props): a few rays to the place's point and its sides; each ray marches over the ground's height and
##             asks the physics space for a static body in the way (the place's own model, within IGNORE_NEAR_M of
##             its point, does not hide it).
##   clearing  before the flora is sown (ValleyWorld.build), each place, nest and ground the plan will put down gets a
##             clear disc of KEEP_M (trees then stand KEEP_M + 3.5 m off, undergrowth KEEP_M + 1.5 m) and a lane
##             to the nearest road (LANE_HALF_M each side of the line), so from the road its model is in view.
## Pure reads; no RNG; nothing saved.

const CLEAR_M := 8.0            # no tree, thicket or rock reaches within this of a place (the promise tests hold)
const GRASS_M := 2.2             # ... and the grass stops this near it: no shaven disc (QA AUDIT_8)
const KEEP_M := 10.0            # keep_clear radius round a place (VoxelOverworld pads trees 3.5 m, undergrowth 1.5 m:
                                # trunks 13.5 m off, undergrowth 11.5 m, so crowns and stones stay out of CLEAR_M)
const LANE_HALF_M := 1.5        # a lane's keep-out half width (trees 5 m off its line)
const LANE_MAX_M := 110.0       # a place farther than this from any road gets no lane (its clearing only)
const SIGHT_M := 32.0           # a place in view this near is found (it was 16 m in sight or not)
const AT_M := 4.0               # standing on it is finding it, whatever the eye says
const EYE_H := 1.6
const IGNORE_NEAR_M := 5.0      # a hit this near the place's point is the place itself (its stand-in model)
const MARCH_STEP_M := 1.0
const ROAD_STEP_M := 4.0        # road points tried for a place's way, one every this along each road piece
const ROAD_TRIES := 24          # the nearest this many are tried for a sight of the place over the ground


## The points of a place an eye may see: its middle at two heights and its two sides, as seen from `eye`.
static func targets(eye: Vector3, at: Vector3) -> Array:
	var d := Vector2(at.x - eye.x, at.z - eye.z)
	var side := Vector3(-d.y, 0.0, d.x).normalized() * 2.0 if d.length() > 0.01 else Vector3(2.0, 0.0, 0.0)
	return [at + Vector3(0.0, 1.2, 0.0), at + Vector3(0.0, 2.6, 0.0), at + side + Vector3(0.0, 1.0, 0.0), at - side + Vector3(0.0, 1.0, 0.0)]


## True when the ray eye -> to stays above the ground `ground` (Callable(x, z) -> y) all the way.
static func over_ground(eye: Vector3, to: Vector3, ground: Callable) -> bool:
	var flat := Vector2(to.x - eye.x, to.z - eye.z).length()
	var n := maxi(2, int(ceil(flat / MARCH_STEP_M)))
	for i in range(1, n):
		var p := eye.lerp(to, float(i) / float(n))
		if p.y < float(ground.call(p.x, p.z)) - 0.05:
			return false
	return true


## The first static body in the way of eye -> to, or {} (a body this near `at` is the place's own and is passed).
static func blocker(space: PhysicsDirectSpaceState3D, eye: Vector3, to: Vector3, at: Vector3, exclude: Array[RID]) -> Dictionary:
	if space == null:
		return {}
	var ex: Array[RID] = exclude.duplicate()
	var from := eye
	for _i in 6:
		var q := PhysicsRayQueryParameters3D.create(from, to, 1, ex)
		q.hit_from_inside = false
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return {}
		var hp: Vector3 = hit["position"]
		var c: Object = hit.get("collider")
		if Vector2(hp.x - at.x, hp.z - at.z).length() <= IGNORE_NEAR_M:
			return {}
		if c is StaticBody3D:
			return hit
		ex.append(hit["rid"] as RID)         # a person or a beast in the way is passed: they move
	return {}


## Is the place at `at` in view from `eye`? Any of its points seen by a clear ray is enough.
static func sees(space: PhysicsDirectSpaceState3D, eye: Vector3, at: Vector3, ground: Callable, exclude: Array[RID] = []) -> bool:
	for t: Vector3 in targets(eye, at):
		if over_ground(eye, t, ground) and blocker(space, eye, t, at, exclude).is_empty():
			return true
	return false


## The valley's own reading of `sees` for its player: the eye over his head, the walked ground, his body passed.
static func player_sees(lv: Node, at: Vector3) -> bool:
	var actor := lv.get(&"player_actor") as Node3D
	var w: Variant = lv.get(&"world")
	if actor == null or not is_instance_valid(actor) or w == null or not is_instance_valid(w):
		return false
	var eye := actor.global_position + Vector3(0.0, EYE_H, 0.0)
	var ex: Array[RID] = []
	if actor is CollisionObject3D:
		ex.append((actor as CollisionObject3D).get_rid())
	var space := actor.get_world_3d().direct_space_state if actor.is_inside_tree() else null
	return sees(space, eye, at, Callable(w, &"ground_y_at"), ex)


## Found now? Near enough and in view (or stood on).
static func found_now(lv: Node, at: Vector3, reach_m := SIGHT_M) -> bool:
	var actor := lv.get(&"player_actor") as Node3D
	if actor == null or not is_instance_valid(actor):
		return false
	var p := actor.global_position
	var d := Vector2(at.x - p.x, at.z - p.z).length()
	if d <= AT_M:
		return true
	var we := WeWeatherLife.on(lv)
	return d <= reach_m * (we.eyes() if we != null else 1.0) and player_sees(lv, at)      # cloud WE: fog and the dark shorten his sight too


# ------------------------------------------------------------------ the clearings

## The nearest point on any road of `landscape` to (x, z) and its distance: [Vector2, float] ([INF, INF] if none).
static func nearest_road(landscape: Object, x: float, z: float) -> Array:
	var segs: Variant = landscape.get(&"_road_segments") if landscape != null else null
	var p := Vector2(x, z)
	var best := Vector2.INF
	var bd := INF
	if not (segs is Array):
		return [best, bd]
	for sg: Dictionary in segs:
		var a: Vector2 = sg["a"]
		var b: Vector2 = sg["b"]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var q := a + ab * t
		var d := q.distance_to(p) - float(sg.get("hw", 0.0))
		if d < bd:
			bd = d
			best = q + (p - q).normalized() * float(sg.get("hw", 0.0)) if (p - q).length() > 0.01 else q
	return [best, bd]


## Road points near (x, z) on the side toward it, nearest first: [[Vector2, float]] within LANE_MAX_M, one every
## ROAD_STEP_M along each road piece.
static func road_points(landscape: Object, x: float, z: float) -> Array:
	var segs: Variant = landscape.get(&"_road_segments") if landscape != null else null
	var out: Array = []
	if not (segs is Array):
		return out
	var p := Vector2(x, z)
	for sg: Dictionary in segs:
		var a: Vector2 = sg["a"]
		var b: Vector2 = sg["b"]
		var hw := float(sg.get("hw", 0.0))
		var n := maxi(1, int(ceil(a.distance_to(b) / ROAD_STEP_M)))
		for i in n + 1:
			var q := a.lerp(b, float(i) / float(n))
			var d := q.distance_to(p) - hw
			if d > LANE_MAX_M or d <= 0.0:
				continue
			out.append([q + (p - q).normalized() * hw, d])
	out.sort_custom(func(u: Array, w: Array) -> bool: return float(u[1]) < float(w[1]))
	return out


## Something built by the road (a landmark, a stall, a wayside heap: the site plan's own discs) stands across the way
## from `q` to the place at `at`. What stands at the place itself is not in its way.
static func built_across(landscape: Object, q: Vector2, at: Vector3) -> bool:
	var plan: Variant = landscape.get(&"site_plan") if landscape != null else null
	if not (plan is Object) or plan == null:
		return false
	var a := Vector2(at.x, at.z)
	for st: Dictionary in ((plan as Object).get(&"sites") as Array):
		var p: Vector2 = st["pos"]
		var r := float(st.get("radius", 0.0))
		if r <= 0.0 or p.distance_to(a) <= r + IGNORE_NEAR_M:
			continue
		if Geometry2D.get_closest_point_to_segment(p, q, a).distance_to(p) < r:
			return true
	return false


## The road point a place is given its way from: the nearest whose eye sees the place over the ground with nothing built
## across the line (of the ROAD_TRIES nearest), else the nearest that sees it over the ground, else the nearest. [Vector2, float distance, bool seen] ([INF, INF, false] with no road near).
static func road_for(landscape: Object, at: Vector3) -> Array:
	var pts := road_points(landscape, at.x, at.z)
	if pts.is_empty():
		var nr := nearest_road(landscape, at.x, at.z)
		return [nr[0], nr[1], false]
	var ground := Callable(landscape, &"ground_y_at")
	var tops: Array = [at + Vector3(0.0, 1.2, 0.0), at + Vector3(0.0, 2.6, 0.0)]
	var second: Array = []
	for k in mini(ROAD_TRIES, pts.size()):
		var q: Vector2 = pts[k][0]
		var eye := Vector3(q.x, float(ground.call(q.x, q.y)) + EYE_H, q.y)
		for t: Vector3 in tops:
			if over_ground(eye, t, ground):
				if not built_across(landscape, q, at):
					return [q, pts[k][1], true]
				if second.is_empty():
					second = [q, pts[k][1], true]
				break
	if not second.is_empty():
		return second
	return [pts[0][0], pts[0][1], false]


## What ValleyWorld keeps clear for the places: {circles: [Vector3(x, z, r)], lanes: [[Vector2 a, Vector2 b, half]],
## spots: [{id, pos, road, seen}]} for every place, nest and ground ValleyPlaces will put on `landscape` for `session`.
## `road` is where its way starts (INF: no road within LANE_MAX_M); `seen`: the ground lets the eye there see it.
static func clearings(landscape: Object, session: ValleySession) -> Dictionary:
	var out := {"circles": [], "lanes": [], "spots": [], "grass_to": {}}      # grass_to: circle -> how near the grass comes (the rest of it is for the trees)
	if landscape == null:
		return out
	var lay := ValleyPlaces.new().layout(landscape, session)
	var all: Array = (lay["places"] as Array) + (lay["nests"] as Array)
	for p: Dictionary in all:
		var at: Vector3 = p["pos"]
		(out["circles"] as Array).append(Vector3(at.x, at.z, KEEP_M))
		out["grass_to"][Vector3(at.x, at.z, KEEP_M)] = GRASS_M
		if p.has("mid"):                              # a place with a form of its own: the ground it takes, behind where one stands
			(out["circles"] as Array).append(Vector3((p["mid"] as Vector3).x, (p["mid"] as Vector3).z, float(p["radius"]) + 1.0))
			out["grass_to"][(out["circles"] as Array).back()] = float(p["radius"]) * 0.7
		var rf := road_for(landscape, at)
		var road: Vector2 = rf[0]
		var spot := {"id": String(p["id"]), "pos": at, "road": Vector2.INF, "seen": bool(rf[2])}
		if road.is_finite() and float(rf[1]) <= LANE_MAX_M:
			if float(rf[1]) > KEEP_M:
				(out["lanes"] as Array).append([road, Vector2(at.x, at.z), LANE_HALF_M])
			spot["road"] = road
		(out["spots"] as Array).append(spot)
	return out


## Puts the clearings into `overworld` (before its build): keep_clear discs and keep_lanes. Returns the spots.
static func clear_for_places(overworld: Object, landscape: Object, session: ValleySession) -> Array:
	if overworld == null:
		return []
	var c := clearings(landscape, session)
	(overworld.get(&"keep_clear") as Array).append_array(c["circles"])
	var crowns: Variant = overworld.get(&"place_clear")
	if crowns is Array:
		for s: Dictionary in c["spots"]:
			(crowns as Array).append(Vector3((s["pos"] as Vector3).x, (s["pos"] as Vector3).z, CLEAR_M + 0.1))
	var lanes: Variant = overworld.get(&"keep_lanes")
	if lanes is Array:
		(lanes as Array).append_array(c["lanes"])
	overworld.set_meta(&"grass_to", c["grass_to"])
	overworld.set_meta(&"place_clearings", c["spots"])
	return c["spots"]

extends RefCounted
## Cloud SK magic: how the live tests walk far and below ground (never run alone). In the country: the move key held and
## the camera turned, along the region's own roads (tests/qa/qa_play_lib.gd go; where a fence or a trunk holds the body,
## LifeJourney's stepping takes it on, counted apart in `how`). In a site dungeon: a way over the floor a body can stand
## on (SiteDungeonWalk with every shut door still shut), walked with the move key; levers, keys, doors and stairs by the
## interact key. No teleport: `jumps` counts any step of the body over JUMP_M that the game itself did not make.

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const QP := preload("res://tests/qa/qa_play_lib.gd")
const CP := preload("res://tests/wild/test_wild_country_places.gd")
const WN := preload("res://tests/wild/test_wild_country_nests.gd")
const JUMP_M := 3.0

var tree: SceneTree
var v: LivingValley
var p: Variant                       # the qa player
var how := {"keys": 0, "nudged": 0, "stairs": 0, "used": []}
var on_step := Callable()            # each frame below ground (a test keeps its hero on his feet)


func _init(t: SceneTree, j: Dictionary, tag: String) -> void:
	tree = t
	v = j["v"]
	p = QP.new(t, tag)
	p.j = j
	p.v = v
	p.t0_tick = p.tick()


func here() -> Vector3:
	return v.player_actor.global_position


static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ------------------------------------------------------------------ the country

## The floor under the way from here to `to` is in (the pager builds it as he comes): up to 25 s.
func ground_ready(to: Vector3) -> bool:
	var from := here()
	var end := Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < end:
		var ok := not v.world.is_held(v.player_actor)
		var n := maxi(1, int(flat(from, to) / 3.0))
		for k in range(n + 1):
			var q := from.lerp(to, float(k) / float(n))
			if not v.world.ground_live_at(q.x, q.z):
				ok = false
				break
		if ok:
			return true
		await J.frames(tree, 10)
	return false


## Along the roads out of Belorgard to the road's nearest point to `at`, then across country. The metres left.
func to_place(at: Vector2, stop := 1.5) -> float:
	var d := v.world.region.design
	var g := CP.road_graph(d)
	var rt := WN.road_to(d, g, CP.shortest(g, "hub"), at)
	print("INFO by road %.0f m (%s), then %.0f m across" % [float(rt["length_m"]), str(rt["roads"]), (rt["points"] as PackedVector2Array)[-1].distance_to(at) if not (rt["points"] as PackedVector2Array).is_empty() else -1.0])
	var stops: Array[Vector3] = []
	var me := Vector2(here().x, here().z)
	if me.distance_to(at) > 60.0:
		for q: Vector2 in rt["points"]:
			stops.append(Vector3(q.x, 0.0, q.y))
	var near := 0
	for i in stops.size():                         # from where he stands on it, not back to its start
		if flat(stops[i], here()) < flat(stops[near], here()):
			near = i
	for i in range(near, stops.size()):
		await _leg(stops[i], 3.0)
	return await across(at, stop)


func across(at: Vector2, stop := 1.5) -> float:
	while Vector2(here().x, here().z).distance_to(at) > 22.0:
		var way := (at - Vector2(here().x, here().z)).normalized() * 18.0
		await _leg(here() + Vector3(way.x, 0.0, way.y), 2.0)
	await _leg(Vector3(at.x, 0.0, at.y), stop)
	return Vector2(here().x, here().z).distance_to(at)


func _leg(to: Vector3, stop: float) -> void:
	if not await ground_ready(to):
		print("INFO no floor yet before (%d, %d)" % [roundi(to.x), roundi(to.z)])
	await p.go(to, stop)
	if v._is_any_modal_open():
		await p.close_all()


# ------------------------------------------------------------------ a site dungeon

func sd() -> ValleySiteDungeons:
	return v.world.site_dungeons


func slot_here() -> int:
	return v.site_dungeon_slot_here()


func level() -> int:
	return int(sd().state(slot_here()).get("level", -1)) if slot_here() >= 0 else -1


## Down, up or in by the interact key: waits while the level is made behind the door.
func press_wait(max_s := 240.0) -> void:
	await J.press(tree, &"interact")
	var end := Time.get_ticks_msec() + int(max_s * 1000.0)
	await J.frames(tree, 3)
	while Time.get_ticks_msec() < end and (SiteDescent.is_waiting(v) or v.world.is_held(v.player_actor)):
		await tree.physics_frame
	await J.frames(tree, 20)


## Every floor cell he can walk to from where he stands with the doors as they are now: {cell: true} (volume cells).
func floor_now() -> Dictionary:
	var st := sd().state(slot_here())
	var save := SiteDungeonSave.of(v.session)
	var r := SiteDungeonWalk.lint(st.built, st.plan, int(st.level), {"closed": SiteDungeonPlay.closed_blockers(save, String(st.site_id), st.built).merged({"none": true}), "keep_reach": true})
	return r.get("reach", {})


func _cell(w: Vector3) -> Vector3i:
	var c := sd().world_cell(slot_here(), w)
	return Vector3i(floori(c.x), roundi(c.y), floori(c.z))


## The way over `floor_c` from here to within `near_m` of the world point `to`: waypoints in the world, [] when none.
func way(floor_c: Dictionary, to: Vector3, near_m := 0.6) -> Array[Vector3]:
	return _back(spread(floor_c, to, near_m), to, near_m)


## Every cell on foot from here, each with the one before it ({} when he stands on none). `to`: stops once near it.
func spread(floor_c: Dictionary, to := Vector3.INF, near_m := 0.6) -> Dictionary:
	var start := _nearest_cell(floor_c, _cell(here()), 14)
	if start.x < 0:
		return {}
	var goal := _cell(to) if to.is_finite() else Vector3i(1 << 20, 0, 0)
	var r2 := (near_m * 16.0) * (near_m * 16.0)
	var par := {start: start}
	var q: Array[Vector3i] = [start]
	var h := 0
	while h < q.size():
		var c := q[h]
		h += 1
		if Vector2(c.x - goal.x, c.z - goal.z).length_squared() <= r2 and absi(c.y - goal.y) <= 12:
			break
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			for dy: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, -5, -6]:
				var n := Vector3i(c.x + d.x, c.y + dy, c.z + d.y)
				if floor_c.has(n):
					if not par.has(n) and (d.x == 0 or d.y == 0 or (_near_floor(floor_c, c, d.x, 0) and _near_floor(floor_c, c, 0, d.y))):
						par[n] = c
						q.append(n)
					break
	return par


func _back(par: Dictionary, to: Vector3, near_m: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var goal := _cell(to)
	var rad := int(ceilf(near_m * 16.0))
	var got := Vector3i(-1, -1, -1)
	var bd := INF
	for dz in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var d := float(dx * dx + dz * dz)
			if d > float(rad * rad) or d >= bd:
				continue
			for dy in range(-12, 13):
				var n := goal + Vector3i(dx, dy, dz)
				if par.has(n):
					bd = d
					got = n
					break
	if got.x < 0:
		return out
	var cells: Array[Vector3i] = [got]
	while par[cells[-1]] != cells[-1]:
		cells.append(par[cells[-1]])
	cells.reverse()
	for i in range(0, cells.size(), 5):
		out.append(sd().cell_world(slot_here(), Vector3(cells[i]) + Vector3(0.5, 0.3, 0.5)))
	out.append(sd().cell_world(slot_here(), Vector3(got) + Vector3(0.5, 0.3, 0.5)))
	return out


static func _near_floor(f: Dictionary, c: Vector3i, dx: int, dz: int) -> bool:
	for dy in range(-4, 5):
		if f.has(Vector3i(c.x + dx, c.y + dy, c.z + dz)):
			return true
	return false


static func _nearest_cell(f: Dictionary, c: Vector3i, rad: int) -> Vector3i:
	var best := Vector3i(-1, -1, -1)
	var bd := INF
	for dz in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			for dy in range(-10, 11):
				var n := c + Vector3i(dx, dy, dz)
				if f.has(n):
					var d := Vector3(dx, dy * 2.0, dz).length_squared()
					if d < bd:
						bd = d
						best = n
	return best


## Holds the move key along `pts`, the camera on the way a stride ahead. True when he is at the end of it. Where the key
## has not moved him for a second and a half (a dweller in the passage, a corner), he is set on one stride along the same
## floor (`how.nudged`). `stop`: ends it early when it says so.
func along(pts: Array[Vector3], stop := Callable()) -> bool:
	if pts.is_empty():
		return false
	var i := 0
	var still := 0
	var last := here()
	Input.parse_input_event(LJ.action_event(&"move_forward", true))
	Input.parse_input_event(LJ.action_event(&"sprint", true))
	var end := Time.get_ticks_msec() + 20000 + pts.size() * 900
	var done := false
	while Time.get_ticks_msec() < end:
		if on_step.is_valid():
			on_step.call()
		if stop.is_valid() and bool(stop.call()):
			break
		var me := here()
		while i < pts.size() - 1 and flat(me, pts[i]) < 0.45:
			i += 1
		if i == pts.size() - 1 and flat(me, pts[i]) < 0.4:
			done = true
			break
		p.look_at(pts[i])
		await tree.physics_frame
		still = still + 1 if flat(here(), last) < 0.01 else 0
		last = here()
		if still > 90:
			still = 0
			how.nudged += 1
			v.world.teleport_player(v.player_actor, pts[i] + Vector3(0.0, 0.05, 0.0))
			i = mini(i + 1, pts.size() - 1)
			await tree.physics_frame
	Input.parse_input_event(LJ.action_event(&"sprint", false))
	Input.parse_input_event(LJ.action_event(&"move_forward", false))
	await J.frames(tree, 3)
	how.keys += 1
	return done


## From where he stands in the dungeon to the level `want`, on foot. True when he stands there.
func down_to(want: int, max_steps := 60) -> bool:
	var done := {}
	for _s in max_steps:
		if level() == want:
			return true
		if not await _one_step(want, "", done):
			return false
	return level() == want


## On the level he is on: into the room `room`, opening what has to be opened. True when he is in it.
func into_room(room: String, max_steps := 40, stop := Callable()) -> bool:
	var done := {}
	for _s in max_steps:
		if sd().room_at(slot_here(), here()) == room or (stop.is_valid() and bool(stop.call())):
			return true
		if not await _one_step(-1, room, done, stop):
			break
	return sd().room_at(slot_here(), here()) == room


## The room's own way in may start a level higher: its lock stands there and the key to it hangs down here (the Crooked Pinnacle, DB, 1 January).
## With the key in hand back up, whatever opens there opened (behind it may hang the key of a lock down here), and down again.
func round_by_the_lock(want: int, room: String, stop := Callable()) -> bool:
	if not await down_to(want - 1):
		return false
	var done := {}
	for _s in 14:
		if not await _one_step(-1, "", done):
			break
	for _s in 20:
		if level() == want or not await _one_step(want, "", done):
			break
	return level() == want and await into_room(room, 40, stop)


## One leg: to the stair down (or the room) when the floor leads there; else to the nearest thing that may open the way.
func _one_step(want: int, room: String, done: Dictionary, stop := Callable()) -> bool:
	var slot := slot_here()
	if slot < 0:
		return false
	var st := sd().state(slot)
	var built: Dictionary = st.built
	var f := floor_now()
	var on_foot := spread(f)
	if want >= 0:
		for id: String in built.get("link_points", {}):
			var t := sd().link_target(slot, id)
			if t.is_empty() or (int(t.level) > int(st.level)) != (want > int(st.level)) or done.has("link:%d:%s" % [int(st.level), id]):
				continue
			var pts := _back(on_foot, sd()._stand_world(slot, built.link_points[id] as Vector3i), 1.2)
			if pts.is_empty():
				continue
			print("INFO level %d: to the stair %s, %.0f m on foot" % [int(st.level) + 1, id, _length(pts)])
			if not await along(pts):
				return true                         # beaten back: again from here
			var lv0 := int(st.level)
			await press_wait()
			if level() == lv0:
				print("INFO the stair did not take him ('%s')" % v.site_dungeon_prompt())
				done["link:%d:%s" % [lv0, id]] = true
			else:
				how.stairs += 1
				how["ups"] = int(how.get("ups", 0)) + (1 if level() < lv0 else 0)
				how["last"] = "link:%d:%s" % [lv0, id]
			return true
	elif room != "":
		var pts := _back(on_foot, sd()._stand_world(slot, (built.rooms[room] as Dictionary).centre as Vector3i), 2.5)
		if not pts.is_empty():
			print("INFO level %d: to the room %s, %.0f m on foot" % [int(st.level) + 1, room, _length(pts)])
			await along(pts, stop)
			return true
	# what is in reach that opens something, the nearest by foot first
	var best: Array[Vector3] = []
	var best_id := ""
	var mps: Dictionary = built.get("mission_points", {})
	for id: String in mps:
		if not id.split(":")[0] in ["key", "lock", "secret", "oneway"] or int(done.get("%d:%s" % [int(st.level), id], 0)) >= (3 if id.begins_with("lock") or id.begins_with("oneway") else 1):
			continue
		var pts := _back(on_foot, sd()._stand_world(slot, (mps[id] as Dictionary).pos as Vector3i), 1.4)
		if not pts.is_empty() and (best.is_empty() or _length(pts) < _length(best)):
			best = pts
			best_id = id
	# the key of a lock on another floor hangs among the riddle's things, and so does that lock, once he has the key
	var stage := sd().puzzle_stage(slot)
	var things: Dictionary = stage.points() if stage != null else {}
	for id: String in things:
		var held: Array = stage.state_of(id.get_slice("/", 0)).get("v", []) if id.ends_with("/key0") or id.ends_with("/lock0") else []
		if held.is_empty() or (id.ends_with("/lock0") and int(held[0]) == 0) or int(done.get("%d:%s" % [int(st.level), id], 0)) >= 2:
			continue
		var pts := _back(on_foot, things[id], 1.2)
		if not pts.is_empty() and (best.is_empty() or _length(pts) < _length(best)):
			best = pts
			best_id = id
	if best_id == "":
		var ways := (built.get("link_points", {}) as Dictionary).keys().map(func(id: String) -> String:
			return "%s to %s%s" % [id, sd().link_target(slot, id).get("level", "-"), "" if not _back(on_foot, sd()._stand_world(slot, built.link_points[id] as Vector3i), 1.2).is_empty() else " (not on foot)"])
		print("INFO level %d: nothing more to open; the way is shut (points %s, stairs %s, riddles %s, in room %s)" % [int(st.level) + 1, mps.keys(), ways,
			things.keys().map(func(id: String) -> String: return "%s %s" % [id, stage.state_of(id.get_slice("/", 0))]), sd().room_at(slot, here())])
		return false
	var there := await along(best, stop)
	if not there:
		return true
	var key := "%d:%s" % [int(st.level), best_id]
	done[key] = int(done.get(key, 0)) + 1
	var u := sd().nearest_use(slot, here())
	await J.press(tree, &"interact")
	await J.frames(tree, 10)
	(how.used as Array).append(best_id)
	print("INFO level %d: used %s (the key had %s)" % [int(st.level) + 1, best_id, u.get("id", "-")])
	return true


static func _length(pts: Array[Vector3]) -> float:
	var m := 0.0
	for i in range(1, pts.size()):
		m += pts[i].distance_to(pts[i - 1])
	return m

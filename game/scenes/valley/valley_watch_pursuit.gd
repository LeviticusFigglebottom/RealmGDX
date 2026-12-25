class_name ValleyWatchPursuit
extends RefCounted
## The watch comes for a wanted player (WS5b; docs/slice/ws5b/README.md). Belorgard's PersonStore gives one guard the
## warrant for a crime (ValleyDeeds.arrest_goal); this walks that guard's drawn body (ValleyResidents) to the player
## along the town's TownNav, at a purposeful stride, until they stand at speaking distance. ValleyDeedsPresenter
## opens the arrest card when the guard is within GUARD_REACH_M (3 m), as before.
## The guard's schedule is held while he walks (ValleyResidents.external_hold, the hook ws6's bucket crew uses); when
## the warrant is closed (a fine paid, gone quietly) or the player is no longer wanted, the hold is released and the
## guard is sent back to where his schedule had him. A player who is not wanted is never pursued.
## In a town of the country the guard is one of its own (SettlementCrowd, `crowd`) and walks its streets.
## Per player slot; one pursuer per slot (the guard named by the warrant).

const STRIDE_MPS := 2.1          # a guard on an errand: brisker than the town's 1.44 m/s walk, not a run
const CHASE_MPS := 3.7           # after a player who is walking off (RigActor walks 2.8, sprints 5.0): he gains on a walk, a sprint leaves him behind
const CHASE_SPEED_MPS := 0.6     # the player is walking off when they move faster than this
const LEASH_M := 120.0           # a player this far from him has left his beat: he goes back to his rounds until they are near
const STOP_M := 1.7              # where he stops, facing the player
const REPATH_S := 1.0            # a new route at most once a second ...
const REPATH_MOVE_M := 1.5       # ... and only when the player has moved this far from the last one's end

var player_slot := 0
var crowd: SettlementCrowd = null    # the people of the country's towns (null with the region off)
var guard_key := ""              # the guard walking now ("" when nobody is)
var eid := 0
var path := PackedVector2Array()
var path_i := 0
var path_goal := Vector2.INF
var path_bars := -1              # HandBars.version the way was asked at (lane DG)
var repath_t := 0.0
var walked_m := 0.0              # tests: how far he has walked this pursuit
var arrived := false
var pace := 0.0                  # m/s now
var prey_mps := 0.0              # how fast the player moves over the ground, eased
var _prey_at := Vector2.INF


## One frame. `deeds` ValleyDeeds, `residents` ValleyResidents (or null), `player_pos` the slot's body (INF if none).
## `sight` (cloud WE: the share of his sight the weather and the dark leave him) shortens how far off he keeps you in
## view. Returns {pursuing, guard_key, distance}; {pursuing: false, lost: true} when only the weather lost you to him.
func tick(dt: float, deeds: Object, residents: Object, player_pos: Vector3, sight := 1.0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var g: Dictionary = deeds.arrest_goal(player_slot) if deeds != null else {}
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:42")
	if g.is_empty() or (crowd == null and (residents == null or not is_instance_valid(residents))) or player_pos == Vector3.INF:
		release(residents)
		return {"pursuing": false}
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:45")
	var key := String(g.get("guard_key", ""))
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:46")
	if key != guard_key:
		release(residents)
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:48")
	var a := agent(residents, key)
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:49")
	if a == null:
		return {"pursuing": false}
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:51")
	var townsman := a as SettlementCrowd.Agent
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:52")
	var here := Vector2((a.pos as Vector3).x, (a.pos as Vector3).z)
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:53")
	var goal := Vector2(player_pos.x, player_pos.z)
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:54")
	var dist := here.distance_to(goal)
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:55")
	if dist > WeatherActs.loses_at(LEASH_M, sight, "watch_loses"):
		var lost := guard_key != "" and dist <= LEASH_M
		release(residents)
		return {"pursuing": false, "lost": lost}
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:59")
	if guard_key == "":
		_take(residents, a, key)
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:61")
	repath_t -= dt
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:62")
	if _prey_at != Vector2.INF and dt > 0.0:
		prey_mps = lerpf(prey_mps, minf(goal.distance_to(_prey_at) / dt, 6.0), clampf(dt * 4.0, 0.0, 1.0))
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:64")
	_prey_at = goal
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:65")
	var chasing := prey_mps > CHASE_SPEED_MPS
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:66")
	if dist <= STOP_M + (0.8 if arrived else 0.0):
		arrived = true
		pace = 0.0
		a.speed_now = 0.0
		if townsman != null:
			townsman.led = Vector2.ZERO
		a.yaw = PathWalk.turn(a.yaw, atan2(goal.x - here.x, goal.y - here.y), dt)
		return {"pursuing": true, "guard_key": key, "distance": dist}
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:74")
	arrived = false
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:75")
	if path_i >= path.size() or (repath_t <= 0.0 and path_goal.distance_to(goal) > REPATH_MOVE_M) or path_bars != HandBars.version:
		path_bars = HandBars.version
		if townsman != null:
			path = crowd.way(townsman.town, here, goal)
		else:
			var nav: Variant = residents.get(&"nav")
			path = (nav as Object).call(&"find_path", here, _reach(goal)) if nav != null else PackedVector2Array([goal])
		if path.is_empty():
			path = PackedVector2Array([goal])
		path_i = 0
		path_goal = goal
		repath_t = REPATH_S
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:87")
	pace = move_toward(pace, minf(CHASE_MPS if chasing else STRIDE_MPS, maxf(0.5, 2.0 * (dist - STOP_M + 0.3) + (prey_mps if chasing else 0.0))), 4.0 * dt)      # off the mark and up to them at a person's own ease
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:88")
	var step := pace * dt
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:89")
	var set_out := here
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:90")
	while step > 0.0 and path_i < path.size():
		var wp := path[path_i]
		var d := here.distance_to(wp)
		if d <= step:
			here = wp
			step -= d
			walked_m += d
			path_i += 1
		else:
			var dir := (wp - here) / d
			HandBars.knock(here, dir)
			here += dir * step
			walked_m += step
			a.yaw = PathWalk.turn(a.yaw, atan2(dir.x, dir.y), dt)
			step = 0.0
		if here.distance_to(goal) <= STOP_M:
			break
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:107")
	if townsman != null:
		townsman.pos2 = here
		townsman.base = here
		townsman.pos = Vector3(here.x, crowd.ground_y(here.x, here.y, townsman.pos.y), here.y)
		townsman.led = (here - set_out) / dt if dt > 0.0 else Vector2.ZERO
		townsman.speed_now = pace
		return {"pursuing": true, "guard_key": key, "distance": here.distance_to(goal)}
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:114")
	var places: Variant = residents.get(&"places")
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:115")
	a.pos = (places as Object).call(&"ground", here) if places != null else Vector3(here.x, (a.pos as Vector3).y, here.y)
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:116")
	a.speed_now = pace
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd tick:117")
	return {"pursuing": true, "guard_key": key, "distance": here.distance_to(goal)}


## Where he can come to him: before the way in of a tent the player has gone into.
static func _reach(goal: Vector2) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var door := WalkRound.door_of(goal)
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd _reach:123")
	return door if door != Vector2.INF else WalkRound.outside(goal)


## The guard's body, Belorgard's or a country town's (null when he is nowhere near to walk).
func agent(residents: Object, key: String) -> Object:
	var zzt := Time.get_ticks_usec()
	var a: Object = residents.call(&"agent", key) if residents != null and is_instance_valid(residents) else null
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd agent:129")
	if a == null and crowd != null and is_instance_valid(crowd):
		a = crowd.agent(key)
		if a != null:
			crowd.stand(a as SettlementCrowd.Agent)
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd agent:133")
	return a


func _take(residents: Object, a: Object, key: String) -> void:
	var zzt := Time.get_ticks_usec()
	guard_key = key
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd _take:138")
	eid = int(a.eid)
	# Out of doors and on his feet: a seated or indoor guard gets up and comes out.
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd _take:140")
	a.phase = ValleyResidents.PH_WALK
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd _take:141")
	if a is SettlementCrowd.Agent:
		crowd.hold(key, true)
	else:
		(residents.get(&"external_hold") as Dictionary)[eid] = true
		a.seated = false
		a.pose_kind = &""
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd _take:147")
	path = PackedVector2Array()
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd _take:148")
	path_i = 0
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd _take:149")
	path_goal = Vector2.INF
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd _take:150")
	repath_t = 0.0
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd _take:151")
	walked_m = 0.0
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd _take:152")
	arrived = false
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd _take:153")
	prey_mps = 0.0
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd _take:154")
	_prey_at = Vector2.INF


## Lets the guard go back to his schedule (also when the warrant closes or the slot leaves).
func release(residents: Object) -> void:
	var zzt := Time.get_ticks_usec()
	if guard_key == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd release:161")
	if crowd != null and is_instance_valid(crowd) and crowd.agent(guard_key) != null:
		crowd.send_back(guard_key)
	elif residents != null and is_instance_valid(residents):
		(residents.get(&"external_hold") as Dictionary).erase(eid)
		var a: Object = residents.call(&"agent", guard_key)
		if a != null:
			a.speed_now = 0.0
			a.zone = ""                  # the schedule plans him again on its next pass (within a second)
			residents.call(&"_route", a, a.target)
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd release:170")
	guard_key = ""
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd release:171")
	eid = 0
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd release:172")
	path = PackedVector2Array()
	zzt = LoadTrace.zz(zzt, "valley_watch_pursuit.gd release:173")
	arrived = false


func is_pursuing() -> bool:
	var zzt := Time.get_ticks_usec()
	return guard_key != ""

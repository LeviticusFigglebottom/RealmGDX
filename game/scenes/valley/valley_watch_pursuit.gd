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
const SENT_M := 200.0            # he who has been told of it and has not had him in view yet comes from this far: a town's width
const TOLD_AGAIN_MIN := 60.0     # so long after he lost him in the weather somebody of the town tells him again where he stands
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
var _in_view := false            # he has had him before his eyes in this pursuit
var _lost_cause := 0             # the crime over which he has lost him once: for TOLD_AGAIN_MIN the witnesses' word no longer brings him there
var _lost_at := 0.0              # the minute of it
## Tests only: the leash of a hunt holds him before he has set out, as until 1 January.
static var planted_never_sent := false
## Tests only: a guard built anew by a load is not taken again, as until 1 January.
static var planted_let_go := false
## Tests only: once lost over a crime nobody ever tells him of it again, as it was.
static var planted_never_told := false


## One frame. `deeds` ValleyDeeds, `residents` ValleyResidents (or null), `player_pos` the slot's body (INF if none).
## `sight` (cloud WE: the share of his sight the weather and the dark leave him) shortens how far off he keeps you in
## view. `now`: the town's minute. Returns {pursuing, guard_key, distance}; {pursuing: false, lost: true} when only the weather lost you to him.
func tick(dt: float, deeds: Object, residents: Object, player_pos: Vector3, sight := 1.0, now := 0.0) -> Dictionary:
	var g: Dictionary = deeds.arrest_goal(player_slot) if deeds != null else {}
	if g.is_empty() or (crowd == null and (residents == null or not is_instance_valid(residents))) or player_pos == Vector3.INF:
		release(residents)
		return {"pursuing": false}
	var key := String(g.get("guard_key", ""))
	if key != guard_key:
		release(residents)
	var a := agent(residents, key)
	if a == null:
		return {"pursuing": false}
	var townsman := a as SettlementCrowd.Agent
	var here := Vector2((a.pos as Vector3).x, (a.pos as Vector3).z)
	var goal := Vector2(player_pos.x, player_pos.z)
	var dist := here.distance_to(goal)
	var view := WeatherActs.loses_at(LEASH_M, sight, "watch_loses")
	_in_view = guard_key != "" and _in_view or dist <= view
	# The leash is for a man he has seen: in fog the nearest watchman stood 118 m off, and never came to a thief who waited in the square.
	# Lost in it once, he was lost for good: a thief could stand in the square for hours and nobody came (Dunewick's lock-up again, N's run).
	var told := _lost_cause != int(g.get("cause", 0)) or (now - _lost_at >= TOLD_AGAIN_MIN and not planted_never_told)
	var sent := not _in_view and told and not planted_never_sent
	if dist > (SENT_M if sent else view):
		var lost := guard_key != "" and dist <= LEASH_M
		if guard_key != "":
			_lost_cause = int(g.get("cause", 0))
			_lost_at = now
		release(residents)
		return {"pursuing": false, "lost": lost}
	# After a load the town's people are built anew: the one of that name is no longer held, and his day called him back to his post at every
	# step he took. Whoever let go of him, he is taken again.
	if guard_key == "" or (not _holds(residents, townsman, a) and not planted_let_go):
		_take(residents, a, key)
		_in_view = dist <= view
	repath_t -= dt
	if _prey_at != Vector2.INF and dt > 0.0:
		prey_mps = lerpf(prey_mps, minf(goal.distance_to(_prey_at) / dt, 6.0), clampf(dt * 4.0, 0.0, 1.0))
	_prey_at = goal
	var chasing := prey_mps > CHASE_SPEED_MPS
	if dist <= STOP_M + (0.8 if arrived else 0.0):
		arrived = true
		pace = 0.0
		a.speed_now = 0.0
		if townsman != null:
			townsman.led = Vector2.ZERO
		a.yaw = PathWalk.turn(a.yaw, atan2(goal.x - here.x, goal.y - here.y), dt)
		return {"pursuing": true, "guard_key": key, "distance": dist}
	arrived = false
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
	pace = move_toward(pace, minf(CHASE_MPS if chasing else STRIDE_MPS, maxf(0.5, 2.0 * (dist - STOP_M + 0.3) + (prey_mps if chasing else 0.0))), 4.0 * dt)      # off the mark and up to them at a person's own ease
	var step := pace * dt
	var set_out := here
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
	if townsman != null:
		townsman.pos2 = here
		townsman.base = here
		townsman.pos = Vector3(here.x, crowd.ground_y(here.x, here.y, townsman.pos.y), here.y)
		townsman.led = (here - set_out) / dt if dt > 0.0 else Vector2.ZERO
		townsman.speed_now = pace
		return {"pursuing": true, "guard_key": key, "distance": here.distance_to(goal)}
	var places: Variant = residents.get(&"places")
	a.pos = (places as Object).call(&"ground", here) if places != null else Vector3(here.x, (a.pos as Vector3).y, here.y)
	a.speed_now = pace
	return {"pursuing": true, "guard_key": key, "distance": here.distance_to(goal)}


## Where he can come to him: before the way in of a tent the player has gone into.
static func _reach(goal: Vector2) -> Vector2:
	var door := WalkRound.door_of(goal)
	return door if door != Vector2.INF else WalkRound.outside(goal)


## The guard's body, Belorgard's or a country town's (null when he is nowhere near to walk).
func agent(residents: Object, key: String) -> Object:
	var a: Object = residents.call(&"agent", key) if residents != null and is_instance_valid(residents) else null
	if a == null and crowd != null and is_instance_valid(crowd):
		a = crowd.agent(key)
		if a != null:
			crowd.stand(a as SettlementCrowd.Agent)
	return a


static func _holds(residents: Object, townsman: SettlementCrowd.Agent, a: Object) -> bool:
	return townsman.held if townsman != null else (residents.get(&"external_hold") as Dictionary).has(int(a.eid))


func _take(residents: Object, a: Object, key: String) -> void:
	guard_key = key
	eid = int(a.eid)
	# Out of doors and on his feet: a seated or indoor guard gets up and comes out.
	a.phase = ValleyResidents.PH_WALK
	if a is SettlementCrowd.Agent:
		crowd.hold(key, true)
	else:
		(residents.get(&"external_hold") as Dictionary)[eid] = true
		a.seated = false
		a.pose_kind = &""
	path = PackedVector2Array()
	path_i = 0
	path_goal = Vector2.INF
	repath_t = 0.0
	walked_m = 0.0
	arrived = false
	prey_mps = 0.0
	_prey_at = Vector2.INF


## Lets the guard go back to his schedule (also when the warrant closes or the slot leaves).
func release(residents: Object) -> void:
	if guard_key == "":
		return
	if crowd != null and is_instance_valid(crowd) and crowd.agent(guard_key) != null:
		crowd.send_back(guard_key)
	elif residents != null and is_instance_valid(residents):
		(residents.get(&"external_hold") as Dictionary).erase(eid)
		var a: Object = residents.call(&"agent", guard_key)
		if a != null:
			a.speed_now = 0.0
			a.zone = ""                  # the schedule plans him again on its next pass (within a second)
			residents.call(&"_route", a, a.target)
	guard_key = ""
	eid = 0
	path = PackedVector2Array()
	arrived = false
	_in_view = false


func is_pursuing() -> bool:
	return guard_key != ""

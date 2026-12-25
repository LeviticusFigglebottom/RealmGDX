class_name ValleyArrival
extends Node
## The first minute of a new journey (lane prod-first-look; docs/prod/first-look/README.md). One node under LivingValley
## (`ValleyArrival.of(valley)`), and only for a fresh New Journey: never for a saved one, never for a walk out of a door.
##   - the hero stands on the south lane at the village's edge, the Sunken Flagon's lamp ahead and to the left, and
##     the first evening is clear (the weather goes its own way again at the next turn of the day);
##   - when the loading card has lifted, the lens comes down from over the lane to its place behind the hero
##     (SETTLE_S). It only adds an offset that shrinks to nothing, so the player can look and walk at once; the first
##     key, click or look hurries it (HURRY), and reduced motion leaves it out;
##   - then the one question the valley asks (`RoadChoicePanel`): be shown round, or not.
## Per valley and per player slot; no singleton, no RNG.

const NODE_NAME := "ValleyArrival"
## World metres: on the lane's crown, where nothing stands between the lens and the Flagon's front, and far enough in that
## the green's bank (a quarter-metre step across the lane's end at z = 20..21.5) is behind the lens.
const STAND := Vector2(4.9, 15.6)
## The camera looks at this point of the village: the Flagon to the left of the hero's head, the square to the right.
const LOOK_AT := Vector2(-13.5, -21.0)
const SETTLE_S := 5.0
const HURRY := 7.0
const ASK_AFTER_S := 0.6
const OFF_YAW := 0.30
const OFF_PITCH := -0.20
const OFF_DIST := 5.0
const HURRY_LOOK_PX := 6.0
const OPEN_BACK_M := 4.5
const OPEN_FRONT_M := 7.0

## Without a window nobody can answer the panel, and scripted journeys would stand still before it: there the choice stays
## on the card and in the journal. test_first_look.gd sets this to play the whole arrival headless.
static var ask_without_window := false

var host: Node = null
var placed := false
var settled := true
var _t := 0.0
var _left := 0.0          # 1 at the start of the move, 0 when the lens is home
var _hurry := false
var _ask_t := 0.0
var _asked := false


static func of(valley: Node) -> ValleyArrival:
	var zzt := Time.get_ticks_usec()
	var n := valley.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd of:45")
	if n is ValleyArrival:
		return n as ValleyArrival
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd of:47")
	var o := ValleyArrival.new()
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd of:48")
	o.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd of:49")
	o.host = valley
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd of:50")
	valley.add_child(o)
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd of:51")
	return o


static func is_new_arrival(cfg: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(cfg.get("mode", "")) == "new_game" and String(cfg.get("arrive_at", "")) == ""


## True from the first frame until the start choice is asked.
static func is_arriving(valley: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var n := valley.get_node_or_null(NODE_NAME) as ValleyArrival
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd is_arriving:61")
	return n != null and n.placed and not n._asked and not n.is_queued_for_deletion()


## The hook in LivingValley._ready, after the saved position and the Flagon's door had their say.
func after_world_ready() -> void:
	var zzt := Time.get_ticks_usec()
	var cfg: Dictionary = host.get(&"session_config") as Dictionary if host.get(&"session_config") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd after_world_ready:67")
	if not is_new_arrival(cfg):
		if String(cfg.get("arrive_at", "")) == "":
			_open_view.call_deferred()      # a continued journey: the save keeps where the hero stood, not where the lens did
		else:
			queue_free()
		return
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd after_world_ready:73")
	_clear_evening()
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd after_world_ready:74")
	placed = _stand()
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd after_world_ready:75")
	var ctrl := _ctrl()
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd after_world_ready:76")
	if DisplayServer.get_name() == "headless" and not ask_without_window:
		_asked = true
		return
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd after_world_ready:79")
	if placed and ctrl != null and ctrl.view == &"tp" and not ctrl.motion_reduction:
		settled = false
		_left = 1.0
		_offset(ctrl, 1.0)


## Turns the lens of a resumed journey to the nearest way that is not against a wall: OPEN_BACK_M clear behind the hero for
## the boom and OPEN_FRONT_M before him. The yaw it already has wins when it is open.
func _open_view() -> void:
	var zzt := Time.get_ticks_usec()
	set_process(false)
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _open_view:89")
	for _i in 3:
		await get_tree().physics_frame       # the town's bodies are in the space from the next step on
		if not is_inside_tree():
			return
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _open_view:93")
	var ctrl := _ctrl()
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _open_view:94")
	var a_v: Variant = host.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _open_view:95")
	if ctrl != null and a_v is RigActor and is_instance_valid(a_v) and not bool(host.get(&"_in_dungeon")):
		var a := a_v as RigActor
		ctrl.cam_yaw = open_yaw(a.get_world_3d().direct_space_state, a.global_position + Vector3.UP * 1.5, ctrl.cam_yaw, [a.get_rid()])
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _open_view:98")
	queue_free()


static func open_yaw(space: PhysicsDirectSpaceState3D, eye: Vector3, want: float, skip: Array[RID]) -> float:
	var zzt := Time.get_ticks_usec()
	var best := want
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd open_yaw:103")
	var best_score := -INF
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd open_yaw:104")
	for k in 16:
		var off := float((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0) * TAU / 16.0
		var yaw := want + off
		var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var back := _clear(space, eye, -fwd, OPEN_BACK_M, skip)
		var front := _clear(space, eye, fwd, OPEN_FRONT_M, skip)
		if back >= OPEN_BACK_M and front >= OPEN_FRONT_M:
			return wrapf(yaw, -PI, PI)
		var score := back / OPEN_BACK_M + front / OPEN_FRONT_M - absf(off) * 0.05
		if score > best_score:
			best_score = score
			best = yaw
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd open_yaw:116")
	return wrapf(best, -PI, PI)


static func _clear(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, reach: float, skip: Array[RID]) -> float:
	var zzt := Time.get_ticks_usec()
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * reach, 1, skip)
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _clear:121")
	var hit := space.intersect_ray(q)
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _clear:122")
	return reach if hit.is_empty() else from.distance_to(hit["position"])


## The way from here to the Flagon's door, for a walk that keeps to the road (captures and tests).
func road_points() -> Array[Vector3]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Vector3] = []
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd road_points:128")
	for p: Vector2 in [Vector2(4.2, 9.0), Vector2(-4.5, -1.5), Vector2(-15.0, -9.5), Vector2(-22.0, -14.4)]:
		out.append(Vector3(p.x, _ground(p), p.y))
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd road_points:130")
	return out


func _ground(p: Vector2) -> float:
	var zzt := Time.get_ticks_usec()
	var w: Variant = host.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _ground:135")
	return float((w as Object).call(&"ground_y_at", p.x, p.y)) if w is Object and is_instance_valid(w) else 0.0


func _ctrl() -> PlayerController:
	var zzt := Time.get_ticks_usec()
	var c: Variant = host.get(&"player_ctrl")
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _ctrl:140")
	return c as PlayerController if c is PlayerController and is_instance_valid(c) else null


func _stand() -> bool:
	var zzt := Time.get_ticks_usec()
	var a_v: Variant = host.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _stand:145")
	var ctrl := _ctrl()
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _stand:146")
	var w: Variant = host.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _stand:147")
	if not (a_v is RigActor) or not is_instance_valid(a_v) or ctrl == null or not (w is ValleyWorld):
		return false
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _stand:149")
	var a := a_v as RigActor
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _stand:150")
	(w as ValleyWorld).teleport_player(a, Vector3(STAND.x, _ground(STAND) + 0.05, STAND.y))
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _stand:151")
	var d := LOOK_AT - STAND
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _stand:152")
	a.face_yaw = atan2(d.x, d.y)
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _stand:153")
	a.rotation.y = a.face_yaw
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _stand:154")
	ctrl.cam_yaw = atan2(-d.x, -d.y)
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _stand:155")
	a.reset_physics_interpolation()
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _stand:156")
	return true


func _clear_evening() -> void:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _clear_evening:161")
	if s is Object and is_instance_valid(s) and (s as Object).get(&"weather_sim") is WeatherClimateSim:
		((s as Object).get(&"weather_sim") as WeatherClimateSim).set_weather_override("clear")


func _offset(ctrl: PlayerController, k: float) -> void:
	var zzt := Time.get_ticks_usec()
	ctrl.cam_yaw += OFF_YAW * k
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _offset:167")
	ctrl.cam_pitch += OFF_PITCH * k
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _offset:168")
	ctrl.tp_distance += OFF_DIST * k


func _veiled() -> bool:
	var zzt := Time.get_ticks_usec()
	var p: Node = host.get_parent()
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _veiled:173")
	while p != null:
		var v := p.get_node_or_null("LoadingVeil")
		if v is LoadingVeil:
			return (v as LoadingVeil).visible
		p = p.get_parent()
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _veiled:178")
	return false


func _input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if settled or _hurry or _veiled():
		return
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _input:184")
	if event is InputEventMouseMotion:
		_hurry = (event as InputEventMouseMotion).relative.length() > HURRY_LOOK_PX
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		_hurry = event.is_pressed()
	elif event is InputEventJoypadMotion:
		_hurry = absf((event as InputEventJoypadMotion).axis_value) > 0.5


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or (settled and _asked) or not bool(host.get(&"_ready_done")) or _veiled():
		return
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _process:195")
	if not settled:
		var ctrl := _ctrl()
		if ctrl == null:
			settled = true
			return
		_t = minf(1.0, _t + minf(dt, 0.05) / SETTLE_S * (HURRY if _hurry else 1.0))
		var left := 1.0 - _t * _t * (3.0 - 2.0 * _t)
		_offset(ctrl, left - _left)
		_left = left
		settled = _t >= 1.0
		return
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _process:206")
	if _asked:
		return
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _process:208")
	_ask_t += dt
	zzt = LoadTrace.zz(zzt, "valley_arrival.gd _process:209")
	if _ask_t >= ASK_AFTER_S:
		# A card may stand open this very second (envoys, a fight): the question waits for it, and is never lost (cloud PR).
		var o := ValleyOrientation.of(host)
		if not o.ask_road_choice() and o.has_question():
			_ask_t = 0.0
			return
		_asked = true
		set_process(false)
		set_process_input(false)

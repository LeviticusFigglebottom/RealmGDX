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
## World metres: on the lane's crown, past the stall whose awning hung before the Flagon's door (31 December), so that nothing
## stands between the lens and the door, and its lamp hangs between two pennants of the market's line.
const STAND := Vector2(3.55, 7.87)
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
	var n := valley.get_node_or_null(NODE_NAME)
	if n is ValleyArrival:
		return n as ValleyArrival
	var o := ValleyArrival.new()
	o.name = NODE_NAME
	o.host = valley
	valley.add_child(o)
	return o


## Tests only: every journey begins on Belorgard's lane, as it did.
static var planted_always_here := false


## The settlement the journey of this valley began in when that is not Belorgard (SettlementPlanner.start_record), else {}.
static func elsewhere(valley: Node) -> Dictionary:
	var w := valley.get(&"world") as ValleyWorld if valley != null else null
	if w == null or w.region == null or w.region.design == null or not w.start_place().is_finite():
		return {}
	var over: Dictionary = ((valley.get(&"session") as Object).get(&"game_session") as Object).get(&"config_overrides")
	return SettlementPlanner.start_record(w.region.design, String(over.get("start.place", "")))


static func is_new_arrival(cfg: Dictionary) -> bool:
	return String(cfg.get("mode", "")) == "new_game" and String(cfg.get("arrive_at", "")) == ""


## True from the first frame until the start choice is asked.
static func is_arriving(valley: Node) -> bool:
	var n := valley.get_node_or_null(NODE_NAME) as ValleyArrival
	return n != null and n.placed and not n._asked and not n.is_queued_for_deletion()


## The hook in LivingValley._ready, after the saved position and the Flagon's door had their say.
func after_world_ready() -> void:
	var cfg: Dictionary = host.get(&"session_config") as Dictionary if host.get(&"session_config") is Dictionary else {}
	if not is_new_arrival(cfg):
		if String(cfg.get("arrive_at", "")) == "":
			_open_view.call_deferred()      # a continued journey: the save keeps where the hero stood, not where the lens did
		else:
			queue_free()
		return
	_clear_evening()
	placed = _stand()
	var ctrl := _ctrl()
	if DisplayServer.get_name() == "headless" and not ask_without_window:
		_asked = true
		return
	if placed and ctrl != null and ctrl.view == &"tp" and not ctrl.motion_reduction:
		settled = false
		_left = 1.0
		_offset(ctrl, 1.0)


## Turns the lens of a resumed journey to the nearest way that is not against a wall: OPEN_BACK_M clear behind the hero for
## the boom and OPEN_FRONT_M before him. The yaw it already has wins when it is open.
func _open_view() -> void:
	set_process(false)
	for _i in 3:
		await get_tree().physics_frame       # the town's bodies are in the space from the next step on
		if not is_inside_tree():
			return
	var ctrl := _ctrl()
	var a_v: Variant = host.get(&"player_actor")
	if ctrl != null and a_v is RigActor and is_instance_valid(a_v) and not bool(host.get(&"_in_dungeon")):
		var a := a_v as RigActor
		ctrl.cam_yaw = open_yaw(a.get_world_3d().direct_space_state, a.global_position + Vector3.UP * 1.5, ctrl.cam_yaw, [a.get_rid()])
	queue_free()


static func open_yaw(space: PhysicsDirectSpaceState3D, eye: Vector3, want: float, skip: Array[RID]) -> float:
	var best := want
	var best_score := -INF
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
	return wrapf(best, -PI, PI)


static func _clear(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, reach: float, skip: Array[RID]) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * reach, 1, skip)
	var hit := space.intersect_ray(q)
	return reach if hit.is_empty() else from.distance_to(hit["position"])


## The way from here to the Flagon's door, for a walk that keeps to the road (captures and tests).
func road_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector2 in [Vector2(4.2, 9.0), Vector2(-4.5, -1.5), Vector2(-15.0, -9.5), Vector2(-22.0, -14.4)]:
		out.append(Vector3(p.x, _ground(p), p.y))
	return out


func _ground(p: Vector2) -> float:
	var w: Variant = host.get(&"world")
	return float((w as Object).call(&"ground_y_at", p.x, p.y)) if w is Object and is_instance_valid(w) else 0.0


func _ctrl() -> PlayerController:
	var c: Variant = host.get(&"player_ctrl")
	return c as PlayerController if c is PlayerController and is_instance_valid(c) else null


func _stand() -> bool:
	var a_v: Variant = host.get(&"player_actor")
	var ctrl := _ctrl()
	var w: Variant = host.get(&"world")
	if not (a_v is RigActor) or not is_instance_valid(a_v) or ctrl == null or not (w is ValleyWorld):
		return false
	var a := a_v as RigActor
	# He chose another settlement on New Journey's page (`start.place`): the world has set him on its road already, and there he stays, his face
	# to the town. (Until 1 January every new journey was put on Belorgard's lane here, whatever had been chosen.)
	var chosen := {} if planted_always_here else elsewhere(host)
	var d := LOOK_AT - STAND
	if chosen.is_empty():
		(w as ValleyWorld).teleport_player(a, Vector3(STAND.x, _ground(STAND) + 0.05, STAND.y))
	else:
		d = (chosen["pos"] as Vector2) - Vector2(a.global_position.x, a.global_position.z)
	a.face_yaw = atan2(d.x, d.y)
	a.rotation.y = a.face_yaw
	ctrl.cam_yaw = atan2(-d.x, -d.y)
	a.reset_physics_interpolation()
	return true


func _clear_evening() -> void:
	var s: Variant = host.get(&"session")
	if s is Object and is_instance_valid(s) and (s as Object).get(&"weather_sim") is WeatherClimateSim:
		((s as Object).get(&"weather_sim") as WeatherClimateSim).set_weather_override("clear")


func _offset(ctrl: PlayerController, k: float) -> void:
	ctrl.cam_yaw += OFF_YAW * k
	ctrl.cam_pitch += OFF_PITCH * k
	ctrl.tp_distance += OFF_DIST * k


func _veiled() -> bool:
	var p: Node = host.get_parent()
	while p != null:
		var v := p.get_node_or_null("LoadingVeil")
		if v is LoadingVeil:
			return (v as LoadingVeil).visible
		p = p.get_parent()
	return false


func _input(event: InputEvent) -> void:
	if settled or _hurry or _veiled():
		return
	if event is InputEventMouseMotion:
		_hurry = (event as InputEventMouseMotion).relative.length() > HURRY_LOOK_PX
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		_hurry = event.is_pressed()
	elif event is InputEventJoypadMotion:
		_hurry = absf((event as InputEventJoypadMotion).axis_value) > 0.5


func _process(dt: float) -> void:
	if host == null or (settled and _asked) or not bool(host.get(&"_ready_done")) or _veiled():
		return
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
	if _asked:
		return
	_ask_t += dt
	if _ask_t >= ASK_AFTER_S:
		# A card may stand open this very second (envoys, a fight): the question waits for it, and is never lost (cloud PR).
		var o := ValleyOrientation.of(host)
		if not o.ask_road_choice() and o.has_question():
			_ask_t = 0.0
			return
		_asked = true
		set_process(false)
		set_process_input(false)

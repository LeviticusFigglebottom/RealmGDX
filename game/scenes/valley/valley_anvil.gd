class_name ValleyAnvil
extends Node
## Cloud W: the forge worked by hand where the forge is (docs/cloud/w/reach/craft.md; spec A112, P146). The crafting
## card's standard mode sends him here: he holds the bellows' key at the hearth, lets go and carries the glowing billet to
## the anvil, strikes as the swing crosses its middle, and quenches it in the trough. One at a time a host, the host's
## local slot.
##
## This node keeps no rule of the craft. The billet's heat, the swing, the blows and the piece are StationCraft's (its
## open work, SimpleCraftSim's session), driven by station_craft commands with the seconds since the last one; between
## commands the gauge is drawn by the same formulas (SimpleCraftSim.billet_after, gauge_pos_at). The work is saved with
## the slot and waits when he steps back. His body, the tool in his hand, the billet and the sparks are drawn at the
## yard's own hearth, anvil and trough (data/ai/valley_anvil.json `places`).

signal finished(res: Dictionary)
signal left

const NODE_NAME := "ValleyAnvil"
const DATA := "ai/valley_anvil.json"
const STATION := "forge"
const HANDS := &"anvil"
const KEYS: Array[StringName] = [&"block", &"attack", &"interact", &"pause", &"menu_back"]

var host: Node = null
var at := "anvil"                   # where he stands: anvil | fire | trough
var walking_to := ""                # the place he is on his way to
var last_blow: Dictionary = {}
var line := ""
var tel: Dictionary = {}            # StationCraft.telemetry at the last command
var gauge: AnvilGauge = null
var billet: MeshInstance3D = null
var sparks: WeaponTrailVfx = null
var sparked := 0                    # bursts so far (tests, tools)

var _cfg: Dictionary = {}
var _session: Object = null
var _layer: CanvasLayer = null
var _light: OmniLight3D = null
var _tongs: MeshInstance3D = null
var _steam: CPUParticles3D = null
var _since := 0.0                   # seconds the last command does not know yet; under 0 while a blow is finished
var _walk_t := 0.0
var _blow_t := INF
var _spark_due := ""
var _quench_t := 0.0
var _t := 0.0
var _pump := false                  # the bellows' key is down (or on, where the player has it as a toggle)
var _down := {}                      # his keys held now
var _over := false
var _view_was := &""


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d: Variant = DataRoot.load_json(DATA)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd doc:54")
	return d if d is Dictionary else {}


static func of(p_host: Node) -> ValleyAnvil:
	var zzt := Time.get_ticks_usec()
	return p_host.get_node_or_null(NODE_NAME) as ValleyAnvil if p_host != null else null


static func is_on(p_host: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return of(p_host) != null


## Takes him to the anvil with the slot's open work. False when there is none, or no body to do it.
static func start(p_host: Node) -> ValleyAnvil:
	var zzt := Time.get_ticks_usec()
	if is_on(p_host) or not (p_host.get(&"player_actor") is RigActor) or not (p_host.get(&"world") is ValleyWorld):
		return null
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd start:69")
	var a := ValleyAnvil.new()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd start:70")
	a.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd start:71")
	a.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd start:72")
	a._cfg = doc()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd start:73")
	a._session = p_host.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd start:74")
	a.tel = a._sc().telemetry(a._session, a._slot())
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd start:75")
	if a._cfg.is_empty() or not a.tel.has("target"):
		a.free()
		return null
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd start:78")
	p_host.add_child(a)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd start:79")
	return a


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get(&"local_slot"))


func _sc() -> StationCraft:
	var zzt := Time.get_ticks_usec()
	return StationCraft.of(_session)


func _actor() -> RigActor:
	var zzt := Time.get_ticks_usec()
	var a: Variant = host.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _actor:92")
	return a as RigActor if a is RigActor and is_instance_valid(a) else null


func _ctrl() -> PlayerController:
	var zzt := Time.get_ticks_usec()
	var c: Variant = host.get(&"player_ctrl")
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _ctrl:97")
	return c as PlayerController if c is PlayerController and is_instance_valid(c) else null


func _word(k: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((_cfg["words"] as Dictionary).get(k, k))


func _ready() -> void:
	var zzt := Time.get_ticks_usec()
	process_physics_priority = -10          # before his body moves
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _ready:106")
	line = _word("start")
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _ready:107")
	_build_things()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _ready:108")
	_build_gauge()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _ready:109")
	host.call(&"set_hands_stowed", HANDS, true)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _ready:110")
	var c := _ctrl()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _ready:111")
	if c != null:
		_view_was = c.view
		if c.view == &"fp":
			c.set_view(&"tp")               # his own hands are the picture here
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _ready:115")
	_go("anvil")
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _ready:116")
	host.call(&"sync_modal_input_state", true)


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _exit_tree:121")
	if a != null:
		a.work_pose = &""
		a.command(&"move", {"dir": Vector3.ZERO})
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _exit_tree:124")
	if host != null and is_instance_valid(host) and host.is_inside_tree():
		host.call(&"set_hands_stowed", HANDS, false)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _exit_tree:126")
	var c := _ctrl()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _exit_tree:127")
	if c != null and _view_was == &"fp":
		c.set_view(&"fp")


# ------------------------------------------------------------------ the places

func _world_at(rel: Array, up := 0.0) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var w := host.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _world_at:135")
	var s := w.smithy_pos
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _world_at:136")
	var x := s.x + float(rel[0])
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _world_at:137")
	var z := s.z + float(rel[rel.size() - 1])
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _world_at:138")
	return Vector3(x, w.ground_y_at(s.x, s.z) + up, z)


func _place(p: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_cfg["places"] as Dictionary)[p]


func stand_of(p: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return _world_at(_place(p)["stand"])


## Where the billet lies at a place.
func billet_at(p: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var b: Array = _place(p)["billet"]
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd billet_at:152")
	return _world_at(b, float(b[1]))


func _go(p: String) -> void:
	var zzt := Time.get_ticks_usec()
	walking_to = p
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _go:157")
	_walk_t = 0.0


func _walk(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _walk:162")
	var to := stand_of(walking_to)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _walk:163")
	var d := Vector3(to.x - a.global_position.x, 0.0, to.z - a.global_position.z)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _walk:164")
	_walk_t += dt
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _walk:165")
	if d.length() > float(_cfg["reach_m"]) and _walk_t < float(_cfg["walk_timeout_s"]):
		a.command(&"move", {"dir": d.normalized()})
		a.command(&"look", {"yaw": atan2(d.x, d.z), "pitch": 0.0})
		return
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _walk:169")
	if d.length() > float(_cfg["reach_m"]):      # something stands in his way: he is there all the same
		(host.get(&"world") as ValleyWorld).teleport_player(a, to + Vector3.UP * 0.05)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _walk:171")
	a.command(&"move", {"dir": Vector3.ZERO})
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _walk:172")
	a.command(&"look", {"yaw": deg_to_rad(float(_place(walking_to)["yaw_deg"])), "pitch": 0.0})
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _walk:173")
	_sync()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _walk:174")
	at = walking_to
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _walk:175")
	walking_to = ""
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _walk:176")
	_quench_t = 0.0
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _walk:177")
	if at == "trough":
		_hiss()


# ------------------------------------------------------------------ the work

func _send(step: String, dt := 0.0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var args := {"station": STATION, "mode": _mode(), "step": step}
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _send:185")
	if dt > 0.0:
		args["dt"] = dt
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _send:187")
	var r: Dictionary = _session.call(&"submit_sim_command", _slot(), &"station_craft", args)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _send:188")
	var res: Dictionary = r.get("result", {}) if r.get("result") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _send:189")
	if res.is_empty():
		res = {"ok": false, "error": String(r.get("error", ""))}
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _send:191")
	tel = _sc().telemetry(_session, _slot())
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _send:192")
	return res


func _mode() -> String:
	var zzt := Time.get_ticks_usec()
	return String(_sc().deep_state(_slot()).get("mode", "deep"))


func _heating() -> bool:
	var zzt := Time.get_ticks_usec()
	return at == "fire" and walking_to == "" and _pump


func _act() -> String:
	var zzt := Time.get_ticks_usec()
	return "bellows" if _heating() else "anvil"


## Tells the work how long it has been under the bellows or off the fire.
func _sync() -> void:
	var zzt := Time.get_ticks_usec()
	if _since > 0.01 and not tel.is_empty():
		_send("heat" if _heating() else "rest", _since)
		_since = 0.0


## The billet's heat now.
func heat_c() -> float:
	var zzt := Time.get_ticks_usec()
	return SimpleCraftSim.billet_after(tel, maxf(0.0, _since), _act()) if tel.has("billet_temp_c") else 0.0


## The swing now, 0..1: its middle is the blow.
func swing() -> float:
	var zzt := Time.get_ticks_usec()
	return SimpleCraftSim.gauge_pos_at(float(tel.get("gauge_phase", 0.0)) + _since * float(tel.get("gauge_speed", 0.0)))


func shaped() -> bool:
	var zzt := Time.get_ticks_usec()
	return int(tel.get("strikes", 0)) >= int(tel.get("target", 1))


## True when a press of the strike key is a blow now.
func can_strike() -> bool:
	var zzt := Time.get_ticks_usec()
	return at == "anvil" and walking_to == "" and _since >= 0.0 and not shaped() and not _over


func strike() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not can_strike():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd strike:236")
	_sync()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd strike:237")
	var res := _send("strike")
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd strike:238")
	if not bool(res.get("ok", false)):
		return res
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd strike:240")
	last_blow = res["strike"]
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd strike:241")
	_since = -float(_cfg["blow_s"])              # the work has counted the blow's own time already
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd strike:242")
	_blow_t = 0.0
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd strike:243")
	_spark_due = String(last_blow["grade"])
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd strike:244")
	line = _word(_spark_due)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd strike:245")
	match String(last_blow["heat_zone"]):
		"cold":
			line += _word("blow_cold")
		"overheated":
			line += _word("blow_burning")
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd strike:250")
	return res


func quench() -> void:
	var zzt := Time.get_ticks_usec()
	if _over or at == "trough" or walking_to == "trough":
		return
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd quench:256")
	if int(tel.get("strikes", 0)) <= 0:
		line = _word("no_blows")
		return
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd quench:259")
	_sync()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd quench:260")
	_pump = false
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd quench:261")
	_go("trough")


func _finish() -> void:
	var zzt := Time.get_ticks_usec()
	_over = true
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _finish:266")
	var res := _send("finish")
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _finish:267")
	_leave()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _finish:268")
	finished.emit(res)


## He steps back; the work waits, and goes cold.
func step_back() -> void:
	var zzt := Time.get_ticks_usec()
	if _over:
		return
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd step_back:275")
	_over = true
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd step_back:276")
	_sync()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd step_back:277")
	_send("rest", StationCraft.ANVIL_DT_MAX_S)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd step_back:278")
	_leave()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd step_back:279")
	left.emit()


func _leave() -> void:
	var zzt := Time.get_ticks_usec()
	_over = true
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _leave:284")
	name = NODE_NAME + "Done"                    # is_on is false from here  # l10n: ok (a node's name)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _leave:285")
	if _layer != null:
		_layer.visible = false
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _leave:287")
	if host != null and is_instance_valid(host):
		host.call(&"sync_modal_input_state", true)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _leave:289")
	set_physics_process(false)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _leave:290")
	set_process_input(false)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _leave:291")
	queue_free()


func _input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if _over:
		return
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _input:297")
	for act: StringName in KEYS:
		if event.is_action_released(act):
			_down.erase(act)
			if act == &"block" and not _toggles():
				_set_pump(false)
			return
		if event.is_action_pressed(act):
			get_viewport().set_input_as_handled()
			if _down.has(act):                    # (a trigger says "pressed" again with every hair it moves)
				return
			_down[act] = true
			match act:
				&"block":
					_set_pump(not _pump if _toggles() else true)
				&"attack":
					strike()
				&"interact":
					quench()
				_:
					step_back()
			return


## The player has the bellows' key as a toggle (the block key's own setting).
func _toggles() -> bool:
	var zzt := Time.get_ticks_usec()
	var c := _ctrl()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _toggles:323")
	return c != null and c.input_binder != null and c.input_binder.is_toggle_mode(_slot(), "block")


func _set_pump(on: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if on == _pump or walking_to == "trough":
		return
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _set_pump:329")
	_sync()                                       # up to here it was the other thing
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _set_pump:330")
	_pump = on
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _set_pump:331")
	_go("fire" if on else "anvil")


# ------------------------------------------------------------------ every tick

func _physics_process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _physics_process:338")
	var orch: Variant = host.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _physics_process:339")
	if _over:
		return
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _physics_process:341")
	if a == null or host.get(&"session") != _session or tel.is_empty():      # another journey was loaded under him
		_leave()
		return
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _physics_process:344")
	if a.is_down() or a.global_position.distance_to(stand_of("anvil")) > float(_cfg["leave_m"]) \
			or (orch is WorldHudOrchestrator and (orch as WorldHudOrchestrator).is_any_modal_open()):
		step_back()
		return
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _physics_process:348")
	_t += dt
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _physics_process:349")
	_since += dt
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _physics_process:350")
	_blow_t += dt
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _physics_process:351")
	if walking_to != "":
		_walk(dt)
	elif at == "trough":
		_quench_t += dt
		if _quench_t >= float(_cfg["quench_s"]):
			_finish()
			return
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _physics_process:358")
	if _spark_due != "" and _blow_t >= float(_cfg["contact_s"]):
		_burst(_spark_due)
		_spark_due = ""
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _physics_process:361")
	_pose_body(a)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _physics_process:362")
	_look(dt)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _physics_process:363")
	_draw_things(a)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _physics_process:364")
	_draw_gauge()


func _pose_body(a: RigActor) -> void:
	var zzt := Time.get_ticks_usec()
	a.anim.ready = false
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _pose_body:369")
	var tool := &"poker" if at == "fire" and walking_to == "" else (&"" if "trough" in [at, walking_to] else &"hammer")
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _pose_body:370")
	var held := a.rig.held(&"weapon_r")
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _pose_body:371")
	if tool == &"":                                                    # that hand has the tongs then
		if held != null:
			a.rig.hold(&"weapon_r", null)
	elif held == null or held.get_meta(&"anvil_tool", &"") != tool:      # (a load takes the hands' things up again: he takes the tool back)
		held = AiProps.make_prop(tool)
		held.set_meta(&"anvil_tool", tool)
		a.rig.hold(&"weapon_r", held)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _pose_body:378")
	if walking_to != "":
		a.work_pose = &""
	elif at == "fire":
		a.work_pose = &"stoke"
		a.work_t = _t * 1.6
	elif at == "trough":
		a.work_pose = &"quench"
		a.work_t = _quench_t
	else:
		# ResidentPoses' stroke is 1.1 s: raised by 0.45 of it, down by 0.53, resting after 0.62. Between blows he stands
		# with the tool half raised.
		a.work_pose = &"anvil"
		var hold := 0.24 + 0.02 * sin(_t * 2.2)
		var blow := float(_cfg["blow_s"])
		var u := hold
		if _blow_t < blow:
			u = 0.45 + 0.17 * minf(1.0, _blow_t / 0.2) if _blow_t < blow * 0.45 else hold * (_blow_t / blow - 0.45) / 0.55
		a.work_t = 1.1 * u
		a.work_at = billet_at("anvil") + Vector3.UP * (billet.mesh as BoxMesh).size.y * 0.5


## The view stands off to the side of hearth and anvil, so his back does not hide the iron.
func _look(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var c := _ctrl()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _look:402")
	if c == null or c.view != &"tp":
		return
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _look:404")
	var v: Dictionary = _cfg["view"]
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _look:405")
	var k := 1.0 if c.motion_reduction else 1.0 - exp(-float(v["ease"]) * dt)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _look:406")
	c.cam_yaw = lerp_angle(c.cam_yaw, deg_to_rad(float(v["yaw_deg"])), k)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _look:407")
	c.cam_pitch = lerpf(c.cam_pitch, deg_to_rad(float(v["pitch_deg"])), k)


# ------------------------------------------------------------------ what is seen and heard

func _build_things() -> void:
	var zzt := Time.get_ticks_usec()
	billet = MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:414")
	billet.name = "Billet"
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:415")
	billet.top_level = true
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:416")
	billet.mesh = BoxMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:417")
	billet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:418")
	var m := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:419")
	m.roughness = 0.7
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:420")
	m.emission_enabled = true
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:421")
	billet.material_override = m
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:422")
	add_child(billet)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:423")
	_tongs = MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:424")
	_tongs.name = "Tongs"
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:425")
	_tongs.top_level = true
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:426")
	_tongs.mesh = BoxMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:427")
	_tongs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:428")
	var tm := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:429")
	tm.albedo_color = glow_at(25.0)[0]
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:430")
	tm.metallic = 0.6
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:431")
	tm.roughness = 0.5
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:432")
	_tongs.material_override = tm
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:433")
	add_child(_tongs)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:434")
	_light = OmniLight3D.new()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:435")
	_light.shadow_enabled = false
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:436")
	_light.omni_range = float((_cfg["billet"] as Dictionary)["light_m"])
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:437")
	_light.position = Vector3.UP * 0.15
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:438")
	billet.add_child(_light)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:439")
	sparks = WeaponTrailVfx.new()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:440")
	sparks.name = "AnvilSparks"
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:441")
	add_child(sparks)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:442")
	_steam = CPUParticles3D.new()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:443")
	_steam.name = "Steam"
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:444")
	_steam.top_level = true
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:445")
	_steam.emitting = false
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:446")
	_steam.one_shot = true
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:447")
	_steam.amount = 14
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:448")
	_steam.lifetime = 1.4
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:449")
	_steam.explosiveness = 0.5
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:450")
	_steam.direction = Vector3.UP
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:451")
	_steam.spread = 22.0
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:452")
	_steam.gravity = Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:453")
	_steam.initial_velocity_min = 0.5
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:454")
	_steam.initial_velocity_max = 1.1
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:455")
	_steam.scale_amount_min = 0.6
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:456")
	_steam.scale_amount_max = 1.6
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:457")
	var q := QuadMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:458")
	q.size = Vector2(0.22, 0.22)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:459")
	var sm := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:460")
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:461")
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:462")
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:463")
	sm.vertex_color_use_as_albedo = true
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:464")
	var col := Color(String(_cfg["steam_color"]))
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:465")
	sm.albedo_color = Color(col, 0.28)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:466")
	q.material = sm
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:467")
	_steam.mesh = q
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_things:468")
	add_child(_steam)


func _build_gauge() -> void:
	var zzt := Time.get_ticks_usec()
	_layer = CanvasLayer.new()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_gauge:473")
	_layer.name = "AnvilLayer"
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_gauge:474")
	_layer.layer = preload("res://ui/kit/ui_metrics.gd").LAYER_HINT
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_gauge:475")
	add_child(_layer)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_gauge:476")
	gauge = AnvilGauge.new()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_gauge:477")
	var d := _sc().deep_state(_slot())
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_gauge:478")
	var piece := String(StationCraft.recipe_of(STATION, String(d.get("recipe", ""))).get("label", ""))
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_gauge:479")
	var of_what := String(StationCraft.material_of(STATION, String(d.get("material", ""))).get("label", ""))
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_gauge:480")
	_layer.add_child(gauge)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _build_gauge:481")
	gauge.build(_cfg["words"], _word("title").format({"piece": piece.left(1).to_upper() + piece.substr(1), "material": of_what}), _slot())


## [Color, energy] of iron at `c` degrees, off the data's ramp.
func glow_at(c: float) -> Array:
	var zzt := Time.get_ticks_usec()
	var ramp: Array = _cfg["glow"]
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd glow_at:487")
	var prev: Array = ramp[0]
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd glow_at:488")
	for r: Array in ramp:
		if c <= float(r[0]):
			var k := clampf((c - float(prev[0])) / maxf(1.0, float(r[0]) - float(prev[0])), 0.0, 1.0)
			return [Color(String(prev[1])).lerp(Color(String(r[1])), k), lerpf(float(prev[2]), float(r[2]), k)]
		prev = r
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd glow_at:493")
	return [Color(String(prev[1])), float(prev[2])]


func _draw_things(a: RigActor) -> void:
	var zzt := Time.get_ticks_usec()
	var b: Dictionary = _cfg["billet"]
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:498")
	var from: Array = b["from"]
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:499")
	var to: Array = b["to"]
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:500")
	var k := clampf(float(tel.get("strikes", 0)) / maxf(1.0, float(tel.get("target", 5))), 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:501")
	(billet.mesh as BoxMesh).size = Vector3(float(from[0]), float(from[1]), float(from[2])).lerp(Vector3(float(to[0]), float(to[1]), float(to[2])), k)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:502")
	var hot := glow_at(heat_c() if at != "trough" else 25.0)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:503")
	var m := billet.material_override as StandardMaterial3D
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:504")
	m.albedo_color = hot[0]
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:505")
	m.emission = hot[0]
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:506")
	m.emission_energy_multiplier = float(hot[1])
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:507")
	_light.light_color = hot[0]
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:508")
	_light.light_energy = float(b["light_energy"]) * float(hot[1]) / 4.0
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:509")
	_light.visible = float(hot[1]) > 0.2
	# The tongs reach from his hand to the billet's end; in the fire it lies by itself.
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:511")
	var hand := (a.rig.bones[&"hand_r" if "trough" in [at, walking_to] else &"hand_l"] as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:512")
	var p := billet_at(at)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:513")
	var reach := float(b["tongs_m"])
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:514")
	if walking_to != "":
		p = hand + a.global_basis.z.normalized() * (reach + (billet.mesh as BoxMesh).size.x * 0.5)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:516")
	var to_hand := hand - p
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:517")
	var flat := Vector3(to_hand.x, 0.0, to_hand.z)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:518")
	if flat.length() < 0.01:
		flat = -a.global_basis.z
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:520")
	var end := p + flat.normalized() * (billet.mesh as BoxMesh).size.x * 0.4
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:521")
	billet.global_transform = Transform3D(Basis(Vector3.UP, atan2(-flat.z, flat.x)), p)
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:522")
	_tongs.visible = at != "fire" or walking_to != ""
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:523")
	var grip := hand - end
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_things:524")
	if grip.length() > 0.02:
		(_tongs.mesh as BoxMesh).size = Vector3(0.035, 0.018, grip.length())
		_tongs.global_transform = Transform3D(Basis.looking_at(grip, Vector3.UP if absf(grip.normalized().y) < 0.98 else Vector3.RIGHT), end + grip * 0.5)


func _burst(grade: String) -> void:
	var zzt := Time.get_ticks_usec()
	sparked += 1
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _burst:531")
	var p := billet_at("anvil") + Vector3.UP * 0.02
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _burst:532")
	sparks.spawn_clash_sparks(p, Vector3.UP, Color(String(_cfg["spark_color"])), int((_cfg["sparks"] as Dictionary).get(grade, 6)))
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _burst:533")
	_sound("blow", p, float((_cfg["pitch"] as Dictionary).get(grade, 1.0)))


func _hiss() -> void:
	var zzt := Time.get_ticks_usec()
	_steam.global_position = billet_at("trough")
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _hiss:538")
	_steam.restart()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _hiss:539")
	_sound("quench", billet_at("trough"), 1.0)


func _sound(what: String, p: Vector3, pitch: float) -> void:
	var zzt := Time.get_ticks_usec()
	var ab: Variant = host.get(&"audio_bridge")
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _sound:544")
	if ab is WorldAudioBridge and is_instance_valid(ab):
		(ab as WorldAudioBridge).play_layer(StringName(String((_cfg["sounds"] as Dictionary)[what])), p, _slot(), pitch)


func _draw_gauge() -> void:
	var zzt := Time.get_ticks_usec()
	var sc: Array = _cfg["scale_c"]
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_gauge:550")
	var span := float(sc[1]) - float(sc[0])
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_gauge:551")
	var c := heat_c()
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_gauge:552")
	var lo := float(tel.get("lo_c", 0))
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_gauge:553")
	var hi := float(tel.get("hi_c", 0))
	zzt = LoadTrace.zz(zzt, "valley_anvil.gd _draw_gauge:554")
	gauge.show_state({
		"heat": (c - float(sc[0])) / span, "lo": (lo - float(sc[0])) / span, "hi": (hi - float(sc[0])) / span, "glow": glow_at(c)[0],
		"swing": swing(), "mid": SimpleCraftSim.SWEET_SPOT_CENTER, "half": SimpleCraftSim.PERFECT_HALF_WIDTH, "good": SimpleCraftSim.GOOD_HALF_WIDTH,
		"live": can_strike(),
		"heat_word": _word("cold" if c < lo else ("burning" if c > hi else "ready")),
		"blows": _word("blows").format({"n": int(tel.get("strikes", 0)), "of": int(tel.get("target", 5))}) + ("  " + _word("shaped") if shaped() else ""),
		"line": line})

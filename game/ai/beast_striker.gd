class_name BeastStriker
extends RefCounted
## The fighting half of a four-legged enemy (the wolf pack): an ActionFSM of its own, tuned per attack from
## data/ai/combat_enemies.json with the telegraph floor, and a jaw segment swept through the target actors' hurtboxes
## with HitSweeper.contact. The bite lands through RigActor.receive_hit, so a wolf's lunge is blocked, parried and
## dodged by the same rules as a bandit's sword. The wolf itself is not a rigged actor (it is a frame-swapped voxel
## model), which is why this is not a RigActor.

const JAW_RADIUS := 0.16

var fsm: ActionFSM
var spec: Dictionary = {}
var windup_clock := 0.0
var last_windup_s := 0.0
var _style: RigStyle
var _prev: Array = []
var _hit: Dictionary = {}          # swing_id -> {actor: true}


func _init() -> void:
	_style = RigStyle.new()
	_style.clips = {
		&"wolf_lunge": {windup = 0.5, active = [0.5, 0.75], length = 1.55},
		&"wolf_nip": {windup = 0.4, active = [0.4, 0.52], length = 1.07},
		&"stagger": {length = 0.85},
		&"death": {length = 0.9},
		&"dodge": {length = 0.42},
	}
	fsm = ActionFSM.new(_style)
	fsm.family = &"wolf"
	fsm.is_npc = true


func begin(p_spec: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = begin_q9(p_spec)
	ValleyLife.QE("beast_striker.begin", _qt)
	return _qr


func begin_q9(p_spec: Dictionary) -> bool:
	if not (fsm.state in [ActionFSM.State.IDLE]):
		return false
	var floor_s := CombatProfiles.telegraph_min_sec()
	var id := String(p_spec.get("id", "lunge"))
	var table := {
		"profile": "tp",
		"light": {
			# One frame over: the tick that starts the swing also plays its first frame, and the telegraph a player
			# sees must never be a frame short of the floor.
			"w": maxf(float(p_spec.get("windup_s", floor_s)), floor_s) * 60.0 + 1.0,
			"a": maxf(float(p_spec.get("active_s", 0.2)), 0.05) * 60.0,
			"r": maxf(float(p_spec.get("recover_s", 0.5)), 0.1) * 60.0,
		},
		"cancel": {"windup": "none"},
		"chain_from_f": 9999,
		"move_mult": 1.0,
		"lunge_m": 0.0,
	}
	fsm.set_tuning(table, "wolf|" + id, {}, floor_s)
	fsm.next_windup = 1.0
	fsm.stance_speed = 1.0
	if not fsm.begin_attack(StringName(id), false, false):
		return false
	spec = p_spec
	windup_clock = 0.0
	_prev = []
	return true


func state() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = state_q9()
	ValleyLife.QE("beast_striker.state", _qt)
	return _qr


func state_q9() -> int:
	return fsm.state


func stagger(t: float) -> void:
	var _qt := ValleyLife.QB()
	stagger_q9(t)
	ValleyLife.QE("beast_striker.stagger", _qt)


func stagger_q9(t: float) -> void:
	fsm.stagger(t)
	_prev = []


func reset() -> void:
	var _qt := ValleyLife.QB()
	reset_q9()
	ValleyLife.QE("beast_striker.reset", _qt)


func reset_q9() -> void:
	fsm.revive()
	fsm.hitstop = 0.0
	_prev = []
	spec = {}


## The jaw: from the back of the skull to past the nose, at head height.
static func jaw(pos: Vector3, yaw: float) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = jaw_q9(pos, yaw)
	ValleyLife.QE("beast_striker.jaw", _qt)
	return _qr


static func jaw_q9(pos: Vector3, yaw: float) -> Array:
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	return [pos + Vector3(0.0, 0.62, 0.0) + fwd * 0.42, pos + Vector3(0.0, 0.58, 0.0) + fwd * 0.92]


## Advances the FSM (call before moving the wolf for this tick).
func tick(dt: float) -> void:
	var _qt := ValleyLife.QB()
	tick_q9(dt)
	ValleyLife.QE("beast_striker.tick", _qt)


func tick_q9(dt: float) -> void:
	var was := fsm.state
	fsm.tick(dt)
	if fsm.state == ActionFSM.State.WINDUP or (was == ActionFSM.State.WINDUP and fsm.state == ActionFSM.State.ACTIVE):
		windup_clock += dt
	if was == ActionFSM.State.WINDUP and fsm.state == ActionFSM.State.ACTIVE:
		last_windup_s = windup_clock
		_prev = []


## Sweeps the jaw from where it was at the last call to where it is now. Returns one info dictionary per body bitten
## (already resolved by receive_hit; info.result and info.hp_lost are set). `untouchable`: RigActor -> true.
func sweep(pos: Vector3, yaw: float, targets: Array, untouchable: Dictionary, attacker_name: String, space: PhysicsDirectSpaceState3D) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = sweep_q9(pos, yaw, targets, untouchable, attacker_name, space)
	ValleyLife.QE("beast_striker.sweep", _qt)
	return _qr


func sweep_q9(pos: Vector3, yaw: float, targets: Array, untouchable: Dictionary, attacker_name: String, space: PhysicsDirectSpaceState3D) -> Array:
	var out: Array = []
	if fsm.state != ActionFSM.State.ACTIVE or fsm.hitstop > 0.0:
		if fsm.state != ActionFSM.State.ACTIVE:
			_prev = []
		return out
	var seg := jaw(pos, yaw)
	var prev: Array = _prev if not _prev.is_empty() else seg
	_prev = seg
	var seen: Dictionary = _hit.get(fsm.swing_id, {})
	for t_v: Variant in targets:
		var t := t_v as RigActor
		if t == null or not is_instance_valid(t) or t.is_down() or seen.has(t):
			continue
		var tp := t.global_position
		var near := Geometry3D.get_closest_points_between_segments(seg[0], seg[1], tp, tp + Vector3(0.0, 1.75, 0.0))
		var near0 := Geometry3D.get_closest_points_between_segments(prev[0], prev[1], tp, tp + Vector3(0.0, 1.75, 0.0))
		if minf((near[0] as Vector3).distance_to(near[1]), (near0[0] as Vector3).distance_to(near0[1])) > 0.62 + JAW_RADIUS:
			continue
		var cc := HitSweeper.contact(t._hurt_areas(), prev[0], prev[1], seg[0], seg[1], JAW_RADIUS)
		if cc.is_empty():
			continue
		if space != null and HitSweeper.world_blocks(space, pos + Vector3(0.0, 0.6, 0.0), cc.point):
			continue
		seen[t] = true
		_hit = {fsm.swing_id: seen}
		if untouchable.has(t):
			continue
		var hb: Hurtbox = cc.hurtbox
		var hp_before := t.hp
		var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
		var info := {
			attacker = null, attacker_id = 0, victor_kind = &"beast", target = t, target_id = t.actor_id, zone = hb.zone, bone = &"",
			point = cc.point, local_point = t.global_transform.affine_inverse() * (cc.point as Vector3),
			zone_gap = hb.signed_distance(cc.point), from = pos, dir = fwd,
			push = (tp - pos) * Vector3(1, 0, 1),
			swing = &"thrust", heavy = false, family = &"fist", kind = &"swing", style = &"simple", stance = &"guard",
			from_back = false, damage = float(spec.get("damage", 10.0)) * hb.multiplier(), dtype = "pierce",
			knock = 1.6 if String(spec.get("id", "")) == "lunge" else 0.8,
			guard_break = false, poise = float(spec.get("poise", 12.0)), riposte = false, clip_t = fsm.clip_t,
			attack_id = String(spec.get("id", "")), attacker_name = attacker_name,
		}
		var result := t.receive_hit(info)
		info.result = result
		info.hp_lost = maxf(0.0, hp_before - t.hp)
		if result == &"parried":
			stagger(float((CombatData.vitals().get("parry", {}).get("result", {}) as Dictionary).get("attacker_recoil", 0.45)))
		elif result != &"dodged" and result != &"dead":
			var hs: Dictionary = CombatData.combat("feedback").get("hit_stop_ms", {})
			fsm.hitstop = float(hs.get("block", 30) if result == &"blocked" else hs.get("light", 45)) / 1000.0
		out.append(info)
	return out

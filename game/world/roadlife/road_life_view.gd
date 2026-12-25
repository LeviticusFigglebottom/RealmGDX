class_name RoadLifeView
extends Node3D
## Cloud U part 1: the road's parties as bodies, only near the player. The parties themselves are abstract
## (RoadParties); this node turns the nearest few into crowd rigs (the AiDirector's CrowdRigFactory, as RoadTraffic's
## walkers) and their animals into CreatureCrowd multimeshes (sheep, a dog, pack mules, a horse under a rider).
##
## No pop-in in view: a party that comes into being, or ends, inside view.hide_m of the player and inside
## view.view_cone_deg of where the player looks does not appear (it waits until the player looks away) or keeps its
## bodies walking on (a ghost) until it is out of sight. The head of a party follows the model at a walker's or a
## horse's own pace, its people and beasts walk to their places beside it (GroupWalk); they jump only out of sight. Hard caps: view.max_parties_drawn, max_people, max_animals, max_riders.

const SHADOW_CASTERS := 1

class Body extends RefCounted:
	var sid := ""
	var party: Dictionary = {}
	var rigs: Array[CrowdRig] = []
	var anims: Array[RigAnimator] = []
	var looks: Array[NpcLook] = []
	var plays: Array[CreatureCrowd.Play] = []
	var pos := Vector3.INF
	var yaw := 0.0
	var ghost := false
	var t := 0.0
	var vel := Vector2.ZERO               # how the head of the party moves, m/s
	var walkers := GroupWalk.new()        # its people, each on their own legs (lane prod-motion)
	var beasts := GroupWalk.new()         # its animals (a ridden horse is its rider's walker)
	var fresh := true
	var pose_acc := 0.0
	var lantern: Node3D = null           # carried by the first of a party whose kind goes lit at night


var world_seed := 1
var culture: StringName = &"hearthfolk"
var ground: Callable = Callable()         # (x, z) -> y
var counts := {"drawn_parties": 0, "people": 0, "animals": 0, "riders": 0, "ghosts": 0, "deferred": 0, "built": 0}
var deferred_total := 0

var _v: Dictionary = {}
var _rigs: CrowdRigFactory = null
var _mat: Material = null
var _glow: Material = null
var _style: RigStyle = null
var _bodies: Dictionary = {}              # sid -> Body
var _known: Dictionary = {}               # sid -> true: in the parties list last update (came from beyond or was here)
var _crowds: Dictionary = {}              # "species|outfit" -> CreatureCrowd
var _root: Node3D = null


func setup(rigs: CrowdRigFactory, opts: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	setup_q120(rigs, opts)
	ValleyLife.QE("road_life_view.setup", _qt)


func setup_q120(rigs: CrowdRigFactory, opts: Dictionary) -> void:
	name = "RoadLifeView"
	_rigs = rigs
	_v = (RoadLifeMix.doc().get("view", {}) as Dictionary)
	world_seed = int(opts.get("world_seed", 1))
	culture = StringName(String(opts.get("culture", "hearthfolk")))
	_mat = opts.get("npc_mat", null) as Material
	_glow = opts.get("npc_glow", null) as Material
	ground = opts.get("ground", Callable()) as Callable
	_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	_root = Node3D.new()
	_root.name = "RoadLifePeople"
	add_child(_root)


## Whether `p` is where the player would see a body appear or vanish (close, and inside the view cone).
static func in_sight(v: Dictionary, eye: Vector3, fwd: Vector3, p: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = in_sight_q120(v, eye, fwd, p)
	ValleyLife.QE("road_life_view.in_sight", _qt)
	return _qr


static func in_sight_q120(v: Dictionary, eye: Vector3, fwd: Vector3, p: Vector3) -> bool:
	var to := Vector2(p.x - eye.x, p.z - eye.z)
	var dist := to.length()
	if dist > float(v.get("hide_m", 95.0)):
		return false
	var f2 := Vector2(fwd.x, fwd.z)
	if dist < 0.5 or f2.length() < 0.01:
		return true
	return rad_to_deg(acos(clampf(to.normalized().dot(f2.normalized()), -1.0, 1.0))) <= float(v.get("view_cone_deg", 75.0))


## Which parties get bodies this frame, by distance, under the caps: [sid, ...]. Pure (tests call it).
static func choose(v: Dictionary, parties: Array, eye: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = choose_q120(v, parties, eye)
	ValleyLife.QE("road_life_view.choose", _qt)
	return _qr


static func choose_q120(v: Dictionary, parties: Array, eye: Vector3) -> Array:
	var near: Array = []
	for p_v: Variant in parties:
		var p: Dictionary = p_v
		var d := Vector2((p["pos"] as Vector3).x - eye.x, (p["pos"] as Vector3).z - eye.z).length()
		if d <= float(v.get("drop_ring_m", 190.0)):
			near.append([d, p])
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and String(a[1]["sid"]) < String(b[1]["sid"])))
	var out: Array = []
	var people := 0
	var animals := 0
	var riders := 0
	for e: Array in near:
		var p: Dictionary = e[1]
		if out.size() >= int(v.get("max_parties_drawn", 6)):
			break
		var np := int(p.get("people", 1))
		var na := int(p.get("animals", 0)) + (1 if bool(p.get("dog", false)) else 0)
		var nr := np if bool(p.get("rides", false)) else 0
		if people + np > int(v.get("max_people", 16)) or animals + na > int(v.get("max_animals", 28)) or riders + nr > int(v.get("max_riders", 3)):
			continue
		people += np
		animals += na
		riders += nr
		out.append(String(p["sid"]))
	return out


## One frame: `parties` carry pos (Vector3, where the head of the party stands), yaw, state, and the RoadParties
## fields. `eye`/`fwd`: where the player is and looks.
func update(dt: float, parties: Array, eye: Vector3, fwd: Vector3) -> void:
	var _qt := ValleyLife.QB()
	update_q120(dt, parties, eye, fwd)
	ValleyLife.QE("road_life_view.update", _qt)


func update_q120(dt: float, parties: Array, eye: Vector3, fwd: Vector3) -> void:
	var by_sid: Dictionary = {}
	for p_v: Variant in parties:
		by_sid[String((p_v as Dictionary)["sid"])] = p_v
	var want := choose(_v, parties, eye)
	var want_set: Dictionary = {}
	for sid: String in want:
		want_set[sid] = true
	var c := {"drawn_parties": 0, "people": 0, "animals": 0, "riders": 0, "ghosts": 0, "deferred": 0, "built": int(counts["built"])}
	var build_ring := float(_v.get("build_ring_m", 150.0))
	# New bodies.
	for sid: String in want:
		if _bodies.has(sid):
			continue
		if _bodies.size() >= int(_v.get("max_parties_drawn", 6)):
			break                                # the hard cap counts ghosts and bodies kept while seen
		var p: Dictionary = by_sid[sid]
		var d := Vector2((p["pos"] as Vector3).x - eye.x, (p["pos"] as Vector3).z - eye.z).length()
		if d > build_ring:
			continue
		if not _known.has(sid) and in_sight(_v, eye, fwd, p["pos"]):
			c["deferred"] += 1                   # came into being in plain view: wait until the player looks away
			deferred_total += 1
			continue
		var b := Body.new()
		b.sid = sid
		b.party = p
		b.pos = p["pos"]
		b.yaw = float(p.get("yaw", 0.0))
		_bodies[sid] = b
	# Bodies whose party is gone or out of the caps.
	for sid: String in _bodies.keys():
		var b: Body = _bodies[sid]
		if want_set.has(sid):
			b.party = by_sid[sid]
			b.ghost = false
			continue
		var gone := not by_sid.has(sid)
		if gone and in_sight(_v, eye, fwd, b.pos):
			b.ghost = true                       # walk on until out of sight
			continue
		if not gone and in_sight(_v, eye, fwd, b.pos):
			continue                             # still there, only out of the caps: keep it while seen
		_free(b)
		_bodies.erase(sid)
	_known = {}
	for sid: String in by_sid.keys():
		_known[sid] = true
	for o: String in _crowds:
		(_crowds[o] as CreatureCrowd).begin()
	var shadows := 0
	for sid: String in _bodies.keys():
		var b: Body = _bodies[sid]
		_ensure_people(b)
		if b.rigs.size() < int(b.party.get("people", 1)):
			continue
		_place(b, dt, eye, shadows < SHADOW_CASTERS)
		shadows += 1
		c["drawn_parties"] += 1
		c["people"] += b.rigs.size()
		if bool(b.party.get("rides", false)):
			c["riders"] += b.rigs.size()
		if b.ghost:
			c["ghosts"] += 1
		c["animals"] += _draw_animals(b, dt)
	for o: String in _crowds:
		(_crowds[o] as CreatureCrowd).finish()
	counts = c


func body_count() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = body_count_q120()
	ValleyLife.QE("road_life_view.body_count", _qt)
	return _qr


func body_count_q120() -> int:
	return _bodies.size()


func has_body(sid: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = has_body_q120(sid)
	ValleyLife.QE("road_life_view.has_body", _qt)
	return _qr


func has_body_q120(sid: String) -> bool:
	return _bodies.has(sid) and (_bodies[sid] as Body).rigs.size() > 0


func body_pos(sid: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = body_pos_q120(sid)
	ValleyLife.QE("road_life_view.body_pos", _qt)
	return _qr


func body_pos_q120(sid: String) -> Vector3:
	return (_bodies[sid] as Body).pos if _bodies.has(sid) else Vector3.INF


func teardown() -> void:
	var _qt := ValleyLife.QB()
	teardown_q120()
	ValleyLife.QE("road_life_view.teardown", _qt)


func teardown_q120() -> void:
	for sid: String in _bodies.keys():
		_free(_bodies[sid])
	_bodies.clear()
	for c in get_children():
		remove_child(c)
		c.free()
	_crowds.clear()
	_rigs = null


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q120()
	ValleyLife.QE("road_life_view._exit_tree", _qt)


func _exit_tree_q120() -> void:
	teardown()


func _free(b: Body) -> void:
	var _qt := ValleyLife.QB()
	_free_q120(b)
	ValleyLife.QE("road_life_view._free", _qt)


func _free_q120(b: Body) -> void:
	for i in b.rigs.size():
		if is_instance_valid(b.rigs[i]):
			b.rigs[i].queue_free()
	if _rigs != null:
		for i in int(b.party.get("people", 1)):
			_rigs.forget(_rig_id(b, i))
	b.rigs.clear()
	b.anims.clear()
	b.looks.clear()


func _rig_id(b: Body, i: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _rig_id_q120(b, i)
	ValleyLife.QE("road_life_view._rig_id", _qt)
	return _qr


func _rig_id_q120(b: Body, i: int) -> String:
	return "life:%s:%d" % [b.sid, i]


func _look_person(b: Body, i: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _look_person_q120(b, i)
	ValleyLife.QE("road_life_view._look_person", _qt)
	return _qr


func _look_person_q120(b: Body, i: int) -> Dictionary:
	var pid := absi(int(b.party.get("id", 0))) * 8 + i
	return {
		person_seed = world_seed * 7919 + pid,
		lineage_seed = pid + 1,
		culture = culture,
		role = StringName(String(b.party.get("role", "commoner"))),
		wealth = &"common",
		sex = &"m" if RealmRng.draw_chance(world_seed, pid, RealmRng.STREAM_GEN_NAME, 3, 0, 0.5) else &"f",
		age_band = &"child" if String(b.party.get("kind", "")) == "family" and i >= 2 else &"adult",
	}


func _ensure_people(b: Body) -> void:
	var _qt := ValleyLife.QB()
	_ensure_people_q120(b)
	ValleyLife.QE("road_life_view._ensure_people", _qt)


func _ensure_people_q120(b: Body) -> void:
	if _rigs == null:
		return
	var n := int(b.party.get("people", 1))
	if _mat == null:
		_mat = RigBake.material()
	for i in range(b.rigs.size(), n):
		_rigs.request(_rig_id(b, i), _look_person(b, i), {culture = culture, wealth = &"common", variety = 1.0, gore = "off"})
	for i in range(b.rigs.size(), n):
		var got := _rigs.take(_rig_id(b, i), _mat, _glow)
		if got.is_empty() or got.get("rig", null) == null:
			return
		var rig := got["rig"] as CrowdRig
		var names: Array = b.party.get("names", []) as Array
		rig.name = "Life_%s_%d" % [b.sid, i]
		rig.set_meta(&"speaker", String(names[i]) if i < names.size() else "")
		_root.add_child(rig)
		var prop := String(b.party.get("prop", ""))
		if prop != "" and i == 0:
			rig.hold(&"weapon_r", AiProps.make_prop(StringName(prop)))
		if i == 0 and bool(b.party.get("lantern", false)):
			b.lantern = AiProps.make_prop(&"lantern")
			rig.hold(&"weapon_l", b.lantern)
		b.rigs.append(rig)
		b.looks.append(got["look"] as NpcLook)
		var anim := RigAnimator.new(_style).fit(rig)
		anim.ready = false
		anim.walk = WalkStyle.of(b.looks[-1], absi(int(b.party.get("id", 0))) * 8 + i)
		anim.load_k = 0.7 if prop == "sack" and i == 0 else 0.0
		b.anims.append(anim)
		counts["built"] = int(counts["built"]) + 1


func _gy(x: float, z: float, fallback: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _gy_q120(x, z, fallback)
	ValleyLife.QE("road_life_view._gy", _qt)
	return _qr


func _gy_q120(x: float, z: float, fallback: float) -> float:
	return float(ground.call(x, z)) if ground.is_valid() else fallback


## How far a party may go over its own pace to come back to where the model has it: on foot, and on horseback.
const HASTE_FOOT := 1.35
const HASTE_HORSE := 1.2
const SEAT_M := 28.0 / 16.0        # the saddle over the ground (data/creatures/horse.json, point "seat")
const SEAT_Z := -0.03
const STAND_POSE_M := 0.35         # somebody nearer their stand than this takes up what they do there


func _place(b: Body, dt: float, eye: Vector3, shadow: bool) -> void:
	var _qt := ValleyLife.QB()
	_place_q120(b, dt, eye, shadow)
	ValleyLife.QE("road_life_view._place", _qt)


func _place_q120(b: Body, dt: float, eye: Vector3, shadow: bool) -> void:
	var p := b.party
	var target: Vector3 = p["pos"]
	var state := String(p.get("state", "moving"))
	var rides := bool(p.get("rides", false))
	var speed := float(p.get("speed_mps", 1.2))
	if state == "flee":
		speed = maxf(speed, float((RoadLifeMix.doc().get("talk", {}) as Dictionary).get("flee_speed_mps", 2.6)))
	var most := maxf(speed * (HASTE_HORSE if rides else HASTE_FOOT), 1.5)
	b.t += dt
	var here := Vector2(b.pos.x, b.pos.z)
	var to := Vector2(target.x, target.z) - here
	var going := state in ["moving", "flee"]
	if b.ghost:
		b.vel = b.vel.move_toward(Vector2(sin(b.yaw), cos(b.yaw)) * speed, 2.0 * dt)
	elif b.fresh or (to.length() > 25.0 and not in_sight(_v, eye, Vector3.ZERO, b.pos)):
		here = Vector2(target.x, target.z)
		b.yaw = float(p.get("yaw", b.yaw))
		b.vel = Vector2(sin(b.yaw), cos(b.yaw)) * (speed if going else 0.0)
		b.fresh = true
	elif dt > 0.0:
		var pv := Vector2(sin(float(p.get("yaw", b.yaw))), cos(float(p.get("yaw", b.yaw)))) * (speed if going else 0.0)
		if rides and not going:                      # a horse is pulled up over a few strides; she does not step back to the mark
			b.vel = b.vel.move_toward(Vector2.ZERO, 4.0 * dt)
		else:
			b.vel = b.vel.move_toward((pv + to * 0.8).limit_length(most), (4.0 if rides else 2.4) * dt)
		if not going and to.length() < 0.05 and b.vel.length() < 0.15:
			b.vel = Vector2.ZERO
	here += b.vel * dt
	b.pos = Vector3(here.x, _gy(here.x, here.y, b.pos.y), here.y)
	if not b.ghost and dt > 0.0:
		b.yaw = PathWalk.turn(b.yaw, atan2(b.vel.x, b.vel.y) if b.vel.length() > 0.3 else float(p.get("yaw", b.yaw)), dt, 3.0)
	var fwd := Vector3(sin(b.yaw), 0.0, cos(b.yaw))
	var right := Vector3(fwd.z, 0.0, -fwd.x)
	var night := bool(p.get("night", false))
	b.pose_acc += dt
	var dist := Vector2(b.pos.x - eye.x, b.pos.z - eye.z).length()
	var wait := ValleyResidents.pose_step(dist, b.vel.length() > 0.1)
	var pdt := b.pose_acc
	var whole := pdt >= wait
	if whole:
		b.pose_acc = 0.0
	for i in b.rigs.size():
		var rig := b.rigs[i]
		var off := fwd * ((-2.6 if rides else -1.1) * float(i)) + right * (0.55 * float(i % 2))
		var yaw := b.yaw
		var pose_name: StringName = &""
		if state == "camp":
			var ang := TAU * float(i) / float(maxi(1, b.rigs.size()))
			off = Vector3(cos(ang), 0.0, sin(ang)) * 1.3
			yaw = atan2(-off.x, -off.z)
			pose_name = &"crouch_fire" if i % 2 == 0 else &"warm_hands"
		elif state == "shelter":
			off = fwd * (-0.8 * float(i)) + right * 0.6 * float(i % 2)
			pose_name = &"idle_look"
		elif state == "halt":
			if not rides:                          # a horse stands as she came; people turn to whoever stopped them
				yaw = atan2(eye.x - b.pos.x, eye.z - b.pos.z)
			pose_name = &"talk" if i == 0 else &"idle_look"
		var spot := Vector2(b.pos.x + off.x, b.pos.z + off.z)
		b.walkers.step(i, dt, spot, b.vel, yaw, most * 1.15, b.fresh, 2.0 if rides else 7.0)
		var at := b.walkers.at[i]
		var walk := b.walkers.speed(i)
		if at.distance_to(spot) > STAND_POSE_M:
			pose_name = &""                         # still on the way to the fire
		var rp := Vector3(at.x, _gy(at.x, at.y, b.pos.y), at.y)
		if rides:
			# his hips on the saddle, which goes with her back as she climbs
			var face := b.walkers.face[i]
			rp += Basis(Vector3.UP, face) * Basis(Vector3.RIGHT, _climb(rp, face)) * Vector3(0.0, SEAT_M, SEAT_Z) - Vector3(0.0, b.anims[i].hips_rest, 0.0)
			pose_name = &""
		rig.position = rp
		rig.rotation.y = b.walkers.face[i]
		rig.come_or_go(true, dt)
		rig.set_casts_shadow(shadow and i == 0)
		if i == 0 and b.lantern != null and is_instance_valid(b.lantern):
			b.lantern.visible = night
		var anim := b.anims[i]
		if not whole and not anim.setting_off(walk):
			if walk > 0.0 and wait < ValleyResidents.LEGS_BEYOND_S:
				anim.legs_on(rig, dt)
			continue
		# How a kind reads at a distance while it walks: its own carriage (the watch's march, a pedlar under his sack, a
		# pilgrim's slow step) and, at night, the lantern held up.
		var overlay: StringName = &""
		if pose_name == &"" and not rides:
			if String(p.get("prop", "")) == "sack" and i == 0:
				overlay = &"sack"
			elif String(p.get("prop", "")) == "staff" and i == 0:
				overlay = &"staff"
			elif String(p.get("walk_pose", "")) != "" and (i == 0 or bool(p.get("walk_pose_all", false))):
				overlay = StringName(String(p["walk_pose"]))
		anim.ride = rides
		if rides:
			# astride, moving with her (RigAnimator's ride pose), not sitting on her as on a chair
			anim.ride_gait = StringName(_gait_of(walk))
			anim.ride_phase = b.plays[i].phase if i < b.plays.size() else 0.0
			walk = 0.0
		anim.speed = walk
		anim.local_vel = b.walkers.local_vel(i) if walk > 0.0 else Vector3.ZERO
		anim.on_floor = true
		var pose := anim.evaluate(pdt if whole else dt)
		pose = NpcAssembler.apply_posture(pose, b.looks[i], false, 7.0)
		if pose_name != &"":
			ResidentPoses.apply(pose, pose_name, b.t + float(i) * 1.7, rig.leg_drop_m)
		elif overlay != &"":
			ResidentPoses.apply(pose, overlay, anim.phase if overlay == &"staff" else b.t + float(i) * 1.7)
		if night and i == 0 and b.lantern != null and pose_name in [&"", &"idle_look"]:
			ResidentPoses.apply(pose, &"lantern", b.t)
		rig.set_pose(pose)


func _crowd(species: String, outfit: String) -> CreatureCrowd:
	var _qt := ValleyLife.QB()
	var _qr: CreatureCrowd = _crowd_q120(species, outfit)
	ValleyLife.QE("road_life_view._crowd", _qt)
	return _qr


func _crowd_q120(species: String, outfit: String) -> CreatureCrowd:
	var k := species + "|" + outfit
	if not _crowds.has(k):
		var cr := CreatureCrowd.make("Life_" + species + "_" + outfit, species, [outfit] if outfit != "" else [], 32, false)
		add_child(cr)
		_crowds[k] = cr
	return _crowds[k]


func _draw_animals(b: Body, dt: float) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _draw_animals_q120(b, dt)
	ValleyLife.QE("road_life_view._draw_animals", _qt)
	return _qr


func _draw_animals_q120(b: Body, dt: float) -> int:
	var p := b.party
	var n := 0
	var fwd := Vector3(sin(b.yaw), 0.0, cos(b.yaw))
	var right := Vector3(fwd.z, 0.0, -fwd.x)
	var state := String(p.get("state", "moving"))
	var list: Array = []                     # [species, outfit, offset]
	if bool(p.get("rides", false)):
		var mount: Array = (RoadLifeMix.doc().get("view", {}) as Dictionary).get("mount", []) as Array
		for i in b.rigs.size():
			if mount.size() == 2:
				list.append([String(mount[0]), String(mount[1]), Vector3.ZERO, i])        # under its rider
	var species := String(p.get("species", ""))
	for i in int(p.get("animals", 0)):
		if species == "":
			break
		var off := Vector3.ZERO
		if species == "sheep":
			var row := i / 3
			off = -fwd * (2.5 + 1.1 * float(row)) + right * (float(i % 3) - 1.0) * 1.0
		else:
			off = -fwd * (1.8 + 2.4 * float(i)) - fwd * 1.1 * float(b.rigs.size() - 1)
		list.append([species, String(p.get("outfit", "")), off])
	if bool(p.get("dog", false)):
		list.append(["dog", "", right * 1.2 + fwd * 0.6])
	while b.plays.size() < list.size():
		b.plays.append(CreatureCrowd.Play.new())
		b.plays[-1].phase = fmod(float(b.plays.size()) * 0.37, 1.0)
	for i in list.size():
		var e: Array = list[i]
		var cr := _crowd(String(e[0]), String(e[1]))
		var w := b.beasts
		var k := i
		if e.size() > 3:
			w = b.walkers
			k = int(e[3])
			if k >= w.size():
				continue
		else:
			var ap2: Vector3 = b.pos + (e[2] as Vector3)
			w.step(i, dt, Vector2(ap2.x, ap2.z), b.vel, b.yaw, maxf(b.vel.length() * 1.4, 1.6), b.fresh)
		var ap := Vector3(w.at[k].x, 0.0, w.at[k].y)
		ap.y = _gy(ap.x, ap.z, b.pos.y)
		var clip := _going(cr, w.vel[k].length(), state)
		cr.advance(b.plays[i], clip, dt, w.travelled[k], 0.35)
		# four legs stand on the slope they are on
		if cr.add(Transform3D(Basis(Vector3.UP, w.face[k]) * Basis(Vector3.RIGHT, _climb(ap, w.face[k])), ap), b.plays[i], (i + b.rigs.size()) % 2):
			n += 1
	b.fresh = false
	return n


static func _gait_of(v: float) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _gait_of_q120(v)
	ValleyLife.QE("road_life_view._gait_of", _qt)
	return _qr


static func _gait_of_q120(v: float) -> String:
	return "canter" if v > 4.6 else ("trot" if v > 1.9 else ("walk" if v > 0.08 else "halt"))


## How a beast is pitched by the ground under it, facing `yaw`.
func _climb(at: Vector3, yaw: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _climb_q120(at, yaw)
	ValleyLife.QE("road_life_view._climb", _qt)
	return _qr


func _climb_q120(at: Vector3, yaw: float) -> float:
	var ahead := Vector3(sin(yaw), 0.0, cos(yaw)) * 0.6
	return clampf(-atan2(_gy(at.x + ahead.x, at.z + ahead.z, at.y) - _gy(at.x - ahead.x, at.z - ahead.z, at.y), 1.2), -0.35, 0.35)


## The gait a beast goes at this pace, as far as its kind has one.
static func _going(cr: CreatureCrowd, v: float, state: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _going_q120(cr, v, state)
	ValleyLife.QE("road_life_view._going", _qt)
	return _qr


static func _going_q120(cr: CreatureCrowd, v: float, state: String) -> String:
	var g := _gait_of(v)
	if g != "halt":
		return g if cr.has_clip(g) else "walk"
	return "graze" if cr.has_clip("graze") and state != "halt" else "stand"

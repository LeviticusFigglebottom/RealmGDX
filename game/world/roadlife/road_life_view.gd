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
	var zzt := Time.get_ticks_usec()
	name = "RoadLifeView"
	zzt = LoadTrace.zz(zzt, "road_life_view.gd setup:52")
	_rigs = rigs
	zzt = LoadTrace.zz(zzt, "road_life_view.gd setup:53")
	_v = (RoadLifeMix.doc().get("view", {}) as Dictionary)
	zzt = LoadTrace.zz(zzt, "road_life_view.gd setup:54")
	world_seed = int(opts.get("world_seed", 1))
	zzt = LoadTrace.zz(zzt, "road_life_view.gd setup:55")
	culture = StringName(String(opts.get("culture", "hearthfolk")))
	zzt = LoadTrace.zz(zzt, "road_life_view.gd setup:56")
	_mat = opts.get("npc_mat", null) as Material
	zzt = LoadTrace.zz(zzt, "road_life_view.gd setup:57")
	_glow = opts.get("npc_glow", null) as Material
	zzt = LoadTrace.zz(zzt, "road_life_view.gd setup:58")
	ground = opts.get("ground", Callable()) as Callable
	zzt = LoadTrace.zz(zzt, "road_life_view.gd setup:59")
	_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	zzt = LoadTrace.zz(zzt, "road_life_view.gd setup:60")
	_root = Node3D.new()
	zzt = LoadTrace.zz(zzt, "road_life_view.gd setup:61")
	_root.name = "RoadLifePeople"
	zzt = LoadTrace.zz(zzt, "road_life_view.gd setup:62")
	add_child(_root)


## Whether `p` is where the player would see a body appear or vanish (close, and inside the view cone).
static func in_sight(v: Dictionary, eye: Vector3, fwd: Vector3, p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var to := Vector2(p.x - eye.x, p.z - eye.z)
	zzt = LoadTrace.zz(zzt, "road_life_view.gd in_sight:68")
	var dist := to.length()
	zzt = LoadTrace.zz(zzt, "road_life_view.gd in_sight:69")
	if dist > float(v.get("hide_m", 95.0)):
		return false
	zzt = LoadTrace.zz(zzt, "road_life_view.gd in_sight:71")
	var f2 := Vector2(fwd.x, fwd.z)
	zzt = LoadTrace.zz(zzt, "road_life_view.gd in_sight:72")
	if dist < 0.5 or f2.length() < 0.01:
		return true
	zzt = LoadTrace.zz(zzt, "road_life_view.gd in_sight:74")
	return rad_to_deg(acos(clampf(to.normalized().dot(f2.normalized()), -1.0, 1.0))) <= float(v.get("view_cone_deg", 75.0))


## Which parties get bodies this frame, by distance, under the caps: [sid, ...]. Pure (tests call it).
static func choose(v: Dictionary, parties: Array, eye: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var near: Array = []
	zzt = LoadTrace.zz(zzt, "road_life_view.gd choose:80")
	for p_v: Variant in parties:
		var p: Dictionary = p_v
		var d := Vector2((p["pos"] as Vector3).x - eye.x, (p["pos"] as Vector3).z - eye.z).length()
		if d <= float(v.get("drop_ring_m", 190.0)):
			near.append([d, p])
	zzt = LoadTrace.zz(zzt, "road_life_view.gd choose:85")
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and String(a[1]["sid"]) < String(b[1]["sid"])))
	zzt = LoadTrace.zz(zzt, "road_life_view.gd choose:86")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "road_life_view.gd choose:87")
	var people := 0
	zzt = LoadTrace.zz(zzt, "road_life_view.gd choose:88")
	var animals := 0
	zzt = LoadTrace.zz(zzt, "road_life_view.gd choose:89")
	var riders := 0
	zzt = LoadTrace.zz(zzt, "road_life_view.gd choose:90")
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
	zzt = LoadTrace.zz(zzt, "road_life_view.gd choose:103")
	return out


## One frame: `parties` carry pos (Vector3, where the head of the party stands), yaw, state, and the RoadParties
## fields. `eye`/`fwd`: where the player is and looks.
func update(dt: float, parties: Array, eye: Vector3, fwd: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var by_sid: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:110")
	for p_v: Variant in parties:
		by_sid[String((p_v as Dictionary)["sid"])] = p_v
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:112")
	var want := choose(_v, parties, eye)
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:113")
	var want_set: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:114")
	for sid: String in want:
		want_set[sid] = true
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:116")
	var c := {"drawn_parties": 0, "people": 0, "animals": 0, "riders": 0, "ghosts": 0, "deferred": 0, "built": int(counts["built"])}
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:117")
	var build_ring := float(_v.get("build_ring_m", 150.0))
	# New bodies.
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:119")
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
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:139")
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
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:153")
	_known = {}
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:154")
	for sid: String in by_sid.keys():
		_known[sid] = true
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:156")
	for o: String in _crowds:
		(_crowds[o] as CreatureCrowd).begin()
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:158")
	var shadows := 0
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:159")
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
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:173")
	for o: String in _crowds:
		(_crowds[o] as CreatureCrowd).finish()
	zzt = LoadTrace.zz(zzt, "road_life_view.gd update:175")
	counts = c


func body_count() -> int:
	var zzt := Time.get_ticks_usec()
	return _bodies.size()


func has_body(sid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return _bodies.has(sid) and (_bodies[sid] as Body).rigs.size() > 0


func body_pos(sid: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return (_bodies[sid] as Body).pos if _bodies.has(sid) else Vector3.INF


func teardown() -> void:
	var zzt := Time.get_ticks_usec()
	for sid: String in _bodies.keys():
		_free(_bodies[sid])
	zzt = LoadTrace.zz(zzt, "road_life_view.gd teardown:193")
	_bodies.clear()
	zzt = LoadTrace.zz(zzt, "road_life_view.gd teardown:194")
	for c in get_children():
		remove_child(c)
		c.free()
	zzt = LoadTrace.zz(zzt, "road_life_view.gd teardown:197")
	_crowds.clear()
	zzt = LoadTrace.zz(zzt, "road_life_view.gd teardown:198")
	_rigs = null


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	teardown()


func _free(b: Body) -> void:
	var zzt := Time.get_ticks_usec()
	for i in b.rigs.size():
		if is_instance_valid(b.rigs[i]):
			b.rigs[i].queue_free()
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _free:209")
	if _rigs != null:
		for i in int(b.party.get("people", 1)):
			_rigs.forget(_rig_id(b, i))
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _free:212")
	b.rigs.clear()
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _free:213")
	b.anims.clear()
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _free:214")
	b.looks.clear()


func _rig_id(b: Body, i: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "life:%s:%d" % [b.sid, i]


func _look_person(b: Body, i: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var pid := absi(int(b.party.get("id", 0))) * 8 + i
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _look_person:223")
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
	var zzt := Time.get_ticks_usec()
	if _rigs == null:
		return
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _ensure_people:237")
	var n := int(b.party.get("people", 1))
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _ensure_people:238")
	if _mat == null:
		_mat = RigBake.material()
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _ensure_people:240")
	for i in range(b.rigs.size(), n):
		_rigs.request(_rig_id(b, i), _look_person(b, i), {culture = culture, wealth = &"common", variety = 1.0, gore = "off"})
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _ensure_people:242")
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
	var zzt := Time.get_ticks_usec()
	return float(ground.call(x, z)) if ground.is_valid() else fallback


## How far a party may go over its own pace to come back to where the model has it: on foot, and on horseback.
const HASTE_FOOT := 1.35
const HASTE_HORSE := 1.2
const SEAT_M := 28.0 / 16.0        # the saddle over the ground (data/creatures/horse.json, point "seat")
const SEAT_Z := -0.03
const STAND_POSE_M := 0.35         # somebody nearer their stand than this takes up what they do there


func _place(b: Body, dt: float, eye: Vector3, shadow: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var p := b.party
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:281")
	var target: Vector3 = p["pos"]
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:282")
	var state := String(p.get("state", "moving"))
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:283")
	var rides := bool(p.get("rides", false))
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:284")
	var speed := float(p.get("speed_mps", 1.2))
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:285")
	if state == "flee":
		speed = maxf(speed, float((RoadLifeMix.doc().get("talk", {}) as Dictionary).get("flee_speed_mps", 2.6)))
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:287")
	var most := maxf(speed * (HASTE_HORSE if rides else HASTE_FOOT), 1.5)
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:288")
	b.t += dt
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:289")
	var here := Vector2(b.pos.x, b.pos.z)
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:290")
	var to := Vector2(target.x, target.z) - here
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:291")
	var going := state in ["moving", "flee"]
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:292")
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
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:307")
	here += b.vel * dt
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:308")
	b.pos = Vector3(here.x, _gy(here.x, here.y, b.pos.y), here.y)
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:309")
	if not b.ghost and dt > 0.0:
		b.yaw = PathWalk.turn(b.yaw, atan2(b.vel.x, b.vel.y) if b.vel.length() > 0.3 else float(p.get("yaw", b.yaw)), dt, 3.0)
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:311")
	var fwd := Vector3(sin(b.yaw), 0.0, cos(b.yaw))
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:312")
	var right := Vector3(fwd.z, 0.0, -fwd.x)
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:313")
	var night := bool(p.get("night", false))
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:314")
	b.pose_acc += dt
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:315")
	var dist := Vector2(b.pos.x - eye.x, b.pos.z - eye.z).length()
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:316")
	var wait := ValleyResidents.pose_step(dist, b.vel.length() > 0.1)
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:317")
	var pdt := b.pose_acc
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:318")
	var whole := pdt >= wait
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:319")
	if whole:
		b.pose_acc = 0.0
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _place:321")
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
	var zzt := Time.get_ticks_usec()
	var k := species + "|" + outfit
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _crowd:393")
	if not _crowds.has(k):
		var cr := CreatureCrowd.make("Life_" + species + "_" + outfit, species, [outfit] if outfit != "" else [], 32, false)
		add_child(cr)
		_crowds[k] = cr
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _crowd:397")
	return _crowds[k]


func _draw_animals(b: Body, dt: float) -> int:
	var zzt := Time.get_ticks_usec()
	var p := b.party
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _draw_animals:402")
	var n := 0
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _draw_animals:403")
	var fwd := Vector3(sin(b.yaw), 0.0, cos(b.yaw))
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _draw_animals:404")
	var right := Vector3(fwd.z, 0.0, -fwd.x)
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _draw_animals:405")
	var state := String(p.get("state", "moving"))
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _draw_animals:406")
	var list: Array = []                     # [species, outfit, offset]
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _draw_animals:407")
	if bool(p.get("rides", false)):
		var mount: Array = (RoadLifeMix.doc().get("view", {}) as Dictionary).get("mount", []) as Array
		for i in b.rigs.size():
			if mount.size() == 2:
				list.append([String(mount[0]), String(mount[1]), Vector3.ZERO, i])        # under its rider
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _draw_animals:412")
	var species := String(p.get("species", ""))
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _draw_animals:413")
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
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _draw_animals:423")
	if bool(p.get("dog", false)):
		list.append(["dog", "", right * 1.2 + fwd * 0.6])
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _draw_animals:425")
	while b.plays.size() < list.size():
		b.plays.append(CreatureCrowd.Play.new())
		b.plays[-1].phase = fmod(float(b.plays.size()) * 0.37, 1.0)
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _draw_animals:428")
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
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _draw_animals:448")
	b.fresh = false
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _draw_animals:449")
	return n


static func _gait_of(v: float) -> String:
	var zzt := Time.get_ticks_usec()
	return "canter" if v > 4.6 else ("trot" if v > 1.9 else ("walk" if v > 0.08 else "halt"))


## How a beast is pitched by the ground under it, facing `yaw`.
func _climb(at: Vector3, yaw: float) -> float:
	var zzt := Time.get_ticks_usec()
	var ahead := Vector3(sin(yaw), 0.0, cos(yaw)) * 0.6
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _climb:459")
	return clampf(-atan2(_gy(at.x + ahead.x, at.z + ahead.z, at.y) - _gy(at.x - ahead.x, at.z - ahead.z, at.y), 1.2), -0.35, 0.35)


## The gait a beast goes at this pace, as far as its kind has one.
static func _going(cr: CreatureCrowd, v: float, state: String) -> String:
	var zzt := Time.get_ticks_usec()
	var g := _gait_of(v)
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _going:465")
	if g != "halt":
		return g if cr.has_clip(g) else "walk"
	zzt = LoadTrace.zz(zzt, "road_life_view.gd _going:467")
	return "graze" if cr.has_clip("graze") and state != "halt" else "stand"

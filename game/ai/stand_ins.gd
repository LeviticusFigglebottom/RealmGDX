class_name StandIns
extends Node3D
## People, beasts and props for a place that is not a resident's or the traffic's own (lane play-review): the ones a
## road encounter, a villain's haunt, a drill-master's post or a hire board needs to show. The same bodies as the rest
## of the town: CrowdRig people from the AI director's CrowdRigFactory (described on its worker, one built a frame),
## animals from CreatureCrowd, props from AiVoxelModels. Nothing here decides anything: whoever owns the node says who
## stands where. Draws only with a display; positions are world positions on the ground.
##
##   var si := StandIns.make(lv, "Name")
##   si.person("chief", {role = &"guard", gear_kit = &"outlaw"}, at, yaw, &"idle_look", &"spear")
##   si.beast("wolf", at, yaw, "stand")
##   si.prop("camp_tent", at, yaw)

const DRAW_M := 80.0            # further than this nobody is posed or shown
const POSE_FAR_M := 30.0        # beyond this a body is posed every third frame
const LOOK_M := 7.0             # within this a person turns the head to whoever comes
const TURN_DEG := 60.0

var host: Node = null
var _people: Dictionary = {}    # id -> {person, pos, yaw, kind, prop, rig, look, anim, t}
var _beasts: Dictionary = {}    # species -> {crowd, list: [{pos, yaw, clip, coat, scale, play}]}
var _style: RigStyle = null
var _tick := 0


static func shown() -> bool:
	return DisplayServer.get_name() != "headless"


## A new holder under the valley (or any host whose `ai_director.rigs` is the shared CrowdRigFactory).
static func make(p_host: Node, node_name: String) -> StandIns:
	var s := StandIns.new()
	s.name = node_name
	s.host = p_host
	s.top_level = true               # it is told places in the world: hung under a den that stands somewhere, its beasts were drawn twice as far out
	p_host.add_child(s)
	return s


## `person`: NpcAssembler.look_for's own fields (role, gear_kit, wealth, sex, age_band, person_seed). A missing seed is
## made from the id, a missing culture is the walked town's. `kind`: a ResidentPoses pose. `held`: an AiProps prop.
func person(id: String, who: Dictionary, at: Vector3, yaw: float, kind: StringName = &"idle_look", held: StringName = &"") -> void:
	if _people.has(id):
		drop_person(id)
	var p := who.duplicate()
	var sd := absi(hash("%s:%s" % [name, id])) % 1000003
	for d: Array in [["person_seed", sd], ["lineage_seed", sd % 9973 + 1], ["culture", _culture()], ["role", &"commoner"],
			["wealth", &"common"], ["age_band", &"adult"], ["sex", &"f" if (sd & 3) == 1 else &"m"]]:
		if not p.has(d[0]) and not p.has(StringName(String(d[0]))):
			p[StringName(String(d[0]))] = d[1]
	_people[id] = {"person": p, "pos": at, "yaw": yaw, "kind": kind, "held": held, "rig": null, "look": null, "anim": null, "t": float(sd % 97) * 0.21}


## They turn on the spot to `yaw`, in their own time.
func turn(id: String, yaw: float) -> void:
	if _people.has(id):
		_people[id]["yaw_to"] = yaw


## Somebody who is on the way: where they are now, which way they face and how fast they go. Whoever owns them moves them every
## frame and says 0 when they stand; the legs go by it.
func move_person(id: String, at: Vector3, yaw: float, mps: float) -> void:
	var w: Dictionary = _people.get(id, {})
	if w.is_empty():
		return
	w["pos"] = at
	w["yaw"] = yaw
	w["mps"] = mps
	var rig := rig_of(id)
	if rig != null:
		rig.global_position = at
		rig.rotation.y = yaw


## Whoever is moved goes sideways at so many metres a second (more than 0: to the left): people who dance look at one another, not where they go.
func step_aside(id: String, mps: float) -> void:
	if _people.has(id):
		_people[id]["side"] = mps


## They sit on what stands there, or get up again.
func seat(id: String, on := true) -> void:
	if _people.has(id):
		_people[id]["sit"] = &"sit" if on else &""


## Cloud WE: all of them are afraid of what is at `of` (FearActs: &"startled", &"flees"; &"" for no more); with `mps` they run from it, each his own way.
func frighten(what: StringName, of: Vector3, mps := 0.0) -> void:
	for id: String in _people:
		var w: Dictionary = _people[id]
		var from := ((w["pos"] as Vector3) - of) * Vector3(1.0, 0.0, 1.0)
		from = from.normalized() if from.length() > 0.1 else Vector3.BACK
		w["fear"] = what
		w["run"] = from.rotated(Vector3.UP, (float(absi(hash(id)) % 7) - 3.0) * 0.09) * mps
		w["yaw_to"] = atan2(from.x, from.z) if mps > 0.0 else atan2(-from.x, -from.z)


## Cloud WE: whoever keeps them says where they are this frame (StayingFright.at); {}: back at `home`, at what they did.
func lead(id: String, f: Dictionary, home: Vector3, yaw: float) -> void:
	var w: Dictionary = _people.get(id, {})
	if w.is_empty() or f.is_empty() and not w.has("led"):
		return
	w["pos"] = f.get("pos", home)
	w["yaw_to"] = float(f.get("yaw", yaw))
	w["shown"] = not bool(f.get("inside", false))
	if f.is_empty():
		w.erase("led")
		w.erase("fear")
		if w["rig"] != null and is_instance_valid(w["rig"]):
			(w["rig"] as CrowdRig).global_position = home
		return
	w["led"] = float(f["mps"])
	if StringName(f["fear"]) != &"":
		w["fear"] = f["fear"]
	else:
		w.erase("fear")


func drop_person(id: String) -> void:
	var w: Dictionary = _people.get(id, {})
	if w.is_empty():
		return
	var f := _factory()
	if f != null:
		f.forget(_rid(id))
	if w["rig"] != null and is_instance_valid(w["rig"]):
		(w["rig"] as Node).queue_free()
	_people.erase(id)


func has_person(id: String) -> bool:
	return _people.has(id)


## The drawn body of a person (null until the factory has built it).
func rig_of(id: String) -> CrowdRig:
	var r: Variant = (_people.get(id, {}) as Dictionary).get("rig")
	return r as CrowdRig if r != null and is_instance_valid(r) else null


## Shows or hides a person (the day's hours of a trade).
func set_person_shown(id: String, on: bool) -> void:
	if _people.has(id):
		_people[id]["shown"] = on


## An animal of a built species (CreatureLibrary) standing in one of its clips. Returns its record: the owner moves it by
## writing "pos" (it then walks or runs and turns the way it goes) and hides it with "shown". {} without a display.
func beast(species: String, at: Vector3, yaw: float, clip := "stand", coat := 0, scale_k := 1.0) -> Dictionary:
	if not shown() or not CreatureLibrary.has(species):
		return {}
	if not _beasts.has(species):
		var crowd := CreatureCrowd.make("Beasts_" + species, species, [], 8, true)
		add_child(crowd)
		_beasts[species] = {"crowd": crowd, "list": []}
	var play := CreatureCrowd.Play.new()
	play.phase = fposmod(at.x * 0.37 + at.z * 0.21, 1.0)
	var b := {"pos": at, "yaw": yaw, "clip": clip, "coat": coat, "scale": scale_k, "play": play, "at": at, "speed": 0.0, "shown": true}
	(_beasts[species]["list"] as Array).append(b)
	return b


## One voxel prop (or several merged into one draw: [[model, offset, yaw], ...]) with its shadow; `solid`: a walker goes
## round what stands of it (PropSolids: a tent's mouth is open). `scale_k`: drawn at this many times its size.
func prop(model: Variant, at: Vector3, yaw: float, solid := false, scale_k := 1.0) -> Node3D:
	if not shown():
		return null
	var parts: Array = []
	for r: Array in (model as Array if model is Array else [[model, Vector3.ZERO, 0.0]]):
		parts.append({"model": String(r[0]), "xf": Transform3D(Basis(Vector3.UP, float(r[2])), r[1] as Vector3)})
	var me := AiVoxelModels.mesh(String(parts[0]["model"])) if parts.size() == 1 and (parts[0]["xf"] as Transform3D).is_equal_approx(Transform3D.IDENTITY) else AiVoxelModels.merged(parts)
	if me == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "Prop_" + String(parts[0]["model"])
	mi.mesh = me
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)
	mi.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_k), at)
	if solid:
		var b := PropSolids.body(parts, scale_k)
		b.scale = Vector3.ONE / scale_k
		mi.add_child(b)
	return mi


## `at` on the walked ground, at the lowest corner of a footprint `half` metres each way, so no part of it floats.
static func low_ground(world: Object, at: Vector3, half := 0.0) -> Vector3:
	if not is_instance_valid(world) or not world.has_method(&"ground_y_at"):
		return at
	var y := float(world.call(&"ground_y_at", at.x, at.z))
	if half > 0.0:
		for o: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
			y = minf(y, float(world.call(&"ground_y_at", at.x + o.x * half, at.z + o.y * half)))
	return Vector3(at.x, y, at.z)


static func yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


func clear() -> void:
	for id: String in _people.keys():
		drop_person(id)
	for c: Node in get_children():
		c.queue_free()
	_beasts.clear()


func _exit_tree() -> void:
	var f := _factory()
	if f != null:
		for id: String in _people:
			f.forget(_rid(id))


func _rid(id: String) -> String:
	return "stand:%s:%s" % [name, id]


func _factory() -> CrowdRigFactory:
	if host == null or not is_instance_valid(host):
		return null
	var d: Variant = host.get(&"ai_director")
	if d == null or not is_instance_valid(d):
		return null
	return (d as Object).get(&"rigs") as CrowdRigFactory


func _culture() -> StringName:
	var wd: Variant = host.get(&"world") if host != null else null
	var c := String((wd as Object).get(&"culture_id")) if wd is Object and is_instance_valid(wd) and (wd as Object).get(&"culture_id") != null else ""
	return StringName(c) if c != "" else &"hearthfolk"


func _process(dt: float) -> void:
	if not shown():
		return
	_tick += 1
	var pa: Variant = host.get(&"player_actor") if host != null and is_instance_valid(host) else null
	var cam := get_viewport().get_camera_3d()
	var pp: Vector3 = (pa as Node3D).global_position if pa is Node3D and is_instance_valid(pa) else (cam.global_position if cam != null else global_position)
	for id: String in _people:
		_draw_person(id, _people[id], dt, pp)
	for sp: String in _beasts:
		var crowd: CreatureCrowd = _beasts[sp]["crowd"]
		crowd.begin()
		for b: Dictionary in _beasts[sp]["list"]:
			if not bool(b["shown"]) or (b["pos"] as Vector3).distance_to(pp) > DRAW_M * 1.5:
				continue
			var step := (b["pos"] as Vector3) - (b["at"] as Vector3)
			b["at"] = b["pos"]
			step.y = 0.0
			var metres := step.length() if step.length() < 2.0 else 0.0
			b["speed"] = lerpf(float(b["speed"]), metres / maxf(dt, 0.001), minf(1.0, dt * 10.0))
			var clip := String(b["clip"])
			if float(b["speed"]) > 0.25:
				clip = "run" if float(b["speed"]) > 2.6 else "walk"
				if metres > 0.0005:
					b["yaw"] = lerp_angle(float(b["yaw"]), atan2(step.x, step.z), minf(1.0, dt * 8.0))
			crowd.advance(b["play"], clip if crowd.has_clip(clip) else "stand", dt, metres)
			crowd.add(Transform3D(Basis(Vector3.UP, float(b["yaw"])).scaled(Vector3.ONE * float(b["scale"])), b["pos"]), b["play"], int(b["coat"]) % maxi(1, crowd.model.coats.size()))
		crowd.finish()


func _draw_person(id: String, w: Dictionary, dt: float, pp: Vector3) -> void:
	var run: Vector3 = w.get("run", Vector3.ZERO)
	if run != Vector3.ZERO:
		w["pos"] = low_ground(host.get(&"world") as Object, (w["pos"] as Vector3) + run * dt)
	var d := (w["pos"] as Vector3).distance_to(pp)
	if w["rig"] == null:
		if d <= DRAW_M:
			_build(id, w)
		return
	var rig := w["rig"] as CrowdRig
	rig.visible = d <= DRAW_M and bool(w.get("shown", true))
	if w.has("yaw_to") and absf(angle_difference(float(w["yaw"]), float(w["yaw_to"]))) > 0.01:
		w["yaw"] = lerp_angle(float(w["yaw"]), float(w["yaw_to"]), minf(1.0, dt * (3.0 if not w.has("fear") else 9.0)))
		rig.rotation.y = float(w["yaw"])
	var led := float(w.get("led", 0.0))
	if run != Vector3.ZERO or w.has("led"):
		rig.global_position = w["pos"]
	w["t"] = float(w["t"]) + dt
	w["owed"] = float(w.get("owed", 0.0)) + dt
	if not rig.visible or (d > POSE_FAR_M and _tick % 3 != 0):
		return
	var mps := float(w.get("mps", 0.0))
	var side := float(w.get("side", 0.0))
	(w["anim"] as RigAnimator).speed = maxf(maxf(absf(mps), absf(side)), run.length())
	(w["anim"] as RigAnimator).local_vel = Vector3(side, 0.0, mps) if run == Vector3.ZERO else Vector3(0.0, 0.0, run.length())
	(w["anim"] as RigAnimator).sit = w.get("sit", &"") if run == Vector3.ZERO else &""
	(w["anim"] as RigAnimator).heading = float(w["yaw"])
	(w["anim"] as RigAnimator).fear = w.get("fear", &"")
	if w.has("led") and run == Vector3.ZERO:            # cloud WE: on the run or walking back (lead)
		(w["anim"] as RigAnimator).speed = led
		(w["anim"] as RigAnimator).local_vel = Vector3(0.0, 0.0, led)
		(w["anim"] as RigAnimator).sit = &""
	var due := rig.pose_due(float(w["owed"]))
	w["owed"] = 0.0
	if due <= 0.0:
		return
	var pose: Dictionary = (w["anim"] as RigAnimator).evaluate(due)
	if w["look"] != null:
		pose = NpcAssembler.apply_posture(pose, w["look"], false, 7.0)
	if mps < 0.1 and run == Vector3.ZERO and not w.has("led"):
		ResidentPoses.apply(pose, w["kind"], float(w["t"]), rig.leg_drop_m)
	if d < LOOK_M and not w.has("fear"):             # whoever comes up is looked at, as far as a neck turns
		var to := wrapf(atan2(pp.x - (w["pos"] as Vector3).x, pp.z - (w["pos"] as Vector3).z) - float(w["yaw"]), -PI, PI)
		if absf(rad_to_deg(to)) < TURN_DEG * 1.6:
			w["head"] = lerpf(float(w.get("head", 0.0)), clampf(rad_to_deg(to), -TURN_DEG, TURN_DEG), minf(1.0, dt * 4.0))
			pose[&"head"] = Vector3((pose.get(&"head", Vector3.ZERO) as Vector3).x, deg_to_rad(float(w["head"])), 0.0)
	rig.set_pose(pose)


func _build(id: String, w: Dictionary) -> void:
	var f := _factory()
	if f == null:
		return
	var rid := _rid(id)
	if not f.is_requested(rid):
		f.request(rid, w["person"], {culture = w["person"][&"culture"] if (w["person"] as Dictionary).has(&"culture") else _culture(), wealth = &"common", variety = 1.0, gore = "off"})
	var got := f.take(rid, RigBake.material(), null)
	if got.is_empty() or got["rig"] == null:
		return
	var rig := got["rig"] as CrowdRig
	rig.name = "Stand_" + id.replace(":", "_").replace("|", "_")
	add_child(rig)
	rig.global_position = w["pos"]
	rig.rotation.y = float(w["yaw"])
	if w["held"] != &"":
		var p := AiProps.make_prop(w["held"])
		if p != null:
			rig.hold(&"weapon_r", p)
	if _style == null:
		_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	var anim := RigAnimator.new(_style).fit(rig)
	anim.on_floor = true
	anim.ready = false
	if w["kind"] == &"sit":                          # on a seat of a chair's height, which its owner sets under him
		anim.sit = &"sit"
	w["rig"] = rig
	w["look"] = got["look"]
	w["anim"] = anim

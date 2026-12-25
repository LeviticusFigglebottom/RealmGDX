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
	var _qt := ValleyLife.QB()
	var _qr: bool = shown_q27()
	ValleyLife.QE("stand_ins.shown", _qt)
	return _qr


static func shown_q27() -> bool:
	return DisplayServer.get_name() != "headless"


## A new holder under the valley (or any host whose `ai_director.rigs` is the shared CrowdRigFactory).
static func make(p_host: Node, node_name: String) -> StandIns:
	var _qt := ValleyLife.QB()
	var _qr: StandIns = make_q27(p_host, node_name)
	ValleyLife.QE("stand_ins.make", _qt)
	return _qr


static func make_q27(p_host: Node, node_name: String) -> StandIns:
	var s := StandIns.new()
	s.name = node_name
	s.host = p_host
	s.top_level = true               # it is told places in the world: hung under a den that stands somewhere, its beasts were drawn twice as far out
	p_host.add_child(s)
	return s


## `person`: NpcAssembler.look_for's own fields (role, gear_kit, wealth, sex, age_band, person_seed). A missing seed is
## made from the id, a missing culture is the walked town's. `kind`: a ResidentPoses pose. `held`: an AiProps prop.
func person(id: String, who: Dictionary, at: Vector3, yaw: float, kind: StringName = &"idle_look", held: StringName = &"") -> void:
	var _qt := ValleyLife.QB()
	person_q27(id, who, at, yaw, kind, held)
	ValleyLife.QE("stand_ins.person", _qt)


func person_q27(id: String, who: Dictionary, at: Vector3, yaw: float, kind: StringName = &"idle_look", held: StringName = &"") -> void:
	if _people.has(id):
		drop_person(id)
	var p := who.duplicate()
	var sd := absi(hash("%s:%s" % [name, id])) % 1000003
	for d: Array in [["person_seed", sd], ["lineage_seed", sd % 9973 + 1], ["culture", _culture()], ["role", &"commoner"],
			["wealth", &"common"], ["age_band", &"adult"], ["sex", &"f" if (sd & 3) == 1 else &"m"]]:
		if not p.has(d[0]) and not p.has(StringName(String(d[0]))):
			p[StringName(String(d[0]))] = d[1]
	_people[id] = {"person": p, "pos": at, "yaw": yaw, "kind": kind, "held": held, "rig": null, "look": null, "anim": null, "t": float(sd % 97) * 0.21}


func drop_person(id: String) -> void:
	var _qt := ValleyLife.QB()
	drop_person_q27(id)
	ValleyLife.QE("stand_ins.drop_person", _qt)


func drop_person_q27(id: String) -> void:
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
	var _qt := ValleyLife.QB()
	var _qr: bool = has_person_q27(id)
	ValleyLife.QE("stand_ins.has_person", _qt)
	return _qr


func has_person_q27(id: String) -> bool:
	return _people.has(id)


## The drawn body of a person (null until the factory has built it).
func rig_of(id: String) -> CrowdRig:
	var _qt := ValleyLife.QB()
	var _qr: CrowdRig = rig_of_q27(id)
	ValleyLife.QE("stand_ins.rig_of", _qt)
	return _qr


func rig_of_q27(id: String) -> CrowdRig:
	var r: Variant = (_people.get(id, {}) as Dictionary).get("rig")
	return r as CrowdRig if r != null and is_instance_valid(r) else null


## Shows or hides a person (the day's hours of a trade).
func set_person_shown(id: String, on: bool) -> void:
	var _qt := ValleyLife.QB()
	set_person_shown_q27(id, on)
	ValleyLife.QE("stand_ins.set_person_shown", _qt)


func set_person_shown_q27(id: String, on: bool) -> void:
	if _people.has(id):
		_people[id]["shown"] = on


## An animal of a built species (CreatureLibrary) standing in one of its clips. Returns its record: the owner moves it by
## writing "pos" (it then walks or runs and turns the way it goes) and hides it with "shown". {} without a display.
func beast(species: String, at: Vector3, yaw: float, clip := "stand", coat := 0, scale_k := 1.0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = beast_q27(species, at, yaw, clip, coat, scale_k)
	ValleyLife.QE("stand_ins.beast", _qt)
	return _qr


func beast_q27(species: String, at: Vector3, yaw: float, clip := "stand", coat := 0, scale_k := 1.0) -> Dictionary:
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
	var _qt := ValleyLife.QB()
	var _qr: Node3D = prop_q27(model, at, yaw, solid, scale_k)
	ValleyLife.QE("stand_ins.prop", _qt)
	return _qr


func prop_q27(model: Variant, at: Vector3, yaw: float, solid := false, scale_k := 1.0) -> Node3D:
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
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = low_ground_q27(world, at, half)
	ValleyLife.QE("stand_ins.low_ground", _qt)
	return _qr


static func low_ground_q27(world: Object, at: Vector3, half := 0.0) -> Vector3:
	if not is_instance_valid(world) or not world.has_method(&"ground_y_at"):
		return at
	var y := float(world.call(&"ground_y_at", at.x, at.z))
	if half > 0.0:
		for o: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
			y = minf(y, float(world.call(&"ground_y_at", at.x + o.x * half, at.z + o.y * half)))
	return Vector3(at.x, y, at.z)


static func yaw_to(from: Vector3, to: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = yaw_to_q27(from, to)
	ValleyLife.QE("stand_ins.yaw_to", _qt)
	return _qr


static func yaw_to_q27(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


func clear() -> void:
	var _qt := ValleyLife.QB()
	clear_q27()
	ValleyLife.QE("stand_ins.clear", _qt)


func clear_q27() -> void:
	for id: String in _people.keys():
		drop_person(id)
	for c: Node in get_children():
		c.queue_free()
	_beasts.clear()


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q27()
	ValleyLife.QE("stand_ins._exit_tree", _qt)


func _exit_tree_q27() -> void:
	var f := _factory()
	if f != null:
		for id: String in _people:
			f.forget(_rid(id))


func _rid(id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _rid_q27(id)
	ValleyLife.QE("stand_ins._rid", _qt)
	return _qr


func _rid_q27(id: String) -> String:
	return "stand:%s:%s" % [name, id]


func _factory() -> CrowdRigFactory:
	var _qt := ValleyLife.QB()
	var _qr: CrowdRigFactory = _factory_q27()
	ValleyLife.QE("stand_ins._factory", _qt)
	return _qr


func _factory_q27() -> CrowdRigFactory:
	if host == null or not is_instance_valid(host):
		return null
	var d: Variant = host.get(&"ai_director")
	if d == null or not is_instance_valid(d):
		return null
	return (d as Object).get(&"rigs") as CrowdRigFactory


func _culture() -> StringName:
	var _qt := ValleyLife.QB()
	var _qr: StringName = _culture_q27()
	ValleyLife.QE("stand_ins._culture", _qt)
	return _qr


func _culture_q27() -> StringName:
	var wd: Variant = host.get(&"world") if host != null else null
	var c := String((wd as Object).get(&"culture_id")) if wd is Object and is_instance_valid(wd) and (wd as Object).get(&"culture_id") != null else ""
	return StringName(c) if c != "" else &"hearthfolk"


func _process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q27(dt)
	ValleyLife.QE("stand_ins._process", _qt)


func _process_q27(dt: float) -> void:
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
	var _qt := ValleyLife.QB()
	_draw_person_q27(id, w, dt, pp)
	ValleyLife.QE("stand_ins._draw_person", _qt)


func _draw_person_q27(id: String, w: Dictionary, dt: float, pp: Vector3) -> void:
	var d := (w["pos"] as Vector3).distance_to(pp)
	if w["rig"] == null:
		if d <= DRAW_M:
			_build(id, w)
		return
	var rig := w["rig"] as CrowdRig
	rig.visible = d <= DRAW_M and bool(w.get("shown", true))
	w["t"] = float(w["t"]) + dt
	w["owed"] = float(w.get("owed", 0.0)) + dt
	if not rig.visible or (d > POSE_FAR_M and _tick % 3 != 0):
		return
	var pose: Dictionary = (w["anim"] as RigAnimator).evaluate(float(w["owed"]))
	w["owed"] = 0.0
	if w["look"] != null:
		pose = NpcAssembler.apply_posture(pose, w["look"], false, 7.0)
	ResidentPoses.apply(pose, w["kind"], float(w["t"]), rig.leg_drop_m)
	if d < LOOK_M:                                   # whoever comes up is looked at, as far as a neck turns
		var to := wrapf(atan2(pp.x - (w["pos"] as Vector3).x, pp.z - (w["pos"] as Vector3).z) - float(w["yaw"]), -PI, PI)
		if absf(rad_to_deg(to)) < TURN_DEG * 1.6:
			w["head"] = lerpf(float(w.get("head", 0.0)), clampf(rad_to_deg(to), -TURN_DEG, TURN_DEG), minf(1.0, dt * 4.0))
			pose[&"head"] = Vector3((pose.get(&"head", Vector3.ZERO) as Vector3).x, deg_to_rad(float(w["head"])), 0.0)
	rig.set_pose(pose)


func _build(id: String, w: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_build_q27(id, w)
	ValleyLife.QE("stand_ins._build", _qt)


func _build_q27(id: String, w: Dictionary) -> void:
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
	w["rig"] = rig
	w["look"] = got["look"]
	w["anim"] = anim

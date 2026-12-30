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
##   si.send("chief", way, yaw, &"sack", &"sack")              # he walks there and takes that up

const Sleeper := preload("res://ai/sleeper.gd")
const DRAW_M := 80.0            # further than this nobody is posed or shown
const POSE_FAR_M := 30.0        # beyond this a body is posed every third frame
const LOOK_M := 7.0             # within this a person turns the head to whoever comes
const TURN_DEG := 60.0
const WALK_MPS := 1.15
const ON_THE_GROUND: Array[StringName] = [&"sit_ground"]
const LIES: StringName = &"asleep"
const LOADED: Array[StringName] = [&"sack", &"carry", &"lantern", &"staff"]    # poses that go on while he walks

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


## What somebody is at (a ResidentPoses pose); &"" while he walks.
func task_of(id: String) -> StringName:
	return &"" if on_way(id) or not _people.has(id) else _people[id]["kind"]


func has_person(id: String) -> bool:
	return _people.has(id)


## Sends somebody along a way over the ground (world points with their heights, the first where he stands). He walks as the town's
## people do (PathWalk); at its end he takes up `kind` with `held` in his hand, facing `yaw`. With or without a display.
## `brings` is what he has in his hand on the way.
func send(id: String, way: PackedVector3Array, yaw: float, kind: StringName, held: StringName, brings := &"", pace := WALK_MPS) -> void:
	if not _people.has(id) or way.size() < 2:
		return
	var flat := PackedVector2Array()
	var cum := PackedFloat32Array()
	for i in way.size():
		flat.append(Vector2(way[i].x, way[i].z))
		cum.append(0.0 if i == 0 else cum[i - 1] + flat[i].distance_to(flat[i - 1]))
	var walk := PathWalk.new()
	walk.start(flat.slice(1), flat[0])
	_hand(_people[id], brings)
	(_people[id] as Dictionary).erase("yaw_to")             # the way turns him now
	_people[id]["route"] = {"walk": walk, "way": way, "cum": cum, "yaw": yaw, "kind": kind, "held": held, "pace": pace}


func on_way(id: String) -> bool:
	return (_people.get(id, {}) as Dictionary).has("route")


## Where somebody is now (INF: nobody of that name).
func pos_of(id: String) -> Vector3:
	return _people[id]["pos"] if _people.has(id) else Vector3.INF


func _walk_on(w: Dictionary, dt: float) -> void:
	var r: Dictionary = w["route"]
	var walk: PathWalk = r["walk"]
	var going := walk.step(dt, float(r["pace"]))
	var cum: PackedFloat32Array = r["cum"]
	var way: PackedVector3Array = r["way"]
	var i := clampi(cum.bsearch(walk.s), 1, cum.size() - 1)
	var y := lerpf(way[i - 1].y, way[i].y, clampf(inverse_lerp(cum[i - 1], cum[i], walk.s), 0.0, 1.0) if cum[i] > cum[i - 1] else 1.0)
	w["pos"] = Vector3(walk.pos.x, PathWalk.climb((w["pos"] as Vector3).y, y, walk.speed, dt), walk.pos.y)
	w["speed"] = walk.speed
	if going:
		if walk.dir != Vector2.ZERO:
			w["yaw"] = PathWalk.turn(float(w["yaw"]), atan2(walk.dir.x, walk.dir.y), dt)
		return
	w["pos"] = way[way.size() - 1]
	w["speed"] = 0.0
	w["yaw"] = PathWalk.turn(float(w["yaw"]), float(r["yaw"]), dt, 3.0)
	if absf(angle_difference(float(w["yaw"]), float(r["yaw"]))) > 0.03:
		return
	w["kind"] = r["kind"]
	_hand(w, r["held"])
	w.erase("route")


func person_of(id: String) -> Dictionary:
	return _people[id]["person"] if _people.has(id) else {}


func yaw_of(id: String) -> float:
	return float(_people[id]["yaw"]) if _people.has(id) else 0.0


## On his feet, so that he can turn to somebody.
func stands(id: String) -> bool:
	return _people.has(id) and not StringName(_people[id]["kind"]) in ON_THE_GROUND


## He stops where he is (spoken to), and goes on.
func stand_still(id: String, on: bool) -> void:
	if _people.has(id):
		_people[id]["still"] = on
		if on and on_way(id):
			_people[id]["speed"] = 0.0


## He looks that way (NAN: at whoever comes near, as always).
func look(id: String, yaw: float) -> void:
	if _people.has(id):
		_people[id]["look_yaw"] = yaw


## The same place, other work.
func set_task(id: String, kind: StringName, held: StringName) -> void:
	if _people.has(id) and not on_way(id):
		_people[id]["kind"] = kind
		_hand(_people[id], held)


func _hand(w: Dictionary, held: StringName) -> void:
	if w["held"] != held:
		w["held"] = held
		if w["rig"] != null:
			_give(w["rig"], held)


func _give(rig: CrowdRig, held: StringName) -> void:
	rig.hold(&"weapon_r", AiProps.make_prop(held) if held != &"" else null)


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
	for id: String in _people:
		if (_people[id] as Dictionary).has("route") and not bool((_people[id] as Dictionary).get("still", false)):
			_walk_on(_people[id], dt)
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
	var d := (w["pos"] as Vector3).distance_to(pp)
	if w["rig"] == null:
		if d <= DRAW_M:
			_build(id, w)
		return
	var rig := w["rig"] as CrowdRig
	rig.visible = d <= DRAW_M and bool(w.get("shown", true))
	if w.has("yaw_to") and absf(angle_difference(float(w["yaw"]), float(w["yaw_to"]))) > 0.01:
		w["yaw"] = lerp_angle(float(w["yaw"]), float(w["yaw_to"]), minf(1.0, dt * 3.0))
		rig.rotation.y = float(w["yaw"])
	w["t"] = float(w["t"]) + dt
	w["owed"] = float(w.get("owed", 0.0)) + dt
	if not rig.visible or (d > POSE_FAR_M and _tick % 3 != 0):
		return
	if w["kind"] == LIES and not w.has("route"):
		Sleeper.lay(w, rig)
		return
	if w.has("bed"):
		Sleeper.up(w, rig)
	(w["anim"] as RigAnimator).heading = float(w["yaw"])
	if w.has("speed"):
		var an := w["anim"] as RigAnimator
		rig.global_position = w["pos"]
		rig.rotation.y = float(w["yaw"])
		an.speed = float(w["speed"])
		an.local_vel = Vector3(0, 0, an.speed)
	var walks := w.has("route") and not bool(w.get("still", false))
	var kind: StringName = w["kind"]
	if walks:
		kind = &"carry" if w["held"] == &"basket" else (w["held"] if w["held"] in LOADED else &"")
	var sits := kind in ON_THE_GROUND
	(w["anim"] as RigAnimator).sit = kind if sits else &""
	var due := rig.pose_due(float(w["owed"]))
	w["owed"] = 0.0
	if due <= 0.0:
		return
	var pose: Dictionary = (w["anim"] as RigAnimator).evaluate(due)
	if w["look"] != null:
		pose = NpcAssembler.apply_posture(pose, w["look"], sits, 7.0)
	if sits and (w["person"] as Dictionary).get("calling", "") == "bather":
		kind = &"soak"
	ResidentPoses.apply(pose, kind, 0.0 if kind == &"staff" and not walks else float(w["t"]), rig.leg_drop_m)      # (who stands does not swing it)
	if d < LOOK_M and not walks:                                 # whoever comes up is looked at, as far as a neck turns
		var at_yaw := float(w.get("look_yaw", NAN))
		var to := wrapf((atan2(pp.x - (w["pos"] as Vector3).x, pp.z - (w["pos"] as Vector3).z) if is_nan(at_yaw) else at_yaw) - float(w["yaw"]), -PI, PI)
		if absf(rad_to_deg(to)) < TURN_DEG * 1.6:
			w["head"] = lerpf(float(w.get("head", 0.0)), clampf(rad_to_deg(to), -TURN_DEG, TURN_DEG), minf(1.0, dt * 4.0))
			pose[&"head"] = Vector3((pose.get(&"head", Vector3.ZERO) as Vector3).x, deg_to_rad(float(w["head"])), 0.0)
	rig.set_pose(pose)
	if w["held"] == &"staff":
		AiProps.foot_down(rig.held(&"weapon_r"), rig.global_position.y, walks)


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
	var black := float(((FigureGarb.doc()["callings"] as Dictionary).get(String((w["person"] as Dictionary).get("calling", "")), {}) as Dictionary).get("soot", 0.0))
	if black > 0.0:
		rig.set_marks(Vector4(black, 0.0, 0.0, 0.0))        # black to the elbows
	if w["held"] != &"":
		_give(rig, w["held"])
	if _style == null:
		_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	var anim := RigAnimator.new(_style).fit(rig)
	anim.on_floor = true
	anim.ready = false
	w["rig"] = rig
	w["look"] = got["look"]
	w["anim"] = anim

class_name PoiPeopleView
extends Node3D
## Draws the people of the region's places of interest (PoiHooks: a place whose hook is a person) near the viewers:
## each stands on their place's hook anchor, facing the way in, as one of the AI director's CrowdRigs posed idle by a
## RigAnimator (the road travellers' and the settlements' way). Who they are is the place's story record (role,
## culture); where, its anchor: the same for every player and machine. Viewers are every player slot's position; at
## most `people_max` (data/themes/fantasy/lands/pois/_hooks.json) drawn, the nearest within `person_draw_m`, kept to
## `person_drop_m`. With visuals off it keeps only the list of who would be drawn (`drawn`, for tests).

var world: Object = null
var design: Object = null
var visuals := true
var world_seed := 1
var _rigs: CrowdRigFactory = null
var _mat: Material = null
var _glow: Material = null
var _style: RigStyle = null
var _people := {}                          # place id -> {rig, anim, look}
var _sites: Array = []                     # the places with a person
var fright := StayingFright.new()          # cloud WE: who of them runs from a beast of the wild (it wants the valley: AiDirector)
var drawn: Array = []                      # [[place id, distance]] this frame


func setup(p_world: Object, p_design: Object, opts: Dictionary = {}) -> void:
	name = "PoiPeople"
	world = p_world
	design = p_design
	visuals = bool(opts.get("visuals", true))
	world_seed = int(opts.get("world_seed", 1))
	_rigs = opts.get("rigs", null) as CrowdRigFactory
	_mat = opts.get("npc_mat", null) as Material
	_glow = opts.get("npc_glow", null) as Material
	_sites = []
	if design != null:
		for st: Dictionary in design.get(&"sites"):
			var poi: Dictionary = st.get("poi", {})
			if String(poi.get("hook", "")) == "person" and poi.has("hook_pos"):
				_sites.append(st)
	if visuals:
		_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle


func person_count() -> int:
	return _sites.size()


func tick(dt: float, viewers: Array) -> void:
	var h := PoiHooks.data()
	var draw_m := float(h.get("person_draw_m", 110.0))
	var drop_m := float(h.get("person_drop_m", 130.0))
	var near: Array = []
	for st: Dictionary in _sites:
		var hp: Vector2 = st["poi"]["hook_pos"]
		var d := INF
		for v: Variant in viewers:
			var vp := v as Vector3
			d = minf(d, Vector2(vp.x, vp.z).distance_to(hp))
		var held := _people.has(String(st["id"]))
		if d <= (drop_m if held else draw_m):
			near.append([st, d])
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) < float(b[1]) or (float(a[1]) == float(b[1]) and String(a[0]["id"]) < String(b[0]["id"])))
	near = near.slice(0, int(h.get("people_max", 6)))
	drawn = []
	var keep := {}
	for e: Array in near:
		drawn.append([String(e[0]["id"]), float(e[1])])
		keep[String(e[0]["id"])] = e[0]
	_mind(dt, keep)
	if not visuals:
		return
	for k: String in _people.keys():
		if not keep.has(k):
			var rec: Dictionary = _people[k]
			if rec.get("rig") != null and is_instance_valid(rec["rig"]):
				(rec["rig"] as Node).queue_free()
			_people.erase(k)
			if _rigs != null:
				_rigs.forget("poi:" + k)
	if _rigs == null:
		return
	for k2: String in keep:
		var st2: Dictionary = keep[k2]
		if not _people.has(k2):
			_people[k2] = {"rig": null}
		var rec2: Dictionary = _people[k2]
		if rec2["rig"] == null:
			var poi: Dictionary = st2["poi"]
			_rigs.request("poi:" + k2, _look(st2), {culture = StringName(String(poi["culture"])), wealth = &"common", variety = 1.0, gore = "off"})
			if _mat == null:
				_mat = RigBake.material()
			var got := _rigs.take("poi:" + k2, _mat, _glow)
			if got.is_empty() or got.get("rig") == null:
				continue
			var rig := got["rig"] as CrowdRig
			rig.name = "PoiPerson_" + k2
			add_child(rig)
			rig.set_casts_shadow(false)
			rec2["rig"] = rig
			rec2["anim"] = RigAnimator.new(_style)
			rec2["look"] = got["look"]
		var r: CrowdRig = rec2["rig"]
		var hp2: Vector2 = st2["poi"]["hook_pos"]
		var fr := fright.at(k2, 0)
		r.position = fr["pos"] if not fr.is_empty() else Vector3(hp2.x, _ground(hp2.x, hp2.y, float(st2["poi"].get("hook_y", 0.0))), hp2.y)
		r.rotation.y = _faces(st2) if fr.is_empty() else lerp_angle(r.rotation.y, float(fr["yaw"]), minf(1.0, dt * 9.0))
		r.visible = not bool(fr.get("inside", false))
		var anim: RigAnimator = rec2["anim"]
		anim.fear = StringName(fr.get("fear", &""))
		anim.speed = float(fr.get("mps", 0.0))
		anim.local_vel = Vector3(0.0, 0.0, anim.speed)
		anim.on_floor = true
		var pose := anim.evaluate(dt)
		if rec2.get("look") is NpcLook:
			pose = NpcAssembler.apply_posture(pose, rec2["look"] as NpcLook, false, 7.0)
		r.set_pose(pose)


static func _faces(st: Dictionary) -> float:
	var f := RegionSites.SitePlan.turn(int(st["poi"].get("hook_facing", 0)), Vector2(0.0, 1.0))
	return atan2(f.x, f.y)


func _mind(dt: float, keep: Dictionary) -> void:
	if fright.lv == null:
		return
	fright.tick(dt)
	for id: String in _minded.keys():
		if not keep.has(id):
			_minded.erase(id)
			fright.drop(id)
	for id: String in keep:
		if not _minded.has(id):
			var poi: Dictionary = keep[id]["poi"]
			var hp: Vector2 = poi["hook_pos"]
			_minded[id] = [{"pos": Vector3(hp.x, _ground(hp.x, hp.y, float(poi.get("hook_y", 0.0))), hp.y), "yaw": _faces(keep[id]), "role": String(poi.get("hook_detail", "commoner"))}]
		fright.mind(id, _minded[id], fright.lv.has_method(&"_is_any_modal_open") and bool(fright.lv.call(&"_is_any_modal_open")))


var _minded: Dictionary = {}               # place id -> its person as StayingFright asks for them


func _ground(x: float, z: float, fallback: float) -> float:
	var reg: Variant = world.get(&"region") if world != null and is_instance_valid(world) else null
	if reg is Object and is_instance_valid(reg) and (reg as Object).has_method(&"ground_y"):
		return float((reg as Object).call(&"ground_y", x, z))
	return fallback


func _look(st: Dictionary) -> Dictionary:
	var poi: Dictionary = st["poi"]
	var pid := absi(String(st["id"]).hash()) % 1000003
	var role := String(poi.get("hook_detail", "commoner"))
	return {
		person_seed = world_seed * 7919 + pid,
		lineage_seed = pid + 7,
		culture = StringName(String(poi["culture"])),
		role = StringName(role),
		wealth = &"poor" if role in ["hermit", "outlaw", "survivor", "squatter"] else &"common",
		sex = &"m" if RealmRng.draw_chance(world_seed, pid, RealmRng.STREAM_GEN_NAME, 5, 0, 0.5) else &"f",
		age_band = &"elder" if role == "hermit" else &"adult",
	}


func teardown() -> void:
	for rec: Dictionary in _people.values():
		if rec.get("rig") != null and is_instance_valid(rec["rig"]):
			(rec["rig"] as Node).queue_free()
	_people.clear()
	_rigs = null

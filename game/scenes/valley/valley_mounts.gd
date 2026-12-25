class_name ValleyMounts
extends Node3D
## Mounts in the Living Valley (lane prod-mount, docs/slice/prod-mount/README.md): Harrow's Stable on the south road
## at Belorgard's edge, Maud Harrow the stablemaster and her day, Bramble the bay mare (for sale, or earned through
## the orientation quest: docs/slice/prod-mount/QUEST_HOOKS.md), riding her (HorseBody), getting on and off safely,
## whistling her over, stabling her, the camera pulled back in the saddle, people stepping out of her way and saying
## so, and the horse saved with the journey (ValleyMountSave, TRVL).
##
## One node under LivingValley (`of()`), built from ValleyEconomyBinding.after_world_ready. Everything is keyed by
## player slot; the local slot's input arrives here first (a child gets _unhandled_input before its parent): interact
## mounts, dismounts or opens the stable's card; `call_horse` whistles. Fighting from the saddle needs a war saddle
## (lane N water, ValleySaddle); otherwise an attack, guard, dodge or shove asked for in the saddle does nothing but
## tell the player to dismount (guard, dodge and shove always).

signal mount_acquired(slot: int, horse_id: String, how: String)
signal mounted(slot: int, horse_id: String)
signal dismounted(slot: int, horse_id: String)
signal horse_stabled(slot: int, horse_id: String)
signal horse_called(slot: int, horse_id: String)
signal quest_offer_taken(slot: int, horse_id: String)
signal combat_refused(slot: int, op: StringName)

const NODE_NAME := "ValleyMounts"
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Field := preload("res://world/grammar/voxel_terrain_field.gd")
const PAVED: Array[int] = [Field.Mat.COBBLE, Field.Mat.COBBLE_Z, Field.Mat.FLAG, Field.Mat.KERB]
const STABLE_ANCHOR := "belorgard_stable"
const S := 1.0 / 16.0
const HungLanternT := preload("res://rendering/hung_lantern.gd")
const TICK_S := 0.2
const STABLE_REACH_M := 2.8
const STABLE_NEAR_M := 30.0
const TAKEN := "taken"               # cloud WE: how a horse came that is somebody else's

var host: Node = null
var world: ValleyWorld = null
var visuals := true
var terrain: HorseTerrain = null
## The stable: {pos, yaw, use, stall_l, stall_r, master, footprint, moved_m} (world), {} until placed.
var stable: Dictionary = {}
## slot -> {horse_id -> HorseBody}: every slot's view of the horses (a slot's own horse, or the one for sale).
var bodies: Dictionary = {}
## slot -> {horse_id -> "bought" | "earned"}
var owned: Dictionary = {}
## cloud WE: another's horse id -> her rail {pos, yaw, stand, use} (ValleyHorseDealings.build)
var rails: Dictionary = {}
var riding: Dictionary = {}          # slot -> horse_id while that slot's player is in the saddle
var quest_offer: Dictionary = {}     # slot -> text of the quest's earn choice
var master_pos := Vector3.ZERO
var master_entry: Dictionary = {}
var master_rig: Node3D = null
var make_way_pushes := 0
var remarks_said := 0
var last_remark := ""
var combat_refusals := 0
var last_prompt := ""
var last_toast := ""
var restored_echo: Dictionary = {}   # slot -> the record as applied by the last load (the save gate reads it)

var _stable_node: MeshInstance3D = null
var _card: InteractionCardPresenter = null
var _card_slot := 0
var _accum := 0.0
var _seen_load := 0
var _prompt_owned := false
var _remark_cool: Dictionary = {}    # resident eid -> seconds
var _cam_saved: Dictionary = {}      # slot -> {dist, height, fov}
var _saved_layers: Dictionary = {}   # actor instance id -> [layer, mask]
var _master_anim: RigAnimator = null
var _exec_cb: Dictionary = {}        # actor instance id -> the bound executed handler
## mount-b: the stable's collision (StaticBody3D on the world layer), the hooves' dust, Maud's walk and talk.
var stable_body: StaticBody3D = null
var dust_node: HoofDust = null
var master_path: Array[Vector3] = [] # the waypoints (world, on the ground) Maud is walking now
var _lantern: HungLanternT = null    # prod-first-look: the light on the stable's bracket
var talk_asked: Dictionary = {}      # "slot:topic" -> times asked (which of her lines comes next)
var _master_goal := ""
var _last_surface := -1

## mount-b: collision for the stable from its own voxels (as polish-r4's grounded props): every voxel standing between
## STABLE_SOLID_LO and STABLE_SOLID_HI voxels above its floor, in columns of STABLE_SOLID_COL x STABLE_SOLID_COL
## voxels, one box per column from the ground up. The trodden floor, the straw and the loose hay (lower) stay
## walkable; the roof (higher) is out of reach anyway. Walls, posts, the partition, the mangers, the trough, the rail
## and the bale are solid; the stalls and the yard are open.
const STABLE_SOLID_LO := 3
const STABLE_SOLID_HI := 30
const STABLE_SOLID_COL := 6
## The lantern hangs under the end of the iron bracket on the middle post (stable voxels; tools/ai_props/aip_mounts.py).
const LANTERN_AT := Vector3(1.0, 22.0, 3.5)
## Where she stands at the trough (stable frame, voxels): at the west end of the yard, by the trough's end.
const TROUGH_AT := Vector3(-27.0, 0.0, 9.5)
## Where she stands bedding down Bramble's stall (stable frame, voxels): beside the horse, between her and the
## partition (the stall marker is where the horse herself stands).
const GROOM_AT := Vector3(7.0, 0.0, -21.0)
## The yard line between the stall fronts (posts and the lantern bracket reach z 4) and the rail (z 14) (stable frame,
## voxels z): Maud walks along it between the stalls and the yard.
const YARD_Z := 9.0
## The gaps between the stall front's posts (stable frame, voxels x): the ways into the stalls.
const STALL_DOORS: Array[float] = [-23.0, -7.0, 9.0, 25.0]
## Just inside the stall front (stable frame, voxels z).
const STALL_IN_Z := -5.0
## The hitching rings Bramble is tied at when saddled (stable frame, voxels): on the road side of the rail, facing it;
## the right-hand ring first, then the left, then a little further out from each (the first her body fits at).
const TIE_SPOTS: Array[Vector3] = [Vector3(19.0, 0.0, 33.0), Vector3(-22.0, 0.0, 33.0), Vector3(19.0, 0.0, 37.0),
	Vector3(-22.0, 0.0, 37.0), Vector3(0.0, 0.0, 34.0)]
const MASTER_KEY := "maud_harrow"
static var _stable_boxes: Array[AABB] = []


static func of(p_host: Node) -> ValleyMounts:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd of:112")
	if n is ValleyMounts:
		return n as ValleyMounts
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd of:114")
	var nb := ValleyMounts.new()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd of:115")
	nb.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd of:116")
	nb.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd of:117")
	p_host.add_child(nb)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd of:118")
	return nb


static func price_cp(horse_id: String = "bramble") -> int:
	var zzt := Time.get_ticks_usec()
	return int(MountData.horse(horse_id).get("price_cp", 150))


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get("session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _session:131")
	return s as ValleySession if s is ValleySession else null


func _actor(slot: int) -> RigActor:
	var zzt := Time.get_ticks_usec()
	if host == null or slot != _slot():
		return null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _actor:137")
	var a: Variant = host.get("player_actor")
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _actor:138")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


# ------------------------------------------------------------------ building

const RAIL_M := 7.9                  # the hitching rail stands no further from the road's edge

var _stale := false                   # the ground under it is another (ValleyWorld.ground_is_another)


func _on_ground() -> void:
	var zzt := Time.get_ticks_usec()
	_stale = true
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_ground:150")
	build.call_deferred(world, visuals)


## Places the stable, the stablemaster and the horses on `p_world` (idempotent per world), wires the save capture,
## and puts back what the last load restored.
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var zzt := Time.get_ticks_usec()
	if p_world == null or p_world.landscape == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd build:158")
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd build:159")
	var ad := ValleyMountSave.adapter_of(sess) if sess != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd build:160")
	if ad != null:
		ad.capture_slot = Callable(self, &"capture_slot")
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd build:162")
	if not p_world.ground_is_another.is_connected(_on_ground):
		p_world.ground_is_another.connect(_on_ground)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd build:164")
	if ad != null and ad.load_seq != _seen_places:
		_seen_places = ad.load_seq
		if _keep_places(ad.restored):
			_stale = true
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd build:168")
	if p_world != world or (stable.is_empty() and not _no_ground) or _stale:
		var lt := Time.get_ticks_usec()       # P1 perf round nine: load-trace spans for the parts of the build
		_clear()
		_stale = false
		world = p_world
		visuals = p_visuals
		terrain = HorseTerrain.new(world)
		_no_ground = false
		_place_stable()
		if _no_ground:
			return
		LoadTrace.add("mounts.stable", lt)
		lt = Time.get_ticks_usec()
		_build_master()
		LoadTrace.add("mounts.master", lt)
		lt = Time.get_ticks_usec()
		dust_node = HoofDust.new()
		add_child(dust_node)
		for pair: Array in [[mounted, _on_mounted_voice], [horse_called, _on_called_voice]]:
			if not (pair[0] as Signal).is_connected(pair[1]):
				(pair[0] as Signal).connect(pair[1])
		_ensure_bodies(_slot())
		LoadTrace.add("mounts.horses", lt)
		lt = Time.get_ticks_usec()
		if _dealings() != null:
			_dealings().build(host, self)      # cloud WE: other people's horses at their rails
		LoadTrace.add("mounts.rails", lt)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd build:195")
	if ad != null and ad.load_seq != _seen_load:
		_seen_load = ad.load_seq
		apply_restored(_slot(), ad.take_restored(_slot()))


func _clear() -> void:
	var zzt := Time.get_ticks_usec()
	for slot: Variant in riding.keys():
		_release_rider(int(slot))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear:203")
	riding.clear()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear:204")
	for c in get_children():
		remove_child(c)
		c.free()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear:207")
	bodies.clear()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear:208")
	rails.clear()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear:209")
	stable.clear()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear:210")
	_stable_node = null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear:211")
	_lantern = null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear:212")
	stable_body = null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear:213")
	dust_node = null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear:214")
	master_path.clear()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear:215")
	master_rig = null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear:216")
	_card = null


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _exit_tree:221")
	var ad := ValleyMountSave.adapter_of(sess) if sess != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _exit_tree:222")
	if ad != null:
		ad.capture_slot = Callable()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _exit_tree:224")
	for slot: Variant in riding.keys():
		_release_rider(int(slot))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _exit_tree:226")
	riding.clear()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _exit_tree:227")
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _exit_tree:229")
	_clear_prompt()


var _no_ground := false                # nowhere in this valley was there clear ground for the stable: it has none, and no horses


## Who keeps a horse keeps her stable: it stands where his save says, whatever the finder would say today. A save from before the
## place was written into it (`first_laid`) has it from the horse that stood in her stall, else by the rule it was laid out with.
var kept_stables := {}                 # settlement id (text) -> [x, y, z in mm, yaw in mrad]
var _stood := {}                       # the same of every valley built in this journey: a horse got since keeps her stable too
var first_laid := false
var _stalled_at := {}                  # the record of a horse that stood in her stall in such a save
var _seen_places := -1


## Takes up the places the last load read. True when the stable may have to stand elsewhere than it does.
func _keep_places(recs: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var had := first_laid or not kept_stables.is_empty()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_places:247")
	kept_stables = {}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_places:248")
	_stood = {}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_places:249")
	first_laid = false
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_places:250")
	_stalled_at = {}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_places:251")
	for slot: Variant in recs:
		var d: Dictionary = recs[slot]
		if d.get("stables") is Dictionary:
			for town: String in d["stables"]:
				kept_stables[town] = (d["stables"][town] as Array).map(func(v: Variant) -> int: return int(v))
		elif not (d.get("horses", []) as Array).is_empty() or not (d.get("goods", {}) as Dictionary).is_empty():
			first_laid = true
			for h: Dictionary in d.get("horses", []):
				if String(h["state"]) == "stabled":
					_stalled_at = h
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_places:261")
	if not kept_stables.is_empty():
		first_laid = false
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_places:263")
	return had or first_laid or not kept_stables.is_empty()


## Where the stable stood in whose right stall horse `h` was saved.
static func stable_of_horse(h: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var yaw := ValleyMountSave.horse_yaw(h)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_of_horse:269")
	var m: Array = (AiVoxelModels.model("stable").get("markers", {}) as Dictionary).get("stall_r", [0, 0, 0])
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_of_horse:270")
	var at := ValleyMountSave.horse_pos(h) - Basis(Vector3.UP, yaw) * (Vector3(float(m[0]), 0.0, float(m[2])) * S)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_of_horse:271")
	return {"pos": at, "yaw": yaw}


## The stable's place in a save from before places were written ({} when nothing of it is known).
func _as_first_laid(gp: ValleyGroundedProps, spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var want: Vector2 = spec["want"]
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _as_first_laid:277")
	var rec := gp._place(spec)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _as_first_laid:278")
	if rec.is_empty():                       # as it was then: down on the wanted spot, clear or not
		rec = {"pos": Vector3(want.x, terrain.ground_y(want.x, want.y), want.y), "yaw": 0.0, "footprint": ValleyGroundedProps.footprint_of(spec["id"]), "moved_m": 0.0}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _as_first_laid:280")
	if not _stalled_at.is_empty():
		var was := stable_of_horse(_stalled_at)
		var at: Vector3 = was["pos"]
		if Vector2(at.x - rec["pos"].x, at.z - rec["pos"].z).length() > 0.05 or absf(angle_difference(float(was["yaw"]), float(rec["yaw"]))) > 0.01:
			var y := INF                     # it stands on the lowest ground under it, as every thing the finder places
			for p: Vector2 in ValleyGroundedProps._samples(rec["footprint"], Vector2(at.x, at.z), float(was["yaw"])):
				y = minf(y, terrain.ground_y(p.x, p.y))
			rec = {"pos": Vector3(at.x, y, at.z), "yaw": was["yaw"], "footprint": rec["footprint"], "moved_m": Vector2(at.x, at.z).distance_to(want)}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _as_first_laid:288")
	return rec


func _place_stable() -> void:
	var zzt := Time.get_ticks_usec()
	var sd := MountData.stable()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:293")
	var want_a: Array = sd.get("want", [13.0, 38.0])
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:294")
	var spec := {"id": String(sd.get("prop", "belorgard_stable")), "kind": "stable", "mech": "stable", "prop": String(sd.get("name", "")),
		"want": Vector2(float(want_a[0]), float(want_a[1])), "search": float(sd.get("search", 14.0)),
		"face": String(sd.get("face", "road")), "road_min": float(sd.get("road_min", 2.0))}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:297")
	if world.landscape.land_rev >= VoxelTerrainField.SLOPES_REV:
		spec["road_max"] = RAIL_M        # on the slopes level ground lies in more places, some far from the road; an old journey's stays where it is
		spec["further"] = 26.0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:300")
	var gp := ValleyGroundedProps.of(host)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:301")
	var rec: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:302")
	var lt := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:303")
	gp.build(world, visuals)               # they come first, on this ground
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:304")
	var town := str(world.settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:305")
	if _stood.has(town) and owned.values().any(func(d: Dictionary) -> bool: return not d.is_empty()):
		kept_stables[town] = _stood[town]
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:307")
	if kept_stables.has(town):
		var k: Array = kept_stables[town]
		rec = {"pos": Vector3(float(k[0]), float(k[1]), float(k[2])) / 1000.0, "yaw": float(k[3]) / 1000.0, "footprint": ValleyGroundedProps.footprint_of(spec["id"])}
		rec["moved_m"] = Vector2(rec["pos"].x, rec["pos"].z).distance_to(spec["want"])
	elif gp.world == world and first_laid:
		rec = _as_first_laid(gp, spec)
	elif gp.world == world:
		spec["further"] = [26.0, 60.0, 110.0]      # to the end of the valley: a stable is never stood where it is not clear
		rec = gp._place(spec)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:316")
	LoadTrace.add("mounts.stable_place", lt)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:317")
	if rec.is_empty():
		push_warning("ValleyMounts: no clear ground for the stable near %s nor in the whole valley; none stands" % spec["want"])
		_no_ground = true
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:321")
	var fp: Rect2 = rec["footprint"]
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:322")
	_stood[town] = [roundi(rec["pos"].x * 1000.0), roundi(rec["pos"].y * 1000.0), roundi(rec["pos"].z * 1000.0), roundi(wrapf(float(rec["yaw"]), -PI, PI) * 1000.0)]
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:323")
	var xf := Transform3D(Basis(Vector3.UP, float(rec["yaw"])), rec["pos"])
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:324")
	var mk: Dictionary = AiVoxelModels.model("stable").get("markers", {})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:325")
	stable = {"pos": rec["pos"], "yaw": float(rec["yaw"]), "footprint": fp, "moved_m": float(rec.get("moved_m", 0.0)), "xf": xf}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:326")
	for k: String in ["use", "stall_l", "stall_r", "master"]:
		var m: Array = mk.get(k, [0, 0, 0])
		var w3 := xf * (Vector3(float(m[0]), 0.0, float(m[2])) * S)
		stable[k] = Vector3(w3.x, terrain.ground_y(w3.x, w3.z), w3.z)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:330")
	stable["trough"] = _stable_point(TROUGH_AT)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:331")
	stable["stall_r_groom"] = _stable_point(GROOM_AT)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:332")
	lt = Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:333")
	stable_body = _make_stable_body(xf)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:334")
	LoadTrace.add("mounts.stable_body", lt)
	# Later props and the residents' make-way keep off it.
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:336")
	var c := xf * Vector3(fp.get_center().x, 0.0, fp.get_center().y)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:337")
	gp._keep.append(Vector3(c.x, c.z, fp.size.length() * 0.5 + 0.5))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_stable:338")
	if visuals:
		lt = Time.get_ticks_usec()
		var me := AiVoxelModels.merged(ValleyGroundedProps.parts_of(String(spec["id"])))
		LoadTrace.add("mounts.stable_mesh", lt)
		if me != null:
			_stable_node = MeshInstance3D.new()
			_stable_node.name = "Prop_belorgard_stable"
			_stable_node.mesh = me
			_stable_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_stable_node.transform = xf
			add_child(_stable_node)
		_hang_lantern(xf)


## A point of the stable's frame (voxels) in the world, on the ground there.
func _stable_point(local_vox: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var xf: Transform3D = stable.get("xf", Transform3D.IDENTITY)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _stable_point:355")
	var w := xf * (Vector3(local_vox.x, 0.0, local_vox.z) * S)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _stable_point:356")
	return Vector3(w.x, terrain.ground_y(w.x, w.z), w.z)


## The stable's collision boxes in its own frame (metres), from its voxels (see STABLE_SOLID_*). Cached: one pass over
## the model per process.
static func stable_boxes() -> Array[AABB]:
	var zzt := Time.get_ticks_usec()
	if not _stable_boxes.is_empty():
		return _stable_boxes
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_boxes:364")
	var by_cell: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_boxes:365")
	var half := Vector3.ONE * (S * 0.5)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_boxes:366")
	var col := S * float(STABLE_SOLID_COL)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_boxes:367")
	for p: Dictionary in ValleyGroundedProps.parts_of(STABLE_ANCHOR):
		var m := AiVoxelModels.model(String(p["model"]))
		var o: Array = m.get("origin", [0, 0, 0])
		var xf: Transform3D = p["xf"]
		var oy := int(o[1])
		for v_v: Variant in AiVoxelModels.cells_of(String(p["model"])):
			var v: Array = v_v
			var vy := int(v[1]) - oy
			if vy < STABLE_SOLID_LO or vy > STABLE_SOLID_HI:
				continue
			var c := xf * (Vector3(float(v[0]) - float(o[0]) + 0.5, float(vy) + 0.5, float(v[2]) - float(o[2]) + 0.5) * S)
			var key := Vector2i(floori(c.x / col), floori(c.z / col))
			var cube := AABB(c - half, half * 2.0)
			by_cell[key] = (by_cell[key] as AABB).merge(cube) if by_cell.has(key) else cube
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_boxes:381")
	var keys := by_cell.keys()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_boxes:382")
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_boxes:383")
	var out: Array[AABB] = []
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_boxes:384")
	for k: Vector2i in keys:
		var a: AABB = by_cell[k]
		out.append(AABB(Vector3(a.position.x, 0.0, a.position.z), Vector3(a.size.x, a.end.y, a.size.z)))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_boxes:387")
	_stable_boxes = out
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_boxes:388")
	return out


## One static body of the stable's boxes on the world layer (1), built headless too (the player, the dismount test and
## the horse's wall ray all see it).
func _make_stable_body(xf: Transform3D) -> StaticBody3D:
	var zzt := Time.get_ticks_usec()
	var boxes := stable_boxes()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_stable_body:395")
	if boxes.is_empty():
		return null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_stable_body:397")
	var b := StaticBody3D.new()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_stable_body:398")
	b.name = "StableBody"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_stable_body:399")
	b.collision_layer = 1
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_stable_body:400")
	b.collision_mask = 0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_stable_body:401")
	b.transform = xf
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_stable_body:402")
	for i in boxes.size():
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = boxes[i].size
		cs.shape = box
		cs.position = boxes[i].get_center()
		b.add_child(cs)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_stable_body:409")
	add_child(b)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_stable_body:410")
	return b


## The stable's use point on the ground (the hitching rail): the quest's map pin.
func stable_anchor() -> Vector3:
	var zzt := Time.get_ticks_usec()
	return stable.get("use", Vector3.ZERO)


func _ensure_bodies(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not bodies.has(slot):
		bodies[slot] = {}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _ensure_bodies:421")
	var d: Dictionary = bodies[slot]
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _ensure_bodies:422")
	for hid: String in MountData.horse_ids():
		if not d.has(hid):
			_make_horse(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _ensure_bodies:425")
	return d


func _make_horse(slot: int, hid: String) -> HorseBody:
	var zzt := Time.get_ticks_usec()
	var hb := HorseBody.new()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_horse:430")
	hb.name = "Horse_%s_%d" % [hid, slot]
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_horse:431")
	add_child(hb)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_horse:432")
	hb.setup(hid, terrain, visuals)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_horse:433")
	var hv := HorseVoice.new()           # mount-b: hoofbeats, breath, snort, neigh, dust
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_horse:434")
	hb.add_child(hv)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_horse:435")
	hv.setup(hb, self, slot, _world_seed())
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_horse:436")
	hb.owner_slot = slot if (owned.get(slot, {}) as Dictionary).has(hid) else -1
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_horse:437")
	(bodies[slot] as Dictionary)[hid] = hb
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_horse:438")
	_stall(hb)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _make_horse:439")
	return hb


## The body of `horse_id` for `slot`. The stable's own horse stands there from the start; the others (HorseStock) are
## made when they are first asked for.
func body(slot: int, horse_id: String = "bramble") -> HorseBody:
	var zzt := Time.get_ticks_usec()
	if terrain == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd body:447")
	var d := _ensure_bodies(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd body:448")
	if not d.has(horse_id) and not MountData.horse(horse_id).is_empty():
		return _make_horse(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd body:450")
	return d.get(horse_id) as HorseBody


## Cloud WE: the slot's horses that have a body now.
func known_horses(slot: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd known_horses:456")
	out.assign(_ensure_bodies(slot).keys() if terrain != null else [])
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd known_horses:457")
	return out


func _dealings() -> ValleyHorseDealings:
	var zzt := Time.get_ticks_usec()
	return ValleyHorseDealings.of(host) if host is LivingValley else null


func _book() -> HorseBook:
	var zzt := Time.get_ticks_usec()
	return HorseBook.of(_session())


## Cloud WE: the horse the slot's player means when he says no name: the one he rode last, else his first.
func active_horse(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var mine: Dictionary = owned.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd active_horse:471")
	if riding.has(slot):
		return String(riding[slot])
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd active_horse:473")
	var b := _book()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd active_horse:474")
	var last := String(b.st(slot)["active"]) if b != null else ""
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd active_horse:475")
	if mine.has(last):
		return last
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd active_horse:477")
	return "bramble" if mine.is_empty() or mine.has("bramble") else String(mine.keys()[0])


## Cloud WE: whether somebody has the slot's horse `horse_id` now.
func is_gone(slot: int, horse_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var b := _book()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd is_gone:483")
	return b != null and b.is_gone(slot, horse_id)


## Cloud WE: a horse out of sight stands nowhere: not drawn, not solid, not ticked.
func show_horse(hb: HorseBody, on: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if hb == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd show_horse:490")
	hb.visible = on
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd show_horse:491")
	hb.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## Cloud WE: back in the stable, whoever brought her.
func stall_again(slot: int, horse_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	_stall(body(slot, horse_id))


## A line about horse `horse_id`: the stable's own for its first horse (mounts.json), the theme's for any other.
func _horse_line(slot: int, key: String, horse_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	if horse_id == "bramble":
		return MountData.prompt(key)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _horse_line:503")
	var taken := String((owned.get(slot, {}) as Dictionary).get(horse_id, "")) == TAKEN
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _horse_line:504")
	var v := _dealings().vars(host, horse_id) if _dealings() != null else HorseStock.vars_of(horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _horse_line:505")
	return HorseStock.word("horse", "mount_taken" if key == "mount" and taken else key, v)


func voice(slot: int, horse_id: String = "bramble") -> HorseVoice:
	var zzt := Time.get_ticks_usec()
	var hb := body(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd voice:510")
	return hb.get_node_or_null("Voice") as HorseVoice if hb != null else null


func _world_seed() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _world_seed:515")
	return int(s.get(&"world_seed")) if s != null and s.get(&"world_seed") != null else 1


# ------------------------------------------------------------------ mount-b: what HorseVoice asks of the valley

## Whether the ground drawn at `p` is laid stone (the overworld's terrain field), and `p` is on it, not on a bridge.
func _paved(p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var ls: Variant = world.get(&"landscape") if world != null and is_instance_valid(world) else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _paved:523")
	var f: Variant = (ls as Object).get(&"voxel_field") if ls is Object else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _paved:524")
	if f == null or absf(terrain.ground_y(p.x, p.z) - p.y) > 0.4:
		return false
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _paved:526")
	return int((f as Object).call(&"mat_at", p.x, p.z)) in PAVED


## The ground under a hoof at `p` as HorseVoice hears it (LivingValley's own surface lookup, the one the player's
## footsteps use): turf, dirt, stone, wood or water. A road bed is never turf.
func ground_kind(p: Vector3, on_road := false) -> StringName:
	var zzt := Time.get_ticks_usec()
	var s := int(VoxelPalette.Surface.SOIL)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd ground_kind:533")
	if host != null and host.has_method(&"_resolve_valley_surface"):
		s = int(host.call(&"_resolve_valley_surface", null, p + Vector3(0.0, 0.05, 0.0)))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd ground_kind:535")
	if s in [int(VoxelPalette.Surface.SOIL), int(VoxelPalette.Surface.GRASS)] and _paved(p):
		s = int(VoxelPalette.Surface.STONE)      # the lookup above knows no setts: the valley's roads came out as earth
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd ground_kind:537")
	_last_surface = s
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd ground_kind:538")
	match s:
		VoxelPalette.Surface.GRASS, VoxelPalette.Surface.LEAF, VoxelPalette.Surface.SOIL:
			if WeatherActs.snow01(_session()) >= ValleyWeRoads.SNOW_FELT:
				return &"turf"                       # cloud WE: lying snow takes the ring out of a hoof
			return &"dirt" if on_road or s == VoxelPalette.Surface.SOIL else &"turf"
		VoxelPalette.Surface.STONE, VoxelPalette.Surface.METAL, VoxelPalette.Surface.GLASS, VoxelPalette.Surface.PANE:
			return &"stone"
		VoxelPalette.Surface.WOOD:
			return &"wood"
		VoxelPalette.Surface.SEEP:
			return &"water"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd ground_kind:549")
	return &"dirt"


## Wet ground raises no dust: water, mud, or rain (or snow) falling now.
func ground_wet(_p: Vector3, kind: StringName) -> bool:
	var zzt := Time.get_ticks_usec()
	if kind == &"water" or _last_surface == VoxelPalette.Surface.MUD:
		return true
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd ground_wet:556")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd ground_wet:557")
	if WeatherActs.mud01(s) > 0.0 or WeatherActs.snow01(s) >= ValleyWeRoads.SNOW_FELT:
		return true                              # cloud WE: the rain is over and the road still wet
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd ground_wet:559")
	var ws: Variant = s.get(&"weather_sim") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd ground_wet:560")
	if ws is WeatherClimateSim:
		var w := ws as WeatherClimateSim
		return w.weather_state in ["rain", "storm", "snow", "blizzard"] or w.precipitation_bps >= 1500
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd ground_wet:563")
	return false


func listener_pos() -> Vector3:
	var zzt := Time.get_ticks_usec()
	var a := _actor(_slot())
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd listener_pos:568")
	return a.global_position if a != null else Vector3.INF


func play_mount(cue: StringName, p: Vector3, slot: int, db: float, reach: float, pitch := 1.0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var br: Variant = host.get("audio_bridge") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd play_mount:573")
	if br is WorldAudioBridge and is_instance_valid(br):
		return (br as WorldAudioBridge).on_mount_sound(cue, p, slot, db, reach, pitch)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd play_mount:575")
	return {}


func dust() -> HoofDust:
	var zzt := Time.get_ticks_usec()
	return dust_node


func _on_mounted_voice(slot: int, horse_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var hv := voice(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_mounted_voice:584")
	if hv != null:
		hv.neigh(&"mount")


func _on_called_voice(slot: int, horse_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var hv := voice(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_called_voice:590")
	if hv != null:
		hv.neigh(&"call")


## Into the stall that is seen; cloud WE: with a horse of his in it already, the next goes to the back stalls (out of sight).
func _stall(hb: HorseBody) -> void:
	var zzt := Time.get_ticks_usec()
	hb.mode = &"stabled"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _stall:597")
	hb.place(stable.get("stall_r", Vector3.ZERO), float(stable.get("yaw", 0.0)))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _stall:598")
	var mine: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _stall:599")
	for slot: Variant in bodies:
		if (bodies[slot] as Dictionary).values().has(hb):
			mine = bodies[slot]
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _stall:602")
	var first := true
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _stall:603")
	for k: Variant in mine:
		var o := mine[k] as HorseBody
		if o.mode == &"stabled":
			show_horse(o, first)
			first = false


# ------------------------------------------------------------------ the quest's API (QUEST_HOOKS.md)

## The horse of his the stable's card tells of: Bramble, else the first of his own that is not stolen from him ("" none).
func own_horse_of(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var mine: Dictionary = owned.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd own_horse_of:615")
	var ids := mine.keys()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd own_horse_of:616")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd own_horse_of:617")
	if mine.has("bramble"):
		ids.push_front("bramble")
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd own_horse_of:619")
	for hv: Variant in ids:
		if String(mine[hv]) != TAKEN and not is_gone(slot, String(hv)):
			return String(hv)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd own_horse_of:622")
	return ""


func owns_horse(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	for how: Variant in (owned.get(slot, {}) as Dictionary).values():
		if String(how) != TAKEN:              # cloud WE: a horse he rode off on is not his
			return true
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd owns_horse:629")
	return false


func is_mounted(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return riding.has(slot)


func horse_state(slot: int, horse_id: String = "bramble") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var hb := body(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd horse_state:638")
	var st := "none"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd horse_state:639")
	if (owned.get(slot, {}) as Dictionary).has(horse_id) and hb != null:
		st = "ridden" if String(riding.get(slot, "")) == horse_id else ("stabled" if hb.mode == &"stabled" else "at_large")
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd horse_state:641")
	return {"owned": st != "none", "horse_id": horse_id, "name": hb.horse_name if hb != null else horse_id, "state": st,
		"pos": hb.global_position if hb != null else Vector3.ZERO, "stamina": hb.stamina if hb != null else 0.0}


func set_quest_offer(slot: int, enabled: bool, text: String = "") -> void:
	var zzt := Time.get_ticks_usec()
	if enabled:
		quest_offer[slot] = text if text != "" else ScreenWords.w("valley.mounts.ask_about_earning_her")
	else:
		quest_offer.erase(slot)


func grant_horse(slot: int, horse_id: String = "bramble", how: String = "earned") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if MountData.horse(horse_id).is_empty():
		return {"ok": false, "horse_id": horse_id, "error": "unknown_horse"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd grant_horse:655")
	if (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": true, "horse_id": horse_id, "error": "already_owned"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd grant_horse:657")
	if not owned.has(slot):
		owned[slot] = {}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd grant_horse:659")
	(owned[slot] as Dictionary)[horse_id] = how
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd grant_horse:660")
	var hb := body(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd grant_horse:661")
	if hb != null:
		hb.owner_slot = slot
		if hb.mode != &"stabled":
			_stall(hb)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd grant_horse:665")
	keep_of(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd grant_horse:666")
	mount_acquired.emit(slot, horse_id, how)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd grant_horse:667")
	return {"ok": true, "horse_id": horse_id, "error": ""}


## Buys the horse with the one purse: ValleySurfaces is debited, then every mirror is reconciled (ValleyPurse) and
## the player's Person wealth follows (ValleyDeeds.reconcile_purse).
func buy_horse(slot: int, horse_id: String = "bramble") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var price := price_cp(horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd buy_horse:674")
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd buy_horse:675")
	if sess == null or sess.surfaces == null or not sess.surfaces.has_player(slot):
		return {"ok": false, "paid": 0, "purse": -1, "error": "no_purse"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd buy_horse:677")
	if (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": false, "paid": 0, "purse": sess.surfaces.coin_of(slot), "error": "already_owned"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd buy_horse:679")
	if sess.purse != null:
		sess.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd buy_horse:681")
	var have := sess.surfaces.coin_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd buy_horse:682")
	if have < price:
		return {"ok": false, "paid": 0, "purse": have, "error": "short"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd buy_horse:684")
	sess.surfaces.credit_coin(slot, -price)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd buy_horse:685")
	if sess.purse != null:
		sess.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd buy_horse:687")
	var deeds: Variant = sess.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd buy_horse:688")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd buy_horse:690")
	grant_horse(slot, horse_id, "bought")
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd buy_horse:691")
	return {"ok": true, "paid": price, "purse": sess.surfaces.coin_of(slot), "error": ""}


# ------------------------------------------------------------------ mounting

## Whether the slot's player can get on now: {ok, error, horse}.
func can_mount(slot: int, horse_id: String = "bramble") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd can_mount:699")
	var hb := body(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd can_mount:700")
	if a == null or hb == null:
		return {"ok": false, "error": "no_actor"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd can_mount:702")
	if riding.has(slot):
		return {"ok": false, "error": "mounted"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd can_mount:704")
	if not (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": false, "error": "not_owned"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd can_mount:706")
	if hb.mode == &"stabled" and _at_home_stable(hb):
		return {"ok": false, "error": "stabled"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd can_mount:708")
	if is_gone(slot, horse_id):
		return {"ok": false, "error": "stolen"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd can_mount:710")
	if a.is_down() or a.dead or a.is_swimming or a.fsm.is_busy():
		return {"ok": false, "error": "busy"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd can_mount:712")
	if _reach(a.global_position, hb) > MountData.rf("mount_reach_m", 2.4):
		return {"ok": false, "error": "too_far"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd can_mount:714")
	return {"ok": true, "error": ""}


## Flat distance from `p` to the horse's body line (chest to rump).
static func _reach(p: Vector3, hb: HorseBody) -> float:
	var zzt := Time.get_ticks_usec()
	var c := hb.global_position
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _reach:720")
	var f := hb.forward() * HorseBody.BODY_HALF
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _reach:721")
	var q := Geometry3D.get_closest_point_to_segment(Vector3(p.x, c.y, p.z), c - f, c + f)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _reach:722")
	return Vector2(p.x - q.x, p.z - q.z).length()


func mount(slot: int, horse_id: String = "bramble") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := can_mount(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:727")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:729")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:730")
	var hb := body(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:731")
	_saved_layers[a.get_instance_id()] = [a.collision_layer, a.collision_mask]
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:732")
	a.collision_layer = 0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:733")
	a.collision_mask = 0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:734")
	var hips_before := _hips_world(a)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:735")
	var looked := a.rotation.y
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:736")
	a.command(&"sit", {"pose": &""})     # astride is not sitting (combat-anim: RigActor.is_riding, the ride pose)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:737")
	a.carrier = hb
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:738")
	hb.rider = a
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:739")
	hb.exclude = [a.get_rid()]
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:740")
	hb.mode = &"ridden"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:741")
	hb.idle_t = 0.0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:742")
	riding[slot] = horse_id
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:743")
	if not _exec_cb.has(a.get_instance_id()):
		var cb := _on_rider_executed.bind(slot)
		_exec_cb[a.get_instance_id()] = cb
		a.executed.connect(cb)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:747")
	hb._place_rider()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:748")
	a.begin_mount_clip(&"mount", hips_before, looked)      # combat-anim: the climb into the saddle, not a cut
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:749")
	var ctrl: Variant = host.get("player_ctrl")
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:750")
	if ctrl is PlayerController and is_instance_valid(ctrl):
		var pc := ctrl as PlayerController
		_cam_saved[slot] = {"dist": pc.tp_distance, "height": pc.tp_height, "fov": pc.tp_fov_offset}
		pc.swing_view(hb.heading)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:754")
	if _book() != null:
		_book().st(slot)["active"] = horse_id
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:756")
	_keep_says(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:757")
	mounted.emit(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd mount:758")
	return {"ok": true, "error": ""}


var refused: Array[String] = []          # why each spot was not taken when he last wanted to get down (tests, the overlay)


## A safe place to step down: beside her (left, then right), behind, in front; on walkable ground within a step of
## hers, out of deep water, and with room for a standing body (a capsule test on world collision). Vector3.INF: none.
## `toward`: where a blow drives him (he comes down on that side of her); else her left, as one gets down.
func dismount_spot(slot: int, toward := Vector3.ZERO) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var hid := String(riding.get(slot, "bramble"))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount_spot:769")
	var hb := body(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount_spot:770")
	if hb == null:
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount_spot:772")
	var c := hb.global_position
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount_spot:773")
	var f := hb.forward()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount_spot:774")
	var r := Vector3(f.z, 0.0, -f.x)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount_spot:775")
	if toward.dot(r) > 0.0:
		r = -r
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount_spot:777")
	var side := MountData.rf("dismount_side_m", 1.2)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount_spot:778")
	var cands: Array[Vector3] = [c - r * side, c + r * side, c - r * (side + 0.6), c + r * (side + 0.6),
		c - f * (HorseBody.BODY_HALF + 1.0), c + f * (HorseBody.BODY_HALF + 1.0),
		c - (r + f).normalized() * (side + 0.9), c + (r - f).normalized() * (side + 0.9), c + (f - r).normalized() * (side + 0.9), c + (f + r).normalized() * (side + 0.9)]
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount_spot:781")
	refused.clear()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount_spot:782")
	for p: Vector3 in cands:
		var gy := _floor_at(p, c.y)
		var q := Vector3(p.x, gy, p.z)
		var wy := terrain.water_y(q)
		if absf(gy - c.y) > 0.7 and absf(gy - terrain.ground_y(c.x, c.z)) > 0.6:
			refused.append("%.1f m under or over her" % (gy - c.y))      # l10n: ok (why a spot was refused, for the tests)
		elif world != null and not world.is_walkable(q):
			refused.append("not walkable")      # l10n: ok (why a spot was refused, for the tests)
		elif is_finite(wy) and wy - gy > 0.5:
			refused.append("deep water")      # l10n: ok (why a spot was refused, for the tests)
		elif not _room_at(q, hb):
			refused.append("no room")      # l10n: ok (why a spot was refused, for the tests)
		else:
			return q + Vector3(0.0, 0.02, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount_spot:796")
	return Vector3.INF


## What he would stand on at `p`: the floor or the bank a place has laid over the land there, else the land (at the places of the open
## country the land alone was asked, a body stuck in the bank, and "There is no room to dismount here").
func _floor_at(p: Vector3, near_y: float) -> float:
	var zzt := Time.get_ticks_usec()
	var gy := terrain.ground_y(p.x, p.z)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _floor_at:803")
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _floor_at:804")
	if space == null or near_y + 1.0 <= gy:
		return gy
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _floor_at:806")
	var rq := PhysicsRayQueryParameters3D.create(Vector3(p.x, near_y + 1.0, p.z), Vector3(p.x, gy - 0.05, p.z), 1)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _floor_at:807")
	var hit := space.intersect_ray(rq)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _floor_at:808")
	return maxf(gy, float((hit["position"] as Vector3).y)) if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.6 else gy


func _room_at(q: Vector3, hb: HorseBody) -> bool:
	var zzt := Time.get_ticks_usec()
	if not is_inside_tree():
		return true
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _room_at:814")
	var space := get_world_3d().direct_space_state
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _room_at:815")
	if space == null:
		return true
	# From the knee up: on a bank of single voxels the next step touched a body that stood right on this one, and there was never room.
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _room_at:818")
	var knee := 0.35
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _room_at:819")
	var cap := CapsuleShape3D.new()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _room_at:820")
	cap.radius = RigActor.RADIUS
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _room_at:821")
	cap.height = RigActor.HEIGHT - knee
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _room_at:822")
	var qp := PhysicsShapeQueryParameters3D.new()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _room_at:823")
	qp.shape = cap
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _room_at:824")
	qp.collision_mask = 1
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _room_at:825")
	qp.transform = Transform3D(Basis.IDENTITY, q + Vector3(0.0, knee + cap.height * 0.5 + 0.05, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _room_at:826")
	qp.exclude = hb.exclude
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _room_at:827")
	return space.intersect_shape(qp, 1).is_empty()


func dismount(slot: int, force := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not riding.has(slot):
		return {"ok": false, "error": "not_mounted"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:833")
	var hid := String(riding[slot])
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:834")
	var hb := body(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:835")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:836")
	var struck := force and a != null and a.fsm.state in [ActionFSM.State.STAGGER, ActionFSM.State.HITSTUN]      # knocked out of the saddle
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:837")
	var at := dismount_spot(slot, a.last_hit.get("push", Vector3.ZERO) as Vector3 if struck else Vector3.ZERO)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:838")
	if at == Vector3.INF:
		if not force:
			_toast(MountData.prompt("no_room"))
			return {"ok": false, "error": "no_room"}
		at = hb.global_position + Vector3(0.0, 0.1, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:843")
	var hips_before := _hips_world(a) if a != null else Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:844")
	_release_rider(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:845")
	riding.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:846")
	hb.mode = &"idle"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:847")
	hb.speed = 0.0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:848")
	hb.rein_in = false
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:849")
	if a != null:
		if world != null:
			world.teleport_player(a, at)
		else:
			a.global_position = at
		a.face_yaw = hb.heading
		if struck:
			a.fsm.hitstop = 0.0               # (the blow's beat would hold the old pose at the new place)
			a.fsm.stagger(a.vitals.knockdown_time)
		a.begin_mount_clip(&"thrown" if struck else &"dismount", hips_before)  # combat-anim: down out of the saddle, not a cut
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:859")
	_restore_camera(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:860")
	dismounted.emit(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd dismount:861")
	return {"ok": true, "error": "", "at": at}


static func _hips_world(a: RigActor) -> Vector3:
	var zzt := Time.get_ticks_usec()
	if a.rig != null and a.rig.bones.has(&"hips"):
		return (a.rig.bones[&"hips"] as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _hips_world:867")
	return a.global_position + Vector3(0.0, 0.55, 0.0)


func _release_rider(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var hb := body(slot, String(riding.get(slot, "bramble"))) if terrain != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _release_rider:872")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _release_rider:873")
	if hb != null:
		hb.rider = null
		hb.exclude = []
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _release_rider:876")
	if a == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _release_rider:878")
	var cb: Variant = _exec_cb.get(a.get_instance_id())
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _release_rider:879")
	_exec_cb.erase(a.get_instance_id())
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _release_rider:880")
	if cb is Callable and a.executed.is_connected(cb):
		a.executed.disconnect(cb)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _release_rider:882")
	a.carrier = null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _release_rider:883")
	a.velocity = Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _release_rider:884")
	a.command(&"sit", {"pose": &""})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _release_rider:885")
	var saved: Variant = _saved_layers.get(a.get_instance_id())
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _release_rider:886")
	if saved is Array:
		a.collision_layer = int((saved as Array)[0])
		a.collision_mask = int((saved as Array)[1])
		_saved_layers.erase(a.get_instance_id())


## In the saddle the player cannot fight (this release): the swing, guard, dodge or shove is undone and he is told.
func _on_rider_executed(cmd: GameCommand, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if not riding.has(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_rider_executed:896")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_rider_executed:897")
	if a == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_rider_executed:899")
	var op := cmd.op
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_rider_executed:900")
	if op == &"sit":
		return                            # X does nothing in the saddle (RigActor ignores it); interact dismounts
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_rider_executed:902")
	if a.saddle != null and op in [&"attack_press", &"attack_release", &"attack_retarget", &"block"]:
		return                            # a rider in a war saddle fights up there (SaddleFight, ValleySaddle): the body has it
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_rider_executed:904")
	var refused := false
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_rider_executed:905")
	match op:
		&"attack_press", &"shove":
			refused = true
		&"block":
			refused = bool(cmd.args.get("on", false))
		&"dodge":
			refused = true
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_rider_executed:912")
	if not refused:
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_rider_executed:914")
	if a.fsm.state != ActionFSM.State.IDLE and a.fsm.state != ActionFSM.State.DEAD:
		a.fsm.set_block(false)
		a.fsm.call(&"_enter", ActionFSM.State.IDLE)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_rider_executed:917")
	if op == &"shove" and SkActs.of(host).ride_down(body(slot, String(riding[slot]))):
		return                            # cloud SK act: riding.act_ride_down
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_rider_executed:919")
	combat_refusals += 1
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_rider_executed:920")
	combat_refused.emit(slot, op)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_rider_executed:921")
	if op != &"block" or bool(cmd.args.get("on", false)):
		_toast(_refusal_line(slot))


## Why he may not do that up there. In a riding saddle the line names the war saddle; in a war saddle it is the shove, the
## dodge or the spell that needs the ground.
func _refusal_line(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var gear := ValleySaddle.find(host)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _refusal_line:929")
	return MountData.prompt("on_foot" if gear != null and gear.can_fight(slot) else "fight")


# ------------------------------------------------------------------ calling, stabling

func call_horse(slot: int, horse_id: String = "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if horse_id == "":
		horse_id = active_horse(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:937")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:938")
	var hb := body(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:939")
	if a == null or hb == null or not (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": false, "error": "not_owned"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:941")
	if riding.has(slot):
		return {"ok": false, "error": "mounted"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:943")
	if hb.mode == &"stabled" and _at_home_stable(hb):
		_toast(_horse_line(slot, "call_stabled", horse_id))
		return {"ok": false, "error": "stabled"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:946")
	var d := hb.global_position.distance_to(a.global_position)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:947")
	var reach := MountData.rf("call_radius_m", 160.0) * float(rider_skill(_skills(), slot)["call"]) * ValleyPlaces.felt(host, slot, "call")   # cloud SK: riding
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:948")
	if is_gone(slot, horse_id):
		return _dealings().whistle(host, slot, horse_id, reach)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:950")
	if d > reach:
		_toast((_horse_line(slot, "call_far", horse_id) + " " + ValleyHorseFetch.whistle_word(self, slot, horse_id, false)).strip_edges())
		return {"ok": false, "error": "too_far", "distance_m": d}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:953")
	hb.call_to(a.global_position, a)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:954")
	var over := _call_over.bind(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:955")
	if not hb.arrived.is_connected(over):
		hb.arrived.connect(over, CONNECT_ONE_SHOT)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:957")
	a.play_gesture(&"whistle")                     # combat-anim: two fingers to the lips
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:958")
	_toast(_horse_line(slot, "call", horse_id))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:959")
	horse_called.emit(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd call_horse:960")
	return {"ok": true, "error": "", "distance_m": d}


## She has stopped coming: beside him, or somewhere she cannot get on from (cloud W: then he hears who fetches her).
func _call_over(slot: int, horse_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _call_over:966")
	var hb := body(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _call_over:967")
	if a != null and hb != null and Vector2(a.global_position.x - hb.global_position.x, a.global_position.z - hb.global_position.z).length() > MountData.rf("call_arrive_m", 3.0) + 3.0:
		var line := ValleyHorseFetch.whistle_word(self, slot, horse_id, true)
		if line != "" and slot == _slot():
			_toast(line)


func stable_horse(slot: int, horse_id: String = "bramble") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var hb := body(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_horse:975")
	if hb == null or not (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": false, "error": "not_owned"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_horse:977")
	if String(owned[slot][horse_id]) == TAKEN:       # cloud WE: Maud knows every horse in the town, and whose she is
		return {"ok": false, "error": "not_yours", "line": HorseStock.word("maud", "not_mine", _dealings().vars(host, horse_id) if _dealings() != null else {})}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_horse:979")
	if is_gone(slot, horse_id):
		return {"ok": false, "error": "stolen"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_horse:981")
	if hb.mode == &"stabled" and _at_home_stable(hb):
		return {"ok": false, "error": "already_stabled"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_horse:983")
	if hb.global_position.distance_to(stable_anchor()) > STABLE_NEAR_M:
		return {"ok": false, "error": "too_far"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_horse:985")
	if riding.has(slot):
		var r := dismount(slot, true)
		if not bool(r.get("ok", false)):
			return r
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_horse:989")
	_stall(hb)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_horse:990")
	horse_stabled.emit(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd stable_horse:991")
	return {"ok": true, "error": ""}


## Whether she stands in Harrow's Stable and not in another town's (put_up).
func _at_home_stable(hb: HorseBody) -> bool:
	var zzt := Time.get_ticks_usec()
	return stable.is_empty() or hb.global_position.distance_to(stable_anchor()) <= STABLE_NEAR_M


## Cloud X roles: puts her up in a town's stable, whose door is at `door` (TownDuties' stable row takes the price). Ridden or
## near. She stands by its wall till she is led out; a load finds her there (apply_restored).
func put_up(slot: int, door: Vector3, horse_id: String = "bramble") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var hb := body(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd put_up:1003")
	if hb == null or not (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": false, "error": "not_owned"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd put_up:1005")
	if hb.mode == &"stabled" or hb.global_position.distance_to(door) > STABLE_NEAR_M:
		return {"ok": false, "error": "too_far"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd put_up:1007")
	if riding.has(slot):
		var r := dismount(slot, true)
		if not bool(r.get("ok", false)):
			return r
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd put_up:1011")
	hb.mode = &"stabled"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd put_up:1012")
	_stand_by(hb, door)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd put_up:1013")
	horse_stabled.emit(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd put_up:1014")
	return {"ok": true, "error": ""}


## Leads her out of that stable to the door.
func lead_out(slot: int, door: Vector3, horse_id: String = "bramble") -> void:
	var zzt := Time.get_ticks_usec()
	var hb := body(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd lead_out:1020")
	hb.mode = &"idle"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd lead_out:1021")
	hb.befriend(_actor(slot))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd lead_out:1022")
	_stand_by(hb, door)


## Stands her on clear ground by a door: the nearest of eight ways round it.
func _stand_by(hb: HorseBody, door: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	for d: float in [3.0, 4.5, 6.0, 8.0]:
		for k in 8:
			var p := door + Vector3(d, 0.0, 0.0).rotated(Vector3.UP, TAU * k / 8.0)
			hb.place(Vector3(p.x, terrain.ground_y(p.x, p.z), p.z), TAU * k / 8.0)
			if _clear_for(hb):
				return


## Leads her out of her stall to stand at the rail beside the player.
func saddle_horse(slot: int, horse_id: String = "bramble") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var hb := body(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd saddle_horse:1038")
	if hb == null or not (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": false, "error": "not_owned"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd saddle_horse:1040")
	if hb.mode != &"stabled" or not _at_home_stable(hb):
		return {"ok": false, "error": "not_stabled"}
	# mount-b: tied at the rail's right-hand ring, on the road side, her nose over the rail (it stands lower than her
	# head) and her body clear of the stable, the trough and the bale. (She used to be put 2.2 m to the side across
	# the rail's end, through the stable's side wall and the bale.)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd saddle_horse:1045")
	var yaw := float(stable.get("yaw", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd saddle_horse:1046")
	hb.mode = &"idle"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd saddle_horse:1047")
	show_horse(hb, true)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd saddle_horse:1048")
	for k: String in known_horses(slot):             # cloud WE: the stall she leaves is the next one's
		if body(slot, k).mode == &"stabled" and (owned.get(slot, {}) as Dictionary).has(k):
			_stall(body(slot, k))
			break
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd saddle_horse:1052")
	hb.befriend(_actor(slot))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd saddle_horse:1053")
	for at: Vector3 in TIE_SPOTS:
		hb.place(_stable_point(at), yaw + PI)
		if _clear_for(hb):
			break
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd saddle_horse:1057")
	if not _clear_for(hb):
		hb.place(_stable_point(TIE_SPOTS[0]), yaw + PI)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd saddle_horse:1059")
	return {"ok": true, "error": ""}


## Whether her body stands clear of the world's collision where she is (the valley's dressing can sit by the road).
func _clear_for(hb: HorseBody) -> bool:
	var zzt := Time.get_ticks_usec()
	if not hb.is_inside_tree():
		return true
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear_for:1066")
	var q := PhysicsShapeQueryParameters3D.new()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear_for:1067")
	var bx := BoxShape3D.new()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear_for:1068")
	bx.size = HorseBody.SOLID_BODY.size - Vector3(0.0, 0.1, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear_for:1069")
	q.shape = bx
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear_for:1070")
	q.collision_mask = 1
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear_for:1071")
	q.transform = hb.global_transform * Transform3D(Basis.IDENTITY, HorseBody.SOLID_BODY.get_center() + Vector3(0.0, 0.05, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear_for:1072")
	return hb.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# ------------------------------------------------------------------ interact, input, prompts

## The interact key for `slot`: dismount in the saddle, mount beside her, the stable's card at the rail. True when
## it was ours.
func try_interact(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if terrain == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd try_interact:1082")
	if riding.has(slot):
		if _passing(slot) and _place_beside() != "":
			body(slot, String(riding[slot])).rein_in = true
			return true
		dismount(slot)
		return true
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd try_interact:1088")
	var t := interact_target(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd try_interact:1089")
	match String(t.get("kind", "")):
		"mount":
			mount(slot, String(t["horse"]))
			return true
		"bags":
			_dealings().open_bags(host, slot, String(t["horse"]))   # cloud WE
			return true
		"card":
			open_stable_card(slot)
			return true
		"maud":
			return talk_to_master(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd try_interact:1101")
	return false


## mount-b: what the interact key reaches from where `slot` stands: {"kind": "mount" (with "horse"), "card" (the
## rail) or "maud", "distance_m"}, {} for nothing. The nearest wins, so a horse tied at the rail no longer hides the
## card from someone standing at the rail; Maud is talked to only when she is clearly nearer than the rail (the rail
## is where business is done), awake and in the yard.
## Cloud Z: what this system would answer the interact key with, unless the valley's own pick is nearer (ValleyKeyGate).
func interact_target(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := _own_interact_target(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd interact_target:1111")
	if not t.is_empty() and ValleyKeyGate.yields(host, float(t.get("distance_m", 0.0)), "horses"):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd interact_target:1113")
	return t


func _own_interact_target(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _own_interact_target:1118")
	if a == null or terrain == null or a.is_down():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _own_interact_target:1120")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _own_interact_target:1121")
	var best_d := INF
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _own_interact_target:1122")
	for hid: String in (owned.get(slot, {}) as Dictionary).keys():
		if bool(can_mount(slot, hid)["ok"]):
			var d := _reach(a.global_position, body(slot, hid))
			if d < best_d:
				best_d = d
				best = {"kind": "bags" if _at_bags(slot, hid, a.global_position) else "mount", "horse": hid, "distance_m": d}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _own_interact_target:1128")
	if not best.is_empty() and host != null and host.has_method(&"legacy_use"):      # left at the barrow's arch: the nearer of the two
		var by: Dictionary = host.call(&"legacy_use", a.global_position)
		if StringName(by.get("act", &"")) == &"barrow" and float(by["distance_m"]) < best_d:
			best = {}
			best_d = INF
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _own_interact_target:1133")
	if not stable.is_empty() and not AwayTown.is_away(host):   # cloud Y: Harrow's Stable is the home town's
		var dc := Vector2(a.global_position.x - stable_anchor().x, a.global_position.z - stable_anchor().z).length()
		if dc <= STABLE_REACH_M and dc < best_d:
			best_d = dc
			best = {"kind": "card", "distance_m": dc}
		if master_awake():
			var dm := Vector2(a.global_position.x - master_pos.x, a.global_position.z - master_pos.z).length()
			if dm <= ResidentTalk.TALK_REACH_M and absf(a.global_position.y - master_pos.y) < 2.5 and dm + 0.5 < best_d:
				best = {"kind": "maud", "distance_m": dm}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _own_interact_target:1142")
	return best


## Cloud WE: whether `p` is by her flank behind the saddle, where her saddlebags hang (at the shoulder he mounts).
func _at_bags(slot: int, horse_id: String, p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var b := _book()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _at_bags:1148")
	if b == null or not b.has_bags(slot, horse_id):
		return false
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _at_bags:1150")
	var hb := body(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _at_bags:1151")
	return (p - hb.global_position).dot(hb.forward()) < -HorseStock.rule("bags", "behind_m", 0.35)


## mount-b: opens a conversation with Maud through the valley's talk (WS3 ValleyTalk on Belorgard's people): her
## greeting by what she is doing, her own topics (data/ai/mounts.json stablemaster.talk), and the trade, which
## opens the stable's card. False when she is asleep or the valley has no talk.
func talk_to_master(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if host == null or not master_awake() or slot != int(host.get(&"local_slot")):
		return false
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd talk_to_master:1160")
	var t := ValleyTalk.of(host)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd talk_to_master:1161")
	var id := t.maud_person()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd talk_to_master:1162")
	if id == 0:
		return false
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd talk_to_master:1164")
	t.talking_key = MASTER_KEY
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd talk_to_master:1165")
	return not t.talk_to(id).is_empty()


## Maud's opening line by what her schedule has her doing now.
func master_greeting() -> String:
	var zzt := Time.get_ticks_usec()
	var talk: Dictionary = MountData.master().get("talk", {})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_greeting:1171")
	var act := String(master_entry_at(_clock_minute()).get("activity", ""))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_greeting:1172")
	return String((talk.get("greet", {}) as Dictionary).get(act, ScreenWords.w("valley.mounts.harrows_stable_what_can_i_do")))


## Her topics as menu rows (ids "maud:<topic>").
func master_topics() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_topics:1178")
	for t: Dictionary in (MountData.master().get("talk", {}) as Dictionary).get("topics", []):
		out.append({"id": "maud:" + String(t.get("id", "")), "label": String(t.get("label", ""))})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_topics:1180")
	if _dealings() != null:
		out.append_array(_dealings().maud_topics(host, _slot()))   # cloud WE: breeds, whose horses stand about, his own when she is gone
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_topics:1182")
	return out


## Her answer to topic `topic` for `slot`: {"lines": [String], "trade": bool}. Lines are taken in turn as the topic is
## asked again; "earn" is about the orientation's step (it takes the offer, as the card's "earn" does).
func master_answer(slot: int, topic: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var talk: Dictionary = MountData.master().get("talk", {})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_answer:1189")
	if _dealings() != null:
		var k := "%d:%s" % [slot, topic]
		var we := _dealings().maud_answer(host, slot, topic, int(talk_asked.get(k, 0)))
		if not we.is_empty():
			talk_asked[k] = int(talk_asked.get(k, 0)) + 1
			return we
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_answer:1195")
	if topic == "trade":
		return {"lines": [_topic_line(slot, talk, "trade")], "trade": true}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_answer:1197")
	if topic == "earn":
		var earn: Dictionary = talk.get("earn", {})
		if (owned.get(slot, {}) as Dictionary).has("bramble"):
			return {"lines": [String(earn.get("owned", ""))], "trade": false}
		choose(slot, "earn")
		var got := (owned.get(slot, {}) as Dictionary).has("bramble")
		return {"lines": [String(earn.get("given" if got else "how", ""))], "trade": false, "earned": got}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_answer:1204")
	return {"lines": [_topic_line(slot, talk, topic)], "trade": false}


func _topic_line(slot: int, talk: Dictionary, topic: String) -> String:
	var zzt := Time.get_ticks_usec()
	for t: Dictionary in talk.get("topics", []):
		if String(t.get("id", "")) != topic:
			continue
		var lines: Array = t.get("lines", [])
		if lines.is_empty():
			return ""
		var k := "%d:%s" % [slot, topic]
		var n := int(talk_asked.get(k, 0))
		talk_asked[k] = n + 1
		return String(lines[n % lines.size()])
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _topic_line:1218")
	return ""


func _unhandled_input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or terrain == null or not is_inside_tree():
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _unhandled_input:1224")
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _unhandled_input:1226")
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _unhandled_input:1228")
	if bool(host.get("_in_dungeon")):
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _unhandled_input:1230")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _unhandled_input:1231")
	if event.is_action_pressed(&"interact", false, true):
		if try_interact(slot):
			get_viewport().set_input_as_handled()
	elif InputMap.has_action(&"call_horse") and event.is_action_pressed(&"call_horse", false, true):
		call_horse(slot)
		get_viewport().set_input_as_handled()
	elif riding.has(slot) and event.is_action_pressed(&"cast_bolt", false, true):
		combat_refusals += 1
		combat_refused.emit(slot, &"cast")
		_toast(_refusal_line(slot))
		get_viewport().set_input_as_handled()


func _toast(line: String) -> void:
	var zzt := Time.get_ticks_usec()
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _toast:1247")
	last_toast = line
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _toast:1248")
	var h: Variant = host.get("hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _toast:1249")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


## Cloud Y (QA AUDIT_8): the place of the wild a rider passes ("" none). He reads its name; and while the horse still goes, the key
## slows her and asks, and only the next one sets him down.
const PASSING_MPS := 1.0

const BESIDE_MS := 250                # asked four times a second: a prompt is read, not measured, and all places are gone through
var _beside := ""
var _beside_at := -BESIDE_MS

func _place_beside() -> String:
	var zzt := Time.get_ticks_usec()
	var now := Time.get_ticks_msec()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_beside:1263")
	if now - _beside_at >= BESIDE_MS:
		_beside_at = now
		var pl := ValleyLife.of(host).provider("places") as ValleyPlaces if host is LivingValley else null
		_beside = pl.place_beside(host, host.player_actor.global_position) if pl != null and host.player_actor != null else ""
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _place_beside:1267")
	return _beside


func _passing(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var hb := body(slot, String(riding[slot]))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _passing:1272")
	return hb != null and absf(hb.speed) > PASSING_MPS


## The prompt the local player should read now ("" none): "[@interact] Dismount", "[@interact] Mount Bramble".
## The marker names the action; the HUD draws the key the player has bound to it (UiKeyCap.marker_cap).
func prompt_for(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if riding.has(slot):
		var by := _place_beside()
		return "[@interact] %s" % (MountData.prompt("dismount") if by == "" else MountData.prompt("rein_in" if _passing(slot) else "dismount_at").replace("{place}", by))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd prompt_for:1281")
	var t := interact_target(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd prompt_for:1282")
	match String(t.get("kind", "")):
		"mount":
			return "[@interact] %s%s" % [_horse_line(slot, "mount", String(t["horse"])), _keep_tag(slot, String(t["horse"]))]
		"bags":
			return "[@interact] %s" % HorseStock.word("horse", "bags", HorseStock.vars_of(String(t["horse"])))
		"card":
			return "[@interact] %s" % String(MountData.stable().get("name", ScreenWords.w("valley.mounts.the_stable")))
		"maud":
			return "[@interact] %s" % MountData.prompt("talk_maud")
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd prompt_for:1291")
	return ""


func _sync_prompt() -> void:
	var zzt := Time.get_ticks_usec()
	var txt := prompt_for(_slot())
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _sync_prompt:1296")
	_prompt_owned = ValleyKeyGate.put_words(host, txt, last_prompt, _prompt_owned)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _sync_prompt:1297")
	last_prompt = txt


func _clear_prompt() -> void:
	var zzt := Time.get_ticks_usec()
	if not _prompt_owned:
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear_prompt:1303")
	_prompt_owned = false
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear_prompt:1304")
	var h: Variant = host.get("hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clear_prompt:1305")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"clear_prompt"):
		(h as Object).call(&"clear_prompt")


# ------------------------------------------------------------------ the stable's card

func open_stable_card(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_card_slot = slot
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd open_stable_card:1313")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "StableCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd open_stable_card:1319")
	_card.bind(host.get("hud_orchestrator"), slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd open_stable_card:1320")
	_present_card({})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd open_stable_card:1321")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


## mount-b: whether Maud is up and about (her schedule has her somewhere in the yard, not asleep in the loft). She
## trades only then.
func master_awake() -> bool:
	var zzt := Time.get_ticks_usec()
	return not AwayTown.is_away(host) and String(master_entry_at(_clock_minute()).get("at", "")) != ""


func card_choices(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var hid := "bramble"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd card_choices:1333")
	var hname := String(MountData.horse(hid).get("name", ScreenWords.w("valley.mounts.bramble")))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd card_choices:1334")
	var price := price_cp(hid)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd card_choices:1335")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd card_choices:1336")
	var awake := master_awake()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd card_choices:1337")
	var shut := MountData.line("shut_hint")
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd card_choices:1338")
	if not (owned.get(slot, {}) as Dictionary).has(hid):
		var sess := _session()
		var have := sess.surfaces.coin_of(slot) if (sess != null and sess.surfaces != null and sess.surfaces.has_player(slot)) else 0
		out.append({"id": "buy", "text": ScreenWords.w("valley.mounts.buy", {"hname": hname, "money": VoiceWords.money(price)}),
			"hint": shut if not awake else ((ScreenWords.w("valley.mounts.your_purse_holds", {"money": VoiceWords.money(have)})) if have >= price else (ScreenWords.w("valley.mounts.your_purse_holds_she_costs", {"money": VoiceWords.money(have), "price": int(price)}))),
			"enabled": awake and have >= price})
		if quest_offer.has(slot):
			out.append({"id": "earn", "text": String(quest_offer[slot]), "hint": ScreenWords.w("valley.mounts.maud_may_have_work_that_would") if awake else shut, "enabled": awake})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd card_choices:1346")
	for h: Variant in (owned.get(slot, {}) as Dictionary):      # cloud WE: a row for each of his (the first horse's ids stay as they were)
		var id := String(h)
		var tail := "" if id == hid else ":" + id
		var nm := String(MountData.horse(id).get("name", id))
		var hb := body(slot, id)
		if hb == null or is_gone(slot, id):
			continue
		if hb.mode == &"stabled" and _at_home_stable(hb):
			out.append({"id": "saddle" + tail, "text": ScreenWords.w("valley.mounts.saddle", {"hname": nm}), "hint": ScreenWords.w("valley.mounts.she_is_led_out_to_the_rail") if awake else ScreenWords.w("valley.mounts.you_lead_her_out_yourself_maud"), "enabled": true})
		else:
			var near := hb.global_position.distance_to(stable_anchor()) <= STABLE_NEAR_M
			out.append({"id": "stable" + tail, "text": ScreenWords.w("valley.mounts.stable", {"hname": nm}), "hint": (ScreenWords.w("valley.mounts.maud_rubs_her_down_and_feeds") if awake else ScreenWords.w("valley.mounts.you_bed_her_down_yourself_maud")) if near else ScreenWords.w("valley.mounts.bring_her_to_the_yard_first"), "enabled": near})
		out.append_array(_keep_rows(slot, id, awake))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd card_choices:1359")
	out.append_array(ValleyHorseFetch.rows(self, slot, stable_anchor(), awake, shut))      # cloud W: one that is out of his reach is brought
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd card_choices:1360")
	if _dealings() != null:
		out.append_array(_dealings().stable_rows(host, slot, awake, shut))   # cloud WE: the others for sale, saddlebags, one bought back
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd card_choices:1362")
	if awake:
		out.append({"id": "talk", "text": ScreenWords.w("valley.mounts.talk_with", {"name": String(MountData.master().get("name", ScreenWords.w("valley.mounts.maud")))}), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd card_choices:1364")
	var gear := ValleySaddle.find(host)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd card_choices:1365")
	if gear != null and owns_horse(slot):
		var row := gear.stable_card_row(slot)            # lane N water: tack and gear
		if not gear.owns_item(slot, "war_saddle"):
			row["hint"] = MountData.line("war_saddle_hint").format({"price": int(MountGear.item("war_saddle").get("price_cp", 0))})
		out.append(row)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd card_choices:1370")
	out.append({"id": "leave", "text": ScreenWords.w("valley.land.leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd card_choices:1371")
	return out


func _present_card(notice: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := _card_slot
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _present_card:1376")
	var hid := "bramble"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _present_card:1377")
	master_entry = master_entry_at(_clock_minute())
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _present_card:1378")
	var body_line := MountData.line("asleep") if String(master_entry.get("at", "x")) == "" else \
		(MountData.line("sell") if not (owned.get(slot, {}) as Dictionary).has(hid) else MountData.line("greet"))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _present_card:1380")
	var facts: Array = [{"k": ScreenWords.w("valley.mounts.horse"), "v": ScreenWords.w("valley.mounts.a_bay_mare", {"name": String(MountData.horse(hid).get("name", ""))})},
		{"k": ScreenWords.w("valley.mounts.price"), "v": VoiceWords.money(price_cp(hid))}]
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _present_card:1382")
	var kept := own_horse_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _present_card:1383")
	if kept != "" and keeps():
		hid = kept
		var kr := keep_of(slot, hid)
		facts = [{"k": ValleyHorseKeep.word("fact_belly", {"name": String(MountData.horse(hid).get("name", ""))}), "v": ValleyHorseKeep.word("v_" + ValleyHorseKeep.belly_word(kr))},
			{"k": ValleyHorseKeep.word("fact_shoes"), "v": ValleyHorseKeep.word("s_" + ValleyHorseKeep.shoe_word(kr))}]
		if int(kr["owed"]) > 0:
			facts.append({"k": ValleyHorseKeep.word("fact_slate"), "v": VoiceWords.money(int(kr["owed"]))})
		if String(master_entry.get("at", "x")) != "":
			body_line = ValleyHorseKeep.word("slate_full") if int(kr["owed"]) >= ValleyHorseKeep.num("slate_max_cp") else body_line + " " + ValleyHorseKeep.word("keep")
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _present_card:1392")
	_card.present({
		"title": String(MountData.stable().get("name", ScreenWords.w("valley.mounts.harrows_stable"))),
		"subtitle": ScreenWords.w("valley.mounts.stablemaster", {"name": String(MountData.master().get("name", ""))}),
		"body": body_line,
		"facts": facts,
		"notice": notice,
		"choices": card_choices(slot),
		"show_hints": true,
		"realm_material": "forge_iron",
	})


func choose(slot: int, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd choose:1406")
	if choice_id.get_slice(":", 0) in ["buy", "earn", "shoe", "settle", "fetch", "fetchpay"] and not master_awake():
		return {"ok": false, "error": "closed", "line": MountData.line("asleep")}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd choose:1408")
	if choice_id.begins_with("horse_") and _dealings() != null:
		return _dealings().stable_choice(host, slot, choice_id)      # cloud WE
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd choose:1410")
	var hid := choice_id.get_slice(":", 1) if choice_id.contains(":") else "bramble"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd choose:1411")
	match choice_id.get_slice(":", 0):
		"buy":
			out = buy_horse(slot)
			out["line"] = MountData.line("bought") if bool(out.get("ok", false)) else MountData.line("short")
		"earn":
			quest_offer_taken.emit(slot, "bramble")
			out = {"ok": true, "line": ""}
		"stable":
			out = stable_horse(slot, hid)
			out["line"] = MountData.line("stable") if bool(out.get("ok", false)) else String(out.get("line", ""))
		"saddle":
			out = saddle_horse(slot, hid)
			out["line"] = MountData.line("saddle") if bool(out.get("ok", false)) else ""
			if bool(out["ok"]) and int(keep_of(slot, hid)["owed"]) > 0 and keeps() and master_awake():
				out["line"] = String(out["line"]) + " " + String(settle_slate(slot, hid).get("line", ""))
		"fetch":
			out = ValleyHorseFetch.send(self, slot, hid, stable_anchor(), String(MountData.stable().get("name", "")), true, master_awake())
		"fetchpay":
			out = ValleyHorseFetch.pay(self, slot)
		"shoe":
			out = shoe_horse(slot, hid)
		"settle":
			out = settle_slate(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd choose:1434")
	return out


func _on_card_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_card_choice:1441")
	if choice_id == "talk":
		_card.dismiss()
		talk_to_master(_card_slot)
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_card_choice:1445")
	if choice_id == "gear" and ValleySaddle.find(host) != null:
		_card.dismiss()
		ValleySaddle.find(host).open_card(_card_slot)   # lane N water: the gear card
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_card_choice:1449")
	var out := choose(_card_slot, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_card_choice:1450")
	if bool(out.get("card", false)):
		return                                # cloud WE: another card stands in its place
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_card_choice:1452")
	if choice_id == "earn" or (bool(out.get("ok", false)) and choice_id.get_slice(":", 0) in ["saddle", "stable"]):
		_card.dismiss()
		_toast(String(out.get("line", "")))
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _on_card_choice:1456")
	_present_card({"title": ScreenWords.w("valley.mounts.harrows_stable"), "text": String(out.get("line", ""))})


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ the stablemaster

func _clock_minute() -> int:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = host.get("ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clock_minute:1468")
	if ai is AiDirector and (ai as AiDirector).clock != null:
		return (ai as AiDirector).clock.minute_of_day()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _clock_minute:1470")
	return 12 * 60


## Maud's schedule entry at `minute` (data/ai/mounts.json stablemaster.schedule).
static func master_entry_at(minute: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for e_v: Variant in (MountData.master().get("schedule", []) as Array):
		var e := e_v as Dictionary
		if AiData.in_window(minute, AiData.parse_hm(String(e["from"])), AiData.parse_hm(String(e["to"]))):
			return e
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_entry_at:1479")
	return {}


func stablemaster_pos() -> Vector3:
	var zzt := Time.get_ticks_usec()
	return master_pos


func _build_master() -> void:
	var zzt := Time.get_ticks_usec()
	master_entry = master_entry_at(_clock_minute())
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1488")
	var at := String(master_entry.get("at", "master"))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1489")
	master_pos = stable.get(at if at != "" else "stall_l", stable.get("master", Vector3.ZERO))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1490")
	if not visuals:
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1492")
	var m := MountData.master()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1493")
	var lk: Dictionary = m.get("look", {})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1494")
	var person := {person_seed = 7919 * 31 + 4421, lineage_seed = AiData.key_id(String(m.get("key", "maud_harrow"))) & 0xFFFF,
		culture = &"hearthfolk", role = StringName(String(lk.get("role", "commoner"))), wealth = StringName(String(lk.get("wealth", "common"))),
		sex = StringName(String(lk.get("sex", "f"))), age_band = StringName(String(lk.get("age_band", "adult")))}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1497")
	var ctx := {culture = &"hearthfolk", wealth = person.wealth, variety = 1.0, gore = "off"}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1498")
	var d := CrowdRigFactory._describe(person, ctx)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1499")
	var sm := ShaderMaterial.new()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1500")
	sm.shader = ResourceLoader.load("res://shaders/voxel.gdshader") as Shader
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1501")
	var gm := ShaderMaterial.new()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1502")
	gm.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader") as Shader
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1503")
	var rig := CrowdRig.from_desc(d["desc"], sm, gm)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1504")
	rig.name = "Stablemaster_" + String(m.get("key", "maud_harrow"))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1505")
	rig.set_meta(&"speaker", String(m.get("speaker", "")))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1506")
	add_child(rig)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1507")
	master_rig = rig
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1508")
	_master_anim = RigAnimator.new(RigWorld.style())
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _build_master:1509")
	_master_anim.on_floor = true


## mount-b: the way from `from` to `to` (world) that keeps to the open front: out of a stall by the gap between its
## front posts nearest her, along the yard line, in by the gap nearest where she is going; never through a post, a wall
## or the partition. Waypoints on the ground, `to` last.
func master_route(from: Vector3, to: Vector3) -> Array[Vector3]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Vector3] = []
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_route:1517")
	var xf: Transform3D = stable.get("xf", Transform3D.IDENTITY)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_route:1518")
	var inv := xf.affine_inverse()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_route:1519")
	var a := inv * from / S
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_route:1520")
	var b := inv * to / S
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_route:1521")
	var a_in := a.z < 0.0 and absf(a.x) < 34.0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_route:1522")
	var b_in := b.z < 0.0 and absf(b.x) < 34.0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_route:1523")
	if a_in and b_in and signf(a.x) == signf(b.x):
		out.append(to)                   # within one stall (the partition is the only wall inside)
		return out
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_route:1526")
	if a_in:
		var da := _door_x(a.x)
		out.append(_stable_point(Vector3(da, 0.0, STALL_IN_Z)))
		out.append(_stable_point(Vector3(da, 0.0, YARD_Z)))
	elif a.z < 14.0:
		out.append(_stable_point(Vector3(a.x, 0.0, YARD_Z)))   # onto the yard line first (clear of the posts)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_route:1532")
	if b_in:
		var db := _door_x(b.x)
		out.append(_stable_point(Vector3(db, 0.0, YARD_Z)))
		out.append(_stable_point(Vector3(db, 0.0, STALL_IN_Z)))
	elif b.z < 14.0:
		out.append(_stable_point(Vector3(b.x, 0.0, YARD_Z)))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_route:1538")
	out.append(to)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd master_route:1539")
	return out


## The gap into the stall on `x`'s side of the partition nearest `x`.
static func _door_x(x: float) -> float:
	var zzt := Time.get_ticks_usec()
	var best := INF
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _door_x:1545")
	for d: float in STALL_DOORS:
		if (d < 0.0) == (x < 0.0) and absf(d - x) < absf(best - x):
			best = d
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _door_x:1548")
	return best


func _tick_master(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	master_entry = master_entry_at(_clock_minute())
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1553")
	var at := String(master_entry.get("at", "")) if not AwayTown.is_away(host) else ""
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1554")
	var goal := at if at != "" else "stall_l"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1555")
	var target: Vector3 = stable.get(goal + "_groom", stable.get(goal, master_pos))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1556")
	if goal != _master_goal or master_path.is_empty():
		_master_goal = goal
		master_path = master_route(master_pos, target)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1559")
	var spd := 0.0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1560")
	var to := Vector3.ZERO
	# She stops what she is doing to talk (and faces the player, below).
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1562")
	var vt := host.get_node_or_null(ValleyTalk.NODE_NAME) as ValleyTalk if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1563")
	var held := vt != null and vt.is_open() and vt.talking_key == MASTER_KEY
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1564")
	var left := 0.0 if held else dt * 1.3
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1565")
	while not master_path.is_empty() and left > 0.0:
		var wp: Vector3 = master_path[0]
		to = Vector3(wp.x - master_pos.x, 0.0, wp.z - master_pos.z)
		if to.length() <= 0.15:
			if master_path.size() == 1:
				break
			master_path.remove_at(0)
			continue
		spd = 1.3
		var step := minf(to.length(), left)
		master_pos += to.normalized() * step
		left -= step
		master_pos.y = terrain.ground_y(master_pos.x, master_pos.z)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1578")
	if at == "":
		# Asleep in the loft: she is not drawn and goes straight to where she wakes.
		master_pos = target
		master_path.clear()
		spd = 0.0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1583")
	if master_rig == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1585")
	master_rig.visible = at != ""
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1586")
	master_rig.position = master_pos
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1587")
	if spd > 0.0:
		master_rig.rotation.y = atan2(to.x, to.z)
	else:
		var a := _actor(_slot())
		if a != null:
			var lk := a.global_position - master_pos
			master_rig.rotation.y = atan2(lk.x, lk.z)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1594")
	_master_anim.speed = spd
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1595")
	_master_anim.local_vel = Vector3(0.0, 0.0, spd)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_master:1596")
	(master_rig as VoxelRig).set_pose(_master_anim.evaluate(dt))


# ------------------------------------------------------------------ the world around a rider

func _physics_process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if terrain == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _physics_process:1604")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _physics_process:1605")
	if riding.has(slot):
		var a := _actor(slot)
		var hb := body(slot, String(riding[slot]))
		if a == null or hb == null or a.carrier != hb or a.is_down() or a.dead:
			# The body was replaced (respawn, hamlet rebuild) or fell: out of the saddle.
			riding.erase(slot)
			if hb != null:
				hb.rider = null
				hb.mode = &"idle"
			_restore_camera(slot)
		else:
			_react_residents(hb)
			_ridden(slot, String(riding[slot]), hb, dt)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _physics_process:1618")
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _physics_process:1619")
	if _accum >= TICK_S:
		var step := _accum
		_accum = 0.0
		_tick_master(step)
		_tick_keep()
		_apply_rider_skill(slot)
		for k: Variant in _remark_cool.keys():
			_remark_cool[k] = float(_remark_cool[k]) - step


## prod-first-look: the lantern on the stable's bracket (rendering/hung_lantern.gd), lit with the village's windows.
func _hang_lantern(xf: Transform3D) -> void:
	var zzt := Time.get_ticks_usec()
	_lantern = HungLanternT.new()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _hang_lantern:1632")
	_lantern.hang(self, "StableLantern", xf * (LANTERN_AT * S), xf.basis, {"energy": 1.9})


func _burn_lantern() -> void:
	var zzt := Time.get_ticks_usec()
	var rig: Variant = host.get(&"atmosphere_rig") if _lantern != null and is_instance_valid(_lantern) and host != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _burn_lantern:1637")
	if rig is AtmosphereRig and is_instance_valid(rig):
		_lantern.burn(WeatherActs.lamp_hour(host, (rig as AtmosphereRig).get_hour()))


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_burn_lantern()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _process:1643")
	_drive_camera(_slot(), dt)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _process:1644")
	if terrain != null:
		_sync_prompt()      # every frame, after the body has moved: the words never lag the key (ValleyKeyGate.put_words)


func _residents() -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = host.get("ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _residents:1650")
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		return (ai as AiDirector).residents
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _residents:1652")
	return null


## Belorgard's people step out of a horse's way (wider than they do for a walker) and some say something about it.
func _react_residents(hb: HorseBody) -> void:
	var zzt := Time.get_ticks_usec()
	var res := _residents()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _react_residents:1658")
	if res == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _react_residents:1660")
	var hp := Vector2(hb.global_position.x, hb.global_position.z)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _react_residents:1661")
	var fwd := Vector2(hb.forward().x, hb.forward().z)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _react_residents:1662")
	var mw := MountData.rf("make_way_m", 2.8)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _react_residents:1663")
	var rm := MountData.rf("remark_m", 5.0)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _react_residents:1664")
	var moving := absf(hb.speed) > 0.5
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _react_residents:1665")
	for a: ValleyResidents.Agent in res.agents:
		if a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK:
			continue
		if res.external_hold.has(a.eid):
			continue
		var here := Vector2(a.pos.x, a.pos.z)
		# Distance to her body line, not her middle: chest and rump both need room.
		var q := Geometry2D.get_closest_point_to_segment(here, hp - fwd * HorseBody.BODY_HALF, hp + fwd * HorseBody.BODY_HALF)
		var d := here - q
		var dist := d.length()
		if dist < mw and a.seat_id == "":
			var away := d / dist if dist > 0.01 else Vector2(-fwd.y, fwd.x)
			a.aside.shove = a.aside.at + away * (mw - dist)      # they step there themselves (StepAside)
			a.aside.shove_s = 0.15
			make_way_pushes += 1
		if moving and dist < rm and float(_remark_cool.get(a.eid, 0.0)) <= 0.0:
			_remark_cool[a.eid] = MountData.rf("remark_every_s", 9.0)
			var minute := res.clock.minute_of_day() if res.clock != null else 0
			if RealmRng.draw_chance(res.world_seed, a.eid, RealmRng.STREAM_CNT_TEXT, minute, 0x4D0 + (int(a.t) & 0xFF), MountData.rf("remark_chance", 0.45)):
				_remark(res, a, hb)


func _remark(res: ValleyResidents, a: ValleyResidents.Agent, hb: HorseBody) -> void:
	var zzt := Time.get_ticks_usec()
	var fast := hb.gait == &"canter" or hb.gait == &"gallop"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _remark:1689")
	var lines := MountData.remarks(fast)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _remark:1690")
	if lines.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _remark:1692")
	var line := String(lines[posmod(a.eid + remarks_said, lines.size())])
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _remark:1693")
	remarks_said += 1
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _remark:1694")
	last_remark = "%s: %s" % [a.speaker, line]
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _remark:1695")
	if res.gate != null:
		var listener := hb.global_position
		res.gate.say(a.speaker, line, {"speaker_pos": a.pos, "listener_pos": listener, "listener_forward": hb.forward(),
			"priority": AmbientBarkGate.PRIORITY_BARK, "head_node": a.rig if (a.drawn and a.rig != null) else null,
			"head_height": a.rig.height if a.rig != null else 1.7})


# ------------------------------------------------------------------ the camera in the saddle

## Third person: the boom, pivot and FOV ease toward the gait's numbers (data gaits[].cam); first person needs
## nothing: the eye rides in the rider's head. Restored on dismount.
func _drive_camera(slot: int, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if not riding.has(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _drive_camera:1709")
	var ctrl: Variant = host.get("player_ctrl") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _drive_camera:1710")
	if not (ctrl is PlayerController) or not is_instance_valid(ctrl):
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _drive_camera:1712")
	var pc := ctrl as PlayerController
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _drive_camera:1713")
	var hb := body(slot, String(riding[slot]))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _drive_camera:1714")
	if hb == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _drive_camera:1716")
	var cam: Array = MountData.gait(hb.gait).get("cam", [5.2, 1.5, 0.0])
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _drive_camera:1717")
	var k := 1.0 - exp(-3.0 * maxf(dt, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _drive_camera:1718")
	pc.tp_distance = lerpf(pc.tp_distance, float(cam[0]), k)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _drive_camera:1719")
	pc.tp_height = lerpf(pc.tp_height, float(cam[1]), k)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _drive_camera:1720")
	pc.tp_fov_offset = lerpf(pc.tp_fov_offset, 0.0 if pc.motion_reduction else float(cam[2]), k)


## The camera numbers the gait asks for (tests).
static func camera_for(gait: StringName) -> Array:
	var zzt := Time.get_ticks_usec()
	return MountData.gait(gait).get("cam", [5.2, 1.5, 0.0])


func _restore_camera(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var saved: Variant = _cam_saved.get(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _restore_camera:1730")
	_cam_saved.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _restore_camera:1731")
	var ctrl: Variant = host.get("player_ctrl") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _restore_camera:1732")
	if saved is Dictionary and ctrl is PlayerController and is_instance_valid(ctrl):
		var pc := ctrl as PlayerController
		pc.tp_distance = float((saved as Dictionary)["dist"])
		pc.tp_height = float((saved as Dictionary)["height"])
		pc.tp_fov_offset = float((saved as Dictionary)["fov"])


# ------------------------------------------------------------------ lane N: her keep (ValleyHorseKeep)

var _keep: Dictionary = {}           # "slot:horse" -> ValleyHorseKeep record
var _wear_carry: Dictionary = {}     # "slot:horse" -> {m}: the part of a metre not yet worn off
var last_keep: Dictionary = {}       # the last day's turn (tests)


## Whether she costs anything to keep: not with player.needs = off.
func keeps() -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd keeps:1749")
	return s != null and s.player_needs_mode != NeedsSim.MODE_OFF


func _today() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _today:1754")
	return int(s.chronicle.call(&"get_tick")) / 1440 if (s != null and s.chronicle != null) else 0


func keep_of(slot: int, horse_id: String = "bramble") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var k := "%d:%s" % [slot, horse_id]
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd keep_of:1759")
	if not _keep.has(k):
		_keep[k] = ValleyHorseKeep.fresh(_today())
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd keep_of:1761")
	return _keep[k]


## Where she stands as her food goes: "stall", "grass" (open turf round her, out of town) or "bare".
func pasture(hb: HorseBody) -> String:
	var zzt := Time.get_ticks_usec()
	if hb.mode == &"stabled":
		return "stall"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd pasture:1768")
	var p := hb.global_position
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd pasture:1769")
	if not AwayTown.is_away(host) and world != null and world.landscape != null:
		var cross: Variant = world.landscape.landmarks.get("market_cross", null)
		if cross is Vector3 and Vector2((cross as Vector3).x - p.x, (cross as Vector3).z - p.z).length() < float(ValleyHorseKeep.cfg().get("town_m", 45.0)):
			return "bare"
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd pasture:1773")
	var turf := 0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd pasture:1774")
	for i in 12:
		var a := TAU * float(i) / 12.0
		var q := p + Vector3(sin(a), 0.0, cos(a)) * (3.0 if i % 2 == 0 else 7.0)
		q.y = terrain.ground_y(q.x, q.z)
		if ground_kind(q, terrain.on_road(q.x, q.z)) == &"turf":
			turf += 1
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd pasture:1780")
	return "grass" if turf >= 5 else "bare"


func _winter() -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _winter:1785")
	var ws: Variant = s.get(&"weather_sim") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _winter:1786")
	return ws is WeatherClimateSim and String((ws as WeatherClimateSim).season).to_lower() == "winter"


## The days since her keep was last looked at, a day at a time (each frame of the slow tick: nothing to do on most).
func _tick_keep() -> void:
	var zzt := Time.get_ticks_usec()
	var today := _today()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _tick_keep:1792")
	for sk: Variant in owned:
		for hk: Variant in (owned[sk] as Dictionary):
			var slot := int(sk)
			var hid := String(hk)
			var rec := keep_of(slot, hid)
			var hb := body(slot, hid)
			if hb == null:
				continue
			ValleyHorseFetch.tick(self, slot, hid, hb)
			var his := not is_gone(slot, hid) and String((owned[sk] as Dictionary)[hk]) != TAKEN      # stolen from him, or another's: nobody bills him, and she is found as she was
			if today > int(rec["day"]):
				if keeps() and his:
					_keep_days(slot, hid, hb, rec, today)
				rec["day"] = today
			elif today < int(rec["day"]):
				rec["day"] = today
			var e := ValleyHorseKeep.effect(rec) if keeps() else {"speed": 1.0, "drain": 1.0}
			hb.keep_speed = float(e["speed"])
			hb.keep_drain = float(e["drain"]) * ValleyPlaces.felt(host, slot, "mount")
			hb.uneasy = keeps() and ValleyHorseKeep.belly_word(rec) == "hungry"


func _keep_days(slot: int, hid: String, hb: HorseBody, rec: Dictionary, today: int) -> void:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_days:1816")
	var has := sess != null and sess.surfaces != null and sess.surfaces.has_player(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_days:1817")
	var paid := 0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_days:1818")
	var said := ""
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_days:1819")
	for d in range(maxi(int(rec["day"]) + 1, today - 59), today + 1):
		var r := ValleyHorseKeep.turn(rec, d, pasture(hb), _winter(), sess.surfaces.goods_of(slot, &"grain") if has else 0, sess.surfaces.coin_of(slot) if has else 0)
		last_keep = r
		if int(r["grain"]) > 0:
			sess.surfaces.credit_goods(slot, &"grain", -int(r["grain"]))
		if int(r["coin"]) > 0:
			sess.surfaces.credit_coin(slot, -int(r["coin"]))
			paid += int(r["coin"])
		if String(r["said"]) != "":
			said = String(r["said"])
		if bool(r["home"]):
			if riding.has(slot) or stable.is_empty():
				rec["told"] = 1                     # not from under him: she waits till he is off her back
				said = "hungry"
			else:
				_stall(hb)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_days:1835")
	if has and sess.purse != null:
		sess.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_days:1837")
	if said != "":
		_keep_tell(slot, hid, ValleyHorseKeep.word(said))
	elif paid > 0:
		_keep_tell(slot, hid, ValleyHorseKeep.word("boy", {"price": VoiceWords.money(paid)}))


## A word about her, in the journal and to the local player.
func _keep_tell(slot: int, hid: String, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if slot == _slot():
		_toast(text)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_tell:1847")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_tell:1848")
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": "horse", "title": String(MountData.horse(hid).get("name", "")), "body": text})
		s.surfaces.flush()


## Her shoes wear under him; when one works loose or is cast he hears of it at once.
func _ridden(slot: int, hid: String, hb: HorseBody, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if not keeps() or absf(hb.speed) < 0.05:
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _ridden:1857")
	var k := "%d:%s" % [slot, hid]
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _ridden:1858")
	if not _wear_carry.has(k):
		_wear_carry[k] = {}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _ridden:1860")
	if ValleyHorseKeep.wear(keep_of(slot, hid), absf(hb.speed) * dt, hb.on_road, _wear_carry[k]):
		_keep_tell(slot, hid, ValleyHorseKeep.word(ValleyHorseKeep.shoe_word(keep_of(slot, hid))))


## In the saddle she lets him know what she lacks (once a day), with a snort.
func _keep_says(slot: int, hid: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not keeps():
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_says:1868")
	var rec := keep_of(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_says:1869")
	var what := ValleyHorseKeep.belly_word(rec)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_says:1870")
	what = what if what != "" else ValleyHorseKeep.shoe_word(rec)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_says:1871")
	if what == "" or int(rec["nag"]) == _today():
		return
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_says:1873")
	rec["nag"] = _today()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_says:1874")
	_toast(ValleyHorseKeep.word(what))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_says:1875")
	var hb := body(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_says:1876")
	if hb != null:
		play_mount(&"horse_snort_1", hb.global_position + hb.forward() * 1.3 + Vector3(0.0, 1.5, 0.0), slot, -4.0, 20.0, 0.9)


func _keep_tag(slot: int, hid: String) -> String:
	var zzt := Time.get_ticks_usec()
	if not keeps():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_tag:1883")
	var rec := keep_of(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_tag:1884")
	var what := ValleyHorseKeep.belly_word(rec)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_tag:1885")
	what = what if what != "" else ValleyHorseKeep.shoe_word(rec)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_tag:1886")
	return " (%s)" % ValleyHorseKeep.word("tag_" + what) if what != "" else ""


## The stable card's rows about her keep: shoes once they are half gone, the slate while there is anything on it.
func _keep_rows(slot: int, hid: String, awake: bool) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_rows:1892")
	if not keeps() or is_gone(slot, hid) or String((owned.get(slot, {}) as Dictionary).get(hid, "")) == TAKEN:
		return out
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_rows:1894")
	var tail := "" if hid == "bramble" else ":" + hid
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_rows:1895")
	var rec := keep_of(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_rows:1896")
	var hb := body(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_rows:1897")
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_rows:1898")
	var have := sess.surfaces.coin_of(slot) if sess.surfaces != null and sess.surfaces.has_player(slot) else 0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_rows:1899")
	var hname := String(MountData.horse(hid).get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_rows:1900")
	if int(rec["shoes"]) < ValleyHorseKeep.num("offer_below_m"):
		var price := ValleyHorseKeep.num("shoes_cp")
		var near := hb != null and (hb.mode == &"stabled" or hb.global_position.distance_to(stable_anchor()) <= STABLE_NEAR_M)
		out.append({"id": "shoe" + tail, "text": ValleyHorseKeep.word("shoe", {"name": hname, "price": VoiceWords.money(price)}), "enabled": awake and near and have >= price,
			"hint": MountData.line("shut_hint") if not awake else (ScreenWords.w("valley.mounts.bring_her_to_the_yard_first") if not near else (ValleyHorseKeep.word("shoe_hint") if have >= price
				else ValleyHorseKeep.word("shoe_short", {"price": VoiceWords.money(price), "have": VoiceWords.money(have)})))})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_rows:1906")
	if int(rec["owed"]) > 0:
		out.append({"id": "settle" + tail, "text": ValleyHorseKeep.word("settle", {"price": VoiceWords.money(int(rec["owed"]))}), "enabled": awake and have > 0,
			"hint": ValleyHorseKeep.word("settle_hint", {"n": int(rec["owed"]) / maxi(1, ValleyHorseKeep.num("stable_day_cp"))}) if awake else MountData.line("shut_hint")})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_rows:1909")
	return out


func _keep_pay(slot: int, cp: int) -> void:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_pay:1914")
	sess.surfaces.credit_coin(slot, -cp)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_pay:1915")
	if sess.purse != null:
		sess.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_pay:1917")
	var deeds: Variant = sess.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _keep_pay:1918")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)


func shoe_horse(slot: int, horse_id: String = "bramble") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var row: Array = _keep_rows(slot, horse_id, master_awake()).filter(func(r: Dictionary) -> bool: return String(r["id"]).get_slice(":", 0) == "shoe")
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd shoe_horse:1924")
	if not owns_horse(slot) or row.is_empty() or not bool((row[0] as Dictionary)["enabled"]):
		return {"ok": false, "error": "not_now", "line": String((row[0] as Dictionary)["hint"]) if not row.is_empty() else ""}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd shoe_horse:1926")
	_keep_pay(slot, ValleyHorseKeep.num("shoes_cp"))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd shoe_horse:1927")
	keep_of(slot, horse_id)["shoes"] = ValleyHorseKeep.num("shoes_m")
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd shoe_horse:1928")
	return {"ok": true, "error": "", "paid": ValleyHorseKeep.num("shoes_cp"), "line": ValleyHorseKeep.word("shod")}


## Pays what the purse can of Maud's slate.
func settle_slate(slot: int, horse_id: String = "bramble") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec := keep_of(slot, horse_id)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd settle_slate:1934")
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd settle_slate:1935")
	var cp := mini(int(rec["owed"]), sess.surfaces.coin_of(slot)) if sess != null and sess.surfaces != null else 0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd settle_slate:1936")
	if cp <= 0:
		return {"ok": false, "error": "nothing", "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd settle_slate:1938")
	_keep_pay(slot, cp)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd settle_slate:1939")
	rec["owed"] = int(rec["owed"]) - cp
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd settle_slate:1940")
	var left := int(rec["owed"])
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd settle_slate:1941")
	return {"ok": true, "error": "", "paid": cp, "line": ValleyHorseKeep.word("settled", {"price": VoiceWords.money(cp)}) if left == 0
		else ValleyHorseKeep.word("settled_part", {"price": VoiceWords.money(cp), "left": VoiceWords.money(left)})}


# ------------------------------------------------------------------ saving

## The slot's horses as ValleyMountSave records (positions coarse: whole centimetres, on the ground under them).
func capture_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var horses: Array = []
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd capture_slot:1950")
	var mine: Dictionary = owned.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd capture_slot:1951")
	var ids := mine.keys()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd capture_slot:1952")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd capture_slot:1953")
	for hid: Variant in ids:
		var hb := body(slot, String(hid))
		if hb == null:
			continue
		var st := String(horse_state(slot, String(hid))["state"])
		var p := hb.global_position
		var xc := roundi(p.x * 100.0)
		var zc := roundi(p.z * 100.0)
		var gy := terrain.ground_y(float(xc) / 100.0, float(zc) / 100.0)
		var rec := ValleyMountSave.make_horse(String(hid), st, Vector3(float(xc) / 100.0, gy, float(zc) / 100.0), hb.heading, hb.stamina)
		rec["how"] = String(mine[hid])
		rec["keep"] = keep_of(slot, String(hid)).duplicate(true)
		horses.append(rec)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd capture_slot:1966")
	var out := ValleyMountSave.make_slot(horses)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd capture_slot:1967")
	var goods := _book().to_dict(slot) if _book() != null else {}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd capture_slot:1968")
	if not goods.is_empty():
		out["goods"] = goods                 # cloud WE: whose horse he has, saddlebags, his own when she is gone (HorseBook)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd capture_slot:1970")
	if not horses.is_empty() or not goods.is_empty():
		out["stables"] = kept_stables.merged(_stood, true)      # where her stable stands: it is there again after every load
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd capture_slot:1972")
	return out


## Puts back what a load read for `slot` (a load that had nothing for it leaves the slot with no horse).
func apply_restored(slot: int, d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if riding.has(slot):
		_release_rider(slot)
		riding.erase(slot)
		_restore_camera(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd apply_restored:1981")
	owned.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd apply_restored:1982")
	for k0: Variant in _keep.keys():
		if String(k0).begins_with("%d:" % slot):
			_keep.erase(k0)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd apply_restored:1985")
	for hb_v: Variant in _ensure_bodies(slot).values():
		var hb0 := hb_v as HorseBody
		hb0.owner_slot = -1
		hb0.stamina = MountData.rf("stamina_max", 100.0)
		hb0.blown = false
		_stall(hb0)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd apply_restored:1991")
	if _book() != null:
		_book().from_dict(slot, d.get("goods", {}) as Dictionary if d.get("goods") is Dictionary else {})
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd apply_restored:1993")
	var ride_id := ""
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd apply_restored:1994")
	for h_v: Variant in (d.get("horses", []) as Array):
		var h := h_v as Dictionary
		var hid := String(h["id"])
		if MountData.horse(hid).is_empty():
			continue
		if not owned.has(slot):
			owned[slot] = {}
		(owned[slot] as Dictionary)[hid] = String(h.get("how", "bought"))
		var hb := body(slot, hid)
		hb.owner_slot = slot
		if h.get("keep") is Dictionary:         # a save from before her keep: she starts fed and shod today
			_keep["%d:%s" % [slot, hid]] = ValleyHorseKeep.read(h["keep"])
		hb.stamina = ValleyMountSave.horse_stamina(h)
		hb.blown = hb.stamina < MountData.rf("blown_until", 35.0) and hb.stamina <= 0.0
		match String(h["state"]):
			"stabled":
				_stall(hb)
				if not stable.is_empty() and ValleyMountSave.horse_pos(h).distance_to(stable_anchor()) > STABLE_NEAR_M:
					hb.place(ValleyMountSave.horse_pos(h), ValleyMountSave.horse_yaw(h))      # another town's stable has her
			_:
				hb.mode = &"idle"
				show_horse(hb, true)
				var at := ValleyMountSave.horse_pos(h)
				if terrain != null and host != null and host.get("world") is ValleyWorld:
					var w := host.get("world") as ValleyWorld
					if w.in_barrow_before_stair(at):           # she stood in the barrow's mouth before its stair was dug: before the arch
						at = w.barrow_pos + w.barrow_out() * 3.5
					else:
						at = w.settled(at)
				hb.place(at, ValleyMountSave.horse_yaw(h))
				if String(h["state"]) == "ridden":
					ride_id = hid
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd apply_restored:2026")
	if _dealings() != null:
		_dealings().settle(host, self, slot)         # cloud WE: the others at their rails, his own where she is kept
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd apply_restored:2028")
	restored_echo[slot] = capture_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd apply_restored:2029")
	if ride_id != "" and _actor(slot) != null:
		var hb2 := body(slot, ride_id)
		var a := _actor(slot)
		a.global_position = hb2.global_position + Vector3(-1.0, 0.1, 0.0)
		var r := mount(slot, ride_id) if _reach(a.global_position, hb2) <= MountData.rf("mount_reach_m", 2.4) else {"ok": false}
		if not bool(r.get("ok", false)):
			push_warning("ValleyMounts: could not put the rider back in the saddle (%s)" % str(r))


# ------------------------------------------------------------------ queries (tests, perf)

func draw_meshes() -> int:
	var zzt := Time.get_ticks_usec()
	var n := 1 if _stable_node != null else 0
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd draw_meshes:2042")
	for d: Variant in bodies.values():
		for hb: Variant in (d as Dictionary).values():
			n += (hb as HorseBody).draw_meshes()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd draw_meshes:2045")
	return n


# ------------------------------------------------------------------ cloud SK: the riding tree

func _skills() -> SkillBook:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _skills:2052")
	return SkillBook.of(sess) if sess != null else null


## The rider's tree on the horse: {speed (riding.speed_mult), drain (riding.drain_mult), call
## (riding.call_radius_mult)}; all 1.0 with no book or no perk.
static func rider_skill(b: SkillBook, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if b == null:
		return {"speed": 1.0, "drain": 1.0, "call": 1.0}
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd rider_skill:2060")
	return {"speed": b.fx(slot, "riding.speed_mult"), "drain": b.fx(slot, "riding.drain_mult"),
		"call": b.fx(slot, "riding.call_radius_mult")}


## Puts the rider's tree on the horse he rides (HorseBody.rider_speed, rider_drain); every other horse of the slot
## goes back to 1.0 (a horse runs on her own legs when nobody rides her).
func _apply_rider_skill(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var rs := rider_skill(_skills(), slot)
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _apply_rider_skill:2068")
	var ridden := String(riding.get(slot, ""))
	zzt = LoadTrace.zz(zzt, "valley_mounts.gd _apply_rider_skill:2069")
	for hid: Variant in (bodies.get(slot, {}) as Dictionary):
		var hv: Variant = (bodies[slot] as Dictionary)[hid]
		if not is_instance_valid(hv) or not (hv is HorseBody):
			continue
		var hb := hv as HorseBody
		var on := String(hid) == ridden and hb.mode == &"ridden"
		hb.rider_speed = float(rs["speed"]) if on else 1.0
		hb.rider_drain = float(rs["drain"]) if on else 1.0

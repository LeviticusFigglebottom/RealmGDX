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
const LENT := "lent"                 # Maud's, on loan (the first line: until Wilkin is home): ridden and kept like his own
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
const DRAINS: Array[int] = [Field.Mat.SAND, Field.Mat.GRAVEL, Field.Mat.SCREE]      # rain runs through it: no mud there
var _last_surface := -1
var hoof_lies := &""                 # what lay on the ground hoof_ground() was last asked of (WeatherActs.lies), "" on what is laid, in water and on ice
var _audio_bridge: WorldAudioBridge = null
var _we_ice: ValleyWeIce = null
var _host_cached: Node = null
var _host_lv: LivingValley = null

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


static var planted_saddle_speaks := false      # tests only: the saddle's line counted as words, as it was


static func of(p_host: Node) -> ValleyMounts:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyMounts:
		return n as ValleyMounts
	var nb := ValleyMounts.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	return nb


static func price_cp(horse_id: String = "bramble") -> int:
	return int(MountData.horse(horse_id).get("price_cp", 150))


func _slot() -> int:
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var s: Variant = host.get("session") if host != null else null
	return s as ValleySession if s is ValleySession else null


func _actor(slot: int) -> RigActor:
	if host == null or slot != _slot():
		return null
	var a: Variant = host.get("player_actor")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


# ------------------------------------------------------------------ building

const RAIL_M := 7.9                  # the hitching rail stands no further from the road's edge

var _stale := false                   # the ground under it is another (ValleyWorld.ground_is_another)


func _on_ground() -> void:
	_stale = true
	build.call_deferred(world, visuals)


## Places the stable, the stablemaster and the horses on `p_world` (idempotent per world), wires the save capture,
## and puts back what the last load restored.
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	if p_world == null or p_world.landscape == null:
		return
	var sess := _session()
	var ad := ValleyMountSave.adapter_of(sess) if sess != null else null
	if ad != null:
		ad.capture_slot = Callable(self, &"capture_slot")
	if not p_world.ground_is_another.is_connected(_on_ground):
		p_world.ground_is_another.connect(_on_ground)
	if ad != null and ad.load_seq != _seen_places:
		_seen_places = ad.load_seq
		if _keep_places(ad.restored):
			_stale = true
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
	if ad != null and ad.load_seq != _seen_load:
		_seen_load = ad.load_seq
		apply_restored(_slot(), ad.take_restored(_slot()))


func _clear() -> void:
	for slot: Variant in riding.keys():
		_release_rider(int(slot))
	riding.clear()
	for c in get_children():
		remove_child(c)
		c.free()
	bodies.clear()
	rails.clear()
	stable.clear()
	_stable_node = null
	_lantern = null
	stable_body = null
	dust_node = null
	master_path.clear()
	master_rig = null
	_card = null


func _exit_tree() -> void:
	var sess := _session()
	var ad := ValleyMountSave.adapter_of(sess) if sess != null else null
	if ad != null:
		ad.capture_slot = Callable()
	for slot: Variant in riding.keys():
		_release_rider(int(slot))
	riding.clear()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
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
	var had := first_laid or not kept_stables.is_empty()
	kept_stables = {}
	_stood = {}
	first_laid = false
	_stalled_at = {}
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
	if not kept_stables.is_empty():
		first_laid = false
	return had or first_laid or not kept_stables.is_empty()


## Where the stable stood in whose right stall horse `h` was saved.
static func stable_of_horse(h: Dictionary) -> Dictionary:
	var yaw := ValleyMountSave.horse_yaw(h)
	var m: Array = (AiVoxelModels.model("stable").get("markers", {}) as Dictionary).get("stall_r", [0, 0, 0])
	var at := ValleyMountSave.horse_pos(h) - Basis(Vector3.UP, yaw) * (Vector3(float(m[0]), 0.0, float(m[2])) * S)
	return {"pos": at, "yaw": yaw}


## The stable's place in a save from before places were written ({} when nothing of it is known).
func _as_first_laid(gp: ValleyGroundedProps, spec: Dictionary) -> Dictionary:
	var want: Vector2 = spec["want"]
	var rec := gp._place(spec)
	if rec.is_empty():                       # as it was then: down on the wanted spot, clear or not
		rec = {"pos": Vector3(want.x, terrain.ground_y(want.x, want.y), want.y), "yaw": 0.0, "footprint": ValleyGroundedProps.footprint_of(spec["id"]), "moved_m": 0.0}
	if not _stalled_at.is_empty():
		var was := stable_of_horse(_stalled_at)
		var at: Vector3 = was["pos"]
		if Vector2(at.x - rec["pos"].x, at.z - rec["pos"].z).length() > 0.05 or absf(angle_difference(float(was["yaw"]), float(rec["yaw"]))) > 0.01:
			var y := INF                     # it stands on the lowest ground under it, as every thing the finder places
			for p: Vector2 in ValleyGroundedProps._samples(rec["footprint"], Vector2(at.x, at.z), float(was["yaw"])):
				y = minf(y, terrain.ground_y(p.x, p.y))
			rec = {"pos": Vector3(at.x, y, at.z), "yaw": was["yaw"], "footprint": rec["footprint"], "moved_m": Vector2(at.x, at.z).distance_to(want)}
	return rec


func _place_stable() -> void:
	var sd := MountData.stable()
	var want_a: Array = sd.get("want", [13.0, 38.0])
	var spec := {"id": String(sd.get("prop", "belorgard_stable")), "kind": "stable", "mech": "stable", "prop": String(sd.get("name", "")),
		"want": Vector2(float(want_a[0]), float(want_a[1])), "search": float(sd.get("search", 14.0)),
		"face": String(sd.get("face", "road")), "road_min": float(sd.get("road_min", 2.0))}
	if world.landscape.land_rev >= VoxelTerrainField.SLOPES_REV:
		spec["road_max"] = RAIL_M        # on the slopes level ground lies in more places, some far from the road; an old journey's stays where it is
		spec["further"] = 26.0
	var gp := ValleyGroundedProps.of(host)
	var rec: Dictionary = {}
	var lt := Time.get_ticks_usec()
	gp.build(world, visuals)               # they come first, on this ground
	var town := str(world.settlement_id)
	if _stood.has(town) and owned.values().any(func(d: Dictionary) -> bool: return not d.is_empty()):
		kept_stables[town] = _stood[town]
	if kept_stables.has(town):
		var k: Array = kept_stables[town]
		rec = {"pos": Vector3(float(k[0]), float(k[1]), float(k[2])) / 1000.0, "yaw": float(k[3]) / 1000.0, "footprint": ValleyGroundedProps.footprint_of(spec["id"])}
		rec["moved_m"] = Vector2(rec["pos"].x, rec["pos"].z).distance_to(spec["want"])
	elif gp.world == world and first_laid:
		rec = _as_first_laid(gp, spec)
	elif gp.world == world:
		spec["further"] = [26.0, 60.0, 110.0]      # to the end of the valley: a stable is never stood where it is not clear
		rec = gp._place(spec)
	LoadTrace.add("mounts.stable_place", lt)
	if rec.is_empty():
		push_warning("ValleyMounts: no clear ground for the stable near %s nor in the whole valley; none stands" % spec["want"])
		_no_ground = true
		return
	var fp: Rect2 = rec["footprint"]
	_stood[town] = [roundi(rec["pos"].x * 1000.0), roundi(rec["pos"].y * 1000.0), roundi(rec["pos"].z * 1000.0), roundi(wrapf(float(rec["yaw"]), -PI, PI) * 1000.0)]
	var xf := Transform3D(Basis(Vector3.UP, float(rec["yaw"])), rec["pos"])
	var mk: Dictionary = AiVoxelModels.model("stable").get("markers", {})
	stable = {"pos": rec["pos"], "yaw": float(rec["yaw"]), "footprint": fp, "moved_m": float(rec.get("moved_m", 0.0)), "xf": xf}
	for k: String in ["use", "stall_l", "stall_r", "master"]:
		var m: Array = mk.get(k, [0, 0, 0])
		var w3 := xf * (Vector3(float(m[0]), 0.0, float(m[2])) * S)
		stable[k] = Vector3(w3.x, terrain.ground_y(w3.x, w3.z), w3.z)
	stable["trough"] = _stable_point(TROUGH_AT)
	stable["stall_r_groom"] = _stable_point(GROOM_AT)
	lt = Time.get_ticks_usec()
	stable_body = _make_stable_body(xf)
	LoadTrace.add("mounts.stable_body", lt)
	# Later props and the residents' make-way keep off it.
	var c := xf * Vector3(fp.get_center().x, 0.0, fp.get_center().y)
	gp._keep.append(Vector3(c.x, c.z, fp.size.length() * 0.5 + 0.5))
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
	var xf: Transform3D = stable.get("xf", Transform3D.IDENTITY)
	var w := xf * (Vector3(local_vox.x, 0.0, local_vox.z) * S)
	return Vector3(w.x, terrain.ground_y(w.x, w.z), w.z)


## The stable's collision boxes in its own frame (metres), from its voxels (see STABLE_SOLID_*). Cached: one pass over
## the model per process.
static func stable_boxes() -> Array[AABB]:
	if not _stable_boxes.is_empty():
		return _stable_boxes
	var by_cell: Dictionary = {}
	var half := Vector3.ONE * (S * 0.5)
	var col := S * float(STABLE_SOLID_COL)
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
	var keys := by_cell.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	var out: Array[AABB] = []
	for k: Vector2i in keys:
		var a: AABB = by_cell[k]
		out.append(AABB(Vector3(a.position.x, 0.0, a.position.z), Vector3(a.size.x, a.end.y, a.size.z)))
	_stable_boxes = out
	return out


## One static body of the stable's boxes on the world layer (1), built headless too (the player, the dismount test and
## the horse's wall ray all see it).
func _make_stable_body(xf: Transform3D) -> StaticBody3D:
	var boxes := stable_boxes()
	if boxes.is_empty():
		return null
	var b := StaticBody3D.new()
	b.name = "StableBody"
	b.collision_layer = 1
	b.collision_mask = 0
	b.transform = xf
	for i in boxes.size():
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = boxes[i].size
		cs.shape = box
		cs.position = boxes[i].get_center()
		b.add_child(cs)
	add_child(b)
	return b


## The stable's use point on the ground (the hitching rail): the quest's map pin.
func stable_anchor() -> Vector3:
	return stable.get("use", Vector3.ZERO)


func _ensure_bodies(slot: int) -> Dictionary:
	if not bodies.has(slot):
		bodies[slot] = {}
	var d: Dictionary = bodies[slot]
	for hid: String in MountData.horse_ids():
		if not d.has(hid):
			_make_horse(slot, hid)
	return d


func _make_horse(slot: int, hid: String) -> HorseBody:
	var hb := HorseBody.new()
	hb.name = "Horse_%s_%d" % [hid, slot]
	add_child(hb)
	hb.setup(hid, terrain, visuals)
	var hv := HorseVoice.new()           # mount-b: hoofbeats, breath, snort, neigh, dust
	hb.add_child(hv)
	hv.setup(hb, self, slot, _world_seed())
	hb.owner_slot = slot if (owned.get(slot, {}) as Dictionary).has(hid) else -1
	(bodies[slot] as Dictionary)[hid] = hb
	_stall(hb)
	return hb


## The body of `horse_id` for `slot`. The stable's own horse stands there from the start; the others (HorseStock) are
## made when they are first asked for.
func body(slot: int, horse_id: String = "bramble") -> HorseBody:
	if terrain == null:
		return null
	var d := _ensure_bodies(slot)
	if not d.has(horse_id) and not MountData.horse(horse_id).is_empty():
		return _make_horse(slot, horse_id)
	return d.get(horse_id) as HorseBody


## Cloud WE: the slot's horses that have a body now.
func known_horses(slot: int) -> Array[String]:
	var out: Array[String] = []
	out.assign(_ensure_bodies(slot).keys() if terrain != null else [])
	return out


func _dealings() -> ValleyHorseDealings:
	return ValleyHorseDealings.of(host) if host is LivingValley else null


func _book() -> HorseBook:
	return HorseBook.of(_session())


## Cloud WE: the horse the slot's player means when he says no name: the one he rode last, else his first.
func active_horse(slot: int) -> String:
	var mine: Dictionary = owned.get(slot, {})
	if riding.has(slot):
		return String(riding[slot])
	var b := _book()
	var last := String(b.st(slot)["active"]) if b != null else ""
	if mine.has(last):
		return last
	return "bramble" if mine.is_empty() or mine.has("bramble") else String(mine.keys()[0])


## Cloud WE: whether somebody has the slot's horse `horse_id` now.
func is_gone(slot: int, horse_id: String) -> bool:
	var b := _book()
	return b != null and b.is_gone(slot, horse_id)


## Cloud WE: a horse out of sight stands nowhere: not drawn, not solid, not ticked.
func show_horse(hb: HorseBody, on: bool) -> void:
	if hb == null:
		return
	hb.visible = on
	hb.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## Cloud WE: back in the stable, whoever brought her.
func stall_again(slot: int, horse_id: String) -> void:
	_stall(body(slot, horse_id))


## A line about horse `horse_id`: the stable's own for its first horse (mounts.json), the theme's for any other.
func _horse_line(slot: int, key: String, horse_id: String) -> String:
	if horse_id == "bramble":
		return MountData.prompt(key).format(home_words(slot, horse_id))
	var taken := String((owned.get(slot, {}) as Dictionary).get(horse_id, "")) == TAKEN
	var v := _dealings().vars(host, horse_id) if _dealings() != null else HorseStock.vars_of(horse_id)
	v["stable"] = home_words(slot, horse_id)["stable"]
	return HorseStock.word("horse", "mount_taken" if key == "mount" and taken else key, v)


func voice(slot: int, horse_id: String = "bramble") -> HorseVoice:
	var hb := body(slot, horse_id)
	return hb.get_node_or_null("Voice") as HorseVoice if hb != null else null


func _world_seed() -> int:
	var s := _session()
	return int(s.get(&"world_seed")) if s != null and s.get(&"world_seed") != null else 1


# ------------------------------------------------------------------ mount-b: what HorseVoice asks of the valley

## Whether the ground drawn at `p` is laid stone (the overworld's terrain field), and `p` is on it, not on a bridge.
func _paved(p: Vector3) -> bool:
	var f: VoxelTerrainField = world.landscape.voxel_field if (world != null and world.landscape != null) else null
	if f == null or absf(terrain.ground_y(p.x, p.z) - p.y) > 0.4:
		return false
	var m := f.mat_at(p.x, p.z)
	return m == Field.Mat.COBBLE or m == Field.Mat.COBBLE_Z or m == Field.Mat.FLAG or m == Field.Mat.KERB


## The ground under a hoof at `p` as HorseVoice hears it (LivingValley's own surface lookup, the one the player's
## footsteps use): turf, dirt, stone, wood or water. A road bed is never turf.
func ground_kind(p: Vector3, on_road := false) -> StringName:
	if _host_cached != host:
		_host_cached = host
		_host_lv = host as LivingValley
	var lv := _host_lv
	var sess: ValleySession = lv.session if lv != null else _session()
	var wsim: WeatherClimateSim = sess.weather_sim if sess != null else null
	var snow := WeatherActs.snow01(sess)      # lying snow, whether or not the weather has consequences
	var s := int(VoxelPalette.Surface.SOIL)
	if lv != null and world != null:
		if lv._in_dungeon:
			s = int(VoxelPalette.Surface.STONE)
		else:
			if not is_instance_valid(_we_ice):
				_we_ice = lv.get_node_or_null(ValleyWeIce.NODE_NAME) as ValleyWeIce
			var probe := Vector3(p.x, p.y + 0.05, p.z)
			if _we_ice != null and _we_ice.carries(probe):
				s = int(VoxelPalette.Surface.GLASS)
			else:
				var under := int(ValleyGround.underfoot(world, probe))      # the boards of a hall, as his own foot has them
				if under == int(VoxelPalette.Surface.SOIL) or under == int(VoxelPalette.Surface.GRASS):
					if snow >= ValleyWeRoads.SNOW_FELT:
						s = int(VoxelPalette.Surface.MUD) if WeatherActs.thaws(sess) else int(VoxelPalette.Surface.GRASS)
					elif under == int(VoxelPalette.Surface.SOIL) and wsim != null and wsim.ground_soak_bps > 0 and wsim.systems_weather_enabled and not wsim.surface_precipitation_blocked and wsim.knob_consequences > 0.0 and WeatherActs.mire01(wsim) > 0.0:
						s = int(VoxelPalette.Surface.MUD)
					else:
						s = under
				else:
					s = under
	elif host != null and host.has_method(&"_resolve_valley_surface"):
		s = int(host.call(&"_resolve_valley_surface", null, p + Vector3(0.0, 0.05, 0.0)))
		if (s == int(VoxelPalette.Surface.SOIL) or s == int(VoxelPalette.Surface.GRASS)) and _paved(p):
			s = int(VoxelPalette.Surface.STONE)
	_last_surface = s
	match s:
		VoxelPalette.Surface.GRASS, VoxelPalette.Surface.LEAF, VoxelPalette.Surface.SOIL:
			if snow >= ValleyWeRoads.SNOW_FELT or WeatherActs.lies(sess) == WeatherActs.LIES_DAMP:
				return &"turf"                       # cloud WE: lying snow and wet earth take the ring out of a hoof
			return &"dirt" if on_road or s == VoxelPalette.Surface.SOIL else &"turf"
		VoxelPalette.Surface.STONE, VoxelPalette.Surface.METAL, VoxelPalette.Surface.GLASS, VoxelPalette.Surface.PANE:
			return &"stone"
		VoxelPalette.Surface.WOOD:
			return &"wood"
		VoxelPalette.Surface.SEEP:
			return &"water"
		VoxelPalette.Surface.MUD:
			return &"mud"
	return &"dirt"


## ... and as a hoof is heard on it (HorseVoice): no mud where the ground drains, as under a foot (PeopleVoice.ground_at), and `hoof_lies` told.
func hoof_ground(p: Vector3, on_road := false) -> StringName:
	var kind := ground_kind(p, on_road)
	var soft := kind == &"mud" or _last_surface in [int(VoxelPalette.Surface.GRASS), int(VoxelPalette.Surface.LEAF), int(VoxelPalette.Surface.SOIL)]
	hoof_lies = WeatherActs.lies(_session()) if soft else &""
	if kind == &"mud" and hoof_lies == WeatherActs.LIES_MUD and world != null and world.ground_mat_at(p.x, p.z) in DRAINS:
		return &"dirt"
	return kind


## Wet ground raises no dust: water, mud, or rain (or snow) falling now.
func ground_wet(_p: Vector3, kind: StringName) -> bool:
	if kind == &"water" or _last_surface == VoxelPalette.Surface.MUD:
		return true
	var s: ValleySession = _host_lv.session if (_host_lv != null and _host_cached == host) else _session()
	if s == null:
		return false
	var w: WeatherClimateSim = s.weather_sim
	if w == null:
		return false
	if w.ground_snow_bps >= int(ValleyWeRoads.SNOW_FELT * 10000.0):
		return true
	if w.systems_weather_enabled and not w.surface_precipitation_blocked and w.knob_consequences > 0.0 and w.ground_ice_bps <= 4000 and WeatherActs.mud01(w) > 0.0:
		return true
	return w.precipitation_bps >= 1500 or w.weather_state == "rain" or w.weather_state == "storm" or w.weather_state == "snow" or w.weather_state == "blizzard"


func listener_pos() -> Vector3:
	var a := _actor(_slot())
	return a.global_position if a != null else Vector3.INF


func play_mount(cue: StringName, p: Vector3, slot: int, db: float, reach: float, pitch := 1.0) -> Dictionary:
	if _audio_bridge == null or not is_instance_valid(_audio_bridge):
		var br: Variant = host.get("audio_bridge") if host != null else null
		_audio_bridge = br as WorldAudioBridge if br is WorldAudioBridge else null
	if _audio_bridge != null:
		return _audio_bridge.on_mount_sound(cue, p, slot, db, reach, pitch)
	return {}


func dust() -> HoofDust:
	return dust_node


func _on_mounted_voice(slot: int, horse_id: String) -> void:
	var hv := voice(slot, horse_id)
	if hv != null:
		hv.neigh(&"mount")


func _on_called_voice(slot: int, horse_id: String) -> void:
	var hv := voice(slot, horse_id)
	if hv != null:
		hv.neigh(&"call")


## Into the stall that is seen; cloud WE: with a horse of his in it already, the next goes to the back stalls (out of sight).
func _stall(hb: HorseBody) -> void:
	hb.mode = &"stabled"
	hb.place(stable.get("stall_r", Vector3.ZERO), float(stable.get("yaw", 0.0)))
	var mine: Dictionary = {}
	for slot: Variant in bodies:
		if (bodies[slot] as Dictionary).values().has(hb):
			mine = bodies[slot]
	var first := true
	for k: Variant in mine:
		var o := mine[k] as HorseBody
		if o.mode == &"stabled" and _at_home_stable(o):       # one put up in another town stands there in plain sight
			show_horse(o, first)
			first = false


# ------------------------------------------------------------------ the quest's API (QUEST_HOOKS.md)

## The horse of his the stable's card tells of: Bramble, else the first of his own that is not stolen from him ("" none).
func own_horse_of(slot: int) -> String:
	var mine: Dictionary = owned.get(slot, {})
	var ids := mine.keys()
	ids.sort()
	if mine.has("bramble"):
		ids.push_front("bramble")
	for hv: Variant in ids:
		if String(mine[hv]) != TAKEN and not is_gone(slot, String(hv)):
			return String(hv)
	return ""


## The first horse that is his own ("" for none): a horse he rode off on is not his.
func own_horse_id(slot: int) -> String:
	var ids: Array = (owned.get(slot, {}) as Dictionary).keys()
	ids.sort()
	for id: Variant in ids:
		if String(owned[slot][id]) != TAKEN and not is_gone(slot, String(id)):
			return String(id)
	return ""


## Cloud WE: the nearest horse that goes with him (his own, lent, or one he took) and stands in sight within `within` metres of `pos`, null for none.
## `bodies` holds the one for sale in the stable as well: whoever says "your horse" asks here.
func his_near(slot: int, pos: Vector3, within: float) -> HorseBody:
	var best: HorseBody = null
	for hv: Variant in (owned.get(slot, {}) as Dictionary):
		var hv_b: Variant = (bodies.get(slot, {}) as Dictionary).get(hv)
		var hb := hv_b as HorseBody if is_instance_valid(hv_b) else null
		if hb == null or not hb.is_inside_tree() or not hb.visible or is_gone(slot, String(hv)):
			continue
		var d := hb.global_position.distance_to(pos)
		if d < within and (best == null or d < best.global_position.distance_to(pos)):
			best = hb
	return best


func owns_horse(slot: int) -> bool:
	for how: Variant in (owned.get(slot, {}) as Dictionary).values():
		if String(how) != TAKEN:              # cloud WE: a horse he rode off on is not his
			return true
	return false


func is_mounted(slot: int) -> bool:
	return riding.has(slot)


func horse_state(slot: int, horse_id: String = "bramble") -> Dictionary:
	var hb := body(slot, horse_id)
	var st := "none"
	if (owned.get(slot, {}) as Dictionary).has(horse_id) and hb != null:
		st = "ridden" if String(riding.get(slot, "")) == horse_id else ("stabled" if hb.mode == &"stabled" else "at_large")
	return {"owned": st != "none", "horse_id": horse_id, "name": hb.horse_name if hb != null else horse_id, "state": st,
		"pos": hb.global_position if hb != null else Vector3.ZERO, "stamina": hb.stamina if hb != null else 0.0}


func set_quest_offer(slot: int, enabled: bool, text: String = "") -> void:
	if enabled:
		quest_offer[slot] = text if text != "" else ScreenWords.w("valley.mounts.ask_about_earning_her")
	else:
		quest_offer.erase(slot)


func grant_horse(slot: int, horse_id: String = "bramble", how: String = "earned") -> Dictionary:
	if MountData.horse(horse_id).is_empty():
		return {"ok": false, "horse_id": horse_id, "error": "unknown_horse"}
	var had := String((owned.get(slot, {}) as Dictionary).get(horse_id, ""))
	if had == LENT and how != LENT:                      # what was on loan is his now, where she stands
		owned[slot][horse_id] = how
		mount_acquired.emit(slot, horse_id, how)
		return {"ok": true, "horse_id": horse_id, "error": ""}
	if had != "":
		return {"ok": true, "horse_id": horse_id, "error": "already_owned"}
	if not owned.has(slot):
		owned[slot] = {}
	(owned[slot] as Dictionary)[horse_id] = how
	var hb := body(slot, horse_id)
	if hb != null:
		hb.owner_slot = slot
		if hb.mode != &"stabled":
			_stall(hb)
	keep_of(slot, horse_id)
	mount_acquired.emit(slot, horse_id, how)
	return {"ok": true, "horse_id": horse_id, "error": ""}


func is_lent(slot: int, horse_id: String = "bramble") -> bool:
	return String((owned.get(slot, {}) as Dictionary).get(horse_id, "")) == LENT


## The loan is over: she stands in her stall again. False while he sits on her, and when she is no loan.
func take_back(slot: int, horse_id: String = "bramble") -> bool:
	if not is_lent(slot, horse_id) or String(riding.get(slot, "")) == horse_id:
		return false
	(owned[slot] as Dictionary).erase(horse_id)
	var hb := body(slot, horse_id)
	if hb != null:
		hb.owner_slot = -1
		_stall(hb)
	return true


## Cloud WE: she is his no longer (sold, or given back to who lent her): out of his sight and out of his book, wherever she stood.
func let_go(slot: int, horse_id: String) -> bool:
	if String(riding.get(slot, "")) == horse_id or not (owned.get(slot, {}) as Dictionary).has(horse_id):
		return false
	(owned[slot] as Dictionary).erase(horse_id)
	_keep.erase("%d:%s" % [slot, horse_id])
	_wear_carry.erase("%d:%s" % [slot, horse_id])
	var hb := (bodies.get(slot, {}) as Dictionary).get(horse_id) as HorseBody
	if hb != null:
		hb.owner_slot = -1
		hb.mode = &"idle"                     # not stabled: she must not count as one that stands at home
		show_horse(hb, false)
	var b := _book()
	if b != null and String(b.st(slot)["active"]) == horse_id:
		b.st(slot)["active"] = ""
	return true


## Cloud WE: the stable that is hers, and who keeps it: where she was bought, or where he last left her in care; the valley's own until then.
## {name (hers), stable, keeper}, for the words about her.
func home_words(slot: int, horse_id: String) -> Dictionary:
	var h: Dictionary = keep_of(slot, horse_id).get("home", {})
	return {"name": String(MountData.horse(horse_id).get("name", "")), "stable": String(h.get("stable", MountData.stable().get("name", ""))),
		"keeper": String(h.get("keeper", String(MountData.master().get("name", "")).get_slice(" ", 0)))}


## Cloud WE: makes the stable whose door is at `door` her home ({} for the valley's own).
func set_home(slot: int, horse_id: String, home: Dictionary) -> void:
	if home.is_empty():
		keep_of(slot, horse_id).erase("home")
	else:
		keep_of(slot, horse_id)["home"] = ValleyHorseKeep.home_of(String(home["sid"]), String(home["stable"]), String(home["keeper"]), home["door"])


## She walks home: into her own stall, or to the stable of another town that is hers.
func _walk_home(slot: int, horse_id: String, hb: HorseBody) -> void:
	var h: Dictionary = keep_of(slot, horse_id).get("home", {})
	if h.is_empty():
		_stall(hb)
		return
	hb.comes = null
	hb.mode = &"stabled"
	show_horse(hb, true)
	_stand_by(hb, ValleyHorseKeep.door_of(h))


## Buys the horse with the one purse: ValleySurfaces is debited, then every mirror is reconciled (ValleyPurse) and
## the player's Person wealth follows (ValleyDeeds.reconcile_purse).
func buy_horse(slot: int, horse_id: String = "bramble") -> Dictionary:
	var price := price_cp(horse_id)
	var sess := _session()
	if sess == null or sess.surfaces == null or not sess.surfaces.has_player(slot):
		return {"ok": false, "paid": 0, "purse": -1, "error": "no_purse"}
	if (owned.get(slot, {}) as Dictionary).has(horse_id) and not is_lent(slot, horse_id):
		return {"ok": false, "paid": 0, "purse": sess.surfaces.coin_of(slot), "error": "already_owned"}
	if sess.purse != null:
		sess.purse.reconcile(slot)
	var have := sess.surfaces.coin_of(slot)
	if have < price:
		return {"ok": false, "paid": 0, "purse": have, "error": "short"}
	sess.surfaces.credit_coin(slot, -price)
	if sess.purse != null:
		sess.purse.reconcile(slot)
	var deeds: Variant = sess.get(&"deeds")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)
	grant_horse(slot, horse_id, "bought")
	return {"ok": true, "paid": price, "purse": sess.surfaces.coin_of(slot), "error": ""}


# ------------------------------------------------------------------ mounting

## Whether the slot's player can get on now: {ok, error, horse}.
func can_mount(slot: int, horse_id: String = "bramble") -> Dictionary:
	var a := _actor(slot)
	var hb := body(slot, horse_id)
	if a == null or hb == null:
		return {"ok": false, "error": "no_actor"}
	if riding.has(slot):
		return {"ok": false, "error": "mounted"}
	if not (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": false, "error": "not_owned"}
	if hb.mode == &"stabled" and _at_home_stable(hb):
		return {"ok": false, "error": "stabled"}
	if is_gone(slot, horse_id):
		return {"ok": false, "error": "stolen"}
	if a.is_down() or a.dead or a.is_swimming or a.fsm.is_busy():
		return {"ok": false, "error": "busy"}
	if _reach(a.global_position, hb) > MountData.rf("mount_reach_m", 2.4):
		return {"ok": false, "error": "too_far"}
	return {"ok": true, "error": ""}


## Flat distance from `p` to the horse's body line (chest to rump).
static func _reach(p: Vector3, hb: HorseBody) -> float:
	var c := hb.global_position
	var f := hb.forward() * HorseBody.BODY_HALF
	var q := Geometry3D.get_closest_point_to_segment(Vector3(p.x, c.y, p.z), c - f, c + f)
	return Vector2(p.x - q.x, p.z - q.z).length()


func mount(slot: int, horse_id: String = "bramble") -> Dictionary:
	var chk := can_mount(slot, horse_id)
	if not bool(chk["ok"]):
		return chk
	var a := _actor(slot)
	var hb := body(slot, horse_id)
	_saved_layers[a.get_instance_id()] = [a.collision_layer, a.collision_mask]
	a.collision_layer = 0
	a.collision_mask = 0
	var hips_before := _hips_world(a)
	var looked := a.rotation.y
	a.command(&"sit", {"pose": &""})     # astride is not sitting (combat-anim: RigActor.is_riding, the ride pose)
	a.carrier = hb
	hb.rider = a
	hb.exclude = [a.get_rid()]
	hb.mode = &"ridden"
	hb.idle_t = 0.0
	riding[slot] = horse_id
	if not _exec_cb.has(a.get_instance_id()):
		var cb := _on_rider_executed.bind(slot)
		_exec_cb[a.get_instance_id()] = cb
		a.executed.connect(cb)
	hb._place_rider()
	hb.let_off = break_off.bind(slot)
	_hit_was[slot] = a.last_hit
	a.begin_mount_clip(&"mount", hips_before, looked)      # combat-anim: the climb into the saddle, not a cut
	var ctrl: Variant = host.get("player_ctrl")
	if ctrl is PlayerController and is_instance_valid(ctrl):
		var pc := ctrl as PlayerController
		_cam_saved[slot] = {"dist": pc.tp_distance, "height": pc.tp_height, "fov": pc.tp_fov_offset}
		pc.swing_view(hb.heading)
	if _book() != null:
		_book().st(slot)["active"] = horse_id
	_keep_says(slot, horse_id)
	if slot == _slot():
		_sync_prompt()
	mounted.emit(slot, horse_id)
	return {"ok": true, "error": ""}


var refused: Array[String] = []          # why each spot was not taken when he last wanted to get down (tests, the overlay)


const SIDE_M := 0.95                  # m from her middle he stands to get on
const ENDS := Vector2(1.75, -1.65)     # before her head and behind her tail he goes round her


## The key: from beside her he gets on; from elsewhere he goes to her side first, to the other one when this is shut, on his feet.
func go_and_mount(slot: int, horse_id: String) -> void:
	var a := _actor(slot)
	var hb := body(slot, horse_id)
	if a == null or hb == null or not bool(can_mount(slot, horse_id)["ok"]):
		return
	var way := way_to_side(a, hb)
	if way.is_empty():
		mount(slot, horse_id)
		return
	if a.led == null:
		a.lead_to(way, func(_there: bool) -> void:
			if is_instance_valid(a) and is_instance_valid(hb) and bool(can_mount(slot, horse_id)["ok"]):
				mount(slot, horse_id))


## Where he has to walk before he can get on: [] when he stands beside her with nothing between, or when there is no way at all.
func way_to_side(a: RigActor, hb: HorseBody) -> Array[Vector3]:
	var f := hb.forward()
	var l := Vector3(f.z, 0.0, -f.x)                 # her left
	var c := hb.global_position
	var at := Vector2((a.global_position - c).dot(l), (a.global_position - c).dot(f))
	var mine := 1.0 if at.x > -0.3 else -1.0
	var no: Array[Vector3] = []
	for s: float in [mine, -mine]:
		var goal := Vector2(s * SIDE_M, -GettingOn.BEHIND)
		if not _open_at(hb, c + l * goal.x + f * goal.y):
			continue
		if s * at.x > 0.45 and s * at.x < 1.8 and absf(at.y - goal.y) < 0.75 and _clear_to(a, c + l * goal.x + f * goal.y, hb):
			return no
		var best: Array[Vector3] = []
		var best_m := INF
		for e: float in [0.0, ENDS.x, ENDS.y]:
			if e == 0.0 and s * at.x < 0.8:            # not through her
				continue
			var pts: Array[Vector2] = []
			if e != 0.0:
				if at.x * s < 0.8 and absf(at.y) < absf(e) - 0.2:
					pts.append(Vector2(-s * 1.15 if at.x * s < 0.0 else s * 1.15, e))
				pts.append(Vector2(s * 1.15, e))
			pts.append(goal)
			var was := at
			var m := 0.0
			var out: Array[Vector3] = []
			for q: Vector2 in pts:
				var p := c + l * q.x + f * q.y
				if not _open_at(hb, p):
					m = INF
					break
				m += was.distance_to(q)
				was = q
				out.append(p)
			if m < best_m:
				best_m = m
				best = out
		if not best.is_empty():
			return best
	return no


func _open_at(hb: HorseBody, p: Vector3) -> bool:
	var q := Vector3(p.x, _floor_at(p, hb.global_position.y), p.z)
	return absf(q.y - hb.global_position.y) < 0.8 and _room_at(q, hb)


func _clear_to(a: RigActor, p: Vector3, hb: HorseBody) -> bool:
	if not is_inside_tree():
		return true
	var up := Vector3(0.0, 0.9, 0.0)
	var rq := PhysicsRayQueryParameters3D.create(a.global_position + up, Vector3(p.x, a.global_position.y, p.z) + up, 1)
	var no: Array[RID] = [a.get_rid()]
	no.append_array(hb.exclude)
	rq.exclude = no
	return get_world_3d().direct_space_state.intersect_ray(rq).is_empty()


func _getting_on(slot: int) -> GettingOn:
	var a := _actor(slot)
	return a.anim.getting_on if a != null and a.anim != null and riding.has(slot) else null


## A blow (taken or struck) or a dodge on the way into the saddle: while a foot is on the ground he is simply beside her again and free.
func break_off(slot: int) -> bool:
	var on := _getting_on(slot)
	var a := _actor(slot)
	if on == null or a.anim.mount_u() >= GettingOn.OFF_FLOOR:
		return false
	var hid := String(riding[slot])
	var hb := body(slot, hid)
	var hips := a.rig.bones[&"hips"] as Node3D
	var at := hips.global_position
	var yaw := atan2(hips.global_basis.z.x, hips.global_basis.z.z)
	at.y = _floor_at(at, hb.global_position.y) + 0.02
	_release_rider(slot)
	riding.erase(slot)
	hb.mode = &"idle"
	hb.speed = 0.0
	hb.rein_in = false
	a.anim.mount_off()
	if world != null:
		world.teleport_player(a, at)
	else:
		a.global_position = at
	a.face_yaw = yaw
	a.rotation.y = yaw
	_restore_camera(slot)
	dismounted.emit(slot, hid)
	return true


## Watches the way into the saddle: a blow, or his own second thought.
func _on_the_way(slot: int, on: GettingOn, a: RigActor, hb: HorseBody) -> void:
	if not is_same(a.last_hit, _hit_was.get(slot)):
		_hit_was[slot] = a.last_hit
		if a.anim.mount_u() < GettingOn.OFF_FLOOR:
			hb.lets_off = true
		else:
			if a.fsm.state in [ActionFSM.State.STAGGER, ActionFSM.State.HITSTUN]:
				dismount(slot, true)
			else:
				on.back = true
	elif on.back and a.anim.mount_u() < GettingOn.OFF_FLOOR:
		hb.lets_off = true


var _hit_was := {}                     # slot -> his last hit as he began to get on


## A safe place to step down: beside her (left, then right), behind, in front; on walkable ground within a step of
## hers, out of deep water, and with room for a standing body (a capsule test on world collision). Vector3.INF: none.
## `toward`: where a blow drives him (he comes down on that side of her); else her left, as one gets down.
func dismount_spot(slot: int, toward := Vector3.ZERO) -> Vector3:
	var hid := String(riding.get(slot, "bramble"))
	var hb := body(slot, hid)
	if hb == null:
		return Vector3.INF
	var f := hb.forward()
	var r := Vector3(f.z, 0.0, -f.x)
	return _spot_by(hb, hb.global_position, f, -r if toward.dot(r) > 0.0 else r)


## The same, were she at `c` with her head toward `f`.
func _spot_by(hb: HorseBody, c: Vector3, f: Vector3, r: Vector3) -> Vector3:
	var side := MountData.rf("dismount_side_m", 1.2)
	var cands: Array[Vector3] = [c - r * side, c + r * side, c - r * (side + 0.6), c + r * (side + 0.6),
		c - f * (HorseBody.BODY_HALF + 1.0), c + f * (HorseBody.BODY_HALF + 1.0),
		c - (r + f).normalized() * (side + 0.9), c + (r - f).normalized() * (side + 0.9), c + (f - r).normalized() * (side + 0.9), c + (f + r).normalized() * (side + 0.9)]
	refused.clear()
	for p: Vector3 in cands:
		var gy := _floor_at(p, c.y)
		var q := Vector3(p.x, gy, p.z)
		var wy := terrain.water_y(q)
		if absf(gy - c.y) > 0.7 and absf(gy - terrain.ground_y(c.x, c.z)) > 0.6 and not (absf(gy - c.y) <= SLOPE_STEP_M and _even_slope(c, q)):
			refused.append("%.1f m under or over her" % (gy - c.y))      # l10n: ok (why a spot was refused, for the tests)
		elif world != null and not world.is_walkable(q):
			refused.append("not walkable")      # l10n: ok (why a spot was refused, for the tests)
		elif is_finite(wy) and wy - gy > 0.5:
			refused.append("deep water")      # l10n: ok (why a spot was refused, for the tests)
		elif not _room_at(q, hb):
			refused.append("no room")      # l10n: ok (why a spot was refused, for the tests)
		else:
			return q + Vector3(0.0, 0.02, 0.0)
	return Vector3.INF


## Beside her on a hill the ground lies up to so much lower or higher, and he steps down onto it all the same: a slope is no ledge.
const SLOPE_STEP_M := 1.0
const SLOPE_EVEN_M := 0.2

## Does the land run evenly from `c` to `q`, without a step?
func _even_slope(c: Vector3, q: Vector3) -> bool:
	for u: float in [0.25, 0.5, 0.75]:
		var p := c.lerp(q, u)
		if absf(_floor_at(p, maxf(c.y, q.y)) - p.y) > SLOPE_EVEN_M:
			return false
	return true


## What he would stand on at `p`: the floor or the bank a place has laid over the land there, else the land (at the places of the open
## country the land alone was asked, a body stuck in the bank, and "There is no room to dismount here").
func _floor_at(p: Vector3, near_y: float) -> float:
	var gy := terrain.ground_y(p.x, p.z)
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if space == null or near_y + 1.0 <= gy:
		return gy
	var rq := PhysicsRayQueryParameters3D.create(Vector3(p.x, near_y + 1.0, p.z), Vector3(p.x, gy - 0.05, p.z), 1)
	var hit := space.intersect_ray(rq)
	return maxf(gy, float((hit["position"] as Vector3).y)) if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.6 else gy


const PLACE_M := 12
const PLACE_WAYS := 16


## Where she stands he cannot get down: the nearest place where he could that she can walk straight to. {way: &"ahead" | &"left" |
## &"right" | &"behind", dir: Vector3, dist: m}, or {} when there is none within PLACE_M.
func place_near(hb: HorseBody) -> Dictionary:
	var best := {}
	var kept := [hb._wet_at, hb.balked, hb._last_grade, hb._last_front]
	for k in PLACE_WAYS:
		var a := TAU * float(k) / PLACE_WAYS
		var d := Vector3(sin(hb.heading + a), 0.0, cos(hb.heading + a))
		var r := Vector3(d.z, 0.0, -d.x)
		var p := hb.global_position
		for m in range(1, PLACE_M + 1):
			if m >= int(best.get("dist", PLACE_M + 1)) or hb._blocked_along(d, 1.0, p) != &"":
				break
			p += d
			p.y = terrain.ground_y(p.x, p.z)
			if _spot_by(hb, p, d, r) != Vector3.INF:
				var off := wrapf(a, -PI, PI)
				best = {"way": &"ahead" if absf(off) < 0.8 else &"behind" if absf(off) > 2.35 else &"left" if off > 0.0 else &"right", "dir": d, "dist": m}
				break
	hb._wet_at = kept[0]
	hb.balked = kept[1]
	hb._last_grade = kept[2]
	hb._last_front = kept[3]
	return best


static var hillside := true           # (a test sets it to false to show what it was: the hill itself took the room)


func _room_at(q: Vector3, hb: HorseBody) -> bool:
	if not is_inside_tree():
		return true
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	# From the knee up: on a bank of single voxels the next step touched a body that stood right on this one, and there was never room.
	# On a hill of 35 degrees the whole body from the ground up had room nowhere: the slope itself took it.
	var knee := 0.35 if hillside else 0.0
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS
	cap.height = RigActor.HEIGHT - knee
	var qp := PhysicsShapeQueryParameters3D.new()
	qp.shape = cap
	qp.collision_mask = 1
	qp.transform = Transform3D(Basis.IDENTITY, q + Vector3(0.0, knee + cap.height * 0.5 + 0.05, 0.0))
	qp.exclude = hb.exclude
	return space.intersect_shape(qp, 1).is_empty()


func dismount(slot: int, force := false) -> Dictionary:
	if not riding.has(slot):
		return {"ok": false, "error": "not_mounted"}
	var hid := String(riding[slot])
	var hb := body(slot, hid)
	var a := _actor(slot)
	var struck := force and a != null and a.fsm.state in [ActionFSM.State.STAGGER, ActionFSM.State.HITSTUN]      # knocked out of the saddle
	var at := dismount_spot(slot, a.last_hit.get("push", Vector3.ZERO) as Vector3 if struck else Vector3.ZERO)
	if at == Vector3.INF:
		if not force:
			var there := place_near(hb)
			if not there.is_empty() and int(there["dist"]) <= LAST_STEPS_M and not _last.has(slot):
				_last[slot] = {"dir": there["dir"], "way": there["way"], "left_s": LAST_STEPS_S}
				return {"ok": false, "error": "no_room", "walks": true}
			_toast(MountData.prompt("no_room" if there.is_empty() else "no_room_%s" % there["way"]))
			return {"ok": false, "error": "no_room"}
		at = hb.global_position + Vector3(0.0, 0.1, 0.0)
	var hips_before := _hips_world(a) if a != null else Vector3.ZERO
	_release_rider(slot)
	riding.erase(slot)
	hb.mode = &"idle"
	hb.speed = 0.0
	hb.rein_in = false
	if a != null:
		if world != null:
			world.teleport_player(a, at)
		else:
			a.global_position = at
		a.face_yaw = hb.heading
		if struck:
			a.fsm.hitstop = 0.0               # (the blow's beat would hold the old pose at the new place)
			a.fsm.stagger(a.vitals.knockdown_time)
		a.begin_mount_clip(&"thrown" if struck else &"dismount", hips_before, NAN, hb)  # combat-anim: down out of the saddle, not a cut
	_restore_camera(slot)
	dismounted.emit(slot, hid)
	return {"ok": true, "error": "", "at": at}


## No room beside her, and room a few steps off: she takes them, and he gets off there. Any step of his own ends it.
const LAST_STEPS_M := 5
const LAST_STEPS_S := 6.0
var _last := {}                        # slot -> {dir, way, left_s}

func _last_steps(slot: int, hb: HorseBody, a: RigActor, dt: float) -> void:
	if not _last.has(slot):
		return
	var w: Dictionary = _last[slot]
	w["left_s"] = float(w["left_s"]) - dt
	if a.move_dir.length_squared() > 0.01:
		_last.erase(slot)
	elif float(w["left_s"]) <= 0.0:
		_last.erase(slot)
		_toast(MountData.prompt("no_room_%s" % w["way"]))
	elif dismount_spot(slot) == Vector3.INF:
		hb.led = w["dir"]
	elif absf(hb.speed) < 0.05:
		dismount(slot)
		_last.erase(slot)


static func _hips_world(a: RigActor) -> Vector3:
	if a.rig != null and a.rig.bones.has(&"hips"):
		return (a.rig.bones[&"hips"] as Node3D).global_position
	return a.global_position + Vector3(0.0, 0.55, 0.0)


func _release_rider(slot: int) -> void:
	_last.erase(slot)
	var hb := body(slot, String(riding.get(slot, "bramble"))) if terrain != null else null
	var a := _actor(slot)
	if hb != null:
		hb.rider = null
		hb.exclude = []
	if a == null:
		return
	var cb: Variant = _exec_cb.get(a.get_instance_id())
	_exec_cb.erase(a.get_instance_id())
	if cb is Callable and a.executed.is_connected(cb):
		a.executed.disconnect(cb)
	a.carrier = null
	a.velocity = Vector3.ZERO
	a.command(&"sit", {"pose": &""})
	var saved: Variant = _saved_layers.get(a.get_instance_id())
	if saved is Array:
		a.collision_layer = int((saved as Array)[0])
		a.collision_mask = int((saved as Array)[1])
		_saved_layers.erase(a.get_instance_id())


## In the saddle the player cannot fight (this release): the swing, guard, dodge or shove is undone and he is told.
func _on_rider_executed(cmd: GameCommand, slot: int) -> void:
	if not riding.has(slot):
		return
	var a := _actor(slot)
	if a == null:
		return
	var op := cmd.op
	if op == &"sit":
		return                            # X does nothing in the saddle (RigActor ignores it); interact dismounts
	if op == &"dodge" and _getting_on(slot) != null:
		_getting_on(slot).back = true      # too far up to be simply let go (HorseBody.let_off): down the way he came
	if a.saddle != null and op in [&"attack_press", &"attack_release", &"attack_retarget", &"block"]:
		return                            # a rider in a war saddle fights up there (SaddleFight, ValleySaddle): the body has it
	var refused := false
	match op:
		&"attack_press", &"shove":
			refused = true
		&"block":
			refused = bool(cmd.args.get("on", false))
		&"dodge":
			refused = true
	if not refused:
		return
	if a.fsm.state != ActionFSM.State.IDLE and a.fsm.state != ActionFSM.State.DEAD:
		a.fsm.set_block(false)
		a.fsm.call(&"_enter", ActionFSM.State.IDLE)
	if op == &"shove" and SkActs.of(host).ride_down(body(slot, String(riding[slot]))):
		return                            # cloud SK act: riding.act_ride_down
	combat_refusals += 1
	combat_refused.emit(slot, op)
	if op != &"block" or bool(cmd.args.get("on", false)):
		_toast(_refusal_line(slot))


## Why he may not do that up there. In a riding saddle the line names the war saddle; in a war saddle it is the shove, the
## dodge or the spell that needs the ground.
func _refusal_line(slot: int) -> String:
	var gear := ValleySaddle.find(host)
	return MountData.prompt("on_foot" if gear != null and gear.can_fight(slot) else "fight")


# ------------------------------------------------------------------ calling, stabling

func call_horse(slot: int, horse_id: String = "") -> Dictionary:
	if horse_id == "":
		horse_id = active_horse(slot)
	var a := _actor(slot)
	var hb := body(slot, horse_id)
	if a == null or hb == null or not (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": false, "error": "not_owned"}
	if riding.has(slot):
		return {"ok": false, "error": "mounted"}
	if hb.mode == &"stabled":                # in any town's stable: a halter and a shut door
		_toast(_horse_line(slot, "call_stabled", horse_id))
		return {"ok": false, "error": "stabled"}
	var d := hb.global_position.distance_to(a.global_position)
	var reach := MountData.rf("call_radius_m", 160.0) * float(rider_skill(_skills(), slot)["call"]) * ValleyPlaces.felt(host, slot, "call")   # cloud SK: riding
	if is_gone(slot, horse_id):
		return _dealings().whistle(host, slot, horse_id, reach)
	if d > reach:
		_toast((_horse_line(slot, "call_far", horse_id) + " " + ValleyHorseFetch.whistle_word(self, slot, horse_id, false)).strip_edges())
		return {"ok": false, "error": "too_far", "distance_m": d}
	hb.call_to(a.global_position, a)
	var over := _call_over.bind(slot, horse_id)
	if not hb.arrived.is_connected(over):
		hb.arrived.connect(over, CONNECT_ONE_SHOT)
	a.play_gesture(&"whistle")                     # combat-anim: two fingers to the lips
	_toast(_horse_line(slot, "call", horse_id))
	horse_called.emit(slot, horse_id)
	return {"ok": true, "error": "", "distance_m": d}


## She has stopped coming: beside him, or somewhere she cannot get on from (cloud W: then he hears who fetches her).
func _call_over(slot: int, horse_id: String) -> void:
	var a := _actor(slot)
	var hb := body(slot, horse_id)
	if a != null and hb != null and Vector2(a.global_position.x - hb.global_position.x, a.global_position.z - hb.global_position.z).length() > MountData.rf("call_arrive_m", 3.0) + 3.0:
		var line := ValleyHorseFetch.whistle_word(self, slot, horse_id, true)
		if line != "" and slot == _slot():
			_toast(line)


func stable_horse(slot: int, horse_id: String = "bramble") -> Dictionary:
	var hb := body(slot, horse_id)
	if hb == null or not (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": false, "error": "not_owned"}
	if String(owned[slot][horse_id]) == TAKEN:       # cloud WE: Maud knows every horse in the town, and whose she is
		return {"ok": false, "error": "not_yours", "line": HorseStock.word("maud", "not_mine", _dealings().vars(host, horse_id) if _dealings() != null else {})}
	if is_gone(slot, horse_id):
		return {"ok": false, "error": "stolen"}
	if hb.mode == &"stabled" and _at_home_stable(hb):
		return {"ok": false, "error": "already_stabled"}
	if hb.global_position.distance_to(stable_anchor()) > STABLE_NEAR_M:
		return {"ok": false, "error": "too_far"}
	if riding.has(slot):
		var r := dismount(slot, true)
		if not bool(r.get("ok", false)):
			return r
	_stall(hb)
	set_home(slot, horse_id, {})
	horse_stabled.emit(slot, horse_id)
	return {"ok": true, "error": ""}


## Whether she stands in Harrow's Stable and not in another town's (put_up).
func _at_home_stable(hb: HorseBody) -> bool:
	return stable.is_empty() or hb.global_position.distance_to(stable_anchor()) <= STABLE_NEAR_M


## Cloud X roles: puts her up in a town's stable, whose door is at `door` (TownDuties' stable row takes the price). Ridden or
## near. She stands by its wall till she is led out; a load finds her there (apply_restored).
func put_up(slot: int, door: Vector3, horse_id: String = "bramble", home := {}) -> Dictionary:
	var hb := body(slot, horse_id)
	if hb == null or not (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": false, "error": "not_owned"}
	if hb.mode == &"stabled" or hb.global_position.distance_to(door) > STABLE_NEAR_M:
		return {"ok": false, "error": "too_far"}
	if riding.has(slot):
		var r := dismount(slot, true)
		if not bool(r.get("ok", false)):
			return r
	hb.mode = &"stabled"
	_stand_by(hb, door)
	if not home.is_empty():                # cloud WE: who has her in care has her slate, and she knows the way there
		set_home(slot, horse_id, home)
	horse_stabled.emit(slot, horse_id)
	return {"ok": true, "error": ""}


## Leads her out of that stable to the door.
func lead_out(slot: int, door: Vector3, horse_id: String = "bramble") -> void:
	var hb := body(slot, horse_id)
	hb.mode = &"idle"
	show_horse(hb, true)
	hb.befriend(_actor(slot))
	_stand_by(hb, door)


## Stands her on clear ground by a door: the nearest of eight ways round it.
func _stand_by(hb: HorseBody, door: Vector3) -> void:
	for d: float in [3.0, 4.5, 6.0, 8.0]:
		for k in 8:
			var p := door + Vector3(d, 0.0, 0.0).rotated(Vector3.UP, TAU * k / 8.0)
			hb.place(Vector3(p.x, terrain.ground_y(p.x, p.z), p.z), TAU * k / 8.0)
			if _clear_for(hb):
				return


## Leads her out of her stall to stand at the rail beside the player.
func saddle_horse(slot: int, horse_id: String = "bramble") -> Dictionary:
	var hb := body(slot, horse_id)
	if hb == null or not (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": false, "error": "not_owned"}
	if hb.mode != &"stabled" or not _at_home_stable(hb):
		return {"ok": false, "error": "not_stabled"}
	# mount-b: tied at the rail's right-hand ring, on the road side, her nose over the rail (it stands lower than her
	# head) and her body clear of the stable, the trough and the bale. (She used to be put 2.2 m to the side across
	# the rail's end, through the stable's side wall and the bale.)
	var yaw := float(stable.get("yaw", 0.0))
	hb.mode = &"idle"
	show_horse(hb, true)
	for k: String in known_horses(slot):             # cloud WE: the stall she leaves is the next one's
		if body(slot, k).mode == &"stabled" and (owned.get(slot, {}) as Dictionary).has(k):
			_stall(body(slot, k))
			break
	hb.befriend(_actor(slot))
	for at: Vector3 in TIE_SPOTS:
		hb.place(_stable_point(at), yaw + PI)
		if _clear_for(hb):
			break
	if not _clear_for(hb):
		hb.place(_stable_point(TIE_SPOTS[0]), yaw + PI)
	return {"ok": true, "error": ""}


## Whether her body stands clear of the world's collision where she is (the valley's dressing can sit by the road).
func _clear_for(hb: HorseBody) -> bool:
	if not hb.is_inside_tree():
		return true
	var q := PhysicsShapeQueryParameters3D.new()
	var bx := BoxShape3D.new()
	bx.size = HorseBody.SOLID_BODY.size - Vector3(0.0, 0.1, 0.0)
	q.shape = bx
	q.collision_mask = 1
	q.transform = hb.global_transform * Transform3D(Basis.IDENTITY, HorseBody.SOLID_BODY.get_center() + Vector3(0.0, 0.05, 0.0))
	return hb.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# ------------------------------------------------------------------ interact, input, prompts

## The interact key for `slot`: dismount in the saddle, mount beside her, the stable's card at the rail. True when
## it was ours.
func try_interact(slot: int) -> bool:
	if terrain == null:
		return false
	if riding.has(slot):
		if _passing(slot) and _rein_at() != "":
			body(slot, String(riding[slot])).rein_in = true
			return true
		var on := _getting_on(slot)
		if on != null:                       # on his way up: he thinks better of it
			on.back = true
			return true
		dismount(slot)
		return true
	var t := _as_read(slot, interact_target(slot))
	match String(t.get("kind", "")):
		"mount":
			go_and_mount(slot, String(t["horse"]))
			return true
		"bags":
			_dealings().open_bags(host, slot, String(t["horse"]))   # cloud WE
			return true
		"card":
			open_stable_card(slot)
			return true
		"maud":
			return talk_to_master(slot)
	return false


## mount-b: what the interact key reaches from where `slot` stands: {"kind": "mount" (with "horse"), "card" (the
## rail) or "maud", "distance_m"}, {} for nothing. The nearest wins, so a horse tied at the rail no longer hides the
## card from someone standing at the rail; Maud is talked to only when she is clearly nearer than the rail (the rail
## is where business is done), awake and in the yard.
## Cloud Z: what this system would answer the interact key with, unless the valley's own pick is nearer (ValleyKeyGate).
func interact_target(slot: int) -> Dictionary:
	var t := _own_interact_target(slot)
	var a := _actor(slot)
	var at_her := int(_at_horse(a, body(slot, String(t["horse"])), _look(a))) if t.has("horse") else -1
	if not t.is_empty() and ValleyKeyGate.yields(host, float(t.get("distance_m", 0.0)), "horses", false, at_her, t.has("horse")):      # his own horse is never held back for the first hour's pace
		return {}
	return t


## What he read acts (as LivingValley._as_read has it for people): the screen said "Mount Bramble", he presses, and somebody who steps up
## between in that very moment does not take the key from her while he still stands by her and looks at her.
func _as_read(slot: int, t: Dictionary) -> Dictionary:
	if t.has("horse") or planted_last_step or Time.get_ticks_msec() - _hers_ms > READ_MS or host == null or ValleyKeyGate.fight_on(host) != &"":
		return t
	var own := _own_interact_target(slot)
	var a := _actor(slot)
	return own if String(own.get("kind", "")) == "mount" and _at_horse(a, body(slot, String(own["horse"])), _look(a)) else t


const READ_MS := 300                   # so long a hand needs for what the eye has read
var _hers_ms := -READ_MS - 1           # when the words on the screen were last hers
static var planted_last_step := false  # tests only: as it was, whoever stepped up in the moment of the key had it


var _meant := ""                       # the last choice between them, so that the prompt does not flicker
static var planted_nearest := false    # tests: the nearer of the two, wherever he looks


func _own_interact_target(slot: int) -> Dictionary:
	var a := _actor(slot)
	if a == null or terrain == null or a.is_down():
		return {}
	var best := {}
	var best_d := INF
	for hid: String in (owned.get(slot, {}) as Dictionary).keys():
		if bool(can_mount(slot, hid)["ok"]):
			var d := _reach(a.global_position, body(slot, hid))
			if d < best_d:
				best_d = d
				best = {"kind": "bags" if _at_bags(slot, hid, a.global_position) else "mount", "horse": hid, "distance_m": d}
	if not best.is_empty() and host != null and host.has_method(&"legacy_use"):      # left at the barrow's arch: the nearer of the two
		var by: Dictionary = host.call(&"legacy_use", a.global_position)
		if StringName(by.get("act", &"")) == &"barrow" and float(by["distance_m"]) < best_d:
			best = {}
			best_d = INF
	if not stable.is_empty() and not AwayTown.is_away(host):   # cloud Y: Harrow's Stable is the home town's
		var dc := Vector2(a.global_position.x - stable_anchor().x, a.global_position.z - stable_anchor().z).length()
		if dc <= STABLE_REACH_M and _means_rail(a, best, best_d, dc):
			best_d = dc
			best = {"kind": "card", "distance_m": dc}
		if master_here():
			var dm := Vector2(a.global_position.x - master_pos.x, a.global_position.z - master_pos.z).length()
			if dm <= ResidentTalk.TALK_REACH_M and absf(a.global_position.y - master_pos.y) < 2.5 \
					and (dm + 0.5 < best_d or String(best.get("kind", "")) == "card" and _has_to_say(slot)) and not _past_her(a, best):
				best = {"kind": "maud", "distance_m": dm}
	return best


## She is up and in her yard, in the home town.
func master_here() -> bool:
	return not stable.is_empty() and not AwayTown.is_away(host) and master_awake()


## Has a story words for him from Maud? Then the key beside her is for her, and the rail's business waits.
func _has_to_say(slot: int) -> bool:
	var ts := TalkScenes.of(host.get(&"session")) if host != null and host.get(&"session") is ValleySession else null
	return ts != null and ts.speaks(slot, MASTER_KEY)


## Rail or horse, with both in reach: what he looks at (InteractPick, the whole game's rule for the key). By the nearer of the two alone
## the key opened the stable's card for whoever stood at her left side, where one gets on, looking at her.
func _means_rail(a: RigActor, best: Dictionary, best_d: float, rail_d: float) -> bool:
	if not best.has("horse") or planted_nearest:
		return rail_d < best_d
	var hb := body(_slot(), String(best["horse"]))
	var p := a.global_position
	if best_d < AT_HER_M and not planted_angle and _off_her(a, hb) < 100.0:
		_meant = "horse"                                 # whoever touches her means her, unless his back is to her: so near, the angle says nothing
		return false
	var look := _look(a)
	var her := hb.global_position                         # of her body, chest to rump, what is most before his eyes
	for k in range(-2, 3):
		var q := hb.global_position + hb.forward() * HorseBody.BODY_HALF * k * 0.5
		if _off_look(q - p, look) < _off_look(her - p, look):
			her = q
	# Looking straight at her trunk he means her, though he stands on the very spot the rail is used from.
	var at_her := _at_horse(a, hb, look)
	var c := InteractPick.choose([{"id": "horse", "pos": Vector3(her.x, p.y, her.z), "reach": 9.0, "bias_deg": 20.0 if at_her else 0.0}, {"id": "rail", "pos": Vector3(stable_anchor().x, p.y, stable_anchor().z), "reach": 9.0}], p, look, _meant)
	if c.is_empty():
		return rail_d < best_d
	_meant = String(c["id"])
	return _meant == "rail"


const AT_HER_M := 1.0
static var planted_angle := false                        # a planted fault (test_ride_to_barrow): by the angle alone


## Degrees between his front and the nearest of her trunk.
static func _off_her(a: RigActor, hb: HorseBody) -> float:
	var f := hb.forward() * HorseBody.BODY_HALF
	var p := Vector3(a.global_position.x, hb.global_position.y, a.global_position.z)
	return _look_off(a, Geometry3D.get_closest_point_to_segment(p, hb.global_position - f, hb.global_position + f))


## Which way he looks: the scene's word for it (LivingValley.interact_forward, the lens), else his body's.
func _look(a: RigActor) -> Vector3:
	if host != null and host.has_method(&"interact_forward") and host.get(&"player_actor") == a:
		return host.call(&"interact_forward")
	return Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw))


## Whether he looks straight at the horse's trunk.
static func _at_horse(a: RigActor, hb: HorseBody, look := Vector3.ZERO) -> bool:
	for k in range(-1, 2):
		if _look_off(a, hb.global_position + hb.forward() * 0.5 * k, look) < 12.0:
			return true
	return false


static func _look_off(a: RigActor, at: Vector3, look := Vector3.ZERO) -> float:
	var way := Vector2(look.x, look.z) if look != Vector3.ZERO else Vector2(sin(a.face_yaw), cos(a.face_yaw))
	return rad_to_deg(absf(way.angle_to(Vector2(at.x - a.global_position.x, at.z - a.global_position.z))))


## Whether he looks past the stable's mistress at his horse: then he does not mean her, however near she stands.
func _past_her(a: RigActor, best: Dictionary) -> bool:
	return best.has("horse") and not planted_nearest and _at_horse(a, body(_slot(), String(best["horse"])), _look(a)) and _look_off(a, master_pos, _look(a)) > 25.0


static func _off_look(to: Vector3, look: Vector3) -> float:
	return Vector2(to.x, to.z).normalized().distance_to(Vector2(look.x, look.z)) * 60.0 + Vector2(to.x, to.z).length() * InteractPick.DEG_PER_M


## Cloud WE: whether `p` is by her flank behind the saddle, where her saddlebags hang (at the shoulder he mounts).
func _at_bags(slot: int, horse_id: String, p: Vector3) -> bool:
	var b := _book()
	if b == null or not b.has_bags(slot, horse_id):
		return false
	var hb := body(slot, horse_id)
	return (p - hb.global_position).dot(hb.forward()) < -HorseStock.rule("bags", "behind_m", 0.35)


## mount-b: opens a conversation with Maud through the valley's talk (WS3 ValleyTalk on Belorgard's people): her
## greeting by what she is doing, her own topics (data/ai/mounts.json stablemaster.talk), and the trade, which
## opens the stable's card. False when she is asleep or the valley has no talk.
func talk_to_master(slot: int) -> bool:
	if host == null or not master_awake() or slot != int(host.get(&"local_slot")):
		return false
	var t := ValleyTalk.of(host)
	var id := t.maud_person()
	if id == 0:
		return false
	t.talking_key = MASTER_KEY
	return not t.talk_to(id).is_empty()


## Maud's opening line by what her schedule has her doing now.
func master_greeting() -> String:
	var talk: Dictionary = MountData.master().get("talk", {})
	var act := String(master_entry_at(_clock_minute()).get("activity", ""))
	return String(named_now((talk.get("greet", {}) as Dictionary).get(act, ScreenWords.w("valley.mounts.harrows_stable_what_can_i_do"))))


## Her topics as menu rows (ids "maud:<topic>").
func master_topics() -> Array:
	var out: Array = []
	for t: Dictionary in (MountData.master().get("talk", {}) as Dictionary).get("topics", []):
		out.append({"id": "maud:" + String(t.get("id", "")), "label": String(t.get("label", ""))})
	if _dealings() != null:
		out.append_array(_dealings().maud_topics(host, _slot()))   # cloud WE: breeds, whose horses stand about, his own when she is gone
	return out


## Her answer to topic `topic` for `slot`: {"lines": [String], "trade": bool}. Lines are taken in turn as the topic is
## asked again; "earn" is about the orientation's step (it takes the offer, as the card's "earn" does).
func master_answer(slot: int, topic: String) -> Dictionary:
	return named_now(_answer(slot, topic))


func _answer(slot: int, topic: String) -> Dictionary:
	var talk: Dictionary = MountData.master().get("talk", {})
	if _dealings() != null:
		var k := "%d:%s" % [slot, topic]
		var we := _dealings().maud_answer(host, slot, topic, int(talk_asked.get(k, 0)))
		if not we.is_empty():
			talk_asked[k] = int(talk_asked.get(k, 0)) + 1
			return we
	if topic == "trade":
		return {"lines": [_topic_line(slot, talk, "trade")], "trade": true}
	if topic == "earn":
		var earn: Dictionary = talk.get("earn", {})
		if (owned.get(slot, {}) as Dictionary).has("bramble"):
			return {"lines": [String(earn.get("owned", ""))], "trade": false}
		choose(slot, "earn")
		var got := (owned.get(slot, {}) as Dictionary).has("bramble")
		return {"lines": [String(earn.get("lent" if is_lent(slot) else "given" if got else "how", ""))], "trade": false, "earned": got}
	return {"lines": [_topic_line(slot, talk, topic)], "trade": false}


func _topic_line(slot: int, talk: Dictionary, topic: String) -> String:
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
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if host == null or terrain == null or not is_inside_tree():
		return
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	if bool(host.get("_in_dungeon")):
		return
	var slot := _slot()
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
	if line == "":
		return
	last_toast = line
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


## Cloud Y (QA AUDIT_8): the place of the wild a rider passes ("" none). He reads its name; and while the horse still goes, the key
## slows her and asks, and only the next one sets him down.
const PASSING_MPS := 1.0

const BESIDE_MS := 250                # asked four times a second: a prompt is read, not measured, and all places are gone through
var _beside := ""
var _beside_at := -BESIDE_MS

func _place_beside() -> String:
	var now := Time.get_ticks_msec()
	if now - _beside_at >= BESIDE_MS:
		_beside_at = now
		var pl := ValleyLife.of(host).provider("places") as ValleyPlaces if host is LivingValley else null
		_beside = pl.place_beside(host, host.player_actor.global_position) if pl != null and host.player_actor != null else ""
	return _beside


## The outlaws of the crag see a man at 22 m, and each keeps his own round: the word comes so far before the nearest of them could see
## him that it can be read and obeyed at a gallop: two seconds (25 m) and the way she needs to stand (14 m).
const REIN_M := 40.0
const CAMP := "bandit_camp"

## The outlaws' camp, while he rides at it, is not seen yet, and somebody there would see him ("" none).
func _camp_ahead() -> String:
	var ce := (host as LivingValley).combat_encounters if host is LivingValley else null
	if ce == null or not is_instance_valid(ce) or host.player_actor == null:
		return ""
	var near: Array = ce.awareness_rows(host.player_actor.global_position).filter(func(r: Dictionary) -> bool: return not bool(r["wolf"]) and float(r["dist"]) <= float(r["notice_m"]) + REIN_M)
	if near.is_empty() or near.any(func(r: Dictionary) -> bool: return bool(r["knows"])):
		return ""
	var pl := ValleyLife.of(host).provider("places") as ValleyPlaces
	return String((pl.wp.places.get(CAMP, {}) as Dictionary).get("title", "")) if pl != null else ""


## What the key reins her in for ("" nothing): a camp that would see him, else the place he passes.
func _rein_at() -> String:
	var now := Time.get_ticks_msec()
	if now - _camp_at >= BESIDE_MS:
		_camp_at = now
		_camp = _camp_ahead()
	return _camp if _camp != "" else _place_beside()


var _camp := ""
var _camp_at := -BESIDE_MS


func _passing(slot: int) -> bool:
	var hb := body(slot, String(riding[slot]))
	return hb != null and absf(hb.speed) > PASSING_MPS


## Whether `text` is the saddle's own line, which stands there for as long as he rides with nothing beside him. It is nobody's words: taken for
## words, it kept every meeting off the road of whoever rode (RoadQuiet, ValleyLife.tick).
static func is_saddle_words(text: String) -> bool:
	return not planted_saddle_speaks and text == "[@interact] " + MountData.prompt("dismount")


## The prompt the local player should read now ("" none): "[@interact] Dismount", "[@interact] Mount Bramble".
## The marker names the action; the HUD draws the key the player has bound to it (UiKeyCap.marker_cap).
var _words_of := ""                     # whose words prompt_for gave last (the kind of its target)

func prompt_for(slot: int) -> String:
	_words_of = ""
	var a := _actor(slot)
	var mounting_now := a != null and a.anim != null and a.anim.mount_active()
	if riding.has(slot):
		if mounting_now:
			return ""                                # on his way up, or down
		var by := _rein_at() if _passing(slot) else _place_beside()
		return "[@interact] %s" % (MountData.prompt("dismount") if by == "" else MountData.prompt("rein_in" if _passing(slot) else "dismount_at").replace("{place}", by))
	var t := interact_target(slot)
	var kind := String(t.get("kind", ""))
	_words_of = kind
	if mounting_now and (a.anim._mclip == &"mount" or kind in ["mount", "bags"]):
		return ""
	match kind:
		"mount":
			return "[@interact] %s%s" % [_horse_line(slot, "mount", String(t["horse"])), _keep_tag(slot, String(t["horse"]))]
		"bags":
			return "[@interact] %s" % HorseStock.word("horse", "bags", HorseStock.vars_of(String(t["horse"])))
		"card":
			return "[@interact] %s" % String(MountData.stable().get("name", ScreenWords.w("valley.mounts.the_stable")))
		"maud":
			return "[@interact] %s" % MountData.prompt("talk_maud")
	return ""


func _sync_prompt() -> void:
	var txt := String(named_now(prompt_for(_slot())))
	if txt != "" and _words_of == "mount":
		_hers_ms = Time.get_ticks_msec()
	_prompt_owned = ValleyKeyGate.put_words(host, txt, last_prompt, _prompt_owned)
	last_prompt = txt


func _clear_prompt() -> void:
	if not _prompt_owned:
		return
	_prompt_owned = false
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"clear_prompt"):
		(h as Object).call(&"clear_prompt")


# ------------------------------------------------------------------ the stable's card

func open_stable_card(slot: int) -> void:
	_card_slot = slot
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "StableCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get("hud_orchestrator"), slot)
	_present_card({})
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


## mount-b: whether Maud is up and about (her schedule has her somewhere in the yard, not asleep in the loft). She
## trades only then.
func master_awake() -> bool:
	return not AwayTown.is_away(host) and not master_dead() and String(master_entry_at(_clock_minute()).get("at", "")) != ""


func _people() -> Object:
	var s := _session()
	return s.deeds.store if s != null and s.deeds != null else null


## She is dead and nobody has taken the stable yet: nothing is sold or earned; his own horse he leads out himself.
func master_dead() -> bool:
	var st := _people()
	if st == null:
		return false
	if ((st.lives as Dictionary).get("empty", {}) as Dictionary).has(MASTER_KEY):
		return true
	var id := int(st.person_by_key(StringName(MASTER_KEY)))
	return id != 0 and (int(st.persons[id].flags) & PeopleEnums.P_ALIVE) == 0


## The words of the stable with its present keeper's name in them.
func named_now(v: Variant) -> Variant:
	var st := _people()
	if st == null or not ((st.lives as Dictionary).get("posts", {}) as Dictionary).has(MASTER_KEY):
		return v
	if v is String:
		return TownLives.renamed(st.lives, MASTER_KEY, v)
	if v is Array:
		return (v as Array).map(named_now)
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = named_now(v[k])
		return out
	return v


## Why nobody trades here now.
func closed_line(hint := false) -> String:
	if master_dead():
		return MountData.line("empty_hint" if hint else "empty")
	return String(named_now(MountData.line("shut_hint" if hint else "asleep")))


func card_choices(slot: int) -> Array:
	var hid := "bramble"
	var hname := String(MountData.horse(hid).get("name", ScreenWords.w("valley.mounts.bramble")))
	var price := price_cp(hid)
	var out: Array = []
	var awake := master_awake()
	var shut := closed_line(true)
	if not (owned.get(slot, {}) as Dictionary).has(hid) or is_lent(slot, hid):
		var sess := _session()
		var have := sess.surfaces.coin_of(slot) if (sess != null and sess.surfaces != null and sess.surfaces.has_player(slot)) else 0
		out.append({"id": "buy", "text": ScreenWords.w("valley.mounts.buy", {"hname": hname, "money": VoiceWords.money(price)}),
			"hint": shut if not awake else ((ScreenWords.w("valley.mounts.your_purse_holds", {"money": VoiceWords.money(have)})) if have >= price else (ScreenWords.w("valley.mounts.your_purse_holds_she_costs", {"money": VoiceWords.money(have), "price": int(price)}))),
			"enabled": awake and have >= price})
		if quest_offer.has(slot):
			out.append({"id": "earn", "text": String(quest_offer[slot]), "hint": ScreenWords.w("valley.mounts.maud_may_have_work_that_would") if awake else shut, "enabled": awake})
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
	out.append_array(ValleyHorseFetch.rows(self, slot, stable_anchor(), awake, shut))      # cloud W: one that is out of his reach is brought
	if _dealings() != null:
		out.append_array(_dealings().stable_rows(host, slot, awake, shut))   # cloud WE: the others for sale, saddlebags, one bought back
	if awake:
		out.append({"id": "talk", "text": ScreenWords.w("valley.mounts.talk_with", {"name": String(MountData.master().get("name", ScreenWords.w("valley.mounts.maud")))}), "hint": "", "enabled": true})
	var gear := ValleySaddle.find(host)
	if gear != null and owns_horse(slot):
		var row := gear.stable_card_row(slot)            # lane N water: tack and gear
		if not gear.owns_item(slot, "war_saddle"):
			row["hint"] = MountData.line("war_saddle_hint").format({"price": int(MountGear.item("war_saddle").get("price_cp", 0))})
		out.append(row)
	out.append({"id": "leave", "text": ScreenWords.w("valley.land.leave"), "hint": "", "enabled": true})
	return out


func _present_card(notice: Dictionary) -> void:
	var slot := _card_slot
	var hid := "bramble"
	master_entry = master_entry_at(_clock_minute())
	var body_line := closed_line() if master_dead() or String(master_entry.get("at", "x")) == "" else \
		(MountData.line("sell") if not (owned.get(slot, {}) as Dictionary).has(hid) else MountData.line("greet"))
	var facts: Array = [{"k": ScreenWords.w("valley.mounts.horse"), "v": ScreenWords.w("valley.mounts.a_bay_mare", {"name": String(MountData.horse(hid).get("name", ""))})},
		{"k": ScreenWords.w("valley.mounts.price"), "v": VoiceWords.money(price_cp(hid))}]
	var kept := own_horse_of(slot)
	if kept != "" and keeps():
		hid = kept
		var kr := keep_of(slot, hid)
		facts = [{"k": ValleyHorseKeep.word("fact_belly", {"name": String(MountData.horse(hid).get("name", ""))}), "v": ValleyHorseKeep.word("v_" + ValleyHorseKeep.belly_word(kr))},
			{"k": ValleyHorseKeep.word("fact_shoes"), "v": ValleyHorseKeep.word("s_" + ValleyHorseKeep.shoe_word(kr))}]
		if int(kr["owed"]) > 0:
			facts.append({"k": ValleyHorseKeep.word("fact_slate", home_words(slot, hid)), "v": VoiceWords.money(int(kr["owed"]))})
		if String(master_entry.get("at", "x")) != "" and not master_dead():
			body_line = ValleyHorseKeep.word("slate_full") if int(kr["owed"]) >= ValleyHorseKeep.num("slate_max_cp") else body_line + " " + ValleyHorseKeep.word("keep")
	_card.present(named_now({
		"title": String(MountData.stable().get("name", ScreenWords.w("valley.mounts.harrows_stable"))),
		"subtitle": ScreenWords.w("valley.mounts.stablemaster", {"name": String(MountData.master().get("name", ""))}),
		"body": body_line,
		"facts": facts,
		"notice": notice,
		"choices": card_choices(slot),
		"show_hints": true,
		"realm_material": "forge_iron",
	}))


func choose(slot: int, choice_id: String) -> Dictionary:
	var out: Dictionary = {}
	if choice_id.get_slice(":", 0) in ["buy", "earn", "shoe", "settle", "fetch", "fetchpay"] and not master_awake():
		return {"ok": false, "error": "closed", "line": closed_line()}
	if choice_id.begins_with("horse_") and _dealings() != null:
		return _dealings().stable_choice(host, slot, choice_id)      # cloud WE
	var hid := choice_id.get_slice(":", 1) if choice_id.contains(":") else "bramble"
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
	return out


func _on_card_choice(choice_id: String) -> void:
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	if choice_id == "talk":
		_card.dismiss()
		talk_to_master(_card_slot)
		return
	if choice_id == "gear" and ValleySaddle.find(host) != null:
		_card.dismiss()
		ValleySaddle.find(host).open_card(_card_slot)   # lane N water: the gear card
		return
	var out := choose(_card_slot, choice_id)
	if bool(out.get("card", false)):
		return                                # cloud WE: another card stands in its place
	if choice_id == "earn" or (bool(out.get("ok", false)) and choice_id.get_slice(":", 0) in ["saddle", "stable"]):
		_card.dismiss()
		_toast(String(out.get("line", "")))
		return
	_present_card({"title": ScreenWords.w("valley.mounts.harrows_stable"), "text": String(out.get("line", ""))})


func _on_card_dismissed() -> void:
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ the stablemaster

func _clock_minute() -> int:
	var ai: Variant = host.get("ai_director") if host != null else null
	if ai is AiDirector and (ai as AiDirector).clock != null:
		return (ai as AiDirector).clock.minute_of_day()
	return 12 * 60


## Maud's schedule entry at `minute` (data/ai/mounts.json stablemaster.schedule).
static func master_entry_at(minute: int) -> Dictionary:
	for e_v: Variant in (MountData.master().get("schedule", []) as Array):
		var e := e_v as Dictionary
		if AiData.in_window(minute, AiData.parse_hm(String(e["from"])), AiData.parse_hm(String(e["to"]))):
			return e
	return {}


func stablemaster_pos() -> Vector3:
	return master_pos


var _master_name := ""


func _keeper() -> String:
	return String(named_now(String(MountData.master().get("name", ""))))


func _build_master() -> void:
	_master_name = _keeper()
	master_entry = master_entry_at(_clock_minute())
	var at := String(master_entry.get("at", "master"))
	master_pos = stable.get(at if at != "" else "stall_l", stable.get("master", Vector3.ZERO))
	if not visuals:
		return
	var m := MountData.master()
	var lk: Dictionary = m.get("look", {})
	var heir := _master_name != String(m.get("name", ""))
	var person := {person_seed = 7919 * 31 + 4421 + (_master_name.hash() & 0xFFFF if heir else 0), lineage_seed = AiData.key_id(String(m.get("key", "maud_harrow"))) & 0xFFFF,
		culture = &"hearthfolk", role = StringName(String(lk.get("role", "commoner"))), wealth = StringName(String(lk.get("wealth", "common"))),
		sex = StringName(String(lk.get("sex", "f"))), age_band = StringName(String(lk.get("age_band", "adult")))}
	var ctx := {culture = &"hearthfolk", wealth = person.wealth, variety = 1.0, gore = "off"}
	var d := CrowdRigFactory._describe(person, ctx)
	var sm := ShaderMaterial.new()
	sm.shader = ResourceLoader.load("res://shaders/voxel.gdshader") as Shader
	var gm := ShaderMaterial.new()
	gm.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader") as Shader
	var rig := CrowdRig.from_desc(d["desc"], sm, gm)
	rig.name = "Stablemaster_" + String(m.get("key", "maud_harrow"))
	rig.set_meta(&"speaker", String(named_now(String(m.get("speaker", "")))))
	add_child(rig)
	master_rig = rig
	_master_anim = RigAnimator.new(RigWorld.style())
	_master_anim.on_floor = true


## mount-b: the way from `from` to `to` (world) that keeps to the open front: out of a stall by the gap between its
## front posts nearest her, along the yard line, in by the gap nearest where she is going; never through a post, a wall
## or the partition. Waypoints on the ground, `to` last.
func master_route(from: Vector3, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var xf: Transform3D = stable.get("xf", Transform3D.IDENTITY)
	var inv := xf.affine_inverse()
	var a := inv * from / S
	var b := inv * to / S
	var a_in := a.z < 0.0 and absf(a.x) < 34.0
	var b_in := b.z < 0.0 and absf(b.x) < 34.0
	if a_in and b_in and signf(a.x) == signf(b.x):
		out.append(to)                   # within one stall (the partition is the only wall inside)
		return out
	if a_in:
		var da := _door_x(a.x)
		out.append(_stable_point(Vector3(da, 0.0, STALL_IN_Z)))
		out.append(_stable_point(Vector3(da, 0.0, YARD_Z)))
	elif a.z < 14.0:
		out.append(_stable_point(Vector3(a.x, 0.0, YARD_Z)))   # onto the yard line first (clear of the posts)
	if b_in:
		var db := _door_x(b.x)
		out.append(_stable_point(Vector3(db, 0.0, YARD_Z)))
		out.append(_stable_point(Vector3(db, 0.0, STALL_IN_Z)))
	elif b.z < 14.0:
		out.append(_stable_point(Vector3(b.x, 0.0, YARD_Z)))
	out.append(to)
	return out


## The gap into the stall on `x`'s side of the partition nearest `x`.
static func _door_x(x: float) -> float:
	var best := INF
	for d: float in STALL_DOORS:
		if (d < 0.0) == (x < 0.0) and absf(d - x) < absf(best - x):
			best = d
	return best


func _tick_master(dt: float) -> void:
	master_entry = master_entry_at(_clock_minute())
	var at := String(master_entry.get("at", "")) if not AwayTown.is_away(host) and not master_dead() else ""
	if at != "" and master_rig != null and _master_name != _keeper():
		master_rig.queue_free()                      # somebody else has the stable
		_build_master()
	var goal := at if at != "" else "stall_l"
	var target: Vector3 = stable.get(goal + "_groom", stable.get(goal, master_pos))
	if goal != _master_goal or master_path.is_empty():
		_master_goal = goal
		master_path = master_route(master_pos, target)
	var spd := 0.0
	var to := Vector3.ZERO
	# She stops what she is doing to talk (and faces the player, below).
	var vt := host.get_node_or_null(ValleyTalk.NODE_NAME) as ValleyTalk if host != null else null
	var held := vt != null and vt.is_open() and vt.talking_key == MASTER_KEY
	var left := 0.0 if held else dt * 1.3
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
	if at == "":
		# Asleep in the loft: she is not drawn and goes straight to where she wakes.
		master_pos = target
		master_path.clear()
		spd = 0.0
	if master_rig == null:
		return
	master_rig.visible = at != ""
	master_rig.position = master_pos
	if spd > 0.0:
		master_rig.rotation.y = atan2(to.x, to.z)
	else:
		var a := _actor(_slot())
		if a != null:
			var lk := a.global_position - master_pos
			master_rig.rotation.y = atan2(lk.x, lk.z)
	_master_anim.speed = spd
	_master_anim.local_vel = Vector3(0.0, 0.0, spd)
	(master_rig as VoxelRig).set_pose(_master_anim.evaluate(dt))


# ------------------------------------------------------------------ the world around a rider

func _physics_process(dt: float) -> void:
	if terrain == null:
		return
	var slot := _slot()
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
			var on := _getting_on(slot)
			if on != null:
				_on_the_way(slot, on, a, hb)
				if not riding.has(slot):
					return
			_last_steps(slot, hb, a, dt)
			if not riding.has(slot):
				return
			_react_residents(hb)
			hb.folk_pace = _folk_pace(hb, a)
			_ridden(slot, String(riding[slot]), hb, dt)
	_accum += dt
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
	_lantern = HungLanternT.new()
	_lantern.hang(self, "StableLantern", xf * (LANTERN_AT * S), xf.basis, {"energy": 1.9})


func _burn_lantern() -> void:
	var rig: Variant = host.get(&"atmosphere_rig") if _lantern != null and is_instance_valid(_lantern) and host != null else null
	if rig is AtmosphereRig and is_instance_valid(rig):
		_lantern.burn(WeatherActs.lamp_hour(host, (rig as AtmosphereRig).get_hour()))


func _process(dt: float) -> void:
	_burn_lantern()
	_drive_camera(_slot(), dt)
	if terrain != null:
		_sync_prompt()      # every frame, after the body has moved: the words never lag the key (ValleyKeyGate.put_words)


func _residents() -> ValleyResidents:
	var ai: Variant = host.get("ai_director") if host != null else null
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		return (ai as AiDirector).residents
	return null


## Belorgard's people step out of a horse's way (wider than they do for a walker) and some say something about it.
func _react_residents(hb: HorseBody) -> void:
	var res := _residents()
	if res == null:
		return
	var hp := Vector2(hb.global_position.x, hb.global_position.z)
	var fwd := Vector2(hb.forward().x, hb.forward().z)
	var mw := MountData.rf("make_way_m", 2.8)
	var rm := MountData.rf("remark_m", 5.0)
	var moving := absf(hb.speed) > 0.5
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


const FOLK_SEEN_M := 24.0            # from the full gallop to a walk takes her eighteen


## The most that people on foot in her way let her go, m/s (INF: nobody is). With a weapon in his hand he drives her on.
func _folk_pace(hb: HorseBody, a: RigActor) -> float:
	if hb.speed < 1.0 or a.weapon != null and a.rig != null and not a.rig.stowed:
		return INF
	var hp := Vector2(hb.global_position.x, hb.global_position.z)
	var fwd := Vector2(hb.forward().x, hb.forward().z)
	var best := INF
	var res := _residents()
	if res != null:
		for g: ValleyResidents.Agent in res.agents:
			if (g.phase == ValleyResidents.PH_AT or g.phase == ValleyResidents.PH_WALK) and g.seat_id == "":
				best = minf(best, _in_way(Vector2(g.pos.x, g.pos.z) - hp, fwd, 1.4))
	var life := ValleyLife.of(host) if host != null and host.has_meta(ValleyLife.META) else null
	var rl: RoadLife = life.provider("roadlife") as RoadLife if life != null else null
	if rl != null:
		for p: Dictionary in rl.near():
			if p.has("pos"):
				best = minf(best, _in_way(Vector2((p["pos"] as Vector3).x, (p["pos"] as Vector3).z) - hp, fwd, 2.4))      # a party walks abreast
	return best


static func _in_way(to: Vector2, fwd: Vector2, half: float) -> float:
	var along := to.dot(fwd)
	return HorseBody.pace_for(along, to.cross(fwd), half) if along < FOLK_SEEN_M else INF


func _remark(res: ValleyResidents, a: ValleyResidents.Agent, hb: HorseBody) -> void:
	var fast := hb.gait == &"canter" or hb.gait == &"gallop"
	var lines := MountData.remarks(fast)
	if lines.is_empty():
		return
	var line := String(lines[posmod(a.eid + remarks_said, lines.size())])
	remarks_said += 1
	last_remark = "%s: %s" % [a.speaker, line]
	if res.gate != null:
		var listener := hb.global_position
		res.gate.say(a.speaker, line, {"speaker_pos": a.pos, "listener_pos": listener, "listener_forward": hb.forward(),
			"priority": AmbientBarkGate.PRIORITY_BARK, "head_node": a.rig if (a.drawn and a.rig != null) else null,
			"head_height": a.rig.height if a.rig != null else 1.7})


# ------------------------------------------------------------------ the camera in the saddle

## Third person: the boom, pivot and FOV ease toward the gait's numbers (data gaits[].cam); first person needs
## nothing: the eye rides in the rider's head. Restored on dismount.
func _drive_camera(slot: int, dt: float) -> void:
	if not riding.has(slot):
		return
	var ctrl: Variant = host.get("player_ctrl") if host != null else null
	if not (ctrl is PlayerController) or not is_instance_valid(ctrl):
		return
	var pc := ctrl as PlayerController
	var hb := body(slot, String(riding[slot]))
	if hb == null:
		return
	var cam: Array = MountData.gait(hb.gait).get("cam", [5.2, 1.5, 0.0])
	var k := 1.0 - exp(-3.0 * maxf(dt, 0.0))
	pc.tp_distance = lerpf(pc.tp_distance, float(cam[0]), k)
	pc.tp_height = lerpf(pc.tp_height, float(cam[1]), k)
	pc.tp_fov_offset = lerpf(pc.tp_fov_offset, 0.0 if pc.motion_reduction else float(cam[2]), k)


## The camera numbers the gait asks for (tests).
static func camera_for(gait: StringName) -> Array:
	return MountData.gait(gait).get("cam", [5.2, 1.5, 0.0])


func _restore_camera(slot: int) -> void:
	var saved: Variant = _cam_saved.get(slot)
	_cam_saved.erase(slot)
	var ctrl: Variant = host.get("player_ctrl") if host != null else null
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
	var s := _session()
	return s != null and s.player_needs_mode != NeedsSim.MODE_OFF


func _today() -> int:
	var s := _session()
	return int(s.chronicle.call(&"get_tick")) / 1440 if (s != null and s.chronicle != null) else 0


func keep_of(slot: int, horse_id: String = "bramble") -> Dictionary:
	var k := "%d:%s" % [slot, horse_id]
	if not _keep.has(k):
		_keep[k] = ValleyHorseKeep.fresh(_today())
	return _keep[k]


## Where she stands as her food goes: "stall", "grass" (open turf round her, out of town) or "bare".
func pasture(hb: HorseBody) -> String:
	if hb.mode == &"stabled":
		return "stall"
	var p := hb.global_position
	if not AwayTown.is_away(host) and world != null and world.landscape != null:
		var cross: Variant = world.landscape.landmarks.get("market_cross", null)
		if cross is Vector3 and Vector2((cross as Vector3).x - p.x, (cross as Vector3).z - p.z).length() < float(ValleyHorseKeep.cfg().get("town_m", 45.0)):
			return "bare"
	var turf := 0
	for i in 12:
		var a := TAU * float(i) / 12.0
		var q := p + Vector3(sin(a), 0.0, cos(a)) * (3.0 if i % 2 == 0 else 7.0)
		q.y = terrain.ground_y(q.x, q.z)
		if ground_kind(q, terrain.on_road(q.x, q.z)) == &"turf" and not (_last_surface == int(VoxelPalette.Surface.SOIL) and WeatherActs.lies(_session()) == WeatherActs.LIES_DAMP):      # (damp earth is only soft, no grass grows on it)
			turf += 1
	return "grass" if turf >= 5 else "bare"


func _winter() -> bool:
	var s := _session()
	var ws: Variant = s.get(&"weather_sim") if s != null else null
	return ws is WeatherClimateSim and String((ws as WeatherClimateSim).season).to_lower() == "winter"


## The days since her keep was last looked at, a day at a time (each frame of the slow tick: nothing to do on most).
func _tick_keep() -> void:
	var today := _today()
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
	var sess := _session()
	var has := sess != null and sess.surfaces != null and sess.surfaces.has_player(slot)
	var paid := 0
	var said := ""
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
				_walk_home(slot, hid, hb)
	if has and sess.purse != null:
		sess.purse.reconcile(slot)
	if said != "":
		_keep_tell(slot, hid, ValleyHorseKeep.word(said, home_words(slot, hid)))
	elif paid > 0:
		_keep_tell(slot, hid, ValleyHorseKeep.word("boy", {"name": String(MountData.horse(hid).get("name", "")), "price": VoiceWords.money(paid)}))


## A word about her, in the journal and to the local player.
func _keep_tell(slot: int, hid: String, text: String) -> void:
	if slot == _slot():
		_toast(text)
	var s := _session()
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": "horse", "title": String(MountData.horse(hid).get("name", "")), "body": text})
		s.surfaces.flush()


## Her shoes wear under him; when one works loose or is cast he hears of it at once.
func _ridden(slot: int, hid: String, hb: HorseBody, dt: float) -> void:
	if not keeps() or absf(hb.speed) < 0.05:
		return
	var k := "%d:%s" % [slot, hid]
	if not _wear_carry.has(k):
		_wear_carry[k] = {}
	if ValleyHorseKeep.wear(keep_of(slot, hid), absf(hb.speed) * dt, hb.on_road, _wear_carry[k]):
		_keep_tell(slot, hid, ValleyHorseKeep.word(ValleyHorseKeep.shoe_word(keep_of(slot, hid)), home_words(slot, hid)))


## In the saddle she lets him know what she lacks (once a day), with a snort.
func _keep_says(slot: int, hid: String) -> void:
	if not keeps():
		return
	var rec := keep_of(slot, hid)
	var what := ValleyHorseKeep.belly_word(rec)
	what = what if what != "" else ValleyHorseKeep.shoe_word(rec)
	if what == "" or int(rec["nag"]) == _today():
		return
	rec["nag"] = _today()
	_toast(ValleyHorseKeep.word(what, home_words(slot, hid)))
	var hb := body(slot, hid)
	if hb != null:
		play_mount(&"horse_snort_1", hb.global_position + hb.forward() * 1.3 + Vector3(0.0, 1.5, 0.0), slot, -4.0, 20.0, 0.9)


func _keep_tag(slot: int, hid: String) -> String:
	if not keeps():
		return ""
	var rec := keep_of(slot, hid)
	var what := ValleyHorseKeep.belly_word(rec)
	what = what if what != "" else ValleyHorseKeep.shoe_word(rec)
	return " (%s)" % ValleyHorseKeep.word("tag_" + what) if what != "" else ""


## The stable card's rows about her keep: shoes once they are half gone, the slate while there is anything on it.
func _keep_rows(slot: int, hid: String, awake: bool) -> Array:
	var out: Array = []
	if not keeps() or is_gone(slot, hid) or String((owned.get(slot, {}) as Dictionary).get(hid, "")) == TAKEN:
		return out
	var tail := "" if hid == "bramble" else ":" + hid
	var rec := keep_of(slot, hid)
	var hb := body(slot, hid)
	var sess := _session()
	var have := sess.surfaces.coin_of(slot) if sess.surfaces != null and sess.surfaces.has_player(slot) else 0
	var hname := String(MountData.horse(hid).get("name", ""))
	if int(rec["shoes"]) < ValleyHorseKeep.num("offer_below_m"):
		var price := ValleyHorseKeep.num("shoes_cp")
		var near := hb != null and (hb.mode == &"stabled" or hb.global_position.distance_to(stable_anchor()) <= STABLE_NEAR_M)
		out.append({"id": "shoe" + tail, "text": ValleyHorseKeep.word("shoe", {"name": hname, "price": VoiceWords.money(price)}), "enabled": awake and near and have >= price,
			"hint": MountData.line("shut_hint") if not awake else (ScreenWords.w("valley.mounts.bring_her_to_the_yard_first") if not near else (ValleyHorseKeep.word("shoe_hint") if have >= price
				else ValleyHorseKeep.word("shoe_short", {"price": VoiceWords.money(price), "have": VoiceWords.money(have)})))})
	if int(rec["owed"]) > 0 and not rec.has("home"):        # what stands on another stable's slate is paid there
		out.append({"id": "settle" + tail, "text": ValleyHorseKeep.word("settle", home_words(slot, hid).merged({"price": VoiceWords.money(int(rec["owed"]))})), "enabled": awake and have > 0,
			"hint": ValleyHorseKeep.word("settle_hint", {"n": int(rec["owed"]) / maxi(1, ValleyHorseKeep.num("stable_day_cp"))}) if awake else MountData.line("shut_hint")})
	return out


func _keep_pay(slot: int, cp: int) -> void:
	var sess := _session()
	sess.surfaces.credit_coin(slot, -cp)
	if sess.purse != null:
		sess.purse.reconcile(slot)
	var deeds: Variant = sess.get(&"deeds")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)


func shoe_horse(slot: int, horse_id: String = "bramble") -> Dictionary:
	var row: Array = _keep_rows(slot, horse_id, master_awake()).filter(func(r: Dictionary) -> bool: return String(r["id"]).get_slice(":", 0) == "shoe")
	if not owns_horse(slot) or row.is_empty() or not bool((row[0] as Dictionary)["enabled"]):
		return {"ok": false, "error": "not_now", "line": String((row[0] as Dictionary)["hint"]) if not row.is_empty() else ""}
	_keep_pay(slot, ValleyHorseKeep.num("shoes_cp"))
	keep_of(slot, horse_id)["shoes"] = ValleyHorseKeep.num("shoes_m")
	return {"ok": true, "error": "", "paid": ValleyHorseKeep.num("shoes_cp"), "line": ValleyHorseKeep.word("shod")}


## Pays what the purse can of Maud's slate.
func settle_slate(slot: int, horse_id: String = "bramble") -> Dictionary:
	var rec := keep_of(slot, horse_id)
	var sess := _session()
	var cp := mini(int(rec["owed"]), sess.surfaces.coin_of(slot)) if sess != null and sess.surfaces != null else 0
	if cp <= 0:
		return {"ok": false, "error": "nothing", "line": ""}
	_keep_pay(slot, cp)
	rec["owed"] = int(rec["owed"]) - cp
	var left := int(rec["owed"])
	return {"ok": true, "error": "", "paid": cp, "line": ValleyHorseKeep.word("settled" if left == 0 else "settled_part", home_words(slot, horse_id).merged({"price": VoiceWords.money(cp), "left": VoiceWords.money(left)}))}


# ------------------------------------------------------------------ saving

## The slot's horses as ValleyMountSave records (positions coarse: whole centimetres, on the ground under them).
func capture_slot(slot: int) -> Dictionary:
	var horses: Array = []
	var mine: Dictionary = owned.get(slot, {})
	var ids := mine.keys()
	ids.sort()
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
	var out := ValleyMountSave.make_slot(horses)
	var goods := _book().to_dict(slot) if _book() != null else {}
	if not goods.is_empty():
		out["goods"] = goods                 # cloud WE: whose horse he has, saddlebags, his own when she is gone (HorseBook)
	if not horses.is_empty() or not goods.is_empty():
		out["stables"] = kept_stables.merged(_stood, true)      # where her stable stands: it is there again after every load
	return out


## Puts back what a load read for `slot` (a load that had nothing for it leaves the slot with no horse).
func apply_restored(slot: int, d: Dictionary) -> void:
	if riding.has(slot):
		_release_rider(slot)
		riding.erase(slot)
		_restore_camera(slot)
	var a0 := _actor(slot)
	if a0 != null and a0.anim != null:
		a0.anim.mount_off()
	owned.erase(slot)
	for k0: Variant in _keep.keys():
		if String(k0).begins_with("%d:" % slot):
			_keep.erase(k0)
	for hb_v: Variant in _ensure_bodies(slot).values():
		var hb0 := hb_v as HorseBody
		hb0.owner_slot = -1
		hb0.stamina = MountData.rf("stamina_max", 100.0)
		hb0.blown = false
		_stall(hb0)
	if _book() != null:
		_book().from_dict(slot, d.get("goods", {}) as Dictionary if d.get("goods") is Dictionary else {})
	var ride_id := ""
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
		hb.winded = hb.stamina <= MountData.rf("winded_at", 30.0)
		hb.blown = hb.stamina < MountData.rf("blown_until", 35.0) and hb.stamina <= 0.0
		match String(h["state"]):
			"stabled":
				_stall(hb)
				if not stable.is_empty() and ValleyMountSave.horse_pos(h).distance_to(stable_anchor()) > STABLE_NEAR_M:
					hb.place(ValleyMountSave.horse_pos(h), ValleyMountSave.horse_yaw(h))      # another town's stable has her
					show_horse(hb, true)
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
	if _dealings() != null:
		_dealings().settle(host, self, slot)         # cloud WE: the others at their rails, his own where she is kept
	restored_echo[slot] = capture_slot(slot)
	if ride_id != "" and _actor(slot) != null:
		var hb2 := body(slot, ride_id)
		var a := _actor(slot)
		a.global_position = hb2.global_position + Vector3(-1.0, 0.1, 0.0)
		var r := mount(slot, ride_id) if _reach(a.global_position, hb2) <= MountData.rf("mount_reach_m", 2.4) else {"ok": false}
		if not bool(r.get("ok", false)):
			push_warning("ValleyMounts: could not put the rider back in the saddle (%s)" % str(r))


# ------------------------------------------------------------------ queries (tests, perf)

func draw_meshes() -> int:
	var n := 1 if _stable_node != null else 0
	for d: Variant in bodies.values():
		for hb: Variant in (d as Dictionary).values():
			n += (hb as HorseBody).draw_meshes()
	return n


# ------------------------------------------------------------------ cloud SK: the riding tree

func _skills() -> SkillBook:
	var sess := _session()
	return SkillBook.of(sess) if sess != null else null


## The rider's tree on the horse: {speed (riding.speed_mult), drain (riding.drain_mult), call
## (riding.call_radius_mult)}; all 1.0 with no book or no perk.
static func rider_skill(b: SkillBook, slot: int) -> Dictionary:
	if b == null:
		return {"speed": 1.0, "drain": 1.0, "call": 1.0}
	return {"speed": b.fx(slot, "riding.speed_mult"), "drain": b.fx(slot, "riding.drain_mult"),
		"call": b.fx(slot, "riding.call_radius_mult")}


## Puts the rider's tree on the horse he rides (HorseBody.rider_speed, rider_drain); every other horse of the slot
## goes back to 1.0 (a horse runs on her own legs when nobody rides her).
func _apply_rider_skill(slot: int) -> void:
	var rs := rider_skill(_skills(), slot)
	var ridden := String(riding.get(slot, ""))
	for hid: Variant in (bodies.get(slot, {}) as Dictionary):
		var hv: Variant = (bodies[slot] as Dictionary)[hid]
		if not is_instance_valid(hv) or not (hv is HorseBody):
			continue
		var hb := hv as HorseBody
		var on := String(hid) == ridden and hb.mode == &"ridden"
		hb.rider_speed = float(rs["speed"]) if on else 1.0
		hb.rider_drain = float(rs["drain"]) if on else 1.0

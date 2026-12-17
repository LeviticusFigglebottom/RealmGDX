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
## mounts, dismounts or opens the stable's card; `call_horse` whistles. Fighting from the saddle is not in this
## release: an attack, guard, dodge or shove asked for in the saddle does nothing but tell the player to dismount.

signal mount_acquired(slot: int, horse_id: String, how: String)
signal mounted(slot: int, horse_id: String)
signal dismounted(slot: int, horse_id: String)
signal horse_stabled(slot: int, horse_id: String)
signal horse_called(slot: int, horse_id: String)
signal quest_offer_taken(slot: int, horse_id: String)
signal combat_refused(slot: int, op: StringName)

const NODE_NAME := "ValleyMounts"
const STABLE_ANCHOR := "belorgard_stable"
const S := 1.0 / 16.0
const TICK_S := 0.2
const STABLE_REACH_M := 2.8
const STABLE_NEAR_M := 30.0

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

## Places the stable, the stablemaster and the horses on `p_world` (idempotent per world), wires the save capture,
## and puts back what the last load restored.
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	if p_world == null or p_world.landscape == null:
		return
	var sess := _session()
	var ad := ValleyMountSave.adapter_of(sess) if sess != null else null
	if ad != null:
		ad.capture_slot = Callable(self, &"capture_slot")
	if p_world != world or stable.is_empty():
		_clear()
		world = p_world
		visuals = p_visuals
		terrain = HorseTerrain.new(world)
		_place_stable()
		_build_master()
		_ensure_bodies(_slot())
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
	stable.clear()
	_stable_node = null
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


func _place_stable() -> void:
	var sd := MountData.stable()
	var want_a: Array = sd.get("want", [13.0, 38.0])
	var spec := {"id": String(sd.get("prop", "belorgard_stable")), "kind": "stable", "mech": "stable", "prop": String(sd.get("name", "")),
		"want": Vector2(float(want_a[0]), float(want_a[1])), "search": float(sd.get("search", 14.0)),
		"face": String(sd.get("face", "road")), "road_min": float(sd.get("road_min", 2.0))}
	var gp := ValleyGroundedProps.of(host)
	var rec: Dictionary = {}
	if gp.world == world:
		rec = gp._place(spec)
	if rec.is_empty():
		push_warning("ValleyMounts: no clear ground for the stable near %s; standing it there anyway" % spec["want"])
		var w: Vector2 = spec["want"]
		rec = {"pos": Vector3(w.x, terrain.ground_y(w.x, w.y), w.y), "yaw": 0.0, "footprint": ValleyGroundedProps.footprint_of(spec["id"]), "moved_m": 0.0}
	var fp: Rect2 = rec["footprint"]
	var xf := Transform3D(Basis(Vector3.UP, float(rec["yaw"])), rec["pos"])
	var mk: Dictionary = AiVoxelModels.model("stable").get("markers", {})
	stable = {"pos": rec["pos"], "yaw": float(rec["yaw"]), "footprint": fp, "moved_m": float(rec.get("moved_m", 0.0)), "xf": xf}
	for k: String in ["use", "stall_l", "stall_r", "master"]:
		var m: Array = mk.get(k, [0, 0, 0])
		var w3 := xf * (Vector3(float(m[0]), 0.0, float(m[2])) * S)
		stable[k] = Vector3(w3.x, terrain.ground_y(w3.x, w3.z), w3.z)
	# Later props and the residents' make-way keep off it.
	var c := xf * Vector3(fp.get_center().x, 0.0, fp.get_center().y)
	gp._keep.append(Vector3(c.x, c.z, fp.size.length() * 0.5 + 0.5))
	if visuals:
		var me := AiVoxelModels.merged(ValleyGroundedProps.parts_of(String(spec["id"])))
		if me != null:
			_stable_node = MeshInstance3D.new()
			_stable_node.name = "Prop_belorgard_stable"
			_stable_node.mesh = me
			_stable_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_stable_node.transform = xf
			add_child(_stable_node)


## The stable's use point on the ground (the hitching rail): the quest's map pin.
func stable_anchor() -> Vector3:
	return stable.get("use", Vector3.ZERO)


func _ensure_bodies(slot: int) -> Dictionary:
	if not bodies.has(slot):
		bodies[slot] = {}
	var d: Dictionary = bodies[slot]
	for hid: String in MountData.horse_ids():
		if not d.has(hid):
			var hb := HorseBody.new()
			hb.name = "Horse_%s_%d" % [hid, slot]
			add_child(hb)
			hb.setup(hid, terrain, visuals)
			hb.owner_slot = slot if (owned.get(slot, {}) as Dictionary).has(hid) else -1
			_stall(hb)
			d[hid] = hb
	return d


func body(slot: int, horse_id: String = "bramble") -> HorseBody:
	return (_ensure_bodies(slot).get(horse_id) as HorseBody) if terrain != null else null


func _stall(hb: HorseBody) -> void:
	hb.mode = &"stabled"
	hb.place(stable.get("stall_r", Vector3.ZERO), float(stable.get("yaw", 0.0)))


# ------------------------------------------------------------------ the quest's API (QUEST_HOOKS.md)

func owns_horse(slot: int) -> bool:
	return not (owned.get(slot, {}) as Dictionary).is_empty()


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
		quest_offer[slot] = text if text != "" else "Ask about earning her"
	else:
		quest_offer.erase(slot)


func grant_horse(slot: int, horse_id: String = "bramble", how: String = "earned") -> Dictionary:
	if MountData.horse(horse_id).is_empty():
		return {"ok": false, "horse_id": horse_id, "error": "unknown_horse"}
	if (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": true, "horse_id": horse_id, "error": "already_owned"}
	if not owned.has(slot):
		owned[slot] = {}
	(owned[slot] as Dictionary)[horse_id] = how
	var hb := body(slot, horse_id)
	if hb != null:
		hb.owner_slot = slot
		if hb.mode != &"stabled":
			_stall(hb)
	mount_acquired.emit(slot, horse_id, how)
	return {"ok": true, "horse_id": horse_id, "error": ""}


## Buys the horse with the one purse: ValleySurfaces is debited, then every mirror is reconciled (ValleyPurse) and
## the player's Person wealth follows (ValleyDeeds.reconcile_purse).
func buy_horse(slot: int, horse_id: String = "bramble") -> Dictionary:
	var price := price_cp(horse_id)
	var sess := _session()
	if sess == null or sess.surfaces == null or not sess.surfaces.has_player(slot):
		return {"ok": false, "paid": 0, "purse": -1, "error": "no_purse"}
	if (owned.get(slot, {}) as Dictionary).has(horse_id):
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
	if hb.mode == &"stabled":
		return {"ok": false, "error": "stabled"}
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
	a.begin_mount_clip(&"mount", hips_before)      # combat-anim: the climb into the saddle, not a cut
	var ctrl: Variant = host.get("player_ctrl")
	if ctrl is PlayerController and is_instance_valid(ctrl):
		var pc := ctrl as PlayerController
		_cam_saved[slot] = {"dist": pc.tp_distance, "height": pc.tp_height, "fov": pc.tp_fov_offset}
	mounted.emit(slot, horse_id)
	return {"ok": true, "error": ""}


## A safe place to step down: beside her (left, then right), behind, in front; on walkable ground within a step of
## hers, out of deep water, and with room for a standing body (a capsule test on world collision). Vector3.INF: none.
func dismount_spot(slot: int) -> Vector3:
	var hid := String(riding.get(slot, "bramble"))
	var hb := body(slot, hid)
	if hb == null:
		return Vector3.INF
	var c := hb.global_position
	var f := hb.forward()
	var r := Vector3(f.z, 0.0, -f.x)
	var side := MountData.rf("dismount_side_m", 1.2)
	var cands: Array[Vector3] = [c - r * side, c + r * side, c - r * (side + 0.6), c + r * (side + 0.6),
		c - f * (HorseBody.BODY_HALF + 1.0), c + f * (HorseBody.BODY_HALF + 1.0)]
	for p: Vector3 in cands:
		var gy := terrain.ground_y(p.x, p.z)
		var q := Vector3(p.x, gy, p.z)
		if absf(gy - terrain.ground_y(c.x, c.z)) > 0.6:
			continue
		if world != null and not world.is_walkable(q):
			continue
		var wy := terrain.water_y(q)
		if is_finite(wy) and wy - gy > 0.5:
			continue
		if not _room_at(q, hb):
			continue
		return q + Vector3(0.0, 0.02, 0.0)
	return Vector3.INF


func _room_at(q: Vector3, hb: HorseBody) -> bool:
	if not is_inside_tree():
		return true
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS
	cap.height = RigActor.HEIGHT
	var qp := PhysicsShapeQueryParameters3D.new()
	qp.shape = cap
	qp.collision_mask = 1
	qp.transform = Transform3D(Basis.IDENTITY, q + Vector3(0.0, RigActor.HEIGHT * 0.5 + 0.05, 0.0))
	qp.exclude = hb.exclude
	return space.intersect_shape(qp, 1).is_empty()


func dismount(slot: int, force := false) -> Dictionary:
	if not riding.has(slot):
		return {"ok": false, "error": "not_mounted"}
	var hid := String(riding[slot])
	var hb := body(slot, hid)
	var at := dismount_spot(slot)
	if at == Vector3.INF:
		if not force:
			_toast(MountData.prompt("no_room"))
			return {"ok": false, "error": "no_room"}
		at = hb.global_position + Vector3(0.0, 0.1, 0.0)
	var a := _actor(slot)
	var hips_before := _hips_world(a) if a != null else Vector3.ZERO
	_release_rider(slot)
	riding.erase(slot)
	hb.mode = &"idle"
	hb.speed = 0.0
	if a != null:
		if world != null:
			world.teleport_player(a, at)
		else:
			a.global_position = at
		a.face_yaw = hb.heading
		a.begin_mount_clip(&"dismount", hips_before)  # combat-anim: down out of the saddle, not a cut
	_restore_camera(slot)
	dismounted.emit(slot, hid)
	return {"ok": true, "error": "", "at": at}


static func _hips_world(a: RigActor) -> Vector3:
	if a.rig != null and a.rig.bones.has(&"hips"):
		return (a.rig.bones[&"hips"] as Node3D).global_position
	return a.global_position + Vector3(0.0, 0.55, 0.0)


func _release_rider(slot: int) -> void:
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
	combat_refusals += 1
	combat_refused.emit(slot, op)
	if op != &"block" or bool(cmd.args.get("on", false)):
		_toast(MountData.prompt("fight"))


# ------------------------------------------------------------------ calling, stabling

func call_horse(slot: int, horse_id: String = "bramble") -> Dictionary:
	var a := _actor(slot)
	var hb := body(slot, horse_id)
	if a == null or hb == null or not (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": false, "error": "not_owned"}
	if riding.has(slot):
		return {"ok": false, "error": "mounted"}
	if hb.mode == &"stabled":
		_toast(MountData.prompt("call_stabled"))
		return {"ok": false, "error": "stabled"}
	var d := hb.global_position.distance_to(a.global_position)
	if d > MountData.rf("call_radius_m", 160.0):
		_toast(MountData.prompt("call_far"))
		return {"ok": false, "error": "too_far", "distance_m": d}
	hb.call_to(a.global_position)
	a.play_gesture(&"whistle")                     # combat-anim: two fingers to the lips
	_toast(MountData.prompt("call"))
	horse_called.emit(slot, horse_id)
	return {"ok": true, "error": "", "distance_m": d}


func stable_horse(slot: int, horse_id: String = "bramble") -> Dictionary:
	var hb := body(slot, horse_id)
	if hb == null or not (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": false, "error": "not_owned"}
	if hb.mode == &"stabled":
		return {"ok": false, "error": "already_stabled"}
	if hb.global_position.distance_to(stable_anchor()) > STABLE_NEAR_M:
		return {"ok": false, "error": "too_far"}
	if riding.has(slot):
		var r := dismount(slot, true)
		if not bool(r.get("ok", false)):
			return r
	_stall(hb)
	horse_stabled.emit(slot, horse_id)
	return {"ok": true, "error": ""}


## Leads her out of her stall to stand at the rail beside the player.
func saddle_horse(slot: int, horse_id: String = "bramble") -> Dictionary:
	var hb := body(slot, horse_id)
	if hb == null or not (owned.get(slot, {}) as Dictionary).has(horse_id):
		return {"ok": false, "error": "not_owned"}
	if hb.mode != &"stabled":
		return {"ok": false, "error": "not_stabled"}
	var yaw := float(stable.get("yaw", 0.0))
	var side := Basis(Vector3.UP, yaw) * Vector3(1.0, 0.0, 0.0)
	var p: Vector3 = stable_anchor() + side * 2.2 - Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, 1.4)
	hb.mode = &"idle"
	hb.place(p, yaw + PI * 0.5)
	return {"ok": true, "error": ""}


# ------------------------------------------------------------------ interact, input, prompts

## The interact key for `slot`: dismount in the saddle, mount beside her, the stable's card at the rail. True when
## it was ours.
func try_interact(slot: int) -> bool:
	if terrain == null:
		return false
	if riding.has(slot):
		dismount(slot)
		return true
	var a := _actor(slot)
	if a == null:
		return false
	for hid: String in (owned.get(slot, {}) as Dictionary).keys():
		if bool(can_mount(slot, hid)["ok"]):
			mount(slot, hid)
			return true
	if not stable.is_empty() and Vector2(a.global_position.x - stable_anchor().x, a.global_position.z - stable_anchor().z).length() <= STABLE_REACH_M:
		open_stable_card(slot)
		return true
	return false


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
	elif riding.has(slot) and (event.is_action_pressed(&"cast_bolt", false, true) or event.is_action_pressed(&"cast_touch", false, true)):
		combat_refusals += 1
		combat_refused.emit(slot, &"cast")
		_toast(MountData.prompt("fight"))
		get_viewport().set_input_as_handled()


func _toast(line: String) -> void:
	if line == "":
		return
	last_toast = line
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


## The prompt the local player should read now ("" none): "[E] Dismount", "[E] Mount Bramble", "[E] Harrow's Stable".
func prompt_for(slot: int) -> String:
	if riding.has(slot):
		return "[E] %s" % MountData.prompt("dismount")
	var a := _actor(slot)
	if a == null or terrain == null:
		return ""
	for hid: String in (owned.get(slot, {}) as Dictionary).keys():
		if bool(can_mount(slot, hid)["ok"]):
			return "[E] %s" % MountData.prompt("mount")
	if not stable.is_empty() and Vector2(a.global_position.x - stable_anchor().x, a.global_position.z - stable_anchor().z).length() <= STABLE_REACH_M:
		return "[E] %s" % String(MountData.stable().get("name", "The Stable"))
	return ""


func _sync_prompt() -> void:
	var txt := prompt_for(_slot())
	last_prompt = txt
	var h: Variant = host.get("hud") if host != null else null
	if h == null or not is_instance_valid(h) or not (h as Object).has_method(&"show_prompt"):
		return
	if txt != "":
		(h as Object).call(&"show_prompt", txt)
		_prompt_owned = true
	elif _prompt_owned:
		_clear_prompt()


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


func card_choices(slot: int) -> Array:
	var hid := "bramble"
	var hname := String(MountData.horse(hid).get("name", "Bramble"))
	var price := price_cp(hid)
	var out: Array = []
	if not (owned.get(slot, {}) as Dictionary).has(hid):
		var sess := _session()
		var have := sess.surfaces.coin_of(slot) if (sess != null and sess.surfaces != null and sess.surfaces.has_player(slot)) else 0
		out.append({"id": "buy", "text": "Buy %s (%d copper)" % [hname, price],
			"hint": ("Your purse holds %d copper." % have) if have >= price else ("Your purse holds %d copper; she costs %d." % [have, price]),
			"enabled": have >= price})
		if quest_offer.has(slot):
			out.append({"id": "earn", "text": String(quest_offer[slot]), "hint": "Maud may have work that would pay for her", "enabled": true})
	else:
		var hb := body(slot, hid)
		if hb != null and hb.mode == &"stabled":
			out.append({"id": "saddle", "text": "Saddle %s" % hname, "hint": "She is led out to the rail beside you", "enabled": true})
		else:
			var near := hb != null and hb.global_position.distance_to(stable_anchor()) <= STABLE_NEAR_M
			out.append({"id": "stable", "text": "Stable %s" % hname, "hint": "Maud rubs her down and feeds her" if near else "Bring her to the yard first", "enabled": near})
	out.append({"id": "leave", "text": "Leave", "hint": "", "enabled": true})
	return out


func _present_card(notice: Dictionary) -> void:
	var slot := _card_slot
	var hid := "bramble"
	var body_line := MountData.line("asleep") if String(master_entry.get("at", "x")) == "" else \
		(MountData.line("sell") if not (owned.get(slot, {}) as Dictionary).has(hid) else MountData.line("greet"))
	_card.present({
		"title": String(MountData.stable().get("name", "Harrow's Stable")),
		"subtitle": "%s, stablemaster" % String(MountData.master().get("name", "")),
		"body": body_line,
		"facts": [{"k": "Horse", "v": "%s, a bay mare" % String(MountData.horse(hid).get("name", ""))},
			{"k": "Price", "v": "%d copper" % price_cp(hid)}],
		"notice": notice,
		"choices": card_choices(slot),
		"show_hints": true,
		"realm_material": "forge_iron",
	})


func choose(slot: int, choice_id: String) -> Dictionary:
	var out: Dictionary = {}
	match choice_id:
		"buy":
			out = buy_horse(slot)
			out["line"] = MountData.line("bought") if bool(out.get("ok", false)) else MountData.line("short")
		"earn":
			quest_offer_taken.emit(slot, "bramble")
			out = {"ok": true, "line": ""}
		"stable":
			out = stable_horse(slot)
			out["line"] = MountData.line("stable") if bool(out.get("ok", false)) else ""
		"saddle":
			out = saddle_horse(slot)
			out["line"] = MountData.line("saddle") if bool(out.get("ok", false)) else ""
	return out


func _on_card_choice(choice_id: String) -> void:
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	var out := choose(_card_slot, choice_id)
	if choice_id == "earn" or (bool(out.get("ok", false)) and choice_id in ["saddle", "stable"]):
		_card.dismiss()
		_toast(String(out.get("line", "")))
		return
	_present_card({"title": "Harrow's Stable", "text": String(out.get("line", ""))})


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


func _build_master() -> void:
	master_entry = master_entry_at(_clock_minute())
	var at := String(master_entry.get("at", "master"))
	master_pos = stable.get(at if at != "" else "stall_l", stable.get("master", Vector3.ZERO))
	if not visuals:
		return
	var m := MountData.master()
	var lk: Dictionary = m.get("look", {})
	var person := {person_seed = 7919 * 31 + 4421, lineage_seed = AiData.key_id(String(m.get("key", "maud_harrow"))) & 0xFFFF,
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
	rig.set_meta(&"speaker", String(m.get("speaker", "")))
	add_child(rig)
	master_rig = rig
	_master_anim = RigAnimator.new(RigWorld.style())
	_master_anim.on_floor = true


func _tick_master(dt: float) -> void:
	master_entry = master_entry_at(_clock_minute())
	var at := String(master_entry.get("at", ""))
	var target: Vector3 = stable.get(at if at != "" else "stall_l", master_pos)
	var to := Vector3(target.x - master_pos.x, 0.0, target.z - master_pos.z)
	var spd := 0.0
	if to.length() > 0.15:
		spd = 1.3
		var step := minf(to.length(), spd * dt)
		master_pos += to.normalized() * step
		master_pos.y = terrain.ground_y(master_pos.x, master_pos.z)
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
			_react_residents(hb, dt)
	_accum += dt
	if _accum >= TICK_S:
		var step := _accum
		_accum = 0.0
		_tick_master(step)
		for k: Variant in _remark_cool.keys():
			_remark_cool[k] = float(_remark_cool[k]) - step
		_sync_prompt()


func _process(dt: float) -> void:
	_drive_camera(_slot(), dt)


func _residents() -> ValleyResidents:
	var ai: Variant = host.get("ai_director") if host != null else null
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		return (ai as AiDirector).residents
	return null


## Belorgard's people step out of a horse's way (wider than they do for a walker) and some say something about it.
func _react_residents(hb: HorseBody, dt: float) -> void:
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
			here += away * minf(mw - dist, 3.0 * dt)
			a.pos = res.places.ground(here)
			make_way_pushes += 1
		if moving and dist < rm and float(_remark_cool.get(a.eid, 0.0)) <= 0.0:
			_remark_cool[a.eid] = MountData.rf("remark_every_s", 9.0)
			var minute := res.clock.minute_of_day() if res.clock != null else 0
			if RealmRng.draw_chance(res.world_seed, a.eid, RealmRng.STREAM_CNT_TEXT, minute, 0x4D0 + (int(a.t) & 0xFF), MountData.rf("remark_chance", 0.45)):
				_remark(res, a, hb)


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
		horses.append(rec)
	return ValleyMountSave.make_slot(horses)


## Puts back what a load read for `slot` (a load that had nothing for it leaves the slot with no horse).
func apply_restored(slot: int, d: Dictionary) -> void:
	if riding.has(slot):
		_release_rider(slot)
		riding.erase(slot)
		_restore_camera(slot)
	owned.erase(slot)
	for hb_v: Variant in _ensure_bodies(slot).values():
		var hb0 := hb_v as HorseBody
		hb0.owner_slot = -1
		hb0.stamina = MountData.rf("stamina_max", 100.0)
		hb0.blown = false
		_stall(hb0)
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
		hb.stamina = ValleyMountSave.horse_stamina(h)
		hb.blown = hb.stamina < MountData.rf("blown_until", 35.0) and hb.stamina <= 0.0
		match String(h["state"]):
			"stabled":
				_stall(hb)
			_:
				hb.mode = &"idle"
				hb.place(ValleyMountSave.horse_pos(h), ValleyMountSave.horse_yaw(h))
				if String(h["state"]) == "ridden":
					ride_id = hid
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

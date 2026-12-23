class_name RealmArrivalsView
extends Node3D
## Lane M part 3: the bodies of RealmCollectors' arrivals in the Living Valley (game/world/realm/realm_collectors.gd):
## the realm's tax collector, the bridge-warden and refugees, drawn as crowd figures (the AI director's
## CrowdRigFactory, one skinned draw each) that walk in from the far end of an arterial road (RoadTraffic's splines),
## through the square (TownNav) to where they stand, and back out when their stay is over. A walker first seen in the
## middle of its stay (a loaded game) stands at its place at once.
## It also gives the interact rule its candidates (speak with the collector: pay / plead / refuse on the shared
## interaction card; a refugee's story; the warden's toll and its reasons) and charges the bridge toll when the
## local player crosses the bridge (RealmCollectors.pass_toll, once a game day per slot).
## Per valley; the local slot is the valley's `local_slot`. Movement is presentation (real time); who is where and
## what is owed is RealmCollectors'. No RNG.

const NODE_NAME := "RealmArrivals"
const WALK_SPEED := 1.4
const REFRESH_S := 0.5
const TALK_REACH_M := 3.2
const DRAW_M := 180.0
## A walker whose stay began less than this many game minutes ago walks in from the road; later, it is placed.
const WALK_IN_WINDOW_MIN := 90
## Cloud W: the counting house's collector goes to the player wherever he is in the town.
const SEEKERS: Array[String] = ["debt", "dues"]      # and a lord's man with the week's dues (ValleyManorDues)
const SEEK_SPEED := 2.2
const SEEK_STOP_M := 1.9
const SEEK_REPATH_M := 2.5
const SEEK_AGAIN_S := 45.0            # turned away from without an answer, he speaks again after this long

class Walker extends RefCounted:
	var id := ""
	var spec: Dictionary = {}
	var pos := Vector3.ZERO
	var yaw := 0.0
	var path := PackedVector2Array()
	var path_i := 0
	var leaving := false
	var at_stand := false
	var rig: CrowdRig = null
	var anim: RigAnimator = null
	var look: NpcLook = null
	var t := 0.0
	var walking := false
	var walk: PathWalk = null
	var walk_from := 0            # path_i when `walk` set out
	var stand_yaw := NAN
	var pose_accum := 0.0
	var quiet := 0.0              # role "debt": seconds until he speaks to the player again
	var town := 0                 # a seeker: the settlement he set out in


var host: Node = null
var walkers: Dictionary = {}          # id -> Walker
var spawned_total := 0
var _refresh_t := 0.0
var _style: RigStyle = null
var _mat: Material = null
var _glow: Material = null
var _card: InteractionCardPresenter = null
var _card_ref := ""
var _toll_inside := false
var keeper_stand := Vector2.INF


static func of(valley: Node) -> RealmArrivalsView:
	if valley == null:
		return null
	var n := valley.get_node_or_null(NODE_NAME)
	if n is RealmArrivalsView:
		return n as RealmArrivalsView
	var v := RealmArrivalsView.new()
	v.name = NODE_NAME
	v.host = valley
	valley.add_child(v)
	return v


func _ready() -> void:
	_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle


func _exit_tree() -> void:
	teardown()


func teardown() -> void:
	for w: Walker in walkers.values():
		_drop_rig(w)
	walkers.clear()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	host = null


func _process(dt: float) -> void:
	tick(dt)


# ------------------------------------------------------------------ the scene's parts

func _session() -> Object:
	return host.get(&"session") as Object if host != null and is_instance_valid(host) else null


func collectors() -> RealmCollectors:
	var s := _session()
	return RealmCollectors.of(s) if s != null else null


func _ai() -> Object:
	var a: Variant = host.get(&"ai_director") if host != null and is_instance_valid(host) else null
	return a as Object if a is Object and is_instance_valid(a) else null


func _traffic() -> RoadTraffic:
	var a := _ai()
	var t: Variant = a.get(&"traffic") if a != null else null
	return t as RoadTraffic if t is RoadTraffic and is_instance_valid(t) else null


func _rigs() -> CrowdRigFactory:
	var a := _ai()
	var r: Variant = a.get(&"rigs") if a != null else null
	return r as CrowdRigFactory if r is CrowdRigFactory else null


func _nav() -> TownNav:
	var a := _ai()
	var n: Variant = a.get(&"nav") if a != null else null
	return n as TownNav if n is TownNav else null


func _ground(x: float, z: float) -> float:
	var w: Variant = host.get(&"world") if host != null else null
	if w is Object and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at"):
		return float((w as Object).call(&"ground_y_at", x, z))
	return 0.0


func local_slot() -> int:
	return int(host.get(&"local_slot")) if host != null and is_instance_valid(host) else 0


func _player_pos() -> Variant:
	var pa: Variant = host.get(&"player_actor") if host != null else null
	if pa is Node3D and is_instance_valid(pa):
		return (pa as Node3D).global_position
	return null


# ------------------------------------------------------------------ the frame

func tick(dt: float) -> void:
	var rc := collectors()
	if rc == null or _traffic() == null:
		return
	_refresh_t -= dt
	if _refresh_t <= 0.0:
		_refresh_t = REFRESH_S
		_sync(rc)
	var pp: Variant = _player_pos()
	for w: Walker in walkers.values():
		if String(w.spec.get("role", "")) in SEEKERS and not w.leaving and pp != null:
			_seek(w, dt, pp as Vector3)
		_move(w, dt)
		_draw(w, dt, pp)
	for id: String in walkers.keys():
		var w2: Walker = walkers[id]
		if w2.leaving and w2.path_i >= w2.path.size():
			_drop_rig(w2)
			walkers.erase(id)
	if pp != null:
		_check_toll(rc, pp as Vector3)


## Brings the walkers in line with RealmCollectors.walkers(): new ones spawn, leavers turn round, the gone vanish.
func _sync(rc: RealmCollectors) -> void:
	var now := int(_session().get(&"chronicle").call(&"get_tick"))
	var want := {}
	var specs := rc.walkers(now)
	var debt := ValleyDebtCollector.walker(_session() as ValleySession, local_slot())
	var dues := ValleyManorDues.walker(_session() as ValleySession, local_slot())
	for one: Dictionary in [debt, dues]:
		if not one.is_empty():
			specs.append(one)
	for spec: Dictionary in specs:
		var id := String(spec.id)
		want[id] = spec
		var w: Walker = walkers.get(id, null)
		if w != null and String(spec.role) in SEEKERS and w.town != _town_now():      # his man has gone to another town, and he after him
			_drop_rig(w)
			walkers.erase(id)
			w = null
		if w == null:
			w = _spawn(spec, now, rc)
			if w == null:
				continue
			walkers[id] = w
		w.spec = spec
		if w.leaving and String(spec.role) in SEEKERS:      # called back while still on his way out
			w.leaving = false
			w.path = PackedVector2Array()
			w.path_i = 0
		if String(spec.phase) == "out" and not w.leaving:
			_leave(w)
	for id2: String in walkers.keys():
		if not want.has(id2) and not (walkers[id2] as Walker).leaving:
			_leave(walkers[id2])


func _town_now() -> int:
	return int(_session().get(&"active_settlement_id")) if _session() != null else 0


## The door of the house that does the counting in the town he is in now; Vector2.INF in the home valley.
func _away_house() -> Vector2:
	var life := ValleyLife.of(host)
	var tl := life.provider("townlife") as TownLife if life != null else null
	var house := TownDuties.at(tl, host as Node, _town_now(), "counting") if tl != null else {}
	if not bool(house.get("ok", false)) or bool(house["home"]):
		return Vector2.INF
	return Vector2((house["pos"] as Vector3).x, (house["pos"] as Vector3).z)


func _stand_of(spec: Dictionary) -> Vector2:
	var st: Vector2 = spec.get("stand", Vector2.INF)
	if String(spec.role) in SEEKERS:      # he sets out from the counting house's table, elsewhere from the house that serves as one
		var house := _away_house()
		if house != Vector2.INF:
			return house
		var tp := ValleyTravelPlaces.ensure(host)
		var at: Variant = tp.use_point("counting_house") if tp != null else null      # theme-lint: ok (a place id)
		return Vector2((at as Vector3).x, (at as Vector3).z) if at is Vector3 else RealmCollectors.COLLECTOR_STAND
	if st == Vector2.INF and String(spec.role) == "toll_keeper":
		return _keeper_stand()
	return st


func _spawn(spec: Dictionary, now: int, rc: RealmCollectors) -> Walker:
	var w := Walker.new()
	w.id = String(spec.id)
	w.spec = spec
	w.town = _town_now()
	var stand := _stand_of(spec)
	if stand == Vector2.INF:
		return null
	var since := _since(spec, rc)
	var road_path := _road_in(String(spec.get("road", "")))
	var walk_in := String(spec.phase) == "stay" and String(spec.role) != "toll_keeper" and since >= 0 \
		and now - since <= WALK_IN_WINDOW_MIN and road_path.size() >= 2
	if walk_in:
		var nav := _nav()
		var town := road_path[road_path.size() - 1]
		var tail := nav.find_path(town, stand) if nav != null else PackedVector2Array([stand])
		w.path = road_path
		w.path.append_array(tail)
		var p0 := w.path[0]
		w.pos = Vector3(p0.x, _ground(p0.x, p0.y), p0.y)
		w.path_i = 1
	else:
		w.pos = Vector3(stand.x, _ground(stand.x, stand.y), stand.y)
		w.path = PackedVector2Array()
		w.at_stand = true
		w.yaw = _face_yaw(spec, stand)
	spawned_total += 1
	return w


func _since(spec: Dictionary, rc: RealmCollectors) -> int:
	match String(spec.role):
		"collector":
			return int(rc.visit.get("arrive_tick", -1))
		"refugee":
			for g: Dictionary in rc.refugees:
				if String(spec.id).begins_with("refugee:%s:" % String(g.hid)):
					return int(g.arrive_tick)
	return -1


## The road's points from its far end (s1) to where it meets the town (s0), in valley metres.
func _road_in(road_id: String) -> PackedVector2Array:
	var tr := _traffic()
	if tr == null or not tr.roads.has(road_id):
		return PackedVector2Array()
	var r: Dictionary = tr.roads[road_id]
	var s0 := float(r["s0"])
	var s1 := float(r["s1"])
	var out := PackedVector2Array()
	var s := s1
	while s > s0:
		out.append((tr.road_point(road_id, s)["p"]) as Vector2)
		s -= 6.0
	out.append(tr.road_point(road_id, s0)["p"] as Vector2)
	return out


func _leave(w: Walker) -> void:
	w.leaving = true
	w.at_stand = false
	w.walk = null
	var back := _away_house() if String(w.spec.role) in SEEKERS else Vector2.INF
	if back != Vector2.INF:      # back into the house he came out of; no road of the valley is near
		w.path = PackedVector2Array([back])
		w.path_i = 0
		return
	var road_path := _road_in(String(w.spec.get("road", "")))
	if road_path.size() < 2 or String(w.spec.role) == "toll_keeper":
		w.path = PackedVector2Array()
		w.path_i = 0
		return
	var nav := _nav()
	var here := Vector2(w.pos.x, w.pos.z)
	var town := road_path[road_path.size() - 1]
	var out := nav.find_path(here, town) if nav != null else PackedVector2Array([town])
	road_path.reverse()
	out.append_array(road_path)
	w.path = out
	w.path_i = 0


## He walks up to the player; there, when no other card is open, he speaks first.
func _seek(w: Walker, dt: float, pp: Vector3) -> void:
	w.quiet = maxf(0.0, w.quiet - dt)
	var here := Vector2(w.pos.x, w.pos.z)
	var to := Vector2(pp.x, pp.z)
	if here.distance_to(to) <= SEEK_STOP_M + (0.8 if w.at_stand else 0.0):
		w.path = PackedVector2Array()
		w.path_i = 0
		w.walk = null
		w.at_stand = true
		w.stand_yaw = atan2(to.x - here.x, to.y - here.y)
		if w.quiet <= 0.0 and not (host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open"))):
			w.quiet = SEEK_AGAIN_S
			interact(w.id)
		return
	w.at_stand = false
	if w.path_i >= w.path.size() or w.path[w.path.size() - 1].distance_to(to) > SEEK_REPATH_M:
		var nav := _nav()
		var p := nav.find_path(here, to) if nav != null else PackedVector2Array([to])
		w.path = p if not p.is_empty() else PackedVector2Array([to])
		w.path_i = 0
		w.walk = null


func _move(w: Walker, dt: float) -> void:
	w.t += dt
	w.walking = false
	if w.path_i >= w.path.size():
		if not w.leaving and not w.at_stand:
			w.at_stand = true
			w.stand_yaw = _face_yaw(w.spec, Vector2(w.pos.x, w.pos.z))
		if not is_nan(w.stand_yaw) and w.at_stand:
			w.yaw = PathWalk.turn(w.yaw, w.stand_yaw, dt, 4.0)
		return
	if w.walk == null:
		w.walk = PathWalk.new()
		w.walk.start(w.path.slice(w.path_i), Vector2(w.pos.x, w.pos.z))
		w.walk_from = w.path_i
	var going := w.walk.step(dt, SEEK_SPEED if String(w.spec.role) in SEEKERS and not w.leaving else WALK_SPEED)
	w.path_i = mini(w.walk_from + w.walk.next, w.path.size()) if going else w.path.size()
	w.walking = going
	if w.walk.dir != Vector2.ZERO:
		w.yaw = PathWalk.turn(w.yaw, atan2(w.walk.dir.x, w.walk.dir.y), dt)
	w.pos = Vector3(w.walk.pos.x, _ground(w.walk.pos.x, w.walk.pos.y), w.walk.pos.y)


func _face_yaw(spec: Dictionary, at: Vector2) -> float:
	var to := Vector2(0.0, -17.0)
	match String(spec.role):
		"collector":
			to = Vector2(ValleyDeeds.NOTICE_BOARD_POS.x, ValleyDeeds.NOTICE_BOARD_POS.z + 6.0)   # back to the board, facing the square
		"refugee":
			to = RealmCollectors.GREEN_CENTRE
		"toll_keeper":
			to = ValleyLandscapeBuilder.BRIDGE_CENTER
	var d := to - at
	return atan2(d.x, d.y) if d.length() > 0.01 else 0.0


# ------------------------------------------------------------------ bodies

func _look_person(w: Walker) -> Dictionary:
	var role: StringName = &"commoner"
	var wealth: StringName = &"common"
	match String(w.spec.role):
		"collector", "debt", "dues":
			role = &"merchant"
			wealth = &"wealthy"
		"toll_keeper":
			role = &"guard"
		"refugee":
			wealth = &"poor"
	var sd := int(w.spec.get("seed", 1))
	var ws := int(_session().get(&"world_seed")) if _session() != null else 1
	return {person_seed = ws * 4099 + sd, lineage_seed = (sd & 0xFFFF) + 1, culture = _culture(), role = role, wealth = wealth,
		sex = StringName(String(w.spec.get("sex", "m"))), age_band = &"adult"}


func _culture() -> StringName:
	var wd: Variant = host.get(&"world") if host != null else null
	return StringName(String((wd as Object).get(&"culture_id"))) if wd is Object and is_instance_valid(wd) else &"hearthfolk"


func _draw(w: Walker, dt: float, pp: Variant) -> void:
	var far := pp != null and (pp as Vector3).distance_to(w.pos) > DRAW_M
	if w.rig == null:
		if far:
			return
		_build(w)
		if w.rig == null:
			return
	w.rig.visible = not far
	if far:
		return
	w.rig.position = w.pos
	w.rig.rotation.y = w.yaw
	w.pose_accum += dt
	if pp != null and w.pose_accum < ValleyResidents.pose_step((pp as Vector3).distance_to(w.pos), w.walking):
		if w.walking:
			w.anim.legs_on(w.rig, dt)
		return
	var pdt := w.pose_accum
	w.pose_accum = 0.0
	var spd := w.walk.speed if w.walking and w.walk != null else 0.0
	w.anim.speed = spd
	w.anim.local_vel = Vector3(0.0, 0.0, spd)
	w.anim.on_floor = true
	var pose := w.anim.evaluate(pdt)
	if w.look != null:
		pose = NpcAssembler.apply_posture(pose, w.look, false, 7.0)
	if not w.walking:
		var kind: StringName = &"idle_look"
		match String(w.spec.role):
			"collector", "debt", "dues":
				kind = &"talk"
			"toll_keeper":
				kind = &"guard"
		ResidentPoses.apply(pose, kind, w.t, w.rig.leg_drop_m)
	w.rig.set_pose(pose)


func _build(w: Walker) -> void:
	var rigs := _rigs()
	if rigs == null:
		return
	var rid := "realm:" + w.id
	if not rigs.is_requested(rid):
		rigs.request(rid, _look_person(w), {culture = _culture(), wealth = _look_person(w).wealth, variety = 1.0, gore = "off"})
	if _mat == null:
		_mat = RigBake.material()
	var got := rigs.take(rid, _mat, _glow)
	if got.is_empty():
		return
	var rig := got["rig"] as CrowdRig
	if rig == null:
		return
	rig.name = "Arrival_" + w.id.replace(":", "_").replace("|", "_")
	rig.set_meta(&"speaker", String(w.spec.get("name", "")))
	add_child(rig)
	match String(w.spec.role):
		"collector":
			rig.hold(&"weapon_r", AiProps.make_prop(&"staff"))
		"toll_keeper":
			rig.hold(&"weapon_r", AiProps.make_prop(&"spear"))
		"refugee":
			rig.hold(&"weapon_r", AiProps.make_prop(&"sack"))
	w.rig = rig
	w.look = got["look"] as NpcLook
	w.anim = RigAnimator.new(_style).fit(rig)
	w.anim.walk = WalkStyle.of(got["look"] as NpcLook, int(w.spec.get("seed", 1)), -40.0 if String(w.spec.role) == "refugee" else 0.0)
	w.anim.on_floor = true
	w.anim.ready = false


func _drop_rig(w: Walker) -> void:
	var rigs := _rigs()
	if rigs != null:
		rigs.forget("realm:" + w.id)
	if w.rig != null and is_instance_valid(w.rig):
		if w.rig.get_parent() != null:
			w.rig.get_parent().remove_child(w.rig)
		w.rig.free()
	w.rig = null


# ------------------------------------------------------------------ the bridge

## Where the warden stands: on the town side of the stone bridge, by the west road.
func _keeper_stand() -> Vector2:
	if keeper_stand != Vector2.INF:
		return keeper_stand
	var tr := _traffic()
	var bc := ValleyLandscapeBuilder.BRIDGE_CENTER
	if tr == null or not tr.roads.has(RealmCollectors.TOLL_ROAD):
		return Vector2.INF
	var r: Dictionary = tr.roads[RealmCollectors.TOLL_ROAD]
	var pts: PackedVector2Array = r["pts"]
	var cum: PackedFloat32Array = r["cum"]
	var best := 0
	for i in pts.size():
		if pts[i].distance_to(bc) < pts[best].distance_to(bc):
			best = i
	var s := maxf(float(r["s0"]), float(cum[best]) - ValleyLandscapeBuilder.BRIDGE_HALF_LEN - 3.0)
	var rp: Dictionary = tr.road_point(RealmCollectors.TOLL_ROAD, s)
	var d: Vector2 = (rp["d"] as Vector2).normalized()
	keeper_stand = (rp["p"] as Vector2) + Vector2(-d.y, d.x) * 2.6
	return keeper_stand


## The local player on the bridge: the toll (once a game day; RealmCollectors keeps the count per slot).
func _check_toll(rc: RealmCollectors, pp: Vector3) -> void:
	var on := Vector2(pp.x, pp.z).distance_to(ValleyLandscapeBuilder.BRIDGE_CENTER) <= ValleyLandscapeBuilder.BRIDGE_HALF_LEN
	if on and not _toll_inside:
		var res := rc.pass_toll(local_slot())
		if bool(res.get("ok", false)) and String(res.get("text", "")) != "":
			_toast(String(res.text))
	_toll_inside = on


# ------------------------------------------------------------------ talk (the interact rule)

## InteractPick candidates for the walkers within reach of `pos` (standing or walking).
func interact_candidates(pos: Vector3) -> Array:
	var out: Array = []
	for w: Walker in walkers.values():
		if w.leaving or Vector2(w.pos.x, w.pos.z).distance_to(Vector2(pos.x, pos.z)) > TALK_REACH_M:
			continue
		out.append({"id": "arrival:" + w.id, "kind": "realm_arrival", "ref": w.id, "name": String(w.spec.get("name", "")),
			"role": String(w.spec.role), "pos": Vector3(w.pos.x, pos.y, w.pos.z), "reach": TALK_REACH_M, "fixed": false})
	return out


static func prompt_for(t: Dictionary) -> String:
	match String(t.get("role", "")):
		"collector":
			return "[@interact] Speak with %s (the realm's tax)" % String(t.get("name", "the collector"))
		"dues":
			return "[@interact] " + ValleyManorDues.word("prompt", {"name": String(t.get("name", ""))})
		"debt":
			return "[@interact] " + ValleyDebtCollector.word("prompt", {"name": String(t.get("name", ""))})
		"toll_keeper":
			return "[@interact] Ask %s about the toll" % String(t.get("name", "the warden"))
	return "[@interact] Talk to %s" % String(t.get("name", "them"))


## Opens the walker's card. True when one was opened.
func interact(walker_id: String) -> bool:
	var w: Walker = walkers.get(walker_id, null)
	var rc := collectors()
	if w == null or rc == null:
		return false
	_card_ref = walker_id
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "ArrivalCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get(&"hud_orchestrator") if host != null else null, local_slot())
	_card.present(card_spec(walker_id))
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)
	return true


func card_spec(walker_id: String, notice: Dictionary = {}) -> Dictionary:
	var w: Walker = walkers.get(walker_id, null)
	var rc := collectors()
	if w == null or rc == null:
		return {}
	var spec: Dictionary = {}
	match String(w.spec.role):
		"collector":
			spec = rc.tithe_card(local_slot())
		"toll_keeper":
			spec = rc.toll_card(local_slot())
		"dues":
			spec = ValleyManorDues.card(_session() as ValleySession, local_slot())
		"debt":
			spec = ValleyDebtCollector.card(_session() as ValleySession, local_slot())
		_:
			spec = rc.refugee_card(w.spec)
	if not notice.is_empty():
		spec["notice"] = notice
	return spec


func _on_card_choice(choice_id: String) -> void:
	var w: Walker = walkers.get(_card_ref, null)
	var rc := collectors()
	if w != null and String(w.spec.role) == "debt":
		var said := ValleyRoadTravel.of(host).answer_collector(local_slot(), choice_id)
		_toast(String(said.get("text", "")))
		if bool(said.get("ok", false)):
			_card.dismiss()
		return
	if w != null and String(w.spec.role) == "dues":
		var told := ValleyManorDues.act(_session() as ValleySession, local_slot(), choice_id)
		_toast(String(told.get("text", "")))
		if bool(told.get("open", false)):
			_card.present(card_spec(_card_ref))
		else:
			_card.dismiss()
		return
	if w == null or rc == null or choice_id == "leave" or String(w.spec.role) != "collector":
		_card.dismiss()
		return
	var res := rc.tithe_act(local_slot(), choice_id)
	var line := String(res.get("text", res.get("reason_text", "")))
	_card.present(card_spec(_card_ref, {"title": String(res.get("outcome", "")).capitalize(), "text": line}))
	_toast(line)


func _on_card_dismissed() -> void:
	if host != null and is_instance_valid(host) and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _toast(line: String) -> void:
	if line == "" or host == null:
		return
	var h: Variant = host.get(&"hud")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


## For tests and the photographer: the walker rows {id, role, name, pos, at_stand, leaving, drawn}.
func roster() -> Array:
	var out: Array = []
	for id: String in walkers.keys():
		var w: Walker = walkers[id]
		out.append({"id": id, "role": String(w.spec.role), "name": String(w.spec.get("name", "")), "pos": w.pos,
			"at_stand": w.at_stand, "leaving": w.leaving, "drawn": w.rig != null and w.rig.visible, "walking": w.walking})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.id) < String(b.id))
	return out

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
## G075 (cloud U laws): both of them STOP the player. The warden steps into the road when the player comes to the bridge
## owing a toll; the collector, once he has stood by the board, crosses the square to a player who owes. The card holds
## the player until he answers; walking off without an answer is a refusal (RealmCollectors.refuse_toll, tithe_walked),
## said out loud; at the bridge, turning back the way he came is no crossing and nothing is asked. While he asks, the
## warden or the collector is solid, and he stops FRONT_M short of the player: no body goes through another.
## Per valley; the local slot is the valley's `local_slot`. Movement is presentation (real time); who is where and
## what is owed is RealmCollectors'. No RNG.

const NODE_NAME := "RealmArrivals"
const WALK_SPEED := 1.4
const REFRESH_S := 0.5
const TALK_REACH_M := 3.2
const DRAW_M := 180.0
const KEEPER_SEES_M := 6.5       # the warden's post to a player who comes up to the bridge
const FRONT_M := 1.7             # how near he stands to ask
const WALK_OFF_M := 4.5          # this far from him without an answer is walking off
const SEEK_M := 45.0             # the collector crosses the square to a player this near his post
const SEEK_SPEED := 2.4
const BODY_R := 0.32
## A walker whose stay began less than this many game minutes ago walks in from the road; later, it is placed.
const WALK_IN_WINDOW_MIN := 90
## Cloud W: the counting house's collector goes to the player wherever he is in the town.
const SEEKERS: Array[String] = ["debt", "dues"]      # and a lord's man with the week's dues (ValleyManorDues)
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
	var pace := WALK_SPEED
	var away := false             # off his post, on his way to the player or standing before him
	var repath := 0.0
	var solid: StaticBody3D = null


## The question put to the local player now: {id (walker), role, from (his place when asked, x z), opened}; {} none.
var ask: Dictionary = {}
var asks: Array = []             # tests: {role, at_tick} each time a player was stopped
var _asked_visit := -1           # the visit day the collector has already come across for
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
	var zzt := Time.get_ticks_usec()
	if valley == null:
		return null
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd of:84")
	var n := valley.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd of:85")
	if n is RealmArrivalsView:
		return n as RealmArrivalsView
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd of:87")
	var v := RealmArrivalsView.new()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd of:88")
	v.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd of:89")
	v.host = valley
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd of:90")
	valley.add_child(v)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd of:91")
	return v


func _ready() -> void:
	var zzt := Time.get_ticks_usec()
	_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	teardown()


func teardown() -> void:
	var zzt := Time.get_ticks_usec()
	for w: Walker in walkers.values():
		_drop_rig(w)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd teardown:105")
	walkers.clear()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd teardown:106")
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd teardown:108")
	host = null


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	tick(dt)


# ------------------------------------------------------------------ the scene's parts

func _session() -> Object:
	var zzt := Time.get_ticks_usec()
	return host.get(&"session") as Object if host != null and is_instance_valid(host) else null


func collectors() -> RealmCollectors:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd collectors:123")
	return RealmCollectors.of(s) if s != null else null


func _ai() -> Object:
	var zzt := Time.get_ticks_usec()
	var a: Variant = host.get(&"ai_director") if host != null and is_instance_valid(host) else null
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _ai:128")
	return a as Object if a is Object and is_instance_valid(a) else null


func _traffic() -> RoadTraffic:
	var zzt := Time.get_ticks_usec()
	var a := _ai()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _traffic:133")
	var t: Variant = a.get(&"traffic") if a != null else null
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _traffic:134")
	return t as RoadTraffic if t is RoadTraffic and is_instance_valid(t) else null


func _rigs() -> CrowdRigFactory:
	var zzt := Time.get_ticks_usec()
	var a := _ai()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _rigs:139")
	var r: Variant = a.get(&"rigs") if a != null else null
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _rigs:140")
	return r as CrowdRigFactory if r is CrowdRigFactory else null


func _nav() -> TownNav:
	var zzt := Time.get_ticks_usec()
	var a := _ai()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _nav:145")
	var n: Variant = a.get(&"nav") if a != null else null
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _nav:146")
	return n as TownNav if n is TownNav else null


func _ground(x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	var w: Variant = host.get(&"world") if host != null else null
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _ground:151")
	if w is Object and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at"):
		return float((w as Object).call(&"ground_y_at", x, z))
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _ground:153")
	return 0.0


func local_slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get(&"local_slot")) if host != null and is_instance_valid(host) else 0


func _player_pos() -> Variant:
	var zzt := Time.get_ticks_usec()
	var pa: Variant = host.get(&"player_actor") if host != null else null
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _player_pos:162")
	if pa is Node3D and is_instance_valid(pa):
		return (pa as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _player_pos:164")
	return null


# ------------------------------------------------------------------ the frame

func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var rc := collectors()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd tick:171")
	if rc == null or _traffic() == null:
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd tick:173")
	_refresh_t -= dt
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd tick:174")
	if _refresh_t <= 0.0:
		_refresh_t = REFRESH_S
		_sync(rc)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd tick:177")
	var pp: Variant = _player_pos()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd tick:178")
	if pp != null:
		_seek_player(rc, pp as Vector3, dt)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd tick:180")
	for w: Walker in walkers.values():
		if String(w.spec.get("role", "")) in SEEKERS and not w.leaving and pp != null:
			_seek(w, dt, pp as Vector3)
		_move(w, dt)
		_draw(w, dt, pp)
		_solidify(w, pp)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd tick:186")
	for id: String in walkers.keys():
		var w2: Walker = walkers[id]
		if w2.leaving and w2.path_i >= w2.path.size():
			_drop_rig(w2)
			walkers.erase(id)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd tick:191")
	if pp != null:
		_check_toll(rc, pp as Vector3)
		_check_ask(rc, pp as Vector3)


## Brings the walkers in line with RealmCollectors.walkers(): new ones spawn, leavers turn round, the gone vanish.
func _sync(rc: RealmCollectors) -> void:
	var zzt := Time.get_ticks_usec()
	var now := int(_session().get(&"chronicle").call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _sync:199")
	var want := {}
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _sync:200")
	var specs := rc.walkers(now)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _sync:201")
	var debt := ValleyDebtCollector.walker(_session() as ValleySession, local_slot())
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _sync:202")
	var dues := ValleyManorDues.walker(_session() as ValleySession, local_slot())
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _sync:203")
	for one: Dictionary in [debt, dues]:
		if not one.is_empty():
			specs.append(one)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _sync:206")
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
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _sync:226")
	for id2: String in walkers.keys():
		if not want.has(id2) and not (walkers[id2] as Walker).leaving:
			_leave(walkers[id2])


func _town_now() -> int:
	var zzt := Time.get_ticks_usec()
	return int(_session().get(&"active_settlement_id")) if _session() != null else 0


## The door of the house that does the counting in the town he is in now; Vector2.INF in the home valley.
func _away_house() -> Vector2:
	var zzt := Time.get_ticks_usec()
	var life := ValleyLife.of(host)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _away_house:238")
	var tl := life.provider("townlife") as TownLife if life != null else null
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _away_house:239")
	var house := TownDuties.at(tl, host as Node, _town_now(), "counting") if tl != null else {}
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _away_house:240")
	if not bool(house.get("ok", false)) or bool(house["home"]):
		return Vector2.INF
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _away_house:242")
	return Vector2((house["pos"] as Vector3).x, (house["pos"] as Vector3).z)


func _stand_of(spec: Dictionary) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var st: Vector2 = spec.get("stand", Vector2.INF)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _stand_of:247")
	if String(spec.role) in SEEKERS:      # he sets out from the counting house's table, elsewhere from the house that serves as one
		var house := _away_house()
		if house != Vector2.INF:
			return house
		var tp := ValleyTravelPlaces.ensure(host)
		var at: Variant = tp.use_point("counting_house") if tp != null else null      # theme-lint: ok (a place id)
		return Vector2((at as Vector3).x, (at as Vector3).z) if at is Vector3 else RealmCollectors.COLLECTOR_STAND
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _stand_of:254")
	if st == Vector2.INF and String(spec.role) == "toll_keeper":
		return _keeper_stand()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _stand_of:256")
	return st


func _spawn(spec: Dictionary, now: int, rc: RealmCollectors) -> Walker:
	var zzt := Time.get_ticks_usec()
	var w := Walker.new()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _spawn:261")
	w.id = String(spec.id)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _spawn:262")
	w.spec = spec
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _spawn:263")
	w.town = _town_now()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _spawn:264")
	var stand := _stand_of(spec)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _spawn:265")
	if stand == Vector2.INF:
		return null
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _spawn:267")
	var since := _since(spec, rc)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _spawn:268")
	var road_path := _road_in(String(spec.get("road", "")))
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _spawn:269")
	var walk_in := String(spec.phase) == "stay" and String(spec.role) != "toll_keeper" and since >= 0 \
		and now - since <= WALK_IN_WINDOW_MIN and road_path.size() >= 2
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _spawn:271")
	if walk_in:
		var nav := _nav()
		var town := road_path[road_path.size() - 1]
		var tail := nav.plain_path(town, stand) if nav != null else PackedVector2Array([stand])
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
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _spawn:285")
	spawned_total += 1
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _spawn:286")
	return w


func _since(spec: Dictionary, rc: RealmCollectors) -> int:
	var zzt := Time.get_ticks_usec()
	match String(spec.role):
		"collector":
			return int(rc.visit.get("arrive_tick", -1))
		"refugee":
			for g: Dictionary in rc.refugees:
				if String(spec.id).begins_with("refugee:%s:" % String(g.hid)):
					return int(g.arrive_tick)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _since:297")
	return -1


## The road's points from its far end (s1) to where it meets the town (s0), in valley metres.
func _road_in(road_id: String) -> PackedVector2Array:
	var zzt := Time.get_ticks_usec()
	var tr := _traffic()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _road_in:303")
	if tr == null or not tr.roads.has(road_id):
		return PackedVector2Array()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _road_in:305")
	var r: Dictionary = tr.roads[road_id]
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _road_in:306")
	var s0 := float(r["s0"])
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _road_in:307")
	var s1 := float(r["s1"])
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _road_in:308")
	var out := PackedVector2Array()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _road_in:309")
	var s := s1
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _road_in:310")
	while s > s0:
		out.append((tr.road_point(road_id, s)["p"]) as Vector2)
		s -= 6.0
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _road_in:313")
	out.append(tr.road_point(road_id, s0)["p"] as Vector2)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _road_in:314")
	return out


func _leave(w: Walker) -> void:
	var zzt := Time.get_ticks_usec()
	w.leaving = true
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:319")
	w.at_stand = false
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:320")
	w.away = false
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:321")
	w.pace = WALK_SPEED
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:322")
	if String(ask.get("id", "")) == w.id:
		ask = {}
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:324")
	w.walk = null
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:325")
	var back := _away_house() if String(w.spec.role) in SEEKERS else Vector2.INF
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:326")
	if back != Vector2.INF:      # back into the house he came out of; no road of the valley is near
		w.path = PackedVector2Array([back])
		w.path_i = 0
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:330")
	var road_path := _road_in(String(w.spec.get("road", "")))
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:331")
	if road_path.size() < 2 or String(w.spec.role) == "toll_keeper":
		w.path = PackedVector2Array()
		w.path_i = 0
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:335")
	var nav := _nav()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:336")
	var here := Vector2(w.pos.x, w.pos.z)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:337")
	var town := road_path[road_path.size() - 1]
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:338")
	var out := nav.plain_path(here, town) if nav != null else PackedVector2Array([town])
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:339")
	road_path.reverse()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:340")
	out.append_array(road_path)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:341")
	w.path = out
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _leave:342")
	w.path_i = 0


## He walks up to the player; there, when no other card is open, he speaks first.
func _seek(w: Walker, dt: float, pp: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	w.quiet = maxf(0.0, w.quiet - dt)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek:348")
	var here := Vector2(w.pos.x, w.pos.z)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek:349")
	var to := Vector2(pp.x, pp.z)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek:350")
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
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek:360")
	w.at_stand = false
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek:361")
	w.pace = SEEK_SPEED
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek:362")
	if w.path_i >= w.path.size() or w.path[w.path.size() - 1].distance_to(to) > SEEK_REPATH_M:
		var nav := _nav()
		var p := nav.find_path(here, to) if nav != null else PackedVector2Array([to])
		w.path = p if not p.is_empty() else PackedVector2Array([to])
		w.path_i = 0
		w.walk = null


func _move(w: Walker, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	w.t += dt
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _move:372")
	w.walking = false
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _move:373")
	if w.path_i >= w.path.size():
		if not w.leaving and not w.at_stand and not w.away:
			w.at_stand = true
			w.stand_yaw = _face_yaw(w.spec, Vector2(w.pos.x, w.pos.z))
		if w.away:
			var me: Variant = _player_pos()
			if me != null:
				w.yaw = PathWalk.turn(w.yaw, atan2((me as Vector3).x - w.pos.x, (me as Vector3).z - w.pos.z), dt, 8.0)
		elif not is_nan(w.stand_yaw) and w.at_stand:
			w.yaw = PathWalk.turn(w.yaw, w.stand_yaw, dt, 4.0)
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _move:384")
	if w.walk == null:
		w.walk = PathWalk.new()
		w.walk.start(w.path.slice(w.path_i), Vector2(w.pos.x, w.pos.z))
		w.walk_from = w.path_i
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _move:388")
	var going := w.walk.step(dt, w.pace)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _move:389")
	w.path_i = mini(w.walk_from + w.walk.next, w.path.size()) if going else w.path.size()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _move:390")
	w.walking = going
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _move:391")
	if w.walk.dir != Vector2.ZERO:
		w.yaw = PathWalk.turn(w.yaw, atan2(w.walk.dir.x, w.walk.dir.y), dt)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _move:393")
	w.pos = Vector3(w.walk.pos.x, _ground(w.walk.pos.x, w.walk.pos.y), w.walk.pos.y)


func _face_yaw(spec: Dictionary, at: Vector2) -> float:
	var zzt := Time.get_ticks_usec()
	var to := Vector2(0.0, -17.0)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _face_yaw:398")
	match String(spec.role):
		"collector":
			to = Vector2(ValleyDeeds.NOTICE_BOARD_POS.x, ValleyDeeds.NOTICE_BOARD_POS.z + 6.0)   # back to the board, facing the square
		"refugee":
			to = RealmCollectors.GREEN_CENTRE
		"toll_keeper":
			to = ValleyLandscapeBuilder.BRIDGE_CENTER
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _face_yaw:405")
	var d := to - at
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _face_yaw:406")
	return atan2(d.x, d.y) if d.length() > 0.01 else 0.0


# ------------------------------------------------------------------ bodies

func _look_person(w: Walker) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var role: StringName = &"commoner"
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _look_person:413")
	var wealth: StringName = &"common"
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _look_person:414")
	match String(w.spec.role):
		"collector", "debt", "dues":
			role = &"merchant"
			wealth = &"wealthy"
		"toll_keeper":
			role = &"guard"
		"refugee":
			wealth = &"poor"
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _look_person:422")
	var sd := int(w.spec.get("seed", 1))
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _look_person:423")
	var ws := int(_session().get(&"world_seed")) if _session() != null else 1
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _look_person:424")
	return {person_seed = ws * 4099 + sd, lineage_seed = (sd & 0xFFFF) + 1, culture = _culture(), role = role, wealth = wealth,
		sex = StringName(String(w.spec.get("sex", "m"))), age_band = &"adult"}


func _culture() -> StringName:
	var zzt := Time.get_ticks_usec()
	var wd: Variant = host.get(&"world") if host != null else null
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _culture:430")
	return StringName(String((wd as Object).get(&"culture_id"))) if wd is Object and is_instance_valid(wd) else &"hearthfolk"


func _draw(w: Walker, dt: float, pp: Variant) -> void:
	var zzt := Time.get_ticks_usec()
	var far := pp != null and (pp as Vector3).distance_to(w.pos) > DRAW_M
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:435")
	if w.rig == null:
		if far:
			return
		_build(w)
		if w.rig == null:
			return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:441")
	w.rig.visible = not far
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:442")
	if far:
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:444")
	w.rig.position = w.pos
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:445")
	w.rig.rotation.y = w.yaw
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:446")
	w.pose_accum += dt
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:447")
	if pp != null and w.pose_accum < ValleyResidents.pose_step((pp as Vector3).distance_to(w.pos), w.walking):
		if w.walking:
			w.anim.legs_on(w.rig, dt)
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:451")
	var pdt := w.pose_accum
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:452")
	w.pose_accum = 0.0
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:453")
	var spd := w.walk.speed if w.walking and w.walk != null else 0.0
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:454")
	w.anim.speed = spd
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:455")
	w.anim.local_vel = Vector3(0.0, 0.0, spd)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:456")
	w.anim.on_floor = true
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:457")
	var pose := w.anim.evaluate(pdt)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:458")
	if w.look != null:
		pose = NpcAssembler.apply_posture(pose, w.look, false, 7.0)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:460")
	if not w.walking:
		var kind: StringName = &"idle_look"
		match String(w.spec.role):
			"collector", "debt", "dues":
				kind = &"talk"
			"toll_keeper":
				kind = &"guard"
		ResidentPoses.apply(pose, kind, w.t, w.rig.leg_drop_m)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _draw:468")
	w.rig.set_pose(pose)


func _build(w: Walker) -> void:
	var zzt := Time.get_ticks_usec()
	var rigs := _rigs()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:473")
	if rigs == null:
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:475")
	var rid := "realm:" + w.id
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:476")
	if not rigs.is_requested(rid):
		rigs.request(rid, _look_person(w), {culture = _culture(), wealth = _look_person(w).wealth, variety = 1.0, gore = "off"})
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:478")
	if _mat == null:
		_mat = RigBake.material()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:480")
	var got := rigs.take(rid, _mat, _glow)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:481")
	if got.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:483")
	var rig := got["rig"] as CrowdRig
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:484")
	if rig == null:
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:486")
	rig.name = "Arrival_" + w.id.replace(":", "_").replace("|", "_")
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:487")
	rig.set_meta(&"speaker", String(w.spec.get("name", "")))
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:488")
	add_child(rig)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:489")
	match String(w.spec.role):
		"collector":
			rig.hold(&"weapon_r", AiProps.make_prop(&"staff"))
		"toll_keeper":
			rig.hold(&"weapon_r", AiProps.make_prop(&"spear"))
		"refugee":
			rig.hold(&"weapon_r", AiProps.make_prop(&"sack"))
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:496")
	w.rig = rig
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:497")
	w.look = got["look"] as NpcLook
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:498")
	w.anim = RigAnimator.new(_style).fit(rig)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:499")
	w.anim.walk = WalkStyle.of(got["look"] as NpcLook, int(w.spec.get("seed", 1)), -40.0 if String(w.spec.role) == "refugee" else 0.0)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:500")
	w.anim.on_floor = true
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _build:501")
	w.anim.ready = false


func _drop_rig(w: Walker) -> void:
	var zzt := Time.get_ticks_usec()
	var rigs := _rigs()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _drop_rig:506")
	if rigs != null:
		rigs.forget("realm:" + w.id)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _drop_rig:508")
	if w.solid != null and is_instance_valid(w.solid):
		w.solid.queue_free()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _drop_rig:510")
	w.solid = null
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _drop_rig:511")
	if w.rig != null and is_instance_valid(w.rig):
		if w.rig.get_parent() != null:
			w.rig.get_parent().remove_child(w.rig)
		w.rig.free()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _drop_rig:515")
	w.rig = null


# ------------------------------------------------------------------ the bridge

## Where the warden stands: on the town side of the stone bridge, by the west road.
func _keeper_stand() -> Vector2:
	var zzt := Time.get_ticks_usec()
	if keeper_stand != Vector2.INF:
		return keeper_stand
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _keeper_stand:524")
	var tr := _traffic()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _keeper_stand:525")
	var bc := ValleyLandscapeBuilder.BRIDGE_CENTER
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _keeper_stand:526")
	if tr == null or not tr.roads.has(RealmCollectors.TOLL_ROAD):
		return Vector2.INF
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _keeper_stand:528")
	var r: Dictionary = tr.roads[RealmCollectors.TOLL_ROAD]
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _keeper_stand:529")
	var pts: PackedVector2Array = r["pts"]
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _keeper_stand:530")
	var cum: PackedFloat32Array = r["cum"]
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _keeper_stand:531")
	var best := 0
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _keeper_stand:532")
	for i in pts.size():
		if pts[i].distance_to(bc) < pts[best].distance_to(bc):
			best = i
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _keeper_stand:535")
	var s := maxf(float(r["s0"]), float(cum[best]) - ValleyLandscapeBuilder.BRIDGE_HALF_LEN - 3.0)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _keeper_stand:536")
	var rp: Dictionary = tr.road_point(RealmCollectors.TOLL_ROAD, s)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _keeper_stand:537")
	var d: Vector2 = (rp["d"] as Vector2).normalized()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _keeper_stand:538")
	keeper_stand = (rp["p"] as Vector2) + Vector2(-d.y, d.x) * 2.6
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _keeper_stand:539")
	return keeper_stand


## The local player at the bridge (the warden's post or the deck): once a game day the warden waves him over, or stops him
## and asks (RealmCollectors keeps the count per slot).
func _check_toll(rc: RealmCollectors, pp: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var here := Vector2(pp.x, pp.z)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _check_toll:546")
	var post := _keeper_stand()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _check_toll:547")
	var on := here.distance_to(ValleyLandscapeBuilder.BRIDGE_CENTER) <= ValleyLandscapeBuilder.BRIDGE_HALF_LEN \
		or (post != Vector2.INF and here.distance_to(post) <= KEEPER_SEES_M)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _check_toll:549")
	if on and not _toll_inside:
		if rc.toll_asks(local_slot()):
			if not ask.is_empty() or _busy() or not walkers.has("toll_keeper"):
				return                                # another matter is in hand: he asks when it is done
			_stop("toll_keeper", here, rc._line("toll_hold"))
		else:
			var res := rc.pass_toll(local_slot())
			if bool(res.get("ok", false)) and String(res.get("text", "")) != "":
				_toast(String(res.text))
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _check_toll:558")
	_toll_inside = on


# ------------------------------------------------------------------ the stop

func _busy() -> bool:
	var zzt := Time.get_ticks_usec()
	if host == null or (host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open"))) or bool(host.get(&"_in_dungeon")):
		return true
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _busy:566")
	var a := host.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _busy:567")
	var ce: Variant = host.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _busy:568")
	return (a != null and a.is_down()) or (ce is Object and is_instance_valid(ce) and (ce as Object).has_method(&"is_player_in_combat")
		and bool((ce as Object).call(&"is_player_in_combat", local_slot())))


## Walker `id` stops the player standing at `here`: he steps in front of him and his question is on the card.
func _stop(id: String, here: Vector2, _said := "") -> void:
	var zzt := Time.get_ticks_usec()
	var w: Walker = walkers.get(id, null)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _stop:575")
	if w == null:
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _stop:577")
	var at := Vector2(w.pos.x, w.pos.z)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _stop:578")
	ask = {"id": id, "role": String(w.spec.role), "from": here}
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _stop:579")
	asks.append({"role": String(w.spec.role), "at_tick": int(_session().get(&"chronicle").call(&"get_tick"))})
	# In front of him: at the bridge between him and the far bank, else on the side he comes from.
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _stop:581")
	var toward := at - here
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _stop:582")
	if String(w.spec.role) == "toll_keeper":
		var c := ValleyLandscapeBuilder.BRIDGE_CENTER
		var ahead := c - here if here.distance_to(c) > 4.0 else at - here
		toward = ahead
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _stop:586")
	if toward.length() < 0.05:
		toward = Vector2(0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _stop:588")
	_go(w, here + toward.normalized() * FRONT_M, 3.4)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _stop:589")
	interact(id)


func _go(w: Walker, to: Vector2, pace: float) -> void:
	var zzt := Time.get_ticks_usec()
	w.away = true
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _go:594")
	w.at_stand = false
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _go:595")
	w.pace = pace
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _go:596")
	w.path = PackedVector2Array([to])
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _go:597")
	w.path_i = 0
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _go:598")
	w.walk = null


func _go_back(w: Walker) -> void:
	var zzt := Time.get_ticks_usec()
	w.away = false
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _go_back:603")
	w.at_stand = false
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _go_back:604")
	w.pace = WALK_SPEED
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _go_back:605")
	var stand := _stand_of(w.spec)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _go_back:606")
	var nav := _nav()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _go_back:607")
	w.path = nav.find_path(Vector2(w.pos.x, w.pos.z), stand) if nav != null and String(w.spec.role) == "collector" else PackedVector2Array([stand])
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _go_back:608")
	w.path_i = 0
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _go_back:609")
	w.walk = null


## The collector crosses the square to a player who owes and has not been asked on this visit.
func _seek_player(rc: RealmCollectors, pp: Vector3, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var day := int(rc.visit.get("day", -1))
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek_player:615")
	if _asked_visit == day or not ask.is_empty() or not rc.collector_here():
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek_player:617")
	var w: Walker = walkers.get("collector:%d" % day, null)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek_player:618")
	if w == null or w.leaving or not (w.at_stand or w.away):
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek_player:620")
	var here := Vector2(pp.x, pp.z)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek_player:621")
	if here.distance_to(RealmCollectors.COLLECTOR_STAND) > SEEK_M or _busy() or not rc.tithe_asks(local_slot()):
		if w.away:
			_go_back(w)
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek_player:625")
	var at := Vector2(w.pos.x, w.pos.z)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek_player:626")
	if at.distance_to(here) <= FRONT_M + 0.9:
		_asked_visit = day
		_stop(w.id, here)
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek_player:630")
	w.repath -= dt
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _seek_player:631")
	if not w.away or w.repath <= 0.0:
		if not w.away:
			_toast(rc._fill(rc._line("collector_hold"), rc._visit_vars()))
		w.repath = 1.0
		var nav := _nav()
		var path := nav.find_path(at, here) if nav != null else PackedVector2Array([here])
		_go(w, here, SEEK_SPEED)
		if not path.is_empty():
			w.path = path


## The question stands until it is answered: walked away from, it is a refusal; at the bridge, going back is not.
func _check_ask(rc: RealmCollectors, pp: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	if ask.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _check_ask:646")
	var w: Walker = walkers.get(String(ask.id), null)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _check_ask:647")
	var toll := String(ask.role) == "toll_keeper"
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _check_ask:648")
	if w == null or not (rc.toll_asks(local_slot()) if toll else rc.tithe_asks(local_slot())):
		ask = {}
		if w != null and not w.leaving:
			_go_back(w)
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _check_ask:653")
	var here := Vector2(pp.x, pp.z)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _check_ask:654")
	if here.distance_to(ask.from as Vector2) < WALK_OFF_M:
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _check_ask:656")
	if toll and here.distance_to(ValleyLandscapeBuilder.BRIDGE_CENTER) > (ask.from as Vector2).distance_to(ValleyLandscapeBuilder.BRIDGE_CENTER) + 2.0 \
			and (here - ValleyLandscapeBuilder.BRIDGE_CENTER).dot((ask.from as Vector2) - ValleyLandscapeBuilder.BRIDGE_CENTER) > 0.0:
		ask = {}                                      # he turned back: no crossing, no toll, and he may be asked again
		_go_back(w)
		_toll_inside = false
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _check_ask:662")
	if _card != null and is_instance_valid(_card) and _card.is_open():
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _check_ask:664")
	var res := rc.refuse_toll(local_slot(), true) if toll else rc.tithe_walked(local_slot())
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _check_ask:665")
	_toast(String(res.get("text", "")))


## While he asks he is a body like any other: the player goes round him, not through him.
func _solidify(w: Walker, pp: Variant) -> void:
	var zzt := Time.get_ticks_usec()
	var want := String(ask.get("id", "-")) == w.id
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _solidify:671")
	if want and w.solid == null:
		w.solid = StaticBody3D.new()
		w.solid.name = "Solid_" + w.id.replace(":", "_")
		w.solid.collision_layer = 1
		w.solid.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = BODY_R
		cap.height = 1.8
		cs.shape = cap
		cs.position = Vector3(0.0, 0.9, 0.0)
		w.solid.add_child(cs)
		add_child(w.solid)
	elif not want and w.solid != null:
		w.solid.queue_free()
		w.solid = null
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _solidify:687")
	if w.solid != null:
		w.solid.position = w.pos
		# He never stands into somebody: the body is only there while there is room for both.
		var near := pp != null and Vector2((pp as Vector3).x - w.pos.x, (pp as Vector3).z - w.pos.z).length() < BODY_R * 2.0
		w.solid.process_mode = Node.PROCESS_MODE_DISABLED if near else Node.PROCESS_MODE_INHERIT


# ------------------------------------------------------------------ talk (the interact rule)

## InteractPick candidates for the walkers within reach of `pos` (standing or walking).
func interact_candidates(pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd interact_candidates:699")
	for w: Walker in walkers.values():
		if w.leaving or Vector2(w.pos.x, w.pos.z).distance_to(Vector2(pos.x, pos.z)) > TALK_REACH_M:
			continue
		out.append({"id": "arrival:" + w.id, "kind": "realm_arrival", "ref": w.id, "name": String(w.spec.get("name", "")),
			"role": String(w.spec.role), "pos": Vector3(w.pos.x, pos.y, w.pos.z), "reach": TALK_REACH_M, "fixed": false})
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd interact_candidates:704")
	return out


static func prompt_for(t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	match String(t.get("role", "")):
		"collector":
			return "[@interact] Speak with %s (the realm's tax)" % String(t.get("name", "the collector"))
		"dues":
			return "[@interact] " + ValleyManorDues.word("prompt", {"name": String(t.get("name", ""))})
		"debt":
			return "[@interact] " + ValleyDebtCollector.word("prompt", {"name": String(t.get("name", ""))})
		"toll_keeper":
			return "[@interact] Ask %s about the toll" % String(t.get("name", "the warden"))
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd prompt_for:717")
	return "[@interact] Talk to %s" % String(t.get("name", "them"))


## Opens the walker's card. True when one was opened.
func interact(walker_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var w: Walker = walkers.get(walker_id, null)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd interact:723")
	var rc := collectors()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd interact:724")
	if w == null or rc == null:
		return false
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd interact:726")
	_card_ref = walker_id
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd interact:727")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "ArrivalCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd interact:733")
	_card.bind(host.get(&"hud_orchestrator") if host != null else null, local_slot())
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd interact:734")
	_card.present(card_spec(walker_id))
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd interact:735")
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd interact:737")
	return true


func card_spec(walker_id: String, notice: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w: Walker = walkers.get(walker_id, null)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd card_spec:742")
	var rc := collectors()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd card_spec:743")
	if w == null or rc == null:
		return {}
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd card_spec:745")
	var spec: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd card_spec:746")
	match String(w.spec.role):
		"collector":
			spec = rc.tithe_card(local_slot())
		"toll_keeper":
			spec = rc.toll_ask_card(local_slot()) if String(ask.get("id", "")) == walker_id and rc.toll_asks(local_slot()) else rc.toll_card(local_slot())
		"dues":
			spec = ValleyManorDues.card(_session() as ValleySession, local_slot())
		"debt":
			spec = ValleyDebtCollector.card(_session() as ValleySession, local_slot())
		_:
			spec = rc.refugee_card(w.spec)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd card_spec:757")
	if not notice.is_empty():
		spec["notice"] = notice
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd card_spec:759")
	return spec


func _on_card_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var w: Walker = walkers.get(_card_ref, null)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _on_card_choice:764")
	var rc := collectors()
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _on_card_choice:765")
	if w != null and rc != null and choice_id == "why" and String(w.spec.role) == "toll_keeper":
		_card.present(card_spec(_card_ref, {"title": String(w.spec.get("name", "")), "text": rc.toll_answer(local_slot())}))
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _on_card_choice:768")
	if w != null and String(w.spec.role) == "debt":
		var said := ValleyRoadTravel.of(host).answer_collector(local_slot(), choice_id)
		_toast(String(said.get("text", "")))
		if bool(said.get("ok", false)):
			_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _on_card_choice:774")
	if w != null and String(w.spec.role) == "dues":
		var told := ValleyManorDues.act(_session() as ValleySession, local_slot(), choice_id)
		_toast(String(told.get("text", "")))
		if bool(told.get("open", false)):
			_card.present(card_spec(_card_ref))
		else:
			_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _on_card_choice:782")
	if w != null and rc != null and String(w.spec.role) == "toll_keeper" and choice_id in ["pay", "owe", "refuse"]:
		_card.dismiss()
		_toast(String((rc.refuse_toll(local_slot()) if choice_id == "refuse" else rc.pass_toll(local_slot())).get("text", "")))
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _on_card_choice:786")
	if w == null or rc == null or choice_id == "leave" or String(w.spec.role) != "collector":
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _on_card_choice:789")
	var res := rc.tithe_act(local_slot(), choice_id)
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _on_card_choice:790")
	var line := String(res.get("text", res.get("reason_text", "")))
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _on_card_choice:791")
	_card.present(card_spec(_card_ref, {"title": String(res.get("outcome", "")).capitalize(), "text": line}))
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _on_card_choice:792")
	_toast(line)


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and is_instance_valid(host) and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _toast(line: String) -> void:
	var zzt := Time.get_ticks_usec()
	if line == "" or host == null:
		return
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _toast:803")
	var h: Variant = host.get(&"hud")
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd _toast:804")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


## For tests and the photographer: the walker rows {id, role, name, pos, at_stand, leaving, drawn}.
func roster() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd roster:811")
	for id: String in walkers.keys():
		var w: Walker = walkers[id]
		out.append({"id": id, "role": String(w.spec.role), "name": String(w.spec.get("name", "")), "pos": w.pos,
			"at_stand": w.at_stand, "leaving": w.leaving, "drawn": w.rig != null and w.rig.visible, "walking": w.walking})
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd roster:815")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.id) < String(b.id))
	zzt = LoadTrace.zz(zzt, "realm_arrivals_view.gd roster:816")
	return out

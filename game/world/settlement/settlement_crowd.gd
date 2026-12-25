class_name SettlementCrowd
extends Node3D
## The people of the outlying settlements as drawn actors living their day (docs/slice/b1/SETTLEMENTS.md section 12).
##
## Every settlement of `world.region.design.settlement_recs` is kept as data (SettlementPeople.cast with the design's
## seed and the Chronicle's notables of that settlement). One comes to life only while a viewer is within
## SettlementPeople.lod range (LIVE_M, dropped again past DROP_M): far ones cost one distance check a frame (pillar P8).
##
## Where a live resident is, is a pure function of the clock (no per-frame walking state): the schedule's place for
## the hour (home door, work building, a centre piece, the inn; SettlementPlaces.where's rule), and, after each change
## of place, a walk along the settlement's streets (a graph of the record's street polylines, the centre and every
## door) that leaves at the hour plus a few minutes of the person's own and goes at ValleyResidents' walk speeds,
## converted to clock minutes by the clock's time scale. Same seed and minute, same positions on every machine.
## Whoever is drawn walks that same route in metres (PathWalk), a little quicker or slower to keep to the clock, never
## set down on it: a clock that ticks, stops or is changed moves nobody by itself (lane prod-motion).
## Home and inn are indoors (not drawn); work is done in front of the work building, the centre round its pieces.
##
## Drawn the way Belorgard's residents are (ValleyResidents): the AiDirector's CrowdRigFactory, culture of the
## settlement, one CrowdRig per person, tier A (TIER_A_M, at most TIER_A_CAP posed every frame), tier B (TIER_B_M,
## posed at ValleyResidents.pose_step's rates), nobody farther; SHADOW_CASTERS cast a shadow. Per frame: the lod check over the settlements, a
## round-robin scan of SCAN_PER_FRAME residents (their distance; a full sweep re-tiers), and the drawn ones; nothing
## grows with a settlement's size beyond the drawn caps. Viewers are every player slot's position (AiDirector._players).

const LIVE_M := 300.0
const DROP_M := 340.0
const TIER_A := 0
const TIER_B := 1
const TIER_C := 2
const TIER_A_M := ValleyResidents.TIER_A_M
const TIER_B_M := ValleyResidents.TIER_B_M
const TIER_HYST_M := ValleyResidents.TIER_HYST_M
const TIER_A_CAP := 12
const TIER_B_CAP := 16
const SHADOW_CASTERS := 3
const SCAN_PER_FRAME := 16
## Main-thread microseconds a frame for the residents of a town that is waking (_wake_some).
const WAKE_US := 800
## Street graph searches the scan may start in one frame (each is one Dijkstra over a few hundred nodes, then cached).
const ROUTES_PER_FRAME := 4
## A resident leaves for the hour's place up to this many clock minutes after the hour (their own draw).
const STAGGER_MIN := 25
## A turn of the weather sends a resident in or out within this many minutes (each at their own), and the walk it starts
## is over after this many; from then on the schedule's hours hold again.
const SKY_STAGGER_MIN := 7
const SKY_WALK_MIN := 120.0
## Who keeps their post in any weather.
const ON_DUTY: Array[String] = ["guard", "watch", "soldier"]
const WALK_SPEED := ValleyResidents.WALK_SPEED
const HEAD_YAW_MAX := ValleyResidents.HEAD_YAW_MAX
const DENSIFY_M := 6.0
const JOIN_M := 4.5
const CENTRE_JOIN_M := 14.0
const WEALTH_LOOK: Array[StringName] = [&"poor", &"common", &"common", &"wealthy"]      # a household's standing (SettlementPeople)
const LOOK_ROLE := {"innkeep": "innkeeper", "child": "commoner"}

const PH_INDOORS := &"indoors"
const PH_WALK := &"walk"
const PH_AT := &"at"


## One settlement: its record and cast always; its street graph and agents while live.
class Town extends RefCounted:
	var idx := 0
	var rec: Dictionary = {}
	var cast: Dictionary = {}
	var live := false
	var waking := false            # between _wake_begin and its last resident (_wake_some)
	var wake_task := -1            # its street graph and doorways, on a worker
	var wake_pieces := {}          # building id -> its record, while waking
	var agents: Array = []
	var stood := {}                # anchor -> the points given out round it: nobody stands inside another
	var by_key: Dictionary = {}
	var nodes := PackedVector2Array()
	var adj: Array = []            # node -> PackedInt32Array of neighbours
	var wts: Array = []            # node -> PackedFloat32Array of edge lengths
	var segs := PackedInt32Array() # flat pairs of node indices: the street segments, for projection
	var anchors: Dictionary = {}   # anchor key -> {pt, q, ia, ib}
	var doors: Dictionary = {}     # building id -> SettlementDoors door (home and inn go in by it)
	var trees: Dictionary = {}     # anchor key -> {dist: PackedFloat32Array, prev: PackedInt32Array}
	var root: Node3D = null
	var plague := false            # cloud WE: the Chronicle has a plague on it (ValleySickness, `ail`)
	var sick := {}                 # and who is sick of it today: key -> the day they are well


class Agent extends RefCounted:
	var town: Town = null
	var r: Dictionary = {}
	var key := ""
	var name := ""
	var eid := 0
	var age := "adult"
	var by_hour := PackedInt32Array()   # hour -> schedule entry index (SettlementPlaces.where's rule)
	var stag := PackedInt32Array()      # hour -> departure minutes after the hour
	var hour_at := -1                   # the hour hour_from was asked for
	var hour_from := 0                  # the hour in which what they do at hour_at began; -1: they do the same all day
	var spots: Array = []               # entry -> {anchor, pt: Vector2, yaw, indoors, kind}
	var hours := PackedInt32Array()     # by_hour as the weather has it now (sky): out of doors becomes under a roof
	var hours_was := PackedInt32Array() # and as it had it before it turned
	var under_roof := -1                # the schedule entry they shelter at: home, else the inn; -1: they have none
	var on_duty := false                # stays out in any weather
	var idle := false                   # goes in already for plain rain or snow
	var ill := false                    # cloud WE: sick today (Town.sick)
	var routes: Dictionary = {}         # "from>to" entry pair -> {pts: PackedVector2Array, cum: PackedFloat32Array}
	var phase: StringName = &"indoors"
	var place_kind := "home"
	var entry := 0
	var pos := Vector3.ZERO
	var pos2 := Vector2.ZERO
	var yaw := 0.0
	var speed_now := 0.0
	var dist := INF
	var tier := 2
	var drawn := false
	var y_at := Vector2(INF, INF)
	var y := 0.0
	var t := 0.0
	var held := false
	var talk_look := NAN
	var walk: PathWalk = null           # drawn: the walk being walked (metres, eased); null: they stand
	var walk_key := ""                  # the route it is on ("from>to")
	var walk_to := -1                   # the schedule entry it leads to
	var synced := false                 # drawn: standing or walking where the clock had them when they came into view
	var aside := StepAside.new()
	var base := Vector2.ZERO            # their place without the room they give others
	var vel := Vector2.ZERO             # how they moved in the last frame, m/s
	var rig: CrowdRig = null
	var anim: RigAnimator = null
	var look: NpcLook = null
	var pose_accum := 0.0
	var head_yaw := 0.0
	var draws := 0


var world: Object = null
var clock: ValleyClock = null
var seed_val := 1
var world_seed := 1
var visuals := true
var towns: Array = []
var counts := {"live": 0, "agents": 0, "drawn": 0, "tier_a": 0, "tier_b": 0, "shadow": 0, "indoors": 0, "walking": 0, "posed": 0}
## Every frame's work, for the cost gate: agents evaluated and routes searched in the last tick.
var last_frame := {"scanned": 0, "evaluated": 0, "routes": 0, "posed": 0}

var _rigs: CrowdRigFactory = null
var _own_rigs := false
var _mat: Material = null
var _glow: Material = null
var _style: RigStyle = null
var _all: Array = []          # every live agent, scan order
var _scan_i := 0
var _drawn: Array = []        # tier A and B agents
var _route_budget := 0
var _torn_down := false
var _design: Object = null
## Cloud WE: what the weather asks of whoever is out of doors (WeatherActs.shelter), what it asked before, and the clock
## minute it turned (-1: as it is now since long ago). WeWeatherLife tells it (sky); nothing of it is saved.
var sky_asks: StringName = &""
var sky_asked: StringName = &""
var sky_since := -1.0
var _sky_left := 0.0               # clock minutes the turn is still walked for
var _going: Array = []             # just gone from the drawn ones, fading (CrowdRig.come_or_go)
var _was_minute := 0.0
var _jumped := false
var _viewer_was: Array[Vector2] = []
var _viewer_v: Array[Vector2] = []
var _viewer_moves: Array = []      # [{p, v, player}] the players, for StepAside


## `design` is the region's RegionDesign; `opts` AiDirector's common options (rigs, world_seed, visuals, npc_mat,
## npc_glow) plus `notables` (the Chronicle's get_notables, any settlement; filtered here by residence).
func setup(p_world: Object, p_clock: ValleyClock, design: Object, opts: Dictionary = {}) -> void:
	var _qt := ValleyLife.QB()
	setup_q97(p_world, p_clock, design, opts)
	ValleyLife.QE("settlement_crowd.setup", _qt)


func setup_q97(p_world: Object, p_clock: ValleyClock, design: Object, opts: Dictionary = {}) -> void:
	name = "SettlementCrowd"
	world = p_world if (p_world != null and is_instance_valid(p_world)) else null
	clock = p_clock
	seed_val = int(design.get(&"seed_val")) if design != null else 1
	_design = design
	world_seed = int(opts.get("world_seed", seed_val))
	visuals = bool(opts.get("visuals", true))
	_mat = opts.get("npc_mat", null) as Material
	_glow = opts.get("npc_glow", null) as Material
	_rigs = opts.get("rigs", null) as CrowdRigFactory
	var notables: Array = opts.get("notables", [])
	var recs: Array = design.get(&"settlement_recs") if design != null else []
	var warmed := {}
	for i in recs.size():
		var rec: Dictionary = recs[i]
		var tw := Town.new()
		tw.idx = i
		tw.rec = rec
		var sid := int(rec.get("settlement_id", 0))
		var mine: Array = notables.filter(func(n: Variant) -> bool:
			return sid != 0 and n is Dictionary and int((n as Dictionary).get("residence", 0)) == sid)
		tw.cast = SettlementPeople.cast(rec, seed_val, mine)
		towns.append(tw)
		var cul := String(rec.get("culture", "hearthfolk"))
		if visuals and not warmed.has(cul):
			# What the description fills lazily for a culture is filled here, on the main thread, before any of
			# this settlement's people is described on the factory's worker (CrowdRigFactory._init does the same).
			warmed[cul] = true
			NpcAssembler.look_for({person_seed = 1, lineage_seed = 1, culture = StringName(cul), role = &"commoner",
				wealth = &"common", sex = &"m", age_band = &"adult"}, {culture = StringName(cul), wealth = &"common", variety = 1.0, gore = "off"})
	if visuals and _rigs == null:
		_rigs = CrowdRigFactory.new(false, &"hearthfolk")
		_own_rigs = true
	if visuals:
		_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle


func teardown() -> void:
	var _qt := ValleyLife.QB()
	teardown_q97()
	ValleyLife.QE("settlement_crowd.teardown", _qt)


func teardown_q97() -> void:
	if _torn_down:
		return
	_torn_down = true
	for tw: Town in towns:
		_sleep(tw)
	towns.clear()
	if _own_rigs and _rigs != null:
		_rigs.close()
	_rigs = null
	world = null
	clock = null


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q97()
	ValleyLife.QE("settlement_crowd._exit_tree", _qt)


func _exit_tree_q97() -> void:
	teardown()


# ------------------------------------------------------------------ tick

## `viewers`: Array of Vector3 (every player slot's position; AiDirector passes its pts).
func tick(dt: float, viewers: Array) -> void:
	var _qt := ValleyLife.QB()
	tick_q97(dt, viewers)
	ValleyLife.QE("settlement_crowd.tick", _qt)


func tick_q97(dt: float, viewers: Array) -> void:
	if _torn_down or clock == null:
		return
	last_frame = {"scanned": 0, "evaluated": 0, "routes": 0, "posed": 0}
	_route_budget = ROUTES_PER_FRAME
	# Level of detail: O(settlements).
	var changed := false
	for tw: Town in towns:
		var want := SettlementPeople.lod(tw.rec, viewers, DROP_M if tw.live else LIVE_M) == "live"
		if want and not tw.live:
			# P1 perf: a city's street graph is laid on a worker and its residents come a few a frame: some 60 people
			# and 30 streets in one frame was a hitch as a rider neared the walls. With nothing drawn, or a caller that asked
			# for no threads (threaded_rigs false: the checks), all at once.
			if not tw.waking:
				_wake_begin(tw)
			if _wake_some(tw, WAKE_US if visuals and _rigs != null and _rigs.threaded else -1):
				changed = true
		elif not want and (tw.live or tw.waking):
			changed = changed or tw.live
			_sleep(tw)
	if _own_rigs and _rigs != null:
		_rigs.begin_frame()
	if changed:
		_rebuild_all(viewers)
	if _all.is_empty():
		return
	var minute := clock.minute_f()
	var moved := fposmod(minute - _was_minute + 720.0, 1440.0) - 720.0
	_jumped = absf(moved) > 3.0 + clock.time_scale / 60.0 * dt * 3.0      # the time was set, not lived through
	_was_minute = minute
	if sky_since >= 0.0:
		_sky_left -= maxf(0.0, moved)
		if _jumped or _sky_left <= 0.0:
			sky_since = -1.0                   # whoever went in or out for the weather is there
	_viewer_moves.clear()
	for i in viewers.size():
		if viewers[i] is Vector3:
			var p := Vector2((viewers[i] as Vector3).x, (viewers[i] as Vector3).z)
			if i >= _viewer_was.size():
				_viewer_was.append(p)
				_viewer_v.append(Vector2.ZERO)
			_viewer_v[i] = StepAside.pace(_viewer_v[i], _viewer_was[i], p, dt)
			_viewer_was[i] = p
			_viewer_moves.append({"p": p, "v": _viewer_v[i], "player": true})
	# Round-robin scan: a few residents a frame; a full sweep re-tiers everyone.
	var n := mini(SCAN_PER_FRAME, _all.size())
	for _k in n:
		var a: Agent = _all[_scan_i]
		if not a.drawn and not _going.has(a):
			_eval(a, minute, true)
		a.dist = _dist(a, viewers)
		last_frame["scanned"] = int(last_frame["scanned"]) + 1
		_scan_i += 1
		if _scan_i >= _all.size():
			_scan_i = 0
			_assign_tiers()
			break
	# The drawn ones.
	for a: Agent in _drawn:
		_tick_drawn(a, dt, minute, viewers)
	for i in range(_going.size() - 1, -1, -1):      # out of the picture, at a doorway or the far edge
		var g: Agent = _going[i]
		if g.drawn:
			_going.remove_at(i)              # back again before they were gone: on from where they are
		elif g.rig == null or not is_instance_valid(g.rig) or not g.rig.come_or_go(false, dt):
			_going.remove_at(i)
			g.synced = g.synced and g.tier != TIER_C


func _dist(a: Agent, viewers: Array) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _dist_q97(a, viewers)
	ValleyLife.QE("settlement_crowd._dist", _qt)
	return _qr


func _dist_q97(a: Agent, viewers: Array) -> float:
	var d := INF
	for v: Variant in viewers:
		var p := Vector2.ZERO
		if v is Vector3:
			p = Vector2((v as Vector3).x, (v as Vector3).z)
		elif v is Vector2:
			p = v
		else:
			continue
		d = minf(d, a.pos2.distance_to(p))
	return d


func _assign_tiers() -> void:
	var _qt := ValleyLife.QB()
	_assign_tiers_q97()
	ValleyLife.QE("settlement_crowd._assign_tiers", _qt)


func _assign_tiers_q97() -> void:
	var order: Array = []
	for a: Agent in _all:
		if a.phase != PH_INDOORS or a.held:
			order.append(a)
	# Whoever is drawn keeps their place against one no more than TIER_HYST_M nearer: in a crowd past the caps the two
	# used to change places at every sweep, coming and going before one's eyes.
	order.sort_custom(func(x: Agent, y: Agent) -> bool:
		var dx := x.dist - (TIER_HYST_M if x.tier != TIER_C else 0.0)
		var dy := y.dist - (TIER_HYST_M if y.tier != TIER_C else 0.0)
		return dx < dy or (dx == dy and x.key < y.key))
	var n_a := 0
	var n_b := 0
	var n_sh := 0
	var had := {}
	for a: Agent in _all:
		had[a] = a.tier
		a.tier = TIER_C
	_drawn.clear()
	for a: Agent in order:
		var a_lim := TIER_A_M + (TIER_HYST_M if int(had[a]) == TIER_A else 0.0)
		if a.dist <= a_lim and n_a < TIER_A_CAP:
			a.tier = TIER_A
			n_a += 1
		elif a.dist <= TIER_B_M + TIER_HYST_M and n_b < TIER_B_CAP:
			a.tier = TIER_B
			n_b += 1
		else:
			continue
		_drawn.append(a)
	for a: Agent in _all:
		if a.tier == TIER_C:
			_hide(a)
		if a.rig != null:
			var casts := a.tier == TIER_A and n_sh < SHADOW_CASTERS
			if casts:
				n_sh += 1
			a.rig.set_casts_shadow(casts)
	_count(n_sh)


func _count(n_sh: int) -> void:
	var _qt := ValleyLife.QB()
	_count_q97(n_sh)
	ValleyLife.QE("settlement_crowd._count", _qt)


func _count_q97(n_sh: int) -> void:
	var c := {"live": 0, "agents": _all.size(), "drawn": 0, "tier_a": 0, "tier_b": 0, "shadow": n_sh, "indoors": 0, "walking": 0,
		"posed": int(last_frame.get("posed", 0))}
	for tw: Town in towns:
		if tw.live:
			c["live"] += 1
	for a: Agent in _all:
		if a.phase == PH_INDOORS and not a.held:
			c["indoors"] += 1
		elif a.phase == PH_WALK:
			c["walking"] += 1
		if a.tier == TIER_A:
			c["tier_a"] += 1
		elif a.tier == TIER_B:
			c["tier_b"] += 1
		if a.drawn:
			c["drawn"] += 1
	counts = c


func _hide(a: Agent) -> void:
	var _qt := ValleyLife.QB()
	_hide_q97(a)
	ValleyLife.QE("settlement_crowd._hide", _qt)


func _hide_q97(a: Agent) -> void:
	a.drawn = false
	if a.rig != null and a.rig.visible:
		if not _going.has(a):
			_going.append(a)
	elif a.tier == TIER_C:
		a.synced = false


func _tick_drawn(a: Agent, dt: float, minute: float, viewers: Array) -> void:
	var _qt := ValleyLife.QB()
	_tick_drawn_q97(a, dt, minute, viewers)
	ValleyLife.QE("settlement_crowd._tick_drawn", _qt)


func _tick_drawn_q97(a: Agent, dt: float, minute: float, viewers: Array) -> void:
	a.t += dt
	var was := a.pos2
	if not a.held:
		_follow(a, dt, minute)
		if a.phase != PH_INDOORS:
			if a.tier == TIER_A and (Engine.get_process_frames() + a.eid) % 4 == 0:
				_look_round(a)
			a.pos2 = a.base + a.aside.step(dt)
		a.vel = (a.pos2 - was) / dt if dt > 0.0 and a.synced and was.distance_to(a.pos2) < 1.0 else Vector2.ZERO
		a.speed_now = a.vel.length()
		if a.speed_now < 0.03:
			a.speed_now = 0.0
	else:
		a.vel = Vector2.ZERO
	_ground(a)
	a.dist = _dist(a, viewers)
	var want := a.tier != TIER_C and (a.phase != PH_INDOORS or a.held)
	if not want:
		_hide(a)
		return
	a.drawn = true
	if not visuals:
		return
	if a.rig == null:
		_build_rig(a)
		if a.rig == null:
			a.drawn = false
			return
	a.rig.come_or_go(true, dt)
	a.rig.position = a.pos
	a.rig.rotation.y = a.yaw
	a.pose_accum += dt
	var wait := ValleyResidents.pose_step_gliding(a.dist, a.speed_now > 0.0) if a.rig.glides else ValleyResidents.pose_step(a.dist, a.speed_now > 0.0)
	if a.rig.overlooked:
		wait = ValleyResidents.OVERLOOKED_S
	if a.pose_accum < wait and (a.rig.overlooked or not a.anim.setting_off(a.speed_now)):
		if a.rig.overlooked:
			return
		if a.speed_now > 0.0 and wait < (ValleyResidents.GLIDE_LEGS_S if a.rig.glides else ValleyResidents.LEGS_BEYOND_S):
			a.anim.legs_on(a.rig, dt)
		return
	var pdt := a.pose_accum
	a.pose_accum = 0.0
	a.anim.speed = a.speed_now
	a.anim.local_vel = Vector3(a.vel.x, 0.0, a.vel.y).rotated(Vector3.UP, -a.yaw)
	a.anim.sit = &""
	var pose := a.anim.evaluate(pdt)
	pose = NpcAssembler.apply_posture(pose, a.look, false, 7.0, a.rig.bearing_of(a.look))
	ResidentPoses.apply(pose, &"", a.t, a.rig.leg_drop_m)
	if a.ill:
		ResidentPoses.ill(pose, a.t, a.rig.held(&"weapon_r") == null)
	elif a.speed_now < 0.05:
		IdleManners.apply(pose, a.look, a.t, a.rig.held(&"weapon_r") == null, a.rig.held(&"weapon_l") == null, a.rig)
	var want_head := 0.0
	if not is_nan(a.talk_look):
		want_head = clampf(wrapf(a.talk_look - a.yaw, -PI, PI), -HEAD_YAW_MAX, HEAD_YAW_MAX)
	a.head_yaw = ValleyResidents._turn(a.head_yaw, want_head, ValleyResidents.HEAD_SLEW * pdt)
	if absf(a.head_yaw) > 0.001:
		var h: Vector3 = pose.get(&"head", Vector3.ZERO)
		pose[&"head"] = Vector3(h.x, clampf(h.y + a.head_yaw, -HEAD_YAW_MAX, HEAD_YAW_MAX), h.z)
	a.rig.glide(wait + dt if wait > 0.0 and not a.rig.overlooked else 0.0)
	a.rig.set_pallor(ResidentPoses.ILL_PALLOR if a.ill else 0.0)
	a.rig.set_pose(pose)
	a.draws += 1
	last_frame["posed"] = int(last_frame["posed"]) + 1


## Moves a drawn resident's own place (`base`) on by `dt`: along the route the clock has them on, at their walk speed,
## a little more or less by how far the clock is ahead of them; to a stand when the route ends.
func _follow(a: Agent, dt: float, minute: float) -> void:
	var _qt := ValleyLife.QB()
	_follow_q97(a, dt, minute)
	ValleyLife.QE("settlement_crowd._follow", _qt)


func _follow_q97(a: Agent, dt: float, minute: float) -> void:
	if _jumped or not a.synced:
		_eval(a, minute, false)
		a.base = a.pos2
		a.synced = true
		a.walk = null
		a.walk_key = ""
		var p0 := _plan(a, minute, false)
		if p0.has("route"):
			_set_out(a, p0, a.pos2)
			a.walk.seek(float(p0["walked"]), _pace(a))
			a.base = a.walk.pos
			a.pos2 = a.base
		a.aside.at = Vector2.ZERO
		a.aside.v = Vector2.ZERO
		return
	last_frame["evaluated"] = int(last_frame["evaluated"]) + 1
	var plan := _plan(a, minute, false)
	var spd := _pace(a)
	var to := int(plan["entry"])
	if a.walk == null and a.entry != to or (a.walk != null and a.walk_to != to):
		_set_out(a, plan, a.base)
	if a.walk != null:
		var want := spd
		if plan.has("route") and a.walk_key == String(plan["key"]):
			# behind the clock: brisker; ahead of it (it stands still, or runs slow): easing down to a stop
			want = spd * clampf(1.0 + 0.5 * (float(plan["walked"]) - (a.walk.s - (a.walk.length - float(plan["length"])))), 0.0, 1.25)
		else:
			want = spd * 1.1
		if a.walk.step(dt, want):
			a.base = a.walk.pos
			a.phase = PH_WALK
			a.entry = to
			a.place_kind = String(a.spots[to]["kind"])
			if a.walk.dir != Vector2.ZERO:
				a.yaw = PathWalk.turn(a.yaw, atan2(a.walk.dir.x, a.walk.dir.y), dt)
			return
		a.base = a.walk.pos
		a.walk = null
	var s: Dictionary = a.spots[to]
	a.entry = to
	a.phase = PH_INDOORS if bool(s["indoors"]) else PH_AT
	a.place_kind = String(s["kind"])
	a.yaw = PathWalk.turn(a.yaw, float(s["yaw"]), dt, 4.0)


## Starts the walk to the plan's place from where they are: along its route when it begins here (else on along the walk
## they were on and then that), straight when there is no route.
func _set_out(a: Agent, plan: Dictionary, from: Vector2) -> void:
	var _qt := ValleyLife.QB()
	_set_out_q97(a, plan, from)
	ValleyLife.QE("settlement_crowd._set_out", _qt)


func _set_out_q97(a: Agent, plan: Dictionary, from: Vector2) -> void:
	var path := PackedVector2Array()
	if a.walk != null and not a.walk.done():
		for i in a.walk.pts.size():
			if a.walk.cum[i] > a.walk.s:
				path.append(a.walk.pts[i])
	var to := int(plan["entry"])
	if plan.has("route"):
		path.append_array((plan["route"] as Dictionary)["pts"] as PackedVector2Array)
	else:
		path.append(a.spots[to]["pt"] as Vector2)
	if a.walk == null:
		a.walk = PathWalk.new()
	a.walk.start(path, from)
	a.walk_key = String(plan.get("key", ""))
	a.walk_to = to


## Cloud WE: what the weather asks of people now (WeatherActs.shelter: &"", &"wet" or &"hard"), from clock minute
## `minute` on. `first`: it has been so for long (a journey just opened): nobody walks for it.
func sky(asks: StringName, minute: float, first := false) -> void:
	var _qt := ValleyLife.QB()
	sky_q97(asks, minute, first)
	ValleyLife.QE("settlement_crowd.sky", _qt)


func sky_q97(asks: StringName, minute: float, first := false) -> void:
	if asks == sky_asks:
		return
	sky_asked = asks if first else sky_asks
	sky_asks = asks
	sky_since = -1.0 if first else fposmod(minute, 1440.0)
	_sky_left = SKY_WALK_MIN
	for tw: Town in towns:
		for a: Agent in tw.agents:
			a.hours = _hours_under(a, sky_asks)
			a.hours_was = _hours_under(a, sky_asked)
			a.hour_at = -1
			a.synced = a.synced and not first       # put where that weather has them, not walked there


## The day's schedule entries under weather that asks `asks`: whoever would be out of doors, and has no need to, is
## under their own roof (or the inn's) instead.
func _hours_under(a: Agent, asks: StringName) -> PackedInt32Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedInt32Array = _hours_under_q97(a, asks)
	ValleyLife.QE("settlement_crowd._hours_under", _qt)
	return _qr


func _hours_under_q97(a: Agent, asks: StringName) -> PackedInt32Array:
	var out := a.by_hour.duplicate()
	if a.under_roof >= 0 and not a.on_duty and (a.ill or (a.town.plague and a.idle)):
		for h in 24:            # the sick show themselves for an hour or two at noon, the children are kept in
			if not bool((a.spots[out[h]] as Dictionary)["indoors"]) and not (a.ill and asks == &"" and h >= ILL_OUT_H[0] and h < ILL_OUT_H[1]):
				out[h] = a.under_roof
	if asks == &"" or a.under_roof < 0 or a.on_duty or (asks == &"wet" and not a.idle):
		return out
	for h in 24:
		if not bool((a.spots[out[h]] as Dictionary)["indoors"]):
			out[h] = a.under_roof
	return out


const ILL_OUT_H := [11, 14]


## Cloud WE: who is sick in the settlement `idx` today ({}: nobody) and whether a plague is on it. They go in, or come
## out again, from where they are.
func ail(idx: int, plague: bool, sick: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	ail_q97(idx, plague, sick)
	ValleyLife.QE("settlement_crowd.ail", _qt)


func ail_q97(idx: int, plague: bool, sick: Dictionary) -> void:
	var tw: Town = towns[idx]
	if tw.plague == plague and tw.sick == sick:
		return
	tw.plague = plague
	tw.sick = sick
	for a: Agent in tw.agents:
		a.ill = sick.has(a.key)
		a.hours = _hours_under(a, sky_asks)
		a.hours_was = _hours_under(a, sky_asked)
		a.hour_at = -1


func _pace(a: Agent) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _pace_q97(a)
	ValleyLife.QE("settlement_crowd._pace", _qt)
	return _qr


func _pace_q97(a: Agent) -> float:
	return float(WALK_SPEED.get(a.age, 1.44)) * (ResidentPoses.ILL_PACE if a.ill else 1.0)


## What the clock says of a resident: {entry} standing there, or {entry, key, route, walked, length} on the way to it.
func _plan(a: Agent, minute: float, budgeted: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _plan_q97(a, minute, budgeted)
	ValleyLife.QE("settlement_crowd._plan", _qt)
	return _qr


func _plan_q97(a: Agent, minute: float, budgeted: bool) -> Dictionary:
	var m := fposmod(minute, 1440.0)
	var h := int(m / 60.0)
	var cur := a.hours[h]
	if sky_since >= 0.0:                          # the weather turned a while ago: in or out from where they were then
		var since := fposmod(m - sky_since, 1440.0)
		var was := a.hours_was[int(sky_since / 60.0)]
		if since < SKY_WALK_MIN and was != cur:
			return _walk_plan(a, was, cur, since - float(a.eid % (SKY_STAGGER_MIN + 1)), budgeted)
	if a.hour_at != h:                  # asked by everyone in every frame, and another only once an hour (sky: anew)
		a.hour_at = h
		a.hour_from = _since(a.hours, h)
	var h0 := a.hour_from
	if h0 < 0:
		return {"entry": cur}
	var dep := float(h0 * 60 + a.stag[h0])
	if h0 > h:
		dep -= 1440.0
	return _walk_plan(a, a.hours[posmod(h0 - 1, 24)], cur, m - dep, budgeted)


## The way from schedule entry `prev` to `cur`, `gone_min` clock minutes after setting out (below 0: not yet).
func _walk_plan(a: Agent, prev: int, cur: int, gone_min: float, budgeted: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _walk_plan_q97(a, prev, cur, gone_min, budgeted)
	ValleyLife.QE("settlement_crowd._walk_plan", _qt)
	return _qr


func _walk_plan_q97(a: Agent, prev: int, cur: int, gone_min: float, budgeted: bool) -> Dictionary:
	if gone_min < 0.0:
		return {"entry": prev}
	var rt := _route(a, prev, cur, budgeted)
	if rt.is_empty():
		return {}
	var ts := clock.time_scale if clock != null else 20.0
	var walked := gone_min * 60.0 / maxf(ts, 0.001) * _pace(a)
	var cum: PackedFloat32Array = rt["cum"]
	var length := cum[cum.size() - 1]
	if walked >= length:
		return {"entry": cur}
	return {"entry": cur, "key": "%d>%d" % [prev, cur], "route": rt, "walked": walked, "length": length}


## The hour in which the entry of hour `h` began, going back round the clock; -1 when it is the same all day.
static func _since(by_hour: PackedInt32Array, h: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _since_q97(by_hour, h)
	ValleyLife.QE("settlement_crowd._since", _qt)
	return _qr


static func _since_q97(by_hour: PackedInt32Array, h: int) -> int:
	var h0 := h
	var back := 0
	while back < 23 and by_hour[posmod(h0 - 1, 24)] == by_hour[h]:
		h0 = posmod(h0 - 1, 24)
		back += 1
	return -1 if back >= 23 else h0


## Who is near enough to be given room: the other drawn residents and every viewer.
func _look_round(a: Agent) -> void:
	var _qt := ValleyLife.QB()
	_look_round_q97(a)
	ValleyLife.QE("settlement_crowd._look_round", _qt)


func _look_round_q97(a: Agent) -> void:
	var movers: Array = _viewer_moves.duplicate()
	for o: Agent in _drawn:
		if o != a and o.tier == TIER_A and o.phase != PH_INDOORS and o.pos2.distance_squared_to(a.pos2) < 9.0:
			movers.append({"p": o.pos2, "v": o.vel, "player": false})
	var walking := a.walk != null
	a.aside.think(a.base, a.walk.dir if walking else Vector2.ZERO, a.walk.v if walking else 0.0, movers)


func _ground(a: Agent) -> void:
	var _qt := ValleyLife.QB()
	_ground_q97(a)
	ValleyLife.QE("settlement_crowd._ground", _qt)


func _ground_q97(a: Agent) -> void:
	if a.pos2.distance_squared_to(a.y_at) > 0.0025:
		a.y_at = a.pos2
		a.y = ground_y(a.pos2.x, a.pos2.y, float(a.town.rec.get("ground_y", 0.0)))
		for s: Dictionary in a.spots:                  # up the steps of a house on piles, and down them
			var an := String(s.get("anchor", ""))
			if an.begins_with("b:") and a.town.doors.has(an.substr(2)):
				a.y = maxf(a.y, SettlementDoors.step_y(a.town.doors[an.substr(2)], a.pos2))
	a.pos = Vector3(a.pos2.x, a.y, a.pos2.y)


func ground_y(x: float, z: float, fallback: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = ground_y_q97(x, z, fallback)
	ValleyLife.QE("settlement_crowd.ground_y", _qt)
	return _qr


func ground_y_q97(x: float, z: float, fallback: float) -> float:
	if world != null and is_instance_valid(world) and world.has_method(&"ground_y_at"):
		return float(world.call(&"ground_y_at", x, z))
	return fallback


# ------------------------------------------------------------------ live and asleep

func _wake(tw: Town) -> void:
	var _qt := ValleyLife.QB()
	_wake_q97(tw)
	ValleyLife.QE("settlement_crowd._wake", _qt)


func _wake_q97(tw: Town) -> void:
	_wake_begin(tw)
	_wake_some(tw, -1)


## The town's root now, its street graph and doorways on a worker (they read the plan and the grown prefabs only).
func _wake_begin(tw: Town) -> void:
	var _qt := ValleyLife.QB()
	_wake_begin_q97(tw)
	ValleyLife.QE("settlement_crowd._wake_begin", _qt)


func _wake_begin_q97(tw: Town) -> void:
	tw.waking = true
	tw.root = Node3D.new()
	tw.root.name = "Settlement_%s" % String(tw.rec["id"])
	add_child(tw.root)
	tw.wake_pieces = {}
	for b: Dictionary in tw.rec["buildings"]:
		tw.wake_pieces[String(b["id"])] = b
	tw.doors.clear()
	var kit := _kit()
	tw.wake_task = WorkerThreadPool.add_task(_wake_lay.bind(tw, kit), true, "settlement wake")


## Worker: nothing else reads the town's graph or doorways until the task is waited for.
func _wake_lay(tw: Town, kit: Object) -> void:
	var _qt := ValleyLife.QB()
	_wake_lay_q97(tw, kit)
	ValleyLife.QE("settlement_crowd._wake_lay", _qt)


func _wake_lay_q97(tw: Town, kit: Object) -> void:
	_build_graph(tw)
	# SETTLEMENTS.md 16: the doorways of the grown buildings (the region's kit has grown them by the time a viewer
	# is this near); a building whose prefab is not known yet keeps the planner's door.
	for dr: Dictionary in SettlementDoors.doors_of(_design, tw.rec, kit):
		tw.doors[String(dr["id"])] = dr


## The residents, from where the last call left off, for at most `budget_us` (-1: all of them, waiting for the worker).
## True once the town is live.
func _wake_some(tw: Town, budget_us: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _wake_some_q97(tw, budget_us)
	ValleyLife.QE("settlement_crowd._wake_some", _qt)
	return _qr


func _wake_some_q97(tw: Town, budget_us: int) -> bool:
	if tw.wake_task >= 0:
		if budget_us >= 0 and not WorkerThreadPool.is_task_completed(tw.wake_task):
			return false
		WorkerThreadPool.wait_for_task_completion(tw.wake_task)
		tw.wake_task = -1
	var t0 := Time.get_ticks_usec()
	var rec := tw.rec
	var bmap := tw.wake_pieces
	var pieces: Array = rec.get("centre_pieces", [])
	var ent := RealmRng.hash_string(String(rec["id"])) % 100000
	for ri in range(tw.agents.size(), (tw.cast["residents"] as Array).size()):
		if budget_us >= 0 and Time.get_ticks_usec() - t0 >= budget_us:
			return false
		var r: Dictionary = tw.cast["residents"][ri]
		var a := Agent.new()
		a.town = tw
		a.r = r
		a.key = String(r["id"])
		a.name = String(r["name"])
		a.eid = AiData.key_id(a.key)
		a.age = String(r.get("age_band", "adult"))
		var sched: Array = r["schedule"]
		a.by_hour.resize(24)
		a.stag.resize(24)
		for h in 24:
			var e := 0
			for i in sched.size():
				if int(sched[i][0]) <= h:
					e = i
			a.by_hour[h] = e
			a.stag[h] = RealmRng.draw_int_range(seed_val, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, h, 0, 0, STAGGER_MIN)
		for i in sched.size():
			a.spots.append(_spot(tw, a, ri, String(sched[i][1]), String(sched[i][2]), bmap, pieces, i))
			if a.under_roof < 0 and bool((a.spots[i] as Dictionary)["indoors"]):
				a.under_roof = i
		a.on_duty = String(r.get("role", "")) in ON_DUTY
		a.idle = String(r.get("work", "")) == "" or a.age == "child"
		a.ill = tw.sick.has(a.key)
		a.hours = _hours_under(a, sky_asks)
		a.hours_was = _hours_under(a, sky_asked)
		a.hour_at = -1
		_at(a, a.hours[int(fposmod(clock.minute_f(), 1440.0) / 60.0)])
		tw.agents.append(a)
		tw.by_key[a.key] = a
		if visuals:
			_rigs.request(_rig_id(a), _look_person(a), _look_ctx(a))
	tw.waking = false
	tw.wake_pieces = {}
	tw.live = true
	return true


func _sleep(tw: Town) -> void:
	var _qt := ValleyLife.QB()
	_sleep_q97(tw)
	ValleyLife.QE("settlement_crowd._sleep", _qt)


func _sleep_q97(tw: Town) -> void:
	if not tw.live and not tw.waking:
		return
	if tw.wake_task >= 0:
		WorkerThreadPool.wait_for_task_completion(tw.wake_task)
		tw.wake_task = -1
	tw.waking = false
	tw.wake_pieces = {}
	tw.live = false
	for a: Agent in tw.agents:
		if _rigs != null:
			_rigs.forget(_rig_id(a))
		a.rig = null
		a.anim = null
		a.look = null
	tw.agents.clear()
	tw.stood.clear()
	tw.by_key.clear()
	tw.trees.clear()
	tw.anchors.clear()
	tw.nodes = PackedVector2Array()
	tw.adj.clear()
	tw.wts.clear()
	tw.segs = PackedInt32Array()
	if tw.root != null and is_instance_valid(tw.root):
		if tw.root.get_parent() != null:
			tw.root.get_parent().remove_child(tw.root)
		tw.root.free()
	tw.root = null


func _rebuild_all(viewers: Array) -> void:
	var _qt := ValleyLife.QB()
	_rebuild_all_q97(viewers)
	ValleyLife.QE("settlement_crowd._rebuild_all", _qt)


func _rebuild_all_q97(viewers: Array) -> void:
	_all.clear()
	_drawn.clear()
	_going.clear()
	for tw: Town in towns:
		if tw.live:
			_all.append_array(tw.agents)
	_scan_i = 0
	# A settlement that has just come to life stands where _wake put everyone (their place for the hour); the scan
	# walks them and tiers them within a sweep (residents / SCAN_PER_FRAME frames).
	_count(0)


func _room(tw: Town, anchor: String, pt: Vector2) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _room_q97(tw, anchor, pt)
	ValleyLife.QE("settlement_crowd._room", _qt)
	return _qr


func _room_q97(tw: Town, anchor: String, pt: Vector2) -> bool:
	for q: Vector2 in tw.stood.get(anchor, []):
		if q.distance_to(pt) < 0.85:
			return false
	return true


func _stand(tw: Town, anchor: String, pt: Vector2) -> void:
	var _qt := ValleyLife.QB()
	_stand_q97(tw, anchor, pt)
	ValleyLife.QE("settlement_crowd._stand", _qt)


func _stand_q97(tw: Town, anchor: String, pt: Vector2) -> void:
	(tw.stood.get_or_add(anchor, []) as Array).append(pt)


## Where a resident is for a schedule entry: {anchor, pt, yaw, indoors, kind}.
func _spot(tw: Town, a: Agent, ri: int, kind: String, id: String, bmap: Dictionary, pieces: Array, i: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _spot_q97(tw, a, ri, kind, id, bmap, pieces, i)
	ValleyLife.QE("settlement_crowd._spot", _qt)
	return _qr


func _spot_q97(tw: Town, a: Agent, ri: int, kind: String, id: String, bmap: Dictionary, pieces: Array, i: int) -> Dictionary:
	var c: Vector2 = tw.rec["pos"]
	var ent := RealmRng.hash_string(String(tw.rec["id"])) % 100000
	if kind == "centre":
		var cand: Array = []
		for pi in pieces.size():
			if String(pieces[pi]["type"]) == id:
				cand.append(pi)
		if not cand.is_empty():
			var pick: int = cand[RealmRng.draw_int_range(seed_val, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, 100 + i, 0, 0, cand.size() - 1)]
			var pp: Vector2 = pieces[pick]["pos"]
			var dirs := SettlementPlanner.dodecagon()
			# Round the piece: one of 24 directions (a dodecagon and its half steps), 1.5 to 5 m out, so a busy centre
			# reads as a gathering rather than one knot.
			var di := RealmRng.draw_int_range(seed_val, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, 200 + i, 0, 0, dirs.size() * 2 - 1)
			var d: Vector2 = dirs[di >> 1] if di % 2 == 0 else (dirs[di >> 1] + dirs[((di >> 1) + 1) % dirs.size()]).normalized()
			var rad := RealmRng.draw_float_range(seed_val, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, 300 + i, 0, 1.5, 5.0)
			var pt := pp + d * rad
			for turn in range(1, 24):
				if _room(tw, "piece:%d" % pick, pt):
					break
				di = (di + 5) % (dirs.size() * 2)
				d = dirs[di >> 1] if di % 2 == 0 else (dirs[di >> 1] + dirs[((di >> 1) + 1) % dirs.size()]).normalized()
				pt = pp + d * (1.5 + fmod(rad - 1.5 + float(turn) * 0.9, 3.5))
			_stand(tw, "piece:%d" % pick, pt)
			return {"anchor": "piece:%d" % pick, "apt": pp, "pt": pt, "yaw": atan2(-d.x, -d.y), "indoors": false, "kind": kind}
		return {"anchor": "centre", "apt": c, "pt": c, "yaw": 0.0, "indoors": false, "kind": kind}
	var b: Dictionary = bmap.get(id, {})
	if b.is_empty():
		return {"anchor": "centre", "apt": c, "pt": c, "yaw": 0.0, "indoors": false, "kind": kind}
	var door: Vector2 = b["door"]
	if kind == "work" and String(b.get("role", "")) == "work":
		var out := door - Vector2(b["pos"])
		out = out.normalized() if out.length() > 0.01 else Vector2(0, 1)
		var side := Vector2(-out.y, out.x)
		var lat := RealmRng.draw_float_range(seed_val, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, 400 + i, 0, -1.4, 1.4)
		var pt := door + out * 1.6 + side * lat
		for turn2 in range(1, 16):                     # who comes to buy stands beside or behind who was here first
			if _room(tw, "b:" + id, pt):
				break
			lat = fposmod(lat + 1.4 + 0.95, 2.8) - 1.4
			pt = door + out * (1.6 + 0.9 * float(turn2 / 3)) + side * lat
		_stand(tw, "b:" + id, pt)
		return {"anchor": "b:" + id, "apt": door, "pt": pt, "yaw": atan2(-out.x, -out.y), "indoors": false, "kind": kind}
	var dr: Dictionary = tw.doors.get(id, {})
	if String(dr.get("source", "")) == "prefab":
		# In by the doorway: up to the step before it, then onto its threshold, where the resident is last drawn.
		var o3: Vector3 = dr["outside"]
		var t3: Vector3 = dr["threshold"]
		var od: Vector3 = dr["out_dir"]
		return {"anchor": "b:" + id, "apt": Vector2(o3.x, o3.z), "pt": Vector2(t3.x, t3.z), "via": [Vector2(o3.x, o3.z)],
			"yaw": atan2(-od.x, -od.z), "indoors": true, "kind": kind}
	return {"anchor": "b:" + id, "apt": door, "pt": door, "yaw": 0.0, "indoors": true, "kind": kind}


## The region's grown prefabs (RegionPager.sites_kit), or null (tests, region without a kit).
func _kit() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _kit_q97()
	ValleyLife.QE("settlement_crowd._kit", _qt)
	return _qr


func _kit_q97() -> Object:
	if world == null or not is_instance_valid(world):
		return null
	var rg: Variant = world.get(&"region")
	if not (rg is Object) or not is_instance_valid(rg):
		return null
	var k: Variant = (rg as Object).get(&"sites_kit")
	return k as Object if k is Object else null


# ------------------------------------------------------------------ the schedule as a function of the clock

## Sets a.phase / pos2 / yaw / speed_now for clock minute `minute`. `budgeted`: a route not yet searched waits for a
## later frame when this frame's searches are spent (the scan); drawn residents always search.
func _eval(a: Agent, minute: float, budgeted: bool) -> void:
	var _qt := ValleyLife.QB()
	_eval_q97(a, minute, budgeted)
	ValleyLife.QE("settlement_crowd._eval", _qt)


func _eval_q97(a: Agent, minute: float, budgeted: bool) -> void:
	last_frame["evaluated"] = int(last_frame["evaluated"]) + 1
	a.speed_now = 0.0
	var plan := _plan(a, minute, budgeted)
	if plan.is_empty():
		return                    # not searched yet: keep the last state
	var cur := int(plan["entry"])
	if not plan.has("route"):
		_at(a, cur)
		return
	var cum: PackedFloat32Array = (plan["route"] as Dictionary)["cum"]
	var pts: PackedVector2Array = (plan["route"] as Dictionary)["pts"]
	var walked := float(plan["walked"])
	var lo := 0
	var hi := cum.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if cum[mid] <= walked:
			lo = mid
		else:
			hi = mid
	var seg := cum[hi] - cum[lo]
	a.pos2 = pts[lo].lerp(pts[hi], (walked - cum[lo]) / seg if seg > 0.0 else 1.0)
	var dir := pts[hi] - pts[lo]
	if dir.length() > 0.001:
		a.yaw = atan2(dir.x, dir.y)
	a.phase = PH_WALK
	a.speed_now = _pace(a)
	a.entry = cur
	a.place_kind = String(a.spots[cur]["kind"])


func _at(a: Agent, e: int) -> void:
	var _qt := ValleyLife.QB()
	_at_q97(a, e)
	ValleyLife.QE("settlement_crowd._at", _qt)


func _at_q97(a: Agent, e: int) -> void:
	var s: Dictionary = a.spots[e]
	a.pos2 = s["pt"]
	a.yaw = float(s["yaw"])
	a.phase = PH_INDOORS if bool(s["indoors"]) else PH_AT
	a.entry = e
	a.place_kind = String(s["kind"])


## The walk from schedule entry `from` to `to`: spot, the street from the anchor, the graph, the street to the next
## anchor, the spot. {} while the search waits for budget.
func _route(a: Agent, from: int, to: int, budgeted: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _route_q97(a, from, to, budgeted)
	ValleyLife.QE("settlement_crowd._route", _qt)
	return _qr


func _route_q97(a: Agent, from: int, to: int, budgeted: bool) -> Dictionary:
	var k := "%d>%d" % [from, to]
	if a.routes.has(k):
		return a.routes[k]
	var sa: Dictionary = a.spots[from]
	var sb: Dictionary = a.spots[to]
	var tw := a.town
	var pa := _anchor(tw, String(sa["anchor"]), sa["apt"])
	var pb := _anchor(tw, String(sb["anchor"]), sb["apt"])
	var mid := PackedVector2Array()
	if String(sa["anchor"]) != String(sb["anchor"]):
		var tree: Dictionary = tw.trees.get(String(sa["anchor"]), {})
		if tree.is_empty():
			if budgeted and _route_budget <= 0:
				return {}
			_route_budget -= 1
			last_frame["routes"] = int(last_frame["routes"]) + 1
			tree = _search(tw, pa)
			tw.trees[String(sa["anchor"])] = tree
		mid = _path_between(tw, pa, pb, tree)
	var pts := PackedVector2Array([sa["pt"]])
	for p: Vector2 in (sa.get("via", []) as Array) + Array(mid) + (sb.get("via", []) as Array):
		if p.distance_to(pts[pts.size() - 1]) > 0.05:
			pts.append(p)
	if (sb["pt"] as Vector2).distance_to(pts[pts.size() - 1]) > 0.05 or pts.size() == 1:
		pts.append(sb["pt"])
	var cum := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		cum.append(cum[i - 1] + pts[i - 1].distance_to(pts[i]))
	var rt := {"pts": pts, "cum": cum}
	a.routes[k] = rt
	return rt


# ------------------------------------------------------------------ the street graph

func _add_node(tw: Town, p: Vector2) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _add_node_q97(tw, p)
	ValleyLife.QE("settlement_crowd._add_node", _qt)
	return _qr


func _add_node_q97(tw: Town, p: Vector2) -> int:
	tw.nodes.append(p)
	tw.adj.append(PackedInt32Array())
	tw.wts.append(PackedFloat32Array())
	return tw.nodes.size() - 1


## (No `as` before a write: (x as PackedInt32Array).append() fills a copy, and the net had no edges; tools/copy_write_lint.)
func _link(tw: Town, i: int, j: int) -> void:
	var _qt := ValleyLife.QB()
	_link_q97(tw, i, j)
	ValleyLife.QE("settlement_crowd._link", _qt)


func _link_q97(tw: Town, i: int, j: int) -> void:
	if i == j or (tw.adj[i] as PackedInt32Array).has(j):
		return
	var w := tw.nodes[i].distance_to(tw.nodes[j])
	tw.adj[i].append(j)
	tw.wts[i].append(w)
	tw.adj[j].append(i)
	tw.wts[j].append(w)


## Nodes: every street vertex (long segments split at DENSIFY_M) and the centre. Edges: along each street; between
## streets where their nodes come within JOIN_M (or their two half widths); the centre to every node within
## CENTRE_JOIN_M; a street left apart joins the rest at its node nearest the centre.
func _build_graph(tw: Town) -> void:
	var _qt := ValleyLife.QB()
	_build_graph_q97(tw)
	ValleyLife.QE("settlement_crowd._build_graph", _qt)


func _build_graph_q97(tw: Town) -> void:
	var c: Vector2 = tw.rec["pos"]
	var centre := _add_node(tw, c)
	var street_of := PackedInt32Array([-1])
	var hws := PackedFloat32Array([0.0])
	var streets: Array = tw.rec.get("streets", [])
	for si in streets.size():
		var pts: PackedVector2Array = streets[si]["points"]
		var hw := float(streets[si].get("half_width", 1.5))
		var last := -1
		for i in pts.size():
			if i > 0:
				var a := pts[i - 1]
				var b := pts[i]
				var l := a.distance_to(b)
				var cuts := int(floor(l / DENSIFY_M))
				for k in range(1, cuts + 1):
					var t := float(k) / float(cuts + 1)
					var nk := _add_node(tw, a.lerp(b, t))
					street_of.append(si)
					hws.append(hw)
					_link(tw, last, nk)
					tw.segs.append_array(PackedInt32Array([last, nk]))
					last = nk
			var n := _add_node(tw, pts[i])
			street_of.append(si)
			hws.append(hw)
			if last >= 0:
				_link(tw, last, n)
				tw.segs.append_array(PackedInt32Array([last, n]))
			last = n
	# Joins between streets: a grid of JOIN cells.
	var cell := 6.0
	var grid := {}
	for i in range(1, tw.nodes.size()):
		var g := Vector2i(floori(tw.nodes[i].x / cell), floori(tw.nodes[i].y / cell))
		if not grid.has(g):
			grid[g] = PackedInt32Array()
		grid[g].append(i)
	for i in range(1, tw.nodes.size()):
		var p := tw.nodes[i]
		var g := Vector2i(floori(p.x / cell), floori(p.y / cell))
		var best := {}
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var gg := g + Vector2i(dx, dz)
				if not grid.has(gg):
					continue
				for j: int in grid[gg]:
					if j <= i or street_of[j] == street_of[i]:
						continue
					var d := p.distance_to(tw.nodes[j])
					if d <= maxf(JOIN_M, hws[i] + hws[j]):
						var s := street_of[j]
						if not best.has(s) or d < float(best[s][0]):
							best[s] = [d, j]
		for s: int in best:
			_link(tw, i, int(best[s][1]))
	for i in range(1, tw.nodes.size()):
		if tw.nodes[i].distance_to(c) <= CENTRE_JOIN_M:
			_link(tw, centre, i)
	# Any part not reached from the centre joins it where it comes nearest.
	for _pass in 8:
		var seen := _reach(tw, centre)
		var far_best := -1
		var far_d := INF
		for i in tw.nodes.size():
			if not bool(seen[i]):
				var d := tw.nodes[i].distance_to(c)
				if d < far_d:
					far_d = d
					far_best = i
		if far_best < 0:
			break
		var near_best := centre
		var near_d := INF
		for i in tw.nodes.size():
			if seen[i]:
				var d := tw.nodes[i].distance_to(tw.nodes[far_best])
				if d < near_d:
					near_d = d
					near_best = i
		_link(tw, far_best, near_best)


func _reach(tw: Town, from: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _reach_q97(tw, from)
	ValleyLife.QE("settlement_crowd._reach", _qt)
	return _qr


func _reach_q97(tw: Town, from: int) -> Array:
	var seen: Array = []
	seen.resize(tw.nodes.size())
	seen.fill(false)
	seen[from] = true
	var stack := PackedInt32Array([from])
	while not stack.is_empty():
		var i := stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		for j: int in tw.adj[i]:
			if not bool(seen[j]):
				seen[j] = true
				stack.append(j)
	return seen


## An anchor's nearest street point: {pt, q, ia, ib} (ia == ib for the centre).
func _anchor(tw: Town, key: String, pt: Vector2) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _anchor_q97(tw, key, pt)
	ValleyLife.QE("settlement_crowd._anchor", _qt)
	return _qr


func _anchor_q97(tw: Town, key: String, pt: Vector2) -> Dictionary:
	if tw.anchors.has(key):
		return tw.anchors[key]
	var best := INF
	var out := {"pt": pt, "q": tw.nodes[0], "ia": 0, "ib": 0}
	if key != "centre":
		for s in range(0, tw.segs.size(), 2):
			var a := tw.nodes[tw.segs[s]]
			var b := tw.nodes[tw.segs[s + 1]]
			var ab := b - a
			var l2 := ab.dot(ab)
			var t := 0.0 if l2 <= 0.0 else clampf((pt - a).dot(ab) / l2, 0.0, 1.0)
			var q := a + ab * t
			var d := pt.distance_squared_to(q)
			if d < best:
				best = d
				out = {"pt": pt, "q": q, "ia": tw.segs[s], "ib": tw.segs[s + 1]}
		# A piece on the centre's own pad walks straight to the centre when that is nearer than any street.
		var c: Vector2 = tw.nodes[0]
		if pt.distance_squared_to(c) < best:
			out = {"pt": pt, "q": c, "ia": 0, "ib": 0}
	tw.anchors[key] = out
	return out


## Dijkstra from an anchor's street point over the graph (a binary heap): {dist, prev}.
func _search(tw: Town, an: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _search_q97(tw, an)
	ValleyLife.QE("settlement_crowd._search", _qt)
	return _qr


func _search_q97(tw: Town, an: Dictionary) -> Dictionary:
	var n := tw.nodes.size()
	var dist := PackedFloat32Array()
	dist.resize(n)
	dist.fill(INF)
	var prev := PackedInt32Array()
	prev.resize(n)
	prev.fill(-1)
	var heap_d := PackedFloat32Array()
	var heap_i := PackedInt32Array()
	var q: Vector2 = an["q"]
	for s: int in [int(an["ia"]), int(an["ib"])]:
		var d0 := q.distance_to(tw.nodes[s])
		if d0 < dist[s]:
			dist[s] = d0
			_push(heap_d, heap_i, d0, s)
	while not heap_i.is_empty():
		var d := heap_d[0]
		var i := heap_i[0]
		_pop(heap_d, heap_i)
		if d > dist[i]:
			continue
		var nb: PackedInt32Array = tw.adj[i]
		var wt: PackedFloat32Array = tw.wts[i]
		for k in nb.size():
			var j := nb[k]
			var nd := d + wt[k]
			if nd < dist[j]:
				dist[j] = nd
				prev[j] = i
				_push(heap_d, heap_i, nd, j)
	return {"dist": dist, "prev": prev}


static func _push(hd: PackedFloat32Array, hi: PackedInt32Array, d: float, i: int) -> void:
	var _qt := ValleyLife.QB()
	_push_q97(hd, hi, d, i)
	ValleyLife.QE("settlement_crowd._push", _qt)


static func _push_q97(hd: PackedFloat32Array, hi: PackedInt32Array, d: float, i: int) -> void:
	hd.append(d)
	hi.append(i)
	var c := hd.size() - 1
	while c > 0:
		var p := (c - 1) >> 1
		if hd[p] < hd[c] or (hd[p] == hd[c] and hi[p] <= hi[c]):
			break
		var td := hd[p]
		hd[p] = hd[c]
		hd[c] = td
		var ti := hi[p]
		hi[p] = hi[c]
		hi[c] = ti
		c = p


static func _pop(hd: PackedFloat32Array, hi: PackedInt32Array) -> void:
	var _qt := ValleyLife.QB()
	_pop_q97(hd, hi)
	ValleyLife.QE("settlement_crowd._pop", _qt)


static func _pop_q97(hd: PackedFloat32Array, hi: PackedInt32Array) -> void:
	var last := hd.size() - 1
	hd[0] = hd[last]
	hi[0] = hi[last]
	hd.resize(last)
	hi.resize(last)
	var c := 0
	var n := hd.size()
	while true:
		var l := c * 2 + 1
		var r := l + 1
		var m := c
		if l < n and (hd[l] < hd[m] or (hd[l] == hd[m] and hi[l] < hi[m])):
			m = l
		if r < n and (hd[r] < hd[m] or (hd[r] == hd[m] and hi[r] < hi[m])):
			m = r
		if m == c:
			break
		var td := hd[m]
		hd[m] = hd[c]
		hd[c] = td
		var ti := hi[m]
		hi[m] = hi[c]
		hi[c] = ti
		c = m


## The street points from anchor A's street point to anchor B's.
func _path_between(tw: Town, pa: Dictionary, pb: Dictionary, tree: Dictionary) -> PackedVector2Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedVector2Array = _path_between_q97(tw, pa, pb, tree)
	ValleyLife.QE("settlement_crowd._path_between", _qt)
	return _qr


func _path_between_q97(tw: Town, pa: Dictionary, pb: Dictionary, tree: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array([pa["q"]])
	var same_seg := (int(pa["ia"]) == int(pb["ia"]) and int(pa["ib"]) == int(pb["ib"])) \
		or (int(pa["ia"]) == int(pb["ib"]) and int(pa["ib"]) == int(pb["ia"]))
	if same_seg:
		out.append(pb["q"])
		return out
	var dist: PackedFloat32Array = tree["dist"]
	var prev: PackedInt32Array = tree["prev"]
	var qb: Vector2 = pb["q"]
	var end := -1
	var best := INF
	for j: int in [int(pb["ia"]), int(pb["ib"])]:
		var d := dist[j] + qb.distance_to(tw.nodes[j])
		if d < best:
			best = d
			end = j
	if end < 0 or is_inf(best):
		out.append(qb)
		return out
	var chain := PackedInt32Array()
	var i := end
	var guard := 0
	while i >= 0 and guard < tw.nodes.size() + 1:
		chain.append(i)
		i = prev[i]
		guard += 1
	for k in range(chain.size() - 1, -1, -1):
		out.append(tw.nodes[chain[k]])
	out.append(qb)
	return out


# ------------------------------------------------------------------ bodies

func _rig_id(a: Agent) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _rig_id_q97(a)
	ValleyLife.QE("settlement_crowd._rig_id", _qt)
	return _qr


func _rig_id_q97(a: Agent) -> String:
	return "settlement:" + a.key


func _wealth_of(a: Agent) -> StringName:
	var _qt := ValleyLife.QB()
	var _qr: StringName = _wealth_of_q97(a)
	ValleyLife.QE("settlement_crowd._wealth_of", _qt)
	return _qr


func _wealth_of_q97(a: Agent) -> StringName:
	return WEALTH_LOOK[clampi(int(a.r.get("standing", a.town.rec.get("wealth", 1))), 0, 3)]


func _look_person(a: Agent) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _look_person_q97(a)
	ValleyLife.QE("settlement_crowd._look_person", _qt)
	return _qr


func _look_person_q97(a: Agent) -> Dictionary:
	var rec := a.town.rec
	var role := String(a.r.get("role", "commoner"))
	var pseed := world_seed * 7919 + (a.eid & 0xFFFFFF)
	var strict := LookKnobs.num(_look_k(), "strict")
	if strict < 1.0 and float((a.eid * 2654435761) & 0xFFFF) / 65536.0 >= strict:
		# people.uniqueness_strictness under 1: this one is let look like others, one of three faces the place has.
		pseed = world_seed * 7919 + (absi(RealmRng.hash_string(String(rec.get("id", "")))) & 0xFFFF) + (a.eid & 0x3FF) % 3
	return {
		named = a.key,
		person_seed = pseed,
		lineage_seed = (AiData.key_id(String(a.r.get("household", a.r.get("home", "")))) & 0xFFFF) + 1,
		culture = StringName(String(rec.get("culture", "hearthfolk"))),
		role = StringName(String(a.r.get("calling", LOOK_ROLE.get(role, role)))),
		wealth = _wealth_of(a),
		sex = StringName(String(a.r.get("sex", "m"))),
		age_band = StringName(a.age),
	}


func _look_ctx(a: Agent) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _look_ctx_q97(a)
	ValleyLife.QE("settlement_crowd._look_ctx", _qt)
	return _qr


func _look_ctx_q97(a: Agent) -> Dictionary:
	var rec := a.town.rec
	return {culture = StringName(String(rec.get("culture", "hearthfolk"))), wealth = _wealth_of(a),
		variety = LookKnobs.num(_look_k(), "variety"), gore = "off"}


## The journey's look rules (LookKnobs) from the country's design, {} without one.
func _look_k() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _look_k_q97()
	ValleyLife.QE("settlement_crowd._look_k", _qt)
	return _qr


func _look_k_q97() -> Dictionary:
	return LookKnobs.of_design(_design)


func _build_rig(a: Agent) -> void:
	var _qt := ValleyLife.QB()
	_build_rig_q97(a)
	ValleyLife.QE("settlement_crowd._build_rig", _qt)


func _build_rig_q97(a: Agent) -> void:
	if not _rigs.is_requested(_rig_id(a)):
		_rigs.request(_rig_id(a), _look_person(a), _look_ctx(a))
	if _mat == null:
		var sm := ShaderMaterial.new()
		sm.shader = ResourceLoader.load("res://shaders/voxel.gdshader") as Shader
		sm.set_shader_parameter(&"conditions", 0.0)
		sm.set_shader_parameter(&"sky_occlusion", 0.0)
		_mat = sm
	if _glow == null:
		var gm := ShaderMaterial.new()
		gm.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader") as Shader
		_glow = gm
	var got := _rigs.take(_rig_id(a), _mat, _glow)
	if got.is_empty():
		return
	var rig := got["rig"] as CrowdRig
	if rig == null:
		return
	a.look = got["look"] as NpcLook
	rig.name = "Settler_" + a.key
	rig.set_meta(&"resident_key", a.key)
	rig.set_meta(&"speaker", a.name)
	a.town.root.add_child(rig)
	rig.position = a.pos
	rig.rotation.y = a.yaw
	rig.set_casts_shadow(false)
	a.rig = rig
	a.anim = RigAnimator.new(_style).fit(rig)
	a.anim.walk = WalkStyle.of(a.look, a.eid)
	a.anim.on_floor = true
	a.anim.ready = false
	a.pose_accum = float(a.eid % 6) * 0.016


# ------------------------------------------------------------------ queries (talk, tests, director)

## The live settlement whose residents include `key` (or null).
func town_of(key: String) -> Town:
	var _qt := ValleyLife.QB()
	var _qr: Town = town_of_q97(key)
	ValleyLife.QE("settlement_crowd.town_of", _qt)
	return _qr


func town_of_q97(key: String) -> Town:
	for tw: Town in towns:
		if tw.live and tw.by_key.has(key):
			return tw
	return null


func agent(key: String) -> Agent:
	var _qt := ValleyLife.QB()
	var _qr: Agent = agent_q97(key)
	ValleyLife.QE("settlement_crowd.agent", _qt)
	return _qr


func agent_q97(key: String) -> Agent:
	var tw := town_of(key)
	return tw.by_key[key] as Agent if tw != null else null


## Residents drawn now (the ones a player can walk up to).
func drawn_agents() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = drawn_agents_q97()
	ValleyLife.QE("settlement_crowd.drawn_agents", _qt)
	return _qr


func drawn_agents_q97() -> Array:
	var out: Array = []
	for a: Agent in _drawn:
		if a.drawn:
			out.append(a)
	return out


func live_towns() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = live_towns_q97()
	ValleyLife.QE("settlement_crowd.live_towns", _qt)
	return _qr


func live_towns_q97() -> Array:
	return towns.filter(func(tw: Town) -> bool: return tw.live)


## Talk-face: hold a resident still where they stand (their schedule waits); release lets them walk back to it.
func hold(key: String, on: bool) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = hold_q97(key, on)
	ValleyLife.QE("settlement_crowd.hold", _qt)
	return _qr


func hold_q97(key: String, on: bool) -> bool:
	var a := agent(key)
	if a == null:
		return false
	if on:
		a.held = true
		a.speed_now = 0.0
		a.vel = Vector2.ZERO
		a.aside.v = Vector2.ZERO
		if a.walk != null:
			a.walk.v = 0.0                 # off again from a stand when it is over
	elif a.held:
		a.held = false
		a.talk_look = NAN
	return true


## Every live resident's state at clock minute `minute` (pure: the tests compare two crowds and two hours with it).
func roster_at(minute: float) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = roster_at_q97(minute)
	ValleyLife.QE("settlement_crowd.roster_at", _qt)
	return _qr


func roster_at_q97(minute: float) -> Array:
	var out: Array = []
	var keep := _route_budget
	_route_budget = 1 << 20
	for tw: Town in towns:
		if not tw.live:
			continue
		for a: Agent in tw.agents:
			_eval(a, minute, false)
			a.synced = false
			out.append({"key": a.key, "name": a.name, "settlement": String(tw.rec["id"]), "phase": String(a.phase),
				"kind": a.place_kind, "entry": a.entry, "pos": a.pos2, "spot": a.spots[a.entry]["pt"]})
	_route_budget = keep
	return out


func drawn_mesh_count() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = drawn_mesh_count_q97()
	ValleyLife.QE("settlement_crowd.drawn_mesh_count", _qt)
	return _qr


func drawn_mesh_count_q97() -> int:
	var n := 0
	for a: Agent in _drawn:
		if a.rig != null and a.rig.visible:
			n += 1
	return n

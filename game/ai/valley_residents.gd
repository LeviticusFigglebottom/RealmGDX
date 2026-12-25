class_name ValleyResidents
extends Node3D
## Belorgard's people living their day (AI spec 2): each named resident is where ResidentScheduleTable says they are,
## walks there over the ground (TownNav), takes a seat or a work anchor (BelorgardPlaces) and runs a pose loop that
## shows what they are doing (ResidentPoses). Sleeping and indoor residents are simulated but not drawn (tier C).
##
## Draw cost (AI spec 6, BASELINE.md section 5): a drawn person is one CrowdRig mesh. Only the nearest
## SHADOW_CASTERS people cast a shadow; the farther off, the seldomer the limbs are posed (pose_step); the body
## itself moves every frame; nobody past TIER_B_M is drawn.
## Everybody walks with PathWalk (metres, eased, corners rounded) and gives others room with StepAside; `vel` is how the
## body really moved, and the legs play exactly that (lane prod-motion).

const TIER_A := 0
const TIER_B := 1
const TIER_C := 2
const TIER_A_M := 40.0
const TIER_B_M := 120.0
const TIER_HYST_M := 5.0
const TIER_A_CAP := 12
const TIER_B_CAP := 24
const SHADOW_CASTERS := 5
const MAX_LIT_LANTERNS := 2
const HEAD_LOOK_M := 6.0
## P1 perf: a drawn resident nearer than this to every local eye (player or camera), or held (talk, fire crew), is
## posed every frame; beyond it at pose_step's rate, staggered. The body itself still moves every frame; only the
## limbs' pose waits.
const POSE_FULL_M := 20.0
const POSE_THIRD_M := 30.0
## Measuring tools switch the distance stagger off to compare (route_perf exp=2). Always true in play.
static var pose_stagger := true
const HEAD_YAW_MAX := deg_to_rad(70.0)
const HEAD_SLEW := 4.0
const WALK_SPEED := {"child": 1.25, "youth": 1.52, "adult": 1.44, "elder": 1.18}

const PH_INDOORS := &"indoors"
const PH_WALK := &"walk"
const PH_AT := &"at"
const PH_AWAY := &"away"


class Agent extends RefCounted:
	var person: Dictionary
	var key := ""
	var speaker := ""
	var eid := 0
	var age := "adult"
	var pos := Vector3.ZERO
	var yaw := 0.0
	var zone := ""
	var activity := ""
	var act: Dictionary = {}
	var phase: StringName = &"indoors"
	var final_phase: StringName = &"at"
	var path := PackedVector2Array()
	var path_i := 0
	var target := Vector2.ZERO
	var target_yaw := 0.0
	var face_yaw_set := false
	var seat_id := ""
	var seated := false
	var pose_kind: StringName = &""
	var prop: StringName = &""
	var prop_l: StringName = &""
	var held_r: StringName = &""
	var held_l: StringName = &""
	var slot_key := ""            # the anchor slot this agent holds
	var cycle_main := true        # at the main anchor (false: at the cycle / alt anchor)
	var dwell_t := 0.0
	var loop_i := 0
	var loop_wait := 0.0
	var row := []
	var row_end := 1
	var t := 0.0
	var speed_now := 0.0
	var tier := 2
	var drawn := false
	var rig: CrowdRig = null
	var anim: RigAnimator = null
	var look: NpcLook = null
	var lantern_light: OmniLight3D = null
	var head_yaw := 0.0
	var talk_look := NAN           # the way they look while someone talks with them (a yaw; NAN: not talking)
	var look_hold := 0.0
	var look_cool := 0.0
	var pose_accum := 0.0
	var pose_every := 1           # P1 perf: 1 = posed every frame, 2 or 3 = seldomer (tick, pose_step)
	var pose_wait := 0.0          # seconds between poses now
	var walk: PathWalk = null     # the walk being walked (kept through a hold)
	var base := Vector2.ZERO      # their own place, without the room they give others
	var aside := StepAside.new()
	var vel := Vector2.ZERO       # how the body moved in the last frame, m/s
	var put := Vector3.ZERO       # `pos` as this class last wrote it (somebody else moved them when it differs)
	var glide_to := Vector3.INF   # held: where the holder walks them (glide), at glide_v
	var glide_v := 0.0
	var glide_yaw := NAN
	var short_v := -1              # lane DG: HandBars.version at which there was no way to their place
	var shut_v := -1               # ... at which it was last asked whether they are walled in,
	var shut_in := false           # ... and they were: they call out, and stay where they are
	var call_t := 99.0
	var mood_now := -1000
	var near_last := false
	var bark_t := 0.0
	var draws := 0
	var hidden_as_duelist := false
	## Called away from their day (a court, the watch, an errand by night), held in external_hold: no plan, no passing word.
	var summoned := false


var clock: ValleyClock = null
var places: BelorgardPlaces = null
var nav: TownNav = null
var table: ResidentScheduleTable = null
var gate: AmbientBarkGate = null
## The town's own talk (cloud P): Callable(resident key: String, max_chars: int) -> String, a line about the town's
## troubles (or its quiet) that this resident would say now, "" to fall back to the gate's activity lines. The valley
## sets it to ValleyDeeds.town_bark; unset, nothing changes.
var town_line_fn: Callable = Callable()
var town_said_fn: Callable = Callable()      # (line): a line of town_line_fn was heard, not only offered
var world: Object = null
var world_seed := 1
var visuals := true
var culture: StringName = &"hearthfolk"
## Set by the director when a combat encounter stands Ser Aldric on his post: the resident is then not drawn there.
var duelist_proxy := false
## Walking pace factor: people out in a besieged town hurry (lane N item 26; the town's reasons, read with the plan).
var hurry := 1.0
const SIEGE_HURRY := 1.6
## Cloud WE (WeWeatherLife): hard weather hurries whoever is still out, a watchman stands longer at each post (fewer
## steps), and a gloom by day has the watch carry its lanterns.
const FOUL_HURRY := 1.25
const FOUL_POST_K := 3.0
const EAVES_M := 0.75              # under the eaves: this far out from the door
var gloomy := false
## WeWeatherLife.sign_line: Callable(resident key, max_chars) -> String, a remark on the weather that is coming.
var sky_line_fn: Callable = Callable()

var agents: Array[Agent] = []
var by_key: Dictionary = {}
var counts := {"drawn": 0, "tier_a": 0, "tier_b": 0, "tier_c": 0, "shadow": 0, "lanterns": 0, "indoors": 0, "walking": 0, "seated": 0}

var _style: RigStyle = null
var _rigs: CrowdRigFactory = null
var _own_rigs := false              # no director handed a factory: this one is ours (its frame budget too)
var _mat: Material = null
var _glow: Material = null
var _rig_root: Node3D = null
var _furniture: MeshInstance3D = null
var _slots: Dictionary = {}       # "zone:anchor:idx" -> agent key
var _tier_t := 0.0
## Cloud WE: who is sick today (key -> the day they are well; ValleySickness fills it, `table.sick` is the same one).
var sick: Dictionary = {}
var _last_minute := -1
var _plan_t := 0.0
var _torn_down := false
## Seats a player is sitting on: "player:<slot>" holds the seat in BelorgardPlaces like anybody else (spec 2.6).
## key -> -100 .. 100, how a resident feels (AiDirector: the valley's PersonStore); invalid: nobody's mood is known.
var mood_of := Callable()
var _moves: Array = []                # the players as StepAside movers [{p, v, player}]
var _eye_was: Array[Vector2] = []
var _eye_v: Array[Vector2] = []
var player_seats: Dictionary = {}     # slot -> seat id
var reseats := 0                      # residents sent to another seat because a player took theirs
## Residents whose body something else is walking for now (eid -> true): the valley's bucket response
## (scenes/valley/valley_fire_crew.gd). Their schedule waits; the holder writes pos / yaw / speed_now.
var external_hold: Dictionary = {}
## What this tick did (AiDirector's frame notes): rig builds, schedule re-plans, path queries, settles, and their usec.
var _fs := {}


func setup(p_world: Object, p_clock: ValleyClock, p_places: BelorgardPlaces, p_nav: TownNav, p_table: ResidentScheduleTable,
		p_gate: AmbientBarkGate, opts: Dictionary = {}) -> void:
	var _qt := ValleyLife.QB()
	setup_q31(p_world, p_clock, p_places, p_nav, p_table, p_gate, opts)
	ValleyLife.QE("valley_residents.setup", _qt)


func setup_q31(p_world: Object, p_clock: ValleyClock, p_places: BelorgardPlaces, p_nav: TownNav, p_table: ResidentScheduleTable,
		p_gate: AmbientBarkGate, opts: Dictionary = {}) -> void:
	world = p_world if (p_world != null and is_instance_valid(p_world)) else null
	clock = p_clock
	places = p_places
	nav = p_nav
	table = p_table
	gate = p_gate
	world_seed = int(opts.get("world_seed", table.world_seed))
	visuals = bool(opts.get("visuals", true))
	culture = StringName(String(opts.get("culture", "hearthfolk")))
	_mat = opts.get("npc_mat", null) as Material
	_glow = opts.get("npc_glow", null) as Material
	_rigs = opts.get("rigs", null) as CrowdRigFactory
	if _rigs == null and visuals:
		_rigs = CrowdRigFactory.new(false, culture)
		_own_rigs = true
	_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	_rig_root = Node3D.new()
	_rig_root.name = "Residents"
	add_child(_rig_root)
	if visuals:
		_build_furniture()
	for p: Dictionary in table.people:
		var a := Agent.new()
		a.person = p
		a.key = String(p["key"])
		a.speaker = String(p["speaker"])
		a.eid = AiData.key_id(a.key)
		a.age = String((p.get("look", {}) as Dictionary).get("age_band", "adult"))
		agents.append(a)
		by_key[a.key] = a
	settle()
	if visuals:
		# Everybody's figure is described on the worker from the start, nearest first; each is built on the main
		# thread when it is first wanted on screen.
		var order := agents.duplicate()
		var pts := _player_points()
		if not pts.is_empty():
			var p0 := pts[0] as Vector3
			order.sort_custom(func(x: Agent, y: Agent) -> bool: return x.pos.distance_squared_to(p0) < y.pos.distance_squared_to(p0))
		for a: Agent in order:
			_rigs.request(_rig_id(a), _look_person(a), _look_ctx(a))


## Somebody else holds a post now, or its keeper has grown old (TownLives.dress has changed the table's row): the name
## they are called by, their age and a body of their own.
func recast(a: Agent) -> void:
	var _qt := ValleyLife.QB()
	recast_q31(a)
	ValleyLife.QE("valley_residents.recast", _qt)


func recast_q31(a: Agent) -> void:
	a.speaker = String(a.person["speaker"])
	a.age = String((a.person.get("look", {}) as Dictionary).get("age_band", "adult"))
	if a.rig != null:
		_rig_root.remove_child(a.rig)
		a.rig.queue_free()
	a.rig = null
	a.anim = null
	a.look = null
	a.lantern_light = null
	a.held_r = &""
	a.held_l = &""
	a.mood_now = -1000
	a.drawn = false


func teardown() -> void:
	var _qt := ValleyLife.QB()
	teardown_q31()
	ValleyLife.QE("valley_residents.teardown", _qt)


func teardown_q31() -> void:
	if _torn_down:
		return
	_torn_down = true
	for a: Agent in agents:
		a.rig = null
		a.anim = null
		a.look = null
		a.lantern_light = null
	agents.clear()
	by_key.clear()
	_slots.clear()
	for c in get_children():
		remove_child(c)
		c.free()
	if _own_rigs and _rigs != null:
		_rigs.close()
	_rigs = null
	_rig_root = null
	_furniture = null
	world = null
	_mat = null
	_glow = null
	_style = null


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q31()
	ValleyLife.QE("valley_residents._exit_tree", _qt)


func _exit_tree_q31() -> void:
	teardown()


## True when the world's craft furnishes `zone` (belorgard_places.json `"furniture": "world"`, e.g. the Flagon's
## inn_bar and inn_tables inside the walkable hall): no AI seats, tables, serving board or casks there.
func _world_furnished(zone: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _world_furnished_q31(zone)
	ValleyLife.QE("valley_residents._world_furnished", _qt)
	return _qr


func _world_furnished_q31(zone: String) -> bool:
	return places != null and places.zones.has(zone) and String((places.zones[zone] as Dictionary).get("furniture", "")) == "world"


func _build_furniture() -> void:
	var _qt := ValleyLife.QB()
	_build_furniture_q31()
	ValleyLife.QE("valley_residents._build_furniture", _qt)


func _build_furniture_q31() -> void:
	var seat_list: Array = []
	for sid: String in places.seats.keys():
		var s: Dictionary = places.seats[sid]
		if _world_furnished(String(s.get("zone", ""))):
			continue
		seat_list.append({"pos": places.ground(s["pos"] as Vector2), "yaw": float(s["yaw"]), "kind": String(s["kind"])})
	var table_list: Array = []
	for zk: String in places.zones.keys():
		if _world_furnished(zk):
			continue        # the world's hall has the benches, tables, bar and kegs (and the serving board's place)
		for t_v: Variant in ((places.zones[zk] as Dictionary).get("tables", []) as Array):
			var t := t_v as Dictionary
			table_list.append({"pos": places.ground(t["pos"] as Vector2), "yaw": float(t["yaw"]), "size": t["size"]})
		if zk == "inn_bar":
			# Marta's serving board by the door (the valley tavern has no bar to stand behind).
			var bar := places.anchor("inn_bar", "bar")
			var yaw := float((places.zones[zk] as Dictionary)["yaw"])
			var back := BelorgardPlaces._to_world(Vector2.ZERO, yaw, Vector2(0.0, -0.75))
			table_list.append({"pos": places.ground(bar + back), "yaw": yaw, "size": Vector2(1.5, 0.5)})
	var placements := AiProps.furniture_placements(seat_list, table_list, _goods_list())
	var mesh := AiVoxelModels.merged(placements)
	if mesh == null:
		return
	add_child(AiProps.build_colliders(placements, "SeatsAndTablesColliders"))
	_furniture = MeshInstance3D.new()
	_furniture.name = "SeatsAndTables"
	_furniture.mesh = mesh
	_furniture.material_override = AiProps.material()
	add_child(_furniture)


## Standing goods where people work: casks by Marta's serving board, crates and a barrel at the granary bay. Each is
## set to one side of the worker and is in the same merged mesh as the seats, so they cost no draw call.
func _goods_list() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _goods_list_q31()
	ValleyLife.QE("valley_residents._goods_list", _qt)
	return _qr


func _goods_list_q31() -> Array:
	var out: Array = []
	# The market stalls are World's (voxel_craft.gd _stall): each carries its own crates, sacks and barrel at the
	# ends, so nothing is added beside the keepers behind the counter.
	if places.zones.has("inn_bar"):
		var bar := places.anchor("inn_bar", "bar")
		var yaw_b := float((places.zones["inn_bar"] as Dictionary)["yaw"])
		for k: Array in [["barrel", Vector2(1.5, -0.9), 0.0], ["barrel", Vector2(2.15, -0.75), 0.9], ["crate", Vector2(-1.5, -0.85), 0.25]]:
			if _world_furnished("inn_bar"):
				break       # the hall's own kegs stand there
			out.append({"model": String(k[0]), "pos": places.ground(bar + BelorgardPlaces._to_world(Vector2.ZERO, yaw_b, k[1] as Vector2)), "yaw": yaw_b + float(k[2])})
	if places.zones.has("granary") and places.has_anchor("granary", "tally"):
		var tally := places.anchor("granary", "tally")
		for k: Array in [["crate", Vector2(1.3, 0.2), 0.3], ["crate", Vector2(1.5, 0.95), -0.2], ["barrel", Vector2(-1.3, 0.4), 0.0], ["basket_goods", Vector2(-1.1, 1.3), 0.6]]:
			out.append({"model": String(k[0]), "pos": places.ground(tally + (k[1] as Vector2)), "yaw": float(k[2])})
	return out


# ------------------------------------------------------------------ schedule -> plan

## Puts everybody where the schedule has them NOW (new journey, a pinned or jumped clock). No walking.
func settle() -> void:
	var _qt := ValleyLife.QB()
	settle_q31()
	ValleyLife.QE("valley_residents.settle", _qt)


func settle_q31() -> void:
	_slots.clear()
	for a: Agent in agents:
		if a.summoned:
			continue
		places.release_seat(a.key)
		a.seat_id = ""
		a.zone = ""
		a.activity = ""
	var minute := clock.minute_of_day()
	var market := clock.is_market_day()
	for a: Agent in agents:
		if a.summoned:
			continue
		var plan := table.at_person(a.person, minute, market)
		_begin(a, plan, true)
	_plan_at = -1
	_last_minute = minute
	_assign_tiers(_player_points())


func _slot_claim(a: Agent, zone: String, anchor: String, count: int, start_at: int = -1) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_claim_q31(a, zone, anchor, count, start_at)
	ValleyLife.QE("valley_residents._slot_claim", _qt)
	return _qr


func _slot_claim_q31(a: Agent, zone: String, anchor: String, count: int, start_at: int = -1) -> int:
	var old := a.slot_key
	_slot_release(a)
	if count <= 0:
		return 0
	var start := posmod(a.eid if start_at < 0 else start_at, count)
	for k in count:
		var idx := (start + k) % count
		var sk := "%s:%s:%d" % [zone, anchor, idx]
		if not _slots.has(sk) and (sk != old or count == 1 or start_at < 0):
			_slots[sk] = a.key
			a.slot_key = sk
			return idx
	return start


func _slot_release(a: Agent) -> void:
	var _qt := ValleyLife.QB()
	_slot_release_q31(a)
	ValleyLife.QE("valley_residents._slot_release", _qt)


func _slot_release_q31(a: Agent) -> void:
	if a.slot_key != "" and String(_slots.get(a.slot_key, "")) == a.key:
		_slots.erase(a.slot_key)
	a.slot_key = ""


func _begin(a: Agent, plan: Dictionary, snap: bool) -> void:
	var _qt := ValleyLife.QB()
	_begin_q31(a, plan, snap)
	ValleyLife.QE("valley_residents._begin", _qt)


func _begin_q31(a: Agent, plan: Dictionary, snap: bool) -> void:
	var zone := String(plan.get("zone", "homes"))
	var activity := String(plan.get("activity", "asleep"))
	var was_indoors := a.phase == PH_INDOORS or a.phase == PH_AWAY
	a.zone = zone
	a.activity = activity
	a.act = places.activities.get(activity, {}) as Dictionary
	a.cycle_main = true
	a.dwell_t = 0.0
	a.seated = false
	a.face_yaw_set = false
	a.row = []
	a.pose_kind = StringName(String(a.act.get("pose", "")))
	a.prop = StringName(String(a.act.get("prop", "")))
	if a.prop == &"hoe" and (a.eid & 1) == 1:
		# Every second hand in the rows mows instead of hoeing.
		a.prop = &"scythe"
		a.pose_kind = &"mow"
	a.prop_l = &""
	a.final_phase = PH_AT
	_slot_release(a)
	places.release_seat(a.key)
	a.seat_id = ""
	var home := places.home(String(a.person.get("home", "")))
	var here := Vector2(a.pos.x, a.pos.z)
	if was_indoors or (a.pos == Vector3.ZERO and not snap):
		here = home["door"] as Vector2
		a.pos = places.ground(here)
		var out := home["out"] as Vector2
		a.yaw = atan2(out.x, out.y)
	var target := here
	if bool(a.act.get("indoors", false)):
		target = home["door"] as Vector2
		a.final_phase = PH_INDOORS
	elif bool(a.act.get("away", false)):
		target = places.anchor("crossroads", "caravan_check")
		a.final_phase = PH_AWAY
	elif bool(a.act.get("patrol", false)):
		var posts := places.loop_posts(String(plan.get("loop", a.person.get("patrol_loop", "A"))))
		if posts.is_empty():
			posts = PackedVector2Array([places.zone_origin("crossroads")])
		var best := 0
		var best_d := INF
		for i in posts.size():
			var d := posts[i].distance_to(here)
			if d < best_d:
				best_d = d
				best = i
		if snap:
			best = posmod(a.eid + clock.minute_of_day() / 3, posts.size())
		a.loop_i = best
		a.loop_wait = 0.0
		target = posts[best]
	elif a.act.has("rows"):
		var n := places.anchor_count(zone, String(a.act["rows"]))
		a.row = places.anchor_pair(zone, String(a.act["rows"]), _slot_claim(a, zone, String(a.act["rows"]), n))
		a.row_end = 1
		target = (a.row[0] as Vector2) if a.row.size() == 2 else places.zone_origin(zone)
		if snap and a.row.size() == 2:
			var f := RealmRng.draw_f01(world_seed, a.eid, RealmRng.STREAM_PPL_SCHEDULE, clock.minute_of_day(), 3)
			target = (a.row[0] as Vector2).lerp(a.row[1] as Vector2, f)
	elif bool(a.act.get("seat_zone", false)) or String(a.act.get("anchor", "")) == "home_seat":
		var seat_zone := zone
		if String(a.act.get("anchor", "")) == "home_seat":
			seat_zone = "homes:" + String(a.person.get("home", ""))
		var seat := places.claim_seat(seat_zone, a.key, here if not snap else Vector2.INF)
		if not seat.is_empty():
			a.seat_id = String(seat["id"])
			target = seat["pos"] as Vector2
			a.target_yaw = float(seat["yaw"])
			a.face_yaw_set = true
		else:
			# Every seat is taken: stand close by (spec 2.4).
			var sa := String(a.act.get("stand_anchor", "stand"))
			var cnt := maxi(1, places.anchor_count(zone, sa))
			target = places.anchor(zone, sa, _slot_claim(a, zone, sa, cnt))
			a.pose_kind = StringName(String(a.act.get("stand_pose", "idle_look")))
	elif String(a.act.get("anchor", "")) == "ruin":
		# town_acts: the crowd at a burned home (plan "lot"), in rows before its door, facing it.
		var ruin := places.home(String(plan.get("lot", a.person.get("home", ""))))
		var rdoor := ruin["door"] as Vector2
		var ri := _slot_claim(a, "ruin", "ruin", 12)
		target = rdoor + (ruin["out"] as Vector2) * (2.2 + 1.2 * float(ri >> 2)) + (ruin["side"] as Vector2) * (-2.7 + 1.8 * float(ri & 3))
		a.target_yaw = atan2(rdoor.x - target.x, rdoor.y - target.y)
		a.face_yaw_set = true
	elif String(a.act.get("anchor", "")) == "graveside":
		# TownLives: the bereaved in a half ring round the foot of the grave (plan "grave"), facing the stone.
		var stone := places.anchor(zone, "grave", int(plan.get("grave", 0)))
		var gi := _slot_claim(a, zone, "graveside", 8)
		var turn := deg_to_rad(-78.0 + 22.0 * float(gi))
		target = stone + Vector2(sin(turn) * 1.9, 0.7 + cos(turn) * 2.0)
		a.target_yaw = atan2(stone.x - target.x, stone.y - target.y)
		a.face_yaw_set = true
	elif String(a.act.get("anchor", "")) == "home_door":
		var side := home["side"] as Vector2
		var out2 := home["out"] as Vector2
		var k := int(a.person.get("index", 0))
		target = (home["door"] as Vector2) + out2 * (1.6 + 0.9 * float(k)) + side * (-1.4 + 2.2 * float(k))
		if bool(a.act.get("eaves", false)):          # cloud WE: close under the house wall, out of the wet
			target = (home["door"] as Vector2) + out2 * EAVES_M + side * float([1.3, -1.3, 2.1, -2.1][_slot_claim(a, "eaves:" + String(a.person.get("home", "")), "eaves", 4, 0)])
		a.target_yaw = atan2(out2.x, out2.y)
		a.face_yaw_set = true
	else:
		var an := String(a.act.get("anchor", "stand"))
		var cnt2 := maxi(1, places.anchor_count(zone, an))
		var idx := _slot_claim(a, zone, an, cnt2)
		target = places.anchor(zone, an, idx)
		if a.act.has("face") and places.has_anchor(zone, String(a.act["face"])):
			var fp := places.anchor(zone, String(a.act["face"]), idx)
			if fp.distance_to(target) > 0.05:
				a.target_yaw = atan2(fp.x - target.x, fp.y - target.y)
				a.face_yaw_set = true
		if a.slot_key == "" and cnt2 > 1:
			# Every spot is taken (four stall keepers, three stalls): work beside the one claimed, not inside them.
			var fw := Vector2(sin(a.target_yaw), cos(a.target_yaw)) if a.face_yaw_set else Vector2(0.0, 1.0)
			target += Vector2(fw.y, -fw.x) * 0.9
	a.target = target
	if snap:
		a.pos = places.ground(target)
		a.path = PackedVector2Array()
		a.path_i = 0
		a.phase = a.final_phase
		if a.face_yaw_set:
			a.yaw = a.target_yaw
		a.seated = a.seat_id != "" and a.phase == PH_AT
		a.t = RealmRng.draw_float_range(world_seed, a.eid, RealmRng.STREAM_PPL_SCHEDULE, 7, 0, 0.0, 9.0)
		a.dwell_t = _dwell(a)
		a.speed_now = 0.0
	else:
		_route(a, target)


func _route(a: Agent, target: Vector2) -> void:
	var _qt := ValleyLife.QB()
	_route_q31(a, target)
	ValleyLife.QE("valley_residents._route", _qt)


func _route_q31(a: Agent, target: Vector2) -> void:
	a.target = target
	var from := Vector2(a.pos.x, a.pos.z)
	var tp := Time.get_ticks_usec()
	a.path = nav.plain_path(from, target) if nav != null else PackedVector2Array([target])
	if not _fs.is_empty():
		_fs["path"] = int(_fs["path"]) + 1
		_fs["path_us"] = int(_fs["path_us"]) + Time.get_ticks_usec() - tp
	a.path_i = 0
	a.phase = PH_WALK
	a.seated = false
	if a.walk == null:
		a.walk = PathWalk.new()
	a.walk.start(a.path, from)
	a.base = from
	a.aside.at = Vector2.ZERO        # the way was planned from where they stand now, given room and all


func _dwell(a: Agent) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _dwell_q31(a)
	ValleyLife.QE("valley_residents._dwell", _qt)
	return _qr


func _dwell_q31(a: Agent) -> float:
	var d: Variant = a.act.get("dwell_s", [])
	if d is Array and (d as Array).size() == 2:
		return RealmRng.draw_float_range(world_seed, a.eid, RealmRng.STREAM_PPL_SCHEDULE, clock.minute_of_day(), int(a.t * 10.0) & 0xFFFF,
			float(d[0]), float(d[1]))
	return 12.0


# ------------------------------------------------------------------ a player takes a seat

## `sitters`: [{slot: int, pos: Vector3}] for every player who is sitting down now. A player within reach of a seat
## holds it: the resident who had it (seated, or on the way) takes another free seat in the same zone, or stands by
## when there is none. The seat is free again when the player gets up.
func set_player_sitters(sitters: Array) -> void:
	var _qt := ValleyLife.QB()
	set_player_sitters_q31(sitters)
	ValleyLife.QE("valley_residents.set_player_sitters", _qt)


func set_player_sitters_q31(sitters: Array) -> void:
	var now: Dictionary = {}
	for s_v: Variant in sitters:
		var s := s_v as Dictionary
		var p: Vector3 = s["pos"]
		var p2 := Vector2(p.x, p.z)
		var best := ""
		var best_d := 0.8
		for sid: String in places.seats.keys():
			var d := ((places.seats[sid] as Dictionary)["pos"] as Vector2).distance_to(p2)
			if d < best_d:
				best_d = d
				best = sid
		if best != "":
			now[int(s["slot"])] = best
	for slot: Variant in player_seats.keys():
		if String(now.get(slot, "")) != String(player_seats[slot]):
			places.release_seat("player:%d" % int(slot))
	for slot: Variant in now.keys():
		var sid := String(now[slot])
		if String(player_seats.get(slot, "")) == sid:
			continue
		var who := "player:%d" % int(slot)
		var seat: Dictionary = places.seats[sid]
		var holder := String(seat["holder"])
		if holder != "" and holder != who:
			var a := agent(holder)
			places.release_seat(holder)
			places.take_seat(sid, who)
			if a != null:
				_reseat(a)
		elif holder == "":
			places.take_seat(sid, who)
	player_seats = now


## Sends a resident whose seat was taken to the nearest free one in the zone, or to stand by.
func _reseat(a: Agent) -> void:
	var _qt := ValleyLife.QB()
	_reseat_q31(a)
	ValleyLife.QE("valley_residents._reseat", _qt)


func _reseat_q31(a: Agent) -> void:
	reseats += 1
	a.seat_id = ""
	a.seated = false
	var here := Vector2(a.pos.x, a.pos.z)
	var seat_zone := a.zone
	if String(a.act.get("anchor", "")) == "home_seat":
		seat_zone = "homes:" + String(a.person.get("home", ""))
	var seat := places.claim_seat(seat_zone, a.key, here)
	a.face_yaw_set = false
	if not seat.is_empty():
		a.seat_id = String(seat["id"])
		a.target_yaw = float(seat["yaw"])
		a.face_yaw_set = true
		a.pose_kind = StringName(String(a.act.get("pose", "")))
		_route(a, seat["pos"] as Vector2)
		return
	var sa := String(a.act.get("stand_anchor", "stand"))
	var cnt := maxi(1, places.anchor_count(a.zone, sa))
	var target := places.anchor(a.zone, sa, _slot_claim(a, a.zone, sa, cnt)) if places.has_anchor(a.zone, sa) else here + Vector2(1.2, 0.6)
	a.pose_kind = StringName(String(a.act.get("stand_pose", "idle_look")))
	_route(a, target)


# ------------------------------------------------------------------ tick

func _player_points() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _player_points_q31()
	ValleyLife.QE("valley_residents._player_points", _qt)
	return _qr


func _player_points_q31() -> Array:
	var out: Array = []
	if world != null:
		var ps: Variant = world.get(&"players")
		if ps is Array:
			for p_v: Variant in (ps as Array):
				if p_v is Node3D and is_instance_valid(p_v) and (p_v as Node3D).is_inside_tree():
					out.append((p_v as Node3D).global_position)
	return out


## When a trade shuts or a watch changes many set out in one minute, each with a way to be found: together they were a frame of a
## quarter second. They go in the order they always did, one a frame, or as many as it takes that all are off within SET_OUT_S.
const SET_OUT_S := 0.8
var _plan_at := -1                       # who is looked at next in the round under way, -1 when none is


func _plan_round(minute: int, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_plan_round_q31(minute, dt)
	ValleyLife.QE("valley_residents._plan_round", _qt)


func _plan_round_q31(minute: int, dt: float) -> void:
	var most := maxi(1, ceili(agents.size() * dt / SET_OUT_S))
	var market := clock.is_market_day()
	var gone := 0
	while _plan_at < agents.size():
		var a: Agent = agents[_plan_at]
		if a.summoned:
			_plan_at += 1
			continue
		var plan := table.at_person(a.person, minute, market)
		if String(plan.get("zone", "")) != a.zone or String(plan.get("activity", "")) != a.activity:
			if gone >= most:
				return
			gone += 1
			_fs["begin"] = int(_fs.get("begin", 0)) + 1
			_begin(a, plan, false)
		_plan_at += 1
	_plan_at = -1


## `players`: Array of Vector3 (every player slot's position). Empty: read them from the world.
func tick(dt: float, players: Array = []) -> void:
	var _qt := ValleyLife.QB()
	tick_q31(dt, players)
	ValleyLife.QE("valley_residents.tick", _qt)


func tick_q31(dt: float, players: Array = []) -> void:
	if _torn_down or clock == null:
		return
	if _own_rigs:
		_rigs.begin_frame()
	_fs = {"build": 0, "build_us": 0, "begin": 0, "path": 0, "path_us": 0, "settle_us": 0, "pose": 0, "pose_us": 0, "props": 0}
	var pts: Array = players if not players.is_empty() else _player_points()
	if clock.consume_jump():
		var ts := Time.get_ticks_usec()
		settle()
		_fs["settle_us"] = Time.get_ticks_usec() - ts
	var minute := clock.minute_of_day()
	_plan_t += dt
	if minute != _last_minute or _plan_t >= 1.0:
		_plan_t = 0.0
		_last_minute = minute
		hurry = SIEGE_HURRY if "siege" in table.current_town_reasons() else (FOUL_HURRY if table.sky_hard() else 1.0)
		if _plan_at < 0:
			_plan_at = 0                         # a round still under way goes on, by the minute that is now
	if _plan_at >= 0:
		_plan_round(minute, dt)
	_tier_t += dt
	if _tier_t >= 0.5:
		_tier_t = 0.0
		_assign_tiers(pts)
	var night := clock.is_night() or gloomy
	var eyes := _eye_points(pts)
	_see_players(dt, pts)
	for a: Agent in agents:
		_tick_agent(a, dt)
		if not visuals:
			continue
		var want_draw := a.tier != TIER_C and (a.phase == PH_WALK or a.phase == PH_AT) and not a.hidden_as_duelist
		if want_draw and a.rig == null:
			var tb := Time.get_ticks_usec()
			_build_rig(a)
			if a.rig != null:
				_fs["build"] = int(_fs["build"]) + 1
				_fs["build_us"] = int(_fs["build_us"]) + Time.get_ticks_usec() - tb
		if a.rig != null:
			if want_draw or a.rig.visible:
				a.rig.come_or_go(want_draw, dt)
			a.drawn = want_draw
			if want_draw:
				_pose_rate(a, eyes)
				if a.anim != null:
					a.anim.plant_on = a.pose_every == 1      # feet planted only where they are seen up close
				if a.pose_accum + dt < a.pose_wait and a.anim != null and (a.rig.overlooked or not a.anim.setting_off(a.speed_now)):
					a.pose_accum += dt              # this frame's time joins the next pose
					a.rig.position = a.pos
					a.rig.rotation.y = a.yaw
					if a.rig.overlooked:
						continue
					if a.speed_now > 0.0 and a.pose_wait < (GLIDE_LEGS_S if a.rig.glides else LEGS_BEYOND_S) and a.anim != null:
						a.anim.legs_on(a.rig, dt)
					continue
				var tq := Time.get_ticks_usec()
				_pose_agent(a, dt, pts, night)
				_fs["pose"] = int(_fs["pose"]) + 1
				_fs["pose_us"] = int(_fs["pose_us"]) + Time.get_ticks_usec() - tq
		else:
			a.drawn = false


## Every local eye: each player slot's body and every current camera (the root viewport's and each viewport's
## that a player lives in), so split screen measures from the nearest of them, never from one camera.
func _eye_points(pts: Array) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _eye_points_q31(pts)
	ValleyLife.QE("valley_residents._eye_points", _qt)
	return _qr


func _eye_points_q31(pts: Array) -> Array:
	var out: Array = pts.duplicate()
	var seen := {}
	var vps: Array = []
	var tree := get_tree() if is_inside_tree() else null
	if tree != null:
		vps.append(tree.root)
	if world != null:
		var ps: Variant = world.get(&"players")
		if ps is Array:
			for p_v: Variant in (ps as Array):
				if p_v is Node3D and is_instance_valid(p_v) and (p_v as Node3D).is_inside_tree():
					vps.append((p_v as Node3D).get_viewport())
	for vp_v: Variant in vps:
		var vp := vp_v as Viewport
		if vp == null or seen.has(vp.get_instance_id()):
			continue
		seen[vp.get_instance_id()] = true
		var cam := vp.get_camera_3d()
		if cam != null and cam.is_inside_tree():
			out.append(cam.global_position)
	return out


## How often a drawn resident's limbs are posed: every frame when held (talk, fire crew) or near, else by distance.
func _pose_rate(a: Agent, eyes: Array) -> void:
	var _qt := ValleyLife.QB()
	_pose_rate_q31(a, eyes)
	ValleyLife.QE("valley_residents._pose_rate", _qt)


func _pose_rate_q31(a: Agent, eyes: Array) -> void:
	a.pose_every = 1
	a.pose_wait = 0.0
	if not pose_stagger or external_hold.has(a.eid) or eyes.is_empty():
		return
	var d := INF
	for p_v: Variant in eyes:
		var p := p_v as Vector3
		d = minf(d, Vector2(a.pos.x - p.x, a.pos.z - p.z).length())
	a.pose_wait = pose_step_gliding(d, a.speed_now > 0.0) if a.rig.glides else pose_step(d, a.speed_now > 0.0)
	if a.rig.overlooked:
		a.pose_wait = OVERLOOKED_S
	a.pose_every = 1 if a.pose_wait <= 0.0 or d <= POSE_FULL_M else (2 if d <= POSE_THIRD_M else 3)


const FAR_POSE_S := 0.08           # a walker past 60 m is posed this often
const LEGS_BEYOND_S := 0.09         # somebody posed more seldom than this has no legs of their own between poses (nobody who walks)


## Seconds between two poses of somebody `dist` metres off (0: every frame). A walker's legs are seen to stutter
## sooner than a stander's arms; between poses their legs walk on alone (RigAnimator.legs_on). A little under the round figures, so 30, 20, 15 and 10 a second come out even at 60 fps.
static func pose_step(dist: float, walking: bool) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = pose_step_q31(dist, walking)
	ValleyLife.QE("valley_residents.pose_step", _qt)
	return _qr


static func pose_step_q31(dist: float, walking: bool) -> float:
	if dist <= POSE_FULL_M:
		return 0.0
	if dist <= POSE_THIRD_M:
		return 0.047
	if walking:
		return 0.064 if dist <= 60.0 else FAR_POSE_S
	return 0.064 if dist <= 45.0 else 0.097


## The same for a figure that glides from pose to pose (VoxelRig.glide): drawn on its way in every frame, so it need not
## be posed in every one but where a hand's breadth is seen. A crowd's bodies are most of what a square costs.
const GLIDE_FULL_M := 6.0
const GLIDE_LEGS_S := 0.14           # gliding walkers have their feet set down in every frame, also past sixty metres (posed every 0.13 s)
const OVERLOOKED_S := 0.4            # nobody sees them (CrowdRig): the walk's clock goes on, no more

static func pose_step_gliding(dist: float, walking: bool) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = pose_step_gliding_q31(dist, walking)
	ValleyLife.QE("valley_residents.pose_step_gliding", _qt)
	return _qr


static func pose_step_gliding_q31(dist: float, walking: bool) -> float:
	if dist <= GLIDE_FULL_M:
		return 0.0
	if dist <= POSE_THIRD_M:
		return 0.047 if walking else 0.064
	return 0.064 if walking and dist <= 60.0 else 0.13


## The players as StepAside's movers, with their pace.
func _see_players(dt: float, pts: Array) -> void:
	var _qt := ValleyLife.QB()
	_see_players_q31(dt, pts)
	ValleyLife.QE("valley_residents._see_players", _qt)


func _see_players_q31(dt: float, pts: Array) -> void:
	_moves.clear()
	for i in pts.size():
		var p := Vector2((pts[i] as Vector3).x, (pts[i] as Vector3).z)
		if i >= _eye_was.size():
			_eye_was.append(p)
			_eye_v.append(Vector2.ZERO)
		_eye_v[i] = StepAside.pace(_eye_v[i], _eye_was[i], p, dt)
		_eye_was[i] = p
		_moves.append({"p": p, "v": _eye_v[i], "player": true})


func _tick_agent(a: Agent, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_agent_q31(a, dt)
	ValleyLife.QE("valley_residents._tick_agent", _qt)


func _tick_agent_q31(a: Agent, dt: float) -> void:
	a.t += dt
	if external_hold.has(a.eid):
		_glide(a, dt)
		if a.pos != a.put:
			a.put = a.pos
			a.base = Vector2(a.pos.x, a.pos.z)
			a.aside.at = Vector2.ZERO
		a.aside.v = Vector2.ZERO
		if a.walk != null:
			a.walk.v = 0.0                    # off again from a stand when it is over
		return
	a.glide_to = Vector3.INF
	a.glide_yaw = NAN
	a.speed_now = 0.0
	a.vel = Vector2.ZERO
	a.hidden_as_duelist = false
	if a.phase == PH_INDOORS or a.phase == PH_AWAY:
		a.put = a.pos
		a.base = Vector2(a.pos.x, a.pos.z)
		return
	if a.pos != a.put:                        # set somewhere by another hand: that is where they are
		a.base = Vector2(a.pos.x, a.pos.z)
		a.aside.at = Vector2.ZERO
		a.aside.v = Vector2.ZERO
		a.put = a.pos
	var was := Vector2(a.pos.x, a.pos.z)
	_live(a, dt)
	if a.tier == TIER_A and (Engine.get_process_frames() + a.eid) % 4 == 0:
		_look_round(a)
	if a.seat_id != "" and a.phase == PH_AT:
		a.aside.want = Vector2.ZERO          # whoever sits, sits
		a.aside.shove_s = 0.0
	var off := a.aside.step(dt)
	if a.phase == PH_AT and a.seat_id == "" and HandBars.barred(a.base):
		a.base = HandBars.slide(a.base, a.base, dt)      # lane DG: a wall went up round them, or the ground was dug away
	var now := HandBars.or_else(a.base + off, a.base)
	if now != was or HandBars.about(now):
		var y := a.pos.y
		a.pos = places.ground(now)
		a.pos.y = HandBars.height(y, a.pos.y, now, dt)
	a.put = a.pos
	if dt > 0.0 and now.distance_to(was) < 1.0:
		a.vel = (now - was) / dt
		a.speed_now = a.vel.length()
		if a.speed_now < 0.03:
			a.speed_now = 0.0


## A holder (the bucket crew) walks a held resident by saying where to be and how fast; the body goes there smoothly.
func glide(a: Agent, to: Vector3, pace: float, yaw := NAN) -> void:
	var _qt := ValleyLife.QB()
	glide_q31(a, to, pace, yaw)
	ValleyLife.QE("valley_residents.glide", _qt)


func glide_q31(a: Agent, to: Vector3, pace: float, yaw := NAN) -> void:
	a.glide_to = to
	a.glide_v = pace
	a.glide_yaw = yaw


func _glide(a: Agent, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_glide_q31(a, dt)
	ValleyLife.QE("valley_residents._glide", _qt)


func _glide_q31(a: Agent, dt: float) -> void:
	if a.glide_to == Vector3.INF or dt <= 0.0:
		a.vel = Vector2.ZERO                  # the holder writes pos and speed_now itself (watch), or they stand (talk)
		return
	if not is_nan(a.glide_yaw):
		a.yaw = PathWalk.turn(a.yaw, a.glide_yaw, dt)
	var here := Vector2(a.pos.x, a.pos.z)
	var to := Vector2(a.glide_to.x, a.glide_to.z) - here
	var want := (to * 6.0).limit_length(maxf(a.glide_v, 0.6) * 1.15)
	a.vel = a.vel.move_toward(want, 8.0 * dt)
	here += a.vel * dt
	a.pos = places.ground(here) if places != null else Vector3(here.x, a.glide_to.y, here.y)
	a.speed_now = a.vel.length() if a.vel.length() > 0.05 else 0.0


## Who is near enough to be given room.
func _look_round(a: Agent) -> void:
	var _qt := ValleyLife.QB()
	_look_round_q31(a)
	ValleyLife.QE("valley_residents._look_round", _qt)


func _look_round_q31(a: Agent) -> void:
	var movers: Array = _moves.duplicate()
	for o: Agent in agents:
		if o != a and o.tier == TIER_A and o.phase != PH_INDOORS and o.phase != PH_AWAY and o.pos.distance_squared_to(a.pos) < 9.0:
			movers.append({"p": Vector2(o.pos.x, o.pos.z), "v": o.vel, "player": false})
	var walking := a.phase == PH_WALK and a.walk != null
	a.aside.think(a.base, a.walk.dir if walking else Vector2.ZERO, a.walk.v if walking else 0.0, movers)
	if walking and a.aside.want != Vector2.ZERO and nav != null and nav.box_index_at(a.base + a.aside.want, 0.3) >= 0:
		a.aside.want = Vector2.ZERO           # a wall there: walk on, the other gives way


## Their day: moves `base` (their own place) and does what the hour asks.
func _live(a: Agent, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_live_q31(a, dt)
	ValleyLife.QE("valley_residents._live", _qt)


func _live_q31(a: Agent, dt: float) -> void:
	if a.phase == PH_WALK:
		if a.walk == null or a.path_i >= a.path.size() and a.walk.done():
			_arrive(a)
			return
		var spd := float(WALK_SPEED.get(a.age, 1.44))
		if a.act.has("speed_mps") and a.final_phase == PH_AT and (a.row.is_empty() or not a.cycle_main):
			spd = float(a.act["speed_mps"])
		spd *= hurry * (ResidentPoses.ILL_PACE if sick.has(a.key) else 1.0)
		if a.walk.pos.distance_to(a.base) > 0.02:       # another hand moved them: on from here
			a.walk.start(a.path.slice(a.path_i), a.base)
			a.path = a.path.slice(a.path_i)
			a.path_i = 0
		var going := a.walk.step(dt, spd)
		a.path_i = mini(a.walk.next, a.path.size())
		a.base = a.walk.pos
		if a.walk.dir != Vector2.ZERO:
			a.yaw = PathWalk.turn(a.yaw, atan2(a.walk.dir.x, a.walk.dir.y), dt)
		if not going:
			_arrive(a)
		return
	# PH_AT: the activity itself.
	if a.face_yaw_set:
		a.yaw = PathWalk.turn(a.yaw, a.target_yaw, dt, 4.0)
	if bool(a.act.get("duelist", false)) and duelist_proxy:
		a.hidden_as_duelist = true
	if a.seat_id != "":
		a.base = a.base.move_toward((places.seats[a.seat_id] as Dictionary)["pos"] as Vector2, 0.8 * dt)      # onto the bench
	elif a.base.distance_to(a.target) > 0.6 and not bool(a.act.get("patrol", false)) and a.row.is_empty() and a.short_v != HandBars.version:
		_route(a, a.target)      # moved off their place: walk back
		return
	if bool(a.act.get("patrol", false)):
		a.loop_wait -= dt
		if a.loop_wait <= 0.0:
			var posts := places.loop_posts(String(a.person.get("patrol_loop", "A")))
			if posts.size() >= 2:
				a.loop_i = (a.loop_i + 1) % posts.size()
				_route(a, posts[a.loop_i])
		return
	if a.row.size() == 2:
		a.dwell_t -= dt
		if a.dwell_t <= 0.0:
			a.cycle_main = false
			a.row_end = 1 - a.row_end
			_route(a, a.row[a.row_end] as Vector2)
		return
	var cyc := String(a.act.get("cycle", ""))
	var alt := String(a.act.get("alt_anchor", ""))
	if cyc == "" and alt == "":
		return
	a.dwell_t -= dt
	if a.dwell_t > 0.0:
		return
	var main_an := String(a.act.get("anchor", "stand"))
	var an := main_an
	if alt != "":
		a.cycle_main = not a.cycle_main
		an = main_an if a.cycle_main else alt
	elif cyc != main_an:
		a.cycle_main = not a.cycle_main
		an = main_an if a.cycle_main else cyc
	var cnt := maxi(1, places.anchor_count(a.zone, an))
	var start := RealmRng.draw_int_range(world_seed, a.eid, RealmRng.STREAM_PPL_SCHEDULE, clock.minute_of_day(), int(a.t) & 0xFFFF, 0, cnt - 1)
	var idx := _slot_claim(a, a.zone, an, cnt, start)
	a.face_yaw_set = false
	if alt != "" and not a.cycle_main:
		a.pose_kind = StringName(String(a.act.get("alt_pose", a.act.get("pose", ""))))
		a.prop = StringName(String(a.act.get("alt_prop", "")))
	else:
		a.pose_kind = StringName(String(a.act.get("pose", "")))
		a.prop = StringName(String(a.act.get("prop", "")))
	var tp := places.anchor(a.zone, an, idx)
	if a.cycle_main and a.act.has("face") and places.has_anchor(a.zone, String(a.act["face"])):
		var fp := places.anchor(a.zone, String(a.act["face"]), idx)
		if fp.distance_to(tp) > 0.05:
			a.target_yaw = atan2(fp.x - tp.x, fp.y - tp.y)
			a.face_yaw_set = true
	_route(a, tp)


func _arrive(a: Agent) -> void:
	var _qt := ValleyLife.QB()
	_arrive_q31(a)
	ValleyLife.QE("valley_residents._arrive", _qt)


func _arrive_q31(a: Agent) -> void:
	a.short_v = HandBars.version if a.base.distance_to(a.target) > 0.6 else -1
	a.path = PackedVector2Array()
	a.path_i = 0
	a.speed_now = 0.0
	if (a.final_phase == PH_INDOORS or a.final_phase == PH_AWAY) and not (a.short_v >= 0 and HandBars.shut_in(a.base)):      # lane DG: nobody goes home through a wall
		a.phase = a.final_phase
		return
	a.phase = PH_AT
	if a.seat_id != "":
		a.seated = true
	if bool(a.act.get("patrol", false)):
		a.loop_wait = float(a.act.get("post_wait_s", 8.0)) * (FOUL_POST_K if table.sky_hard() else 1.0)
		# Turn to the road (the crossroads) while standing at a post.
		var c := places.zone_origin("crossroads")
		a.target_yaw = atan2(c.x - a.pos.x, c.y - a.pos.z)
		a.face_yaw_set = Vector2(a.pos.x, a.pos.z).distance_to(c) > 1.0
		return
	if a.row.size() == 2:
		var ep: Variant = a.act.get("end_pause_s", [4, 8])
		a.dwell_t = RealmRng.draw_float_range(world_seed, a.eid, RealmRng.STREAM_PPL_SCHEDULE, clock.minute_of_day(), int(a.t) & 0xFFFF,
			float(ep[0]), float(ep[1]))
		return
	a.dwell_t = _dwell(a) if (a.cycle_main or not a.act.has("alt_anchor")) else float(a.act.get("alt_dwell_s", 3.5))


static func _turn(from: float, to: float, max_step: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _turn_q31(from, to, max_step)
	ValleyLife.QE("valley_residents._turn", _qt)
	return _qr


static func _turn_q31(from: float, to: float, max_step: float) -> float:
	var d := wrapf(to - from, -PI, PI)
	return from + clampf(d, -max_step, max_step)


# ------------------------------------------------------------------ tiers

func _assign_tiers(pts: Array) -> void:
	var _qt := ValleyLife.QB()
	_assign_tiers_q31(pts)
	ValleyLife.QE("valley_residents._assign_tiers", _qt)


func _assign_tiers_q31(pts: Array) -> void:
	var order: Array = []
	for a: Agent in agents:
		var d := INF
		for p_v: Variant in pts:
			d = minf(d, Vector2(a.pos.x - (p_v as Vector3).x, a.pos.z - (p_v as Vector3).z).length())
		if pts.is_empty():
			d = 0.0
		order.append([d, a])
	order.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var n_a := 0
	var n_b := 0
	var n_shadow := 0
	var n_lantern := 0
	var c := {"drawn": 0, "tier_a": 0, "tier_b": 0, "tier_c": 0, "shadow": 0, "lanterns": 0, "indoors": 0, "walking": 0, "seated": 0}
	for pair: Array in order:
		var d := float(pair[0])
		var a: Agent = pair[1]
		var outdoors := a.phase == PH_WALK or a.phase == PH_AT
		var tier := TIER_C
		if outdoors:
			var a_lim := TIER_A_M + (TIER_HYST_M if a.tier == TIER_A else 0.0)
			var b_lim := TIER_B_M + (TIER_HYST_M if a.tier != TIER_C else 0.0)
			if d <= a_lim and n_a < TIER_A_CAP:
				tier = TIER_A
				n_a += 1
			elif d <= b_lim and n_b < TIER_B_CAP:
				tier = TIER_B
				n_b += 1
		a.tier = tier
		if not outdoors:
			c["indoors"] += 1
		if tier == TIER_A:
			c["tier_a"] += 1
		elif tier == TIER_B:
			c["tier_b"] += 1
		else:
			c["tier_c"] += 1
		if a.phase == PH_WALK:
			c["walking"] += 1
		if a.seated:
			c["seated"] += 1
		if a.rig != null:
			if tier == TIER_A:
				_gait(a)
			var casts := tier == TIER_A and n_shadow < SHADOW_CASTERS and not a.hidden_as_duelist
			if casts:
				n_shadow += 1
			a.rig.set_casts_shadow(casts)
			if a.lantern_light != null:
				var lit := a.held_l == &"lantern" and tier != TIER_C and n_lantern < MAX_LIT_LANTERNS
				a.lantern_light.visible = lit
				if lit:
					n_lantern += 1
		if tier != TIER_C and not a.hidden_as_duelist:
			c["drawn"] += 1
	c["shadow"] = n_shadow
	c["lanterns"] = n_lantern
	counts = c


# ------------------------------------------------------------------ bodies

func _rig_id(a: Agent) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _rig_id_q31(a)
	ValleyLife.QE("valley_residents._rig_id", _qt)
	return _qr


func _rig_id_q31(a: Agent) -> String:
	var gen := int(a.person.get("gen", 0))
	return "resident:" + a.key + ("#%d" % gen if gen != 0 else "")


func _look_person(a: Agent) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _look_person_q31(a)
	ValleyLife.QE("valley_residents._look_person", _qt)
	return _qr


func _look_person_q31(a: Agent) -> Dictionary:
	var lk: Dictionary = a.person.get("look", {}) as Dictionary
	var gen := int(a.person.get("gen", 0))
	return {
		named = a.key if gen < 2 else "",            # an heir has a face of their own (TownLives.dress)
		person_seed = world_seed * 7919 + (a.eid & 0xFFFFFF) + (gen >> 1) * 104729,
		lineage_seed = (AiData.key_id(String(a.person.get("home", ""))) & 0xFFFF) + 1,
		culture = culture,
		role = StringName(String(lk.get("role", "commoner"))),
		wealth = StringName(String(lk.get("wealth", "common"))),
		sex = StringName(String(lk.get("sex", "m"))),
		age_band = StringName(String(lk.get("age_band", "adult"))),
	}


func _look_ctx(a: Agent) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _look_ctx_q31(a)
	ValleyLife.QE("valley_residents._look_ctx", _qt)
	return _qr


func _look_ctx_q31(a: Agent) -> Dictionary:
	var lk: Dictionary = a.person.get("look", {}) as Dictionary
	return {culture = culture, wealth = StringName(String(lk.get("wealth", "common"))), variety = 1.0, gore = "off"}


## Takes the resident's figure from the rig factory once it is described and this frame's build budget allows.
func _build_rig(a: Agent) -> void:
	var _qt := ValleyLife.QB()
	_build_rig_q31(a)
	ValleyLife.QE("valley_residents._build_rig", _qt)


func _build_rig_q31(a: Agent) -> void:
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
	rig.name = "Resident_" + a.key
	rig.set_meta(&"resident_key", a.key)
	rig.set_meta(&"speaker", a.speaker)
	_rig_root.add_child(rig)
	rig.position = a.pos
	rig.rotation.y = a.yaw
	a.rig = rig
	a.anim = RigAnimator.new(_style).fit(rig)
	_gait(a)
	a.anim.on_floor = true
	a.pose_accum = float(a.eid % 6) * 0.016   # P1 perf: 10 Hz (tier B) poses start staggered, not all on one frame
	a.anim.ready = false
	a.held_r = &""
	a.held_l = &""


## How they go: their age, trade and dress, and how they feel today (`mood_of`), taken up again when that changes.
func _gait(a: Agent) -> void:
	var _qt := ValleyLife.QB()
	_gait_q31(a)
	ValleyLife.QE("valley_residents._gait", _qt)


func _gait_q31(a: Agent) -> void:
	var mood := int(mood_of.call(a.key)) if mood_of.is_valid() else 0
	if a.mood_now != -1000 and absi(mood - a.mood_now) < 8:
		return
	a.mood_now = mood
	a.anim.walk = WalkStyle.of(a.look, a.eid, float(mood))


func _sync_props(a: Agent, night: bool) -> void:
	var _qt := ValleyLife.QB()
	_sync_props_q31(a, night)
	ValleyLife.QE("valley_residents._sync_props", _qt)


func _sync_props_q31(a: Agent, night: bool) -> void:
	var want_r := a.prop
	var want_l := a.prop_l
	if bool(a.act.get("patrol", false)) and night:
		want_l = StringName(String(a.act.get("night_prop", "lantern")))
	if a.phase == PH_WALK and not (a.prop in [&"spear", &"sack", &"tankard", &"hoe", &"scythe", &"ledger"]):
		want_r = &""         # tools are for the work spot; a hammer is not carried through the square
	if a.prop == &"ledger":
		want_l = &"ledger"
		want_r = &""
	if want_r != a.held_r or want_l != a.held_l:
		_fs["props"] = int(_fs.get("props", 0)) + 1
	if want_r != a.held_r:
		a.rig.hold(&"weapon_r", AiProps.make_prop(want_r) if want_r != &"" else null)
		a.held_r = want_r
		a.anim.load_k = 0.8 if want_r == &"sack" else 0.0
	if want_l != a.held_l:
		a.rig.hold(&"weapon_l", AiProps.make_prop(want_l) if want_l != &"" else null)
		a.held_l = want_l
		a.lantern_light = null
		if want_l == &"lantern":
			var item := a.rig.held(&"weapon_l")
			if item != null:
				var light := OmniLight3D.new()
				light.name = "LanternLight"
				light.light_color = Color(1.0, 0.76, 0.42)
				light.light_energy = 1.7
				light.omni_range = 7.5
				light.shadow_enabled = false
				light.position = Vector3(0.0, -5.5 / 16.0, 1.0 / 16.0)
				light.visible = false
				item.add_child(light)
				a.lantern_light = light


func _pose_agent(a: Agent, dt: float, pts: Array, night: bool) -> void:
	var _qt := ValleyLife.QB()
	_pose_agent_q31(a, dt, pts, night)
	ValleyLife.QE("valley_residents._pose_agent", _qt)


func _pose_agent_q31(a: Agent, dt: float, pts: Array, night: bool) -> void:
	a.rig.position = a.pos
	a.rig.rotation.y = a.yaw
	a.pose_accum += dt
	var pdt := a.pose_accum
	a.pose_accum = 0.0
	_sync_props(a, night)
	var sitting := a.seated and a.phase == PH_AT
	a.anim.speed = a.speed_now
	a.anim.local_vel = Vector3(a.vel.x, 0.0, a.vel.y).rotated(Vector3.UP, -a.yaw) if a.vel != Vector2.ZERO else Vector3(0.0, 0.0, a.speed_now)
	a.anim.sit = &"sit" if sitting else &""
	var pose := a.anim.evaluate(pdt)
	pose = NpcAssembler.apply_posture(pose, a.look, sitting, 7.0, a.rig.bearing_of(a.look))
	var kind := a.pose_kind
	if a.phase == PH_WALK:
		kind = &""
		if a.held_r == &"spear":
			kind = &"patrol"
		elif a.held_r == &"sack":
			kind = &"sack"
		elif a.held_r == &"tankard":
			kind = &"carry"
		elif a.act.has("rows") and not a.cycle_main:
			kind = &"hoe"
		elif a.held_r in [&"hoe", &"scythe"]:
			kind = &"shoulder"            # to and from the field the tool goes over the shoulder (people lane)
		elif String(a.act.get("pose", "")) == "run_play":
			kind = &"run_play"
	elif not is_nan(a.talk_look):
		kind = &"sit_talk" if sitting else (&"guard_talk" if a.held_r == &"spear" else &"")        # hands down and the face free while they talk
	elif kind == &"sit":
		kind = &""
	ResidentPoses.apply(pose, kind, a.t, a.rig.leg_drop_m)
	var ill := sick.has(a.key)
	if kind == &"" and a.speed_now < 0.05 and not sitting and not ill:
		IdleManners.apply(pose, a.look, a.t, a.held_r == &"", a.held_l == &"", a.rig)
	if a.held_l == &"lantern":
		ResidentPoses.apply(pose, &"lantern", a.t)
	_head_look(a, pose, pdt, pts)
	if ill:
		ResidentPoses.ill(pose, a.t, a.held_r == &"")
	a.rig.set_pallor(ResidentPoses.ILL_PALLOR if ill else 0.0)
	a.rig.glide(a.pose_wait + dt if a.pose_wait > 0.0 and not a.rig.overlooked else 0.0)
	a.rig.set_pose(pose)
	a.draws += 1


## Head only, not the body (spec 2.7): a player within 6 m and inside the front 120 degrees is looked at for a moment.
func _head_look(a: Agent, pose: Dictionary, dt: float, pts: Array) -> void:
	var _qt := ValleyLife.QB()
	_head_look_q31(a, pose, dt, pts)
	ValleyLife.QE("valley_residents._head_look", _qt)


func _head_look_q31(a: Agent, pose: Dictionary, dt: float, pts: Array) -> void:
	a.look_cool = maxf(0.0, a.look_cool - dt)
	var want := 0.0
	var found := false
	if not is_nan(a.talk_look):
		want = clampf(wrapf(a.talk_look - a.yaw, -PI, PI), -HEAD_YAW_MAX, HEAD_YAW_MAX)
	elif a.tier == TIER_A and a.look_cool <= 0.0 and a.pose_kind != &"kneel":
		for p_v: Variant in pts:
			var p := p_v as Vector3
			var to := Vector2(p.x - a.pos.x, p.z - a.pos.z)
			var dist := to.length()
			if dist > HEAD_LOOK_M or dist < 0.3:
				continue
			var rel := wrapf(atan2(to.x, to.y) - a.yaw, -PI, PI)
			if absf(rel) <= deg_to_rad(60.0) or a.look_hold > 0.0:
				want = clampf(rel, -HEAD_YAW_MAX, HEAD_YAW_MAX)
				found = true
				break
	if found:
		if a.look_hold <= 0.0:
			a.look_hold = RealmRng.draw_float_range(world_seed, a.eid, RealmRng.STREAM_PPL_SCHEDULE, clock.minute_of_day(), 11, 1.5, 3.0)
		a.look_hold -= dt
		if a.look_hold <= 0.0:
			a.look_cool = 8.0
	else:
		a.look_hold = 0.0
	a.head_yaw = _turn(a.head_yaw, want, HEAD_SLEW * dt)
	a.head_yaw = clampf(a.head_yaw, -HEAD_YAW_MAX, HEAD_YAW_MAX)
	if absf(a.head_yaw) > 0.001:
		var h: Vector3 = pose.get(&"head", Vector3.ZERO)
		pose[&"head"] = Vector3(h.x, clampf(h.y + a.head_yaw, -HEAD_YAW_MAX, HEAD_YAW_MAX), h.z)


## lane DG: whoever is walled in with no door calls to be let out (words: data/progression/works.json). True while they are.
func _calls_out(a: Agent, dt: float, d: float, listener_pos: Vector3, listener_forward: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _calls_out_q31(a, dt, d, listener_pos, listener_forward)
	ValleyLife.QE("valley_residents._calls_out", _qt)
	return _qr


func _calls_out_q31(a: Agent, dt: float, d: float, listener_pos: Vector3, listener_forward: Vector3) -> bool:
	if a.shut_v != HandBars.version:
		if a.phase == PH_WALK and a.tier == TIER_A and HandBars.about(a.base) and not a.shut_in:
			return false                      # on their way: asked when they stand
		if d > 40.0 or not HandBars.may_ask():
			return a.shut_in
		a.shut_v = HandBars.version
		a.shut_in = HandBars.shut_in(a.base)
	if not a.shut_in:
		return false
	a.call_t += dt
	if a.call_t >= ValleyWorks.num("shut_call_s", 20.0) and d <= ValleyWorks.num("shut_call_m", 11.0):
		if gate.say(a.speaker, ValleyWorks.shut_line("shut_call", a.eid + int(a.t)), {"speaker_pos": a.pos, "listener_pos": listener_pos, "listener_forward": listener_forward,
				"head_node": a.rig if (a.drawn and a.rig != null) else null, "head_height": a.rig.height if a.rig != null else 1.7}):
			a.call_t = 0.0
	return true


# ------------------------------------------------------------------ barks

## Lets nearby people speak through the gate: a greeting when a player comes within 3 m (chance 0.30), a hawker's
## call, a watch line. `listener` is one player slot's position and facing.
func tick_barks(dt: float, listener_pos: Vector3, listener_forward: Vector3) -> void:
	var _qt := ValleyLife.QB()
	tick_barks_q31(dt, listener_pos, listener_forward)
	ValleyLife.QE("valley_residents.tick_barks", _qt)


func tick_barks_q31(dt: float, listener_pos: Vector3, listener_forward: Vector3) -> void:
	if gate == null:
		return
	var rules := gate.rules()
	var pass_r: Dictionary = rules.get("player_pass", {}) as Dictionary
	var hawk_r: Dictionary = rules.get("hawker", {}) as Dictionary
	var idle_r: Dictionary = rules.get("idle_role", {}) as Dictionary
	var minute := clock.minute_of_day()
	for a: Agent in agents:
		if a.summoned or a.phase != PH_AT and a.phase != PH_WALK:
			a.near_last = false
			continue
		var d := Vector2(a.pos.x - listener_pos.x, a.pos.z - listener_pos.z).length()
		if _calls_out(a, dt, d, listener_pos, listener_forward):
			continue
		var near := d <= float(pass_r.get("range_m", 3.0))
		var fire := false
		if near and not a.near_last:
			fire = RealmRng.draw_chance(world_seed, a.eid, RealmRng.STREAM_CNT_TEXT, minute, int(a.t) & 0xFFFF, float(pass_r.get("chance", 0.3)))
		a.near_last = near
		var passed := fire
		a.bark_t += dt
		if not fire:
			var is_hawker := a.activity == "stall_front"
			var rule: Dictionary = hawk_r if is_hawker else idle_r
			if a.bark_t >= float(rule.get("every_s", 12.0)) and d <= float(rule.get("range_m", 8.0)):
				a.bark_t = 0.0
				fire = RealmRng.draw_chance(world_seed, a.eid, RealmRng.STREAM_CNT_TEXT, minute, (int(a.t) & 0xFFFF) + 7, float(rule.get("chance", 0.12)))
		if fire:
			var line := gate.regard_line(a.speaker, a.key, a.eid, String(a.person.get("role", "")), a.age, clock.hour_f()) if passed else ""
			if line == "" and sky_line_fn.is_valid():
				line = String(sky_line_fn.call(a.key, gate.max_chars - a.speaker.length() - 2))
			var town := false
			if line == "" and town_line_fn.is_valid():
				line = String(town_line_fn.call(a.key, gate.max_chars - a.speaker.length() - 2))
				town = line != ""
			if line == "":
				line = gate.pick_line(a.speaker, a.activity, clock.hour_f(), a.eid)
			if line != "":
				var said := gate.say(a.speaker, line, {
					"speaker_pos": a.pos, "listener_pos": listener_pos, "listener_forward": listener_forward,
					"priority": AmbientBarkGate.PRIORITY_BARK,
					"head_node": a.rig if (a.drawn and a.rig != null) else null,
					"head_height": (a.rig.height if a.rig != null else 1.7) * (0.74 if a.seated else 1.0),
				})
				if said and town and town_said_fn.is_valid():
					town_said_fn.call(line)


# ------------------------------------------------------------------ queries (tests, director, captures)

## The last tick's work, for AiDirector's slow-frame notes.
func frame_note() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = frame_note_q31()
	ValleyLife.QE("valley_residents.frame_note", _qt)
	return _qr


func frame_note_q31() -> String:
	var bits: Array[String] = []
	for k: String in _fs.keys():
		if int(_fs[k]) != 0:
			bits.append("%s %s" % [k, ("%.1fms" % (float(_fs[k]) / 1000.0)) if k.ends_with("_us") else str(_fs[k])])
	return " ".join(bits)


## Whether somebody holds the `i`th `anchor` of `zone` now (a keeper at their stall, or on the way to it).
func keeps_slot(zone: String, anchor: String, i: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = keeps_slot_q31(zone, anchor, i)
	ValleyLife.QE("valley_residents.keeps_slot", _qt)
	return _qr


func keeps_slot_q31(zone: String, anchor: String, i: int) -> bool:
	return _slots.has("%s:%s:%d" % [zone, anchor, i])


func agent(key: String) -> Agent:
	var _qt := ValleyLife.QB()
	var _qr: Agent = agent_q31(key)
	ValleyLife.QE("valley_residents.agent", _qt)
	return _qr


func agent_q31(key: String) -> Agent:
	return by_key.get(key, null) as Agent


func is_duelist_on_post() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_duelist_on_post_q31()
	ValleyLife.QE("valley_residents.is_duelist_on_post", _qt)
	return _qr


func is_duelist_on_post_q31() -> bool:
	for a: Agent in agents:
		if bool(a.act.get("duelist", false)) and a.phase == PH_AT:
			return true
	return false


## The vendor a shop bark should be credited to: a resident working a stall, nearest to `at`.
func nearest_working_name(at: Vector3, activities: Array = ["stall_front", "closing_stall"]) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = nearest_working_name_q31(at, activities)
	ValleyLife.QE("valley_residents.nearest_working_name", _qt)
	return _qr


func nearest_working_name_q31(at: Vector3, activities: Array = ["stall_front", "closing_stall"]) -> String:
	var best := ""
	var best_d := INF
	for a: Agent in agents:
		if a.phase == PH_AT and a.activity in activities:
			var d := a.pos.distance_to(at)
			if d < best_d:
				best_d = d
				best = a.speaker
	return best


func roster() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = roster_q31()
	ValleyLife.QE("valley_residents.roster", _qt)
	return _qr


func roster_q31() -> Array:
	var out: Array = []
	for a: Agent in agents:
		out.append({
			"key": a.key, "name": a.speaker, "zone": a.zone, "activity": a.activity, "phase": String(a.phase),
			"pos": a.pos, "target": a.target, "seat": a.seat_id, "seated": a.seated, "tier": a.tier, "drawn": a.drawn,
			"pose": String(a.pose_kind), "prop": String(a.held_r), "prop_l": String(a.held_l),
		})
	return out


func drawn_mesh_count() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = drawn_mesh_count_q31()
	ValleyLife.QE("valley_residents.drawn_mesh_count", _qt)
	return _qr


func drawn_mesh_count_q31() -> int:
	var n := 0
	for a: Agent in agents:
		if a.rig != null and a.rig.visible:
			n += 1 + (1 if a.held_r != &"" else 0) + (1 if a.held_l != &"" else 0)
	return n + (1 if _furniture != null else 0)

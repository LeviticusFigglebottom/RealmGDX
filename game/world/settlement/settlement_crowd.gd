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
## Lane N: so many of the drawn may be keepers behind their stalls whatever the crowd before them: a stall is laid out and lit
## only while its keeper is drawn there (SettlementStall).
const KEEPERS_CAP := 14
const META := &"settlement_crowd"
const SCAN_PER_FRAME := 16
## Lane N: residents a frame who take up their town's new day (CityDay; it is laid out for all of them on a worker, _lay_town).
const DAYS_PER_FRAME := 8
const SETTLE_S := 4.0
## Every so often a living town with houses that were not grown when it woke asks for their doorways again.
const DOORS_S := 3.0
## So often it is asked whether a player is near somebody on his way to another place.
const WALK_ASK_S := 0.3
## Main-thread microseconds a frame for the residents of a town that is waking (_wake_some).
const WAKE_US := 800
var waits_nobody := true         # (tests plant false: as it was, the frame waits for the worker)
## Street graph searches the scan may start in one frame (each is one Dijkstra over a few hundred nodes, then cached).
const ROUTES_PER_FRAME := 4
## A resident leaves for the hour's place up to this many clock minutes after the hour (their own draw).
const STAGGER_MIN := 25
## A turn of the weather sends a resident in or out within this many minutes (each at their own), and the walk it starts
## is over after this many; from then on the schedule's hours hold again.
const SKY_STAGGER_MIN := 7
## Who opens a house or a stall is there so many clock minutes after the hour he is due, which is one before it opens (CityDay's early_h).
const THERE_BY_MIN := 50
const PLAY_AT: Array[String] = ["centre", "core", "step"]
const PLAY_M := 1.9                     # so far a child at play runs from its place
const AHEAD_H := 2                      # and sets out for it up to so many hours before
const STALL_ASIDE_M := 0.4
## The bench of a square seats two (VoxelCraft._bench: two metres long, its front to local +z).
const BENCH := "bench"
const BENCH_X: Array[float] = [-0.48, 0.48]
const BENCH_Z := 0.14                   # his hips over the seat's front half
const GROUND_UP := 0.14                 # who sits on the bare ground: his calves lie on it, not in it
const BENCH_UP := 0.2                   # its seat is so much higher than the sitting pose was made for (SCALE.md: 0.44 m)
const SKY_WALK_MIN := 120.0
## Cloud WE: where nobody stands while it rains.
const YARD_MOST := 4                    # so many work at a quarter's working thing at once,
const YARD_WELL_MOST := 3               # and so many stand at a well that is all a quarter has
const YARD_DOES: Array[StringName] = [&"stoke", &"pack", &"tend"]
const WELLS: Array[String] = ["village_well", "roadside_well", "market_fountain"]
## Who keeps their post in any weather.
const ON_DUTY: Array[String] = ["guard", "watch", "soldier"]
const WALK_SPEED := ValleyResidents.WALK_SPEED
static var PACES: Dictionary = _paces()      # how each age walks beside a grown man (VillageDay reckons the way home by it)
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
	var ctx := {}                  # lane N: what its people's hours hang on (CityDay.context), {} while nobody has given it a day
	var day := {}                  # and its day as it is now: market, feast, crises ... (`day_of_town`)
	var called := {}               # whom a matter has called elsewhere (call_out)
	var rehomed := false           # somebody of it lives in another house than the one they were laid in (rehome)
	var bidden := {}               # lane N: and whom his family's day has elsewhere (bid): a wedding, a supper, a sickbed
	var asked := {}                # and who has given him his word to be somewhere (ask_out)
	var day_rev := 0               # counts the days laid out
	var laid: Array = []           # that day for each resident: {by_hour, spots, roof} (_lay_town)
	var unhung := 0                # houses whose doorway is still the planner's guess: their prefab had not grown (_hang_doors)
	var door_task := -1
	var door_wait := DOORS_S
	var new_doors := {}
	var lay_task := -1             # the worker that lays it, for `lay_rev` of `day_asked`
	var laying: Array = []
	var day_asked := 0
	var lay_rev := 0
	var pieces := {}               # building id -> its record, while live
	var walker_by := false         # a player is near one of those on their way (walker_near, asked WALK_ASK_S apart)
	var walks := {}                # who walks to the next place today (NeighbourWalk.gone): the town is awake while a player is near one of them
	var arms := {}                 # gate -> the road outside it: Array of Vector2, nearest first
	var keeps := {}                # lane N: which of the cast's residents (ri) -> the centre piece that is his stall
	var lanes: Town = null         # its street graph for those who come in from its hamlets (_in_core): laid once, never changed after
	var village: Town = null       # and such a hamlet's own look at it, while its day is laid
	var way_home := PackedVector2Array()      # and from such a hamlet's middle to its village's, by the road (setup)
	var hamlets: Array = []        # lane N: the outlying places whose people belong to it (rec.of): they sit in its inn of an evening
	var boards := {}               # that piece -> its SettlementStall in the world, once the site has come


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
	var within := {}                    # lane N: the entry before his own shop -> the one within it
	var on_duty := false                # stays out in any weather
	var idle := false                   # goes in already for plain rain or snow
	var ill := false                    # cloud WE: sick today (Town.sick)
	var ri := 0                         # which of the cast's residents
	var day_rev := 0                    # lane N: the Town.day_rev their hours are laid out for
	var turn := -1.0                    # the clock minute the town's day turned them elsewhere (-1: it did not),
	var turn_from := 0                  # and the spot they were at
	var routes: Dictionary = {}         # entry pair (from * 1024 + to) -> {pts: PackedVector2Array, cum: PackedFloat32Array}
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
	var elsewhere := false              # cloud U: held, and their body stands for them (LandFolk), or they hide: not drawn
	var pose: StringName = &""          # cloud U: held, and what they do there (kneeling by the dead)
	var roomed := Vector3.INF           # lane N: indoors where the player sees them, on this spot of the floor (in_room); INF: behind their door
	var led := Vector2.ZERO             # held and walked by somebody else (the watch on an errand): how fast, m/s
	var talk_look := NAN
	var walk: PathWalk = null           # drawn: the walk being walked (metres, eased); null: they stand
	var walk_key := -1                  # the route it is on (from * 1024 + to)
	var walk_to := -1                   # the schedule entry it leads to
	var synced := false                 # drawn: standing or walking where the clock had them when they came into view
	var aside := StepAside.new()
	var base := Vector2.ZERO            # their place without the room they give others
	var tool_held: StringName = &""     # a hoe or a scythe, in the fields (_take_tool)
	var play_at := Vector2.ZERO        # a child at play: where it runs to, beside its place
	var play_next := 0.0
	var play_n := 0
	var prompt_h := PackedInt32Array()  # the hours he is not late for (_prompt)
	var opens := ""                     # the anchor of the house that is his to open (CityDay), or "stall": he sets out in time for it
	var stall := -1                     # the centre piece that is their stall (Town.keeps)
	var vel := Vector2.ZERO             # how they moved in the last frame, m/s
	var rig: CrowdRig = null
	var anim: RigAnimator = null
	var look: NpcLook = null
	var pose_accum := 0.0
	var head_yaw := 0.0
	var draws := 0


## Planted faults for the tests: "twice" (whoever comes into view on his way is set down as far back as he has come), "standing" (nobody
## sits down on a bench), "crowded" (no place among the drawn is kept for whom a matter has called).
static var planted := ""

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
var _lanes_lock := Mutex.new()
var _design: Object = null
var guests := {}              # lane N: town index -> {village record id: {resident id: true}} who go to its market
var _errands := {}            # town index -> its errands to the next places (errands_of)
var _errands_asked := false
var _errand_task := -1
var _walk_wait := 0.0
var _day_budget := 0
var _settling := SETTLE_S     # so long after a leap of the clock (a sleep, a load) a new day finds people where they are due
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
	name = "SettlementCrowd"
	world = p_world if (p_world != null and is_instance_valid(p_world)) else null
	clock = p_clock
	seed_val = int(design.get(&"seed_val")) if design != null else 1
	_design = design
	if world != null:
		world.set_meta(META, weakref(self))             # ValleyWorld.place_of asks where somebody is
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
			return sid != 0 and not rec.has("of") and n is Dictionary and int((n as Dictionary).get("residence", 0)) == sid)
		tw.cast = SettlementPeople.cast(rec, seed_val, mine)
		if CityDay.has_day(rec) or VillageDay.has_day(rec):      # (in a village: who keeps the chapel and the churchyard, no watch)
			CityDay.appoint(rec, tw.cast, seed_val)
		tw.keeps = stalls_of(tw.cast)
		towns.append(tw)
		var cul := String(rec.get("culture", "hearthfolk"))
		if visuals and not warmed.has(cul):
			# What the description fills lazily for a culture is filled here, on the main thread, before any of
			# this settlement's people is described on the factory's worker (CrowdRigFactory._init does the same).
			warmed[cul] = true
			NpcAssembler.look_for({person_seed = 1, lineage_seed = 1, culture = StringName(cul), role = &"commoner",
				wealth = &"common", sex = &"m", age_band = &"adult"}, {culture = StringName(cul), wealth = &"common", variety = 1.0, gore = "off"})
	var net := {}
	for tw0: Town in towns:
		var ct := core_of(tw0)
		if ct != null:
			ct.hamlets.append(tw0)
			if _design is RegionDesign:
				if net.is_empty():
					net = NeighbourWalk.net(_design as RegionDesign)
				tw0.way_home = NeighbourWalk.between(net, _node_of(tw0), _node_of(ct))
	_invite()
	if visuals and _rigs == null:
		_rigs = CrowdRigFactory.new(false, &"hearthfolk")
		_own_rigs = true
	if visuals:
		_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle


## Lane N: whose stall is which: index in the cast -> index of the centre piece. One stall to a keeper.
static func stalls_of(cast: Dictionary) -> Dictionary:
	var by_id := {}
	for s: Dictionary in cast.get("stalls", []):
		if s.has("piece_index") and String(s.get("seller", "")) != "" and not by_id.has(String(s["seller"])):
			by_id[String(s["seller"])] = int(s["piece_index"])
	var out := {}
	var residents: Array = cast.get("residents", [])
	for ri in residents.size():
		if by_id.has(String(residents[ri]["id"])):
			out[ri] = by_id[String(residents[ri]["id"])]
	return out


## Whether `a` stands behind his own stall now, not on the way to it nor from it.
static func at_stall(a: Agent) -> bool:
	return a.stall >= 0 and a.phase == PH_AT and int((a.spots[a.entry] as Dictionary).get("stall", -1)) == a.stall


## Whether a place among the drawn is kept for him: a keeper behind his stall, and whom a matter has called to be met (the goal line may
## lead to him: he stood undrawn at fifty metres while the green was full).
static func kept_place(a: Agent) -> bool:
	return at_stall(a) or (a.phase != PH_INDOORS and planted != "crowded" and (a.town.called.has(a.key) or a.place_kind == "wedding"))


## Whether `a` sits on a bench of the square now.
static func sits(a: Agent) -> bool:
	return a.phase == PH_AT and not a.held and bool((a.spots[a.entry] as Dictionary).get("sit", false))


## Whether he sits on the bare ground, at his meal by the field.
static func on_ground(a: Agent) -> bool:
	return a.place_kind == "meal" and a.phase == PH_AT and is_nan(a.talk_look) and not a.held


## How much higher than the ground under him the body of one who sits is drawn: the sitting poses were made for other seats.
static func lift(a: Agent) -> float:
	return BENCH_UP if sits(a) else GROUND_UP if on_ground(a) else 0.0


## Whether the stall at centre piece `piece` of settlement `rec_id` is kept now, and by whom and when today it is:
## {known, kept, name, from, until}; from -1: not today. {known: false} while the place is not alive.
func stall_now(rec_id: String, piece: int) -> Dictionary:
	for tw: Town in towns:
		if String(tw.rec["id"]) != rec_id or not tw.live:
			continue
		for a: Agent in tw.agents:
			if a.stall != piece:
				continue
			var from := -1
			var until := -1
			for h in 24:
				if int((a.spots[a.hours[h]] as Dictionary).get("stall", -1)) == piece:
					from = h + 1 if from < 0 else from          # the first hour is his way there
					until = h + 1
			return {"known": true, "kept": at_stall(a), "name": a.name, "from": from, "until": until}
		return {"known": true, "kept": false, "name": "", "from": -1, "until": -1}
	return {"known": false}


## Who keeps the stall `id` of settlement `rec_id`, or (`bed`) the beds of the house `id`, among those who live there; "" for nobody.
func keeper_name(rec_id: String, id: String, bed := false) -> String:
	for tw: Town in towns:
		if String(tw.rec["id"]) != rec_id:
			continue
		for s: Dictionary in tw.cast["services" if bed else "stalls"]:
			if String(s["building" if bed else "id"]) != id:
				continue
			for r: Dictionary in tw.cast["residents"]:
				if String(r["id"]) == String(s.get("keeper" if bed else "seller", "?")):
					return String(r["name"])
	return ""


## Where one of the people of settlement `sid` is at `hour` (below 0: now) and what he does there, by the very day his place keeps:
## its market, its shut houses, who has gone to town. `who`: a Chronicle person's id, or a resident's key or name. {} where nobody
## of that name lives. {key, name, person, calling, role, kind (home, work, inside, centre, inn, post, queue, away), pos: Vector2,
## y, indoors, asleep, walking, building (its id, "" on the square), type (what that house is), from, until (the hours of that stay),
## stall (centre piece, -1), town}. A place that is not alive answers by the plan; one that is, by the man himself.
func whereabouts(sid: int, who: Variant, hour := -1.0) -> Dictionary:
	for tw: Town in towns:
		if int(tw.rec.get("settlement_id", 0)) != sid or sid == 0:
			continue
		var residents: Array = tw.cast["residents"]
		for ri in residents.size():
			var r: Dictionary = residents[ri]
			if r.has("visitor") or (int(r.get("person", 0)) != int(who) if who is int else String(r["id"]) != String(who) and String(r["name"]) != String(who)):
				continue
			return _whereabouts(tw, ri, r, hour)
	return {}


func _whereabouts(tw: Town, ri: int, r: Dictionary, hour: float) -> Dictionary:
	var now := clock.minute_f() / 60.0 if clock != null else 12.0
	var at_h := fposmod(now if hour < 0.0 else hour, 24.0)
	var h := int(at_h)
	var plan := CityDay.hours_of_day(r, ri, tw.ctx, tw.day)
	var out := {"key": String(r["id"]), "name": String(r["name"]), "person": int(r.get("person", 0)), "calling": String(r.get("calling", "")), "role": String(r.get("role", "")),
		"kind": String(plan[h][0]), "building": "", "type": "", "y": float(tw.rec.get("ground_y", 0.0)), "walking": false, "stall": -1, "town": String(tw.rec.get("name", ""))}
	var from := h
	var until := h + 1
	while h - from < 23 and plan[posmod(from - 1, 24)] == plan[h]:
		from -= 1
	while until - h < 24 and plan[until % 24] == plan[h]:
		until += 1
	out["from"] = posmod(from, 24)
	out["until"] = until % 24
	var bmap := {}
	for b: Dictionary in tw.rec["buildings"]:
		bmap[String(b["id"])] = b
	var a: Agent = tw.agents[ri] if tw.live and ri < tw.agents.size() else null
	var s := {}
	if a != null and absf(fposmod(at_h - now + 12.0, 24.0) - 12.0) < 0.05:      # the man himself: the weather and a sickness too
		s = a.spots[a.entry]
		out["kind"] = a.place_kind
		out["pos"] = a.pos2
		out["walking"] = a.phase == PH_WALK
	else:
		var tmp := Town.new()                                                    # as he would be placed; nobody's room is taken by it
		tmp.rec = tw.rec
		tmp.cast = tw.cast
		tmp.ctx = tw.ctx
		tmp.keeps = tw.keeps
		tmp.doors = tw.doors
		tmp.walks = tw.walks
		s = _spot(tmp, null, ri, String(plan[h][0]), String(plan[h][1]), bmap, tw.rec.get("centre_pieces", []), 0)
		out["pos"] = s["pt"]
	out["indoors"] = bool(s["indoors"]) and not bool(out["walking"])
	if s.has("row"):
		out["row"] = String(s["row"])
	if String(s["kind"]) == "core" and s.has("what"):       # in the village he belongs to
		out["what"] = String(s["what"])
		out["in"] = String(s["in"])
		var ct := core_of(tw)
		for b2: Dictionary in (ct.rec["buildings"] if ct != null and String(s["house"]) != "" else []):
			if String(b2["id"]) == String(s["house"]):
				out["building"] = String(b2["id"])
				out["type"] = String(b2["type"])
				out["y"] = float(b2["y"])
	out["stall"] = int(s.get("stall", -1))
	var an := String(s["anchor"])
	if an.begins_with("b:") and bmap.has(an.substr(2)):
		out["building"] = an.substr(2)
		out["type"] = String((bmap[an.substr(2)] as Dictionary)["type"])
		out["y"] = float((bmap[an.substr(2)] as Dictionary)["y"])
	out["asleep"] = bool(out["indoors"]) and String(out["kind"]) == "home" and (at_h >= 22.0 or at_h < 6.0)
	return out


## Everybody of settlement `sid` with what they do at `hour`, as `whereabouts` has each; villagers in for the market not among them.
func everybody(sid: int, hour := -1.0) -> Array:
	var out: Array = []
	for tw: Town in towns:
		if sid != 0 and int(tw.rec.get("settlement_id", 0)) == sid:
			for ri in (tw.cast["residents"] as Array).size():
				var r: Dictionary = tw.cast["residents"][ri]
				if not r.has("visitor"):
					out.append(_whereabouts(tw, ri, r, hour))
	return out


## Each stall of the living places as its keeper has it: laid out while he is drawn behind it, else covered.
func _lay_stalls() -> void:
	for tw: Town in towns:
		if tw.live and not tw.keeps.is_empty():
			_find_boards(tw)
			for ri: int in tw.keeps:
				var a: Agent = tw.agents[ri]
				var b: Variant = tw.boards.get(a.stall)
				if is_instance_valid(b):
					(b as SettlementStall).lay(at_stall(a) and a.tier != TIER_C)


func _find_boards(tw: Town) -> void:
	var missing := {}
	for piece: int in tw.keeps.values():
		if not is_instance_valid(tw.boards.get(piece)):
			missing[piece] = tw.rec["centre_pieces"][piece]["pos"]
	if missing.is_empty() or not is_inside_tree():
		return
	for n: Node in get_tree().get_nodes_in_group(SettlementStall.GROUP):
		var at := Vector2((n as Node3D).global_position.x, (n as Node3D).global_position.z)
		for piece2: int in missing:
			if at.distance_squared_to(missing[piece2]) < 0.1:
				tw.boards[piece2] = n


## Lane N: who comes to a town's market day from the villages about it stands in the town's cast too (CityDay.visitors); `guests`
## says whom each village misses then.
func _invite() -> void:
	guests.clear()
	for tw: Town in towns:
		if not CityDay.has_day(tw.rec):
			continue
		var near: Array = []
		for o: Town in towns:
			if String(o.rec.get("tier", "")) in ["village", "hamlet"]:
				near.append([(o.rec["pos"] as Vector2).distance_to(tw.rec["pos"]), o.rec, o.cast])
		for v: Dictionary in CityDay.visitors(tw.rec, near, seed_val):
			(tw.cast["residents"] as Array).append(v["resident"])
			((guests.get_or_add(tw.idx, {}) as Dictionary).get_or_add(v["village"], {}) as Dictionary)[v["of"]] = true


## Lane N: the day of the settlement `idx` (CityDay's `st`), and what its hours hang on (`ctx`, kept when {}). It is laid out on a
## worker while they live; its people take it up as the round comes to them, DAYS_PER_FRAME a frame, and walk from where they are.
func day_of_town(idx: int, st: Dictionary, ctx := {}) -> void:
	var tw: Town = towns[idx]
	if not ctx.is_empty():
		tw.ctx = ctx
	if not tw.called.is_empty() or not tw.asked.is_empty() or not tw.bidden.is_empty():
		var out := tw.bidden.duplicate()
		for key0: String in tw.called:            # what is bidden gives way to a matter
			out[key0] = (tw.bidden.get(key0, []) as Array) + (tw.called[key0] as Array)
		for key: String in tw.asked:              # the later row of an hour holds: his word that morning, the matter for the rest of the day
			out[key] = (out.get(key, []) as Array) + (tw.asked[key] as Array)
		st = st.merged({"called": out})
	if tw.day == st and ctx.is_empty():
		return
	tw.day = st
	tw.walks = NeighbourWalk.gone(st)
	tw.day_asked += 1
	if tw.live:
		_lay_begin(tw)


## Lane N: a matter calls people of settlement `sid` away from their day: {resident key: [[from hour, until hour, kind, id], ...]}
## (kind and id as CityDay's places: ["centre", "village_well"], ["work", building id], ["field", "0"], ["home", building id] ...).
## It stands until it is called again; {} lets them go. Nothing of it is saved: whoever calls, calls again after a load.
func call_out(sid: int, who: Dictionary) -> void:
	for tw: Town in towns:
		if sid != 0 and int(tw.rec.get("settlement_id", 0)) == sid:
			tw.called = who.duplicate(true)
			var st := tw.day.duplicate()
			st.erase("called")
			day_of_town(tw.idx, st)


## Lane N: `who` of settlement `sid` lives in another house of it now: {resident key: building id}, everybody else where they were laid
## (ValleyFamily: whom he has wed, in the house he bought there). Whoever is out walks to the new door when their day takes them home.
## Nothing of it is saved: whoever moves them says so again after a load.
func rehome(sid: int, who: Dictionary) -> void:
	for tw: Town in towns:
		if sid == 0 or int(tw.rec.get("settlement_id", 0)) != sid:
			continue
		var turned := (tw.cast["residents"] as Array).filter(func(r: Dictionary) -> bool:
			return String(r["home"]) != String(who.get(String(r["id"]), r.get("laid_home", r["home"]))))
		if turned.is_empty():
			return
		if tw.lay_task >= 0:                       # the worker reads the cast
			WorkerThreadPool.wait_for_task_completion(tw.lay_task)
			tw.lay_task = -1
			_lay_done(tw)
		for r: Dictionary in turned:
			SettlementPeople.rehouse(r, String(who.get(String(r["id"]), "")))
		_tell_visits(tw, who)
		tw.day_asked += 1
		if tw.live:
			_lay_begin(tw)


## Cloud U: whoever was killed is gone, and who came after them has the place (LandDead). Asked again whenever the book has changed.
func take_after(book: LandDead) -> void:
	for tw: Town in towns:
		if tw.lay_task >= 0:                       # the worker reads the cast
			WorkerThreadPool.wait_for_task_completion(tw.lay_task)
			tw.lay_task = -1
			_lay_done(tw)
		for key: String in book.dress(tw.cast["residents"]):
			var a: Agent = tw.by_key.get(key)
			if a == null:
				continue
			if _rigs != null:
				_rigs.forget(_rig_id(a))
			a.name = String(a.r["name"])
			a.age = String(a.r["age_band"])
			if a.rig != null and is_instance_valid(a.rig):
				a.rig.queue_free()
			a.rig = null
			a.anim = null
			a.look = null
			a.drawn = false
			a.held = false
			a.elsewhere = false
			a.roomed = Vector3.INF
			a.synced = false


## What a knock at a door answers goes by the services' own copy of the cast, which outlives this crowd: it is told too, and set right when the crowd goes.
func _tell_visits(tw: Town, who: Dictionary) -> void:
	tw.rehomed = not who.is_empty()
	for r: Dictionary in SettlementServices.cast_of(tw.rec, seed_val)["residents"]:
		SettlementPeople.rehouse(r, String(who.get(String(r["id"]), "")))


## The same for one who has given the player his word to be there (TownEvening): for its hours it goes before a matter's, and leaves the matter the rest of his day.
func ask_out(sid: int, who: Dictionary) -> void:
	for tw: Town in towns:
		if sid != 0 and int(tw.rec.get("settlement_id", 0)) == sid and tw.asked != who:
			tw.asked = who.duplicate(true)
			var st := tw.day.duplicate()
			st.erase("called")
			day_of_town(tw.idx, st)


## The same for the day of his family there (ValleyHousehold): the guests of a wedding, a supper at home. A matter's hours and his word go before it.
func bid(sid: int, who: Dictionary) -> void:
	for tw: Town in towns:
		if sid != 0 and int(tw.rec.get("settlement_id", 0)) == sid and tw.bidden != who:
			tw.bidden = who.duplicate(true)
			var st := tw.day.duplicate()
			st.erase("called")
			day_of_town(tw.idx, st)


## Lane N: the children of his house in settlement `sid`, `rows` in the cast's shape (each with "of_him"); whoever was so before and is not among
## them is of the town no more. They stand last in the cast, so nobody else's hours or draws move. Nothing of it is saved.
func take_in(sid: int, rows: Array) -> void:
	for tw: Town in towns:
		if sid == 0 or int(tw.rec.get("settlement_id", 0)) != sid:
			continue
		var res: Array = tw.cast["residents"]
		var had := res.filter(func(r: Dictionary) -> bool: return r.has("of_him"))
		if had == rows:
			return
		if tw.waking:
			return                                 # asked again when they are awake
		if tw.lay_task >= 0:                       # the worker reads the cast
			WorkerThreadPool.wait_for_task_completion(tw.lay_task)
			tw.lay_task = -1
			_lay_done(tw)
		var same := had.size() <= rows.size() and range(had.size()).all(func(i: int) -> bool: return String(had[i]["id"]) == String(rows[i]["id"]))
		if not same:
			for r0: Dictionary in had:
				_forget_agent(tw, String(r0["id"]))
				res.erase(r0)
			had = []
		for i in rows.size():
			var row: Dictionary = rows[i]
			if i >= had.size():
				res.append(row.duplicate(true))
				continue
			var a: Agent = tw.by_key.get(String(row["id"]))
			var older := String((had[i] as Dictionary)["age_band"]) != String(row["age_band"])
			(had[i] as Dictionary).merge(row.duplicate(true), true)
			if a != null and older:               # grown: the same face, older
				a.age = String(row["age_band"])
				_undress(a)
		tw.day_asked += 1
		if not tw.live:
			return
		if tw.agents.size() == res.size():        # nobody new: their day is laid out beside the game
			_lay_begin(tw)
			return
		_lay_look(tw, true)
		for a2: Agent in tw.agents:                # everybody else walks on from where they are
			_lay_day(a2, clock.minute_f(), true)
		var n0 := tw.agents.size()
		tw.wake_pieces = tw.pieces
		_wake_some(tw, -1)
		_all.append_array(tw.agents.slice(n0))


## The body of `a` goes; it is described anew when they are next in view.
func _undress(a: Agent) -> void:
	if _rigs != null:
		_rigs.forget(_rig_id(a))
	if a.rig != null and is_instance_valid(a.rig):
		a.rig.queue_free()
	a.rig = null
	a.anim = null
	a.look = null
	a.drawn = false


func _forget_agent(tw: Town, key: String) -> void:
	var a: Agent = tw.by_key.get(key)
	if a == null:
		return
	_undress(a)
	tw.agents.erase(a)
	tw.by_key.erase(key)
	_all.erase(a)
	_drawn.erase(a)


func _lay_begin(tw: Town) -> void:
	if tw.lay_task >= 0:
		return                            # the one under way is let finish; _lay_look asks again
	tw.lay_rev = tw.day_asked
	tw.laying = []
	if not _threads():
		_lay_town(tw, tw.day, tw.laying)
		_lay_done(tw)
		return
	tw.lay_task = WorkerThreadPool.add_task(_lay_town.bind(tw, tw.day, tw.laying), false, "a town's day")


func _lay_done(tw: Town) -> void:
	tw.laid = tw.laying
	tw.laying = []
	tw.day_rev += 1


func _lay_due(tw: Town) -> bool:
	return tw.lay_task >= 0 or tw.lay_rev != tw.day_asked


## Whether the day asked for is laid out; asked each frame while one is not. `wait`: until it is.
func _lay_look(tw: Town, wait := false) -> bool:
	while true:
		if tw.lay_task >= 0:
			if not wait and not WorkerThreadPool.is_task_completed(tw.lay_task):
				return false
			WorkerThreadPool.wait_for_task_completion(tw.lay_task)
			tw.lay_task = -1
			_lay_done(tw)
		if tw.lay_rev == tw.day_asked:
			return true
		_lay_begin(tw)
	return true


func _threads() -> bool:
	return visuals and _rigs != null and _rigs.threaded


## Worker: the day `st` for everybody of the town, in the cast's order, so that each has the same place to stand after every load.
## It reads the record, the cast and the doorways, which stay as they are while the town lives.
func _lay_town(tw: Town, st: Dictionary, out: Array) -> void:
	var mine := Town.new()
	mine.rec = tw.rec
	mine.cast = tw.cast
	mine.doors = tw.doors
	mine.arms = tw.arms.duplicate()
	mine.ctx = tw.ctx
	mine.keeps = tw.keeps
	mine.walks = tw.walks
	var pieces: Array = tw.rec.get("centre_pieces", [])
	var residents: Array = tw.cast["residents"]
	for ri in residents.size():
		var r: Dictionary = residents[ri]
		var plan := CityDay.hours_of_day(r, ri, tw.ctx, st)
		var spots: Array = []
		var at := {}
		var by_hour := PackedInt32Array()
		by_hour.resize(24)
		for h in 24:
			var k := "%s|%s" % [plan[h][0], plan[h][1]]
			if not at.has(k):
				at[k] = spots.size()
				spots.append(_spot(mine, null, ri, String(plan[h][0]), String(plan[h][1]), tw.pieces, pieces, spots.size()))
			by_hour[h] = int(at[k])
		var within := {}                       # his stand before the shop -> his place in it, for foul weather
		for i0 in spots.size():
			if String((spots[i0] as Dictionary)["kind"]) == "work" and String((spots[i0] as Dictionary)["anchor"]) == "b:" + CityDay.work_of(r, tw.ctx):
				var ki := "inside|%s" % CityDay.work_of(r, tw.ctx)
				if not at.has(ki):
					at[ki] = spots.size()
					spots.append(_spot(mine, null, ri, "inside", CityDay.work_of(r, tw.ctx), tw.pieces, pieces, spots.size()))
				within[i0] = int(at[ki])
		var roof := -1
		for i in spots.size():
			if roof < 0 and bool((spots[i] as Dictionary)["indoors"]):
				roof = i
		if roof < 0 and String(r["home"]) != "":
			roof = spots.size()
			spots.append(_spot(mine, null, ri, "home", String(r["home"]), tw.pieces, pieces, roof))
		out.append({"by_hour": by_hour, "spots": spots, "roof": roof, "within": within})


## `a` takes up their town's day as it is laid out. `lived`: they are seen or counted already, so they walk to where they are due.
func _lay_day(a: Agent, minute: float, lived: bool) -> void:
	var tw := a.town
	a.day_rev = tw.day_rev
	if a.ri >= tw.laid.size():
		return
	var d: Dictionary = tw.laid[a.ri]
	var was: Dictionary = a.spots[a.entry] if lived else {}
	a.spots = (d["spots"] as Array).duplicate()
	a.by_hour = d["by_hour"]
	a.under_roof = int(d["roof"])
	a.within = d["within"]
	if not tw.ctx.is_empty():
		a.idle = CityDay.work_of(a.r, tw.ctx) == "" or a.age == "child"
		a.opens = "" if not (tw.ctx.get("opens", {}) as Dictionary).has(a.key) else "stall" if a.stall >= 0 else "b:" + CityDay.work_of(a.r, tw.ctx)
		if a.opens == "" and ((tw.ctx.get("drill", {}) as Dictionary).get("rows", {}) as Dictionary).has(a.key):
			a.opens = "drill"                     # the drill waits for nobody: who lives across the town sets out the sooner (sets_out)
	a.prompt_h = _prompt(a, tw.day)
	a.routes = {}
	a.hours = _hours_under(a, sky_asks)
	a.hours_was = _hours_under(a, sky_asked)
	a.hour_at = -1
	a.turn = -1.0
	if not lived:
		a.synced = false                       # put there, not walked there
		a.walk = null
		a.entry = a.hours[int(fposmod(minute, 1440.0) / 60.0)]      # of the new places: the day may turn again before he is looked at
		return
	var due := a.hours[int(fposmod(minute, 1440.0) / 60.0)]
	if String((a.spots[due] as Dictionary)["anchor"]) == String(was["anchor"]) and ((a.spots[due]["pt"] as Vector2).distance_to(was["pt"]) < 0.05 or (bool(a.spots[due]["indoors"]) and bool(was["indoors"]))):
		a.entry = due
		a.walk_to = due if a.walk != null else -1
		return
	a.turn_from = a.spots.size()
	a.spots.append(was)
	a.entry = a.turn_from
	a.walk_to = a.turn_from if a.walk != null else -1
	a.turn = fposmod(minute, 1440.0)


func teardown() -> void:
	for tw0: Town in towns:
		if tw0.rehomed:
			_tell_visits(tw0, {})
	if _torn_down:
		return
	_torn_down = true
	if _errand_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_errand_task)
		_errand_task = -1
	for tw: Town in towns:
		_sleep(tw)
	towns.clear()
	_all.clear()
	if _own_rigs and _rigs != null:
		_rigs.close()
	_rigs = null
	world = null
	clock = null


func _exit_tree() -> void:
	teardown()


## The crowd of a world, null without one.
static func of_world(w: Object) -> SettlementCrowd:
	var v: Variant = (w.get_meta(META) as WeakRef).get_ref() if w != null and w.has_meta(META) else null
	return v as SettlementCrowd if is_instance_valid(v) and not (v as SettlementCrowd)._torn_down else null


# ------------------------------------------------------------------ tick

## The errands the place `idx` could send somebody on to the next ones (NeighbourWalk.rows), asked once a world.
func errands_of(idx: int) -> Array:
	if not errands_ready():
		WorkerThreadPool.wait_for_task_completion(_errand_task)
		_errand_task = -1
	return _errands.get(idx, [])


## Whether they are known; asked for the first time they are laid out on a worker (some milliseconds a place).
func errands_ready() -> bool:
	if not _errands_asked:
		_errands_asked = true
		var out := _errands
		if _threads():
			_errand_task = WorkerThreadPool.add_task(_lay_errands.bind(out, towns.map(func(t: Town) -> Dictionary: return day_opts(t, false))), false, "who walks to the next place")
		else:
			_lay_errands(out, towns.map(func(t: Town) -> Dictionary: return day_opts(t, false)))
	if _errand_task >= 0:
		if not WorkerThreadPool.is_task_completed(_errand_task):
			return false
		WorkerThreadPool.wait_for_task_completion(_errand_task)
		_errand_task = -1
	return true


## Worker: it reads the plan, the records and the casts, which stay as they are.
func _lay_errands(out: Dictionary, opts: Array) -> void:
	if not _design is RegionDesign:
		return
	var net := NeighbourWalk.net(_design as RegionDesign)
	var recs: Array = []
	var casts: Array = []
	for t: Town in towns:
		recs.append(t.rec)
		casts.append(t.cast)
	for i in recs.size():
		if VillageDay.has_day(recs[i]):
			var rows := NeighbourWalk.rows(net, recs, casts, i, VillageDay.context(recs[i], casts[i], seed_val, opts[i]))
			for row: Dictionary in rows:
				row["key"] = "%d/%d" % [i, int(row["row"])]
			out[i] = rows


## Who of the place `idx` walks to the next one on `day`: {resident id: his errand}, for a village's day `st.walkers`.
func walkers_of(idx: int, day: int) -> Dictionary:
	var tw: Town = towns[idx]
	return NeighbourWalk.of_day(errands_of(idx), (tw.cast["residents"] as Array).size(), day, seed_val, RealmRng.hash_string(String(tw.rec["id"])) % 100000, _walk_mpm())


## Metres a grown man walks in a minute of the clock.
func _walk_mpm() -> float:
	return NeighbourWalk.PACE_MPS * 60.0 / maxf(clock.time_scale if clock != null else 20.0, 0.001)


## Whether one of the viewers stands near somebody of `tw` who is on his way.
func walker_near(tw: Town, viewers: Array) -> bool:
	if clock == null:
		return false
	var reach := float(NeighbourWalk.cfg()["near_m"]) + (DROP_M - LIVE_M if tw.live else 0.0)
	for id: String in tw.walks:
		var s := NeighbourWalk.at(tw.walks[id], clock.minute_f(), _walk_mpm())
		if s >= 0.0:
			var p := NeighbourWalk.point(tw.walks[id], s)
			for v: Variant in viewers:
				if v is Vector3 and p.distance_to(Vector2((v as Vector3).x, (v as Vector3).z)) < reach:
					return true
	return false


## `viewers`: Array of Vector3 (every player slot's position; AiDirector passes its pts).
func tick(dt: float, viewers: Array) -> void:
	if _torn_down or clock == null:
		return
	last_frame = {"scanned": 0, "evaluated": 0, "routes": 0, "posed": 0}
	_route_budget = ROUTES_PER_FRAME
	_day_budget = DAYS_PER_FRAME
	# Level of detail: O(settlements).
	var changed := false
	_walk_wait -= dt
	if _walk_wait <= 0.0:
		_walk_wait = WALK_ASK_S
		for tw0: Town in towns:
			tw0.walker_by = not tw0.walks.is_empty() and walker_near(tw0, viewers)
	for tw: Town in towns:
		var want := SettlementPeople.lod(tw.rec, viewers, DROP_M if tw.live else LIVE_M) == "live" or tw.walker_by
		if want and not tw.live:
			# P1 perf: a city's street graph is laid on a worker and its residents come a few a frame: some 60 people
			# and 30 streets in one frame was a hitch as a rider neared the walls. With nothing drawn, or a caller that asked
			# for no threads (threaded_rigs false: the checks), all at once.
			if not tw.waking:
				_wake_begin(tw)
			if _wake_some(tw, WAKE_US if _threads() else -1):
				changed = true
		elif not want and (tw.live or tw.waking) and not at_work(tw):
			changed = changed or tw.live
			_sleep(tw)
		if tw.live and tw.unhung > 0:
			_hang_doors(tw, dt)
		if tw.live and _lay_due(tw):
			_lay_look(tw)
	if _own_rigs and _rigs != null:
		_rigs.begin_frame()
	if changed:
		_rebuild_all(viewers)
	if _all.is_empty():
		return
	var minute := clock.minute_f()
	var moved := fposmod(minute - _was_minute + 720.0, 1440.0) - 720.0
	_jumped = absf(moved) > 3.0 + clock.time_scale / 60.0 * dt * 3.0      # the time was set, not lived through
	_settling = SETTLE_S if _jumped else maxf(0.0, _settling - dt)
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
		if a.day_rev != a.town.day_rev and _day_budget > 0:
			_day_budget -= 1
			_lay_day(a, minute, _settling <= 0.0)
		if not a.drawn and not a.held and not _going.has(a):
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
		if a.day_rev != a.town.day_rev and (_day_budget > 0 or _settling > 0.0):      # after a leap all who are seen at once
			_day_budget -= 1
			_lay_day(a, minute, _settling <= 0.0)
		_tick_drawn(a, dt, minute, viewers)
	for i in range(_going.size() - 1, -1, -1):      # out of the picture, at a doorway or the far edge
		var g: Agent = _going[i]
		if g.drawn:
			_going.remove_at(i)              # back again before they were gone: on from where they are
		elif g.rig == null or not is_instance_valid(g.rig) or not g.rig.come_or_go(false, dt):
			_going.remove_at(i)
			g.synced = g.synced and g.tier != TIER_C


## Whether a worker is still busy with the town. Whoever rides away from it then leaves it to finish, and it goes to sleep in the first frame
## after: a big town's streets take a second to lay, and the frame that sent it to sleep used to stand still for them.
func at_work(tw: Town) -> bool:
	return waits_nobody and [tw.wake_task, tw.lay_task, tw.door_task].any(func(t: int) -> bool: return t >= 0 and not WorkerThreadPool.is_task_completed(t))


func _dist(a: Agent, viewers: Array) -> float:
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
	var keepers := mini(order.filter(func(k: Agent) -> bool: return kept_place(k) and k.dist <= TIER_B_M).size(), KEEPERS_CAP)      # places kept for them
	for a: Agent in order:
		var keeper := kept_place(a) and a.dist <= TIER_B_M and keepers > 0
		var a_lim := TIER_A_M + (TIER_HYST_M if int(had[a]) == TIER_A else 0.0)
		if a.dist <= a_lim and n_a < TIER_A_CAP:
			a.tier = TIER_A
			n_a += 1
		elif a.dist <= TIER_B_M + TIER_HYST_M and n_b + (0 if keeper else keepers) < TIER_B_CAP:
			a.tier = TIER_B
			n_b += 1
		else:
			continue
		keepers -= int(keeper)
		_drawn.append(a)
	for a: Agent in _all:
		if a.tier == TIER_C:
			_hide(a)
		if a.rig != null:
			var casts := a.tier == TIER_A and n_sh < SHADOW_CASTERS
			if casts:
				n_sh += 1
			a.rig.set_casts_shadow(casts)
	_lay_stalls()
	_count(n_sh)


func _count(n_sh: int) -> void:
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
	a.drawn = false
	if a.rig != null and a.rig.visible:
		if not _going.has(a):
			_going.append(a)
	elif a.tier == TIER_C:
		a.synced = false


## The hours of this day he is not late for, however long his way: in line before the baker's in a dearth, and home under a curfew. In a large
## city a way can take two hours: the line stood empty till eight, and people were met on the street long after the bell.
static func _prompt(a: Agent, st: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	if planted == "late":
		return out
	var cf := int(st.get("curfew_from", -1))
	if cf < 0:
		cf = int(st.get("law_from", -1))
	for h in 24:
		var kind := String((a.spots[a.by_hour[h]] as Dictionary)["kind"])
		if a.by_hour[h] != a.by_hour[posmod(h - 1, 24)] and (kind == "queue" or cf >= 0 and kind == "home" and h >= cf - 3 and h <= cf):
			out.append(h)
	return out


func _tick_drawn(a: Agent, dt: float, minute: float, viewers: Array) -> void:
	a.t += dt
	var was := a.pos2
	if not a.held:
		_follow(a, dt, minute)
		if a.phase != PH_INDOORS:
			if a.tier != TIER_A:
				a.play_at = Vector2.ZERO
				a.aside.want = Vector2.ZERO        # he looks round no more, so he goes back to his place: the last wish held him a pace beside it for good
				a.aside.hurry = false
			elif (Engine.get_process_frames() + a.eid) % 4 == 0:
				_look_round(a)
			a.pos2 = HandBars.or_else(a.base + a.aside.step(dt), a.base)
			if a.walk == null and HandBars.barred(a.base):
				a.base = HandBars.slide(a.base, a.base, dt)      # lane DG: a wall went up round them
		a.vel = (a.pos2 - was) / dt if dt > 0.0 and a.synced and was.distance_to(a.pos2) < 1.0 else Vector2.ZERO
		a.speed_now = a.vel.length()
		if a.speed_now < 0.03:
			a.speed_now = 0.0
	else:
		a.vel = a.led
	_ground(a)
	a.dist = _dist(a, viewers)
	var want := a.tier != TIER_C and (a.phase != PH_INDOORS or a.held) and not a.elsewhere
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
	_take_tool(a)
	a.rig.position = a.pos + Vector3.UP * lift(a)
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
	a.anim.sit = &"sit_ground" if on_ground(a) else &"sit" if sits(a) else &""
	a.anim.heading = a.yaw
	var pose := a.anim.evaluate(pdt)
	pose = NpcAssembler.apply_posture(pose, a.look, a.anim.sit == &"sit", 7.0, a.rig.bearing_of(a.look))
	var loop := _busy_with(a)
	ResidentPoses.apply(pose, loop, a.t, a.rig.leg_drop_m)
	if a.ill:
		ResidentPoses.ill(pose, a.t, a.rig.held(&"weapon_r") == null)
	elif a.speed_now < 0.05 and loop == &"" and a.anim.sit == &"":
		IdleManners.apply(pose, a.look, a.t, a.rig.held(&"weapon_r") == null, a.rig.held(&"weapon_l") == null, a.rig)
	var want_head := 0.0
	if not is_nan(a.talk_look):
		want_head = clampf(wrapf(a.talk_look - a.yaw, -PI, PI), -HEAD_YAW_MAX, HEAD_YAW_MAX)
	a.head_yaw = ValleyResidents._turn(a.head_yaw, want_head, ValleyResidents.HEAD_SLEW * pdt)
	var talks := not is_nan(a.talk_look) and not ValleyResidents.planted_looks_aside and not a.rig.in_gesture()
	if absf(a.head_yaw) > 0.001 or talks:
		var h: Vector3 = pose.get(&"head", Vector3.ZERO)
		pose[&"head"] = Vector3(h.x, clampf((0.0 if talks else h.y) + a.head_yaw, -HEAD_YAW_MAX, HEAD_YAW_MAX), h.z)
	a.rig.glide(wait + dt if wait > 0.0 and not a.rig.overlooked else 0.0)
	a.rig.set_pallor(ResidentPoses.ILL_PALLOR if a.ill else 0.0)
	a.rig.set_pose(pose)
	a.draws += 1
	last_frame["posed"] = int(last_frame["posed"]) + 1


## Lane N: what his hands do where he stands: the land's work, a cry over the counter, a bowed head. &"": nothing of its own.
func _busy_with(a: Agent) -> StringName:
	if a.pose != &"":
		return a.pose
	if a.tool_held == &"lantern" and not a.ill:
		return &"lantern"                     # held up before him, walking and standing
	if a.phase == PH_WALK and a.tool_held != &"":
		return &"shoulder"
	if a.play_at != Vector2.ZERO and a.speed_now > 1.0 and a.phase == PH_AT:
		return &"run_play"
	if not is_nan(a.talk_look) and a.tool_held == &"spear" and not a.ill:
		return &"guard_talk"                 # the spear out to the side, the face kept for whoever speaks
	if a.phase != PH_AT or a.held or a.ill or a.speed_now > 0.05 or not is_nan(a.talk_look):
		return &""
	match a.place_kind:
		"field": return &"mow" if a.tool_held == &"scythe" else (&"hoe" if a.tool_held == &"hoe" else &"")
		"mourn", "rite": return &"mourn"
		"beasts": return &"sit_give"
		"yard": return (a.spots[a.entry] as Dictionary).get("does", &"")
		"post": return &"guard" if CityDay.bears(a.r, a.place_kind) != &"" else &""
		"part", "work": return StringName(String((a.spots[a.entry] as Dictionary).get("does", "")))
	return &"hawk" if at_stall(a) else &""


## A tool for whoever is at work in the fields; it is put down with the work, not carried home through the door.
func _take_tool(a: Agent) -> void:
	var want := &""
	if a.place_kind == "field" and not a.held:
		var tools: Array = VillageDay._r("field").get("tools", [])
		var si := VillageDay._season(a.town.day)
		want = StringName(String(tools[si])) if si < tools.size() else &""
	elif a.place_kind in ["part", "work"] and a.phase == PH_AT and not a.held and a.entry < a.spots.size():
		want = StringName(String((a.spots[a.entry] as Dictionary).get("tool", "")))
	elif CityDay.bears(a.r, a.place_kind) == &"spear" and a.phase != PH_INDOORS:      # the watch on its round, standing and walking
		want = &"spear"
	elif has_lantern(a):
		want = StringName(String(VillageDay._r("round")["tool"]))
	if want == a.tool_held:
		return
	if a.tool_held != &"":
		a.rig.hold(&"weapon_l" if a.tool_held == &"lantern" else &"weapon_r", null)
	a.tool_held = want
	if want == &"":
		return
	a.rig.hold(&"weapon_l" if want == &"lantern" else &"weapon_r", AiProps.make_prop(want))
	if want == &"lantern" and a.rig.held(&"weapon_l") != null:
		var glow := OmniLight3D.new()                                # as Belorgard's people carry theirs (ValleyResidents._sync_props)
		glow.name = "LanternLight"
		var li: Dictionary = VillageDay._r("round")["light"]
		glow.light_color = Color(float(li["rgb"][0]), float(li["rgb"][1]), float(li["rgb"][2]))
		glow.light_energy = float(li["energy"])
		glow.omni_range = float(li["range_m"])
		glow.shadow_enabled = false
		glow.position = Vector3(0.0, -5.5 / 16.0, 1.0 / 16.0)
		a.rig.held(&"weapon_l").add_child(glow)


## Whether `a` is out with the village's lantern now: on his round, and on the way home from it.
func has_lantern(a: Agent) -> bool:
	if CityDay.bears(a.r, a.place_kind) == &"lantern" and not a.town.ctx.has("village"):      # one of each two of a town's watch, in the dark hours
		return a.phase != PH_INDOORS and CityDay.is_night(clock.minute_f() / 60.0)
	if String(a.town.ctx.get("lantern", "")) != a.key or a.phase == PH_INDOORS or a.held and a.place_kind != "post":
		return false
	return a.place_kind == "post" or clock.minute_f() / 60.0 < float(VillageDay._r("round")["until"]) + 1.0


## Moves a drawn resident's own place (`base`) on by `dt`: along the route the clock has them on, at their walk speed,
## a little more or less by how far the clock is ahead of them; to a stand when the route ends.
func _follow(a: Agent, dt: float, minute: float) -> void:
	if _jumped or not a.synced:
		_eval(a, minute, false)
		a.base = a.pos2
		a.synced = true
		a.walk = null
		a.walk_key = -1
		var p0 := _plan(a, minute, false)
		if p0.has("route"):
			_set_out(a, p0, a.pos2 if planted == "twice" else ((p0["route"] as Dictionary)["pts"] as PackedVector2Array)[0])      # from the way's beginning: he is moved on along it, and from where he is now that stretch counted twice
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
		if plan.has("route") and a.walk_key == int(plan["key"]):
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
	a.yaw = PathWalk.turn(a.yaw, atan2(a.aside.v.x, a.aside.v.y) if a.play_at != Vector2.ZERO and a.aside.v.length_squared() > 0.25 else float(s["yaw"]), dt, 4.0)


## Starts the walk to the plan's place from where they are: along its route when it begins here (else on along the walk
## they were on and then that), straight when there is no route.
func _set_out(a: Agent, plan: Dictionary, from: Vector2) -> void:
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
	a.walk_key = int(plan.get("key", -1))
	a.walk_to = to


## Cloud WE: what the weather asks of people now (WeatherActs.shelter: &"", &"wet" or &"hard"; &"pour": wet, and it rains: nobody
## stands at a well either; WeWeatherLife.crowd_asks), from clock minute
## `minute` on. `first`: it has been so for long (a journey just opened): nobody walks for it.
func sky(asks: StringName, minute: float, first := false) -> void:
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
	var out := a.by_hour.duplicate()
	if a.town.called.has(a.key):               # somebody waits for them (call_out): to the door, ill or not, in any weather
		return out
	if a.under_roof >= 0 and not a.on_duty and (a.ill or (a.town.plague and a.idle)):
		for h in 24:            # the sick show themselves for an hour or two at noon, the children are kept in
			if not bool((a.spots[out[h]] as Dictionary)["indoors"]) and not (a.ill and asks == &"" and h >= ILL_OUT_H[0] and h < ILL_OUT_H[1]):
				out[h] = a.under_roof
	var only_well := asks == &"pour" and not a.idle          # rain on people at work: they leave the well, not the work
	if asks != &"" and a.on_duty and a.under_roof >= 0:       # the watch stands its posts in any weather, but nobody drills in a cloudburst
		for h1 in 24:
			if String((a.spots[out[h1]] as Dictionary).get("row", "")) in DrillYard.ROWS and not _braves(String((a.spots[out[h1]] as Dictionary)["sky"]), asks):
				out[h1] = a.under_roof
	if asks == &"" or a.under_roof < 0 or a.on_duty:
		return out
	for h in 24:
		var his: Dictionary = a.spots[out[h]]
		if his.has("sky") and not bool(his["indoors"]):      # the quarter's work says itself what weather it bears (QuarterDay)
			if not _braves(String(his["sky"]), asks):
				out[h] = int(a.within.get(out[h], a.under_roof))
			continue
		if asks == &"wet" and not a.idle:
			continue
		if only_well and not bool((a.spots[out[h]] as Dictionary).get("well", false)):
			continue
		var kind := String((a.spots[out[h]] as Dictionary)["kind"])
		if not bool((a.spots[out[h]] as Dictionary)["indoors"]) and kind != "queue" and not VillageDay.stays_out(kind, asks, a.r, a.town.ctx):      # hunger and a fire do not wait for the sun
			out[h] = int(a.within.get(out[h], a.under_roof))
	return out


const ILL_OUT_H := [11, 14]


## Whether work of the sort `sky` (QuarterDay's table) goes on in weather that asks `asks`.
static func _braves(sky: String, asks: StringName) -> bool:
	return sky == "any" or QuarterDay.planted == "wet" or (sky == "wet" and asks != &"hard")


## Cloud WE: who is sick in the settlement `idx` today ({}: nobody) and whether a plague is on it. They go in, or come
## out again, from where they are.
func ail(idx: int, plague: bool, sick: Dictionary) -> void:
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


static func _paces() -> Dictionary:
	var out := {}
	for age: Variant in WALK_SPEED:
		out[String(age)] = float(WALK_SPEED[age]) / NeighbourWalk.PACE_MPS
	return out


func _pace(a: Agent) -> float:
	return float(WALK_SPEED.get(a.age, 1.44)) * (ResidentPoses.ILL_PACE if a.ill else 1.0)


## What the clock says of a resident: {entry} standing there, or {entry, key, route, walked, length} on the way to it.
func _plan(a: Agent, minute: float, budgeted: bool) -> Dictionary:
	var m := fposmod(minute, 1440.0)
	var h := int(m / 60.0)
	var cur := a.hours[h]
	if a.turn >= 0.0:                             # lane N: the town's day turned: on from where they were
		var gone := fposmod(m - a.turn, 1440.0)
		if _jumped or gone >= SKY_WALK_MIN or a.turn_from == cur or a.hours[int(a.turn / 60.0)] != cur:      # (an hour that calls them elsewhere)
			a.turn = -1.0
		else:
			return _walk_plan(a, a.turn_from, cur, gone - float(a.eid % (SKY_STAGGER_MIN + 1)), budgeted)
	if sky_since >= 0.0:                          # the weather turned a while ago: in or out from where they were then
		var since := fposmod(m - sky_since, 1440.0)
		var was := a.hours_was[int(sky_since / 60.0)]
		if since < SKY_WALK_MIN and was != cur:
			return _walk_plan(a, was, cur, since - float(a.eid % (SKY_STAGGER_MIN + 1)), budgeted)
	for on in AHEAD_H if a.opens != "" or not a.prompt_h.is_empty() else 0:      # his way is longer than the time from the hour on: he is off before it
		var hn := (h + on + 1) % 24
		if a.hours[hn] == cur:
			continue
		if _in_time(a, cur, hn) and (on == 0 or hn in a.prompt_h):      # (who opens a house is due an hour before its door: he need not be out in the dead of night)
			var off := 60.0 * (h + on + 1) + sets_out(a, hn, cur, a.hours[hn], budgeted)
			if m >= off:
				return _walk_plan(a, cur, a.hours[hn], m - off, budgeted)
		break
	if a.hour_at != h:                  # asked by everyone in every frame, and another only once an hour (sky: anew)
		a.hour_at = h
		a.hour_from = _since(a.hours, h)
	var h0 := a.hour_from
	if h0 < 0:
		return {"entry": cur}
	var before := a.hours[posmod(h0 - 1, 24)]
	if h0 == int(CityDay.rules()["turn_h"]) and "lodging" in [String((a.spots[before] as Dictionary)["kind"]), String((a.spots[cur] as Dictionary)["kind"])]:
		return {"entry": cur}      # he did not come from there tonight: yesterday was another day (NeighbourWalk)
	var dep := float(h0 * 60) + (sets_out(a, h0, before, a.hours[h0], budgeted) if _in_time(a, before, h0) else float(a.stag[h0]))
	if h0 > h:
		dep -= 1440.0
	return _walk_plan(a, a.hours[posmod(h0 - 1, 24)], cur, m - dep, budgeted)


## Whether `a` has to be in time for what hour `h` calls him to from entry `from`: what he opens, or an hour of prompt_h.
static func _in_time(a: Agent, from: int, h: int) -> bool:
	return a.opens != "" and _to_open(a, from, a.hours[h]) or h in a.prompt_h and a.hours[h] != from


## Whether going from entry `from` to `to` takes `a` to the house or the stall he opens.
static func _to_open(a: Agent, from: int, to: int) -> bool:
	if from == to or String((a.spots[from] as Dictionary)["anchor"]) == String((a.spots[to] as Dictionary)["anchor"]):
		return false
	var s: Dictionary = a.spots[to]
	return int(s.get("stall", -1)) == a.stall if a.opens == "stall" else String(s["anchor"]) == a.opens


## Clock minutes from hour `h` at which `a`, who opens there, sets out from entry `from` to `to`: his own minute, or as much sooner as the way
## through the streets asks for, before the hour (below 0) if need be. His own minute while the way is not looked up yet.
func sets_out(a: Agent, h: int, from: int, to: int, budgeted: bool) -> float:
	var rt := _route(a, from, to, budgeted)
	if rt.is_empty():
		return float(a.stag[h])
	var cum: PackedFloat32Array = rt["cum"]
	var ts := clock.time_scale if clock != null else 20.0
	return minf(float(a.stag[h]), THERE_BY_MIN - cum[cum.size() - 1] / _pace(a) * ts / 60.0)


## The way from schedule entry `prev` to `cur`, `gone_min` clock minutes after setting out (below 0: not yet).
func _walk_plan(a: Agent, prev: int, cur: int, gone_min: float, budgeted: bool) -> Dictionary:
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
	return {"entry": cur, "key": prev * 1024 + cur, "route": rt, "walked": walked, "length": length}


## The hour in which the entry of hour `h` began, going back round the clock; -1 when it is the same all day.
static func _since(by_hour: PackedInt32Array, h: int) -> int:
	var h0 := h
	var back := 0
	while back < 23 and by_hour[posmod(h0 - 1, 24)] == by_hour[h]:
		h0 = posmod(h0 - 1, 24)
		back += 1
	return -1 if back >= 23 else h0


## Who is near enough to be given room: the other drawn residents and every viewer.
func _look_round(a: Agent) -> void:
	var movers: Array = _viewer_moves.duplicate()
	for o: Agent in _drawn:
		if o != a and o.tier == TIER_A and o.phase != PH_INDOORS and o.pos2.distance_squared_to(a.pos2) < 9.0:
			movers.append({"p": o.pos2, "v": o.vel, "player": false})
	var walking := a.walk != null
	a.aside.think(a.base, a.walk.dir if walking else Vector2.ZERO, a.walk.v if walking else 0.0, movers)
	if at_stall(a):                               # behind a counter nobody leaps out of a rider's way, and off his laden stall
		a.aside.want = a.aside.want.limit_length(STALL_ASIDE_M)
	elif sits(a):                                 # whoever sits, sits
		a.aside.want = Vector2.ZERO
	elif plays(a):
		_play(a)
	else:
		a.play_at = Vector2.ZERO


## A child where the grown stand and talk: on the square, on the green, before its own door.
static func plays(a: Agent) -> bool:
	return a.age == "child" and a.phase == PH_AT and a.place_kind in PLAY_AT and not a.held and not a.ill and is_nan(a.talk_look) and planted != "still_child"


## It runs to and fro beside its place, rests a little and runs again: an offset like any other (StepAside), so it is back on its own ground
## when its day calls it. Only near ones: nobody else is looked after here (TIER_A).
func _play(a: Agent) -> void:
	if a.t >= a.play_next:
		a.play_n += 1
		var u := RealmRng.draw_f01(seed_val, a.eid, RealmRng.STREAM_PPL_SCHEDULE, 800, a.play_n)
		var w := RealmRng.draw_f01(seed_val, a.eid, RealmRng.STREAM_PPL_SCHEDULE, 801, a.play_n)
		a.play_next = a.t + (1.0 + 1.4 * w if u < 0.72 else 2.0 + 3.0 * w)
		a.play_at = Vector2.ZERO
		if u < 0.72:
			var yaw := float((a.spots[a.entry] as Dictionary)["yaw"])
			var fwd := Vector2(sin(yaw), cos(yaw))                 # toward the well, the bench or the stall: never nearer to that
			var off := Vector2(fwd.y, -fwd.x) * PLAY_M * (1.0 if a.play_n % 2 == 0 else -1.0) * (0.5 + 0.5 * w) - fwd * u
			var p := a.base + off
			if not QuarterDay._in_a_house(a.town.rec, p, 0.5) and not (a.town.rec.get("centre_pieces", []) as Array).any(func(c: Dictionary) -> bool: return (c["pos"] as Vector2).distance_to(p) < 1.3):
				a.play_at = off
	if a.aside.want == Vector2.ZERO and a.play_at != Vector2.ZERO:       # (to make room for somebody goes before)
		a.aside.want = a.play_at
		a.aside.hurry = true


## Sets `a`'s body where their day has them. Only the drawn ones are set in every frame: the body of whoever sits indoors
## is still where it was last seen, or at the map's middle if it never was (a watchman there was never "near" a thief).
func stand(a: Agent) -> void:
	if not a.drawn and not a.held:
		_ground(a)


func _ground(a: Agent) -> void:
	if a.roomed.is_finite():
		a.pos2 = Vector2(a.roomed.x, a.roomed.z)
		a.pos = a.roomed
		return
	if a.pos2.distance_squared_to(a.y_at) > 0.0025:
		a.y_at = a.pos2
		a.y = ground_y(a.pos2.x, a.pos2.y, float(a.town.rec.get("ground_y", 0.0)))
		var here: Dictionary = a.spots[a.entry] if a.entry < a.spots.size() else {}
		if here.has("deck_y") and (a.pos2 - (here["apt"] as Vector2)).dot((here["pt"] as Vector2) - (here["apt"] as Vector2)) > 0.0 and a.pos2.distance_to(here["pt"]) <= (here["apt"] as Vector2).distance_to(here["pt"]):
			a.y = maxf(a.y, float(here["deck_y"]))
		for s: Dictionary in a.spots:                  # up the steps of a house on piles, and down them
			var an := String(s.get("anchor", ""))
			if an.begins_with("b:") and a.town.doors.has(an.substr(2)):
				a.y = maxf(a.y, SettlementDoors.step_y(a.town.doors[an.substr(2)], a.pos2))
	a.pos = Vector3(a.pos2.x, a.y, a.pos2.y)


func ground_y(x: float, z: float, fallback: float) -> float:
	if world != null and is_instance_valid(world) and world.has_method(&"ground_y_at"):
		return float(world.call(&"ground_y_at", x, z))
	return fallback


# ------------------------------------------------------------------ live and asleep

func _wake(tw: Town) -> void:
	_wake_begin(tw)
	_wake_some(tw, -1)


## The town's root now, its street graph and doorways on a worker (they read the plan and the grown prefabs only).
func _wake_begin(tw: Town) -> void:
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
	_build_graph(tw)
	# SETTLEMENTS.md 16: the doorways of the grown buildings (the region's kit has grown them by the time a viewer
	# is this near); a building whose prefab is not known yet keeps the planner's door.
	tw.unhung = _doors(tw, kit, tw.doors)


## Worker: the doorways as the kit has them now, into `into`; how many are the planner's guess yet (0 without a kit: they stay so).
func _doors(tw: Town, kit: Object, into: Dictionary) -> int:
	var guessed := 0
	for dr: Dictionary in SettlementDoors.doors_of(_design, tw.rec, kit):
		into[String(dr["id"])] = dr
		guessed += int(String(dr["source"]) != "prefab")
	return guessed if is_instance_valid(kit) else 0


## A town that woke while its houses were still growing had the planner's doors for good, up to two metres beside the doorway: they
## are asked again until no more come, and its people's places laid out by them.
func _hang_doors(tw: Town, dt: float) -> void:
	if tw.door_task < 0:
		tw.door_wait -= dt
		if tw.door_wait > 0.0:
			return
		tw.door_wait = DOORS_S
		tw.new_doors = {}
		if not _threads():
			_ask_doors(tw, _kit(), tw.new_doors)
		else:
			tw.door_task = WorkerThreadPool.add_task(_ask_doors.bind(tw, _kit(), tw.new_doors), false, "a town's doorways")
			return
	elif not WorkerThreadPool.is_task_completed(tw.door_task) or tw.lay_task >= 0:
		return
	else:
		WorkerThreadPool.wait_for_task_completion(tw.door_task)
		tw.door_task = -1
	var left: int = int(tw.new_doors.get("", tw.unhung))
	tw.new_doors.erase("")
	if left >= tw.unhung:
		return
	tw.unhung = left
	tw.doors = tw.new_doors
	tw.anchors.clear()                 # the ways begin and end at the doors
	tw.trees.clear()
	tw.day_asked += 1


func _ask_doors(tw: Town, kit: Object, into: Dictionary) -> void:
	var left := _doors(tw, kit, into)
	into[""] = left


## The residents, from where the last call left off, for at most `budget_us` (-1: all of them, waiting for the worker).
## True once the town is live.
func _wake_some(tw: Town, budget_us: int) -> bool:
	if tw.wake_task >= 0:
		if budget_us >= 0 and not WorkerThreadPool.is_task_completed(tw.wake_task):
			return false
		WorkerThreadPool.wait_for_task_completion(tw.wake_task)
		tw.wake_task = -1
	var t0 := Time.get_ticks_usec()
	var rec := tw.rec
	var bmap := tw.wake_pieces
	tw.pieces = bmap
	var pieces: Array = rec.get("centre_pieces", [])
	var ent := RealmRng.hash_string(String(rec["id"])) % 100000
	for ri in range(tw.agents.size(), (tw.cast["residents"] as Array).size()):
		if budget_us >= 0 and Time.get_ticks_usec() - t0 >= budget_us:
			return false
		var r: Dictionary = tw.cast["residents"][ri]
		var a := Agent.new()
		a.town = tw
		a.r = r
		a.ri = ri
		a.stall = int(tw.keeps.get(ri, -1))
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
		a.on_duty = String(r.get("role", "")) in ON_DUTY or r.has("watch") or r.has("visitor")
		a.idle = String(r.get("work", "")) == "" or a.age == "child"
		a.ill = tw.sick.has(a.key)
		a.hours = _hours_under(a, sky_asks)
		a.hours_was = _hours_under(a, sky_asked)
		a.hour_at = -1
		_at(a, a.hours[int(fposmod(clock.minute_f(), 1440.0) / 60.0)])
		tw.agents.append(a)
		tw.by_key[a.key] = a
		if visuals and not r.has("visitor"):      # a villager is dressed when he comes (_build_rig)
			_rigs.request(_rig_id(a), _look_person(a), _look_ctx(a))
	if _lay_due(tw) and not _lay_look(tw, budget_us < 0):      # lane N: the town's day before anybody is seen
		return false
	for a2: Agent in tw.agents:
		if a2.day_rev != tw.day_rev:
			_lay_day(a2, clock.minute_f(), false)
			_at(a2, a2.hours[int(fposmod(clock.minute_f(), 1440.0) / 60.0)])
	tw.waking = false
	tw.wake_pieces = {}
	tw.live = true
	return true


func _sleep(tw: Town) -> void:
	if not tw.live and not tw.waking:
		return
	if tw.wake_task >= 0:
		WorkerThreadPool.wait_for_task_completion(tw.wake_task)
		tw.wake_task = -1
	if tw.lay_task >= 0:
		WorkerThreadPool.wait_for_task_completion(tw.lay_task)
		tw.lay_task = -1
	if tw.door_task >= 0:
		WorkerThreadPool.wait_for_task_completion(tw.door_task)
		tw.door_task = -1
	tw.unhung = 0
	tw.laid = []
	tw.laying = []
	tw.lay_rev = 0                 # to be laid out again when they wake
	tw.waking = false
	tw.wake_pieces = {}
	tw.live = false
	for a: Agent in tw.agents:
		if _rigs != null:
			_rigs.forget(_rig_id(a))
		a.rig = null
		a.anim = null
		a.look = null
		a.town = null
	tw.agents.clear()
	for b: Variant in tw.boards.values():
		if is_instance_valid(b):
			(b as SettlementStall).lay(false)
	tw.boards.clear()
	tw.stood.clear()
	tw.pieces = {}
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
	for q: Vector2 in tw.stood.get(anchor, []):
		if q.distance_to(pt) < 0.85:
			return false
	return true


func _stand(tw: Town, anchor: String, pt: Vector2) -> void:
	(tw.stood.get_or_add(anchor, []) as Array).append(pt)


## Where a resident is for a schedule entry: {anchor, pt, yaw, indoors, kind}.
func _spot(tw: Town, a: Agent, ri: int, kind: String, id: String, bmap: Dictionary, pieces: Array, i: int) -> Dictionary:
	var c: Vector2 = tw.rec["pos"]
	var ent := RealmRng.hash_string(String(tw.rec["id"])) % 100000
	if kind == "centre" and tw.keeps.has(ri) and id == SettlementStall.TYPE:      # lane N: behind the counter of his own stall
		var own: int = tw.keeps[ri]
		var turn := float(int(pieces[own].get("rot", 0))) * PI * 0.5
		if pieces[own].has("dir"):                             # it stands along its square, whichever way that lies
			turn = atan2((pieces[own]["dir"] as Vector2).x, (pieces[own]["dir"] as Vector2).y)
		var sp: Vector2 = pieces[own]["pos"]
		var at := func(l: Vector2) -> Vector2:
			var w := Basis(Vector3.UP, turn) * Vector3(l.x, 0.0, l.y)
			return sp + Vector2(w.x, w.z)
		var in_by: Vector2 = at.call(SettlementStall.BEHIND)
		return {"anchor": "stall:%d" % own, "apt": in_by, "pt": at.call(SettlementStall.KEEP_AT), "via": [in_by], "yaw": turn, "indoors": false, "kind": kind, "stall": own}
	if kind == "centre" and id == BENCH:
		var kept: Array = tw.ctx.get("seats", [])  # the old who are always there have their places kept, or in a large village others hold them who come later
		var his := kept.has(ri) or planted == "no_place_kept"
		var seat := 0
		for pi0 in pieces.size():                 # a bench with a free place: he sits, and looks where it looks
			if String(pieces[pi0]["type"]) != BENCH or planted == "standing":
				continue
			var bt := float(int(pieces[pi0].get("rot", 0))) * PI * 0.5
			for bx: float in BENCH_X:
				seat += 1
				if seat <= kept.size() and not his:
					continue
				var bp0: Vector2 = pieces[pi0]["pos"]
				var sit3 := Basis(Vector3.UP, bt) * Vector3(bx, 0.0, BENCH_Z)
				var in3 := Basis(Vector3.UP, bt) * Vector3(bx, 0.0, 0.9)
				var sp0 := bp0 + Vector2(sit3.x, sit3.z)
				if _room(tw, "bench:%d" % pi0, sp0):
					_stand(tw, "bench:%d" % pi0, sp0)
					var before := bp0 + Vector2(in3.x, in3.z)
					return {"anchor": "piece:%d" % pi0, "apt": bp0, "pt": sp0, "via": [before], "yaw": bt, "indoors": false, "kind": kind, "sit": true}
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
				if _room(tw, "piece:%d" % pick, pt) and not QuarterDay._in_a_house(tw.rec, pt, 0.3):      # (a common thing may stand near a wall)
					break
				di = (di + 5) % (dirs.size() * 2)
				d = dirs[di >> 1] if di % 2 == 0 else (dirs[di >> 1] + dirs[((di >> 1) + 1) % dirs.size()]).normalized()
				pt = pp + d * (1.5 + fmod(rad - 1.5 + float(turn) * 0.9, 3.5))
			_stand(tw, "piece:%d" % pick, pt)
			return {"anchor": "piece:%d" % pick, "apt": pp, "pt": pt, "yaw": atan2(-d.x, -d.y), "indoors": false, "kind": kind, "well": id in WELLS}
		return {"anchor": "centre", "apt": c, "pt": c, "yaw": 0.0, "indoors": false, "kind": kind}
	if kind == "field":                     # lane N: a strip of his own in the field, along its longer side
		var fs: Array = tw.rec.get("fields", [])
		var fr: Rect2 = (fs[int(id)] as Rect2).grow(-1.2) if int(id) < fs.size() else Rect2(c, Vector2.ZERO)
		var long_x := fr.size.x >= fr.size.y
		var u0 := RealmRng.draw_f01(seed_val, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, 500 + i, 0)
		var v0 := RealmRng.draw_f01(seed_val, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, 600 + i, 0)
		var mid := fr.get_center()
		var fp := mid
		for turn4 in 16:
			fp = fr.position + fr.size * Vector2(fposmod(u0 + turn4 * 0.31, 1.0), fposmod(v0 + turn4 * 0.19, 1.0))
			# not in the scarecrow or the rick, which stand in the middle, nor on another's strip
			if (fr.size == Vector2.ZERO or fp.distance_to(mid) > 2.6) and _room(tw, "field:" + id, fp) and _room(tw, "field:" + id, fp + Vector2(0.8, 0.8)):
				break
		_stand(tw, "field:" + id, fp)
		var edge := fr.grow(1.0)
		var by := c.clamp(edge.position, edge.end)       # in at the side that looks to the place
		var to_row := 0.0 if v0 < 0.5 else PI
		return {"anchor": "field:" + id, "apt": by, "pt": fp, "yaw": to_row + (PI * 0.5 if long_x else 0.0), "indoors": false, "kind": kind}
	if kind == "abroad" or kind == "lodging":      # in the next place: by the roads to its middle, and through its streets to where his errand is
		return _abroad(tw, ri, kind, id)
	if kind == "meal":                      # at the edge of the field, a few steps from each other, looking over it
		var ms: Array = tw.rec.get("fields", [])
		var mr: Rect2 = ms[int(id)] if int(id) < ms.size() else Rect2(c, Vector2.ZERO)
		var side0 := c.clamp(mr.position, mr.end)
		var along := Vector2(1, 0) if side0.y <= mr.position.y or side0.y >= mr.end.y else Vector2(0, 1)
		var kn2 := (tw.stood.get_or_add("meal:" + id, []) as Array).size()
		var ep := side0 + along * (0.9 * float((kn2 + 1) >> 1) * (1.0 if kn2 % 2 == 0 else -1.0))
		ep = ep.clamp(mr.position, mr.end)
		_stand(tw, "meal:" + id, ep)
		var over := (mr.get_center() - ep).normalized()
		return {"anchor": "field:" + id, "apt": side0, "pt": ep, "yaw": atan2(over.x, over.y), "indoors": false, "kind": kind}
	if kind == "beasts" and int(id) < (tw.ctx.get("herds", []) as Array).size():      # at the side of the pen, looking in
		var hd: Dictionary = tw.ctx["herds"][int(id)]
		var hc: Vector2 = hd["at"]
		var toward := (c - hc).normalized() if c.distance_to(hc) > float(hd["radius"]) + 1.0 else Vector2(0, 1)
		var bp := hc + toward * (float(hd["radius"]) + 0.6)
		for turn5 in 16:
			var dn := toward.rotated((TAU / 16.0) * float((turn5 + 1) >> 1) * (1.0 if turn5 % 2 == 0 else -1.0))
			bp = hc + dn * (float(hd["radius"]) + 0.6)
			if _room(tw, "beasts:" + id, bp) and not (tw.rec["buildings"] as Array).any(func(bb: Dictionary) -> bool: return Rect2((bb["pos"] as Vector2) - (bb["half"] as Vector2), (bb["half"] as Vector2) * 2.0).grow(0.4).has_point(bp)):
				break
		_stand(tw, "beasts:" + id, bp)
		var inw := hc - bp
		return {"anchor": "beasts:" + id, "apt": bp, "pt": bp, "yaw": atan2(inw.x, inw.y), "indoors": false, "kind": kind}
	if kind == "yard" and int(id) < (tw.ctx.get("yards", []) as Array).size():      # round the quarter's working thing, where no house stands
		var yd: Dictionary = tw.ctx["yards"][int(id)]
		var yr := VillageDay._r("yard")
		var ya: Vector2 = yd["at"]
		# So many have something to do there; the others go to the houses that need a hand. At a well one draws, the others wait.
		var at_well := (tw.rec.get("centre_pieces", []) as Array).any(func(p7: Dictionary) -> bool: return String(p7["type"]) in WELLS and (p7["pos"] as Vector2).distance_to(ya) < 2.0)
		var hands: Array = tw.stood.get_or_add("hands:" + id, [])
		if not (ri in hands):
			var works: Array = tw.ctx.get("works", [])
			if hands.size() >= (YARD_WELL_MOST if at_well else YARD_MOST) and not works.is_empty() and planted != "crowded_yard":
				return _spot(tw, a, ri, "work", String(works[posmod(ri, works.size())]), bmap, pieces, i)
			hands.append(ri)
		var yf: Vector2 = (yd["face"] as Vector2).normalized() if (yd["face"] as Vector2).length() > 0.1 else Vector2(0, 1)
		var turn0 := RealmRng.draw_int_range(seed_val, ent * 1000 + ri, RealmRng.STREAM_PPL_SCHEDULE, 700 + i, 0, 0, 7)
		var yp := ya
		for turn6 in 24:
			var k6 := turn0 + turn6
			# (by the water on the landward side only)
			var out6 := (-yf).rotated((float(k6 % 8) - 3.5) / 8.0 * PI) if bool(yd["water"]) else yf.rotated(float(k6 % 8) / 8.0 * TAU)
			yp = ya + out6 * lerpf(float(yr["from_m"]), float(yr["to_m"]), float(k6 % 3) * 0.5)
			if _room(tw, "yard:" + id, yp) and not (tw.ctx.get("parts", []) as Array).any(func(p7: Dictionary) -> bool: return p7.has("pt") and (p7["pt"] as Vector2).distance_to(yp) < 0.9) and not (tw.rec["buildings"] as Array).any(func(b6: Dictionary) -> bool: return Rect2((b6["pos"] as Vector2) - (b6["half"] as Vector2), (b6["half"] as Vector2) * 2.0).grow(0.4).has_point(yp)) \
					and not (tw.rec.get("centre_pieces", []) as Array).any(func(p6: Dictionary) -> bool: return (p6["pos"] as Vector2).distance_to(yp) < 1.1):
				break
		_stand(tw, "yard:" + id, yp)
		var to_it := ya - yp
		return {"anchor": "yard:" + id, "apt": yp, "pt": yp, "yaw": atan2(to_it.x, to_it.y), "indoors": false, "kind": kind,
			"does": &"" if at_well and hands.find(ri) > 0 else YARD_DOES[hands.find(ri) % YARD_DOES.size()]}
	if kind == "part" and int(id) < (tw.ctx.get("parts", []) as Array).size():      # lane N: what a quarter lives by (QuarterDay)
		var pt0: Dictionary = tw.ctx["parts"][int(id)]
		var own0 := {"sky": pt0["sky"], "does": pt0["does"], "tool": pt0["tool"], "row": pt0["row"]}
		if pt0.has("ref"):
			return _spot(tw, a, ri, String(pt0["ref"][0]), String(pt0["ref"][1]), bmap, pieces, i).merged(own0).merged({"kind": kind}, true)
		return pt0.merged(own0, true).merged({"anchor": String(pt0.get("anchor", "part:" + id)), "indoors": false, "kind": kind}, true)
	if kind == "core":                    # and what a hamlet has in its village
		return _in_core(tw, ri, id)
	if kind == "mourn" or kind == "rite" or kind == "wedding":   # lane N: they stand in a half ring before the holy house, or round the middle of the green
		var hb: Dictionary = bmap.get(id, {})
		var m0: Vector2 = c if hb.is_empty() else hb["door"]
		var face := Vector2(0, 1) if hb.is_empty() else (m0 - Vector2(hb["pos"])).normalized()
		var kn := (tw.stood.get_or_add("mourn", []) as Array).size()
		var ring := kn / 9
		var ang := (float(kn % 9) - 4.0) / 4.5 * PI * 0.5
		var md := face.rotated(ang)
		var mp := m0 + md * (3.0 + 1.1 * ring)
		_stand(tw, "mourn", mp)
		return {"anchor": "b:" + id if not hb.is_empty() else "centre", "apt": m0, "pt": mp, "yaw": atan2(-md.x, -md.y), "indoors": false, "kind": kind}
	if kind == "lost":                      # nowhere to be met: out of the picture where he is, never on the square
		var lb: Dictionary = bmap.get(id, {})
		var lp: Vector2 = c if lb.is_empty() else lb["door"]
		return {"anchor": "centre" if lb.is_empty() else "b:" + id, "apt": lp, "pt": lp, "yaw": 0.0, "indoors": true, "kind": kind}
	if kind == "post" or kind == "away":
		return _post(tw, a, ri, kind, id, bmap, pieces, i)
	var b: Dictionary = bmap.get(id, {})
	if b.is_empty():
		return {"anchor": "centre", "apt": c, "pt": c, "yaw": 0.0, "indoors": false, "kind": kind}
	var door: Vector2 = b["door"]
	if kind == "work" and (String(b.get("role", "")) == "work" or (tw.ctx.get("shops", {}) as Dictionary).has(id)):
		var hands := CityDay.hands_at(tw.ctx, id, tw.cast["residents"][ri] if ri < (tw.cast.get("residents", []) as Array).size() else {})
		if hands.has("pt") and _room(tw, "b:" + id, hands["pt"]):
			_stand(tw, "b:" + id, hands["pt"])
			return hands.merged({"anchor": "b:" + id, "apt": door, "indoors": false, "kind": kind})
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
		return {"anchor": "b:" + id, "apt": door, "pt": pt, "yaw": atan2(-out.x, -out.y), "indoors": false, "kind": kind, "does": hands.get("does", ""), "tool": hands.get("tool", "")}
	if kind == "step":                      # lane N: before his own door, where a small child plays
		var sf := door - Vector2(b["pos"])
		sf = sf.normalized() if sf.length() > 0.01 else Vector2(0, 1)
		var sn := (tw.stood.get_or_add("step:" + id, []) as Array).size()
		var sp1 := door + sf * 1.9 + Vector2(-sf.y, sf.x) * (1.2 * float((sn + 1) >> 1) * (1.0 if sn % 2 == 0 else -1.0) + 0.9)
		_stand(tw, "step:" + id, sp1)
		return {"anchor": "b:" + id, "apt": door, "pt": sp1, "yaw": atan2(sf.x, sf.y), "indoors": false, "kind": kind}
	if kind == "queue":                     # lane N: in line along the front of the house, the first at the door
		var fro := door - Vector2(b["pos"])
		fro = fro.normalized() if fro.length() > 0.01 else Vector2(0, 1)
		var al := Vector2(-fro.y, fro.x)
		var n := (tw.stood.get_or_add("q:" + id, []) as Array).size()
		var qp := door + fro * (1.3 + 0.25 * float(n % 2)) + al * (float(n) * float(CityDay._r("queue").get("gap_m", 0.8)))
		_stand(tw, "q:" + id, qp)
		var look := -al if n > 0 else -fro
		return {"anchor": "b:" + id, "apt": door, "pt": qp, "yaw": atan2(look.x, look.y), "indoors": false, "kind": kind}
	var dr: Dictionary = tw.doors.get(id, {})
	if String(dr.get("source", "")) == "prefab":
		# In by the doorway: up to the step before it, then onto its threshold, where the resident is last drawn.
		var o3: Vector3 = dr["outside"]
		var t3: Vector3 = dr["threshold"]
		var od: Vector3 = dr["out_dir"]
		return {"anchor": "b:" + id, "apt": Vector2(o3.x, o3.z), "pt": Vector2(t3.x, t3.z), "via": [Vector2(o3.x, o3.z)],
			"yaw": atan2(-od.x, -od.z), "indoors": true, "kind": kind}
	return {"anchor": "b:" + id, "apt": door, "pt": door, "yaw": 0.0, "indoors": true, "kind": kind}


## Where one of `tw` stands ("abroad") or sleeps ("lodging") who has walked to another place on the errand `id`, and his way there; `inner`:
## the end of it, from that place's middle. The other place may be asleep: its streets and doors are laid here for him, as its own people
## would have them. On a worker like the rest of a day.
func _abroad(tw: Town, ri: int, kind: String, id: String) -> Dictionary:
	var row := {}
	for w: Dictionary in tw.walks.values():
		if String(w["key"]) == id:
			row = w
	var c: Vector2 = tw.rec["pos"]
	var out := {"anchor": "%s:%s" % [kind, id], "apt": c, "pt": c, "yaw": 0.0, "indoors": true, "kind": kind}
	if row.is_empty():
		return out
	var by: Array = Array(row["way"] as PackedVector2Array)
	out["indoors"] = kind == "lodging"
	if int(row["to"]) == NeighbourWalk.HOME:
		var hc: Dictionary = NeighbourWalk.cfg()["home"]
		var zones: Dictionary = BelorgardPlaces.data()["zones"]
		var slots: Array = hc["slots"]
		var from: Array = [hc["zone"], hc["anchor"], hc["off_m"]] if kind == "abroad" else hc["bed"]
		var zone: Dictionary = zones[String(from[0])]
		var k := int(slots[(tw.idx + ri) % slots.size()]) if kind == "abroad" else 0
		out["pt"] = AiData.v2(zone["pos"]) + AiData.v2((zone["anchors"][String(from[1])] as Array)[k]) + Vector2(0.0, float(from[2]))
		out["yaw"] = PI
		out["via"] = by
		out["inner"] = []
		return out
	var there := Town.new()
	there.rec = (towns[int(row["to"])] as Town).rec
	there.live = true
	_build_graph(there)
	var bmap := {}
	for b: Dictionary in there.rec["buildings"]:
		bmap[String(b["id"])] = b
	var s: Dictionary
	if kind == "lodging":
		s = _spot(there, null, 50000 + ri, CityDay.INN, String(row["bed"]), bmap, [], 0)
	else:
		there.ctx = {"shops": {String(row["place"][1]): "work"}}
		s = _spot(there, null, 50000 + ri, String(row["place"][0]), String(row["place"][1]), bmap, there.rec.get("centre_pieces", []), 0)
	var inner: Array = Array(way(there, by[by.size() - 1], s["apt"]))
	out["pt"] = s["pt"]
	out["yaw"] = s["yaw"]
	out["via"] = by + inner
	out["inner"] = inner
	return out


## The streets of `ct` with nobody in them, to find a way by and to stand in. The graph is laid once and shared; what is written goes into the new one.
func _lanes_of(ct: Town) -> Town:
	_lanes_lock.lock()
	if not ct.lanes is Town:
		var g := Town.new()
		g.rec = ct.rec
		_build_graph(g)
		for b: Dictionary in g.rec["buildings"]:
			g.pieces[String(b["id"])] = b
		ct.lanes = g
	_lanes_lock.unlock()
	var out := Town.new()
	out.rec = ct.rec
	out.doors = ct.doors
	out.live = true
	out.pieces = ct.lanes.pieces
	out.nodes = ct.lanes.nodes
	out.adj = ct.lanes.adj
	out.wts = ct.lanes.wts
	out.segs = ct.lanes.segs
	return out


## Lane N: the settlement a hamlet belongs to (rec.of), null when it stands alone.
func core_of(tw: Town) -> Town:
	var of := String(tw.rec.get("of", ""))
	for t: Town in towns:
		if of != "" and String(t.rec.get("hamlet_id", "")) == of:
			return t
	return null


## Its knot in the country's roads.
func _node_of(tw: Town) -> String:
	for h: Dictionary in (_design as RegionDesign).plan.get("hamlets", []):
		if String(h["id"]) == String(tw.rec.get("hamlet_id", "")):
			return String(h.get("node", h["id"]))
	return ""


## Metres through the lanes from the inn of `tw` to each of its houses, by house: a round or a crooked lane is no straight line.
func _inn_ways(tw: Town) -> Dictionary:
	var tap := VillageDay.tap_of(tw.cast)
	var out := {}
	if tap == "" or tw.nodes.is_empty():
		return out
	var tree := {}
	var from := {}
	for pass_: int in 2:
		for b: Dictionary in tw.rec["buildings"]:
			if (String(b["id"]) == tap) != (pass_ == 0):
				continue
			var d: Dictionary = tw.doors.get(String(b["id"]), {})
			var o: Vector2 = Vector2((d["outside"] as Vector3).x, (d["outside"] as Vector3).z) if d.has("outside") else b["pos"]
			var an := _anchor(tw, "way_in:" + String(b["id"]), o)
			if pass_ == 0:
				from = an
				tree = _search(tw, an)
			elif not tree.is_empty():
				var p := _path_between(tw, from, an, tree)
				var l := o.distance_to(an["q"]) + (from["pt"] as Vector2).distance_to(from["q"])
				for i in range(1, p.size()):
					l += p[i].distance_to(p[i - 1])
				out[String(b["id"])] = l
	return out


## What VillageDay.context is told of a place beside its own record.
## `walked`: with the true ways to its inn, which only a place that is awake knows; the errands to the next places are laid out for all at once and
## must be the same whoever is awake, so they go without.
func day_opts(tw: Town, walked := true) -> Dictionary:
	var c := core_of(tw)
	return {"core": {"rec": c.rec, "cast": c.cast, "way": tw.way_home} if c is Town else {}, "land": QuarterDay.land_of(_design) if _design is RegionDesign and QuarterDay.has_day(tw.rec) else Callable(), "mpm": _walk_mpm(), "paces": PACES, "ways": _inn_ways(tw) if walked else {}}


## Where one of a hamlet is in the village it belongs to (QuarterDay's "core"), and his way there: from the middle of the one to the middle of
## the other, and through its streets, as its own people would go. On a worker like the rest of a day; the village may be asleep.
func _in_core(tw: Town, ri: int, what: String) -> Dictionary:
	var c: Vector2 = tw.rec["pos"]
	var pa: Dictionary = tw.ctx.get("core", {})
	var home := {"anchor": "centre", "apt": c, "pt": c, "yaw": 0.0, "indoors": true, "kind": "core"}
	var ct := core_of(tw)
	if pa.is_empty() or not ct is Town:
		return home
	if not tw.village is Town:
		tw.village = _lanes_of(ct)
	var there := tw.village
	var bmap := there.pieces
	var pieces: Array = there.rec.get("centre_pieces", [])
	# Its own people stand there already: the hamlet's stand behind them, each beside the next of his own.
	var mine: Array = tw.stood.get_or_add("core:" + what, [])
	var kind := "centre"
	var id := String(pa["green"])
	match what:
		"tap":
			kind = CityDay.INN
			id = String(pa["tap"])
		"stall": id = SettlementStall.TYPE
		"rite":
			kind = "rite"
			id = String(pa["holy"])
			for k in int(ceilf(float(pa["folk"]) * 0.75 / 9.0)) * 9 + mine.size():
				_stand(there, "mourn", Vector2(INF, INF))
	if kind == "centre":
		for pi in pieces.size():
			for q: Vector2 in mine:
				_stand(there, "piece:%d" % pi, q)
	var s := _spot(there, null, 50000 + tw.idx * 1000 + ri, kind, id, bmap, pieces, 0)
	mine.append(s["pt"])
	var by: Array = Array(pa["way"] as PackedVector2Array)
	var inner: Array = Array(way(there, by[by.size() - 1], s["apt"])) + (s.get("via", []) as Array)
	return {"anchor": "core:" + what, "apt": c, "pt": s["pt"], "yaw": s["yaw"], "via": by + inner, "inner": inner, "inner_of": "core", "indoors": s["indoors"], "kind": "core",
		"what": what, "in": String(ct.rec["id"]), "house": id if bmap.has(id) else ""}


## Lane N: where one of the watch stands ("gate:<i>" just inside it, "b:<building>" before its door, "square"), and the place down
## the road from gate <i> where a villager comes into the picture and leaves it.
func _post(tw: Town, a: Agent, ri: int, kind: String, id: String, bmap: Dictionary, pieces: Array, i: int) -> Dictionary:
	var c: Vector2 = tw.rec["pos"]
	var side := 1.1 * (1.0 if ri % 2 == 0 else -1.0)
	if id.begins_with("b:") and bmap.has(id.substr(2)):
		var b: Dictionary = bmap[id.substr(2)]
		var door: Vector2 = b["door"]
		var out := (door - Vector2(b["pos"])).normalized()
		return {"anchor": id, "apt": door, "pt": door + out * 2.6 + Vector2(-out.y, out.x) * side, "yaw": atan2(out.x, out.y), "indoors": false, "kind": kind}
	var gates := CityDay.gates_of(tw.rec)
	var gi := int(id.trim_prefix("gate:")) if id != "square" else -1
	if gi < 0 or gi >= gates.size():
		if not pieces.is_empty():
			return _spot(tw, a, ri, "centre", String(pieces[0]["type"]), bmap, pieces, i)
		return {"anchor": "centre", "apt": c, "pt": c, "yaw": 0.0, "indoors": false, "kind": kind}
	var gp: Vector2 = gates[gi]["pos"]
	var to_c := (c - gp).normalized()
	var lat := Vector2(-to_c.y, to_c.x)
	var inner := gp + to_c * 3.0
	if kind == "post":
		return {"anchor": "gate:%d" % gi, "apt": inner, "pt": gp + to_c * 3.4 + lat * (side * 2.0), "yaw": atan2(-to_c.x, -to_c.y), "indoors": false, "kind": kind}
	var road := _road_out(tw, gi, gp, -to_c)
	var via: Array = road.duplicate()
	via.resize(maxi(0, via.size() - 1))
	return {"anchor": "gate:%d" % gi, "apt": inner, "pt": road[road.size() - 1], "via": [gp] + via, "yaw": atan2(to_c.x, to_c.y), "indoors": true, "kind": kind}


## The road outside gate `gi`, from the gate outward for market.road_m metres (straight out where the plan has none).
func _road_out(tw: Town, gi: int, gp: Vector2, out: Vector2) -> Array:
	if tw.arms.has(gi):
		return tw.arms[gi]
	var far := float(CityDay._r("market").get("road_m", 48.0))
	var way: Array = [gp + out * far]
	var pl: Variant = _design.get(&"plan") if is_instance_valid(_design) else null
	var best := 8.0
	for hm: Dictionary in ((pl as Dictionary).get("hamlets", []) as Array) if pl is Dictionary else []:
		if String(hm.get("id", "")) != String(tw.rec.get("hamlet_id", "?")):
			continue
		for arm: Dictionary in SettlementPlanner.road_arms(_design as RegionDesign, hm):
			var pts: PackedVector2Array = arm["points"]
			var at := 0
			var near := INF
			for k in pts.size():
				if pts[k].distance_to(gp) < near:
					near = pts[k].distance_to(gp)
					at = k
			if near >= best or at >= pts.size() - 1:
				continue
			best = near
			way = []
			var gone := 0.0
			var last := gp
			for k2 in range(at + 1, pts.size()):
				var p := pts[k2]
				if p.distance_to(gp) < 2.0:
					continue
				var step := last.distance_to(p)
				if gone + step >= far:
					way.append(last.lerp(p, (far - gone) / maxf(step, 0.001)))
					break
				way.append(p)
				gone += step
				last = p
	if way.is_empty():
		way = [gp + out * far]
	tw.arms[gi] = way
	return way


## The region's grown prefabs (RegionPager.sites_kit), or null (tests, region without a kit).
func _kit() -> Object:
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
	var s: Dictionary = a.spots[e]
	a.pos2 = s["pt"]
	a.yaw = float(s["yaw"])
	a.phase = PH_INDOORS if bool(s["indoors"]) else PH_AT
	a.entry = e
	a.place_kind = String(s["kind"])


## The walk from schedule entry `from` to `to`: spot, the street from the anchor, the graph, the street to the next
## anchor, the spot. {} while the search waits for budget.
func _route(a: Agent, from: int, to: int, budgeted: bool) -> Dictionary:
	var k := from * 1024 + to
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
	var both := sa.has("inner") and sb.has("inner") and String(sa.get("inner_of", "")) == String(sb.get("inner_of", ""))      # from the one to the other within the place he has walked to
	var back: Array = (sa["inner" if both else "via"] as Array).duplicate() if both or sa.has("via") else []
	back.reverse()                               # out by the way he would come in
	for p: Vector2 in back + (sb["inner"] as Array if both else Array(mid) + (sb.get("via", []) as Array)):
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
	tw.nodes.append(p)
	tw.adj.append(PackedInt32Array())
	tw.wts.append(PackedFloat32Array())
	return tw.nodes.size() - 1


## (No `as` before a write: (x as PackedInt32Array).append() fills a copy, and the net had no edges; tools/copy_write_lint.)
func _link(tw: Town, i: int, j: int) -> void:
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
	var c: Vector2 = tw.rec["pos"]
	var centre := _add_node(tw, c)
	var street_of := PackedInt32Array([-1])
	var hws := PackedFloat32Array([0.0])
	var streets: Array = tw.rec.get("streets", [])
	for si in streets.size():
		var pts: PackedVector2Array = streets[si]["points"]
		var hw := float(streets[si].get("half_width", 1.5))
		var last := -1
		var first := -1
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
			if i == 0:
				first = n
			last = n
		# A lane that goes round ends where it began: closed there too. (Its ends were two knots on one spot and no way between them: whoever lived
		# fifty metres off along the ring went the other way about, two hundred.)
		if pts.size() > 2 and pts[0].distance_to(pts[pts.size() - 1]) < 0.5 and planted != "open_ring":
			_link(tw, first, last)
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
	return "settlement:" + a.key + ("#%d" % int(a.r["gen"]) if int(a.r.get("gen", 0)) != 0 else "")


func _wealth_of(a: Agent) -> StringName:
	return WEALTH_LOOK[clampi(int(a.r.get("standing", a.town.rec.get("wealth", 1))), 0, 3)]


func _look_person(a: Agent) -> Dictionary:
	var rec := a.town.rec
	var role := String(a.r.get("role", "commoner"))
	var pseed := world_seed * 7919 + (a.eid & 0xFFFFFF)
	var strict := LookKnobs.num(_look_k(), "strict")
	if strict < 1.0 and float((a.eid * 2654435761) & 0xFFFF) / 65536.0 >= strict:
		# people.uniqueness_strictness under 1: this one is let look like others, one of three faces the place has.
		pseed = world_seed * 7919 + (absi(RealmRng.hash_string(String(rec.get("id", "")))) & 0xFFFF) + (a.eid & 0x3FF) % 3
	var gen := int(a.r.get("gen", 0))            # cloud U: who came after one that was killed has a face of their own (LandDead)
	return {
		named = a.key if gen == 0 else "",
		person_seed = pseed + gen * 104729,
		lineage_seed = (AiData.key_id(String(a.r.get("household", a.r.get("home", "")))) & 0xFFFF) + 1,
		culture = StringName(String(rec.get("culture", "hearthfolk"))),
		role = StringName(String(a.r.get("calling", LOOK_ROLE.get(role, role)))),
		wealth = _wealth_of(a),
		sex = StringName(String(a.r.get("sex", "m"))),
		age_band = StringName(a.age),
	}


func _look_ctx(a: Agent) -> Dictionary:
	var rec := a.town.rec
	return {culture = StringName(String(rec.get("culture", "hearthfolk"))), wealth = _wealth_of(a),
		variety = LookKnobs.num(_look_k(), "variety"), gore = "off"}


## The journey's look rules (LookKnobs) from the country's design, {} without one.
func _look_k() -> Dictionary:
	return LookKnobs.of_design(_design)


func _build_rig(a: Agent) -> void:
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
	a.tool_held = &""
	a.anim = RigAnimator.new(_style).fit(rig)
	a.anim.walk = WalkStyle.of(a.look, a.eid)
	a.anim.on_floor = true
	a.anim.ready = false
	a.pose_accum = float(a.eid % 6) * 0.016


# ------------------------------------------------------------------ queries (talk, tests, director)

## The live settlement whose residents include `key` (or null).
func town_of(key: String) -> Town:
	for tw: Town in towns:
		if tw.live and tw.by_key.has(key):
			return tw
	return null


func agent(key: String) -> Agent:
	var tw := town_of(key)
	return tw.by_key[key] as Agent if tw != null else null


## Residents drawn now (the ones a player can walk up to).
func drawn_agents() -> Array:
	var out: Array = []
	for a: Agent in _drawn:
		if a.drawn:
			out.append(a)
	return out


func live_towns() -> Array:
	return towns.filter(func(tw: Town) -> bool: return tw.live)


## Talk-face: hold a resident still where they stand (their schedule waits); release lets them walk back to it.
func hold(key: String, on: bool) -> bool:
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
		a.held = a.roomed.is_finite()      # (whoever stands in the room with him stays there after the talk)
		a.talk_look = NAN
	return true


## Whether the hour has `key` under the roof of the house `building` of their town, and they are in (not on the way there still).
func due_in(key: String, building: String) -> bool:
	var a := agent(key)
	if a == null or a.phase != PH_INDOORS:
		return false
	var s: Dictionary = a.spots[a.hours[int(fposmod(clock.minute_f(), 1440.0) / 60.0)]]
	return bool(s["indoors"]) and String(s["anchor"]) == "b:" + building


## Lane N: `key` is at home while he is in the room with them (ValleyHouseRoom): they stand at `at` on its floor, to be seen and spoken with; INF lets
## them go back to their day, behind their door.
func in_room(key: String, at: Vector3, yaw := 0.0) -> void:
	var a := agent(key)
	if a == null or a.roomed == at:
		return
	a.roomed = at
	a.held = at.is_finite()
	a.led = Vector2.ZERO
	a.walk = null
	a.speed_now = 0.0
	if at.is_finite():
		a.phase = PH_INDOORS
		a.yaw = yaw
		_ground(a)
		_assign_tiers()
		return
	a.synced = false
	a.y_at = Vector2(INF, INF)
	_at(a, a.hours[int(fposmod(clock.minute_f(), 1440.0) / 60.0)])
	_ground(a)


## The way along the town's streets from `from` to `to` (one search; nothing is kept). Straight when the town is asleep.
func way(tw: Town, from: Vector2, to: Vector2) -> PackedVector2Array:
	if not is_instance_valid(tw) or not tw.live or tw.nodes.is_empty() or from.distance_to(to) < 6.0:
		return PackedVector2Array([to])
	var pa := _anchor(tw, "~from", from)
	var pb := _anchor(tw, "~to", to)
	tw.anchors.erase("~from")
	tw.anchors.erase("~to")
	var out := _path_between(tw, pa, pb, _search(tw, pa))
	out.append(to)
	return out


## Whoever was led away from their day (`led`) walks back to it from where they stand.
func send_back(key: String) -> void:
	var a := agent(key)
	if a == null or not a.held:
		return
	a.led = Vector2.ZERO
	a.base = a.pos2
	a.aside.at = Vector2.ZERO
	a.aside.v = Vector2.ZERO
	hold(key, false)
	a.walk = PathWalk.new()
	a.walk_to = int(_plan(a, clock.minute_f(), false)["entry"])
	a.walk_key = -1
	a.walk.start(way(a.town, a.pos2, a.spots[a.walk_to]["pt"] as Vector2), a.pos2)
	a.phase = PH_WALK


## Every live resident's state at clock minute `minute` (pure: the tests compare two crowds and two hours with it).
func roster_at(minute: float) -> Array:
	var out: Array = []
	var keep := _route_budget
	_route_budget = 1 << 20
	for tw: Town in towns:
		if not tw.live:
			continue
		if tw.day_asked > 0:
			_lay_look(tw, true)
		for a: Agent in tw.agents:
			if a.day_rev != tw.day_rev:
				_lay_day(a, minute, false)
			a.turn = -1.0
			_eval(a, minute, false)
			a.synced = false
			out.append({"key": a.key, "name": a.name, "settlement": String(tw.rec["id"]), "phase": String(a.phase),
				"kind": a.place_kind, "entry": a.entry, "pos": a.pos2, "spot": a.spots[a.entry]["pt"]})
	_route_budget = keep
	return out


func drawn_mesh_count() -> int:
	var n := 0
	for a: Agent in _drawn:
		if a.rig != null and a.rig.visible:
			n += 1
	return n

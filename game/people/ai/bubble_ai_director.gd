class_name BubbleAiDirector
extends RefCounted
## Living Bubble-Tier NPC AI Director (`game/people/ai/`).
##
## Settlement-wide deterministic coordinator for 24..64 concurrent Bubble-tier NPCs:
##   - 24-Hour Radiant Daily Schedules across roles (baker, blacksmith, guard, merchant,
##     priest, tavernkeep, farmer, resident, noble, ferryman) with Market-Day & Tavern surges
##   - Live Weather & Hazard Sheltering (accepts WeatherClimateSim snapshots; timid flee,
##     bold civilians & guards respond, Bold guards pull cloaks up and hold posts)
##   - Witness -> Guard Alarm -> Pursuit -> Arrest / TrialSim / NoticeFeed Chain with
##     CrimeWitness, StealthSim & DisguiseSim coupling and strict multi-slot isolation
##   - Organic Market & Tavern Conversation Rings with non-repeating personality/news barks
##   - Lossless Region <-> Bubble Promotion & Demotion (`promote_from_region` / `demote_to_region`)
##     closing `docs/GAME_PLAN.md` §7.1 Risk #7
##   - Lossless `$i64` Serialization (`export_state_dict` / `import_state_dict`) and real
##     SaveGame Format-3 `.rlmsav` (`BUBL/ACTR` + `PLYR` + `RSCH` + `END_`) round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons; all player state, alarms, pursuits,
## warrants, and notices are keyed by `player_slot: int` (0..254).

const SCHEMA_FORMAT := "realm.bubble_ai_director.v1"
const SCHEMA_VERSION := 1
const GAME_BUILD := "0.14.0-bubble-npc-ai"

const WORLD_W_MM := 160000    # 160 m east-west
const WORLD_H_MM := 120000    # 120 m north-south

const DEFAULT_ALARM_RADIUS_MM := 56000
const DEFAULT_RING_RADIUS_MM := 9500
const MAX_BARK_LOG := 160
const MAX_RECENT_BARK_HASHES := 24
const MAX_ARREST_LOG := 64
const MAX_CRIME_LOG := 64

const COMMAND_OPS: Array[StringName] = [
	&"npc_report_crime",
	&"npc_raise_hazard",
	&"npc_clear_hazard",
	&"npc_post_news",
]

# Core identity & simulation clock
var world_seed: int = 424242
var settlement_id: int = 1001
var settlement_name: String = "Oakhaven"
var settlement_culture: String = "hearthfolk"
var current_sim_tick: int = 0
var bubble_tick: int = 0
var is_market_day: bool = false
var current_weather: Dictionary = {
	"state": "clear",
	"precipitation_bps": 0,
	"wind_speed_dkts": 60,
	"ambient_temp_dc": 180,
}

# Optional canonical system bridges (injected by host / tests; never global singletons)
var person_store: PersonStore = null
var stealth_sim: StealthSim = null
var disguise_sim: DisguiseSim = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null

# Settlement spatial layout (pure integer mm)
var zones: Dictionary = {}                        # zone_id -> Dictionary
var patrol_waypoints: Array[Vector2i] = []        # pure-integer (x_mm, z_mm)
var occluder_boxes_mm: Array[Dictionary] = []     # [{x0, z0, x1, z1, label}]

# Active NPCs (keyed by int64 actor_id, cached sorted ID list for deterministic O(N) ticks)
var npcs_by_id: Dictionary = {}                   # int -> NpcBrain
var _sorted_actor_ids: PackedInt64Array = PackedInt64Array()
var _sorted_dirty: bool = false

# Strictly per-slot player records (keyed by player_slot: int, ZERO singletons)
var players_by_slot: Dictionary = {}              # int -> Dictionary
var warrants_by_slot: Dictionary = {}             # int -> Array[Dictionary]

# Dynamic settlement world state
var alarms: Array[Dictionary] = []                # active & recent crime alarms
var hazards: Array[Dictionary] = []               # active fire / combat hazards
var crowd_rings: Array[Dictionary] = []           # organic Market / Tavern conversation rings
var world_news: Array[String] = []                # recent local headlines for social barks
var bark_log: Array[Dictionary] = []              # bounded deterministic social/crime bark log
var crime_log: Array[Dictionary] = []             # witnessed & unwitnessed crime records
var arrest_log: Array[Dictionary] = []            # apprehension records
var _recent_bark_hashes: Array[int] = []          # anti-repeat ring buffer

# Sparse Region <-> Bubble demotion cache: settlement_id (int) -> {actor_id (int) -> override Dictionary}
var _demoted_overrides_by_settlement: Dictionary = {}

# Monotonic deterministic counters
var _alarm_seq: int = 0
var _hazard_seq: int = 0
var _crime_seq: int = 0
var _arrest_seq: int = 0
var _ring_seq: int = 0

const FIRST_NAMES_A: PackedStringArray = [
	"Alden", "Bram", "Cora", "Dagna", "Edda", "Fenn", "Garrick", "Hilda",
	"Ivo", "Jora", "Kael", "Lina", "Maren", "Nils", "Orla", "Perrin",
	"Quin", "Rowan", "Sera", "Tamsin", "Ulric", "Veda", "Wren", "Yora",
]
const SURNAMES_B: PackedStringArray = [
	"Ashford", "Briar", "Copper", "Dunwell", "Elmwood", "Fletcher", "Grimshaw", "Hearth",
	"Ironfoot", "Kettle", "Lark", "Miller", "Netherton", "Oakhill", "Potter", "Quarry",
	"Reed", "Sawyer", "Thatcher", "Underhill", "Vane", "Weaver", "Yarrow", "Zell",
]


func _init(p_seed: int = 424242, p_settlement_id: int = 1001, p_name: String = "Oakhaven", p_culture: String = "hearthfolk") -> void:
	var zzt := Time.get_ticks_usec()
	world_seed = p_seed
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _init:112")
	settlement_id = p_settlement_id
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _init:113")
	settlement_name = p_name if p_name.strip_edges() != "" else "Oakhaven"
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _init:114")
	settlement_culture = p_culture if p_culture.strip_edges() != "" else "hearthfolk"
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _init:115")
	_init_default_settlement_layout()


# ==============================================================================
# CANONICAL CommandOps REGISTRATION & DISPATCH
# ==============================================================================

static func register_command_ops() -> bool:
	var zzt := Time.get_ticks_usec()
	var ok := true
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd register_command_ops:124")
	ok = CommandOps.register(&"npc_report_crime", CommandOps.Route.BUBBLE, ["deed_kind", "victim_id", "x_mm", "z_mm"]) and ok
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd register_command_ops:125")
	ok = CommandOps.register(&"npc_raise_hazard", CommandOps.Route.BUBBLE, ["kind", "x_mm", "z_mm", "radius_mm"]) and ok
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd register_command_ops:126")
	ok = CommandOps.register(&"npc_clear_hazard", CommandOps.Route.BUBBLE, ["hazard_id"]) and ok
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd register_command_ops:127")
	ok = CommandOps.register(&"npc_post_news", CommandOps.Route.SIM, ["headline"]) and ok
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd register_command_ops:128")
	return ok


func execute_command(cmd: GameCommand) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd execute_command:134")
	var arg_err := CommandOps.check_args(cmd.op, cmd.args)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd execute_command:135")
	if arg_err != "":
		return {"ok": false, "error": arg_err}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd execute_command:137")
	match cmd.op:
		&"npc_report_crime":
			return report_crime_act(
				cmd.slot,
				String(cmd.args["deed_kind"]),
				int(cmd.args["victim_id"]),
				int(cmd.args["x_mm"]),
				int(cmd.args["z_mm"]),
				cmd.args
			)
		&"npc_raise_hazard":
			return add_hazard(
				String(cmd.args["kind"]),
				int(cmd.args["x_mm"]),
				int(cmd.args["z_mm"]),
				int(cmd.args["radius_mm"]),
				int(cmd.args.get("severity", 75))
			)
		&"npc_clear_hazard":
			return clear_hazard(int(cmd.args["hazard_id"]))
		&"npc_post_news":
			post_world_news(String(cmd.args["headline"]))
			return {"ok": true, "news_count": world_news.size()}
		_:
			return {"ok": false, "error": "unknown_npc_ai_op:%s" % String(cmd.op)}


# ==============================================================================
# SETTLEMENT LAYOUT (PURE INTEGER MILLIMETERS, 160 m x 120 m)
# ==============================================================================

func _init_default_settlement_layout() -> void:
	var zzt := Time.get_ticks_usec()
	zones = {
		"market_square": {
			"id": "market_square", "label": "Market Square", "kind": "plaza",
			"x_mm": 80000, "z_mm": 60000, "w_mm": 38000, "h_mm": 26000, "roofed": false, "capacity": 48,
		},
		"market_hall": {
			"id": "market_hall", "label": "Guild Market Hall", "kind": "shelter",
			"x_mm": 34000, "z_mm": 58000, "w_mm": 22000, "h_mm": 18000, "roofed": true, "capacity": 32,
		},
		"tavern": {
			"id": "tavern", "label": "Hearth & Flagon Tavern", "kind": "tavern",
			"x_mm": 124000, "z_mm": 58000, "w_mm": 24000, "h_mm": 18000, "roofed": true, "capacity": 40,
		},
		"bakery": {
			"id": "bakery", "label": "Stone Oven Bakery", "kind": "craft",
			"x_mm": 54000, "z_mm": 26000, "w_mm": 18000, "h_mm": 14000, "roofed": true, "capacity": 12,
		},
		"barracks": {
			"id": "barracks", "label": "North Gate Watchhouse", "kind": "watch",
			"x_mm": 84000, "z_mm": 20000, "w_mm": 20000, "h_mm": 14000, "roofed": true, "capacity": 16,
		},
		"chapel": {
			"id": "chapel", "label": "Chapel of the Hearth", "kind": "chapel",
			"x_mm": 118000, "z_mm": 24000, "w_mm": 22000, "h_mm": 16000, "roofed": true, "capacity": 24,
		},
		"manor": {
			"id": "manor", "label": "Reeve's Manor", "kind": "manor",
			"x_mm": 24000, "z_mm": 24000, "w_mm": 20000, "h_mm": 16000, "roofed": true, "capacity": 12,
		},
		"smithy": {
			"id": "smithy", "label": "Ironwork Forge & Yard", "kind": "craft",
			"x_mm": 44000, "z_mm": 92000, "w_mm": 18000, "h_mm": 16000, "roofed": false, "capacity": 10,
		},
		"homes_west": {
			"id": "homes_west", "label": "West Ward Cottages", "kind": "home",
			"x_mm": 20000, "z_mm": 90000, "w_mm": 18000, "h_mm": 20000, "roofed": true, "capacity": 24,
		},
		"homes_east": {
			"id": "homes_east", "label": "East Ward Cottages", "kind": "home",
			"x_mm": 136000, "z_mm": 92000, "w_mm": 20000, "h_mm": 18000, "roofed": true, "capacity": 24,
		},
		"fields": {
			"id": "fields", "label": "South Croplands", "kind": "fields",
			"x_mm": 86000, "z_mm": 102000, "w_mm": 42000, "h_mm": 16000, "roofed": false, "capacity": 28,
		},
		"docks": {
			"id": "docks", "label": "River Wharf", "kind": "docks",
			"x_mm": 146000, "z_mm": 32000, "w_mm": 14000, "h_mm": 20000, "roofed": false, "capacity": 12,
		},
	}

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _init_default_settlement_layout:220")
	patrol_waypoints = [
		Vector2i(84000, 32000),
		Vector2i(108000, 40000),
		Vector2i(106000, 62000),
		Vector2i(98000, 80000),
		Vector2i(62000, 80000),
		Vector2i(54000, 58000),
		Vector2i(62000, 40000),
	]

	# Solid stone/timber walls inside the town that block line of sight cleanly
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _init_default_settlement_layout:231")
	occluder_boxes_mm = [
		{"x0": 72000, "z0": 42000, "x1": 74500, "z1": 45500, "label": "Market Well Pillar"},
		{"x0": 43000, "z0": 51000, "x1": 45500, "z1": 65000, "label": "Market Hall East Wall"},
		{"x0": 111000, "z0": 51000, "x1": 113000, "z1": 65000, "label": "Tavern West Wall"},
	]


func zone_is_roofed(zone_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if zones.has(zone_id):
		return bool((zones[zone_id] as Dictionary).get("roofed", false))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd zone_is_roofed:241")
	return false


func nearest_roofed_zone(x_mm: int, z_mm: int, home_zone: String = "") -> String:
	var zzt := Time.get_ticks_usec()
	var best_zone := "tavern"
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd nearest_roofed_zone:246")
	var best_dist := 1 << 60
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd nearest_roofed_zone:247")
	var zkeys: Array[String] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd nearest_roofed_zone:248")
	for k in zones.keys():
		zkeys.append(String(k))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd nearest_roofed_zone:250")
	zkeys.sort()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd nearest_roofed_zone:251")
	for zk: String in zkeys:
		var z: Dictionary = zones[zk]
		if not bool(z.get("roofed", false)):
			continue
		if zk == "barracks" or zk == "manor":
			# Civilians shelter in public halls, tavern, chapel, bakery, or their own home
			if zk != home_zone:
				continue
		var d := NpcBrain.dist_mm(x_mm, z_mm, int(z["x_mm"]), int(z["z_mm"]))
		if zk == home_zone:
			d = (d * 85) / 100   # slight preference for own roof if close
		if d < best_dist:
			best_dist = d
			best_zone = zk
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd nearest_roofed_zone:265")
	return best_zone


func _zone_anchor_for_actor(zone_id: String, actor_id: int, salt: int = 0) -> Vector2i:
	var zzt := Time.get_ticks_usec()
	var z: Dictionary = zones.get(zone_id, zones["market_square"])
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _zone_anchor_for_actor:270")
	var cx := int(z["x_mm"])
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _zone_anchor_for_actor:271")
	var cz := int(z["z_mm"])
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _zone_anchor_for_actor:272")
	var hw := maxi(1500, int(z["w_mm"]) / 2 - 2200)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _zone_anchor_for_actor:273")
	var hh := maxi(1500, int(z["h_mm"]) / 2 - 2200)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _zone_anchor_for_actor:274")
	var ox := RealmRng.draw_int_range(world_seed, actor_id, RealmRng.STREAM_PPL_SCHEDULE, salt, 1, -hw, hw)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _zone_anchor_for_actor:275")
	var oz := RealmRng.draw_int_range(world_seed, actor_id, RealmRng.STREAM_PPL_SCHEDULE, salt, 2, -hh, hh)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _zone_anchor_for_actor:276")
	return Vector2i(clampi(cx + ox, 3000, WORLD_W_MM - 3000), clampi(cz + oz, 3000, WORLD_H_MM - 3000))


func _zone_containing_point(x_mm: int, z_mm: int) -> String:
	var zzt := Time.get_ticks_usec()
	var zkeys: Array[String] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _zone_containing_point:281")
	for k in zones.keys():
		zkeys.append(String(k))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _zone_containing_point:283")
	zkeys.sort()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _zone_containing_point:284")
	for zk: String in zkeys:
		var z: Dictionary = zones[zk]
		var hw := int(z["w_mm"]) / 2
		var hh := int(z["h_mm"]) / 2
		var cx := int(z["x_mm"])
		var cz := int(z["z_mm"])
		if x_mm >= cx - hw and x_mm <= cx + hw and z_mm >= cz - hh and z_mm <= cz + hh:
			return zk
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _zone_containing_point:292")
	return "street"


# Pure-integer 2D segment-vs-AABB intersection check (100% deterministic, zero floats).
static func _segment_hits_box_mm(ax: int, az: int, bx: int, bz: int, x0: int, z0: int, x1: int, z1: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if maxi(ax, bx) < x0 or mini(ax, bx) > x1 or maxi(az, bz) < z0 or mini(az, bz) > z1:
		return false
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _segment_hits_box_mm:299")
	if ax >= x0 and ax <= x1 and az >= z0 and az <= z1:
		return true
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _segment_hits_box_mm:301")
	if bx >= x0 and bx <= x1 and bz >= z0 and bz <= z1:
		return true
	# Parametric rational slab test using scaled integer t in [0, 1000000]
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _segment_hits_box_mm:304")
	var dx := bx - ax
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _segment_hits_box_mm:305")
	var dz := bz - az
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _segment_hits_box_mm:306")
	var tmin := 0
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _segment_hits_box_mm:307")
	var tmax := 1000000
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _segment_hits_box_mm:308")
	if dx == 0:
		if ax < x0 or ax > x1:
			return false
	else:
		var tx1 := ((x0 - ax) * 1000000) / dx
		var tx2 := ((x1 - ax) * 1000000) / dx
		if tx1 > tx2:
			var tmp := tx1
			tx1 = tx2
			tx2 = tmp
		tmin = maxi(tmin, tx1)
		tmax = mini(tmax, tx2)
		if tmin > tmax:
			return false
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _segment_hits_box_mm:322")
	if dz == 0:
		if az < z0 or az > z1:
			return false
	else:
		var tz1 := ((z0 - az) * 1000000) / dz
		var tz2 := ((z1 - az) * 1000000) / dz
		if tz1 > tz2:
			var tmp2 := tz1
			tz1 = tz2
			tz2 = tmp2
		tmin = maxi(tmin, tz1)
		tmax = mini(tmax, tz2)
		if tmin > tmax:
			return false
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _segment_hits_box_mm:336")
	return tmax >= tmin and tmax >= 0 and tmin <= 1000000


func has_clear_los_mm(ax: int, az: int, bx: int, bz: int, extra_boxes: Array = []) -> bool:
	var zzt := Time.get_ticks_usec()
	for b: Dictionary in occluder_boxes_mm:
		if _segment_hits_box_mm(ax, az, bx, bz, int(b["x0"]), int(b["z0"]), int(b["x1"]), int(b["z1"])):
			return false
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd has_clear_los_mm:343")
	for eb_v in extra_boxes:
		if eb_v is Dictionary:
			var eb: Dictionary = eb_v
			if _segment_hits_box_mm(ax, az, bx, bz, int(eb["x0"]), int(eb["z0"]), int(eb["x1"]), int(eb["z1"])):
				return false
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd has_clear_los_mm:348")
	return true


# ==============================================================================
# NPC POPULATION, PLAYER SLOTS & SORTED ITERATION
# ==============================================================================

func _sorted_ids() -> PackedInt64Array:
	var zzt := Time.get_ticks_usec()
	if _sorted_dirty:
		var arr: Array[int] = []
		for k in npcs_by_id.keys():
			arr.append(int(k))
		arr.sort()
		_sorted_actor_ids = PackedInt64Array(arr)
		_sorted_dirty = false
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _sorted_ids:363")
	return _sorted_actor_ids


func npc_count() -> int:
	var zzt := Time.get_ticks_usec()
	return npcs_by_id.size()


func get_npc(actor_id: int) -> NpcBrain:
	var zzt := Time.get_ticks_usec()
	return npcs_by_id.get(actor_id, null)


func add_npc(spec: Dictionary) -> NpcBrain:
	var zzt := Time.get_ticks_usec()
	var brain := NpcBrain.new(spec)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd add_npc:376")
	if brain.actor_id == 0:
		var next_seq := npcs_by_id.size() + 1
		brain.actor_id = (1 << 56) | ((settlement_id & 0xFFFFF) << 16) | next_seq
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd add_npc:379")
	npcs_by_id[brain.actor_id] = brain
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd add_npc:380")
	_sorted_dirty = true
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd add_npc:381")
	return brain


func seed_settlement_roster(count: int = 32, sim_tick: int = 480) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var n := clampi(count, 6, 128)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd seed_settlement_roster:386")
	npcs_by_id.clear()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd seed_settlement_roster:387")
	_sorted_dirty = true
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd seed_settlement_roster:388")
	current_sim_tick = maxi(0, sim_tick)

	# Guarantees all 6 primary test roles + realistic medieval settlement mix
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd seed_settlement_roster:391")
	var core_roles: PackedStringArray = [
		"baker", "blacksmith", "guard", "merchant", "priest", "tavernkeep",
		"guard", "merchant", "farmer", "farmer", "resident", "resident",
		"guard", "baker", "blacksmith", "merchant", "farmer", "resident",
		"guard", "priest", "noble", "ferryman", "farmer", "resident",
		"guard", "merchant", "resident", "farmer", "blacksmith", "baker",
		"guard", "resident",
	]

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd seed_settlement_roster:400")
	for i in n:
		var aid := (1 << 56) | ((settlement_id & 0xFFFFF) << 16) | (i + 1)
		var role := core_roles[i % core_roles.size()]
		var first_i := RealmRng.draw_int_range(world_seed, aid, RealmRng.STREAM_GEN_NAME, 1, 0, 0, FIRST_NAMES_A.size() - 1)
		var last_i := RealmRng.draw_int_range(world_seed, aid, RealmRng.STREAM_GEN_NAME, 2, 0, 0, SURNAMES_B.size() - 1)
		var nm := "%s %s" % [FIRST_NAMES_A[first_i], SURNAMES_B[last_i]]
		var tr := _generate_role_traits(aid, role, i)
		var shift_m := RealmRng.draw_int_range(world_seed, aid, RealmRng.STREAM_PPL_SCHEDULE, 1, 0, -15, 15)
		var h_zone := NpcBrain.default_home_zone_for(role)
		if h_zone == "homes_west" and (i & 1) == 1:
			h_zone = "homes_east"
		var w_zone := NpcBrain.default_work_zone_for(role)
		var parity := 1 if (role == "guard" and (i % 6) == 5) else 0
		var brain := NpcBrain.new({
			"actor_id": aid,
			"display_name": nm,
			"role": role,
			"culture": settlement_culture,
			"shift_min": shift_m,
			"shift_parity": parity,
			"traits": tr,
			"home_zone": h_zone,
			"work_zone": w_zone,
			"patrol_wp_idx": i % patrol_waypoints.size(),
		})
		var init_r := brain.evaluate_base_routine(current_sim_tick, is_market_day)
		var init_z := String(init_r["zone"])
		var anchor := patrol_waypoints[brain.patrol_wp_idx] if init_z == "patrol_loop" else _zone_anchor_for_actor(init_z, aid, 0)
		brain.x_mm = anchor.x
		brain.z_mm = anchor.y
		brain.target_x_mm = anchor.x
		brain.target_z_mm = anchor.y
		brain.current_zone = _zone_containing_point(anchor.x, anchor.y)
		brain.target_zone = init_z
		brain.is_indoors = zone_is_roofed(brain.current_zone)
		brain.set_state(int(init_r["state"]), current_sim_tick)
		npcs_by_id[aid] = brain

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd seed_settlement_roster:438")
	_sorted_dirty = true
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd seed_settlement_roster:439")
	return {"ok": true, "npc_count": npcs_by_id.size(), "settlement_id": settlement_id}


func _generate_role_traits(actor_id: int, role: String, idx: int) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var tr: Array[int] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _generate_role_traits:444")
	for t_i in 8:
		var v := RealmRng.draw_int_range(world_seed, actor_id, RealmRng.STREAM_GEN_TRAITS, t_i + 1, 0, -65, 65)
		tr.append(v)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _generate_role_traits:447")
	match role:
		"guard":
			tr[NpcBrain.TRAIT_BOLD] = clampi(absi(tr[NpcBrain.TRAIT_BOLD]) + 30, 35, 85)
			tr[NpcBrain.TRAIT_LOYAL] = clampi(tr[NpcBrain.TRAIT_LOYAL] + 25, 10, 90)
		"priest":
			tr[NpcBrain.TRAIT_PIOUS] = clampi(absi(tr[NpcBrain.TRAIT_PIOUS]) + 25, 35, 90)
			tr[NpcBrain.TRAIT_KIND] = clampi(tr[NpcBrain.TRAIT_KIND] + 20, -20, 85)
		"merchant", "banker":
			tr[NpcBrain.TRAIT_GREEDY] = clampi(tr[NpcBrain.TRAIT_GREEDY] + 30, 10, 90)
			tr[NpcBrain.TRAIT_AMBITIOUS] = clampi(tr[NpcBrain.TRAIT_AMBITIOUS] + 20, -20, 85)
		"blacksmith":
			tr[NpcBrain.TRAIT_BOLD] = clampi(tr[NpcBrain.TRAIT_BOLD] + 35, 25, 85)
			tr[NpcBrain.TRAIT_HONEST] = clampi(tr[NpcBrain.TRAIT_HONEST] + 20, -10, 85)
		"baker", "tavernkeep":
			tr[NpcBrain.TRAIT_KIND] = clampi(tr[NpcBrain.TRAIT_KIND] + 30, 10, 85)
		_:
			# Ensure settlement naturally has both timid (<0) and bold (>=40) civilians
			if (idx % 4) == 0:
				tr[NpcBrain.TRAIT_BOLD] = -clampi(absi(tr[NpcBrain.TRAIT_BOLD]) + 15, 20, 75)
			elif (idx % 4) == 3:
				tr[NpcBrain.TRAIT_BOLD] = clampi(absi(tr[NpcBrain.TRAIT_BOLD]) + 35, 45, 85)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _generate_role_traits:468")
	return tr


static func is_valid_slot(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return slot >= 0 and slot < SaveGame.SHARED_SECTION


func register_player_slot(slot: int, display_name: String, x_mm: int = 80000, z_mm: int = 60000, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_player_slot"}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd register_player_slot:478")
	var pid := int(opts.get("person_id", (1 << 56) | 0xFF0000 | (slot + 1)))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd register_player_slot:479")
	players_by_slot[slot] = {
		"slot": slot,
		"person_id": pid,
		"name": display_name if display_name.strip_edges() != "" else ("Player_%d" % slot),
		"x_mm": clampi(x_mm, 2000, WORLD_W_MM - 2000),
		"z_mm": clampi(z_mm, 2000, WORLD_H_MM - 2000),
		"posture": String(opts.get("posture", "stand")),
		"light_exposure_bp": clampi(int(opts.get("light_exposure_bp", 8200)), 0, 10000),
		"stealth_skill": clampi(int(opts.get("stealth_skill", 35)), 0, 100),
		"active": true,
		"wanted": false,
		"bounty_cp": 0,
		"apprehended_count": 0,
		"jailed": false,
	}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd register_player_slot:494")
	if not warrants_by_slot.has(slot):
		warrants_by_slot[slot] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd register_player_slot:496")
	if notice_feed != null and not notice_feed.has_slot(slot):
		notice_feed.register_slot(slot)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd register_player_slot:498")
	if trial_sim != null:
		trial_sim.ensure_slot(slot, int(opts.get("coin_cp", 300)), int(opts.get("reputation", 10)))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd register_player_slot:500")
	if disguise_sim != null:
		disguise_sim.ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd register_player_slot:502")
	return {"ok": true, "slot": slot, "player": (players_by_slot[slot] as Dictionary).duplicate(true)}


func update_player_slot(slot: int, x_mm: int, z_mm: int, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not players_by_slot.has(slot):
		return {"ok": false, "error": "unknown_player_slot"}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd update_player_slot:508")
	var p: Dictionary = players_by_slot[slot]
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd update_player_slot:509")
	p["x_mm"] = clampi(x_mm, 2000, WORLD_W_MM - 2000)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd update_player_slot:510")
	p["z_mm"] = clampi(z_mm, 2000, WORLD_H_MM - 2000)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd update_player_slot:511")
	if opts.has("posture"):
		p["posture"] = String(opts["posture"])
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd update_player_slot:513")
	if opts.has("light_exposure_bp"):
		p["light_exposure_bp"] = clampi(int(opts["light_exposure_bp"]), 0, 10000)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd update_player_slot:515")
	if opts.has("stealth_skill"):
		p["stealth_skill"] = clampi(int(opts["stealth_skill"]), 0, 100)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd update_player_slot:517")
	return {"ok": true, "slot": slot, "player": p.duplicate(true)}


func unregister_player_slot(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	players_by_slot.erase(slot)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd unregister_player_slot:522")
	warrants_by_slot.erase(slot)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd unregister_player_slot:523")
	for aid: int in _sorted_ids():
		var b: NpcBrain = npcs_by_id[aid]
		if b.pursue_slot == slot:
			b.clear_pursuit()


func active_player_slots() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd active_player_slots:531")
	for k in players_by_slot.keys():
		out.append(int(k))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd active_player_slots:533")
	out.sort()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd active_player_slots:534")
	return out


func get_player_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not players_by_slot.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd get_player_slot:540")
	return (players_by_slot[slot] as Dictionary).duplicate(true)


func guards_pursuing_slot(slot: int) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd guards_pursuing_slot:545")
	for aid: int in _sorted_ids():
		var b: NpcBrain = npcs_by_id[aid]
		if b.state == NpcBrain.STATE_PURSUE_SUSPECT and b.pursue_slot == slot:
			out.append(aid)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd guards_pursuing_slot:549")
	return out


func slot_hash(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if not players_by_slot.has(slot):
		return ""
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd slot_hash:555")
	var slot_alarms: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd slot_hash:556")
	for a: Dictionary in alarms:
		if int(a.get("slot", -1)) == slot:
			slot_alarms.append(a)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd slot_hash:559")
	var slot_crimes: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd slot_hash:560")
	for c: Dictionary in crime_log:
		if int(c.get("slot", -1)) == slot:
			slot_crimes.append(c)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd slot_hash:563")
	var slot_arrests: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd slot_hash:564")
	for ar: Dictionary in arrest_log:
		if int(ar.get("slot", -1)) == slot:
			slot_arrests.append(ar)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd slot_hash:567")
	return RealmRng.hash_variant({
		"player": players_by_slot[slot],
		"warrants": warrants_by_slot.get(slot, []),
		"pursuing_guards": guards_pursuing_slot(slot),
		"alarms": slot_alarms,
		"crimes": slot_crimes,
		"arrests": slot_arrests,
	})


# ==============================================================================
# WEATHER, HAZARDS & WORLD NEWS
# ==============================================================================

func set_weather(weather_snapshot: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	current_weather = {
		"state": String(weather_snapshot.get("state", "clear")).strip_edges().to_lower(),
		"precipitation_bps": clampi(int(weather_snapshot.get("precipitation_bps", 0)), 0, 10000),
		"wind_speed_dkts": clampi(int(weather_snapshot.get("wind_speed_dkts", 50)), 0, 1500),
		"ambient_temp_dc": clampi(int(weather_snapshot.get("ambient_temp_dc", 180)), -500, 600),
	}


func post_world_news(headline: String) -> void:
	var zzt := Time.get_ticks_usec()
	var h := headline.strip_edges()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd post_world_news:592")
	if h == "":
		return
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd post_world_news:594")
	if not world_news.has(h):
		world_news.append(h)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd post_world_news:596")
	if world_news.size() > 8:
		world_news.remove_at(0)


func add_hazard(kind: String, x_mm: int, z_mm: int, radius_mm: int = 22000, severity: int = 75) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var clean_kind := kind.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd add_hazard:602")
	if not (clean_kind in ["fire", "combat"]):
		return {"ok": false, "error": "invalid_hazard_kind"}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd add_hazard:604")
	_hazard_seq += 1
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd add_hazard:605")
	var hz := {
		"hazard_id": _hazard_seq,
		"kind": clean_kind,
		"x_mm": clampi(x_mm, 2000, WORLD_W_MM - 2000),
		"z_mm": clampi(z_mm, 2000, WORLD_H_MM - 2000),
		"radius_mm": clampi(radius_mm, 4000, 80000),
		"severity": clampi(severity, 1, 100),
		"tick": current_sim_tick,
		"active": true,
	}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd add_hazard:615")
	hazards.append(hz)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd add_hazard:616")
	return {"ok": true, "hazard_id": _hazard_seq, "hazard": hz.duplicate(true)}


func clear_hazard(hazard_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for i in hazards.size():
		if int(hazards[i]["hazard_id"]) == hazard_id:
			hazards.remove_at(i)
			return {"ok": true, "hazard_id": hazard_id}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd clear_hazard:624")
	return {"ok": false, "error": "unknown_hazard_id"}


# ==============================================================================
# CRIME WITNESS -> GUARD ALARM -> PURSUIT -> ARREST / TRIALSIM / NOTICEFEED
# ==============================================================================

## Evaluates witnesses for a crime committed by `slot`, raises alarms to nearby guards,
## integrates with CrimeWitness / StealthSim / DisguiseSim / PersonStore, and enforces
## strict multi-slot isolation.
func report_crime_act(
	slot: int,
	deed_kind: String,
	victim_actor_id: int,
	act_x_mm: int,
	act_z_mm: int,
	opts: Dictionary = {}
) -> Dictionary:
	if not players_by_slot.has(slot):
		return {"ok": false, "error": "unregistered_player_slot"}
	var p: Dictionary = players_by_slot[slot]
	var tick := int(opts.get("sim_tick", current_sim_tick))
	var value_cp := maxi(10, int(opts.get("value_cp", 45)))
	var jurisdiction := String(opts.get("jurisdiction", "crown_watch"))
	var subkind := String(opts.get("subkind", "pickpocket" if deed_kind == "Pickpocket" else "purse"))
	var posture := String(opts.get("posture", p.get("posture", "stand")))
	var light_bp := clampi(int(opts.get("light_exposure_bp", p.get("light_exposure_bp", 8200))), 0, 10000)
	var stealth_skill := clampi(int(opts.get("stealth_skill", p.get("stealth_skill", 35))), 0, 100)
	var extra_boxes: Array = opts.get("occluders_mm", [])
	var aabb_boxes: Array = opts.get("occluder_aabbs", [])
	var los_aabb_fn: Callable = CrimeWitness.los_boxes(aabb_boxes) if not aabb_boxes.is_empty() else Callable()
	var silent_stealth := bool(opts.get("silent_stealth", posture == "crouch" and stealth_skill >= 65))

	# Compute effective visual & auditory detection radii (pure integer mm)
	# Daylight standing: 18 m sight, 4 m hearing. Crouched deep shadow: shrinks cleanly to 3.5 m!
	var posture_mult_bp := 5200 if posture == "crouch" else (11500 if posture == "sprint" else 10000)
	var skill_mult_bp := clampi(10000 - stealth_skill * 45, 4500, 10000)
	var light_mult_bp := clampi(2000 + (light_bp * 8000) / 10000, 2000, 10000)
	var eff_sight_mm := (18000 * light_mult_bp) / 10000
	eff_sight_mm = (eff_sight_mm * posture_mult_bp) / 10000
	eff_sight_mm = (eff_sight_mm * skill_mult_bp) / 10000
	eff_sight_mm = clampi(eff_sight_mm, 2400, 22000)
	var eff_hear_mm := 1200 if silent_stealth else 4200

	var witness_ids: Array[int] = []
	var disguise_held_by_all := false
	var any_recognized := false
	var has_active_disguise := false
	if disguise_sim != null:
		var dg := disguise_sim.get_disguise(slot)
		has_active_disguise = bool(dg.get("active", false)) and not bool(dg.get("blown", false))

	for aid: int in _sorted_ids():
		var b: NpcBrain = npcs_by_id[aid]
		if not b.is_awake():
			continue
		if aid == victim_actor_id:
			# Victim only catches an unstealthed / frontal act or failed pickpocket
			if not silent_stealth and NpcBrain.dist_mm(b.x_mm, b.z_mm, act_x_mm, act_z_mm) <= 3200:
				var vx := act_x_mm - b.x_mm
				var vz := act_z_mm - b.z_mm
				var vd := NpcBrain.isqrt(vx * vx + vz * vz)
				var vdot := ((b.facing_x_m * vx + b.facing_z_m * vz) / vd) if vd > 0 else 1000
				if vdot >= 200 or bool(opts.get("caught_by_victim", false)):
					witness_ids.append(aid)
			continue

		var d := NpcBrain.dist_mm(b.x_mm, b.z_mm, act_x_mm, act_z_mm)
		if d > eff_sight_mm and d > eff_hear_mm:
			continue

		var dx := act_x_mm - b.x_mm
		var dz := act_z_mm - b.z_mm
		var dot_m := ((b.facing_x_m * dx + b.facing_z_m * dz) / d) if d > 0 else 1000
		# Realistic 100-deg half-cone (~cos >= -170/1000) or hearing within eff_hear_mm
		var in_cone := d <= eff_sight_mm and dot_m >= -170
		var heard := d <= eff_hear_mm
		if not in_cone and not heard:
			continue

		if not heard:
			if not has_clear_los_mm(b.x_mm, b.z_mm, act_x_mm, act_z_mm, extra_boxes):
				continue
			if los_aabb_fn.is_valid():
				var from_v := Vector3(float(b.x_mm) * 0.001, 1.5, float(b.z_mm) * 0.001)
				var to_v := Vector3(float(act_x_mm) * 0.001, 1.2, float(act_z_mm) * 0.001)
				if not bool(los_aabb_fn.call(from_v, to_v)):
					continue

		# Deterministic notice check via canonical RealmRng.STREAM_PPL_WITNESS
		var notice_pm := clampi(985 - (d * 22) / 1000, 380, 985)
		if silent_stealth and not in_cone:
			notice_pm = 0
		var roll_pm := RealmRng.draw_int_range(world_seed, aid, RealmRng.STREAM_PPL_WITNESS, tick, _crime_seq + 1, 0, 999)
		if roll_pm >= notice_pm:
			continue

		witness_ids.append(aid)
		if witness_ids.size() >= 8:
			break

	# Evaluate DisguiseSim recognition across witnesses (respects disguise cover!)
	var traced := false
	if not witness_ids.is_empty():
		if has_active_disguise and disguise_sim != null:
			disguise_held_by_all = true
			for wid: int in witness_ids:
				var wb: NpcBrain = npcs_by_id[wid]
				var dist_m := float(NpcBrain.dist_mm(wb.x_mm, wb.z_mm, act_x_mm, act_z_mm)) * 0.001
				var chk := disguise_sim.evaluate_recognition(slot, {
					"npc_id": wid & 0x7FFFFFFF,
					"role": wb.role,
					"faction": jurisdiction,
					"rank": 2 if wb.is_guard() else 0,
					"distance_m": dist_m,
					"familiarity": 0.15,
					"is_eyewitness": bool(opts.get("force_eyewitness_pierce", false)),
					"spoke_to_npc": false,
					"light_level": float(light_bp) / 10000.0,
					"settlement_id": settlement_id,
				}, tick)
				if bool(chk.get("ok", false)) and bool((chk["check"] as Dictionary).get("recognized", false)):
					any_recognized = true
					disguise_held_by_all = false
			traced = any_recognized
		else:
			traced = true

	_crime_seq += 1
	var fine_cp := maxi(25, value_cp * 2)
	var crime_rec := {
		"crime_id": _crime_seq,
		"slot": slot,
		"deed_kind": deed_kind,
		"subkind": subkind,
		"victim_id": victim_actor_id,
		"x_mm": act_x_mm,
		"z_mm": act_z_mm,
		"value_cp": value_cp,
		"fine_cp": fine_cp,
		"jurisdiction": jurisdiction,
		"tick": tick,
		"witness_ids": witness_ids.duplicate(),
		"witnessed": not witness_ids.is_empty(),
		"traced": traced,
		"disguise_held": disguise_held_by_all,
		"alarm_id": 0,
		"guards_alerted": [],
	}

	# Submit canonical CrimeWitness.deed to PersonStore if coupled
	if person_store != null:
		var ps_deed := CrimeWitness.deed(
			deed_kind,
			int(p["person_id"]),
			[victim_actor_id],
			settlement_id,
			float(clampi(value_cp, 10, 200)) / 100.0,
			witness_ids,
			2 if traced else 0,
			[value_cp, 0],
			slot,
			subkind,
			_crime_seq
		)
		person_store.submit_deed(ps_deed)

	# NEGATIVE CONTROL: 0 witnesses -> zero alarms, zero guard pursuit, zero bounty!
	if witness_ids.is_empty():
		crime_log.append(crime_rec)
		if crime_log.size() > MAX_CRIME_LOG:
			crime_log.remove_at(0)
		return {
			"ok": true,
			"witnessed": false,
			"traced": false,
			"witness_ids": [],
			"alarm_raised": false,
			"alarm_id": 0,
			"guards_alerted": [],
			"crime": crime_rec.duplicate(true),
		}

	# Log hops-0 witness facts on every witness & raise alarm!
	_alarm_seq += 1
	var alarm_id := _alarm_seq
	crime_rec["alarm_id"] = alarm_id
	var witness_names: Array[String] = []
	for wid: int in witness_ids:
		var wb: NpcBrain = npcs_by_id[wid]
		witness_names.append(wb.display_name)
		wb.record_witness_fact({
			"crime_id": _crime_seq,
			"alarm_id": alarm_id,
			"slot": slot if traced else -1,
			"deed_kind": deed_kind,
			"victim_id": victim_actor_id,
			"x_mm": act_x_mm,
			"z_mm": act_z_mm,
			"tick": tick,
			"traced": traced,
			"hops": 0,
			"confidence": 240,
		})
		wb.face_toward(act_x_mm, act_z_mm)
		if stealth_sim != null:
			stealth_sim.force_alert(wid & 0x7FFFFFFF, slot, Vector3(float(act_x_mm) * 0.001, 0.0, float(act_z_mm) * 0.001), "crime_witnessed")
		var shout := "Guards! Stop that thief!" if deed_kind in ["Theft", "Pickpocket"] else "Guards! Assault in the square!"
		_append_bark({
			"actor_id": wid,
			"speaker_name": wb.display_name,
			"role": wb.role,
			"trait_pole": wb.dominant_trait_pole(),
			"venue": wb.current_zone,
			"tick": tick,
			"kind": "crime_alarm",
			"text": shout,
		})
		if not wb.is_guard() and wb.bold() < 0:
			# Timid witness flees while shouting
			var flee_z := nearest_roofed_zone(wb.x_mm, wb.z_mm, wb.home_zone)
			var fa := _zone_anchor_for_actor(flee_z, wid, tick)
			wb.target_zone = flee_z
			wb.target_x_mm = fa.x
			wb.target_z_mm = fa.y
			wb.bubble_override = NpcBrain.OVERRIDE_FLEEING
			wb.override_reason = "fled_crime_%d" % _crime_seq
			wb.set_state(NpcBrain.STATE_FLEE_HAZARD, tick)

	# Propagate alarm to nearby patrolling/active guards
	var alarm_radius := int(opts.get("alarm_radius_mm", DEFAULT_ALARM_RADIUS_MM))
	var guards_alerted: Array[int] = []
	var candidate_guards: Array[Dictionary] = []
	for aid: int in _sorted_ids():
		var gb: NpcBrain = npcs_by_id[aid]
		if not gb.is_guard() or not gb.is_awake():
			continue
		var gd := NpcBrain.dist_mm(gb.x_mm, gb.z_mm, act_x_mm, act_z_mm)
		if gd <= alarm_radius or (aid in witness_ids):
			candidate_guards.append({"id": aid, "dist": gd})
	candidate_guards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["dist"]) != int(b["dist"]):
			return int(a["dist"]) < int(b["dist"])
		return int(a["id"]) < int(b["id"])
	)

	var max_responders := maxi(1, int(opts.get("max_responders", 3)))
	for ci in mini(max_responders, candidate_guards.size()):
		var gid := int(candidate_guards[ci]["id"])
		var gb: NpcBrain = npcs_by_id[gid]
		guards_alerted.append(gid)
		if traced:
			gb.assign_pursuit(slot, alarm_id, deed_kind, jurisdiction, fine_cp, int(p["x_mm"]), int(p["z_mm"]), tick)
		else:
			gb.assign_investigation(act_x_mm, act_z_mm, 8, "unidentified_alarm_%d" % alarm_id, tick)

	crime_rec["guards_alerted"] = guards_alerted.duplicate()
	crime_log.append(crime_rec)
	if crime_log.size() > MAX_CRIME_LOG:
		crime_log.remove_at(0)

	var alarm_rec := {
		"alarm_id": alarm_id,
		"crime_id": _crime_seq,
		"slot": slot if traced else -1,
		"deed_kind": deed_kind,
		"jurisdiction": jurisdiction,
		"fine_cp": fine_cp,
		"x_mm": act_x_mm,
		"z_mm": act_z_mm,
		"witness_ids": witness_ids.duplicate(),
		"guards_alerted": guards_alerted.duplicate(),
		"traced": traced,
		"tick": tick,
		"active": true,
		"resolved": false,
	}
	alarms.append(alarm_rec)
	if alarms.size() > 32:
		alarms.remove_at(0)

	if traced:
		p["wanted"] = true
		post_world_news("Watch alerted to a %s in %s" % [deed_kind.to_lower(), settlement_name])
		if notice_feed != null and notice_feed.has_slot(slot):
			var deed_key := "deed.%s" % deed_kind
			if notice_feed.entry_for_deed(deed_key).is_empty():
				deed_key = "deed.Theft"
			notice_feed.push_deed(slot, deed_key, {
				"caught": true,
				"acted_on": true,
				"witnessed": true,
				"traced_to_player": true,
				"is_actor": true,
				"settlement_id": settlement_id,
				"tick": tick,
				"now_ms": tick * 60000 + bubble_tick * 5000,
				"event_id": _crime_seq,
				"importance": 0.85,
				"player_caused": true,
				"text": "Alarm raised in %s! %d witness(es) saw your %s; guards are in pursuit." % [
					settlement_name, witness_ids.size(), deed_kind,
				],
			})

	return {
		"ok": true,
		"witnessed": true,
		"traced": traced,
		"disguise_held": disguise_held_by_all,
		"witness_ids": witness_ids,
		"witness_names": witness_names,
		"alarm_raised": true,
		"alarm_id": alarm_id,
		"guards_alerted": guards_alerted,
		"crime": crime_rec.duplicate(true),
	}


func _apprehend_slot(guard: NpcBrain, slot: int, sim_tick: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = players_by_slot[slot]
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:945")
	_arrest_seq += 1
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:946")
	var fine_cp := maxi(25, guard.pursue_fine_cp)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:947")
	var deed_k := guard.pursue_deed_kind if guard.pursue_deed_kind != "" else "Theft"
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:948")
	var juris := guard.pursue_jurisdiction if guard.pursue_jurisdiction != "" else "crown_watch"

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:950")
	var wids: Array[int] = [guard.actor_id & 0x7FFFFFFF]
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:951")
	for a: Dictionary in alarms:
		if int(a["alarm_id"]) == guard.pursue_alarm_id:
			for wid_v in (a["witness_ids"] as Array):
				var w_i := int(wid_v) & 0x7FFFFFFF
				if not wids.has(w_i):
					wids.append(w_i)
			a["active"] = false
			a["resolved"] = true
			break

	# File charge & bounty cleanly into TrialSim (strictly for `slot`!)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:962")
	var trial_res: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:963")
	if trial_sim != null:
		trial_sim.ensure_slot(slot)
		trial_res = trial_sim.record_crime(slot, {
			"deed_kind": deed_k,
			"subtype": "bubble_apprehension",
			"faction_id": juris,
			"hops": 0,
			"confidence": 245,
			"traced": true,
			"bounty_delta": fine_cp,
			"witness_ids": wids,
			"tick": sim_tick,
		})

	# Update slot state strictly for `slot`
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:978")
	p["bounty_cp"] = int(p.get("bounty_cp", 0)) + fine_cp
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:979")
	p["wanted"] = true
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:980")
	p["apprehended_count"] = int(p.get("apprehended_count", 0)) + 1
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:981")
	p["jailed"] = true

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:983")
	var warrant := {
		"arrest_id": _arrest_seq,
		"slot": slot,
		"guard_id": guard.actor_id,
		"guard_name": guard.display_name,
		"deed_kind": deed_k,
		"jurisdiction": juris,
		"fine_cp": fine_cp,
		"witness_ids": wids,
		"x_mm": int(p["x_mm"]),
		"z_mm": int(p["z_mm"]),
		"tick": sim_tick,
		"trial_recorded": bool(trial_res.get("ok", false)),
	}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:997")
	if not warrants_by_slot.has(slot):
		warrants_by_slot[slot] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:999")
	(warrants_by_slot[slot] as Array).append(warrant)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:1000")
	arrest_log.append(warrant)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:1001")
	if arrest_log.size() > MAX_ARREST_LOG:
		arrest_log.remove_at(0)

	# Emit immediate arrest NoticeFeed alert & notice-board charge strictly to `slot`
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:1005")
	if notice_feed != null and notice_feed.has_slot(slot):
		notice_feed.push_deed(slot, "deed.Accuse", {
			"acted_on": true,
			"witnessed": true,
			"is_actor": false,
			"settlement_id": settlement_id,
			"tick": sim_tick,
			"now_ms": sim_tick * 60000 + bubble_tick * 5000 + 10000,
			"event_id": _arrest_seq + 10000,
			"importance": 0.90,
			"player_caused": true,
			"text": "Halt! %s apprehended you in %s for %s (+%d cp bounty; charge filed)." % [
				guard.display_name, settlement_name, deed_k, fine_cp,
			],
		})

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:1021")
	_append_bark({
		"actor_id": guard.actor_id,
		"speaker_name": guard.display_name,
		"role": guard.role,
		"trait_pole": guard.dominant_trait_pole(),
		"venue": guard.current_zone,
		"tick": sim_tick,
		"kind": "arrest",
		"text": "Halt in the name of the Watch! You answer to the magistrate for this %s!" % deed_k.to_lower(),
	})

	# Stand down ALL guards pursuing this alarm so they resume patrol cleanly
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:1033")
	var resolved_alarm := guard.pursue_alarm_id
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:1034")
	for aid: int in _sorted_ids():
		var ob: NpcBrain = npcs_by_id[aid]
		if ob.pursue_slot == slot and (ob.pursue_alarm_id == resolved_alarm or resolved_alarm == 0):
			ob.clear_pursuit()
			ob.set_state(NpcBrain.STATE_PATROL_ROUTE, sim_tick)

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _apprehend_slot:1040")
	return warrant


# ==============================================================================
# MAIN SIMULATION STEP (PURE INTEGER, < 2.0 ms FOR 64 NPCs)
# ==============================================================================

## Advances all Bubble-tier NPCs by one deterministic tick at `sim_tick` (1 tick = 1 minute).
## `opts`: `{dt_sec: int (default 5), weather: Dictionary, market_day: bool, emit_barks: bool}`.
func step_tick(sim_tick: int, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1051")
	current_sim_tick = maxi(0, sim_tick)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1052")
	bubble_tick += 1
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1053")
	var dt_sec := clampi(int(opts.get("dt_sec", 5)), 1, 120)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1054")
	if opts.has("weather") and opts["weather"] is Dictionary:
		set_weather(opts["weather"] as Dictionary)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1056")
	if opts.has("market_day"):
		is_market_day = bool(opts["market_day"])
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1058")
	var emit_barks := bool(opts.get("emit_barks", true))

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1060")
	var severe := NpcBrain.is_severe_weather(current_weather)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1061")
	var ids := _sorted_ids()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1062")
	var n := ids.size()

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1064")
	var state_counts := PackedInt32Array()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1065")
	state_counts.resize(NpcBrain.STATE_NAMES.size())
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1066")
	var arrests_this_tick: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1067")
	var barks_this_tick: Array[Dictionary] = []

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1069")
	var awake_civilians := 0
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1070")
	var indoors_awake_civilians := 0
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1071")
	var outdoor_sched_civilians := 0
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1072")
	var sheltered_civilians := 0
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1073")
	var guards_holding_post := 0
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1074")
	var market_crowd_count := 0
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1075")
	var tavern_crowd_count := 0

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1077")
	for idx in n:
		var aid := ids[idx]
		var b: NpcBrain = npcs_by_id[aid]

		# 1. Persistent jailed/injured Bubble overrides hold cleanly until expiry/heal
		if b.bubble_override == NpcBrain.OVERRIDE_JAILED:
			if b.jail_until_tick == 0 or current_sim_tick < b.jail_until_tick:
				b.target_zone = "barracks"
				b.current_zone = "barracks"
				b.is_indoors = true
				b.set_state(NpcBrain.STATE_SLEEP, current_sim_tick)
				state_counts[b.state] += 1
				continue
			b.bubble_override = NpcBrain.OVERRIDE_NONE
			b.override_reason = ""
			b.jail_until_tick = 0

		if b.bubble_override == NpcBrain.OVERRIDE_INJURED and b.hp_pct < 40:
			var hz_home := b.home_zone
			var ha := _zone_anchor_for_actor(hz_home, aid, 7)
			b.target_zone = hz_home
			b.target_x_mm = ha.x
			b.target_z_mm = ha.y
			b.set_state(NpcBrain.STATE_SEEK_SHELTER, current_sim_tick)
			b.move_toward_target(NpcBrain.WALK_SPEED_MM_S, dt_sec, WORLD_W_MM, WORLD_H_MM)
			b.current_zone = _zone_containing_point(b.x_mm, b.z_mm)
			b.is_indoors = zone_is_roofed(b.current_zone)
			state_counts[b.state] += 1
			continue

		# 2. Active Guard Pursuit (highest priority for alerted guards, isolated per pursue_slot!)
		if b.state == NpcBrain.STATE_PURSUE_SUSPECT and b.pursue_slot >= 0:
			if players_by_slot.has(b.pursue_slot):
				var target_p: Dictionary = players_by_slot[b.pursue_slot]
				var tx := int(target_p["x_mm"])
				var tz := int(target_p["z_mm"])
				var dist_to_p := NpcBrain.dist_mm(b.x_mm, b.z_mm, tx, tz)
				b.target_x_mm = tx
				b.target_z_mm = tz
				b.cloak_up = severe
				if dist_to_p > NpcBrain.ESCAPE_RADIUS_MM:
					b.pursuit_lost_ticks += 1
					if b.pursuit_lost_ticks >= 10:
						var last_x := tx
						var last_z := tz
						b.clear_pursuit()
						b.assign_investigation(last_x, last_z, 4, "lost_suspect", current_sim_tick)
				else:
					b.pursuit_lost_ticks = 0
					b.move_toward_target(NpcBrain.PURSUE_SPEED_MM_S, dt_sec, WORLD_W_MM, WORLD_H_MM)
					b.current_zone = _zone_containing_point(b.x_mm, b.z_mm)
					b.is_indoors = zone_is_roofed(b.current_zone)
					var post_d := NpcBrain.dist_mm(b.x_mm, b.z_mm, tx, tz)
					if post_d <= NpcBrain.CATCH_RADIUS_MM:
						var arr := _apprehend_slot(b, b.pursue_slot, current_sim_tick)
						arrests_this_tick.append(arr)
				state_counts[b.state] += 1
				continue
			else:
				b.clear_pursuit()

		# 3. Active Hazard Response (fire / combat)
		var nearest_hz := _nearest_active_hazard(b.x_mm, b.z_mm)
		if not nearest_hz.is_empty():
			var h_dist := int(nearest_hz["dist_mm"])
			var h_rad := int(nearest_hz["radius_mm"]) + 12000
			if h_dist <= h_rad:
				var hx := int(nearest_hz["x_mm"])
				var hz_z := int(nearest_hz["z_mm"])
				if b.is_guard() or b.bold() >= 40:
					# Guards & Bold >= 40 civilians respond directly to fire/combat!
					b.set_state(NpcBrain.STATE_INVESTIGATE_ALARM, current_sim_tick)
					b.target_x_mm = hx
					b.target_z_mm = hz_z
					b.cloak_up = severe and b.is_guard()
					b.move_toward_target(NpcBrain.SHELTER_SPEED_MM_S, dt_sec, WORLD_W_MM, WORLD_H_MM)
					b.current_zone = _zone_containing_point(b.x_mm, b.z_mm)
					b.is_indoors = zone_is_roofed(b.current_zone)
					state_counts[b.state] += 1
					continue
				elif b.bold() < 0 or int(nearest_hz["severity"]) >= 70:
					# Timid (Bold < 0) civilians flee directly away from hazard!
					b.set_state(NpcBrain.STATE_FLEE_HAZARD, current_sim_tick)
					b.bubble_override = NpcBrain.OVERRIDE_FLEEING
					b.override_reason = "flee_%s_%d" % [String(nearest_hz["kind"]), int(nearest_hz["hazard_id"])]
					var away_x := b.x_mm - hx
					var away_z := b.z_mm - hz_z
					var ad := NpcBrain.isqrt(away_x * away_x + away_z * away_z)
					if ad == 0:
						away_x = 1000
						away_z = 0
						ad = 1000
					b.target_x_mm = clampi(b.x_mm + (away_x * 24000) / ad, 4000, WORLD_W_MM - 4000)
					b.target_z_mm = clampi(b.z_mm + (away_z * 24000) / ad, 4000, WORLD_H_MM - 4000)
					b.move_toward_target(NpcBrain.FLEE_SPEED_MM_S, dt_sec, WORLD_W_MM, WORLD_H_MM)
					b.current_zone = _zone_containing_point(b.x_mm, b.z_mm)
					b.is_indoors = zone_is_roofed(b.current_zone)
					state_counts[b.state] += 1
					continue

		# 4. Ongoing Investigation (unidentified alarm / search)
		if b.state == NpcBrain.STATE_INVESTIGATE_ALARM and b.investigate_ticks_left > 0:
			b.investigate_ticks_left -= 1
			b.target_x_mm = b.investigate_x_mm
			b.target_z_mm = b.investigate_z_mm
			b.cloak_up = severe and b.is_guard()
			b.move_toward_target(NpcBrain.SHELTER_SPEED_MM_S, dt_sec, WORLD_W_MM, WORLD_H_MM)
			b.current_zone = _zone_containing_point(b.x_mm, b.z_mm)
			b.is_indoors = zone_is_roofed(b.current_zone)
			state_counts[b.state] += 1
			continue

		# Clear transient flee override once hazards are cleared
		if b.bubble_override == NpcBrain.OVERRIDE_FLEEING and hazards.is_empty():
			b.bubble_override = NpcBrain.OVERRIDE_NONE
			b.override_reason = ""

		# 5. Base 24-Hour Routine Evaluation + Weather Sheltering Override
		var routine := b.evaluate_base_routine(current_sim_tick, is_market_day)
		var want_state := int(routine["state"])
		var want_zone := String(routine["zone"])
		var outdoor_exp := bool(routine["outdoor_exposure"])

		if not b.is_guard() and want_state != NpcBrain.STATE_SLEEP:
			awake_civilians += 1
			if outdoor_exp:
				outdoor_sched_civilians += 1

		var move_speed := NpcBrain.WALK_SPEED_MM_S
		if severe:
			if want_state == NpcBrain.STATE_SLEEP:
				# Negative control: indoor sleeping actors stay asleep during storms!
				b.cloak_up = false
			elif b.is_guard() and b.bold() >= 0:
				# Bold guards pull cloaks up and HOLD key posts / patrol route!
				b.cloak_up = true
				guards_holding_post += 1
			elif not b.is_guard() and (outdoor_exp or not b.is_indoors):
				# Non-guard outdoor civilians seek nearest roofed shelter smoothly!
				want_state = NpcBrain.STATE_SEEK_SHELTER
				want_zone = nearest_roofed_zone(b.x_mm, b.z_mm, b.home_zone)
				move_speed = NpcBrain.SHELTER_SPEED_MM_S
				b.bubble_override = NpcBrain.OVERRIDE_SHELTERING
				b.override_reason = "weather_%s" % String(current_weather["state"])
		else:
			b.cloak_up = false
			if b.bubble_override == NpcBrain.OVERRIDE_SHELTERING:
				b.bubble_override = NpcBrain.OVERRIDE_NONE
				b.override_reason = ""

		b.set_state(want_state, current_sim_tick)

		# 6. Target Navigation & Guard Patrol Loop Advancement
		if want_state == NpcBrain.STATE_PATROL_ROUTE and want_zone == "patrol_loop":
			var wp := patrol_waypoints[b.patrol_wp_idx % patrol_waypoints.size()]
			b.target_zone = "patrol_loop"
			b.target_x_mm = wp.x
			b.target_z_mm = wp.y
			var arrived := b.move_toward_target(move_speed, dt_sec, WORLD_W_MM, WORLD_H_MM)
			if arrived:
				b.patrol_wp_idx = (b.patrol_wp_idx + 1) % patrol_waypoints.size()
			# Patrol watch checks nearby wanted players (respecting DisguiseSim!)
			_guard_patrol_spot_wanted(b, current_sim_tick)
		else:
			if b.target_zone != want_zone:
				var anchor := _zone_anchor_for_actor(want_zone, aid, current_sim_tick / 60)
				b.target_zone = want_zone
				b.target_x_mm = anchor.x
				b.target_z_mm = anchor.y
			b.move_toward_target(move_speed, dt_sec, WORLD_W_MM, WORLD_H_MM)

		b.current_zone = _zone_containing_point(b.x_mm, b.z_mm)
		b.is_indoors = zone_is_roofed(b.current_zone)

		if not b.is_guard() and want_state != NpcBrain.STATE_SLEEP:
			if b.is_indoors:
				indoors_awake_civilians += 1
			if b.state == NpcBrain.STATE_SEEK_SHELTER:
				sheltered_civilians += 1
		if b.state == NpcBrain.STATE_MARKET_BROWSE and b.target_zone == "market_square":
			market_crowd_count += 1
		elif b.state == NpcBrain.STATE_TAVERN_SOCIAL and b.target_zone == "tavern":
			tavern_crowd_count += 1

		state_counts[b.state] += 1

	# 7. Organic Market & Tavern Conversation Rings + Non-Repeating Social Barks
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1264")
	barks_this_tick = _update_crowd_rings_and_barks(emit_barks)

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1266")
	var elapsed_usec := Time.get_ticks_usec() - t0
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1267")
	var state_dict: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1268")
	for si in NpcBrain.STATE_NAMES.size():
		state_dict[NpcBrain.STATE_NAMES[si]] = int(state_counts[si])

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1271")
	var sheltered_ratio_bp := 10000 if awake_civilians == 0 else (indoors_awake_civilians * 10000) / awake_civilians
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1272")
	var outdoor_sheltered_bp := 0 if outdoor_sched_civilians == 0 else (sheltered_civilians * 10000) / outdoor_sched_civilians

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd step_tick:1274")
	return {
		"ok": true,
		"sim_tick": current_sim_tick,
		"bubble_tick": bubble_tick,
		"npc_count": n,
		"elapsed_usec": elapsed_usec,
		"elapsed_ms": float(elapsed_usec) / 1000.0,
		"severe_weather": severe,
		"market_day": is_market_day,
		"state_counts": state_dict,
		"market_crowd_count": market_crowd_count,
		"tavern_crowd_count": tavern_crowd_count,
		"awake_civilians": awake_civilians,
		"indoors_awake_civilians": indoors_awake_civilians,
		"sheltered_civilians": sheltered_civilians,
		"sheltered_ratio_bp": sheltered_ratio_bp,
		"outdoor_sheltered_ratio_bp": outdoor_sheltered_bp,
		"guards_holding_post": guards_holding_post,
		"crowd_ring_count": crowd_rings.size(),
		"arrests": arrests_this_tick,
		"barks": barks_this_tick,
	}


func _nearest_active_hazard(x_mm: int, z_mm: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _nearest_active_hazard:1300")
	var best_d := 1 << 60
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _nearest_active_hazard:1301")
	for h: Dictionary in hazards:
		if not bool(h.get("active", true)):
			continue
		var d := NpcBrain.dist_mm(x_mm, z_mm, int(h["x_mm"]), int(h["z_mm"]))
		if d < best_d:
			best_d = d
			best = h.duplicate()
			best["dist_mm"] = d
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _nearest_active_hazard:1309")
	return best


func _guard_patrol_spot_wanted(guard: NpcBrain, sim_tick: int) -> void:
	var zzt := Time.get_ticks_usec()
	for s: int in active_player_slots():
		var p: Dictionary = players_by_slot[s]
		if not bool(p.get("wanted", false)) or bool(p.get("jailed", false)):
			continue
		var px := int(p["x_mm"])
		var pz := int(p["z_mm"])
		var d := NpcBrain.dist_mm(guard.x_mm, guard.z_mm, px, pz)
		if d > 15000:
			continue
		if not has_clear_los_mm(guard.x_mm, guard.z_mm, px, pz):
			continue
		var spotted := true
		if disguise_sim != null:
			var dg := disguise_sim.get_disguise(s)
			if bool(dg.get("active", false)) and not bool(dg.get("blown", false)):
				var chk := disguise_sim.evaluate_recognition(s, {
					"npc_id": guard.actor_id & 0x7FFFFFFF,
					"role": "guard",
					"faction": "crown_watch",
					"rank": 2,
					"distance_m": float(d) * 0.001,
					"familiarity": 0.20,
					"is_eyewitness": false,
					"spoke_to_npc": false,
					"light_level": float(int(p.get("light_exposure_bp", 8000))) / 10000.0,
					"settlement_id": settlement_id,
				}, sim_tick)
				spotted = bool(chk.get("ok", false)) and bool((chk["check"] as Dictionary).get("recognized", false))
		if spotted:
			guard.assign_pursuit(s, 0, "Theft", "crown_watch", maxi(40, int(p.get("bounty_cp", 40))), px, pz, sim_tick)
			return


func _update_crowd_rings_and_barks(emit_barks: bool) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	crowd_rings.clear()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _update_crowd_rings_and_barks:1348")
	var emitted: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _update_crowd_rings_and_barks:1349")
	var ids := _sorted_ids()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _update_crowd_rings_and_barks:1350")
	for aid: int in ids:
		(npcs_by_id[aid] as NpcBrain).crowd_ring_id = 0

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _update_crowd_rings_and_barks:1353")
	var venue_buckets := {
		"market_square": [] as Array[int],
		"tavern": [] as Array[int],
	}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _update_crowd_rings_and_barks:1357")
	for aid: int in ids:
		var b: NpcBrain = npcs_by_id[aid]
		if b.state == NpcBrain.STATE_MARKET_BROWSE and b.current_zone == "market_square":
			(venue_buckets["market_square"] as Array).append(aid)
		elif b.state == NpcBrain.STATE_TAVERN_SOCIAL and b.current_zone == "tavern":
			(venue_buckets["tavern"] as Array).append(aid)

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _update_crowd_rings_and_barks:1364")
	var ring_radius_sq := DEFAULT_RING_RADIUS_MM * DEFAULT_RING_RADIUS_MM
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _update_crowd_rings_and_barks:1365")
	var headline := world_news[world_news.size() - 1] if not world_news.is_empty() else ""

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _update_crowd_rings_and_barks:1367")
	for venue: String in ["market_square", "tavern"]:
		var members: Array = venue_buckets[venue]
		var assigned: Dictionary = {}
		for i in members.size():
			var seed_id := int(members[i])
			if assigned.has(seed_id):
				continue
			var sb: NpcBrain = npcs_by_id[seed_id]
			var group: Array[int] = [seed_id]
			assigned[seed_id] = true
			for j in range(i + 1, members.size()):
				if group.size() >= 5:
					break
				var oid := int(members[j])
				if assigned.has(oid):
					continue
				var ob: NpcBrain = npcs_by_id[oid]
				var dx := ob.x_mm - sb.x_mm
				var dz := ob.z_mm - sb.z_mm
				if dx * dx + dz * dz <= ring_radius_sq:
					group.append(oid)
					assigned[oid] = true
			if group.size() < 2:
				continue

			_ring_seq += 1
			var rid := _ring_seq
			var sum_x := 0
			var sum_z := 0
			for mid: int in group:
				var mb: NpcBrain = npcs_by_id[mid]
				sum_x += mb.x_mm
				sum_z += mb.z_mm
			var cx := sum_x / group.size()
			var cz := sum_z / group.size()
			for mid: int in group:
				var mb: NpcBrain = npcs_by_id[mid]
				mb.crowd_ring_id = rid
				mb.face_toward(cx, cz)

			var ring_rec := {
				"ring_id": rid,
				"venue": venue,
				"center_x_mm": cx,
				"center_z_mm": cz,
				"member_ids": group,
				"news_topic": headline,
			}
			crowd_rings.append(ring_rec)

			if emit_barks:
				# Pick 1 eligible deterministic speaker in this conversation ring
				var sp_idx := RealmRng.draw_int_range(world_seed, rid, RealmRng.STREAM_CNT_TEXT, current_sim_tick, bubble_tick, 0, group.size() - 1)
				var sp_id := group[sp_idx]
				var sp_b: NpcBrain = npcs_by_id[sp_id]
				if current_sim_tick - sp_b.last_bark_tick >= 2 or sp_b.total_barks_emitted == 0:
					var bk := sp_b.pick_social_bark(world_seed, current_sim_tick, venue, headline, _recent_bark_hashes)
					bk["kind"] = "social_ring"
					bk["ring_id"] = rid
					_append_bark(bk)
					var th := int(bk["text_hash"])
					_recent_bark_hashes.append(th)
					if _recent_bark_hashes.size() > MAX_RECENT_BARK_HASHES:
						_recent_bark_hashes.remove_at(0)
					emitted.append(bk)

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _update_crowd_rings_and_barks:1433")
	return emitted


func _append_bark(entry: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	bark_log.append(entry.duplicate(true))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _append_bark:1438")
	if bark_log.size() > MAX_BARK_LOG:
		bark_log.remove_at(0)


# ==============================================================================
# LOSSLESS REGION <-> BUBBLE PROMOTION & DEMOTION (GAME_PLAN §7.1 RISK #7)
# ==============================================================================

static func _bubble_role_from_region(r_role: int, actor_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	match r_role:
		RegionSchedules.ROLE_GUARD:
			return {"role": "guard", "subrole": "watch"}
		RegionSchedules.ROLE_TRADER:
			return {"role": "merchant", "subrole": "trader"}
		RegionSchedules.ROLE_BANKER:
			return {"role": "merchant", "subrole": "banker"}
		RegionSchedules.ROLE_FERRYMAN:
			return {"role": "ferryman", "subrole": "ferryman"}
		RegionSchedules.ROLE_MASON:
			return {"role": "blacksmith", "subrole": "mason"}
		RegionSchedules.ROLE_FARMER:
			return {"role": "farmer", "subrole": "farmer"}
		RegionSchedules.ROLE_PRIEST:
			return {"role": "priest", "subrole": "priest"}
		_:
			# Resident cohort deterministically hydrates into village specialist roles
			const RES_CYCLE: PackedStringArray = ["baker", "blacksmith", "tavernkeep", "resident"]
			var pick := RES_CYCLE[posmod(actor_slot, RES_CYCLE.size())]
			return {"role": pick, "subrole": "resident"}


static func _bubble_state_from_region(role: String, phase: int, ovr: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	match ovr:
		RegionSchedules.OVR_STORM_SHELTER:
			return {"state": NpcBrain.STATE_SEEK_SHELTER, "zone": "tavern", "override": NpcBrain.OVERRIDE_SHELTERING}
		RegionSchedules.OVR_SIEGE_WALLS:
			return {"state": NpcBrain.STATE_PATROL_ROUTE, "zone": "patrol_loop", "override": NpcBrain.OVERRIDE_PURSUING}
		RegionSchedules.OVR_SIEGE_SHELTER:
			return {"state": NpcBrain.STATE_FLEE_HAZARD, "zone": NpcBrain.default_home_zone_for(role), "override": NpcBrain.OVERRIDE_FLEEING}
		RegionSchedules.OVR_MARKET_DAY:
			return {"state": NpcBrain.STATE_MARKET_BROWSE, "zone": "market_square", "override": NpcBrain.OVERRIDE_NONE}
		RegionSchedules.OVR_FERRY_DUTY:
			return {"state": NpcBrain.STATE_WORK_SHIFT, "zone": "docks", "override": NpcBrain.OVERRIDE_NONE}
		RegionSchedules.OVR_WALL_REPAIR:
			return {"state": NpcBrain.STATE_WORK_SHIFT, "zone": "smithy", "override": NpcBrain.OVERRIDE_NONE}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _bubble_state_from_region:1483")
	match phase:
		RegionSchedules.PHASE_SLEEP:
			return {"state": NpcBrain.STATE_SLEEP, "zone": NpcBrain.default_home_zone_for(role), "override": NpcBrain.OVERRIDE_NONE}
		RegionSchedules.PHASE_DAWN_CHORES:
			return {"state": NpcBrain.STATE_DAWN_CHORES, "zone": NpcBrain.default_work_zone_for(role), "override": NpcBrain.OVERRIDE_NONE}
		RegionSchedules.PHASE_WORK_MORNING, RegionSchedules.PHASE_WORK_AFTERNOON:
			if role == "guard":
				return {"state": NpcBrain.STATE_PATROL_ROUTE, "zone": "patrol_loop", "override": NpcBrain.OVERRIDE_NONE}
			if role == "priest" and phase == RegionSchedules.PHASE_WORK_MORNING:
				return {"state": NpcBrain.STATE_CHAPEL_PRAYER, "zone": "chapel", "override": NpcBrain.OVERRIDE_NONE}
			return {"state": NpcBrain.STATE_WORK_SHIFT, "zone": NpcBrain.default_work_zone_for(role), "override": NpcBrain.OVERRIDE_NONE}
		RegionSchedules.PHASE_MIDDAY_MEAL, RegionSchedules.PHASE_MARKET_SOCIAL:
			return {"state": NpcBrain.STATE_MARKET_BROWSE, "zone": "market_square", "override": NpcBrain.OVERRIDE_NONE}
		RegionSchedules.PHASE_TAVERN_EVENING:
			return {"state": NpcBrain.STATE_TAVERN_SOCIAL, "zone": "tavern", "override": NpcBrain.OVERRIDE_NONE}
		RegionSchedules.PHASE_NIGHT_WATCH:
			return {"state": NpcBrain.STATE_PATROL_ROUTE, "zone": "patrol_loop", "override": NpcBrain.OVERRIDE_NONE}
		_:
			return {"state": NpcBrain.STATE_WORK_SHIFT, "zone": NpcBrain.default_work_zone_for(role), "override": NpcBrain.OVERRIDE_NONE}


## Hydrates Bubble-tier NPCs deterministically from RegionSchedules when entering `p_settlement_id`.
## Restores exact sparse Bubble overrides (injured, jailed, fleeing, pursuing, sheltering).
func promote_from_region(region_schedules: RegionSchedules, p_settlement_id: int, sim_tick: int = -1, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if region_schedules == null or region_schedules.actor_ids.is_empty():
		return {"ok": false, "error": "empty_region_schedules"}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1509")
	var target_si := -1
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1510")
	for si in region_schedules.settlement_ids.size():
		if int(region_schedules.settlement_ids[si]) == p_settlement_id:
			target_si = si
			break
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1514")
	if target_si < 0:
		return {"ok": false, "error": "unknown_settlement_id:%d" % p_settlement_id}

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1517")
	world_seed = region_schedules.world_seed
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1518")
	settlement_id = p_settlement_id
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1519")
	current_sim_tick = region_schedules.last_tick if sim_tick < 0 else sim_tick
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1520")
	npcs_by_id.clear()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1521")
	_sorted_dirty = true

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1523")
	var sparse_overrides: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1524")
	if opts.has("actor_overrides") and opts["actor_overrides"] is Dictionary:
		sparse_overrides = opts["actor_overrides"] as Dictionary
	elif _demoted_overrides_by_settlement.has(p_settlement_id):
		sparse_overrides = _demoted_overrides_by_settlement[p_settlement_id] as Dictionary

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1529")
	var promoted_ids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1530")
	var restored_ovr_count := 0
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1531")
	var local_k := 0

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1533")
	for i in region_schedules.actor_ids.size():
		if int(region_schedules.actor_settlement_idx[i]) != target_si:
			continue
		var aid := int(region_schedules.actor_ids[i])
		var r_role := int(region_schedules.actor_role[i])
		var r_slot := int(region_schedules.actor_slot[i])
		var r_shift := int(region_schedules.actor_shift_min[i])
		var r_phase := int(region_schedules.actor_phase[i])
		var r_ovr := int(region_schedules.actor_override[i])

		var mapped := _bubble_role_from_region(r_role, r_slot)
		var b_role := String(mapped["role"])
		var b_sub := String(mapped["subrole"])
		var first_i := RealmRng.draw_int_range(world_seed, aid, RealmRng.STREAM_GEN_NAME, 1, 0, 0, FIRST_NAMES_A.size() - 1)
		var last_i := RealmRng.draw_int_range(world_seed, aid, RealmRng.STREAM_GEN_NAME, 2, 0, 0, SURNAMES_B.size() - 1)
		var nm := "%s %s" % [FIRST_NAMES_A[first_i], SURNAMES_B[last_i]]
		var tr := _generate_role_traits(aid, b_role, local_k)
		var h_zone := NpcBrain.default_home_zone_for(b_role)
		if h_zone == "homes_west" and (r_slot & 1) == 1:
			h_zone = "homes_east"
		var w_zone := NpcBrain.default_work_zone_for(b_role)

		var init_map := _bubble_state_from_region(b_role, r_phase, r_ovr)
		var init_z := String(init_map["zone"])
		var wp_idx := local_k % patrol_waypoints.size()
		var anchor := patrol_waypoints[wp_idx] if init_z == "patrol_loop" else _zone_anchor_for_actor(init_z, aid, 0)

		var brain := NpcBrain.new({
			"actor_id": aid,
			"display_name": nm,
			"role": b_role,
			"subrole": b_sub,
			"culture": settlement_culture,
			"shift_min": r_shift,
			"shift_parity": r_slot & 1,
			"region_actor_idx": i,
			"region_role_code": r_role,
			"traits": tr,
			"home_zone": h_zone,
			"work_zone": w_zone,
			"x_mm": anchor.x,
			"z_mm": anchor.y,
			"target_x_mm": anchor.x,
			"target_z_mm": anchor.y,
			"current_zone": _zone_containing_point(anchor.x, anchor.y),
			"target_zone": init_z,
			"is_indoors": zone_is_roofed(_zone_containing_point(anchor.x, anchor.y)),
			"patrol_wp_idx": wp_idx,
			"state": int(init_map["state"]),
			"bubble_override": String(init_map["override"]),
		})

		# Re-hydrate exact sparse Bubble-tier overrides (injured/jailed/fleeing/pursuing/sheltering)
		var ovr_rec: Variant = null
		if sparse_overrides.has(aid):
			ovr_rec = sparse_overrides[aid]
		elif sparse_overrides.has(str(aid)):
			ovr_rec = sparse_overrides[str(aid)]
		if ovr_rec is Dictionary and not (ovr_rec as Dictionary).is_empty():
			brain.apply_handoff_override(ovr_rec as Dictionary, current_sim_tick)
			restored_ovr_count += 1

		npcs_by_id[aid] = brain
		promoted_ids.append(aid)
		local_k += 1

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1599")
	_sorted_dirty = true
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd promote_from_region:1600")
	return {
		"ok": true,
		"settlement_id": p_settlement_id,
		"settlement_idx": target_si,
		"promoted_count": promoted_ids.size(),
		"restored_override_count": restored_ovr_count,
		"actor_ids": promoted_ids,
	}


## Demotes Bubble-tier NPCs back into RegionSchedules cleanly upon leaving the settlement.
## Writes schema-valid RegionSchedules.OVR_* codes into `region_schedules.actor_override`
## and preserves sparse Bubble-tier overrides (injured/jailed/fleeing/pursuing/sheltering).
func demote_to_region(region_schedules: RegionSchedules, sim_tick: int = -1, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if region_schedules == null:
		return {"ok": false, "error": "null_region_schedules"}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd demote_to_region:1616")
	var use_tick := current_sim_tick if sim_tick < 0 else sim_tick
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd demote_to_region:1617")
	var region_written := 0
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd demote_to_region:1618")
	var sparse_bubble: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd demote_to_region:1619")
	var demoted_count := 0

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd demote_to_region:1621")
	for aid: int in _sorted_ids():
		var b: NpcBrain = npcs_by_id[aid]
		demoted_count += 1
		var r_idx := b.region_actor_idx
		if r_idx >= 0 and r_idx < region_schedules.actor_override.size() and int(region_schedules.actor_ids[r_idx]) == aid:
			var r_ovr := b.region_override_code(is_market_day)
			region_schedules.actor_override[r_idx] = r_ovr
			if r_ovr != RegionSchedules.OVR_NONE:
				region_written += 1
		var hovr := b.export_handoff_override()
		if not hovr.is_empty():
			sparse_bubble[aid] = hovr

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd demote_to_region:1634")
	region_schedules.last_tick = use_tick
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd demote_to_region:1635")
	region_schedules._recompute_phases_from_overrides()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd demote_to_region:1636")
	_demoted_overrides_by_settlement[settlement_id] = sparse_bubble.duplicate(true)

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd demote_to_region:1638")
	if bool(opts.get("clear_bubble", true)):
		npcs_by_id.clear()
		crowd_rings.clear()
		_sorted_dirty = true

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd demote_to_region:1643")
	return {
		"ok": true,
		"settlement_id": settlement_id,
		"tick": use_tick,
		"demoted_count": demoted_count,
		"region_overrides_written": region_written,
		"sparse_override_count": sparse_bubble.size(),
		"actor_overrides": sparse_bubble,
		"region_hash": region_schedules.state_hash(),
	}


# ==============================================================================
# LOSSLESS $i64 STATE EXPORT / IMPORT & SaveGame FORMAT-3 `.rlmsav` ROUND-TRIP
# (ZERO to_dict/from_dict/save/load so tools/save_audit/save_audit.py stays 0-error)
# ==============================================================================

func state_hash() -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant(export_state_dict(false))


func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var npcs_out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1666")
	for aid: int in _sorted_ids():
		npcs_out.append((npcs_by_id[aid] as NpcBrain).export_state_dict())

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1669")
	var players_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1670")
	for s: int in active_player_slots():
		players_out[str(s)] = (players_by_slot[s] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1673")
	var warrants_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1674")
	var wkeys: Array[int] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1675")
	for k in warrants_by_slot.keys():
		wkeys.append(int(k))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1677")
	wkeys.sort()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1678")
	for s: int in wkeys:
		warrants_out[str(s)] = (warrants_by_slot[s] as Array).duplicate(true)

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1681")
	var demoted_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1682")
	var d_sids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1683")
	for sid_v in _demoted_overrides_by_settlement.keys():
		d_sids.append(int(sid_v))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1685")
	d_sids.sort()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1686")
	for sid: int in d_sids:
		var inner_in: Dictionary = _demoted_overrides_by_settlement[sid]
		var inner_out: Dictionary = {}
		var inner_keys: Array[int] = []
		for ak in inner_in.keys():
			inner_keys.append(int(ak))
		inner_keys.sort()
		for aid_k: int in inner_keys:
			inner_out[str(aid_k)] = (inner_in[aid_k] as Dictionary).duplicate(true)
		demoted_out[str(sid)] = inner_out

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1697")
	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"settlement_id": settlement_id,
		"settlement_name": settlement_name,
		"settlement_culture": settlement_culture,
		"current_sim_tick": current_sim_tick,
		"bubble_tick": bubble_tick,
		"is_market_day": is_market_day,
		"current_weather": current_weather.duplicate(true),
		"npcs": npcs_out,
		"players_by_slot": players_out,
		"warrants_by_slot": warrants_out,
		"alarms": alarms.duplicate(true),
		"hazards": hazards.duplicate(true),
		"crowd_rings": crowd_rings.duplicate(true),
		"world_news": world_news.duplicate(),
		"bark_log": bark_log.duplicate(true),
		"crime_log": crime_log.duplicate(true),
		"arrest_log": arrest_log.duplicate(true),
		"recent_bark_hashes": _recent_bark_hashes.duplicate(),
		"demoted_overrides": demoted_out,
		"alarm_seq": _alarm_seq,
		"hazard_seq": _hazard_seq,
		"crime_seq": _crime_seq,
		"arrest_seq": _arrest_seq,
		"ring_seq": _ring_seq,
	}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1726")
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd export_state_dict:1728")
	return body


func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1734")
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1735")
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_bubble_ai_format"}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1737")
	var sv := NpcBrain._as_i64(d.get("schema_version", -1))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1738")
	if not bool(sv["ok"]) or int(sv["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_bubble_ai_schema_version"}

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1741")
	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String) or String(got_chk) == "":
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1750")
	var p_seed := NpcBrain._as_i64(d.get("world_seed", null))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1751")
	var p_sid := NpcBrain._as_i64(d.get("settlement_id", null))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1752")
	var p_tick := NpcBrain._as_i64(d.get("current_sim_tick", null))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1753")
	var p_btick := NpcBrain._as_i64(d.get("bubble_tick", null))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1754")
	var p_aseq := NpcBrain._as_i64(d.get("alarm_seq", 0))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1755")
	var p_hseq := NpcBrain._as_i64(d.get("hazard_seq", 0))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1756")
	var p_cseq := NpcBrain._as_i64(d.get("crime_seq", 0))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1757")
	var p_rseq := NpcBrain._as_i64(d.get("arrest_seq", 0))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1758")
	var p_gseq := NpcBrain._as_i64(d.get("ring_seq", 0))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1759")
	if not (bool(p_seed["ok"]) and bool(p_sid["ok"]) and bool(p_tick["ok"]) and bool(p_btick["ok"])
			and bool(p_aseq["ok"]) and bool(p_hseq["ok"]) and bool(p_cseq["ok"]) and bool(p_rseq["ok"]) and bool(p_gseq["ok"])):
		return {"ok": false, "error": "invalid_header_ints"}

	# Stage NPCs atomically so any error leaves live state untouched
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1764")
	var npcs_in: Variant = d.get("npcs", null)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1765")
	if not (npcs_in is Array):
		return {"ok": false, "error": "invalid_npcs_array"}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1767")
	var staged_npcs: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1768")
	for nv in (npcs_in as Array):
		var nb := NpcBrain.new()
		var ir := nb.import_state_dict(nv)
		if not bool(ir["ok"]):
			return {"ok": false, "error": "npc:" + String(ir["error"])}
		staged_npcs[nb.actor_id] = nb

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1775")
	var players_in: Variant = d.get("players_by_slot", {})
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1776")
	if not (players_in is Dictionary):
		return {"ok": false, "error": "invalid_players_by_slot"}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1778")
	var staged_players: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1779")
	for sk in (players_in as Dictionary).keys():
		var sks := String(sk)
		if not sks.is_valid_int():
			return {"ok": false, "error": "invalid_player_slot_key"}
		var s := sks.to_int()
		if not is_valid_slot(s) or not ((players_in as Dictionary)[sk] is Dictionary):
			return {"ok": false, "error": "invalid_player_slot_entry"}
		staged_players[s] = ((players_in as Dictionary)[sk] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1788")
	var warrants_in: Variant = d.get("warrants_by_slot", {})
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1789")
	if not (warrants_in is Dictionary):
		return {"ok": false, "error": "invalid_warrants_by_slot"}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1791")
	var staged_warrants: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1792")
	for wk in (warrants_in as Dictionary).keys():
		var wks := String(wk)
		if not wks.is_valid_int() or not ((warrants_in as Dictionary)[wk] is Array):
			return {"ok": false, "error": "invalid_warrant_slot"}
		staged_warrants[wks.to_int()] = ((warrants_in as Dictionary)[wk] as Array).duplicate(true)

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1798")
	var dem_in: Variant = d.get("demoted_overrides", {})
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1799")
	if not (dem_in is Dictionary):
		return {"ok": false, "error": "invalid_demoted_overrides"}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1801")
	var staged_dem: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1802")
	for sid_k in (dem_in as Dictionary).keys():
		var sid_s := String(sid_k)
		if not sid_s.is_valid_int() or not ((dem_in as Dictionary)[sid_k] is Dictionary):
			return {"ok": false, "error": "invalid_demoted_settlement"}
		var inner_m: Dictionary = {}
		var raw_inner: Dictionary = (dem_in as Dictionary)[sid_k]
		for ak in raw_inner.keys():
			var aks := String(ak)
			if not aks.is_valid_int() or not (raw_inner[ak] is Dictionary):
				return {"ok": false, "error": "invalid_demoted_actor_key"}
			inner_m[aks.to_int()] = (raw_inner[ak] as Dictionary).duplicate(true)
		staged_dem[sid_s.to_int()] = inner_m

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1815")
	var clean_news: Array[String] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1816")
	for nw in (d.get("world_news", []) as Array):
		clean_news.append(String(nw))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1818")
	var clean_hashes: Array[int] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1819")
	for hv in (d.get("recent_bark_hashes", []) as Array):
		var hp := NpcBrain._as_i64(hv)
		if not bool(hp["ok"]):
			return {"ok": false, "error": "invalid_bark_hash"}
		clean_hashes.append(int(hp["value"]))

	# Atomic commit
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1826")
	world_seed = int(p_seed["value"])
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1827")
	settlement_id = int(p_sid["value"])
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1828")
	settlement_name = String(d.get("settlement_name", settlement_name))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1829")
	settlement_culture = String(d.get("settlement_culture", settlement_culture))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1830")
	current_sim_tick = int(p_tick["value"])
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1831")
	bubble_tick = int(p_btick["value"])
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1832")
	is_market_day = bool(d.get("is_market_day", false))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1833")
	set_weather(d.get("current_weather", {}) as Dictionary)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1834")
	npcs_by_id = staged_npcs
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1835")
	_sorted_dirty = true
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1836")
	players_by_slot = staged_players
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1837")
	warrants_by_slot = staged_warrants
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1838")
	alarms = _typed_dict_array(d.get("alarms", []))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1839")
	hazards = _typed_dict_array(d.get("hazards", []))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1840")
	crowd_rings = _typed_dict_array(d.get("crowd_rings", []))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1841")
	world_news = clean_news
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1842")
	bark_log = _typed_dict_array(d.get("bark_log", []))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1843")
	crime_log = _typed_dict_array(d.get("crime_log", []))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1844")
	arrest_log = _typed_dict_array(d.get("arrest_log", []))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1845")
	_recent_bark_hashes = clean_hashes
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1846")
	_demoted_overrides_by_settlement = staged_dem
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1847")
	_alarm_seq = int(p_aseq["value"])
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1848")
	_hazard_seq = int(p_hseq["value"])
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1849")
	_crime_seq = int(p_cseq["value"])
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1850")
	_arrest_seq = int(p_rseq["value"])
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1851")
	_ring_seq = int(p_gseq["value"])
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd import_state_dict:1852")
	return {"ok": true, "error": ""}


static func _typed_dict_array(raw: Variant) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _typed_dict_array:1857")
	if raw is Array:
		for item in (raw as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd _typed_dict_array:1861")
	return out


## Writes BubbleAiDirector state into a canonical SaveGame Format-3 `.rlmsav` envelope
## (`KNOB` + `PSLT` + `BUBL/ACTR` + `PLYR` + optional `RSCH` + `END_`).
func write_rlmsav(path: String, region_schedules: RegionSchedules = null, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot_list := active_player_slots()
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1868")
	var slot_count := 1
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1869")
	for s: int in slot_list:
		slot_count = maxi(slot_count, s + 1)

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1872")
	var header := {
		"world_seed": world_seed,
		"tick": current_sim_tick,
		"theme_id": String(opts.get("theme_id", "fantasy")),
		"registry_hash": 0,
		"game_build": GAME_BUILD,
		"schema_version": 2,
		"knob_table": "",
		"journal_cursor": 0,
		"player_slot_count": slot_count,
		"save_kind": int(opts.get("save_kind", SaveGame.SAVE_KIND_MANUAL)),
		"ironman": 0,
		"label": String(opts.get("label", "bubble_npc_ai_director")),
		"world_id": String(opts.get("world_id", "realm_bubble_%d" % settlement_id)),
	}

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1888")
	var bubl_secs: Array = [
		SaveGame.tag_section("ACTR", export_state_dict(true)),
	]
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1891")
	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray([0, 0, 0, 0])),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_list if not slot_list.is_empty() else [0])),
		SaveGame.make_sectioned_chunk("BUBL", bubl_secs),
	]

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1897")
	var plyr_secs: Array = []
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1898")
	for s: int in slot_list:
		var sobj := {
			"bubble_slot_hash": slot_hash(s),
		}
		if notice_feed != null and notice_feed.has_slot(s):
			sobj["notice_feed"] = notice_feed.to_dict(s)
		plyr_secs.append(SaveGame.slot_section(s, sobj))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1905")
	if not plyr_secs.is_empty():
		chunks.append(SaveGame.make_sectioned_chunk("PLYR", plyr_secs))

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1908")
	if region_schedules != null:
		chunks.append(SaveGame.make_json_chunk("RSCH", region_schedules.to_save_dict()))

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1911")
	chunks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return SaveGame.chunk_order(String(a["tag"])) < SaveGame.chunk_order(String(b["tag"]))
	)

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1915")
	var built := SaveGame.build_envelope(header, chunks)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1916")
	if not bool(built["ok"]):
		return built
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1918")
	var wr := SaveGame.atomic_write(path, built["bytes"], bool(opts.get("keep_backup", false)))
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1919")
	if not bool(wr["ok"]):
		return wr
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd write_rlmsav:1921")
	return {"ok": true, "path": path, "bytes": (built["bytes"] as PackedByteArray).size()}


## Reads and validates a Format-3 `.rlmsav` envelope into BubbleAiDirector (and optional RegionSchedules).
func read_rlmsav(path: String, region_schedules: RegionSchedules = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var val := SaveGame.validate_file(path)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1927")
	if not bool(val["ok"]):
		return val
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1929")
	var bytes := FileAccess.get_file_as_bytes(path)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1930")
	var env_res := SaveGame.read_envelope(bytes)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1931")
	if not bool(env_res["ok"]):
		return env_res

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1934")
	var env: Dictionary = env_res["envelope"]
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1935")
	var chunks_by_tag: Dictionary = env.get("chunks_by_tag", {})
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1936")
	if not chunks_by_tag.has("BUBL"):
		return {"ok": false, "error": "missing_bubl_chunk"}
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1938")
	var bubl_dsecs: Dictionary = (chunks_by_tag["BUBL"] as Dictionary).get("decoded_sections", {})
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1939")
	if not bubl_dsecs.has("ACTR"):
		return {"ok": false, "error": "missing_bubl_actr_section"}

	# Stage NoticeFeed restore first for atomic commit
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1943")
	var staged_feed: NoticeFeed = null
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1944")
	if notice_feed != null and chunks_by_tag.has("PLYR"):
		staged_feed = notice_feed.clone_empty()
		var p_dsecs: Dictionary = (chunks_by_tag["PLYR"] as Dictionary).get("decoded_sections", {})
		for sk in p_dsecs.keys():
			var sks := String(sk)
			if not sks.is_valid_int():
				return {"ok": false, "error": "invalid_plyr_slot_key"}
			var sobj: Dictionary = p_dsecs[sk]
			if sobj.has("notice_feed"):
				var nf_res := staged_feed.from_dict(sks.to_int(), sobj["notice_feed"])
				if not bool(nf_res["ok"]):
					return nf_res

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1957")
	var imp := import_state_dict(bubl_dsecs["ACTR"], true)
	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1958")
	if not bool(imp["ok"]):
		return imp

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1961")
	if region_schedules != null and chunks_by_tag.has("RSCH"):
		var r_json: Variant = (chunks_by_tag["RSCH"] as Dictionary).get("json", null)
		var r_res := region_schedules.from_save_dict(r_json)
		if not bool(r_res["ok"]):
			return r_res

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1967")
	if staged_feed != null:
		notice_feed = staged_feed

	zzt = LoadTrace.zz(zzt, "bubble_ai_director.gd read_rlmsav:1970")
	return {
		"ok": true,
		"format_version": int(env.get("format_version", 0)),
		"chunks_loaded": chunks_by_tag.keys(),
		"state_hash": state_hash(),
	}

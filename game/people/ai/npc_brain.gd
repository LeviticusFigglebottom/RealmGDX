class_name NpcBrain
extends RefCounted
## Living Bubble-Tier NPC AI Brain (`game/people/ai/`).
##
## Pure-integer, deterministic Bubble-tier actor state machine for settlement NPCs
## (baker, blacksmith, guard, merchant, priest, tavernkeep, farmer, resident, noble,
## banker, mason, ferryman).
##
## Invariants:
##   - 100% pure-integer coordinates (`mm`, 1000 mm = 1.0 m), speeds (`mm/s`), facing
##     vectors (`milli-units`, length 1000), and utility scores (ZERO float drift).
##   - Canonical counter-based RNG (`RealmRng`) ONLY — ZERO raw engine RNG calls.
##   - Strictly MULTIPLAYER_READY: pursues/alerts per `player_slot: int`, ZERO player singletons.
##   - Lossless `$i64` serialization via `export_state_dict()` / `import_state_dict()`.

const SCHEMA_VERSION := 1

# ==============================================================================
# CANONICAL 11 BUBBLE-TIER ROUTINE & REACTIVE STATES
# ==============================================================================
const STATE_SLEEP := 0
const STATE_DAWN_CHORES := 1
const STATE_WORK_SHIFT := 2
const STATE_MARKET_BROWSE := 3
const STATE_TAVERN_SOCIAL := 4
const STATE_CHAPEL_PRAYER := 5
const STATE_PATROL_ROUTE := 6
const STATE_SEEK_SHELTER := 7
const STATE_INVESTIGATE_ALARM := 8
const STATE_PURSUE_SUSPECT := 9
const STATE_FLEE_HAZARD := 10

const STATE_NAMES: PackedStringArray = [
	"SLEEP",
	"DAWN_CHORES",
	"WORK_SHIFT",
	"MARKET_BROWSE",
	"TAVERN_SOCIAL",
	"CHAPEL_PRAYER",
	"PATROL_ROUTE",
	"SEEK_SHELTER",
	"INVESTIGATE_ALARM",
	"PURSUE_SUSPECT",
	"FLEE_HAZARD",
]

# Persistent Bubble override flags carried cleanly across Region <-> Bubble handoff.
const OVERRIDE_NONE := "none"
const OVERRIDE_INJURED := "injured"
const OVERRIDE_JAILED := "jailed"
const OVERRIDE_FLEEING := "fleeing"
const OVERRIDE_PURSUING := "pursuing"
const OVERRIDE_SHELTERING := "sheltering"

const VALID_OVERRIDES: PackedStringArray = [
	OVERRIDE_NONE,
	OVERRIDE_INJURED,
	OVERRIDE_JAILED,
	OVERRIDE_FLEEING,
	OVERRIDE_PURSUING,
	OVERRIDE_SHELTERING,
]

# Canonical 8 trait indices matching PeopleEnums.TRAIT_POLES
const TRAIT_BOLD := 0
const TRAIT_KIND := 1
const TRAIT_HONEST := 2
const TRAIT_GREEDY := 3
const TRAIT_PIOUS := 4
const TRAIT_AMBITIOUS := 5
const TRAIT_LOYAL := 6
const TRAIT_HOT := 7

const TRAIT_KEYS: PackedStringArray = [
	"bold", "kind", "honest", "greedy", "pious", "ambitious", "loyal", "hot",
]

# Pure-integer movement speeds (mm/s) & tactical thresholds (mm)
const WALK_SPEED_MM_S := 1450
const SHELTER_SPEED_MM_S := 2400
const PURSUE_SPEED_MM_S := 3300
const FLEE_SPEED_MM_S := 3100
const ARRIVAL_TOL_MM := 1200
const CATCH_RADIUS_MM := 2600
const ESCAPE_RADIUS_MM := 72000

const SEVERE_WEATHER_STATES: PackedStringArray = [
	"rain", "heavy_rain", "storm", "thunderstorm", "blizzard", "sandstorm",
]

# Identity & Region-tier linkage (supports full signed 64-bit actor_ids > 2^53)
var actor_id: int = 0
var display_name: String = "Villager"
var role: String = "resident"
var subrole: String = ""
var culture: String = "hearthfolk"
var shift_min: int = 0                 # deterministic schedule offset in [-20, 20] minutes
var shift_parity: int = 0              # 0 = day shift, 1 = night watch (for guards)
var region_actor_idx: int = -1         # index in RegionSchedules SoA (-1 if standalone)
var region_role_code: int = 0          # RegionSchedules.ROLE_* code

# 8 canonical personality traits (-100..+100): [bold, kind, honest, greedy, pious, ambitious, loyal, hot]
var traits: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])

# Spatial state (pure integer millimeters & milli-unit facing)
var x_mm: int = 80000
var z_mm: int = 60000
var target_x_mm: int = 80000
var target_z_mm: int = 60000
var facing_x_m: int = 0
var facing_z_m: int = 1000
var home_zone: String = "homes_west"
var work_zone: String = "market_square"
var current_zone: String = "homes_west"
var target_zone: String = "homes_west"
var is_indoors: bool = true

# Routine & reactive state machine
var state: int = STATE_SLEEP
var prev_state: int = STATE_SLEEP
var state_since_tick: int = 0
var patrol_wp_idx: int = 0
var cloak_up: bool = false
var hp_pct: int = 100                  # 0..100 integer health percent
var bubble_override: String = OVERRIDE_NONE
var override_reason: String = ""
var jail_until_tick: int = 0

# Crime / Alarm / Pursuit state (strictly keyed by player_slot, -1 = none)
var pursue_slot: int = -1
var pursue_alarm_id: int = 0
var pursue_deed_kind: String = ""
var pursue_jurisdiction: String = "crown_watch"
var pursue_fine_cp: int = 0
var investigate_x_mm: int = 0
var investigate_z_mm: int = 0
var investigate_ticks_left: int = 0
var pursuit_lost_ticks: int = 0
var witness_facts: Array[Dictionary] = []      # bounded to 16 recent witness facts
var witness_cooldown_tick: int = -1000

# Crowd & social bark telemetry
var crowd_ring_id: int = 0
var last_bark_tick: int = -1000
var last_bark_template_id: int = -1
var last_bark_text: String = ""
var total_barks_emitted: int = 0


func _init(spec: Dictionary = {}) -> void:
	if not spec.is_empty():
		configure(spec)


func configure(spec: Dictionary) -> void:
	actor_id = int(spec.get("actor_id", actor_id))
	display_name = String(spec.get("display_name", spec.get("name", "Villager_%d" % (actor_id & 0xFFFF))))
	role = normalize_role(String(spec.get("role", "resident")))
	subrole = String(spec.get("subrole", ""))
	culture = String(spec.get("culture", "hearthfolk"))
	shift_min = clampi(int(spec.get("shift_min", 0)), -30, 30)
	shift_parity = int(spec.get("shift_parity", 0)) & 1
	region_actor_idx = int(spec.get("region_actor_idx", -1))
	region_role_code = int(spec.get("region_role_code", 0))

	var t_in: Variant = spec.get("traits", null)
	traits = PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])
	if t_in is Dictionary:
		var td: Dictionary = t_in
		for i in 8:
			traits[i] = clampi(int(td.get(TRAIT_KEYS[i], 0)), -100, 100)
	elif t_in is Array or t_in is PackedInt32Array:
		var n := mini(8, (t_in as Variant).size())
		for i in n:
			traits[i] = clampi(int(t_in[i]), -100, 100)

	home_zone = String(spec.get("home_zone", default_home_zone_for(role)))
	work_zone = String(spec.get("work_zone", default_work_zone_for(role)))
	x_mm = int(spec.get("x_mm", x_mm))
	z_mm = int(spec.get("z_mm", z_mm))
	target_x_mm = int(spec.get("target_x_mm", x_mm))
	target_z_mm = int(spec.get("target_z_mm", z_mm))
	current_zone = String(spec.get("current_zone", home_zone))
	target_zone = String(spec.get("target_zone", home_zone))
	is_indoors = bool(spec.get("is_indoors", true))
	patrol_wp_idx = maxi(0, int(spec.get("patrol_wp_idx", 0)))
	hp_pct = clampi(int(spec.get("hp_pct", 100)), 0, 100)
	var ovr := String(spec.get("bubble_override", OVERRIDE_NONE))
	bubble_override = ovr if ovr in VALID_OVERRIDES else OVERRIDE_NONE
	override_reason = String(spec.get("override_reason", ""))
	jail_until_tick = maxi(0, int(spec.get("jail_until_tick", 0)))
	if spec.has("state"):
		state = clampi(int(spec["state"]), 0, STATE_NAMES.size() - 1)
		prev_state = state


# ==============================================================================
# PURE-INTEGER GEOMETRY & ROLE HELPERS
# ==============================================================================

static func normalize_role(raw: String) -> String:
	var r := raw.strip_edges().to_lower().trim_prefix("role.")
	match r:
		"smith", "armourer", "weaponsmith", "artisan":
			return "blacksmith"
		"innkeeper", "bartender", "barkeep":
			return "tavernkeep"
		"trader", "peddler", "shopkeeper":
			return "merchant"
		"watch", "soldier", "militia", "warden":
			return "guard"
		"cleric", "monk", "acolyte":
			return "priest"
		"commoner", "laborer", "villager":
			return "resident"
		"ruler", "lord", "lady", "official":
			return "noble"
		_:
			return r if r != "" else "resident"


static func default_home_zone_for(p_role: String) -> String:
	match p_role:
		"guard":
			return "barracks"
		"priest":
			return "chapel"
		"tavernkeep":
			return "tavern"
		"baker":
			return "bakery"
		"noble":
			return "manor"
		"merchant", "banker":
			return "market_hall"
		_:
			return "homes_west"


static func default_work_zone_for(p_role: String) -> String:
	match p_role:
		"baker":
			return "bakery"
		"blacksmith":
			return "smithy"
		"guard":
			return "barracks"
		"merchant", "banker":
			return "market_square"
		"priest":
			return "chapel"
		"tavernkeep":
			return "tavern"
		"farmer":
			return "fields"
		"ferryman":
			return "docks"
		"noble":
			return "manor"
		_:
			return "market_square"


static func state_name_of(code: int) -> String:
	if code >= 0 and code < STATE_NAMES.size():
		return STATE_NAMES[code]
	return "SLEEP"


static func isqrt(n: int) -> int:
	if n <= 0:
		return 0
	var x := n
	var y := (x + 1) >> 1
	while y < x:
		x = y
		y = (x + n / x) >> 1
	return x


static func dist_mm(ax: int, az: int, bx: int, bz: int) -> int:
	var dx := bx - ax
	var dz := bz - az
	return isqrt(dx * dx + dz * dz)


static func is_severe_weather(weather: Dictionary) -> bool:
	if weather.is_empty():
		return false
	var st := String(weather.get("state", "clear")).strip_edges().to_lower()
	if st in SEVERE_WEATHER_STATES:
		return true
	if int(weather.get("precipitation_bps", 0)) >= 4500:
		return true
	if int(weather.get("wind_speed_dkts", 0)) >= 280:
		return true
	if weather.has("ambient_temp_dc"):
		var temp_dc := int(weather["ambient_temp_dc"])
		if temp_dc <= -120 or temp_dc >= 420:
			return true
	return false


func trait_val(idx: int) -> int:
	if idx < 0 or idx >= traits.size():
		return 0
	return int(traits[idx])


func bold() -> int:
	return trait_val(TRAIT_BOLD)


func is_guard() -> bool:
	return role == "guard"


func is_awake() -> bool:
	return state != STATE_SLEEP


func dominant_trait_pole() -> String:
	var best_idx := 0
	var best_abs := -1
	for i in 8:
		var v := absi(int(traits[i]))
		if v > best_abs:
			best_abs = v
			best_idx = i
	var raw_v := int(traits[best_idx])
	const NEG_POLES := ["timid", "cruel", "deceitful", "generous", "profane", "content", "fickle", "calm"]
	if raw_v >= 0:
		return TRAIT_KEYS[best_idx]
	return NEG_POLES[best_idx]


# ==============================================================================
# 24-HOUR DAILY ROUTINE EVALUATOR (PURE INTEGER, ROLE + MARKET-DAY AWARE)
# ==============================================================================

## Evaluates base 24-hour routine for `sim_tick` (1 tick = 1 minute).
## Returns `{state: int, zone: String, outdoor_exposure: bool}`.
func evaluate_base_routine(sim_tick: int, is_market_day: bool) -> Dictionary:
	var local_min := posmod(sim_tick + shift_min, 1440)
	var pious := trait_val(TRAIT_PIOUS)

	match role:
		"baker":
			if local_min < 270 or local_min >= 1290:
				return {"state": STATE_SLEEP, "zone": home_zone, "outdoor_exposure": false}
			if local_min < 360:
				return {"state": STATE_DAWN_CHORES, "zone": "bakery", "outdoor_exposure": false}
			if is_market_day and local_min >= 600 and local_min < 900:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 780:
				return {"state": STATE_WORK_SHIFT, "zone": "bakery", "outdoor_exposure": false}
			if local_min < 900:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 1050:
				return {"state": STATE_WORK_SHIFT, "zone": "bakery", "outdoor_exposure": false}
			if local_min < 1110 and pious >= 35:
				return {"state": STATE_CHAPEL_PRAYER, "zone": "chapel", "outdoor_exposure": false}
			if local_min < 1110:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			return {"state": STATE_TAVERN_SOCIAL, "zone": "tavern", "outdoor_exposure": false}

		"blacksmith":
			if local_min < 330 or local_min >= 1320:
				return {"state": STATE_SLEEP, "zone": home_zone, "outdoor_exposure": false}
			if local_min < 420:
				return {"state": STATE_DAWN_CHORES, "zone": "smithy", "outdoor_exposure": true}
			if is_market_day and local_min >= 660 and local_min < 900:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 780:
				return {"state": STATE_WORK_SHIFT, "zone": "smithy", "outdoor_exposure": true}
			if local_min < 870:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 1080:
				return {"state": STATE_WORK_SHIFT, "zone": "smithy", "outdoor_exposure": true}
			return {"state": STATE_TAVERN_SOCIAL, "zone": "tavern", "outdoor_exposure": false}

		"guard":
			if shift_parity == 1:
				# Night-watch shift
				if local_min < 360 or local_min >= 1080:
					return {"state": STATE_PATROL_ROUTE, "zone": "patrol_loop", "outdoor_exposure": true}
				if local_min < 780:
					return {"state": STATE_SLEEP, "zone": "barracks", "outdoor_exposure": false}
				if local_min < 870:
					return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
				return {"state": STATE_WORK_SHIFT, "zone": "barracks", "outdoor_exposure": false}
			# Day-watch shift
			if local_min < 330 or local_min >= 1320:
				return {"state": STATE_SLEEP, "zone": "barracks", "outdoor_exposure": false}
			if local_min < 390:
				return {"state": STATE_DAWN_CHORES, "zone": "barracks", "outdoor_exposure": false}
			if local_min < 1170:
				return {"state": STATE_PATROL_ROUTE, "zone": "patrol_loop", "outdoor_exposure": true}
			return {"state": STATE_TAVERN_SOCIAL, "zone": "tavern", "outdoor_exposure": false}

		"merchant", "banker":
			if local_min < 360 or local_min >= 1320:
				return {"state": STATE_SLEEP, "zone": home_zone, "outdoor_exposure": false}
			if local_min < 450:
				return {"state": STATE_DAWN_CHORES, "zone": "market_hall", "outdoor_exposure": false}
			if is_market_day and local_min >= 540 and local_min < 990:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 660:
				return {"state": STATE_WORK_SHIFT, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 960:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 1080:
				return {"state": STATE_WORK_SHIFT, "zone": "market_hall", "outdoor_exposure": false}
			return {"state": STATE_TAVERN_SOCIAL, "zone": "tavern", "outdoor_exposure": false}

		"priest":
			if local_min < 300 or local_min >= 1290:
				return {"state": STATE_SLEEP, "zone": "chapel", "outdoor_exposure": false}
			if local_min < 360:
				return {"state": STATE_DAWN_CHORES, "zone": "chapel", "outdoor_exposure": false}
			if local_min < 540:
				return {"state": STATE_CHAPEL_PRAYER, "zone": "chapel", "outdoor_exposure": false}
			if is_market_day and local_min >= 660 and local_min < 870:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 780:
				return {"state": STATE_WORK_SHIFT, "zone": "chapel", "outdoor_exposure": false}
			if local_min < 870:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 1020:
				return {"state": STATE_WORK_SHIFT, "zone": "chapel", "outdoor_exposure": false}
			if local_min < 1170:
				return {"state": STATE_CHAPEL_PRAYER, "zone": "chapel", "outdoor_exposure": false}
			if pious < 65:
				return {"state": STATE_TAVERN_SOCIAL, "zone": "tavern", "outdoor_exposure": false}
			return {"state": STATE_CHAPEL_PRAYER, "zone": "chapel", "outdoor_exposure": false}

		"tavernkeep":
			if local_min < 420 or local_min >= 1410:
				return {"state": STATE_SLEEP, "zone": "tavern", "outdoor_exposure": false}
			if local_min < 540:
				return {"state": STATE_DAWN_CHORES, "zone": "tavern", "outdoor_exposure": false}
			if is_market_day and local_min >= 600 and local_min < 810:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 660:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 1050:
				return {"state": STATE_WORK_SHIFT, "zone": "tavern", "outdoor_exposure": false}
			return {"state": STATE_TAVERN_SOCIAL, "zone": "tavern", "outdoor_exposure": false}

		"farmer":
			if local_min < 300 or local_min >= 1290:
				return {"state": STATE_SLEEP, "zone": home_zone, "outdoor_exposure": false}
			if local_min < 390:
				return {"state": STATE_DAWN_CHORES, "zone": "fields", "outdoor_exposure": true}
			if is_market_day and local_min >= 600 and local_min < 930:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 810:
				return {"state": STATE_WORK_SHIFT, "zone": "fields", "outdoor_exposure": true}
			if local_min < 900:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 1050:
				return {"state": STATE_WORK_SHIFT, "zone": "fields", "outdoor_exposure": true}
			if local_min < 1110 and pious >= 40:
				return {"state": STATE_CHAPEL_PRAYER, "zone": "chapel", "outdoor_exposure": false}
			if local_min < 1110:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			return {"state": STATE_TAVERN_SOCIAL, "zone": "tavern", "outdoor_exposure": false}

		"noble":
			if local_min < 420 or local_min >= 1350:
				return {"state": STATE_SLEEP, "zone": "manor", "outdoor_exposure": false}
			if local_min < 510:
				return {"state": STATE_DAWN_CHORES, "zone": "manor", "outdoor_exposure": false}
			if local_min < 600:
				return {"state": STATE_CHAPEL_PRAYER, "zone": "chapel", "outdoor_exposure": false}
			if is_market_day and local_min >= 600 and local_min < 900:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 780:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 1050:
				return {"state": STATE_WORK_SHIFT, "zone": "manor", "outdoor_exposure": false}
			return {"state": STATE_TAVERN_SOCIAL, "zone": "tavern", "outdoor_exposure": false}

		"ferryman":
			if local_min < 330 or local_min >= 1320:
				return {"state": STATE_SLEEP, "zone": home_zone, "outdoor_exposure": false}
			if local_min < 420:
				return {"state": STATE_DAWN_CHORES, "zone": "docks", "outdoor_exposure": true}
			if is_market_day and local_min >= 660 and local_min < 870:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 1080:
				return {"state": STATE_WORK_SHIFT, "zone": "docks", "outdoor_exposure": true}
			return {"state": STATE_TAVERN_SOCIAL, "zone": "tavern", "outdoor_exposure": false}

		_:
			# resident / mason / general townsfolk
			if local_min < 330 or local_min >= 1320:
				return {"state": STATE_SLEEP, "zone": home_zone, "outdoor_exposure": false}
			if local_min < 420:
				return {"state": STATE_DAWN_CHORES, "zone": home_zone, "outdoor_exposure": false}
			if is_market_day and local_min >= 570 and local_min < 960:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 780:
				return {"state": STATE_WORK_SHIFT, "zone": work_zone, "outdoor_exposure": true}
			if local_min < 900:
				return {"state": STATE_MARKET_BROWSE, "zone": "market_square", "outdoor_exposure": true}
			if local_min < 1080:
				return {"state": STATE_WORK_SHIFT, "zone": work_zone, "outdoor_exposure": true}
			if local_min < 1140 and pious >= 45:
				return {"state": STATE_CHAPEL_PRAYER, "zone": "chapel", "outdoor_exposure": false}
			return {"state": STATE_TAVERN_SOCIAL, "zone": "tavern", "outdoor_exposure": false}


# ==============================================================================
# DECISION STEP, MOVEMENT & WITNESS MEMORY
# ==============================================================================

func set_state(new_state: int, sim_tick: int) -> void:
	if new_state != state:
		prev_state = state
		state = new_state
		state_since_tick = sim_tick


func face_toward(tx_mm: int, tz_mm: int) -> void:
	var dx := tx_mm - x_mm
	var dz := tz_mm - z_mm
	var d := isqrt(dx * dx + dz * dz)
	if d > 0:
		facing_x_m = (dx * 1000) / d
		facing_z_m = (dz * 1000) / d


func move_toward_target(speed_mm_s: int, dt_sec: int, world_w_mm: int, world_h_mm: int) -> bool:
	var dx := target_x_mm - x_mm
	var dz := target_z_mm - z_mm
	var d := isqrt(dx * dx + dz * dz)
	if d <= ARRIVAL_TOL_MM:
		x_mm = clampi(target_x_mm, 2000, world_w_mm - 2000)
		z_mm = clampi(target_z_mm, 2000, world_h_mm - 2000)
		return true
	face_toward(target_x_mm, target_z_mm)
	var max_step := maxi(500, speed_mm_s * maxi(1, dt_sec))
	if d <= max_step:
		x_mm = clampi(target_x_mm, 2000, world_w_mm - 2000)
		z_mm = clampi(target_z_mm, 2000, world_h_mm - 2000)
		return true
	x_mm = clampi(x_mm + (dx * max_step) / d, 2000, world_w_mm - 2000)
	z_mm = clampi(z_mm + (dz * max_step) / d, 2000, world_h_mm - 2000)
	return false


func record_witness_fact(fact: Dictionary) -> void:
	witness_facts.append(fact.duplicate(true))
	if witness_facts.size() > 16:
		witness_facts.remove_at(0)


func assign_pursuit(slot: int, alarm_id: int, deed_kind: String, jurisdiction: String, fine_cp: int, tx_mm: int, tz_mm: int, sim_tick: int) -> void:
	pursue_slot = slot
	pursue_alarm_id = alarm_id
	pursue_deed_kind = deed_kind
	pursue_jurisdiction = jurisdiction
	pursue_fine_cp = fine_cp
	investigate_x_mm = tx_mm
	investigate_z_mm = tz_mm
	target_x_mm = tx_mm
	target_z_mm = tz_mm
	pursuit_lost_ticks = 0
	bubble_override = OVERRIDE_PURSUING
	override_reason = "pursuing_slot_%d_%s" % [slot, deed_kind]
	set_state(STATE_PURSUE_SUSPECT, sim_tick)


func assign_investigation(tx_mm: int, tz_mm: int, ticks: int, reason: String, sim_tick: int) -> void:
	investigate_x_mm = tx_mm
	investigate_z_mm = tz_mm
	target_x_mm = tx_mm
	target_z_mm = tz_mm
	investigate_ticks_left = maxi(1, ticks)
	override_reason = reason
	set_state(STATE_INVESTIGATE_ALARM, sim_tick)


func clear_pursuit() -> void:
	pursue_slot = -1
	pursue_alarm_id = 0
	pursue_deed_kind = ""
	pursue_fine_cp = 0
	pursuit_lost_ticks = 0
	if bubble_override == OVERRIDE_PURSUING:
		bubble_override = OVERRIDE_NONE
		override_reason = ""


## Maps Bubble state + override back to a schema-valid RegionSchedules.OVR_* code (0..6).
func region_override_code(is_market_day: bool) -> int:
	if bubble_override == OVERRIDE_JAILED or bubble_override == OVERRIDE_INJURED or bubble_override == OVERRIDE_FLEEING or state == STATE_FLEE_HAZARD:
		return RegionSchedules.OVR_SIEGE_SHELTER
	if bubble_override == OVERRIDE_PURSUING or state == STATE_PURSUE_SUSPECT or state == STATE_INVESTIGATE_ALARM:
		return RegionSchedules.OVR_SIEGE_WALLS
	if bubble_override == OVERRIDE_SHELTERING or state == STATE_SEEK_SHELTER:
		return RegionSchedules.OVR_STORM_SHELTER
	if is_market_day and state == STATE_MARKET_BROWSE:
		return RegionSchedules.OVR_MARKET_DAY
	if role == "ferryman" and state == STATE_WORK_SHIFT:
		return RegionSchedules.OVR_FERRY_DUTY
	return RegionSchedules.OVR_NONE


## Sparse override descriptor for lossless Region <-> Bubble round-trip handoff.
func export_handoff_override() -> Dictionary:
	var ovr := bubble_override
	if ovr == OVERRIDE_NONE:
		if state == STATE_SEEK_SHELTER:
			ovr = OVERRIDE_SHELTERING
		elif state == STATE_FLEE_HAZARD:
			ovr = OVERRIDE_FLEEING
		elif state == STATE_PURSUE_SUSPECT:
			ovr = OVERRIDE_PURSUING
	if ovr == OVERRIDE_NONE and hp_pct >= 100 and jail_until_tick == 0:
		return {}
	return {
		"actor_id": actor_id,
		"bubble_override": ovr,
		"override_reason": override_reason,
		"state": state,
		"x_mm": x_mm,
		"z_mm": z_mm,
		"current_zone": current_zone,
		"is_indoors": is_indoors,
		"hp_pct": hp_pct,
		"jail_until_tick": jail_until_tick,
		"pursue_slot": pursue_slot,
		"pursue_alarm_id": pursue_alarm_id,
		"pursue_deed_kind": pursue_deed_kind,
		"pursue_jurisdiction": pursue_jurisdiction,
		"pursue_fine_cp": pursue_fine_cp,
		"cloak_up": cloak_up,
	}


func apply_handoff_override(ovr: Dictionary, sim_tick: int) -> void:
	if ovr.is_empty():
		return
	var code := String(ovr.get("bubble_override", OVERRIDE_NONE))
	if code in VALID_OVERRIDES:
		bubble_override = code
	override_reason = String(ovr.get("override_reason", ""))
	hp_pct = clampi(int(ovr.get("hp_pct", hp_pct)), 0, 100)
	jail_until_tick = maxi(0, int(ovr.get("jail_until_tick", 0)))
	if ovr.has("x_mm"):
		x_mm = int(ovr["x_mm"])
		target_x_mm = x_mm
	if ovr.has("z_mm"):
		z_mm = int(ovr["z_mm"])
		target_z_mm = z_mm
	if ovr.has("current_zone"):
		current_zone = String(ovr["current_zone"])
		target_zone = current_zone
	if ovr.has("is_indoors"):
		is_indoors = bool(ovr["is_indoors"])
	if ovr.has("cloak_up"):
		cloak_up = bool(ovr["cloak_up"])
	if ovr.has("state"):
		set_state(clampi(int(ovr["state"]), 0, STATE_NAMES.size() - 1), sim_tick)
	pursue_slot = int(ovr.get("pursue_slot", -1))
	pursue_alarm_id = int(ovr.get("pursue_alarm_id", 0))
	pursue_deed_kind = String(ovr.get("pursue_deed_kind", ""))
	pursue_jurisdiction = String(ovr.get("pursue_jurisdiction", "crown_watch"))
	pursue_fine_cp = int(ovr.get("pursue_fine_cp", 0))


# ==============================================================================
# DETERMINISTIC SOCIAL BARK SYNTHESIS (PERSONALITY + VENUE + WORLD NEWS)
# ==============================================================================

const BARK_POOLS := {
	"bold": [
		"Let any brigand try the north gate while I stand here.",
		"Storm or steel, a town keeps its spine upright.",
		"If trouble walks into the square, I will meet it head-on.",
		"Heard talk of border raiders; good, my cudgel was gathering dust.",
	],
	"timid": [
		"Keep your voice down, I heard shadows moving by the lane.",
		"Best bolt the shutters early tonight, friend.",
		"I want no part of guards or quarrels—just a quiet roof.",
		"Did you hear that? Tell me it was only the wind.",
	],
	"kind": [
		"Take a warm crust by the hearth before the damp settles in.",
		"We look out for our neighbours in this ward, always have.",
		"If your boots are soaked, pull up near the stove and thaw out.",
		"May the road bring you gently back before nightfall.",
	],
	"cruel": [
		"Fools lose their purses and deserve the cold bench besides.",
		"Hard times trim the weak stalks from the field.",
		"Let the stocks groan; a harsh sentence teaches faster than sermons.",
		"No sympathy for debtors who cannot guard their own coin.",
	],
	"honest": [
		"True weight on the scale and plain words over the counter.",
		"A witness owes the watch the truth, not half-remembered rumours.",
		"Fair coin for fair labour—that is how a guild endures.",
		"I call a crooked measure when I see one.",
	],
	"deceitful": [
		"Half the tales in this square are worth twice what they cost.",
		"Keep your eye on the loud fellow, and miss the clever hand.",
		"Everyone bargains with one card tucked beneath the sleeve.",
		"A timely rumour moves prices faster than a caravan.",
	],
	"greedy": [
		"Salt and tallow climbed two copper since dawn—smart time to sell.",
		"Every crowd in the market is a purse waiting to open.",
		"Coin speaks louder than banners in any hall I have seen.",
		"Hold stock till market noon; bidders pay double when stalls thin.",
	],
	"generous": [
		"Pour another round on my tally; good company beats hoarded silver.",
		"Share the surplus loaf while it is still warm from the stone.",
		"What good is a full larder if the lane goes hungry?",
		"Take a pinch of spice for the stew—no charge among neighbours.",
	],
	"pious": [
		"Bells at matins keep the heart steady through leaner seasons.",
		"Give thanks for dry thatch and bread on the trestle.",
		"Light a taper at vespers before the evening mist rolls in.",
		"A clean conscience sleeps sounder than a guarded vault.",
	],
	"profane": [
		"Save the sermons for Sunday; ale warms the bones quicker.",
		"Oaths and incense never fixed a leaky wheel.",
		"The chapel bells ring too loud for a man with a dry throat.",
		"Luck favours swift hands over folded ones.",
	],
	"hot": [
		"One shove too many at that stall and benches will fly!",
		"I swear the watch marches slower every season!",
		"Say that price again and see how fast my temper boils!",
		"Who left their cart across the lane—move it before I tip it!",
	],
	"calm": [
		"Steady hands finish the shift before hasty ones begin.",
		"Wait out the squall; clear skies always follow the ridge clouds.",
		"A quiet cup by the hearth settles half of life's disputes.",
		"Measure twice, haggle once, and walk home unhurried.",
	],
	"ambitious": [
		"By harvest I mean to own two stalls on the prime corner.",
		"The guild council needs fresh blood with sharper ledgers.",
		"Watch who sits beside the reeve—that is where tomorrow's coin flows.",
		"Small trades build big houses when you never miss a market day.",
	],
	"content": [
		"A warm loaf, a stout roof, and honest neighbours—what more to ask?",
		"Let lords chase crowns; my anvil rings true right here.",
		"Nothing beats the evening hum once the shutters click shut.",
		"Same square, same friends, good enough for another ten winters.",
	],
	"loyal": [
		"Stand by your ward and your ward will stand by you.",
		"I keep my word to the guildmaster, rain or shine.",
		"When the bell rings, neighbours answer together.",
		"No outsider talks down our watch while I have ears.",
	],
	"fickle": [
		"Whoever pays sharpest today has my trade until tomorrow.",
		"Town moods turn faster than a weathervane in April.",
		"Maybe I will browse the stalls, maybe I will slip down to the inn.",
		"New faces bring fresher stories than the old crowd.",
	],
}


## Synthesizes a deterministic, non-repeating social bark conditioned on personality, venue, and news.
func pick_social_bark(world_seed: int, sim_tick: int, venue: String, news_headline: String, recent_hashes: Array[int]) -> Dictionary:
	var pole := dominant_trait_pole()
	var pool: Array = BARK_POOLS.get(pole, BARK_POOLS["calm"])
	var candidates: Array[String] = []
	for line: String in pool:
		candidates.append(line)

	# Venue & world-news contextual lines
	if news_headline.strip_edges() != "":
		match pole:
			"greedy", "ambitious":
				candidates.append("Word in the %s: %s — prices will jump before dusk." % [venue.replace("_", " "), news_headline])
			"pious", "kind":
				candidates.append("Have you heard? %s — let us hope the parish fares well." % news_headline)
			"bold", "hot":
				candidates.append("Everyone is talking: %s — high time someone stepped up!" % news_headline)
			_:
				candidates.append("Folks around the %s say: %s." % [venue.replace("_", " "), news_headline])
	if venue == "market_square":
		candidates.append("Market square is lively today—hardly room between the wool and spice stalls.")
		candidates.append("The %s stall is doing brisk trade before midday bells." % role)
	elif venue == "tavern":
		candidates.append("Nothing beats the hearthfire and spiced ale after a long shift.")
		candidates.append("A %s earns every mug after a full day on the cobblestones." % role)

	var n := candidates.size()
	var last_global_hash := recent_hashes[recent_hashes.size() - 1] if not recent_hashes.is_empty() else 0
	var start_idx := RealmRng.draw_int_range(world_seed, actor_id, RealmRng.STREAM_CNT_TEXT, sim_tick, total_barks_emitted + 1, 0, maxi(0, n - 1))
	var chosen_idx := -1
	var chosen_hash := 0
	# Pass 1: avoid both speaker's last template and entire recent global ring buffer
	for offset in n:
		var cand_i := (start_idx + offset) % n
		var ch := RealmRng.hash_string(candidates[cand_i])
		if cand_i != last_bark_template_id and not (ch in recent_hashes):
			chosen_idx = cand_i
			chosen_hash = ch
			break
	# Pass 2: if all templates appeared in the long ring buffer, still strictly forbid immediate repeat!
	if chosen_idx < 0:
		for offset in n:
			var cand_i := (start_idx + offset) % n
			var ch := RealmRng.hash_string(candidates[cand_i])
			if ch != last_global_hash and cand_i != last_bark_template_id:
				chosen_idx = cand_i
				chosen_hash = ch
				break
	if chosen_idx < 0:
		chosen_idx = (start_idx + 1) % n if n > 1 else 0
		chosen_hash = RealmRng.hash_string(candidates[chosen_idx])

	last_bark_tick = sim_tick
	last_bark_template_id = chosen_idx
	last_bark_text = candidates[chosen_idx]
	total_barks_emitted += 1
	return {
		"actor_id": actor_id,
		"speaker_name": display_name,
		"role": role,
		"trait_pole": pole,
		"venue": venue,
		"tick": sim_tick,
		"template_idx": chosen_idx,
		"text_hash": chosen_hash,
		"text": last_bark_text,
	}


# ==============================================================================
# LOSSLESS $i64 SERIALIZATION (ZERO to_dict/from_dict, ZERO var_to_bytes)
# ==============================================================================

static func _as_i64(v: Variant) -> Dictionary:
	if v is bool:
		return {"ok": false, "value": 0}
	if v is int:
		return {"ok": true, "value": int(v)}
	if v is Dictionary and (v as Dictionary).size() == 1 and (v as Dictionary).has(RealmRng.I64_TAG):
		return RealmRng.from_hex64((v as Dictionary)[RealmRng.I64_TAG], false)
	return {"ok": false, "value": 0}


func export_state_dict() -> Dictionary:
	var tr_arr: Array[int] = []
	for i in 8:
		tr_arr.append(int(traits[i]))
	return {
		"schema_version": SCHEMA_VERSION,
		"actor_id": actor_id,
		"display_name": display_name,
		"role": role,
		"subrole": subrole,
		"culture": culture,
		"shift_min": shift_min,
		"shift_parity": shift_parity,
		"region_actor_idx": region_actor_idx,
		"region_role_code": region_role_code,
		"traits": tr_arr,
		"x_mm": x_mm,
		"z_mm": z_mm,
		"target_x_mm": target_x_mm,
		"target_z_mm": target_z_mm,
		"facing_x_m": facing_x_m,
		"facing_z_m": facing_z_m,
		"home_zone": home_zone,
		"work_zone": work_zone,
		"current_zone": current_zone,
		"target_zone": target_zone,
		"is_indoors": is_indoors,
		"state": state,
		"prev_state": prev_state,
		"state_since_tick": state_since_tick,
		"patrol_wp_idx": patrol_wp_idx,
		"cloak_up": cloak_up,
		"hp_pct": hp_pct,
		"bubble_override": bubble_override,
		"override_reason": override_reason,
		"jail_until_tick": jail_until_tick,
		"pursue_slot": pursue_slot,
		"pursue_alarm_id": pursue_alarm_id,
		"pursue_deed_kind": pursue_deed_kind,
		"pursue_jurisdiction": pursue_jurisdiction,
		"pursue_fine_cp": pursue_fine_cp,
		"investigate_x_mm": investigate_x_mm,
		"investigate_z_mm": investigate_z_mm,
		"investigate_ticks_left": investigate_ticks_left,
		"pursuit_lost_ticks": pursuit_lost_ticks,
		"witness_facts": witness_facts.duplicate(true),
		"witness_cooldown_tick": witness_cooldown_tick,
		"crowd_ring_id": crowd_ring_id,
		"last_bark_tick": last_bark_tick,
		"last_bark_template_id": last_bark_template_id,
		"last_bark_text": last_bark_text,
		"total_barks_emitted": total_barks_emitted,
	}


func import_state_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "error": "npc_brain_not_dict"}
	var d: Dictionary = raw
	var sv := _as_i64(d.get("schema_version", -1))
	if not bool(sv["ok"]) or int(sv["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_npc_brain_schema_version"}
	var aid_p := _as_i64(d.get("actor_id", null))
	if not bool(aid_p["ok"]):
		return {"ok": false, "error": "invalid_npc_actor_id"}
	var tr_v: Variant = d.get("traits", null)
	if not (tr_v is Array) or (tr_v as Array).size() != 8:
		return {"ok": false, "error": "invalid_npc_traits"}
	var new_traits := PackedInt32Array()
	new_traits.resize(8)
	for i in 8:
		var tv := _as_i64((tr_v as Array)[i])
		if not bool(tv["ok"]):
			return {"ok": false, "error": "invalid_npc_trait_entry"}
		new_traits[i] = clampi(int(tv["value"]), -100, 100)

	var int_fields := [
		"shift_min", "shift_parity", "region_actor_idx", "region_role_code",
		"x_mm", "z_mm", "target_x_mm", "target_z_mm", "facing_x_m", "facing_z_m",
		"state", "prev_state", "state_since_tick", "patrol_wp_idx", "hp_pct",
		"jail_until_tick", "pursue_slot", "pursue_alarm_id", "pursue_fine_cp",
		"investigate_x_mm", "investigate_z_mm", "investigate_ticks_left", "pursuit_lost_ticks",
		"witness_cooldown_tick", "crowd_ring_id", "last_bark_tick", "last_bark_template_id",
		"total_barks_emitted",
	]
	var ivals: Dictionary = {}
	for k: String in int_fields:
		var p := _as_i64(d.get(k, null))
		if not bool(p["ok"]):
			return {"ok": false, "error": "invalid_npc_int_field:%s" % k}
		ivals[k] = int(p["value"])

	var st_i := int(ivals["state"])
	if st_i < 0 or st_i >= STATE_NAMES.size():
		return {"ok": false, "error": "npc_state_out_of_range"}
	var ovr_s := String(d.get("bubble_override", OVERRIDE_NONE))
	if not (ovr_s in VALID_OVERRIDES):
		return {"ok": false, "error": "invalid_bubble_override"}
	var wf_v: Variant = d.get("witness_facts", [])
	if not (wf_v is Array):
		return {"ok": false, "error": "invalid_witness_facts"}
	var clean_wf: Array[Dictionary] = []
	for item_v in (wf_v as Array):
		if not (item_v is Dictionary):
			return {"ok": false, "error": "invalid_witness_fact_row"}
		clean_wf.append((item_v as Dictionary).duplicate(true))

	actor_id = int(aid_p["value"])
	display_name = String(d.get("display_name", "Villager"))
	role = normalize_role(String(d.get("role", "resident")))
	subrole = String(d.get("subrole", ""))
	culture = String(d.get("culture", "hearthfolk"))
	shift_min = int(ivals["shift_min"])
	shift_parity = int(ivals["shift_parity"]) & 1
	region_actor_idx = int(ivals["region_actor_idx"])
	region_role_code = int(ivals["region_role_code"])
	traits = new_traits
	x_mm = int(ivals["x_mm"])
	z_mm = int(ivals["z_mm"])
	target_x_mm = int(ivals["target_x_mm"])
	target_z_mm = int(ivals["target_z_mm"])
	facing_x_m = int(ivals["facing_x_m"])
	facing_z_m = int(ivals["facing_z_m"])
	home_zone = String(d.get("home_zone", default_home_zone_for(role)))
	work_zone = String(d.get("work_zone", default_work_zone_for(role)))
	current_zone = String(d.get("current_zone", home_zone))
	target_zone = String(d.get("target_zone", home_zone))
	is_indoors = bool(d.get("is_indoors", true))
	state = st_i
	prev_state = clampi(int(ivals["prev_state"]), 0, STATE_NAMES.size() - 1)
	state_since_tick = int(ivals["state_since_tick"])
	patrol_wp_idx = maxi(0, int(ivals["patrol_wp_idx"]))
	cloak_up = bool(d.get("cloak_up", false))
	hp_pct = clampi(int(ivals["hp_pct"]), 0, 100)
	bubble_override = ovr_s
	override_reason = String(d.get("override_reason", ""))
	jail_until_tick = maxi(0, int(ivals["jail_until_tick"]))
	pursue_slot = int(ivals["pursue_slot"])
	pursue_alarm_id = int(ivals["pursue_alarm_id"])
	pursue_deed_kind = String(d.get("pursue_deed_kind", ""))
	pursue_jurisdiction = String(d.get("pursue_jurisdiction", "crown_watch"))
	pursue_fine_cp = int(ivals["pursue_fine_cp"])
	investigate_x_mm = int(ivals["investigate_x_mm"])
	investigate_z_mm = int(ivals["investigate_z_mm"])
	investigate_ticks_left = int(ivals["investigate_ticks_left"])
	pursuit_lost_ticks = int(ivals["pursuit_lost_ticks"])
	witness_facts = clean_wf
	witness_cooldown_tick = int(ivals["witness_cooldown_tick"])
	crowd_ring_id = int(ivals["crowd_ring_id"])
	last_bark_tick = int(ivals["last_bark_tick"])
	last_bark_template_id = int(ivals["last_bark_template_id"])
	last_bark_text = String(d.get("last_bark_text", ""))
	total_barks_emitted = int(ivals["total_barks_emitted"])
	return {"ok": true, "error": ""}

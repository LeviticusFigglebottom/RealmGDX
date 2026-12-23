class_name RealmRng
extends RefCounted
## Unified deterministic counter-based SplitMix64 RNG, canonical SIM_CONTRACT §4.3 stream registry,
## lossless 64-bit integer JSON codec (`{"$i64": "<16-hex>"}`, docs/SAVES.md §2.3), sorted-key
## canonical JSON serialiser, and deterministic SHA-256 Variant hasher.
##
## ZERO global RNG state; ZERO raw engine RNG calls.

# ---- Canonical named streams (SIM_CONTRACT §4.3 / chronicle/src/streams.h; APPEND-ONLY) ----
const STREAM_SYS_APPLY_ORDER := 0x0001
const STREAM_SYS_ID_SALT := 0x0002
const STREAM_SYS_DIAG := 0x0003

const STREAM_WG_HEIGHT := 0x0101
const STREAM_WG_WARP := 0x0102
const STREAM_WG_RIVERS := 0x0103
const STREAM_WG_CLIMATE := 0x0104
const STREAM_WG_BIOMES := 0x0105
const STREAM_WG_RESOURCES := 0x0106
const STREAM_WG_SITE_FOUNDING := 0x0107
const STREAM_WG_CULTURES := 0x0108
const STREAM_WG_FACTIONS := 0x0109
const STREAM_WG_ROADS := 0x010A
const STREAM_WG_POI := 0x010B
const STREAM_WG_LAIRS := 0x010C
const STREAM_WG_PROVINCES := 0x010D
const STREAM_WG_FAITHS := 0x010E
const STREAM_WG_MYTH := 0x010F
const STREAM_WG_CALENDAR := 0x0110
const STREAM_WG_LEY := 0x0111

const STREAM_GEN_NAME := 0x0201
const STREAM_GEN_TRAITS := 0x0202
const STREAM_GEN_QUIRKS := 0x0203
const STREAM_GEN_LOOK := 0x0204
const STREAM_GEN_ATTRIBUTES := 0x0205
const STREAM_GEN_AMBITION := 0x0206
const STREAM_GEN_FAITH := 0x0207
const STREAM_GEN_SKILLS := 0x0208
const STREAM_GEN_BACKGROUND := 0x0209
const STREAM_GEN_ERA_NAME := 0x020A
const STREAM_GEN_ANIMAL_TRAITS := 0x020B

const STREAM_DEM_BIRTH := 0x0301
const STREAM_DEM_DEATH := 0x0302
const STREAM_DEM_MARRIAGE := 0x0303
const STREAM_DEM_MIGRATION := 0x0304
const STREAM_DEM_ILLNESS := 0x0305
const STREAM_DEM_TWINS := 0x0306
const STREAM_DEM_NOTABLE_DEATH := 0x0307

const STREAM_ECO_PRODUCTION := 0x0401
const STREAM_ECO_PRICE := 0x0402
const STREAM_ECO_CARAVAN := 0x0403
const STREAM_ECO_ROAD_DECAY := 0x0404
const STREAM_ECO_GROWTH := 0x0405
const STREAM_ECO_TRADE := 0x0406

const STREAM_PPL_DECISION := 0x0501
const STREAM_PPL_OPINION := 0x0502
const STREAM_PPL_MEMORY := 0x0503
const STREAM_PPL_RUMOUR := 0x0504
const STREAM_PPL_SCHEDULE := 0x0505
const STREAM_PPL_CATCHUP := 0x0506
const STREAM_PPL_LIE := 0x0507
const STREAM_PPL_WITNESS := 0x0508

const STREAM_POL_POLICY := 0x0601
const STREAM_POL_SUCCESSION := 0x0602
const STREAM_POL_PLOT := 0x0603
const STREAM_POL_DIPLOMACY := 0x0604
const STREAM_POL_WAR := 0x0605
const STREAM_POL_BATTLE := 0x0606
const STREAM_POL_ADMIN := 0x0607
const STREAM_POL_JUSTICE := 0x0608
const STREAM_POL_REVOLT_RESPONSE := 0x0609
const STREAM_POL_COLONY := 0x060A
const STREAM_POL_VERDICT := 0x060B

const STREAM_INJ_ROLL := 0x0701
const STREAM_INJ_PLAGUE := 0x0702
const STREAM_INJ_DROUGHT := 0x0703
const STREAM_INJ_MONSTER_MIGRATION := 0x0704
const STREAM_INJ_OMEN := 0x0705
const STREAM_INJ_PROPHET := 0x0706
const STREAM_INJ_ORE_STRIKE := 0x0707
const STREAM_INJ_DARK_EVENT := 0x0708

const STREAM_FIRE_IGNITE := 0x0801
const STREAM_FIRE_SPREAD := 0x0802
const STREAM_FIRE_RESPONSE := 0x0803
const STREAM_FIRE_REBUILD := 0x0804
const STREAM_FIRE_CASUALTY := 0x0805

const STREAM_MON_LAIR_GROWTH := 0x0901
const STREAM_MON_RAID := 0x0902
const STREAM_MON_MIGRATE := 0x0903
const STREAM_MON_SPAWN := 0x0904
const STREAM_MON_BESTIARY := 0x0905
const STREAM_MON_HUNT := 0x0906
const STREAM_MON_RESPONSE := 0x0907

const STREAM_QST_DETECT := 0x0A01
const STREAM_QST_BEAT := 0x0A02
const STREAM_QST_TWIST := 0x0A03
const STREAM_QST_DIRECTOR := 0x0A04
const STREAM_QST_REWARD := 0x0A05
const STREAM_QST_MOOT := 0x0A06
const STREAM_QST_COMPLICATION := 0x0A07
const STREAM_QST_CALLBACK := 0x0A08

const STREAM_CNT_SETTLEMENT_PLAN := 0x0B01
const STREAM_CNT_BUILDING_PLAN := 0x0B02
const STREAM_CNT_INTERIOR := 0x0B03
const STREAM_CNT_DUNGEON_PLAN := 0x0B04
const STREAM_CNT_NPC_LOOK := 0x0B05
const STREAM_CNT_LOOT := 0x0B06
const STREAM_CNT_AGEING := 0x0B07
const STREAM_CNT_BIOME_POI := 0x0B08
const STREAM_CNT_BIOME_QUIRK := 0x0B09
const STREAM_CNT_FLORA := 0x0B0A
const STREAM_CNT_TEXT := 0x0B0B
const STREAM_CNT_LOADOUT := 0x0B0C
const STREAM_CNT_MONSTER_LOOK := 0x0B0D
const STREAM_CNT_SETTLEMENT_IDENTITY := 0x0B0E
const STREAM_CNT_ITEM_LOOK := 0x0B0F

const STREAM_TRV_ENCOUNTER := 0x0C01
const STREAM_TRV_WEATHER := 0x0C02
const STREAM_TRV_DEFEAT := 0x0C03
const STREAM_TRV_NEWS := 0x0C04

const STREAM_MAG_NPC_CASTER := 0x0D01
const STREAM_MAG_BACKLASH := 0x0D02
const STREAM_MAG_SURGE := 0x0D03
const STREAM_MAG_APTITUDE := 0x0D04
const STREAM_MAG_LORE := 0x0D05
const STREAM_MAG_GUILD := 0x0D06
const STREAM_MAG_WITCH_HUNT := 0x0D07

const STREAM_CRF_VARIANCE := 0x0E01
const STREAM_CRF_PROFILE := 0x0E02
const STREAM_CRF_REPERTOIRE := 0x0E03
const STREAM_CRF_FEAST := 0x0E04

const STREAM_PLR_GATHER := 0x0F01
const STREAM_PLR_FARM := 0x0F02
const STREAM_PLR_DISEASE := 0x0F03
const STREAM_PLR_GAMBLE := 0x0F04

const STREAM_TWN_LIFE := 0x1001        # cloud CT: a town's businesses (who keeps them, their names and quirks)
const STREAM_TWN_ACT := 0x1002         # cloud CT: the outcome of a thing done at a business (a game of dice, a theft)
const STREAM_TWN_ARENA := 0x1003       # cloud CT: arena bouts, fighters and the crowd
const STREAM_PLR_DEFEAT := 0x1101      # what becomes of a fallen hero in the walked valley (outcome, wound, how bad)

## Exact SIM_CONTRACT §4.3 / chronicle/src/streams.h symbol table.
const CONTRACT_STREAMS := {
	"SYS_ApplyOrder": STREAM_SYS_APPLY_ORDER, "SYS_IdSalt": STREAM_SYS_ID_SALT, "SYS_Diag": STREAM_SYS_DIAG,
	"WG_Height": STREAM_WG_HEIGHT, "WG_Warp": STREAM_WG_WARP, "WG_Rivers": STREAM_WG_RIVERS,
	"WG_Climate": STREAM_WG_CLIMATE, "WG_Biomes": STREAM_WG_BIOMES, "WG_Resources": STREAM_WG_RESOURCES,
	"WG_SiteFounding": STREAM_WG_SITE_FOUNDING, "WG_Cultures": STREAM_WG_CULTURES, "WG_Factions": STREAM_WG_FACTIONS,
	"WG_Roads": STREAM_WG_ROADS, "WG_POI": STREAM_WG_POI, "WG_Lairs": STREAM_WG_LAIRS,
	"WG_Provinces": STREAM_WG_PROVINCES, "WG_Faiths": STREAM_WG_FAITHS, "WG_Myth": STREAM_WG_MYTH,
	"WG_Calendar": STREAM_WG_CALENDAR, "WG_Ley": STREAM_WG_LEY,
	"GEN_Name": STREAM_GEN_NAME, "GEN_Traits": STREAM_GEN_TRAITS, "GEN_Quirks": STREAM_GEN_QUIRKS,
	"GEN_Look": STREAM_GEN_LOOK, "GEN_Attributes": STREAM_GEN_ATTRIBUTES, "GEN_Ambition": STREAM_GEN_AMBITION,
	"GEN_Faith": STREAM_GEN_FAITH, "GEN_Skills": STREAM_GEN_SKILLS, "GEN_Background": STREAM_GEN_BACKGROUND,
	"GEN_EraName": STREAM_GEN_ERA_NAME, "GEN_AnimalTraits": STREAM_GEN_ANIMAL_TRAITS,
	"DEM_Birth": STREAM_DEM_BIRTH, "DEM_Death": STREAM_DEM_DEATH, "DEM_Marriage": STREAM_DEM_MARRIAGE,
	"DEM_Migration": STREAM_DEM_MIGRATION, "DEM_Illness": STREAM_DEM_ILLNESS, "DEM_Twins": STREAM_DEM_TWINS,
	"DEM_NotableDeath": STREAM_DEM_NOTABLE_DEATH,
	"ECO_Production": STREAM_ECO_PRODUCTION, "ECO_Price": STREAM_ECO_PRICE, "ECO_Caravan": STREAM_ECO_CARAVAN,
	"ECO_RoadDecay": STREAM_ECO_ROAD_DECAY, "ECO_Growth": STREAM_ECO_GROWTH, "ECO_Trade": STREAM_ECO_TRADE,
	"PPL_Decision": STREAM_PPL_DECISION, "PPL_Opinion": STREAM_PPL_OPINION, "PPL_Memory": STREAM_PPL_MEMORY,
	"PPL_Rumour": STREAM_PPL_RUMOUR, "PPL_Schedule": STREAM_PPL_SCHEDULE, "PPL_CatchUp": STREAM_PPL_CATCHUP,
	"PPL_Lie": STREAM_PPL_LIE, "PPL_Witness": STREAM_PPL_WITNESS,
	"POL_Policy": STREAM_POL_POLICY, "POL_Succession": STREAM_POL_SUCCESSION, "POL_Plot": STREAM_POL_PLOT,
	"POL_Diplomacy": STREAM_POL_DIPLOMACY, "POL_War": STREAM_POL_WAR, "POL_Battle": STREAM_POL_BATTLE,
	"POL_Admin": STREAM_POL_ADMIN, "POL_Justice": STREAM_POL_JUSTICE,
	"POL_RevoltResponse": STREAM_POL_REVOLT_RESPONSE, "POL_Colony": STREAM_POL_COLONY,
	"POL_Verdict": STREAM_POL_VERDICT,
	"INJ_Roll": STREAM_INJ_ROLL, "INJ_Plague": STREAM_INJ_PLAGUE, "INJ_Drought": STREAM_INJ_DROUGHT,
	"INJ_MonsterMigration": STREAM_INJ_MONSTER_MIGRATION, "INJ_Omen": STREAM_INJ_OMEN,
	"INJ_Prophet": STREAM_INJ_PROPHET, "INJ_OreStrike": STREAM_INJ_ORE_STRIKE, "INJ_DarkEvent": STREAM_INJ_DARK_EVENT,
	"FIRE_Ignite": STREAM_FIRE_IGNITE, "FIRE_Spread": STREAM_FIRE_SPREAD, "FIRE_Response": STREAM_FIRE_RESPONSE,
	"FIRE_Rebuild": STREAM_FIRE_REBUILD, "FIRE_Casualty": STREAM_FIRE_CASUALTY,
	"MON_LairGrowth": STREAM_MON_LAIR_GROWTH, "MON_Raid": STREAM_MON_RAID, "MON_Migrate": STREAM_MON_MIGRATE,
	"MON_Spawn": STREAM_MON_SPAWN, "MON_Bestiary": STREAM_MON_BESTIARY, "MON_Hunt": STREAM_MON_HUNT,
	"MON_Response": STREAM_MON_RESPONSE,
	"QST_Detect": STREAM_QST_DETECT, "QST_Beat": STREAM_QST_BEAT, "QST_Twist": STREAM_QST_TWIST,
	"QST_Director": STREAM_QST_DIRECTOR, "QST_Reward": STREAM_QST_REWARD, "QST_Moot": STREAM_QST_MOOT,
	"QST_Complication": STREAM_QST_COMPLICATION, "QST_Callback": STREAM_QST_CALLBACK,
	"CNT_SettlementPlan": STREAM_CNT_SETTLEMENT_PLAN, "CNT_BuildingPlan": STREAM_CNT_BUILDING_PLAN,
	"CNT_Interior": STREAM_CNT_INTERIOR, "CNT_DungeonPlan": STREAM_CNT_DUNGEON_PLAN,
	"CNT_NpcLook": STREAM_CNT_NPC_LOOK, "CNT_Loot": STREAM_CNT_LOOT, "CNT_Ageing": STREAM_CNT_AGEING,
	"CNT_BiomePOI": STREAM_CNT_BIOME_POI, "CNT_BiomeQuirk": STREAM_CNT_BIOME_QUIRK, "CNT_Flora": STREAM_CNT_FLORA,
	"CNT_Text": STREAM_CNT_TEXT, "CNT_Loadout": STREAM_CNT_LOADOUT, "CNT_MonsterLook": STREAM_CNT_MONSTER_LOOK,
	"CNT_SettlementIdentity": STREAM_CNT_SETTLEMENT_IDENTITY, "CNT_ItemLook": STREAM_CNT_ITEM_LOOK,
	"TRV_Encounter": STREAM_TRV_ENCOUNTER, "TRV_Weather": STREAM_TRV_WEATHER,
	"TRV_Defeat": STREAM_TRV_DEFEAT, "TRV_News": STREAM_TRV_NEWS,
	"MAG_NpcCaster": STREAM_MAG_NPC_CASTER, "MAG_Backlash": STREAM_MAG_BACKLASH, "MAG_Surge": STREAM_MAG_SURGE,
	"MAG_Aptitude": STREAM_MAG_APTITUDE, "MAG_Lore": STREAM_MAG_LORE, "MAG_Guild": STREAM_MAG_GUILD,  # theme-lint: ok (RNG stream names: renaming moves draws)
	"MAG_WitchHunt": STREAM_MAG_WITCH_HUNT,
	"CRF_Variance": STREAM_CRF_VARIANCE, "CRF_Profile": STREAM_CRF_PROFILE,
	"CRF_Repertoire": STREAM_CRF_REPERTOIRE, "CRF_Feast": STREAM_CRF_FEAST,
	"PLR_Gather": STREAM_PLR_GATHER, "PLR_Farm": STREAM_PLR_FARM,
	"PLR_Disease": STREAM_PLR_DISEASE, "PLR_Gamble": STREAM_PLR_GAMBLE,
}

const FNV_OFFSET := 1469598103934665603
const FNV_PRIME := 1099511628211
const MASK_53 := 0x1fffffffffffff
const MASK_32 := 0xffffffff
const MAX_JSON_SAFE_INT := 9007199254740991   # (1 << 53) - 1
const INT64_MAX := 9223372036854775807
const INT64_MIN := -9223372036854775807 - 1
const I64_TAG := "$i64"


## Logical (unsigned) right shift for GDScript signed 64-bit int.
static func ushr(x: int, n: int) -> int:
	if n <= 0:
		return x
	if n >= 64:
		return 0
	return ((x >> 1) & 0x7fffffffffffffff) >> (n - 1)


## SplitMix64 mixing finaliser (Steele/Vigna; bit-identical across platforms).
static func splitmix64(x: int) -> int:
	var z: int = x + -7046029254386353131         # 0x9e3779b97f4a7c15 signed int64
	z = (z ^ ushr(z, 30)) * -4658895280553007687   # 0xbf58476d1ce4e5b9 signed int64
	z = (z ^ ushr(z, 27)) * -7723592293110705685   # 0x94d049bb133111eb signed int64
	return z ^ ushr(z, 31)


## Counter-based 64-bit hash: rng(world_seed, entity_id, stream, key, n).
static func draw_u64(world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> int:
	var h := splitmix64(world_seed ^ 0x52454c4d5f524e47)  # "RELM_RNG"
	h = splitmix64(h ^ entity_id)
	h = splitmix64(h ^ ((stream << 32) ^ (stream * 0x9e3779b1)))
	h = splitmix64(h ^ key)
	return splitmix64(h ^ n)


## Sanitises a schema u32 domain salt override (0..4294967295); non-finite / negative -> 0.
static func sanitize_salt(raw: Variant) -> int:
	if (raw is bool) or not (raw is int or raw is float):
		return 0
	var fv := float(raw)
	if not is_finite(fv) or fv <= 0.0:
		return 0
	if fv >= float(MASK_32):
		return MASK_32
	return int(round(fv)) & MASK_32


## Pure stateless per-domain salt mixer (SIM_CONTRACT §4.1 / §13.2.2).
## Strictly returns `world_seed` unchanged when `(salt & 0xFFFFFFFF) == 0`, preserving bit-identical defaults.
static func salt_seed(world_seed: int, salt: int) -> int:
	var s32: int = salt & MASK_32
	if s32 == 0:
		return world_seed
	return splitmix64(world_seed ^ ((s32 << 32) ^ (s32 * 0x9e3779b1)))


## Deterministic uniform float in [0.0, 1.0).
static func draw_f01(world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> float:
	var u := draw_u64(world_seed, entity_id, stream, key, n)
	var top53 := ushr(u, 11) & MASK_53
	return float(top53) / float(MASK_53 + 1)


## Alias for draw_f01 (matches M5-M8 spike callers).
static func draw_float01(world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> float:
	return draw_f01(world_seed, entity_id, stream, key, n)


## Deterministic integer in [lo, hi] inclusive (overflow-safe across full signed int64).
static func draw_int_range(world_seed: int, entity_id: int, stream: int, key: int, n: int, lo: int, hi: int) -> int:
	if hi <= lo:
		return lo
	var diff: int = hi - lo
	if diff >= 0 and diff < INT64_MAX:
		var span: int = diff + 1
		var u := draw_u64(world_seed, entity_id, stream, key, n)
		var pos := u & 0x7fffffffffffffff
		return lo + (pos % span)
	# Huge range >= 2^63 spanning across 0: exact uniform rejection sampling (>= 50% hit rate per draw).
	for attempt in 64:
		var u := draw_u64(world_seed, entity_id, stream, key, n + attempt)
		if u >= lo and u <= hi:
			return u
	var fallback := draw_u64(world_seed, entity_id, stream, key, n + 64)
	return lo if (fallback & 1) == 0 else hi


## Deterministic boolean draw against probability p in [0.0, 1.0].
static func draw_chance(world_seed: int, entity_id: int, stream: int, key: int, n: int, p: float) -> bool:
	if is_nan(p) or p <= 0.0:
		return false
	if p >= 1.0:
		return true
	return draw_f01(world_seed, entity_id, stream, key, n) < p


## Finite-safe Irwin-Hall bell distribution in [-2*spread, +2*spread], mean 0 (SIM_CONTRACT §4.2).
static func draw_bell(world_seed: int, entity_id: int, stream: int, key: int, spread: float, n: int = 0) -> float:
	if not is_finite(spread) or spread <= 0.0:
		return 0.0
	var s := 0.0
	for i in 4:
		s += draw_f01(world_seed, entity_id, stream, key, n * 4 + i)
	var val := (s - 2.0) * spread
	return val if is_finite(val) else 0.0


## Deterministic weighted pick over positive finite floats; returns chosen index (-1 if empty, 0 if all <= 0).
static func pick_weighted(weights: Array, world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> int:
	if weights.is_empty():
		return -1
	var clean_weights: Array[float] = []
	var total := 0.0
	var max_w := 0.0
	for w_v in weights:
		var w := 0.0
		if (w_v is float or w_v is int) and not (w_v is bool):
			var wf := float(w_v)
			if is_finite(wf) and wf > 0.0:
				w = wf
				if wf > max_w:
					max_w = wf
		clean_weights.append(w)
		total += w
	if max_w <= 0.0:
		return 0
	if not is_finite(total):
		total = 0.0
		for i in clean_weights.size():
			if clean_weights[i] > 0.0:
				clean_weights[i] = clean_weights[i] / max_w
				total += clean_weights[i]
	if not is_finite(total) or total <= 0.0:
		return 0
	var target := draw_f01(world_seed, entity_id, stream, key, n) * total
	var acc := 0.0
	for i in clean_weights.size():
		var w := clean_weights[i]
		if w <= 0.0:
			continue
		acc += w
		if target < acc:
			return i
	for i in range(clean_weights.size() - 1, -1, -1):
		if clean_weights[i] > 0.0:
			return i
	return 0


## Alias for pick_weighted (matches M5-M8 spike callers).
static func pick_weighted_index(weights: Array, world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> int:
	return pick_weighted(weights, world_seed, entity_id, stream, key, n)


## Picks one item deterministically from a non-empty Array (null if empty).
static func pick_from(items: Array, world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> Variant:
	if items.is_empty():
		return null
	var idx := draw_int_range(world_seed, entity_id, stream, key, n, 0, items.size() - 1)
	return items[idx]


## Deterministic uniform float in [lo, hi) (returns lo when hi <= lo).
static func draw_float_range(world_seed: int, entity_id: int, stream: int, key: int, n: int, lo: float, hi: float) -> float:
	if hi <= lo:
		return lo
	return lo + draw_f01(world_seed, entity_id, stream, key, n) * (hi - lo)


## Lightweight deterministic counter-backed stream cursor for sequential simulation/FX draws.
## Wraps RealmRng.draw_f01 / draw_int_range / pick_from with zero global or engine RNG state.
class Cursor extends RefCounted:
	var world_seed: int = 1
	var entity_id: int = 0
	var stream: int = STREAM_SYS_DIAG
	var key: int = 0
	var counter: int = 0

	func _init(p_world_seed: int = 1, p_entity_id: int = 0, p_stream: int = STREAM_SYS_DIAG, p_key: int = 0) -> void:
		world_seed = p_world_seed
		entity_id = p_entity_id
		stream = p_stream
		key = p_key
		counter = 0

	func reseed(p_world_seed: int, p_entity_id: int = 0, p_stream: int = -1, p_key: int = 0) -> void:
		world_seed = p_world_seed
		entity_id = p_entity_id
		if p_stream >= 0:
			stream = p_stream
		key = p_key
		counter = 0

	func next_f01() -> float:
		var n := counter
		counter += 1
		return RealmRng.draw_f01(world_seed, entity_id, stream, key, n)

	func next_range(lo: float, hi: float) -> float:
		var n := counter
		counter += 1
		return RealmRng.draw_float_range(world_seed, entity_id, stream, key, n, lo, hi)

	func next_int_range(lo: int, hi: int) -> int:
		var n := counter
		counter += 1
		return RealmRng.draw_int_range(world_seed, entity_id, stream, key, n, lo, hi)

	func next_pick(items: Array) -> Variant:
		var n := counter
		counter += 1
		return RealmRng.pick_from(items, world_seed, entity_id, stream, key, n)


# ---- Lossless 64-bit integer hex codec & envelope JSON (docs/SAVES.md §2.3) ----

## Formats a signed 64-bit int as a 16-character unsigned lowercase hex string.
static func to_hex64(x: int) -> String:
	return String.num_uint64(x, 16).lpad(16, "0")


## Parses a 16-character lowercase hex string back into the exact signed 64-bit int.
static func from_hex64(hex: Variant, strict_lowercase: bool = false) -> Dictionary:
	if not (hex is String or hex is StringName):
		return {"ok": false, "value": 0, "error": "hex64 must be a String"}
	var raw := String(hex)
	var s := raw if strict_lowercase else raw.strip_edges().to_lower()
	if not strict_lowercase and s.begins_with("0x"):
		s = s.substr(2)
	if s.length() != 16:
		return {"ok": false, "value": 0, "error": "invalid hex64 length: %s" % raw}
	for i in 16:
		var c := s.unicode_at(i)
		var is_hex := (c >= 48 and c <= 57) or (c >= 97 and c <= 102)
		if not is_hex:
			return {"ok": false, "value": 0, "error": "non-hex character in hex64: %s" % raw}
	var hi := ("0x" + s.substr(0, 8)).hex_to_int()
	var lo := ("0x" + s.substr(8, 8)).hex_to_int()
	return {"ok": true, "value": (hi << 32) | (lo & MASK_32), "error": ""}


## P1 perf: a value kept as it is, to be encoded later. While `hold_encoding` is on (GameSession.take_for_save reading a
## session that will be written on a worker), encode_json_safe on the main thread copies the value and gives back
## {HELD: Held}; whoever encodes that later gets just what it would have given then.
class Held extends RefCounted:
	var value: Dictionary
	var tag := false
	var then: Callable             # static: puts the copied value in its saved form (called once, where it is encoded)
	var seal := ""                 # the key its own hash_variant is written under
	var text := false              # saved as its canonical_json, not as itself

	func open() -> void:
		if then.is_valid():
			then.call(value)
			then = Callable()
		if seal != "":
			value[seal] = RealmRng.hash_variant(value)
			seal = ""

const HELD := "$held"
static var hold_encoding := false


static func holding() -> bool:
	return hold_encoding and OS.get_thread_caller_id() == OS.get_main_thread_id()


## `v`, which is the caller's to give away (nothing in play holds any part of it), kept to be encoded later; `then` finishes it there.
static func hold(v: Dictionary, then := Callable()) -> Dictionary:
	var h := Held.new()
	h.value = v
	h.then = then
	return {HELD: h}


## `body` with its own checksum (hash_variant) under `key`; while a save is taken, both are left to whoever writes it.
## `own`: the caller made every part of `body` for this save (nothing in play holds any of it), so it is not copied again.
static func sealed(body: Dictionary, key: String, own := false) -> Dictionary:
	if holding():
		var h := Held.new()
		h.value = body if own else body.duplicate(true)
		h.seal = key
		return {HELD: h}
	body[key] = hash_variant(body)
	return body


## decode_json_safe(v) of a state that will be encoded again as a part of a larger one; while a save is taken it stays held
## and is encoded once, with the larger one.
static func plain(v: Variant) -> Variant:
	if holding() and v is Dictionary and (v as Dictionary).size() == 1 and (v as Dictionary).get(HELD) is Held:
		var h: Held = v[HELD]
		if h.seal == "" and not h.text:
			var free := Held.new()
			free.value = h.value
			free.then = h.then
			return {HELD: free}
	return decode_json_safe(v)


## canonical_json(v), made by whoever writes the save while one is taken.
static func json_text(v: Dictionary) -> Variant:
	if not holding():
		return canonical_json(v)
	var h := Held.new()
	h.value = v.duplicate(true)
	h.text = true
	return {HELD: h}


## Recursively converts a Variant into envelope-JSON-safe form per docs/SAVES.md §2.3:
##   - ints in [-(2^53-1), +(2^53-1)] remain bare ints (unless tag_all_ints is true)
##   - ints beyond +-(2^53-1) become {"$i64": "<16 lowercase hex>"}
##   - Dictionary keys are stringified and sorted lexicographically
##   - NaN/Inf floats are rejected when checked via encode_json_safe_checked()
static func encode_json_safe(v: Variant, tag_all_ints: bool = false) -> Variant:
	if v is Dictionary and holding():
		var h := Held.new()
		h.value = (v as Dictionary).duplicate(true)
		h.tag = tag_all_ints
		return {HELD: h}
	var res := encode_json_safe_checked(v, tag_all_ints)
	if not bool(res["ok"]):
		push_error("RealmRng.encode_json_safe: %s" % res["error"])
		return null
	return res["value"]


static func encode_json_safe_checked(v: Variant, tag_all_ints: bool = false, depth: int = 0) -> Dictionary:
	var err: Array = []
	var out: Variant = _encode_safe(v, tag_all_ints, depth, err)
	if not err.is_empty():
		return {"ok": false, "value": null, "error": String(err[0])}
	return {"ok": true, "value": out, "error": ""}


## P1 perf: the value itself, the first error in `err` (the caller stops there). A record a value (as it was) cost a
## valley save half a second; the values are the same (test_save_encoding).
static func _encode_safe(v: Variant, tag: bool, depth: int, err: Array) -> Variant:
	if depth > 128:
		err.append("JSON nesting depth exceeded")
		return null
	var which: int = typeof(v)
	if which == TYPE_NIL or which == TYPE_BOOL or which == TYPE_STRING:
		return v
	elif which == TYPE_STRING_NAME:
		return String(v)
	elif which == TYPE_INT:
		var iv: int = v
		if not tag and iv >= -MAX_JSON_SAFE_INT and iv <= MAX_JSON_SAFE_INT:
			return iv
		return {I64_TAG: to_hex64(v)}
	elif which == TYPE_FLOAT:
		if not is_finite(v):
			err.append("NaN/Inf is not allowed in a save payload")
			return null
		return v
	elif which == TYPE_DICTIONARY:
		var d: Dictionary = v
		if d.has(HELD) and d[HELD] is Held:
			var held: Held = d[HELD]
			held.open()
			if held.text:
				return canonical_json(held.value)
			var out_h: Variant = _encode_safe(held.value, held.tag or tag, depth, err)     # what tags every int tags its parts' too
			if not err.is_empty():
				return null
			for k0: Variant in d:                 # what was put into it afterwards
				if String(k0) != HELD:
					out_h[String(k0)] = _encode_safe(d[k0], tag, depth + 1, err)
			return out_h
		var keys: Array[String] = []
		var names := false
		for k: Variant in d:
			if k is String:
				keys.append(k)
			elif k is StringName:
				names = true
				keys.append(String(k))
			else:
				err.append("object keys must be strings (got %s)" % type_string(typeof(k)))
				return null
		keys.sort()
		if names:
			for i in range(1, keys.size()):
				if keys[i] == keys[i - 1]:
					err.append("duplicate stringified object key '%s'" % keys[i])
					return null
		var out_d: Dictionary = {}
		for ks: String in keys:
			var ev: Variant = _encode_safe(d[ks] if d.has(ks) else d[StringName(ks)], tag, depth + 1, err)
			if not err.is_empty():
				return null
			out_d[ks] = ev
		return out_d
	elif which == TYPE_ARRAY:
		var out_a: Array = []
		for item: Variant in (v as Array):
			var ea: Variant = _encode_safe(item, tag, depth + 1, err)
			if not err.is_empty():
				return null
			out_a.append(ea)
		return out_a
	elif which == TYPE_PACKED_BYTE_ARRAY or which == TYPE_PACKED_INT32_ARRAY or which == TYPE_PACKED_INT64_ARRAY:
		var out_i: Array = []
		for x: int in v:
			if not tag and x >= -MAX_JSON_SAFE_INT and x <= MAX_JSON_SAFE_INT:
				out_i.append(x)
			else:
				out_i.append({I64_TAG: to_hex64(x)})
		return out_i
	elif which == TYPE_PACKED_FLOAT32_ARRAY or which == TYPE_PACKED_FLOAT64_ARRAY:
		var out_f: Array = []
		for x2: float in v:
			if not is_finite(x2):
				err.append("NaN/Inf in %s" % type_string(typeof(v)))
				return null
			out_f.append(x2)
		return out_f
	elif which == TYPE_PACKED_STRING_ARRAY:
		return Array(v)
	err.append("unsupported value type %s" % type_string(typeof(v)))
	return null


## Recursively decodes a Variant produced by encode_json_safe / JSON parsing, restoring exact int64s.
static func decode_json_safe(v: Variant) -> Variant:
	var res := decode_json_safe_checked(v)
	if not bool(res["ok"]):
		push_error("RealmRng.decode_json_safe: %s" % res["error"])
		return null
	return res["value"]


static func decode_json_safe_checked(v: Variant, depth: int = 0) -> Dictionary:
	if depth > 128:
		return {"ok": false, "value": null, "error": "JSON nesting depth exceeded"}
	if typeof(v) == TYPE_NIL or v is bool or v is String:
		return {"ok": true, "value": v, "error": ""}
	if v is StringName:
		return {"ok": true, "value": String(v), "error": ""}
	if v is int:
		var iv := int(v)
		if iv < -MAX_JSON_SAFE_INT or iv > MAX_JSON_SAFE_INT:
			return {"ok": false, "value": null, "error": "bare JSON integer %d exceeds 2^53-1 (must be %s)" % [iv, I64_TAG]}
		return {"ok": true, "value": iv, "error": ""}
	if v is float:
		var fv := float(v)
		if not is_finite(fv):
			return {"ok": false, "value": null, "error": "non-finite float in JSON payload"}
		return {"ok": true, "value": fv, "error": ""}
	if v is Array:
		var out_a: Array = []
		for item: Variant in (v as Array):
			var dec := decode_json_safe_checked(item, depth + 1)
			if not bool(dec["ok"]):
				return dec
			out_a.append(dec["value"])
		return {"ok": true, "value": out_a, "error": ""}
	if v is Dictionary:
		var d: Dictionary = v
		if d.has(HELD) and d[HELD] is Held:
			var enc := encode_json_safe_checked(d)
			return decode_json_safe_checked(enc["value"], depth) if bool(enc["ok"]) else enc
		if d.has(I64_TAG):
			if d.size() != 1 or not (d[I64_TAG] is String):
				return {"ok": false, "value": null, "error": "malformed %s value" % I64_TAG}
			var parsed := from_hex64(String(d[I64_TAG]), true)
			if not bool(parsed["ok"]):
				return {"ok": false, "value": null, "error": String(parsed["error"])}
			return {"ok": true, "value": int(parsed["value"]), "error": ""}
		var out_d: Dictionary = {}
		for k: Variant in d.keys():
			var dec_v := decode_json_safe_checked(d[k], depth + 1)
			if not bool(dec_v["ok"]):
				return dec_v
			out_d[String(k)] = dec_v["value"]
		return {"ok": true, "value": out_d, "error": ""}
	return {"ok": false, "value": null, "error": "unsupported variant type %s" % type_string(typeof(v))}


## Sorted-key compact RFC-8259 canonical JSON string with lossless $i64 encoding.
## Matches Python tools/save_audit/envelope.py encode_json_payload() byte-for-byte.
static func canonical_json(v: Variant, tag_all_ints: bool = false) -> String:
	var res := canonical_json_checked(v, tag_all_ints)
	if not bool(res["ok"]):
		push_error("RealmRng.canonical_json: %s" % str(res["error"]))
		return ""
	return String(res["text"])


static func canonical_json_checked(v: Variant, tag_all_ints: bool = false) -> Dictionary:
	var err: Array = []
	var text := _safe_text(v, tag_all_ints, 0, err)
	if not err.is_empty():
		return {"ok": false, "text": "", "error": String(err[0])}
	return {"ok": true, "text": text, "error": ""}


## P1 perf: _stringify_canonical(_encode_safe(v)) in one pass, without the values in between: every hash_variant and
## every part of a save is written here.
static func _safe_text(v: Variant, tag: bool, depth: int, err: Array) -> String:
	if depth > 128:
		err.append("JSON nesting depth exceeded")
		return ""
	var which: int = typeof(v)
	if which == TYPE_INT:
		var iv: int = v
		if not tag and iv >= -MAX_JSON_SAFE_INT and iv <= MAX_JSON_SAFE_INT:
			return str(iv)
		return "{\"$i64\":\"" + to_hex64(v) + "\"}"
	elif which == TYPE_STRING or which == TYPE_STRING_NAME:
		return _quote_json_string(String(v))
	elif which == TYPE_DICTIONARY:
		var d: Dictionary = v
		if d.has(HELD) and d[HELD] is Held:
			if d.size() == 1:                     # nothing was put into it afterwards: straight to its words, without a second copy
				var held: Held = d[HELD]
				held.open()
				if held.text:
					return _quote_json_string(canonical_json(held.value))
				return _safe_text(held.value, held.tag or tag, depth, err)
			var got: Variant = _encode_safe(d, tag, depth, err)
			return _stringify_canonical(got) if err.is_empty() else ""
		var keys: Array[String] = []
		var names := false
		for k: Variant in d:
			if k is String:
				keys.append(k)
			elif k is StringName:
				names = true
				keys.append(String(k))
			else:
				err.append("object keys must be strings (got %s)" % type_string(typeof(k)))
				return ""
		keys.sort()
		if names:
			for i in range(1, keys.size()):
				if keys[i] == keys[i - 1]:
					err.append("duplicate stringified object key '%s'" % keys[i])
					return ""
		var parts := PackedStringArray()
		for ks: String in keys:
			parts.append(_quote_json_string(ks) + ":" + _safe_text(d[ks] if d.has(ks) else d[StringName(ks)], tag, depth + 1, err))
			if not err.is_empty():
				return ""
		return "{" + ",".join(parts) + "}"
	elif which == TYPE_ARRAY:
		var parts2 := PackedStringArray()
		for item: Variant in (v as Array):
			parts2.append(_safe_text(item, tag, depth + 1, err))
			if not err.is_empty():
				return ""
		return "[" + ",".join(parts2) + "]"
	var enc: Variant = _encode_safe(v, tag, depth, err)
	return _stringify_canonical(enc) if err.is_empty() else ""


static func _stringify_canonical(v: Variant) -> String:
	var which: int = typeof(v)
	if which == TYPE_NIL:
		return "null"
	elif which == TYPE_BOOL:
		return "true" if v else "false"
	elif which == TYPE_INT:
		return str(v)
	elif which == TYPE_FLOAT:
		var fv := float(v)
		if fv == 0.0:
			fv = 0.0
		var s := JSON.stringify(fv)
		if s.find(".") < 0 and s.find("e") < 0 and s.find("E") < 0:
			s += ".0"
		return s
	elif which == TYPE_STRING:
		return _quote_json_string(v)
	elif which == TYPE_ARRAY:
		var parts := PackedStringArray()
		for item: Variant in (v as Array):
			parts.append(_stringify_canonical(item))
		return "[" + ",".join(parts) + "]"
	elif which == TYPE_DICTIONARY:
		var d: Dictionary = v
		var keys: Array[String] = []
		for k: Variant in d:
			keys.append(String(k))
		keys.sort()
		var parts2 := PackedStringArray()
		for k2: String in keys:
			parts2.append(_quote_json_string(k2) + ":" + _stringify_canonical(d[k2]))
		return "{" + ",".join(parts2) + "}"
	return _quote_json_string(str(v))


static var _needs_escape: RegEx = RegEx.create_from_string("[\\x00-\\x1f\"\\\\]")


static func _quote_json_string(s: String) -> String:
	if not is_instance_valid(_needs_escape.search(s)):       # P1 perf: nearly every string; the loop below reads it a letter at a time
		return "\"" + s + "\""
	var parts := PackedStringArray()
	parts.append("\"")
	var start := 0
	var n := s.length()
	for i in n:
		var code := s.unicode_at(i)
		var esc := ""
		match code:
			0x22: esc = "\\\""
			0x5C: esc = "\\\\"
			0x08: esc = "\\b"
			0x0C: esc = "\\f"
			0x0A: esc = "\\n"
			0x0D: esc = "\\r"
			0x09: esc = "\\t"
			_:
				if code < 0x20:
					esc = "\\u%04x" % code
		if esc != "":
			if i > start:
				parts.append(s.substr(start, i - start))
			parts.append(esc)
			start = i + 1
	if start < n:
		parts.append(s.substr(start, n - start))
	parts.append("\"")
	return "".join(parts)


## Strict RFC-8259 JSON parser that preserves exact TYPE_INT vs TYPE_FLOAT, rejects bare ints > +-(2^53-1),
## rejects NaN/Inf/trailing bytes, and decodes {"$i64": "<16 lowercase hex>"} back into exact signed int64.
static func parse_json_safe(text: String) -> Dictionary:
	var p := _JsonParser.new(text)
	var res := p.parse_root()
	if not bool(res["ok"]):
		return res
	return decode_json_safe_checked(res["value"])


## Deterministic SHA-256 hex digest (64 lowercase hex chars) of any Variant via canonical JSON.
static func hash_variant(v: Variant) -> String:
	var res := canonical_json_checked(v, true)
	if not bool(res["ok"]):
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(String(res["text"]).to_utf8_buffer())
	return ctx.finish().hex_encode()


## Canonical 64-bit hash of any UTF-8 String (SplitMix64-finalised FNV-1a).
static func hash_string(s: String, init_hash: int = FNV_OFFSET) -> int:
	var h := init_hash
	var bytes := s.to_utf8_buffer()
	for b: int in bytes:
		h = (h ^ b) * FNV_PRIME
	return splitmix64(h)


class _JsonParser extends RefCounted:
	var _s: String
	var _n: int
	var _i: int = 0
	var _err: String = ""

	func _init(s: String) -> void:
		_s = s
		_n = s.length()

	func parse_root() -> Dictionary:
		_skip_ws()
		if _i >= _n:
			return {"ok": false, "value": null, "error": "empty JSON payload"}
		var val: Variant = _parse_value(0)
		if _err != "":
			return {"ok": false, "value": null, "error": _err}
		_skip_ws()
		if _i != _n:
			return {"ok": false, "value": null, "error": "trailing characters in JSON at %d" % _i}
		return {"ok": true, "value": val, "error": ""}

	func _skip_ws() -> void:
		while _i < _n:
			var c := _s.unicode_at(_i)
			if c == 32 or c == 9 or c == 10 or c == 13:
				_i += 1
			else:
				break

	func _parse_value(depth: int) -> Variant:
		if depth > 128:
			_err = "JSON nesting depth exceeded"
			return null
		_skip_ws()
		if _i >= _n:
			_err = "unexpected end of JSON"
			return null
		var c := _s.unicode_at(_i)
		if c == 123: # '{'
			return _parse_object(depth + 1)
		if c == 91: # '['
			return _parse_array(depth + 1)
		if c == 34: # '"'
			return _parse_string()
		if c == 116: # 't'
			if _s.substr(_i, 4) == "true":
				_i += 4
				return true
			_err = "invalid token at %d" % _i
			return null
		if c == 102: # 'f'
			if _s.substr(_i, 5) == "false":
				_i += 5
				return false
			_err = "invalid token at %d" % _i
			return null
		if c == 110: # 'n'
			if _s.substr(_i, 4) == "null":
				_i += 4
				return null
			_err = "invalid token at %d" % _i
			return null
		if c == 45 or (c >= 48 and c <= 57):
			return _parse_number()
		_err = "unexpected char '%s' at %d" % [_s.substr(_i, 1), _i]
		return null

	func _parse_object(depth: int) -> Dictionary:
		_i += 1 # '{'
		var out: Dictionary = {}
		_skip_ws()
		if _i < _n and _s.unicode_at(_i) == 125: # '}'
			_i += 1
			return out
		while _i < _n:
			_skip_ws()
			if _i >= _n or _s.unicode_at(_i) != 34:
				_err = "expected string key at %d" % _i
				return {}
			var k := _parse_string()
			if _err != "":
				return {}
			_skip_ws()
			if _i >= _n or _s.unicode_at(_i) != 58: # ':'
				_err = "expected ':' at %d" % _i
				return {}
			_i += 1
			var v: Variant = _parse_value(depth)
			if _err != "":
				return {}
			out[k] = v
			_skip_ws()
			if _i >= _n:
				_err = "unterminated object"
				return {}
			var sep := _s.unicode_at(_i)
			if sep == 125: # '}'
				_i += 1
				return out
			if sep != 44: # ','
				_err = "expected ',' or '}' at %d" % _i
				return {}
			_i += 1
		_err = "unterminated object"
		return {}

	func _parse_array(depth: int) -> Array:
		_i += 1 # '['
		var out: Array = []
		_skip_ws()
		if _i < _n and _s.unicode_at(_i) == 93: # ']'
			_i += 1
			return out
		while _i < _n:
			var v: Variant = _parse_value(depth)
			if _err != "":
				return []
			out.append(v)
			_skip_ws()
			if _i >= _n:
				_err = "unterminated array"
				return []
			var sep := _s.unicode_at(_i)
			if sep == 93: # ']'
				_i += 1
				return out
			if sep != 44: # ','
				_err = "expected ',' or ']' at %d" % _i
				return []
			_i += 1
		_err = "unterminated array"
		return []

	func _parse_string() -> String:
		_i += 1 # '"'
		var out := ""
		var start := _i
		while _i < _n:
			var c := _s.unicode_at(_i)
			if c == 34: # '"'
				out += _s.substr(start, _i - start)
				_i += 1
				return out
			if c == 92: # '\\'
				out += _s.substr(start, _i - start)
				_i += 1
				if _i >= _n:
					_err = "unterminated escape sequence"
					return ""
				var esc := _s.unicode_at(_i)
				_i += 1
				match esc:
					34: out += "\""
					92: out += "\\"
					47: out += "/"
					98: out += "\b"
					102: out += "\f"
					110: out += "\n"
					114: out += "\r"
					116: out += "\t"
					117: # 'uXXXX'
						if _i + 4 > _n:
							_err = "truncated unicode escape"
							return ""
						var hex4 := _s.substr(_i, 4)
						if not _is_hex(hex4):
							_err = "invalid unicode escape \\u%s" % hex4
							return ""
						var code := ("0x" + hex4).hex_to_int()
						_i += 4
						# Handle UTF-16 surrogate pairs strictly (reject lone surrogates & NUL)
						if code >= 0xD800 and code <= 0xDBFF:
							if _i + 6 > _n or _s.substr(_i, 2) != "\\u":
								_err = "unpaired high UTF-16 surrogate \\u%s" % hex4
								return ""
							var hex_lo := _s.substr(_i + 2, 4)
							if not _is_hex(hex_lo):
								_err = "invalid low surrogate escape \\u%s" % hex_lo
								return ""
							var lo_code := ("0x" + hex_lo).hex_to_int()
							if lo_code < 0xDC00 or lo_code > 0xDFFF:
								_err = "invalid low UTF-16 surrogate \\u%s" % hex_lo
								return ""
							code = 0x10000 + ((code - 0xD800) << 10) + (lo_code - 0xDC00)
							_i += 6
						elif code >= 0xDC00 and code <= 0xDFFF:
							_err = "unpaired low UTF-16 surrogate \\u%s" % hex4
							return ""
						elif code == 0:
							_err = "NUL character escape \\u0000 is not supported"
							return ""
						out += char(code)
					_:
						_err = "invalid escape at %d" % (_i - 1)
						return ""
				start = _i
				continue
			if c < 0x20:
				_err = "unescaped control character in string at %d" % _i
				return ""
			_i += 1
		_err = "unterminated string"
		return ""

	func _parse_number() -> Variant:
		var start := _i
		var neg := false
		if _s.unicode_at(_i) == 45: # '-'
			neg = true
			_i += 1
			if _i >= _n:
				_err = "invalid number at %d" % start
				return 0
		var c0 := _s.unicode_at(_i)
		if c0 == 48: # '0'
			_i += 1
			if _i < _n:
				var cn := _s.unicode_at(_i)
				if cn >= 48 and cn <= 57:
					_err = "leading zero in number at %d" % start
					return 0
		elif c0 >= 49 and c0 <= 57:
			while _i < _n:
				var cd := _s.unicode_at(_i)
				if cd >= 48 and cd <= 57:
					_i += 1
				else:
					break
		else:
			_err = "invalid number at %d" % start
			return 0
		var is_flt := false
		if _i < _n and _s.unicode_at(_i) == 46: # '.'
			is_flt = true
			_i += 1
			var fstart := _i
			while _i < _n:
				var cd := _s.unicode_at(_i)
				if cd >= 48 and cd <= 57:
					_i += 1
				else:
					break
			if _i == fstart:
				_err = "missing fraction digits at %d" % start
				return 0
		var exp_neg := false
		var exp_start := -1
		var exp_end := -1
		if _i < _n and (_s.unicode_at(_i) == 101 or _s.unicode_at(_i) == 69): # 'e' / 'E'
			is_flt = true
			_i += 1
			if _i < _n and (_s.unicode_at(_i) == 43 or _s.unicode_at(_i) == 45):
				exp_neg = (_s.unicode_at(_i) == 45)
				_i += 1
			exp_start = _i
			while _i < _n:
				var cd := _s.unicode_at(_i)
				if cd >= 48 and cd <= 57:
					_i += 1
				else:
					break
			exp_end = _i
			if _i == exp_start:
				_err = "missing exponent digits at %d" % start
				return 0
		var tok := _s.substr(start, _i - start)
		if is_flt:
			# Pre-screen huge exponents before to_float() to avoid built_in_strtod engine warnings
			if exp_start >= 0:
				var exp_val := 0
				for k in range(exp_start, exp_end):
					exp_val = mini(1000000, exp_val * 10 + (_s.unicode_at(k) - 48))
				if exp_neg:
					exp_val = -exp_val
				# Compute mantissa magnitude: position of first non-zero digit relative to decimal point
				var mant_end := exp_start - 1
				if mant_end > start and (_s.unicode_at(mant_end) == 43 or _s.unicode_at(mant_end) == 45):
					mant_end -= 1
				var first_nz := -1
				var dot_pos := -1
				for k in range(start + (1 if neg else 0), mant_end):
					var ch := _s.unicode_at(k)
					if ch == 46:
						dot_pos = k
					elif ch >= 49 and ch <= 57 and first_nz < 0:
						first_nz = k
				if first_nz < 0:
					return 0.0
				var int_part_end := dot_pos if dot_pos >= 0 else mant_end
				var mant_exp := (int_part_end - first_nz - 1) if first_nz < int_part_end else (int_part_end - first_nz)
				var eff_exp := exp_val + mant_exp
				if eff_exp >= 309:
					_err = "non-finite float literal %s" % tok
					return 0.0
				if eff_exp < -340:
					return 0.0
			var fv := tok.to_float()
			if not is_finite(fv):
				_err = "non-finite float literal %s" % tok
				return 0.0
			return fv
		# Exact integer bounds check against +-(2^53 - 1) without float64 precision loss
		var digits := tok.substr(1) if neg else tok
		if digits.length() > 16:
			_err = "bare JSON integer %s exceeds 2^53-1 (must be %s)" % [tok, I64_TAG]
			return 0
		if digits.length() == 16 and digits > "9007199254740991":
			_err = "bare JSON integer %s exceeds 2^53-1 (must be %s)" % [tok, I64_TAG]
			return 0
		var iv := tok.to_int()
		if iv < -MAX_JSON_SAFE_INT or iv > MAX_JSON_SAFE_INT:
			_err = "bare JSON integer %s exceeds 2^53-1 (must be %s)" % [tok, I64_TAG]
			return 0
		return iv

	func _is_hex(s: String) -> bool:
		for k in s.length():
			var c := s.unicode_at(k)
			var ok := (c >= 48 and c <= 57) or (c >= 65 and c <= 70) or (c >= 97 and c <= 102)
			if not ok:
				return false
		return true

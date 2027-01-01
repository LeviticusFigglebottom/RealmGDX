class_name BossEncounterSim
extends RefCounted
## Authoritative Pure Fixed-Point Integer Engine for Named Chronicle Lair Bosses,
## Multi-Phase Tactical Co-op Encounters, Live MatterSim Arena Hazards & Procedural
## Named Historical Relics (`game/monsters/bosses/`).
##
## Features:
##   - Chronicle-Anchored Named Bosses: Reads live C++ `Chronicle` settlements, ruined keeps,
##     provinces, realms, notables & historical wars to forge named apex threats across 3 archetypes
##     (`barrow_wight`, `troll_matriarch`, `ashwing_wyrm`) with `M9ArmourMaterials`-grounded
##     material/elemental weakness & resistance BPS tables (`fire`/`silver`/`cold_iron`/`sanctity`).
##   - 3-Phase Tactical Boss State Machine (`PHASE_1_STALK`, `PHASE_2_ENRAGED_TELEGRAPH`,
##     `PHASE_3_DESPERATION_ARENA`, `DEFEATED`) with deterministic directional telegraphs coupled
##     to `M9DirectionalCombat` (matching 4-way directional parry breaks boss poise -> stagger window!)
##     and `M9SpellComposer` elemental counter-casting.
##   - Live C++ `MatterSim` Arena Hazard Coupling: Phase-2/3 signature attacks ignite/chill/corrode
##     REAL `MatterSim` cells (`ashwing` cinder breath, `wight` frost nova, `troll` tremor/rot).
##   - 2-Player Co-op Raid Threat/Aggro & Loot Fairness (`slot 0` tank vs `slot 1` flanker):
##     independent per-slot threat tables, taunt/heavy aggro swaps, flanking damage bonus,
##     anti-ninja participant checks & anti-dupe single-claim unique Relic minting.
##   - Procedural Named Historical Relics: Mints promoted `$i64` `ItemModel` into `ItemLedger`
##     with full Chronicle maker/era/slain-boss/slayer-slot/affix provenance + `NoticeFeed` triumph!
##   - 5 Slot-Scoped `CommandOps`: `boss_challenge`, `boss_strike`, `boss_parry_telegraph`,
##     `boss_cast_counter`, `boss_claim_relic`.
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (ZERO
##     `to_dict`/`from_dict`) round-tripped through canonical `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO `var_to_bytes`.

const _ScreenWords := preload("res://ui/kit/screen_words.gd")
const _PlayerWords := preload("res://ui/kit/player_words.gd")
const SCHEMA_FORMAT := "realm-boss-encounter-sim/1"
const SCHEMA_VERSION := 1
const BPS_BASE := 10000

const PHASE_IDLE := "IDLE"
const PHASE_1_STALK := "PHASE_1_STALK"
const PHASE_2_ENRAGED_TELEGRAPH := "PHASE_2_ENRAGED_TELEGRAPH"
const PHASE_3_DESPERATION_ARENA := "PHASE_3_DESPERATION_ARENA"
const PHASE_DEFEATED := "DEFEATED"

const PHASE_2_THRESHOLD_BPS := 6500
const PHASE_3_THRESHOLD_BPS := 3000

const BOSS_COMMANDS := [
	[&"boss_challenge",       CommandOps.Route.SIM,    ["boss_id"]],
	[&"boss_strike",          CommandOps.Route.BUBBLE, ["boss_id"]],
	[&"boss_parry_telegraph", CommandOps.Route.BUBBLE, ["boss_id", "guard_dir"]],
	[&"boss_cast_counter",    CommandOps.Route.BUBBLE, ["boss_id", "substance"]],
	[&"boss_claim_relic",     CommandOps.Route.SIM,    ["boss_id"]],
]

const ARCHETYPE_ORDER: Array[String] = [
	"barrow_wight",
	"troll_matriarch",
	"ashwing_wyrm",
]

const ARCHETYPE_SPECS := {
	"barrow_wight": {
		"archetype": "barrow_wight",
		"diorama_id": "elder_barrow_wight",
		"biome": "underdeep",
		"title_prefix": ["Vaelgor", "Mordrak", "Kaelen", "Aldreth", "Soren"],
		"lair_suffix": ["the Broken Spire", "the Sunken Barrow", "the Cold Sarcophagus", "the Ashen Crypt"],
		"epitaph": "Undying Sovereign of the Runed Tomb",
		"armour_materials": ["bone", "obsidian"],
		"max_hp": 720,
		"max_poise": 100,
		"base_attack_dmg": 34,
		"telegraph_dmg": 68,
		"hazard_kind": "grave_frost_nova",
		"hazard_label": "Grave Frost Nova",
		"weakness_bps": {
			"silver": 17500,
			"sanctity": 18500,
			"heat": 14500,
			"fire": 14500,
			"cold_iron": 12500,
			"cold": 4500,
			"frost": 4500,
			"iron": 7500,
			"steel": 8500,
		},
		"telegraph_cycle": ["OVERHEAD", "LEFT", "THRUST", "RIGHT"],
		"telegraph_names": {
			"OVERHEAD": "Spectral Guillotine Cleave",
			"LEFT": "Barrow Reaping Sweep",
			"THRUST": "Cold-Flame Runelance",
			"RIGHT": "Sovereign Death-Arc",
		},
		"relic_kind": "crown_and_blade",
		"relic_prefixes": ["Frostbane", "Wightbreaker", "Dawnward", "Oathkeeper"],
		"relic_nouns": ["Runeblade", "Sovereign Crown", "Grave-Censer Blade"],
		"affix_id": "affix_sanctified_ward",
		"affix_name": "Sanctified Barrow-Ward",
		"affix_element": "sanctity",
		"affix_bonus_bps": 2600,
		"spoils_coin_cp": 240,
	},
	"troll_matriarch": {
		"archetype": "troll_matriarch",
		"diorama_id": "ironhide_troll_matriarch",
		"biome": "deepwood",
		"title_prefix": ["Grimmaw", "Cragmother", "Skarback", "Bouldergut", "Mossjaw"],
		"lair_suffix": ["Deepwood Hollow", "the Shattered Den", "Ironmoss Cavern", "the Bone Arch"],
		"epitaph": "Ancient Moss-Backed Matriarch of the Deep Den",
		"armour_materials": ["stone", "iron"],
		"max_hp": 840,
		"max_poise": 120,
		"base_attack_dmg": 38,
		"telegraph_dmg": 74,
		"hazard_kind": "cavern_tremor_rot",
		"hazard_label": "Cavern Tremor & Rot Spores",
		"weakness_bps": {
			"heat": 18500,
			"fire": 18500,
			"cold_iron": 16500,
			"rot": 14000,
			"silver": 11500,
			"cold": 6000,
			"frost": 6000,
			"stone": 6500,
			"earth": 6000,
			"crush": 7000,
		},
		"telegraph_cycle": ["OVERHEAD", "RIGHT", "LEFT", "OVERHEAD"],
		"telegraph_names": {
			"OVERHEAD": "Colossal Stone-Maul Slam",
			"RIGHT": "Boulder-Breaking Backhand",
			"LEFT": "Cavern Sweeping Maul",
			"THRUST": "Tusk-Gore Charge",
		},
		"relic_kind": "war_maul",
		"relic_prefixes": ["Ironrend", "Mossbreaker", "Cragfall", "Hearthforged"],
		"relic_nouns": ["Stonebreaker Maul", "Deepwood Halberd", "Ironhide Aegis"],
		"affix_id": "affix_ember_sunder",
		"affix_name": "Ember-Sunder Might",
		"affix_element": "heat",
		"affix_bonus_bps": 2400,
		"spoils_coin_cp": 280,
	},
	"ashwing_wyrm": {
		"archetype": "ashwing_wyrm",
		"diorama_id": "ashwing_wyrm_broodmother",
		"biome": "pine_upland",
		"title_prefix": ["Cindermaw", "Pyrethra", "Ashwing", "Vulkara", "Scorchscale"],
		"lair_suffix": ["Ashfall Crag", "the Molten Hoard", "Charred Keep", "the Ember Spire"],
		"epitaph": "Obsidian-Scaled Broodmother of the Scorched Hoard",
		"armour_materials": ["obsidian", "chitin"],
		"max_hp": 900,
		"max_poise": 110,
		"base_attack_dmg": 42,
		"telegraph_dmg": 78,
		"hazard_kind": "cinder_breath_eruption",
		"hazard_label": "Cinder Breath & Molten Eruption",
		"weakness_bps": {
			"cold": 18500,
			"frost": 18500,
			"silver": 15500,
			"water": 15000,
			"cold_iron": 13500,
			"sanctity": 12500,
			"heat": 4000,
			"fire": 4000,
			"obsidian": 6000,
		},
		"telegraph_cycle": ["OVERHEAD", "LEFT", "RIGHT", "THRUST"],
		"telegraph_names": {
			"OVERHEAD": "Obsidian Wing-Crush Slam",
			"LEFT": "Molten Tail-Spade Lash",
			"RIGHT": "Furnace Claw-Rend",
			"THRUST": "Cinder-Jaw Lunge",
		},
		"relic_kind": "greatsword",
		"relic_prefixes": ["Ashrend", "Frostquenched", "Wyrmsorrow", "Hoardforged"],  # cloud DB: was "Wyrmbane", the loot catalogue's dragon-hoard blade,
		"relic_nouns": ["Obsidian Greatsword", "Dragonscale Crown", "Cinderfang Blade"],
		"affix_id": "affix_cinder_aegis",
		"affix_name": "Quenched Wyrmfire Edge",
		"affix_element": "cold",
		"affix_bonus_bps": 2800,
		"spoils_coin_cp": 340,
	},
}

const MATERIAL_TAG_ALIASES := {
	"fire": "heat",
	"flame": "heat",
	"heat": "heat",
	"frost": "cold",
	"ice": "cold",
	"cold": "cold",
	"holy": "sanctity",
	"blessed": "sanctity",
	"sanctity": "sanctity",
	"silver": "silver",
	"cold_iron": "cold_iron",
	"cold-iron": "cold_iron",
	"iron": "iron",
	"steel": "steel",
	"storm": "charge",
	"lightning": "charge",
	"charge": "charge",
	"water": "water",
	"earth": "earth",
	"stone": "stone",
	"rot": "rot",
	"acid": "rot",
	"obsidian": "obsidian",
}

var world_seed: int = 1
var current_tick: int = 1440
var chronicle_year: int = 100
var chronicle_bound: bool = false
var knob_night_bonus: float = 1.0
var knob_named_rate: float = 1.0
var systems_monsters_enabled: bool = true
var next_boss_seq: int = 1
var next_event_seq: int = 1
var next_deed_seq: int = 1
var next_notice_seq: int = 1

## Authoritative integer/string simulation state (100% lossless $i64 JSON serializable)
var chronicle_anchors: Dictionary = {
	"settlements": [],
	"ruined_keeps": [],
	"provinces": [],
	"realms": [],
	"notables": [],
	"wars": [],
}
var bosses: Dictionary = {}                 # int boss_id -> Dictionary
var slots: Dictionary = {}                  # int player_slot -> Dictionary
var told_by_the_place := false              # the place he fell in tells it by itself: the news goes out, no card is shown
var minted_relics: Dictionary = {}          # int relic_item_id -> Dictionary
var combat_log: Array[Dictionary] = []
var deed_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

## Non-owning canonical subsystem references (optional, cleanly detachable)
var armour_materials: M9ArmourMaterials = null
var directional_combat: M9DirectionalCombat = null
var spell_composer: M9SpellComposer = null
var notice_feed: NoticeFeed = null
var matter_arena: M9SpellComposer.MatterArena = null


func _init(p_world_seed: int = 1, p_tick: int = 1440, p_year: int = 100) -> void:
	world_seed = p_world_seed
	current_tick = p_tick
	chronicle_year = p_year
	ensure_commands_registered()
	armour_materials = M9ArmourMaterials.new()
	directional_combat = M9DirectionalCombat.new(p_world_seed)
	spell_composer = M9SpellComposer.new(p_world_seed)


static func ensure_commands_registered() -> void:
	for row: Array in BOSS_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func attach_matter_arena(arena: M9SpellComposer.MatterArena) -> void:
	matter_arena = arena


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("monsters.night_bonus"):
		var raw_nb: Variant = overrides["monsters.night_bonus"]
		if (raw_nb is float or raw_nb is int) and not (raw_nb is bool) and is_finite(float(raw_nb)):
			knob_night_bonus = clampf(float(raw_nb), 0.0, 3.0)
	if overrides.has("monsters.named_rate"):
		var raw_nr: Variant = overrides["monsters.named_rate"]
		if (raw_nr is float or raw_nr is int) and not (raw_nr is bool) and is_finite(float(raw_nr)):
			knob_named_rate = clampf(float(raw_nr), 0.0, 3.0)
	if overrides.has("systems.monsters"):
		systems_monsters_enabled = bool(overrides["systems.monsters"])


@warning_ignore("integer_division")
func is_nocturnal_tick(tick_override: int = -1) -> bool:
	var t := tick_override if tick_override >= 0 else current_tick
	var hour := posmod(t, 1440) / 60
	return hour <= 4 or hour >= 21


@warning_ignore("integer_division")
func effective_nocturnal_combat_mult_bps(tick_override: int = -1) -> int:
	if not is_nocturnal_tick(tick_override) or is_equal_approx(knob_night_bonus, 1.0):
		return BPS_BASE
	var night_bps := clampi(int(round(knob_night_bonus * float(BPS_BASE))), 0, 30000)
	return clampi(5000 + (night_bps / 2), 5000, 20000)


func effective_named_promotion_bps(base_bps: int = BPS_BASE) -> int:
	if not systems_monsters_enabled:
		return 0
	return clampi(int(round(float(base_bps) * knob_named_rate)), 0, 30000)


func effective_named_boss_quota(base_count: int = ARCHETYPE_ORDER.size()) -> int:
	if not systems_monsters_enabled or knob_named_rate <= 0.0:
		return 0
	if is_equal_approx(knob_named_rate, 1.0):
		return maxi(0, base_count)
	return clampi(int(round(float(base_count) * knob_named_rate)), 0, maxi(1, base_count) * 3)


## Helper creating a live C++ MatterSim arena seeded with biome-authentic boss arena fuel/water/stone.
static func create_boss_matter_arena(archetype: String = "ashwing_wyrm", size := Vector3i(48, 20, 48)) -> M9SpellComposer.MatterArena:
	var arena := M9SpellComposer.create_matter_arena(size, 1.0 / 16.0, 18.0)
	var cx := size.x / 2
	var cz := size.z / 2
	match archetype:
		"ashwing_wyrm":
			# Dry wood braziers, thatch hoard crates & lamp oil pool around the scorched dais so cinder breath ignites REAL fire!
			arena.paint_box_named(Vector3i(cx - 5, 2, cz - 5), Vector3i(cx + 5, 3, cz + 5), "wood", true, 0)
			arena.paint_box_named(Vector3i(cx - 4, 4, cz - 4), Vector3i(cx + 4, 4, cz + 4), "thatch", true, 0)
			if arena.mid("lamp_oil") > 0:
				arena.paint_box_named(Vector3i(cx - 6, 2, cz + 4), Vector3i(cx + 6, 2, cz + 7), "lamp_oil", false, 0)
		"barrow_wight":
			# Standing crypt water basins so Grave Frost Nova genuinely chills & freezes live MatterSim water/cells!
			if arena.mid("water") > 0:
				arena.paint_box_named(Vector3i(cx - 6, 2, cz - 6), Vector3i(cx + 6, 3, cz + 6), "water", false, 0)
			elif arena.mid("spring_water") > 0:
				arena.paint_box_named(Vector3i(cx - 6, 2, cz - 6), Vector3i(cx + 6, 3, cz + 6), "spring_water", false, 0)
		"troll_matriarch":
			# Cavern stone boulders & damp timber barrier posts
			arena.paint_box_named(Vector3i(cx - 4, 2, cz - 4), Vector3i(cx + 4, 5, cz + 4), "wood", true, 0)
			if arena.mid("water") > 0:
				arena.paint_box_named(Vector3i(cx - 7, 2, cz + 3), Vector3i(cx + 7, 2, cz + 6), "water", false, 0)
	return arena


# ===================================================================== Integer & Deterministic Helpers

static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in d.keys():
		out.append(String(k))
	out.sort()
	return out


static func normalize_material_tag(raw_tag: String) -> String:
	var k := raw_tag.strip_edges().to_lower()
	return String(MATERIAL_TAG_ALIASES.get(k, k))


func _alloc_boss_id(archetype_idx: int, anchor_id: int) -> int:
	var seq := next_boss_seq
	next_boss_seq += 1
	var mix := RealmRng.draw_u64(world_seed, anchor_id ^ (archetype_idx * 131071), RealmRng.STREAM_MON_BESTIARY, seq, current_tick)
	# Strictly positive int64 > 2^53 - 1 (bit 60 set) -> exercises lossless $i64!
	return (1 << 60) | (mix & 0x07FFFFFFFFFFFFFF)


func _alloc_relic_fallback_id(player_slot: int, boss_id: int) -> int:
	var seq := next_event_seq
	next_event_seq += 1
	var mix := RealmRng.draw_u64(world_seed, boss_id ^ (player_slot * 65537), RealmRng.STREAM_CNT_LOOT, seq, current_tick)
	return (1 << 61) | (mix & 0x03FFFFFFFFFFFFFF)


func _alloc_deed_id(player_slot: int, boss_id: int) -> int:
	var seq := next_deed_seq
	next_deed_seq += 1
	var mix := RealmRng.draw_u64(world_seed, boss_id ^ (player_slot * 32771), RealmRng.STREAM_MON_HUNT, seq, current_tick)
	return (1 << 58) | (mix & 0x03FFFFFFFFFFFFFF)


func _log_event(boss_id: int, kind: String, details: Dictionary) -> Dictionary:
	var seq := next_event_seq
	next_event_seq += 1
	var rec := {
		"seq": seq,
		"tick": current_tick,
		"boss_id": boss_id,
		"kind": kind,
	}
	for k in details:
		rec[k] = details[k]
	combat_log.append(rec)
	if combat_log.size() > 256:
		combat_log.remove_at(0)
	return rec


# ===================================================================== Player Slot Lifecycle (2+ Co-op Slots)

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	max_hp: int = 240,
	role: String = "tank",
	weapon_material: String = "silver"
) -> Dictionary:
	if player_slot < 0 or player_slot >= SaveGame.SHARED_SECTION:
		return {"ok": false, "error": "invalid_player_slot"}
	if max_hp < 40:
		return {"ok": false, "error": "invalid_max_hp"}
	var clean_name := display_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Hero_%d" % player_slot
	var clean_role := role.strip_edges().to_lower()
	if not (clean_role in ["tank", "flanker", "caster"]):
		clean_role = "tank"
	var clean_mat := normalize_material_tag(weapon_material)

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"role": clean_role,
		"weapon_material": clean_mat,
		"hp": max_hp,
		"max_hp": max_hp,
		"alive": true,
		"coin_cp": 0,
		"trophy_shards": 0,
		"bosses_slain": 0,
		"relics_claimed": [],
		"total_damage_dealt": 0,
		"total_parries_landed": 0,
		"total_counters_landed": 0,
		"command_seq": 0,
	}
	if directional_combat != null and not directional_combat.has_slot(player_slot):
		directional_combat.register_slot(player_slot, {"weapon_id": "wpn.blade.arming", "stance": "guard", "hp": float(max_hp)})
	if spell_composer != null and not spell_composer.has_slot(player_slot):
		spell_composer.register_slot(player_slot, {"wits": 75, "presence": 65, "skill": 70})
	if armour_materials != null and not armour_materials.has_slot(player_slot):
		armour_materials.register_slot(player_slot)
		armour_materials.equip_piece(player_slot, "torso", "con.mail", "steel")
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot}


func is_slot_active(player_slot: int) -> bool:
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func set_slot_hp(player_slot: int, new_hp: int) -> Dictionary:
	if not slots.has(player_slot):
		return {"ok": false, "error": "unknown_slot"}
	var sl: Dictionary = slots[player_slot]
	var clamped := clampi(new_hp, 0, int(sl["max_hp"]))
	sl["hp"] = clamped
	sl["alive"] = clamped > 0
	for bid: int in _sorted_int_keys(bosses):
		var b: Dictionary = bosses[bid]
		var es_map: Dictionary = b["engaged_slots"]
		if es_map.has(str(player_slot)):
			var es: Dictionary = es_map[str(player_slot)]
			es["hp"] = clamped
			es["alive"] = clamped > 0
	return {"ok": true, "hp": clamped, "alive": clamped > 0}


# ===================================================================== Live C++ Chronicle Anchoring & Boss Generation

## Reads real settlements, ruined keeps, provinces, realms, notables & historical wars from live C++ `Chronicle`.
func sync_from_chronicle(chronicle: Object) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "chronicle_unavailable"}
	var raw_setls_v: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls_v is Array) or (raw_setls_v as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}

	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
	if chronicle.has_method(&"get_year"):
		chronicle_year = maxi(1, int(chronicle.call(&"get_year")))
	chronicle_bound = true

	var setls_out: Array[Dictionary] = []
	var ruins_out: Array[Dictionary] = []
	var raw_setls: Array[Dictionary] = []
	for sv: Variant in (raw_setls_v as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			raw_setls.append(sv as Dictionary)
	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	for sd: Dictionary in raw_setls:
		var sid := int(sd["id"])
		var sname := String(sd.get("name", "Keep_%d" % sid))
		var ruined_n := int(sd.get("ruined", 0))
		var b_ruined := 0
		var biome_s := "mixed_forest"
		var founded_yr := maxi(1, chronicle_year - 40)
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and not (desc_v as Dictionary).is_empty():
				var desc: Dictionary = desc_v
				biome_s = String(desc.get("biome", biome_s))
				var f_tick := int(desc.get("founded", 0))
				if f_tick > 0:
					founded_yr = maxi(1, f_tick / ChronicleFormat.TICKS_PER_YEAR)
				for bv: Variant in (desc.get("buildings", []) as Array):
					if bv is Dictionary:
						var fls: Array = (bv as Dictionary).get("flags", [])
						for fl_v in fls:
							if String(fl_v) == "ruined" or String(fl_v) == "abandoned":
								b_ruined += 1
		var entry := {
			"id": sid,
			"name": sname,
			"x_m": int(sd.get("x", 0)) / 16,
			"z_m": int(sd.get("z", 0)) / 16,
			"tier": int(sd.get("tier", 1)),
			"owner": int(sd.get("owner", 0)),
			"province": int(sd.get("province", 0)),
			"ruined": ruined_n,
			"ruined_buildings": b_ruined,
			"biome": biome_s,
			"founded_year": founded_yr,
		}
		setls_out.append(entry)
		if ruined_n > 0 or b_ruined > 0 or bool(sd.get("fire", false)) or bool(sd.get("besieged", false)):
			ruins_out.append(entry)

	var provs_out: Array[Dictionary] = []
	if chronicle.has_method(&"get_provinces"):
		var rp_v: Variant = chronicle.call(&"get_provinces")
		if rp_v is Array:
			for pv: Variant in (rp_v as Array):
				if pv is Dictionary and (pv as Dictionary).has("id"):
					var pd: Dictionary = pv
					provs_out.append({
						"id": int(pd["id"]),
						"name": String(pd.get("name", "March")),
						"biome": String(pd.get("biome", "mixed_forest")),
						"owner": int(pd.get("owner", 0)),
					})
	provs_out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var realms_out: Array[Dictionary] = []
	if chronicle.has_method(&"get_realms"):
		var rr_v: Variant = chronicle.call(&"get_realms")
		if rr_v is Array:
			for rv: Variant in (rr_v as Array):
				if rv is Dictionary and (rv as Dictionary).has("id"):
					var rd: Dictionary = rv
					realms_out.append({
						"id": int(rd["id"]),
						"name": String(rd.get("name", "Old Realm")),
						"leader_name": String(rd.get("leader_name", "Aldric")),
						"wars": int(rd.get("wars", 0)),
						"alive": bool(rd.get("alive", true)),
					})
	realms_out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var notables_out: Array[Dictionary] = []
	if chronicle.has_method(&"get_notables"):
		var rn_v: Variant = chronicle.call(&"get_notables", 48)
		if rn_v is Array:
			for nv: Variant in (rn_v as Array):
				if nv is Dictionary and (nv as Dictionary).has("id"):
					var nd: Dictionary = nv
					notables_out.append({
						"id": int(nd["id"]),
						"name": String(nd.get("name", "Master Smith")),
						"role": String(nd.get("role", "lord")),
						"residence": int(nd.get("residence", 0)),
					})
	notables_out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var wars_out: Array[Dictionary] = []
	if chronicle.has_method(&"events_since"):
		var ev_v: Variant = chronicle.call(&"events_since", 0, 0.0, false)
		if ev_v is Array:
			for e_v: Variant in (ev_v as Array):
				if e_v is Dictionary:
					var ed: Dictionary = e_v
					var txt := String(ed.get("text", ""))
					var low := txt.to_lower()
					if low.contains("war") or low.contains("battle") or low.contains("sack") or low.contains("fell") or low.contains("siege") or low.contains("fire"):
						wars_out.append({
							"id": int(ed.get("id", 0)),
							"tick": int(ed.get("tick", 0)),
							"year": maxi(1, int(ed.get("tick", 0)) / ChronicleFormat.TICKS_PER_YEAR),
							"date": String(ed.get("date", "Year 1")),
							"place": int(ed.get("place", 0)),
							"text": txt,
						})
					if wars_out.size() >= 16:
						break

	chronicle_anchors = {
		"settlements": setls_out,
		"ruined_keeps": ruins_out,
		"provinces": provs_out,
		"realms": realms_out,
		"notables": notables_out,
		"wars": wars_out,
	}
	return {
		"ok": true,
		"chronicle_bound": chronicle_bound,
		"chronicle_year": chronicle_year,
		"settlement_count": setls_out.size(),
		"ruined_keep_count": ruins_out.size(),
		"province_count": provs_out.size(),
		"realm_count": realms_out.size(),
		"notable_count": notables_out.size(),
		"war_event_count": wars_out.size(),
	}


## Generates Chronicle-anchored named regional apex encounters scaled by `knob_named_rate`
## (exact 3 archetypes at default 1.0; gated cleanly when `systems.monsters == false`).
func generate_chronicle_bosses(chronicle: Object = null, force: bool = false) -> Dictionary:
	if not systems_monsters_enabled and not force:
		return {
			"ok": false,
			"error": "monsters_disabled",
			"boss_ids": [] as Array[int],
			"bosses": [] as Array[Dictionary],
			"chronicle_bound": chronicle_bound,
		}
	if chronicle != null and not chronicle_bound:
		sync_from_chronicle(chronicle)

	var target_count := ARCHETYPE_ORDER.size() if force else effective_named_boss_quota(ARCHETYPE_ORDER.size())
	var spawned_ids: Array[int] = []
	var spawned_list: Array[Dictionary] = []
	for idx in target_count:
		var arch: String = ARCHETYPE_ORDER[idx % ARCHETYPE_ORDER.size()]
		var res := spawn_named_boss(arch, idx, force)
		if bool(res.get("ok", false)):
			spawned_ids.append(int(res["boss_id"]))
			spawned_list.append(res["boss"] as Dictionary)

	return {
		"ok": spawned_ids.size() == target_count,
		"boss_ids": spawned_ids,
		"bosses": spawned_list,
		"chronicle_bound": chronicle_bound,
		"named_promotion_bps": effective_named_promotion_bps(),
	}


## Spawns a single named Chronicle-anchored boss of `archetype` (`barrow_wight`, `troll_matriarch`, `ashwing_wyrm`).
func spawn_named_boss(archetype: String, anchor_index: int = 0, force: bool = false) -> Dictionary:
	if not systems_monsters_enabled and not force:
		return {"ok": false, "error": "monsters_disabled"}
	if not ARCHETYPE_SPECS.has(archetype):
		return {"ok": false, "error": "unknown_boss_archetype"}
	var spec: Dictionary = ARCHETYPE_SPECS[archetype]
	var arch_i := ARCHETYPE_ORDER.find(archetype)

	var setls: Array = chronicle_anchors.get("settlements", [])
	var ruins: Array = chronicle_anchors.get("ruined_keeps", [])
	var provs: Array = chronicle_anchors.get("provinces", [])
	var realms: Array = chronicle_anchors.get("realms", [])
	var notables: Array = chronicle_anchors.get("notables", [])
	var wars: Array = chronicle_anchors.get("wars", [])

	var anchor_setl: Dictionary = {}
	if archetype == "barrow_wight" and not ruins.is_empty():
		anchor_setl = ruins[posmod(anchor_index, ruins.size())] as Dictionary
	elif not setls.is_empty():
		anchor_setl = setls[posmod(anchor_index, setls.size())] as Dictionary
	var anchor_sid := int(anchor_setl.get("id", 1000 + arch_i))
	var anchor_place_name := String(anchor_setl.get("name", "Old Spire"))
	var anchor_biome := String(anchor_setl.get("biome", String(spec["biome"])))
	var founded_yr := int(anchor_setl.get("founded_year", maxi(1, chronicle_year - 35)))

	var anchor_prov_name := anchor_place_name
	if not provs.is_empty():
		anchor_prov_name = String((provs[posmod(anchor_index, provs.size())] as Dictionary).get("name", anchor_place_name))

	var anchor_realm_name := "the Sundered Marches"
	if not realms.is_empty():
		anchor_realm_name = String((realms[posmod(anchor_index, realms.size())] as Dictionary).get("name", anchor_realm_name))

	var maker_name := "Master Forge-Warden Aldric"
	if not notables.is_empty():
		var nd: Dictionary = notables[posmod(anchor_index * 3 + arch_i, notables.size())] as Dictionary
		maker_name = "%s (%s)" % [String(nd.get("name", "Aldric")), String(nd.get("role", "smith")).capitalize()]

	var war_lore := "Forged before the Fall of %s in Year %d" % [anchor_place_name, founded_yr]
	var era_label := "Age of %s (Year %d)" % [anchor_realm_name, founded_yr]
	if not wars.is_empty():
		var wd: Dictionary = wars[posmod(arch_i, wars.size())] as Dictionary
		war_lore = String(wd.get("text", war_lore))
		era_label = "War of %s (%s)" % [anchor_realm_name, String(wd.get("date", "Year %d" % founded_yr))]

	var bid := _alloc_boss_id(arch_i, anchor_sid)
	var prefixes: Array = spec["title_prefix"]
	var suffixes: Array = spec["lair_suffix"]
	var pi := RealmRng.draw_int_range(world_seed, bid, RealmRng.STREAM_GEN_NAME, 1, 0, 0, prefixes.size() - 1)
	var si := RealmRng.draw_int_range(world_seed, bid, RealmRng.STREAM_GEN_NAME, 2, 0, 0, suffixes.size() - 1)
	var boss_title := "%s of %s (%s)" % [String(prefixes[pi]), String(suffixes[si]), anchor_place_name]

	# Resolve real M9ArmourMaterials hardness & properties for boss carapace/hide!
	var armour_mat_tags: Array[String] = []
	var resolved_armour_hardness_bps := 10000
	var raw_mats: Array = spec["armour_materials"]
	for rm_v in raw_mats:
		var rm := String(rm_v)
		armour_mat_tags.append(rm)
		if armour_materials != null:
			var rmat := armour_materials.resolve_material(rm)
			if bool(rmat.get("ok", false)):
				var mp: Dictionary = rmat.get("matter_props", {})
				var h_val := int(round(float(mp.get("hardness", 0.5)) * 10000.0))
				resolved_armour_hardness_bps = maxi(resolved_armour_hardness_bps, h_val)

	# Build deterministic relic blueprint anchored to Chronicle lineage
	var r_prefs: Array = spec["relic_prefixes"]
	var r_nouns: Array = spec["relic_nouns"]
	var rpi := RealmRng.draw_int_range(world_seed, bid, RealmRng.STREAM_CNT_LOOT, 1, 0, 0, r_prefs.size() - 1)
	var rni := RealmRng.draw_int_range(world_seed, bid, RealmRng.STREAM_CNT_LOOT, 2, 0, 0, r_nouns.size() - 1)
	var relic_name := "%s %s of %s" % [String(r_prefs[rpi]), String(r_nouns[rni]), anchor_place_name]

	var weak_tags: Array[String] = []
	var resist_tags: Array[String] = []
	var wmap: Dictionary = (spec["weakness_bps"] as Dictionary).duplicate(true)
	for wk: String in _sorted_str_keys(wmap):
		var bps := int(wmap[wk])
		if bps >= 13500:
			weak_tags.append(wk)
		elif bps <= 7500:
			resist_tags.append(wk)

	var max_hp := int(spec["max_hp"])
	var max_poise := int(spec["max_poise"])

	var boss := {
		"boss_id": bid,
		"archetype": archetype,
		"diorama_id": String(spec["diorama_id"]),
		"name": boss_title,
		"epitaph": String(spec["epitaph"]),
		"anchor_settlement_id": anchor_sid,
		"anchor_settlement_name": anchor_place_name,
		"anchor_province_name": anchor_prov_name,
		"anchor_realm_name": anchor_realm_name,
		"anchor_biome": anchor_biome,
		"historical_war_lore": war_lore,
		"historical_era": era_label,
		"relic_maker_name": maker_name,
		"relic_origin_year": founded_yr,
		"relic_blueprint_name": relic_name,
		"relic_kind": String(spec["relic_kind"]),
		"affix_id": String(spec["affix_id"]),
		"affix_name": String(spec["affix_name"]),
		"affix_element": String(spec["affix_element"]),
		"affix_bonus_bps": int(spec["affix_bonus_bps"]),
		"spoils_coin_cp": int(spec["spoils_coin_cp"]),
		"armour_materials": armour_mat_tags,
		"armour_hardness_bps": resolved_armour_hardness_bps,
		"weakness_bps": wmap,
		"weak_tags": weak_tags,
		"resist_tags": resist_tags,
		"hazard_kind": String(spec["hazard_kind"]),
		"hazard_label": String(spec["hazard_label"]),
		"hp": max_hp,
		"max_hp": max_hp,
		"poise": max_poise,
		"max_poise": max_poise,
		"base_attack_dmg": int(spec["base_attack_dmg"]),
		"telegraph_dmg": int(spec["telegraph_dmg"]),
		"phase": PHASE_IDLE,
		"phase_history": [PHASE_IDLE],
		"stagger_ticks_left": 0,
		"staggers_suffered": 0,
		"telegraph_active": false,
		"telegraph_dir": "",
		"telegraph_name": "",
		"telegraph_ticks_left": 0,
		"telegraph_target_slot": -1,
		"telegraph_damage": 0,
		"telegraph_seq": 0,
		"attack_cooldown_ticks": 1,
		"aggro_target_slot": -1,
		"aggro_swaps": 0,
		"engaged_slots": {},        # String(slot) -> per-slot raid combat record
		"matter_hazards": {
			"hazards_triggered": 0,
			"hottest_c_tenths": 180,
			"coldest_c_tenths": 180,
			"fire_cells": 0,
			"frost_cells": 0,
			"rot_cells": 0,
			"last_hazard_phase": "",
			"matter_sim_verified": false,
		},
		"defeated": false,
		"defeated_tick": 0,
		"slayer_slot": -1,
		"eligible_claim_slots": [],
		"primary_relic_claimant_slot": -1,
		"relic_claimed": false,
		"relic_claimed_by_slot": -1,
		"relic_item_id": 0,
		"spoils_distributed": false,
	}
	bosses[bid] = boss
	return {"ok": true, "boss_id": bid, "boss": boss.duplicate(true)}


## Cloud DB (docs/cloud/db/BOSSES.md): a named boss slain in the walked world (a site dungeon's boss, fought live
## on its bestiary by DbBossLive) is entered here as a defeated named boss of `archetype`, under its own name, place and
## epitaph, with `slayer_slot` as its slayer: the deed goes to the Chronicle (submit_deed), the triumph notice out,
## and its relic may be claimed (claim_relic) as any boss's. One record a `live_key` (the site): a second is refused.
## Returns {ok, boss_id}.
func record_live_kill(live_key: String, archetype: String, boss_name: String, epitaph: String, place_name: String,
		slayer_slot: int, chronicle: Object = null, tick: int = -1) -> Dictionary:
	if not is_slot_active(slayer_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	for bid0: int in _sorted_int_keys(bosses):
		if String((bosses[bid0] as Dictionary).get("live_key", "")) == live_key and live_key != "":
			return {"ok": false, "error": "already_recorded", "boss_id": bid0}
	if tick >= 0:
		current_tick = maxi(current_tick, tick)
	var sp := spawn_named_boss(archetype, absi(live_key.hash()) % 97, true)
	if not bool(sp.get("ok", false)):
		return sp
	var bid := int(sp["boss_id"])
	var b: Dictionary = bosses[bid]
	b["live_key"] = live_key
	b["name"] = boss_name
	b["epitaph"] = epitaph
	b["relic_blueprint_name"] = String(b["relic_blueprint_name"]).replace(" of " + String(b["anchor_settlement_name"]), " of " + place_name)
	b["anchor_settlement_name"] = place_name
	var sl: Dictionary = slots[slayer_slot]
	(b["engaged_slots"] as Dictionary)[str(slayer_slot)] = {
		"slot": slayer_slot, "name": String(sl["name"]), "role": String(sl["role"]), "weapon_material": String(sl["weapon_material"]),
		"hp": int(sl["hp"]), "max_hp": int(sl["max_hp"]), "alive": true, "threat": 120, "damage_dealt": int(b.get("max_hp", 1)),
		"hits_taken": 0, "damage_taken": 0, "parries_landed": 0, "parries_failed": 0, "counters_landed": 0, "taunts_used": 0,
		"participated": true,
	}
	b["hp"] = 0
	_finalize_boss_defeat(b, slayer_slot, chronicle)
	return {"ok": true, "boss_id": bid}


func get_boss(boss_id: int) -> Dictionary:
	if not bosses.has(boss_id):
		return {}
	return (bosses[boss_id] as Dictionary).duplicate(true)


func list_bosses() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for bid: int in _sorted_int_keys(bosses):
		out.append((bosses[bid] as Dictionary).duplicate(true))
	return out


func get_boss_by_archetype(archetype: String) -> Dictionary:
	for bid: int in _sorted_int_keys(bosses):
		var b: Dictionary = bosses[bid]
		if String(b["archetype"]) == archetype:
			return b.duplicate(true)
	return {}


# ===================================================================== CommandOps Entry Points

## Executes a canonical `GameCommand` routed from `CommandBus` (`boss_challenge`, `boss_strike`,
## `boss_parry_telegraph`, `boss_cast_counter`, `boss_claim_relic`).
func execute_command(
	cmd: GameCommand,
	ledger: ItemLedger = null,
	chronicle: Object = null,
	arena: M9SpellComposer.MatterArena = null
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, ledger, chronicle, arena)


## Authoritative slot-scoped command entry point (MULTIPLAYER_READY Rule 2).
func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ledger: ItemLedger = null,
	chronicle: Object = null,
	arena: M9SpellComposer.MatterArena = null
) -> Dictionary:
	var err := CommandOps.check_args(op, args)
	if err != "":
		return {"ok": false, "error": err}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var bid := int(args.get("boss_id", 0))
	var active_arena := arena if arena != null else matter_arena

	match op:
		&"boss_challenge":
			return challenge_boss(
				player_slot,
				bid,
				String(args.get("role", "")),
				String(args.get("weapon_material", ""))
			)
		&"boss_strike":
			return strike_boss(
				player_slot,
				bid,
				String(args.get("attack_dir", "OVERHEAD")),
				bool(args.get("heavy", false)),
				bool(args.get("taunt", false)),
				String(args.get("weapon_material", "")),
				int(args.get("base_damage", 64)),
				chronicle,
				active_arena
			)
		&"boss_parry_telegraph":
			return parry_telegraph(
				player_slot,
				bid,
				String(args.get("guard_dir", ""))
			)
		&"boss_cast_counter":
			return cast_counter(
				player_slot,
				bid,
				String(args.get("substance", "")),
				String(args.get("form", "bolt")),
				int(args.get("base_damage", 78)),
				chronicle,
				active_arena
			)
		&"boss_claim_relic":
			return claim_relic(player_slot, bid, ledger, chronicle)
		_:
			return {"ok": false, "error": "unsupported_boss_op:%s" % String(op)}


# ===================================================================== 1. boss_challenge

func challenge_boss(
	player_slot: int,
	boss_id: int,
	role_override: String = "",
	weapon_mat_override: String = ""
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not bosses.has(boss_id):
		return {"ok": false, "error": "unknown_boss_id"}
	var sl: Dictionary = slots[player_slot]
	if not bool(sl["alive"]) or int(sl["hp"]) <= 0:
		return {"ok": false, "error": "slot_dead"}

	var b: Dictionary = bosses[boss_id]
	if bool(b["defeated"]):
		return {"ok": false, "error": "boss_already_defeated"}

	var skey := str(player_slot)
	var role := role_override.strip_edges().to_lower()
	if role == "":
		role = String(sl["role"])
	elif not (role in ["tank", "flanker", "caster"]):
		role = "tank"
	var wmat := normalize_material_tag(weapon_mat_override) if weapon_mat_override.strip_edges() != "" else String(sl["weapon_material"])

	var es_map: Dictionary = b["engaged_slots"]
	var init_threat := 120 if role == "tank" else 40
	if not es_map.has(skey):
		es_map[skey] = {
			"slot": player_slot,
			"name": String(sl["name"]),
			"role": role,
			"weapon_material": wmat,
			"hp": int(sl["hp"]),
			"max_hp": int(sl["max_hp"]),
			"alive": true,
			"threat": init_threat,
			"damage_dealt": 0,
			"hits_taken": 0,
			"damage_taken": 0,
			"parries_landed": 0,
			"parries_failed": 0,
			"counters_landed": 0,
			"taunts_used": 1 if role == "tank" else 0,
			"participated": true,
		}
	else:
		var es: Dictionary = es_map[skey]
		es["role"] = role
		es["weapon_material"] = wmat
		es["threat"] = int(es["threat"]) + (80 if role == "tank" else 20)
		es["participated"] = true

	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 1

	var newly_started := String(b["phase"]) == PHASE_IDLE
	if newly_started:
		b["phase"] = PHASE_1_STALK
		(b["phase_history"] as Array).append(PHASE_1_STALK)
		b["attack_cooldown_ticks"] = 1

	_refresh_aggro_target(b)

	command_history.append({
		"op": "boss_challenge",
		"player_slot": player_slot,
		"boss_id": boss_id,
		"role": role,
		"tick": current_tick,
	})
	_log_event(boss_id, "boss_challenged", {
		"slot": player_slot,
		"role": role,
		"phase": String(b["phase"]),
		"aggro_target_slot": int(b["aggro_target_slot"]),
	})
	return {
		"ok": true,
		"boss_id": boss_id,
		"player_slot": player_slot,
		"role": role,
		"phase": String(b["phase"]),
		"aggro_target_slot": int(b["aggro_target_slot"]),
		"engaged_count": es_map.size(),
	}


# ===================================================================== 2. boss_strike

func strike_boss(
	player_slot: int,
	boss_id: int,
	attack_dir: String = "OVERHEAD",
	is_heavy: bool = false,
	is_taunt: bool = false,
	weapon_mat_override: String = "",
	base_damage: int = 64,
	chronicle: Object = null,
	arena: M9SpellComposer.MatterArena = null
) -> Dictionary:
	var val := _validate_active_combat_slot(player_slot, boss_id)
	if not bool(val["ok"]):
		return val

	var ndir := M9DirectionalCombat.normalize_direction(attack_dir)
	if ndir == "":
		return {"ok": false, "error": "invalid_attack_direction"}
	if base_damage <= 0:
		return {"ok": false, "error": "invalid_base_damage"}

	var b: Dictionary = bosses[boss_id]
	var sl: Dictionary = slots[player_slot]
	var es: Dictionary = (b["engaged_slots"] as Dictionary)[str(player_slot)]
	var wmat := normalize_material_tag(weapon_mat_override) if weapon_mat_override.strip_edges() != "" else String(es["weapon_material"])

	# Pure fixed-point BPS multipliers: weapon material + directional overhead/thrust + heavy + flank + stagger!
	var wmap: Dictionary = b["weakness_bps"]
	var mat_bps := int(wmap.get(wmat, BPS_BASE))
	var dir_bps := 11500 if ndir == "OVERHEAD" else (11000 if ndir == "THRUST" else BPS_BASE)
	var heavy_bps := 13500 if is_heavy else BPS_BASE
	var is_flanking := int(b["aggro_target_slot"]) >= 0 and int(b["aggro_target_slot"]) != player_slot
	var flank_bps := 12000 if is_flanking else BPS_BASE
	var is_staggered := int(b["stagger_ticks_left"]) > 0
	var stag_bps := 15000 if is_staggered else BPS_BASE

	var dmg := base_damage
	dmg = (dmg * mat_bps) / BPS_BASE
	dmg = (dmg * dir_bps) / BPS_BASE
	dmg = (dmg * heavy_bps) / BPS_BASE
	dmg = (dmg * flank_bps) / BPS_BASE
	dmg = (dmg * stag_bps) / BPS_BASE
	dmg = maxi(5, dmg)

	# Sync directional swing into canonical M9DirectionalCombat if slot registered
	if directional_combat != null and directional_combat.has_slot(player_slot):
		directional_combat.set_stamina(player_slot, 100.0)
		directional_combat.start_attack(player_slot, ndir, is_heavy)
		directional_combat.step_actor_ticks(player_slot, 40)

	var poise_dmg := 26 if is_heavy else 14
	if mat_bps >= 14000:
		poise_dmg += 10

	b["hp"] = maxi(0, int(b["hp"]) - dmg)
	var poise_broken := _apply_boss_poise_damage(b, poise_dmg)

	var threat_gain := dmg
	if is_heavy:
		threat_gain += 90
	if is_taunt:
		threat_gain += 240
		es["taunts_used"] = int(es["taunts_used"]) + 1

	es["damage_dealt"] = int(es["damage_dealt"]) + dmg
	es["threat"] = int(es["threat"]) + threat_gain
	es["participated"] = true
	sl["total_damage_dealt"] = int(sl["total_damage_dealt"]) + dmg
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 1

	var prev_aggro := int(b["aggro_target_slot"])
	var swapped := _refresh_aggro_target(b)
	var phase_res := _evaluate_phase_and_hazards(b, player_slot, chronicle, arena if arena != null else matter_arena)

	command_history.append({
		"op": "boss_strike",
		"player_slot": player_slot,
		"boss_id": boss_id,
		"attack_dir": ndir,
		"weapon_material": wmat,
		"damage": dmg,
		"taunt": is_taunt,
		"tick": current_tick,
	})
	_log_event(boss_id, "player_strike", {
		"slot": player_slot,
		"attack_dir": ndir,
		"weapon_material": wmat,
		"material_bps": mat_bps,
		"flanked": is_flanking,
		"stagger_bonus": is_staggered,
		"damage": dmg,
		"poise_broken": poise_broken,
		"threat_gain": threat_gain,
		"aggro_swapped": swapped,
		"prev_aggro": prev_aggro,
		"new_aggro": int(b["aggro_target_slot"]),
		"boss_hp": int(b["hp"]),
		"phase": String(b["phase"]),
	})

	return {
		"ok": true,
		"boss_id": boss_id,
		"player_slot": player_slot,
		"attack_dir": ndir,
		"weapon_material": wmat,
		"material_bps": mat_bps,
		"flanked": is_flanking,
		"stagger_bonus": is_staggered,
		"damage": dmg,
		"boss_hp": int(b["hp"]),
		"boss_max_hp": int(b["max_hp"]),
		"boss_poise": int(b["poise"]),
		"poise_broken": poise_broken,
		"threat_total": int(es["threat"]),
		"aggro_target_slot": int(b["aggro_target_slot"]),
		"aggro_swapped": swapped,
		"phase": String(b["phase"]),
		"phase_changed": bool(phase_res["changed"]),
		"defeated": bool(b["defeated"]),
	}


# ===================================================================== 3. boss_parry_telegraph

func parry_telegraph(
	player_slot: int,
	boss_id: int,
	guard_dir: String
) -> Dictionary:
	var val := _validate_active_combat_slot(player_slot, boss_id)
	if not bool(val["ok"]):
		return val

	var ndir := M9DirectionalCombat.normalize_direction(guard_dir)
	if ndir == "":
		return {"ok": false, "error": "invalid_guard_direction"}

	var b: Dictionary = bosses[boss_id]
	if not bool(b["telegraph_active"]):
		return {"ok": false, "error": "no_active_telegraph"}

	var sl: Dictionary = slots[player_slot]
	var es: Dictionary = (b["engaged_slots"] as Dictionary)[str(player_slot)]
	var t_dir := String(b["telegraph_dir"])
	var t_name := String(b["telegraph_name"])
	var t_dmg := int(b["telegraph_damage"])

	# Sync real directional guard & parry window with canonical M9DirectionalCombat!
	var parry_win_ticks := 8
	if directional_combat != null and directional_combat.has_slot(player_slot):
		var gres := directional_combat.set_guard(player_slot, ndir, true)
		if bool(gres.get("ok", false)):
			parry_win_ticks = int(gres.get("parry_window_ticks", 8))

	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 1

	b["telegraph_active"] = false
	b["telegraph_ticks_left"] = 0

	if ndir == t_dir:
		# PERFECT DIRECTIONAL PARRY -> 0 damage taken, breaks boss poise -> exposes STAGGER window!
		var poise_break_dmg := maxi(75, int(b["poise"]))
		var broke := _apply_boss_poise_damage(b, poise_break_dmg)
		b["stagger_ticks_left"] = maxi(int(b["stagger_ticks_left"]), 4)
		es["parries_landed"] = int(es["parries_landed"]) + 1
		es["threat"] = int(es["threat"]) + 160
		es["participated"] = true
		sl["total_parries_landed"] = int(sl["total_parries_landed"]) + 1
		_refresh_aggro_target(b)

		command_history.append({
			"op": "boss_parry_telegraph",
			"player_slot": player_slot,
			"boss_id": boss_id,
			"guard_dir": ndir,
			"outcome": "parry_poise_break",
			"tick": current_tick,
		})
		_log_event(boss_id, "telegraph_parried_poise_break", {
			"slot": player_slot,
			"guard_dir": ndir,
			"telegraph_dir": t_dir,
			"telegraph_name": t_name,
			"parry_window_ticks": parry_win_ticks,
			"poise_broken": broke,
			"stagger_ticks_left": int(b["stagger_ticks_left"]),
		})
		return {
			"ok": true,
			"parried": true,
			"outcome": "parry_poise_break",
			"guard_dir": ndir,
			"telegraph_dir": t_dir,
			"damage_taken": 0,
			"poise_broken": broke,
			"boss_poise": int(b["poise"]),
			"stagger_ticks_left": int(b["stagger_ticks_left"]),
			"aggro_target_slot": int(b["aggro_target_slot"]),
		}

	# WRONG GUARD DIRECTION -> boss telegraph slams through for heavy damage & poise does NOT break!
	var new_hp := maxi(0, int(sl["hp"]) - t_dmg)
	sl["hp"] = new_hp
	sl["alive"] = new_hp > 0
	es["hp"] = new_hp
	es["alive"] = new_hp > 0
	es["hits_taken"] = int(es["hits_taken"]) + 1
	es["damage_taken"] = int(es["damage_taken"]) + t_dmg
	es["parries_failed"] = int(es["parries_failed"]) + 1
	_refresh_aggro_target(b)

	command_history.append({
		"op": "boss_parry_telegraph",
		"player_slot": player_slot,
		"boss_id": boss_id,
		"guard_dir": ndir,
		"outcome": "parry_direction_mismatch",
		"tick": current_tick,
	})
	_log_event(boss_id, "telegraph_parry_failed", {
		"slot": player_slot,
		"guard_dir": ndir,
		"telegraph_dir": t_dir,
		"telegraph_name": t_name,
		"damage_taken": t_dmg,
		"slot_hp": new_hp,
		"slot_alive": new_hp > 0,
	})
	return {
		"ok": true,
		"parried": false,
		"outcome": "parry_direction_mismatch",
		"guard_dir": ndir,
		"telegraph_dir": t_dir,
		"damage_taken": t_dmg,
		"poise_broken": false,
		"slot_hp": new_hp,
		"slot_alive": new_hp > 0,
	}


# ===================================================================== 4. boss_cast_counter

func cast_counter(
	player_slot: int,
	boss_id: int,
	raw_substance: String,
	raw_form: String = "bolt",
	base_damage: int = 78,
	chronicle: Object = null,
	arena: M9SpellComposer.MatterArena = null
) -> Dictionary:
	var val := _validate_active_combat_slot(player_slot, boss_id)
	if not bool(val["ok"]):
		return val

	var norm_sub := M9SpellComposer.normalize_school(raw_substance)
	if norm_sub == "":
		return {"ok": false, "error": "unknown_spell_substance"}
	var form := raw_form.strip_edges().to_lower()
	if not (form in M9SpellComposer.M9_FORMS):
		form = "bolt"

	var recipe := spell_composer.compose_spell(norm_sub, form)
	if not bool(recipe.get("ok", false)):
		return {"ok": false, "error": String(recipe.get("error", "spell_compose_failed"))}

	var b: Dictionary = bosses[boss_id]
	var sl: Dictionary = slots[player_slot]
	var es: Dictionary = (b["engaged_slots"] as Dictionary)[str(player_slot)]
	var active_arena := arena if arena != null else matter_arena

	# Execute spell onto live C++ MatterSim arena when bound!
	var cast_exec := {}
	if active_arena != null and active_arena.sim != null:
		spell_composer.set_slot_will(player_slot, 120.0)
		var center := Vector3(float(active_arena.arena_size.x) * 0.5, 3.0, float(active_arena.arena_size.z) * 0.5)
		cast_exec = spell_composer.cast_spell(player_slot, active_arena, recipe, center, Vector3(0.0, 0.0, -1.0))
		active_arena.step_ticks(4)

	var wmap: Dictionary = b["weakness_bps"]
	var elem_bps := int(wmap.get(norm_sub, BPS_BASE))
	var is_weakness := elem_bps >= 14000
	var is_resisted := elem_bps <= 7500
	var is_flanking := int(b["aggro_target_slot"]) >= 0 and int(b["aggro_target_slot"]) != player_slot
	var flank_bps := 11500 if is_flanking else BPS_BASE
	var is_staggered := int(b["stagger_ticks_left"]) > 0
	var stag_bps := 15000 if is_staggered else BPS_BASE

	var dmg := (base_damage * elem_bps) / BPS_BASE
	dmg = (dmg * flank_bps) / BPS_BASE
	dmg = (dmg * stag_bps) / BPS_BASE
	dmg = maxi(6, dmg)

	b["hp"] = maxi(0, int(b["hp"]) - dmg)
	var poise_dmg := 40 if is_weakness else (8 if is_resisted else 18)
	var poise_broken := _apply_boss_poise_damage(b, poise_dmg)

	var interrupted := false
	if is_weakness and bool(b["telegraph_active"]):
		b["telegraph_active"] = false
		b["telegraph_ticks_left"] = 0
		b["stagger_ticks_left"] = maxi(int(b["stagger_ticks_left"]), 2)
		interrupted = true

	es["damage_dealt"] = int(es["damage_dealt"]) + dmg
	es["counters_landed"] = int(es["counters_landed"]) + (1 if is_weakness else 0)
	es["threat"] = int(es["threat"]) + dmg + (45 if is_weakness else 0)
	es["participated"] = true
	sl["total_damage_dealt"] = int(sl["total_damage_dealt"]) + dmg
	sl["total_counters_landed"] = int(sl["total_counters_landed"]) + (1 if is_weakness else 0)
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 1

	var swapped := _refresh_aggro_target(b)
	var phase_res := _evaluate_phase_and_hazards(b, player_slot, chronicle, active_arena)

	command_history.append({
		"op": "boss_cast_counter",
		"player_slot": player_slot,
		"boss_id": boss_id,
		"substance": norm_sub,
		"form": form,
		"damage": dmg,
		"weakness_hit": is_weakness,
		"tick": current_tick,
	})
	_log_event(boss_id, "spell_counter_cast", {
		"slot": player_slot,
		"spell_name": String(recipe.get("display_name", norm_sub)),
		"substance": norm_sub,
		"form": form,
		"element_bps": elem_bps,
		"weakness_hit": is_weakness,
		"resisted": is_resisted,
		"stagger_bonus": is_staggered,
		"interrupted_telegraph": interrupted,
		"damage": dmg,
		"poise_broken": poise_broken,
		"boss_hp": int(b["hp"]),
		"phase": String(b["phase"]),
		"matter_cast_ok": bool(cast_exec.get("ok", false)),
	})

	return {
		"ok": true,
		"boss_id": boss_id,
		"player_slot": player_slot,
		"spell_name": String(recipe.get("display_name", norm_sub)),
		"substance": norm_sub,
		"form": form,
		"element_bps": elem_bps,
		"weakness_hit": is_weakness,
		"resisted": is_resisted,
		"interrupted_telegraph": interrupted,
		"damage": dmg,
		"boss_hp": int(b["hp"]),
		"poise_broken": poise_broken,
		"aggro_swapped": swapped,
		"aggro_target_slot": int(b["aggro_target_slot"]),
		"phase": String(b["phase"]),
		"phase_changed": bool(phase_res["changed"]),
		"defeated": bool(b["defeated"]),
		"matter_cast_ok": bool(cast_exec.get("ok", false)),
	}


# ===================================================================== 5. boss_claim_relic (Anti-Ninja / Anti-Dupe + ItemLedger Provenance)

func claim_relic(
	player_slot: int,
	boss_id: int,
	ledger: ItemLedger = null,
	chronicle: Object = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not bosses.has(boss_id):
		return {"ok": false, "error": "unknown_boss_id"}

	var b: Dictionary = bosses[boss_id]
	if not bool(b["defeated"]):
		return {"ok": false, "error": "boss_not_defeated"}
	if bool(b["relic_claimed"]):
		return {
			"ok": false,
			"error": "relic_already_claimed",
			"claimed_by_slot": int(b["relic_claimed_by_slot"]),
			"relic_item_id": int(b["relic_item_id"]),
		}

	var eligible: Array = b["eligible_claim_slots"]
	if not (player_slot in eligible):
		return {"ok": false, "error": "not_raid_participant"}

	var sl: Dictionary = slots[player_slot]
	var slayer_slot := int(b["slayer_slot"])
	var slayer_name := String((slots[slayer_slot] as Dictionary)["name"]) if slots.has(slayer_slot) else String(sl["name"])
	var assist_slots: Array[int] = []
	for es_v in eligible:
		var esi := int(es_v)
		if esi != player_slot:
			assist_slots.append(esi)
	assist_slots.sort()

	var relic_name := String(b["relic_blueprint_name"])
	var boss_name := String(b["name"])
	var boss_epitaph := String(b["epitaph"])
	var place_name := String(b["anchor_settlement_name"])
	var origin_era := String(b["historical_era"])
	var maker_name := String(b["relic_maker_name"])
	var affix_id := String(b["affix_id"])
	var affix_name := String(b["affix_name"])
	var affix_elem := String(b["affix_element"])
	var affix_bps := int(b["affix_bonus_bps"])

	# Mint unique promoted $i64 Historical Relic into canonical ItemLedger!
	var relic_item_id := 0
	var ledger_minted := false
	if ledger != null and ledger.is_slot_active(player_slot):
		var ldst: Dictionary = ledger.slot_state(player_slot)
		var person_id := int(ldst.get("person_id", int(sl["person_id"])))
		var hero_name := String(ldst.get("name", String(sl["name"])))
		relic_item_id = ledger._alloc_item_id(player_slot)
		var loot_row := {
			"loot_id": "boss_relic_" + String(b["archetype"]),
			"doc": "%s — Forged by %s during %s; reclaimed upon slaying %s (%s)." % [
				relic_name, maker_name, origin_era, boss_name, boss_epitaph
			],
			"tags": ["historical_relic", "boss_trophy", String(b["archetype"]), affix_elem, affix_id],
			"uses": ["equip", "reliquary_display", "chronicle_artifact"],
			"value": float(maxi(100, int(b["spoils_coin_cp"]))),
		}
		var item := ItemModel.create_loot_unique(relic_item_id, "boss_relic_" + String(b["archetype"]), loot_row, {
			"world_seed": world_seed,
			"maker_id": int(b["anchor_settlement_id"]),
			"maker_name": maker_name,
			"origin_settlement": place_name,
			"origin_biome": String(b["anchor_biome"]),
			"display_name": relic_name,
			"weight_kg": 2.4,
			"volume_l": 1.6,
			"year": chronicle_year,
			"tick": maxi(current_tick, ledger.current_tick),
			"owner_of_record": person_id,
			"holder_id": person_id,
			"looter_name": hero_name,
			"found_place": place_name,
		})
		item.custom_name = relic_name
		item.display_name = relic_name
		item.quirks.append(affix_id)
		item.craft_profile["relic_provenance"] = {
			"boss_id": boss_id,
			"boss_archetype": String(b["archetype"]),
			"slain_boss_name": boss_name,
			"slain_boss_epitaph": boss_epitaph,
			"original_maker": maker_name,
			"original_era": origin_era,
			"origin_settlement": place_name,
			"origin_year": int(b["relic_origin_year"]),
			"slaying_hero_slot": slayer_slot,
			"slaying_hero_name": slayer_name,
			"claimed_by_slot": player_slot,
			"claimed_by_name": hero_name,
			"coop_assist_slots": assist_slots.duplicate(),
			"chronicle_year": chronicle_year,
			"chronicle_tick": current_tick,
			"affix_id": affix_id,
			"affix_name": affix_name,
			"affix_element": affix_elem,
			"affix_bonus_bps": affix_bps,
		}
		item.record_slay(ledger.data, boss_name, maxi(current_tick, ledger.current_tick), chronicle_year, person_id, hero_name, place_name)
		item.promote("chronicle_boss_relic:" + String(b["archetype"]), maxi(current_tick, ledger.current_tick), chronicle_year, person_id, hero_name, place_name)
		# Keep custom relic display_name crisp after record_slay
		item.display_name = relic_name
		(ldst["items"] as Dictionary)[relic_item_id] = item
		ledger._track_promotion(ldst, relic_item_id)
		ledger._recompute_encumbrance(ldst)
		ledger_minted = true
	else:
		relic_item_id = _alloc_relic_fallback_id(player_slot, boss_id)

	# Distribute fair co-op spoil shares across ALL eligible raid participants (once per boss clear!)
	var shares_paid: Dictionary = {}
	if not bool(b["spoils_distributed"]):
		# cloud DB: a lord slain in the flesh has his own hoard (SiteLoot) and the town's bounty; the engine's 240 to 340 more
		# came unsaid on top of both
		var share_coin := maxi(60, int(b["spoils_coin_cp"]) / maxi(1, eligible.size())) if String(b.get("live_key", "")) == "" else 0
		for es_v in eligible:
			var esi := int(es_v)
			if slots.has(esi):
				var psl: Dictionary = slots[esi]
				psl["coin_cp"] = int(psl["coin_cp"]) + share_coin
				psl["trophy_shards"] = int(psl["trophy_shards"]) + 1
				shares_paid[str(esi)] = share_coin
				if ledger != null and ledger.is_slot_active(esi):
					var lds: Dictionary = ledger.slot_state(esi)
					lds["coin"] = int(lds["coin"]) + share_coin
		b["spoils_distributed"] = true

	b["relic_claimed"] = true
	b["relic_claimed_by_slot"] = player_slot
	b["relic_item_id"] = relic_item_id
	(sl["relics_claimed"] as Array).append(relic_item_id)
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 1

	var relic_rec := {
		"relic_item_id": relic_item_id,
		"boss_id": boss_id,
		"relic_name": relic_name,
		"relic_kind": String(b["relic_kind"]),
		"original_maker": maker_name,
		"original_era": origin_era,
		"origin_settlement": place_name,
		"origin_year": int(b["relic_origin_year"]),
		"slain_boss_name": boss_name,
		"slain_boss_epitaph": boss_epitaph,
		"slaying_hero_slot": slayer_slot,
		"slaying_hero_name": slayer_name,
		"claimed_by_slot": player_slot,
		"claimed_by_name": String(sl["name"]),
		"coop_assist_slots": assist_slots,
		"chronicle_year": chronicle_year,
		"chronicle_tick": current_tick,
		"affix_id": affix_id,
		"affix_name": affix_name,
		"affix_element": affix_elem,
		"affix_bonus_bps": affix_bps,
		"ledger_minted": ledger_minted,
		"coop_shares_cp": shares_paid,
	}
	minted_relics[relic_item_id] = relic_rec

	# Surface realm-wide NoticeFeed relic triumph across all slots!
	_surface_boss_triumph_notice(
		b,
		player_slot,
		_ScreenWords.w("notice.lord_relic", {"hero": _told_name(player_slot, String(sl["name"])), "relic": relic_name})
	)
	if chronicle != null and chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))

	command_history.append({
		"op": "boss_claim_relic",
		"player_slot": player_slot,
		"boss_id": boss_id,
		"relic_item_id": relic_item_id,
		"tick": current_tick,
	})
	_log_event(boss_id, "relic_claimed", {
		"slot": player_slot,
		"relic_item_id": relic_item_id,
		"relic_name": relic_name,
		"affix_name": affix_name,
		"ledger_minted": ledger_minted,
	})

	return {
		"ok": true,
		"boss_id": boss_id,
		"player_slot": player_slot,
		"relic_item_id": relic_item_id,
		"relic": relic_rec.duplicate(true),
		"ledger_minted": ledger_minted,
		"coop_shares_cp": shares_paid,
	}


# ===================================================================== Deterministic Tick Stepping & Telegraph/Hazard Resolution

## Advances active boss encounters by `ticks` deterministic steps (telegraphs, unparried hits,
## stagger recovery, and optional MatterSim arena hazards).
func step_ticks(ticks: int, arena: M9SpellComposer.MatterArena = null) -> Dictionary:
	if ticks < 1 or ticks > 1000:
		return {"ok": false, "error": "ticks_out_of_range"}
	var active_arena := arena if arena != null else matter_arena
	var telegraphs_armed := 0
	var unparried_hits := 0

	for _i in ticks:
		current_tick += 1
		for bid: int in _sorted_int_keys(bosses):
			var b: Dictionary = bosses[bid]
			var ph := String(b["phase"])
			if ph == PHASE_IDLE or ph == PHASE_DEFEATED:
				continue

			_refresh_aggro_target(b)
			var tgt_slot := int(b["aggro_target_slot"])
			if tgt_slot < 0:
				continue

			# 1. Stagger countdown & poise reset upon recovery
			if int(b["stagger_ticks_left"]) > 0:
				b["stagger_ticks_left"] = int(b["stagger_ticks_left"]) - 1
				if int(b["stagger_ticks_left"]) == 0:
					b["poise"] = int(b["max_poise"])
					_log_event(bid, "boss_poise_recovered", {"poise": int(b["poise"]), "phase": ph})
				continue

			# 2. Active telegraph countdown -> if ignored, heavy strike connects!
			if bool(b["telegraph_active"]):
				b["telegraph_ticks_left"] = int(b["telegraph_ticks_left"]) - 1
				if int(b["telegraph_ticks_left"]) <= 0:
					_resolve_unparried_telegraph(b)
					unparried_hits += 1
				continue

			# 3. Attack cooldown -> arm deterministic directional telegraph!
			if int(b["attack_cooldown_ticks"]) > 0:
				b["attack_cooldown_ticks"] = int(b["attack_cooldown_ticks"]) - 1
			if int(b["attack_cooldown_ticks"]) <= 0:
				_arm_telegraph(b)
				telegraphs_armed += 1
				if active_arena != null and ph == PHASE_3_DESPERATION_ARENA and (int(b["telegraph_seq"]) % 2 == 0):
					apply_arena_hazard(bid, active_arena, 3)

	return {
		"ok": true,
		"current_tick": current_tick,
		"telegraphs_armed": telegraphs_armed,
		"unparried_hits": unparried_hits,
	}


## Executes the boss's signature Phase-2/3 environmental hazard directly onto live C++ `MatterSim`!
func apply_arena_hazard(
	boss_id: int,
	arena: M9SpellComposer.MatterArena = null,
	phase_num: int = 2
) -> Dictionary:
	if not bosses.has(boss_id):
		return {"ok": false, "error": "unknown_boss_id"}
	var b: Dictionary = bosses[boss_id]
	var active_arena := arena if arena != null else matter_arena
	var mh: Dictionary = b["matter_hazards"]
	var hkind := String(b["hazard_kind"])
	var intensity_mult := 1.0 if phase_num <= 2 else 1.35

	mh["hazards_triggered"] = int(mh["hazards_triggered"]) + 1
	mh["last_hazard_phase"] = PHASE_2_ENRAGED_TELEGRAPH if phase_num <= 2 else PHASE_3_DESPERATION_ARENA

	if active_arena == null or active_arena.sim == null:
		return {"ok": true, "matter_sim_verified": false, "hazard_kind": hkind}

	var sim := active_arena.sim
	var center := Vector3(float(active_arena.arena_size.x) * 0.5, 3.0, float(active_arena.arena_size.z) * 0.5)
	var boss_blame := 220 + (ARCHETYPE_ORDER.find(String(b["archetype"])) + 1)
	sim.call(&"set_op_blame", boss_blame)

	match hkind:
		"cinder_breath_eruption":
			# Ashwing Wyrm Broodmother: scorching cinder breath ignites live wood/thatch/oil + paints ember_motes/fire!
			sim.call(&"add_heat", center, 7.5, 860.0 * intensity_mult)
			var em_id := active_arena.mid("ember_motes")
			if em_id > 0:
				active_arena.paint_sphere_air_only(center + Vector3(0.0, 1.5, 0.0), 3.6, em_id, boss_blame)
			var fire_id := active_arena.mid("fire")
			if fire_id > 0:
				active_arena.paint_sphere_air_only(center + Vector3(0.0, 2.2, 0.0), 2.8, fire_id, boss_blame)
		"grave_frost_nova":
			# Elder Barrow Wight: spectral frost nova chills MatterSim cells well below 0 C + lays rime_ice/frost_mist!
			sim.call(&"add_heat", center, 7.5, -420.0 * intensity_mult)
			var mist_id := active_arena.mid("frost_mist")
			if mist_id > 0:
				active_arena.paint_sphere_air_only(center + Vector3(0.0, 1.5, 0.0), 4.0, mist_id, boss_blame)
			var rime_id := active_arena.mid("rime_ice")
			if rime_id > 0:
				var ci := Vector3i(int(round(center.x)), 2, int(round(center.z)))
				active_arena.paint_box_open(ci + Vector3i(-4, 0, -4), ci + Vector3i(4, 1, 4), "rime_ice", true, boss_blame)
		"cavern_tremor_rot":
			# Ironhide Troll Matriarch: seismic stone slam + subterranean rot spore cloud & chill!
			sim.call(&"add_heat", center, 6.0, -140.0 * intensity_mult)
			var ooze_id := active_arena.mid("rot_ooze")
			if ooze_id > 0:
				sim.call(&"paint", center, 4.0, ooze_id, false, false)
			var fume_id := active_arena.mid("rot_fumes")
			if fume_id > 0:
				active_arena.paint_sphere_air_only(center + Vector3(0.0, 2.0, 0.0), 3.5, fume_id, boss_blame)
			var st_id := active_arena.mid("conjured_stone")
			if st_id > 0:
				var ci := Vector3i(int(round(center.x)), 2, int(round(center.z)))
				active_arena.paint_box_open(ci + Vector3i(-2, 0, -2), ci + Vector3i(2, 3, 2), "conjured_stone", true, boss_blame)

	sim.call(&"set_op_blame", 0)
	var step_info := active_arena.step_ticks(8)
	var hottest_t := int(round(float(step_info.get("peak_temp_c", 18.0)) * 10.0))
	var coldest_t := int(round(float(step_info.get("min_temp_c", 18.0)) * 10.0))
	var fire_c := maxi(active_arena.peak_fire_cells, active_arena.count_material("fire") + active_arena.count_material("ember_motes"))
	var frost_c := active_arena.count_material("rime_ice") + active_arena.count_material("frost_mist") + active_arena.count_material("ice")
	var rot_c := active_arena.count_material("rot_ooze") + active_arena.count_material("rot_fumes")

	mh["hottest_c_tenths"] = maxi(int(mh["hottest_c_tenths"]), hottest_t)
	mh["coldest_c_tenths"] = mini(int(mh["coldest_c_tenths"]), coldest_t)
	mh["fire_cells"] = maxi(int(mh["fire_cells"]), fire_c)
	mh["frost_cells"] = maxi(int(mh["frost_cells"]), frost_c)
	mh["rot_cells"] = maxi(int(mh["rot_cells"]), rot_c)
	mh["matter_sim_verified"] = true

	_log_event(boss_id, "matter_arena_hazard", {
		"hazard_kind": hkind,
		"phase_num": phase_num,
		"hottest_c_tenths": int(mh["hottest_c_tenths"]),
		"coldest_c_tenths": int(mh["coldest_c_tenths"]),
		"fire_cells": int(mh["fire_cells"]),
		"frost_cells": int(mh["frost_cells"]),
		"rot_cells": int(mh["rot_cells"]),
	})
	return {
		"ok": true,
		"matter_sim_verified": true,
		"hazard_kind": hkind,
		"hottest_c_tenths": int(mh["hottest_c_tenths"]),
		"coldest_c_tenths": int(mh["coldest_c_tenths"]),
		"fire_cells": int(mh["fire_cells"]),
		"frost_cells": int(mh["frost_cells"]),
		"rot_cells": int(mh["rot_cells"]),
	}


# ===================================================================== Internal Tactical Combat Helpers

func _validate_active_combat_slot(player_slot: int, boss_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not bosses.has(boss_id):
		return {"ok": false, "error": "unknown_boss_id"}
	var sl: Dictionary = slots[player_slot]
	if not bool(sl["alive"]) or int(sl["hp"]) <= 0:
		return {"ok": false, "error": "slot_dead"}
	var b: Dictionary = bosses[boss_id]
	if bool(b["defeated"]):
		return {"ok": false, "error": "boss_already_defeated"}
	if String(b["phase"]) == PHASE_IDLE:
		return {"ok": false, "error": "boss_not_challenged"}
	var es_map: Dictionary = b["engaged_slots"]
	if not es_map.has(str(player_slot)):
		return {"ok": false, "error": "slot_not_engaged"}
	var es: Dictionary = es_map[str(player_slot)]
	if not bool(es["alive"]) or int(es["hp"]) <= 0:
		return {"ok": false, "error": "slot_dead"}
	return {"ok": true}


func _apply_boss_poise_damage(b: Dictionary, amount: int) -> bool:
	if amount <= 0 or int(b["stagger_ticks_left"]) > 0:
		return false
	var next_p := maxi(0, int(b["poise"]) - amount)
	b["poise"] = next_p
	if next_p == 0:
		b["stagger_ticks_left"] = 3
		b["staggers_suffered"] = int(b["staggers_suffered"]) + 1
		return true
	return false


func _refresh_aggro_target(b: Dictionary) -> bool:
	var es_map: Dictionary = b["engaged_slots"]
	var best_slot := -1
	var best_threat := -1
	for sk: String in _sorted_str_keys(es_map):
		var es: Dictionary = es_map[sk]
		if not bool(es["alive"]) or int(es["hp"]) <= 0:
			continue
		var s_id := int(es["slot"])
		var th := int(es["threat"])
		if th > best_threat or (th == best_threat and (best_slot < 0 or s_id < best_slot)):
			best_threat = th
			best_slot = s_id
	var prev := int(b["aggro_target_slot"])
	b["aggro_target_slot"] = best_slot
	if prev >= 0 and best_slot >= 0 and prev != best_slot:
		b["aggro_swaps"] = int(b["aggro_swaps"]) + 1
		_log_event(int(b["boss_id"]), "aggro_swap", {
			"from_slot": prev,
			"to_slot": best_slot,
			"new_threat": best_threat,
		})
		return true
	return false


func _arm_telegraph(b: Dictionary) -> void:
	var arch := String(b["archetype"])
	var spec: Dictionary = ARCHETYPE_SPECS[arch]
	var cycle: Array = spec["telegraph_cycle"]
	var t_names: Dictionary = spec["telegraph_names"]
	var seq := int(b["telegraph_seq"])
	b["telegraph_seq"] = seq + 1

	var dir_idx := posmod(seq, cycle.size())
	var t_dir := String(cycle[dir_idx])
	var ph := String(b["phase"])
	var dmg := int(b["telegraph_dmg"])
	if ph == PHASE_2_ENRAGED_TELEGRAPH:
		dmg = (dmg * 11500) / BPS_BASE
	elif ph == PHASE_3_DESPERATION_ARENA:
		dmg = (dmg * 13500) / BPS_BASE
	var night_mult_bps := effective_nocturnal_combat_mult_bps()
	if night_mult_bps != BPS_BASE:
		dmg = maxi(1, (dmg * night_mult_bps) / BPS_BASE)

	b["telegraph_active"] = true
	b["telegraph_dir"] = t_dir
	b["telegraph_name"] = String(t_names.get(t_dir, "Heavy Strike"))
	b["telegraph_ticks_left"] = 3 if ph != PHASE_3_DESPERATION_ARENA else 2
	b["telegraph_target_slot"] = int(b["aggro_target_slot"])
	b["telegraph_damage"] = dmg
	b["attack_cooldown_ticks"] = 2

	_log_event(int(b["boss_id"]), "boss_telegraph_armed", {
		"telegraph_dir": t_dir,
		"telegraph_name": String(b["telegraph_name"]),
		"target_slot": int(b["telegraph_target_slot"]),
		"telegraph_damage": dmg,
		"ticks_left": int(b["telegraph_ticks_left"]),
		"phase": ph,
	})


func _resolve_unparried_telegraph(b: Dictionary) -> void:
	var tgt := int(b["telegraph_target_slot"])
	var t_dir := String(b["telegraph_dir"])
	var t_name := String(b["telegraph_name"])
	var dmg := int(b["telegraph_damage"])
	b["telegraph_active"] = false
	b["telegraph_ticks_left"] = 0

	var es_map: Dictionary = b["engaged_slots"]
	if tgt < 0 or not es_map.has(str(tgt)) or not slots.has(tgt):
		return
	var sl: Dictionary = slots[tgt]
	var es: Dictionary = es_map[str(tgt)]
	if not bool(es["alive"]):
		return

	var new_hp := maxi(0, int(sl["hp"]) - dmg)
	sl["hp"] = new_hp
	sl["alive"] = new_hp > 0
	es["hp"] = new_hp
	es["alive"] = new_hp > 0
	es["hits_taken"] = int(es["hits_taken"]) + 1
	es["damage_taken"] = int(es["damage_taken"]) + dmg
	_refresh_aggro_target(b)

	_log_event(int(b["boss_id"]), "telegraph_hit_unparried", {
		"target_slot": tgt,
		"telegraph_dir": t_dir,
		"telegraph_name": t_name,
		"damage": dmg,
		"slot_hp": new_hp,
		"slot_alive": new_hp > 0,
	})


func _evaluate_phase_and_hazards(
	b: Dictionary,
	acting_slot: int,
	chronicle: Object,
	arena: M9SpellComposer.MatterArena
) -> Dictionary:
	var hp := int(b["hp"])
	var mhp := maxi(1, int(b["max_hp"]))
	var cur_phase := String(b["phase"])
	var next_phase := cur_phase

	if hp <= 0:
		next_phase = PHASE_DEFEATED
	else:
		var hp_bps := (hp * BPS_BASE) / mhp
		if hp_bps <= PHASE_3_THRESHOLD_BPS:
			next_phase = PHASE_3_DESPERATION_ARENA
		elif hp_bps <= PHASE_2_THRESHOLD_BPS:
			next_phase = PHASE_2_ENRAGED_TELEGRAPH
		else:
			next_phase = PHASE_1_STALK

	if next_phase == cur_phase:
		return {"changed": false, "phase": cur_phase}

	var bid := int(b["boss_id"])
	var ph_hist: Array = b["phase_history"]

	# Walk cleanly through intermediate phases if a huge blow skipped straight over P2 into P3/DEFEATED!
	var order := [PHASE_1_STALK, PHASE_2_ENRAGED_TELEGRAPH, PHASE_3_DESPERATION_ARENA, PHASE_DEFEATED]
	var i0 := order.find(cur_phase)
	var i1 := order.find(next_phase)
	for pi in range(maxi(0, i0 + 1), i1 + 1):
		var step_ph: String = order[pi]
		b["phase"] = step_ph
		ph_hist.append(step_ph)
		_log_event(bid, "phase_transition", {
			"from_phase": cur_phase,
			"to_phase": step_ph,
			"boss_hp": hp,
			"acting_slot": acting_slot,
		})
		cur_phase = step_ph

		if step_ph == PHASE_2_ENRAGED_TELEGRAPH:
			apply_arena_hazard(bid, arena, 2)
			if not bool(b["telegraph_active"]) and int(b["stagger_ticks_left"]) == 0:
				_arm_telegraph(b)
		elif step_ph == PHASE_3_DESPERATION_ARENA:
			apply_arena_hazard(bid, arena, 3)
			if not bool(b["telegraph_active"]) and int(b["stagger_ticks_left"]) == 0:
				_arm_telegraph(b)
			_surface_phase3_warning(b)
		elif step_ph == PHASE_DEFEATED:
			_finalize_boss_defeat(b, acting_slot, chronicle)

	return {"changed": true, "phase": String(b["phase"])}


func _finalize_boss_defeat(b: Dictionary, slayer_slot: int, chronicle: Object) -> void:
	var bid := int(b["boss_id"])
	b["defeated"] = true
	b["defeated_tick"] = current_tick
	b["slayer_slot"] = slayer_slot
	b["telegraph_active"] = false
	b["telegraph_ticks_left"] = 0

	var eligible: Array[int] = []
	var best_slot := slayer_slot
	var best_score := -1
	var es_map: Dictionary = b["engaged_slots"]
	for sk: String in _sorted_str_keys(es_map):
		var es: Dictionary = es_map[sk]
		if bool(es["participated"]) and (int(es["damage_dealt"]) > 0 or int(es["parries_landed"]) > 0 or int(es["counters_landed"]) > 0):
			var sid := int(es["slot"])
			eligible.append(sid)
			var score := int(es["damage_dealt"]) + int(es["parries_landed"]) * 120 + int(es["counters_landed"]) * 100 + int(es["taunts_used"]) * 60
			if score > best_score or (score == best_score and sid < best_slot):
				best_score = score
				best_slot = sid
			if slots.has(sid):
				var psl: Dictionary = slots[sid]
				psl["bosses_slain"] = int(psl["bosses_slain"]) + 1
	eligible.sort()
	b["eligible_claim_slots"] = eligible
	b["primary_relic_claimant_slot"] = best_slot

	# Record deed & forward to live C++ Chronicle if bound!
	var sl: Dictionary = slots.get(slayer_slot, {"person_id": 0, "name": "Hero"})
	var did := _alloc_deed_id(slayer_slot, bid)
	var ch_submitted := false
	if chronicle != null and chronicle.has_method(&"submit_deed"):
		var ch_deed := {
			"slot": slayer_slot if (slayer_slot >= 0 and slayer_slot < SaveGame.SHARED_SECTION) else SaveGame.SHARED_SECTION,
			"bubble_seq": next_deed_seq,
			"agent": int(sl.get("person_id", 0)),
			"place": int(b["anchor_settlement_id"]),
			"action": "DEED_KILL_BANDIT_CAPTAIN",
			"target": bid,
			"magnitude": 5.0,
			"trace": 2,
			"attribution": 255,
		}
		ch_submitted = bool(chronicle.call(&"submit_deed", ch_deed))

	deed_log.append({
		"deed_id": did,
		"kind": "KillBoss",
		"boss_id": bid,
		"boss_name": String(b["name"]),
		"slayer_slot": slayer_slot,
		"eligible_slots": eligible.duplicate(),
		"place": int(b["anchor_settlement_id"]),
		"tick": current_tick,
		"chronicle_submitted": ch_submitted,
	})

	_surface_boss_triumph_notice(
		b,
		slayer_slot,
		_ScreenWords.w("notice.lord_down", {"hero": _told_name(slayer_slot, String(sl.get("name", ""))), "lord": String(b["name"]), "place": String(b["anchor_settlement_name"])})
	)
	_log_event(bid, "boss_defeated", {
		"slayer_slot": slayer_slot,
		"eligible_claim_slots": eligible.duplicate(),
		"primary_relic_claimant_slot": best_slot,
		"chronicle_deed_submitted": ch_submitted,
	})


func _make_notice_ctx(settlement_id: int, importance: float, text: String, player_caused: bool) -> Dictionary:
	var eid := (15 << 56) | next_notice_seq
	next_notice_seq += 1
	return {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"is_actor": true,
		"toast_when_override": true,
		"witnessed": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 5) * 1000,
		"importance": importance,
		"player_caused": player_caused,
		"text": text,
	}


func _surface_phase3_warning(b: Dictionary) -> void:
	if notice_feed == null:
		return
	var sid := int(b["anchor_settlement_id"])
	var msg := "%s unleashes %s in desperation at %s!" % [
		String(b["name"]), String(b["hazard_label"]), String(b["anchor_settlement_name"])
	]
	for sl: int in notice_feed.slot_ids():
		notice_feed.push_event(sl, "ThreatEscalated", _make_notice_ctx(sid, 0.90, msg, false))


## The slots are joined under a handle ("Traveller 0"), which is data; what is told of a player has his hero's name.
static func _told_name(slot: int, raw: String) -> String:
	return _PlayerWords.name_for(slot, "" if raw == "Traveller %d" % slot else raw)


func _surface_boss_triumph_notice(b: Dictionary, _actor_slot: int, text: String) -> void:
	if notice_feed == null:
		return
	var sid := int(b["anchor_settlement_id"])
	for sl: int in notice_feed.slot_ids():
		# Immediate on-screen triumph toast + journal entry via canonical `deed.Defeat` (`urgency: "now"`)
		# A boss killed live has had his end told by the fight itself (DbBossLive): the journal has it, and no second box comes up.
		if not told_by_the_place:
			var now := _make_notice_ctx(sid, 0.98, text, true)
			now["told"] = String(b.get("live_key", "")) != ""
			notice_feed.push_deed(sl, "Defeat", now)
		# Settlement arrival news + Chronicle record via `event.FellInBattle` (`next_visit`) & `event.SiteCleared`
		notice_feed.push_event(sl, "FellInBattle", _make_notice_ctx(sid, 0.95, text, true))
		notice_feed.push_event(sl, "SiteCleared", _make_notice_ctx(sid, 0.95, text, true))


# ===================================================================== Deterministic Hash & Lossless $i64 Persistence

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var boss_out := {}
	for bid: int in _sorted_int_keys(bosses):
		boss_out[str(bid)] = (bosses[bid] as Dictionary).duplicate(true)

	var slot_out := {}
	for sl: int in _sorted_int_keys(slots):
		slot_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var relic_out := {}
	for rid: int in _sorted_int_keys(minted_relics):
		relic_out[str(rid)] = (minted_relics[rid] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"chronicle_year": chronicle_year,
		"chronicle_bound": chronicle_bound,
		"knob_night_bonus_bps": clampi(int(round(knob_night_bonus * float(BPS_BASE))), 0, 30000),
		"knob_named_rate_bps": clampi(int(round(knob_named_rate * float(BPS_BASE))), 0, 30000),
		"systems_monsters_enabled": systems_monsters_enabled,
		"next_boss_seq": next_boss_seq,
		"next_event_seq": next_event_seq,
		"next_deed_seq": next_deed_seq,
		"next_notice_seq": next_notice_seq,
		"chronicle_anchors": chronicle_anchors.duplicate(true),
		"bosses": boss_out,
		"slots": slot_out,
		"minted_relics": relic_out,
		"combat_log": combat_log.duplicate(true),
		"deed_log": deed_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Restores exact `BossEncounterSim` state from `export_state_dict()`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_boss_sim_format"}
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	world_seed = int(d.get("world_seed", 1))
	current_tick = int(d.get("current_tick", 1440))
	chronicle_year = int(d.get("chronicle_year", 100))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	knob_night_bonus = clampf(float(int(d.get("knob_night_bonus_bps", BPS_BASE))) / float(BPS_BASE), 0.0, 3.0)
	knob_named_rate = clampf(float(int(d.get("knob_named_rate_bps", BPS_BASE))) / float(BPS_BASE), 0.0, 3.0)
	systems_monsters_enabled = bool(d.get("systems_monsters_enabled", true))
	next_boss_seq = int(d.get("next_boss_seq", 1))
	next_event_seq = int(d.get("next_event_seq", 1))
	next_deed_seq = int(d.get("next_deed_seq", 1))
	next_notice_seq = int(d.get("next_notice_seq", 1))
	chronicle_anchors = (d.get("chronicle_anchors", {}) as Dictionary).duplicate(true)

	bosses.clear()
	var b_in: Dictionary = d.get("bosses", {})
	for bk: String in b_in.keys():
		var bd: Dictionary = (b_in[bk] as Dictionary).duplicate(true)
		bosses[int(bd["boss_id"])] = bd

	slots.clear()
	var sl_in: Dictionary = d.get("slots", {})
	for sk: String in sl_in.keys():
		var sld: Dictionary = (sl_in[sk] as Dictionary).duplicate(true)
		slots[int(sld["player_slot"])] = sld

	minted_relics.clear()
	var r_in: Dictionary = d.get("minted_relics", {})
	for rk: String in r_in.keys():
		var rd: Dictionary = (r_in[rk] as Dictionary).duplicate(true)
		minted_relics[int(rd["relic_item_id"])] = rd

	combat_log.clear()
	for r in (d.get("combat_log", []) as Array):
		if r is Dictionary:
			combat_log.append((r as Dictionary).duplicate(true))
	deed_log.clear()
	for r in (d.get("deed_log", []) as Array):
		if r is Dictionary:
			deed_log.append((r as Dictionary).duplicate(true))
	command_history.clear()
	for r in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs `BossEncounterSim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3 `.rlmsav`
## binary envelope (`KNOB`, `PSLT`, optional `LDGR`, `LAIR` mixed-scope section 255 + per-slot slices, `END_`, `$i64`, CRC-32).
func pack_format3_envelope(active_slots: Array = [0, 1], ledger: ItemLedger = null) -> Dictionary:
	var slots_clean: Array[int] = []
	for sv: Variant in active_slots:
		var si := int(sv)
		if si >= 0 and not (si in slots_clean):
			slots_clean.append(si)
	slots_clean.sort()
	if slots_clean.is_empty():
		slots_clean.append(0)

	var max_slot := slots_clean[-1]
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-boss-encounters",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "boss_encounter_sim_state",
	}

	var lair_sections: Array = []
	lair_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		lair_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	if ledger != null:
		var ldgr_sections: Array = ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("LAIR", lair_sections, 1, SaveGame.F_OPTIONAL))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `BossEncounterSim` (and optional `ItemLedger`) from a `SaveGame` Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray, restore_ledger: ItemLedger = null) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {"ok": false, "error": String(read_res.get("error", "read_envelope_failed")), "code": String(read_res.get("code", ""))}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("LAIR"):
		return {"ok": false, "error": "missing_LAIR_chunk"}
	var lair_ch: Dictionary = by_tag["LAIR"]
	var decoded: Dictionary = lair_ch.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_LAIR_shared_section_255"}

	var sim := BossEncounterSim.new(1, 1440, 100)
	var imp := sim.import_state_dict(decoded[shared_key], true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}
	var ledger_ok := true
	if restore_ledger != null and by_tag.has("LDGR"):
		var lres := restore_ledger.load_ldgr_chunk(by_tag["LDGR"])
		ledger_ok = bool(lres.get("ok", false))
		if not ledger_ok:
			return {"ok": false, "error": String(lres.get("error", "ldgr_restore_failed"))}
	return {
		"ok": true,
		"sim": sim,
		"ledger_restored": restore_ledger != null and by_tag.has("LDGR") and ledger_ok,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}

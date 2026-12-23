class_name WeaponLoadoutController
extends RefCounted
## What is in the hero's hands, and the weapons waiting on the quick bar, with each archetype's moveset (Phase 6A).
##
## This is a VIEW, not a store: what a player owns, wears and has put on the quick bar lives in the ItemLedger
## (PlayerGear), and PlayerGear.sync_loadout writes it here whenever it changes. A new controller is empty-handed:
## there is no default weapon. Slots 1..SLOT_COUNT are the quick bar's cells (a cell that holds bread or a spell reads
## as empty here); slot 0 is a weapon in hand that is on no cell. An empty slot fights with fists ("unarmed").
##
## Loads real weapon & shield stats directly from `data/combat/weapons.json`,
## `data/combat/shields.json`, and `data/combat/movesets.json` (with deterministic caching and
## clean isolated fallback), holds the quick-swap slots, and exposes rich per-archetype
## combat moveset profiles for all 12 handcrafted weapon archetypes & 3 off-hand shields.
##
## Strictly per-actor / per-slot instanced (MULTIPLAYER_READY: zero player singletons).

signal slot_changed(slot_num: int, slot_state: Dictionary)
signal loadout_updated(slot_num: int, slot_state: Dictionary)

const SLOT_COUNT := 7
const UNARMED := "unarmed"
const UNARMED_ID := "wpn.unarmed.fists"

const ARCHETYPE_DEFAULT_WEAPON_ID := {
	"arming_sword": "wpn.blade.arming",
	"bastard_longsword": "wpn.blade.long",
	"falchion": "wpn.blade.curved",
	"battle_axe": "wpn.heavy.axe",
	"great_dane_axe": "wpn.heavy.great_axe",
	"flanged_mace": "wpn.blunt.mace",
	"lucerne_warhammer": "wpn.polearm.lucerne",
	"ash_spear": "wpn.polearm.spear",
	"halberd": "wpn.polearm.halberd",
	"rondel_dagger": "wpn.short.dagger",
	"recurve_bow": "wpn.ranged.longbow",
	"spell_staff": "wpn.blunt.staff",
}

const SHIELD_KIND_DEFAULT_ID := {
	"buckler": "shd.buckler",
	"kite_shield": "shd.tower",
	"heater_shield": "shd.heater",
}

const NO_PROFILE_DMG := 18.0     # a weapon with neither swing nor thrust in its row (the thrown ones, struck with)
const MATERIAL_TIER_DMG_MULT := {
	"iron": 1.0,
	"steel": 1.10,
	"bronze": 0.94,
	"silvered": 1.05,
	"masterwork_gilt": 1.22,
}

const FALLBACK_WEAPONS := {
	"wpn.blade.arming": {"id": "wpn.blade.arming", "family": "blade", "hands": 1, "reach_m": 0.95, "speed": 1.0, "swing": {"cut": 18, "crush": 2}, "thrust": {"pierce": 16}, "ap": 0.10, "poise": 1.0, "stamina": 1.0, "block_eff": 0.75, "parry": 1.0},
	"wpn.blade.long": {"id": "wpn.blade.long", "family": "blade", "hands": [1, 2], "reach_m": 1.10, "speed": 0.92, "swing": {"cut": 21, "crush": 2}, "thrust": {"pierce": 19}, "ap": 0.15, "poise": 1.15, "stamina": 1.10, "block_eff": 0.75, "parry": 1.10},
	"wpn.blade.curved": {"id": "wpn.blade.curved", "family": "blade", "hands": 1, "reach_m": 0.90, "speed": 1.10, "swing": {"cut": 19}, "thrust": {"pierce": 9}, "ap": 0.0, "poise": 0.90, "stamina": 0.95, "block_eff": 0.70, "parry": 0.90},
	"wpn.heavy.axe": {"id": "wpn.heavy.axe", "family": "heavy", "hands": 1, "reach_m": 0.85, "speed": 1.0, "swing": {"cut": 21, "crush": 3}, "ap": 0.10, "poise": 1.40, "stamina": 1.15, "block_eff": 0.55, "parry": 0.60},
	"wpn.heavy.great_axe": {"id": "wpn.heavy.great_axe", "family": "heavy", "hands": 2, "reach_m": 1.30, "speed": 1.0, "swing": {"cut": 26, "crush": 4}, "ap": 0.15, "poise": 1.80, "stamina": 1.40, "block_eff": 0.70, "parry": 0.50},
	"wpn.blunt.mace": {"id": "wpn.blunt.mace", "family": "blunt", "hands": 1, "reach_m": 0.80, "speed": 1.0, "swing": {"crush": 19}, "ap": 0.35, "poise": 1.50, "stamina": 1.10, "block_eff": 0.55, "parry": 0.60},
	"wpn.blunt.warhammer": {"id": "wpn.blunt.warhammer", "family": "blunt", "hands": 2, "reach_m": 1.25, "speed": 0.90, "swing": {"crush": 24, "pierce": 8}, "ap": 0.45, "poise": 1.75, "stamina": 1.30, "block_eff": 0.65, "parry": 0.55},
	"wpn.polearm.lucerne": {"id": "wpn.polearm.lucerne", "family": "polearm", "hands": 2, "reach_m": 1.90, "speed": 0.90, "swing": {"crush": 24, "pierce": 8}, "thrust": {"pierce": 16}, "ap": 0.45, "poise": 1.75, "stamina": 1.30, "block_eff": 0.65, "parry": 0.55},
	"wpn.polearm.spear": {"id": "wpn.polearm.spear", "family": "polearm", "hands": [1, 2], "reach_m": 2.00, "speed": 1.0, "swing": {"cut": 8}, "thrust": {"pierce": 20}, "ap": 0.20, "poise": 1.00, "stamina": 1.00, "block_eff": 0.65, "parry": 0.80},
	"wpn.polearm.halberd": {"id": "wpn.polearm.halberd", "family": "polearm", "hands": 2, "reach_m": 2.20, "speed": 0.85, "swing": {"cut": 26, "crush": 4}, "thrust": {"pierce": 20}, "ap": 0.30, "poise": 1.70, "stamina": 1.35, "block_eff": 0.70, "parry": 0.70},
	"wpn.short.dagger": {"id": "wpn.short.dagger", "family": "short", "hands": 1, "reach_m": 0.50, "speed": 1.15, "swing": {"cut": 11}, "thrust": {"pierce": 15}, "ap": 0.15, "poise": 0.50, "stamina": 0.75, "block_eff": 0.35, "parry": 0.90},
	"wpn.ranged.longbow": {"id": "wpn.ranged.longbow", "family": "ranged", "hands": 2, "draw_time": 0.85, "hold_time": 1.4, "speed_mps": 58.0, "dmg_mult": 1.45, "range_eff_m": 70.0},
	"wpn.unarmed.fists": {"id": "wpn.unarmed.fists", "family": "unarmed", "hands": 1, "reach_m": 0.6, "speed": 1.0, "swing": {"crush": 8}, "ap": 0.0, "poise": 0.8, "stamina": 0.8, "block_eff": 0.15, "parry": 0.5},
	"wpn.blunt.staff": {"id": "wpn.blunt.staff", "family": "blunt", "hands": 2, "reach_m": 1.60, "speed": 1.15, "swing": {"crush": 12}, "thrust": {"crush": 10}, "ap": 0.15, "poise": 1.10, "stamina": 0.85, "block_eff": 0.75, "parry": 1.20, "tags": ["two_handed", "focus"]},
}

const FALLBACK_SHIELDS := {
	"shd.buckler": {"id": "shd.buckler", "mass_kg": 1.5, "block_eff": 0.93, "stability": 1.2, "cover_deg": 40, "planks": 0, "parry": 1.5, "bash_poise": 1.6},
	"shd.round": {"id": "shd.round", "mass_kg": 4.0, "block_eff": 0.95, "stability": 1.0, "cover_deg": 90, "planks": 6, "parry": 0.9, "bash_poise": 2.5},
	"shd.heater": {"id": "shd.heater", "mass_kg": 5.0, "block_eff": 0.95, "stability": 0.9, "cover_deg": 110, "planks": 7, "parry": 0.8, "bash_poise": 2.3},
	"shd.tower": {"id": "shd.tower", "mass_kg": 9.0, "block_eff": 1.00, "stability": 0.8, "cover_deg": 160, "planks": 10, "parry": 0.6, "bash_poise": 3.0},
}

static var _data_loaded: bool = false
static var _weapons_by_id: Dictionary = {}
static var _weapons_ordered: Array[Dictionary] = []
static var _shields_by_id: Dictionary = {}
static var _shields_ordered: Array[Dictionary] = []
static var _movesets_by_family: Dictionary = {}
static var _data_lock := Mutex.new()      # workers may ask first

var owner_slot_id: int = 0
var active_slot: int = 1
var combo_index: int = 0
## The shield on the arm whatever is in hand: {shield_id, shield_kind, material_tier}, {} for none (PlayerGear.sync_loadout).
var off_hand: Dictionary = {}
var _slots: Dictionary = {}   # 1..4 -> Dictionary


func _init(p_owner_slot_id: int = 0) -> void:
	owner_slot_id = p_owner_slot_id
	_ensure_data_loaded()
	clear_loadout()


# ==============================================================================
# Static Data Loading & Registry Queries
# ==============================================================================

static func _ensure_data_loaded() -> void:
	_data_lock.lock()
	_ensure_data_loaded_locked()
	_data_lock.unlock()


static func _ensure_data_loaded_locked() -> void:
	if _data_loaded:
		return
	_data_loaded = true
	_weapons_by_id.clear()
	_weapons_ordered.clear()
	_shields_by_id.clear()
	_shields_ordered.clear()
	_movesets_by_family.clear()

	var wdata := CombatData.combat("weapons")
	for sec_name: String in ["melee", "ranged", "thrown"]:
		var arr_v: Variant = wdata.get(sec_name, [])
		if not (arr_v is Array):
			continue
		for row_v: Variant in (arr_v as Array):
			if not (row_v is Dictionary):
				continue
			var row := (row_v as Dictionary).duplicate(true)
			var wid := String(row.get("id", ""))
			if wid.is_empty():
				continue
			row["_section"] = sec_name
			if not row.has("family"):
				row["family"] = sec_name
			_weapons_by_id[wid] = row
			_weapons_ordered.append(row)

	if _weapons_by_id.is_empty():
		for wid: String in FALLBACK_WEAPONS:
			var row: Dictionary = (FALLBACK_WEAPONS[wid] as Dictionary).duplicate(true)
			_weapons_by_id[wid] = row
			_weapons_ordered.append(row)

	var sdata := CombatData.combat("shields")
	var sarr_v: Variant = sdata.get("shields", [])
	if sarr_v is Array:
		for row_v: Variant in (sarr_v as Array):
			if not (row_v is Dictionary):
				continue
			var row := (row_v as Dictionary).duplicate(true)
			var sid := String(row.get("id", ""))
			if sid.is_empty():
				continue
			_shields_by_id[sid] = row
			_shields_ordered.append(row)

	if _shields_by_id.is_empty():
		for sid: String in FALLBACK_SHIELDS:
			var row: Dictionary = (FALLBACK_SHIELDS[sid] as Dictionary).duplicate(true)
			_shields_by_id[sid] = row
			_shields_ordered.append(row)

	var mdata := CombatData.combat("movesets")
	var mfams_v: Variant = mdata.get("families", {})
	if mfams_v is Dictionary:
		_movesets_by_family = (mfams_v as Dictionary).duplicate(true)


static func reload_data() -> void:
	_data_loaded = false
	_ensure_data_loaded()


static func get_weapon_entry(weapon_id: String) -> Dictionary:
	_ensure_data_loaded()
	if _weapons_by_id.has(weapon_id):
		return (_weapons_by_id[weapon_id] as Dictionary).duplicate(true)
	if FALLBACK_WEAPONS.has(weapon_id):
		return (FALLBACK_WEAPONS[weapon_id] as Dictionary).duplicate(true)
	return {}


static func get_all_weapon_entries() -> Array[Dictionary]:
	_ensure_data_loaded()
	var out: Array[Dictionary] = []
	for r: Dictionary in _weapons_ordered:
		out.append(r.duplicate(true))
	return out


static func get_shield_entry(shield_id: String) -> Dictionary:
	_ensure_data_loaded()
	if _shields_by_id.has(shield_id):
		return (_shields_by_id[shield_id] as Dictionary).duplicate(true)
	if FALLBACK_SHIELDS.has(shield_id):
		return (FALLBACK_SHIELDS[shield_id] as Dictionary).duplicate(true)
	return {}


static func get_all_shield_entries() -> Array[Dictionary]:
	_ensure_data_loaded()
	var out: Array[Dictionary] = []
	for r: Dictionary in _shields_ordered:
		out.append(r.duplicate(true))
	return out


# ==============================================================================
# 4-Slot Quick-Swap Loadout Management
# ==============================================================================

## Empty hands and an empty quick bar.
func clear_loadout() -> void:
	_slots.clear()
	for n in range(0, SLOT_COUNT + 1):
		_slots[n] = _empty_state(n)
	active_slot = 0
	combo_index = 0
	off_hand = {}


## A rack of four known arms for tests, films and measuring tools: arming sword and heater shield, great Dane axe,
## recurve bow, spell staff. Nothing the player can reach calls this.
func fill_test_arms() -> void:
	clear_loadout()
	_set_slot_internal(1, "arming_sword", "wpn.blade.arming", "steel", "heater_shield", "shd.heater")
	_set_slot_internal(2, "great_dane_axe", "wpn.heavy.great_axe", "steel", "", "")
	_set_slot_internal(3, "recurve_bow", "wpn.ranged.longbow", "steel", "", "")
	_set_slot_internal(4, "spell_staff", "wpn.blunt.staff", "masterwork_gilt", "", "")
	active_slot = 1


## Puts one ledger weapon on cell `n` (0 = in hand, on no cell). `gear` is GearCatalog.weapon_view: {archetype, weapon_id,
## model, material_tier, quality_mult, item_id, title, shield_kind, shield_id}; {} empties the cell.
func set_slot_gear(n: int, gear: Dictionary) -> Dictionary:
	var s := clampi(n, 0, SLOT_COUNT)
	if gear.is_empty():
		_slots[s] = _empty_state(s)
		if s == 0 and not off_hand.is_empty():
			# Bare fist and a shield: he still stands behind it.
			var bare: Dictionary = _slots[0]
			bare["shield_kind"] = String(off_hand["shield_kind"])
			bare["shield_id"] = String(off_hand["shield_id"])
			bare["has_shield"] = true
			bare["moveset"] = get_moveset_profile(UNARMED, UNARMED_ID, true, "", String(off_hand["shield_id"]))
		return _slots[s]
	var st := _set_slot_internal(s, String(gear["archetype"]), String(gear["weapon_id"]), String(gear.get("material_tier", "steel")),
		String(gear.get("shield_kind", "")), String(gear.get("shield_id", "")))
	st["item_id"] = int(gear.get("item_id", 0))
	st["model"] = String(gear.get("model", ""))
	st["title"] = String(gear.get("title", ""))
	var q := float(gear.get("quality_mult", 1.0))
	st["quality_mult"] = q
	(st["moveset"] as Dictionary)["base_damage"] = snappedf(float((st["moveset"] as Dictionary)["base_damage"]) * q, 0.1)
	return st


func _empty_state(n: int) -> Dictionary:
	return {
		"slot": n, "archetype": UNARMED, "weapon_id": UNARMED_ID, "material_tier": "", "shield_kind": "", "shield_id": "",
		"has_shield": false, "moveset": get_moveset_profile(UNARMED, UNARMED_ID), "empty": true, "item_id": 0, "model": "", "title": "",
	}


func is_slot_empty(n: int) -> bool:
	return bool((_slots.get(clampi(n, 0, SLOT_COUNT), {}) as Dictionary).get("empty", true))


## Equips any of the 12 archetypes OR any of the 42 weapons.json IDs into slot `1..4`,
## with an optional material finish tier and off-hand shield kind/ID.
func equip_slot(
	slot_num: int,
	archetype_or_weapon_id: String,
	material_tier: String = "steel",
	shield_kind_or_id: String = ""
) -> Dictionary:
	var s := clampi(slot_num, 1, SLOT_COUNT)
	var token := archetype_or_weapon_id.strip_edges().to_lower()
	var archetype: String
	var weapon_id: String

	if token == "" or token == UNARMED or token == UNARMED_ID:
		_slots[s] = _empty_state(s)
		loadout_updated.emit(s, get_slot(s))
		return get_slot(s)
	if WeaponMeshFactory.is_valid_archetype(token):
		archetype = token
		weapon_id = String(ARCHETYPE_DEFAULT_WEAPON_ID.get(archetype, "wpn.blade.arming"))
	elif _weapons_by_id.has(token):
		weapon_id = token
		archetype = WeaponMeshFactory.map_weapon_id_to_archetype(weapon_id, _weapons_by_id[weapon_id])
	else:
		archetype = WeaponMeshFactory.map_weapon_id_to_archetype(token)
		weapon_id = String(ARCHETYPE_DEFAULT_WEAPON_ID.get(archetype, "wpn.blade.arming"))

	var tier := WeaponMeshFactory.normalize_material_tier(material_tier)
	var hands := int(WeaponMeshFactory.ARCHETYPE_HANDS.get(archetype, 1))
	var sh_kind := ""
	var sh_id := ""
	if hands == 1 and not shield_kind_or_id.strip_edges().is_empty():
		var sh_tok := shield_kind_or_id.strip_edges().to_lower()
		if WeaponMeshFactory.is_valid_shield(sh_tok):
			sh_kind = sh_tok
			sh_id = String(SHIELD_KIND_DEFAULT_ID.get(sh_kind, "shd.heater"))
		elif _shields_by_id.has(sh_tok):
			sh_id = sh_tok
			sh_kind = WeaponMeshFactory.map_shield_id_to_kind(sh_id, _shields_by_id[sh_id])
		else:
			sh_kind = WeaponMeshFactory.map_shield_id_to_kind(sh_tok)
			sh_id = String(SHIELD_KIND_DEFAULT_ID.get(sh_kind, "shd.heater"))

	var state := _set_slot_internal(s, archetype, weapon_id, tier, sh_kind, sh_id)
	if s == active_slot:
		combo_index = 0
	loadout_updated.emit(s, state.duplicate(true))
	return state.duplicate(true)


## Equips or clears an off-hand shield on a one-handed weapon slot. Returns false if slot is 2H.
func equip_shield(slot_num: int, shield_kind_or_id: String) -> bool:
	var s := clampi(slot_num, 1, SLOT_COUNT)
	var cur: Dictionary = _slots.get(s, {})
	if cur.is_empty() or bool(cur.get("empty", false)):
		return false
	var arch := String(cur.get("archetype", UNARMED))
	var hands := int(WeaponMeshFactory.ARCHETYPE_HANDS.get(arch, 1))
	if shield_kind_or_id.strip_edges().is_empty():
		cur["shield_kind"] = ""
		cur["shield_id"] = ""
		cur["moveset"] = get_moveset_profile(arch, String(cur["weapon_id"]), false, String(cur["material_tier"]), "")
		loadout_updated.emit(s, cur.duplicate(true))
		return true
	if hands >= 2:
		return false
	var sh_tok := shield_kind_or_id.strip_edges().to_lower()
	var sh_kind := sh_tok if WeaponMeshFactory.is_valid_shield(sh_tok) else WeaponMeshFactory.map_shield_id_to_kind(sh_tok)
	var sh_id := sh_tok if _shields_by_id.has(sh_tok) else String(SHIELD_KIND_DEFAULT_ID.get(sh_kind, "shd.heater"))
	cur["shield_kind"] = sh_kind
	cur["shield_id"] = sh_id
	cur["moveset"] = get_moveset_profile(arch, String(cur["weapon_id"]), true, String(cur["material_tier"]), sh_id)
	loadout_updated.emit(s, cur.duplicate(true))
	return true


## Switches active quick-swap slot (0 = the weapon in hand that is on no cell), resets combo counter, and emits `slot_changed`.
func select_slot(slot_num: int) -> Dictionary:
	var target := clampi(slot_num, 0, SLOT_COUNT)
	active_slot = target
	combo_index = 0
	var st := get_active_loadout()
	slot_changed.emit(active_slot, st)
	return st


## The next cell that holds a weapon, wrapping round; the active one when there is no other.
func cycle_slot(delta: int = 1) -> Dictionary:
	return select_slot(next_armed_slot(delta))


func next_armed_slot(delta: int = 1) -> int:
	var step := 1 if delta >= 0 else -1
	var n := active_slot
	for _i in SLOT_COUNT:
		n = wrapi(n + step, 1, SLOT_COUNT + 1)
		if not is_slot_empty(n):
			return n
	return active_slot


## Is there a weapon in the hands (not bare fists)?
func is_armed() -> bool:
	return not bool((_slots.get(active_slot, {}) as Dictionary).get("empty", true)) and String((_slots[active_slot] as Dictionary)["archetype"]) != UNARMED


func get_active_slot() -> int:
	return active_slot


func get_slot(slot_num: int) -> Dictionary:
	var s := clampi(slot_num, 0, SLOT_COUNT)
	return (_slots.get(s, {}) as Dictionary).duplicate(true)


func get_active_loadout() -> Dictionary:
	return get_slot(active_slot)


func get_active_moveset() -> Dictionary:
	var st: Dictionary = _slots.get(active_slot, {})
	return (st.get("moveset", {}) as Dictionary).duplicate(true)


## Advances the active weapon's combo chain and returns the current step dictionary.
func advance_combo() -> Dictionary:
	var mv := get_active_moveset()
	var steps: Array = mv.get("combo_steps", [])
	if steps.is_empty():
		return {}
	var step: Dictionary = (steps[combo_index % steps.size()] as Dictionary).duplicate(true)
	step["step_index"] = combo_index % steps.size()
	step["combo_length"] = steps.size()
	combo_index = (combo_index + 1) % steps.size()
	return step


func reset_combo() -> void:
	combo_index = 0


## Convenience mesh builders for Phase 6B viewmodel / 3rd-person rig swapping.
func build_active_weapon_node() -> Node3D:
	var st := get_active_loadout()
	if bool(st.get("empty", true)) or (String(st["archetype"]) == UNARMED and not VoxelGear.has_item(String(st.get("model", "")))):
		return null
	var n := WeaponMeshFactory.build_item(String(st.get("model", "")), String(st["archetype"]), String(st.get("material_tier", "steel")))
	if n != null:
		n.set_meta(&"weapon_id", String(st.get("weapon_id", "")))
	return n


func build_active_shield_node() -> Node3D:
	var st := get_active_loadout()
	var sh_kind := String(st.get("shield_kind", ""))
	if not off_hand.is_empty() and (not sh_kind.is_empty() or bool(st.get("empty", true)) or _slung_stance()):
		return WeaponMeshFactory.build_shield_item(String(off_hand["shield_id"]), String(off_hand["shield_kind"]), String(off_hand["material_tier"]))
	if sh_kind.is_empty():
		st = carried_shield_slot()
		sh_kind = String(st.get("shield_kind", ""))
	if sh_kind.is_empty():
		return null
	return WeaponMeshFactory.build_shield_item(String(st.get("shield_id", "")), sh_kind, String(st.get("material_tier", "steel")))


## With the bow or the staff out, a shield from another slot is not left behind: it is carried, slung on the back
## (VoxelRig.sling, lead's ruling 12-18), and comes back to the arm with that slot's weapon. Only its look: the
## active slot's stats (no shield) do not change. The lowest other slot that has one; {} for none.
func carried_shield_slot() -> Dictionary:
	if not _slung_stance():
		return {}
	for s in range(1, SLOT_COUNT + 1):
		var cur: Dictionary = _slots.get(s, {})
		if s != active_slot and not String(cur.get("shield_kind", "")).is_empty():
			return cur
	return {}


func _slung_stance() -> bool:
	return String(get_active_moveset().get("stance_id", "")) in ["bow_draw", "staff_channel"]


func export_state_dict() -> Dictionary:
	var slots_out := {}
	for s in range(1, SLOT_COUNT + 1):
		var cur: Dictionary = _slots.get(s, {})
		slots_out[str(s)] = {
			"archetype": String(cur.get("archetype", UNARMED)),
			"weapon_id": String(cur.get("weapon_id", UNARMED_ID)),
			"material_tier": String(cur.get("material_tier", "")),
			"shield_kind": String(cur.get("shield_kind", "")),
			"shield_id": String(cur.get("shield_id", "")),
		}
	return {
		"owner_slot_id": owner_slot_id,
		"active_slot": active_slot,
		"combo_index": combo_index,
		"slots": slots_out,
	}


func import_state_dict(d: Dictionary) -> void:
	owner_slot_id = int(d.get("owner_slot_id", owner_slot_id))
	var slots_in: Variant = d.get("slots", {})
	if slots_in is Dictionary:
		for s in range(1, SLOT_COUNT + 1):
			var key := str(s)
			if (slots_in as Dictionary).has(key):
				var entry: Dictionary = (slots_in as Dictionary)[key]
				equip_slot(
					s,
					String(entry.get("weapon_id", entry.get("archetype", ""))),
					String(entry.get("material_tier", "steel")),
					String(entry.get("shield_id", entry.get("shield_kind", "")))
				)
	active_slot = clampi(int(d.get("active_slot", 0)), 0, SLOT_COUNT)
	combo_index = maxi(int(d.get("combo_index", 0)), 0)


func _set_slot_internal(
	slot_num: int,
	archetype: String,
	weapon_id: String,
	material_tier: String,
	shield_kind: String,
	shield_id: String
) -> Dictionary:
	var has_shield := not shield_kind.is_empty()
	var moveset := get_moveset_profile(archetype, weapon_id, has_shield, material_tier, shield_id)
	var st := {
		"slot": slot_num,
		"archetype": archetype,
		"weapon_id": weapon_id,
		"material_tier": material_tier,
		"shield_kind": shield_kind,
		"shield_id": shield_id,
		"has_shield": has_shield,
		"moveset": moveset,
		"empty": false,
		"item_id": 0,
		"model": WeaponMeshFactory.model_of(weapon_id, archetype),
		"title": "",
	}
	_slots[slot_num] = st
	return st


# ==============================================================================
# Per-Archetype Combat Moveset Registry (12 Distinct Weapons + 3 Shields)
# ==============================================================================

## Builds the complete data-driven combat moveset profile for any weapon archetype, blending
## `weapons.json`, `movesets.json`, `shields.json`, and handcrafted per-archetype combo/feel specs.
static func get_moveset_profile(
	archetype: String,
	weapon_id: String = "",
	has_shield: bool = false,
	material_tier: String = "steel",
	shield_id: String = ""
) -> Dictionary:
	_ensure_data_loaded()
	var arch := archetype.strip_edges().to_lower()
	if arch != UNARMED and not WeaponMeshFactory.is_valid_archetype(arch):
		arch = WeaponMeshFactory.map_weapon_id_to_archetype(arch)
	var wid := weapon_id if not weapon_id.is_empty() else String(ARCHETYPE_DEFAULT_WEAPON_ID.get(arch, "wpn.blade.arming"))
	var wrow := get_weapon_entry(wid)
	var tier := WeaponMeshFactory.normalize_material_tier(material_tier)
	var tier_mult := float(MATERIAL_TIER_DMG_MULT.get(tier, 1.0))

	var spec := _archetype_spec(arch)
	var fam := String(spec["family"])
	var hands := int(WeaponMeshFactory.ARCHETYPE_HANDS.get(arch, 1))
	var speed := maxf(float(wrow.get("speed", 1.0)), 0.35)

	# Resolve real family base timings from data/combat/movesets.json
	var move_fam := "blunt" if fam == "magic" else fam
	var fam_block: Dictionary = _movesets_by_family.get(move_fam, {})
	var dirs: Dictionary = fam_block.get("directions", {})
	var primary_dir := String(spec.get("primary_dir", "right"))
	var drow: Dictionary = dirs.get(primary_dir, dirs.get("right", {}))

	var windup_sec: float
	var active_sec: float
	var recovery_sec: float
	var stamina_cost: float
	var reach_m: float
	var base_damage: float
	var armor_pierce: float
	var poise_damage: float

	if arch == "recurve_bow":
		windup_sec = float(wrow.get("draw_time", 0.85))
		active_sec = 0.08
		recovery_sec = 0.32
		stamina_cost = 14.0
		reach_m = float(wrow.get("range_eff_m", 70.0))
		base_damage = snappedf(22.0 * float(wrow.get("dmg_mult", 1.45)) * tier_mult, 0.1)
		armor_pierce = float(wrow.get("ap", 0.25))
		poise_damage = 1.15
	elif arch == "spell_staff":
		windup_sec = 0.26
		active_sec = 0.14
		recovery_sec = 0.30
		stamina_cost = 10.0
		reach_m = float(wrow.get("reach_m", 1.60))
		base_damage = snappedf(22.0 * tier_mult, 0.1)
		armor_pierce = 0.28
		poise_damage = 1.25
	else:
		windup_sec = snappedf(float(drow.get("windup", spec["fallback_windup"])) / speed, 0.001)
		active_sec = snappedf(float(drow.get("active", spec["fallback_active"])) / speed, 0.001)
		recovery_sec = snappedf(float(drow.get("recover", spec["fallback_recover"])) / speed, 0.001)
		stamina_cost = snappedf(float(drow.get("stamina", 10.0)) * float(wrow.get("stamina", 1.0)), 0.1)
		reach_m = float(wrow.get("reach_m", spec["fallback_reach"]))
		base_damage = snappedf(_primary_weapon_damage(wrow, String(spec["dmg_mode"])) * tier_mult, 0.1)
		armor_pierce = float(wrow.get("ap", spec["fallback_ap"]))
		poise_damage = snappedf(float(wrow.get("poise", 1.0)) * float(drow.get("poise", 1.0)), 0.01)

	# Stance matching Phase 5 RigAnimator stances:
	# blade_1h, blade_2h, heavy_2h, polearm, dagger, bow_draw, staff_channel, shield_guard
	var stance_id := String(spec["stance_id"])
	if has_shield and hands == 1:
		stance_id = "shield_guard"

	var trail_col: Color = spec["trail_color"]
	if tier == "masterwork_gilt" and arch != "spell_staff":
		trail_col = Color(1.0, 0.78, 0.32, 0.88)
	elif tier == "silvered" and arch != "spell_staff":
		trail_col = Color(0.86, 0.94, 1.0, 0.90)

	var shield_profile := {}
	if has_shield and hands == 1:
		var eff_sid := shield_id if not shield_id.is_empty() else "shd.heater"
		var srow := get_shield_entry(eff_sid)
		shield_profile = {
			"shield_id": eff_sid,
			"shield_kind": WeaponMeshFactory.map_shield_id_to_kind(eff_sid, srow),
			"block_eff": float(srow.get("block_eff", 0.95)),
			"stability": float(srow.get("stability", 0.90)),
			"cover_deg": int(srow.get("cover_deg", 110)),
			"parry_mult": float(srow.get("parry", 0.85)),
			"bash_poise": float(srow.get("bash_poise", 2.3)),
		}

	var combo_steps: Array[Dictionary] = []
	for raw_step: Dictionary in (spec["combo_steps"] as Array):
		var stp := raw_step.duplicate(true)
		stp["kind"] = _step_kind(wrow, stp)
		stp["windup_sec"] = snappedf(windup_sec * float(stp.get("windup_mult", 1.0)), 0.001)
		stp["active_sec"] = snappedf(active_sec * float(stp.get("active_mult", 1.0)), 0.001)
		stp["recovery_sec"] = snappedf(recovery_sec * float(stp.get("recovery_mult", 1.0)), 0.001)
		stp["stamina_cost"] = snappedf(stamina_cost * float(stp.get("stamina_mult", 1.0)), 0.1)
		combo_steps.append(stp)

	return {
		"archetype": arch,
		"weapon_id": wid,
		"family": fam,
		"hands": hands,
		"material_tier": tier if arch != UNARMED else "",
		"stance_id": stance_id,
		"combo_steps": combo_steps,
		"reach_m": reach_m,
		"windup_sec": windup_sec,
		"active_sec": active_sec,
		"recovery_sec": recovery_sec,
		"stamina_cost": stamina_cost,
		"base_damage": base_damage,
		"armor_pierce": armor_pierce,
		"poise_damage": poise_damage,
		"hit_stop_ms": int(spec["hit_stop_ms"]),
		"trail_color": trail_col,
		"audio_family": String(spec["audio_family"]),
		"swing_sfx": String(spec["swing_sfx"]),
		"guard_break": bool(spec["guard_break"]),
		"block_eff": float(shield_profile.get("block_eff", wrow.get("block_eff", 0.55))),
		"parry_mult": float(shield_profile.get("parry_mult", wrow.get("parry", 0.85))),
		"projectile_speed_mps": float(wrow.get("speed_mps", 58.0)) if arch == "recurve_bow" else (34.0 if arch == "spell_staff" else 0.0),
		"shield_profile": shield_profile,
	}


## What a melee step does to flesh, by the weapon in hand and not only its family: a pick's swing pierces, a plain staff's
## thrust bruises.
static func _step_kind(wrow: Dictionary, step: Dictionary) -> String:
	var k := String(step.get("kind", "cut"))
	if not k in ["cut", "pierce", "crush"]:
		return k
	var prof: Dictionary = wrow.get("thrust" if String(step.get("direction", "")) == "thrust" else "swing", {})
	if prof.is_empty() or (prof.has(k) and k != "crush"):
		return k                       # a hook or a beak the family has beside its edge keeps its own way of biting
	var best := k
	var most := 0.0
	for t: String in prof:
		if float(prof[t]) > most:
			most = float(prof[t])
			best = t
	return best


## How much more a thrust is worth than the edge the weapon's one damage number is taken from: a rapier's point is twice its
## edge. Never less than 1 (a sword's thrust keeps the sword's number), and 1 for what is listed by its point already.
static func point_mult(weapon_id: String) -> float:
	var wrow := get_weapon_entry(weapon_id)
	if not (wrow.has("thrust") and wrow.has("swing")):
		return 1.0
	if String(_archetype_spec(WeaponMeshFactory.map_weapon_id_to_archetype(weapon_id, wrow)).get("dmg_mode", "swing")) != "swing":
		return 1.0
	return maxf(1.0, _primary_weapon_damage(wrow, "thrust") / _primary_weapon_damage(wrow, "swing"))


static func _primary_weapon_damage(wrow: Dictionary, mode: String) -> float:
	var prof: Dictionary = wrow.get(mode, {})
	if prof.is_empty() and wrow.has("dmg"):                # a thing to throw (they all counted as the same 18)
		return clampf(Throwing.dealt(wrow), 6.0, Throwing.STRUCK)
	if prof.is_empty():
		prof = wrow.get("swing", wrow.get("thrust", {"cut": NO_PROFILE_DMG}))
	var total := 0.0
	for k: String in prof:
		total += float(prof[k])
	return maxf(total, 6.0)


static func _archetype_spec(arch: String) -> Dictionary:
	match arch:
		"arming_sword":
			return {
				"family": "blade",
				"stance_id": "blade_1h",
				"primary_dir": "right",
				"dmg_mode": "swing",
				"fallback_windup": 0.20, "fallback_active": 0.14, "fallback_recover": 0.24,
				"fallback_reach": 0.95, "fallback_ap": 0.10,
				"hit_stop_ms": 58,
				"trail_color": Color(0.84, 0.90, 0.98, 0.84),
				"audio_family": "blade",
				"swing_sfx": "wpn_swing_blade",
				"guard_break": false,
				"combo_steps": [
					{"name": "Right Slash", "direction": "right", "kind": "cut", "dmg_mult": 1.0, "stamina_mult": 1.0, "reach_mult": 1.0, "poise_mult": 1.0},
					{"name": "Left Backhand", "direction": "left", "kind": "cut", "dmg_mult": 1.05, "stamina_mult": 1.0, "reach_mult": 1.0, "poise_mult": 1.05},
					{"name": "Lunging Thrust", "direction": "thrust", "kind": "pierce", "dmg_mult": 1.22, "stamina_mult": 1.15, "reach_mult": 1.14, "poise_mult": 1.15},
				],
			}
		"bastard_longsword":
			return {
				"family": "blade",
				"stance_id": "blade_2h",
				"primary_dir": "right",
				"dmg_mode": "swing",
				"fallback_windup": 0.22, "fallback_active": 0.15, "fallback_recover": 0.26,
				"fallback_reach": 1.10, "fallback_ap": 0.15,
				"hit_stop_ms": 68,
				"trail_color": Color(0.88, 0.93, 1.0, 0.86),
				"audio_family": "blade",
				"swing_sfx": "wpn_swing_blade",
				"guard_break": false,
				"combo_steps": [
					{"name": "High Oberhau Cleave", "direction": "overhead", "kind": "cut", "dmg_mult": 1.12, "stamina_mult": 1.08, "reach_mult": 1.02, "poise_mult": 1.15},
					{"name": "Cross Cut", "direction": "left", "kind": "cut", "dmg_mult": 1.06, "stamina_mult": 1.0, "reach_mult": 1.05, "poise_mult": 1.10},
					{"name": "Half-Sword Thrust", "direction": "thrust", "kind": "pierce", "dmg_mult": 1.28, "stamina_mult": 1.18, "reach_mult": 1.12, "poise_mult": 1.25},
				],
			}
		"falchion":
			return {
				"family": "blade",
				"stance_id": "blade_1h",
				"primary_dir": "right",
				"dmg_mode": "swing",
				"fallback_windup": 0.18, "fallback_active": 0.13, "fallback_recover": 0.22,
				"fallback_reach": 0.90, "fallback_ap": 0.05,
				"hit_stop_ms": 60,
				"trail_color": Color(0.96, 0.84, 0.64, 0.86),
				"audio_family": "blade",
				"swing_sfx": "wpn_swing_blade",
				"guard_break": false,
				"combo_steps": [
					{"name": "Sweeping Hack", "direction": "right", "kind": "cut", "dmg_mult": 1.08, "stamina_mult": 0.95, "reach_mult": 1.0, "poise_mult": 1.0},
					{"name": "Reverse Draw-Cut", "direction": "left", "kind": "cut", "dmg_mult": 1.12, "stamina_mult": 0.95, "reach_mult": 1.02, "poise_mult": 1.0},
					{"name": "Clipping Cleave", "direction": "overhead", "kind": "cut", "dmg_mult": 1.30, "stamina_mult": 1.18, "reach_mult": 1.04, "poise_mult": 1.22},
				],
			}
		"battle_axe":
			return {
				"family": "heavy",
				"stance_id": "blade_1h",
				"primary_dir": "right",
				"dmg_mode": "swing",
				"fallback_windup": 0.28, "fallback_active": 0.16, "fallback_recover": 0.34,
				"fallback_reach": 0.85, "fallback_ap": 0.10,
				"hit_stop_ms": 72,
				"trail_color": Color(0.90, 0.84, 0.78, 0.84),
				"audio_family": "heavy",
				"swing_sfx": "wpn_swing_heavy",
				"guard_break": true,
				"combo_steps": [
					{"name": "Bearded Chop", "direction": "right", "kind": "cut", "dmg_mult": 1.05, "stamina_mult": 1.0, "reach_mult": 1.0, "poise_mult": 1.15},
					{"name": "Back-Spike Hook", "direction": "left", "kind": "pierce", "dmg_mult": 1.10, "stamina_mult": 1.05, "reach_mult": 0.98, "poise_mult": 1.25},
					{"name": "Crushing Overhead", "direction": "overhead", "kind": "cut", "dmg_mult": 1.35, "stamina_mult": 1.28, "reach_mult": 1.02, "poise_mult": 1.50},
				],
			}
		"great_dane_axe":
			return {
				"family": "heavy",
				"stance_id": "heavy_2h",
				"primary_dir": "overhead",
				"dmg_mode": "swing",
				"fallback_windup": 0.36, "fallback_active": 0.16, "fallback_recover": 0.44,
				"fallback_reach": 1.30, "fallback_ap": 0.15,
				"hit_stop_ms": 90,
				"trail_color": Color(0.95, 0.76, 0.56, 0.88),
				"audio_family": "heavy",
				"swing_sfx": "wpn_swing_heavy",
				"guard_break": true,
				"combo_steps": [
					{"name": "Overhead Cleave", "direction": "overhead", "kind": "cut", "dmg_mult": 1.25, "stamina_mult": 1.15, "reach_mult": 1.05, "poise_mult": 1.55},
					{"name": "Wide Sweep", "direction": "right", "kind": "cut", "dmg_mult": 1.18, "stamina_mult": 1.20, "reach_mult": 1.12, "poise_mult": 1.45},
				],
			}
		"flanged_mace":
			return {
				"family": "blunt",
				"stance_id": "blade_1h",
				"primary_dir": "right",
				"dmg_mode": "swing",
				"fallback_windup": 0.28, "fallback_active": 0.16, "fallback_recover": 0.34,
				"fallback_reach": 0.80, "fallback_ap": 0.35,
				"hit_stop_ms": 75,
				"trail_color": Color(0.86, 0.84, 0.78, 0.78),
				"audio_family": "blunt",
				"swing_sfx": "wpn_swing_blunt",
				"guard_break": true,
				"combo_steps": [
					{"name": "Flanged Smash", "direction": "right", "kind": "crush", "dmg_mult": 1.0, "stamina_mult": 1.0, "reach_mult": 1.0, "poise_mult": 1.20},
					{"name": "Forehand Dent", "direction": "left", "kind": "crush", "dmg_mult": 1.08, "stamina_mult": 1.04, "reach_mult": 1.0, "poise_mult": 1.30},
					{"name": "Bell-Ringer Overhead", "direction": "overhead", "kind": "crush", "dmg_mult": 1.30, "stamina_mult": 1.25, "reach_mult": 1.0, "poise_mult": 1.60},
				],
			}
		"lucerne_warhammer":
			return {
				"family": "blunt",
				"stance_id": "heavy_2h",
				"primary_dir": "overhead",
				"dmg_mode": "swing",
				"fallback_windup": 0.32, "fallback_active": 0.14, "fallback_recover": 0.38,
				"fallback_reach": 1.25, "fallback_ap": 0.45,
				"hit_stop_ms": 86,
				"trail_color": Color(0.92, 0.86, 0.74, 0.82),
				"audio_family": "blunt",
				"swing_sfx": "wpn_swing_blunt",
				"guard_break": true,
				"combo_steps": [
					{"name": "Hammer Dent", "direction": "overhead", "kind": "crush", "dmg_mult": 1.18, "stamina_mult": 1.10, "reach_mult": 1.0, "poise_mult": 1.50},
					{"name": "Crow-Beak Pierce", "direction": "right", "kind": "pierce", "dmg_mult": 1.22, "stamina_mult": 1.15, "reach_mult": 1.05, "poise_mult": 1.35},
					{"name": "Top-Prong Thrust", "direction": "thrust", "kind": "pierce", "dmg_mult": 1.15, "stamina_mult": 1.0, "reach_mult": 1.18, "poise_mult": 1.20},
				],
			}
		"ash_spear":
			return {
				"family": "polearm",
				"stance_id": "polearm",
				"primary_dir": "thrust",
				"dmg_mode": "thrust",
				"fallback_windup": 0.20, "fallback_active": 0.12, "fallback_recover": 0.26,
				"fallback_reach": 2.00, "fallback_ap": 0.20,
				"hit_stop_ms": 62,
				"trail_color": Color(0.82, 0.90, 0.96, 0.80),
				"audio_family": "polearm",
				"swing_sfx": "wpn_swing_polearm",
				"guard_break": false,
				"combo_steps": [
					{"name": "Long Lunge", "direction": "thrust", "kind": "pierce", "dmg_mult": 1.05, "stamina_mult": 1.0, "reach_mult": 1.12, "poise_mult": 0.95},
					{"name": "High Thrust", "direction": "thrust", "kind": "pierce", "dmg_mult": 1.15, "stamina_mult": 1.05, "reach_mult": 1.15, "poise_mult": 1.05},
					{"name": "Keep-Away Sweep", "direction": "right", "kind": "cut", "dmg_mult": 0.92, "stamina_mult": 1.15, "reach_mult": 1.0, "poise_mult": 1.30},
				],
			}
		"halberd":
			return {
				"family": "polearm",
				"stance_id": "polearm",
				"primary_dir": "overhead",
				"dmg_mode": "swing",
				"fallback_windup": 0.34, "fallback_active": 0.14, "fallback_recover": 0.40,
				"fallback_reach": 2.20, "fallback_ap": 0.30,
				"hit_stop_ms": 82,
				"trail_color": Color(0.88, 0.92, 0.98, 0.86),
				"audio_family": "polearm",
				"swing_sfx": "wpn_swing_polearm",
				"guard_break": true,
				"combo_steps": [
					{"name": "Halberd Chop", "direction": "overhead", "kind": "cut", "dmg_mult": 1.20, "stamina_mult": 1.15, "reach_mult": 1.02, "poise_mult": 1.45},
					{"name": "Armor-Hook Pull", "direction": "left", "kind": "pierce", "dmg_mult": 1.05, "stamina_mult": 1.10, "reach_mult": 1.0, "poise_mult": 1.40},
					{"name": "Pike Impale", "direction": "thrust", "kind": "pierce", "dmg_mult": 1.25, "stamina_mult": 1.10, "reach_mult": 1.16, "poise_mult": 1.25},
				],
			}
		"rondel_dagger":
			return {
				"family": "short",
				"stance_id": "dagger",
				"primary_dir": "thrust",
				"dmg_mode": "thrust",
				"fallback_windup": 0.12, "fallback_active": 0.08, "fallback_recover": 0.18,
				"fallback_reach": 0.50, "fallback_ap": 0.15,
				"hit_stop_ms": 45,
				"trail_color": Color(0.80, 0.88, 0.96, 0.72),
				"audio_family": "short",
				"swing_sfx": "wpn_swing_short",
				"guard_break": false,
				"combo_steps": [
					{"name": "Twin Quick-Slash", "direction": "right", "kind": "cut", "dmg_mult": 0.90, "stamina_mult": 0.85, "reach_mult": 1.0, "poise_mult": 0.65},
					{"name": "Reverse Cross-Slash", "direction": "left", "kind": "cut", "dmg_mult": 0.95, "stamina_mult": 0.85, "reach_mult": 1.0, "poise_mult": 0.70},
					{"name": "Riposte Stab", "direction": "thrust", "kind": "pierce", "dmg_mult": 1.40, "stamina_mult": 1.05, "reach_mult": 1.10, "poise_mult": 0.85},
				],
			}
		"recurve_bow":
			return {
				"family": "ranged",
				"stance_id": "bow_draw",
				"primary_dir": "thrust",
				"dmg_mode": "thrust",
				"fallback_windup": 0.85, "fallback_active": 0.08, "fallback_recover": 0.32,
				"fallback_reach": 70.0, "fallback_ap": 0.25,
				"hit_stop_ms": 50,
				"trail_color": Color(0.92, 0.88, 0.74, 0.70),
				"audio_family": "ranged",
				"swing_sfx": "wpn_ranged_release",
				"guard_break": false,
				"combo_steps": [
					{"name": "Draw", "direction": "draw", "kind": "ranged_draw", "dmg_mult": 0.60, "stamina_mult": 0.6, "reach_mult": 0.75, "poise_mult": 0.7},
					{"name": "Hold", "direction": "hold", "kind": "ranged_hold", "dmg_mult": 1.0, "stamina_mult": 0.8, "reach_mult": 1.0, "poise_mult": 1.0},
					{"name": "Release", "direction": "release", "kind": "pierce", "dmg_mult": 1.35, "stamina_mult": 1.0, "reach_mult": 1.0, "poise_mult": 1.2},
				],
			}
		"spell_staff":
			return {
				"family": "magic",
				"stance_id": "staff_channel",
				"primary_dir": "thrust",
				"dmg_mode": "swing",
				"fallback_windup": 0.26, "fallback_active": 0.14, "fallback_recover": 0.30,
				"fallback_reach": 1.60, "fallback_ap": 0.28,
				"hit_stop_ms": 52,
				"trail_color": Color(1.0, 0.72, 0.24, 0.90),
				"audio_family": "magic",
				"swing_sfx": "spell_heat_cast",
				"guard_break": false,
				"combo_steps": [
					{"name": "Arcane Bolt", "direction": "thrust", "kind": "arcane_bolt", "element": "arcane", "dmg_mult": 1.0, "stamina_mult": 1.0, "reach_mult": 1.0, "poise_mult": 1.0},
					{"name": "Fire Arc", "direction": "right", "kind": "fire_arc", "element": "fire", "dmg_mult": 1.22, "stamina_mult": 1.25, "reach_mult": 1.15, "poise_mult": 1.15},
					{"name": "Frost Ward", "direction": "left", "kind": "frost_ward", "element": "frost", "dmg_mult": 0.95, "stamina_mult": 1.15, "reach_mult": 1.05, "poise_mult": 1.35},
				],
			}
		UNARMED:
			return {
				"family": "unarmed",
				"stance_id": "fists",
				"primary_dir": "right",
				"dmg_mode": "swing",
				"fallback_windup": 0.12, "fallback_active": 0.08, "fallback_recover": 0.18,
				"fallback_reach": 0.60, "fallback_ap": 0.0,
				"hit_stop_ms": 42,
				"trail_color": Color(0.86, 0.84, 0.80, 0.0),
				"audio_family": "unarmed",
				"swing_sfx": "wpn_swing_unarmed",
				"guard_break": false,
				"combo_steps": [
					{"name": "Jab", "direction": "right", "kind": "crush", "dmg_mult": 1.0, "stamina_mult": 1.0, "reach_mult": 1.0, "poise_mult": 0.8},
					{"name": "Hook", "direction": "left", "kind": "crush", "dmg_mult": 1.1, "stamina_mult": 1.05, "reach_mult": 1.0, "poise_mult": 1.0},
					{"name": "Uppercut", "direction": "overhead", "kind": "crush", "dmg_mult": 1.5, "stamina_mult": 1.3, "reach_mult": 0.95, "poise_mult": 1.8},
				],
			}
		_:
			return _archetype_spec("arming_sword")

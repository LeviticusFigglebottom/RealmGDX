class_name FamilyHeirPetsSim
extends RefCounted
## M11 Courtship, Marriage, Family & Playable Heir Succession, Pets, Tavern Gambling & Performing
## (GAME_PLAN §6 M11, GAPS G-21, G-22 & G-25).
##   - Courtship & Marriage: approval, favorite gifts, courtship stages, vows
##   - Household Family & Atomic Heir Succession: transfers deeds, heirlooms, taxed coin,
##     faction standing fraction & surname cleanly on retirement/permadeath!
##   - Pets: hound, cat, hunting_hawk with deterministic traits, feeding, loyalty, guard/hunt/forage/vermin bonuses
##   - Tavern Gambling: deterministic 2d6 bone-dice / knucklebones wagers with strict anti-cheat fairness
##   - Performing: lute / ballad / storytelling earning coin tips & renown
##
## Strictly multiplayer-ready (MULTIPLAYER_READY.md): zero player singletons!

const SCHEMA_VERSION := 1
const MAX_TABLE_WAGER_CP := 500
const DEFAULT_INHERITANCE_TAX := 0.10
const DEFAULT_FACTION_CARRY := 0.65

const PET_SPECIES := {
	"hound": {
		"name": "Hearth Hound",
		"guard_bonus": 0.22,
		"hunt_bonus": 0.16,
		"forage_bonus": 0.06,
		"vermin_control": 0.05,
		"comfort_bonus": 6,
		"daily_hunger": 22.0,
	},
	"cat": {
		"name": "Barn Tabby Cat",
		"guard_bonus": 0.04,
		"hunt_bonus": 0.05,
		"forage_bonus": 0.04,
		"vermin_control": 0.38,
		"comfort_bonus": 10,
		"daily_hunger": 16.0,
	},
	"hunting_hawk": {
		"name": "Goshawk",
		"guard_bonus": 0.10,
		"hunt_bonus": 0.24,
		"forage_bonus": 0.26,
		"vermin_control": 0.08,
		"comfort_bonus": 4,
		"daily_hunger": 20.0,
	},
}

const PERFORM_ACTS := {
	"lute": {"name": "Lute Recital", "base_tip_cp": 14, "base_renown": 4, "cue": &"ui_notice_chime"},
	"ballad": {"name": "Chronicle Ballad", "base_tip_cp": 18, "base_renown": 7, "cue": &"ui_level_unlock"},
	"storytelling": {"name": "Hearthside Tale", "base_tip_cp": 12, "base_renown": 6, "cue": &"page_turn"},
}

const VENUE_MULTS := {
	"tavern": {"tip": 1.10, "renown": 1.00},
	"square": {"tip": 0.90, "renown": 1.15},
	"feast_hall": {"tip": 1.45, "renown": 1.35},
	"court": {"tip": 1.85, "renown": 1.70},
}

var world_seed: int = 1
var gamble_luck: float = 1.0
var rng_salt_plr: int = 0
var _slots: Dictionary = {}   # valid player_slot (0..254) -> slot state Dictionary


func _init(p_seed: int = 1) -> void:
	world_seed = p_seed


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("player.gamble_luck"):
		gamble_luck = clampf(_finite_float(overrides["player.gamble_luck"], 1.0), 0.0, 2.0)
	if overrides.has("rng.salt.plr"):
		rng_salt_plr = RealmRng.sanitize_salt(overrides["rng.salt.plr"])


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION


static func _finite_float(v: Variant, fallback: float) -> float:
	if (v is bool) or not (v is float or v is int):
		return fallback
	var fv := float(v)
	return fv if is_finite(fv) else fallback


func _new_slot_state(player_slot: int) -> Dictionary:
	return {
		"player_slot": player_slot,
		"active_person_id": 10000 + player_slot,
		"given_name": "Rowan",
		"surname": "Hearthbrook",
		"full_name": "Rowan Hearthbrook",
		"generation": 1,
		"coin_cp": 300,
		"renown": 10,
		"faction_standing": {},     # faction_id (String) -> int (-100..100)
		"deeds_owned": [],          # Array[String]
		"heirlooms": [],            # Array[{id, name, origin_gen, value_cp}]
		"suitors": {},              # npc_id_str -> suitor Dictionary
		"spouse": {},               # empty if unmarried
		"children": [],             # Array[{heir_id, person_id, given_name, surname, birth_day, traits}]
		"designated_heir_id": "",
		"lineage_history": [],      # Array[Dictionary] past generations
		"pets": {},                 # pet_id (String) -> pet Dictionary
		"gambling_rounds_used": {}, # round_id_str -> true (anti-replay)
		"gambling_ledger": [],      # Array[Dictionary]
		"performances": [],         # Array[Dictionary]
		"next_child_seq": 1,
	}


func register_slot(player_slot: int) -> bool:
	if not is_valid_slot(player_slot):
		return false
	if not _slots.has(player_slot):
		_slots[player_slot] = _new_slot_state(player_slot)
	return true


func unregister_slot(player_slot: int) -> void:
	_slots.erase(player_slot)


func has_slot(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and _slots.has(player_slot)


func slot_ids() -> Array[int]:
	var out: Array[int] = []
	for k in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


func ensure_slot(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	if not _slots.has(player_slot):
		_slots[player_slot] = _new_slot_state(player_slot)
	return _slots[player_slot]


func state_of(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	if _slots.has(player_slot):
		return (_slots[player_slot] as Dictionary).duplicate(true)
	return _new_slot_state(player_slot)


func init_lineage(
	player_slot: int,
	given_name: String,
	surname: String,
	person_id: int,
	coin_cp: int = 300,
	renown: int = 10,
	faction_standing: Dictionary = {},
	heirlooms: Array = [],
	deeds_owned: Array = []
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var gn := given_name.strip_edges() if given_name.strip_edges() != "" else "Rowan"
	var sn := surname.strip_edges() if surname.strip_edges() != "" else "Hearthbrook"
	st["active_person_id"] = person_id
	st["given_name"] = gn
	st["surname"] = sn
	st["full_name"] = "%s %s" % [gn, sn]
	st["coin_cp"] = maxi(0, coin_cp)
	st["renown"] = maxi(0, renown)
	var fs := {}
	for k in faction_standing.keys():
		fs[String(k)] = clampi(int(faction_standing[k]), -100, 100)
	st["faction_standing"] = fs
	st["heirlooms"] = heirlooms.duplicate(true)
	var deeds_clean: Array = []
	for dv in deeds_owned:
		deeds_clean.append(String(dv))
	st["deeds_owned"] = deeds_clean
	return {"ok": true, "full_name": String(st["full_name"]), "active_person_id": int(st["active_person_id"])}


func add_deed(player_slot: int, deed_id: String) -> bool:
	if not is_valid_slot(player_slot) or deed_id.strip_edges() == "":
		return false
	var st := ensure_slot(player_slot)
	var deeds: Array = st["deeds_owned"]
	if not (deed_id in deeds):
		deeds.append(deed_id)
	return true


func add_heirloom(player_slot: int, heirloom_id: String, name: String, value_cp: int = 100) -> bool:
	if not is_valid_slot(player_slot) or heirloom_id.strip_edges() == "":
		return false
	var st := ensure_slot(player_slot)
	(st["heirlooms"] as Array).append({
		"id": heirloom_id,
		"name": name,
		"origin_gen": int(st["generation"]),
		"value_cp": maxi(1, value_cp),
	})
	return true


# ==============================================================================
# Courtship, Marriage & Family
# ==============================================================================

func register_suitor(
	player_slot: int,
	npc_id: int,
	name: String,
	favorite_gift: String = "wildflower_wreath",
	disliked_gift: String = "rotten_fish",
	initial_approval: int = 20
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var key := str(npc_id)
	var rec := {
		"npc_id": npc_id,
		"name": name.strip_edges() if name.strip_edges() != "" else ("Villager %d" % npc_id),
		"favorite_gift": favorite_gift,
		"disliked_gift": disliked_gift,
		"approval": clampi(initial_approval, -100, 100),
		"stage": _courtship_stage(clampi(initial_approval, -100, 100)),
		"gifts_given": 0,
		"married": false,
	}
	(st["suitors"] as Dictionary)[key] = rec
	return {"ok": true, "suitor": rec.duplicate(true)}


func court_interact(
	player_slot: int,
	npc_id: int,
	action_kind: String,
	day: int = 0,
	gift_id: String = "",
	gift_value_cp: int = 0
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var key := str(npc_id)
	var suitors: Dictionary = st["suitors"]
	if not suitors.has(key):
		return {"ok": false, "error": "unknown_suitor"}
	var s: Dictionary = suitors[key]
	var delta := 0
	var eid := RealmRng.hash_string("court:%d:%d:%s" % [player_slot, npc_id, action_kind])
	var mood_jitter := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_PPL_OPINION, day, int(s["gifts_given"]), -1, 2)

	match action_kind:
		"converse":
			delta = 8 + mood_jitter
		"court_walk":
			delta = 12 + mood_jitter
		"serenade":
			delta = 15 + mood_jitter
		"errand":
			delta = 16 + mood_jitter
		"gift":
			if gift_id == String(s["disliked_gift"]):
				delta = -14
			elif gift_id == String(s["favorite_gift"]):
				delta = 24 + mini(10, gift_value_cp / 10)
			else:
				delta = 10 + mini(8, gift_value_cp / 15)
			s["gifts_given"] = int(s["gifts_given"]) + 1
		_:
			return {"ok": false, "error": "unknown_court_action"}

	var next_app := clampi(int(s["approval"]) + delta, -100, 100)
	s["approval"] = next_app
	s["stage"] = _courtship_stage(next_app)
	return {"ok": true, "npc_id": npc_id, "delta": delta, "approval": next_app, "stage": String(s["stage"])}


func propose_marriage(player_slot: int, npc_id: int, day: int = 0, vow_text: String = "By hearth and harvest, we keep one roof.") -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	if not (st["spouse"] as Dictionary).is_empty():
		return {"ok": false, "error": "already_married"}
	var key := str(npc_id)
	var suitors: Dictionary = st["suitors"]
	if not suitors.has(key):
		return {"ok": false, "error": "unknown_suitor"}
	var s: Dictionary = suitors[key]
	if int(s["approval"]) < 80:
		return {"ok": false, "error": "approval_too_low", "approval": int(s["approval"]), "required": 80}
	s["married"] = true
	s["stage"] = "married"
	var spouse := {
		"npc_id": npc_id,
		"name": String(s["name"]),
		"married_day": day,
		"vow_text": vow_text,
		"approval": int(s["approval"]),
	}
	st["spouse"] = spouse
	st["renown"] = int(st["renown"]) + 10
	return {"ok": true, "spouse": spouse.duplicate(true)}


func welcome_child(player_slot: int, child_given_name: String, birth_day: int = 0, allow_adoption: bool = false) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	if (st["spouse"] as Dictionary).is_empty() and not allow_adoption:
		return {"ok": false, "error": "unmarried_requires_adoption"}
	var gn := child_given_name.strip_edges()
	if gn == "":
		return {"ok": false, "error": "empty_child_name"}
	var seq := int(st["next_child_seq"])
	st["next_child_seq"] = seq + 1
	var heir_id := "heir_%d_%d" % [int(st["generation"]), seq]
	var eid := RealmRng.hash_string("birth:%d:%s:%d" % [player_slot, heir_id, birth_day])
	var child_pid := (int(st["active_person_id"]) ^ int(RealmRng.draw_u64(world_seed, eid, RealmRng.STREAM_DEM_BIRTH, birth_day, seq))) & 0x7fffffffffffffff
	if child_pid == 0 or child_pid == int(st["active_person_id"]):
		child_pid = int(st["active_person_id"]) + 1000 + seq
	var traits := {
		"bold": RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_DEM_BIRTH, birth_day, 1, -60, 60),
		"kind": RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_DEM_BIRTH, birth_day, 2, -60, 60),
		"honest": RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_DEM_BIRTH, birth_day, 3, -60, 60),
	}
	var child := {
		"heir_id": heir_id,
		"person_id": child_pid,
		"given_name": gn,
		"surname": String(st["surname"]),
		"birth_day": birth_day,
		"traits": traits,
	}
	(st["children"] as Array).append(child)
	if String(st["designated_heir_id"]) == "":
		st["designated_heir_id"] = heir_id
	return {"ok": true, "child": child.duplicate(true)}


func designate_heir(player_slot: int, heir_id: String) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	for c_v in (st["children"] as Array):
		if String((c_v as Dictionary)["heir_id"]) == heir_id:
			st["designated_heir_id"] = heir_id
			return {"ok": true, "designated_heir_id": heir_id}
	return {"ok": false, "error": "unknown_heir"}


## Atomic Heir Succession: transfers deeds, homesteads, heirlooms, taxed coin,
## faction standing fraction & surname cleanly on retirement or permadeath!
## Negative control: rejects cleanly with ZERO mutation if no eligible heir exists.
## Lane N: Callable(player_slot, child) -> bool, whether a child is grown enough to take up the road; set by the walked
## valley (ValleyFamily.is_grown), so that neither the talk, the ledger page nor a death seats a newborn. Not saved.
var heir_ready := Callable()


func execute_heir_succession(
	player_slot: int,
	cause: String = "retirement",
	day: int = 0,
	homestead_sim: HomesteadBusinessSim = null,
	inheritance_tax_rate: float = DEFAULT_INHERITANCE_TAX,
	faction_carry_ratio: float = DEFAULT_FACTION_CARRY
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	if cause != "retirement" and cause != "permadeath":
		return {"ok": false, "error": "invalid_succession_cause"}
	var st := ensure_slot(player_slot)
	var children: Array = st["children"]
	if children.is_empty():
		return {"ok": false, "error": "no_eligible_heir"}

	# Locate designated heir (or fallback to eldest child) BEFORE mutating any state
	var target_id := String(st["designated_heir_id"])
	var heir_idx := -1
	for i in children.size():
		if String((children[i] as Dictionary)["heir_id"]) == target_id:
			heir_idx = i
			break
	if heir_idx < 0:
		heir_idx = 0
	var heir: Dictionary = (children[heir_idx] as Dictionary).duplicate(true)
	if heir_ready.is_valid() and not bool(heir_ready.call(player_slot, heir)):
		return {"ok": false, "error": "heir_too_small"}

	# Stage every transferred value cleanly
	var tax_rate := clampf(_finite_float(inheritance_tax_rate, DEFAULT_INHERITANCE_TAX), 0.0, 0.50)
	var carry_ratio := clampf(_finite_float(faction_carry_ratio, DEFAULT_FACTION_CARRY), 0.10, 1.0)
	var prev_coin := int(st["coin_cp"])
	var tax_paid := int(floor(float(prev_coin) * tax_rate))
	var next_coin := prev_coin - tax_paid
	var prev_renown := int(st["renown"])
	var next_renown := int(round(float(prev_renown) * 0.50))

	var prev_standing: Dictionary = st["faction_standing"]
	var next_standing := {}
	for fk in prev_standing.keys():
		next_standing[String(fk)] = int(round(float(int(prev_standing[fk])) * carry_ratio))

	var new_gen := int(st["generation"]) + 1
	var new_full := "%s %s" % [String(heir["given_name"]), String(st["surname"])]
	var archive := {
		"generation": int(st["generation"]),
		"person_id": int(st["active_person_id"]),
		"full_name": String(st["full_name"]),
		"cause": cause,
		"ended_day": day,
		"coin_left_cp": prev_coin,
		"tax_paid_cp": tax_paid,
		"renown": prev_renown,
		"deeds_transferred": (st["deeds_owned"] as Array).size(),
		"heirlooms_transferred": (st["heirlooms"] as Array).size(),
		"spouse_id": int((st["spouse"] as Dictionary).get("npc_id", 0)),     # the heir's other parent
	}

	# Atomic commit
	(st["lineage_history"] as Array).append(archive)
	children.remove_at(heir_idx)
	st["active_person_id"] = int(heir["person_id"])
	st["given_name"] = String(heir["given_name"])
	st["full_name"] = new_full
	st["generation"] = new_gen
	st["coin_cp"] = next_coin
	st["renown"] = next_renown
	st["faction_standing"] = next_standing
	st["spouse"] = {}
	st["designated_heir_id"] = String((children[0] as Dictionary)["heir_id"]) if not children.is_empty() else ""

	var property_transfers: Array[String] = []
	if homestead_sim != null:
		property_transfers = homestead_sim.transfer_ownership_to_heir(player_slot, new_full)

	return {
		"ok": true,
		"cause": cause,
		"generation": new_gen,
		"heir_person_id": int(st["active_person_id"]),
		"heir_full_name": new_full,
		"surname": String(st["surname"]),
		"coin_transferred_cp": next_coin,
		"tax_paid_cp": tax_paid,
		"deeds_count": (st["deeds_owned"] as Array).size(),
		"heirlooms_count": (st["heirlooms"] as Array).size(),
		"faction_standing": next_standing.duplicate(true),
		"property_transfers": property_transfers,
	}


static func _courtship_stage(approval: int) -> String:
	if approval >= 85:
		return "betrothed_ready"
	if approval >= 60:
		return "courting"
	if approval >= 30:
		return "fond"
	return "acquaintance"


# ==============================================================================
# Pets (Hound, Cat, Hunting Hawk)
# ==============================================================================

func adopt_pet(player_slot: int, pet_id: String, species: String, pet_name: String, day: int = 0) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var pid := pet_id.strip_edges()
	if pid == "" or not PET_SPECIES.has(species):
		return {"ok": false, "error": "invalid_pet_spec"}
	var st := ensure_slot(player_slot)
	var pets: Dictionary = st["pets"]
	if pets.has(pid):
		return {"ok": false, "error": "pet_exists"}
	var eid := RealmRng.hash_string("pet:%d:%s:%s" % [player_slot, pid, species])
	var boldness := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_GEN_ANIMAL_TRAITS, day, 0, -40, 80)
	var pet := {
		"pet_id": pid,
		"species": species,
		"name": pet_name.strip_edges() if pet_name.strip_edges() != "" else String(PET_SPECIES[species]["name"]),
		"adopted_day": day,
		"hunger": 15.0,
		"loyalty": 60.0,
		"boldness": boldness,
		"fed_count": 0,
	}
	pets[pid] = pet
	return {"ok": true, "pet": pet.duplicate(true)}


func feed_pet(player_slot: int, pet_id: String, food_quality: float = 1.0) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var pets: Dictionary = st["pets"]
	if not pets.has(pet_id):
		return {"ok": false, "error": "unknown_pet"}
	var q := clampf(_finite_float(food_quality, 1.0), 0.4, 2.0)
	var p: Dictionary = pets[pet_id]
	p["hunger"] = clampf(float(p["hunger"]) - 55.0 * q, 0.0, 100.0)
	p["loyalty"] = clampf(float(p["loyalty"]) + 10.0 * q, 0.0, 100.0)
	p["fed_count"] = int(p["fed_count"]) + 1
	return {"ok": true, "pet_id": pet_id, "hunger": float(p["hunger"]), "loyalty": float(p["loyalty"])}


func tick_pets_day(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var pets: Dictionary = st["pets"]
	var keys := pets.keys()
	keys.sort()
	for pk in keys:
		var p: Dictionary = pets[pk]
		var sp: Dictionary = PET_SPECIES[String(p["species"])]
		p["hunger"] = clampf(float(p["hunger"]) + float(sp["daily_hunger"]), 0.0, 100.0)
		if float(p["hunger"]) >= 75.0:
			p["loyalty"] = clampf(float(p["loyalty"]) - 8.0, 0.0, 100.0)
	return {"ok": true, "pet_bonuses": pet_bonuses(player_slot)}


func pet_bonuses(player_slot: int) -> Dictionary:
	var out := {"guard_bonus": 0.0, "hunt_bonus": 0.0, "forage_bonus": 0.0, "vermin_control": 0.0, "comfort_bonus": 0}
	if not is_valid_slot(player_slot) or not _slots.has(player_slot):
		return out
	var pets: Dictionary = (_slots[player_slot] as Dictionary)["pets"]
	var keys := pets.keys()
	keys.sort()
	for pk in keys:
		var p: Dictionary = pets[pk]
		var sp: Dictionary = PET_SPECIES[String(p["species"])]
		var mult := clampf(float(p["loyalty"]) / 100.0, 0.15, 1.0)
		if float(p["hunger"]) >= 90.0:
			mult *= 0.35
		out["guard_bonus"] = minf(0.60, float(out["guard_bonus"]) + float(sp["guard_bonus"]) * mult)
		out["hunt_bonus"] = minf(0.60, float(out["hunt_bonus"]) + float(sp["hunt_bonus"]) * mult)
		out["forage_bonus"] = minf(0.60, float(out["forage_bonus"]) + float(sp["forage_bonus"]) * mult)
		out["vermin_control"] = minf(0.60, float(out["vermin_control"]) + float(sp["vermin_control"]) * mult)
		out["comfort_bonus"] = int(out["comfort_bonus"]) + int(round(float(sp["comfort_bonus"]) * mult))
	return out


# ==============================================================================
# Tavern Gambling (Deterministic Bone-Dice / Knucklebones with Anti-Cheat Fairness)
# ==============================================================================

func play_bone_dice(
	player_slot: int,
	wager_cp: int,
	target_call: String,
	round_id: int,
	opponent_id: int = 101,
	table_rules: Dictionary = {}
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	if wager_cp <= 0:
		return {"ok": false, "error": "non_positive_wager"}
	var max_w := clampi(int(table_rules.get("max_wager_cp", MAX_TABLE_WAGER_CP)), 1, 2000)
	if wager_cp > max_w:
		return {"ok": false, "error": "wager_exceeds_table_limit"}
	if not (target_call in ["high", "low", "seven", "duel"]):
		return {"ok": false, "error": "unknown_bet_call"}

	# Strict Anti-Cheat Fairness Guard (negative controls!)
	if bool(table_rules.get("rigged", false)) or bool(table_rules.get("loaded_die", false)):
		return {"ok": false, "error": "rigged_wager_rejected"}
	if table_rules.has("forced_roll") or table_rules.has("forced_outcome"):
		return {"ok": false, "error": "rigged_wager_rejected"}
	var house_bias := _finite_float(table_rules.get("house_bias", 0.0), 0.0)
	if absf(house_bias) > 0.05:
		return {"ok": false, "error": "unfair_house_bias_rejected"}
	# Lane N (ledger A107): the house's share of a win (per mille, told on the card) and the player's own cheating:
	# "" | "unseen" (he turns one of his two dice over, if that helps him) | "caught" (the stake is lost).
	var cut_pm := clampi(int(table_rules.get("house_cut_pm", 0)), 0, MAX_HOUSE_CUT_PM)
	var sleight := String(table_rules.get("sleight", ""))
	if not (sleight in ["", "unseen", "caught"]):
		return {"ok": false, "error": "unknown_sleight"}

	var st := ensure_slot(player_slot)
	if wager_cp > int(st["coin_cp"]):
		return {"ok": false, "error": "insufficient_coin"}
	var used: Dictionary = st["gambling_rounds_used"]
	var rkey := str(round_id)
	if used.has(rkey):
		return {"ok": false, "error": "duplicate_round_replay"}

	# Canonical fair 2d6 rolls via RealmRng.STREAM_PLR_GAMBLE
	var eid := RealmRng.hash_string("dice:%d:%d" % [player_slot, opponent_id])
	var plr_seed := RealmRng.salt_seed(world_seed, rng_salt_plr)
	var d1 := RealmRng.draw_int_range(plr_seed, eid, RealmRng.STREAM_PLR_GAMBLE, round_id, 0, 1, 6)
	var d2 := RealmRng.draw_int_range(plr_seed, eid, RealmRng.STREAM_PLR_GAMBLE, round_id, 1, 1, 6)
	var total := d1 + d2
	var opp_d1 := RealmRng.draw_int_range(plr_seed, eid, RealmRng.STREAM_PLR_GAMBLE, round_id, 2, 1, 6)
	var opp_d2 := RealmRng.draw_int_range(plr_seed, eid, RealmRng.STREAM_PLR_GAMBLE, round_id, 3, 1, 6)
	var opp_total := opp_d1 + opp_d2

	var scored := _score_bone_dice(target_call, total, opp_total, wager_cp)
	if absf(gamble_luck - 1.0) > 1e-6:
		var edge := clampf(absf(gamble_luck - 1.0), 0.0, 1.0)
		var luck_roll := RealmRng.draw_f01(plr_seed, eid, RealmRng.STREAM_PLR_GAMBLE, round_id, 4)
		if luck_roll < edge * 0.65:
			var alt_d1 := RealmRng.draw_int_range(plr_seed, eid, RealmRng.STREAM_PLR_GAMBLE, round_id, 5, 1, 6)
			var alt_d2 := RealmRng.draw_int_range(plr_seed, eid, RealmRng.STREAM_PLR_GAMBLE, round_id, 6, 1, 6)
			var alt_total := alt_d1 + alt_d2
			var alt_scored := _score_bone_dice(target_call, alt_total, opp_total, wager_cp)
			if gamble_luck > 1.0 and int(alt_scored["net_cp"]) > int(scored["net_cp"]):
				d1 = alt_d1
				d2 = alt_d2
				total = alt_total
				scored = alt_scored
			elif gamble_luck < 1.0 and int(alt_scored["net_cp"]) < int(scored["net_cp"]):
				d1 = alt_d1
				d2 = alt_d2
				total = alt_total
				scored = alt_scored
	if sleight == "unseen":
		# A die turned over shows its underside (opposite faces make seven).
		for flip: Array in [[7 - d1, d2], [d1, 7 - d2]]:
			var turned := _score_bone_dice(target_call, int(flip[0]) + int(flip[1]), opp_total, wager_cp)
			if int(turned["net_cp"]) > int(scored["net_cp"]):
				d1 = int(flip[0])
				d2 = int(flip[1])
				total = d1 + d2
				scored = turned
				break
	elif sleight == "caught":
		scored = {"outcome": "caught", "net_cp": -wager_cp}
	var outcome := String(scored["outcome"])
	var net_cp := less_cut(int(scored["net_cp"]), cut_pm)

	used[rkey] = true
	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	var proof := RealmRng.hash_variant({
		"seed": world_seed, "slot": player_slot, "round": round_id,
		"dice": [d1, d2], "opp": [opp_d1, opp_d2], "call": target_call, "net": net_cp,
	})
	var rec := {
		"round_id": round_id,
		"call": target_call,
		"wager_cp": wager_cp,
		"dice": [d1, d2],
		"total": total,
		"opp_dice": [opp_d1, opp_d2],
		"opp_total": opp_total,
		"outcome": outcome,
		"net_cp": net_cp,
		"coin_after_cp": int(st["coin_cp"]),
		"fairness_proof": proof.substr(0, 16),
	}
	if sleight != "":
		rec["sleight"] = sleight
	var ledger: Array = st["gambling_ledger"]
	ledger.append(rec)
	if ledger.size() > 64:
		ledger.pop_front()
	return {"ok": true, "round": rec.duplicate(true)}


## A win less the house's share (rounded to the nearest copper); losses and pushes as they are.
static func less_cut(net_cp: int, cut_pm: int) -> int:
	return net_cp - (net_cp * cut_pm + 500) / 1000 if net_cp > 0 else net_cp


# ------------------------------------------------------------------ One-and-twenty (lane N, ledger A107)
# A pack of forty: the faces one to ten, four of each, drawn as if from a well shuffled heap. The player draws until he
# holds or passes 21; the house then draws until it has HOUSE_HOLDS or more. The hand is a function of world, slot,
# opponent and round id, so a card shown on the way and the hand settled at the end can never differ.

const MAX_HOUSE_CUT_PM := 150
const HOUSE_HOLDS := 17
const MAX_HAND := 10


## The value of card `i` of `who` ("player" | "house") in round `round_id`.
func card_of(player_slot: int, opponent_id: int, round_id: int, who: String, i: int) -> int:
	var eid := RealmRng.hash_string("cards:%d:%d" % [player_slot, opponent_id])
	return RealmRng.draw_int_range(RealmRng.salt_seed(world_seed, rng_salt_plr), eid, RealmRng.STREAM_PLR_GAMBLE, round_id,
		(10 if who == "player" else 30) + i, 1, 10)


## The first `n` cards of `who`.
func hand_of(player_slot: int, opponent_id: int, round_id: int, who: String, n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(card_of(player_slot, opponent_id, round_id, who, i))
	return out


static func hand_total(cards: Array) -> int:
	var t := 0
	for c: Variant in cards:
		t += int(c)
	return t


## The house's whole hand: it draws to HOUSE_HOLDS.
func house_hand(player_slot: int, opponent_id: int, round_id: int) -> Array:
	var out: Array = []
	while hand_total(out) < HOUSE_HOLDS and out.size() < MAX_HAND:
		out.append(card_of(player_slot, opponent_id, round_id, "house", out.size()))
	return out


## Settles a hand in which the player drew `draws` cards. `table_rules` as play_bone_dice's (max_wager_cp, house_cut_pm,
## sleight: "unseen" is a look at the next card, which changes nothing here; "caught" loses the stake).
func play_cards(player_slot: int, wager_cp: int, round_id: int, draws: int, opponent_id: int = 101, table_rules: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	if wager_cp <= 0:
		return {"ok": false, "error": "non_positive_wager"}
	if wager_cp > clampi(int(table_rules.get("max_wager_cp", MAX_TABLE_WAGER_CP)), 1, 2000):
		return {"ok": false, "error": "wager_exceeds_table_limit"}
	var sleight := String(table_rules.get("sleight", ""))
	if not (sleight in ["", "unseen", "caught"]):
		return {"ok": false, "error": "unknown_sleight"}
	if draws < 2 or draws > MAX_HAND:
		return {"ok": false, "error": "bad_draws"}
	var cards := hand_of(player_slot, opponent_id, round_id, "player", draws)
	if draws > 2 and hand_total(cards.slice(0, draws - 1)) > 21:
		return {"ok": false, "error": "drew_past_the_end"}
	var st := ensure_slot(player_slot)
	if wager_cp > int(st["coin_cp"]):
		return {"ok": false, "error": "insufficient_coin"}
	var used: Dictionary = st["gambling_rounds_used"]
	if used.has(str(round_id)):
		return {"ok": false, "error": "duplicate_round_replay"}
	var total := hand_total(cards)
	var house: Array = []
	var outcome := "loss"
	if sleight == "caught":
		outcome = "caught"
	elif total <= 21:
		house = house_hand(player_slot, opponent_id, round_id)
		var ht := hand_total(house)
		outcome = "win" if ht > 21 or total > ht else ("push" if total == ht else "loss")
	var net_cp := less_cut(wager_cp, clampi(int(table_rules.get("house_cut_pm", 0)), 0, MAX_HOUSE_CUT_PM)) if outcome == "win" \
		else (0 if outcome == "push" else -wager_cp)
	used[str(round_id)] = true
	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	var rec := {
		"round_id": round_id, "call": "cards", "wager_cp": wager_cp, "dice": cards, "total": total,
		"opp_dice": house, "opp_total": hand_total(house), "outcome": outcome, "net_cp": net_cp,
		"coin_after_cp": int(st["coin_cp"]),
		"fairness_proof": RealmRng.hash_variant({"seed": world_seed, "slot": player_slot, "round": round_id,
			"dice": cards, "opp": house, "call": "cards", "net": net_cp}).substr(0, 16),
	}
	if sleight != "":
		rec["sleight"] = sleight
	var ledger: Array = st["gambling_ledger"]
	ledger.append(rec)
	if ledger.size() > 64:
		ledger.pop_front()
	return {"ok": true, "round": rec.duplicate(true)}


static func _score_bone_dice(target_call: String, total: int, opp_total: int, wager_cp: int) -> Dictionary:
	var outcome := "loss"
	var net_cp := -wager_cp
	match target_call:
		"high":
			if total >= 8:
				outcome = "win"
				net_cp = wager_cp
		"low":
			if total <= 6:
				outcome = "win"
				net_cp = wager_cp
		"seven":
			if total == 7:
				outcome = "win"
				net_cp = wager_cp * 4
		"duel":
			if total > opp_total:
				outcome = "win"
				net_cp = wager_cp
			elif total == opp_total:
				outcome = "push"
				net_cp = 0
	return {"outcome": outcome, "net_cp": net_cp}


# ==============================================================================
# Performing (Lute, Ballad, Storytelling)
# ==============================================================================

func perform_act(
	player_slot: int,
	act_kind: String,
	venue_kind: String,
	skill_level: int = 2,
	day: int = 0,
	crowd_size: int = 12,
	tip_cap_cp: int = 0
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	if not PERFORM_ACTS.has(act_kind):
		return {"ok": false, "error": "unknown_act"}
	if not VENUE_MULTS.has(venue_kind):
		return {"ok": false, "error": "unknown_venue"}
	var st := ensure_slot(player_slot)
	var adef: Dictionary = PERFORM_ACTS[act_kind]
	var vdef: Dictionary = VENUE_MULTS[venue_kind]
	var perf_n := (st["performances"] as Array).size()
	var eid := RealmRng.hash_string("perf:%d:%s:%s" % [player_slot, act_kind, venue_kind])
	var quality := clampf(0.70 + float(maxi(1, skill_level)) * 0.12 + RealmRng.draw_bell(world_seed, eid, RealmRng.STREAM_CNT_TEXT, day, 0.22, perf_n), 0.35, 2.2)
	var crowd_mult := clampf(float(maxi(1, crowd_size)) / 10.0, 0.3, 3.0)
	var tips_cp := maxi(1, int(round(float(adef["base_tip_cp"]) * float(vdef["tip"]) * quality * crowd_mult)))
	if tip_cap_cp > 0:
		tips_cp = mini(tips_cp, tip_cap_cp)   # the caller's bound (the walked valley: a night's tips by skill and crowd)
	var renown_gain := maxi(1, int(round(float(adef["base_renown"]) * float(vdef["renown"]) * quality)))

	st["coin_cp"] = int(st["coin_cp"]) + tips_cp
	st["renown"] = int(st["renown"]) + renown_gain
	var rec := {
		"day": day,
		"act_kind": act_kind,
		"act_name": String(adef["name"]),
		"venue_kind": venue_kind,
		"quality": snappedf(quality, 0.01),
		"tips_cp": tips_cp,
		"renown_gain": renown_gain,
		"sound_cue": String(adef["cue"]),
		"coin_after_cp": int(st["coin_cp"]),
		"renown_after": int(st["renown"]),
	}
	var perfs: Array = st["performances"]
	perfs.append(rec)
	if perfs.size() > 64:
		perfs.pop_front()
	return {"ok": true, "performance": rec.duplicate(true)}


# ==============================================================================
# Lossless Per-Slot Serialization & Deterministic Digest
# ==============================================================================

func to_dict(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	var st: Dictionary = _slots[player_slot] if _slots.has(player_slot) else _new_slot_state(player_slot)
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"active_person_id": int(st["active_person_id"]),
		"given_name": String(st["given_name"]),
		"surname": String(st["surname"]),
		"full_name": String(st["full_name"]),
		"generation": int(st["generation"]),
		"coin_cp": int(st["coin_cp"]),
		"renown": int(st["renown"]),
		"faction_standing": (st["faction_standing"] as Dictionary).duplicate(true),
		"deeds_owned": (st["deeds_owned"] as Array).duplicate(true),
		"heirlooms": (st["heirlooms"] as Array).duplicate(true),
		"suitors": (st["suitors"] as Dictionary).duplicate(true),
		"spouse": (st["spouse"] as Dictionary).duplicate(true),
		"children": (st["children"] as Array).duplicate(true),
		"designated_heir_id": String(st["designated_heir_id"]),
		"lineage_history": (st["lineage_history"] as Array).duplicate(true),
		"pets": (st["pets"] as Dictionary).duplicate(true),
		"gambling_rounds_used": (st["gambling_rounds_used"] as Dictionary).duplicate(true),
		"gambling_ledger": (st["gambling_ledger"] as Array).duplicate(true),
		"performances": (st["performances"] as Array).duplicate(true),
		"next_child_seq": int(st["next_child_seq"]),
	}


func from_dict(player_slot: int, d: Variant) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot %d" % player_slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "family_heir_pets snapshot must be a Dictionary"}
	var snap: Dictionary = d
	var ver_v: Variant = snap.get("schema_version", null)
	if (ver_v is bool) or not (ver_v is int) or int(ver_v) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported family_heir_pets schema_version %s" % str(ver_v)}
	for ik: String in ["active_person_id", "generation", "coin_cp", "renown", "next_child_seq"]:
		var iv: Variant = snap.get(ik, null)
		if (iv is bool) or not (iv is int):
			return {"ok": false, "error": "family.%s must be int" % ik}
	if int(snap["generation"]) < 1 or int(snap["next_child_seq"]) < 1:
		return {"ok": false, "error": "family generation/next_child_seq must be >= 1"}
	if not (snap.get("pets") is Dictionary) or not (snap.get("children") is Array) or not (snap.get("heirlooms") is Array):
		return {"ok": false, "error": "family snapshot missing required collections"}

	var pets_in: Dictionary = snap["pets"]
	for pk in pets_in.keys():
		if not (pets_in[pk] is Dictionary):
			return {"ok": false, "error": "pet entry must be Dictionary"}
		var pr: Dictionary = pets_in[pk]
		for fk: String in ["hunger", "loyalty"]:
			var fv: Variant = pr.get(fk, null)
			if (fv is bool) or not (fv is float or fv is int) or not is_finite(float(fv)):
				return {"ok": false, "error": "pet.%s must be finite" % fk}

	var st := _new_slot_state(player_slot)
	st["active_person_id"] = int(snap["active_person_id"])
	st["given_name"] = String(snap.get("given_name", "Rowan"))
	st["surname"] = String(snap.get("surname", "Hearthbrook"))
	st["full_name"] = String(snap.get("full_name", "%s %s" % [st["given_name"], st["surname"]]))
	st["generation"] = int(snap["generation"])
	st["coin_cp"] = int(snap["coin_cp"])
	st["renown"] = int(snap["renown"])
	st["faction_standing"] = (snap.get("faction_standing", {}) as Dictionary).duplicate(true)
	st["deeds_owned"] = (snap.get("deeds_owned", []) as Array).duplicate(true)
	st["heirlooms"] = (snap.get("heirlooms", []) as Array).duplicate(true)
	st["suitors"] = (snap.get("suitors", {}) as Dictionary).duplicate(true)
	st["spouse"] = (snap.get("spouse", {}) as Dictionary).duplicate(true)
	st["children"] = (snap.get("children", []) as Array).duplicate(true)
	st["designated_heir_id"] = String(snap.get("designated_heir_id", ""))
	st["lineage_history"] = (snap.get("lineage_history", []) as Array).duplicate(true)
	st["pets"] = pets_in.duplicate(true)
	st["gambling_rounds_used"] = (snap.get("gambling_rounds_used", {}) as Dictionary).duplicate(true)
	st["gambling_ledger"] = (snap.get("gambling_ledger", []) as Array).duplicate(true)
	st["performances"] = (snap.get("performances", []) as Array).duplicate(true)
	st["next_child_seq"] = int(snap["next_child_seq"])
	_slots[player_slot] = st
	return {"ok": true, "error": ""}


func slot_digest(player_slot: int) -> String:
	if not is_valid_slot(player_slot):
		return ""
	var st: Dictionary = _slots[player_slot] if _slots.has(player_slot) else _new_slot_state(player_slot)
	var pet_out := {}
	var pkeys := (st["pets"] as Dictionary).keys()
	pkeys.sort()
	for pk in pkeys:
		var p: Dictionary = (st["pets"] as Dictionary)[pk]
		pet_out[String(pk)] = {
			"species": String(p["species"]),
			"hunger_c": int(round(float(p["hunger"]) * 100.0)),
			"loyalty_c": int(round(float(p["loyalty"]) * 100.0)),
		}
	return RealmRng.hash_variant({
		"slot": player_slot,
		"person_id": int(st["active_person_id"]),
		"full_name": String(st["full_name"]),
		"gen": int(st["generation"]),
		"coin": int(st["coin_cp"]),
		"renown": int(st["renown"]),
		"standing": st["faction_standing"],
		"deeds": st["deeds_owned"],
		"heirlooms": (st["heirlooms"] as Array).size(),
		"spouse": String((st["spouse"] as Dictionary).get("name", "")),
		"children": (st["children"] as Array).size(),
		"heir": String(st["designated_heir_id"]),
		"history": (st["lineage_history"] as Array).size(),
		"pets": pet_out,
		"gamble_n": (st["gambling_ledger"] as Array).size(),
		"perf_n": (st["performances"] as Array).size(),
	})


func state_digest() -> String:
	var slots_d := {}
	for s: int in slot_ids():
		slots_d[str(s)] = slot_digest(s)
	return RealmRng.hash_variant({"world_seed": world_seed, "slots": slots_d})

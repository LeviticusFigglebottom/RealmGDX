class_name M7CompanionParty
extends RefCounted
## Companions With Approval — Party of 4.
## - Per-slot companion roster strictly capped at MAX_PARTY_SIZE = 4 (schema: player.companion_cap)
## - 8-axis Chronicle personality traits (SIM_CONTRACT §7.1: bold, kind, honest, greedy, pious, ambitious, loyal, hot)
## - Canonical deed approval computed deterministically from data/dialogue/deed_surfacing.json + trait poles
## - Approval thresholds: loyal (>= 70 -> loyalty perk bonus), strained (<= -20 -> warning bark),
##   broken (<= -60 -> companion walks out / leaves party!)
## - Combat/camp banter & orders (hold, follow, charge, wait_here, go_home)
## Strictly MULTIPLAYER_READY.md compliant: zero player singletons, zero global RNG.

const _DataRoot = preload("res://core/data_root.gd")
const _Rng = preload("res://core/progression_rng.gd")

const FORMAT_TAG := "realm-m7-companion-party"
const FORMAT_VERSION := 1

const MAX_PARTY_SIZE := 4
const APPROVAL_MIN := -100
const APPROVAL_MAX := 100
const LOYAL_THRESHOLD := 70
const WARM_THRESHOLD := 30
const STRAINED_THRESHOLD := -20
const BROKEN_THRESHOLD := -60

const VALID_ORDERS: Array[String] = [
	"hold",
	"follow",
	"charge",
	"wait_here",
	"go_home",
]

const TRAIT_AXES: Array[String] = [
	"bold",
	"kind",
	"honest",
	"greedy",
	"pious",
	"ambitious",
	"loyal",
	"hot",
]

const DEED_ALIASES: Dictionary = {
	"help_poor": "deed.Gift",
	"burn_granary": "deed.Arson",
	"raid_caravan": "deed.Theft",
	"spare_foe": "deed.Spared",
	"steal": "deed.Theft",
	"bribe": "deed.Bribe",
	"defend_town": "deed.Rescue",
	"escort_caravan": "deed.Escort",
	"extinguish_fire": "deed.Extinguish",
	"civic_service": "deed.Build",
	"mediate_feud": "deed.Mediate",
	"heal_wounded": "deed.Heal",
	"betray_ally": "deed.Betray",
	"smuggle_cargo": "deed.Theft",
	"desecrate_shrine": "deed.Desecrate",
	"consecrate_shrine": "deed.Consecrate",
}

var world_seed: int = 1
var companion_cap: int = MAX_PARTY_SIZE
var _judgement_deeds: Dictionary = {}
var catalog: Dictionary = {}            # companion_id -> template Dictionary
var _slots: Dictionary = {}             # player_slot (int) -> {roster, departed, banter_log, last_order}


func _init(seed_val: int = 1) -> void:
	world_seed = seed_val
	_load_data()
	_init_default_catalog()


func _load_data() -> void:
	_judgement_deeds.clear()
	var raw: Variant = _DataRoot.load_json("dialogue/deed_surfacing.json")
	if raw is Dictionary:
		var j: Variant = (raw as Dictionary).get("judgement")
		if j is Dictionary and (j as Dictionary).get("deeds") is Dictionary:
			_judgement_deeds = ((j as Dictionary)["deeds"] as Dictionary).duplicate(true)
	var sch: Variant = _DataRoot.load_json("config/schema.json")
	if sch is Dictionary and (sch as Dictionary).get("knobs") is Array:
		for kb_v: Variant in (sch as Dictionary)["knobs"]:
			if kb_v is Dictionary and String((kb_v as Dictionary).get("key", "")) == "player.companion_cap":
				if _Rng.is_valid_int((kb_v as Dictionary).get("default")):
					companion_cap = clampi(int((kb_v as Dictionary)["default"]), 0, MAX_PARTY_SIZE)


func _init_default_catalog() -> void:
	catalog.clear()
	var defs: Array[Dictionary] = [
		{
			"companion_id": "comp_alden",
			"person_id": 72057594037928001, # Type 1 (Person) high 64-bit entity ID
			"name": "Ser Alden of Oakhaven",
			"archetype": "honorable_paladin",
			"weapon_family": "blade",
			"quirk": "keeps a battered vow-book",
			"initial_approval": 25,
			"traits": {"bold": 75, "kind": 80, "honest": 85, "greedy": -60, "pious": 75, "ambitious": -10, "loyal": 85, "hot": -20},
			"loyalty_perk": {"id": "shield_oath", "name": "Shield Oath", "desc": "Block stamina -15%, guard poise +20% when fighting beside Alden", "block_stamina_mult": 0.85, "guard_poise_add": 0.20},
			"barks": {
				"loyal": "My blade and my name are yours until the last watch falls.",
				"strained": "Tread lightly, friend. One more dishonourable act and I ride alone.",
				"broken": "Enough! I swore an oath to protect folk, not butcher them. We are finished.",
				"approve": "Well struck — that is how folk of honour act.",
				"disapprove": "You stain both our names with work like that.",
			},
		},
		{
			"companion_id": "comp_vespera",
			"person_id": 72057594037928002,
			"name": "Vespera the Cutpurse",
			"archetype": "ruthless_opportunist",
			"weapon_family": "short",
			"quirk": "flips a silver groat when lying",
			"initial_approval": 15,
			"traits": {"bold": 55, "kind": -70, "honest": -80, "greedy": 90, "pious": -65, "ambitious": 65, "loyal": -35, "hot": 40},
			"loyalty_perk": {"id": "cutthroat_flank", "name": "Cutthroat Flank", "desc": "Backstab damage +25%, looted coin +20%", "backstab_bonus": 0.25, "loot_coin_mult": 1.20},
			"barks": {
				"loyal": "Heh. You play the game sharper than any guild-boss. Count me in for the big scores.",
				"strained": "Keep handing out charity like a soft-headed priest and I'll find a sharper crew.",
				"broken": "You're bleeding silver and wasting my blade. I'm taking my share and vanishing.",
				"approve": "Now that's a payday! Quick hands and fewer witnesses.",
				"disapprove": "Ugh. Soft hearts die poor, captain.",
			},
		},
		{
			"companion_id": "comp_bram",
			"person_id": 72057594037928003,
			"name": "Bram Ironheel",
			"archetype": "stoic_vanguard",
			"weapon_family": "polearm",
			"quirk": "hums marching hymns before a clash",
			"initial_approval": 20,
			"traits": {"bold": 85, "kind": 25, "honest": 55, "greedy": -20, "pious": 20, "ambitious": 15, "loyal": 90, "hot": 10},
			"loyalty_perk": {"id": "iron_formation", "name": "Iron Formation", "desc": "Stagger resistance +25%, braced polearm extends to player", "stagger_resist_add": 0.25, "shared_brace": true},
			"barks": {
				"loyal": "You hold the line, I hold the flank. Nothing breaks this square.",
				"strained": "A soldier follows orders, not arsonists. Mind your footing.",
				"broken": "No banner of mine marches under treachery. Keep your silver.",
				"approve": "Solid work. The line holds.",
				"disapprove": "That's bad discipline and worse honour.",
			},
		},
		{
			"companion_id": "comp_maren",
			"person_id": 72057594037928004,
			"name": "Sister Maren",
			"archetype": "pious_herbalist",
			"weapon_family": "unarmed",
			"quirk": "presses wild thyme inside her prayer sleeve",
			"initial_approval": 25,
			"traits": {"bold": -10, "kind": 90, "honest": 70, "greedy": -75, "pious": 95, "ambitious": -35, "loyal": 60, "hot": -65},
			"loyalty_perk": {"id": "sanctuary_poultice", "name": "Sanctuary Poultice", "desc": "Stamina regen +18%, wound recovery speed +35%", "stamina_regen_mult": 1.18, "wound_recovery_mult": 1.35},
			"barks": {
				"loyal": "Mercy walked with us today. As long as you mend more than you break, I stay.",
				"strained": "My hands are for healing, not cleaning ash off innocent thresholds.",
				"broken": "May the bells forgive you — I cannot walk another league beside cruelty.",
				"approve": "Bless you. Folk will remember that kindness when winter bites.",
				"disapprove": "Please... there was no need for that cruelty.",
			},
		},
		{
			"companion_id": "comp_torin",
			"person_id": 72057594037928005,
			"name": "Torin Blackbow",
			"archetype": "pragmatic_ranger",
			"weapon_family": "ranged",
			"quirk": "counts crow flights before setting camp",
			"initial_approval": 20,
			"traits": {"bold": 45, "kind": 15, "honest": 20, "greedy": 30, "pious": -15, "ambitious": 25, "loyal": 40, "hot": -40},
			"loyalty_perk": {"id": "fletcher_eye", "name": "Fletcher's Eye", "desc": "Ranged draw sway -25%, arrow recovery +15%", "sway_mult": 0.75, "arrow_recover_add": 0.15},
			"barks": {
				"loyal": "Best trail partner I've had in ten winters. My quiver's yours.",
				"strained": "You're drawing too much heat on our tracks.",
				"broken": "Trail's gone sour. I'm fading back into the pines.",
				"approve": "Clean move. Keeps us breathing.",
				"disapprove": "Messy. That'll bring the watch down on us.",
			},
		},
		{
			"companion_id": "comp_hilda",
			"person_id": 72057594037928006,
			"name": "Hilda Hearthguard",
			"archetype": "fierce_shieldmaiden",
			"weapon_family": "heavy",
			"quirk": "carves notches on her axe haft after tough fights",
			"initial_approval": 20,
			"traits": {"bold": 80, "kind": 35, "honest": 45, "greedy": -15, "pious": 30, "ambitious": 30, "loyal": 75, "hot": 65},
			"loyalty_perk": {"id": "axe_surge", "name": "Axe Surge", "desc": "Heavy poise break +20%, charge momentum bonus", "poise_break_add": 0.20},
			"barks": {
				"loyal": "Ha! Now you fight like a jarl! Lead on!",
				"strained": "Watch yourself — cowardice and treachery make my axe itch.",
				"broken": "I'll not swing beside a snake! Find another shield.",
				"approve": "Hah! That had backbone!",
				"disapprove": "Weak work. Not my kind of fight.",
			},
		},
	]
	for d: Dictionary in defs:
		catalog[String(d["companion_id"])] = d


func register_slot(player_slot: int) -> Dictionary:
	if not _Rng.is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot"}
	if _slots.has(player_slot):
		return {"ok": false, "error": "player_slot already registered"}
	_slots[player_slot] = {
		"player_slot": player_slot,
		"roster": [],        # Array[Dictionary], strictly size <= companion_cap (4)
		"departed": {},      # companion_id -> {status: "dismissed" | "walked_out", final_approval, reason}
		"banter_log": [],    # Array[Dictionary]
		"last_order": "follow",
	}
	return {"ok": true, "player_slot": player_slot}


func unregister_slot(player_slot: int) -> Dictionary:
	if not _Rng.is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {"ok": false, "error": "unknown player_slot"}
	_slots.erase(player_slot)
	return {"ok": true, "player_slot": player_slot}


func has_slot(player_slot: int) -> bool:
	return _Rng.is_valid_slot(player_slot) and _slots.has(player_slot)


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k: Variant in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


static func approval_tier(approval: int) -> String:
	if approval >= LOYAL_THRESHOLD:
		return "loyal"
	if approval >= WARM_THRESHOLD:
		return "warm"
	if approval <= BROKEN_THRESHOLD:
		return "broken"
	if approval <= STRAINED_THRESHOLD:
		return "strained"
	return "neutral"


## Recruit a companion into player_slot's Party of 4. Rejects 5th recruit, duplicates, or broken walkouts.
func recruit_companion(player_slot: int, companion_id: String) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not catalog.has(companion_id):
		return {"ok": false, "error": "unknown companion_id: %s" % companion_id}

	var sdata: Dictionary = _slots[player_slot]
	var roster: Array = sdata["roster"]
	for c_v: Variant in roster:
		if String((c_v as Dictionary)["companion_id"]) == companion_id:
			return {"ok": false, "error": "duplicate_recruit", "companion_id": companion_id}

	var dep: Dictionary = sdata["departed"]
	if dep.has(companion_id) and String((dep[companion_id] as Dictionary).get("status", "")) == "walked_out":
		return {"ok": false, "error": "companion_walked_out_refuses_rejoin", "companion_id": companion_id}

	if roster.size() >= companion_cap:
		return {
			"ok": false,
			"error": "party_full",
			"max_party_size": companion_cap,
			"current_size": roster.size(),
		}

	var tpl: Dictionary = catalog[companion_id]
	var init_app := int(tpl.get("initial_approval", 20))
	if dep.has(companion_id):
		# Re-recruiting a previously dismissed companion restores their exact remembered approval (no free bump!)
		init_app = clampi(int((dep[companion_id] as Dictionary).get("final_approval", init_app)), BROKEN_THRESHOLD + 1, APPROVAL_MAX)
		dep.erase(companion_id)

	var member := {
		"companion_id": companion_id,
		"person_id": int(tpl["person_id"]),
		"name": String(tpl["name"]),
		"archetype": String(tpl["archetype"]),
		"weapon_family": String(tpl["weapon_family"]),
		"quirk": String(tpl["quirk"]),
		"traits": (tpl["traits"] as Dictionary).duplicate(true),
		"approval": init_app,
		"tier": approval_tier(init_app),
		"loyalty_perk": (tpl["loyalty_perk"] as Dictionary).duplicate(true),
		"loyalty_perk_active": init_app >= LOYAL_THRESHOLD,
		"current_order": String(sdata["last_order"]),
		"status": "active",
		"last_bark": "Ready to travel, captain.",
		"reaction_history": [],
	}
	roster.append(member)
	return {
		"ok": true,
		"player_slot": player_slot,
		"companion": member.duplicate(true),
		"party_size": roster.size(),
		"max_party_size": companion_cap,
	}


## Dismiss an active companion cleanly, freeing a party slot.
func dismiss_companion(player_slot: int, companion_id: String, reason: String = "dismissed_by_player") -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	var sdata: Dictionary = _slots[player_slot]
	var roster: Array = sdata["roster"]
	for i in roster.size():
		var m: Dictionary = roster[i]
		if String(m["companion_id"]) == companion_id:
			var app := int(m["approval"])
			roster.remove_at(i)
			(sdata["departed"] as Dictionary)[companion_id] = {
				"companion_id": companion_id,
				"name": String(m["name"]),
				"status": "dismissed",
				"final_approval": app,
				"reason": reason,
			}
			return {
				"ok": true,
				"player_slot": player_slot,
				"companion_id": companion_id,
				"party_size": roster.size(),
			}
	return {"ok": false, "error": "companion_not_in_party", "companion_id": companion_id}


static func _pole_strength(traits: Dictionary, pole: String) -> float:
	match pole:
		"bold":      return maxf(0.0, float(traits.get("bold", 0)))
		"timid":     return maxf(0.0, -float(traits.get("bold", 0)))
		"kind":      return maxf(0.0, float(traits.get("kind", 0)))
		"cruel":     return maxf(0.0, -float(traits.get("kind", 0)))
		"honest":    return maxf(0.0, float(traits.get("honest", 0)))
		"deceitful": return maxf(0.0, -float(traits.get("honest", 0)))
		"greedy":    return maxf(0.0, float(traits.get("greedy", 0)))
		"generous":  return maxf(0.0, -float(traits.get("greedy", 0)))
		"pious":     return maxf(0.0, float(traits.get("pious", 0)))
		"profane":   return maxf(0.0, -float(traits.get("pious", 0)))
		"ambitious": return maxf(0.0, float(traits.get("ambitious", 0)))
		"content":   return maxf(0.0, -float(traits.get("ambitious", 0)))
		"loyal":     return maxf(0.0, float(traits.get("loyal", 0)))
		"fickle":    return maxf(0.0, -float(traits.get("loyal", 0)))
		"hot":       return maxf(0.0, float(traits.get("hot", 0)))
		"calm":      return maxf(0.0, -float(traits.get("hot", 0)))
		_:           return 0.0


func resolve_canonical_deed(deed_kind: String) -> String:
	if _judgement_deeds.has(deed_kind):
		return deed_kind
	if DEED_ALIASES.has(deed_kind):
		return String(DEED_ALIASES[deed_kind])
	if _judgement_deeds.has("deed." + deed_kind):
		return "deed." + deed_kind
	return ""


func _compute_approval_delta(deed_kind: String, traits: Dictionary, magnitude: float) -> Dictionary:
	var canon := resolve_canonical_deed(deed_kind)
	if canon.is_empty():
		return {"ok": false, "error": "unknown deed_kind: %s" % deed_kind}

	var row: Dictionary = _judgement_deeds[canon]
	var j := float(row.get("base", 0))
	var poles: Dictionary = row.get("poles", {})
	for pk_v: Variant in poles.keys():
		var pk := String(pk_v)
		j += float(poles[pk_v]) * (_pole_strength(traits, pk) / 100.0)

	# Contrasting companion nuance built strictly on 8-axis traits (no per-NPC hardcoding!)
	match deed_kind:
		"help_poor":
			j = 10.0 + 42.0 * (_pole_strength(traits, "kind") / 100.0) \
				+ 28.0 * (_pole_strength(traits, "generous") / 100.0) \
				+ 18.0 * (_pole_strength(traits, "pious") / 100.0) \
				- 36.0 * (_pole_strength(traits, "greedy") / 100.0) \
				- 32.0 * (_pole_strength(traits, "cruel") / 100.0)
		"raid_caravan":
			j = -10.0 + 48.0 * (_pole_strength(traits, "greedy") / 100.0) \
				+ 42.0 * (_pole_strength(traits, "cruel") / 100.0) \
				+ 16.0 * (_pole_strength(traits, "deceitful") / 100.0) \
				- 42.0 * (_pole_strength(traits, "kind") / 100.0) \
				- 40.0 * (_pole_strength(traits, "honest") / 100.0) \
				- 18.0 * (_pole_strength(traits, "loyal") / 100.0)
		"burn_granary":
			j = -28.0 + 46.0 * (_pole_strength(traits, "cruel") / 100.0) \
				+ 20.0 * (_pole_strength(traits, "profane") / 100.0) \
				+ 14.0 * (_pole_strength(traits, "hot") / 100.0) \
				- 42.0 * (_pole_strength(traits, "kind") / 100.0) \
				- 22.0 * (_pole_strength(traits, "pious") / 100.0) \
				- 18.0 * (_pole_strength(traits, "honest") / 100.0)
		"steal":
			j = -12.0 + 45.0 * (_pole_strength(traits, "greedy") / 100.0) \
				+ 35.0 * (_pole_strength(traits, "deceitful") / 100.0) \
				- 42.0 * (_pole_strength(traits, "honest") / 100.0) \
				- 20.0 * (_pole_strength(traits, "loyal") / 100.0)
		"bribe":
			j = -8.0 + 40.0 * (_pole_strength(traits, "greedy") / 100.0) \
				+ 30.0 * (_pole_strength(traits, "deceitful") / 100.0) \
				- 45.0 * (_pole_strength(traits, "honest") / 100.0) \
				- 16.0 * (_pole_strength(traits, "loyal") / 100.0)
		"spare_foe":
			j = 6.0 + 44.0 * (_pole_strength(traits, "kind") / 100.0) \
				+ 18.0 * (_pole_strength(traits, "pious") / 100.0) \
				- 42.0 * (_pole_strength(traits, "cruel") / 100.0) \
				- 16.0 * (_pole_strength(traits, "hot") / 100.0)
		_:
			pass

	j = clampf(j, -100.0, 100.0)
	# Hot-tempered companions swing slightly stronger (SIM_CONTRACT §7.1 Hot/Calm)
	var hot_mult := 1.0 + maxf(0.0, float(traits.get("hot", 0))) / 400.0
	var delta := int(round((j / 3.0) * magnitude * hot_mult))
	return {"ok": true, "canonical": canon, "judgement": snappedf(j, 0.01), "delta": delta}


## Apply a player deed to all active companions in player_slot's party; handles loyalty perks, warnings & walkouts.
func apply_deed(player_slot: int, deed_kind: String, magnitude: float = 1.0, context: Dictionary = {}) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not _Rng.is_valid_finite_number(magnitude) or magnitude <= 0.0 or magnitude > 5.0:
		return {"ok": false, "error": "magnitude must be finite in (0, 5]"}

	# Validate deed_kind upfront even if roster is empty
	var probe := _compute_approval_delta(deed_kind, {}, 1.0)
	if not bool(probe["ok"]):
		return probe

	var sdata: Dictionary = _slots[player_slot]
	var roster: Array = sdata["roster"]
	var reactions: Array[Dictionary] = []
	var walkouts: Array[Dictionary] = []
	var newly_loyal: Array[String] = []
	var warned: Array[String] = []
	var keep_roster: Array = []

	for c_v: Variant in roster:
		var m: Dictionary = c_v
		var cid := String(m["companion_id"])
		var prev_app := int(m["approval"])
		var prev_tier := String(m["tier"])
		var calc := _compute_approval_delta(deed_kind, m["traits"] as Dictionary, magnitude)
		var delta := int(calc["delta"])
		var new_app := clampi(prev_app + delta, APPROVAL_MIN, APPROVAL_MAX)
		var new_tier := approval_tier(new_app)

		m["approval"] = new_app
		m["tier"] = new_tier
		m["loyalty_perk_active"] = (new_tier == "loyal")

		var barks: Dictionary = (catalog.get(cid, {}) as Dictionary).get("barks", {})
		var bark := ""
		var event_tag := "reaction"
		if new_tier == "broken":
			bark = String(barks.get("broken", "I'm done following you."))
			event_tag = "walked_out"
		elif new_tier == "loyal" and prev_tier != "loyal":
			bark = String(barks.get("loyal", "You have earned my full loyalty."))
			event_tag = "loyalty_unlocked"
			newly_loyal.append(cid)
		elif new_tier == "strained" and (prev_tier != "strained" or delta < 0):
			bark = String(barks.get("strained", "One more act like that and I walk."))
			event_tag = "warning_bark"
			warned.append(cid)
		elif delta > 0:
			bark = String(barks.get("approve", "Good work."))
		elif delta < 0:
			bark = String(barks.get("disapprove", "I don't care for that."))
		else:
			bark = "Hmph."

		m["last_bark"] = bark
		var rec := {
			"companion_id": cid,
			"name": String(m["name"]),
			"deed_kind": deed_kind,
			"delta": delta,
			"prev_approval": prev_app,
			"approval": new_app,
			"prev_tier": prev_tier,
			"tier": new_tier,
			"loyalty_perk_active": bool(m["loyalty_perk_active"]),
			"event": event_tag,
			"bark": bark,
			"note": String(context.get("note", "")),
		}
		(m["reaction_history"] as Array).append(rec)
		reactions.append(rec)
		(sdata["banter_log"] as Array).append({
			"kind": event_tag,
			"speaker": String(m["name"]),
			"companion_id": cid,
			"deed_kind": deed_kind,
			"delta": delta,
			"line": bark,
		})

		if new_tier == "broken":
			m["status"] = "walked_out"
			m["loyalty_perk_active"] = false
			(sdata["departed"] as Dictionary)[cid] = {
				"companion_id": cid,
				"name": String(m["name"]),
				"status": "walked_out",
				"final_approval": new_app,
				"reason": "broken_approval_on_%s" % deed_kind,
				"walkout_bark": bark,
			}
			walkouts.append({
				"companion_id": cid,
				"name": String(m["name"]),
				"final_approval": new_app,
				"bark": bark,
			})
		else:
			keep_roster.append(m)

	sdata["roster"] = keep_roster
	return {
		"ok": true,
		"player_slot": player_slot,
		"deed_kind": deed_kind,
		"reactions": reactions,
		"newly_loyal": newly_loyal,
		"warned": warned,
		"walkouts": walkouts,
		"party_size": keep_roster.size(),
	}


## Issue a combat or travel order to the whole party or one specific active companion.
func issue_order(player_slot: int, order: String, target_companion_id: String = "") -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not VALID_ORDERS.has(order):
		return {"ok": false, "error": "invalid order: %s" % order}

	var sdata: Dictionary = _slots[player_slot]
	var roster: Array = sdata["roster"]
	if roster.is_empty():
		return {"ok": false, "error": "party_empty"}

	var acks: Array[Dictionary] = []
	if not target_companion_id.is_empty():
		var found := false
		for c_v: Variant in roster:
			var m: Dictionary = c_v
			if String(m["companion_id"]) == target_companion_id:
				found = true
				m["current_order"] = order
				var line := _order_bark(m, order)
				m["last_bark"] = line
				acks.append({"companion_id": target_companion_id, "name": String(m["name"]), "order": order, "bark": line})
				break
		if not found:
			return {"ok": false, "error": "companion_not_in_party", "companion_id": target_companion_id}
	else:
		sdata["last_order"] = order
		for c_v: Variant in roster:
			var m: Dictionary = c_v
			m["current_order"] = order
			var line := _order_bark(m, order)
			m["last_bark"] = line
			acks.append({"companion_id": String(m["companion_id"]), "name": String(m["name"]), "order": order, "bark": line})

	return {
		"ok": true,
		"player_slot": player_slot,
		"order": order,
		"acknowledgments": acks,
	}


static func _order_bark(member: Dictionary, order: String) -> String:
	var tier := String(member["tier"])
	var bold := int((member["traits"] as Dictionary).get("bold", 0))
	match order:
		"charge":
			if bold >= 50:
				return "For glory — forward!" if tier != "strained" else "Fine, I'll charge — watch my back."
			return "Behind you! Keep your shield up!"
		"hold":
			return "Holding ground. Nothing gets past." if tier != "strained" else "Standing fast, though I don't like this spot."
		"follow":
			return "Right on your heel, captain." if tier != "strained" else "I'm following — for now."
		"wait_here":
			return "I'll keep watch here until you call."
		"go_home":
			return "Heading back to the hearth. Mind the roads."
		_:
			return "Understood."


## Deterministic camp banter between two active companions (uses M7Rng, zero global RNG).
func trigger_camp_banter(player_slot: int, camp_tick: int) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not _Rng.is_valid_int(camp_tick) or camp_tick < 0:
		return {"ok": false, "error": "invalid camp_tick"}
	var sdata: Dictionary = _slots[player_slot]
	var roster: Array = sdata["roster"]
	if roster.size() < 2:
		return {"ok": false, "error": "need_at_least_two_companions"}

	var idx_a := _Rng.draw_int_range(world_seed, player_slot + 1, _Rng.STREAM_CNT_TEXT, camp_tick, 0, 0, roster.size() - 1)
	var idx_b := (idx_a + 1 + _Rng.draw_int_range(world_seed, player_slot + 1, _Rng.STREAM_CNT_TEXT, camp_tick, 1, 0, roster.size() - 2)) % roster.size()
	var a: Dictionary = roster[idx_a]
	var b: Dictionary = roster[idx_b]

	var ta: Dictionary = a["traits"]
	var tb: Dictionary = b["traits"]
	var kind_gap := absf(float(ta.get("kind", 0)) - float(tb.get("kind", 0)))
	var honest_gap := absf(float(ta.get("honest", 0)) - float(tb.get("honest", 0)))
	var tone := "friction" if (kind_gap + honest_gap >= 140.0) else "camaraderie"
	var exchange := ""
	if tone == "friction":
		# Ensure the more honourable companion reproaches the more ruthless one
		var score_a := int(ta.get("kind", 0)) + int(ta.get("honest", 0))
		var score_b := int(tb.get("kind", 0)) + int(tb.get("honest", 0))
		var saint: Dictionary = a if score_a >= score_b else b
		var rogue: Dictionary = b if score_a >= score_b else a
		exchange = "%s eyes %s over the fire: 'Keep your fingers off the camp silver.' — %s smirks: 'Relax, saint, I only lift from folk who can afford it.'" % [
			String(saint["name"]), String(rogue["name"]), String(rogue["name"])
		]
	else:
		exchange = "%s shares hot broth with %s: 'Good roads ahead if the captain keeps a steady helm.' — %s nods: 'Aye, I'll take the first watch.'" % [
			String(a["name"]), String(b["name"]), String(b["name"])
		]

	var entry := {
		"kind": "camp_banter",
		"camp_tick": camp_tick,
		"speaker_a": String(a["name"]),
		"speaker_b": String(b["name"]),
		"tone": tone,
		"line": exchange,
	}
	(sdata["banter_log"] as Array).append(entry)
	return {"ok": true, "banter": entry}


func get_party(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not has_slot(player_slot):
		return out
	for m_v: Variant in (_slots[player_slot]["roster"] as Array):
		out.append((m_v as Dictionary).duplicate(true))
	return out


func get_companion(player_slot: int, companion_id: String) -> Dictionary:
	if not has_slot(player_slot):
		return {}
	for m_v: Variant in (_slots[player_slot]["roster"] as Array):
		if String((m_v as Dictionary)["companion_id"]) == companion_id:
			return (m_v as Dictionary).duplicate(true)
	return {}


func get_departed(player_slot: int) -> Dictionary:
	if not has_slot(player_slot):
		return {}
	return (_slots[player_slot]["departed"] as Dictionary).duplicate(true)


func get_active_loyalty_perks(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not has_slot(player_slot):
		return out
	for m_v: Variant in (_slots[player_slot]["roster"] as Array):
		var m: Dictionary = m_v
		if bool(m.get("loyalty_perk_active", false)):
			var lp: Dictionary = (m["loyalty_perk"] as Dictionary).duplicate(true)
			lp["companion_id"] = String(m["companion_id"])
			lp["companion_name"] = String(m["name"])
			out.append(lp)
	return out


func get_banter_log(player_slot: int) -> Array:
	if not has_slot(player_slot):
		return []
	return (_slots[player_slot]["banter_log"] as Array).duplicate(true)


func slot_hash(player_slot: int) -> String:
	if not has_slot(player_slot):
		return ""
	return _Rng.to_hex64(_Rng.hash_variant(_slots[player_slot]))


func state_hash() -> String:
	return _Rng.to_hex64(_Rng.hash_variant(to_dict(false)))


func to_dict(include_checksum: bool = true) -> Dictionary:
	var slots_out: Dictionary = {}
	for sid: int in active_slots():
		var sd: Dictionary = (_slots[sid] as Dictionary).duplicate(true)
		sd.erase("player_slot")
		sd["player_slot_hex"] = _Rng.to_hex64(sid)
		var enc_roster: Array = []
		for m_v: Variant in sd["roster"]:
			var md: Dictionary = (m_v as Dictionary).duplicate(true)
			md["person_id_hex"] = _Rng.to_hex64(int(md["person_id"]))
			md.erase("person_id")
			enc_roster.append(md)
		sd["roster"] = enc_roster
		var enc_banter: Array = []
		for b_v: Variant in sd["banter_log"]:
			var bd: Dictionary = (b_v as Dictionary).duplicate(true)
			if bd.has("camp_tick"):
				bd["camp_tick_hex"] = _Rng.to_hex64(int(bd["camp_tick"]))
				bd.erase("camp_tick")
			enc_banter.append(bd)
		sd["banter_log"] = enc_banter
		slots_out[str(sid)] = sd
	var snap := {
		"format": FORMAT_TAG,
		"version": FORMAT_VERSION,
		"world_seed_hex": _Rng.to_hex64(world_seed),
		"companion_cap": companion_cap,
		"slots": slots_out,
	}
	if include_checksum:
		snap["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(snap))
	return snap


func from_dict(snap: Variant, require_checksum: bool = false) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "companion snapshot must be a Dictionary"}
	var d: Dictionary = snap
	if not (d.get("format") is String) or String(d["format"]) != FORMAT_TAG or not _Rng.is_valid_int(d.get("version")) or int(d["version"]) != FORMAT_VERSION:
		return {"ok": false, "error": "incompatible companion_party snapshot format/version"}

	if require_checksum or d.has("state_hash_hex"):
		if not (d.get("state_hash_hex") is String):
			return {"ok": false, "error": "companion_party state_hash_hex must be String"}
		var claimed := String(d["state_hash_hex"])
		var cp := d.duplicate(true)
		cp.erase("state_hash_hex")
		if claimed != _Rng.to_hex64(_Rng.hash_variant(cp)):
			return {"ok": false, "error": "companion_party checksum mismatch"}

	var ws := _Rng.from_hex64(d.get("world_seed_hex", ""))
	if not bool(ws["ok"]):
		return {"ok": false, "error": "invalid world_seed_hex in companion_party"}
	if not _Rng.is_valid_int(d.get("companion_cap")) or int(d["companion_cap"]) < 0 or int(d["companion_cap"]) > MAX_PARTY_SIZE:
		return {"ok": false, "error": "invalid companion_cap"}
	if not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing slots in companion_party"}

	var cap_val := int(d["companion_cap"])
	var parsed_slots: Dictionary = {}
	var raw_s: Dictionary = d["slots"]
	for sk: Variant in raw_s.keys():
		var pk := _Rng.parse_slot_key(sk)
		if not bool(pk["ok"]):
			return {"ok": false, "error": String(pk["error"])}
		var slot_id := int(pk["slot"])
		var sv: Variant = raw_s[sk]
		if not (sv is Dictionary):
			return {"ok": false, "error": "companion slot must be a Dictionary"}
		var sd: Dictionary = sv
		if sd.has("player_slot_hex"):
			var hx := _Rng.from_hex64(sd["player_slot_hex"])
			if not bool(hx["ok"]) or int(hx["value"]) < 0 or int(hx["value"]) != slot_id:
				return {"ok": false, "error": "invalid or mismatched player_slot_hex"}
		if parsed_slots.has(slot_id):
			return {"ok": false, "error": "duplicate slot_id %d in companion_party" % slot_id}
		if not (sd.get("roster") is Array) or not (sd.get("departed") is Dictionary) or not (sd.get("banter_log") is Array):
			return {"ok": false, "error": "malformed slot companion arrays"}
		var raw_roster: Array = sd["roster"]
		if raw_roster.size() > cap_val:
			return {"ok": false, "error": "roster exceeds companion_cap (%d > %d)" % [raw_roster.size(), cap_val]}
		var seen_ids: Dictionary = {}
		var clean_roster: Array = []
		for mv: Variant in raw_roster:
			if not (mv is Dictionary):
				return {"ok": false, "error": "malformed companion entry"}
			var m: Dictionary = (mv as Dictionary).duplicate(true)
			if not (m.get("companion_id") is String):
				return {"ok": false, "error": "companion_id must be String"}
			var cid := String(m["companion_id"])
			if cid.is_empty() or not catalog.has(cid) or seen_ids.has(cid):
				return {"ok": false, "error": "invalid or duplicate companion_id: %s" % cid}
			seen_ids[cid] = true
			if not _Rng.is_valid_int(m.get("approval")):
				return {"ok": false, "error": "invalid companion approval"}
			var app := int(m["approval"])
			if app < APPROVAL_MIN or app > APPROVAL_MAX or app <= BROKEN_THRESHOLD:
				return {"ok": false, "error": "invalid active companion approval: %d" % app}
			if not (m.get("current_order") is String) or not VALID_ORDERS.has(String(m["current_order"])):
				return {"ok": false, "error": "invalid companion current_order: %s" % str(m.get("current_order", ""))}
			var pid_val := 0
			if m.has("person_id_hex"):
				var phx := _Rng.from_hex64(m["person_id_hex"])
				if not bool(phx["ok"]):
					return {"ok": false, "error": "invalid person_id_hex"}
				pid_val = int(phx["value"])
			elif m.has("person_id"):
				if not _Rng.is_valid_int(m["person_id"]):
					return {"ok": false, "error": "invalid person_id"}
				pid_val = int(m["person_id"])
			m.erase("person_id_hex")
			m["person_id"] = pid_val
			m["approval"] = app
			m["tier"] = approval_tier(app)
			m["loyalty_perk_active"] = (app >= LOYAL_THRESHOLD)
			if not (m.get("traits") is Dictionary) or not (m.get("loyalty_perk") is Dictionary):
				return {"ok": false, "error": "companion missing traits or loyalty_perk"}
			var ct: Dictionary = {}
			for ax: String in TRAIT_AXES:
				var tv: Variant = (m["traits"] as Dictionary).get(ax, 0)
				if not _Rng.is_valid_int(tv) or int(tv) < -100 or int(tv) > 100:
					return {"ok": false, "error": "invalid companion trait %s" % ax}
				ct[ax] = int(tv)
			m["traits"] = ct
			if m.has("reaction_history"):
				if not (m["reaction_history"] is Array):
					return {"ok": false, "error": "reaction_history must be Array"}
				var crh: Array = []
				for rv: Variant in m["reaction_history"]:
					if not (rv is Dictionary):
						return {"ok": false, "error": "malformed reaction_history entry"}
					var rd: Dictionary = (rv as Dictionary).duplicate(true)
					for ik: String in ["delta", "prev_approval", "approval"]:
						if rd.has(ik):
							if not _Rng.is_valid_int(rd[ik]):
								return {"ok": false, "error": "invalid int field %s in reaction_history" % ik}
							rd[ik] = int(rd[ik])
					crh.append(rd)
				m["reaction_history"] = crh
			else:
				m["reaction_history"] = []
			clean_roster.append(m)

		var clean_dep: Dictionary = {}
		for dk: Variant in (sd["departed"] as Dictionary).keys():
			if not (dk is String):
				return {"ok": false, "error": "departed key must be String"}
			var dcid := String(dk)
			if not catalog.has(dcid):
				return {"ok": false, "error": "unknown departed companion_id: %s" % dcid}
			if seen_ids.has(dcid):
				return {"ok": false, "error": "companion %s cannot be both active and departed" % dcid}
			var dv: Variant = (sd["departed"] as Dictionary)[dk]
			if not (dv is Dictionary):
				return {"ok": false, "error": "malformed departed entry"}
			var dd: Dictionary = (dv as Dictionary).duplicate(true)
			if not (dd.get("status") is String) or not (String(dd["status"]) in ["dismissed", "walked_out"]):
				return {"ok": false, "error": "invalid departed status for %s" % dcid}
			if not _Rng.is_valid_int(dd.get("final_approval", 0)):
				return {"ok": false, "error": "invalid departed final_approval"}
			var fa := int(dd.get("final_approval", 0))
			if fa < APPROVAL_MIN or fa > APPROVAL_MAX:
				return {"ok": false, "error": "out-of-range departed final_approval"}
			dd["final_approval"] = fa
			clean_dep[dcid] = dd

		var clean_bl: Array = []
		for bv: Variant in sd["banter_log"]:
			if not (bv is Dictionary):
				return {"ok": false, "error": "malformed banter_log entry"}
			var bd: Dictionary = (bv as Dictionary).duplicate(true)
			if bd.has("camp_tick_hex"):
				var cthx := _Rng.from_hex64(bd["camp_tick_hex"])
				if not bool(cthx["ok"]) or int(cthx["value"]) < 0:
					return {"ok": false, "error": "invalid camp_tick_hex in banter_log"}
				bd.erase("camp_tick_hex")
				bd["camp_tick"] = int(cthx["value"])
			elif bd.has("camp_tick"):
				if not _Rng.is_valid_int(bd["camp_tick"]) or int(bd["camp_tick"]) < 0:
					return {"ok": false, "error": "invalid camp_tick in banter_log"}
				bd["camp_tick"] = int(bd["camp_tick"])
			if bd.has("delta"):
				if not _Rng.is_valid_int(bd["delta"]):
					return {"ok": false, "error": "invalid delta in banter_log"}
				bd["delta"] = int(bd["delta"])
			clean_bl.append(bd)

		if not (sd.get("last_order", "follow") is String) or not VALID_ORDERS.has(String(sd.get("last_order", "follow"))):
			return {"ok": false, "error": "invalid last_order: %s" % str(sd.get("last_order", ""))}
		var lo := String(sd.get("last_order", "follow"))

		parsed_slots[slot_id] = {
			"player_slot": slot_id,
			"roster": clean_roster,
			"departed": clean_dep,
			"banter_log": clean_bl,
			"last_order": lo,
		}

	# Atomic swap
	world_seed = int(ws["value"])
	companion_cap = cap_val
	_slots = parsed_slots
	return {"ok": true}

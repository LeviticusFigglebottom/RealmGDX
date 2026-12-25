class_name CompanionParty
extends RefCounted
## Integrated Companions With Approval — Party of 4 (Step 5 / M7).
## - Per-slot companion roster strictly capped at MAX_PARTY_SIZE = 4 (schema: player.companion_cap)
## - 8-axis Chronicle personality traits (SIM_CONTRACT §7.1: bold, kind, honest, greedy, pious, ambitious, loyal, hot)
## - Canonical deed approval computed deterministically from data/dialogue/deed_surfacing.json + trait poles
## - Approval thresholds: loyal (>= 70 -> loyalty perk bonus), strained (<= -20 -> warning bark),
##   broken (<= -60 -> companion walks out / leaves party)
## - Live Chronicle notable binding (64-bit PersonIds + real 8-axis traits) & NoticeFeed surfacing
## Strictly MULTIPLAYER_READY.md compliant: zero player singletons, zero raw RNG, lossless $i64 JSON.

const SCHEMA_VERSION := 1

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

## What a sworn notable's oath gives (their catalogue row is made by bind_chronicle and saved, so the words are read here).
const SWORN_DESC := "With them near, your blows break a foe's footing about a seventh sooner."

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
var knob_companion_death: bool = true
var notice_feed: NoticeFeed = null
var _judgement_deeds: Dictionary = {}
var _default_ids: Dictionary = {}       # companion_id -> true (for separating Chronicle extra catalog on save)
var catalog: Dictionary = {}            # companion_id -> template Dictionary
var _slots: Dictionary = {}             # player_slot (0..254) -> {player_slot, roster, departed, banter_log, last_order[, earned]}
## Audit 1 item 7 (cloud X): the host's terms for a recruit. (player_slot, companion_id) -> {ok, error}; refused
## recruits are not taken on. The walked valley sets it (ValleyCompanionLife: a companion is asked in person, and only
## when their terms are met), so every way to recruit (the card, the Realm Ledger's verb) keeps one rule. Unset: no terms.
var recruit_gate: Callable = Callable()


func _init(seed_val: int = 1) -> void:
	world_seed = seed_val
	_load_data()
	_init_default_catalog()


static func _is_valid_finite_number(v: Variant) -> bool:
	if v is bool:
		return false
	if v is int:
		return true
	if v is float:
		return is_finite(float(v))
	return false


static func _is_valid_int(v: Variant) -> bool:
	if v is bool:
		return false
	if v is int:
		return true
	if v is float:
		var f := float(v)
		return is_finite(f) and absf(f - round(f)) < 1e-9 and absf(f) <= float(RealmRng.MAX_JSON_SAFE_INT)
	return false


static func is_valid_slot(v: Variant) -> bool:
	if not _is_valid_int(v):
		return false
	var s := int(v)
	return s >= 0 and s < SaveGame.SHARED_SECTION


static func _parse_slot_key(k: Variant) -> Dictionary:
	if not (k is String or k is StringName or k is int) or k is bool:
		return {"ok": false, "slot": -1, "error": "slot key must be String or int"}
	var s := str(k)
	if s.is_empty() or s != s.strip_edges() or (s.length() > 1 and s.unicode_at(0) == 48) or s.length() > 3:
		return {"ok": false, "slot": -1, "error": "invalid slot key: %s" % s}
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 48 or c > 57:
			return {"ok": false, "slot": -1, "error": "non-digit slot key: %s" % s}
	var val := s.to_int()
	if val < 0 or val >= SaveGame.SHARED_SECTION or str(val) != s:
		return {"ok": false, "slot": -1, "error": "slot key out of range: %s" % s}
	return {"ok": true, "slot": val, "error": ""}


func _load_data() -> void:
	_judgement_deeds.clear()
	var raw: Variant = DataRoot.load_json("dialogue/deed_surfacing.json")
	if raw is Dictionary:
		var j: Variant = (raw as Dictionary).get("judgement")
		if j is Dictionary and (j as Dictionary).get("deeds") is Dictionary:
			_judgement_deeds = ((j as Dictionary)["deeds"] as Dictionary).duplicate(true)
	var sch: Variant = DataRoot.load_json("config/schema.json")
	if sch is Dictionary and (sch as Dictionary).get("knobs") is Array:
		for kb_v: Variant in (sch as Dictionary)["knobs"]:
			if not (kb_v is Dictionary):
				continue
			var kb_key := String((kb_v as Dictionary).get("key", ""))
			if kb_key == "player.companion_cap" and _is_valid_int((kb_v as Dictionary).get("default")):
				companion_cap = clampi(int((kb_v as Dictionary)["default"]), 0, MAX_PARTY_SIZE)
			elif kb_key == "player.companion_death":
				knob_companion_death = bool((kb_v as Dictionary).get("default", true))


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("player.companion_cap") and _is_valid_int(overrides["player.companion_cap"]):
		companion_cap = clampi(int(overrides["player.companion_cap"]), 0, MAX_PARTY_SIZE)
	if overrides.has("player.companion_death"):
		knob_companion_death = bool(overrides["player.companion_death"])


func _init_default_catalog() -> void:
	catalog.clear()
	_default_ids.clear()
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
			"loyalty_perk": {"id": "shield_oath", "name": "Shield Oath", "desc": "With Alden near, a blow you block costs you about a seventh less stamina.", "block_stamina_mult": 0.85},
			"barks": {
				"loyal": ["My blade and my name are yours until the last watch falls.", "I would ride into any fire beside you now.", "My vow-book has one more name in it. Yours.", "Command me. I am yours to the end."],
				"strained": ["Tread lightly, friend. One more dishonourable act and I ride alone.", "My oath strains, friend. Do not break it.", "I pray tonight for both of us. Mostly for you.", "One more stain and my vow-book closes."],
				"broken": ["Enough! I swore an oath to protect folk, not butcher them. We are finished.", "I will not ride with you another league. Farewell.", "My oath was to the realm's folk, not to you. We are done.", "I strike your name from my book. Go your way."],
				"approve": ["Well struck — that is how folk of honour act.", "That was honest work.", "The saints saw that. So did I.", "Well done. My oath sits lighter."],
				"disapprove": ["You stain both our names with work like that.", "That was beneath us both.", "There is no honour in that.", "I will pray for whoever paid for that."],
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
			"loyalty_perk": {"id": "cutthroat_flank", "name": "Cutthroat Flank", "desc": "With Vespera near, a short blade in a foe's back bites a quarter deeper, and you find a fifth more coin on the fallen.", "backstab_bonus": 0.25, "loot_coin_mult": 1.20},
			"barks": {
				"loyal": ["Heh. You play the game sharper than any guild-boss. Count me in for the big scores.", "You're the sharpest captain I've had. I'm staying.", "My blade's yours, captain. Don't make it soppy.", "Partners, then. Proper ones."],
				"strained": ["Keep handing out charity like a soft-headed priest and I'll find a sharper crew.", "You're making me poor, captain. I don't like poor.", "Another kindness like that and I'm gone.", "I can find a crew that likes money. Remember that."],
				"broken": ["You're bleeding silver and wasting my blade. I'm taking my share and vanishing.", "I'm off. Don't bother counting the purse.", "You're no captain of mine. I'm gone by morning.", "Too soft by half. Find another blade."],
				"approve": ["Now that's a payday! Quick hands and fewer witnesses.", "That's a payday.", "Now you're thinking like me.", "Quick and quiet. Lovely."],
				"disapprove": ["Ugh. Soft hearts die poor, captain.", "Charity. How very poor of you.", "We could have kept that, you know.", "Soft hearts and empty purses, captain."],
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
			"loyalty_perk": {"id": "iron_formation", "name": "Iron Formation", "desc": "With Bram near, a blow that lands on you shakes your footing a quarter less.", "stagger_resist_add": 0.25},
			"barks": {
				"loyal": ["You hold the line, I hold the flank. Nothing breaks this square.", "I'd stand in any line with you, and hold it.", "You've my pole and my word. Both are good.", "The square stands with you. Always."],
				"strained": ["A soldier follows orders, not arsonists. Mind your footing.", "I've seen captains go bad. Don't be one.", "Mind yourself. A soldier has limits.", "One more like that and I march alone."],
				"broken": ["No banner of mine marches under treachery. Keep your silver.", "I'm done. I'll find a line that's honest.", "No more. I'll not hold your flank.", "This square breaks here. Goodbye."],
				"approve": ["Solid work. The line holds.", "Good work. Steady.", "That's how it's done.", "The line holds better for that."],
				"disapprove": ["That's bad discipline and worse honour.", "Bad business, that.", "No soldier's work, that.", "I'll not stand for that twice."],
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
			"loyalty_perk": {"id": "sanctuary_poultice", "name": "Sanctuary Poultice", "desc": "With Maren near, your stamina comes back nearly a fifth faster.", "stamina_regen_mult": 1.18},
			"barks": {
				"loyal": ["Mercy walked with us today. As long as you mend more than you break, I stay.", "I'll walk with you wherever the road goes.", "You mend more than you break. I'm staying.", "Bless you. I'm with you to the end."],
				"strained": ["My hands are for healing, not cleaning ash off innocent thresholds.", "I'm frightened of what you're becoming.", "Please. No more cruelty.", "I can't keep mending what you break."],
				"broken": ["May the bells forgive you — I cannot walk another league beside cruelty.", "I must go. I can't watch this any more.", "I'll pray for you. I can't walk with you.", "Goodbye. I hope you find mercy again."],
				"approve": ["Bless you. Folk will remember that kindness when winter bites.", "That was kind. Thank you.", "Bless you for that.", "There. The world's a little mended."],
				"disapprove": ["Please... there was no need for that cruelty.", "That was cruel.", "Someone will be hurting for that.", "Please don't do that again."],
			},
		},
		{
			"companion_id": "comp_torin",
			"person_id": 72057594037928005,
			"name": "Torin Fairley",
			"archetype": "pragmatic_ranger",
			"weapon_family": "ranged",
			"quirk": "counts crow flights before setting camp",
			"initial_approval": 20,
			"traits": {"bold": 45, "kind": 15, "honest": 20, "greedy": 30, "pious": -15, "ambitious": 25, "loyal": 40, "hot": -40},
			"loyalty_perk": {"id": "fletcher_eye", "name": "Fletcher's Eye", "desc": "With Torin near, you draw a bow about a seventh faster.", "draw_speed_mult": 1.15},
			"barks": {
				"loyal": ["Best trail partner I've had in ten winters. My quiver's yours.", "You've a good head on the trail. I'm staying.", "Quiver's yours. That's all I'll say.", "We work well, you and I."],
				"strained": ["You're drawing too much heat on our tracks.", "Too many eyes on us now.", "You're leaving tracks a child could follow.", "Keep this up and I'm gone."],
				"broken": ["Trail's gone sour. I'm fading back into the pines.", "I'm off. Don't follow.", "Trail ends here for us.", "Too much heat. I'm going alone."],
				"approve": ["Clean move. Keeps us breathing.", "Good. Less trouble behind us.", "Sensible.", "That'll keep folk friendly."],
				"disapprove": ["Messy. That'll bring the watch down on us.", "Messy.", "That's trouble on our tracks.", "Folk will remember that. Not well."],
			},
		},
		{
			"companion_id": "comp_hilda",
			"person_id": 72057594037928006,
			"name": "Hilda Brennick",
			"archetype": "fierce_shieldmaiden",
			"weapon_family": "heavy",
			"quirk": "carves notches on her axe haft after tough fights",
			"initial_approval": 20,
			"traits": {"bold": 80, "kind": 35, "honest": 45, "greedy": -15, "pious": 30, "ambitious": 30, "loyal": 75, "hot": 65},
			"loyalty_perk": {"id": "axe_surge", "name": "Axe Surge", "desc": "With Hilda near, your blows with a heavy weapon break a foe's footing a fifth sooner.", "poise_break_add": 0.20, "with_family": "heavy"},
			"barks": {
				"loyal": ["Ha! Now you fight like a jarl! Lead on!", "My axe is yours till the end.", "Now there's a captain worth following.", "I'll carve your name on the haft."],
				"strained": ["Watch yourself — cowardice and treachery make my axe itch.", "Watch yourself. My temper's short.", "Cowardice makes my axe itch.", "Once more and we'll have words. Loud ones."],
				"broken": ["I'll not swing beside a snake! Find another shield.", "I'm done with you. Find another axe.", "No more. I fight for better than you.", "I'll not swing beside you again."],
				"approve": ["Hah! That had backbone!", "That had backbone.", "Good. Plainly done.", "There's a heart in you after all."],
				"disapprove": ["Weak work. Not my kind of fight.", "Weak work.", "No glory in that.", "That turned my stomach."],
			},
		},
	]
	for d: Dictionary in defs:
		var cid := String(d["companion_id"])
		catalog[cid] = d
		_default_ids[cid] = true


## Bind live Chronicle notables (exact 64-bit PersonIds & 8-axis traits) into the recruitable catalog.
func bind_chronicle(chronicle: Object, limit: int = 12) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_notables"):
		return {"ok": false, "error": "invalid Chronicle object", "bound_ids": []}
	var notables: Array = chronicle.call(&"get_notables", maxi(1, limit))
	var bound_ids: Array[String] = []
	var fams := WeaponSkills.CANONICAL_FAMILIES
	for n_v: Variant in notables:
		if not (n_v is Dictionary):
			continue
		var n: Dictionary = n_v
		var pid := int(n.get("id", 0))
		if pid <= 0:
			continue
		var cid := "chron_person_%s" % RealmRng.to_hex64(pid)
		var traits_dict: Dictionary = {}
		var raw_t: Variant = n.get("traits", PackedInt32Array())
		for i in TRAIT_AXES.size():
			var tv := 0
			if raw_t is PackedInt32Array and i < (raw_t as PackedInt32Array).size():
				tv = clampi(int((raw_t as PackedInt32Array)[i]), -100, 100)
			elif raw_t is Array and i < (raw_t as Array).size():
				tv = clampi(int((raw_t as Array)[i]), -100, 100)
			traits_dict[TRAIT_AXES[i]] = tv
		var wf := String(RealmRng.pick_from(fams, world_seed, pid, RealmRng.STREAM_GEN_SKILLS, 0, 0))
		var role := String(n.get("role", "notable"))
		var nm := String(n.get("name", "Notable %d" % pid))
		catalog[cid] = {
			"companion_id": cid,
			"person_id": pid,
			"name": nm,
			"archetype": role,
			"weapon_family": wf,
			"quirk": "sworn notable of the realm (%s)" % role,
			"initial_approval": 20,
			"traits": traits_dict,
			"loyalty_perk": {
				"id": "sworn_%s" % RealmRng.to_hex64(pid),
				"name": "%s's Oath" % nm,
				"desc": SWORN_DESC,
				"poise_break_add": 0.15,
			},
			"barks": {
				"loyal": ["You have proven yourself across the realm. My oath stands with you.", "I am with you, whatever comes.", "My name goes with yours, gladly.", "You have my trust."],
				"strained": ["Folk are talking — watch the path you walk.", "People talk. Mind what they say.", "I am not easy about this.", "Think before you do that again."],
				"broken": ["I cannot lend my name to such deeds. Farewell.", "I am leaving. I wish you well, mostly.", "Our roads part here.", "I cannot stay. Farewell."],
				"approve": ["Well done.", "That was decently done.", "Folk will speak well of that.", "Good. That sits well with me."],
				"disapprove": ["That will not sit well with folk.", "I'd rather you hadn't.", "That was poorly done.", "Folk will talk, and not kindly."],
			},
		}
		bound_ids.append(cid)
	return {"ok": true, "bound_count": bound_ids.size(), "bound_ids": bound_ids}


func register_slot(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot"}
	if _slots.has(player_slot):
		return {"ok": false, "error": "player_slot already registered"}
	_slots[player_slot] = {
		"player_slot": player_slot,
		"roster": [],
		"departed": {},
		"banter_log": [],
		"last_order": "follow",
	}
	return {"ok": true, "player_slot": player_slot}


func unregister_slot(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {"ok": false, "error": "unknown player_slot"}
	_slots.erase(player_slot)
	return {"ok": true, "player_slot": player_slot}


func has_slot(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and _slots.has(player_slot)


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


func recruit_companion(player_slot: int, companion_id: String, tick: int = 0) -> Dictionary:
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
	if dep.has(companion_id):
		var dep_status := String((dep[companion_id] as Dictionary).get("status", ""))
		if dep_status == "walked_out":
			return {"ok": false, "error": "companion_walked_out_refuses_rejoin", "companion_id": companion_id}
		if dep_status == "dead":
			return {"ok": false, "error": "companion_dead_cannot_rejoin", "companion_id": companion_id}

	if roster.size() >= companion_cap:
		return {
			"ok": false,
			"error": "party_full",
			"max_party_size": companion_cap,
			"current_size": roster.size(),
		}
	if recruit_gate.is_valid():
		var g: Variant = recruit_gate.call(player_slot, companion_id)
		if g is Dictionary and not bool((g as Dictionary).get("ok", false)):
			return {"ok": false, "error": String((g as Dictionary).get("error", "terms_unmet")), "companion_id": companion_id}

	var tpl: Dictionary = catalog[companion_id]
	var init_app := int(tpl.get("initial_approval", 20))
	var back_deeds: Dictionary = {}
	if dep.has(companion_id):
		# Sent away and asked back the same day: what they already judged today stays judged.
		back_deeds = ((dep[companion_id] as Dictionary).get("deeds_today", {}) as Dictionary).duplicate(true)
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
	if not back_deeds.is_empty():
		member["deeds_today"] = back_deeds
	roster.append(member)

	if notice_feed != null and notice_feed.has_slot(player_slot):
		notice_feed.push_deed(player_slot, "deed.Recruit", {
			"is_actor": true,
			"player_caused": true,
			"importance": 0.65,
			"tick": tick,
			"text": "%s joins your band." % String(member["name"]),
		})

	return {
		"ok": true,
		"player_slot": player_slot,
		"companion": member.duplicate(true),
		"party_size": roster.size(),
		"max_party_size": companion_cap,
	}


## `status` "walked_out": they left on their own account (a betrayal) and do not come back for the asking.
func dismiss_companion(player_slot: int, companion_id: String, reason: String = "dismissed_by_player", status: String = "dismissed") -> Dictionary:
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
				"status": status if status == "walked_out" else "dismissed",
				"final_approval": app,
				"reason": reason,
			}
			if m.has("deeds_today"):
				((sdata["departed"] as Dictionary)[companion_id] as Dictionary)["deeds_today"] = (m["deeds_today"] as Dictionary).duplicate(true)
			return {
				"ok": true,
				"player_slot": player_slot,
				"companion_id": companion_id,
				"party_size": roster.size(),
			}
	return {"ok": false, "error": "companion_not_in_party", "companion_id": companion_id}


func resolve_companion_defeat(player_slot: int, companion_id: String, tick: int = 0, lethal_blow: bool = true) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not _is_valid_int(tick) or tick < 0:
		return {"ok": false, "error": "invalid tick"}
	var sdata: Dictionary = _slots[player_slot]
	var roster: Array = sdata["roster"]
	for i in roster.size():
		var m: Dictionary = roster[i]
		if String(m["companion_id"]) != companion_id:
			continue
		var cname := String(m["name"])
		var is_fatal := knob_companion_death and lethal_blow
		if is_fatal:
			var app := int(m["approval"])
			m["status"] = "dead"
			m["loyalty_perk_active"] = false
			roster.remove_at(i)
			(sdata["departed"] as Dictionary)[companion_id] = {
				"companion_id": companion_id,
				"name": cname,
				"status": "dead",
				"final_approval": app,
				"reason": "fallen_in_defeat",
				"fallen_tick": tick,
			}
			(sdata["banter_log"] as Array).append({
				"kind": "companion_fallen",
				"speaker": cname,
				"companion_id": companion_id,
				"status": "dead",
				"camp_tick": tick,
				"line": "%s has fallen." % cname,
			})
			return {
				"ok": true,
				"player_slot": player_slot,
				"companion_id": companion_id,
				"name": cname,
				"status": "dead",
				"died": true,
				"survived": false,
				"recovery_days": 0,
				"in_party": false,
				"party_size": roster.size(),
				"tick": tick,
			}
		var rec_days := 3 if lethal_blow else 1
		m["status"] = "wounded"
		m["wounded"] = true
		m["recovery_days"] = maxi(int(m.get("recovery_days", 0)), rec_days)
		m["injury_state"] = "downed_recovering"
		m["downed_tick"] = tick
		(sdata["banter_log"] as Array).append({
			"kind": "companion_wounded",
			"speaker": cname,
			"companion_id": companion_id,
			"status": "wounded",
			"camp_tick": tick,
			"line": "%s was downed and needs %d days to recover." % [cname, int(m["recovery_days"])],
		})
		return {
			"ok": true,
			"player_slot": player_slot,
			"companion_id": companion_id,
			"name": cname,
			"status": "wounded",
			"died": false,
			"survived": true,
			"recovery_days": int(m["recovery_days"]),
			"injury_state": String(m["injury_state"]),
			"in_party": true,
			"party_size": roster.size(),
			"tick": tick,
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
	var hot_mult := 1.0 + maxf(0.0, float(traits.get("hot", 0))) / 400.0
	var delta := int(round((j / 3.0) * magnitude * hot_mult))
	return {"ok": true, "canonical": canon, "judgement": snappedf(j, 0.01), "delta": delta}


## One of a companion's barks for `key`: a pool (Array, docs/cloud/x/VOICE.md: four lines or more) is taken in turn
## by how many reactions the member has had, so a line does not come back at once; a String (an older save's
## Chronicle notable) is said as it is. No RNG.
static func _bark_line(barks: Dictionary, key: String, fallback: String, member: Dictionary) -> String:
	var v: Variant = barks.get(key, fallback)
	if v is Array:
		var a: Array = v
		return String(a[(member.get("reaction_history", []) as Array).size() % a.size()]) if not a.is_empty() else fallback
	return String(v)


## The catalogue's perk of a member: its words and numbers as they are today (a roster in an old save keeps a copy with
## words that were never true). `saved` answers for someone the catalogue does not know.
func perk_of(companion_id: String, saved: Dictionary = {}) -> Dictionary:
	var lp: Dictionary = ((catalog.get(companion_id, {}) as Dictionary).get("loyalty_perk", saved) as Dictionary).duplicate(true)
	if String(lp.get("id", "")).begins_with("sworn_"):
		lp["desc"] = SWORN_DESC
	return lp


func _view(m: Dictionary) -> Dictionary:
	var out := m.duplicate(true)
	out["loyalty_perk"] = perk_of(String(m["companion_id"]), m.get("loyalty_perk", {}))
	return out


## The game day of a deed, from the tick its caller gives (-1: none given, and no daily bound).
static func _day_of(context: Dictionary) -> int:
	var tk: Variant = context.get("tick")
	return int(tk) / 1440 if _is_valid_int(tk) and int(tk) >= 0 else -1


## A deed judged by every companion of the slot. With `context.tick` a deed they approve of counts once a day of its
## kind for each of them (two gifts of grain in one hour are one kindness); what they dislike counts every time. Those
## who had already counted it are named in "repeats".
func apply_deed(player_slot: int, deed_kind: String, magnitude: float = 1.0, context: Dictionary = {}) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not _is_valid_finite_number(magnitude) or magnitude <= 0.0 or magnitude > 5.0:
		return {"ok": false, "error": "magnitude must be finite in (0, 5]"}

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
	var repeats: Array[String] = []
	var day := _day_of(context)

	for c_v: Variant in roster:
		var m: Dictionary = c_v
		var cid := String(m["companion_id"])
		var prev_app := int(m["approval"])
		var prev_tier := String(m["tier"])
		var calc := _compute_approval_delta(deed_kind, m["traits"] as Dictionary, magnitude)
		var delta := int(calc["delta"])
		if day >= 0 and delta > 0:
			var td: Dictionary = m.get("deeds_today", {})
			if int(td.get("day", -1)) != day:
				td = {"day": day, "kinds": []}
			if (td["kinds"] as Array).has(String(calc["canonical"])):
				repeats.append(String(m["name"]))
				keep_roster.append(m)
				continue
			(td["kinds"] as Array).append(String(calc["canonical"]))
			m["deeds_today"] = td
		var new_app := clampi(prev_app + delta, APPROVAL_MIN, APPROVAL_MAX)
		var new_tier := approval_tier(new_app)

		m["approval"] = new_app
		m["tier"] = new_tier
		m["loyalty_perk_active"] = (new_tier == "loyal")

		var barks: Dictionary = (catalog.get(cid, {}) as Dictionary).get("barks", {})
		var bark := ""
		var event_tag := "reaction"
		if new_tier == "broken":
			bark = _bark_line(barks, "broken", "I'm done following you.", m)
			event_tag = "walked_out"
		elif new_tier == "loyal" and prev_tier != "loyal":
			bark = _bark_line(barks, "loyal", "You have earned my full loyalty.", m)
			event_tag = "loyalty_unlocked"
			newly_loyal.append(cid)
		elif new_tier == "strained" and (prev_tier != "strained" or delta < 0):
			bark = _bark_line(barks, "strained", "One more act like that and I walk.", m)
			event_tag = "warning_bark"
			warned.append(cid)
		elif delta > 0:
			bark = _bark_line(barks, "approve", "Good work.", m)
		elif delta < 0:
			bark = _bark_line(barks, "disapprove", "I don't care for that.", m)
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
		"repeats": repeats,
		"party_size": keep_roster.size(),
	}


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


## Deterministic camp banter between two active companions (uses canonical RealmRng, zero raw RNG).
func trigger_camp_banter(player_slot: int, camp_tick: int) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not _is_valid_int(camp_tick) or camp_tick < 0:
		return {"ok": false, "error": "invalid camp_tick"}
	var sdata: Dictionary = _slots[player_slot]
	var roster: Array = sdata["roster"]
	if roster.size() < 2:
		return {"ok": false, "error": "need_at_least_two_companions"}

	var idx_a := RealmRng.draw_int_range(world_seed, player_slot + 1, RealmRng.STREAM_CNT_TEXT, camp_tick, 0, 0, roster.size() - 1)
	var idx_b := (idx_a + 1 + RealmRng.draw_int_range(world_seed, player_slot + 1, RealmRng.STREAM_CNT_TEXT, camp_tick, 1, 0, roster.size() - 2)) % roster.size()
	var a: Dictionary = roster[idx_a]
	var b: Dictionary = roster[idx_b]

	var ta: Dictionary = a["traits"]
	var tb: Dictionary = b["traits"]
	var kind_gap := absf(float(ta.get("kind", 0)) - float(tb.get("kind", 0)))
	var honest_gap := absf(float(ta.get("honest", 0)) - float(tb.get("honest", 0)))
	var tone := "friction" if (kind_gap + honest_gap >= 140.0) else "camaraderie"
	var exchange := ""
	if tone == "friction":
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
		out.append(_view(m_v as Dictionary))
	return out


func get_companion(player_slot: int, companion_id: String) -> Dictionary:
	if not has_slot(player_slot):
		return {}
	for m_v: Variant in (_slots[player_slot]["roster"] as Array):
		if String((m_v as Dictionary)["companion_id"]) == companion_id:
			return _view(m_v as Dictionary)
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
		var lp := perk_of(String(m["companion_id"]), m["loyalty_perk"])
		if bool(m.get("loyalty_perk_active", false)) or bool(lp.get("at_once", false)):      # at_once: a carrier carries from the first day
			lp["companion_id"] = String(m["companion_id"])
			lp["companion_name"] = String(m["name"])
			out.append(lp)
	return out


func get_banter_log(player_slot: int) -> Array:
	if not has_slot(player_slot):
		return []
	return (_slots[player_slot]["banter_log"] as Array).duplicate(true)


## B2 companions (cloud X): how many banter/reaction lines the slot has, without copying the log (the walked valley
## voices the lines past a cursor every frame).
func banter_count(player_slot: int) -> int:
	if not has_slot(player_slot):
		return 0
	return (_slots[player_slot]["banter_log"] as Array).size()


## The banter/reaction lines from index `from` on (copies).
func banter_since(player_slot: int, from: int) -> Array:
	if not has_slot(player_slot):
		return []
	var log_a: Array = _slots[player_slot]["banter_log"]
	return log_a.slice(clampi(from, 0, log_a.size())).duplicate(true)


## Audit 1 item 7: `companion_id`'s terms (a deed, a talk) were earned by `player_slot`'s player; `why` says how. Kept
## per slot under "earned" (written only once something is earned, so an untouched slot saves and hashes as before).
func earn_terms(player_slot: int, companion_id: String, why: String) -> bool:
	if not has_slot(player_slot) or not catalog.has(companion_id) or why == "":
		return false
	var sd: Dictionary = _slots[player_slot]
	if not sd.has("earned"):
		sd["earned"] = {}
	if (sd["earned"] as Dictionary).has(companion_id):
		return false
	(sd["earned"] as Dictionary)[companion_id] = why.left(48)
	return true


## How `companion_id`'s terms were earned by `player_slot`'s player ("" when not yet).
func terms_earned(player_slot: int, companion_id: String) -> String:
	if not has_slot(player_slot):
		return ""
	return String((_slots[player_slot].get("earned", {}) as Dictionary).get(companion_id, ""))


## B2 companions: the weapon a companion carries for the player ({} takes it back). `gear`: {item_id: int, base_id,
## name, family, archetype: String}. Kept on the member (saved with the roster in the PROG chunk).
func set_companion_gear(player_slot: int, companion_id: String, gear: Dictionary) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	var why := _gear_error(gear)
	if why != "":
		return {"ok": false, "error": why}
	for m_v: Variant in (_slots[player_slot]["roster"] as Array):
		var m: Dictionary = m_v
		if String(m["companion_id"]) == companion_id:
			var prev: Dictionary = (m.get("gear", {}) as Dictionary).duplicate(true)
			if gear.is_empty():
				m.erase("gear")
			else:
				m["gear"] = _clean_gear(gear)
			return {"ok": true, "companion_id": companion_id, "previous": prev, "gear": (m.get("gear", {}) as Dictionary).duplicate(true)}
	return {"ok": false, "error": "companion_not_in_party", "companion_id": companion_id}


static func _gear_error(g: Variant) -> String:
	if not (g is Dictionary):
		return "gear must be a Dictionary"
	var gd: Dictionary = g
	if gd.is_empty():
		return ""
	if not _is_valid_int(gd.get("item_id")) or int(gd["item_id"]) < 0:
		return "gear item_id must be a whole number >= 0"
	for k: String in ["base_id", "name", "family", "archetype"]:
		if not (gd.get(k, "") is String) or String(gd.get(k, "")).length() > 96:
			return "gear %s must be a short String" % k
	return ""


static func _clean_gear(gd: Dictionary) -> Dictionary:
	return {"item_id": int(gd["item_id"]), "base_id": String(gd.get("base_id", "")), "name": String(gd.get("name", "")),
		"family": String(gd.get("family", "")), "archetype": String(gd.get("archetype", ""))}


## "deeds_today" of a member or a dismissed one: {day: int, kinds: [canonical deed kinds counted that day]}.
static func _valid_deeds_today(v: Variant) -> bool:
	if not (v is Dictionary) or not _is_valid_int((v as Dictionary).get("day")) or not ((v as Dictionary).get("kinds") is Array):
		return false
	var kinds: Array = (v as Dictionary)["kinds"]
	return int((v as Dictionary)["day"]) >= 0 and kinds.size() <= 64 and kinds.all(func(k: Variant) -> bool: return k is String and String(k).length() <= 48)


static func _clean_deeds_today(v: Dictionary) -> Dictionary:
	return {"day": int(v["day"]), "kinds": (v["kinds"] as Array).duplicate()}


## B2 companions: a night at a camp fire. Every companion who has not camped this day (camp_tick / 1440) gains
## `nudge` approval, never past `ceiling` (camping alone never makes a companion loyal, and never undoes a strained
## one's grudge past neutral either: below STRAINED_THRESHOLD the nudge is halved). Returns {ok, rested: [{companion_id,
## name, delta, approval, tier}]}.
func camp_rest(player_slot: int, camp_tick: int, nudge: int = 3, ceiling: int = 50) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not _is_valid_int(camp_tick) or camp_tick < 0:
		return {"ok": false, "error": "invalid camp_tick"}
	var day := camp_tick / 1440
	var n := clampi(nudge, 0, 10)
	var top := clampi(ceiling, 0, LOYAL_THRESHOLD - 1)
	var rested: Array = []
	for m_v: Variant in (_slots[player_slot]["roster"] as Array):
		var m: Dictionary = m_v
		if int(m.get("last_camp_day", -1)) == day:
			continue
		m["last_camp_day"] = day
		var app := int(m["approval"])
		var step := n if app > STRAINED_THRESHOLD else n / 2
		var to := app if app >= top else mini(top, app + step)
		m["approval"] = to
		m["tier"] = approval_tier(to)
		m["loyalty_perk_active"] = to >= LOYAL_THRESHOLD
		rested.append({"companion_id": String(m["companion_id"]), "name": String(m["name"]), "delta": to - app,
			"approval": to, "tier": String(m["tier"])})
	return {"ok": true, "player_slot": player_slot, "day": day, "rested": rested}


# ---- What stands between a companion and the player (cloud X friends: ValleyFriends, ValleyCompanionHeart) ----

## The slot's own notes, live: what was asked of the player, who was asked along today, who turned on him. {} until
## something is written (`make`), so an untouched slot saves and hashes as before. Plain values only (_clean_note).
func heart(player_slot: int, make: bool = false) -> Dictionary:
	if not has_slot(player_slot):
		return {}
	var sd: Dictionary = _slots[player_slot]
	if not sd.has("heart"):
		if not make:
			return {}
		sd["heart"] = {}
	return sd["heart"]


## A note kept on a member under `key` ("stay" or "grudge"); {} takes it away. False when they are not in the party.
func note_member(player_slot: int, companion_id: String, key: String, note: Dictionary) -> bool:
	if not has_slot(player_slot) or not (key in MEMBER_NOTES):
		return false
	for m: Dictionary in _slots[player_slot]["roster"]:
		if String(m["companion_id"]) == companion_id:
			if note.is_empty():
				m.erase(key)
			else:
				m[key] = note.duplicate(true)
			return true
	return false


const MEMBER_NOTES: Array[String] = ["stay", "grudge"]


## Approval moved by a word kept or broken between the two of them. Never past `ceiling`, never down to the walk-out
## (only a deed breaks a bond: apply_deed). Returns the new approval, APPROVAL_MIN when they are not in the party.
func move_approval(player_slot: int, companion_id: String, delta: int, ceiling: int = APPROVAL_MAX) -> int:
	if not has_slot(player_slot):
		return APPROVAL_MIN
	for m: Dictionary in _slots[player_slot]["roster"]:
		if String(m["companion_id"]) == companion_id:
			var app := int(m["approval"])
			var to := maxi(app + delta, BROKEN_THRESHOLD + 1) if delta < 0 else maxi(app, mini(app + delta, ceiling))
			m["approval"] = to
			m["tier"] = approval_tier(to)
			m["loyalty_perk_active"] = to >= LOYAL_THRESHOLD
			return to
	return APPROVAL_MIN


## One who walked out may be asked again (the player let it lie), and comes back with `approval`.
func forgive(player_slot: int, companion_id: String, approval: int) -> bool:
	if not has_slot(player_slot):
		return false
	var d: Dictionary = (_slots[player_slot]["departed"] as Dictionary).get(companion_id, {})
	if String(d.get("status", "")) != "walked_out":
		return false
	d["status"] = "dismissed"
	d["final_approval"] = clampi(approval, BROKEN_THRESHOLD + 1, APPROVAL_MAX)
	return true


## A copy of a note as it may be saved: short Strings, bools, whole numbers and Dictionaries or Arrays of them, three
## deep, 64 to a level. null for anything else.
static func _clean_note(v: Variant, depth: int = 0) -> Variant:
	if v is bool:
		return v
	if _is_valid_int(v):
		return int(v)
	if v is String:
		return v if (v as String).length() <= 200 else null
	if depth >= 4:
		return null
	if v is Dictionary and (v as Dictionary).size() <= 64:
		var out := {}
		for k: Variant in (v as Dictionary):
			var c: Variant = _clean_note((v as Dictionary)[k], depth + 1)
			if not (k is String) or String(k).length() > 64 or c == null:
				return null
			out[String(k)] = c
		return out
	if v is Array and (v as Array).size() <= 64:
		var arr: Array = []
		for x: Variant in v:
			var c2: Variant = _clean_note(x, depth + 1)
			if c2 == null:
				return null
			arr.append(c2)
		return arr
	return null


# ---- Deterministic Hashing via Canonical RealmRng ----

func slot_hash(player_slot: int) -> String:
	if not has_slot(player_slot):
		return ""
	return RealmRng.hash_variant(to_slot_save_dict(player_slot))


func state_hash() -> String:
	return RealmRng.hash_variant(to_save_dict())


# ---- Lossless $i64 Serialization (SaveGame PROG Chunk; plain 64-bit ints, ZERO *_hex keys) ----

func to_shared_save_dict() -> Dictionary:
	var extra_cat: Dictionary = {}
	var ckeys: Array = catalog.keys()
	ckeys.sort()
	for ck: Variant in ckeys:
		var cid := String(ck)
		if not _default_ids.has(cid):
			extra_cat[cid] = (catalog[cid] as Dictionary).duplicate(true)
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"companion_cap": companion_cap,
		"companion_death": knob_companion_death,
		"extra_catalog": extra_cat,
	}


func from_shared_save_dict(d: Variant, clear_slots: bool = true) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "companion_party shared snapshot must be a Dictionary"}
	var snap: Dictionary = d
	if not _is_valid_int(snap.get("schema_version")) or int(snap["schema_version"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported companion_party schema_version"}
	if not _is_valid_int(snap.get("world_seed")):
		return {"ok": false, "error": "invalid world_seed in companion_party"}
	if not _is_valid_int(snap.get("companion_cap")) or int(snap["companion_cap"]) < 0 or int(snap["companion_cap"]) > MAX_PARTY_SIZE:
		return {"ok": false, "error": "invalid companion_cap"}

	var next_extra: Dictionary = {}
	if snap.has("extra_catalog"):
		if not (snap["extra_catalog"] is Dictionary):
			return {"ok": false, "error": "extra_catalog must be a Dictionary"}
		var ec: Dictionary = snap["extra_catalog"]
		for ck: Variant in ec.keys():
			if not (ck is String) or String(ck).strip_edges().is_empty():
				return {"ok": false, "error": "invalid extra_catalog key"}
			var cv: Variant = ec[ck]
			if not (cv is Dictionary):
				return {"ok": false, "error": "extra_catalog entry must be a Dictionary"}
			var cd: Dictionary = (cv as Dictionary).duplicate(true)
			if not _is_valid_int(cd.get("person_id")) or not (cd.get("traits") is Dictionary) or not (cd.get("loyalty_perk") is Dictionary):
				return {"ok": false, "error": "malformed extra_catalog entry %s" % String(ck)}
			cd["companion_id"] = String(ck)
			cd["person_id"] = int(cd["person_id"])
			next_extra[String(ck)] = cd

	world_seed = int(snap["world_seed"])
	companion_cap = int(snap["companion_cap"])
	knob_companion_death = bool(snap.get("companion_death", true))
	_init_default_catalog()
	for cid: String in next_extra.keys():
		catalog[cid] = next_extra[cid]
	if clear_slots:
		_slots.clear()
	return {"ok": true, "error": ""}


func to_slot_save_dict(player_slot: int) -> Dictionary:
	if not has_slot(player_slot):
		return {}
	var sd: Dictionary = (_slots[player_slot] as Dictionary).duplicate(true)
	sd["schema_version"] = SCHEMA_VERSION
	sd["player_slot"] = player_slot
	return sd


func _validate_and_parse_slot(slot_id: int, sd: Dictionary, cap_val: int, ref_catalog: Dictionary) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid slot_id %d" % slot_id}
	if sd.has("schema_version") and (not _is_valid_int(sd["schema_version"]) or int(sd["schema_version"]) != SCHEMA_VERSION):
		return {"ok": false, "error": "unsupported companion_party slot schema_version"}
	if sd.has("player_slot") and (not _is_valid_int(sd["player_slot"]) or int(sd["player_slot"]) != slot_id):
		return {"ok": false, "error": "mismatched player_slot in companion_party"}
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
		if cid.is_empty() or not ref_catalog.has(cid) or seen_ids.has(cid):
			return {"ok": false, "error": "invalid or duplicate companion_id: %s" % cid}
		seen_ids[cid] = true
		if not _is_valid_int(m.get("approval")):
			return {"ok": false, "error": "invalid companion approval"}
		var app := int(m["approval"])
		if app < APPROVAL_MIN or app > APPROVAL_MAX or app <= BROKEN_THRESHOLD:
			return {"ok": false, "error": "invalid active companion approval: %d" % app}
		if not (m.get("current_order") is String) or not VALID_ORDERS.has(String(m["current_order"])):
			return {"ok": false, "error": "invalid companion current_order: %s" % str(m.get("current_order", ""))}
		if not _is_valid_int(m.get("person_id")):
			return {"ok": false, "error": "invalid person_id"}
		m["person_id"] = int(m["person_id"])
		m["approval"] = app
		m["tier"] = approval_tier(app)
		m["loyalty_perk_active"] = (app >= LOYAL_THRESHOLD)
		if not (m.get("traits") is Dictionary) or not (m.get("loyalty_perk") is Dictionary):
			return {"ok": false, "error": "companion missing traits or loyalty_perk"}
		var ct: Dictionary = {}
		for ax: String in TRAIT_AXES:
			var tv: Variant = (m["traits"] as Dictionary).get(ax, 0)
			if not _is_valid_int(tv) or int(tv) < -100 or int(tv) > 100:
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
						if not _is_valid_int(rd[ik]):
							return {"ok": false, "error": "invalid int field %s in reaction_history" % ik}
						rd[ik] = int(rd[ik])
				crh.append(rd)
			m["reaction_history"] = crh
		else:
			m["reaction_history"] = []
		if m.has("recovery_days"):
			if not _is_valid_int(m["recovery_days"]) or int(m["recovery_days"]) < 0:
				return {"ok": false, "error": "invalid companion recovery_days"}
			m["recovery_days"] = int(m["recovery_days"])
		if m.has("downed_tick"):
			if not _is_valid_int(m["downed_tick"]) or int(m["downed_tick"]) < 0:
				return {"ok": false, "error": "invalid companion downed_tick"}
			m["downed_tick"] = int(m["downed_tick"])
		if m.has("wounded"):
			m["wounded"] = bool(m["wounded"])
		if m.has("gear"):
			var gwhy := _gear_error(m["gear"])
			if gwhy != "":
				return {"ok": false, "error": gwhy}
			if (m["gear"] as Dictionary).is_empty():
				m.erase("gear")
			else:
				m["gear"] = _clean_gear(m["gear"] as Dictionary)
		if m.has("last_camp_day"):
			if not _is_valid_int(m["last_camp_day"]) or int(m["last_camp_day"]) < -1:
				return {"ok": false, "error": "invalid companion last_camp_day"}
			m["last_camp_day"] = int(m["last_camp_day"])
		if m.has("deeds_today"):
			if not _valid_deeds_today(m["deeds_today"]):
				return {"ok": false, "error": "invalid companion deeds_today"}
			m["deeds_today"] = _clean_deeds_today(m["deeds_today"])
		for nk: String in MEMBER_NOTES:
			if m.has(nk):
				var nv: Variant = _clean_note(m[nk])
				if not (nv is Dictionary):
					return {"ok": false, "error": "invalid companion %s" % nk}
				m[nk] = nv
		clean_roster.append(m)

	var clean_dep: Dictionary = {}
	for dk: Variant in (sd["departed"] as Dictionary).keys():
		if not (dk is String):
			return {"ok": false, "error": "departed key must be String"}
		var dcid := String(dk)
		if not ref_catalog.has(dcid):
			return {"ok": false, "error": "unknown departed companion_id: %s" % dcid}
		if seen_ids.has(dcid):
			return {"ok": false, "error": "companion %s cannot be both active and departed" % dcid}
		var dv: Variant = (sd["departed"] as Dictionary)[dk]
		if not (dv is Dictionary):
			return {"ok": false, "error": "malformed departed entry"}
		var dd: Dictionary = (dv as Dictionary).duplicate(true)
		if not (dd.get("status") is String) or not (String(dd["status"]) in ["dismissed", "walked_out", "dead"]):
			return {"ok": false, "error": "invalid departed status for %s" % dcid}
		if dd.has("fallen_tick"):
			if not _is_valid_int(dd["fallen_tick"]) or int(dd["fallen_tick"]) < 0:
				return {"ok": false, "error": "invalid departed fallen_tick"}
			dd["fallen_tick"] = int(dd["fallen_tick"])
		if not _is_valid_int(dd.get("final_approval", 0)):
			return {"ok": false, "error": "invalid departed final_approval"}
		var fa := int(dd.get("final_approval", 0))
		if fa < APPROVAL_MIN or fa > APPROVAL_MAX:
			return {"ok": false, "error": "out-of-range departed final_approval"}
		dd["final_approval"] = fa
		if dd.has("deeds_today"):
			if not _valid_deeds_today(dd["deeds_today"]):
				return {"ok": false, "error": "invalid departed deeds_today"}
			dd["deeds_today"] = _clean_deeds_today(dd["deeds_today"])
		clean_dep[dcid] = dd

	var clean_bl: Array = []
	for bv: Variant in sd["banter_log"]:
		if not (bv is Dictionary):
			return {"ok": false, "error": "malformed banter_log entry"}
		var bd: Dictionary = (bv as Dictionary).duplicate(true)
		if bd.has("camp_tick"):
			if not _is_valid_int(bd["camp_tick"]) or int(bd["camp_tick"]) < 0:
				return {"ok": false, "error": "invalid camp_tick in banter_log"}
			bd["camp_tick"] = int(bd["camp_tick"])
		if bd.has("delta"):
			if not _is_valid_int(bd["delta"]):
				return {"ok": false, "error": "invalid delta in banter_log"}
			bd["delta"] = int(bd["delta"])
		clean_bl.append(bd)

	if not (sd.get("last_order", "follow") is String) or not VALID_ORDERS.has(String(sd.get("last_order", "follow"))):
		return {"ok": false, "error": "invalid last_order: %s" % str(sd.get("last_order", ""))}
	var lo := String(sd.get("last_order", "follow"))
	var st := {
		"player_slot": slot_id,
		"roster": clean_roster,
		"departed": clean_dep,
		"banter_log": clean_bl,
		"last_order": lo,
	}
	if sd.has("earned"):
		if not (sd["earned"] is Dictionary):
			return {"ok": false, "error": "earned must be a Dictionary"}
		var ce: Dictionary = {}
		for ek: Variant in (sd["earned"] as Dictionary).keys():
			var ev: Variant = (sd["earned"] as Dictionary)[ek]
			if not (ek is String) or not ref_catalog.has(String(ek)) or not (ev is String) or String(ev) == "" or String(ev).length() > 48:
				return {"ok": false, "error": "invalid earned entry for %s" % str(ek)}
			ce[String(ek)] = String(ev)
		st["earned"] = ce
	if sd.has("heart"):
		var hv: Variant = _clean_note(sd["heart"])
		if not (hv is Dictionary):
			return {"ok": false, "error": "invalid companion heart notes"}
		st["heart"] = hv

	return {
		"ok": true,
		"slot_state": st,
	}


func from_slot_save_dict(player_slot: int, d: Variant) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot %d" % player_slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "companion_party slot snapshot must be a Dictionary"}
	var parsed := _validate_and_parse_slot(player_slot, d as Dictionary, companion_cap, catalog)
	if not bool(parsed["ok"]):
		return parsed
	_slots[player_slot] = parsed["slot_state"]
	return {"ok": true, "error": ""}


func to_save_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for sid: int in active_slots():
		slots_out[str(sid)] = to_slot_save_dict(sid)
	return {
		"schema_version": SCHEMA_VERSION,
		"shared": to_shared_save_dict(),
		"slots": slots_out,
	}


func from_save_dict(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "companion snapshot must be a Dictionary"}
	var d: Dictionary = snap
	if not _is_valid_int(d.get("schema_version")) or int(d["schema_version"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported companion_party schema_version"}
	if not (d.get("shared") is Dictionary) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "companion_party snapshot missing shared/slots"}

	var staged := CompanionParty.new(world_seed)
	var sres := staged.from_shared_save_dict(d["shared"], true)
	if not bool(sres["ok"]):
		return sres

	var raw_s: Dictionary = d["slots"]
	var seen_slots: Dictionary = {}
	for sk: Variant in raw_s.keys():
		var pk := _parse_slot_key(sk)
		if not bool(pk["ok"]):
			return {"ok": false, "error": String(pk["error"])}
		var slot_id := int(pk["slot"])
		if seen_slots.has(slot_id):
			return {"ok": false, "error": "duplicate slot_id %d in companion_party" % slot_id}
		seen_slots[slot_id] = true
		var lr := staged.from_slot_save_dict(slot_id, raw_s[sk])
		if not bool(lr["ok"]):
			return lr

	world_seed = staged.world_seed
	companion_cap = staged.companion_cap
	knob_companion_death = staged.knob_companion_death
	catalog = staged.catalog
	_default_ids = staged._default_ids
	_slots = staged._slots
	return {"ok": true, "error": ""}

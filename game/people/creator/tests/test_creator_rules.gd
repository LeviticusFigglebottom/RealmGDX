extends SceneTree
## Character creator rules (b-classes, docs/slice/creator/SCHEMA.md v1), no session:
##   CR01  data: 4 stages with the schema's prompts, option ids and titles; 4 disciplines with the schema's loadouts,
##         skills, spells and dress; every kit id has a kit.json row; only the 5 attributes and 19 skill ids are used
##   CR02  two fixed choice sets resolve to exactly the hand-computed journey (attributes, skills, kit, coin, loadout,
##         spells, Opening preset, tie, background family, look phrase, pronoun, dress)
##   CR03  every one of the 1280 choice sets resolves inside the clamps, validates, and has its own digest
##   CR04  validate() catches a bad name, option, discipline and appearance id; finalize() fills the chunk
##   CR05  appearance: defaults, unknown ids fall back, marks capped and distinct, pitch clamped
##   CR06  the creator chunk survives the save codec byte-exact (canonical JSON -> envelope JSON -> back), also from
##         a float-typed JSON load; a retuned `derived` is recomputed and flagged
##   CR07  random_choices(seed) is deterministic, valid and varies
##   godot --headless --path game --script res://people/creator/tests/test_creator_rules.gd

const U := preload("res://people/tests/t_util.gd")

const TITLES := {
	"raised.farmstead": "A farmstead at the lane's end", "raised.market_town": "Over a shop in a market town",
	"raised.march_fort": "In the shadow of a border fort", "raised.cloister": "Among the cloister bells",
	"youth.drover": "Driving cattle on the old roads", "youth.poacher": "Snares in the lord's wood",
	"youth.apprentice": "Apprenticed at the forge", "youth.scribe": "Copying ledgers for a hedge-scholar",
	"became.sellsword": "A sword for hire", "became.hunter": "A hunter and tracker",
	"became.hedge_witch": "A hedge-witch", "became.smuggler": "A runner of untaxed goods",
	"drive.debt": "A debt you could not pay", "drive.kin": "A letter from kin you barely know",
	"drive.vow": "A vow made at a graveside", "drive.rival": "An old rival's name in the wrong mouth",
	"drive.heirloom": "Your grandfather's compass, stolen",
}
const PROMPTS := {"raised": "Where were you raised?", "youth": "What filled your youth?",
	"became": "What did you become?", "drive": "What drove you to the road?"}
const DRIVE_OPENING := {
	"drive.debt": ["sellsword", "debt_owed", "market_craft"], "drive.kin": ["hedge_witch", "kin", "culture_kin"],
	"drive.vow": ["pilgrim", "mentor", "history_forged"], "drive.rival": ["smuggler", "rival", "local_calling"],
	"drive.heirloom": ["nobody", "heirloom", "adopt_notable"],
}
const DISC := {
	"blade": {"loadout": [["arming_sword", "steel", "heater_shield"], ["rondel_dagger", "iron", ""]],
		"skills": {"blade": 15, "athletics": 5}, "spells": [], "dress": "man_at_arms"},
	"bow": {"loadout": [["recurve_bow", "steel", ""], ["rondel_dagger", "iron", ""]],
		"skills": {"ranged": 15, "stealth": 5}, "spells": [], "dress": "ranger"},
	"staff": {"loadout": [["spell_staff", "steel", ""], ["rondel_dagger", "iron", ""]],
		"skills": {"skill.magic.heat": 10, "skill.magic.water": 10, "lore": 5}, "spells": ["Flame", "Tide"], "dress": "hedge_mage"},
	"hybrid": {"loadout": [["arming_sword", "steel", ""], ["spell_staff", "iron", ""]],
		"skills": {"blade": 10, "skill.magic.heat": 8}, "spells": ["Flame"], "dress": "spellblade"},
}

## Set A: farmstead, drover, sellsword, debt, blade (default look). Hand-computed from the data tables.
const SET_A := {"name": "Wynn Ashby", "lifepath": {"raised": "raised.farmstead", "youth": "youth.drover",
	"became": "became.sellsword", "drive": "drive.debt"}, "discipline": "blade"}
const DERIVED_A := {
	"attributes": {"might": 60, "grace": 50, "wits": 50, "presence": 55, "vigor": 60},
	"skills": {"blade": 25, "unarmed": 5, "athletics": 20, "speech": 5, "craft": 5, "riding": 10},
	"kit": ["bread", "waterskin", "bedroll", "debt_note", "gambeson"],
	"coin_cp": 130,
	"loadout": [["arming_sword", "steel", "heater_shield"], ["rondel_dagger", "iron", ""],
		["great_dane_axe", "iron", ""], ["recurve_bow", "iron", ""]],
	"spells": [],
	"opening_preset": "sellsword", "tie_kind": "debt_owed", "background_archetype": "market_craft",
	"look_phrase": "a farm-broad stranger with a notched sword", "pronoun": "he", "dress": "man_at_arms",
}
## Set B: cloister, scribe, hedge-witch, heirloom, staff; a lean woman.
const SET_B := {"name": "  Isolde Marrow  ", "lifepath": {"raised": "raised.cloister", "youth": "youth.scribe",
	"became": "became.hedge_witch", "drive": "drive.heirloom"}, "discipline": "staff"}
const DERIVED_B := {
	"attributes": {"might": 50, "grace": 50, "wits": 75, "presence": 50, "vigor": 50},
	"skills": {"skill.magic.heat": 10, "skill.magic.water": 20, "skill.magic.earth": 5, "skill.magic.sanctity": 5, "trade": 5, "lore": 30},
	"kit": ["prayer_beads", "quill_and_ink", "herb_satchel", "compass_case", "chalk_and_salt"],
	"coin_cp": 120,
	"loadout": [["spell_staff", "steel", ""], ["rondel_dagger", "iron", ""], ["arming_sword", "iron", "heater_shield"],
		["great_dane_axe", "iron", ""]],
	"spells": ["Flame", "Tide"],
	"opening_preset": "nobody", "tie_kind": "heirloom", "background_archetype": "adopt_notable",
	"look_phrase": "a lean cloister-pale stranger leaning on a scorched staff", "pronoun": "she", "dress": "hedge_mage",
}


static func set_b() -> Dictionary:
	var b := SET_B.duplicate(true)
	var a := CreatorRules.default_appearance()
	a["body"] = "fem"
	a["build"] = "lean"
	a["skin"] = "umber"
	a["hair"] = {"style": "braid", "colour": "auburn"}
	a["marks"] = ["freckles", "kohl"]
	a["voice"] = {"id": "clear", "pitch": 1}
	b["appearance"] = a
	return b


func _init() -> void:
	var u = U.new("creator_rules")
	_cr01(u)
	_cr02(u)
	_cr03(u)
	_cr04(u)
	_cr05(u)
	_cr06(u)
	_cr07(u)
	quit(u.finish())


func _cr01(u) -> void:
	u.check(str(CreatorRules.stage_ids()) == str(["raised", "youth", "became", "drive"]), "CR01 stage ids in order")
	var n_opts := 0
	for sid: String in CreatorRules.stage_ids():
		var st := CreatorRules.stage(sid)
		u.check(String(st.get("prompt", "")) == String(PROMPTS[sid]), "CR01 %s prompt" % sid, st.get("prompt"))
		for o: Dictionary in st.get("options", []):
			n_opts += 1
			var oid := String(o["id"])
			u.check(TITLES.has(oid) and String(o["title"]) == String(TITLES[oid]) and String(o["stage"]) == sid,
				"CR01 %s title and stage" % oid, o["title"])
			u.check(String(o.get("text", "")).length() >= 80 and String(o.get("grants_line", "")) != "",
				"CR01 %s has its card text and grants line" % oid)
			_check_ids(u, oid, o)
			var op: Dictionary = o.get("opening", {})
			if sid == "drive":
				var want: Array = DRIVE_OPENING[oid]
				u.check([op.get("preset"), op.get("tie_kind"), op.get("background_archetype")] == want,
					"CR01 %s opening is %s" % [oid, str(want)], op)
			else:
				u.check(op.is_empty(), "CR01 %s carries no opening (drive stage only)" % oid)
	u.check(n_opts == TITLES.size(), "CR01 17 lifepath options", n_opts)
	u.check(str(CreatorRules.discipline_ids()) == str(["blade", "bow", "staff", "hybrid"]), "CR01 four disciplines")
	for did: String in DISC:
		var d := CreatorRules.discipline(did)
		var want: Dictionary = DISC[did]
		u.check(d.get("loadout") == want["loadout"], "CR01 %s loadout" % did, d.get("loadout"))
		u.check(d.get("skills") == want["skills"], "CR01 %s skills" % did, d.get("skills"))
		u.check(d.get("spells") == want["spells"] and String(d.get("dress")) == String(want["dress"]),
			"CR01 %s spells and dress" % did)
		u.check(String(d.get("orientation_flavour")) == did, "CR01 %s orientation flavour" % did)
		_check_ids(u, did, d)
		for r: Array in d["loadout"]:
			u.check(WeaponMeshFactory.is_valid_archetype(String(r[0])) and String(r[1]) in WeaponMeshFactory.MATERIAL_TIERS,
				"CR01 %s loadout row %s is a real archetype and tier" % [did, str(r)])


func _check_ids(u, oid: String, o: Dictionary) -> void:
	var bad: Array = []
	for k: Variant in (o.get("attributes", {}) as Dictionary):
		if not (String(k) in CreatorRules.ATTRIBUTES):
			bad.append(k)
	for k: Variant in (o.get("skills", {}) as Dictionary):
		if not (String(k) in CreatorRules.SKILLS):
			bad.append(k)
	for k: Variant in (o.get("kit", []) as Array):
		if CreatorRules.kit_item(String(k)).is_empty():
			bad.append(k)
	u.check(bad.is_empty(), "CR01 %s uses only known attributes, skills and kit" % oid, bad)


func _cr02(u) -> void:
	var a := CreatorRules.resolve(SET_A)
	for k: String in DERIVED_A:
		u.check(RealmRng.canonical_json(a.get(k)) == RealmRng.canonical_json(DERIVED_A[k]), "CR02 set A %s" % k, a.get(k))
	u.check(a.size() == DERIVED_A.size(), "CR02 set A has exactly the schema's derived keys", a.keys())
	var b := CreatorRules.resolve(set_b())
	for k: String in DERIVED_B:
		u.check(RealmRng.canonical_json(b.get(k)) == RealmRng.canonical_json(DERIVED_B[k]), "CR02 set B %s" % k, b.get(k))
	var fb := CreatorRules.resolve(set_b(), ["history_forged", "market_craft"])
	u.check(String(fb["background_archetype"]) == "history_forged", "CR02 heirloom falls back to history_forged when no notable is offered")
	var fin := CreatorRules.finalize(set_b())
	u.check(String(fin["name"]) == "Isolde Marrow" and String(fin["orientation_flavour"]) == "staff"
		and String(fin["format"]) == "realm-creator/1", "CR02 finalize strips the name, sets format and flavour")


func _cr03(u) -> void:
	var digests := {}
	var bad := 0
	var n := 0
	for r: Dictionary in CreatorRules.stage("raised")["options"]:
		for y: Dictionary in CreatorRules.stage("youth")["options"]:
			for b: Dictionary in CreatorRules.stage("became")["options"]:
				for d: Dictionary in CreatorRules.stage("drive")["options"]:
					for disc: String in CreatorRules.discipline_ids():
						n += 1
						var c := CreatorRules.finalize({"name": "Test", "appearance": {},
							"lifepath": {"raised": r.id, "youth": y.id, "became": b.id, "drive": d.id}, "discipline": disc})
						var der: Dictionary = c["derived"]
						var ok: bool = CreatorRules.validate(c).is_empty() and int(der["coin_cp"]) >= 0 and int(der["coin_cp"]) <= 600
						for at: String in CreatorRules.ATTRIBUTES:
							ok = ok and int(der["attributes"][at]) >= 20 and int(der["attributes"][at]) <= 80
						for sk: Variant in (der["skills"] as Dictionary):
							ok = ok and int(der["skills"][sk]) > 0 and int(der["skills"][sk]) <= 40
						ok = ok and (der["loadout"] as Array).size() == 4 and (der["kit"] as Array).size() == 5
						if not ok:
							bad += 1
						digests[String(c["digest"])] = true
	u.check(n == 1280 and bad == 0, "CR03 all 1280 choice sets valid and inside the clamps", "n=%d bad=%d" % [n, bad])
	u.check(digests.size() == 1280, "CR03 every choice set has its own digest", digests.size())


func _cr04(u) -> void:
	var good := CreatorRules.finalize(SET_A)
	u.check(CreatorRules.validate(good).is_empty(), "CR04 set A validates", CreatorRules.validate(good))
	u.check(CreatorRules.validate(CreatorRules.default_creator()).is_empty(), "CR04 default_creator validates")
	var cases := {
		"empty name": {"name": "   "},
		"long name": {"name": "x".repeat(33)},
		"wrong stage": {"lifepath": {"raised": "youth.drover", "youth": "youth.drover", "became": "became.hunter", "drive": "drive.kin"}},
		"unknown discipline": {"discipline": "axe"},
		"unknown skin": {"appearance": {"skin": "green"}},
		"unknown hair": {"appearance": {"hair": {"style": "mohawk", "colour": "brown"}}},
		"three marks": {"appearance": {"marks": ["woad", "kohl", "freckles"]}},
	}
	for label: String in cases:
		var c := CreatorRules.default_creator()
		var patch: Dictionary = cases[label]
		for k: String in patch:
			c[k] = patch[k]
		u.check(not CreatorRules.validate(c).is_empty(), "CR04 validate catches %s" % label, CreatorRules.validate(c))


func _cr05(u) -> void:
	var d := CreatorRules.default_appearance()
	u.check(RealmRng.canonical_json(CreatorRules.normalize_appearance(d)) == RealmRng.canonical_json(d), "CR05 default is normal")
	u.check(RealmRng.canonical_json(CreatorRules.normalize_appearance({})) == RealmRng.canonical_json(d), "CR05 missing keys take defaults")
	var n := CreatorRules.normalize_appearance({"skin": "chartreuse", "body": "fem", "marks": ["woad", "woad", "nope", "kohl", "freckles"],
		"voice": {"id": "deep", "pitch": 9}, "beard": {"style": "forked", "colour": "purple"}, "seed": 77.0})
	u.check(String(n["skin"]) == "fair" and String(n["body"]) == "fem", "CR05 unknown skin falls back, known body kept")
	u.check(n["marks"] == ["woad", "kohl"], "CR05 marks distinct and at most two", n["marks"])
	u.check(int(n["voice"]["pitch"]) == 2 and String(n["voice"]["id"]) == "deep", "CR05 pitch clamped to 2")
	u.check(String(n["beard"]["colour"]) == "" and String(n["beard"]["style"]) == "forked", "CR05 unknown beard colour = same as hair")
	u.check(n["seed"] is int and int(n["seed"]) == 77, "CR05 seed is an int again")


func _cr06(u) -> void:
	var c := CreatorRules.to_dict(set_b())
	var enc := SaveGame.encode_json_payload({"journey": {"creator": c}})
	var dec := SaveGame.decode_json_payload(enc["bytes"])
	var back := CreatorRules.from_dict((dec["value"]["journey"] as Dictionary)["creator"])
	var enc2 := SaveGame.encode_json_payload({"journey": {"creator": back["creator"]}})
	u.check(bool(enc["ok"]) and bool(back["ok"]) and enc["bytes"] == enc2["bytes"] and not bool(back["retuned"]),
		"CR06 creator chunk round-trips the save codec byte-exact", "%d bytes" % (enc["bytes"] as PackedByteArray).size())
	# A plain JSON load turns every number into a float; from_dict puts the ints back.
	var floaty: Variant = JSON.parse_string(JSON.stringify(c))
	var back2 := CreatorRules.from_dict(floaty)
	u.check(RealmRng.canonical_json(back2["creator"]) == RealmRng.canonical_json(c), "CR06 a float-typed load reads back the same bytes")
	var tampered := c.duplicate(true)
	(tampered["derived"] as Dictionary)["coin_cp"] = 9999
	var back3 := CreatorRules.from_dict(tampered)
	u.check(bool(back3["retuned"]) and int(back3["creator"]["derived"]["coin_cp"]) == 120, "CR06 a stale derived block is recomputed")
	u.check(not bool(CreatorRules.from_dict({"format": "realm-creator/9"})["ok"]), "CR06 an unknown format is refused")
	var j := {"creator": floaty, "creator_slot": 0.0, "creator_slots": {"1": {"creator": JSON.parse_string(JSON.stringify(CreatorRules.to_dict(SET_A))), "opening": {"partner_id": 5.0}}}}
	var err := CreatorRules.load_journey(j)
	u.check(err == "" and j["creator_slot"] is int and int(j["creator_slots"]["1"]["opening"]["partner_id"]) == 5
		and RealmRng.canonical_json(j["creator_slots"]["1"]["creator"]) == RealmRng.canonical_json(CreatorRules.to_dict(SET_A)),
		"CR06 load_journey canonicalises every slot's creator", err)
	u.check(String(c["digest"]).length() == 16 and String(c["digest"]) == CreatorRules.digest(c), "CR06 digest is 16 hex and stable")


func _cr07(u) -> void:
	var seen := {}
	var ok := true
	for s in 32:
		var r := CreatorRules.random_choices(s + 1)
		var again := CreatorRules.random_choices(s + 1)
		ok = ok and RealmRng.canonical_json(r) == RealmRng.canonical_json(again)
		var c := CreatorRules.finalize({"name": "R", "appearance": {}, "lifepath": r["lifepath"], "discipline": r["discipline"]})
		ok = ok and CreatorRules.validate(c).is_empty()
		seen[RealmRng.canonical_json(r)] = true
	u.check(ok, "CR07 random_choices is deterministic and always valid")
	u.check(seen.size() >= 24, "CR07 random_choices varies across seeds", seen.size())

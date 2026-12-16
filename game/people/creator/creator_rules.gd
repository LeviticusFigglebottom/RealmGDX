class_name CreatorRules
extends RefCounted
## Lifepath and discipline data and their effects (docs/slice/creator/SCHEMA.md sections 2, 3, 5, 6).
##
## P5 STUB. Cloud B (b-classes) owns this file and replaces it wholesale; the function signatures below are the
## contract the creator UI and the scenes call. All static; no RNG except RealmRng with a seed argument.

const LIFEPATHS_PATH := "res://people/data/creator/lifepaths.json"
const DISCIPLINES_PATH := "res://people/data/creator/disciplines.json"
const FORMAT := "realm-creator/1"
const ATTRIBUTES: Array[String] = ["might", "grace", "wits", "presence", "vigor"]
const SKILLS: Array[String] = ["blade", "short", "heavy", "polearm", "ranged", "unarmed", "skill.magic.heat",
	"skill.magic.cold", "skill.magic.charge", "skill.magic.water", "skill.magic.earth", "skill.magic.sanctity",
	"athletics", "stealth", "speech", "trade", "craft", "lore", "riding"]
const WEAPON_SKILLS: Array[String] = ["blade", "short", "heavy", "polearm", "ranged", "unarmed"]
const ATTR_BASE := 50
const ATTR_MIN := 20
const ATTR_MAX := 80
const SKILL_MAX := 40
const COIN_BASE := 120
const COIN_MAX := 600
const NAME_MAX := 32
## WeaponLoadoutController.reset_default_loadout's set, in its order: fills the slots a discipline leaves open.
const DEFAULT_LOADOUT: Array = [["arming_sword", "heater_shield"], ["great_dane_axe", ""], ["recurve_bow", ""], ["spell_staff", ""]]

static var _data: Dictionary = {}


static func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}


static func data() -> Dictionary:
	if _data.is_empty():
		var lp := _load_json(LIFEPATHS_PATH)
		var dp := _load_json(DISCIPLINES_PATH)
		_data = {"stages": lp.get("stages", []), "disciplines": dp.get("disciplines", [])}
	return _data


static func stage_ids() -> Array[String]:
	var out: Array[String] = []
	for s: Variant in data().stages:
		out.append(String((s as Dictionary).get("id", "")))
	return out


static func stage(id: String) -> Dictionary:
	for s: Variant in data().stages:
		if String((s as Dictionary).get("id", "")) == id:
			return s
	return {}


static func option(id: String) -> Dictionary:
	for s: Variant in data().stages:
		for o: Variant in (s as Dictionary).get("options", []):
			if String((o as Dictionary).get("id", "")) == id:
				return o
	return {}


static func disciplines() -> Array:
	return data().disciplines


static func discipline(id: String) -> Dictionary:
	for d: Variant in data().disciplines:
		if String((d as Dictionary).get("id", "")) == id:
			return d
	return {}


static func default_creator() -> Dictionary:
	var lp := {}
	for s: Variant in data().stages:
		var opts: Array = (s as Dictionary).get("options", [])
		lp[String((s as Dictionary).id)] = String((opts[0] as Dictionary).id) if not opts.is_empty() else ""
	return finalize({"name": "Wayfarer", "appearance": HeroLook.default_appearance(), "lifepath": lp, "discipline": "blade"})


static func random_choices(seed_val: int) -> Dictionary:
	var c := RealmRng.Cursor.new(seed_val, 0, RealmRng.STREAM_GEN_ATTRIBUTES, 0x5D)
	var lp := {}
	for s: Variant in data().stages:
		var opts: Array = (s as Dictionary).get("options", [])
		if not opts.is_empty():
			lp[String((s as Dictionary).id)] = String((c.next_pick(opts) as Dictionary).id)
	var ds: Array = data().disciplines
	return {"lifepath": lp, "discipline": String((c.next_pick(ds) as Dictionary).id) if not ds.is_empty() else "blade"}


static func _add(into: Dictionary, deltas: Variant) -> void:
	if not (deltas is Dictionary):
		return
	for k: Variant in (deltas as Dictionary):
		into[String(k)] = int(into.get(String(k), 0)) + int((deltas as Dictionary)[k])


## The `derived` block: what the choices add up to.
static func resolve(creator: Dictionary) -> Dictionary:
	var attrs := {}
	for a: String in ATTRIBUTES:
		attrs[a] = ATTR_BASE
	var skills := {}
	var kit: Array = []
	var coin := COIN_BASE
	var opening := {}
	var lp: Dictionary = creator.get("lifepath", {}) if creator.get("lifepath") is Dictionary else {}
	for sid: String in stage_ids():
		var o := option(String(lp.get(sid, "")))
		if o.is_empty():
			continue
		_add(attrs, o.get("attributes", {}))
		_add(skills, o.get("skills", {}))
		for k: Variant in o.get("kit", []):
			if not String(k) in kit:
				kit.append(String(k))
		coin += int(o.get("coin_cp", 0))
		if o.get("opening") is Dictionary and not (o.opening as Dictionary).is_empty():
			opening = o.opening
	var d := discipline(String(creator.get("discipline", "")))
	_add(attrs, d.get("attributes", {}))
	_add(skills, d.get("skills", {}))
	for k: Variant in d.get("kit", []):
		if not String(k) in kit:
			kit.append(String(k))
	for a: String in ATTRIBUTES:
		attrs[a] = clampi(int(attrs[a]), ATTR_MIN, ATTR_MAX)
	var sk := {}
	for s: String in SKILLS:
		var v := clampi(int(skills.get(s, 0)), 0, SKILL_MAX)
		if v > 0:
			sk[s] = v
	# Loadout: the discipline's rows first, then the default set in iron, four slots, no archetype twice.
	var loadout: Array = []
	var placed := {}
	for row: Variant in d.get("loadout", []):
		var r: Array = row
		if r.size() >= 1 and not placed.has(String(r[0])):
			loadout.append([String(r[0]), String(r[1]) if r.size() > 1 else "iron", String(r[2]) if r.size() > 2 else ""])
			placed[String(r[0])] = true
	for row: Array in DEFAULT_LOADOUT:
		if loadout.size() >= 4:
			break
		if not placed.has(String(row[0])):
			loadout.append([String(row[0]), "iron", String(row[1])])
			placed[String(row[0])] = true
	var app: Dictionary = creator.get("appearance", {}) if creator.get("appearance") is Dictionary else {}
	var fem := String(app.get("body", "masc")) == "fem"
	var raised := option(String(lp.get("raised", "")))
	var look_phrase := "a stranger with %s" % _look_tail(String(creator.get("discipline", "")))
	if not raised.is_empty():
		look_phrase = "a %s stranger with %s" % [_raised_adj(String(raised.id)), _look_tail(String(creator.get("discipline", "")))]
	return {
		"attributes": attrs,
		"skills": sk,
		"kit": kit,
		"coin_cp": clampi(coin, 0, COIN_MAX),
		"loadout": loadout,
		"spells": (d.get("spells", []) as Array).duplicate(),
		"opening_preset": String(opening.get("preset", "")),
		"tie_kind": String(opening.get("tie_kind", "")),
		"background_archetype": String(opening.get("background_archetype", "")),
		"look_phrase": look_phrase,
		"pronoun": "she" if fem else "he",
		"dress": String(d.get("dress", HeroLook.DEFAULT_DRESS)),
	}


static func _raised_adj(id: String) -> String:
	match id:
		"raised.farmstead":
			return "farm-broad"
		"raised.market_town":
			return "town-bred"
		"raised.march_fort":
			return "border-hard"
		"raised.cloister":
			return "cloister-quiet"
	return "road-worn"


static func _look_tail(disc: String) -> String:
	match disc:
		"bow":
			return "a hunter's bow"
		"staff":
			return "a crooked staff"
		"hybrid":
			return "a sword and singed sleeves"
	return "a notched sword"


static func validate(creator: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	var nm := String(creator.get("name", "")).strip_edges()
	if nm.is_empty() or nm.length() > NAME_MAX:
		errs.append("name must be 1..%d characters" % NAME_MAX)
	var lp: Dictionary = creator.get("lifepath", {}) if creator.get("lifepath") is Dictionary else {}
	for sid: String in stage_ids():
		var o := option(String(lp.get(sid, "")))
		if o.is_empty() or String(o.get("id", "")).get_slice(".", 0) != sid:
			errs.append("lifepath.%s is not a %s option" % [sid, sid])
	if discipline(String(creator.get("discipline", ""))).is_empty():
		errs.append("unknown discipline '%s'" % String(creator.get("discipline", "")))
	if not (creator.get("appearance") is Dictionary):
		errs.append("appearance missing")
	return errs


static func finalize(creator: Dictionary) -> Dictionary:
	var c := creator.duplicate(true)
	c["format"] = FORMAT
	c["name"] = String(c.get("name", "")).strip_edges().left(NAME_MAX)
	c["appearance"] = HeroLook.normalize(c.get("appearance", {}))
	c["orientation_flavour"] = String(c.get("discipline", "blade"))
	c["derived"] = resolve(c)
	var canon := JSON.stringify({"n": c.name, "a": c.appearance, "l": c.get("lifepath", {}), "d": c.get("discipline", "")}, "", true)
	c["digest"] = "%016x" % (RealmRng.hash_string(canon) & 0x7FFFFFFFFFFFFFFF)
	return c


## Applies the effects a booted ValleySession can hold for `slot` (stub scope: the weapon skills' starting
## levels; the purse is given at join as `starting_coin`, the loadout by LivingValley, the Opening tie by the
## session's journey). Returns {ok, applied}.
static func apply_to_session(session: Object, slot: int, creator: Dictionary) -> Dictionary:
	var applied: Array[String] = []
	if session == null or not (creator.get("derived") is Dictionary):
		return {"ok": false, "applied": applied}
	var der: Dictionary = creator.derived
	var prog: Object = session.get("progression")
	if prog != null and prog.get("weapon_skills") != null:
		var ws: WeaponSkills = prog.get("weapon_skills")
		if ws.has_slot(slot):
			var fams: Dictionary = (ws._slots[slot] as Dictionary).get("skills", {})
			for s: String in WEAPON_SKILLS:
				var lvl := int((der.get("skills", {}) as Dictionary).get(s, 0))
				if lvl <= 0 or not fams.has(s):
					continue
				var st: Dictionary = fams[s]
				if int(st.get("level", 0)) >= lvl:
					continue
				st["level"] = lvl
				st["xp"] = WeaponSkills.total_xp_for_level(lvl)
				st["xp_in_level"] = 0
				st["xp_to_next"] = WeaponSkills.xp_for_level_step(lvl)
				st["rank_tier"] = WeaponSkills.rank_tier_for_level(lvl)
				applied.append("skill.%s=%d" % [s, lvl])
	return {"ok": true, "applied": applied}

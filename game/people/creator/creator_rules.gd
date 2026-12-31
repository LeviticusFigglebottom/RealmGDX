class_name CreatorRules
extends RefCounted
## Character creator rules (docs/slice/creator/SCHEMA.md v1, sections 2, 3, 5 and 6; Cloud B lane b-classes).
## Lifepath and discipline data (people/data/creator/*.json), what a choice set grants (`resolve`), checking it
## (`validate`), filling a save-ready creator chunk (`finalize`) and putting its effects on a booted ValleySession
## for one player slot (`apply_to_session`). All static; the only randomness is `random_choices(seed)` through
## RealmRng, so every client derives the same journey from the same choices (MULTIPLAYER_READY).
##
## Who calls what (P5 creator UI): data() / stage_ids() / option() / discipline() to draw the pages,
## random_choices(seed) for Randomise, validate() before Begin, finalize() to build session_config["creator"].
## ValleySession.boot(opts.creator) calls apply_to_session for the lead slot; P5 calls apply_loadout(controller,
## creator) once the scene's WeaponLoadoutController exists (the session has none). README: docs/slice/b-classes.

const _D := preload("res://people/people_data.gd")
const _JourneyStart := preload("res://scenes/valley/journey_start.gd")

const FORMAT := "realm-creator/1"
const STAGES: Array[String] = ["raised", "youth", "became", "drive"]
const ATTRIBUTES: Array[String] = ["might", "grace", "wits", "presence", "vigor"]
## SIM_CONTRACT skill ids in index order (lead decision 1).
const SKILLS: Array[String] = ["blade", "short", "heavy", "polearm", "ranged", "unarmed", "skill.magic.heat",
	"skill.magic.cold", "skill.magic.charge", "skill.magic.water", "skill.magic.earth", "skill.magic.sanctity",
	"athletics", "stealth", "speech", "trade", "craft", "lore", "riding"]
## The six skills WeaponSkills keeps (its CANONICAL_FAMILIES); the creator seeds their levels.
const WEAPON_SKILLS: Array[String] = ["blade", "short", "heavy", "polearm", "ranged", "unarmed"]
const ATTR_BASE := 50
const ATTR_MIN := 20
const ATTR_MAX := 80
const SKILL_MIN := 0
const SKILL_MAX := 40
const COIN_BASE := 120
const COIN_MIN := 0
const COIN_MAX := 600
const NAME_MAX := 32
const DEFAULT_DISCIPLINE := "blade"
const FILL_TIER := "iron"
const LOADOUT_SLOTS := 4
## RealmRng entity for the creator's Randomise draws (GEN_Background stream; key = stage index, 4 = discipline).
const RANDOM_ENTITY := 0xC7EA70
const KIT_SOURCE := "creator"

## Appearance tables (SCHEMA.md section 1). HeroLook (P5) owns the colour ramps and the rig; these are the ids.
const SKIN_IDS: Array[String] = ["porcelain", "fair", "rose", "olive", "tan", "bronze", "umber", "ebony"]
const HAIR_IDS: Array[String] = ["black", "dark_brown", "brown", "auburn", "ginger", "blond", "ash", "grey", "white"]
const APPEARANCE_ENUMS := {
	"body": ["masc", "fem"],
	"build": ["lean", "average", "broad", "heavy"],
	"height": ["short", "average", "tall"],
	"face.eyes": ["level", "narrow", "wide", "heavy", "deep"],
	"face.eye_colour": ["brown", "hazel", "green", "blue", "grey", "dark"],
	"face.brows": ["soft", "thin", "thick", "heavy", "arched"],
	"face.nose": ["straight", "button", "broad", "long", "hooked"],
	"face.mouth": ["neutral", "thin", "full", "wide", "stern"],
	"hair.style": ["cropped", "short", "long", "tied", "braid", "topknot", "wild", "bald"],
	"beard.style": ["none", "stubble", "moustache", "short", "full", "long", "forked"],
	"voice.id": ["deep", "warm", "rough", "clear", "bright", "soft"],
}
const MARK_IDS: Array[String] = ["scar_cheek", "scar_brow", "scar_lip", "freckles", "woad", "kohl"]
const MARKS_MAX := 2
const PITCH_MIN := -2
const PITCH_MAX := 2
const BUILD_LOOK := {"lean": "lean", "average": "", "broad": "broad-shouldered", "heavy": "heavy-set"}

static var _cache: Dictionary = {}


# ------------------------------------------------------------------------------------------------- data

## {stages: [{id, prompt, options: [option...]}...], disciplines: [discipline...], kit: {id: item}} (cached).
static func data() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	var lp: Variant = _D.local("creator/lifepaths.json")
	var dc: Variant = _D.local("creator/disciplines.json")
	var kt: Variant = _D.local("creator/kit.json")
	var out := {"stages": [], "disciplines": [], "kit": {}}
	if lp is Dictionary:
		for st_v: Variant in (lp as Dictionary).get("stages", []):
			if st_v is Dictionary:
				var st: Dictionary = (st_v as Dictionary).duplicate(true)
				var opts: Array = []
				for o_v: Variant in st.get("options", []):
					if o_v is Dictionary:
						opts.append(_ints(o_v))
				st["options"] = opts
				(out["stages"] as Array).append(st)
	if dc is Dictionary:
		for d_v: Variant in (dc as Dictionary).get("disciplines", []):
			if d_v is Dictionary:
				(out["disciplines"] as Array).append(_ints(d_v))
	if kt is Dictionary and (kt as Dictionary).get("items") is Dictionary:
		out["kit"] = ((kt as Dictionary)["items"] as Dictionary).duplicate(true)
	_cache = out
	return _cache


## Drops the cached tables (tests that retune data).
static func reload() -> void:
	_cache = {}


static func stage_ids() -> Array[String]:
	return STAGES.duplicate()


static func stage(stage_id: String) -> Dictionary:
	for st: Dictionary in data()["stages"]:
		if String(st.get("id", "")) == stage_id:
			return st
	return {}


## A lifepath option by id ("raised.farmstead"), or {}.
static func option(id: String) -> Dictionary:
	for st: Dictionary in data()["stages"]:
		for o: Dictionary in st.get("options", []):
			if String(o.get("id", "")) == id:
				return o
	return {}


## A discipline by id ("blade" | "bow" | "staff" | "hybrid"), or {}.
static func discipline(id: String) -> Dictionary:
	for d: Dictionary in data()["disciplines"]:
		if String(d.get("id", "")) == id:
			return d
	return {}


static func disciplines() -> Array:
	return (data()["disciplines"] as Array).duplicate(true)


static func discipline_ids() -> Array[String]:
	var out: Array[String] = []
	for d: Dictionary in data()["disciplines"]:
		out.append(String(d.get("id", "")))
	return out


## A kit item row {name, kind, weight_kg, volume_l, doc} by id, or {}.
static func kit_item(id: String) -> Dictionary:
	var k: Dictionary = data()["kit"]
	return (k.get(id, {}) as Dictionary).duplicate(true) if k.get(id) is Dictionary else {}


# ------------------------------------------------------------------------------------------- appearance

static func default_appearance() -> Dictionary:
	return {
		"version": 1,
		"body": "masc",
		"build": "average",
		"height": "average",
		"skin": "fair",
		"face": {"eyes": "level", "eye_colour": "brown", "brows": "soft", "nose": "straight", "mouth": "neutral"},
		"hair": {"style": "short", "colour": "brown"},
		"beard": {"style": "none", "colour": ""},
		"marks": [],
		"voice": {"id": "warm", "pitch": 0},
		"seed": 0,
	}


## SCHEMA.md section 1: unknown or missing keys take the default; ints are ints again after a JSON load.
## HeroLook.normalize (P5) gives the same result.
static func normalize_appearance(a_v: Variant) -> Dictionary:
	var a: Dictionary = a_v if a_v is Dictionary else {}
	var out := default_appearance()
	for k: String in ["body", "build", "height"]:
		out[k] = _pick(a.get(k), APPEARANCE_ENUMS[k], String(out[k]))
	out["skin"] = _pick(a.get("skin"), SKIN_IDS, String(out["skin"]))
	var face: Dictionary = a.get("face", {}) if a.get("face") is Dictionary else {}
	for k: String in ["eyes", "eye_colour", "brows", "nose", "mouth"]:
		(out["face"] as Dictionary)[k] = _pick(face.get(k), APPEARANCE_ENUMS["face." + k], String(out["face"][k]))
	var hair: Dictionary = a.get("hair", {}) if a.get("hair") is Dictionary else {}
	(out["hair"] as Dictionary)["style"] = _pick(hair.get("style"), APPEARANCE_ENUMS["hair.style"], "short")
	(out["hair"] as Dictionary)["colour"] = _pick(hair.get("colour"), HAIR_IDS, "brown")
	var beard: Dictionary = a.get("beard", {}) if a.get("beard") is Dictionary else {}
	(out["beard"] as Dictionary)["style"] = _pick(beard.get("style"), APPEARANCE_ENUMS["beard.style"], "none")
	var bc := String(beard.get("colour", "")) if beard.get("colour") is String else ""
	(out["beard"] as Dictionary)["colour"] = bc if (bc == "" or bc in HAIR_IDS) else ""
	var marks: Array = []
	if a.get("marks") is Array:
		for m: Variant in (a["marks"] as Array):
			if m is String and String(m) in MARK_IDS and not (String(m) in marks) and marks.size() < MARKS_MAX:
				marks.append(String(m))
	out["marks"] = marks
	var voice: Dictionary = a.get("voice", {}) if a.get("voice") is Dictionary else {}
	(out["voice"] as Dictionary)["id"] = _pick(voice.get("id"), APPEARANCE_ENUMS["voice.id"], "warm")
	(out["voice"] as Dictionary)["pitch"] = clampi(_whole(voice.get("pitch", 0), 0), PITCH_MIN, PITCH_MAX)
	out["seed"] = maxi(0, _whole(a.get("seed", 0), 0))
	return out


static func _pick(v: Variant, allowed: Array, fallback: String) -> String:
	if v is String or v is StringName:
		var s := String(v)
		if s in allowed:
			return s
	return fallback


static func _whole(v: Variant, fallback: int) -> int:
	if v is int:
		return int(v)
	if v is float and is_finite(float(v)) and float(v) == floorf(float(v)) and absf(float(v)) < 9.0e15:
		return int(v)
	return fallback


# --------------------------------------------------------------------------------------------- choices

## The first option of each stage, the blade, the default look.
static func default_creator() -> Dictionary:
	var lp := {}
	for sid: String in STAGES:
		var opts: Array = stage(sid).get("options", [])
		lp[sid] = String((opts[0] as Dictionary).get("id", "")) if not opts.is_empty() else ""
	return finalize({
		"name": "Wynn Ashby",
		"appearance": default_appearance(),
		"lifepath": lp,
		"discipline": DEFAULT_DISCIPLINE,
	})


## VISION P3: the ready-made characters (people/data/creator/pregens.json): [{id, name, title, pitch, face,
## lifepath, discipline}], each made from the same parts a player chooses.
static func pregens() -> Array:
	var v: Variant = _D.local("creator/pregens.json")
	return ((v as Dictionary).get("pregens", []) as Array).duplicate(true) if v is Dictionary else []


## The finalized creator chunk of ready-made character `id` ({} if none): its name, its face preset (HeroLook), its
## lifepath and discipline.
static func pregen_creator(id: String) -> Dictionary:
	for p_v: Variant in pregens():
		var p: Dictionary = p_v
		if String(p.get("id", "")) != id:
			continue
		var c := default_creator()
		c.name = String(p.get("name", c.name))
		var face := HeroLook.preset(String(p.get("face", "")))
		if not face.is_empty():
			c.appearance = face
		c.lifepath = (p.get("lifepath", {}) as Dictionary).duplicate(true)
		c.discipline = String(p.get("discipline", DEFAULT_DISCIPLINE))
		return finalize(c)
	return {}


## {lifepath: {stage: option_id}, discipline} drawn with RealmRng from `seed` (the UI's Randomise).
static func random_choices(seed_val: int) -> Dictionary:
	var lp := {}
	for i in STAGES.size():
		var opts: Array = stage(STAGES[i]).get("options", [])
		if opts.is_empty():
			lp[STAGES[i]] = ""
			continue
		var idx := RealmRng.draw_int_range(seed_val, RANDOM_ENTITY, RealmRng.STREAM_GEN_BACKGROUND, i, 0, 0, opts.size() - 1)
		lp[STAGES[i]] = String((opts[idx] as Dictionary).get("id", ""))
	var ids := discipline_ids()
	var di := RealmRng.draw_int_range(seed_val, RANDOM_ENTITY, RealmRng.STREAM_GEN_BACKGROUND, STAGES.size(), 0, 0, ids.size() - 1)
	return {"lifepath": lp, "discipline": ids[di] if not ids.is_empty() else DEFAULT_DISCIPLINE}


# --------------------------------------------------------------------------------------------- resolve

## The `derived` block (SCHEMA.md section 5) for a creator's choices. `offered_archetypes`: the wizard background
## families on offer, so a drive that wants `adopt_notable` falls back when none is offered (empty = assume offered).
static func resolve(creator: Dictionary, offered_archetypes: Array = []) -> Dictionary:
	var lp: Dictionary = creator.get("lifepath", {}) if creator.get("lifepath") is Dictionary else {}
	var parts: Array[Dictionary] = []
	for sid: String in STAGES:
		var o := option(String(lp.get(sid, "")))
		if not o.is_empty() and String(o.get("stage", "")) == sid:
			parts.append(o)
	var disc := discipline(String(creator.get("discipline", "")))
	if disc.is_empty():
		disc = discipline(DEFAULT_DISCIPLINE)
	if creator.get("taken_over") is Dictionary:
		return _resolve_taken_over(creator, creator["taken_over"])
	parts.append(disc)

	var attrs := {}
	for a: String in ATTRIBUTES:
		attrs[a] = ATTR_BASE
	var sk := {}
	var kit: Array = []
	var coin := COIN_BASE
	for p: Dictionary in parts:
		var pa: Dictionary = p.get("attributes", {})
		for a: String in ATTRIBUTES:
			attrs[a] = int(attrs[a]) + int(pa.get(a, 0))
		var ps: Dictionary = p.get("skills", {})
		for s: String in SKILLS:
			if ps.has(s):
				sk[s] = int(sk.get(s, 0)) + int(ps[s])
		for k: Variant in p.get("kit", []):
			if not (String(k) in kit):
				kit.append(String(k))
		coin += int(p.get("coin_cp", 0))
	for a: String in ATTRIBUTES:
		attrs[a] = clampi(int(attrs[a]), ATTR_MIN, ATTR_MAX)
	var skills := {}
	for s: String in SKILLS:
		var v := clampi(int(sk.get(s, 0)), SKILL_MIN, SKILL_MAX)
		if v != 0:
			skills[s] = v

	var drive := option(String(lp.get("drive", "")))
	var op: Dictionary = drive.get("opening", {}) if drive.get("opening") is Dictionary else {}
	var arch := String(op.get("background_archetype", ""))
	if not offered_archetypes.is_empty() and not (arch in offered_archetypes) and op.has("background_fallback"):
		arch = String(op["background_fallback"])

	var appearance := normalize_appearance(creator.get("appearance", {}))
	return {
		"attributes": attrs,
		"skills": skills,
		"kit": kit,
		"coin_cp": clampi(coin, COIN_MIN, COIN_MAX),
		"loadout": loadout_rows(disc),
		"spells": (disc.get("spells", []) as Array).duplicate(),
		"opening_preset": String(op.get("preset", "")),
		"tie_kind": String(op.get("tie_kind", "")),
		"background_archetype": arch,
		"look_phrase": look_phrase(appearance, option(String(lp.get("raised", ""))), disc),
		"pronoun": "she" if String(appearance["body"]) == "fem" else "he",
		"dress": String(disc.get("dress", "")),
	}


## Someone else's life (New Journey's take-over): their own purse and things (StartGear reads the role), no discipline's.
static func _resolve_taken_over(creator: Dictionary, who: Dictionary) -> Dictionary:
	var attrs := {}
	for a: String in ATTRIBUTES:
		attrs[a] = ATTR_BASE
	var skills := {}
	for s: String in SKILLS:
		if (who.get("skills", {}) as Dictionary).has(s):
			skills[s] = clampi(int(who["skills"][s]), SKILL_MIN, SKILL_MAX)
	var appearance := normalize_appearance(creator.get("appearance", {}))
	return {
		"attributes": attrs, "skills": skills, "kit": [], "coin_cp": maxi(0, int(who.get("coin_cp", 0))), "loadout": [], "spells": [],
		"opening_preset": "", "tie_kind": "", "background_archetype": "adopt_notable",
		"look_phrase": "someone you have seen about the place", "pronoun": "she" if String(appearance["body"]) == "fem" else "he", "dress": "plain",
	}


## The discipline's own arms, [archetype, tier, shield], and no more (owner, 2026-12-21: nobody starts with a weapon that is
## not theirs).
static func loadout_rows(disc: Dictionary) -> Array:
	var rows: Array = []
	var placed: Array[String] = []
	for r_v: Variant in disc.get("loadout", []):
		if r_v is Array and (r_v as Array).size() >= 1 and rows.size() < LOADOUT_SLOTS:
			var r: Array = r_v
			var arch := String(r[0])
			if arch in placed:
				continue
			rows.append([arch, String(r[1]) if r.size() > 1 else FILL_TIER, String(r[2]) if r.size() > 2 else ""])
			placed.append(arch)
	return rows


## "a farm-broad stranger with a notched sword" (the summary page and NPC barks).
static func look_phrase(appearance: Dictionary, raised: Dictionary, disc: Dictionary) -> String:
	var words: Array[String] = []
	var bw := String(BUILD_LOOK.get(String(appearance.get("build", "average")), ""))
	if bw != "":
		words.append(bw)
	var rw := String(raised.get("look", ""))
	if rw != "":
		words.append(rw)
	words.append("stranger")
	var tail := String(disc.get("look", ""))
	var core := " ".join(words)
	var art := "an" if core.substr(0, 1) in ["a", "e", "i", "o", "u"] else "a"
	return ("%s %s %s" % [art, core, tail]).strip_edges()


# ------------------------------------------------------------------------------------ validate / finalize

## Error strings for a creator the UI is about to begin with; empty = valid.
static func validate(creator: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	if creator.has("format") and String(creator["format"]) != FORMAT:
		errs.append("format must be %s" % FORMAT)
	var nm := String(creator.get("name", "")).strip_edges() if creator.get("name") is String else ""
	if nm.length() < 1 or nm.length() > NAME_MAX:
		errs.append("name must be 1..%d characters" % NAME_MAX)
	var lp: Variant = creator.get("lifepath", null)
	if not (lp is Dictionary):
		errs.append("lifepath must be a Dictionary")
	else:
		for sid: String in STAGES:
			var oid := String((lp as Dictionary).get(sid, ""))
			var o := option(oid)
			if o.is_empty() or String(o.get("stage", "")) != sid:
				errs.append("lifepath.%s: unknown option '%s'" % [sid, oid])
	if discipline(String(creator.get("discipline", ""))).is_empty():
		errs.append("discipline: unknown '%s'" % String(creator.get("discipline", "")))
	var a: Variant = creator.get("appearance", null)
	if not (a is Dictionary):
		errs.append("appearance must be a Dictionary")
	else:
		var n := normalize_appearance(a)
		for k: String in ["body", "build", "height", "skin"]:
			if String((a as Dictionary).get(k, "")) != String(n[k]):
				errs.append("appearance.%s: unknown '%s'" % [k, str((a as Dictionary).get(k, ""))])
		for grp: String in ["face", "hair", "beard", "voice"]:
			var g: Dictionary = (a as Dictionary).get(grp, {}) if (a as Dictionary).get(grp) is Dictionary else {}
			for k: String in (n[grp] as Dictionary).keys():
				if g.has(k) and str(g[k]) != str(n[grp][k]) and not (g[k] is float and _whole(g[k], -99) == int(n[grp][k])):
					errs.append("appearance.%s.%s: unknown '%s'" % [grp, k, str(g[k])])
		var marks: Variant = (a as Dictionary).get("marks", [])
		if not (marks is Array) or (marks as Array).size() != (n["marks"] as Array).size():
			errs.append("appearance.marks: up to %d distinct of %s" % [MARKS_MAX, ", ".join(MARK_IDS)])
	return errs


## A copy with `format`, `name` (stripped), `appearance` (normalised), `orientation_flavour`, `derived` and `digest`
## filled; the save-ready chunk. Keys outside the schema are dropped.
static func finalize(creator: Dictionary, offered_archetypes: Array = []) -> Dictionary:
	var lp_in: Dictionary = creator.get("lifepath", {}) if creator.get("lifepath") is Dictionary else {}
	var lp := {}
	for sid: String in STAGES:
		lp[sid] = String(lp_in.get(sid, ""))
	var disc := String(creator.get("discipline", DEFAULT_DISCIPLINE))
	var c := {
		"format": FORMAT,
		"name": String(creator.get("name", "")).strip_edges().substr(0, NAME_MAX) if creator.get("name") is String else "",
		"appearance": normalize_appearance(creator.get("appearance", {})),
		"lifepath": lp,
		"discipline": disc,
		"orientation_flavour": String(discipline(disc).get("orientation_flavour", disc)),
	}
	if creator.get("taken_over") is Dictionary:
		var w: Dictionary = creator["taken_over"]
		c["taken_over"] = {"role": String(w.get("role", "")), "coin_cp": maxi(0, _whole(w.get("coin_cp", 0), 0)), "skills": _ints(w.get("skills", {}))}
	c["derived"] = resolve(c, offered_archetypes)
	c["digest"] = digest(c)
	return c


## MenuFormat.hex_digest of the canonical JSON of name + appearance + lifepath + discipline.
static func digest(creator: Dictionary) -> String:
	return MenuFormat.hex_digest(RealmRng.canonical_json({
		"name": creator.get("name", ""),
		"appearance": normalize_appearance(creator.get("appearance", {})),
		"lifepath": creator.get("lifepath", {}),
		"discipline": creator.get("discipline", ""),
	}))


# ------------------------------------------------------------------------------------------- save chunk

## The creator chunk as TRVL saves it (inside the shared section's `journey`; docs/SAVES.md row): the finalized
## creator, plain JSON values only (no Variant binary, no StringName/Color/Vector).
static func to_dict(creator: Dictionary) -> Dictionary:
	return finalize(creator)


## Reads a creator chunk back from a loaded save: ints restored (JSON numbers load as floats), the appearance
## normalised, `derived` and `digest` recomputed (the recomputed one wins when data was retuned; SCHEMA.md 5).
## Saving the result again writes the same bytes. {ok, creator, error, retuned}
static func from_dict(v: Variant) -> Dictionary:
	if not (v is Dictionary):
		return {"ok": false, "creator": {}, "error": "creator must be a Dictionary", "retuned": false}
	var d: Dictionary = _ints(v)
	if d.has("format") and String(d["format"]) != FORMAT:
		return {"ok": false, "creator": {}, "error": "creator format '%s' is not %s" % [str(d["format"]), FORMAT], "retuned": false}
	var c := finalize(d)
	var retuned := d.get("derived") is Dictionary and RealmRng.canonical_json(d["derived"]) != RealmRng.canonical_json(c["derived"])
	return {"ok": true, "creator": c, "error": "", "retuned": retuned}


## Canonicalises the creator keys of a loaded `journey` in place (ValleySession's TRVL load calls it).
static func load_journey(journey: Dictionary) -> String:
	if journey.has("creator"):
		var r := from_dict(journey["creator"])
		if not bool(r["ok"]):
			return "TRVL.journey.creator: " + String(r["error"])
		journey["creator"] = r["creator"]
	if journey.has("creator_slot"):
		journey["creator_slot"] = _whole(journey["creator_slot"], 0)
	if journey.get("creator_slots") is Dictionary:
		var by: Dictionary = journey["creator_slots"]
		for k: Variant in by.keys():
			var e: Dictionary = by[k] if by[k] is Dictionary else {}
			var r := from_dict(e.get("creator", {}))
			if not bool(r["ok"]):
				return "TRVL.journey.creator_slots.%s: %s" % [str(k), String(r["error"])]
			by[k] = {"creator": r["creator"], "opening": _ints(e.get("opening", {}))}
	return ""


# --------------------------------------------------------------------------------------------- session

## The creator of `player_slot` in a booted ValleySession ({} when that slot has none).
static func creator_for(session: Object, player_slot: int) -> Dictionary:
	if session == null:
		return {}
	var j: Dictionary = session.get("journey") if session.get("journey") is Dictionary else {}
	var by: Dictionary = j.get("creator_slots", {}) if j.get("creator_slots") is Dictionary else {}
	if by.get(str(player_slot)) is Dictionary:
		return ((by[str(player_slot)] as Dictionary).get("creator", {}) as Dictionary).duplicate(true)
	if j.get("creator") is Dictionary and int(j.get("creator_slot", 0)) == player_slot:
		return (j["creator"] as Dictionary).duplicate(true)
	return {}


## Attributes of `player_slot` (base 50 each when it has no creator).
static func attributes_for(session: Object, player_slot: int) -> Dictionary:
	var c := creator_for(session, player_slot)
	if c.get("derived") is Dictionary and (c["derived"] as Dictionary).get("attributes") is Dictionary:
		return ((c["derived"] as Dictionary)["attributes"] as Dictionary).duplicate(true)
	var out := {}
	for a: String in ATTRIBUTES:
		out[a] = ATTR_BASE
	return out


## Skill values of `player_slot`: the creator's start for all 19 (0 when unset). Weapon skills grow in WeaponSkills
## afterwards; read those there.
static func skills_for(session: Object, player_slot: int) -> Dictionary:
	var c := creator_for(session, player_slot)
	var sk: Dictionary = {}
	if c.get("derived") is Dictionary and (c["derived"] as Dictionary).get("skills") is Dictionary:
		sk = (c["derived"] as Dictionary)["skills"]
	var out := {}
	for s: String in SKILLS:
		out[s] = int(sk.get(s, 0))
	return out


## Puts a creator's effects on a booted ValleySession for `player_slot`: purse, weapon skill levels, kit (once),
## the Opening preset and tie, the name, and the creator chunk in `journey` (saved in TRVL). `loadout`: the scene's
## WeaponLoadoutController when there is one (else call apply_loadout later). {ok, applied: [...], creator, error}
static func apply_to_session(session: Object, player_slot: int, creator: Dictionary, loadout: Object = null) -> Dictionary:
	if session == null or session.get("surfaces") == null:
		return {"ok": false, "applied": [], "error": "session not booted"}
	var c := finalize(creator)
	var errs := validate(c)
	if not errs.is_empty():
		return {"ok": false, "applied": [], "error": "; ".join(errs), "creator": c}
	var der: Dictionary = c["derived"]
	var applied: Array[String] = []
	var surfaces: Object = session.get("surfaces")
	if not bool(surfaces.call(&"has_player", player_slot)):
		return {"ok": false, "applied": [], "error": "player_slot %d has not joined" % player_slot, "creator": c}

	# Purse: absolute, so applying twice changes nothing.
	var cur := int(surfaces.call(&"coin_of", player_slot))
	var want := int(der["coin_cp"])
	if cur != want:
		surfaces.call(&"credit_coin", player_slot, want - cur)
	var purse: Object = session.get("purse")
	if purse != null:
		purse.call(&"adopt", player_slot)
	applied.append("coin")

	# Weapon skills: seed the six weapon families' levels (never lowers an earned level).
	var prog: Object = session.get("progression")
	var ws: Object = prog.get("weapon_skills") if prog != null else null
	if ws != null and bool(ws.call(&"has_slot", player_slot)):
		for s: String in WEAPON_SKILLS:
			var lv := int((der["skills"] as Dictionary).get(s, 0))
			if lv > 0:
				ws.call(&"seed_level", player_slot, s, lv)
		applied.append("weapon_skills")
	applied.append("skills")
	applied.append("attributes")

	# Kit into the pack, once per slot.
	var kit_res := grant_kit(session, player_slot, der["kit"])
	if bool(kit_res.get("ok", false)):
		applied.append("kit")

	# The loadout lives on the scene's controller.
	if loadout != null:
		apply_loadout(loadout, c)
		applied.append("loadout")

	# Journey: the creator chunk, the name, the Opening preset and tie.
	var j: Dictionary = session.get("journey") if session.get("journey") is Dictionary else {}
	var lead := lead_slot(session)
	var tie := _resolve_tie(session, player_slot, c, j)
	if player_slot == lead:
		j["creator"] = c
		j["creator_slot"] = player_slot
		var bg: Dictionary = j.get("background", {}) if j.get("background") is Dictionary else {}
		bg["character_name"] = String(c["name"])
		j["background"] = bg
		if not tie.is_empty():
			j["opening"] = tie
	else:
		var by: Dictionary = j.get("creator_slots", {}) if j.get("creator_slots") is Dictionary else {}
		by[str(player_slot)] = {"creator": c, "opening": tie}
		j["creator_slots"] = by
	if not j.has("mode"):
		j["mode"] = "new_game"
	session.set("journey", j)
	applied.append("name")
	if not tie.is_empty():
		applied.append("opening")
	return {"ok": true, "applied": applied, "creator": c, "opening": tie, "kit": kit_res, "error": ""}


## The slot the journey belongs to: the Chronicle player whose person is journey.person_id, else the lowest joined.
static func lead_slot(session: Object) -> int:
	var j: Dictionary = session.get("journey") if session.get("journey") is Dictionary else {}
	if j.has("creator_slot"):
		return int(j["creator_slot"])
	var pid := int(j.get("person_id", 0))
	var ch: Object = session.get("chronicle")
	if pid != 0 and ch != null:
		for row_v: Variant in ch.call(&"players"):
			if row_v is Dictionary and int((row_v as Dictionary).get("person", 0)) == pid:
				return int((row_v as Dictionary).get("slot", 0))
	var surfaces: Object = session.get("surfaces")
	var best := -1
	if surfaces != null:
		for s in 255:
			if bool(surfaces.call(&"has_player", s)):
				best = s
				break
	return maxi(best, 0)


static func _resolve_tie(session: Object, player_slot: int, c: Dictionary, j: Dictionary) -> Dictionary:
	var der: Dictionary = c["derived"]
	var preset := String(der.get("opening_preset", ""))
	var ch: Object = session.get("chronicle")
	if preset == "" or ch == null:
		return {}
	var own := _JourneyStart.own_town_tie(preset, String(c["name"])) if ThemeTown.runs("road") else {}
	if not own.is_empty():
		return own
	var family := ""
	for fam: String in _JourneyStart.FAMILY_TO_PRESET:
		if String(_JourneyStart.FAMILY_TO_PRESET[fam]) == preset:
			family = fam
	var bg: Dictionary = (j.get("background", {}) as Dictionary).duplicate(true) if j.get("background") is Dictionary else {}
	bg["archetype"] = family
	bg["id"] = preset
	bg["character_name"] = String(c["name"])
	var pid := 0
	for row_v: Variant in ch.call(&"players"):
		if row_v is Dictionary and int((row_v as Dictionary).get("slot", -1)) == player_slot:
			pid = int((row_v as Dictionary).get("person", 0))
	var sid := int(session.get("active_settlement_id"))
	var tie := _JourneyStart.resolve_opening_tie(ch, sid, pid, bg)
	tie["preset"] = preset
	return tie


## Adds the creator kit to the slot's ItemLedger as ItemModels (base_id kit.<id>); does nothing when this slot
## already carries creator kit. {ok, added: [item_id...], skipped}
static func grant_kit(session: Object, player_slot: int, kit: Array) -> Dictionary:
	if not ThemeTown.runs("start_gear"):
		return {"ok": true, "items": []}      # B5: this theme's newcomer carries its goods, not the default kit
	var m9: Object = session.get("m9_world")
	var led: ItemLedger = m9.get("item_ledger") as ItemLedger if m9 != null else null
	if led == null or not led.is_slot_active(player_slot):
		return {"ok": false, "added": [], "error": "no ledger for slot %d" % player_slot}
	for it: ItemModel in led.list_items(player_slot):
		if String(it.craft_profile.get("source", "")) == KIT_SOURCE or not led.list_items(player_slot).is_empty():
			return {"ok": true, "added": [], "skipped": true}     # StartGear gave this person their things as they joined
	var ch: Object = session.get("chronicle")
	var year := int(ch.call(&"get_year")) if ch != null and ch.has_method(&"get_year") else 100
	var tick := int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0
	var place := String(session.call(&"settlement_name", int(session.get("active_settlement_id")))) if session.has_method(&"settlement_name") else ""
	var pid := 0
	if ch != null:
		for row_v: Variant in ch.call(&"players"):
			if row_v is Dictionary and int((row_v as Dictionary).get("slot", -1)) == player_slot:
				pid = int((row_v as Dictionary).get("person", 0))
	var seed_val := int(session.get("world_seed"))
	# ws7b's JourneyPurse.apply_background_start may already have put the same kit in as `kit.<id>` commodity
	# stacks (P5 hands the creator's kit through the background's `starting_gear`): each one becomes the item below,
	# so the pack never holds both.
	var comms: Dictionary = led.slot_state(player_slot).get("commodities", {})
	var converted: Array = []
	for k: Variant in kit:
		var key := JourneyPurse.kit_stack_key(JourneyPurse.kit_id(String(k)))
		if comms.get(key) is Dictionary:
			var n := int((comms[key] as Dictionary).get("count", 0)) - 1
			if n <= 0:
				comms.erase(key)
			else:
				(comms[key] as Dictionary)["count"] = n
			converted.append(String(k))
	var added: Array = []
	for i in kit.size():
		var row := kit_item(String(kit[i]))
		if row.is_empty():
			continue
		var it := make_kit_item(String(kit[i]), row, i, player_slot, pid, seed_val, year, tick, place)
		var r := led.add_item(player_slot, it)
		if bool(r.get("ok", false)):
			added.append(int(r["item_id"]))
	return {"ok": true, "added": added, "skipped": false, "converted": converted}


## One creator kit item as an ItemModel the ledger saves like any other.
static func make_kit_item(kit_id: String, row: Dictionary, index: int, player_slot: int, person_id: int, seed_val: int,
		year: int, tick: int, place: String) -> ItemModel:
	var it := ItemModel.new()
	it.base_id = "kit." + kit_id
	var kind := String(row.get("kind", "tool"))
	it.template_kind = kind if kind in ["tool", "dish", "armour"] else "tool"
	it.craft_key = CraftProfile.hash64_variant({"kit": kit_id, "slot": player_slot, "index": index, "seed": seed_val})
	it.look_seed = it.craft_key & 0x7FFFFFFF
	it.display_name = String(row.get("name", kit_id))
	it.maker_name = "unknown"
	it.origin_settlement = place
	it.crafted_year = year
	it.crafted_tick = tick
	it.owner_of_record = person_id
	it.holder_id = person_id
	it.last_referenced_tick = tick
	it.process_summary = String(row.get("doc", ""))
	it.weight_kg = maxf(0.05, float(row.get("weight_kg", 0.5)))
	it.volume_l = maxf(0.05, float(row.get("volume_l", 0.5)))
	it.bulky = false
	it.condition = {
		"durability_hits": 100, "max_durability_hits": 100, "state": "sound", "corrosion_steps": 0,
		"corrosion_material": "", "dents": 0, "soak": 0, "burned": false, "freshness": 255,
	}
	it.craft_profile = {"ok": true, "domain": "creator_kit", "kit_id": kit_id, "craft_key": it.craft_key, "source": KIT_SOURCE}
	it.record_event("carried", tick, year, person_id, "you", place, String(row.get("doc", "")))
	return it


## The discipline's arms on a bare loadout controller, for a preview with no ledger. Play uses StartGear and PlayerGear.
static func apply_loadout(controller: Object, creator: Dictionary) -> Dictionary:
	if controller == null:
		return {"ok": false, "error": "no loadout controller"}
	var der: Dictionary = creator.get("derived", {}) if creator.get("derived") is Dictionary else {}
	var rows: Array = der.get("loadout", []) if der.get("loadout") is Array else loadout_rows(discipline(String(creator.get("discipline", DEFAULT_DISCIPLINE))))
	controller.call(&"clear_loadout")
	for i in mini(rows.size(), LOADOUT_SLOTS):
		var r: Array = rows[i]
		controller.call(&"equip_slot", i + 1, String(r[0]), String(r[1]), String(r[2]) if r.size() > 2 else "")
	if not rows.is_empty():
		controller.call(&"select_slot", 1)
	return {"ok": true, "slots": mini(rows.size(), LOADOUT_SLOTS)}


# ------------------------------------------------------------------------------------------------ util

## A deep copy of a data row with whole floats turned back into ints (JSON loads every number as a float).
static func _ints(v: Variant) -> Variant:
	if v is float and is_finite(float(v)) and float(v) == floorf(float(v)) and absf(float(v)) < 9.0e15:
		return int(v)
	if v is Array:
		var a: Array = []
		for x: Variant in (v as Array):
			a.append(_ints(x))
		return a
	if v is Dictionary:
		var d := {}
		for k: Variant in (v as Dictionary):
			d[String(k)] = _ints((v as Dictionary)[k])
		return d
	return v

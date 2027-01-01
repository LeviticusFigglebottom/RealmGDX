class_name CombatSysData
extends RefCounted
## Reads data/combat/combat_systems.json (lane b-combat-sys): parry windows, poise, stamina, rhythm, combo chains,
## enemy telegraph timings and AI reactions. Every duration is in ticks (tick_hz, 60 per second: the frames
## data/combat/profiles.json counts in). Pure static access, cached; `validate()` lists every problem in the file.
##
## Per-weapon numbers (parry frames, stamina and poise of light and heavy, chain point, dodge i-frames) are not
## copied here: they come from CombatProfiles.resolve(archetype, "tp") so the two files can never disagree.

const FILE := "combat_systems"
const TICK_HZ := 60

static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		_doc = CombatData.combat(FILE)
	return _doc


## Drops the cache (tests that edit the data).
static func reload() -> void:
	_doc = {}


static func section(key: String) -> Dictionary:
	return doc().get(key, {}) as Dictionary


static func tick_hz() -> int:
	return int(doc().get("tick_hz", TICK_HZ))


static func num(sec: String, key: String, fallback: float) -> float:
	return float(section(sec).get(key, fallback))


static func ticks(sec: String, key: String, fallback: int) -> int:
	return int(section(sec).get(key, fallback))


## Seconds -> ticks, rounded up (a 0.45 s wind-up is 27 ticks, never 26).
static func sec_to_ticks(s: float) -> int:
	return int(ceil(snappedf(s * float(tick_hz()), 0.0001)))


# ------------------------------------------------------------------ per weapon (profiles.json, third person)

## The resolved profiles.json table the systems use for an archetype ("tp": NPCs and the third-person player).
static func weapon(archetype: String, profile := "tp") -> Dictionary:
	return CombatProfiles.resolve(archetype, profile)


## Parry window in ticks for an archetype and stance; 0 for a weapon that cannot parry (the bow).
static func parry_ticks(archetype: String, stance: StringName = &"guard", profile := "tp") -> int:
	var w := weapon(archetype, profile)
	var base := int(w.get("parry_f", ticks("parry", "fallback_f", 8))) if not w.is_empty() else ticks("parry", "fallback_f", 8)
	if base <= 0:
		return 0
	var scales: Dictionary = CombatProfiles.shared_value("stance_parry_scale", {}) as Dictionary
	var n := roundi(float(base) * float(scales.get(String(stance), 1.0)))
	return maxi(n, ticks("parry", "min_f", 3))


static func attack_cost(archetype: String, heavy: bool, profile := "tp") -> float:
	var st: Dictionary = weapon(archetype, profile).get("stamina", {}) as Dictionary
	var fb: Dictionary = section("stamina").get("fallback_attack", {}) as Dictionary
	var k := "heavy" if heavy else "light"
	if st.has(k):
		return float(st[k])
	if st.has("draw"):
		return float(st["draw"])
	return float(fb.get(k, 30.0 if heavy else 14.0))


static func attack_poise(archetype: String, heavy: bool, profile := "tp") -> float:
	var po: Dictionary = weapon(archetype, profile).get("poise", {}) as Dictionary
	return float(po.get("heavy" if heavy else "light", 32.0 if heavy else 14.0))


## {w, a, r} ticks of a light or heavy attack for an archetype.
static func attack_timing(archetype: String, heavy: bool, profile := "tp") -> Dictionary:
	var row: Dictionary = weapon(archetype, profile).get("heavy" if heavy else "light", {}) as Dictionary
	if row.is_empty():
		return {"w": 30 if heavy else 16, "a": 7 if heavy else 6, "r": 28 if heavy else 20}
	return {"w": int(row["w"]), "a": int(row["a"]), "r": int(row["r"])}


static func chain_from(archetype: String, profile := "tp") -> int:
	var w := weapon(archetype, profile)
	if w.has("chain_from_f"):
		return int(w["chain_from_f"])
	return ticks("rhythm", "fallback_chain_from_f", 10)


static func dodge_cost(profile := "tp") -> float:
	return float(CombatProfiles.shared(profile).get("dodge_stamina", num("stamina", "fallback_dodge", 18.0)))


static func dodge_cooldown(profile := "tp") -> int:
	return int(CombatProfiles.shared(profile).get("dodge_cooldown_f", ticks("stamina", "dodge_cooldown_f", 15)))


static func iframes(archetype: String, profile := "tp") -> int:
	var d: Dictionary = weapon(archetype, profile).get("dodge", {}) as Dictionary
	return int(d.get("iframes_f", ticks("stamina", "fallback_iframes_f", 18)))


static func block_cost(archetype: String, heavy_blow: bool, profile := "tp") -> float:
	var b: Dictionary = weapon(archetype, profile).get("block", {}) as Dictionary
	var c := float(b.get("stamina", num("stamina", "fallback_block", 16.0)))
	if heavy_blow:
		c *= num("stamina", "heavy_block_mult", 1.8)
	return c


# ------------------------------------------------------------------ poise

static func max_poise(kind: String) -> float:
	var m: Dictionary = section("poise").get("max", {}) as Dictionary
	return float(m.get(kind, m.get("default", 50.0)))


static func hyper_armour(kind: String) -> bool:
	return (section("poise").get("hyper_armour", []) as Array).has(kind)


# ------------------------------------------------------------------ combos

static func combo_archetypes() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in ((section("combos").get("archetypes", {}) as Dictionary).keys()):
		out.append(String(k))
	return out


static func combo(archetype: String) -> Array:
	return ((section("combos").get("archetypes", {}) as Dictionary).get(CombatProfiles.base_key(archetype), {}) as Dictionary).get("steps", []) as Array


# ------------------------------------------------------------------ telegraphs

static func telegraph_floor() -> int:
	return int(section("telegraphs").get("floor_f", 24))


static func has_enemy(kind: String) -> bool:
	return (section("telegraphs").get("enemies", {}) as Dictionary).has(kind)


static func enemy_kinds() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in ((section("telegraphs").get("enemies", {}) as Dictionary).keys()):
		out.append(String(k))
	return out


static func enemy_attacks(kind: String) -> Dictionary:
	return ((section("telegraphs").get("enemies", {}) as Dictionary).get(kind, {}) as Dictionary).get("attacks", {}) as Dictionary


static func _rule_of(kind: String, attack_id: String) -> Dictionary:
	for e: Dictionary in CombatData.file("ai/combat_enemies.json").get("enemies", []):
		if String(e.get("id", "")) == kind and e.get("attacks") is Array:
			for a: Dictionary in e.attacks:
				if String(a.get("id", "")) == attack_id:
					var breaks := bool(a.get("guard_break", false))
					return {"guard_break": breaks, "parryable": not breaks and not bool(a.get("projectile", false)), "blockable": not breaks}
	return {}


## The telegraph row of one enemy attack with every default filled in and the floor applied:
## {id, windup_f, active_f, recover_f, cue, cue_lead_f, parryable, blockable, guard_break, heavy, ranged, poise}.
## An unknown attack gets a floor-length generic row (so a live enemy never strikes untelegraphed).
static func telegraph(kind: String, attack_id: String) -> Dictionary:
	var raw: Dictionary = enemy_attacks(kind).get(attack_id, {}) as Dictionary
	var fl := telegraph_floor()
	# What may be done against a blow of the valley's fighters stands in their own table and nowhere else.
	if String(((section("telegraphs").get("enemies", {}) as Dictionary).get(kind, {}) as Dictionary).get("source", "")) != "" and not raw.is_empty():
		raw = raw.merged(_rule_of(kind, attack_id))
	return {
		"id": attack_id,
		"known": not raw.is_empty(),
		"windup_f": maxi(int(raw.get("windup_f", fl)), fl),
		"active_f": maxi(int(raw.get("active_f", 9)), 1),
		"recover_f": maxi(int(raw.get("recover_f", 30)), 0),
		"cue": String(raw.get("cue", "glint")),
		"cue_lead_f": maxi(int(raw.get("cue_lead_f", 10)), 0),
		"parryable": bool(raw.get("parryable", true)),
		"blockable": bool(raw.get("blockable", true)),
		"guard_break": bool(raw.get("guard_break", false)),
		"heavy": bool(raw.get("heavy", false)),
		"ranged": bool(raw.get("ranged", false)),
		"poise": float(raw.get("poise", 12.0)),
	}


# ------------------------------------------------------------------ AI reactions

static func reaction_rules() -> Array:
	return section("ai_reactions").get("rules", []) as Array


static func reaction_memory() -> int:
	return int(section("ai_reactions").get("memory_f", 300))


static func guard_break_attack(kind: String) -> String:
	return String(((section("ai_reactions").get("enemies", {}) as Dictionary).get(kind, {}) as Dictionary).get("guard_break_attack", ""))


# ------------------------------------------------------------------ validation

## Every problem in the file as a readable line; [] when it is sound. Checked: the sections exist, ticks are
## whole and non-negative, every combo step is complete with positive multipliers and unique ids, every combo
## archetype is a profiles.json archetype, every telegraph wind-up is at or above the floor and its cue fits
## inside the wind-up, reaction rules name a known trigger and action, and guard-break attacks exist.
static func validate() -> Array[String]:
	var errs: Array[String] = []
	var d := doc()
	if d.is_empty():
		errs.append("data/combat/combat_systems.json is missing or not an object")
		return errs
	for s: String in ["parry", "poise", "stamina", "rhythm", "combos", "telegraphs", "ai_reactions"]:
		if not d.has(s):
			errs.append("missing section %s" % s)
	if tick_hz() != 60:
		errs.append("tick_hz must be 60 (profiles.json counts 60 fps frames), got %d" % tick_hz())
	for sec: String in ["parry", "poise", "stamina", "rhythm"]:
		for k: Variant in section(sec).keys():
			var key := String(k)
			if key.ends_with("_f"):
				var v: Variant = section(sec)[k]
				if not (v is float or v is int) or float(v) < 0.0 or float(v) != floorf(float(v)):
					errs.append("%s.%s must be whole ticks >= 0, got %s" % [sec, key, str(v)])
	if ticks("parry", "perfect_f", 3) > ticks("parry", "min_f", 3):
		errs.append("parry.perfect_f (%d) must not exceed parry.min_f (%d)" % [ticks("parry", "perfect_f", 3), ticks("parry", "min_f", 3)])
	var gs := num("stamina", "gate_share", 0.5)
	if gs <= 0.0 or gs > 1.0:
		errs.append("stamina.gate_share must be in (0, 1], got %s" % gs)
	# Combos.
	for arch: String in combo_archetypes():
		if not CombatProfiles.has_archetype(arch):
			errs.append("combo %s is not a profiles.json archetype" % arch)
		var steps := combo(arch)
		if steps.is_empty():
			errs.append("combo %s has no steps" % arch)
		var seen := {}
		for i in steps.size():
			var st_v: Variant = steps[i]
			if not st_v is Dictionary:
				errs.append("combo %s step %d is not an object" % [arch, i])
				continue
			var st: Dictionary = st_v
			for k: String in ["id", "name", "dir", "kind", "dmg_mult", "stamina_mult", "poise_mult"]:
				if not st.has(k):
					errs.append("combo %s step %d lacks %s" % [arch, i, k])
			var sid := String(st.get("id", ""))
			if seen.has(sid):
				errs.append("combo %s repeats step id %s" % [arch, sid])
			seen[sid] = true
			for k: String in ["dmg_mult", "stamina_mult", "poise_mult"]:
				if float(st.get(k, 0.0)) <= 0.0:
					errs.append("combo %s step %s: %s must be > 0" % [arch, sid, k])
	# Telegraphs.
	var fl := telegraph_floor()
	if fl < 24:
		errs.append("telegraphs.floor_f %d is below the 0.40 s telegraph floor (24 ticks)" % fl)
	for kind: String in enemy_kinds():
		var atks := enemy_attacks(kind)
		if atks.is_empty():
			errs.append("telegraph %s has no attacks" % kind)
		for aid_v: Variant in atks.keys():
			var a: Dictionary = atks[aid_v]
			var tag := "%s.%s" % [kind, String(aid_v)]
			for k: String in ["windup_f", "active_f", "recover_f"]:
				if not a.has(k):
					errs.append("telegraph %s lacks %s" % [tag, k])
			if int(a.get("windup_f", 0)) < fl:
				errs.append("telegraph %s windup_f %d is below the floor %d" % [tag, int(a.get("windup_f", 0)), fl])
			if int(a.get("active_f", 0)) < 1:
				errs.append("telegraph %s active_f must be >= 1" % tag)
			if int(a.get("cue_lead_f", 0)) >= int(a.get("windup_f", 0)):
				errs.append("telegraph %s cue_lead_f must fit inside the wind-up" % tag)
			if bool(a.get("parryable", true)) and not bool(a.get("blockable", true)):
				errs.append("telegraph %s is parryable but not blockable" % tag)
	# Reactions.
	var whens := ["blocks", "dodges", "parries", "stamina_below"]
	var dos := ["guard_break", "back_off", "delay", "press"]
	var ids := {}
	for r_v: Variant in reaction_rules():
		var r: Dictionary = r_v
		var rid := String(r.get("id", ""))
		if rid == "" or ids.has(rid):
			errs.append("reaction rule id '%s' is empty or repeated" % rid)
		ids[rid] = true
		if not whens.has(String(r.get("when", ""))):
			errs.append("reaction %s: unknown when '%s'" % [rid, String(r.get("when", ""))])
		if not dos.has(String(r.get("do", ""))):
			errs.append("reaction %s: unknown do '%s'" % [rid, String(r.get("do", ""))])
		var ch := float(r.get("chance", -1.0))
		if ch < 0.0 or ch > 1.0:
			errs.append("reaction %s: chance must be 0..1" % rid)
		if String(r.get("do", "")) == "delay" and int(r.get("delay_f", 0)) <= 0:
			errs.append("reaction %s: delay needs delay_f > 0" % rid)
		if String(r.get("do", "")) == "back_off" and int(r.get("back_off_f", 0)) <= 0:
			errs.append("reaction %s: back_off needs back_off_f > 0" % rid)
	for kind_v: Variant in (section("ai_reactions").get("enemies", {}) as Dictionary).keys():
		var gb := guard_break_attack(String(kind_v))
		if gb != "" and not enemy_attacks(String(kind_v)).has(gb):
			errs.append("ai_reactions %s guard_break_attack %s is not one of its telegraphs" % [String(kind_v), gb])
	return errs

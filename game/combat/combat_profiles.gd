class_name CombatProfiles
extends RefCounted
## Reads data/combat/profiles.json: one tuning table per weapon family and per view ("tp" Souls-like third
## person, "fp" Skyrim-like first person), with a multiplier row per weapon archetype
## (docs/COMBAT_CONTROLS_AUDIT_SPEC.md section 4). `resolve()` returns the final numbers for one archetype in
## one view; it is the same arithmetic as tools/combat_profiles/profiles.py `resolve_one`, and
## game/combat/tests/test_combat_profiles.gd checks every archetype against docs/combat-profiles/resolved.json.
##
## ActionFSM takes a resolved table through `ActionFSM.set_tuning()`. Nothing here is per player: the table
## is data, and each actor's FSM holds its own copy.

const FPS := 60.0
const ARCHETYPE_DEFAULT := "arming_sword"

static var _doc: Dictionary = {}
static var _arch_by_key: Dictionary = {}
static var _cache: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		_doc = CombatData.combat("profiles")
		_arch_by_key.clear()
		_cache.clear()
		for a_v: Variant in (_doc.get("archetypes", []) as Array):
			var a: Dictionary = a_v
			_arch_by_key[String(a.get("key", ""))] = a
	return _doc


## Drops the cached file (tests that edit the data, theme reloads).
static func reload() -> void:
	_doc = {}
	_arch_by_key = {}
	_cache = {}


static func archetype_keys() -> Array[String]:
	doc()
	var out: Array[String] = []
	for k: Variant in _arch_by_key.keys():
		out.append(String(k))
	return out


## An archetype's key for one weapon of its kind: "bastard_longsword:wpn.blade.great". Every function here takes it wherever it
## takes an archetype; the archetype's own weapon keeps the plain key.
static func held_key(archetype: String, weapon_id: String) -> String:
	doc()
	if weapon_id == "" or not _arch_by_key.has(archetype) or String((_arch_by_key[archetype] as Dictionary).get("weapon_id", "")) == weapon_id:
		return archetype
	return archetype + ":" + weapon_id


static func base_key(key: String) -> String:
	return key.get_slice(":", 0)


## What sets a weapon apart from the one its archetype was tuned on, from both rows of data/combat/weapons.json: how much slower
## or heavier it is, how much worse it parries, how far it reaches. A maul is no lucerne hammer, a belt knife no rondel.
static func apart(archetype: String, weapon_id: String) -> Dictionary:
	doc()
	var arch: Dictionary = _arch_by_key.get(archetype, {})
	var a := _row(String(arch.get("weapon_id", "")))
	var b := _row(weapon_id)
	if a.is_empty() or b.is_empty():
		return {}
	var ratio := func(key: String, lo: float, hi: float) -> float:
		return clampf(float(b.get(key, 1.0)) / maxf(float(a.get(key, 1.0)), 0.05), lo, hi)
	if a.has("draw_time") and b.has("draw_time"):
		return {"frames": ratio.call("draw_time", 0.5, 1.6), "poise": 1.0, "parry": 1.0, "stamina": 1.0, "reach": 0.0}
	return {"frames": 1.0 / float(ratio.call("speed", 0.75, 1.25)), "poise": ratio.call("poise", 0.4, 1.8), "parry": ratio.call("parry", 0.4, 2.0),
		"stamina": ratio.call("stamina", 0.6, 1.5), "reach": clampf((float(b.get("reach_m", 1.0)) - float(a.get("reach_m", 1.0))) * 0.6, -0.4, 0.4)}


static func _row(id: String) -> Dictionary:
	for sec: String in ["melee", "ranged"]:
		for w: Dictionary in CombatData.combat("weapons").get(sec, []):
			if w.get("id", "") == id:
				return w
	return {}


static func has_archetype(key: String) -> bool:
	key = base_key(key)
	doc()
	return _arch_by_key.has(key)


static func family_of(key: String) -> String:
	key = base_key(key)
	doc()
	return String((_arch_by_key.get(key, {}) as Dictionary).get("family", ""))


static func view_profile(view: StringName) -> String:
	return "fp" if view == &"fp" else "tp"


static func shared(profile: String) -> Dictionary:
	return (doc().get("shared", {}) as Dictionary).get(profile, {}) as Dictionary


static func shared_value(key: String, fallback: Variant = null) -> Variant:
	return (doc().get("shared", {}) as Dictionary).get(key, fallback)


static func view_rules(profile: String) -> Dictionary:
	return (doc().get("profiles", {}) as Dictionary).get(profile, {}) as Dictionary


## What the raised guard of a body with table `table` is worth beside third person's with the same weapon: {arc_cos: how
## far round it covers, stamina: share of the wind a blow costs, chip: share of what goes through}. What a blow costs and
## lets through at all is CombatRules.block_cost's; the view only leans on it (families.<f>.<view>.block, block_arc_cos).
static func guard_of(table: Dictionary) -> Dictionary:
	var view := String(table.get("profile", "tp"))
	var own: Dictionary = table.get("block", {})
	var out := {"arc_cos": float(own.get("arc_cos", view_rules(view).get("block_arc_cos", 0.5))), "stamina": 1.0, "chip": 1.0}
	if view != "tp" and own.has("stamina") and own.has("chip"):
		var tp: Dictionary = resolve(String(table.get("key", "")), "tp").get("block", {})
		out.stamina = float(own.stamina) / maxf(float(tp.get("stamina", own.stamina)), 0.01)
		out.chip = float(own.chip) / maxf(float(tp.get("chip", own.chip)), 0.001)
	return out


## The enemy telegraph floor in seconds. data/combat/feedback.json is the source (`telegraph_min_ms`).
static func telegraph_min_sec() -> float:
	var fb := CombatData.combat("feedback")
	var ms_v: Variant = fb.get("telegraph_min_ms", shared_value("telegraph_min_ms", 400))
	return maxf(0.0, float(ms_v) / 1000.0)


static func _ms(frames: int) -> int:
	return roundi(float(frames) * 1000.0 / FPS)


static func _scale_cancel(cancel: Dictionary, fm: float) -> Dictionary:
	var out := {}
	for k: Variant in cancel.keys():
		var v: Variant = cancel[k]
		if String(k) == "windup" and v is Array:
			out[k] = [roundi(float((v as Array)[0]) * fm), roundi(float((v as Array)[1]) * fm)]
		elif String(k) == "recovery_from" and (v is int or v is float) and float(v) > 0.0:
			out[k] = roundi(float(v) * fm)
		else:
			out[k] = v
	return out


## Final numbers for one archetype in one profile ("tp" | "fp"). Empty if the archetype is unknown.
static func resolve(archetype: String, profile: String) -> Dictionary:
	doc()
	var ck := archetype + "|" + profile
	if _cache.has(ck):
		return _cache[ck]
	var own := apart(base_key(archetype), archetype.get_slice(":", 1)) if archetype.contains(":") else {}
	if not own.is_empty():
		own["weapon_id"] = archetype.get_slice(":", 1)
	archetype = base_key(archetype)
	if not _arch_by_key.has(archetype):
		return {}
	var arch: Dictionary = _arch_by_key[archetype]
	var fam: Dictionary = (_doc.get("families", {}) as Dictionary).get(String(arch["family"]), {})
	if not fam.has(profile):
		return {}
	var p: Dictionary = fam[profile]
	var fm := float(arch.get("frame_mult", 1.0)) * float(own.get("frames", 1.0))
	var pm := float(arch.get("poise_mult", 1.0)) * float(own.get("poise", 1.0))
	var parm := float(arch.get("parry_mult", 1.0)) * float(own.get("parry", 1.0))
	var out := {
		"key": String(arch["key"]),
		"weapon_id": String(arch.get("weapon_id", "")),
		"family": String(arch["family"]),
		"profile": profile,
		"reach_m": arch.get("reach_m", null),
		"thrust_reach_m": arch.get("thrust_reach_m", null),
	}
	if fam.has("arc_deg"):
		out["arc_deg"] = fam["arc_deg"]
	if bool(fam.get("ranged", false)) and p.has("draw_full_f"):
		out["draw_full_f"] = roundi(float(p["draw_full_f"]) * fm)
		out["release_a_f"] = int(p["release_a_f"])
		out["recovery_f"] = roundi(float(p["recovery_f"]) * fm)
		out["hold_before_sway_f"] = int(p["hold_before_sway_f"])
		out["stamina"] = (p["stamina"] as Dictionary).duplicate()
		out["poise_full_draw"] = roundi(float(p["poise_full_draw"]) * pm)
	else:
		for atk: String in ["light", "heavy"]:
			var w: Dictionary = p[atk]
			var row := {
				"w": roundi(float(w["w"]) * fm),
				"a": roundi(float(w["a"]) * fm),
				"r": roundi(float(w["r"]) * fm),
			}
			row["total"] = int(row["w"]) + int(row["a"]) + int(row["r"])
			row["total_ms"] = _ms(int(row["total"]))
			out[atk] = row
		out["stamina"] = (p["stamina"] as Dictionary).duplicate()
		var poise := {}
		for pk: Variant in (p["poise"] as Dictionary).keys():
			poise[pk] = roundi(float((p["poise"] as Dictionary)[pk]) * pm)
		out["poise"] = poise
		out["chain_from_f"] = roundi(float(p["chain_from_f"]) * fm)
		out["cancel"] = _scale_cancel(p["cancel"] as Dictionary, fm)
		var ha: Dictionary = (p.get("hyper_armour", {}) as Dictionary).duplicate()
		if ha.has("heavy_windup_from_f"):
			ha["heavy_windup_from_f"] = roundi(float(ha["heavy_windup_from_f"]) * fm)
		out["hyper_armour"] = ha
		out["move_mult"] = p["move_mult"]
		out["lunge_m"] = p["lunge_m"]
	out["parry_f"] = roundi(float(p.get("parry_f", 0)) * parm)
	out["parry_ms"] = _ms(int(out["parry_f"]))
	out["hitstop_ms"] = (p["hitstop_ms"] as Dictionary).duplicate()
	out["block"] = (p["block"] as Dictionary).duplicate()
	var dodge: Dictionary = (p["dodge"] as Dictionary).duplicate()
	dodge["iframes_ms"] = _ms(int(dodge["iframes_f"]))
	out["dodge"] = dodge
	if not own.is_empty():
		var measured: Array = (_doc.get("own_reach", {}) as Dictionary).get(String(own["weapon_id"]), [])
		for k: String in ["reach_m", "thrust_reach_m"]:
			if out[k] != null:
				out[k] = float(measured[0 if k == "reach_m" else 1]) if measured.size() == 2 else snappedf(maxf(0.6, float(out[k]) + float(own["reach"])), 0.01)
		var st: Dictionary = out["stamina"]
		for k: Variant in st.keys():
			if st[k] is float or st[k] is int:
				st[k] = roundi(float(st[k]) * float(own["stamina"]))
		var hs: Dictionary = out["hitstop_ms"]
		for k: Variant in hs.keys():
			hs[k] = roundi(float(hs[k]) * clampf(sqrt(float(own["poise"])), 0.75, 1.25))
	_cache[ck] = out
	return out


## Extra per-family rows the FSM and the valley read but the resolver's golden file does not carry
## (bolt speed, backstab, point-blank, sweep targets).
static func family_extras(archetype: String, profile: String) -> Dictionary:
	archetype = base_key(archetype)
	doc()
	if not _arch_by_key.has(archetype):
		return {}
	var fam: Dictionary = (_doc.get("families", {}) as Dictionary).get(String((_arch_by_key[archetype] as Dictionary)["family"]), {})
	return fam.get(profile, {}) as Dictionary


## Parry window in seconds for an archetype in a view and stance (Guard 1.0, Flow 0.67, Press 0.44).
static func parry_window_sec(archetype: String, profile: String, stance: StringName = &"guard") -> float:
	var r := resolve(archetype, profile)
	if r.is_empty():
		return 0.0
	var scales: Dictionary = shared_value("stance_parry_scale", {}) as Dictionary
	return float(r.get("parry_ms", 0)) / 1000.0 * float(scales.get(String(stance), 1.0))


## Dodge i-frames in seconds.
static func iframes_sec(archetype: String, profile: String) -> float:
	var r := resolve(archetype, profile)
	return float((r.get("dodge", {}) as Dictionary).get("iframes_ms", 280)) / 1000.0


## Points the FSM at the table for `archetype` in `view`. Cheap when nothing changed. NPC actors always get
## the third-person table (spec 4.1) and the telegraph floor.
static func bind(fsm: ActionFSM, archetype: String, view: StringName, npc := false) -> void:
	if fsm == null:
		return
	var prof := "tp" if npc else view_profile(view)
	var key := archetype + "|" + prof
	if fsm.tuning_key == key and fsm.is_npc == npc:
		return
	var r := resolve(archetype, prof)
	if r.is_empty():
		return
	fsm.is_npc = npc
	fsm.set_tuning(r, key, shared(prof), telegraph_min_sec() if npc else 0.0)

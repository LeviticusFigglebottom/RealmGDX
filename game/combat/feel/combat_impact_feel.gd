class_name CombatImpactFeel
extends RefCounted
## P3 combat-feel: what one blow feels like, as numbers (data/combat/impact_feel.json). Pure and static: no nodes,
## no RNG, no player state. `resolve(ev)` turns a combat event into hit-stop, camera kick/shake/FOV punch, the
## enemy's knockback, the impact VFX class, the audio layers and the target-bar word. The live game applies the
## answer in CombatFeelHooks; tests and the fight-log tool read it directly.
##
## Event kinds (ev.kind):
##   hit_dealt            the hero's blow landed on an enemy (ev.weight = the hero's weapon class)
##   blocked_by_enemy     the hero's blow landed on an enemy's guard
##   guard_break_dealt    the hero's blow broke an enemy's guard
##   hit_taken            an enemy's blow landed on the hero (ev.weight = the enemy's class)
##   player_blocked       the hero blocked it
##   player_guard_broken  the hero's guard broke
##   parry                the hero's perfect block
## Modifiers: heavy, riposte, kill, crit, staggered (bool); material (String); damage_frac (0..1 of max hp);
## reduced_motion (bool); hit_stop_scale (float, config combat.hit_stop).

static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		_doc = CombatData.combat("impact_feel")
	return _doc


## The weight class one step up (a heavy attack hits a class harder), capped at the top.
static func step_up(weight: String, steps := 1) -> String:
	var order: Array = doc().get("weight_order", ["light", "medium", "heavy", "colossal"])
	var i := order.find(weight)
	if i < 0:
		i = 1
	return String(order[clampi(i + steps, 0, order.size() - 1)])


## `weapon_id`: a weapon of the kind that is much heavier or lighter than the one it is named for (weapon_weight).
static func archetype_weight(archetype: String, weapon_id := "") -> String:
	var own: Dictionary = doc().get("weapon_weight", {})
	if own.has(weapon_id):
		return String(own[weapon_id])
	return String((doc().get("archetype_weight", {}) as Dictionary).get(archetype, "medium"))


## An enemy's weight class from its encounter id ("bandit_cleaver") or species/kind ("skeleton", "wolf").
static func enemy_weight(id_or_kind: String) -> String:
	var t: Dictionary = doc().get("enemy_weight", {})
	if t.has(id_or_kind):
		return String(t[id_or_kind])
	for k: String in t.keys():
		if k != "default" and id_or_kind.begins_with(k):
			return String(t[k])
	return String(t.get("default", "medium"))


static func material_class(material: String) -> String:
	var m: Dictionary = (doc().get("vfx", {}) as Dictionary).get("material_class", {})
	return String(m.get(material.to_lower(), "flash"))


static func _by_weight(v: Variant, weight: String, fallback: float) -> float:
	if v is Dictionary:
		return float((v as Dictionary).get(weight, fallback))
	if v == null:
		return fallback
	return float(v)


## Hit-stop in seconds for an event.
static func hitstop_s(ev: Dictionary) -> float:
	var hs: Dictionary = doc().get("hitstop_ms", {})
	var kind := String(ev.get("kind", "hit_dealt"))
	var weight := String(ev.get("weight", "medium"))
	var ms := 0.0
	match kind:
		"hit_dealt":
			ms = _by_weight(hs.get("dealt"), weight, 70.0)
			if bool(ev.get("heavy", false)):
				ms *= float(hs.get("heavy_attack_mult", 1.3))
			if bool(ev.get("riposte", false)):
				ms += float(hs.get("riposte_add", 70))
			if bool(ev.get("kill", false)):
				ms += float(hs.get("kill_add", 45))
			if bool(ev.get("crit", false)):
				ms += float(hs.get("crit_add", 15))
			if bool(ev.get("staggered", false)) and not bool(ev.get("riposte", false)):
				ms += float(hs.get("stagger_add", 25))
		"blocked_by_enemy":
			ms = float(hs.get("blocked_by_enemy", 40))
		"guard_break_dealt":
			ms = float(hs.get("guard_break_dealt", 135))
		"hit_taken":
			ms = _by_weight(hs.get("taken"), weight, 70.0)
			if bool(ev.get("heavy", false)):
				ms *= float(hs.get("heavy_attack_mult", 1.3))
		"player_blocked":
			ms = float(hs.get("player_blocked", 45))
		"player_guard_broken":
			ms = float(hs.get("player_guard_broken", 140))
		"parry":
			ms = float(hs.get("parry", 150))
	ms = minf(ms, float(hs.get("max", 200)))
	if bool(ev.get("reduced_motion", false)):
		ms = minf(ms, float(hs.get("reduced_motion_max", 90)))
	return maxf(0.0, ms * float(ev.get("hit_stop_scale", 1.0))) / 1000.0


## {kick_deg, shake, fov_punch} for an event; all zero under reduced motion. Positive kick pitches the lens up
## (the hero's blow lands and the view rides it), negative rocks it back (a blow taken).
static func camera(ev: Dictionary) -> Dictionary:
	var out := {"kick_deg": 0.0, "shake": 0.0, "fov_punch": 0.0}
	if bool(ev.get("reduced_motion", false)):
		return out
	var cam: Dictionary = doc().get("camera", {})
	var evs: Dictionary = cam.get("events", {})
	var kind := String(ev.get("kind", "hit_dealt"))
	var weight := String(ev.get("weight", "medium"))
	var row: Dictionary = {}
	if kind == "hit_dealt":
		if bool(ev.get("riposte", false)):
			row = evs.get("riposte_dealt", {})
		elif bool(ev.get("kill", false)):
			row = evs.get("kill_dealt", {})
		else:
			row = evs.get("hit_dealt", {})
	else:
		row = evs.get(kind, {})
	out.kick_deg = _by_weight(row.get("kick_deg"), weight, 0.0)
	out.shake = _by_weight(row.get("shake"), weight, 0.0)
	out.fov_punch = _by_weight(row.get("fov_punch"), weight, 0.0)
	if kind == "hit_dealt" and bool(ev.get("heavy", false)) and not bool(ev.get("riposte", false)):
		var m := float(evs.get("heavy_dealt_mult", 1.35))
		out.kick_deg *= m
		out.shake = minf(1.0, float(out.shake) * m)
	if kind == "hit_dealt" and bool(ev.get("kill", false)) and not bool(ev.get("riposte", false)):
		# A kill also carries the blow's own weight.
		var base: Dictionary = evs.get("hit_dealt", {})
		out.kick_deg = maxf(float(out.kick_deg), _by_weight(base.get("kick_deg"), weight, 0.0))
	return out


## Metres the enemy is shoved by the hero's blow (0 for events that are not the hero's blow).
static func knock_m(ev: Dictionary) -> float:
	var kb: Dictionary = doc().get("knockback_m", {})
	var kind := String(ev.get("kind", "hit_dealt"))
	if not (kind in ["hit_dealt", "blocked_by_enemy", "guard_break_dealt"]):
		return 0.0
	var weight := String(ev.get("weight", "medium"))
	if bool(ev.get("riposte", false)):
		return float(kb.get("riposte", 0.9))
	var m := _by_weight(kb.get("dealt"), weight, 0.2)
	if bool(ev.get("heavy", false)):
		m *= float(kb.get("heavy_attack_mult", 1.4))
	if kind == "blocked_by_enemy":
		m *= float(kb.get("blocked_mult", 0.5))
	if bool(ev.get("staggered", false)) or kind == "guard_break_dealt":
		m += float(kb.get("stagger_extra", 0.2))
	return m


## The VFX for an event: {class, scale, streak, ring}. ring: "" | "riposte" | "stagger".
static func vfx(ev: Dictionary) -> Dictionary:
	var v: Dictionary = doc().get("vfx", {})
	var weight := String(ev.get("weight", "medium"))
	var cls := material_class(String(ev.get("material", "flesh")))
	var ring := ""
	if bool(ev.get("riposte", false)):
		ring = "riposte"
	elif bool(ev.get("staggered", false)) or String(ev.get("kind", "")) == "guard_break_dealt":
		ring = "stagger"
	var sc := float((v.get("weight_scale", {}) as Dictionary).get(weight, 1.0))
	if bool(ev.get("heavy", false)):
		sc *= 1.15
	# The second, larger burst (round two: weight at third-person range): riposte > heavy > kill.
	var hb: Dictionary = v.get("heavy_burst", {})
	var burst := 1.0
	if String(ev.get("kind", "")) == "hit_dealt":
		if bool(ev.get("riposte", false)):
			burst = float(hb.get("riposte", 1.0))
		elif bool(ev.get("heavy", false)):
			burst = float(hb.get("heavy", 1.0))
		elif bool(ev.get("kill", false)):
			burst = float(hb.get("kill", 1.0))
	return {"class": cls, "scale": sc, "streak": String(ev.get("kind", "")) == "hit_dealt", "ring": ring, "burst": burst}


static func _layers(v: Variant) -> Array:
	var out: Array = []
	if v is Array:
		for l: Variant in v:
			if l is Dictionary:
				out.append((l as Dictionary).duplicate())
	return out


## The whoosh layers for a swing of this weight.
static func whoosh(weight: String, heavy: bool) -> Array:
	var a: Dictionary = (doc().get("audio", {}) as Dictionary).get("whoosh", {})
	var out := _layers(a.get(weight, a.get("medium", [])))
	if heavy:
		for l: Dictionary in out:
			l["pitch"] = float(l.get("pitch", 1.0)) * float(a.get("heavy_attack_pitch_mult", 0.9))
			l["vol_db"] = float(l.get("vol_db", 0.0)) + float(a.get("heavy_attack_vol_add_db", 1.5))
	return out


## What leaves an archer's hand is a string let go, not a blade.
static func loosing() -> Array:
	return _layers((doc().get("audio", {}) as Dictionary).get("loosing", []))


## The impact layers: the material's cue, the weight layer, then a riposte / kill / parry layer.
static func audio(ev: Dictionary) -> Array:
	var a: Dictionary = doc().get("audio", {})
	var kind := String(ev.get("kind", "hit_dealt"))
	var weight := String(ev.get("weight", "medium"))
	var out: Array = []
	if kind == "parry":
		return _layers(a.get("parry_layer", []))
	var cls := material_class(String(ev.get("material", "flesh")))
	if kind in ["player_blocked", "player_guard_broken", "blocked_by_enemy"]:
		var shield := String(ev.get("material", "metal"))
		out.append({"cue": "impact_wood" if material_class(shield) == "chips" else "clang_metal",
			"pitch": 0.8 if kind == "player_guard_broken" else 1.0, "vol_db": 2.0 if kind == "player_guard_broken" else 0.0})
	else:
		out.append({"cue": String((a.get("impact_material", {}) as Dictionary).get(cls, "hit_flesh")), "pitch": 1.0, "vol_db": 0.0})
	if kind in ["hit_dealt", "hit_taken", "guard_break_dealt", "player_guard_broken"]:
		var w := step_up(weight) if bool(ev.get("heavy", false)) else weight
		out.append_array(_layers((a.get("weight_layer", {}) as Dictionary).get(w, [])))
	if kind in ["hit_dealt", "hit_taken"] and (bool(ev.get("heavy", false)) or bool(ev.get("riposte", false))):
		out.append_array(_layers(a.get("heavy_layer", [])))
	if bool(ev.get("riposte", false)):
		out.append_array(_layers(a.get("riposte_layer", [])))
	if bool(ev.get("kill", false)):
		out.append_array(_layers(a.get("bone_kill_layer" if cls == "shards" else "kill_layer", [])))
	# A man who reels under a blow is heard (audio.stagger_voice); beasts have their own calls (CreatureVoices).
	if bool(ev.get("staggered", false)) and not bool(ev.get("kill", false)) and kind in ["hit_dealt", "guard_break_dealt"] and is_man(String(ev.get("foe", ""))):
		out.append({"cue": String((a.get("stagger_voice", {}) as Dictionary).get("humanoid", "actor_humanoid_hurt")), "pitch": 1.0, "vol_db": -4.0})
	# An animal's own cry under the blow (audio.creature_voice: kind -> {hurt, kill}); a kill takes the groan's place.
	var voices: Dictionary = a.get("creature_voice", {})
	for k: String in voices:
		if k == "doc" or not String(ev.get("foe", "")).contains(k) or not (kind in ["hit_dealt", "guard_break_dealt"]):
			continue
		var dead := bool(ev.get("kill", false))
		if dead:
			out = out.filter(func(l: Dictionary) -> bool: return String(l.get("cue", "")) != "groan")
		out.append({"cue": String((voices[k] as Dictionary).get("kill" if dead else "hurt", "")), "pitch": 1.0, "vol_db": -2.0})
	return out


static func is_man(foe: String) -> bool:
	for k: Variant in ((doc().get("audio", {}) as Dictionary).get("stagger_voice", {}) as Dictionary).get("men", []):
		if foe.contains(String(k)):
			return true
	return false


## The target bar's word for a blow on an enemy (no number).
static func word(ev: Dictionary) -> String:
	var w: Dictionary = doc().get("words", {})
	var kind := String(ev.get("kind", "hit_dealt"))
	if kind == "parry":
		return String(w.get("parry", "Parried"))
	if kind == "blocked_by_enemy":
		return String(w.get("blocked", "Blocked"))
	if kind == "guard_break_dealt":
		return String(w.get("guard_break", "Guard broken!"))
	if bool(ev.get("kill", false)):
		return String(w.get("kill", "Down"))
	if bool(ev.get("riposte", false)):
		return String(w.get("riposte", "Riposte!"))
	if bool(ev.get("staggered", false)):
		return String(w.get("staggered", "Staggered"))
	var frac := float(ev.get("damage_frac", 0.0))
	var best := "Hit"
	for t_v: Variant in w.get("tiers", []):
		var t: Array = t_v
		if frac >= float(t[0]):
			best = String(t[1])
	return best


## Everything at once.
static func resolve(ev: Dictionary) -> Dictionary:
	var c := camera(ev)
	return {
		"kind": String(ev.get("kind", "")),
		"weight": String(ev.get("weight", "medium")),
		"hitstop_s": hitstop_s(ev),
		"kick_deg": float(c.kick_deg),
		"shake": float(c.shake),
		"fov_punch": float(c.fov_punch),
		"knock_m": knock_m(ev),
		"vfx": vfx(ev),
		"audio": audio(ev),
		"word": word(ev),
	}


static func riposte_rule() -> Dictionary:
	return doc().get("riposte", {})


static func stagger_rule() -> Dictionary:
	return doc().get("stagger", {})

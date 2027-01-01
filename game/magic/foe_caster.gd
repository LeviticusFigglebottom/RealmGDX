class_name FoeCaster
extends RefCounted
## Cloud SK magic (docs/cloud/sk/MAGIC.md "Foes by the same rules"): one foe that casts. It keeps his Will (paid as a
## wind-up begins, whether or not the spell ever leaves his hand), the one or two spells he has (different in school and
## in shape), which of them suits the distance, and what breaks one. Numbers: data/magic/walked.json `foes`.
##
## The valley's fighters (ValleyCombatEncounters, record key "caster") are driven by `drive`, shown by `tick`, loosed by
## `loose`; their bolts fly in the encounters' own _enemy_arrows by `step_bolt`. A boss casts by BossCaster with the same
## Will, spells and landing. Every spell lands once, by `strike`: a ward is asked first (SpellField, when that part is
## there), then the body answers it (RigActor.receive_hit: dodge, parry, guard, armour), then the school leaves its touch.
##
## Spec G121: not every man who can will. A road caster has a temper (eight traits, his own) and the realm a law for each
## school; the two weigh which man of the band bears the staff, which spells he has, and for each whether he casts it
## first, holds it back until he is hurt (he warns), or refuses it (he says so and comes with the staff). `of_band`.
##
## One object a foe; no singletons; draws by RealmRng (MAG_NpcCaster) keyed by the foe.

const FIELD_PATH := "res://magic/spell_field.gd"
const ELEMENTS := {"heat": "fire", "cold": "frost", "water": "water", "charge": "charge", "sanctity": "sanctity"}
const CHEST_M := 1.1
const HAND_UP_M := 1.35
const HAND_OUT_M := 0.55
const STICK_M := 2.6                  # one who will not cast keeps this far between the blows of his staff
const TOUCH_MAX := 4
const BURN_META := &"spell_burn"      # on whoever burns: {s, hp_per_s}, for the save (SpellField.pack_slot)
const BEAT_S := 0.28                  # the wind-up's sound comes again this often, higher and louder each time

var archetype := ""
var row: Dictionary = {}              # foes.casters[archetype]
var spells: Array[Dictionary] = []    # one or two of foes.spells, each with its id
var will := 0.0
var will_max := 0.0
var dry := false                      # could pay for nothing: he waits until wake_frac of his Will is back
var casting: Dictionary = {}          # the spell his hand holds now
var glow := 0.0                       # 0..1, the light at the hand
var temper: Dictionary = {}           # his traits; {} for one who casts whatever anybody thinks of it (the lich, the tests' own)
var stances: Dictionary = {}          # spell id -> {do: "first" | "holds" | "refuses", why: "" | "nature" | "law", w}; none: first
var roused := false                   # he was hurt: what he held back is his to throw
var warned := false                   # he has said his line, or has none
var said: Array[String] = []          # what he has said aloud, in order
var stats := {"begun": 0, "loosed": 0, "broken": 0, "beats": 0, "waited": 0, "ran_dry": 0}
var _beat_t := 0.0
var _say_t := 0.0
var _touches: Array[Dictionary] = []  # burns he left: {actor, s, hp_per_s}
var _fx: SpellFormVfx = null

static var _words: Dictionary = {}
static var planted_blind := false     # tests: the draw asks neither his nature nor the law (what it was before G121)


# ------------------------------------------------------------------ the rules

static func rules() -> Dictionary:
	return SpellCraft.rules().get("foes", {})


static func word(section: String, id := "", fill: Dictionary = {}) -> String:
	if _words.is_empty():
		var d: Variant = DataPacks.theme_json("magic/walked.json")
		_words = (d as Dictionary).get("foes", {}) if d is Dictionary else {}
	var v: Variant = _words.get(section, "")
	if v is Dictionary:
		v = (v as Dictionary).get(id, "")
	return String(v).format(fill)


static func spell(id: String) -> Dictionary:
	var out: Dictionary = ((rules().get("spells", {}) as Dictionary).get(id, {}) as Dictionary).duplicate()
	if not out.is_empty():
		out["id"] = id
	return out


## A spell's wind-up is never shorter than the rule's floor, nor than the floor under every telegraph.
static func windup_s(sp: Dictionary) -> float:
	return maxf(float(sp.get("windup_s", 0.0)), maxf(float(rules().get("wind_floor_s", 1.0)), CombatProfiles.telegraph_min_sec()))


## May anybody but the player cast in this journey, by its knobs? Outlaws keep no law, so "law_abiding" has none of them.
static func allowed(knobs: Dictionary) -> bool:
	return bool(knobs.get("systems.magic", true)) and String(knobs.get("magic.prevalence", "common")) != "none" \
		and String(knobs.get("magic.npc_casters", "personality")) in ["personality", "anyone"]


## A caster of `p_archetype` for foe `who`, or null when the journey's knobs leave him no spell.
## `by`: school -> stance_of (of_band): what he dares weighs which pair is his. Without it he dares them all.
static func make(p_archetype: String, who: int, seed_v: int, knobs: Dictionary = {}, by: Dictionary = {}) -> FoeCaster:
	var r: Dictionary = (rules().get("casters", {}) as Dictionary).get(p_archetype, {})
	if r.is_empty() or not allowed(knobs):
		return null
	var pairs: Array = r.get("pairs", [])
	if pairs.is_empty():
		return null
	var c := FoeCaster.new()
	c.archetype = p_archetype
	c.row = r
	var k := 0
	if by.is_empty():
		k = RealmRng.draw_int_range(seed_v, who, RealmRng.STREAM_MAG_NPC_CASTER, 1, 0, 0, pairs.size() - 1)
	else:
		var likes: Dictionary = (rules().get("temper", {}) as Dictionary).get("pair", {})
		var weights: Array = pairs.map(func(p: Array) -> float:
			var w := 0.0
			for id: Variant in p:
				w += float(likes.get(String((by.get(String(spell(String(id)).get("school", "")), {}) as Dictionary).get("do", "first")), 1.0))
			return w)
		k = RealmRng.pick_weighted(weights, seed_v, who, RealmRng.STREAM_MAG_NPC_CASTER, 1)
	var pair: Array = pairs[k]
	for id: Variant in pair.slice(0, 2):
		var sp := spell(String(id))
		if sp.is_empty() or (knobs.has("magic.schools") and not (knobs["magic.schools"] as Array).has(String(sp.school))):
			continue
		c.spells.append(sp)
		if by.has(String(sp.school)):
			c.stances[String(id)] = by[String(sp.school)]
	if c.spells.is_empty():
		return null
	c.will_max = float(r.get("will", 30.0))
	c.will = c.will_max
	return c


## Which fighter of a road encounter casts: {at, brain, name}, or {} (the usual). `fights`: how many fights this player
## has had on the road before; `key`: the encounter's own number.
static func on_road(fighters: Dictionary, count: int, fights: int, seed_v: int, key: int, knobs: Dictionary) -> Dictionary:
	var c: Dictionary = fighters.get("caster", {})
	var rd: Dictionary = rules().get("road", {})
	if c.is_empty() or count <= int(c.get("at", 0)) or not allowed(knobs) or fights < int(rd.get("fights_first", 1)):
		return {}
	var k := float((rd.get("prevalence", {}) as Dictionary).get(String(knobs.get("magic.prevalence", "common")), 1.0))
	if not RealmRng.draw_chance(seed_v, key, RealmRng.STREAM_MAG_NPC_CASTER, 2, 0, clampf(float(c.get("chance", 0.0)) * k, 0.0, 1.0)):
		return {}
	return c


# ------------------------------------------------------------------ who he is, and what the law makes of it (spec G121)

## The man's own traits, -100 to 100: his seed's, bent by the trade.
static func temper_of(p_archetype: String, who: int, seed_v: int) -> Dictionary:
	var t: Dictionary = ((rules().get("casters", {}) as Dictionary).get(p_archetype, {}) as Dictionary).get("temper", {})
	var out := {}
	if t.is_empty():
		return out
	var spread := int(t.get("spread", 0))
	var traits := ["bold", "kind", "honest", "greedy", "pious", "ambitious", "loyal", "hot"]
	for i in traits.size():
		var v := int((t.get("bias", {}) as Dictionary).get(traits[i], 0))
		for n in 2:
			v += RealmRng.draw_int_range(seed_v, who, RealmRng.STREAM_MAG_NPC_CASTER, 10 + i, n, -spread, spread)
		out[traits[i]] = clampi(v, -100, 100)
	return out


## What a man of this temper does with a spell of `school` where the law of it is `regime`: {do, why, w}. The weighing is
## M9CasterLawMorph's; "why" names what stays his hand: his own nature, or the law (without it he would).
static func stance_of(judge: M9CasterLawMorph, p_temper: Dictionary, school: String, regime: String) -> Dictionary:
	if p_temper.is_empty() or planted_blind or judge.npc_casters_knob == "anyone":
		return {"do": "first", "why": "", "w": 1.0}
	var t: Dictionary = rules().get("temper", {})
	var sp := {"substance": school, "legality_class": String(t.get("class", "harmful"))}
	var ask := func(threat: String) -> Dictionary:
		return judge.evaluate_cast({"traits": p_temper}, sp, {"magic_law": regime, "witness_count": int(t.get("witnesses", 1)), "threat_level": threat})
	var calm: Dictionary = ask.call("none")
	if not bool(calm.get("ok", false)):
		return {"do": "refuses", "why": "nature", "w": -1.0}
	var hurt: Dictionary = ask.call("attacked")
	var w := float(calm["willingness"])
	if bool(calm["is_illegal"]) and bool(judge.normalize_caster({"traits": p_temper})["law_abiding"]):
		return {"do": "refuses", "why": "law", "w": w}
	if w > 0.0:
		return {"do": "first", "why": "", "w": w}
	var held := float(hurt["willingness"]) > 0.0
	var law := float((calm["breakdown"] as Dictionary)["law"])
	var by_law := regime != "free" and (w if held else float(hurt["willingness"])) - law > 0.0
	return {"do": "holds" if held else "refuses", "why": "law" if by_law else "nature", "w": w}


## The band's caster, once `on_road` has said it has one: {at, caster}, or {} when the knobs leave him no spell. `whos`:
## each man's own seed, in the order they stand; the first speaks for them and never bears the staff. `law`: school ->
## regime here. `seat`: a load knows already which of them it was.
static func of_band(c: Dictionary, whos: Array, key: int, seed_v: int, knobs: Dictionary, law: Dictionary, seat := -1) -> Dictionary:
	var brain := String(c.get("brain", ""))
	var first := int(c.get("at", 0))
	if whos.size() <= first:
		return {}
	var judge := M9CasterLawMorph.new()
	judge.apply_knobs({"magic.npc_casters": String(knobs.get("magic.npc_casters", "personality"))})
	var r: Dictionary = rules().get("temper", {})
	var pairs: Array = ((rules().get("casters", {}) as Dictionary).get(brain, {}) as Dictionary).get("pairs", [])
	var men: Array[Dictionary] = []
	var weights: Array = []
	for i in range(first, whos.size()):
		var t := temper_of(brain, int(whos[i]), seed_v)
		var by := {}
		var best := -INF
		for pair: Array in pairs:
			for id: Variant in pair:
				var school := String(spell(String(id)).get("school", ""))
				if not by.has(school):
					by[school] = stance_of(judge, t, school, String(law.get(school, "licensed")))
					best = maxf(best, float(by[school].w))
		men.append({"temper": t, "by": by})
		weights.append(maxf(float(r.get("seat_min", 0.25)), float(r.get("seat_base", 0.8)) + best))
	var k := seat - first if seat >= first and seat < whos.size() else 0 if planted_blind \
		else RealmRng.pick_weighted(weights, seed_v, key, RealmRng.STREAM_MAG_NPC_CASTER, 3)
	var out := make(brain, int(whos[first + k]), seed_v, knobs, men[k].by)
	if out == null:
		return {}
	out.temper = men[k].temper
	return {"at": first + k, "caster": out}


## The best he would do with any of his spells: "first", "holds" or "refuses".
func stance() -> String:
	var best := "refuses"
	for sp: Dictionary in spells:
		var d := String((stances.get(sp.id, {}) as Dictionary).get("do", "first"))
		if d == "first":
			return d
		if d == "holds":
			best = d
	return best


## Would he throw this one now?
func dares(sp: Dictionary) -> bool:
	var d := String((stances.get(sp.id, {}) as Dictionary).get("do", "first"))
	return d == "first" or (d == "holds" and roused)


## His line for what he does with his craft: said once, a breath into the fight; and one more when he is hurt after all.
func _speak(enc: ValleyCombatEncounters, f: Dictionary) -> void:
	var st := stance()
	if not roused and float(f["hp"]) < float(f["max_hp"]) - float((rules().get("temper", {}) as Dictionary).get("hurt_m", 0.5)):
		roused = true
		if st == "holds":
			warned = true
			_say(enc, f, "roused", "")
	if warned:
		return
	if _say_t < float((rules().get("temper", {}) as Dictionary).get("say_after_s", 1.5)):
		return
	warned = true
	if st != "first":
		var why := ""
		for sp: Dictionary in spells:
			var s: Dictionary = stances.get(sp.id, {})
			if String(s.get("do", "")) == st:
				why = String(s.why)
				break
		_say(enc, f, st, why)


func _say(enc: ValleyCombatEncounters, f: Dictionary, section: String, id: String) -> void:
	var line := word(section, id, {"name": String(f["display_name"])})
	said.append(line)
	var lv := enc.get_parent()
	var hud: Variant = lv.get(&"hud") if lv != null else null
	if line != "" and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line, 4.0)


# ------------------------------------------------------------------ his Will and his choice

func rest(dt: float) -> void:
	if casting.is_empty():
		will = minf(will_max, will + float(row.get("regen_per_s", 0.0)) * dt)
	if dry and will >= float(row.get("wake_frac", 0.4)) * will_max:
		dry = false


## The spell for a mark `dist` metres off that he can pay for, or {}.
func pick(dist: float) -> Dictionary:
	if dry or not casting.is_empty():
		return {}
	for sp: Dictionary in spells:
		if dares(sp) and dist >= float(sp.near_m) and dist <= float(sp.far_m) and will >= float(sp.cost):
			return sp
	return {}


## The wind-up begins: the Will is gone now.
func begin(sp: Dictionary) -> bool:
	if sp.is_empty() or not casting.is_empty() or will < float(sp.cost):
		return false
	will -= float(sp.cost)
	casting = sp
	_beat_t = 0.0
	stats.begun += 1
	var least := INF
	for s: Dictionary in spells:
		if dares(s):
			least = minf(least, float(s.cost))
	if will < least:
		dry = true
		stats.ran_dry += 1
	return true


## It leaves his hand. Returns the spell ({} when he held none).
func release() -> Dictionary:
	var sp := casting
	casting = {}
	glow = 0.0
	if not sp.is_empty():
		stats.loosed += 1
	return sp


## The spell is lost; what it cost stays spent.
func lose() -> bool:
	if casting.is_empty():
		return false
	casting = {}
	glow = 0.0
	stats.broken += 1
	return true


## A blow of `damage` landed on him (`staggered`: it broke his balance as well): true when it broke a spell.
func struck(damage: float, staggered: bool) -> bool:
	if casting.is_empty() or not (staggered or damage >= float(row.get("break_damage", rules().get("break_damage", 9.0)))):
		return false
	return lose()


func open_s() -> float:
	return float(row.get("open_s", rules().get("open_s", 1.4)))


## What he does at `dist` when his hands are free. do: cast (with `spell`) | strike | back | in | side | wait.
## `ready`: past his pause after the last; `clear`: nobody of his and no wall between his hand and his mark.
func decide(dist: float, ready: bool, clear: bool) -> Dictionary:
	var keep: Array = row.get("keep_m", [6.5, 13.0])
	if stance() == "refuses":                         # the staff is a stick to him: in to strike, a step off between blows
		return {"do": "strike"} if ready else {"do": "back" if dist < STICK_M else "wait"}
	var sp := pick(dist) if ready else {}
	if not sp.is_empty():
		if clear:
			return {"do": "cast", "spell": sp}
		stats.waited += 1
		return {"do": "side"}
	if ready and (dry or not spells.any(dares)) and dist <= float(row.get("strike_m", 1.9)):
		return {"do": "strike"}
	if dist < float(keep[0]):
		return {"do": "back"}
	if dist > float(keep[1]):
		return {"do": "in"}
	return {"do": "wait"}


## How far a walker (`walk` m/s after `accel` m/s2) who starts `late_s` after a bolt leaves the hand `dist` metres off
## has stepped aside when it reaches him. Above foes.hit_m he is clear.
static func aside_m(sp: Dictionary, dist: float, walk: float, accel: float, late_s := 0.0) -> float:
	var t := maxf(0.0, (dist - HAND_OUT_M - float(rules().get("hit_m", 0.55))) / float(sp.speed_mps) - late_s)
	var ramp := walk / maxf(accel, 0.01)
	return 0.5 * accel * t * t if t < ramp else walk * (t - ramp * 0.5)


## Is `to` inside a fan thrown from `from` toward `yaw`?
static func in_fan(sp: Dictionary, from: Vector3, yaw: float, to: Vector3) -> bool:
	var d := Vector2(to.x - from.x, to.z - from.z)
	if absf(to.y - from.y) > 1.6 or d.length() > float(sp.get("reach_m", 3.0)):
		return false
	return d.length() < 0.3 or absf(angle_difference(yaw, atan2(d.x, d.y))) <= deg_to_rad(float(sp.get("cone_deg", 80.0)) * 0.5)


# ------------------------------------------------------------------ the landing (valley and boss alike)

## What a ward over the one who stands at `point` leaves of a spell thrown from `from`: {final, turned}. SpellField is part "bodies" of the milestone: looked
## up by its path, so this runs without it (nothing is turned then); one that asks where the spell came from is told.
## `field`: a stand-in for it (tests).
static func ward(lv: Node, point: Vector3, school: String, damage: float, from: Vector3, field: Object = null) -> Dictionary:
	var f := field
	if f == null and lv != null and ResourceLoader.exists(FIELD_PATH):
		f = (load(FIELD_PATH) as Object).call(&"of", lv) as Object
	if f == null or not f.has_method(&"ward_turns"):
		return {"final": damage, "turned": false}
	var r: Variant = f.callv(&"ward_turns", [point, school, damage, from] if f.get_method_argument_count(&"ward_turns") >= 4 else [point, school, damage])
	if not (r is Dictionary):
		return {"final": damage, "turned": false}
	return {"final": float((r as Dictionary).get("final", damage)), "turned": bool((r as Dictionary).get("turned", false))}


## Spell `sp` reaches `target` at `at`, thrown from `from`. Returns the blow's info with result, hp_lost and turned;
## result "turned" when a ward left nothing of it, "dodged" when it went through him (the caller lets it fly on).
func strike(sp: Dictionary, target: RigActor, at: Vector3, from: Vector3, attacker: RigActor, lv: Node, field: Object = null) -> Dictionary:
	var push := Vector3(target.global_position.x - from.x, 0.0, target.global_position.z - from.z)
	var info := {
		attacker = attacker, attacker_id = attacker.actor_id if attacker != null else 0, target = target, target_id = target.actor_id,
		zone = &"torso", bone = &"", point = at, local_point = target.global_transform.affine_inverse() * at, zone_gap = 0.0, from = from,
		dir = push.normalized() if push.length() > 0.01 else Vector3.FORWARD, push = push, swing = &"thrust", heavy = false,
		family = &"ranged", kind = &"arrow", style = &"simple", stance = &"guard", from_back = false,      # (a guard has no side to match)
		damage = float(sp.damage), dtype = "crush" if String(sp.school) == "earth" else "pierce", knock = 0.9, guard_break = false,
		poise = float(sp.get("poise", 12.0)), riposte = false, clip_t = 0.0, attack_id = "cast", school = String(sp.school),
		turned = 0.0, warded = false, result = &"", hp_lost = 0.0,
	}
	if target.is_down() or target.fsm.invulnerable():
		info.result = target.receive_hit(info)              # it passes through him, and a ward is not asked for nothing
		return info
	var w := ward(lv, target.global_position, String(sp.school), float(sp.damage), from, field)
	info.warded = bool(w.turned)
	info.damage = maxf(0.0, float(w.final))
	if bool(w.turned) and float(info.damage) <= 0.5:
		info.result = &"turned"
		return info
	var on := conducts(lv, target, String(sp.school), field)
	info.damage = float(info.damage) * float(on.hurt)
	info["wet"] = bool(on.wet)
	info["metal"] = bool(on.metal)
	if SpellField.wears_iron(lv, target.slot):                 # cloud SK magic: iron draws the storm on the hero too
		var iron := SpellField.on_iron(String(sp.school), "iron")
		if not iron.is_empty():
			info.damage = float(info.damage) * float(iron.mult)
			info.dtype = String(sp.school)                     # (no plate turns it)
	var before := target.hp
	info.result = target.receive_hit(info)
	info.hp_lost = maxf(0.0, before - target.hp)
	if info.result == &"hit" and not info.warded and float(on.touch) > 0.0:
		_touch(String(sp.school), target, float(on.touch))
	return info


## Water and metal on the one it reaches (SpellField.conducts): {hurt, touch, wet, metal}.
static func conducts(lv: Node, target: RigActor, school: String, field: Object = null) -> Dictionary:
	var f := field
	if f == null and lv != null:
		f = SpellField.of(lv)
	if f == null or not f.has_method(&"conducts"):
		return {"hurt": 1.0, "touch": 1.0, "wet": false, "metal": false}
	return f.call(&"conducts", target, school)


## What his school leaves on the one it hit, `k` times the usual: short, and never the death of him.
func _touch(school: String, target: RigActor, k := 1.0) -> void:
	var t: Dictionary = (rules().get("touches", {}) as Dictionary).get(school, {})
	match String(t.get("kind", "")):
		"burn":
			burn(target, float(t.s) * k, float(t.hp_per_s))
		"slow":
			target.vitals.limp = maxf(target.vitals.limp, float(t.s) * k)
		"jolt":
			target.vitals.stamina = maxf(0.0, target.vitals.stamina - float(t.stamina) * k)


func burn(target: RigActor, s: float, hp_per_s: float) -> void:
	for b: Dictionary in _touches:
		if b.actor == target:
			b.s = s
			target.set_meta(BURN_META, b)
			return
	if _touches.size() < TOUCH_MAX:
		var n := {"actor": target, "s": s, "hp_per_s": hp_per_s}
		_touches.append(n)
		target.set_meta(BURN_META, n)


func tick_touches(dt: float) -> void:
	for b: Dictionary in _touches:
		var a: Variant = b.actor
		b.s = float(b.s) - dt
		if a == null or not is_instance_valid(a) or (a as RigActor).is_down():
			b.s = 0.0
		else:
			(a as RigActor).vitals.hp = maxf(1.0, (a as RigActor).vitals.hp - float(b.hp_per_s) * dt)
	_touches = _touches.filter(func(b: Dictionary) -> bool: return float(b.s) > 0.0)


# ------------------------------------------------------------------ what is seen and heard

## The look of his spells, a child of his own body so it goes when he does. null when nothing is drawn.
func fx(host: Node3D) -> SpellFormVfx:
	if _fx != null and is_instance_valid(_fx):
		return _fx
	if host == null or not host.is_inside_tree() or DisplayServer.get_name() == "headless":
		return null
	_fx = SpellFormVfx.new()
	_fx.name = "FoeSpellVfx"
	_fx.top_level = true
	host.add_child(_fx)
	_fx.global_transform = Transform3D.IDENTITY
	return _fx


static func sound(lv: Node, school: String, phase: String, at: Vector3, pitch := 1.0, db := 0.0) -> void:
	if lv == null or DisplayServer.get_name() == "headless":
		return
	var ab := lv.get(&"audio_bridge") as WorldAudioBridge
	if ab != null and is_instance_valid(ab):
		ab._ensure_sound_bank().play_3d(ab.spell_cue(school, phase), at, SoundBank.BUS_SFX, 0, 0, pitch, db)


## The gathering at the hand: light with the wind-up's fraction, and a beat that climbs in pitch.
func gather(host: Node3D, lv: Node, at: Vector3, frac: float, dt: float) -> void:
	glow = clampf(frac, 0.0, 1.0)
	var v := fx(host)
	if v != null:
		v.charge(0, String(casting.school), at, maxf(0.02, glow))
	_beat_t -= dt
	if _beat_t <= 0.0:
		_beat_t = BEAT_S
		stats.beats += 1
		sound(lv, String(casting.school), "cast", at, 0.55 + 0.35 * glow, -16.0 + 10.0 * glow)


func let_go(host: Node3D) -> void:
	glow = 0.0
	if _fx != null and is_instance_valid(_fx):
		_fx.charge(0, "heat", host.global_position if host != null else Vector3.ZERO, 0.0)


# ------------------------------------------------------------------ a fighter of the valley's encounters

static func of(f: Dictionary) -> FoeCaster:
	return f.get("caster", null) as FoeCaster


static func _hand(f: Dictionary) -> Vector3:
	var yaw := float(f["yaw"])
	return (f["pos"] as Vector3) + Vector3(sin(yaw) * HAND_OUT_M, HAND_UP_M, cos(yaw) * HAND_OUT_M)


## Each tick of his record, whatever he is at: his Will, his burns, the light at his hand, and a spell he was knocked out of.
func tick(enc: ValleyCombatEncounters, f: Dictionary, dt: float) -> void:
	tick_touches(dt)
	rest(dt)
	if not stances.is_empty():
		_say_t += dt
		_speak(enc, f)
	var actor := f.get("actor", null) as EncounterActor
	if not casting.is_empty() and String(f["state"]) != "windup":
		lose()                                            # knocked out of it before it flew
	if casting.is_empty():
		if actor.anim.cast_charge > 0.0:
			_show_charge(actor, 0.0)
			let_go(actor)
		return
	var frac := clampf(float(f.get("windup_clock", 0.0)) / maxf(float(f["windup_sec"]), 0.01), 0.0, 1.0)
	actor.anim.spell_gesture = StringName(String((rules().get("gestures", {}) as Dictionary).get(String(casting.school), "flame")))
	_show_charge(actor, maxf(frac, 0.02))
	gather(actor, enc.get_parent(), _hand(f), frac, dt)


func _show_charge(actor: EncounterActor, amount: float) -> void:
	actor.anim.cast_charge = amount
	if actor.weapon != null and is_instance_valid(actor.weapon) and actor.weapon.has_method(&"set_charge_amount"):
		actor.weapon.call(&"set_charge_amount", amount)


## A blow on his record (ValleyCombatEncounters._apply_damage_to_target): true when it broke the spell he was at, and
## he is to be opened for open_s.
static func hit(f: Dictionary, damage: float, staggered: bool) -> bool:
	var c := of(f)
	if c == null or not c.struck(damage, staggered or float(f["hp"]) <= 0.0):
		return false
	var actor := f.get("actor", null) as EncounterActor
	if actor != null and is_instance_valid(actor):
		c._show_charge(actor, 0.0)
		c.let_go(actor)
	return true


## His hands are free and he is in the fight: a spell, the staff, or his feet. Returns [new position, speed, closing].
func drive(enc: ValleyCombatEncounters, f: Dictionary, dt: float, mark: Dictionary, dir_p: Vector3, dist: float, pool: CombatBrain.TokenPool) -> Array:
	var pos: Vector3 = f["pos"]
	var speed := float(f["move_speed"])
	var ready := float(f["cooldown_t"]) <= 0.0
	var side := Vector3(-dir_p.z, 0.0, dir_p.x) * float(f["strafe_sign"])
	var d := decide(dist, ready, not ready or line_clear(enc, f, mark))
	match String(d["do"]):
		"cast":
			var sp: Dictionary = d.spell
			enc._brain_select_attack(f, "cast")
			f["windup_sec"] = windup_s(sp)
			f["recover_sec"] = float(sp.recover_s)
			f["attack_heavy"] = false
			if enc._brain_begin_windup(f, pool):
				begin(sp)
			else:
				f["cooldown_t"] = 0.25
			return [pos, 0.0, false]
		"strike":
			enc._brain_select_attack(f, "strike")
			if dist > float(f["reach_m"]) + 0.1:
				return [pos + dir_p * speed * dt, speed, true]
			if not enc._brain_begin_windup(f, pool):
				f["cooldown_t"] = 0.25
			return [pos, 0.0, false]
		"back":
			return [pos + (side * 0.35 - dir_p).normalized() * speed * 0.72 * dt, speed * 0.72, false]
		"in":
			return [pos + dir_p * speed * 0.85 * dt, speed * 0.85, false]
		"side":
			return [pos + side * speed * 0.8 * dt, speed * 0.8, false]
	return [pos + side * speed * 0.35 * dt, speed * 0.35, false]


## Nobody of his own and no wall between his hand and his mark?
static func line_clear(enc: ValleyCombatEncounters, f: Dictionary, mark: Dictionary) -> bool:
	if mark.is_empty():
		return false
	var a: Vector3 = f["pos"]
	var b: Vector3 = mark["pos"]
	var clear_m := float(rules().get("clear_line_m", 0.75))
	var ab := Vector2(b.x - a.x, b.z - a.z)
	for o: Dictionary in enc._fighters:
		if o == f or not bool(o["alive"]) or not bool(o.get("present", true)):
			continue
		var p: Vector3 = o["pos"]
		var ap := Vector2(p.x - a.x, p.z - a.z)
		var t := ap.dot(ab) / maxf(ab.length_squared(), 0.01)
		if t > 0.0 and t < 1.0 and (ap - ab * t).length() < clear_m:
			return false
	if not enc.is_inside_tree():
		return true
	var hand := a + Vector3(0.0, HAND_UP_M, 0.0)
	return not HitSweeper.world_blocks(enc.get_world_3d().direct_space_state, hand, b + Vector3(0.0, CHEST_M, 0.0))


## His wind-up has run its length: the bolt leaves his hand for where his mark stands now, or the fan goes out.
func loose(enc: ValleyCombatEncounters, f: Dictionary, mark: Dictionary) -> void:
	var sp := release()
	var actor := f.get("actor", null) as EncounterActor
	_show_charge(actor, 0.0)
	let_go(actor)
	if sp.is_empty() or mark.is_empty():
		return
	var hand := _hand(f)
	var lv := enc.get_parent()
	sound(lv, String(sp.school), "cast", hand)
	if String(sp.form) == "cone":
		var v := fx(actor)
		var yaw := float(f["yaw"])
		if v != null:
			v.play(String(sp.school), "cone", hand, hand + Vector3(sin(yaw), -0.1, cos(yaw)) * float(sp.reach_m), {"quiet": true})
		for r: Dictionary in enc._rows:
			var a := r.get("actor") as RigActor
			if r.has("fighter_id") or bool(r["untouchable"]) or a == null or a.is_down() or not in_fan(sp, f["pos"], yaw, a.global_position):
				continue
			var at := a.global_position + Vector3(0.0, CHEST_M, 0.0)
			if enc.is_inside_tree() and HitSweeper.world_blocks(enc.get_world_3d().direct_space_state, hand, at):
				continue
			enc._report_blow(strike(sp, a, at, f["pos"], actor, lv), f, "enemy_spell")
		return
	if enc._projectiles_root == null or not is_instance_valid(enc._projectiles_root):
		return
	var flying := 0
	for rec: Dictionary in enc._enemy_arrows:
		if rec.has("spell"):
			flying += 1
	if flying >= int(rules().get("max_bolts", 6)) or enc._enemy_arrows.size() >= ValleyCombatEncounters.MAX_ACTIVE_ENEMY_ARROWS:
		return                                                # the air is full: this one fizzles
	var proj := bolt(sp, hand, (mark["pos"] as Vector3) + Vector3(0.0, CHEST_M, 0.0), 9000 + enc._fighters.find(f))
	var col := f.get("collider", null) as StaticBody3D
	if col != null and is_instance_valid(col):
		proj.exclude_rids.append(col.get_rid())
	proj.exclude_rids.append(actor.get_rid())
	enc._projectiles_root.add_child(proj)
	enc._enemy_arrows.append({"node": proj, "attacker_id": String(f["id"]), "spell": sp, "caster": self, "from": f["pos"], "passed": {}})


## The bolt itself: straight, at its spell's own speed (whoever owns it steps it: no second step by the physics tick).
static func bolt(sp: Dictionary, from: Vector3, to: Vector3, shooter: int) -> RangedArrowProjectile:
	var p := RangedArrowProjectile.create_launched(from, (to - from).normalized() * float(sp.speed_mps), "spell_bolt", "steel",
		float(sp.damage), 0.25, shooter, String(ELEMENTS.get(String(sp.school), "arcane")))
	p.gravity = 0.0
	p.ready.connect(p.set_physics_process.bind(false))     # (entering the tree turns it on: he would fly at twice his speed)
	return p


## How near the stretch `a`-`b` of a bolt's flight comes to the middle line of `who`'s body.
static func gap_to(who: RigActor, a: Vector3, b: Vector3) -> Dictionary:
	var feet := who.global_position
	var near := Geometry3D.get_closest_points_between_segments(a, b, feet + Vector3(0.0, 0.35, 0.0), feet + Vector3(0.0, 0.95 if who.crouched else 1.5, 0.0))
	return {"m": near[0].distance_to(near[1]), "at": near[0]}


## One step of a foe's bolt (a record of _enemy_arrows with "spell"): what it meets first answers it.
static func step_bolt(enc: ValleyCombatEncounters, rec: Dictionary, proj: RangedArrowProjectile, dt: float, space: PhysicsDirectSpaceState3D, rows: Array) -> void:
	if not proj.is_flying():
		proj.step_ballistic(dt, space)
		return
	var sp: Dictionary = rec.spell
	var c: FoeCaster = rec.caster
	var a := proj.global_position
	proj.step_ballistic(dt, space)
	var b: Vector3 = proj.last_hit_info.get("position", proj.global_position) if proj.is_lodged() else proj.global_position
	var src: Dictionary = enc._targets_by_id.get(String(rec.attacker_id), {})
	var shooter := src.get("actor", null) as RigActor
	if shooter != null and (not is_instance_valid(shooter) or shooter.is_down()):
		shooter = null
	for r: Dictionary in rows:
		var who := r.get("actor") as RigActor
		if r.has("fighter_id") or bool(r["down"]) or bool(r["untouchable"]) or who == null or not is_instance_valid(who) or (rec.passed as Dictionary).has(who.get_instance_id()):
			continue
		var g := gap_to(who, a, b)
		if float(g.m) > float(rules().get("hit_m", 0.55)):
			continue
		if space != null and HitSweeper.world_blocks(space, a, who.global_position + Vector3(0.0, CHEST_M, 0.0)):
			continue                                          # it burst on a wall with him behind it
		rec.passed[who.get_instance_id()] = true              # once, whatever comes of it
		var info := c.strike(sp, who, g.at, rec.from, shooter, enc.get_parent())
		if info.result == &"dodged":
			continue                                          # through him: it flies on
		if info.result != &"turned":
			enc._report_blow(info, src, "enemy_spell")
		rec["result"] = String(info.result)
		_burst(enc, c, sp, src, g.at)
		if proj.is_flying():
			proj.lodge_at(g.at, Vector3.UP, null, "wood", false)
		return
	if not proj.is_lodged():
		return
	_burst(enc, c, sp, src, b)
	var col := proj.last_hit_info.get("collider", null) as Node
	var friend: Dictionary = enc._targets_by_id.get(String(col.get_meta(&"combat_target_id", "")), {}) if col != null and is_instance_valid(col) else {}
	rec["result"] = "stopped"
	if friend.is_empty() or not bool(friend.get("alive", false)):
		return
	# One of his own stepped into it: he takes it, and it is nobody else's deed.
	var by := int(friend.get("hurt_by_slot", -1))
	enc._apply_damage_to_target(friend, {"raw_damage": float(sp.damage), "armor_pierce": 0.25, "poise_damage": float(sp.poise), "hit_stop_ms": 0,
		"hit_pos": b, "hit_dir": proj.get_forward_direction(), "source": "enemy_spell", "credit": {"slot": -1}})
	friend["hurt_by_slot"] = by
	rec["result"] = "friend"


static func _burst(enc: ValleyCombatEncounters, c: FoeCaster, sp: Dictionary, src: Dictionary, at: Vector3) -> void:
	sound(enc.get_parent(), String(sp.school), "impact", at)
	var host := src.get("actor", null) as Node3D
	var v := c.fx(host) if host != null and is_instance_valid(host) else null
	if v != null:
		v.play(String(sp.school), "touch", at, at + Vector3(0.0, 0.05, 0.0), {"quiet": true})

class_name FoeTemper
extends RefCounted
## A foe fights like who he is (data/ai/foe_tempers.json, data/combat/personalities.json, data/combat/stances.json):
## the bold man presses, the timid one waits behind his guard, the sly one circles. ValleyCombatEncounters calls this at
## the few moments a stance matters; all of it is kept in the fighter's own record:
##   temper        {key, traits, skill, arms}: who he is. The same person of the same world is always the same.
##   stance        &"guard" | &"flow" | &"press", worn by his body (RigAnimator.stance)
##   stance_n      how often he has chosen in this fight: every choice is a draw of its own (RealmRng), so the same fight
##                 gives the same stances, and he always opens it the same way
## A stance never shortens a telegraph (only a counter does, and not under the floor).

const JourneyKnobs := preload("res://core/journey_knobs.gd")
const STREAM := RealmRng.STREAM_MON_RESPONSE
const KEY_STANCE := 31
const KEY_TRAIT := 32

static var on := true                 # tests: off = every foe as he fought before he had a temper
static var _params: Dictionary = {}


static func doc() -> Dictionary:
	return AiData.load_doc("foe_tempers")


static func _part(name: String) -> Dictionary:
	return doc().get(name, {}) as Dictionary


# ------------------------------------------------------------------ who he is

## A parameter of personalities.json for this person.
static func param(id: String, person: Dictionary) -> float:
	if _params.is_empty():
		for p: Dictionary in CombatData.combat("personalities").get("params", []):
			_params[String(p.get("id", ""))] = p
	return value(_params.get(id, {}) as Dictionary, person)


## base + the trait terms, inside its clamp.
static func value(of: Dictionary, person: Dictionary) -> float:
	var v := float(of.get("base", 0.0))
	var terms: Dictionary = of.get("terms", {})
	for t: String in terms:
		v += float(terms[t]) * term(t, person)
	var c: Array = of.get("clamp", [])
	return clampf(v, float(c[0]), float(c[1])) if c.size() == 2 else v


## "bold" is the trait, "bold+" only what is above 0, "bold-" what is under it.
static func term(t: String, person: Dictionary) -> float:
	if t == "skill":
		return float(person.get("skill", 0.0))
	var x := float((person.get("traits", {}) as Dictionary).get(t.trim_suffix("+").trim_suffix("-"), 0.0))
	if t.ends_with("+"):
		return maxf(x, 0.0)
	return maxf(-x, 0.0) if t.ends_with("-") else x


## Who stands here. `spec`: {id, kind, person_seed, temper_key, traits (8 numbers or by name, -100..100), shield_kind,
## ranged}. Traits given with him are his; else the ones written down for him; else drawn for his person.
static func person_of(spec: Dictionary, two_hand: bool, world_seed: int) -> Dictionary:
	var who := String(spec.get("temper_key", ""))
	if who == "":
		who = "seed:%d" % int(spec["person_seed"]) if spec.has("person_seed") else String(spec.get("id", ""))
	var key := RealmRng.hash_string("temper|" + who) & 0x7FFFFFFFFFFFFFFF
	var order: Array = CombatData.combat("personalities").get("trait_order", [])
	var kinds := _part("kinds")
	var kind: Dictionary = kinds.get(String(spec.get("kind", "")), kinds.get("bandit", {}))
	var written: Dictionary = _part("people").get(String(spec.get("id", "")), {})
	var skills: Dictionary = CombatData.combat("personalities").get("skill_from_role", {})
	var skill := float(written.get("skill", skills.get(String(kind.get("role", "")), 15.0))) / 100.0
	var given: Dictionary = _named(spec.get("traits"), order)
	if given.is_empty():
		given = written.get("traits", {})
	var ranges: Dictionary = kind.get("traits", {})
	var traits := {}
	for i in order.size():
		var name := String(order[i])
		var r: Array = ranges.get(name, [0, 0])
		var t := float(given.get(name, 0.0)) if not given.is_empty() else RealmRng.draw_float_range(world_seed, key, STREAM, KEY_TRAIT, i, float(r[0]), float(r[1]))
		traits[name] = clampf(t / 100.0, -1.0, 1.0)
	var arms: Array[String] = []
	if String(spec.get("shield_kind", "")) != "":
		arms.append("shield")
	if two_hand:
		arms.append("two_hand")
	if bool(spec.get("ranged", false)):
		arms = ["ranged"]
	return {"key": key, "traits": traits, "skill": skill, "arms": arms}


## Traits by name, from a dictionary or from the Chronicle's eight numbers; {} when nothing is known of him.
static func _named(v: Variant, order: Array) -> Dictionary:
	if v is Dictionary:
		return v
	var out := {}
	if v is Array or v is PackedInt32Array or v is PackedInt64Array:
		var any := false
		for i in mini(v.size(), order.size()):
			out[String(order[i])] = float(v[i])
			any = any or float(v[i]) != 0.0
		if not any:
			return {}
	return out


# ------------------------------------------------------------------ which stance

## How much he leans to each stance, with what he carries and what is happening to him.
static func weights(person: Dictionary, events: Array, hp_frac: float) -> Dictionary:
	var out := {}
	var arms := _part("arms")
	var evs := _part("events")
	for s: StringName in CombatData.stance_ids():
		var w := param("stance." + String(s), person)
		for a: String in person.get("arms", []):
			w *= float((arms.get(a, {}) as Dictionary).get(String(s), 1.0))
		for e: String in events:
			w += value((evs.get(e, {}) as Dictionary).get(String(s), {}) as Dictionary, person)
		if s == &"press":
			w += param("rage_gain", person) * floorf(clampf(1.0 - hp_frac, 0.0, 1.0) / 0.2)
		out[s] = maxf(w, 0.05)
	return out


## The n-th choice of his fight. `cur`: the stance he is in (&"" at the start).
static func choose(person: Dictionary, events: Array, hp_frac: float, cur: StringName, world_seed: int, n: int) -> StringName:
	var d := _part("draw")
	var w := weights(person, events, hp_frac)
	var total := 0.0
	for s: StringName in w:
		w[s] = pow(float(w[s]), float(d.get("sharpness", 1.0))) * (float(d.get("keep", 1.0)) if s == cur else 1.0)
		total += float(w[s])
	var r := RealmRng.draw_f01(world_seed, int(person.get("key", 0)), STREAM, KEY_STANCE, n) * total
	var last := &"guard"
	for s: StringName in w:
		last = s
		r -= float(w[s])
		if r < 0.0:
			break
	return last


## What is happening to him that a man answers with his stance: names of `events`.
static func events_of(f: Dictionary, now: float, rows: Array, fighters: Array) -> Array[String]:
	var ev := _part("events")
	var out: Array[String] = []
	if float(f["hp"]) < float(f["max_hp"]) * float(ev.get("hurt_below", 0.4)):
		out.append("hurt")
	if int(f.get("player_blocks", 0)) >= int(ev.get("guard_up_blocks", 2)):
		out.append("guard_up")
	var at: Vector3 = f["pos"]
	var near := float(ev.get("friend_near_m", 14.0))
	var mine := 1
	var fell := false
	for o: Dictionary in fighters:
		if is_same(o, f) or String(o.get("faction", "")) != String(f.get("faction", "")) or at.distance_to(o["pos"]) > near:
			continue
		if bool(o["alive"]):
			mine += int(bool(o.get("aggro", false)))
		elif now - float(o.get("fell_at", -INF)) <= float(ev.get("friend_fell_s", 10.0)):
			fell = true
	if fell:
		out.append("friend_fell")
	if bool(f.get("hostile", true)):
		var theirs := 0
		for r: Dictionary in rows:
			theirs += int(not bool(r.get("down", false)) and at.distance_to(r["pos"]) <= float(ev.get("foes_near_m", 9.0)))
		if theirs > mine:
			out.append("outnumbered")
	return out


# ------------------------------------------------------------------ in the fight (records of ValleyCombatEncounters)

static func give(f: Dictionary, spec: Dictionary, world_seed: int) -> void:
	if not on:
		return
	var body := f.get("actor") as EncounterActor
	f["temper"] = person_of(spec, body != null and body.family == &"heavy", world_seed)
	f["world_seed"] = world_seed
	f["stance_changes"] = 0
	_open(f)


## As he opens every fight.
static func _open(f: Dictionary) -> void:
	f["stance_n"] = 0
	f["stance_events"] = []
	f["stance_t"] = 0.0
	f["blown_t"] = 0.0
	f["step_left"] = 0.0
	f["counter"] = false
	f["follow"] = false
	f["followed"] = false
	f["wind_k"] = wind_of(f.get("actor") as Node)
	wear(f, choose(f["temper"], [], 1.0, &"", int(f["world_seed"]), 0))


static func wear(f: Dictionary, s: StringName) -> void:
	f["stance"] = s
	f["stance_mods"] = CombatRules.stance_mods(s)
	f["stance_row"] = _part("stances").get(String(s), {})
	if not bool((f["stance_row"] as Dictionary).get("shield", true)):
		f["blocking"] = false
	var body := f.get("actor") as EncounterActor
	if body != null and is_instance_valid(body):
		body.stance = s
		body.anim.stance = s
		body.wind_regen = float(mod(f, "stamina_regen")) * float(_part("wind").get("regen_mult", 1.0))


## Each tick before he acts: he takes stock, and between blows he may change his stance.
static func look(f: Dictionary, dt: float, now: float, engaged: bool, rows: Array, fighters: Array) -> void:
	if not f.has("temper"):
		return
	f["stance_t"] = maxf(0.0, float(f["stance_t"]) - dt)
	if float(f["blown_t"]) > 0.0:
		f["blown_t"] = maxf(0.0, float(f["blown_t"]) - dt)
		if float(f["blown_t"]) <= 0.0:                          # he has his breath again, not all of it
			var vt := (f["actor"] as EncounterActor).vitals
			vt.stamina = maxf(vt.stamina, vt.max_stamina * float(_part("wind").get("breath_gives", 0.0)))
	var was := bool(f.get("fighting", false))
	f["fighting"] = engaged
	if not engaged:
		return
	if not was:
		_open(f)
		f["stance_at"] = now
		f["look_t"] = 0.0
		(f["actor"] as EncounterActor).vitals.stamina = (f["actor"] as EncounterActor).vitals.max_stamina
	f["look_t"] = float(f["look_t"]) - dt
	if float(f["look_t"]) > 0.0 or String(f["state"]) != "chase":
		return
	var d := _part("draw")
	f["look_t"] = float(d.get("look_s", 0.25))
	var held := now - float(f["stance_at"])
	if held < float(d.get("event_gap_s", 1.2)):
		return
	var events := events_of(f, now, rows, fighters)
	var news := false
	for e: String in events:
		news = news or not (f["stance_events"] as Array).has(e)
	if not news and held < float(d.get("every_s", 4.0)):
		return
	f["stance_events"] = events
	f["stance_at"] = now
	f["stance_n"] = int(f["stance_n"]) + 1
	var want := choose(f["temper"], events, float(f["hp"]) / maxf(float(f["max_hp"]), 1.0), StringName(f["stance"]), int(f["world_seed"]), int(f["stance_n"]))
	if want != StringName(f["stance"]):
		wear(f, want)
		f["stance_t"] = CombatData.stance_switch_time()
		f["stance_changes"] = int(f["stance_changes"]) + 1


## A number of stances.json for the stance he fights in (1 for one without a temper, or out of a fight).
static func mod(f: Dictionary, key: String) -> float:
	return float((f["stance_mods"] as Dictionary).get(key, 1.0)) if bool(f.get("fighting", false)) else 1.0


static func row(f: Dictionary) -> Dictionary:
	return f["stance_row"] if bool(f.get("fighting", false)) else {}


## Shifting his feet into another stance, or getting his wind back: no blow begins.
static func unready(f: Dictionary) -> bool:
	return bool(f.get("fighting", false)) and (float(f["stance_t"]) > 0.0 or float(f["blown_t"]) > 0.0)


static func blown(f: Dictionary) -> bool:
	return bool(f.get("fighting", false)) and float(f["blown_t"]) > 0.0


## How much wind a foe has in the journey `at` lives in (its difficulty).
static func wind_of(at: Node) -> float:
	var how := String(JourneyKnobs.of_node(at).get("combat.difficulty", "normal"))
	return maxf(0.1, float((_part("wind").get("by_difficulty", {}) as Dictionary).get(how, 1.0)))


## What a blow does more to one who is out of breath: {poise, damage}.
static func open_k() -> Dictionary:
	var w := _part("wind")
	return {"poise": float(w.get("open_poise", 1.0)), "damage": float(w.get("open_damage", 1.0))}


static func gasp() -> String:
	return String(_part("wind").get("gasp", ""))


static func shields(f: Dictionary) -> bool:
	return bool(row(f).get("shield", true)) and not blown(f)


## The ring he waits in between blows: [nearest, farthest] metres. `reach`: his weapon's.
static func ring(f: Dictionary, lo: float, hi: float, reach: float) -> Vector2:
	var r := row(f)
	if r.is_empty():
		return Vector2(lo, hi)
	var lean := float(r.get("ring_m", 0.0))
	lean = maxf(lean, minf(0.0, reach + 0.55 - lo))          # (his kind of fighter sets the ring, his temper only leans)
	var off := lean + (float(_part("wind").get("breath_ring_m", 0.5)) if blown(f) else 0.0)
	return Vector2(lo + off, hi + off)


## The blow he is about to begin (EncounterActor.begin's spec), as his stance strikes it.
static func shape(f: Dictionary, spec: Dictionary) -> void:
	if not bool(f.get("fighting", false)):
		return
	var speed := mod(f, "attack_speed")
	spec["damage"] = snappedf(float(spec["damage"]) * mod(f, "damage"), 0.1)
	spec["poise"] = float(spec["poise"]) * mod(f, "poise_damage")
	var w := float(spec["windup_s"]) / minf(speed, 1.0)
	if bool(f["counter"]):
		w = maxf(w * float(row(f).get("counter_windup", 1.0)), CombatProfiles.telegraph_min_sec())
	spec["windup_s"] = w
	spec["recover_s"] = float(spec["recover_s"]) / maxf(speed, 0.05)


## The blow has begun: the record keeps what the body plays, and it costs him wind.
static func begun(f: Dictionary, spec: Dictionary) -> void:
	if not bool(f.get("fighting", false)):
		return
	f["windup_sec"] = float(spec["windup_s"])
	f["recover_sec"] = float(spec["recover_s"])
	f["counter"] = false
	f["step_left"] = 0.0
	if not bool(spec.get("ranged", false)):
		var wind := _part("wind")
		(f["actor"] as EncounterActor).vitals.spend(float(wind.get("heavy" if bool(spec.get("heavy", false)) else "swing", 0.0)) * mod(f, "attack_stamina") / float(f.get("wind_k", 1.0)))


## The blow is over: how long until his next. A blown man stands off with his guard down.
static func rest(f: Dictionary, cooldown: float) -> float:
	if not bool(f.get("fighting", false)):
		return cooldown
	var r := row(f)
	var cd := cooldown * float(r.get("cooldown", 1.0))
	if bool(f["follow"]) and not bool(f["followed"]):
		cd = minf(cd, float(r.get("follow_s", cd)))
		f["followed"] = true
	else:
		f["followed"] = false
	f["follow"] = false
	var wind := _part("wind")
	if (f["actor"] as EncounterActor).vitals.stamina <= float(wind.get("blown_at", 0.0)):
		f["blown_t"] = float(wind.get("breath_s", 0.0))
		f["blocking"] = false
		cd = maxf(cd, float(f["blown_t"]))
	return cd


## How his blow was met (ValleyCombatEncounters._report_blow).
static func landed(f: Dictionary, target: RigActor, result: String) -> void:
	if not bool(f.get("fighting", false)) or target == null:
		return
	var r := row(f)
	if result == "dodged" and r.has("follow_s"):
		f["follow"] = true
	elif result == "hit" and r.has("push_m") and not bool(f.get("ranged", false)):
		var way := (target.global_position - (f["pos"] as Vector3)) * Vector3(1, 0, 1)
		if way.length() > 0.01 and not target.is_down():
			target._pending_knock += way.normalized() * float(r["push_m"]) / 0.19      # (a knock of 1 m/s carries 0.19 m)
			f["step_left"] = float(r["push_m"])


## Metres he steps after the man he has driven back, this tick.
static func step_in(f: Dictionary, dt: float) -> float:
	if not bool(f.get("fighting", false)) or float(f["step_left"]) <= 0.0:
		return 0.0
	var d := minf(float(row(f).get("step_mps", 1.4)) * dt, float(f["step_left"]))
	f["step_left"] = float(f["step_left"]) - d
	return d


## A blow of `raw` damage on his raised shield: has he the wind to hold it? A guard that holds readies the counter.
static func holds(f: Dictionary, raw: float) -> bool:
	if not bool(f.get("fighting", false)):
		return true
	var vt := (f["actor"] as EncounterActor).vitals
	var cost := raw * float(_part("wind").get("block_share", 0.0)) * mod(f, "block_stamina") / float(f.get("wind_k", 1.0))
	if cost >= vt.stamina:
		vt.stamina = 0.0
		return false
	vt.spend(cost)
	f["counter"] = row(f).has("counter_windup")
	return true


# ------------------------------------------------------------------ in a dungeon (records of DungeonBestiary)

## Can he be out of breath below ground? Armed people and big beasts; not a pack, and not a boss, who has openings of his own.
static func tires(rec: Dictionary, tall: float) -> bool:
	return on and not rec.has("db_boss") and float(rec.recover_s) > 0.0 and (rec.has("temper") or tall >= float(_part("wind").get("below_tall_m", INF)))


## He has struck. Seconds he now stands where he is, out of breath; 0: he has wind for more.
static func spent(rec: Dictionary, now: float, wind_k: float) -> float:
	var w := _part("wind")
	var n := 1 + (int(rec.get("struck_n", 0)) if now - float(rec.get("struck_at", -INF)) <= float(w.get("below_forget_s", 0.0)) else 0)
	rec["struck_at"] = now
	rec["struck_n"] = n
	if n < maxi(2, roundi(float(w.get("below_blows", 4)) * wind_k)):
		return 0.0
	rec["struck_n"] = 0
	return float(w.get("breath_s", 0.0))


static func blown_below(rec: Dictionary) -> bool:
	return bool(rec.get("blown", false)) and String(rec.reel_kind) == "recover" and float(rec.reel_t) > 0.0


## A human foe below ground takes one stance for good: MonsterAI knows no guard and no ring, so it is in his pace, his
## blow, his footing, the rest after a blow and the way he stands.
static func settle(rec: Dictionary, ai: MonsterAI, shield: String, leads: bool, world_seed: int) -> void:
	if not on:
		return
	var person := person_of({"id": String(rec.id), "kind": "chief" if leads else "bandit", "temper_key": "%s|%d" % [String(rec.species), int(rec.uid)],
		"shield_kind": shield}, false, world_seed)
	var s := choose(person, [], 1.0, &"", world_seed, 0)
	var m := CombatRules.stance_mods(s)
	rec["temper"] = person
	rec["stance"] = s
	_weigh(rec, ai, {"pace": float(m.move_speed) * float(m.forward_speed), "windup_s": 1.0 / minf(float(m.attack_speed), 1.0),
		"recover_s": float((_part("stances").get(String(s), {}) as Dictionary).get("cooldown", 1.0)), "max_poise": float(m.poise), "damage": float(m.damage)})


## What a stance does to a body below ground: each number of `k` times what it was.
static func _weigh(rec: Dictionary, ai: MonsterAI, k: Dictionary) -> void:
	rec["settled"] = k
	for of: String in ["pace", "windup_s", "recover_s", "max_poise"]:
		rec[of] = float(rec[of]) * float(k[of])
	rec.poise = rec.max_poise
	var sd: Dictionary = ai.species_data.duplicate()
	var st: Dictionary = (sd.get("stats", {}) as Dictionary).duplicate()
	st["damage"] = float(st.get("damage", 10.0)) * float(k["damage"])
	sd["stats"] = st
	ai.species_data = sd


## A named boss fights by his own row (bosses.json: his pace, his pauses, his strokes), whatever body he wears: the stance
## drawn for the body is taken back (and only that: what the journey's delve setting weighs on him stays).
static func unsettle(rec: Dictionary, ai: MonsterAI) -> void:
	var had: Dictionary = rec.get("settled", {})
	if had.is_empty():
		return
	var back := {}
	for of: String in had:
		back[of] = 1.0 / maxf(float(had[of]), 0.01)
	_weigh(rec, ai, back)
	for of: String in ["settled", "temper", "stance"]:
		rec.erase(of)

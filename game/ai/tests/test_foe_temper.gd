extends SceneTree
## A foe fights like who he is (FoeTemper: personalities.json, stances.json, data/ai/foe_tempers.json).
##   FT1  the bold press, the timid guard, the sly circle: 60 persons of each; with even tempers nobody leans so
##   FT2  two men alike but for temper stand, wait and guard differently, and it shows on the body
##   FT3  each of them is beaten by parry, by guard and by stepping away, the hero barely touched
##   FT4  the same world makes the same men with the same stances, also built anew as a load builds them; another world does not
##   FT5  hurt, outnumbered, a friend fallen, a guard always up: each turns the men it should; in a fight he answers within 2 s
##   FT6  no wind-up under 0.40 s, the counter after a block among them
##   FT7  a presser who has struck himself out of breath stands off with his guard down and begins nothing
##   FT8  the guarder's shield is opened by a heavy, by a shove and by patience; a light blow alone does not
##   FT9  the four foes of the valley: how hard they hit and how long they live, before and after
##   FT13 out of breath he is open: a blow does more; by the journey he has more or less wind
##   FT14 below ground: after how many blows, and who
##   FT10 in a dungeon a man's stance is in his pace, his rest and his blow
##   FT15 a hero who walks into him does not stand in his body: he gives ground, reeling and out of breath too
##   PF   planted: with FoeTemper off the same checks tell nobody apart
## Run: godot --headless --path game --script res://ai/tests/test_foe_temper.gd

const JourneyKnobs := preload("res://core/journey_knobs.gd")
const DT := 1.0 / 60.0
const BOLD := {"bold": 90, "hot": 60, "ambitious": 30}
const TIMID := {"bold": -90, "hot": -50, "loyal": 30}
const SLY := {"honest": -90, "hot": -60}
const FOUR: Array[String] = ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman", "duelist_ser_aldric"]

var _p := 0
var _f := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _field(seed_v := 7) -> ValleyCombatEncounters:
	var enc := ValleyCombatEncounters.new()
	root.add_child(enc)
	enc.build_encounters(null, seed_v, false)
	for f: Dictionary in enc._fighters:
		f["present"] = false
	return enc


func _clear(enc: ValleyCombatEncounters) -> void:
	enc.prepare_for_teardown()
	root.remove_child(enc)
	enc.free()


## One man with a falchion and a buckler, alone on open ground 3.5 m before the hero.
func _man(enc: ValleyCombatEncounters, id: String, traits: Dictionary, at := Vector3(200, 0, 200), person := 55) -> Dictionary:
	var f := enc.spawn_battle_fighter({"id": id, "display_name": id, "kind": "soldier", "faction": "test", "role": &"guard", "gear_kit": &"outlaw",
		"archetype": "falchion", "material_tier": "iron", "shield_kind": "buckler", "armor_type": "leather", "armor_dr": 0.1, "impact_material": "flesh",
		"hp": 85.0, "poise": 40.0, "attack_damage": 12.0, "attack_poise": 14.0, "move_speed": 3.2, "hostile": true, "pos": at, "patrol_points": [at],
		"person_seed": person, "with_trail": false, "side": "b", "brain_id": "bandit_skirmisher", "traits": traits})
	f["aggro"] = true
	f["state"] = "chase"
	return f


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## `secs` before a hero who stands still: what the man shows between his blows.
func _watch(enc: ValleyCombatEncounters, f: Dictionary, hero: Vector3, secs: float) -> Dictionary:
	var out := {"gap": 0.0, "shield": 0.0, "blows": 0, "lean": 0.0, "stances": {}, "said": 0, "order": [], "blown": 0.0, "begun_blown": 0}
	var n := 0
	var near_n := 0
	var was := ""
	var t := 0.0
	while t < secs:
		enc.tick_encounters(DT, hero, false, false, false)
		t += DT
		var st := String(f["state"])
		if st == "windup" and was != "windup":
			out.blows += 1
			out.begun_blown += int(float(f.get("blown_t", 0.0)) > 0.05)
		if f.has("stance") and ((out.order as Array).is_empty() or out.order[-1] != f["stance"]):
			(out.order as Array).append(f["stance"])
		if st == "chase" and t > 2.0:
			n += 1
			var out_of_breath := float(f.get("blown_t", 0.0)) > 0.0      # (then he stands off, whatever his temper)
			near_n += int(not out_of_breath)
			out.gap += 0.0 if out_of_breath else _flat(f["pos"], hero)
			out.shield += float(bool(f["blocking"]))
			out.lean += rad_to_deg(((f["actor"] as EncounterActor).rig.bones[&"torso"] as Node3D).rotation.x)
			var s := String(f.get("stance", "none"))
			(out.stances as Dictionary)[s] = int((out.stances as Dictionary).get(s, 0)) + 1
			out.blown += DT if float(f.get("blown_t", 0.0)) > 0.0 else 0.0
		was = st
	out.gap = float(out.gap) / maxf(near_n, 1)
	for k: String in ["shield", "lean"]:
		out[k] = float(out[k]) / maxf(n, 1)
	out["mostly"] = ""
	for s: String in out.stances:
		if out.mostly == "" or int(out.stances[s]) > int(out.stances[out.mostly]):
			out.mostly = s
	return out


func _cut(enc: ValleyCombatEncounters, f: Dictionary, hero: Vector3, damage := 18.0, heavy := false) -> Dictionary:
	var to := ((f["pos"] as Vector3) - hero) * Vector3(1, 0, 1)
	return enc.apply_player_melee_hit(hero + Vector3.UP * 1.1, to.normalized(), {"archetype": "arming_sword", "base_damage": damage, "heavy": heavy,
		"poise_damage": 2.0 if heavy else 0.8, "target_id": String(f["id"]), "reach_total_m": 2.6}, hero, 0)


## He fights the man by one answer only and strikes in the openings it gives. {won, lost, secs}.
func _beat(traits: Dictionary, how: String) -> Dictionary:
	var enc := _field()
	var f := _man(enc, "foe_" + how, traits)
	var post := Vector3(200, 0, 203.0)
	var hero := post
	var lost := 0.0
	var t := 0.0
	var next := 0.0
	while t < (30.0 if how == "nothing" else 120.0) and bool(f["alive"]):
		var st := String(f["state"])
		var coming := st in ["windup", "active"]
		if how == "step":
			var clock := float(f.get("windup_clock", 0.0))
			if coming and (st == "active" or clock > float(f["windup_sec"]) * 0.45):
				hero += ((hero - (f["pos"] as Vector3)) * Vector3(1, 0, 1)).normalized() * 4.5 * DT
		if st in ["recover", "staggered"] and _flat(hero, f["pos"]) > 1.6:
			hero -= ((hero - (f["pos"] as Vector3)) * Vector3(1, 0, 1)).normalized() * 4.5 * DT
		var res := enc.tick_encounters(DT, hero, how == "guard" and not (st in ["recover", "staggered"]), how == "parry", false)
		t += DT
		lost += float(res["player_damage"])
		if how != "nothing" and st in ["recover", "staggered"] and t >= next and _flat(hero, f["pos"]) < 2.4:
			_cut(enc, f, hero)
			next = t + 0.6
	var out := {"won": not bool(f["alive"]), "lost": lost, "secs": t}
	_clear(enc)
	return out


## One foe of the valley alone against a hero who stands and takes it for 40 s ({dps}), then one who follows him and cuts every
## 0.95 s whatever he does ({life} seconds until he is down or yields).
func _measure(id: String, seed_v: int, tempered: bool) -> Dictionary:
	FoeTemper.on = tempered
	var enc := _field(seed_v)
	FoeTemper.on = true
	var f: Dictionary = enc._targets_by_id[id]
	f["present"] = true
	var hero := (f["pos"] as Vector3) + Vector3(0, 0, 3.0)
	if id == "duelist_ser_aldric":
		enc.start_sparring_duel()
	else:
		hero = (f["pos"] as Vector3) + ((enc._bandit_home - (f["pos"] as Vector3)) * Vector3(1, 0, 1)).normalized() * 3.0
	var took := 0.0
	for i in int(40.0 / DT):
		took += float(enc.tick_encounters(DT, hero, false, false, false)["player_damage"])
	var t := 0.0
	var next := 0.0
	while t < 120.0 and bool(f["alive"]) and (id != "duelist_ser_aldric" or bool(f["spar_active"])):
		var to := ((f["pos"] as Vector3) - hero) * Vector3(1, 0, 1)
		if to.length() > 1.6:
			hero += to.normalized() * 3.0 * DT
		enc.tick_encounters(DT, hero, false, false, false)
		t += DT
		if t >= next:
			if to.length() < 2.4:
				_cut(enc, f, hero)
			next = t + 0.95
	var out := {"dps": took / 40.0, "life": t}
	_clear(enc)
	return out


func _run() -> void:
	await process_frame
	_leanings()
	_two_men()
	_beaten()
	_same_again()
	_events()
	_telegraphs()
	_opened()
	_four()
	_breast()
	_dungeon()
	for i in 3:
		await process_frame
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)


func _share(traits: Dictionary, s: StringName) -> float:
	var n := 0
	for i in 60:
		var who := FoeTemper.person_of({"id": "p", "kind": "soldier", "person_seed": 100 + i, "traits": traits}, false, 7)
		n += int(FoeTemper.choose(who, [], 1.0, &"", 7, 0) == s)
	return n / 60.0


func _leanings() -> void:
	var a := _share(BOLD, &"press")
	var b := _share(TIMID, &"guard")
	var c := _share(SLY, &"flow")
	_ok("FT1", a >= 0.8 and b >= 0.8 and c >= 0.6, "bold men who press %.2f, timid who guard %.2f, sly who circle %.2f" % [a, b, c])
	var even := {"pious": 1}
	_ok("FT1", _share(even, &"press") < 0.6 and _share(even, &"guard") < 0.6, "planted: men of no temper lean nowhere (press %.2f, guard %.2f)" % [_share(even, &"press"), _share(even, &"guard")])
	var w := FoeTemper.param("stance.press", {"traits": {"bold": 0.5, "hot": -0.5, "ambitious": 0.4}, "skill": 0.0})
	_ok("FT1", is_equal_approx(w, 1.95), "the weight is personalities.json's: 1 + 1.5 x 0.5 + 0.5 x 0.4 = %.2f" % w)


func _pair() -> Array:
	var out: Array = []
	for traits: Dictionary in [BOLD, TIMID]:
		var enc := _field()
		var f := _man(enc, "man", traits)
		out.append(_watch(enc, f, Vector3(200, 0, 203.5), 30.0))
		_clear(enc)
	return out


func _two_men() -> void:
	var r := _pair()
	print("      bold  ", r[0], "\n      timid ", r[1])
	_ok("FT2", r[0].mostly == "press" and r[1].mostly == "guard", "the bold one presses, the timid one guards")
	_ok("FT2", float(r[1].gap) > float(r[0].gap) + 0.3, "he waits farther off: %.2f m against %.2f" % [r[1].gap, r[0].gap])
	_ok("FT2", float(r[1].shield) > 0.7 and float(r[0].shield) < 0.3, "his shield is up %.0f%% of the time, the bold one's %.0f%%" % [r[1].shield * 100, r[0].shield * 100])
	_ok("FT2", int(r[0].blows) > int(r[1].blows), "the bold one strikes %d times, the timid one %d" % [r[0].blows, r[1].blows])
	_ok("FT2", float(r[0].lean) > float(r[1].lean) + 8.0, "and it shows: the bold one leans in by %.0f degrees more" % (float(r[0].lean) - float(r[1].lean)))
	FoeTemper.on = false
	var q := _pair()
	FoeTemper.on = true
	_ok("PF", absf(float(q[0].gap) - float(q[1].gap)) < 0.05 and absf(float(q[0].lean) - float(q[1].lean)) < 1.0 and int(q[0].blows) == int(q[1].blows),
		"planted: without tempers the two are one man (%.2f m and %.2f, %d blows and %d)" % [q[0].gap, q[1].gap, q[0].blows, q[1].blows])


func _beaten() -> void:
	for how: String in ["parry", "guard", "step"]:
		var a := _beat(BOLD, how)
		var b := _beat(TIMID, how)
		_ok("FT3", bool(a.won) and bool(b.won) and float(a.lost) <= 45.0 and float(b.lost) <= 45.0,
			"by %s: the bold one falls in %.0f s for %.0f health, the timid one in %.0f s for %.0f" % [how, a.secs, a.lost, b.secs, b.lost])
	var c := _beat(BOLD, "nothing")
	_ok("FT3", float(c.lost) > 60.0, "planted: one who only stands there loses %.0f health to the bold one in 30 s" % c.lost)


func _same_again() -> void:
	var seen: Array = []
	for w: int in [7, 7, 8]:
		var enc := _field(w)
		var men: Array = []
		for f: Dictionary in enc._fighters:
			men.append([f["id"], f["temper"].key, f["stance"]])
		var row: Array = []
		for i in 12:
			var o := _man(enc, "drawn_%d_%d" % [w, i], {}, Vector3(300 + i * 40, 0, 200), 900 + i)
			row.append([(o["temper"].traits as Dictionary).values(), o["stance"]])
		var f1 := _man(enc, "drawn", {}, Vector3(200, 0, 200), 77)
		seen.append([men, row, _watch(enc, f1, Vector3(200, 0, 203.5), 20.0).order])
		_clear(enc)
	_ok("FT4", str(seen[0]) == str(seen[1]), "built twice, the same world has the same men, the same stances and the same changes %s" % [seen[0][2]])
	_ok("FT4", str(seen[0][1]) != str(seen[2][1]), "planted: another world has other men")
	var one := FoeTemper.person_of({"id": "story_a_1234", "kind": "duelist", "person_seed": 5}, false, 7)
	var two := FoeTemper.person_of({"id": "story_a_9876", "kind": "duelist", "person_seed": 5}, false, 7)
	_ok("FT4", one == two, "met again under another number he is the same man")
	var told := FoeTemper.person_of({"id": "x", "kind": "chief", "person_seed": 5, "traits": [80, 0, 0, 0, 0, 0, 0, -40]}, false, 7)
	_ok("FT4", is_equal_approx(told.traits.bold, 0.8) and is_equal_approx(told.traits.hot, -0.4), "a man of the Chronicle has the Chronicle's traits")


func _events() -> void:
	var bold := FoeTemper.person_of({"id": "b", "traits": {"bold": 70, "hot": 60, "loyal": 60}}, false, 7)
	var timid := FoeTemper.person_of({"id": "t", "traits": {"bold": -60}}, false, 7)
	var lean := func(who: Dictionary, ev: Array, hp: float) -> float:
		var w := FoeTemper.weights(who, ev, hp)
		return float(w[&"press"]) / float(w[&"guard"])
	for ev: String in ["hurt", "friend_fell"]:
		var hp := 0.3 if ev == "hurt" else 1.0
		_ok("FT5", lean.call(bold, [ev], hp) > lean.call(bold, [], 1.0) and lean.call(timid, [ev], hp) < lean.call(timid, [], 1.0),
			"%s: the hot man comes on harder (%.2f to %.2f), the timid one draws back (%.2f to %.2f)" % [ev, lean.call(bold, [], 1.0), lean.call(bold, [ev], hp),
			lean.call(timid, [], 1.0), lean.call(timid, [ev], hp)])
	_ok("FT5", lean.call(timid, ["outnumbered"], 1.0) < lean.call(timid, [], 1.0), "outnumbered the timid one draws back")
	var g0 := FoeTemper.weights(timid, [], 1.0)
	var g1 := FoeTemper.weights(timid, ["guard_up"], 1.0)
	_ok("FT5", float(g1[&"flow"]) + float(g1[&"press"]) > float(g0[&"flow"]) + float(g0[&"press"]) and float(g1[&"guard"]) == float(g0[&"guard"]), "against a guard that is always up nobody goes on waiting")
	# In the fight itself.
	var enc := _field()
	var f := _man(enc, "man", TIMID)
	var pal := _man(enc, "pal", TIMID, Vector3(203, 0, 197), 56)
	var hero := Vector3(200, 0, 203.5)
	_watch(enc, f, hero, 5.0)
	var got := {}
	for what: String in ["hurt", "friend_fell", "guard_up"]:
		var n := int(f["stance_n"])
		match what:
			"hurt":
				f["hp"] = 25.0
			"friend_fell":
				enc._apply_damage_to_target(pal, {"raw_damage": 500.0})
			"guard_up":
				f["player_blocks"] = 2
		var t := 0.0
		while t < 6.0 and not (f["stance_events"] as Array).has(what):
			enc.tick_encounters(DT, hero, what == "guard_up", false, false)
			t += DT if String(f["state"]) == "chase" else 0.0
		got[what] = [(f["stance_events"] as Array).has(what), int(f["stance_n"]) > n, snappedf(t, 0.1)]
	_ok("FT5", got.values().all(func(v: Array) -> bool: return v[0] and v[1] and v[2] <= 2.0), "in the fight he thinks again when it happens, not at his next turn %s" % [got])
	_clear(enc)


func _telegraphs() -> void:
	var shortest := INF
	var usual := INF
	var counter := INF
	var enc := _field()
	var f := _man(enc, "man", TIMID)
	var hero := Vector3(200, 0, 201.9)
	var was := ""
	var t := 0.0
	while t < 60.0:
		var c := bool(f.get("counter", false))
		f["hp"] = f["max_hp"]
		if t > 2.0 and bool(f["blocking"]) and fmod(t, 1.5) < DT:
			_cut(enc, f, hero, 6.0)
			c = bool(f.get("counter", false))
		enc.tick_encounters(DT, hero, false, false, false)
		t += DT
		if String(f["state"]) == "windup" and was != "windup":
			if c:
				counter = minf(counter, float(f["windup_sec"]))
			else:
				usual = minf(usual, float(f["windup_sec"]))
		was = String(f["state"])
	shortest = enc.min_windup_played_s
	_clear(enc)
	_ok("FT6", shortest >= 0.40 and shortest < 10.0, "the shortest wind-up played is %.2f s" % shortest)
	_ok("FT6", counter < usual and counter >= 0.40, "after a blow held on the shield the answer comes sooner (%.2f s for %.2f), never under 0.40" % [counter, usual])
	enc = _field()
	f = _man(enc, "man", BOLD)
	var r := _watch(enc, f, Vector3(200, 0, 203.0), 60.0)
	_ok("FT7", float(r.blown) >= 2.0 and int(r.begun_blown) == 0, "in a minute the presser stands blown for %.1f s and begins %d blows in it" % [r.blown, r.begun_blown])
	FoeTemper.wear(f, &"press")
	f["blown_t"] = 1.0
	f["state"] = "chase"
	enc.tick_encounters(DT, Vector3(200, 0, 203.0), false, false, false)
	_ok("FT7", not bool(f["blocking"]) and not (enc._fighter_overlay(f) as Dictionary).is_empty(), "and it is seen: bent, his guard down")
	# what the opening is worth, against the same blow on the same man with his wind
	var cut := func(blown: float) -> Dictionary:
		f["hp"] = f["max_hp"]
		f["poise"] = 1000.0
		f["blocking"] = false
		f["blown_t"] = blown
		f["state"] = "chase"
		var res := _cut(enc, f, Vector3(200, 0, 201.9), 12.0)
		return {"hurt": float(res.get("damage", 0.0)), "poise": 1000.0 - float(f["poise"])}
	var fresh: Dictionary = cut.call(0.0)
	var open: Dictionary = cut.call(1.0)
	_ok("FT13", float(open.hurt) > float(fresh.hurt) * 1.2 and float(open.poise) > float(fresh.poise) * 1.8, "a blow on him out of breath does more: %s against %s" % [open, fresh])
	f["fighting"] = true
	f["blown_t"] = DT * 0.5
	(f["actor"] as EncounterActor).vitals.stamina = 20.0
	FoeTemper.look(f, DT, enc.sim_time, true, [], [])
	var vt := (f["actor"] as EncounterActor).vitals
	_ok("FT13", vt.stamina >= vt.max_stamina * (float(FoeTemper._part("wind").breath_gives) - 0.01), "after it he has breath again: %.0f of %.0f" % [vt.stamina, vt.max_stamina])
	_clear(enc)
	var spells := {}
	for how: String in ["easy", "normal", "brutal"]:
		enc = _field()
		enc.set_meta(JourneyKnobs.META, {"combat.difficulty": how})
		f = _man(enc, "man", BOLD)
		spells[how] = snappedf(float(_watch(enc, f, Vector3(200, 0, 203.0), 180.0).blown), 0.1)
		_clear(enc)
	_ok("FT13", float(spells.easy) > float(spells.brutal) and float(spells.brutal) > 0.0, "an easy journey's foes are out of breath oftener than a brutal one's: seconds in three minutes %s" % [spells])


## The guarder with his shield up before a live hero.
func _shielded() -> Array:
	var enc := _field()
	var f := _man(enc, "man", TIMID)
	f["cooldown_t"] = 30.0
	for i in 60:
		enc.tick_encounters(DT, Vector3(200, 0, 201.7), false, false, false)
	f["blocking"] = true
	return [enc, f]


func _opened() -> void:
	var q := _shielded()
	var hero := Vector3(200, 0, 201.7)
	var light := _cut(q[0], q[1], hero)
	_ok("FT8", bool(light.get("blocked", false)) and String(q[1]["state"]) != "staggered", "a light blow is caught on the shield")
	var heavy := _cut(q[0], q[1], hero, 30.0, true)
	_ok("FT8", bool(heavy.get("guard_broken", false)), "a heavy one opens him")
	_clear(q[0])
	q = _shielded()
	var n := 0
	while n < 30:
		n += 1
		q[1]["blocking"] = true
		if bool(_cut(q[0], q[1], hero, 18.0).get("guard_broken", false)):
			break
		q[1]["hp"] = q[1]["max_hp"]
		q[1]["poise"] = q[1]["max_poise"]
		q[1]["cooldown_t"] = 30.0
		for i in 48:
			q[0].tick_encounters(DT, hero, false, false, false)
	_ok("FT8", n >= 4 and n <= 15, "blow after blow on the shield, the %dth goes through" % n)
	_clear(q[0])
	for shoves: bool in [true, false]:
		q = _shielded()
		var enc: ValleyCombatEncounters = q[0]
		var f: Dictionary = q[1]
		var mat := StandardMaterial3D.new()
		var a := RigWorld.spawn_actor(enc, (f["pos"] as Vector3) + Vector3(0, 0, 1.5), PI, mat, mat, GearLayers.hero_desc(&"soldier"), &"blade")
		a.slot = 0
		if shoves:
			a._shove()
		var opened := false
		for i in 40:
			a.fsm.tick(DT)
			enc.set_player_targets([{"slot": 0, "actor": a}])
			f["cooldown_t"] = 30.0
			enc.tick_encounters(DT, a.global_position, false, false, false)
			opened = opened or String(f["state"]) == "staggered"
		_ok("FT8", opened == shoves, "a shove throws his guard open" if shoves else "planted: without the shove it stays shut")
		a.queue_free()
		_clear(enc)
	# As it is played: he walks up to a guarder who backs away from him, and shoves.
	q = _shielded()
	var walker := RigWorld.spawn_actor(q[0], Vector3(200, 0, 203.5), PI, StandardMaterial3D.new(), StandardMaterial3D.new(), GearLayers.hero_desc(&"soldier"), &"blade")
	walker.slot = 0
	var secs := 0.0
	var open := false
	while secs < 6.0 and not open:
		var way := ((q[1]["pos"] as Vector3) - walker.global_position) * Vector3(1, 0, 1)
		walker.rotation.y = atan2(way.x, way.z)
		if walker.fsm.state != ActionFSM.State.SHOVE:
			walker.global_position += way.normalized() * RigActor.WALK * DT
			if way.length() < 1.6:
				walker._shove()
		walker.fsm.tick(DT)
		q[1]["cooldown_t"] = 30.0
		(q[0] as ValleyCombatEncounters).set_player_targets([{"slot": 0, "actor": walker}])
		(q[0] as ValleyCombatEncounters).tick_encounters(DT, walker.global_position, false, false, false)
		secs += DT
		open = String(q[1]["state"]) == "staggered"
	_ok("FT8", open, "walked up to and shoved, he is open after %.1f s" % secs)
	walker.queue_free()
	_clear(q[0])


func _four() -> void:
	print("      foe                    health lost a second        seconds he lives")
	for id: String in FOUR:
		var sum := {"dps": [0.0, 0.0], "life": [0.0, 0.0]}
		for w: int in [1, 7, 42]:
			for k in 2:
				var m := _measure(id, w, k == 1)
				sum.dps[k] += float(m.dps) / 3.0
				sum.life[k] += float(m.life) / 3.0
		var hit := float(sum.dps[1]) / maxf(float(sum.dps[0]), 0.01)
		var lives := float(sum.life[1]) / maxf(float(sum.life[0]), 0.01)
		print("      %-22s before %5.2f after %5.2f   before %5.1f after %5.1f" % [id, sum.dps[0], sum.dps[1], sum.life[0], sum.life[1]])
		_ok("FT9", hit <= 1.15 and hit >= 0.6 and lives >= 0.65 and lives <= 1.4 and hit * lives <= 1.25 and float(sum.dps[0]) > 0.3, "%s hits x%.2f and lives x%.2f" % [id, hit, lives])


func _breast() -> void:
	var got := {}
	for how: String in ["staggered", "blown", "windup"]:
		var enc := _field()
		var f := _man(enc, "breast", {})
		var hero := Vector3(200, 0, 203.5)
		var nearest := 9.0
		for i in 90:
			if how == "staggered":
				f["state"] = how
				f["stagger_t"] = 1.0
			elif how == "blown":
				f["blown_t"] = 1.0
			hero = hero.move_toward((f["pos"] as Vector3) * Vector3(1, 0, 1) + Vector3(0, hero.y, 0), 2.6 * DT)
			enc.tick_encounters(DT, hero, false, false, false)
			nearest = minf(nearest, _flat(f["pos"], hero))
		got[how] = snappedf(nearest, 0.01)
		_clear(enc)
	_ok("FT15", got.values().all(func(d: float) -> bool: return d >= 0.7), "a hero who walks at him for a second and a half never stands in him: nearest %s m" % got)
	_ok("FT15", ValleyCombatEncounters.give_ground(Vector3(0, 0, 1.0), Vector3.ZERO, DT) == Vector3.ZERO, "one who stands clear is not pushed")


func _dungeon() -> void:
	var got := {}
	for uid in range(1, 60):
		var rec := {"id": "o%d" % uid, "uid": uid, "species": "bandit", "pace": 1.0, "windup_s": 0.6, "recover_s": 0.8, "max_poise": 40.0, "poise": 40.0}
		var ai := MonsterAI.new(7, uid, {"stats": {"damage": 20.0}}, null)
		FoeTemper.settle(rec, ai, "buckler", false, 7)
		got[rec.stance] = {"pace": rec.pace, "rest": rec.recover_s, "windup": rec.windup_s, "damage": ai.species_data.stats.damage}
	print("      ", got)
	_ok("FT10", got.has(&"press") and got.has(&"guard") and float(got[&"press"].pace) > float(got[&"guard"].pace) and float(got[&"press"].rest) < float(got[&"guard"].rest)
		and float(got[&"press"].damage) > float(got[&"guard"].damage) and got.values().all(func(g: Dictionary) -> bool: return float(g.windup) >= 0.6), "among sixty bandits below ground some press and some guard, and none winds up faster")
	var rests := {}
	for k: float in [0.75, 1.0, 2.0]:
		var one := {"id": "o1", "recover_s": 0.8, "temper": {}, "reel_kind": "", "reel_t": 0.0}
		var n := 0
		while FoeTemper.spent(one, float(n) * 2.0, k) <= 0.0 and n < 30:
			n += 1
		rests[k] = n + 1
	var slow := {"id": "o1", "recover_s": 0.8, "temper": {}}
	var never := true
	for i in 12:
		never = never and FoeTemper.spent(slow, float(i) * 9.0, 1.0) <= 0.0
	_ok("FT14", rests == {0.75: 3, 1.0: 4, 2.0: 8} and never, "below ground he stands out of breath after so many blows on end, by the journey: %s; with a pause between them never" % [rests])
	_ok("FT14", FoeTemper.tires({"recover_s": 0.8, "temper": {}}, 1.7) and FoeTemper.tires({"recover_s": 0.8}, 2.6) and not FoeTemper.tires({"recover_s": 0.8}, 0.9)
		and not FoeTemper.tires({"recover_s": 0.8, "db_boss": "x"}, 3.0), "armed people and big beasts tire; a wolf, a rat and a boss do not")
	FoeTemper.on = false
	var plain := {"id": "o1", "uid": 1, "species": "bandit", "pace": 1.0, "windup_s": 0.6, "recover_s": 0.8, "max_poise": 40.0, "poise": 40.0}
	FoeTemper.settle(plain, MonsterAI.new(7, 1, {"stats": {"damage": 20.0}}, null), "", false, 7)
	FoeTemper.on = true
	_ok("PF", not plain.has("stance") and float(plain.pace) == 1.0, "planted: without tempers he is as he was")

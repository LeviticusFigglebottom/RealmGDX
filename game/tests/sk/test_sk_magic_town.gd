extends SceneTree
## Cloud SK magic, live from New Journey (sk_magic_journey.gd): a spell as defence inside the town (MagicLaw.defending),
## and Sanctity mending the player's war band (SpellField._mend). Keys through Input, cards by their buttons.
## Seeded, said here: Elements and Mysteries at 12, the purse at 400, Sanctity, the Mantle and the Wall known (learning is
## test_sk_magic_core / _places); the hour is ten; the toll-takers are put ahead on the road as test_sk_magic_foes does it (the draw of
## what waits there is test_wild_encounters_journey's), 64 m from the square, where the road's own draw puts them before
## one who comes home by it (26 m ahead of him, from 85 m out), their number moved on to one without a
## caster. Everything after is played: E, "Fight them", and he runs back into the town with them behind him, inside their own leash (40 m). His health is kept up (not
## during the mending) and his Will filled before a cast; once MD1 is told and a sword of his is hurt, the toll-takers who
## still live are put down by the encounters' own damage path (more Flame among the cottages burns them: that is arson, and
## the watch comes in the middle; one who fled comes back). He walks as LifeJourney walks: the body stepped over the ground.
##   MD0  New Journey; three spells written by the cards, two swords hired at the yard's card, told to hold a little way in
##   MD1  toll-takers on him inside the town, before eyes: Flame at them is defence: no warning, no deed, no bounty
##        Fault: law.defence_m=0
##   MD2  they lie dead; the same Flame from the same place, before eyes, with nobody on him: a warning, then a charge
##        Fault: law.defence_m=0 leaves it green (it is MD1's planted side); law.harmful_schools=[] fails it
##        (run last: the watch comes to one who is charged)
##   MD3  a sword hurt in that fight, following him as the band walks: his Sanctity Mantle mends them both; a Flame
##        Mantle's wait does not. Fault: bodies.schools.sanctity.mend.aura, or mend.aura_m (it reached 2.4 m: nobody)
##   MD4  the Sanctity Wall's ground mends the hurt sword who stands on it, and not one who stands off it
##        (the same sword; where the Mantle left him near whole the test takes 30 of his health first)
##        Fault: bodies.schools.sanctity.mend.ward
## SK_MAGIC_FAULT=<path>[=<json>] plants one (sk_magic_journey.gd plant).
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_town.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const W2 := preload("res://tests/sk/sk_magic_walk.gd")
const TOLL_M := 64.0

var checks := 0
var fails := 0
var v: LivingValley
var slot := 0
var keep_well := false
var edge := Vector3.ZERO          # where his swords hold and he turns on them, inside the town
var camp := Vector3.ZERO          # where they stood
var stood := Vector3.INF          # where he cast at them
var trail: Array[Vector3] = []    # the road between, from the edge out


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1100.0).timeout.connect(func() -> void:
		print("FAIL watchdog: past 1100 s")
		quit(2))
	process_frame.connect(func() -> void:
		if keep_well and is_instance_valid(v) and is_instance_valid(v.player_actor) and not v.player_actor.is_down():
			v.player_actor.vitals.hp = maxf(v.player_actor.vitals.hp, v.player_actor.vitals.max_hp * 0.8))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	keep_well = false
	await LJ.finish(self, j)
	print("sk_magic_town: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 5 else 0)


func ml() -> ValleyMagicLife:
	return ValleyMagicLife.of(v)


func here() -> Vector3:
	return v.player_actor.global_position


func deeds() -> int:
	return v.session.deeds.log.filter(func(r: Dictionary) -> bool: return String(r.get("kind", "")) == "IllegalCasting").size()


## Who would see a bolt leave his hand here, by the game's own rule (and no farther than a bolt is seen).
func eyes_now() -> int:
	return _eyes(here())


func _eyes(feet: Vector3) -> int:
	var dl: ValleyDeeds = v.session.deeds
	dl.ensure()
	dl.sync()
	var dp := v._deeds_presenter()
	var at := feet + Vector3(0.0, 1.3, 0.0)
	return CrimeWitness.witnesses(dl.store, dl.join_slot(slot), 0, at, MagicLaw.eyes(dp.observers(), at, 25.0), dp._los).size()


func band() -> WarBand:
	return ValleyWarBand.of(v).band()


func body(m: Dictionary) -> RigActor:
	return ValleyWarBand.of(v).body_of(slot, String(m["id"])).get("actor") as RigActor


func toll() -> Array:
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	var out: Array = []
	for id: Variant in wild.live_of(slot).get("fighters", []):
		var f: Dictionary = v.combat_encounters._targets_by_id.get(String(id), {})
		if not f.is_empty() and bool(f.alive) and String(f.state) != "flee":
			out.append(f)
	return out


func nearest(foes: Array) -> Dictionary:
	var best := {}
	for f: Dictionary in foes:
		if best.is_empty() or (f.pos as Vector3).distance_to(here()) < (best.pos as Vector3).distance_to(here()):
			best = f
	return best


func _secs(s: float, each := Callable()) -> void:
	var t0 := v.combat_encounters.sim_time
	var wall := Time.get_ticks_msec()
	while v.combat_encounters.sim_time - t0 < s and Time.get_ticks_msec() - wall < int(s * 6000.0) + 5000:
		if each.is_valid():
			each.call()
		await process_frame


## Inside the town and inside their leash, the place where the most would see him now, by the game's own rule (INF: none
## anywhere there). It is asked over again, not waited for: within the hour the same person at the same place notices or does not.
func _seen_place() -> Vector3:
	var best := Vector3.INF
	var most := 0.0
	for ix in range(-8, 9):
		for iz in range(-8, 9):
			var q := LJ.ground(v, edge + Vector3(ix * 3.0, 0.0, iz * 3.0))
			if q.distance_to(camp) > 38.5 or not MagicLaw.in_town(v, q) or MagicLaw.in_yard(v, q):
				continue
			var n := _eyes(q)
			if n > 0 and n - q.distance_to(here()) * 0.01 > most:
				most = n - q.distance_to(here()) * 0.01
				best = q
	return best


## The road whose stretch inside the town has the most people who could see him.
func _pick_road(wild: WildEncounters) -> String:
	var obs: Array = v._deeds_presenter().observers()
	var best := ""
	var most := -1
	var roads := wild.roads(v)
	for id: String in roads:
		var r: Dictionary = roads[id]
		var out_s := -1.0
		var s := float(r.s0)
		while s < float(r.s1) - 4.0:
			if wild._road_xz(r, s).length() >= TOLL_M:
				out_s = s
				break
			s += 1.0
		if out_s < 0.0:
			continue
		var c := wild._road_xz(r, out_s)
		var way: Array[Vector3] = [LJ.ground(v, Vector3(c.x, 0.0, c.y))]
		while s > float(r.s0) + 1.0:
			s -= 1.0
			var p := wild._road_xz(r, s)
			if p.distance_to(c) > 37.0:            # they follow no farther than 40 m from where they stood
				break
			way.append(LJ.ground(v, Vector3(p.x, 0.0, p.y)))
		var e := way[way.size() - 1]
		if not MagicLaw.in_town(v, e) or MagicLaw.in_yard(v, e):
			continue
		var n := obs.filter(func(o: Dictionary) -> bool: return (o["pos"] as Vector3).distance_to(e) < 25.0).size()
		print("INFO road %s: toll at %s, edge %s (%.0f m from the square), %d people near at %.1f h" % [id, c, e, Vector2(e.x, e.z).length(), n, WildEncounters.hour_of(v)])
		if n > most:
			most = n
			best = id
			camp = way[0]
			edge = e
			way.reverse()
			trail = way
	return best


func _hire() -> int:
	var wb := ValleyWarBand.of(v)
	await LJ.walk_to(self, v, wb._yard_pos(), 0.6)
	for a in 12:                                  # the rail has other uses too: a step aside until the muster has the key
		if wb.near_muster(slot):
			break
		await LJ.walk_to(self, v, wb._yard_pos() + Vector3(cos(TAU * a / 12.0), 0.0, sin(TAU * a / 12.0)) * 1.6, 0.0)
		await J.frames(self, 3)
	await J.press(self, &"interact")
	await J.choose(self, v, "hire:yard_sword")
	await J.choose(self, v, "hire:yard_sword")
	await J.press(self, &"dialogue_close")
	await J.press(self, &"ui_cancel")
	await J.frames(self, 10)
	return band().living(slot).size()


## Toll-takers on the road out, spoken with and fought. Their ids.
func _meet(wild: WildEncounters, road: String) -> int:
	if not wild.live_of(slot).is_empty():
		wild._clear(v, slot)
	var fs: Dictionary = (WildEncounterDirector.doc().kinds as Dictionary).highwaymen.fighters
	var sd := WildEncounters._seed(v.session)
	var st := WildEncounterLog.of(v.session).slot(slot)
	var id := int(st["seq"])
	while not FoeCaster.on_road(fs, 4, wild._fights_before(v, slot), sd, id, {}).is_empty():
		id += 1
	st["seq"] = id
	var place := wild.place_info(v, camp)
	var e := wild._make(v, "highwaymen", wild.read_world(v, place), place, {}, 9001, WildEncounters.now_min(v), camp)
	wild._live[slot] = e
	print("INFO toll-takers on %s at %s" % [road, e["pos"]])
	await LJ.walk_to(self, v, e["pos"], 1.6)
	await J.press(self, &"interact")
	await J.choose(self, v, "fight")
	return (wild.live_of(slot).get("fighters", []) as Array).size()


## The readied Flame at what `at` says, once Will is there; the law's word on it. {} when no bolt left his hand.
func _flame(at: Callable) -> Dictionary:
	if not await J.staff(self, v) or not await J.ready(self, v, "Flame"):
		return {}
	J.fill(v)
	await J.look(self, v, at.call())
	ml().last_law = {}
	var r := await J.cast(self, v, 4000)
	return ml().last_law.duplicate() if bool(r.get("ok", false)) else {}


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_town")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("MD0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	await J.frames(self, 10)
	J.plant()
	slot = v.local_slot
	J.grant(v, 12, 400, ["sanctity"], ["aura", "ward"])
	await J.write(self, v, [["sanctity", "aura"], ["heat", "aura"], ["sanctity", "ward"]])
	var names: Array = ValleyMagicLife.craft(v).bridge().spellbook_of(slot).map(func(r: Dictionary) -> String: return ValleyMagicLife.spell_name(r))
	v.ai_director.set_hour(10.0)                   # (the town at work: past five hardly anybody is left by the roads to see him)
	await _secs(4.0)
	var hired := await _hire()
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	var road := _pick_road(wild)
	await LJ.walk_to(self, v, edge, 0.0)
	await _secs(6.0)
	await J.press(self, &"warband_hold")
	await _secs(2.0)
	var law := ValleyLaw.of(v.session)
	_gate("MD0", names.size() == 3 and hired == 2 and road != "" and band().order_of(slot) == "hold" and MagicLaw.in_town(v, here()) and law.bounty(slot) == 0,
		"three spells written, two swords hired and holding on the road into the town", "%s, hired %d, order %s, edge %s of %s" % [names, hired, band().order_of(slot), edge, road])
	if hired < 1 or road == "":
		await _end(j)
		return
	var hours: Array[float] = [11.0, 12.0, 13.0, 14.0, 15.0]      # whether somebody notices is drawn by the hour: an hour in which one can
	while _seen_place() == Vector3.INF and not hours.is_empty():
		v.ai_director.set_hour(hours.pop_front())
		await _secs(4.0)
	print("INFO from %.1f h somebody can see him there: %s" % [WildEncounters.hour_of(v), _seen_place()])
	await _defence(wild, road, law)
	await _mends()                                 # (before the charge: the watch would come to him in the middle of it)
	await _alone(law)
	await _end(j)


# ------------------------------------------------------------------ MD1

func _defence(wild: WildEncounters, road: String, law: ValleyLaw) -> void:
	keep_well = true
	var n := await _meet(wild, road)
	for i in range(trail.size() - 1, -1, -3):      # back down the road to where his swords stand
		await LJ.walk_to(self, v, trail[i], 0.0)
	await LJ.walk_to(self, v, edge, 0.0)
	var got: Array = []
	var saw := 0
	var closest := INF
	var waits := 0
	var turned := 0
	var t0 := v.combat_encounters.sim_time
	while v.combat_encounters.sim_time - t0 < 120.0 and (got.size() < 2 or saw == 0) and not toll().is_empty():
		for t: Dictionary in toll():               # (the test keeps them on their feet until the law has had its say)
			t["hp"] = t["max_hp"]
		var f := nearest(toll())
		var d := (f.pos as Vector3).distance_to(here())
		if d > 14.0:
			await _secs(0.3)
			continue
		if saw == 0 and eyes_now() == 0:           # they follow him to where people are
			var q := _seen_place()
			if waits % 10 == 0:
				print("INFO nobody sees him at %s (%.1f h): %d about, going to %s; nearest foe %.1f m, %s" % [here(), WildEncounters.hour_of(v),
					v._deeds_presenter().observers().filter(func(o: Dictionary) -> bool: return (o["pos"] as Vector3).distance_to(here()) < 30.0).size(), q, d, f.state])
			waits += 1
			if q != Vector3.INF:
				await LJ.walk_to(self, v, q, 0.0)
				await _secs(0.5)
				continue
			if got.size() >= 2:                    # both are cast; one of them has to be seen, so a third waits for eyes
				await _secs(0.5)
				continue
		if d < 3.4:                                # a bolt, not a touch (a touch of flame is no crime at all)
			var away := (here() - (f.pos as Vector3))
			away.y = 0.0
			for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.2, -2.2]:      # not past their leash: they would turn for home
				var q := here() + away.normalized().rotated(Vector3.UP, turn) * 4.0
				if W2.flat(q, camp) < 37.0 and MagicLaw.in_town(v, q):
					await LJ.walk_to(self, v, q, 0.0)
					break
		var eyes := eyes_now()
		var on_him := MagicLaw.defending(v, slot, here())
		var r := await _flame(func() -> Vector3: return (f.pos as Vector3) + Vector3(0.0, 1.0, 0.0))
		print("INFO cast at %s, %.1f m off, eyes %d, a foe on him %s: %s" % [f.id, d, eyes, on_him, r])
		var after_him := toll().any(func(x: Dictionary) -> bool: return bool(x.aggro) and String(x.state) != "return")
		if not after_him:                          # (their own record says it: he had walked home; not a defence, not counted)
			print("INFO they had turned for home (%s, %.1f m from their place): not counted" % [f.state, W2.flat(here(), camp)])
			turned += 1
			continue
		if String(r.get("crime", "")) == "unlicensed":
			got.append(String(r.what))
			stood = here()
			saw += eyes
			closest = minf(closest, d)
	_gate("MD1", n >= 2 and got.size() >= 2 and saw > 0 and got.all(func(w: String) -> bool: return w == "defence") and MagicLaw.in_town(v, here())
		and not ValleyMagicLife.craft(v).warned(slot) and deeds() == 0 and law.bounty(slot) == 0,
		"Flame at the toll-takers on him in the town is defence", "%d of them; the law said %s before %d eyes, %.1f m off, %.0f m from the square; bounty %d" % [n, got, saw, closest, Vector2(here().x, here().z).length(), law.bounty(slot)])
	# his swords fight on until one of them is hurt and on his feet; then the test puts down whoever still lives
	t0 = v.combat_encounters.sim_time
	while v.combat_encounters.sim_time - t0 < 60.0 and not toll().is_empty() and (_worst().is_empty() or float(_worst().hurt) < 20.0):
		await _secs(0.3)
	for id: Variant in wild.live_of(slot).get("fighters", []):
		var f: Dictionary = v.combat_encounters._targets_by_id.get(String(id), {})
		if not f.is_empty() and bool(f.alive):
			v.combat_encounters._apply_damage_to_target(f, {"raw_damage": 2000.0, "source": "spell_tick", "hit_stop_ms": 0, "attacker_slot": slot})
	await _secs(1.0)
	print("INFO the fight: %d toll-takers left, swords %s, deeds %s, bounty %d" % [toll().size(), band().living(slot).map(func(m: Dictionary) -> String: return "%s %.0f/%.0f" % [m.name, body(m).hp, m.max_hp]),
		v.session.deeds.log.map(func(r: Dictionary) -> String: return String(r.get("kind", ""))), law.bounty(slot)])
	keep_well = false


## The most hurt of his swords who is on his feet: {m, hurt}.
func _worst() -> Dictionary:
	var out := {}
	for m: Dictionary in band().living(slot):
		var a := body(m)
		if a == null or a.is_down():
			continue
		var hurt := a.vitals.max_hp - a.vitals.hp
		if hurt > 0.5 and (out.is_empty() or hurt > float(out.hurt)):
			out = {"m": m, "hurt": hurt}
	return out


# ------------------------------------------------------------------ MD2

func _alone(law: ValleyLaw) -> void:
	if stood != Vector3.INF:
		await LJ.walk_to(self, v, stood, 0.0)
	await _secs(4.0)
	var foe_near := MagicLaw.defending(v, slot, here())
	var said: Array = []
	var t0 := Time.get_ticks_msec()
	while said.size() < 2 and Time.get_ticks_msec() - t0 < 150000:
		if eyes_now() == 0:
			var q := _seen_place()
			if Time.get_ticks_msec() - t0 > 15000 and q != Vector3.INF:
				await LJ.walk_to(self, v, q, 0.0)
			await _secs(0.5)
			continue
		var out := here() + (camp - edge).normalized() * 12.0 + Vector3(0.0, 7.0, 0.0)
		var r := await _flame(func() -> Vector3: return out)
		if String(r.get("what", "")) in ["warned", "charged", "defence"]:
			said.append(String(r.what))
		print("INFO alone: %s" % [r])
	_gate("MD2", not foe_near and said == ["warned", "charged"] and deeds() == 1 and law.bounty(slot) > 0,
		"the same Flame there with nobody on him is warned, then charged", "%s, bounty %d" % [said, law.bounty(slot)])


# ------------------------------------------------------------------ MD3, MD4

func _hp(m: Dictionary) -> float:
	return body(m).vitals.hp


func _mends() -> void:
	var w := _worst()
	var t0 := Time.get_ticks_msec()
	while w.is_empty() and Time.get_ticks_msec() - t0 < 40000:      # one who went down gets up again, hurt
		await _secs(1.0)
		w = _worst()
	if w.is_empty():
		_gate("MD3", false, "a sword of his was hurt in the fight", "living %s" % [band().living(slot).size()])
		return
	var m: Dictionary = w.m
	var hero := v.player_actor
	await J.press(self, &"warband_follow")         # as they walk with him: behind him and to the side
	await LJ.walk_to(self, v, edge + (edge - camp).normalized() * 6.0, 0.0)
	await _secs(5.0)
	hero.vitals.hp = minf(hero.vitals.hp, hero.vitals.max_hp - 40.0)
	var r_out := {}
	for school: String in ["Flame", "Sanctity"]:
		await J.staff(self, v)
		await J.ready(self, v, school + " Mantle")
		J.fill(v)
		var h0 := _hp(m)
		var me0 := hero.vitals.hp
		var reach := float((SpellField.school_rule("sanctity")["mend"] as Dictionary)["aura_m"])
		if SpellField._flat(body(m).global_position, here()) > reach - 0.6:      # where they come to a halt is the band's: he steps up to the hurt one, as a healer does
			await LJ.walk_to(self, v, body(m).global_position, reach - 1.2)
		var gap := SpellField._flat(body(m).global_position, here())
		var c := await J.cast(self, v, 4000)
		await _secs(7.5)
		r_out[school] = [bool(c.get("ok", false)), _hp(m) - h0, hero.vitals.hp - me0, gap]
	var f: Array = r_out.Flame
	var s: Array = r_out.Sanctity
	_gate("MD3", f[0] and s[0] and absf(float(f[1])) < 0.5 and float(s[1]) >= minf(20.0, float(w.hurt) - 0.5) and float(s[2]) > 15.0,
		"his Sanctity Mantle mends the hurt sword who follows him and himself; a Flame Mantle nobody",
		"%s was %.0f down; [cast, sword, self, metres off] Flame %s, Sanctity %s" % [m.name, w.hurt, f, s])

	# ---- the wall: hallowed ground
	await J.press(self, &"warband_hold")
	await _secs(5.0)                               # he walks to his place in the line, where the shout was
	var was := Vector3.INF
	for _i in 20:
		await _secs(0.5)
		if body(m).global_position.distance_to(was) < 0.05:
			break
		was = body(m).global_position
	if body(m).vitals.max_hp - body(m).vitals.hp < 20.0:      # mended by the Mantle: hurt again as the fight hurt him
		body(m).vitals.hp = body(m).vitals.max_hp - 30.0
		print("INFO %s was near whole again: 30 down by the test" % m.name)
	var field := SpellField.of(v)
	var up: Array = []
	var before := 0.0
	var c4 := {}
	var trace: Array = []
	var on := 0.0
	var off_m := INF
	for _try in 4:                                 # again when he has stepped out of where it falls
		await LJ.walk_to(self, v, body(m).global_position, 1.8)
		await J.staff(self, v)
		await J.ready(self, v, "Sanctity Wall")
		J.fill(v)
		await J.look(self, v, body(m).global_position + Vector3(0.0, 0.1, 0.0))
		before = _hp(m)
		c4 = await J.cast(self, v, 4000)
		up = field._standing(field.bridge(), "ward").slice(-1)     # (in the world: one laid by a cottage is kept in that site's own metres)
		if up.is_empty() or SpellField._flat(body(m).global_position, up[0].pos) >= 1.3:
			print("INFO it fell at %s, he stands at %s" % [up[0].pos if not up.is_empty() else "-", body(m).global_position])
			continue
		trace.clear()
		for _i in 10:
			await _secs(0.5)
			trace.append("%.1f m %.0f" % [SpellField._flat(body(m).global_position, up[0].pos), _hp(m)])
		on = _hp(m) - before
		off_m = SpellField._flat(body(m).global_position, up[0].pos)
		if off_m <= 1.6:                           # (he has stayed on it: a sword of the band shifts his feet now and then)
			break
		print("INFO he stepped off it: %s" % [trace])
	print("INFO the wall of site '%s' at %s, he at %s; the sword: %s" % [up[0].site_id if not up.is_empty() else "-", up[0].pos if not up.is_empty() else "-", here(), trace])
	# away from it: he calls the sword after him, and the ground mends him no more
	await J.press(self, &"warband_follow")
	await LJ.walk_to(self, v, here() + (edge - camp).normalized() * 9.0, 0.0)
	await _secs(4.0)
	body(m).vitals.hp = minf(body(m).vitals.hp, body(m).vitals.max_hp - 10.0)
	before = _hp(m)
	await _secs(4.0)
	var off := _hp(m) - before
	var away := SpellField._flat(body(m).global_position, up[0].pos) if not up.is_empty() else 0.0
	_gate("MD4", bool(c4.get("ok", false)) and up.size() == 1 and off_m <= 1.6 and on >= 9.0 and off < 0.5 and away > 2.0 and not field._standing(field.bridge(), "ward").is_empty(),
		"the hallowed ground mends the sword who stands on it, not one who left it", "%s %.1f m from its middle: +%.1f in 5 s; %.1f m off: %+.1f in 4 s" % [m.name, off_m, on, away, off])

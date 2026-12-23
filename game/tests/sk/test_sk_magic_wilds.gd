extends SceneTree
## Cloud SK magic, live from New Journey with the wide country on (REALM_REGION=1, set here): his spells at a wild lair
## (WildMonsters, WildBestiary), reached on foot along the region's roads (sk_magic_walk.gd: the move key, the camera
## turned; where a fence or a trunk holds the body LifeJourney's stepping takes it on, counted).
## Seeded, said here: Elements and Mysteries at 12, the purse at 400, Frost, Rot, the Fan and the Dart known (learning is
## test_sk_magic_core / _places); the hour set to ten in the forenoon when he comes to the lair; his Will filled before a
## cast and his health kept up; each of the first three gates begins with its creature whole, and the others of the lair
## held off; the one he kills is not touched otherwise.
##   MW0  New Journey with the country on; two spells written; on foot to a lair, where its keepers stand
##   MW1  Flame flies from the staff at one of them: hurt, alight, and it burns on. Fault: bodies.statuses.burning
##   MW2  the Frost Fan close up: hurt and chilled, and it goes at half its pace. Fault: bodies.statuses.chilled
##   MW3  the Rot Dart: its hide eaten (the same Flame bites deeper) and its arm weak. Fault: bodies.schools.rot
##   MW4  killed by his spells: the kill is his (planted: another slot's count and pack are untouched), what it carried is
##        in his pack or purse, and the lair remembers its dead when he has gone away and come back. Fault: WildMonsters._drop not keeping `slain`
##   MW5  the engine said no error in all of it
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_wilds.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const W := preload("res://tests/sk/sk_magic_walk.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley
var w: W
var field: SpellField
var slot := 0
var keep_well := false
var hits: Array[Dictionary] = []


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	AudioServer.set_bus_mute(0, true)
	create_timer(1400.0).timeout.connect(func() -> void:
		print("FAIL watchdog: past 1400 s")
		quit(2))
	process_frame.connect(func() -> void:
		if keep_well and is_instance_valid(v) and is_instance_valid(v.player_actor) and not v.player_actor.is_down():
			v.player_actor.vitals.hp = v.player_actor.vitals.max_hp)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	keep_well = false
	await LJ.finish(self, j)
	print("sk_magic_wilds: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 6 else 0)


func here() -> Vector3:
	return v.player_actor.global_position


## The nearest lair whose keepers a fire can take hold of and who do not sleep the day away in the ground.
func _pick() -> Dictionary:
	var wm: WildMonsters = v.world.wild_monsters
	var out: Array = []
	for cx in range(-7, 8):
		for cz in range(-7, 8):
			var pl := wm.plan(cx, cz)
			if pl.is_empty() or bool(pl.night_only) or String(pl.size) in ["tiny", "huge", "colossal"]:
				continue
			var m: Dictionary = wm._data().resolve_species(String(pl.species)).get("matter", {})
			var immune := false
			for word: String in ["heat", "cold", "rot"]:
				if float((m.get("resist", {}) as Dictionary).get(word, 1.0)) < 0.5:
					immune = true
			if not immune:
				out.append(pl)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.at as Vector2).length() < (b.at as Vector2).length())
	for pl: Dictionary in out.slice(0, 4):
		print("INFO lair %s x%d (%s) at %s, %.0f m from the square" % [pl.species, pl.n, pl.lair, pl.at, (pl.at as Vector2).length()])
	return out[0] if not out.is_empty() else {}


func _alive(b: WildBestiary) -> Array:
	return b.occupants.filter(func(r: Dictionary) -> bool: return bool(r.alive))


func _near(b: WildBestiary) -> Dictionary:
	var best := {}
	for r: Dictionary in _alive(b):
		if best.is_empty() or b.cell_to_world(r.cell).distance_to(here()) < b.cell_to_world(best.cell).distance_to(here()):
			best = r
	return best


func _hp(r: Dictionary) -> float:
	return (r.ai as MonsterAI).hp


func _line(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [v.player_actor.get_rid()]
	var hit := v.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit.position as Vector3).distance_to(to) < 0.5


## Walks to where no trunk or bank stands between him (his staff, and his eyes over his shoulder) and it, `m` metres off,
## the nearest such place to where he is now, not one he has tried.
func _stand(b: WildBestiary, r: Dictionary, m: float, tried: Array) -> void:
	var at := b.cell_to_world(r.cell)
	var mid := at + Vector3(0.0, b._height_of(r) * 0.55, 0.0)
	var best := Vector3.INF
	for k in 24:
		var way := Vector3(cos(TAU * k / 24.0), 0.0, sin(TAU * k / 24.0))
		var q := LJ.ground(v, at + way * m)
		if absf(q.y - at.y) > 1.6 or not v.world.is_walkable(q) or tried.any(func(x: Vector3) -> bool: return x.distance_to(q) < 1.5):
			continue
		if not _line(q + Vector3(0.0, 1.3, 0.0), mid) or not _line(q + way * 1.6 + Vector3(0.0, 1.9, 0.0), mid):
			continue
		if best == Vector3.INF or q.distance_to(here()) < best.distance_to(here()):
			best = q
	if best == Vector3.INF:
		best = LJ.ground(v, at + (here() - at).normalized() * m)
	tried.append(best)
	await LJ.walk_to(self, v, best, 0.0)


## Comes to `lo`..`hi` metres of it on his own feet with a clear line, then readies the spell and casts at it. His
## spell's own blow on it (the first), or {}.
func _cast(b: WildBestiary, r: Dictionary, spell: String, lo: float, hi: float) -> Dictionary:
	var tried: Array = []
	if not await J.staff(self, v) or not await J.ready(self, v, spell):
		print("INFO no %s in his hand" % spell)
		return {}
	for _try in 8:
		if not bool(r.alive):
			return {}
		await _stand(b, r, (lo + hi) * 0.5, tried)
		J.fill(v)
		await J.look(self, v, b.cell_to_world(r.cell) + Vector3(0.0, b._height_of(r) * 0.55, 0.0))
		if v.player_ctrl.is_locked() and v.player_ctrl.lock.target_id != String(r.id):
			await J.press(self, &"lock_on")
		if not v.player_ctrl.is_locked():          # he keeps it before him, as a player fights
			await J.press(self, &"lock_on")
			await J.frames(self, 6)
		hits.clear()
		await J.cast(self, v, 4000)
		var end := Time.get_ticks_msec() + 2500
		while Time.get_ticks_msec() < end:
			for h: Dictionary in hits:
				if String(h.target_id) == String(r.id) and String(h.source) in [SpellField.SRC_HIT, SpellField.SRC_SPREAD]:
					# A known bolt to the head hurts half as much again (RangedArrowProjectile): said here, so two bolts compare.
					var shot_now: Variant = v.last_projectile_fired.get("projectile")
					var info: Dictionary = (shot_now as RangedArrowProjectile).last_hit_info if spell == "Flame" and is_instance_valid(shot_now) else {}
					# What the body took of the bolt: a head shot and how long the staff was charged are not the hide's doing.
					if not info.is_empty():
						var arrow := shot_now as RangedArrowProjectile
						h["body_raw"] = float(h.raw_damage) / maxf(0.1, arrow.base_damage * (arrow.headshot_mult if bool(info.get("is_headshot", false)) else 1.0))
					return h
			await process_frame
		var shot := v._solve_shot(34.0, 0.0, 0.4)
		print("INFO %s missed %s at %.1f m (%s); locked %s, it stands %s (%s, r %.2f h %.2f), aim %s from %s, bolt met %s" % [spell, r.id, W.flat(b.cell_to_world(r.cell), here()), field.last.form,
			v.player_ctrl.lock.target_id, b.cell_to_world(r.cell), (r.ai as MonsterAI).state, float(r.radius), b._height_of(r), shot["aim_point"], shot["muzzle"],
			(v.last_projectile_fired.get("projectile") as RangedArrowProjectile).last_hit_info.get("position", "-") if is_instance_valid(v.last_projectile_fired.get("projectile")) else "-"])
	return {}


func _whole(r: Dictionary) -> void:
	(r.ai as MonsterAI).hp = (r.ai as MonsterAI).max_hp


## Holds the others off it (they are not the matter here).
func _alone(b: WildBestiary, r: Dictionary) -> void:
	for o: Dictionary in b.occupants:
		if o.id != r.id and bool(o.alive):
			o.reel_t = 60.0


func _secs(b: WildBestiary, s: float) -> void:
	var t0 := b.sim_time
	var end := Time.get_ticks_msec() + int(s * 6000.0) + 4000
	while is_instance_valid(b) and b.sim_time - t0 < s and Time.get_ticks_msec() < end:
		await process_frame


static func _pack(led: ItemLedger, s: int) -> Dictionary:
	if led == null or not led.is_slot_active(s):
		return {}
	var st := led.slot_state(s)
	var n := 0
	for c: Variant in (st.get("commodities", {}) as Dictionary).values():
		n += int((c as Dictionary).get("count", 0)) if c is Dictionary else 0
	return {"coin": int(st.get("coin", 0)), "goods": n, "items": led.list_items(s).size()}


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_wilds", "hybrid", 1)
	v = j.get("v")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_gate("MW0", false, "New Journey boots with the country on", String(j.get("error", "")))
		await _end(j)
		return
	await J.frames(self, 10)
	J.plant()
	slot = v.local_slot
	J.grant(v, 12, 400, ["cold", "rot"], ["cone"])
	await J.write(self, v, [["cold", "cone"], ["rot", "bolt"]])
	field = SpellField.of(v)
	w = W.new(self, j, "sk_magic_wilds")
	var pl := _pick()
	if pl.is_empty():
		_gate("MW0", false, "a lair in the country")
		await _end(j)
		return
	keep_well = true
	v.session.set_weather_mode("clear")            # (a wet hide takes less of a flame: test_sk_magic_rain is about that)
	var wm: WildMonsters = v.world.wild_monsters
	var home: Vector2 = pl.at
	var left := await w.to_place(home, 24.0)
	v.ai_director.set_hour(10.0)
	var b: WildBestiary = null
	var t0 := Time.get_ticks_msec()
	while b == null and Time.get_ticks_msec() - t0 < 30000:
		await J.frames(self, 10)
		b = wm.lairs.get(int(pl.id), null) as WildBestiary
	_gate("MW0", b != null and _alive(b).size() == int(pl.n) and v._valley_spells().spells_of(slot).size() >= 5 and int(w.p.how["tp"]) == 0,
		"on foot from Belorgard to a lair and its keepers", "%d x %s, %.0f m off; walked %s" % [_alive(b).size() if b != null else 0, pl.species, left, w.p.how])
	if b == null:
		await _end(j)
		return
	b.combat_hit.connect(func(h: Dictionary) -> void: hits.append(h.duplicate()))
	await _flame(b)
	await _frost(b)
	await _rot(b)
	await _kill(b, wm, int(pl.id), home)
	_gate("MW5", w.p.trap.count == 0, "no error in all of it", "%d %s" % [w.p.trap.count, w.p.trap.lines.slice(0, 3)])
	await _end(j)


func _flame(b: WildBestiary) -> void:
	var r := _near(b)
	_alone(b, r)
	_whole(r)
	var hp0 := _hp(r)
	var h := await _cast(b, r, "Flame", 7.0, 12.0)
	var after := _hp(r)
	var lit := false
	var t0 := b.sim_time
	while b.sim_time - t0 < 3.0 and bool(r.alive):
		lit = lit or field.has_status(String(r.id), "burning")
		await process_frame
	var ticks := hits.filter(func(x: Dictionary) -> bool: return String(x.source) == SpellField.SRC_TICK and String(x.target_id) == String(r.id)).size()
	_gate("MW1", not h.is_empty() and float(h.damage) > 5.0 and int(h.slot) == slot and lit and ticks >= 3 and _hp(r) < after,
		"Flame hurts one of them, and it burns on", "%s %.0f -> %.0f by the bolt (%s), alight %s, %d burns to %.0f" % [r.id, hp0, after, h.get("damage", "-"), lit, ticks, _hp(r)])


func _frost(b: WildBestiary) -> void:
	var r := _near(b)
	_alone(b, r)
	_whole(r)
	await _secs(b, 5.5)                            # what burns on it burns out
	_whole(r)
	var h := await _cast(b, r, "Frost Fan", 1.8, 3.2)
	var chilled := field.has_status(String(r.id), "chilled")
	var pace := float(r.get("sf_pace", 1.0))
	_gate("MW2", not h.is_empty() and float(h.damage) > 1.0 and chilled and is_equal_approx(pace, 0.5), "the Frost Fan hurts and slows it",
		"%s lost %s, %s, pace x%.2f" % [r.id, h.get("damage", "-"), field.statuses(String(r.id)), pace])


func _rot(b: WildBestiary) -> void:
	var r := _near(b)
	_whole(r)
	_alone(b, r)
	var bare := await _cast(b, r, "Flame", 7.0, 12.0)
	_whole(r)
	await _secs(b, 5.5)
	_whole(r)
	var rot := await _cast(b, r, "Rot Dart", 6.0, 12.0)
	var eaten := field.has_status(String(r.id), "rotted")
	var deal := float(r.get("sf_deal", 1.0))
	_whole(r)
	var again := await _cast(b, r, "Flame", 7.0, 12.0) if bool(r.alive) else {}
	print("INFO MW3 the sky: %s %d" % [v.session.weather_sim.weather_state, v.session.weather_sim.precipitation_bps])
	_gate("MW3", not rot.is_empty() and eaten and deal < 1.0 and float(again.get("body_raw", 0.0)) > float(bare.get("body_raw", 999.0)) * 1.15, "rot eats its hide and weakens its arm",
		"%s: of a Flame it took x%.2f before, x%.2f after; rot %s, arm x%.2f" % [r.id, bare.get("body_raw", 0.0), again.get("body_raw", 0.0), rot.get("damage", "-"), deal])


func _kill(b: WildBestiary, wm: WildMonsters, id: int, home: Vector2) -> void:
	var led: ItemLedger = v.session.m9_world.item_ledger
	var pack0 := _pack(led, slot)
	var other := 1 - slot
	var kills0 := int(b.kills_by_slot.get(slot, 0))
	var had := _alive(b).size()
	var r := _near(b)
	_alone(b, r)
	var n := 0
	while bool(r.alive) and n < 14:
		await _cast(b, r, "Flame" if n % 2 == 0 else "Storm", 6.0, 12.0)
		await _secs(b, 1.0)
		n += 1
	var dead := not bool(r.alive)
	var kills := int(b.kills_by_slot.get(slot, 0)) - kills0
	await J.frames(self, 30)
	var pack1 := _pack(led, slot)
	var loot: Array = b.loot_by_slot.get(slot, [])
	var worth: Dictionary = loot[-1] if not loot.is_empty() else {}
	var want := int(worth.get("coin_cp", 0)) + (worth.get("commodities", []) as Array).size() + (worth.get("items", []) as Array).size()
	var got := pack1.hash() != pack0.hash() if want > 0 else pack1.hash() == pack0.hash()
	var no_one := int(b.kills_by_slot.get(other, 0)) == 0 and not b.loot_by_slot.has(other) and int(r.get("hurt_by_slot", -1)) == slot
	# away until the lair is let go, and back
	var uid := int(r.uid)
	var dead_now := had - _alive(b).size()
	await w.across(home - home.normalized() * 245.0, 4.0)      # back toward Belorgard
	await J.frames(self, 60)
	var gone := not wm.lairs.has(id)
	await w.across(home, 24.0)
	var t0 := Time.get_ticks_msec()
	while not wm.lairs.has(id) and not wm.cleared.has(id) and Time.get_ticks_msec() - t0 < 30000:
		await J.frames(self, 10)
	var back := wm.lairs.get(id, null) as WildBestiary
	var still := bool(wm.cleared.get(id, false)) if back == null else back.occupants.any(func(o: Dictionary) -> bool: return int(o.uid) == uid and not bool(o.alive))
	_gate("MW4", dead and kills >= 1 and no_one and not worth.is_empty() and got and gone and still, "the kill is his, what it carried too, and the lair keeps its dead",
		"%s down after %d casts, %d fallen, kills of slot %d: %d; it carried %s; pack %s -> %s; let go %s, remembered %s" % [r.id, n, dead_now, slot, kills,
			"%d cp, %d goods, %d things" % [int(worth.get("coin_cp", 0)), (worth.get("commodities", []) as Array).size(), (worth.get("items", []) as Array).size()], pack0, pack1, gone, still])

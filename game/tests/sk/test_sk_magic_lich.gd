extends SceneTree
## Cloud SK magic, live from New Journey with the wide country on (REALM_REGION=1, set here; seed 1, whose country has a
## place where the bone lich lives): the lich reached on foot and his one spell met. No teleport to him: along the roads
## to the mouth by the move key (sk_magic_walk.gd: where a fence or a trunk holds the body LifeJourney's stepping takes it
## on, counted), the mouth and every stair by the interact key, each level on foot over its own floor, levers, keys and
## doors by the interact key.
## Seeded, said here: Elements and Mysteries at 12, the purse at 400, Stone, the Dart and the Wall known; his health kept
## up on the way and his Will filled before a cast (the dwellers of the levels are run past, not cleared); in the lich's
## room the hero is made whole before each of his casts, and the lich's health is held above his second phase, so that
## what is met is the spell and not the end of the fight.
##   ML0  New Journey with the country on; two spells written; on foot to the mouth
##   ML1  the mouth, the levels and the stairs down on foot to his level, and into his room: he wakes, casts, and it is
##        shown for a second and more (his line, the lock-on row)
##   ML2  one who stands takes it, once (the planted side of all below)
##   ML3  the walk key pressed as he commits: it flies past. Fault: foes.spells.cold_lance.speed_mps=80 and .commit_s=0
##   ML4  his own Stone Wall raised between them: it is turned. Fault: bodies.turns.solid=[]
##   ML5  his own Stone Dart breaks it in the lich's hand, and he reels. Fault: bodies.schools.earth.poise=0
##   ML6  the engine said no error on the way or in the fight. (It did, once a spell that met him: BossCaster._fly asked
##        for a meta that is only there in the unit test. Put back, this gate fails.)
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_lich.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const W := preload("res://tests/sk/sk_magic_walk.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const SEED := 1

var checks := 0
var fails := 0
var v: LivingValley
var w: W
var live: DbBossLive
var b: BossCaster
var keep_well := false
var shown := 0.0


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	AudioServer.set_bus_mute(0, true)
	create_timer(1750.0).timeout.connect(func() -> void:
		print("FAIL watchdog: past 1750 s")
		quit(2))
	process_frame.connect(func() -> void:
		if keep_well and is_instance_valid(v) and is_instance_valid(v.player_actor) and not v.player_actor.is_down():
			v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
			v.player_actor.vitals.stamina = v.player_actor.vitals.max_stamina)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	keep_well = false
	for a: StringName in [&"move_right", &"move_left", &"move_forward", &"sprint"]:
		Input.parse_input_event(LJ.action_event(a, false))
	await LJ.finish(self, j)
	print("sk_magic_lich: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 7 else 0)


func here() -> Vector3:
	return v.player_actor.global_position


## The mouth of the lich's place nearest Belorgard: {e, card, site}.
func _pick() -> Dictionary:
	var reader := ValleySiteDungeons.new(v.world)
	var best := {}
	for e: Dictionary in v.world.region.design.entrances:
		var site := reader.site_for_slot(int(e["slot"]))
		if site.is_empty():
			continue
		var c := DbBossBook.card(site.plan, site.near)
		if String(c.get("id", "")) == "bone_lich" and (best.is_empty() or (e.mouth as Vector2).length() < (best.e.mouth as Vector2).length()):
			best = {"e": e, "card": c, "site": site}
	return best


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_lich", "hybrid", SEED)
	v = j.get("v")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_gate("ML0", false, "New Journey boots with the country on", String(j.get("error", "")))
		await _end(j)
		return
	await J.frames(self, 10)
	J.plant()
	J.grant(v, 12, 400, ["earth"], ["ward"])
	await J.write(self, v, [["earth", "bolt"], ["earth", "ward"]])
	w = W.new(self, j, "sk_magic_lich")
	keep_well = true
	var t := _pick()
	if t.is_empty():
		_gate("ML0", false, "a place where the bone lich lives", "seed %d" % SEED)
		await _end(j)
		return
	var e: Dictionary = t.e
	var mouth: Vector2 = e.mouth
	print("INFO %s (%s), mouth slot %d at %s, %.0f m off, level %d of %d, room %s" % [t.card.name, t.site.plan.kind, int(e.slot), mouth, mouth.length(), int(t.card.level) + 1, (t.site.plan.levels as Array).size(), t.card.room])
	var out: Vector2 = e.get("out", (mouth - (e.pos as Vector2)).normalized())
	var clock := Time.get_ticks_msec()
	await w.to_place(mouth + out * 5.0, 1.5)
	await w.p.go(Vector3(mouth.x, 0.0, mouth.y), 0.8)
	for _i in 6:
		if String(v.interact_target().get("kind", "")) == "dungeon_mouth":
			break
		await w.p.go(Vector3(mouth.x, 0.0, mouth.y) - Vector3(out.x, 0.0, out.y) * (0.4 * _i), 0.3)
	var prompt := v.interact_prompt()
	_gate("ML0", String(v.interact_target().get("kind", "")) == "dungeon_mouth" and prompt.contains("Go down") and int(w.p.how["tp"]) == 0,
		"on foot from Belorgard to the mouth", "%.0f s, %s, '%s'" % [(Time.get_ticks_msec() - clock) / 1000.0, w.p.how, prompt.split("\n")[0]])
	await w.press_wait()
	var want := int(t.card.level)
	var in_it := w.slot_here() == int(e.slot)
	var down: bool = in_it and await w.down_to(want)
	live = w.sd().state(w.slot_here()).get("boss", null) as DbBossLive if down else null
	var room := String(t.card.room)
	var there := false
	if live != null:
		there = await w.into_room(room, 40, func() -> bool: return _woken(w))
		if not there and not live.engaged:
			there = await w.round_by_the_lock(want, room, func() -> bool: return _woken(w))
			live = w.sd().state(w.slot_here()).get("boss", live) as DbBossLive
		var t0 := Time.get_ticks_msec()
		while not live.engaged and Time.get_ticks_msec() - t0 < 4000:
			await process_frame
	if live == null or not live.engaged:
		_gate("ML1", false, "down to the lich on foot", "in %s, level %d of %d, room %s %s; %s" % [in_it, w.level() + 1, want + 1, w.sd().room_at(w.slot_here(), here()) if in_it else "-", there, w.how])
		await _end(j)
		return
	print("INFO in the lich's room at %s: %s; walked %s" % [here(), live.lines, w.how])
	await _wait_caster()
	await _meet()
	_gate("ML6", w.p.trap.count == 0, "no error on the way or in the fight", "%d %s" % [w.p.trap.count, w.p.trap.lines.slice(0, 3)])
	await _end(j)


# ------------------------------------------------------------------ in his room

func _rec() -> Dictionary:
	return live.boss_rec()


func _him() -> Vector3:
	return live.best.cell_to_world(_rec().cell)


func _wait_caster() -> void:
	var t0 := Time.get_ticks_msec()
	while b == null and Time.get_ticks_msec() - t0 < 5000:
		await process_frame
		b = live.get_meta(BossCaster.META, null) as BossCaster


## Each frame of the fight: the others held off (it is him he came for), his health above the second phase, eyes on him.
func _hold(face := true) -> void:
	var r := _rec()
	var ai: MonsterAI = r.ai
	ai.hp = maxf(ai.hp, ai.max_hp * 0.8)
	for o: Dictionary in live.best.occupants:
		if o.id != r.id and bool(o.alive):
			o.reel_t = maxf(float(o.reel_t), 3.0)
	if face:
		w.p.look_at(_him())


## Stands off from him by `m` metres where nothing is between them and the floor is his to walk to (on foot).
func _stand_off(m: float) -> void:
	var f := w.floor_now()
	var best := Vector3.INF
	var score := INF
	for k in 24:
		for far: float in [m, m - 1.0, m - 2.0]:
			var q := _him() + Vector3(cos(TAU * k / 24.0), 0.0, sin(TAU * k / 24.0)) * far
			var c := W._nearest_cell(f, w._cell(q), 3)
			if c.x < 0 or live.best.wall_between(Vector3(_rec().cell), live.best.world_to_cell(q)):
				continue
			if w.sd().room_at(w.slot_here(), q) != String(live.card.room):
				continue
			# room to step aside to the right of the line, too
			var side := (q - _him()).normalized().cross(Vector3.UP) * 1.6
			if W._nearest_cell(f, w._cell(q + side), 3).x < 0 or W._nearest_cell(f, w._cell(q - side), 3).x < 0:
				continue
			var s := q.distance_to(here()) + absf(far - m) * 4.0
			if s < score:
				score = s
				best = q
	if best != Vector3.INF:
		var pts := w.way(f, best, 0.4)
		await w.along(pts, func() -> bool:
			_hold(false)
			return false)


## Waits, whole and with his eyes on him, for the next spell to begin. True when it did.
func _next_cast(m: float) -> bool:
	var since := live.best.sim_time                # (he rests nine seconds between two, and closes in meanwhile)
	while live.best.sim_time - since < 45.0:
		keep_well = true
		await _stand_off(m)
		b.last = ""
		b.caster.will = b.caster.will_max
		b.caster.dry = false
		var begun := int(b.caster.stats.begun)
		var t0 := live.best.sim_time
		while live.best.sim_time - t0 < 16.0:
			_hold()
			if int(b.caster.stats.begun) > begun:
				return true
			var d := W.flat(_him(), here())
			if d < 2.6 or d > m + 5.0:
				break
			await process_frame
		await process_frame
	print("INFO he cast nothing in 45 s: %.1f m off, Will %.0f, casting %s, state %s, held %.1f, reels %.1f" % [W.flat(_him(), here()), b.caster.will, b.caster.casting, (_rec().ai as MonsterAI).state, float(_rec().hold_t), float(_rec().reel_t)])
	return false


## From the beginning of his wind-up to what came of it. `each`: called every frame with the seconds left before it
## flies (negative once it is in the air); returns true while it moves him itself.
func _through(each := Callable()) -> Dictionary:
	var hp0 := v.player_actor.hp
	keep_well = false
	var evs: Array = []
	var hear := func(e: Dictionary) -> void:
		if String(e.get("source", "")) == "enemy_spell":
			evs.append(e.duplicate())
	live.best.enemy_attack_resolved.connect(hear)
	shown = 0.0
	var other := 0.0
	var last_t := live.best.sim_time
	var t0 := last_t
	var hp := hp0
	while live.best.sim_time - t0 < 7.0 and b.last in ["", "flying"]:
		var now := live.best.sim_time
		for r: Dictionary in v._lock_on_candidates():
			if String(r.id) == live.boss_id and String(r.state) == "windup" and b.ends_at >= 0.0:
				shown += now - last_t
		last_t = now
		var busy := false
		if each.is_valid():
			busy = bool(each.call(b.ends_at - now if b.ends_at >= 0.0 else -1.0))
		_hold(not busy)
		if evs.is_empty():
			var lost := hp - v.player_actor.hp
			other += maxf(0.0, lost)
		hp = v.player_actor.hp
		await process_frame
	await J.frames(self, 3)
	live.best.enemy_attack_resolved.disconnect(hear)
	for a: StringName in [&"move_right", &"move_left"]:
		Input.parse_input_event(LJ.action_event(a, false))
	var out := {"last": b.last, "events": evs.size(), "result": String(evs[0].result) if not evs.is_empty() else "", "hp_lost": float(evs[0].hp_lost) if not evs.is_empty() else 0.0,
		"shown": snappedf(shown, 0.01), "far": snappedf(W.flat(_him(), here()), 0.1), "reel": String(_rec().get("reel_kind", "")), "reel_t": snappedf(float(_rec().reel_t), 0.01)}
	keep_well = true
	return out


## The lord of the level he is on now is awake (each level has its own record: one kept over a stair is freed).
func _woken(w: RefCounted) -> bool:
	var now := w.sd().state(w.slot_here()).get("boss", null) as DbBossLive if w.slot_here() >= 0 else null
	return now != null and now.engaged


func _meet() -> void:
	if b == null:
		_gate("ML1", false, "the lich casts", "no caster on him")
		return
	var began := await _next_cast(7.0)
	var line := String(live.lines[-1]) if not live.lines.is_empty() else ""
	var stood := await _through()
	_gate("ML1", w.how.stairs == w.level() + 2 * int(w.how.get("ups", 0)) and began and float(stood.shown) >= 1.0 and FoeCaster.word("tell", "cold").split("}")[1] in line,
		"every level on foot, into his room; he gathers his spell in the open", "level %d by %d stairs (%d of them up again), %d legs by the key, %d nudges, used %s; shown %.2f s, '%s'" % [w.level() + 1, w.how.stairs, int(w.how.get("ups", 0)), w.how.keys, w.how.nudged, w.how.used, stood.shown, line])
	for _i in 3:                                   # a blow of his staff before it can end it otherwise: the next one
		if stood.last == "hit" and int(stood.events) == 1:
			break
		print("INFO stood: %s" % [stood])
		if await _next_cast(7.0):
			stood = await _through()
	_gate("ML2", stood.last == "hit" and int(stood.events) == 1 and float(stood.hp_lost) > 8.0, "one who stands takes it, once", str(stood))

	var stepped := {}
	for _i in 3:
		if not await _next_cast(7.0):
			continue
		var key := [&""]
		stepped = await _through(func(left: float) -> bool:
			if left > 0.4:
				return false
			if key[0] == &"":
				key[0] = &"move_right"
				w.p.look_at(_him())
				Input.parse_input_event(LJ.action_event(&"move_right", true))
			return true)
		if stepped.last == "missed":
			break
		print("INFO stepped: %s" % [stepped])
	_gate("ML3", stepped.get("last", "") == "missed" and int(stepped.events) == 0, "stepped out of its line by the walk key, it flies past", str(stepped))

	var walled := {}
	for _i in 3:
		await J.staff(self, v)
		await J.ready(self, v, "Stone Wall")
		if not await _next_cast(7.0):
			continue
		J.fill(v)
		await J.look(self, v, _him() + Vector3(0.0, 0.6, 0.0))
		var c := await J.cast(self, v, 3000)
		var up := ValleyMagicLife.craft(v).bridge().standing("ward")
		walled = await _through()
		walled["wall"] = up.size()
		walled["cast"] = c.get("ok", c.get("why", "-"))
		ValleyMagicLife.craft(v).bridge()._wards.clear()
		await J.frames(self, 20)
		if walled.last == "turned":
			break
		print("INFO walled: %s" % [walled])
	_gate("ML4", walled.get("last", "") == "turned" and int(walled.wall) >= 1 and float(walled.hp_lost) == 0.0, "his Stone Wall between them turns it", str(walled))

	var broke := {}
	for _i in 3:
		await J.staff(self, v)
		await J.ready(self, v, "Stone Dart")
		if not await _next_cast(7.0):
			continue
		J.fill(v)
		_rec().poise = _rec().max_poise
		await J.look(self, v, _him() + Vector3(0.0, 1.1, 0.0))
		var n0 := int(b.caster.stats.broken)
		var c := await J.cast(self, v, 3000)
		broke = await _through()
		broke["cast"] = c.get("ok", c.get("why", "-"))
		broke["broken"] = int(b.caster.stats.broken) - n0
		if broke.last == "broken":
			break
		print("INFO broke: %s" % [broke])
	_gate("ML5", broke.get("last", "") == "broken" and int(broke.broken) == 1 and int(broke.events) == 0 and String(broke.reel) == "staggered", "his Stone Dart breaks it in the lich's hand, and he reels", str(broke))

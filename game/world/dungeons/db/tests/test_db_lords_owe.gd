extends SceneTree
## A lord who cannot be hurt until he has shown his part's own move is never kept from it, and says so meanwhile; no roof falls into the
## stun it gave (LordEvent, docs/cloud/db/LORDS_THREE.md). Over every lord with an owed move, every part of his fight:
##   OW1 chest to chest, in a corner, behind a piece of his hall and from its far end (an archer) he shows it in at most MOST_S after he has had enough
##   OW2 a blow that does nothing to him is told as one: turned (a spark, its sound), no health, no shaking, and once in words
##   OW3 with no room to run he makes some by a sweep that has its sign and throws back
##   OW5 the queen by the edge of her quay can be slain as well as spared
##   OW6 whatever falls or burns in any boss's room is seen where it does its harm, and can be left at a walk from its middle in the time it gives
##   OW4 a broken pillar: first its roof, then his stun; none comes down within reach of him while he stands stunned; every roof is said
## Args after "--": only=<lord id>.

const SLOT := 7
const S := 0.0625
const MOST_S := 7.0
const LORDS := ["pillar_troll", "smuggler_queen", "roost_dragon"]
const Troll := preload("res://world/dungeons/db/tests/test_db_lord_event.gd")
const Sluice := preload("res://world/dungeons/db/tests/test_db_lord_sluice.gd")
const Roost := preload("res://world/dungeons/db/tests/test_db_lord_roost.gd")

var passes := 0
var fails := 0
var world: DelveBotWorld
var vs: ValleySession
var hero: RigActor
var plan: Dictionary
var n := 0
var pin := Callable()


func _ok(c: bool, what: String, more := "") -> void:
	passes += int(c)
	fails += int(not c)
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if more == "" else " -- " + more])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _run() -> void:
	vs = DelveBotRun.boot("")
	world = DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	for lord: String in LORDS:
		var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("only="))
		if not only.is_empty() and String(only[0]) != "only=" + lord:
			continue
		plan = Troll.troll_place("ow") if lord == "pillar_troll" else (Sluice.sluice_place("ow") if lord == "smuggler_queen" else Roost.roost_place("ow"))
		if plan.is_empty():
			_ok(false, "%s: a place with his hall" % lord)
			continue
		_shows_it(lord)
		_turned(lord)
		if lord == "smuggler_queen":
			_hangs_and_can_die()
		if lord == "pillar_troll":
			_makes_room()
			_roof_first()
			_walked_out_of()
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


## He stands in part `part` of his fight, its sign over, his health as the part begins.
func _in_part(part: int) -> DbBossLive:
	n += 1
	plan.site_id = "ow_%d" % n
	world.set_sites([{site_id = plan.site_id, plan = plan, slot = SLOT}])
	world.site_dungeons.unmount(SLOT)
	world.mount(SLOT, int(plan.mission.boss.level))
	var bl := world.site_dungeons.state(SLOT).get("boss") as DbBossLive
	if hero == null:
		var bot := DelveBot.new(world, String(plan.site_id), "steady", DelveBotRun.config(), {}, 7)
		bot._spawn_hero()
		hero = bot.hero
		hero.process_mode = Node.PROCESS_MODE_DISABLED
	bl.engaged = true
	var rec := bl.boss_rec()
	if bl.event is LordRoost:
		(bl.event as LordRoost)._fights(rec)
	bl.event._free()
	rec.awake = true
	var mid := bl.best.world_to_cell(bl._centre_world())
	var at := bl.best.paths.roomy(mid, bl.best._wide(rec))
	rec.cell = at if at.is_finite() else mid
	hero.global_position = bl.best.cell_to_world((rec.cell as Vector3) + Vector3(40, 0, 0))
	pin = Callable()
	_tick(bl, 0.1)
	if part > 0:
		var ai := rec.ai as MonsterAI
		ai.hp = ai.max_hp * (float((bl.fight.phases()[part] as Dictionary).at) - 0.001)
		bl._phases(bl.fight.on_hp(ai.hp / ai.max_hp), 0)
		bl.turns_until = -1.0
		rec.reel_t = 0.0
		if not bl.event._tearing.is_empty():
			bl.event._tearing = {}
			rec["db_seated"] = false
			rec["in_hand"] = "pillar"
	return bl


func _tick(bl: DbBossLive, secs: float, each := Callable()) -> void:
	for i in int(secs * 30.0):
		hero.vitals.hp = hero.vitals.max_hp
		if pin.is_valid():
			hero.global_position = pin.call()
		bl.best.tick_combat(1.0 / 30.0, [{slot = 0, actor = hero, untouchable = false, gait = "walk"}])
		bl.step()
		if each.is_valid() and bool(each.call()):
			return


func _strike(bl: DbBossLive, source := "melee") -> Dictionary:
	return bl.best._damage_occupant(bl.boss_rec(), 1.0e6, "cut", 0, Vector3.FORWARD, 0, source)


## Where the hero keeps to, whatever the lord does: `how` "chest", "corner" (he in one, the hero before him), "behind" (a piece between them).
func _keep(bl: DbBossLive, how: String) -> void:
	var rec := bl.boss_rec()
	var near := (float(rec.radius) + 0.55) / S
	var mid := bl.best.world_to_cell(bl._centre_world())
	if how == "corner":
		var far := Vector3.INF
		var w := bl.best._wide(rec)
		for k in range(200, 20, -6):
			var c := mid + Vector3(k, 0, k) * 0.7
			if bl.event.in_hall(c) and bl.best.paths.room_at(c, w):
				far = c
				break
		if far.is_finite():
			rec.cell = far
			bl.event._inside = far
	if how == "far":                                  # an archer, who keeps to the end of the hall that is farthest from him
		var ends: Array = []
		for k: Vector3 in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
			for d in range(200, 60, -8):
				var c := mid + k * d * 0.7
				if bl.event.in_hall(c) and bl.best.paths.room_at(c):
					ends.append(c)
					break
		pin = func() -> Vector3:
			var best_at := mid
			for c: Vector3 in ends:
				if c.distance_to(rec.cell as Vector3) > best_at.distance_to(rec.cell as Vector3):
					best_at = c
			return bl.best.cell_to_world(best_at)
		return
	if how == "behind":
		var id := ""
		for x: String in bl.event.pieces.standing():
			if String((bl.event.pieces.specs[x] as Dictionary).kind) in ["pillar", "stone", "quay"]:
				id = x
				break
		if id != "":
			var m := bl.event._middle(id)
			var out := ((m - mid) * Vector3(1, 0, 1)).normalized()
			rec.cell = bl.best.paths.roomy(m - out * (near + 20.0), bl.best._wide(rec))
			pin = func() -> Vector3:
				var to := (m - (rec.cell as Vector3)) * Vector3(1, 0, 1)
				return bl.best.cell_to_world(m + (to.normalized() if to.length() > 1.0 else out) * 26.0)
			return
	pin = func() -> Vector3:
		var to := (mid - (rec.cell as Vector3)) * Vector3(1, 0, 1)
		return bl.best.cell_to_world(Vector3((rec.cell as Vector3).x, float(bl.event.pieces._floor), (rec.cell as Vector3).z) + (to.normalized() if to.length() > 1.0 else Vector3(1, 0, 0)) * near)


## [the longest time from his having had enough to his move, how often it was shown, was he let off]
func _measured(part: int, how: String) -> Array:
	var bl := _in_part(part)
	var ev := bl.event
	_keep(bl, how)
	var got := {most = 0.0, since = -1.0, shown = 0, off = false}
	var own := String(bl.fight.phase_row().own)
	var step := [0]
	_tick(bl, 40.0, func() -> bool:
		step[0] += 1
		if bl.fight.phase != part or not ev.owes() or bl.finished:
			got.off = ev._let_off and not (own == "pass" and ev._shown_own == 0 and bool((ev as LordRoost).mode == "ground"))
			if float(got.since) >= 0.0:
				got.most = maxf(got.most, bl.best.sim_time - float(got.since))
			got.shown = maxi(got.shown, 2)
			return true
		if int(step[0]) % 9 == 0:
			_strike(bl, "arrow" if how == "far" else "melee")
		if ev._shown_own > int(got.shown):
			got.shown = ev._shown_own
			if float(got.since) >= 0.0:
				got.most = maxf(got.most, bl.best.sim_time - float(got.since))
			got.since = -1.0
		if ev._at_floor < 0.0 and float(got.since) >= 0.0:            # (he can be hurt again: stunned at a pillar he is open)
			got.most = maxf(got.most, bl.best.sim_time - float(got.since))
			got.since = -1.0
		if float(got.since) < 0.0 and ev._at_floor >= 0.0:
			got.since = bl.best.sim_time
		return false)
	if float(got.since) >= 0.0 and int(got.shown) < 2:
		got.most = INF
	return [snappedf(got.most, 0.1), got.shown, got.off]


func _shows_it(lord: String) -> void:
	for how: String in ["chest", "corner", "behind", "far"]:
		var seen: Array = []
		for part in 3:
			seen.append(_measured(part, how))
		_ok(seen.all(func(r: Array) -> bool: return float(r[0]) <= MOST_S and int(r[1]) >= 2 and not bool(r[2])),
			"OW1 %s, %s: in every part he shows what he owes within %.0f s" % [lord, how, MOST_S], str(seen))
	if lord == "pillar_troll":
		LordEvent.planted_kept_from_it = true
		var worst := 0.0
		for how: String in ["chest", "corner", "behind"]:
			worst = maxf(worst, float(_measured(1, how)[0]))
		LordEvent.planted_kept_from_it = false
		_ok(worst > MOST_S, "OW1 planted: one who waits for room is found", "%.1f s" % worst)


func _turned(lord: String) -> void:
	var bl := _in_part(0)
	_tick(bl, 0.1)
	var first := _strike(bl)
	_tick(bl, 0.1)
	bl.lines.clear()
	var hp := (bl.boss_rec().ai as MonsterAI).hp
	var poise := float(bl.boss_rec().poise)
	var next := bl.best._damage_occupant(bl.boss_rec(), 40.0, "cut", 0, Vector3.FORWARD, 0, "melee", 18.0)
	var words := DbBossBook.line(bl.card, "hall/turns_blows")
	_ok(not bool(first.blocked) and float(first.damage) > 1.0 and bool(next.blocked) and float(next.damage) == 0.0 and (bl.boss_rec().ai as MonsterAI).hp == hp
		and float(bl.boss_rec().poise) >= poise and String(next.impact_material) in ["stone", "metal"] and words != "" and bl.lines.count(words) == 1,
		"OW2 %s: the blow that hurts is a hit; the one that does nothing is turned, and it is said why" % lord, "%s, then %s on %s" % [first.damage, next.damage, next.impact_material])
	_strike(bl)
	_ok(bl.lines.count(words) == 1, "OW2 %s: and that is said once" % lord)


## OW5: she hangs by the quay only when she owes nothing more, and there a blow slays her.
func _hangs_and_can_die() -> void:
	var bl := _in_part(2)
	_keep(bl, "chest")
	var got := {owing = false, hung = false}
	var i := [0]
	_tick(bl, 60.0, func() -> bool:
		i[0] += 1
		var hangs := LordEvent.clip_of(bl.boss_rec()) == "hangs"
		got.owing = got.owing or hangs and bl.event.owes()
		got.hung = got.hung or hangs
		if hangs:
			return true
		var ai := bl.boss_rec().ai as MonsterAI
		if int(i[0]) % 9 == 0 and (bl.event.owes() or ai.hp > ai.max_hp * 0.15):
			bl.best._damage_occupant(bl.boss_rec(), 1.0e6 if bl.event.owes() else 1.0, "cut", 0, Vector3.FORWARD, 0, "melee")
		return false)
	_strike(bl)
	_ok(got.hung and not got.owing and not bool(bl.boss_rec().alive), "OW5 she hangs by the quay when she owes nothing more, and there a blow slays her", str(got))


func _makes_room() -> void:
	var bl := _in_part(1)
	_keep(bl, "chest")
	var ev := bl.event
	var got := {sign = 0.0, shoved = 0.0}
	hero._pending_knock = Vector3.ZERO
	_tick(bl, 12.0, func() -> bool:
		_strike(bl)
		if ev._forced and ev._made_room:
			got.sign = maxf(got.sign, float(bl.boss_rec().hold_t))
		got.shoved = maxf(got.shoved, hero._pending_knock.length())
		return ev.charging == "run")
	var words := DbBossBook.line(bl.card, "hall/makes_room")
	_ok(float(got.sign) > 0.55 and float(got.shoved) > 3.0 and ev.charging == "run" and words != "" and bl.lines.has(words), "OW3 chest to chest he sweeps, with its sign, throws the man back, and runs", str(got))
	hero._pending_knock = Vector3.ZERO


func _roof_first() -> void:
	for fault: bool in [true, false]:
		LordEvent.planted_roof_on_his_stun = fault
		var bl := _in_part(0)
		var ev := bl.event
		var rec := bl.boss_rec()
		var ids: Array = ev.pieces.standing()
		var into := 0
		var told := 0
		var open: Array = []
		var pays := [false]
		var words := DbBossBook.line(bl.card, "hall/breaks")
		for i in 2:
			var id := String(ids[i])
			ev.pieces.state[id] = "cracked"
			var m := ev._middle(id)
			var mid := bl.best.world_to_cell(bl._centre_world())
			rec.cell = bl.best.paths.roomy(m + ((mid - m) * Vector3(1, 0, 1)).normalized() * 36.0, bl.best._wide(rec))
			hero.global_position = bl.best.cell_to_world(mid)
			rec.reel_t = 0.0
			bl.lines.clear()
			# another one has been loose for a while, over the same spot: it may not come down on whoever has him
			if i == 1:
				ev.pieces.falls.append({id = String(ids[3]), key = "loose", from = bl.best.sim_time + 1.0, at = bl.best.sim_time + 2.4, heap = false, his = false, roof = ev.pieces._rect((ev.pieces.specs[id] as Dictionary).roof)})
			ev._break(rec, id, "stroke")
			told += int(bl.lines.has(words))
			var was := [ev.pieces.falls.size()]
			var stood := [0.0, 0]
			var before := [false]                     # (as he was before this step: the roof that ends it is not to be counted by what it does)
			_tick(bl, 7.0, func() -> bool:
				var left := ev.pieces.falls.filter(func(f: Dictionary) -> bool: return LordPieces._gap(f.roof as Array, rec.cell as Vector3) < ev._reach(rec)).size()
				var stunned := bool(before[0])
				before[0] = float(rec.reel_t) > 0.1 and (bl.best.sim_time < ev._held_until or String(rec.reel_kind) == "staggered")
				if left < int(was[0]) and float(stood[0]) > 0.2 and stunned:      # (it came down while he stood there for the hero)
					stood[1] += 1
				was[0] = left
				if i == 0 and float(stood[0]) > 0.5 and not bool(pays[0]):      # (what he earned must be worth a blow)
					var hp := (rec.ai as MonsterAI).hp
					bl.best._damage_occupant(rec, 10.0, "crush", 0, Vector3.FORWARD, 0, "melee")
					pays[0] = (rec.ai as MonsterAI).hp < hp - 1.0
				if float(rec.reel_t) > 0.0 and ev._roof_over == "" and bl.best.sim_time < ev._held_until:
					stood[0] += 1.0 / 30.0
				return not bool(rec.alive))
			into += int(stood[1])
			open.append(snappedf(stood[0], 0.1))
			(rec.ai as MonsterAI).hp = (rec.ai as MonsterAI).max_hp
		if fault:
			_ok(into > 0, "OW4 planted: a roof that falls into his stun is found", "%d, open %s" % [into, open])
		else:
			_ok(into == 0 and open.all(func(s: float) -> bool: return s >= 1.6), "OW4 first the roof, then his stun, and no other falls within reach of him while it lasts", "%d fell into it, open %s s" % [into, open])
			_ok(bool(pays[0]), "OW4 and a blow into his stun counts, whatever he still owes")
			_ok(told == 2, "OW4 every roof is said, not the first alone", "%d of 2" % told)
	LordEvent.planted_roof_on_his_stun = false


const DRAWN_WALK_MPS := 2.4                # a man with his weapon drawn, slower than RigActor.WALK
const NOTICES_S := 0.33

## Is there a way at a walk from `at` out of every one of `spots` [{inside: Callable(point) -> bool, lands (s from its sign)}] before it lands?
func _can_leave(at: Vector2, spots: Array) -> bool:
	for a in 32:
		var d := Vector2.from_angle(TAU * a / 32.0)
		if spots.all(func(s: Dictionary) -> bool: return not (s.inside as Callable).call(at + d * DRAWN_WALK_MPS * maxf(0.0, float(s.lands) - NOTICES_S))):
			return true
	return false


func _walked_out_of() -> void:
	# the roofs of a lord's hall, broken and torn
	var bad: Array = []
	var n_stones := 0
	for ev_name: String in ["stroke", "tear"]:
		for id: String in ["p0", "p1", "p2", "p3"]:
			var bl := _in_part(0)
			var ev := bl.event
			var m := ev._middle(id)
			var mid := bl.best.world_to_cell(bl._centre_world())
			bl.boss_rec().cell = bl.best.paths.roomy(m + ((mid - m) * Vector3(1, 0, 1)).normalized() * 36.0, bl.best._wide(bl.boss_rec()))
			hero.global_position = bl.best.cell_to_world(m + ((m - mid) * Vector3(1, 0, 1)).normalized() * 40.0)
			ev.pieces.state[id] = "cracked" if ev_name == "stroke" else "whole"
			ev._break(bl.boss_rec(), id, ev_name)
			var list: Array = ev.pieces.falls.filter(func(f: Dictionary) -> bool: return not bool(f.his))
			n_stones += list.size()
			if list.size() < 4:
				bad.append("%s %s: %d stones" % [ev_name, id, list.size()])
			for f: Dictionary in list:
				var sq: Array = f.roof
				var spots: Array = list.map(func(g: Dictionary) -> Dictionary: return {lands = float(g.at) - float(f.from), inside = func(p: Vector2) -> bool: return LordEvent._under(Vector3(p.x / S, 0, p.y / S), g.roof)})
				if not _can_leave(Vector2(sq[0] + sq[1]) * 0.5 * S, spots):
					bad.append("%s %s: a stone at %s" % [ev_name, id, sq])
	_ok(bad.is_empty() and n_stones > 30, "OW6 every stone of a roof can be left at a walk", "%d stones; %s" % [n_stones, bad])
	var slab := [Vector2i(0, 0), Vector2i(198, 198)]
	_ok(not _can_leave(Vector2(99, 99) * S, [{lands = 1.6, inside = func(p: Vector2) -> bool: return LordEvent._under(Vector3(p.x / S, 0, p.y / S), slab)}]), "OW6 planted: a quarter of the hall in one slab is found")
	# the rooms of all the others: what their rules say, wherever the spots fall
	var R: Dictionary = DbBossBook.rules().room
	var rng := SiteRng.new(4131, 77)
	var shut := 0
	for kind: String in ["collapse", "fire"]:
		var row: Dictionary = R[kind]
		for i in 200:
			var pts: Array = DbBossFight.spots(Vector3.ZERO, int(row.get("stones", row.get("patches", 3))), row.ring_m, rng)
			var spots: Array = pts.map(func(p: Vector3) -> Dictionary: return {lands = float(row.warn_s), inside = func(q: Vector2) -> bool: return q.distance_to(Vector2(p.x, p.z)) <= float(row.radius_m)})
			for p: Vector3 in pts:
				shut += int(not _can_leave(Vector2(p.x, p.z), spots))
	_ok(shut == 0, "OW6 and every stone and every fire of any boss's room", "%d of 1200 shut in" % shut)
	# the stones his club throws up, and all of it drawn
	var bl2 := _in_part(2)
	bl2.hazards.clear()
	bl2.drawn = true
	hero.global_position = bl2.best.cell_to_world((bl2.boss_rec().cell as Vector3) + Vector3(60, 0, 0))
	bl2.event._throws_stones(bl2.boss_rec(), "club", {actor = hero, slot = 0}, bl2.best.sim_time)
	var now := bl2.best.sim_time
	var c := Vector2(hero.global_position.x, hero.global_position.z)
	var thrown: Array = bl2.hazards.map(func(h: Dictionary) -> Dictionary: return {lands = float(h.lands) - now, inside = func(q: Vector2) -> bool: return q.distance_to(Vector2(h.at.x, h.at.z)) <= float((R.collapse as Dictionary).radius_m)})
	_ok(thrown.size() >= 2 and _can_leave(c, thrown), "OW6 and what the pillar throws up", "%d stones" % thrown.size())
	bl2.hazards.append({kind = "fire", at = hero.global_position, lands = now + 0.5, until = now + 1.0, hit = true})
	bl2.mark_hazards()
	var seen := bl2.marks.size() == bl2.hazards.size() and bl2.hazards.all(func(h: Dictionary) -> bool: return (bl2.marks[int(h.mark)] as Node3D).global_position.distance_to(h.at) < 0.1)
	var smoulders := not (bl2.marks[int(bl2.hazards[-1].mark)] as BossSigns).burns
	var its := bl2.marks[int(bl2.hazards[-1].mark)] as BossSigns
	bl2.best.sim_time += 0.6
	bl2.mark_hazards()
	var burning := its.burns
	bl2.hazards.clear()
	bl2.mark_hazards()
	_ok(seen and smoulders and burning and bl2.marks.is_empty(), "OW6 each is seen where it does its harm: fire smoulders, then burns, and is gone when it is", "%s %s %s" % [seen, smoulders, burning])
	bl2.drawn = false
	bl2.hazards.append({kind = "fire", at = hero.global_position, lands = now, until = now + 1.0, hit = true})
	bl2.mark_hazards()
	_ok(bl2.marks.is_empty(), "OW6 planted: a harm nobody draws is found")

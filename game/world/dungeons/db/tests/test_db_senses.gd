extends SceneTree
## Cloud DB: who of a site dungeon sees, hears and calls whom, and the parts of a scene (docs/cloud/db/SENSES.md).
##   SE1 a place that asks for no senses is minded as it always was; one with a scene in it, or marked, has them
##   SE2 he is seen before a body and not behind it, further upright than low, less far without a light, not through the rock; heard
##       round a corner when he runs and not when he creeps, and not through a shut door
##   SE3 whoever finds him calls: its room at once, one in earshot after the sound has come, one past earshot never; nobody calls twice
##   SE4 out of sight and still he is lost, it looks where it last knew him and goes home; planted: one that never forgets does not
##   SE5 those who lie in wait hold until he is well in, warn, and come
##   SE7 one struck from the dark cries while it lives; who sees it struck comes, who has his back to it or sleeps does not when it falls
##       dead at once; an arrow does so in every place, a blade only where there are senses; planted: deaf
##   SE6 two packs at odds fight while he is by, one falls, and the place is told; nobody by: they stand
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_senses.gd

const S := 1.0 / 16.0

var fails := 0
var passes := 0
var _hero: RigActor
var plan: Dictionary
var built: Dictionary
var best: DungeonBestiary
var reach: Dictionary


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ((" -- " + more) if more != "" else ""))
	passes += int(c)
	fails += int(not c)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _run() -> void:
	_live()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


static func _plan(kind: String, tier: int, seed_v: int) -> Dictionary:
	return SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "se", seed = seed_v, kind = kind, tier = tier, biome = "mixed_forest"}), DungeonRoster.resolve_knobs({}))


func _live() -> void:
	_hero = RigActor.new()
	root.add_child(_hero)
	_hero.process_mode = Node.PROCESS_MODE_DISABLED
	plan = _plan("crypt", 3, 77)
	var lv := 1
	built = SiteDungeonBuilder.build_level(plan, lv)
	reach = SiteDungeonWalk.lint(built, plan, lv, {keep_reach = true}).get("reach", {})
	var L: Dictionary = plan.levels[lv]
	var rooms: Array = (plan.mission.spine as Array).filter(func(id: String) -> bool: return (L.rooms as Dictionary).has(id) and id != String(L.entry) and not SitePosts._is_stairwell(L.rooms[id]))
	print("     rooms on the way of level 1: ", rooms.map(func(id: String) -> String: return "%s %s" % [id, L.rooms[id].role]))
	_old(lv)
	_senses(lv, rooms)
	_alarm(lv, rooms)
	_parts(lv, rooms)
	root.remove_child(_hero)
	_hero.free()


func _field(lines: Array, lv: int) -> void:
	if best != null:
		root.remove_child(best)
		best.free()
	var p := plan.duplicate(true)
	for l: Dictionary in lines:
		l.merge({role = "guard", level = lv, live_species = "", count = [1, 1]})
	p.occupants = {faction = p.occupants.faction, packs = lines}
	p["senses"] = 1
	var occ := SiteDungeonOccupants.plan(p, lv, built, reach)
	best = _fielded(occ.occupants)
	SceneParts.seat(best, p, built)


func _fielded(rows: Array) -> DungeonBestiary:
	var fr := ValleySiteDungeons.field_roster(rows, [])
	var b := DungeonBestiary.new()
	root.add_child(b)
	var pre := DungeonBestiary.plan_data(built, reach, 5, fr.roster)
	pre["layout"] = ValleySiteDungeons.layout_of(rows, [], pre["monster_data"])
	b.pre_planned = pre
	b.delve = DelveSettings.profile(DelveSettings.default_id())
	b.setup(built, reach, 5, Vector3.ZERO, Vector3.ZERO, false, fr.roster)
	return b


func _row(gait := "walk") -> Dictionary:
	return {slot = 0, actor = _hero, untouchable = false, gait = gait}


func _tick(seconds: float, gait := "sneak") -> void:
	for i in int(seconds * 20.0):
		_hero.hp = 100.0
		best.tick_combat(0.05, [_row(gait)])


func _at(c: Vector3) -> void:
	_hero.global_position = best.cell_to_world(c)


func _old(lv: int) -> void:
	best = _fielded(SiteDungeonOccupants.plan(plan, lv, built, reach).occupants)
	var seated := SceneParts.seat(best, plan, built)
	var q := plan.duplicate(true)
	(q.occupants.packs as Array)[0]["scene"] = {doing = "rest"}
	_ok(seated == 0 and not best.occupants.any(func(r: Dictionary) -> bool: return r.has("sense") or r.has("part")) and not SiteSense.on(plan) and SiteSense.on(q),
		"SE1 a place that asks for none minds as it always did; a scene brings them", "%d bodies" % best.occupants.size())


## The cell on the floor nearest `want`.
func _floor(want: Vector3) -> Vector3:
	var got := Vector3.INF
	for c: Vector3i in reach:
		if absf(c.y - want.y) < 12.0 and (not got.is_finite() or Vector3(c).distance_squared_to(want) < got.distance_squared_to(want)):
			got = Vector3(c)
	return got


func _senses(lv: int, rooms: Array) -> void:
	_field([{room = rooms[0], species = "skeleton", role = "guard"}], lv)
	var r: Dictionary = best.occupants[0]
	var me := Vector3(r.cell)
	# a line out of it with nothing in the way, as long as the room gives
	var far := me
	for a in 16:
		var d := Vector3(sin(TAU * a / 16.0), 0, cos(TAU * a / 16.0))
		var k := 16.0
		while k < 240.0 and best._stand_at(me + d * k).x >= 0 and not best.wall_between(me, me + d * k):
			k += 8.0
		if k - 8.0 > far.distance_to(me):
			far = me + d * (k - 8.0)
	var m := far.distance_to(me) * S
	r.yaw = atan2(far.x - me.x, far.z - me.z)
	_at(far)
	var front := SiteSense.perceives(best, r, _row("walk"), _hero.global_position)
	var low := SiteSense.sees_m(best, r, _row("sneak"), "sneak", SiteSense.rules("sense"))
	var up := SiteSense.sees_m(best, r, _row("walk"), "walk", SiteSense.rules("sense"))
	r.yaw += PI
	var back := SiteSense.sees_m(best, r, _row("walk"), "walk", SiteSense.rules("sense"))
	_ok(front and up > low and low > 0.0 and back == 0.0, "SE2 seen before it, less far when he goes low, not behind its back", "%.1f m off: %s; upright %.0f m, low %.0f m, behind %.0f m" % [m, front, up, low, back])
	var dark := _row("walk")
	dark["lit"] = false
	r.yaw -= PI
	_ok(SiteSense.sees_m(best, r, dark, "walk", SiteSense.rules("sense")) < up, "SE2 without a light he is seen less far")
	# round a corner: a place he is walled off from, by a way short enough to be heard
	var heard := Vector3.INF
	var rock := Vector3.INF
	for c_v: Vector3i in reach:
		var c := Vector3(c_v)
		var d := c.distance_to(me) * S
		if posmod(c_v.x, 6) != 0 or posmod(c_v.z, 6) != 0 or d > 9.0 or d < 3.0 or not best.wall_between(me, c):
			continue
		var w := SiteSense.heard_m(best, me, c)
		if w < 9.5 and not heard.is_finite():
			heard = c
		if w > 14.0 and not rock.is_finite():
			rock = c
		if heard.is_finite() and rock.is_finite():
			break
	if heard.is_finite():
		_at(heard)
		_ok(SiteSense.perceives(best, r, _row("run"), _hero.global_position) and not SiteSense.perceives(best, r, _row("sneak"), _hero.global_position), "SE2 heard round the corner when he runs, not when he creeps")
	else:
		_ok(false, "SE2 heard round the corner", "no such place in this level")
	if rock.is_finite():
		_at(rock)
		_ok(not SiteSense.perceives(best, r, _row("run"), _hero.global_position), "SE2 not through the rock, however near", "%.1f m off, by the way %.1f" % [rock.distance_to(me) * S, SiteSense.heard_m(best, me, rock)])
	# a shut door
	if heard.is_finite():
		var way := best.paths.way(me, heard)
		var mid := way[way.size() / 2]
		best.paths.shut_door("planted", Vector3i(mid) - Vector3i(40, 20, 40), Vector3i(mid) + Vector3i(40, 60, 40))
		_at(heard)
		_ok(SiteSense.heard_m(best, me, heard) > 20.0, "SE2 a shut door between them ends the sound (or sends it a long way round)", str(SiteSense.heard_m(best, me, heard)))
		best.paths.open_door("planted")


func _alarm(lv: int, rooms: Array) -> void:
	_field([{room = rooms[0], species = "bandit", count = [3, 3]}, {room = rooms[1], species = "skeleton", role = "guard"}], lv)
	var pack: Array = best.occupants.filter(func(r: Dictionary) -> bool: return String(r.species) == "bandit")
	var other: Dictionary = best.occupants.filter(func(r: Dictionary) -> bool: return String(r.species) == "skeleton")[0]
	var lead: Dictionary = pack[0]
	for near: bool in [true, false]:
		for r: Dictionary in best.occupants:
			SiteSense.forget(r)
			r.erase("quiet_until")
			r.awake = false
			r.erase("hark")
		other["asleep"] = true
		(lead.sense as Dictionary)["call_m"] = SiteSense.heard_m(best, lead.cell, other.cell) + (2.0 if near else -2.0)
		SiteSense.alarm(best, lead, 0)
		var all := pack.slice(1).all(func(r: Dictionary) -> bool: return int(r.get("called_slot", -1)) == 0)
		if near:
			_ok(all and other.has("hark") and int(other.get("called_slot", -1)) < 0, "SE3 its room comes at once, who is in earshot when the sound has reached him", "%.1f m of way" % (float(lead.sense.call_m) - 2.0))
			_at(Vector3(5000, 0, 5000))
			_tick(3.0)
			_ok(not other.has("hark") and best.sim_time < float(other.quiet_until), "SE3 then he comes, and calls nobody himself")
		else:
			_ok(all and not other.has("hark"), "SE3 past earshot nobody stirs")


func _parts(lv: int, rooms: Array) -> void:
	var out := Vector3(5000, 0, 5000)
	# lost
	for ever: bool in [false, true]:
		_field([{room = rooms[0], species = "bandit", role = "guard"}], lv)
		var r: Dictionary = best.occupants[0]
		var home := Vector3(r.cell)
		var hide := Vector3.INF
		var ahead := home + Vector3(sin(r.yaw), 0, cos(r.yaw)) * 30.0
		for c: Vector3i in reach:
			var d := Vector3(c).distance_to(home) * S
			if posmod(c.x, 8) == 0 and posmod(c.z, 8) == 0 and d > 8.0 and d < 17.0 and best.wall_between(home, Vector3(c)) and best.wall_between(ahead, Vector3(c)) and SiteSense.heard_m(best, home, Vector3(c)) > 16.0:
				hide = Vector3(c)
				break
		var N: Dictionary = SiteSense.doc().sense
		var was := float(N.lose_s)
		if ever:
			N["lose_s"] = 1.0e9
		_at(home + Vector3(sin(r.yaw), 0, cos(r.yaw)) * 40.0)
		_tick(1.0, "walk")
		var knew := bool(r.awake)
		_at(hide if hide.is_finite() else out)
		(r.sense as Dictionary)["known"] = best.sim_time - (was - 1.0)
		r["last_hero"] = ahead
		_tick(2.0)
		var gone := not bool(r.awake)
		if ever:
			_ok(knew and not gone, "SE4 planted: a body that never forgets is on him still")
		else:
			_at(out)                                         # (he slips off while it looks: else it finds him, and rightly)
			_tick(40.0)
			_ok(knew and gone and not bool(r.awake) and Vector3(r.cell).distance_to(home) * S < 2.0, "SE4 out of sight and still he is lost, and it goes home", "knew %s, lost %s, %.1f m from home" % [knew, gone, Vector3(r.cell).distance_to(home) * S])
		N["lose_s"] = was
	# an ambush
	_field([{room = rooms[0], species = "bandit", scene = {waits = true}, count = [2, 2]}], lv)
	var amb: Dictionary = best.occupants[0]
	var st: Dictionary = amb.part
	var into := (((st.lo as Vector3) + (st.hi as Vector3)) * 0.5 - (st.door as Vector3)) * Vector3(1, 0, 1)
	_at(_floor(Vector3(st.door) + into * 0.45))
	var at_door := SceneParts.deep(st, best.world_to_cell(_hero.global_position))
	print("     they stand %s m from where he comes in, he is at %s m from them" % [best.occupants.map(func(r: Dictionary) -> String: return "%.1f" % (Vector3(r.cell).distance_to(st.door) * S)), best.occupants.map(func(r: Dictionary) -> String: return "%.1f" % best.cell_to_world(r.cell).distance_to(_hero.global_position))])
	_tick(2.0)
	var held := best.occupants.all(func(r: Dictionary) -> bool: return not bool(r.awake) and not (r.part as Dictionary).has("spring_at"))
	var warned: Array = [0]
	best.stirring.connect(func(_i: String, _p: Vector3) -> void: warned[0] += 1)
	_at(_floor(Vector3(st.door) + into * 1.35))
	_tick(0.5)
	var not_yet := not best.occupants.any(func(r: Dictionary) -> bool: return bool(r.awake))
	_tick(1.5)
	_ok(held and warned[0] == 1 and not_yet and best.occupants.all(func(r: Dictionary) -> bool: return bool(r.awake)), "SE5 the ambush waits until he is well in, warns him, and comes",
		"%.2f in: held %s; then warned %d, not at once %s, all up %s" % [at_door, held, warned[0], not_yet, best.occupants.map(func(r: Dictionary) -> bool: return bool(r.awake))])
	_struck(lv, rooms)
	# at odds
	_field([{room = rooms[0], species = "bandit", scene = {odds = "a"}}, {room = rooms[0], species = "skeleton", scene = {odds = "b"}, role = "wander"}], lv)
	var told: Array = []
	best.set_meta(&"scene_fell", func(h: Dictionary) -> void: told.append(h))
	_at(out)
	_tick(4.0)
	var stood := best.occupants.all(func(r: Dictionary) -> bool: return (r.ai as MonsterAI).hp == (r.ai as MonsterAI).max_hp)
	_hero.global_position = best.cell_to_world(Vector3(best.occupants[0].cell)) + Vector3(0, 12.0, 0)      # by, and seen by nobody
	for r: Dictionary in best.occupants:
		(r.sense as Dictionary)["next"] = 1.0e9
	_tick(60.0)
	var left := best.occupants.filter(func(r: Dictionary) -> bool: return bool(r.alive)).size()
	_ok(stood and left == 1 and told.size() == 1 and String(told[0].target_id).begins_with("site_"), "SE6 with nobody by they stand; with him by they fight, and one falls", "stood %s, left %d, told %s" % [stood, left, told])
	root.remove_child(best)
	best.free()
	best = null


func _struck(lv: int, rooms: Array) -> void:
	for how: String in ["awake", "asleep", "far", "no senses", "deaf"]:      # SE10: an arrow that strikes the wall beside him
		_field([{room = rooms[0], species = "bandit", count = [1, 1]}], lv)
		_at(Vector3(5000, 0, 5000))
		var o: Dictionary = best.occupants[0]
		o["asleep"] = how == "asleep"
		if how == "no senses":
			o.erase("sense")
		var by := Vector3(o.cell) + Vector3(0, 0, 1) * (16.0 if how != "far" else 90.0)
		SiteSense.planted_deaf = how == "deaf"
		var n := SiteSense.near_shot(best, best.cell_to_world(by), 0)
		SiteSense.planted_deaf = false
		var at_once := int(o.get("called_slot", -1)) == 0
		_tick(2.0)
		var goes := int(o.get("called_slot", -1)) == 0 or bool(o.awake)
		var want := how in ["awake", "asleep", "no senses"]
		_ok((n == 1) == want and (goes or not want) and at_once == (how == "no senses"), "SE10 a shot strikes beside him, %s: he %s" % [how, "turns to it and goes to see" if want else "knows nothing"], "%d, goes %s" % [n, goes])
	for how: String in ["shot dead", "shot", "stabbed dead", "no senses, shot", "no senses, stabbed", "deaf"]:
		_field([{room = rooms[0], species = "bandit", count = [3, 3]}], lv)
		_at(Vector3(5000, 0, 5000))
		var a: Dictionary = best.occupants[0]
		var sees: Dictionary = best.occupants[1]
		var back: Dictionary = best.occupants[2]
		var n := 0
		for k: Dictionary in [sees, back]:              # both in the open beside him, one looks at him and one away
			n += 1
			for ang in 24:
				var c := Vector3(a.cell) + Vector3(sin(TAU * (ang + 12 * n) / 24.0), 0, cos(TAU * (ang + 12 * n) / 24.0)) * 40.0
				if best._stand_at(c).x >= 0 and not best.parted(Vector3(a.cell), c):
					k.cell = c
					break
			var to := Vector3(a.cell) - Vector3(k.cell)
			k.yaw = atan2(to.x, to.z) + (0.0 if k == sees else PI)
		if how.begins_with("no senses"):
			for r: Dictionary in best.occupants:
				r.erase("sense")
		SiteSense.planted_deaf = how == "deaf"
		var dmg := 1.0e6 if how.ends_with("dead") else 4.0
		best._damage_occupant(a, dmg, "pierce", 0, Vector3.FORWARD, 0, "melee" if how.contains("stabbed") else "arrow")
		SiteSense.planted_deaf = false
		var came := [int(sees.get("called_slot", -1)) == 0, int(back.get("called_slot", -1)) == 0]
		var want: Array = {"shot dead": [true, false], "shot": [true, true], "stabbed dead": [true, false], "no senses, shot": [true, true], "no senses, stabbed": [false, false], "deaf": [false, false]}[how]
		_ok(came == want, "SE7 %s: who looks comes %s, whose back is turned %s" % [how, want[0], want[1]], str(came))

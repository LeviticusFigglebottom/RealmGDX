extends SceneTree
## Cloud DB: the dwellers of a generated dungeon are staged along the way (docs/cloud/db/STAGE.md), not dealt a number a room.
##   ST1 the deal keeps its rules in every kind, tiers 1, 3 and 5 (planted: the deal of before breaks them), is the same twice, and
##       goes through a save unchanged
##   ST2 no number of foes is the rule: of the rooms with foes not more than ST_MOST hold any one number (planted: before)
##   ST3 a plan without the mark (a place begun before) is set down and seated as it always was
##   ST4 he is seen before a body and not behind it, further upright than low, and not through the rock; heard through an open
##       door and not through a shut one
##   ST5 whoever finds him calls: the party at once, one in earshot after the sound has come, one past earshot never; a call calls
##       nobody who was called
##   ST6 out of sight and still he is lost, and what lost him goes home; planted: with lose_s without end it never does
##   ST7 a patrol goes its round and back; ST8 an ambush holds until he is well in, warns, and comes; ST9 two at odds fight, one
##       falls, the place is told; nobody by: they stand
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_stage.gd [-- part=deal|live kinds=crypt,mine]

const ST_MOST := 0.5
const S := 1.0 / 16.0

var fails := 0
var passes := 0
var _hero: RigActor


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


func _arg(name: String, def: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.get_slice("=", 1)
	return def


func _run() -> void:
	var part := _arg("part", "")
	if part != "live":
		_deal()
	if part != "deal":
		_live()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


static func _plan(kind: String, tier: int, seed_v: int) -> Dictionary:
	return SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "st", seed = seed_v, kind = kind, tier = tier, biome = "mixed_forest"}), DungeonRoster.resolve_knobs({}))


# ------------------------------------------------------------------ the deal

func _deal() -> void:
	var kinds: Array = Array(_arg("kinds", "").split(",", false)) if _arg("kinds", "") != "" else (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys()
	kinds.sort()
	var bad: Array = []
	var before := 0
	var plans := 0
	var many := {}
	var many_before := {}
	var stages := {}
	for i in kinds.size():
		for tier: int in [1, 3, 5]:
			var p := _plan(kinds[i], tier, 4200 + 31 * i + tier)
			if not SiteStage.on(p):
				if String(p.size) != "den":
					bad.append("%s t%d: not staged" % [kinds[i], tier])
				continue
			plans += 1
			for v: String in SiteStage.violations(p):
				bad.append("%s t%d: %s" % [kinds[i], tier, v])
			_count(p, many)
			for pk: Dictionary in p.occupants.packs:
				stages[String(pk.get("stage", "lord"))] = int(stages.get(String(pk.get("stage", "lord")), 0)) + 1
			if tier != 5:
				SiteStage.dealt = false
				var q := _plan(kinds[i], tier, 4200 + 31 * i + tier)
				SiteStage.dealt = true
				before += int(not SiteStage.violations(q).is_empty())
				_count(q, many_before)
	print("     stages ", stages)
	_ok(plans > 0 and bad.is_empty(), "ST1 the deal keeps its rules, over %d plans" % plans, "%d: %s" % [bad.size(), bad.slice(0, 8)])
	_ok(before > 0, "ST1 planted: the deal of before breaks them (%d plans)" % before)
	var a := _plan("crypt", 3, 77)
	_ok(String(a.digest) == String(_plan("crypt", 3, 77).digest), "ST1 the same place twice, the same people")
	var back := SiteKept.unpack(SiteKept.pack(a))
	_ok(SiteStage.on(back) and SiteDungeonPlanner.digest(back) == String(a.digest), "ST1 and through a save unchanged")
	_ok(_top(many) <= ST_MOST, "ST2 no one number of foes is the rule: %s" % [many], "%.2f of the rooms with foes" % _top(many))
	_ok(_top(many_before) > _top(many), "ST2 it was more of a rule before: %s" % [many_before], "%.2f" % _top(many_before))


## Rooms by the most bodies that may stand there, the lord's left out.
static func _count(p: Dictionary, many: Dictionary) -> void:
	var by := {}
	for pk: Dictionary in p.occupants.packs:
		if String(pk.role) != "boss":
			by[pk.room] = int(by.get(pk.room, 0)) + mini(int(pk.count[1]), DelveNumbers.crowd(pk, int(p.tier)))
	for n: int in by.values():
		many[n] = int(many.get(n, 0)) + 1


static func _top(many: Dictionary) -> float:
	var all := 0
	for n: int in many.values():
		all += n
	return float(many.values().max()) / maxf(all, 1.0) if all > 0 else 1.0


# ------------------------------------------------------------------ on a built level

var plan: Dictionary
var built: Dictionary
var best: DungeonBestiary
var reach: Dictionary


func _live() -> void:
	_hero = RigActor.new()
	root.add_child(_hero)
	_hero.process_mode = Node.PROCESS_MODE_DISABLED
	plan = _plan("crypt", 3, 77)
	var want := {"patrol": false, "ambush": false, "odds": false}
	var lv := -1
	built = SiteDungeonBuilder.build_level(plan, 1)
	lv = 1
	reach = SiteDungeonWalk.lint(built, plan, lv, {keep_reach = true}).get("reach", {})
	# the level's own deal is one draw: the rooms are given the stages the rows ask for
	var L: Dictionary = plan.levels[lv]
	var rooms: Array = (plan.mission.spine as Array).filter(func(id: String) -> bool: return SiteStage._may(L, id, {}))
	print("     rooms on the way of level 1: ", rooms.map(func(id: String) -> String: return "%s %s" % [id, L.rooms[id].role]))
	_old(lv)
	_senses(lv, rooms)
	_alarm(lv, rooms)
	_stages(lv, rooms, want)
	root.remove_child(_hero)
	_hero.free()


func _field(lines: Array, lv: int) -> void:
	if best != null:
		root.remove_child(best)
		best.free()
	var p := plan.duplicate(true)
	for l: Dictionary in lines:
		l.merge({role = "guard", level = lv, live_species = "", count = [1, 1]})
	p.occupants = {faction = p.occupants.faction, packs = lines, staged = 1}
	var occ := SiteDungeonOccupants.plan(p, lv, built, reach)
	var rows := SiteStage.lay(p, lv, built, reach, occ.occupants)
	best = _fielded(rows)
	SiteStageLive.seat(best, p, built)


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
	var p := plan.duplicate(true)
	(p.occupants as Dictionary).erase("staged")
	var rows: Array = SiteDungeonOccupants.plan(p, lv, built, reach).occupants
	var was := SiteDungeonOccupants.layout_hash(rows)
	best = _fielded(SiteStage.lay(p, lv, built, reach, rows))
	var seated := SiteStageLive.seat(best, p, built)
	_ok(SiteDungeonOccupants.layout_hash(rows) == was and seated == 0 and not best.occupants.any(func(r: Dictionary) -> bool: return r.has("sense") or r.has("stage")),
		"ST3 a place begun before stands and minds as it did", "%d bodies" % best.occupants.size())


## The cell on the floor nearest `want`.
func _floor(want: Vector3) -> Vector3:
	var got := Vector3.INF
	for c: Vector3i in reach:
		if absf(c.y - want.y) < 12.0 and (not got.is_finite() or Vector3(c).distance_squared_to(want) < got.distance_squared_to(want)):
			got = Vector3(c)
	return got


func _senses(lv: int, rooms: Array) -> void:
	_field([{room = rooms[0], species = "skeleton", stage = "alone", manner = "watch"}], lv)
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
	var low := SiteSense.sees_m(best, r, _row("sneak"), "sneak", SiteStage.rules("sense"))
	var up := SiteSense.sees_m(best, r, _row("walk"), "walk", SiteStage.rules("sense"))
	r.yaw += PI
	var back := SiteSense.sees_m(best, r, _row("walk"), "walk", SiteStage.rules("sense"))
	_ok(front and up > low and low > 0.0 and back == 0.0, "ST4 seen before it, less far when he goes low, not behind its back", "%.1f m off: %s; upright %.0f m, low %.0f m, behind %.0f m" % [m, front, up, low, back])
	var dark := _row("walk")
	dark["lit"] = false
	r.yaw -= PI
	_ok(SiteSense.sees_m(best, r, dark, "walk", SiteStage.rules("sense")) < up, "ST4 without a light he is seen less far")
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
		_ok(SiteSense.perceives(best, r, _row("run"), _hero.global_position) and not SiteSense.perceives(best, r, _row("sneak"), _hero.global_position), "ST4 heard round the corner when he runs, not when he creeps")
	else:
		_ok(false, "ST4 heard round the corner", "no such place in this level")
	if rock.is_finite():
		_at(rock)
		_ok(not SiteSense.perceives(best, r, _row("run"), _hero.global_position), "ST4 not through the rock, however near", "%.1f m off, by the way %.1f" % [rock.distance_to(me) * S, SiteSense.heard_m(best, me, rock)])
	# a shut door
	if heard.is_finite():
		var way := best.paths.way(me, heard)
		var mid := way[way.size() / 2]
		best.paths.shut_door("planted", Vector3i(mid) - Vector3i(40, 20, 40), Vector3i(mid) + Vector3i(40, 60, 40))
		_at(heard)
		_ok(SiteSense.heard_m(best, me, heard) > 20.0, "ST4 a shut door between them ends the sound (or sends it a long way round)", str(SiteSense.heard_m(best, me, heard)))
		best.paths.open_door("planted")


func _alarm(lv: int, rooms: Array) -> void:
	_field([{room = rooms[0], species = "bandit", stage = "pack", count = [3, 3]}, {room = rooms[1], species = "skeleton", stage = "alone", manner = "asleep"}], lv)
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
			_ok(all and other.has("hark") and int(other.get("called_slot", -1)) < 0, "ST5 the party comes at once, who is in earshot when the sound has reached him", "%.1f m of way" % (float(lead.sense.call_m) - 2.0))
			_at(Vector3(5000, 0, 5000))
			_tick(3.0)
			_ok(not other.has("hark") and best.sim_time < float(other.quiet_until), "ST5 then he comes, and calls nobody himself")
		else:
			_ok(all and not other.has("hark"), "ST5 past earshot nobody stirs")


func _stages(lv: int, rooms: Array, _want: Dictionary) -> void:
	var out := Vector3(5000, 0, 5000)
	# lost
	for ever: bool in [false, true]:
		_field([{room = rooms[0], species = "bandit", stage = "alone", manner = "watch"}], lv)
		var r: Dictionary = best.occupants[0]
		var home := Vector3(r.cell)
		var hide := Vector3.INF
		var ahead := home + Vector3(sin(r.yaw), 0, cos(r.yaw)) * 30.0
		for c: Vector3i in reach:
			var d := Vector3(c).distance_to(home) * S
			if posmod(c.x, 8) == 0 and posmod(c.z, 8) == 0 and d > 8.0 and d < 17.0 and best.wall_between(home, Vector3(c)) and best.wall_between(ahead, Vector3(c)) and SiteSense.heard_m(best, home, Vector3(c)) > 16.0:
				hide = Vector3(c)
				break
		var N: Dictionary = SiteStage.doc().sense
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
			_ok(knew and not gone, "ST6 planted: a body that never forgets is on him still")
		else:
			_at(out)                                         # (he slips off while it looks: else it finds him, and rightly)
			_tick(24.0)
			_ok(knew and gone and not bool(r.awake) and Vector3(r.cell).distance_to(home) * S < 2.0, "ST6 out of sight and still he is lost, and it goes home", "knew %s, lost %s, %.1f m from home" % [knew, gone, Vector3(r.cell).distance_to(home) * S])
		N["lose_s"] = was
	# a patrol
	var way: Array = SiteStage._round(plan.levels[lv], rooms[1], {}, SiteRng.new(3, 3))
	_field([{room = rooms[1], species = "bandit", stage = "patrol", route = way, count = [2, 2]}], lv)
	_at(out)
	var seen := {}
	var origin: Vector3i = built.origin
	for i in 150:
		_tick(1.0)
		for id: String in way:
			var c := Vector3((built.rooms[id].centre as Vector3i) - origin)
			if Vector3(best.occupants[0].cell).distance_to(c) * S < 2.0:
				seen[id] = int(seen.get(id, 0)) + 1
	_ok(way.size() >= 2 and seen.size() == way.size(), "ST7 the patrol comes through every room of its round", "%s of %s" % [seen, way])
	# an ambush
	_field([{room = rooms[0], species = "bandit", stage = "ambush", count = [2, 2]}], lv)
	var amb: Dictionary = best.occupants[0]
	var st: Dictionary = amb.stage
	var into := (((st.lo as Vector3) + (st.hi as Vector3)) * 0.5 - (st.door as Vector3)) * Vector3(1, 0, 1)
	_at(_floor(Vector3(st.door) + into * 0.45))
	var at_door := SiteStageLive.deep(st, best.world_to_cell(_hero.global_position))
	print("     they stand %s m from where he comes in, he is at %s m from them" % [best.occupants.map(func(r: Dictionary) -> String: return "%.1f" % (Vector3(r.cell).distance_to(st.door) * S)), best.occupants.map(func(r: Dictionary) -> String: return "%.1f" % best.cell_to_world(r.cell).distance_to(_hero.global_position))])
	_tick(2.0)
	var held := best.occupants.all(func(r: Dictionary) -> bool: return not bool(r.awake) and not (r.stage as Dictionary).has("spring_at"))
	var warned: Array = [0]
	best.stirring.connect(func(_i: String, _p: Vector3) -> void: warned[0] += 1)
	_at(_floor(Vector3(st.door) + into * 1.35))
	_tick(0.5)
	var not_yet := not best.occupants.any(func(r: Dictionary) -> bool: return bool(r.awake))
	_tick(1.5)
	_ok(held and warned[0] == 1 and not_yet and best.occupants.all(func(r: Dictionary) -> bool: return bool(r.awake)), "ST8 the ambush waits until he is well in, warns him, and comes",
		"%.2f in: held %s; then warned %d, not at once %s, all up %s" % [at_door, held, warned[0], not_yet, best.occupants.map(func(r: Dictionary) -> bool: return bool(r.awake))])
	# at odds
	_field([{room = rooms[0], species = "bandit", stage = "odds"}, {room = rooms[0], species = "skeleton", stage = "odds", rival = true, role = "wander"}], lv)
	var told: Array = []
	best.set_meta(&"stage_fell", func(h: Dictionary) -> void: told.append(h))
	_at(out)
	_tick(4.0)
	var stood := best.occupants.all(func(r: Dictionary) -> bool: return (r.ai as MonsterAI).hp == (r.ai as MonsterAI).max_hp)
	_hero.global_position = best.cell_to_world(Vector3(best.occupants[0].cell)) + Vector3(0, 12.0, 0)      # by, and seen by nobody
	for r: Dictionary in best.occupants:
		(r.sense as Dictionary)["next"] = 1.0e9
	_tick(60.0)
	var left := best.occupants.filter(func(r: Dictionary) -> bool: return bool(r.alive)).size()
	_ok(stood and left == 1 and told.size() == 1 and String(told[0].target_id).begins_with("site_"), "ST9 with nobody by they stand; with him by they fight, and one falls", "stood %s, left %d, told %s" % [stood, left, told])
	root.remove_child(best)
	best.free()
	best = null

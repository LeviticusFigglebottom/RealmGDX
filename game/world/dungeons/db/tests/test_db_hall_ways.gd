extends "res://world/dungeons/db/tests/test_db_lord_bier.gd"
## A foe in any lord's hall comes to him, or goes back: it never stands at a wall. Every lord, his own hall, eight places round it:
##   HW1  from each of the eight a way for his width leads to every other, and as well back
##   HW2  he who stands outside behind a door that is shut: whoever woke in the hall does not stand at the stone for him; within twelve seconds it
##        has let him go, or it waits back from the door that is between them
##   HW3  the door open again, it comes to him
##   HP1  planted: a hall cut in two in the middle, and HW1 is red
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_hall_ways.gd [-- --lord=ID]

const SHUT := "test:hall"


func _run() -> void:
	RegionSwitch.play(5)
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--lord="):
			only = a.get_slice("=", 1)
	var knobs := DungeonRoster.resolve_knobs({})
	_cfg = DelveBotRun.config()
	_world = DelveBotWorld.new()
	root.add_child(_world)
	_world.setup(DelveBotRun.boot(""))
	RegionSwitch.play(5)
	var apart: Array = []
	var stuck: Array = []
	var away: Array = []
	var n := 0
	var planted := false
	for def: Dictionary in DbBossBook.data().get("bosses", []):
		var id := String(def.id)
		if only != "" and id != only:
			continue
		_plan = Duels.plan_for(def, 2, knobs) if id != "last_procession" else Duels._alone(SitePresetProof.plan_for(id))
		if _plan.is_empty():
			continue
		_prep = Duels.open_level(_plan, int(DbBossBook.boss_pack(_plan).level))
		var bot := _stand()
		if bot == null or bot.boss_live() == null or bot.boss_live().best.paths == null or bot.boss_live().boss_rec().is_empty():
			print("    %s: nobody stands there" % id)
			continue
		n += 1
		var bl := bot.boss_live()
		var P: DungeonPaths = bl.best.paths
		var w := bl.best._wide(bl.boss_rec())
		var rooms: Dictionary = (bl.built.rooms as Dictionary)[String(bl.card.room)]
		var ps := _eight(bl, rooms, w)
		var bad := _parted(P, ps, w)
		if not bad.is_empty() or ps.size() < 4:
			apart.append([id, w, ps.size(), bad.slice(0, 3)])
		if not planted and bad.is_empty() and ps.size() >= 4:
			var mid := bl.best.world_to_cell(bl._centre_world())
			P.shut_door(SHUT, Vector3i(int(mid.x) - 4, int(mid.y) - 24, int(rooms.lo.z) - 40), Vector3i(int(mid.x) + 4, int(mid.y) + 60, int(rooms.hi.z) + 40))
			planted = not _parted(P, ps, w).is_empty()
			P.open_door(SHUT)
		# a door of his hall shuts between them
		var out := _outside(bl, rooms)
		if out.is_empty():
			print("    %s: no way into his hall on this level" % id)
			bot._teardown()
			continue
		P.shut_door(SHUT, out.lo, out.hi)
		var walls: Variant = bl.best._walls
		var hero_c: Vector3 = out.hero
		for k: int in [0, ps.size() / 2]:
			var who := bl.boss_rec()
			who.cell = ps[k]
			who.awake = true
			bl.best._damage_occupant(who, 1.0, "cut", 0, Vector3.FORWARD, 0, "melee")
			var got := _watch(bot, who, hero_c, 20.0)
			if bool(got.stuck):
				stuck.append([id, k, got])
		P.open_door(SHUT)
		var who2 := bl.boss_rec()
		if bl.event == null:                      # (one whose fight belongs to his hall does not leave it)
			who2.awake = true
			who2.erase("way")
			bl.best._damage_occupant(who2, 1.0, "cut", 0, Vector3.FORWARD, 0, "melee")
			var near := _watch(bot, who2, hero_c, 20.0)
			if float(near.least) > 4.0:
				away.append([id, near])
		print("    %s: width %d, %d places, %s" % [id, w, ps.size(), "a door shut" if walls != null else "no walls"])
		bot._teardown()
	_ok(apart.is_empty() and n > 0, "HW1 %d halls: from eight places each a way for him to every other, and back" % n, str(apart).left(1200))
	_ok(stuck.is_empty() and n > 0, "HW2 he outside behind a shut door: nobody stands at the stone for him", str(stuck).left(1200))
	_ok(away.is_empty(), "HW3 the door open, they come to him", str(away).left(1200))
	_ok(planted, "HP1 planted: a hall cut in two, and HW1 is red")
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(1 if _bad > 0 else 0)


## Eight places with room for him round the middle of his hall, two thirds of the way to its walls.
func _eight(bl: DbBossLive, rooms: Dictionary, w: int) -> Array:
	var o: Vector3i = bl.built.get("origin", Vector3i.ZERO)
	var mid := bl.best.world_to_cell(bl._centre_world())
	var half := Vector3(rooms.hi as Vector3i - (rooms.lo as Vector3i)) * 0.5 * 0.66
	var c := Vector3((rooms.lo as Vector3i) + (rooms.hi as Vector3i)) * 0.5 - Vector3(o)
	var out: Array = []
	for k in 8:
		var q := bl.best.paths.roomy(Vector3(c.x + sin(TAU * k / 8.0) * half.x, mid.y, c.z + cos(TAU * k / 8.0) * half.z), w)
		if q.x >= rooms.lo.x - o.x and q.x < rooms.hi.x - o.x and q.z >= rooms.lo.z - o.z and q.z < rooms.hi.z - o.z and not out.any(func(x: Vector3) -> bool: return x.distance_to(q) < 2.0):
			out.append(q)
	return out


static func _parted(P: DungeonPaths, ps: Array, w: int) -> Array:
	var bad: Array = []
	for i: int in ps.size():
		for j: int in ps.size():
			if i != j:
				var pts := P.way(ps[i], ps[j], w)
				if pts.is_empty() or pts[-1].distance_to(ps[j]) * S > 1.0:
					bad.append([ps[i], ps[j], snappedf(pts[-1].distance_to(ps[j]) * S, 0.1) if not pts.is_empty() else -1.0])
	return bad


## A passage of his hall on this level: {lo, hi} the box of a leaf in its mouth, hero: a place three metres behind that.
func _outside(bl: DbBossLive, rooms: Dictionary) -> Dictionary:
	var o: Vector3i = bl.built.get("origin", Vector3i.ZERO)
	var room := String(bl.card.room)
	var all: Array = []
	for e: Dictionary in (_plan.levels[int(DbBossBook.boss_pack(_plan).level)] as Dictionary).edges:
		if room in [String(e.a), String(e.b)] and (e.get("path", []) as Array).size() >= 2:
			all.append(e)
	if all.is_empty():
		return {}
	var P: DungeonPaths = bl.best.paths
	for e: Dictionary in all:
		var path: Array = (e.path as Array).duplicate()
		if String(e.b) == room:
			path.reverse()
		var a := Vector3((path[0] as Vector3i) - o)
		var to := (Vector3((path[1] as Vector3i) - o) - a) * Vector3(1, 0, 1)
		if to.length() < 24.0:
			continue
		var on := to.normalized()
		var hero := P.roomy(a + on * minf(to.length(), 64.0))
		var side := int(e.get("w", 52)) / 2 + 6
		var m := a + on * 16.0
		var s := Vector3(absf(on.z), 0, absf(on.x)) * side + Vector3(absf(on.x), 0, absf(on.z)) * 3.0
		return {lo = Vector3i(m - s) - Vector3i(0, 20, 0), hi = Vector3i(m + s) + Vector3i(1, 60, 1), hero = hero}
	return {}


## `secs` of it, the hero held at `hero_c`: is it awake at the end and has it stood at one spot for five seconds, nearer than three metres to
## stone that is between them, with no shut door it waits back from?
func _watch(bot: DelveBot, rec: Dictionary, hero_c: Vector3, secs: float) -> Dictionary:
	var bl := bot.boss_live()
	var best := bl.best
	var t := 0.0
	var at: Vector3 = rec.cell
	var since := 0.0
	var least := INF
	while t < secs:
		t += DT
		bot.hero.global_position = best.cell_to_world(hero_c)
		bot.hero.vitals.hp = bot.hero.vitals.max_hp
		bot._tick(DT)
		if (rec.cell as Vector3).distance_to(at) > 4.0:
			at = rec.cell
			since = t
		least = minf(least, (rec.cell as Vector3).distance_to(hero_c) * S)
	var far := (rec.cell as Vector3).distance_to(hero_c) * S
	var walled := best.wall_between(rec.cell as Vector3, hero_c)
	var nose := not best.paths.walk_clear(rec.cell, (rec.cell as Vector3) + ((hero_c - (rec.cell as Vector3)) * Vector3(1, 0, 1)).limit_length(16.0))
	return {stuck = bool(rec.awake) and t - since > 5.0 and nose and not (walled and far >= best.BACK_M - 0.3 and best._shut_between(rec.cell as Vector3, hero_c)) and bl.event == null,
		awake = rec.awake, still = snappedf(t - since, 0.1), far = snappedf(far, 0.1), walled = walled, nose = nose, least = snappedf(least, 0.1)}

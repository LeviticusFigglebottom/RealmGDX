class_name SiteStageLive
extends RefCounted
## Cloud DB: the stages of a site level while he is about (SiteStage deals them, docs/cloud/db/STAGE.md). Asked by DungeonBestiary:
##   seat(best, plan, built)    the bodies of a level just fielded get their part and their senses (SiteSense)
##   idle(best, rec, rows)      a body that knows of nobody does what its stage has it do; true when that took its step
## `fell` (best's meta `stage_fell`: Callable(hit)): one of two parties at odds fell to the other; the place counts it.

const S := 1.0 / 16.0


static func seat(best: DungeonBestiary, plan: Dictionary, built: Dictionary) -> int:
	if best == null or not SiteStage.on(plan):
		return 0
	var lines := {}
	for pk: Dictionary in (plan.occupants as Dictionary).packs:
		if pk.has("stage"):
			lines["site_" + SiteDungeonSave.pack_key(pk)] = pk
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var tree := SiteMission._tree(SiteMission.graph(plan), String((plan.levels[0] as Dictionary).entry))
	var C := {rooms = built.rooms, origin = origin}
	var n := 0
	for rec: Dictionary in best.occupants:
		var pk: Dictionary = lines.get(String(rec.id).get_slice("#", 0), {})
		if rec.has("db_boss"):
			continue
		SiteSense.give(rec, String(best.delve.get("id", "wayfarer")))
		if pk.is_empty():
			continue
		var room := String(pk.room)
		var st := {kind = String(pk.stage), room = room, manner = String(pk.get("manner", "")), rival = bool(pk.get("rival", false)), i = 0, dir = 1, wait = 0.0}
		var rm: Dictionary = (built.rooms as Dictionary).get(room, {})
		if not rm.is_empty():
			st["lo"] = Vector3((rm.lo as Vector3i) - origin)
			st["hi"] = Vector3((rm.hi as Vector3i) - origin)
			st["door"] = SiteStage.door_of(plan, C, tree, room)
		if st.kind == "patrol":
			var way: Array = []
			for r: String in pk.get("route", []):
				if (built.rooms as Dictionary).has(r):
					way.append(Vector3(((built.rooms as Dictionary)[r].centre as Vector3i) - origin))
			st["way"] = way
		rec["stage"] = st
		match String(st.manner):
			"asleep":
				rec["asleep"] = true
				rec["doing"] = "rest"
				PostHold.first_blow(rec)
			"back":
				PostHold.first_blow(rec)
				rec["unaware"] = true
				rec["doing"] = "stand"
			_:
				rec["doing"] = "stand"
		n += 1
	return n


static func idle(best: DungeonBestiary, rec: Dictionary, rows: Array) -> bool:
	var hark: Dictionary = rec.get("hark", {})
	if not hark.is_empty():
		best._face(rec, best.cell_to_world(hark.from as Vector3))
		if best.sim_time >= float(hark.at):
			rec.erase("hark")
			rec["asleep"] = false
			rec["called_slot"] = int(hark.slot)
			(rec.sense as Dictionary)["known"] = best.sim_time
		return true
	var st: Dictionary = rec.get("stage", {})
	match String(st.get("kind", "")):
		"patrol":
			return _patrol(best, rec, st)
		"ambush":
			return _ambush(best, rec, st, rows)
		"odds":
			return _odds(best, rec, st, rows)
	return false


## To the next room of its round, a moment's stand, and on; at the end back the way it came.
static func _patrol(best: DungeonBestiary, rec: Dictionary, st: Dictionary) -> bool:
	var way: Array = st.get("way", [])
	if way.size() < 2 or best.paths == null or best.paths.graph.get_point_count() == 0:
		return false
	var P := SiteStage.rules("patrol")
	st.wait = float(st.wait) - 1.0 / DungeonBestiary.AI_HZ
	if float(st.wait) > 0.0:
		return true
	var leg: Dictionary = st.get("leg", {})
	if leg.is_empty():
		var to := int(st.i) + int(st.dir)
		if to < 0 or to >= way.size():
			st.dir = -int(st.dir)
			to = int(st.i) + int(st.dir)
		st.i = to
		var side := Vector3(8.0 * float(posmod(int(rec.uid), 3) - 1), 0.0, 14.0 * float(posmod(int(rec.uid), 2)))      # (two do not walk in one another)
		leg = {way = best.paths.way(Vector3(rec.cell), (way[to] as Vector3) + side, best._wide(rec)), i = 0}
		st["leg"] = leg
	if best._along(rec, leg, float(P.get("pace_mps", 1.0))):
		rec.home = Vector3(rec.cell)
		return true
	st["leg"] = {}
	st.wait = float(P.get("wait_s", 3.5))
	return true


## They stand still beside the door until he is well in, or all but treads on one.
static func _ambush(best: DungeonBestiary, rec: Dictionary, st: Dictionary, rows: Array) -> bool:
	if bool(st.get("sprung", false)) or not st.has("lo"):
		return false
	var A := SiteStage.rules("ambush")
	if st.has("spring_at"):
		if best.sim_time >= float(st.spring_at):
			for o: Dictionary in best.occupants:
				if o == rec or SiteSense.together(rec, o):
					(o.stage as Dictionary)["sprung"] = true
					o["called_slot"] = int(st.slot)
					o["quiet_until"] = best.sim_time + float(SiteStage.rules("alarm").get("again_s", 40.0))
					(o.sense as Dictionary)["known"] = best.sim_time
		return true
	for row: Dictionary in rows:
		var a := row.get("actor") as RigActor
		if a == null or not is_instance_valid(a) or bool(row.get("untouchable", false)):
			continue
		var c := best.world_to_cell(a.global_position)
		var near := a.global_position.distance_to(best.cell_to_world(rec.cell as Vector3)) <= float(A.get("near_m", 2.2))
		if not near and not inside(st, c):
			continue
		if near or deep(st, c) >= float(A.get("deep", 0.5)):
			for o: Dictionary in best.occupants:
				if (o == rec or SiteSense.together(rec, o)) and not (o.stage as Dictionary).has("spring_at"):
					(o.stage as Dictionary)["spring_at"] = best.sim_time + float(A.get("warn_s", 0.9))
					(o.stage as Dictionary)["slot"] = int(row.get("slot", 0))
			best.stirring.emit(String(rec.id), best._body_pos(rec))
			best._say("stir", SiteStage.line("ambush"))
			return true
	return true


static func inside(st: Dictionary, c: Vector3) -> bool:
	var lo: Vector3 = st.lo
	var hi: Vector3 = st.hi
	return c.x >= lo.x and c.x <= hi.x and c.z >= lo.z and c.z <= hi.z and c.y >= lo.y - 12.0 and c.y <= hi.y


## How far into the room `c` is, from the door he comes in by: 0 there, 1 at its other end.
static func deep(st: Dictionary, c: Vector3) -> float:
	var mid: Vector3 = ((st.lo as Vector3) + (st.hi as Vector3)) * 0.5
	var into := (mid - (st.door as Vector3)) * Vector3(1, 0, 1)
	if into.length() < 8.0:
		return 1.0 - clampf((c - mid).length() / maxf((st.hi as Vector3).x - mid.x, 1.0), 0.0, 1.0)
	return ((c - (st.door as Vector3)) * Vector3(1, 0, 1)).dot(into.normalized()) / (into.length() * 2.0)


## Two parties at odds: each has at the nearest of the other, blow for blow, while there is somebody by to see it.
static func _odds(best: DungeonBestiary, rec: Dictionary, st: Dictionary, rows: Array) -> bool:
	var O := SiteStage.rules("odds")
	st["at_it"] = false
	var me := Vector3(rec.cell)
	var by := false
	for row: Dictionary in rows:
		var a := row.get("actor") as RigActor
		by = by or (a != null and is_instance_valid(a) and a.global_position.distance_to(best.cell_to_world(me)) <= float(O.get("watch_m", 26.0)))
	if not by:
		return false
	var foe := {}
	var fd := INF
	for o: Dictionary in best.occupants:
		var os: Dictionary = o.get("stage", {})
		if bool(o.alive) and String(os.get("room", "")) == String(st.room) and String(os.get("kind", "")) == "odds" and bool(os.rival) != bool(st.rival) and Vector3(o.cell).distance_to(me) < fd:
			fd = Vector3(o.cell).distance_to(me)
			foe = o
	if foe.is_empty():
		return false
	st["at_it"] = true
	best._face(rec, best.cell_to_world(foe.cell as Vector3))
	var want := (float(rec.radius) + float(foe.radius) + 0.7) / S
	if fd > want:
		if best.wall_between(me, foe.cell as Vector3) and best.paths != null:
			var w: Dictionary = st.get("leg", {})
			if w.is_empty() or best.sim_time - float(w.t) > 1.5:
				w = {way = best.paths.way(me, foe.cell as Vector3, best._wide(rec)), i = 0, t = best.sim_time}
				st["leg"] = w
			best._along(rec, w, DungeonBestiary.AI_WALK_MPS)
		else:
			var to := ((foe.cell as Vector3) - me) * Vector3(1, 0, 1)
			best._walk(rec, me, me + to.normalized() * minf(fd - want, DungeonBestiary.AI_WALK_MPS / DungeonBestiary.AI_HZ / S))
		return true
	if best.sim_time < float(st.get("next", 0.0)):
		return true
	var every: Array = O.get("blow_every", [1.5, 2.6])
	var n := int(st.get("n", 0)) + 1
	st["n"] = n
	st["next"] = best.sim_time + lerpf(float(every[0]), float(every[1]), RealmRng.draw_float_range(best.dungeon_seed, int(rec.uid), RealmRng.STREAM_MON_SPAWN, 7000 + n, 0, 0.0, 1.0))
	rec.attack_t = 0.0
	rec.swing_n = int(rec.swing_n) + 1
	foe.hurt_t = 0.0
	var ai: MonsterAI = foe.ai
	ai.hp = maxf(0.0, ai.hp - ai.max_hp * float(O.get("blow_share", 0.07)))
	if ai.hp <= 0.0:
		foe.alive = false
		foe.awake = false
		foe.corpse_t = 0.0
		foe.loot_rolled = true
		var fell: Variant = best.get_meta(&"stage_fell", null)
		if fell is Callable and (fell as Callable).is_valid():
			(fell as Callable).call({defeated = true, target_id = String(foe.id), target_kind = String(foe.species), slot = 0, source = "odds"})
	return true

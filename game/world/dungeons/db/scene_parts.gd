class_name SceneParts
extends RefCounted
## Cloud DB: what the bodies of a scene do by their own step (docs/cloud/db/SENSES.md), beside where they stand and what they are at
## (SiteScenes). Asked by DungeonBestiary:
##   seat(best, plan, built)    a level's bodies just fielded: their senses (SiteSense), and the part a pack's `scene` gives them:
##                                waits: true | {deep, near_m}   they lie in wait for him
##                                odds: "a" | "b"                two packs of one room fight each other
##   idle(best, rec, rows)      a body that knows of nobody turns to a call it heard, waits, or has at the other side; true when that
##                              took its step
## `fell` (best's meta `scene_fell`: Callable(hit)): one of two at odds fell to the other; the place counts it.

const S := 1.0 / 16.0


static func seat(best: DungeonBestiary, plan: Dictionary, built: Dictionary) -> int:
	if best == null or not SiteSense.on(plan):
		return 0
	var lines := {}
	for pk: Dictionary in (plan.occupants as Dictionary).packs:
		lines["site_" + SiteDungeonSave.pack_key(pk)] = pk
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var tree := {}
	var n := 0
	for rec: Dictionary in best.occupants:
		SiteSense.give(rec, String(best.delve.get("id", "wayfarer")))
		n += 1
		var pk: Dictionary = lines.get(String(rec.id).get_slice("#", 0), {})
		var sc: Dictionary = pk.get("scene", {})
		var room := String(pk.get("room", ""))
		var rm: Dictionary = (built.rooms as Dictionary).get(room, {})
		if rm.is_empty() or not (sc.has("waits") or sc.has("odds")):
			continue
		if tree.is_empty():
			tree = SiteMission._tree(SiteMission.graph(plan), String((plan.levels[0] as Dictionary).entry))
		var st := {kind = "odds" if sc.has("odds") else "waits", side = String(sc.get("odds", "")), room = room,
			lo = Vector3((rm.lo as Vector3i) - origin), hi = Vector3((rm.hi as Vector3i) - origin), door = _door(plan, built, tree, room)}
		if sc.get("waits") is Dictionary:
			st["own"] = sc.waits
		rec["part"] = st
	return n


## Where he comes into `room` from the way in, in cells.
static func _door(plan: Dictionary, built: Dictionary, tree: Dictionary, room: String) -> Vector3:
	var C := {rooms = built.rooms, origin = built.get("origin", Vector3i.ZERO)}
	var from := String(tree.get(room, ""))
	if from == "" or SiteMission._lvl(from) != SiteMission._lvl(room):
		return SitePostsLive._mid(C, room)
	return SitePostsLive._door(plan, C, from, room)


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
	var st: Dictionary = rec.get("part", {})
	match String(st.get("kind", "")):
		"waits":
			return _waits(best, rec, st, rows)
		"odds":
			return _odds(best, rec, st, rows)
	return false


## They stand still until he is well in, or all but treads on one.
static func _waits(best: DungeonBestiary, rec: Dictionary, st: Dictionary, rows: Array) -> bool:
	if bool(st.get("sprung", false)) or not st.has("lo"):
		return false
	var A := SiteSense.rules("waits")
	var own: Dictionary = st.get("own", {})
	if st.has("spring_at"):
		if best.sim_time >= float(st.spring_at):
			for o: Dictionary in best.occupants:
				if o == rec or _with(rec, o):
					(o.part as Dictionary)["sprung"] = true
					o["called_slot"] = int(st.slot)
					o["quiet_until"] = best.sim_time + float(SiteSense.rules("alarm").get("again_s", 40.0))
					(o.sense as Dictionary)["known"] = best.sim_time
		return true
	for row: Dictionary in rows:
		var a := row.get("actor") as RigActor
		if a == null or not is_instance_valid(a) or bool(row.get("untouchable", false)):
			continue
		var c := best.world_to_cell(a.global_position)
		var near := a.global_position.distance_to(best.cell_to_world(rec.cell as Vector3)) <= float(own.get("near_m", A.get("near_m", 1.4)))
		if not near and not inside(st, c):
			continue
		if near or deep(st, c) >= float(own.get("deep", A.get("deep", 0.5))):
			for o: Dictionary in best.occupants:
				if (o == rec or _with(rec, o)) and not (o.part as Dictionary).has("spring_at"):
					(o.part as Dictionary)["spring_at"] = best.sim_time + float(A.get("warn_s", 0.9))
					(o.part as Dictionary)["slot"] = int(row.get("slot", 0))
			best.stirring.emit(String(rec.id), best._body_pos(rec))
			best._say("stir", SiteSense.line("waits"))
			return true
	return true


## Another who waits in the same room.
static func _with(a: Dictionary, b: Dictionary) -> bool:
	return String((b.get("part", {}) as Dictionary).get("kind", "")) == "waits" and String((b.part as Dictionary).room) == String((a.part as Dictionary).room)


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
	var O := SiteSense.rules("odds")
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
		var os: Dictionary = o.get("part", {})
		if bool(o.alive) and String(os.get("room", "")) == String(st.room) and String(os.get("kind", "")) == "odds" and String(os.side) != String(st.side) and Vector3(o.cell).distance_to(me) < fd:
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
		var fell: Variant = best.get_meta(&"scene_fell", null)
		if fell is Callable and (fell as Callable).is_valid():
			(fell as Callable).call({defeated = true, target_id = String(foe.id), target_kind = String(foe.species), slot = 0, source = "odds"})
	return true

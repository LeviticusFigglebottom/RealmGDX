class_name DungeonWatch
extends RefCounted
## Those who live in a dungeon keep a day (data/themes/<theme>/dungeons/watch.json): at every bell the watch changes. Some
## stand guard in the doorways and notice more, some sleep and notice little, some are out for food and not there at all, the
## rest sit about. So the same place at noon and at midnight is another raid. Who does what is drawn from the place's seed,
## the day and the bell, the same for every player and after a load; nothing of it is saved.
##
##   away(rows, seed, tick)       on a worker, before the level is built: the rows of SiteDungeonOccupants.plan less those out
##   on_the_hour(best, built, ..) on a bestiary that has just been set up: each at his place for this hour; and at a bell while
##                                a hero is in the level: who is not awake gets up and walks to his new place (one who is
##                                out comes back with the next hero who enters; none goes while one is there)

const TABLE := "dungeons/watch.json"
const GUARD := "guard"
const SLEEP := "sleep"
const OUT := "out"
const IDLE := "idle"
const DOOR_IN := 14.0                       # a guard stands this many cells inside the doorway he keeps


## Whether this plan's people keep a day: a plan says `watch: 1`. No planner writes it, so every place that is there today keeps
## the people it had at every hour.
static func kept(plan: Dictionary) -> bool:
	return int(plan.get("watch", 0)) == 1


static func table() -> Dictionary:
	return ThemeData.table(TABLE)


static func rhythm_of(species: String) -> Dictionary:
	var t := table()
	return (t.get("rhythms", {}) as Dictionary).get(String((t.get("peoples", {}) as Dictionary).get(species, "")), {})


## The watch that stands at `tick` for a rhythm: [index of the bell, a number that is another at every change].
static func bell_at(rhythm: Dictionary, tick: int) -> Array:
	var hour := posmod(tick, 1440) / 60.0
	var bells: Array = rhythm.bells
	var best := -1
	var since := 99.0
	for i in bells.size():
		var ago := fposmod(hour - float(bells[i]), 24.0)
		if ago < since:
			since = ago
			best = i
	var began := tick - roundi(since * 60.0)
	return [best, floori(began / 60.0)]


## Who does what: `ids` of one species -> role. Shares are of the whole number, so a pack of four has its one guard.
static func roles(ids: Array, species: String, p_seed: int, tick: int) -> Dictionary:
	var out := {}
	var rh := rhythm_of(species)
	if rh.is_empty():
		return out
	var bell := bell_at(rh, tick)
	var share: Dictionary = (rh.watch as Array)[int(bell[0])]
	var order: Array = []
	for id: String in ids:
		order.append([RealmRng.hash_string("%s|%d|%d" % [id, p_seed, int(bell[1])]), id])
	order.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and String(a[1]) < String(b[1])))
	var n := order.size()
	var guards := maxi(1, roundi(n * float(share.guard)))
	var gone := mini(n - guards, floori(n * float(share.out) + posmod(RealmRng.hash_string("%s|%d|%d" % [species, p_seed, int(bell[1])]), 1000) * 0.001) if float(share.out) > 0.0 else 0)
	var asleep := mini(n - guards - gone, roundi(n * float(share.sleep)))
	for i in n:
		out[String((order[i] as Array)[1])] = GUARD if i < guards else (OUT if i < guards + gone else (SLEEP if i < guards + gone + asleep else IDLE))
	return out


## The rows of a level without those who are out now. A boss and what follows him in his room never go.
static func away(rows: Array, p_seed: int, tick: int) -> Array:
	var by: Dictionary = {}
	for r: Dictionary in rows:
		if not _keeps_no_day(r):
			(by.get_or_add(String(r.species), []) as Array).append(String(r.id))
	var gone := {}
	for sp: String in by:
		var ro := roles(by[sp] as Array, sp, p_seed, tick)
		for id: String in ro:
			if String(ro[id]) == OUT:
				gone[id] = true
	return rows if gone.is_empty() else rows.filter(func(r: Dictionary) -> bool: return not gone.has(String(r.id)))


static func _keeps_no_day(r: Dictionary) -> bool:
	return String(r.get("role", "")) == "boss" or bool(r.get("boss", false)) or String(r.get("moment", "")) != ""


## The ids among `rows` that keep no day here (the boss and his own).
static func keepers(rows: Array) -> Array:
	return rows.filter(_keeps_no_day).map(func(r: Dictionary) -> String: return String(r.id))


## Which watch stands for everybody in `best`: another text at every bell of anyone's rhythm.
static func bells(best: DungeonBestiary, tick: int) -> String:
	var seen := {}
	for rec: Dictionary in best.occupants:
		var rh := rhythm_of(String(rec.species))
		if not rh.is_empty():
			seen[String(rec.species)] = int(bell_at(rh, tick)[1])
	return str(seen)


## Ask as often as you like: the first time it sets the watch of the hour (each at his place), at a bell it changes it (they
## walk there), otherwise nothing. `keep`: ids that keep no day here. Returns {role: how many} when it did something.
static func on_the_hour(best: DungeonBestiary, built: Dictionary, p_seed: int, tick: int, keep: Array = []) -> Dictionary:
	var now := bells(best, tick)
	if now == best.watch_bells:
		return {}
	var first := best.watch_bells == ""
	best.watch_bells = now
	return _deal(best, built, p_seed, tick, keep, first)


static func _deal(best: DungeonBestiary, built: Dictionary, p_seed: int, tick: int, keep: Array, at_once: bool) -> Dictionary:
	var by: Dictionary = {}
	for rec: Dictionary in best.occupants:
		if keep.has(String(rec.id)) or bool(rec.get("lurk", false)) or bool(rec.get("dormant", false)):
			continue
		(by.get_or_add(String(rec.species), []) as Array).append(String(rec.id))
	var n := {}
	var wakes: Dictionary = table().get("wake", {})
	var taken: Array[Vector3] = []
	for sp: String in by:
		var ro := roles(by[sp] as Array, sp, p_seed, tick)
		for rec2: Dictionary in best.occupants:
			var role := String(ro.get(String(rec2.id), ""))
			if role == "" or not bool(rec2.alive):
				continue
			if role == OUT:                              # he is here, so he sits: only a level that is built anew can be without him
				role = IDLE
			n[role] = int(n.get(role, 0)) + 1
			if not rec2.has("place"):
				rec2["place"] = rec2.home                 # where the plan set him down
				rec2["wake_own"] = float(rec2.get("wake_m", DungeonBestiary.WAKE_M))
			rec2["watch"] = role
			rec2["wake_m"] = float(rec2.wake_own) * float(wakes.get(role, 1.0))
			var to: Vector3 = rec2.place
			if role == GUARD:
				var post := _post(best, built, rec2, taken)
				to = post[0]
				rec2["watch_yaw"] = float(post[1])
				taken.append(to)
				rec2["doing"] = "stand"
			else:
				rec2.erase("watch_yaw")
				rec2["doing"] = "rest" if role == SLEEP else ("feed" if posmod(int(rec2.uid), 3) == 1 else "rest")
			rec2.home = to
			if at_once and not bool(rec2.awake):
				rec2.cell = to
				if rec2.has("watch_yaw"):
					rec2.yaw = float(rec2.watch_yaw)
	return n


## The doorway of his own room (or, for a second guard, the next one) that looks toward the way in, and which way he faces.
static func _post(best: DungeonBestiary, built: Dictionary, rec: Dictionary, taken: Array[Vector3]) -> Array:
	var rooms: Dictionary = built.get("rooms", {})
	var rid := String(rec.room_id)
	var rm: Dictionary = rooms.get(rid, rooms.get(StringName(rid), {}))
	var place: Vector3 = rec.place
	if rm.is_empty() or (rm.get("exits", []) as Array).is_empty():
		return [place, float(rec.yaw)]
	var o := Vector3(built.get("origin", Vector3i.ZERO) as Vector3i)
	var mid := (Vector3(rm.lo as Vector3i) + Vector3(rm.hi as Vector3i)) * 0.5 - o
	var entry := Vector3(built.get("entrance_pos", Vector3i.ZERO) as Vector3i) - o
	var doors: Array = []
	for e: Variant in rm.exits:
		doors.append(Vector3(e as Vector3i) - o)
	doors.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(entry) < b.distance_squared_to(entry))
	for d: Vector3 in doors:
		var inward := Vector3(mid.x - d.x, 0.0, mid.z - d.z).normalized()
		for side: float in [1.0, -1.0]:                     # beside the way, not in it
			var want := d + inward * DOOR_IN + inward.rotated(Vector3.UP, PI * 0.5) * 12.0 * side
			var st := best._stand_at(want)
			if st.x < 0 or absf(float(st.y) - place.y) > 6.0 or best.wall_between(Vector3(st), mid + Vector3(0.0, place.y - mid.y, 0.0)):
				continue
			var at := Vector3(st)
			if taken.any(func(q: Vector3) -> bool: return q.distance_to(at) < 12.0):
				continue
			if best.paths != null and best.paths.graph.get_point_count() > 0 and best.paths.way(place, at).is_empty():
				continue
			return [at, atan2(-inward.x, -inward.z)]
	return [place, float(rec.yaw)]

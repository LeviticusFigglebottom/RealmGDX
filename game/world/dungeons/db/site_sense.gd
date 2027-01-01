class_name SiteSense
extends RefCounted
## Cloud DB: who of a site dungeon sees, hears and calls whom (docs/cloud/db/SENSES.md, numbers in senses.json).
## Only a place that asks for it (`on`): its plan says `senses`, or a pack of it has a scene. Any other keeps what it had.
## A body with `sense` in its record is asked here; one without it (the barrow, the lairs, a place begun before) as it always was.
##   sight   a line of sight before it, as far as his gait and his light let it
##   hearing by the way sound goes: round corners, through open doors, not through a shut one
##   alarm   whoever finds him calls; its party comes at once, others when the sound has reached them
##   struck  a body that knew of nobody is hit: it cries, and who sees it comes
##   lost    neither seen nor heard for lose_s: it goes to where it last knew him (not to where he is), looks about, and home again
## Node-free, one body at a time, no raw RNG.

const S := 1.0 / 16.0
const DATA_REL := "dungeons/db/senses.json"
const TEXT_SUB := "dungeons/senses_text.json"

static var _doc: Dictionary = {}
static var _text: Dictionary = {}
static var _text_theme := ""


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json(DATA_REL)
		_doc = v if v is Dictionary else {}
	return _doc


static func rules(section: String) -> Dictionary:
	return doc().get(section, {}) as Dictionary


## The theme's line at `path` ("alarm/folk"): "" when it has none.
static func line(path: String) -> String:
	if _text.is_empty() or _text_theme != ThemeData.active_id():
		var t: Variant = ThemeData.load_json(TEXT_SUB)
		_text = t if t is Dictionary else {}
		_text_theme = ThemeData.active_id()
	var v: Variant = _text
	for k: String in path.split("/"):
		v = (v as Dictionary).get(k, "") if v is Dictionary else ""
	return String(v) if v is String else ""


static func on(plan: Dictionary) -> bool:
	if int(plan.get("senses", 0)) >= 1:
		return true
	return ((plan.get("occupants", {}) as Dictionary).get("packs", []) as Array).any(func(pk: Dictionary) -> bool: return pk.has("scene"))


static func give(rec: Dictionary, delve_id: String) -> void:
	var A := rules("alarm")
	rec["sense"] = {call_m = float((A.get("call_m", {}) as Dictionary).get(delve_id, 14.0)), most = int((A.get("most", {}) as Dictionary).get(delve_id, 2)), next = 0.0, known = -1.0}


## How near `row`'s player may come before `rec` could notice him; `base` is the common distance as the delve setting has it.
static func wake(best: DungeonBestiary, rec: Dictionary, row: Dictionary, base: float) -> float:
	if lies_in_wait(rec):
		return 0.0                                      # (SceneParts._waits says when)
	var N := rules("sense")
	var g := PostHold.gait(row)
	var k := base / DungeonBestiary.WAKE_M              # (the setting's wits, and what quiets them)
	return maxf(sees_m(best, rec, row, g, N), hears_m(rec, g, N)) * k


static func hears_m(rec: Dictionary, g: String, N: Dictionary) -> float:
	return float((N.get("hear_m", {}) as Dictionary).get(g, 5.0)) * (float(N.get("at_odds_k", 0.45)) if busy(rec) else 1.0)


static func sees_m(best: DungeonBestiary, rec: Dictionary, row: Dictionary, g: String, N: Dictionary) -> float:
	var a := row.get("actor") as RigActor
	if a == null or not is_instance_valid(a):
		return 0.0
	var to := a.global_position - best.cell_to_world(rec.cell as Vector3)
	var flat := Vector2(to.x, to.z)
	var turned := 1.0 if flat.length() < 0.5 else flat.normalized().dot(Vector2(sin(float(rec.yaw)), cos(float(rec.yaw))))
	if turned < float(N.get("side", -0.2)):
		return 0.0
	var m := float((N.get("see_m", {}) as Dictionary).get(g, 16.0))
	if not bool(row.get("lit", true)):
		m *= float(N.get("dark_k", 0.7))
	if turned < float(N.get("front", 0.35)):
		m *= float(N.get("side_k", 0.45))
	return m * (float(N.get("at_odds_k", 0.45)) if busy(rec) else 1.0)


static func lies_in_wait(rec: Dictionary) -> bool:
	var st: Dictionary = rec.get("part", {})
	return String(st.get("kind", "")) == "waits" and not bool(st.get("sprung", false))


## It is taken up with somebody else.
static func busy(rec: Dictionary) -> bool:
	return bool((rec.get("part", {}) as Dictionary).get("at_it", false))


## Whether it sees or hears him from where it stands (he is within `wake`).
static func knows(best: DungeonBestiary, rec: Dictionary, row: Dictionary, hero_w: Vector3) -> bool:
	var st: Dictionary = rec.sense
	if best.sim_time < float(st.next):                   # a look every so often: a line through the stone costs
		return false
	var N := rules("sense")
	st.next = best.sim_time + float(N.get("every_s", 0.25))
	return perceives(best, rec, row, hero_w)


static func perceives(best: DungeonBestiary, rec: Dictionary, row: Dictionary, hero_w: Vector3) -> bool:
	var N := rules("sense")
	var g := PostHold.gait(row)
	var hero := best.world_to_cell(hero_w)
	var me := Vector3(rec.cell)
	var d := hero_w.distance_to(best.cell_to_world(me))
	var k := float(rec.get("wake_m", DungeonBestiary.WAKE_M)) / DungeonBestiary.WAKE_M
	if d <= sees_m(best, rec, row, g, N) * k and not best.wall_between(me, hero):
		return true
	var h := hears_m(rec, g, N) * k
	return d <= h and heard_m(best, me, hero) <= h


## Metres of way from `a` to `b` (cells) for a sound: INF when a shut door or the rock ends it.
static func heard_m(best: DungeonBestiary, a: Vector3, b: Vector3) -> float:
	if best.paths == null or best.paths.graph.get_point_count() == 0 or not best.parted(a, b):
		return a.distance_to(b) * S
	var way := best.paths.way(a, b)
	if way.is_empty() or way[-1].distance_to(b) * S > 1.6:
		return INF
	return (DungeonPaths.length_of(way) + way[0].distance_to(a)) * S


## `rec` has just found `slot`'s hero. Its party knows at once; others in earshot turn to the sound when it has come to them
## (SceneParts.idle, `hark`). Returns how many it has roused.
static func alarm(best: DungeonBestiary, rec: Dictionary, slot: int) -> int:
	var st: Dictionary = rec.sense
	st["known"] = best.sim_time
	rec["asleep"] = false
	rec["unaware"] = false
	rec.erase("hark")
	if best.sim_time < float(rec.get("quiet_until", -1.0)):
		return 0
	var A := rules("alarm")
	rec["quiet_until"] = best.sim_time + float(A.get("again_s", 40.0))
	var me := Vector3(rec.cell)
	var n := 0
	var far: Array = []
	for o: Dictionary in best.occupants:
		if o == rec or not bool(o.alive) or bool(o.awake) or not o.has("sense") or o.has("post") or o.has("db_boss") or bool(o.get("db_held", false)) or bool(o.get("watch", false)) or bool(o.get("dormant", false)):
			continue
		if together(rec, o):
			o["called_slot"] = slot
			o["quiet_until"] = rec.quiet_until
			(o.sense as Dictionary)["known"] = best.sim_time
			o["asleep"] = false
			n += 1
		elif not busy(o) and Vector3(o.cell).distance_to(me) * S <= float(st.call_m) and float(o.get("rise_at", -1.0)) < 0.0:
			far.append([Vector3(o.cell).distance_to(me), o])
	far.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var heard := 0
	for f: Array in far.slice(0, int(st.most) * 2):
		if heard >= int(st.most):
			break
		var o: Dictionary = f[1]
		var m := heard_m(best, me, Vector3(o.cell))
		if m > float(st.call_m):
			continue
		o["hark"] = {slot = slot, at = best.sim_time + float(A.get("after_s", 0.8)) + m / float(A.get("sound_mps", 14.0)), from = me}
		o["quiet_until"] = rec.quiet_until
		heard += 1
	if heard > 0:
		best._say("alarm", line("alarm/" + voice(rec)))
	return n + heard


## A body that knew of nobody is struck. While it lives it cries out as one that has found him; whoever sees it struck comes, dead or
## alive: a room is not shot empty one by one, the others standing by. (The weapons lane's rule, e642390ab2, taken over: for an arrow
## it holds in every place; where there are senses a blade from behind is seen too, and a sentinel felled out of sight falls unheard.)
const STRUCK_SEEN_M := 9.0
static var planted_deaf := false       # (tests)

static func struck(best: DungeonBestiary, rec: Dictionary, slot: int, from_afar: bool) -> int:
	var minds := rec.has("sense")
	if planted_deaf or slot < 0 or not (minds or from_afar):
		return 0
	if minds:
		(rec.sense as Dictionary)["known"] = best.sim_time
		if bool(rec.alive):
			alarm(best, rec, slot)
	else:
		DelveWits.call_for_help(best.occupants, rec, slot, S, "wake")
	var n := 0
	for o: Dictionary in best.occupants:
		if o == rec or not bool(o.alive) or bool(o.awake) or bool(o.get("lurk", false)) or bool(o.get("asleep", false)) or int(o.get("called_slot", -1)) >= 0 \
				or bool(o.get("db_seated", false)) \
				or Vector3(o.cell).distance_to(Vector3(rec.cell)) * S > STRUCK_SEEN_M or best.parted(Vector3(rec.cell), Vector3(o.cell)):
			continue
		if minds and not _faces(o, Vector3(rec.cell)):
			continue
		o["called_slot"] = slot                        # (one of a lord's household who is held back knows it, and comes when he is let go)
		if o.has("sense"):
			(o.sense as Dictionary)["known"] = best.sim_time
		n += 1
	return n


## A shot of `slot` has struck wood or stone at `at` (world) and nobody: whoever knew of nothing within NEAR_SHOT_M of it, on the same
## side of any wall, turns to it and goes to see; a sleeper takes a moment longer. Whoever ends an arrow's flight calls this. How many.
const NEAR_SHOT_M := 3.5

static func near_shot(best: DungeonBestiary, at: Vector3, slot: int) -> int:
	if planted_deaf or slot < 0:
		return 0
	var c := best.world_to_cell(at)
	var n := 0
	for o: Dictionary in best.occupants:
		if not bool(o.alive) or bool(o.awake) or bool(o.get("lurk", false)) or int(o.get("called_slot", -1)) >= 0 or o.has("hark") or o.has("db_boss") \
				or bool(o.get("db_held", false)) or bool(o.get("db_seated", false)) or bool(o.get("dormant", false)) \
				or Vector3(o.cell).distance_to(c) * S > NEAR_SHOT_M or best.parted(Vector3(o.cell), c):
			continue
		if o.has("sense"):
			o["hark"] = {slot = slot, at = best.sim_time + (1.4 if bool(o.get("asleep", false)) else 0.6), from = c}
			o["asleep"] = false
		else:
			o["called_slot"] = slot
		n += 1
	return n


## Is `c` before it or beside it, not behind its back?
static func _faces(o: Dictionary, c: Vector3) -> bool:
	var to := (c - Vector3(o.cell)) * Vector3(1, 0, 1)
	return to.length() < 8.0 or to.normalized().dot(Vector3(sin(float(o.yaw)), 0.0, cos(float(o.yaw)))) >= float(rules("sense").get("side", -0.2))


## How it calls: "folk" with words, "hollow" with what it has, else a beast's.
static func voice(rec: Dictionary) -> String:
	var a := SitePosts.archetype(String(rec.species))
	for v: String in ["folk", "hollow"]:
		if (rules("alarm").get(v, []) as Array).has(a):
			return v
	return "beast"


## They stand in one room and are not at odds: what one knows the other knows.
static func together(a: Dictionary, b: Dictionary) -> bool:
	return String(a.room_id) == String(b.room_id) and String((a.get("part", {}) as Dictionary).get("side", "")) == String((b.get("part", {}) as Dictionary).get("side", ""))


## Awake: has it neither seen nor heard any of them for lose_s? Then it forgets who called and who struck it.
static func lost(best: DungeonBestiary, rec: Dictionary, q: Dictionary, rows: Array) -> bool:
	var st: Dictionary = rec.sense
	var row := DungeonBestiary._row_for(rows, int(q.slot))
	if row.is_empty():
		return false
	if best.sim_time >= float(st.next):
		st.next = best.sim_time + float(rules("sense").get("every_s", 0.25))
		var at := (q.actor as RigActor).global_position
		if float(q.dist) < 2.5 or _still_knows(best, rec, row, at):
			st["known"] = best.sim_time
			rec["last_hero"] = best.world_to_cell(at)
	if best.sim_time - float(st.known) <= float(rules("sense").get("lose_s", 7.0)):
		return false
	forget(rec)
	return true


## On his track it looks all round it, and an open line is enough however he creeps.
static func _still_knows(best: DungeonBestiary, rec: Dictionary, row: Dictionary, at: Vector3) -> bool:
	if not best.wall_between(Vector3(rec.cell), best.world_to_cell(at)):
		return true
	return heard_m(best, Vector3(rec.cell), best.world_to_cell(at)) <= hears_m(rec, PostHold.gait(row), rules("sense")) * 1.5


static func forget(rec: Dictionary) -> void:
	rec["called_slot"] = -1
	rec["hurt_by_slot"] = -1
	rec["lost_t"] = -1.0

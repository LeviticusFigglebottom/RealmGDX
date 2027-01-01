class_name SiteScenes
extends Node
## A fight as a small scene (DUNGEON_DIRECTION section 5): who stands where, facing where, doing what, before he comes. Only
## packs laid out by hand have one (SitePreset: `scene` of a pack); every other pack stands as it always did.
##   scene {at: [[x, z, degrees], ...]   each body's place (the level's own voxels) and where it looks (0 south, 90 east)
##          doing: "rest" | "feed" | ...  the clip it plays until it knows of him
##          asleep: true                  it lies asleep: only noise and his gait wake it (PostHold). What can knit its bones
##                                        together lies as a heap, and stands up when he comes too near
##          unaware: true                 its back is turned to its work: it hears him only from near by
##          walk: [[[x, z], ...], ...]}   body by body, the round it goes, to and fro ([] : it stays)
## `stand` and `lay` are pure (the level's worker); `make` puts one of these under a mounted level, which keeps the bodies to it.

const NODE_NAME := "SiteScenes"
const NEAR := 26.0                       # voxels a body may stand from the place its author gave it
const PAUSE_S := 1.6                      # at each end of its round it looks about
const WALK_MPS := 1.0

var best: DungeonBestiary = null
var heaps: Array = []                    # the ids of those who lie as bones yet
var rounds: Dictionary = {}              # body id -> {pts, i, way, wait}
var _at := 0.0


## The stand cell nearest to the place of body `bi` of pack `pk`; (-1, -1, -1) when its author gave none.
static func stand(pk: Dictionary, bi: int, pool: Array) -> Vector3i:
	var out := Vector3i(-1, -1, -1)
	var at: Array = (pk.get("scene", {}) as Dictionary).get("at", [])
	if bi >= at.size():
		return out
	var want := Vector2(float(at[bi][0]), float(at[bi][1]))
	var least := NEAR
	for c: Vector3i in pool:
		var d := Vector2(c.x, c.z).distance_to(want)
		if d < least:
			least = d
			out = c
	return out


static func lay(row: Dictionary, pk: Dictionary, bi: int) -> void:
	var sc: Dictionary = pk.get("scene", {})
	if sc.is_empty():
		return
	var at: Array = sc.get("at", [])
	if bi < at.size() and (at[bi] as Array).size() > 2:
		row.yaw = snappedf(deg_to_rad(float(at[bi][2])), 0.0001)
	var walk: Array = sc.get("walk", [])
	row["scene"] = {doing = String(sc.get("doing", "")), asleep = bool(sc.get("asleep", false)), unaware = bool(sc.get("unaware", false)),
		walk = walk[bi] if bi < walk.size() else []}


static func make(prep: Dictionary, bestiary: DungeonBestiary) -> SiteScenes:
	if bestiary == null:
		return null
	var n := SiteScenes.new()
	n.name = NODE_NAME
	n.best = bestiary
	var any := false
	for o: Dictionary in prep.get("occupants", []):
		var sc: Dictionary = o.get("scene", {})
		var rec := bestiary.find("site_%s" % String(o.id)) if not sc.is_empty() else {}
		if rec.is_empty():
			continue
		any = true
		if String(sc.doing) != "":
			rec["own_day"] = true
			rec["doing"] = String(sc.doing)
		if bool(sc.asleep):
			if float(rec.rise_s) > 0.0 and (not bool(rec.alive) and float(rec.rise_at) > DungeonBestiary.DORMANT_AT * 0.5 \
					or bool(rec.alive) and not bool(rec.awake) and (rec.ai as MonsterAI).hp >= (rec.ai as MonsterAI).max_hp and not bool(rec.risen)):
				rec.merge({alive = false, dormant = true, waking = false, stir_said = false, corpse_t = 2.0, rise_at = DungeonBestiary.DORMANT_AT}, true)
				n.heaps.append(String(rec.id))
			else:
				rec["asleep"] = true
		if bool(sc.unaware):
			rec["unaware"] = true
		if bool(sc.unaware) or bool(rec.get("asleep", false)):
			PostHold.first_blow(rec)
		var pts: Array = [rec.home]
		for q: Array in sc.walk:
			pts.append(Vector3(float(q[0]), (rec.cell as Vector3).y, float(q[1])))
		if pts.size() > 1:
			n.rounds[String(rec.id)] = {pts = pts, i = 1, way = {}, wait = PAUSE_S}
	if not any:
		n.free()
		return null
	return n


func _physics_process(_dt: float) -> void:
	if best == null or not is_instance_valid(best) or best.paths == null:
		return
	while _at + 1.0 / DungeonBestiary.AI_HZ <= best.sim_time:
		_at = maxf(_at + 1.0 / DungeonBestiary.AI_HZ, best.sim_time - 0.5)
		for id: String in rounds:
			_step(best.find(id), rounds[id])
		for id2: String in heaps.duplicate():
			_lie(best.find(id2))


## Bones that lie until a foot falls too near: as near as any sleeper lets him come, by his gait (PostHold).
func _lie(rec: Dictionary) -> void:
	if rec.is_empty() or bool(rec.alive) or bool(rec.bones_broken) or not bool(rec.get("dormant", false)):
		heaps.erase(String(rec.get("id", "")))
		return
	if bool(rec.waking):
		return
	var at := best.cell_to_world(rec.cell as Vector3)
	var wake: Dictionary = SitePosts.rules("asleep").get("wake_m", {})
	for row: Dictionary in best._rows:
		var a := row.get("actor") as RigActor
		if a != null and is_instance_valid(a) and not a.is_down() and absf(a.global_position.y - at.y) < 2.0 \
				and a.global_position.distance_to(at) < float(wake.get(PostHold.gait(row), 2.4)):
			rec.waking = true
			rec.rise_at = best.sim_time + DungeonBestiary.STIR_S
			return


## One step of its round, while it knows of nobody and nobody has struck it.
func _step(rec: Dictionary, r: Dictionary) -> void:
	if rec.is_empty() or not bool(rec.alive) or bool(rec.awake) or rec.has("hark") or float(rec.reel_t) > 0.0 or not (rec.get("hunt", {}) as Dictionary).is_empty():
		return
	if float(r.wait) > 0.0:
		r.wait = float(r.wait) - 1.0 / DungeonBestiary.AI_HZ
		return
	if (r.way as Dictionary).is_empty():
		r.way = {way = best.paths.way(Vector3(rec.cell), (r.pts as Array)[int(r.i)], best._wide(rec)), i = 0}
	if not best._along(rec, r.way, WALK_MPS):
		r.i = posmod(int(r.i) + 1, (r.pts as Array).size())
		r.way = {}
		r.wait = PAUSE_S
	rec.home = Vector3(rec.cell)             # (or it would think itself astray, and walk back)

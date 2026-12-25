class_name PostHold
extends RefCounted
## Cloud DB: how the bodies of SitePosts stand, sleep and shoot (docs/cloud/db/POSTS.md). DungeonBestiary asks here at a
## few points; a body without these fields costs one dictionary look and stands as it always did:
##   rec.asleep   it lies asleep: wake_radius is how near a player comes before it hears him, by his gait
##   rec.unaware  it watches the door: whoever is behind its back it hears only from near by (gone once it is awake)
##   rec.post     {lo, hi (cells, x and z), stand, face (cells), bow, shot (times shot at)}: it goes no step out of there;
##                while he is outside it stands at its place and looses at whoever is in the open (special "post_shot":
##                a wind-up the HUD shows, an arrow that a wall stops, a raised guard holds and a roll escapes)
## The first blow on a body that does not know of him counts first_blow_k. No raw RNG, no nouns.

const S := 1.0 / 16.0


static func gait(row: Dictionary) -> String:
	var g := String(row.get("gait", ""))
	if g != "":
		return g
	var a := row.get("actor") as RigActor
	return "sneak" if a != null and is_instance_valid(a) and a.crouched else "walk"


## How near `row`'s player may come before `rec` notices him; `base` is what it would be for any other body.
static func wake(best: DungeonBestiary, rec: Dictionary, row: Dictionary, base: float) -> float:
	var A := SitePosts.rules("asleep")
	if bool(rec.get("asleep", false)):
		return float((A.get("wake_m", {}) as Dictionary).get(gait(row), 2.4))
	if bool(rec.get("unaware", false)) or (rec.has("post") and not bool(rec.awake)):
		if behind(best, rec, row):
			return minf(base, float((A.get("behind_m", {}) as Dictionary).get(gait(row), 2.2)))
		if rec.has("post") and bool((rec.post as Dictionary).bow):      # it watches the open floor before it as far as it shoots, however wide the hall
			var far := float((SitePosts.rules("held").get("shot_m", [3.0, 13.0]) as Array)[1])
			var at: Vector3 = (row.actor as RigActor).global_position
			if base < far and at.distance_to(best.cell_to_world(rec.cell as Vector3)) <= far and not best.wall_between(Vector3(rec.cell), best.world_to_cell(at)):
				return far
	return base


## `row`'s player stands behind the body's shoulders.
static func behind(best: DungeonBestiary, rec: Dictionary, row: Dictionary) -> bool:
	var a := row.get("actor") as RigActor
	if a == null or not is_instance_valid(a):
		return false
	var to := a.global_position - best.cell_to_world(rec.cell as Vector3)
	var y := float(rec.yaw)
	return to.x * sin(y) + to.z * cos(y) < 0.0


static func inside(post: Dictionary, c: Vector3) -> bool:
	var lo: Vector3 = post.lo
	var hi: Vector3 = post.hi
	return c.x >= lo.x and c.x <= hi.x and c.z >= lo.z and c.z <= hi.z and c.y >= lo.y - 6.0 and c.y <= hi.y


## Whether a body may take the step to `to` (DungeonBestiary._move_clamped): a holder does not leave its post, one
## that stands outside it (an old save, a shove) may come back.
static func may_step(rec: Dictionary, from: Vector3, to: Vector3) -> bool:
	var post: Dictionary = rec.post
	if inside(post, to) or not inside(post, from):
		return true
	return false


## A holder's step while it knows of somebody: true when the step is spent (it shoots, or keeps its place). False leaves
## it to the common AI: he has come in to it.
static func step(best: DungeonBestiary, rec: Dictionary, rows: Array) -> bool:
	var post: Dictionary = rec.post
	var H := SitePosts.rules("held")
	var q := best._nearest_quarry(rec, rows)
	if q.is_empty():
		return false
	var at := (q.actor as RigActor).global_position
	var hero := best.world_to_cell(at)
	var d := float(q.dist)
	var into := inside(post, hero)
	var shot: Array = H.get("shot_m", [3.0, 13.0])
	if into and (d < float(shot[0]) or not bool(post.bow)):
		return false
	if not into and (not bool(post.bow) or d > float(shot[1])) and best.sim_time - float(rec.get("shot_t", -INF)) < 0.35 and float(rec.get("shot_t", 0.0)) != float(post.get("shot_seen", -1.0)):
		post["shot_seen"] = float(rec.shot_t)
		post["shot"] = int(post.get("shot", 0)) + 1
		if int(post.shot) >= int(H.get("breaks_after", 2)):
			for o: Dictionary in best.occupants:         # shot at where it cannot answer: they come out, all of them
				if o.get("post", {}) is Dictionary and String((o.get("post", {}) as Dictionary).get("room", "")) == String(post.room):
					o.erase("post")
					if bool(o.alive):
						o.awake = true
						o.hurt_by_slot = int(q.slot)
			best._say("post_breaks", SitePosts.line("held/breaks", {who = String(rec.display_name).to_lower()}))
			return false
	var clear := d <= float(shot[1]) and not best.wall_between(Vector3(rec.cell), hero)
	if bool(post.bow) and clear and best.sim_time >= float(post.get("next", 0.0)) and not best._token_held_by_other(rec, rows):
		best._face(rec, at)
		rec.special = "post_shot"
		rec["special_s"] = float(H.get("shot_windup_s", 1.1)) * float((best.delve.get("tells", {}) as Dictionary).get("windup_mult", 1.0))
		rec.special_slot = int(q.slot)
		rec.hold_t = float(rec.special_s)
		rec.windup_at = best.sim_time
		post["next"] = best.sim_time + float(rec.special_s) + float(H.get("shot_every_s", 3.2)) * float(rec.get("gap_k", 1.0))
		return true
	if into:
		return false                              # between two shots he is met as anybody is
	if Vector3(rec.cell).distance_to(post.stand as Vector3) * S > 0.6 and best.paths != null:
		var w: Dictionary = post.get("way", {})
		if w.is_empty() or best.sim_time - float(w.t) > 2.0:
			w = {way = best.paths.way(Vector3(rec.cell), post.stand, best._wide(rec)), i = 0, t = best.sim_time}
			post["way"] = w
		if best._along(rec, w, DungeonBestiary.AI_WALK_MPS):
			return true
	best._face(rec, at)
	return true


## The arrow leaves the string (DungeonBestiary._resolve_special): nothing when he has stepped out of its line.
static func loose(best: DungeonBestiary, rec: Dictionary, actor: RigActor, out: Dictionary) -> void:
	var H := SitePosts.rules("held")
	var far := float((H.get("shot_m", [3.0, 13.0]) as Array)[1]) + 1.5
	rec.erase("special_s")
	best._face(rec, actor.global_position)
	rec.attack_t = 0.0
	var reach := float(rec.get("blow_reach_add_m", 0.0))
	rec["blow_reach_add_m"] = far
	var dmg := float(((rec.ai as MonsterAI).species_data.get("stats", {}) as Dictionary).get("damage", 12.0)) * float(H.get("shot_k", 0.7))
	var info := best._blow(rec, actor, dmg)
	rec["blow_reach_add_m"] = reach
	info["attack"] = "post_shot"
	rec["loosed"] = {t = best.sim_time, to = actor.global_position + Vector3(0.0, 1.1, 0.0)}
	(out.events as Array).append(info)
	out.player_damage_applied = float(out.player_damage_applied) + float(info.get("hp_lost", 0.0))


## A share more of the first blow on whoever does not know he is there (rec.taken_k), over what the body had of its own.
static func first_blow(rec: Dictionary) -> void:
	var was: Variant = rec.get("taken_k", null)
	rec["taken_k"] = func(r: Dictionary, dtype: String, slot: int) -> float:
		var k := float((was as Callable).call(r, dtype, slot)) if was is Callable and (was as Callable).is_valid() else 1.0
		var blind := bool(r.get("asleep", false)) or bool(r.get("unaware", false)) or (r.has("post") and not bool(r.awake))
		return k * (float(SitePosts.rules("asleep").get("first_blow_k", 2.0)) if blind and not bool(r.awake) else 1.0)

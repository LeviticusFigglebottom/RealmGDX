class_name DbBarrowTraps
extends Node3D
## Cloud DB (docs/cloud/db/HOME_SITE.md, row A55): the two traps of dungeon slot 0, each with a sign one can see and more
## than one way to be rid of it.
##   the web    silk across every way that leads from the entrance into the web hollow. It holds whoever walks into it, and
##              those who hang in the hollow come down for him.
##   the drop   a spider hangs over the hollow's floor and lets go of its thread over whoever walks in under it. The thread
##              runs from where it hangs, along the roof, down to the wall beside the way in.
## The sign of the web is itself; of the drop its thread, a husk hung beside it and bones on the floor below. Who looks that
## way from look_m is told once in the HUD's words, long before either has him in reach.
## The ways out:
##   a blade     (E, or simply struck with it) cuts the web or the thread. Nobody feels it: a spider whose thread is cut
##               hangs there and no longer knows who walks below.
##   bare hands  pull the web down, and it is felt.
##   a stone     thrown (or an arrow, a knife) tears the web: the nearest spider drops on it, on nobody, and lies dazed. On
##               the thread or the husk it brings that spider down where it hangs, dazed. Stones lie before the web.
##   a flame     burns the web, cell by cell (MatterSim), or brings the spider down.
## Laid over what the grammar built, like all of DbBarrow. What is spent is SiteDungeonSave's traps_sprung of the place; the
## faction's own save knows nothing of it.

const S := 1.0 / 16.0
const GROUP := &"projectile_targets"
const LOOK_EVERY_S := 0.2
const BURN_ARENA := Vector3i(60, 48, 5)
const HIT := "trap|"                        # target ids of what a missile strikes here

var site: DbBarrow = null
var best: DungeonBestiary = null
var plan_id := ""
var webs: Array[Dictionary] = []             # {id, at (floor cell), into (Vector3i), half, high, spent, mm, reactor}
var drops: Array[Dictionary] = []            # {id, occupant, perch, peg, foot, line: PackedVector3Array (world), spent, node}
var stones := Vector3.INF                    # the heap of loose stones (world)
var hall := ""
var told := {}                               # "slot:kind" -> true: a sign is told once a visit
var _look_t := 0.0
var _said_t := 0.0
var _visuals := false
var _put_by := {}                            # player slot -> the item id he had in hand before he took a stone


static func rules() -> Dictionary:
	return DbBarrow.rules().get("traps", {})


static func words() -> Dictionary:
	return DbBarrow.text().get("traps", {})


# ------------------------------------------------------------------ on the worker

## Where the webs, the threads and the loose stones are: {hall, webs, drops, stones}, {} for a place without the hollow.
## `others`: the bodies placed (DungeonOccupants.plan's rows).
static func survey(p: DungeonGrammar.Plan, rooms: Dictionary, reach: Dictionary, others: Array) -> Dictionary:
	var K := rules()
	var species := String(K.get("species", ""))
	var hall_id := ""
	for sp: Variant in p.lairs:
		if String(sp) == species:
			hall_id = String(p.lairs[sp])
	if hall_id == "" or not rooms.has(hall_id):
		return {}
	var near := _before(p, hall_id)
	var web_rows: Array = []
	var firsts: Array = []
	for c: Dictionary in p.corridors:
		var other := ""
		if String(c["from"]) == hall_id:
			other = String(c["to"])
		elif String(c["to"]) == hall_id:
			other = String(c["from"])
		if other == "" or not near.has(other):
			continue
		var w := _web_in(c, rooms[hall_id], reach, K)
		if w.is_empty():
			continue
		w["steps"] = int(near[other])
		w["other"] = other
		web_rows.append(w)
	web_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.steps) < int(b.steps) if int(a.steps) != int(b.steps) else String(a.other) < String(b.other))
	for i in web_rows.size():
		(web_rows[i] as Dictionary)["id"] = "web:%d" % i
	if not web_rows.is_empty():
		firsts.append(web_rows[0])
	var drop_rows: Array = []
	var taken: Array = []
	for o: Dictionary in others:
		if String(o.get("species", "")) != species or String(o.get("room_id", "")) != hall_id:
			continue
		var d := {id = "drop:%d" % drop_rows.size(), occupant = String(o["id"]), perch = o["cell"]}
		if not firsts.is_empty():
			d.merge(_peg_for(firsts[0], rooms[hall_id], o["cell"] as Vector3i, reach, taken, K))
		drop_rows.append(d)
		if d.has("foot"):
			taken.append(d.foot)
	var heap := Vector3i(-1, -1, -1)
	if not firsts.is_empty():
		heap = _stones_for(firsts[0], reach)
	return {hall = hall_id, webs = web_rows, drops = drop_rows, stones = heap}


## Rooms reached from the entrance without crossing `hall_id`: id -> passages walked.
static func _before(p: DungeonGrammar.Plan, hall_id: String) -> Dictionary:
	var next := {}
	for c: Dictionary in p.corridors:
		(next.get_or_add(String(c["from"]), []) as Array).append(String(c["to"]))
		(next.get_or_add(String(c["to"]), []) as Array).append(String(c["from"]))
	var far := {String(p.entrance_room_id): 0}
	var line: Array[String] = [String(p.entrance_room_id)]
	while not line.is_empty():
		var at: String = line.pop_front()
		for n: Variant in next.get(at, []):
			var id := String(n)
			if id != hall_id and not far.has(id):
				far[id] = int(far[at]) + 1
				line.append(id)
	return far


## The stand cell of the column (x, z) nearest to height `y`, or x -1.
static func _stand(reach: Dictionary, x: int, z: int, y: int, span := 40) -> Vector3i:
	for d in span:
		for s: int in ([0] if d == 0 else [d, -d]):
			var q := Vector3i(x, y + s, z)
			if reach.has(q):
				return q
	return Vector3i(-1, -1, -1)


## The web across passage `c`, a little before it opens into room `r`: {at, into, half, high, out (the passage's far end)}.
static func _web_in(c: Dictionary, r: Dictionary, reach: Dictionary, K: Dictionary) -> Dictionary:
	var lo: Vector3i = c["lo"]
	var hi: Vector3i = c["hi"]
	var rlo: Vector3i = r["lo"]
	var along_x := int(c["axis"]) == 0
	var at_hi := (hi.x if along_x else hi.z) == (rlo.x if along_x else rlo.z)      # the room lies past the passage's upper end
	var into := (Vector3i(1, 0, 0) if along_x else Vector3i(0, 0, 1)) * (1 if at_hi else -1)
	var mid := (lo.z + hi.z) / 2 if along_x else (lo.x + hi.x) / 2
	var wall := (hi.x if along_x else hi.z) if at_hi else (lo.x if along_x else lo.z)
	for back: int in [12, 16, 8, 20, 24]:
		var a := wall - (into.x + into.z) * back
		var q := _stand(reach, a if along_x else mid, mid if along_x else a, int(r["floor_y"]))
		if q.x >= 0:
			return {at = q, into = into, half = ((hi.z - lo.z) if along_x else (hi.x - lo.x)) / 2, high = int(K.get("web_high_vox", 38)), out = (hi.x - lo.x) if along_x else (hi.z - lo.z)}
	return {}


## Where the thread of the spider over `perch` comes down the wall beside the way in, and where one stands to reach it:
## clear of the floor it watches.
static func _peg_for(w: Dictionary, r: Dictionary, perch: Vector3i, reach: Dictionary, taken: Array, K: Dictionary) -> Dictionary:
	var into: Vector3i = w["into"]
	var side := Vector3i(absi(into.z), 0, absi(into.x))
	var at: Vector3i = w["at"]
	var rlo: Vector3i = r["lo"]
	var rhi: Vector3i = r["hi"]
	var plane := Vector3i(rlo.x if into.x > 0 else rhi.x - 1, 0, rlo.z if into.z > 0 else rhi.z - 1)      # the first voxel of air inside the wall
	var clear := (float(K.get("under_m", 3.0)) + 0.5) * 16.0
	for off: int in [34, -34, 42, -42, 50, -50, 58, -58]:
		var p := Vector3i(plane.x if into.x != 0 else at.x + off, int(r["floor_y"]), plane.z if into.z != 0 else at.z + off)
		for deep: int in [9, 12, 15]:
			var f := p + into * deep
			var q := _stand(reach, f.x, f.z, int(r["floor_y"]), 8)
			if q.x < 0 or Vector2(q.x - perch.x, q.z - perch.z).length() < clear:
				continue
			if taken.any(func(t: Vector3i) -> bool: return Vector3(t).distance_to(Vector3(q)) < 24.0):
				continue
			return {peg = p + Vector3i(0, 18, 0), foot = q, side = side}
	return {}


## Loose stones on the floor at the passage's far end, to one side: a few strides before the web.
static func _stones_for(w: Dictionary, reach: Dictionary) -> Vector3i:
	var into: Vector3i = w["into"]
	var side := Vector3i(absi(into.z), 0, absi(into.x))
	for back: int in [44, 52, 60, 36, 68]:
		for off: int in [14, -14, 8, -8]:
			var f: Vector3i = (w["at"] as Vector3i) - into * back + side * off
			var q := _stand(reach, f.x, f.z, (w["at"] as Vector3i).y)
			if q.x >= 0:
				return q
	return Vector3i(-1, -1, -1)


# ------------------------------------------------------------------ when the place stands

func setup(p_site: DbBarrow, root: Node3D, p_best: DungeonBestiary, found: Dictionary, visuals: bool) -> void:
	site = p_site
	best = p_best
	name = "BarrowTraps"
	_visuals = visuals
	root.add_child(self)
	plan_id = DbBarrow.site_id_of()
	hall = String(found.get("hall", ""))
	for w: Dictionary in found.get("webs", []):
		webs.append(w.duplicate())
	for d: Dictionary in found.get("drops", []):
		drops.append(d.duplicate())
	var heap: Vector3i = found.get("stones", Vector3i(-1, -1, -1))
	if heap.x >= 0:
		stones = _w(heap)
	var gone := _sprung()
	for w: Dictionary in webs:
		w["spent"] = gone.has(String(w.id))
		if not bool(w.spent) and _visuals:
			_draw_web(w)
	for d: Dictionary in drops:
		d["spent"] = gone.has(String(d.id))
		var rec := best.find(String(d.occupant))
		if rec.is_empty():
			continue
		rec["feels"] = _feels.bind(d)
		_string(d)
	if _visuals and stones.is_finite():
		_draw_stones()
	add_to_group(GROUP)


func _session() -> Object:
	return site.world.get(&"session") if site != null and is_instance_valid(site.world) else null


func _sprung() -> Array:
	var save := SiteDungeonSave.of(_session()) if _session() != null else null
	return save.site_state(plan_id).get("traps_sprung", []) if save != null else []


## A load puts the traps back as that save knows them, in a place that stands already.
func _as_saved() -> void:
	if _session() == null:
		return
	var gone := _sprung()
	for w: Dictionary in webs:
		if gone.has(String(w.id)) != bool(w.spent):
			w["spent"] = gone.has(String(w.id))
			if bool(w.spent):
				_clear_web(w)
			elif _visuals:
				_draw_web(w)
	for d: Dictionary in drops:
		d["spent"] = gone.has(String(d.id))


func _w(c: Vector3i) -> Vector3:
	return site._stand_world(DbBarrow.HERE, c)


func _say(key: String) -> void:
	var t := String(words().get(key, ""))
	if t != "":
		_said_t = 3.0
		if key.ends_with("_seen"):
			best.notice_hint.emit(t)
		best.notice.emit(t)


# ------------------------------------------------------------------ the frame

func _process(dt: float) -> void:
	step(dt)


## One look at who is where (each frame; tests call it on a clock of their own).
func step(dt: float) -> void:
	if best == null or not is_instance_valid(best):
		return
	_said_t = maxf(0.0, _said_t - dt)
	_look_t -= dt
	var look := _look_t <= 0.0
	if look:
		_look_t = LOOK_EVERY_S
		_as_saved()
	for w: Dictionary in webs:
		if w.get("reactor") is SimReactor:
			_burn(w, dt)
	for row: Dictionary in best._rows:
		var a := row.get("actor") as RigActor
		if a == null or not is_instance_valid(a) or a.is_down():
			continue
		var slot := int(row.get("slot", 0))
		_struck_at(a, slot)
		if not bool(row.get("untouchable", false)):
			_walked_into(a, slot)
		if look:
			_seen_by(a, slot)
			_hand_back(slot)
	if look:
		for d: Dictionary in drops:
			_show_drop(d)


## He walks into silk nobody took away: it holds him, and is felt.
func _walked_into(a: RigActor, slot: int) -> void:
	for w: Dictionary in webs:
		if bool(w.spent) or not _in_web(w, a.global_position, 0.30):
			continue
		a.fsm.stagger(float(rules().get("held_s", 1.1)))
		a.velocity = Vector3.ZERO
		spring(String(w.id), "caught", slot)


## How `p` lies to web `w` (metres): x past it (negative: before it), y over its floor, z to its side.
func _by_web(w: Dictionary, p: Vector3) -> Vector3:
	var into := Vector3(w.into as Vector3i)
	var d := p - _w(w.at)
	return Vector3(d.dot(into), d.y, d.dot(Vector3(-into.z, 0.0, into.x)))


func _in_web(w: Dictionary, p: Vector3, thick: float) -> bool:
	var d := _by_web(w, p)
	return absf(d.x) < thick and absf(d.z) < float(w.half) * S and d.y > -0.6 and d.y < float(w.high) * S


## A blade swung at the silk or the thread cuts it.
func _struck_at(a: RigActor, slot: int) -> void:
	if a.fsm == null or a.fsm.state != ActionFSM.State.ACTIVE or a.throwing == a.fsm.swing_id or not has_edge(slot):
		return
	var fwd := Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw))
	for w: Dictionary in webs:
		var d := _by_web(w, a.global_position)
		if not bool(w.spent) and absf(d.x) < 1.6 and absf(d.z) < float(w.half) * S and absf(d.y) < 1.2 and -signf(d.x) * fwd.dot(Vector3(w.into as Vector3i)) > 0.4:
			spring(String(w.id), "cut", slot)
	for d: Dictionary in drops:
		if not _hangs(d) or not d.has("foot"):
			continue
		var to := _peg(d) - a.global_position
		to.y = 0.0
		if to.length() < 1.5 and (to.length() < 0.4 or to.normalized().dot(fwd) > 0.5):
			spring(String(d.id), "cut", slot)


# ------------------------------------------------------------------ the signs

## The way he looks: his camera's, when the picture is his; else his face's.
static func gaze_of(a: RigActor) -> Vector3:
	var cam := a.get_viewport().get_camera_3d() if a.is_inside_tree() else null
	if cam != null and cam.global_position.distance_to(a.global_position) < 8.0:
		return -cam.global_basis.z
	return Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw))


## What can be seen of the traps now: [{kind: "web"|"drop"|"stones", at (world)}]. All of it is drawn.
func sights() -> Array:
	var out: Array = []
	for w: Dictionary in webs:
		if not bool(w.spent):
			out.append({kind = "web", at = _w(w.at) + Vector3(0.0, 1.1, 0.0)})
	for d: Dictionary in drops:
		if _hangs(d):
			out.append({kind = "drop", at = _husk(d)})
	if stones.is_finite():
		out.append({kind = "stones", at = stones + Vector3(0.0, 0.1, 0.0)})
	return out


## Whether `a` has `at` before his eyes: near enough, that way, and nothing of stone between.
func in_sight(a: RigActor, at: Vector3) -> bool:
	var K := rules()
	var to := at - (a.global_position + Vector3(0.0, 1.4, 0.0))
	if to.length() > float(K.get("look_m", 12.0)):
		return false
	var g := gaze_of(a)
	var f := Vector2(g.x, g.z)
	var t := Vector2(to.x, to.z)
	if f.length() < 0.01 or (t.length() > 0.6 and f.normalized().dot(t.normalized()) < cos(deg_to_rad(float(K.get("look_deg", 32.0))))):
		return false
	var c := best.world_to_cell(a.global_position)
	var q := best.world_to_cell(at)
	return not best.wall_between(c, Vector3(q.x, c.y, q.z))


func _seen_by(a: RigActor, slot: int) -> void:
	if _said_t > 0.0:
		return
	for s: Dictionary in sights():
		var key := "%d:%s" % [slot, String(s.kind)]
		if String(s.kind) == "stones" or told.has(key) or not in_sight(a, s.at):
			continue
		told[key] = true
		_say("%s_seen" % String(s.kind))
		return


# ------------------------------------------------------------------ the spider over the floor

## DungeonBestiary._begin_special asks this of a body that hangs: does it know that he is there? Only one who walks in its
## own hall, in under it, while its thread is whole.
func _feels(_rec: Dictionary, quarry: Dictionary, d: Dictionary) -> bool:
	if bool(d.spent):
		return false
	var a := quarry.get("actor") as RigActor
	if a == null or site.room_at(DbBarrow.HERE, a.global_position) != hall:
		return false
	var p := _w(d.perch)
	return Vector2(p.x - a.global_position.x, p.z - a.global_position.z).length() <= float(rules().get("under_m", 3.0))


func _rec(d: Dictionary) -> Dictionary:
	return best.find(String(d.occupant))


## It is up there, and its thread is whole.
func _hangs(d: Dictionary) -> bool:
	if bool(d.spent):
		return false
	var rec := _rec(d)
	return not rec.is_empty() and bool(rec.alive) and bool(rec.get("lurk", false))


## It comes down: where it hangs, or at `at` (world); dazed for `reel_s`; after `slot`.
func _come_down(d: Dictionary, at: Vector3, reel_s: float, slot: int) -> void:
	var rec := _rec(d)
	if rec.is_empty() or not bool(rec.alive):
		return
	rec.lurk = false
	rec.special = ""
	rec.hold_t = 0.0
	rec["stir_t"] = -1.0
	if at.is_finite():
		var st := best._stand_at(best.world_to_cell(at))
		if st.x >= 0:
			rec.cell = Vector3(st)
			(rec.ai as MonsterAI).cell_pos = Vector3(st)
	rec.awake = true
	rec.hurt_by_slot = slot
	if reel_s > 0.0:
		rec.reel_t = reel_s
		rec.reel_kind = "staggered"
	best.stirring.emit(String(rec.id), best.cell_to_world(rec.cell))


# ------------------------------------------------------------------ what becomes of a trap

func _row(id: String) -> Dictionary:
	for t: Dictionary in webs + drops:
		if String(t.id) == id:
			return t
	return {}


## Trap `id` is spent by player `slot`. `how`: "cut" (a blade: nobody feels it), "torn" (his hands), "caught" (himself),
## "stone" (anything thrown or shot), "fire". True when it was still set.
func spring(id: String, how: String, slot: int) -> bool:
	var t := _row(id)
	if t.is_empty() or bool(t.spent):
		return false
	var dazed := float(rules().get("dazed_s", 3.0))
	if id.begins_with("web:"):
		if how == "fire":
			return _light(t, slot)
		_spend(t, slot)
		_clear_web(t)
		match how:
			"cut":
				_say("web_cut")
			"stone":
				var by := _nearest_hanging(_w(t.at))
				if by.is_empty():
					_say("web_torn")
				else:
					_spend(by, slot)
					_come_down(by, _w((t.at as Vector3i) + (t.into as Vector3i) * 10), dazed, slot)
					_say("web_lured")
			_:
				var any := false
				for d: Dictionary in drops:
					if _hangs(d):
						any = true
						_spend(d, slot)
						_come_down(d, Vector3.INF, 0.6, slot)
				_say(("web_" + how) if any else ("web_caught_alone" if how == "caught" else "web_torn"))
	else:
		# (a stone that grazes the spider too has let it go already: DungeonBestiary heard of the hit first)
		if not bool(_rec(t).get("alive", false)) or how == "cut" and not _hangs(t):
			return false
		_spend(t, slot)
		if how == "cut":
			_say("drop_cut")
		else:
			_come_down(t, Vector3.INF, dazed, slot)
			_say("drop_sprung")
	for d: Dictionary in drops:
		_show_drop(d)
	return true


func _spend(t: Dictionary, slot: int) -> void:
	t["spent"] = true
	var s := _session()
	if s != null and s.has_method(&"submit_sim_command"):
		s.call(&"submit_sim_command", slot, &"site_dungeon_progress", {site_id = plan_id, action = "spring_trap", arg = String(t.id)})


func _nearest_hanging(p: Vector3) -> Dictionary:
	var out := {}
	var bd := INF
	for d: Dictionary in drops:
		if _hangs(d) and _w(d.perch).distance_to(p) < bd:
			bd = _w(d.perch).distance_to(p)
			out = d
	return out


# ------------------------------------------------------------------ the interact key

## What is in reach of `w`: id -> {pos, kind}. Kinds: "web", "drop", "stones".
func use_points(w: Vector3) -> Dictionary:
	var out := {}
	for t: Dictionary in webs:
		var d := _by_web(t, w)
		if not bool(t.spent) and absf(d.x) < 1.7 and absf(d.z) < float(t.half) * S + 0.3 and absf(d.y) < 1.2:
			out[String(t.id)] = {pos = w + Vector3(t.into as Vector3i) * -d.x, kind = "web"}
	for t: Dictionary in drops:
		if _hangs(t) and t.has("foot") and _w(t.foot).distance_to(w) < 1.4:
			out[String(t.id)] = {pos = _w(t.foot), kind = "drop"}
	if stones.is_finite() and stones.distance_to(w) < 1.5:
		out["stones"] = {pos = stones, kind = "stones"}
	return out


func prompt(id: String, slot := 0) -> String:
	var W := words()
	if id == "stones":
		return String(W.get("stones_prompt", ""))
	if id.begins_with("web:"):
		return String(W.get("web_cut_prompt" if has_edge(slot) else "web_pull_prompt", ""))
	return String(W.get("drop_cut_prompt" if has_edge(slot) else "drop_pull_prompt", ""))


## The key at `id`; the words for the HUD ("" when spring() has said them).
func use(id: String, slot: int) -> String:
	if id == "stones":
		return _take_stone(slot)
	if id.begins_with("web:"):
		spring(id, "cut" if has_edge(slot) else "torn", slot)
	else:
		spring(id, "cut" if has_edge(slot) else "stone", slot)      # pulled by hand, it comes down
	return ""


## The hero's gear in the scene that shows him, or null.
func _gear(slot: int) -> PlayerGear:
	var n: Node = site.world
	while n != null and not (n.get(&"valley_gear") is ValleyGear):
		n = n.get_parent()
	var g := n.get(&"valley_gear") as ValleyGear if n != null else null
	return g.gear if g != null and g.gear != null and g.gear.slot == slot else PlayerGear.of(_session(), slot)


## Whether `slot` holds something that cuts.
func has_edge(slot: int) -> bool:
	var g := _gear(slot)
	var it := g.in_hand() if g != null and g.active() else null
	if it == null:
		return false
	for pre: Variant in rules().get("edges", []):
		if it.base_id.begins_with("wpn." + String(pre)):
			return true
	return false


func _stones_held(g: PlayerGear) -> Array:
	var base := String(rules().get("stone", ""))
	return g.ledger.list_items(g.slot).filter(func(it: ItemModel) -> bool: return it.base_id == base)


## A stone from the heap, in his hand; what he held before comes back to it when the last stone is thrown.
func _take_stone(slot: int) -> String:
	var g := _gear(slot)
	var W := words()
	if g == null or not g.active():
		return ""
	if _stones_held(g).size() >= int(rules().get("stones_max", 3)):
		return String(W.get("stones_enough", ""))
	var held := g.in_hand()
	var it := GearMaker.make(g.ledger.data, String(rules().get("stone", "")), GearMaker.context(_session(), 0x5704, "poor"))
	if it == null:
		return ""
	it.display_name = String(W.get("stone_name", it.display_name))
	if held != null and held.base_id != it.base_id:
		_put_by[slot] = held.item_id
	var r := g.take_new(it, false)
	if not bool(r.get("ok", false)):
		return String(r.get("error", ""))
	if held == null or held.base_id != it.base_id:
		g.equip(int(r["item_id"]), "main_hand")
	return String(W.get("stone_taken", ""))


func _hand_back(slot: int) -> void:
	if not _put_by.has(slot):
		return
	var g := _gear(slot)
	if g == null or not g.active():
		return
	var it := g.in_hand()
	if it != null and it.base_id != String(rules().get("stone", "")):
		_put_by.erase(slot)              # he has taken something else in hand himself
	elif it == null and _stones_held(g).is_empty():
		g.equip(int(_put_by[slot]), "main_hand")
		_put_by.erase(slot)


# ------------------------------------------------------------------ what is thrown, shot or cast (PROJECTILE group)

func projectile_sweep(from: Vector3, to: Vector3, _proj: Object = null) -> Dictionary:
	var out := {}
	var way := to - from
	if way.length() < 1.0e-5:
		return out
	for w: Dictionary in webs:
		if bool(w.spent) or w.get("reactor") is SimReactor:
			continue
		var a := _by_web(w, from)
		var b := _by_web(w, to)
		if signf(a.x) == signf(b.x) or absf(a.x - b.x) < 1.0e-6:
			continue
		var t := a.x / (a.x - b.x)
		var p := from + way * t
		if _in_web(w, p, 0.05) and t < float(out.get("t", 2.0)):
			out = _struck(t, p, -way, String(w.id))
	for d: Dictionary in drops:
		if not _hangs(d):
			continue
		var line: PackedVector3Array = d.get("line", PackedVector3Array())
		var husk := _husk(d)
		for i in range(0, line.size()):
			var p0 := line[i - 1] if i > 0 else husk
			var p1 := line[i] if i > 0 else husk + Vector3(0.0, 0.35, 0.0)
			var cp := Geometry3D.get_closest_points_between_segments(from, to, p0, p1)
			if cp[0].distance_to(cp[1]) > (0.16 if i > 0 else 0.34):
				continue
			var t := from.distance_to(cp[0]) / way.length()
			if t < float(out.get("t", 2.0)):
				out = _struck(t, cp[0], -way, String(d.id))
	return out


static func _struck(t: float, at: Vector3, back: Vector3, id: String) -> Dictionary:
	return {t = t, position = at, normal = back.normalized(), target_id = HIT + id, impact_material = "leather", is_headshot = false}


func register_projectile_hit(hit: Dictionary) -> Dictionary:
	var no := {hit = false, target_id = "", damage = 0.0}
	var id := String(hit.get("target_id", ""))
	var hot := String(hit.get("variant", "")) == "spell_bolt" and String(hit.get("element", "")) == "fire" or String(hit.get("variant", "")) == "fire_arrow"
	var slot := best.slot_of_shooter(int(hit.get("shooter_id", 0))) if best != null and is_instance_valid(best) else 0
	if id.begins_with(HIT):
		spring(id.trim_prefix(HIT), "fire" if hot else "stone", slot)
	elif hot:                                # a flame that struck the stone beside the silk
		for w: Dictionary in webs:
			if not bool(w.spent) and _in_web(w, hit.get("position", Vector3.INF) as Vector3, 0.8):
				spring(String(w.id), "fire", slot)
	return no


# ------------------------------------------------------------------ the web as matter

## The cells of a web in its own plane: x across (0 the middle), y up; threads out from a hub, and rings between them.
static func web_cells(half: int, high: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var hub := Vector2(2.0, high * 0.52)
	for y in high:
		for x in range(-half, half):
			var d := Vector2(x, y) - hub
			var r := d.length()
			var a := d.angle() / TAU * 14.0
			var spoke := absf(a - roundf(a)) / 14.0 * TAU * r < 0.75
			var sag := absf(a - roundf(a)) * 3.0           # a ring hangs in between two threads
			var ring := posmod(roundi(r + sag), 6) == 0 and r > 3.0
			if spoke or ring:
				out.append(Vector2i(x, y))
	return out


## Lights web `w`: its cells become matter, and burn as the straw of the warren does.
func _light(w: Dictionary, slot: int) -> bool:
	if w.get("reactor") is SimReactor:
		return false
	var rx := DungeonLairReactor.new(MonsterPalette.new(best.monster_data.palette_groups))
	if not bool(rx.create_arena(BURN_ARENA, S, 9.0).get("ok", false)):
		_spend(w, slot)
		_clear_web(w)
		return true
	rx.sim.set_op_blame(clampi(1 + slot, 1, 9))
	var silk := rx.mid("mon_web")
	for c: Vector2i in web_cells(int(w.half), mini(int(w.high), BURN_ARENA.y - 4)):
		var q := Vector3i(BURN_ARENA.x / 2 + c.x, 2 + c.y, BURN_ARENA.z / 2)
		if q.x >= 0 and q.x < BURN_ARENA.x:
			rx.sim.set_cell(q, silk, true)
	w["reactor"] = rx
	w["burn_t"] = 0.0
	w["burn_acc"] = 0.0
	w["lit_by"] = slot
	w["silk"] = rx.count_material("mon_web")
	rx.sim.set_focus(Vector3(BURN_ARENA) * 0.5, 40.0)
	rx.goblin_throw_torch(Vector3(BURN_ARENA.x / 2, BURN_ARENA.y / 2, BURN_ARENA.z / 2), clampi(1 + slot, 1, 9))
	_say("web_burns")
	return true


func _burn(w: Dictionary, dt: float) -> void:
	w["burn_t"] = float(w.burn_t) + dt
	w["burn_acc"] = float(w.burn_acc) + dt
	if float(w.burn_acc) < 0.1:
		return
	var rx: SimReactor = w.reactor
	# a thread is too thin to hand its fire on by itself: the draught of the flame carries it outward
	rx.sim.add_heat(Vector3(BURN_ARENA) * 0.5, minf(3.0 + float(w.burn_t) * float(rules().get("burn_cells_s", 12.0)), 40.0), 90.0)
	rx.sim.step(minf(float(w.burn_acc), 0.2))
	w["burn_acc"] = 0.0
	var left := rx.count_material("mon_web")
	w["left"] = left
	if _visuals:
		_draw_web(w)
	if left <= int(w.silk) / 4 or float(w.burn_t) > float(rules().get("burn_s", 8.0)):
		w.erase("reactor")
		_spend(w, int(w.lit_by))
		_clear_web(w)


func _clear_web(w: Dictionary) -> void:
	w.erase("reactor")
	var n: Variant = w.get("mm")
	if n is Node and is_instance_valid(n):
		(n as Node).queue_free()
	w.erase("mm")


# ------------------------------------------------------------------ what is drawn. [NEEDS PC GPU REVIEW]

func _draw_web(w: Dictionary) -> void:
	var cells: Array[Vector3i] = []
	var rx: Variant = w.get("reactor")
	if rx is SimReactor:
		var silk := (rx as SimReactor).mid("mon_web")
		for y in BURN_ARENA.y:
			for x in BURN_ARENA.x:
				if (rx as SimReactor).sim.get_cell(Vector3i(x, y, BURN_ARENA.z / 2)) == silk:
					cells.append(Vector3i(x - BURN_ARENA.x / 2, y - 2, 0))
	else:
		for c: Vector2i in web_cells(int(w.half), int(w.high)):
			cells.append(Vector3i(c.x, c.y, 0))
	var mi := w.get("mm") as MultiMeshInstance3D
	if mi == null or not is_instance_valid(mi):
		mi = MultiMeshInstance3D.new()
		mi.name = "Web"
		var b := BoxMesh.new()
		b.size = Vector3(1.0, 1.0, 0.6) * S
		b.material = site.things._mat("silk")
		mi.multimesh = MultiMesh.new()
		mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		mi.multimesh.mesh = b
		mi.layers |= InteriorView.BODY_LAYER
		mi.visibility_range_end = 48.0          # threads a voxel thick; as every MultiMesh of the scene it is not drawn for ever (P4-06)
		add_child(mi)
		var into := Vector3(w.into as Vector3i)
		mi.global_transform = Transform3D(Basis(Vector3(-into.z, 0.0, into.x), Vector3.UP, -into if into.x == 0.0 else -into).orthonormalized(), _w(w.at) - Vector3(0.0, 0.3 * S, 0.0))
		w["mm"] = mi
	mi.multimesh.instance_count = cells.size()
	for i in cells.size():
		mi.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, (Vector3(cells[i]) + Vector3(0.5, 0.5, 0.0)) * S))


func _husk(d: Dictionary) -> Vector3:
	var p := _w(d.perch)
	return p + Vector3(0.55, 1.9, 0.35)


func _peg(d: Dictionary) -> Vector3:
	return _w(d.peg) if d.has("peg") else _w(d.perch)


## The thread of `d`: from where the spider hangs up to the roof, along it, and down the wall to its end by the way in.
func _string(d: Dictionary) -> void:
	var p := _w(d.perch)
	var roof := p.y + _roof_over(d.perch as Vector3i)
	var pts := PackedVector3Array([p + Vector3(0.0, DungeonBestiary.LURK_UP_M + 0.4, 0.0), Vector3(p.x, roof, p.z)])
	if d.has("peg"):
		var q := _w(d.peg)
		pts.append(Vector3(q.x, minf(roof, q.y + 2.4), q.z))
		pts.append(q)
	d["line"] = pts
	if not _visuals:
		return
	var n := Node3D.new()
	n.name = "Thread"
	add_child(n)
	d["node"] = n
	var T := site.things
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var m := T.box(n, Vector3.ZERO, Vector3(0.7, 0.7, a.distance_to(b) / S), "silk")
		m.global_position = (a + b) * 0.5
		m.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT)
	var h := _husk(d)
	var cord := T.box(n, Vector3.ZERO, Vector3(0.7, maxf(1.0, (roof - h.y) / S), 0.7), "silk")
	cord.global_position = Vector3(h.x, (h.y + roof) * 0.5, h.z)
	for part: Array in [[0.30, Vector3(5.0, 5.0, 5.0)], [0.02, Vector3(7.0, 6.0, 6.0)], [-0.28, Vector3(5.0, 5.0, 5.0)]]:
		var m := T.box(n, Vector3.ZERO, part[1], "husk")
		m.global_position = h + Vector3(0.0, float(part[0]), 0.0)
	for k in 5:                          # what fell from it: bones, in a ring under the place
		var ang := float(k) * 1.31
		var m := T.box(n, Vector3.ZERO, Vector3(5.0 - float(k % 3), 1.0, 1.2), "bone")
		m.global_position = p + Vector3(cos(ang), 0.02, sin(ang)) * (0.35 + 0.12 * float(k))
		m.rotation.y = ang * 2.0
	DbBarrowThings.joined(n)


## Metres of air over a stand cell.
func _roof_over(c: Vector3i) -> float:
	var vol := (site.slots[DbBarrow.HERE].built as Dictionary)["volume"] as VoxelVolume
	for y in range(c.y + 24, mini(vol.get_size().y, c.y + 112)):
		if vol.get_voxel(c.x, y, c.z) != 0:
			return float(y - c.y) * S
	return 3.6


func _show_drop(d: Dictionary) -> void:
	var n: Variant = d.get("node")
	if n is Node3D and is_instance_valid(n):
		(n as Node3D).visible = _hangs(d)


func _draw_stones() -> void:
	var n := Node3D.new()
	n.name = "LooseStones"
	add_child(n)
	n.global_position = stones - Vector3(0.0, 0.3 * S, 0.0)
	for r: Array in [[-3.0, 0.0, 3.0], [1.0, 2.0, 3.5], [2.0, -3.0, 2.5], [-2.0, 4.0, 2.5], [5.0, 0.0, 2.0], [0.0, 0.0, 2.5]]:
		site.things.box(n, Vector3(float(r[0]), 0.0 if float(r[0]) != 0.0 else 2.5, float(r[1])), Vector3(float(r[2]), float(r[2]) * 0.8, float(r[2]) * 0.9), "stone", float(r[0]))
	DbBarrowThings.joined(n)

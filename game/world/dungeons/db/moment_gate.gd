extends "res://world/dungeons/db/site_moments_live.gd"
## The gate over the way in drops behind him (SiteMoments, GATE; docs/cloud/db/MOMENTS.md). A taut rope along the wall says so to whoever
## looks: cut, it never falls. Down, it is shut to everybody, him, them and whoever follows; they see through it and do not come through.
##   cross   he crosses the middle of the hall; those who lay there had been awake
##   bait    he takes the purse from the middle of the floor; the same
##   watch   whoever of them notices him first pulls the rope; they are truly awake, or not yet
## Never shut in: the winch stands in the hall with him, the chain is outside, and it is up again when he has left the place any other way.
## How it stands: cut | down | up (it has fallen and was raised; that is the end of it).
## sounded (AU's names): rope (the sign, while he is near it) | cut | drops | guard | winch | rises | holds

const DOOR := "moment:gate"
const DEEP := 4                          # the leaf with its slots
const IN := 3                            # from the hall's wall into the passage

var box: Dictionary = {}
var turning := -1.0                      # the sim time the winch is through; -1: nobody at it
var _was := {}                           # player slot -> how far past the middle he was
var _read := false
var _hum_at := 0.0                       # the rope is heard again from then on
var _body: StaticBody3D = null
var _leaf: Node3D = null
var _up_m := 0.0                         # how high the leaf hangs, as drawn


# ------------------------------------------------------------------ where (pure)

static func deal(plan: Dictionary, play: int) -> Dictionary:
	var R := Moments.rules("gate")
	var P: Dictionary = (R.plays as Array)[play % (R.plays as Array).size()]
	var boss := String(((plan.mission as Dictionary).get("boss", {}) as Dictionary).get("room", ""))
	var busy := {boss: true}
	busy.merge(riddle_rooms(plan))
	var posts := SitePosts.of(plan)
	for x: Dictionary in (posts.price as Array) + (posts.rests as Array) + (posts.held as Array):
		busy[String(x.room)] = true
	var tree := SiteMission._tree(SiteMission.graph(plan), String((plan.levels[0] as Dictionary).entry))
	var best := {}
	var bs := -INF
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		var id := String(pk.room)
		if busy.has(id) or String(pk.role) in ["boss", "wander"] or not (R.minds as Array).has(SitePosts.archetype(String(pk.species))):
			continue
		var lv := SiteMission._lvl(id)
		var L: Dictionary = plan.levels[lv]
		var r: Dictionary = (L.rooms as Dictionary).get(id, {})
		if r.is_empty() or id in [String(L.entry), String(L.exit_down)] or String(r.role) in ["secret", "lever", "key"] or SitePosts._is_stairwell(r):
			continue
		var way := Moments.way_to(plan, tree, lv, id)
		if way.size() < 2:
			continue
		var e := SitePosts.edge_of(plan, way[-2], id)
		var path: Array = e.get("path", [])
		if String(e.get("lock", "")) != "" or String(e.get("kind", "")) in ["secret", "oneway", "walled", "bridge", "crawl"] or path.size() < 2:
			continue
		var p: Vector3i = path[-1] if String(e.b) == id else path[0]
		var q: Vector3i = path[-2] if String(e.b) == id else path[1]
		if p.y != q.y or absi(p.x - q.x) + absi(p.z - q.z) < 24:
			continue
		var doors := 0
		for x: Dictionary in L.edges:
			doors += int(id in [String(x.a), String(x.b)])
		var s := (8.0 if (R.rooms as Array).has(String(r.get("purpose", ""))) else 0.0) + minf(float(SiteMission._area(r)) / 10000.0, 5.0) - doors * 1.5 + float(lv)
		if s > bs:
			bs = s
			best = {kind = "gate", play = String(P.id), level = lv, room = id, from = way[-2], edge = String(e.id)}
	return best


static func _edge(plan: Dictionary, m: Dictionary) -> Dictionary:
	for e: Dictionary in (plan.levels[int(m.level)] as Dictionary).edges:
		if String(e.id) == String(m.edge):
			return e
	return {}


static func lay(m: Dictionary, C: Dictionary, out: Dictionary) -> void:
	var e := _edge(C.plan, m)
	if e.is_empty():
		return
	var o: Vector3i = C.origin
	var room := String(m.room)
	var path: Array = e.path
	var p: Vector3i = ((path[-1] if String(e.b) == room else path[0]) as Vector3i) - o
	var q: Vector3i = ((path[-2] if String(e.b) == room else path[1]) as Vector3i) - o
	var into := (q - p).sign()                # out of the hall, into the passage
	var side := Vector3i(absi(into.z), 0, absi(into.x))
	var half: int = maxi(int(e.get("w", 52)), 20) / 2 + 5
	var a := p + into * IN - side * half
	var b := p + into * (IN + DEEP - 1) + side * half
	var lo := Vector3i(mini(a.x, b.x), p.y, mini(a.z, b.z))
	var hi := Vector3i(maxi(a.x, b.x) + 1, p.y + int(e.get("h", 52)) + 10, maxi(a.z, b.z) + 1)
	var door := Vector3(p)
	var ids: Array = []
	for r: Dictionary in out.rows:
		if String(r.room_id) == room and not bool(r.boss):
			ids.append("site_" + String(r.id))
	if ids.is_empty():
		return
	var winch := SitePostsLive._spot(C, room, SitePostsLive._far_end(C, room, door), door, 40.0)
	if winch == SitePostsLive.NOWHERE:
		return
	var rope := SitePostsLive._spot(C, room, door - Vector3(into) * 14.0 + Vector3(side) * 24.0)
	var mid := SitePostsLive._spot(C, room, SitePostsLive._mid(C, room)) if String(m.play) == "bait" else Vector3i.ZERO
	if rope == SitePostsLive.NOWHERE or mid == SitePostsLive.NOWHERE:
		return
	out.points["winch"] = {kind = "winch", cell = winch + o, room = room}
	out.points["sign"] = {kind = "sign", cell = rope + o, room = room}
	out.points["chain"] = {kind = "chain", cell = p + into * (IN + DEEP + 8) + side * maxi(0, half - 18) + o, room = ""}
	if String(m.play) == "bait":
		out.points["bait"] = {kind = "bait", cell = mid + o, room = room}
	out["keepers"] = ids
	out["box"] = {lo = lo, hi = hi, door = p, into = into, w = half * 2}


static func apply(_session: Object, _slot: int, _site_id: String, _plan: Dictionary, how: String, has: Callable) -> Dictionary:
	match how:
		"cut", "down":
			return {ok = not has.call("cut") and not has.call("down") and not has.call("up"), why = "not_now"}
		"up":
			return {ok = bool(has.call("down")), why = "not_now", undoes = ["down"]}
	return {ok = false, why = "no_such_moment"}


static func faults(prep: Dictionary, m: Dictionary, _cut_off: Callable) -> Array:
	var l: Dictionary = prep.moments
	if not l.has("box"):
		return ["no gate"]
	var out: Array = []
	var o: Vector3i = prep.built.get("origin", Vector3i.ZERO)
	var mine := {}
	for c: Vector3i in prep.room_cells[String(m.room)]:
		mine[c] = true
	for id: String in l.points:
		var c := (l.points[id].cell as Vector3i) - o
		if id != "chain" and not mine.has(c):
			out.append([id, "not in the hall"])
		elif id == "chain" and not range(-5, 6).any(func(y: int) -> bool: return (prep.reach as Dictionary).has(c + Vector3i(0, y, 0))):
			out.append([id, "no floor"])
	if out.is_empty():
		# from the winch, with the gate down, he comes to the inside of the gate on the hall's own floor: nobody is cut off from it
		var seen := flood(mine, (l.points.winch.cell as Vector3i) - o)
		var near := INF
		for c: Vector3i in seen:
			near = minf(near, Vector3(c).distance_to(Vector3(l.box.door as Vector3i)))
		if near > 24.0:
			out.append(["the winch is not on the gate's side", near])
		if not seen.has((l.points.sign.cell as Vector3i) - o):
			out.append("the rope is not on the winch's side")
	return out


## The cells of `mine` one walks to from `from`.
static func flood(mine: Dictionary, from: Vector3i) -> Dictionary:
	var seen := {from: true}
	var ring: Array[Vector3i] = [from]
	while not ring.is_empty():
		var next: Array[Vector3i] = []
		for c: Vector3i in ring:
			for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
				for y: int in range(-6, 7):
					var v := c + d + Vector3i(0, y, 0)
					if mine.has(v) and not seen.has(v):
						seen[v] = true
						next.append(v)
		ring = next
	return seen


# ------------------------------------------------------------------ in play

func _fallen() -> bool:
	return stands("down")


func _spent() -> bool:
	return stands("cut") or stands("up")


func _man() -> void:
	box = laid.box
	if bool(P.get("sleep", false)) and not _spent() and not _fallen():
		for id: String in laid.keepers:
			var rec := _rec(id)
			if not rec.is_empty() and bool(rec.alive):
				rec["asleep"] = true
				rec["doing"] = "rest"
	if _fallen():
		_shut()


func _ready() -> void:
	_up_m = 0.0 if _fallen() else _high()
	if best != null and best.visuals_built:
		_draw()


func _high() -> float:
	return ((box.hi as Vector3i).y - (box.lo as Vector3i).y) * S


func _left() -> int:
	return (laid.keepers as Array).filter(func(id: String) -> bool: return bool(_rec(id).get("alive", false))).size()


## Is `w` in the hall?
func _inside(w: Vector3) -> bool:
	var r: Dictionary = (sd.state(slot).built.rooms as Dictionary)[String(m.room)]
	var o := _origin()
	var c := best.world_to_cell(w)
	var lo := Vector3((r.lo as Vector3i) - o)
	var hi := Vector3((r.hi as Vector3i) - o)
	return c.x >= lo.x and c.x <= hi.x and c.z >= lo.z and c.z <= hi.z and c.y >= lo.y - 8.0 and c.y <= hi.y and _past(c) > 0.0


func _origin() -> Vector3i:
	return (sd.state(slot).built as Dictionary).get("origin", Vector3i.ZERO)


## How far a cell is from the gate into the hall.
func _past(c: Vector3) -> float:
	return -(c - Vector3(box.door as Vector3i)).dot(Vector3(box.into as Vector3i))


## How far the hall's middle is from the gate.
func _middle() -> float:
	var r: Dictionary = (sd.state(slot).built.rooms as Dictionary)[String(m.room)]
	return maxf(24.0, _past((Vector3(r.lo as Vector3i) + Vector3(r.hi as Vector3i)) * 0.5 - Vector3(_origin())))


func step() -> void:
	if best == null or not is_instance_valid(best) or _spent():
		return
	if _fallen():
		_winds()
		return
	for row: Dictionary in best._rows:
		var a := row.get("actor") as RigActor
		if a == null or not is_instance_valid(a) or a.is_down():
			continue
		var who := int(row.get("slot", 0))
		if best.sim_time >= _hum_at and a.global_position.distance_to(at("sign")) < 7.0:
			_hum_at = best.sim_time + 8.0
			sounded.emit("rope", at("sign"))
		if not _inside(a.global_position):
			_was.erase(who)
			continue
		var now := _past(best.world_to_cell(a.global_position)) - _middle()
		if String(P.id) == "cross" and _was.has(who) and float(_was[who]) < 0.0 and now >= 0.0 \
				or (laid.keepers as Array).any(func(id: String) -> bool: return bool(_rec(id).get("alive", false)) and bool(_rec(id).awake)):
			_drop_it(who)
			return
		_was[who] = now


func _drop_it(player_slot: int) -> void:
	var r := _send("post", Moments.tag("gate", "down"), player_slot)
	if not bool(r.get("ok", false)):
		return
	_taker = player_slot
	_shut()
	for row: Dictionary in best._rows:            # nobody stands in it
		var a := row.get("actor") as RigActor
		if a != null and is_instance_valid(a) and _under(best.world_to_cell(a.global_position)):
			a.global_position = best.cell_to_world(_beside(best.world_to_cell(a.global_position)))
	for rec: Dictionary in best.occupants:
		if _under(rec.cell as Vector3):
			rec.cell = _beside(rec.cell as Vector3)
	var n := _left()
	if n > 0:
		sounded.emit("guard", at("winch"))
	for id: String in laid.keepers:
		var rec := _rec(id)
		if not rec.is_empty() and bool(rec.alive):
			rec["asleep"] = false
			rec["unaware"] = false
			rec["called_slot"] = player_slot
			rec["hurt_by_slot"] = player_slot
			rec["awake"] = true
	sounded.emit("drops", best.cell_to_world(Vector3(box.door as Vector3i)))
	_tell(Moments.words("gate/falls_empty" if n == 0 else ("gate/falls_watch" if String(P.id) == "watch" else "gate/falls")))


func _under(c: Vector3) -> bool:
	return c.x >= box.lo.x - 5 and c.x < box.hi.x + 5 and c.z >= box.lo.z - 5 and c.z < box.hi.z + 5 and c.y > box.lo.y - 12 and c.y < box.hi.y


## Floor beside the gate, in the hall or before it, whichever side `c` is on.
func _beside(c: Vector3) -> Vector3:
	var on := Vector3(box.into as Vector3i) * (1.0 if _past(c) < -(IN + DEEP * 0.5) else -1.0)
	var mid := (Vector3(box.lo as Vector3i) + Vector3(box.hi as Vector3i)) * 0.5
	for far: int in range(10, 40, 3):
		var v := Vector3(mid.x, c.y, mid.z) + on * far
		if best.paths == null or best.paths.room_at(v):
			return Vector3(v.x, best.paths.stand(v) if best.paths != null else c.y, v.z)
	return Vector3(mid.x, c.y, mid.z) + on * 12.0


func _shut() -> void:
	if best.paths != null:
		best.paths.shut_door(DOOR, box.lo, box.hi)
	_body = StaticBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3((box.hi as Vector3i) - (box.lo as Vector3i)) * S
	cs.shape = bx
	_body.add_child(cs)
	add_child(_body)
	_body.position = ((Vector3(box.lo as Vector3i) + Vector3(box.hi as Vector3i)) * 0.5 + (sd.state(slot).local_off as Vector3)) * S


## Somebody is at the winch: as long as he stays there it turns.
func _winds() -> void:
	if turning < 0.0:
		return
	var there := false
	for row: Dictionary in best._rows:
		var a := row.get("actor") as RigActor
		there = there or a != null and is_instance_valid(a) and int(row.get("slot", 0)) == _taker and not a.is_down() and a.global_position.distance_to(at("winch")) <= float(Moments.rules("gate").raise_m)
	if not there:
		turning = -1.0
		sounded.emit("drops", best.cell_to_world(Vector3(box.door as Vector3i)))
		_tell(Moments.words("gate/slips"))
	elif best.sim_time >= turning:
		_raise(_taker)


func _raise(player_slot: int) -> bool:
	if not bool(_send("post", Moments.tag("gate", "up"), player_slot).get("ok", false)):
		return false
	turning = -1.0
	if best.paths != null:
		best.paths.open_door(DOOR)
	if _body != null:
		_body.queue_free()
		_body = null
	sounded.emit("holds", best.cell_to_world(Vector3(box.door as Vector3i)))
	_tell(Moments.words("gate/up"))
	return true


func goes_out(_fell: bool) -> void:
	if _fallen():
		_raise(_taker)


# ------------------------------------------------------------------ the points

func use_points() -> Dictionary:
	if _spent():
		return {}
	if _fallen():
		var out := {chain = points.chain}
		if turning < 0.0:
			out["winch"] = points.winch
		return out
	var up := {sign = points.sign}
	if points.has("bait"):
		up["bait"] = points.bait
	return up


func prompt(id: String) -> String:
	match id:
		"winch", "chain":
			return Moments.words("gate/" + id)
		"bait":
			return Moments.words("gate/bait/take")
	return Moments.words("gate/cut" if _read else "gate/%s/look" % P.id)


func use(id: String, player_slot: int) -> Dictionary:
	var out := {ok = true, why = "", text = "", opened = [], events = [], results = []}
	if not use_points().has(id):
		out.ok = false
		return out
	match id:
		"sign":
			if not _read:
				_read = true
				out.text = Moments.words("gate/%s/sign" % P.id)
				lines.append(out.text)
			elif bool(_send("post", Moments.tag("gate", "cut"), player_slot).get("ok", false)):
				sounded.emit("cut", at("sign"))
				out.text = Moments.words("gate/did_cut")
				lines.append(out.text)
		"bait":
			_drop_it(player_slot)
			out.text = lines[-1] if not lines.is_empty() else ""
		"winch":
			_taker = player_slot
			turning = best.sim_time + float(Moments.rules("gate").raise_s)
			sounded.emit("winch", at("winch"))
			sounded.emit("rises", best.cell_to_world(Vector3(box.door as Vector3i)))
			_tell(Moments.words("gate/turns"))
			out.text = lines[-1]
		"chain":
			out.ok = _raise(player_slot)
			out.text = lines[-1]
	return out


# ------------------------------------------------------------------ to be seen

func _process(dt: float) -> void:
	if _leaf == null:
		return
	var want := _high()
	if _fallen():
		want = 0.0 if turning < 0.0 else _high() * (1.0 - clampf((turning - best.sim_time) / float(Moments.rules("gate").raise_s), 0.0, 1.0)) * 0.9
	_up_m = move_toward(_up_m, want, dt * (14.0 if want < _up_m else 2.0))
	_leaf.position.y = ((box.lo as Vector3i).y + (sd.state(slot).local_off as Vector3).y) * S + minf(_up_m, _high() - 0.35)      # (its points show under the arch)
	for k: String in _things:
		if k == "rope":
			(_things[k] as Node3D).visible = not _spent() and not _fallen()
		elif k == "bait":
			(_things[k] as Node3D).visible = not _spent() and not _fallen()


func _cut_mesh(vol: VoxelVolume, k: float) -> MeshInstance3D:
	var z := vol.get_size()
	var mi := MeshInstance3D.new()
	mi.mesh = vol.build_mesh_merged(Vector2i.ZERO, Vector2i(z.x, z.z), S * k, Vector3.ZERO)
	ValleySiteDungeons._dress_mesh(mi, sd.world.get(&"dungeon_view"))
	add_child(mi)
	return mi


func _draw() -> void:
	var pal := (sd.state(slot).get("built", {}) as Dictionary).get("pal") as VoxelPalette
	if pal == null:
		return
	var iron := int((pal.groups.get(&"iron", pal.groups[&"drock"]) as Array)[0])      # theme-lint: ok (VoxelPalette group id)
	var wood := int((pal.groups.get(&"dtimber", pal.groups[&"drock"]) as Array)[0])
	var hemp := int((pal.groups.get(&"rope", pal.groups[&"drock"]) as Array)[0])
	var off: Vector3 = sd.state(slot).local_off
	var size: Vector3i = (box.hi as Vector3i) - (box.lo as Vector3i)
	var along_x := size.x > size.z
	var wide := size.x if along_x else size.z
	var vol := VoxelVolume.new()
	vol.create(Vector3i(wide, size.y, 2) if along_x else Vector3i(2, size.y, wide))
	pal.apply_to(vol)
	var put := func(w0: int, y0: int, w1: int, y1: int, t0: int, t1: int, id: int) -> void:
		if along_x:
			vol.fill_box(Vector3i(w0, y0, t0), Vector3i(w1, y1, t1), id)
		else:
			vol.fill_box(Vector3i(t0, y0, w0), Vector3i(t1, y1, w1), id)
	for w: int in range(2, wide - 2, 5):
		put.call(w, 0, w, size.y - 1, 0, 0, iron)
		put.call(w + 1, 2, w + 1, size.y - 1, 0, 0, iron)
	for y: int in range(5, size.y - 2, 9):
		put.call(1, y, wide - 2, y + 1, 1, 1, wood)
	_leaf = _cut_mesh(vol, 1.0)
	_leaf.position = (Vector3(box.lo as Vector3i) + Vector3(0 if along_x else 1, 0, 1 if along_x else 0) + off) * S
	# the winch: two posts and a drum
	var wv := VoxelVolume.new()
	wv.create(Vector3i(32, 32, 20))
	pal.apply_to(wv)
	for x: int in [0, 28]:
		wv.fill_box(Vector3i(x, 0, 7), Vector3i(x + 3, 29, 12), wood)
	for x: int in range(4, 28):
		for y: int in range(-5, 6):
			for z: int in range(-5, 6):
				if y * y + z * z <= 26:
					wv.set_voxel(x, 20 + y, 9 + z, hemp if x % 3 == 0 else wood)
	wv.fill_box(Vector3i(14, 10, 9), Vector3i(15, 31, 10), iron)
	wv.fill_box(Vector3i(14, 20, 0), Vector3i(15, 21, 19), iron)
	_cut_mesh(wv, 0.5).global_position = at("winch") - Vector3(0.5, 0.0, 0.3)
	# the rope: from over the gate down to the wall, and along it
	var from := best.cell_to_world(Vector3(box.door as Vector3i)) + Vector3.UP * 1.9
	var to := at("sign") + Vector3.UP * 1.1
	var long := from.distance_to(to)
	var rv := VoxelVolume.new()
	rv.create(Vector3i(1, 1, maxi(2, int(long / (S * 0.5)))))
	pal.apply_to(rv)
	rv.fill_box(Vector3i.ZERO, rv.get_size() - Vector3i.ONE, hemp)
	var rope := _cut_mesh(rv, 0.5)
	rope.look_at_from_position(from, to, Vector3.UP, true)
	_things["rope"] = rope
	if points.has("bait"):
		var pv := VoxelVolume.new()
		pv.create(Vector3i(10, 9, 9))
		pal.apply_to(pv)
		var cloth := int((pal.groups.get(&"dcloth", pal.groups[&"drock"]) as Array)[1])
		for x: int in 10:
			for y: int in 9:
				for z: int in 9:
					if Vector3((x - 4.5) / 4.6, (y - 2.5) / 3.4, (z - 4.0) / 4.2).length() <= 1.0 or y > 5 and absi(x - 4) < 2 and absi(z - 4) < 2:
						pv.set_voxel(x, y, z, hemp if y == 5 else cloth)
		var purse := _cut_mesh(pv, 0.4)
		purse.global_position = at("bait") - Vector3(0.12, 0.0, 0.11)
		_things["bait"] = purse

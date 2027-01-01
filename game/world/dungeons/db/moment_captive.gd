extends "res://world/dungeons/db/site_moments_live.gd"
## Somebody sits in a cage and calls (SiteMoments, CAPTIVE; docs/cloud/db/MOMENTS.md). He says where the key is. Unlocked, he names a back
## way and goes with him to the daylight; the hasp broken, he is out as well, and everybody in earshot knows it.
##   guard   the key is on the belt of one of them: off a dead man, or off one who has not noticed
##   nail    the key hangs in the guards' room, and he has a lame foot: who runs, runs without him
##   own     he is one of theirs, locked up by them: he names the back way, walks out by himself, and no guard lays a hand on him
## How it stands: key | freed | forced | out (with him, into the daylight) | gone (own) | dead. The cage is stone to every way from first to
## last, and stands where one goes round it. He never stands in a way himself, for nobody's body touches his.
## sounded (AU's names): far (he calls) | near (he speaks) | key | opens | broken | guard (they have heard it) | hurt | falls

const DOOR := "moment:cage"
const HALF := 11                         # the cage: 1.4 m square
const HIGH := 34
const SCAN_S := 0.25

var him := Vector3.INF                   # where he is (cells), from when he is out
var rig: EncounterActor = null
var waits := false                       # told to
var hurt := 0
var _near_t := 0.0
var _way := {}
var _said_at := -INF
var _calls := 0
var _spoke := false
var _last := -1.0
var _far := INF                          # metres between him and who let him out, at the last look
var _ring: Node3D = null


# ------------------------------------------------------------------ where (pure)

static func deal(plan: Dictionary, play: int) -> Dictionary:
	var R := Moments.rules("captive")
	var P: Dictionary = (R.plays as Array)[play % (R.plays as Array).size()]
	var L: Dictionary = plan.levels[0]         # where the daylight is: he goes up no stair and down none
	var boss := String(((plan.mission as Dictionary).get("boss", {}) as Dictionary).get("room", ""))
	var tree := SiteMission._tree(SiteMission.graph(plan), String(L.entry))
	var keepers: Array = []
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if (L.rooms as Dictionary).has(String(pk.room)) and not String(pk.role) in ["boss", "wander"] and String(pk.room) != boss and (R.minds as Array).has(SitePosts.archetype(String(pk.species))):
			keepers.append(String(pk.room))
	if keepers.is_empty():
		return {}
	var busy := {boss: true, String(L.entry): true, String(L.exit_down): true}
	var posts := SitePosts.of(plan)
	for x: Dictionary in (posts.price as Array) + (posts.rests as Array) + (posts.held as Array):
		busy[String(x.room)] = true
	var ids: Array = (L.rooms as Dictionary).keys()
	ids.sort()
	var best := {}
	var bs := -INF
	for id: String in ids:
		var r: Dictionary = L.rooms[id]
		if busy.has(id) or String(r.role) in ["secret", "lever", "key"] or SitePosts._is_stairwell(r):
			continue
		var way := Moments.way_to(plan, tree, 0, id)
		if way.size() < 2:
			continue
		var guard := ""
		var near := 99
		for k: String in keepers:                # (his own room is the last choice: a key is worth a way)
			var n := _apart(plan, tree, id, k) if k != id else 6
			if n < near:
				near = n
				guard = k
		var s := (8.0 if (R.rooms as Array).has(String(r.get("purpose", ""))) else 0.0) - absf(near - 1.5) * 2.0 + minf(way.size(), 5.0) + minf(float(SiteMission._area(r)) / 20000.0, 2.0)
		if s > bs:
			bs = s
			best = {kind = "captive", play = String(P.id), level = 0, room = id, guard = guard}
	if best.is_empty():
		return {}
	for e: Dictionary in L.edges:
		if String(e.kind) == "secret" and not best.has("back"):
			best["back"] = String(e.b) if String(tree.get(String(e.b), "")) != String(e.a) else String(e.a)
	return best


## Rooms between `a` and `b` by way of the tree (99: on another branch of another level).
static func _apart(plan: Dictionary, tree: Dictionary, a: String, b: String) -> int:
	var x := Moments.way_to(plan, tree, 0, a)
	var y := Moments.way_to(plan, tree, 0, b)
	if x.is_empty() or y.is_empty():
		return 99
	var same := 0
	while same < mini(x.size(), y.size()) and x[same] == y[same]:
		same += 1
	return x.size() + y.size() - same * 2


static func lay(m: Dictionary, C: Dictionary, out: Dictionary) -> void:
	var o: Vector3i = C.origin
	var room := String(m.room)
	var at := SitePostsLive.NOWHERE
	for apart: float in [34.0, 26.0, 20.0]:
		at = Moments._open_floor(C, room, apart)
		if at != SitePostsLive.NOWHERE:
			break
	if at == SitePostsLive.NOWHERE:
		return
	(C.avoid as Array[Vector3]).append(Vector3(at))
	var key := SitePostsLive.NOWHERE
	var P := Moments.play_of(m)
	out["holder"] = ""
	if String(P.key) == "belt":
		for r: Dictionary in out.rows:
			if String(r.room_id) == String(m.guard) and not bool(r.boss) and String(out.holder) == "" and (Moments.rules("captive").minds as Array).has(SitePosts.archetype(String(r.species))):
				out.holder = "site_" + String(r.id)
				key = r.cell as Vector3i
	if key == SitePostsLive.NOWHERE:
		key = Moments._aside(C, String(m.guard))
	if key == SitePostsLive.NOWHERE:
		key = SitePostsLive._spot(C, String(m.guard), SitePostsLive._mid(C, String(m.guard)))
	if key == SitePostsLive.NOWHERE:
		return
	out.points["cage"] = {kind = "cage", cell = at + o, room = room}
	out.points["key"] = {kind = "key", cell = key + o, room = String(m.guard)}
	out["box"] = {lo = at - Vector3i(HALF, 0, HALF), hi = at + Vector3i(HALF + 1, HIGH, HALF + 1)}


static func apply(_session: Object, _slot: int, _site_id: String, _plan: Dictionary, how: String, has: Callable) -> Dictionary:
	var open: bool = has.call("freed") or has.call("forced")
	var over: bool = has.call("out") or has.call("gone") or has.call("dead")
	match how:
		"key":
			return {ok = not open, why = "open"}
		"freed":
			return {ok = not open and bool(has.call("key")), why = "no_key"}
		"forced":
			return {ok = not open, why = "open"}
		"out", "gone", "dead":
			return {ok = open and not over, why = "not_now"}
	return {ok = false, why = "no_such_moment"}


static func faults(prep: Dictionary, m: Dictionary, cut_off: Callable) -> Array:
	var l: Dictionary = prep.moments
	var out: Array = []
	if not l.has("box"):
		return ["no cage"]
	var o: Vector3i = prep.built.get("origin", Vector3i.ZERO)
	for id: String in ["cage", "key"]:
		if not (prep.reach as Dictionary).has((l.points[id].cell as Vector3i) - o):
			out.append([id, "no floor"])
	if String(Moments.play_of(m).key) == "belt" and String(l.holder) == "":
		out.append("nobody has the key")
	if String(l.holder) != "" and (prep.occupants as Array).filter(func(r: Dictionary) -> bool: return "site_" + String(r.id) == String(l.holder)).size() != 1:
		out.append("he who has it is not fielded")
	var shut: Array = cut_off.call(prep, l.box)
	if not shut.is_empty():
		out.append(["cut off", shut])
	return out


# ------------------------------------------------------------------ in play

func _open() -> bool:
	return stands("freed") or stands("forced")


func _over() -> bool:
	return stands("out") or stands("gone") or stands("dead")


func _man() -> void:
	var box: Dictionary = laid.box
	if best.paths != null:
		best.paths.shut_door(DOOR, box.lo, box.hi)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3((box.hi as Vector3i) - (box.lo as Vector3i)) * S
	cs.shape = bx
	body.add_child(cs)
	add_child(body)
	body.position = ((Vector3(box.lo as Vector3i) + Vector3(box.hi as Vector3i)) * 0.5 + (sd.state(slot).local_off as Vector3)) * S


func _ready() -> void:
	if best != null and best.visuals_built:
		_draw()


func _row() -> Dictionary:
	var got := {}
	for row: Dictionary in best._rows:
		var a := row.get("actor") as RigActor
		if a != null and is_instance_valid(a) and (got.is_empty() or int(row.get("slot", 0)) == _taker):
			got = row
	return got


func step() -> void:
	if best == null or not is_instance_valid(best) or _over():
		return
	var dt := clampf(best.sim_time - _last, 0.0, 0.25) if _last >= 0.0 else 0.0
	_last = best.sim_time
	var row := _row()
	if row.is_empty():
		return
	var hero := (row.actor as RigActor).global_position
	if not _open():
		_call(hero)
		return
	if him == Vector3.INF:                    # the level stands anew: he is where whoever let him out has come to
		_step_out(best.world_to_cell(hero))
	_far = hero.distance_to(best.cell_to_world(him))
	if bool(P.get("alone", false)):
		_leaves(dt)
	else:
		_follows(row, hero, dt)
		if not _over():
			_in_danger(hero, dt)


func _cage_w() -> Vector3:
	return at("cage")


func _call(hero: Vector3) -> void:
	var R := Moments.rules("captive")
	if _spoke or _calls >= int(R.calls_most) or best.sim_time < _said_at + float(R.calls_every_s) or hero.distance_to(_cage_w()) > float(R.calls_m) or absf(hero.y - _cage_w().y) > 4.0:
		return
	_said_at = best.sim_time
	_calls += 1
	sounded.emit("far", _cage_w())
	_tell(Moments.words("captive/calls"))


## He stands beside the cage, or beside `near` (cells).
func _step_out(near: Vector3) -> void:
	him = near
	if best.paths != null:
		var got := INF
		for i: int in 16:
			var q := near + Vector3(cos(TAU * i / 16.0), 0.0, sin(TAU * i / 16.0)) * 22.0
			if best.paths.room_at(q) and q.distance_to(near) < got:
				got = q.distance_to(near)
				him = Vector3(q.x, best.paths.stand(q), q.z)
	_way = {}
	_show_him()


func _walks(to: Vector3, mps: float, dt: float) -> bool:
	if best.paths == null or dt <= 0.0:
		return false
	if _way.is_empty() or best.sim_time >= float(_way.t) + 0.8 and (_way.to as Vector3).distance_to(to) > 8.0:
		_way = {way = best.paths.way(him, to), i = 0, t = best.sim_time, to = to}
	var pts: PackedVector3Array = _way.way
	if pts.is_empty():
		_way = {}
		return false
	var left := mps * dt / S
	while left > 0.001:
		_way.i = best.paths.ahead(him, pts, int(_way.i))
		var d := (pts[int(_way.i)] - him) * Vector3(1, 0, 1)
		if d.length() < 0.6:
			if int(_way.i) >= pts.size() - 1:
				_way = {}
				return false
			_way.i = int(_way.i) + 1
			continue
		var n := him + d.normalized() * minf(left, d.length())
		him = Vector3(n.x, best.paths.stand(n), n.z)
		left -= minf(left, d.length())
	return true


func _foes_near(metres: float) -> bool:
	for rec: Dictionary in best.occupants:
		if bool(rec.alive) and bool(rec.awake) and not rec.has("post") and (rec.cell as Vector3).distance_to(him) * S <= metres:
			return true
	return false


func _follows(row: Dictionary, hero: Vector3, dt: float) -> void:
	if not waits and _far > 1.8 and not (best.is_player_in_combat(int(row.get("slot", 0))) and _far < 7.0):
		_walks(best.world_to_cell(hero), float(P.mps), dt)
	_show_him()


## One of them over him, and nobody between: that goes well for a breath or two.
func _in_danger(hero: Vector3, dt: float) -> void:
	var R := Moments.rules("captive")
	if not _foes_near(float(R.harm_m)) or hero.distance_to(best.cell_to_world(him)) < float(R.harm_m):
		_near_t = maxf(0.0, _near_t - dt)
		return
	_near_t += dt
	if _near_t < float(R.harm_s):
		return
	_near_t = 0.0
	hurt += 1
	sounded.emit("hurt" if hurt < int(R.harms) else "falls", best.cell_to_world(him))
	if hurt < int(R.harms):
		_tell(Moments.words("captive/hit"))
		return
	_send("post", Moments.tag("captive", "dead"), _taker)
	_tell(Moments.words("captive/dead"))
	if rig != null:
		rig.fall(Vector3.BACK)


func _mouth() -> Vector3:
	var b: Dictionary = sd.state(slot).built
	return Vector3((b.entrance_pos as Vector3i) - (b.get("origin", Vector3i.ZERO) as Vector3i))


func _leaves(dt: float) -> void:
	_walks(_mouth(), float(P.mps), dt)
	_show_him()
	if Vector2(him.x - _mouth().x, him.z - _mouth().z).length() < 20.0:
		_gone()


func _gone() -> void:
	_send("post", Moments.tag("captive", "gone"), _taker)
	if _far < 20.0:
		_tell(Moments.words("captive/gone"))
	if rig != null:
		rig.queue_free()
		rig = null


## Whoever let him out leaves the place on his own feet.
func goes_out(fell: bool) -> void:
	if not _open() or _over() or fell:
		return
	if bool(P.get("alone", false)):
		_gone()
	elif not waits and _far <= float(Moments.rules("captive").with_m):
		_send("post", Moments.tag("captive", "out"), _taker)
		_tell(Moments.words("captive/out"))


# ------------------------------------------------------------------ the points

func _holder() -> Dictionary:
	return _rec(String(laid.get("holder", "")))


func at(id: String) -> Vector3:
	match id:
		"key":
			var r := _holder()
			if not r.is_empty():
				return best.cell_to_world(r.cell as Vector3)
		"him":
			return best.cell_to_world(him)
	return super.at(id)


func use_points() -> Dictionary:
	var out := {}
	if _over():
		return out
	if not _open():
		out["cage"] = points.cage
		var r := _holder()
		if not stands("key") and (r.is_empty() or not bool(r.alive) or not bool(r.awake)):
			out["key"] = points.key
	elif not bool(P.get("alone", false)) and him != Vector3.INF:
		out["him"] = points.cage
	return out


func prompt(id: String) -> String:
	match id:
		"key":
			var r := _holder()
			if r.is_empty():
				return Moments.words("captive/key_nail" if String(P.key) == "nail" else "captive/key_lies")
			return Moments.words("captive/key_belt" if bool(r.alive) else "captive/key_dead")
		"him":
			return Moments.words("captive/come" if waits else "captive/stay")
	if stands("key"):
		return Moments.words("captive/unlock")
	return Moments.words("captive/break" if _spoke else "captive/%s/look" % P.id)


func use(id: String, player_slot: int) -> Dictionary:
	var out := {ok = true, why = "", text = "", opened = [], events = [], results = []}
	match id:
		"key":
			if not use_points().has("key"):
				out.ok = false
				return out
			if _does("key", player_slot, out):
				sounded.emit("key", at("key"))
				out.text = Moments.words("captive/got_key")
				_show_ring()
		"him":
			waits = not waits
			_way = {}
			out.text = Moments.words("captive/stays" if waits else "captive/comes")
		"cage":
			if stands("key"):
				if _does("freed", player_slot, out):
					sounded.emit("opens", at("cage"))
					out.text = Moments.words("captive/%s/free" % P.id) + " " + _back()
					_step_out(Vector3((points.cage.cell as Vector3i) - (_origin())))
			elif not _spoke:
				_spoke = true
				sounded.emit("near", at("cage"))
				out.text = Moments.words("captive/%s/sign" % P.id, {guard = _room(String(m.guard))})
			elif _does("forced", player_slot, out):
				sounded.emit("broken", at("cage"))
				out.text = Moments.words("captive/broke")
				if _heard(player_slot) > 0:
					sounded.emit("guard", at("key"))
				_step_out(Vector3((points.cage.cell as Vector3i) - (_origin())))
	if String(out.text) != "":
		lines.append(String(out.text))
	return out


func _does(how: String, player_slot: int, out: Dictionary) -> bool:
	var r := _send("post", Moments.tag("captive", how), player_slot)
	out.ok = bool(r.get("ok", false))
	out.why = String(r.get("why", ""))
	if out.ok:
		_taker = player_slot
	return out.ok


func _origin() -> Vector3i:
	return (sd.state(slot).built as Dictionary).get("origin", Vector3i.ZERO)


func _room(id: String) -> String:
	return SiteDungeonStory.purpose_name(String(SiteMission.room(plan, id).get("purpose", ""))).to_lower()


## What he knows of another way: a wall that is none, or the way behind their chief.
func _back() -> String:
	return Moments.words("captive/back_secret", {room = _room(_beside_secret())}) if m.has("back") else Moments.words("captive/back_out")


## The room the hidden door is looked for from.
func _beside_secret() -> String:
	for e: Dictionary in (plan.levels[0] as Dictionary).edges:
		if String(e.kind) == "secret" and String(m.back) in [String(e.a), String(e.b)]:
			return String(e.a) if String(e.b) == String(m.back) else String(e.b)
	return String(m.room)


## The hasp rings: whoever has ears within `heard_m` comes, those by the way first.
func _heard(player_slot: int) -> int:
	var n := 0
	var c := Vector3((points.cage.cell as Vector3i) - _origin())
	var far := float(Moments.rules("captive").heard_m)
	for o: Dictionary in best.occupants:
		if not bool(o.alive) or bool(o.awake) or o.has("post") or o.has("db_boss") or bool(o.get("db_held", false)) or bool(o.get("dormant", false)):
			continue
		var metres := SiteSense.heard_m(best, c, Vector3(o.cell))
		if metres > far:
			continue
		o["asleep"] = false
		n += 1
		if o.has("sense"):
			o["hark"] = {slot = player_slot, at = best.sim_time + 0.8 + metres / 14.0, from = c}
		else:
			o["called_slot"] = player_slot
	return n


# ------------------------------------------------------------------ to be seen

func _process(_dt: float) -> void:
	if _ring != null and not stands("key"):
		var r := _holder()
		if not r.is_empty():
			var y := float(r.yaw)
			_ring.global_position = best.cell_to_world(r.cell as Vector3) + Vector3(cos(y), 0.0, -sin(y)) * 0.24 + Vector3.UP * (0.85 if bool(r.alive) else 0.12)


func _show_ring() -> void:
	if _ring != null:
		_ring.visible = not stands("key") and not _open()


func _show_him() -> void:
	if not best.visuals_built or not is_inside_tree() or him == Vector3.INF:
		return
	if rig == null:
		_dress()
	var w := best.cell_to_world(him)
	var was := rig.global_position
	var d := w - was
	rig.place(w, atan2(d.x, d.z) if Vector2(d.x, d.z).length() > 0.005 else rig.rotation.y)
	rig.encounter_tick(get_physics_process_delta_time())


func _dress() -> void:
	var seed_i := absi(hash(site_id)) % 1000003
	var look: NpcLook = NpcAssembler.look_for({"person_seed": seed_i, "lineage_seed": seed_i / 3, "culture": &"hearthfolk", "role": &"labourer", "wealth": &"poor", "age_band": &"adult"},
		{culture = &"hearthfolk", wealth = &"poor", variety = 1.0, gore = "low"})
	rig = EncounterActor.new()
	rig.name = "Captive"
	rig.encounter_id = "captive:" + site_id
	add_child(rig)
	rig.setup_fighter(NpcAssembler.build_rig_desc(look), ResourceLoader.load("res://rig/styles/default.tres") as RigStyle, "unarmed", "iron", "", AiData.key_id("captive:" + site_id))
	rig.collision_layer = 0
	rig.at_peace(true, true)


func _mesh(vol: VoxelVolume, k: float) -> MeshInstance3D:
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
	var n := (HALF * 2 + 1) * 2                   # bars of half a voxel's width, drawn at half size
	var high := HIGH * 2
	var vol := VoxelVolume.new()
	vol.create(Vector3i(n, high, n))
	pal.apply_to(vol)
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(n - 1, 1, n - 1), wood)
	for y: int in [2, high / 2, high - 3]:
		for e: Array in [[Vector3i(0, y, 0), Vector3i(n - 1, y + 1, 1)], [Vector3i(0, y, n - 2), Vector3i(n - 1, y + 1, n - 1)], [Vector3i(0, y, 0), Vector3i(1, y + 1, n - 1)], [Vector3i(n - 2, y, 0), Vector3i(n - 1, y + 1, n - 1)]]:
			vol.fill_box(e[0], e[1], iron)
	for i: int in range(0, n - 1, 6):
		for c: Vector2i in [Vector2i(i, 0), Vector2i(i, n - 2), Vector2i(0, i), Vector2i(n - 2, i)]:
			vol.fill_box(Vector3i(c.x, 2, c.y), Vector3i(c.x + 1, high - 1, c.y + 1), iron)
		vol.fill_box(Vector3i(i, high - 2, 0), Vector3i(i + 1, high - 1, n - 1), iron)
	_mesh(vol, 0.5).position = (Vector3(laid.box.lo as Vector3i) + (sd.state(slot).local_off as Vector3)) * S
	if not _open():
		him = Vector3((points.cage.cell as Vector3i) - _origin())
		_show_him()
		him = Vector3.INF
	var ring := VoxelVolume.new()
	ring.create(Vector3i(9, 20, 2))
	pal.apply_to(ring)
	for i: int in 24:
		var q := Vector2.from_angle(TAU * i / 24.0) * 3.6 + Vector2(4.5, 15.5)
		ring.fill_box(Vector3i(int(q.x), int(q.y), 0), Vector3i(int(q.x), int(q.y), 1), iron)
	ring.fill_box(Vector3i(4, 2, 0), Vector3i(4, 11, 1), iron)
	ring.fill_box(Vector3i(5, 2, 0), Vector3i(7, 3, 1), iron)
	ring.fill_box(Vector3i(5, 5, 0), Vector3i(6, 6, 1), iron)
	_ring = Node3D.new()
	add_child(_ring)
	var mi := _mesh(ring, 0.25)
	remove_child(mi)
	_ring.add_child(mi)
	_ring.global_position = super.at("key") + Vector3.UP * (1.05 if String(P.key) == "nail" else 0.05)
	if String(P.key) == "nail":
		var post := VoxelVolume.new()
		post.create(Vector3i(4, 24, 4))
		pal.apply_to(post)
		post.fill_box(Vector3i.ZERO, Vector3i(3, 23, 3), wood)
		var pm := _mesh(post, 1.0)
		pm.global_position = super.at("key") - Vector3(2, 0, 6) * S
	_show_ring()

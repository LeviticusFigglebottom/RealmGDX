extends SceneTree
## Every stair the game builds inside its walls, walked up and down by the hero's own body with its real collision, HeroWay on: the
## stairs of homes (straight, boxed, turned), a flight in the open, the flights and spirals of the dungeons. (The inn's is fall_sweep; the steps to every house's door are
## test_house_entries, the towers and other places test_place_bodies_walk, the dungeons' mouths test_db_mouths_walk.)
##   SW1  up at a walk, up at a run, up with somebody a step behind, and down at a walk: whoever comes there without HeroWay comes there
##        with it, and loses less than LATE of the time
##   SW2  there were stairs of each kind, and the most of them are walked without HeroWay (else this asks nothing)
##   SW3  who holds one key goes straight up a flight in the open, no more than ASIDE off his line; planted, a stair taken for a post
##        (HeroWay.climbs), he is led off it
##   godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_stairs_walked.gd [-- say=1] [open=1]

const S := 0.0625
const DT := 1.0 / 60.0
const DISC := 5                     # cells round his middle that are kept free on the way
const HIGH := 27
const RISE := 4
const LATE := 0.3
const ASIDE := 0.06                 # m
const AHEAD := 11                   # he looks so many cells along his way
const WAYS := ["up", "up, running", "up, one behind", "down"]

var fails := 0
var say := false
var only_open := false
var aside := 0.0                    # the last walk: how far off his line he came at the most (a flight in the open)
var _mat := StandardMaterial3D.new()
var _x := 0.0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## A stair to walk: {id, kind, vol, solid, foot, top}, cells of its volume.
func _homes() -> Array:
	var out: Array = []
	for sd in range(20, 44):
		var pf := CottageGrammar.prefab(CottageGrammar.plan_for({"type": "cottage", "plan_seed": sd}, {"culture": "hearthfolk", "biome": "temperate_meadow"}))
		var b: CottageBuilder = pf.c
		for st: Dictionary in b.anchors.get(&"stairs", []):
			var f: Vector2i = (st.foot as Array)[0]
			var t: Vector2i = st.top
			out.append({id = "home %d" % sd, kind = "home, %s" % st.kind, vol = pf.vol, solid = _solid(pf.pal), foot = Vector3i(f.x, b.y0 + 7, f.y), top = Vector3i(t.x, b._y_up, t.y)})
	return out


## A flight that stands in the open, no wall beside it to lead him up (steps before a hall, a stage): six risers of a step each.
func _open() -> Array:
	var pf := CottageGrammar.prefab(CottageGrammar.plan_for({"type": "cottage", "plan_seed": 20}, {"culture": "hearthfolk", "biome": "temperate_meadow"}))
	var pal: VoxelPalette = pf.pal
	var stone: int = pal.groups[&"dirt"][0]
	var out: Array = []
	for tread: int in [6, 10]:
		var vol := VoxelVolume.new()
		vol.create(Vector3i(160, 80, 200))
		pal.apply_to(vol)
		vol.fill_box(Vector3i(0, 0, 0), Vector3i(159, 7, 199), stone)
		for i in 6:
			vol.fill_box(Vector3i(69, 8, 60 + tread * i), Vector3i(90, 7 + RISE * (i + 1), 59 + tread * (i + 1) + (40 if i == 5 else 0)), stone)
		out.append({id = "open flight, treads of %d" % tread, kind = "open", vol = vol, solid = _solid(pal), foot = Vector3i(80, 8, 30), top = Vector3i(80, 8 + RISE * 6, 60 + tread * 6 + 20)})
	return out


func _dungeons() -> Array:
	var out: Array = []
	for row: Array in [["sewer", 3, "delve"], ["crypt", 3, "delve"], ["barrow", 2, "delve"], ["hoard", 4, "delve"], ["spire", 4, "delve"], ["haunted_manor", 3, "delve"], ["delve_hold", 5, "deep_delve"], ["mine", 2, "delve"]]:
		for s in 2:
			var rec := SiteDungeonRecord.from_dict({site_id = "stairs_%s_%d" % [row[0], s], seed = 4100 + s * 131, kind = row[0], tier = row[1], size = row[2]})
			rec["size"] = row[2]
			var p := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
			for lv in mini(3, (p.get("levels", []) as Array).size()):
				var b := SiteDungeonBuilder.build_level(p, lv)
				if b.is_empty():
					continue
				for bk: Dictionary in b.get("blockers", []):
					ValleySiteDungeons.clear_blocker(b, String(bk.id))
				var o: Vector3i = b.get("origin", Vector3i.ZERO)
				for st: Dictionary in b.get("stair_links", []):
					out.append({id = "%s %d/%d %s" % [row[0], s, lv, st.id], kind = "dungeon, spiral" if bool(st.spiral) else "dungeon, straight", vol = b.volume, solid = _solid(b.pal),
						foot = Vector3i(st.foot) - o, top = Vector3i(st.top) - o})
	return out


static func _solid(pal: VoxelPalette) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(256)
	var ents: Array = pal.get("_entries")
	for i in range(1, mini(256, ents.size())):
		out[i] = 1 if float(ents[i][1]) <= 0.0 else 0
	return out


## The way from foot to top over the cells a body has room on, [] when there is none.
static func way(vol: VoxelVolume, solid: PackedByteArray, from: Vector3i, to: Vector3i) -> Array[Vector3i]:
	var disc: Array[Vector2i] = []
	for dz in range(-DISC, DISC + 1):
		for dx in range(-DISC, DISC + 1):
			if dx * dx + dz * dz <= DISC * DISC - 4:
				disc.append(Vector2i(dx, dz))
	var lo := Vector3i(mini(from.x, to.x) - 40, mini(from.y, to.y) - 8, mini(from.z, to.z) - 40).max(Vector3i(DISC, 1, DISC))
	var hi := Vector3i(maxi(from.x, to.x) + 40, maxi(from.y, to.y) + 8, maxi(from.z, to.z) + 40).min(vol.get_size() - Vector3i(DISC, HIGH + 1, DISC) - Vector3i.ONE)
	var full := func(x: int, y: int, z: int) -> bool: return solid[vol.get_voxel(x, y, z)] == 1
	var was := {from: from}
	var q: Array[Vector3i] = [from]
	var head := 0
	while head < q.size():
		var c := q[head]
		head += 1
		if absi(c.x - to.x) <= 3 and absi(c.z - to.z) <= 3 and absi(c.y - to.y) <= 2:
			var out: Array[Vector3i] = [c]
			while was[out[-1]] != out[-1]:
				out.append(was[out[-1]])
			out.reverse()
			return out
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var x := c.x + d.x
			var z := c.z + d.y
			if x < lo.x or z < lo.z or x > hi.x or z > hi.z:
				continue
			var y := -1                                          # the highest thing under the disc, within a step of here
			for k in range(RISE, -2 * RISE - 1, -1):
				if c.y + k - 1 < 0:
					break
				if disc.any(func(o: Vector2i) -> bool: return full.call(x + o.x, c.y + k - 1, z + o.y)):
					y = c.y + k
					break
			var n := Vector3i(x, y, z)
			if y < lo.y or y > hi.y or was.has(n):
				continue
			if disc.any(func(o: Vector2i) -> bool: return range(0, HIGH, 2).any(func(k: int) -> bool: return full.call(x + o.x, y + k, z + o.y))):
				continue
			was[n] = c
			q.append(n)
	return []


## How long he takes over `cells` (INF: he does not come there).
func _walk(host: Node3D, at: Vector3, cells: Array[Vector3i], how: String, straight := false) -> float:
	aside = 0.0
	var pts: Array[Vector3] = []
	for c: Vector3i in cells:
		pts.append(at + (Vector3(c) + Vector3(0.5, 0, 0.5)) * S)
	if how == "down":
		pts.reverse()
	var men: Array[RigActor] = []
	for i in (2 if how.ends_with("behind") else 1):
		var a := RigWorld.spawn_actor(host, pts[0 if i == 1 else mini(12, pts.size() - 1) if how.ends_with("behind") else 0] + Vector3.UP * 0.05, 0.0, _mat, _mat, RigParts.villager(), &"blade", 8100 + i)
		a.standalone = false
		a.slot = 0 if i == 0 else -1
		men.append(a)
	await physics_frame
	var near: Array[int] = [0, 0]
	var end := pts[-1]
	var t := INF
	for f in int((pts.size() * S / 1.6 + 5.0) / DT):
		for i in men.size():
			var p := men[i].global_position
			while near[i] < pts.size() - 1 and Vector2(pts[near[i]].x - p.x, pts[near[i]].z - p.z).length() > Vector2(pts[near[i] + 1].x - p.x, pts[near[i] + 1].z - p.z).length() - 0.001:
				near[i] += 1
			var to := pts[mini(near[i] + AHEAD, pts.size() - 1)]
			var d := Vector3(to.x - p.x, 0.0, to.z - p.z)
			if straight:                                      # (one key held)
				d = Vector3(0.0, 0.0, signf(end.z - p.z))
				aside = maxf(aside, absf(p.x - end.x))
			men[i].move_dir = d.normalized() if d.length() > 0.05 else Vector3.ZERO
			if d.length() > 0.05:
				men[i].face_yaw = atan2(d.x, d.z)
			men[i].sprint = how.ends_with("running")
			men[i].tick(DT)
		await physics_frame
		var h := men[0].global_position
		if Vector2(h.x - end.x, h.z - end.z).length() < 0.4 and absf(h.y - end.y) < 0.3:
			t = f * DT
			break
	for a: RigActor in men:
		a.free()
	return t


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		say = say or s.begins_with("say")
		only_open = only_open or s == "open=1"
	var kinds := {}
	var lost: Array = []
	var late: Array = []
	var red: Array[float] = []
	var off: Array[float] = []
	var plain := 0
	var asked := 0
	var none: Array = []
	var stairs := _open() + ([] if only_open else _homes() + _dungeons())
	for st: Dictionary in stairs:
		if int((kinds.get(st.kind, [0, 0, 0]) as Array)[0]) >= 10:
			continue
		var cells := way(st.vol, st.solid, st.foot, st.top)
		if cells.is_empty():
			none.append(st.id)
			continue
		var n: Array = kinds.get_or_add(st.kind, [0, 0, 0])
		n[0] += 1
		var vol: VoxelVolume = st.vol
		var host := Node3D.new()
		root.add_child(host)
		_x += 100.0
		var at := Vector3(_x, 0, 0)
		var lo := Vector2i(maxi(0, mini(st.foot.x, st.top.x) - 60), maxi(0, mini(st.foot.z, st.top.z) - 60))
		var hi := Vector2i(mini(vol.get_size().x, maxi(st.foot.x, st.top.x) + 60), mini(vol.get_size().z, maxi(st.foot.z, st.top.z) + 60))
		RigWorld.add_collision(host, vol.build_collision(lo, hi, S, Vector3.ZERO))
		(host.get_child(0) as Node3D).position = at
		await physics_frame
		await physics_frame
		for how: String in WAYS:
			HeroWay.on = false
			var bare := await _walk(host, at, cells, how)
			HeroWay.on = true
			asked += 1
			n[1] += 1
			if bare == INF:
				if say:
					print("     %s, %s: not walked without HeroWay either" % [st.id, how])
				continue
			plain += 1
			n[2] += 1
			var t := await _walk(host, at, cells, how)
			if t == INF:
				lost.append("%s, %s" % [st.id, how])
			elif t > bare * (1.0 + LATE) + 0.3:
				late.append("%s, %s: %.1f s for %.1f" % [st.id, how, t, bare])
			if st.kind == "open" and how != "down":
				await _walk(host, at, cells, how, true)
				off.append(aside)
				HeroWay.climbs = false
				await _walk(host, at, cells, how, true)
				HeroWay.climbs = true
				red.append(aside)
		host.free()
	print("     kinds [stairs, walks, walked without HeroWay]: %s; no way by the voxels: %s" % [kinds, none])
	_ok("SW1", lost.is_empty() and late.is_empty(), "of %d walks: %d not up or down any more %s; %d late %s" % [plain, lost.size(), lost.slice(0, 12), late.size(), late.slice(0, 12)])
	_ok("SW2", kinds.size() >= (1 if only_open else 5) and plain > asked * 0.85, "%d kinds; %d of %d walks are walked without HeroWay" % [kinds.size(), plain, asked])
	_ok("SW3", off.size() > 0 and off.max() < ASIDE, "one key held, up a flight in the open: %s m off his line" % [off])
	_ok("SW3", red.size() > 0 and red.max() > 2.0 * ASIDE, "planted, a stair for a post: %s m off it" % [red])
	print("STAIRS WALKED: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)

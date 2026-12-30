extends SceneTree
## The worked shell of the built dungeons (SiteShell): only drawn, and never a lie about the wall.
##   SH0 levels of every family have one, the same to the last corner when built again, and the volume is as it was
##   SH1 no stone stands before the wall one bumps into, none lies deeper than a hand's breadth behind it (planted: moved out by one)
##   SH2 no stone lies on a door, a niche, a tell, a plate, nor on any voxel that is not bare wall or floor (planted: a sign of another
##       stuff cut into the wall after the fact is told, and drawn anew it is left free)
##   SH3 behind every voxel left out the wall goes on: nobody sees through it (planted: a hole behind one)
##   SH5 the drums of a pillar stand where its voxels stood, no thicker and no thinner by a hand
##   SH4 what was cleared after the planning (a door) is not put back by drawing (planted: the old way, with everything put back)
## Prints what it costs: the time to work a level out and the triangles before and after, and the time for the largest one.
##   SC1 a cave's skin lies within a hand of the rock one bumps into, nearly all of it, and never further than its cube (planted: pushed out)
##   SC2 drawn twice it is the same, and the volume is as it was; a built level has none
##   SC3 no built thing goes with the rock it stands in, and nothing of the rock near one (planted: a cube of a door's box)
##   SC4 a secret way is covered like the wall beside it, and nothing of stone or skin is left in it once it is opened (planted: not
##       told to the shell); its tell is drawn before the wall
##   SC5 what strikes a cave's wall marks the skin one sees: nearly every struck face finds its place there (planted: without the
##       question the mark lies off the skin)
## godot --headless --path game --script res://tests/world/test_site_shell.gd

const V := preload("res://scenes/valley/valley_site_dungeons.gd")
const Shell := preload("res://world/dungeons/site/site_shell.gd")
const Fine := preload("res://world/dungeons/site/site_fine.gd")
const S := 1.0 / 16.0
const HAND := 1.05                      # voxels: 6.6 cm

const STEP := 0.45                      # voxels: a square's half diagonal beyond its half side, and the same 0.05: 2.8 cm

var fails := 0
static var where := {}                  # what SH1 found, for whoever reads a red row


func _ok(c: bool, what: String) -> void:
	print(("  ok   " if c else "  FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	var seen := {}
	var drawn_twice := 0
	var changed := 0
	var out := 0
	var out_planted := 0
	var on := 0
	var holes := 0
	var drums := 0
	var thick := 0
	var slight := 0
	var stones := 0
	var most := [0, "", 0.0, 0.0, 0, 0]
	var trial: Array = []
	var kinds: Array = Shell.FAMILY.keys()
	kinds.sort()
	var only: Array = range(kinds.size())
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("only="):          # (for one's own bench: a few of them)
			only = Array(arg.get_slice("=", 1).split(",")).map(func(q: String) -> int: return int(q))
	for i: int in only:
		var kind := String(kinds[i])
		var plan := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "shell_%s" % kind, seed = 9100 + i * 37, kind = kind, tier = 2}), {})
		if plan.is_empty():
			print("  (no plan for %s)" % kind)
			continue
		var built := SiteDungeonBuilder.build_level(plan, 0)
		SitePuzzlePieces.lay(built, plan, 0)
		var vol: VoxelVolume = built["volume"]
		var off := V.local_off_of(vol.get_size())
		var was := _sum(vol)
		var under := Fine.hide(built)
		var t0 := Time.get_ticks_usec()
		var shell := Shell.draw(built, off)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var again := Shell.draw(built, off)
		if var_to_bytes(shell).hex_encode().sha256_text() != var_to_bytes(again).hex_encode().sha256_text():
			drawn_twice += 1
		var tri0 := 0
		var tri1 := 0
		var mesh0 := 0.0
		var mesh1 := 0.0
		for cz in range(0, vol.get_size().z, V.VIS_CHUNK):
			for cx in range(0, vol.get_size().x, V.VIS_CHUNK):
				var t := Time.get_ticks_usec()
				var a := V.vis_mesh(vol, Vector2i(cx, cz), off)
				mesh0 += (Time.get_ticks_usec() - t) / 1000.0
				t = Time.get_ticks_usec()
				var b := V.vis_mesh(vol, Vector2i(cx, cz), off, null, [] as Array[PackedVector4Array], shell.get(Vector2i(cx, cz), {}))
				mesh1 += (Time.get_ticks_usec() - t) / 1000.0
				tri0 += _tris(a)
				tri1 += _tris(b)
		Fine.show_again(built, under)
		if _sum(vol) != was:
			changed += 1
		Fine.hide(built)
		var cells := _cells(shell)
		var hung := _take_hung(built, cells)
		var fam := Shell.family(built)
		seen[fam] = int(seen.get(fam, 0)) + (1 if not cells.is_empty() else 0)
		stones += cells.size()
		var tells: Array[AABB] = []
		var rings: Array[AABB] = []
		for q9: Dictionary in built.get("keep_wall", []):
			if String(q9["what"]) == "tell":
				tells.append(AABB(Vector3(q9["lo"]), Vector3(q9["hi"]) - Vector3(q9["lo"])).grow(6.0))
		for r9: Dictionary in (built["rooms"] as Dictionary).values():      # what lies loose in a rough room
			if String(r9.get("shape", "")) in ["round", "tower", "octagon"]:
				rings.append(AABB(Vector3(r9["lo"]), Vector3((r9["hi"] as Vector3i) - (r9["lo"] as Vector3i))).grow(3.0))
			if String(r9.get("shape", "")) in ["blob", "chasm"]:
				tells.append(AABB(Vector3(r9["lo"]), Vector3((r9["hi"] as Vector3i) - (r9["lo"] as Vector3i))).grow(10.0))
		for c9: Array in built.get("columns", []):       # a pillar is not a wall: SH5
			var box := AABB(Vector3(c9[0]), Vector3((c9[1] as Vector3i) - (c9[0] as Vector3i)))
			var its := cells.keys().filter(func(c: Vector3i) -> bool: return box.has_point(Vector3(c) + Vector3.ONE * 0.5))
			if its.is_empty():
				continue
			drums += 1
			for c8: Vector3i in its:
				cells.erase(c8)
			tells.append(box)
			var alone := Shell.new()
			alone.call("_ready_for", built, Shell.LOOKS[Shell.family(built)])
			alone.call("_drums", c9[0], c9[1])
			for p9: Object in (alone.get("_by_piece") as Dictionary).values():
				for v9: Vector3 in (alone.call("_arrays", p9, off) as Array)[Mesh.ARRAY_VERTEX]:
					thick += 0 if box.grow(0.01).has_point(v9 / S - off) else 1
			slight += 1 if _inside(shell, AABB(box.position + Vector3(0, box.size.y * 0.5, box.size.z * 0.5), Vector3(2.2, 3.0, 0.4)), off, ["arrays"]) == 0 else 0
		where.clear()
		var out1 := _before(shell, vol, cells, off, 0.0, hung, tells, rings)
		out += out1
		print("    of its corners %d are not where the wall is: %s" % [out1, where])
		out_planted += _before(shell, vol, cells, off, 1.0, hung, tells, rings)
		on += _covered(built, cells)
		holes += _seen_through(vol, cells)
		var n := vol.get_size().x * vol.get_size().y * vol.get_size().z
		print("  %-14s %-6s %7d voxels left out, worked out in %5.0f ms, meshed in %5.0f (%5.0f without), %7d triangles (%7d without)" % [kind, fam, cells.size(), ms, mesh1, mesh0, tri1, tri0])
		if n > int(most[0]):
			most = [n, kind, ms + mesh1, mesh0, tri1, tri0]
		if trial.is_empty() and cells.size() > 400:
			trial = [built, off, cells, shell]
	print("  the largest level (%s): %.0f ms on the worker with the shell, %.0f without" % [most[1], most[2], most[3]])
	for fam2: String in Shell.LOOKS:
		_ok(int(seen.get(fam2, 0)) > 0, "SH0 a level of family '%s' has its shell" % fam2)
	_ok(drawn_twice == 0, "SH0 built again it is the same, %d are not" % drawn_twice)
	_ok(changed == 0, "SH0 the volume is as it was, %d are not" % changed)
	_ok(stones > 0 and out == 0, "SH1 nothing stands before the wall or deep behind it, %d corners do" % out)
	_ok(out_planted > 0, "SH1 PLANTED: moved out by one voxel it is told, %d" % out_planted)
	_ok(on == 0, "SH2 nothing lies on a door, niche, plate or other stuff, %d voxels do" % on)
	_ok(holes == 0, "SH3 the wall goes on behind, %d holes" % holes)
	_ok(drums > 0 and thick == 0 and slight == 0, "SH5 %d pillars as drums, none thicker than its box (%d) nor thinner by a hand (%d)" % [drums, thick, slight])
	_caves()
	_secrets()
	if trial.is_empty():
		_ok(false, "a level to plant faults in")
	else:
		_plant(trial)
	print("test_site_shell: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)


func _caves() -> void:
	var none := 0
	var twice := 0
	var changed := 0
	var built_gone := 0
	var near := 0
	var all := 0
	var far := 0
	var pushed := 0
	var planted_near := 0
	var struck := 0
	var lost := 0
	var off_skin := 0
	var arrow := RangedArrowProjectile.new()
	var arrows: Array[int] = [0, 0]
	var us := 0
	for kind: String in ["cave", "lair", "ice_cavern", "warren"]:
		var plan := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "skin_%s" % kind, seed = 9500, kind = kind, tier = 2}), {})
		if plan.is_empty():
			continue
		var built := SiteDungeonBuilder.build_level(plan, 0)
		SitePuzzlePieces.lay(built, plan, 0)
		var vol: VoxelVolume = built["volume"]
		var off := V.local_off_of(vol.get_size())
		var was := vol.get_data()
		var shell := Shell.draw(built, off)
		if var_to_bytes(shell) != var_to_bytes(Shell.draw(built, off)):
			twice += 1
		var t := Time.get_ticks_usec()
		var solid := Shell.hollow(vol, shell)
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		var bare := vol.get_data()
		vol.set_data(solid if not solid.is_empty() else was)
		if vol.get_data() != was:
			changed += 1
		var cave := Shell.SiteCave.new()
		cave.call("_read", built["pal"])
		cave.set("sz", vol.get_size())
		cave.set("d", was.duplicate())
		cave.call("_crumbs", built["pal"], [] as Array[AABB])      # (lone voxels of the mixing count as rock)
		var sorted_out: PackedByteArray = cave.get("d")
		var cls: PackedByteArray = cave.get("_cls")
		for i in was.size():                              # what is gone was rock, or hangs and is drawn by itself
			if bare[i] != was[i] and cls[sorted_out[i]] == 4 and not _told(built, i, vol.get_size()):      # (a scratch is drawn as one)
				built_gone += 1
		near += _in_boxes(built, was, bare, 0.0)
		planted_near += _in_boxes(built, was, bare, 40.0)
		var got := _apart(shell, vol, off, 0.0)
		all += got.x
		far += got.y
		print("  ", dbg)
		dbg.clear()
		pushed += _apart(shell, vol, off, 4.0).y
		none += 1 if got.x == 0 else 0
		var sz := vol.get_size()
		for h: Vector2i in shell:
			var hollowed: PackedInt32Array = (shell[h] as Dictionary).get("cubes", PackedInt32Array())
			for i in range(0, hollowed.size(), 23):
				var at := Vector3i(posmod(hollowed[i], sz.x), floori(hollowed[i] / float(sz.x * sz.z)), floori(posmod(hollowed[i], sz.x * sz.z) / float(sz.x))) + Vector3i(2, 2, 2)
				for w: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0)]:
					if vol.get_voxel(at.x, at.y, at.z) == 0 or vol.get_voxel(at.x + w.x, at.y + w.y, at.z + w.z) != 0 or _narrow(vol, at + w):
						continue
					var p := (Vector3(at) + Vector3.ONE * 0.5 + Vector3(w) * 0.5 + off) * S
					var t2 := Time.get_ticks_usec()
					var found: Array = Shell.SiteCave.face_at(shell[h], p, Vector3(w))
					us += Time.get_ticks_usec() - t2
					struck += 1
					if found.is_empty():
						lost += 1
					elif (found[0] as Vector3).distance_to(p) > 0.01:
						off_skin += 1
						# an arrow that comes slantwise stands in the skin, on its own line
						var way := -Vector3(w) + (Vector3(w.y, w.z, w.x) as Vector3) * 0.5
						arrow.velocity = way * 30.0
						for plant in 2:
							RangedArrowProjectile.seen_wall = Callable() if plant == 1 else (func(_p: Vector3, _n: Vector3) -> Array: return found)
							var stuck: Vector3 = arrow._on_seen_wall(p, Vector3(w))
							var gap := absf((stuck - (found[0] as Vector3)).dot(found[1] as Vector3))
							var beside := (stuck - p).cross(way.normalized()).length()
							var into := way.normalized().dot(found[1] as Vector3)
							if into > -0.15 or absf(((found[0] as Vector3) - p).dot(found[1] as Vector3) / into) > 0.6:
								beside = 0.0           # (it grazes the facet: along its line the wall is far off)
							arrows[plant] += 1 if gap > 0.01 or beside > 0.01 else 0
		print("  %-12s skin of %d facets looked at, %d further than a hand; the volume hollowed in %.0f ms" % [kind, got.x, got.y, ms])
	_ok(none == 0, "SC1 every cave has a skin")
	_ok(all > 0 and far < all * 0.06, "SC1 the skin lies within a hand of the rock, %d of %d do not" % [far, all])
	_ok(pushed > all * 0.5, "SC1 PLANTED: pushed out by a quarter metre it is told, %d" % pushed)
	_ok(twice == 0 and changed == 0, "SC2 the same twice, the volume as it was")
	_ok(built_gone == 0, "SC3 nothing built goes with the rock, %d voxels do" % built_gone)
	_ok(near == 0, "SC3 the rock at a door, a niche stays, %d voxels do not" % near)
	RangedArrowProjectile.seen_wall = Callable()
	arrow.free()
	_ok(off_skin > 0 and arrows[0] == 0, "SC6 an arrow stands in the wall one sees, on its line, %d of %d do not" % [arrows[0], off_skin])
	_ok(arrows[1] > off_skin * 0.5, "SC6 PLANTED: not asked, %d would hang before it or vanish in it" % arrows[1])
	print("  %d faces struck, %d without a place on the skin, %.2f ms each" % [struck, lost, us / 1000.0 / maxf(struck, 1.0)])
	_ok(struck > 0 and lost < struck * 0.05, "SC5 a mark finds the skin, %d of %d do not" % [lost, struck])
	_ok(off_skin > struck * 0.3, "SC5 PLANTED: not asked, %d would lie off it by a centimetre and more" % off_skin)
	_ok(planted_near > 0, "SC3 PLANTED: further from them it goes, %d" % planted_near)


func _secrets() -> void:
	var ways := 0
	var covered := 0
	var left := 0
	var tells := 0
	var drawn := 0
	for i in 40:
		if ways >= 6 and tells >= 4:
			break
		var kind: String = ["cave", "barrow", "warren", "crypt", "lair"][posmod(i, 5)]
		var plan := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "way_%d" % i, seed = 7700 + i * 13, kind = kind, tier = 2}), {})
		if plan.is_empty():
			continue
		var built := SiteDungeonBuilder.build_level(plan, 0)
		SitePuzzlePieces.lay(built, plan, 0)
		var secret: Array = (built["blockers"] as Array).filter(func(b: Dictionary) -> bool: return String(b["kind"]) == "secret")
		if secret.is_empty():
			continue
		var off := V.local_off_of((built["volume"] as VoxelVolume).get_size())
		built["shell"] = Shell.draw(built, off)
		for q: Dictionary in built.get("keep_wall", []):
			if String(q["what"]) == "tell":
				tells += 1
				drawn += 1 if _inside(built["shell"], AABB(Vector3(q["lo"]), Vector3(q["hi"]) - Vector3(q["lo"])).grow(6.0), off, ["arrays"]) > 0 else 0
		for b: Dictionary in secret:
			ways += 1
			var box := AABB(Vector3(b["lo"]), Vector3(b["hi"]) - Vector3(b["lo"]))
			covered += 1 if _inside(built["shell"], box.grow(2.0), off, ["arrays", "rock"]) > 0 else 0
			V.clear_blocker(built, String(b["id"]))
			Shell.open(built, String(b["id"]), off)
			left += _inside(built["shell"], box, off, ["arrays", "rock"])
	print("  %d secret ways, %d covered; %d tells, %d drawn" % [ways, covered, tells, drawn])
	_ok(ways > 0 and left == 0, "SC4 nothing is left in %d opened ways, %d triangles are" % [ways, left])
	_ok(covered > 0, "SC4 PLANTED: left closed there is something, in %d" % covered)
	_ok(tells > 0 and drawn == tells, "SC4 a tell is drawn, %d of %d" % [drawn, tells])


## Triangles that reach into a box of the level's cells.
static func _inside(shell: Dictionary, box: AABB, off: Vector3, what: Array) -> int:
	var b := AABB((box.position + off) * S, box.size * S)
	var n := 0
	for p: Dictionary in shell.values():
		for w: String in what:
			var a: Array = p.get(w, [])
			if a.is_empty():
				continue
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(vs.size()))
			for t in range(0, ix.size() - 2, 3):
				if b.intersects(AABB(vs[ix[t]], Vector3.ZERO).expand(vs[ix[t + 1]]).expand(vs[ix[t + 2]])):
					n += 1
	return n


static func _told(built: Dictionary, i: int, sz: Vector3i) -> bool:
	var p := Vector3(posmod(i, sz.x), floori(i / float(sz.x * sz.z)), floori(posmod(i, sz.x * sz.z) / float(sz.x))) + Vector3.ONE * 0.5
	for q: Dictionary in built.get("keep_wall", []):
		if String(q["what"]) == "tell" and AABB(Vector3(q["lo"]), Vector3(q["hi"]) - Vector3(q["lo"])).has_point(p):
			return true
	return false


## Of every seventh facet: x looked at, y those further from the rock's old face than a hand and a half, along their own normal.
static var dbg := {}
static func _apart(shell: Dictionary, vol: VoxelVolume, off: Vector3, push: float) -> Vector2i:
	var out := Vector2i.ZERO
	for p: Dictionary in shell.values():
		var a: Array = p.get("rock", [])
		if a.is_empty():
			continue
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, ix.size() - 2, 21):
			var n := (vs[ix[t + 2]] - vs[ix[t]]).cross(vs[ix[t + 1]] - vs[ix[t]]).normalized()
			var c := (vs[ix[t]] + vs[ix[t + 1]] + vs[ix[t + 2]]) / 3.0 / S - off + n * push
			var f := Vector3i(c.floor())
			var way := 1.0 if vol.get_voxel(f.x, f.y, f.z) != 0 else -1.0
			var ok := way < 0.0 and push == 0.0 and _narrow(vol, f)      # (over a notch no body gets into)
			for k in 3:
				f = Vector3i((c + n * way * (float(k) + 0.5)).floor())
				if (vol.get_voxel(f.x, f.y, f.z) == 0) == (way > 0.0):
					ok = true
					break
			out.x += 1
			out.y += 0 if ok else 1
			if not ok and push == 0.0:
				var why := ("behind " if way > 0.0 else "before ") + ("floor" if n.y > 0.75 else ("roof" if n.y < -0.6 else "wall"))
				dbg[why] = int(dbg.get(why, 0)) + 1
	return out


## Rock on both sides of an air voxel within half a metre, along one axis at least.
static func _narrow(vol: VoxelVolume, f: Vector3i) -> bool:
	for a: Vector3i in [Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 1)]:
		var to := [0, 0]
		for w in 2:
			for k in range(1, 13):
				var q := f + a * (k if w == 0 else -k)
				if vol.get_voxel(q.x, q.y, q.z) != 0:
					to[w] = k
					break
		if int(to[0]) > 0 and int(to[1]) > 0 and int(to[0]) + int(to[1]) <= 13:
			return true
	return false


## Voxels gone in the boxes of doors and of what is to be kept, those boxes `wider`.
static func _in_boxes(built: Dictionary, was: PackedByteArray, bare: PackedByteArray, wider: float) -> int:
	var sz := (built["volume"] as VoxelVolume).get_size()
	var o := Vector3(built.get("origin", Vector3i.ZERO))
	var n := 0
	var boxes: Array[AABB] = []
	for b: Dictionary in built.get("blockers", []):
		if String(b["kind"]) == "secret":
			continue                                     # (covered like the wall beside it: SC4)
		boxes.append(AABB(Vector3(b["lo"]) + o, Vector3(b["hi"]) - Vector3(b["lo"])).grow(wider))
	for k: Dictionary in built.get("keep_wall", []):
		if String(k["what"]) == "tell":
			continue                                     # (drawn as what it is: SC4)
		boxes.append(AABB(Vector3(k["lo"]), Vector3(k["hi"]) - Vector3(k["lo"])).grow(wider))
	for b2: AABB in boxes:
		var lo := Vector3i(b2.position.floor()).max(Vector3i.ZERO)
		var hi := Vector3i(b2.end.ceil()).min(sz)
		for y in range(lo.y, hi.y):
			for z in range(lo.z, hi.z):
				for x in range(lo.x, hi.x):
					var i := x + sz.x * (z + sz.z * y)
					if was[i] != bare[i]:
						n += 1
	return n


func _plant(trial: Array) -> void:
	var built: Dictionary = trial[0]
	var off: Vector3 = trial[1]
	var cells: Dictionary = trial[2]
	var vol: VoxelVolume = built["volume"]
	var c: Vector3i = cells.keys()[int(cells.size() / 2.0)]
	for k in range(int(cells.size() / 2.0), cells.size()):      # (one with a single open side and wall behind it: a corner has no "behind")
		var q: Vector3i = cells.keys()[k] if k % 97 == 0 else c
		var open := 0
		var firm := false
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
			if vol.get_voxel(q.x + d.x, q.y + d.y, q.z + d.z) == 0:
				open += 1
				firm = vol.get_voxel(q.x - d.x, q.y - d.y, q.z - d.z) != 0 and not cells.has(q - d)
		if open == 1 and firm:
			c = q
			break
	var other := 0
	var bare := _stuffs(built)
	for id in range(1, 250):
		if not bare.has(id):
			other = id
			break
	var id0 := vol.get_voxel(c.x, c.y, c.z)
	vol.set_voxel(c.x, c.y, c.z, other)
	_ok(_covered(built, cells) == 1, "SH2 PLANTED: a sign cut in under a stone is told")
	_ok(not _cells(Shell.draw(built, off)).has(c), "SH2 drawn anew the sign is left free")
	vol.set_voxel(c.x, c.y, c.z, id0)
	# a hole behind one: the voxel behind it, away from the room
	var b := c
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
		if vol.get_voxel(c.x + d.x, c.y + d.y, c.z + d.z) == 0:
			b = c - d
			break
	var id1 := vol.get_voxel(b.x, b.y, b.z)
	vol.set_voxel(b.x, b.y, b.z, 0)
	_ok(b != c and _seen_through(vol, cells) >= 1, "SH3 PLANTED: a hole behind a stone is told")
	vol.set_voxel(b.x, b.y, b.z, id1)
	# SH4: cleared after the planning
	var shell: Dictionary = trial[3]
	var at := Vector2i(floori(c.x / float(Shell.CHUNK)) * Shell.CHUNK, floori(c.z / float(Shell.CHUNK)) * Shell.CHUNK)
	vol.set_voxel(c.x, c.y, c.z, 0)
	V.vis_mesh(vol, at, off, null, [] as Array[PackedVector4Array], shell.get(at, {}))
	_ok(vol.get_voxel(c.x, c.y, c.z) == 0, "SH4 what was cleared stays cleared")
	Shell.show_again(vol, (shell[at] as Dictionary)["cells"])
	_ok(vol.get_voxel(c.x, c.y, c.z) != 0, "SH4 PLANTED: with everything put back it would stand again")


static func _sum(vol: VoxelVolume) -> int:
	var sz := vol.get_size()
	var h := 0
	for z in range(0, sz.z, 2):
		for x in range(0, sz.x, 2):
			for y in sz.y:
				h = hash([h, vol.get_voxel(x, y, z)]) if posmod(x + y + z, 3) == 0 else h
	return h


static func _tris(m: ArrayMesh) -> int:
	var n := 0
	for si in (m.get_surface_count() if m != null else 0):
		n += int(m.surface_get_array_index_len(si) / 3.0)
	return n


## Every voxel the stones stand for -> what lay there.
static func _cells(shell: Dictionary) -> Dictionary:
	var out := {}
	for p: Dictionary in shell.values():
		var cs: PackedInt32Array = p["cells"]
		for i in range(0, cs.size(), 4):
			out[Vector3i(cs[i], cs[i + 1], cs[i + 2])] = cs[i + 3]
	return out


## Corners of the stones, `push` voxels along their faces' own way, that lie in none of the voxels left out (a hair's breadth allowed).
static func _before(shell: Dictionary, vol: VoxelVolume, cells: Dictionary, off: Vector3, push: float, hung: Dictionary, tells: Array[AABB], rings: Array[AABB]) -> int:
	var n := 0
	for p: Dictionary in shell.values():
		var a: Array = p["arrays"]
		if a.is_empty():
			continue
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(vs.size()))
		for t in range(0, ix.size() - 2, 3):
			var q := (vs[ix[t]] + vs[ix[t + 1]] + vs[ix[t + 2]]) / 3.0 / S - off + ns[ix[t]] * (push - 0.02)
			var told := false
			for b: AABB in tells:                            # (a tell is meant to be seen: SC4)
				told = told or b.has_point(q)
			if told:
				continue
			var c := Vector3i(q.floor())
			if cells.has(c):
				continue
			# the foot of a stone lies on the voxel behind: within a hand of one left out, and behind it
			var near := false
			for dy in range(-3, 4):                          # a root or a leaf: by the strand it stands for
				for dx in range(-2, 3):
					for dz in range(-2, 3):
						near = near or hung.has(c + Vector3i(dx, dy, dz))
			if near:
				continue
			var round_here := rings.any(func(b: AABB) -> bool: return b.has_point(q))
			for d27 in 27:
				var d := Vector3i(posmod(d27, 3) - 1, posmod(floori(d27 / 3.0), 3) - 1, floori(d27 / 9.0) - 1)
				if cells.has(c + d) and vol.get_voxel(c.x, c.y, c.z) != 0 and AABB(Vector3(c + d), Vector3.ONE).grow(HAND - 1.0).has_point(q):
					near = true
				elif cells.has(c + d) and round_here and AABB(Vector3(c + d), Vector3.ONE).grow(STEP).has_point(q):      # a round wall goes slantwise over the steps of its voxels
					near = true
			if not near and float((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[ix[t]].y) > 7.5:      # it lies loose, or drips: a heel's height, or over one's head
				var under := 0
				while under < 34 and c.y - under > 0 and vol.get_voxel(c.x, c.y - under, c.z) == 0:
					under += 1
				near = under <= 6 or under >= 34 or _beside(vol, c)
			if not near:
				n += 1
				var far := 9.0
				for e: Vector3i in cells if n % 40 == 1 and push == 0.0 else {}:
					if (e - c).length_squared() < 40:
						var w := (q - (Vector3(e) + Vector3.ONE * 0.5)).abs() - Vector3.ONE * 0.5
						far = minf(far, maxf(w.x, maxf(w.y, w.z)))
				if n % 40 == 1:
					where["%.1f off" % far] = int(where.get("%.1f off" % far, 0)) + 1
				var nn := ns[ix[t]]
				var uv: Vector2 = (a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[ix[t]]
				var k := "%s %s of %s" % ["before" if vol.get_voxel(c.x, c.y, c.z) == 0 else "behind", "floor" if nn.y > 0.6 else ("roof" if nn.y < -0.6 else "wall"), uv.snappedf(1.0)]
				where[k] = int(where.get(k, 0)) + 1
				if n % 400 == 1 and push == 0.0:
					where["at %s n %s" % [c, nn.snappedf(0.1)]] = 1
	return n


## Whether a wall stands within a hand and a half: nobody walks there.
static func _beside(vol: VoxelVolume, c: Vector3i) -> bool:
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		for k in range(1, 4):
			if vol.get_voxel(c.x + d.x * k, c.y + d.y * k, c.z + d.z * k) != 0:
				return true
	return false


## The voxels of roots and moss out of `cells`: they hang in the air and are no wall.
static func _take_hung(built: Dictionary, cells: Dictionary) -> Dictionary:
	var ids := {}
	var pal: VoxelPalette = built["pal"]
	for g: String in Shell.HANGS:
		for id: Variant in (pal.groups[StringName(g)] if pal.groups.has(StringName(g)) else []):
			ids[int(id)] = true
	var out := {}
	for c: Vector3i in cells.keys():
		if ids.has(int(cells[c])):
			out[c] = true
			cells.erase(c)
	return out


static func _stuffs(built: Dictionary) -> Dictionary:
	var ok := {}
	var pal: VoxelPalette = built["pal"]
	for g: Variant in pal.groups:
		if String(g) in Shell.WALLS or String(g) in Shell.FLOORS or String(g) in Shell.EARTH:
			for id: Variant in pal.groups[g]:
				ok[int(id)] = true
	return ok


static func _covered(built: Dictionary, cells: Dictionary) -> int:
	var vol: VoxelVolume = built["volume"]
	var ok := _stuffs(built)
	var boxes: Array[AABB] = []
	var o := Vector3(built.get("origin", Vector3i.ZERO))
	for b: Dictionary in built.get("blockers", []):
		if String(b["kind"]) == "secret":
			continue                                     # (covered like the wall beside it: SC4)
		boxes.append(AABB(Vector3(b["lo"]) + o, Vector3(b["hi"]) - Vector3(b["lo"])))
	for k: Dictionary in built.get("keep_wall", []):
		if String(k["what"]) == "tell":
			continue                                     # (drawn as what it is: SC4)
		boxes.append(AABB(Vector3(k["lo"]), Vector3(k["hi"]) - Vector3(k["lo"])))
	var n := 0
	for c: Vector3i in cells:
		var bad := not ok.has(vol.get_voxel(c.x, c.y, c.z)) and not _told(built, c.x + vol.get_size().x * (c.z + vol.get_size().z * c.y), vol.get_size())
		for b2: AABB in boxes:
			bad = bad or b2.has_point(Vector3(c) + Vector3.ONE * 0.5)
		n += 1 if bad else 0
	return n


## Voxels left out with air beside them that is not the room before them: a hole one looks through.
static func _seen_through(vol: VoxelVolume, cells: Dictionary) -> int:
	var n := 0
	for c: Vector3i in cells:
		var hole := true
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 1, 0)]:
			var ends := [true, true]                       # through what is left out, a hand deep at most: is it open there
			for w in 2:
				var at := c
				for k in 4:
					at += d * (1 if w == 0 else -1)
					if not cells.has(at):
						break
				ends[w] = vol.get_voxel(at.x, at.y, at.z) == 0
			if ends[0] != ends[1]:
				hole = false
		n += 1 if hole else 0
	return n

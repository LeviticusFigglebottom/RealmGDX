extends SceneTree
## No hole in the rock: a level is cut out of a solid block, so the block's outermost skin must be whole on all six sides.
## Where it is not, one looks out of the dungeon into the empty sky, or falls. A roof that has fallen in on purpose
## (SiteDressingKit.sky_shaft, its anchor `shaft`) may open the top face above itself, nowhere else; the shaft of a ladder that leads
## down (`ladders`) the floor's, where a well carries it on.
##   CL1 the hand-made places, every level   CL2 every kind, a hold and a delve, every level   CL3 planted: one voxel out of
##   the floor and one out of the roof beside a shaft are found, the one above the shaft is not
##   godot --headless --path game --script res://world/dungeons/tests/test_site_closed.gd -- [kinds=a,b] [seeds=6]

var _p := 0
var _f := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	_p += int(ok)
	_f += int(not ok)
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])


func _run() -> void:
	var only: Array = []
	var seeds := 1
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("kinds="):
			only = Array(s.trim_prefix("kinds=").split(","))
		elif s.begins_with("seeds="):
			seeds = s.trim_prefix("seeds=").to_int()
	var planted := {}
	var bad: Array[String] = []
	var n := 0
	for id: String in SitePreset.ids():
		var p := SitePresetProof.plan_for(id)
		for lv in (p.levels as Array).size():
			var b := SiteDungeonBuilder.build_level(p, lv)
			SitePuzzlePieces.lay(b, p, lv)
			n += 1
			_look(b, "%s level %d" % [id, lv], bad)
			if planted.is_empty():
				planted = b
	_ok("CL1", n > 0 and bad.is_empty(), "%d levels of the hand-made places; open: %s" % [n, "; ".join(bad.slice(0, 12))])
	var kinds: Array = (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys()
	kinds.sort()
	bad.clear()
	n = 0
	for kind: String in kinds:
		if not only.is_empty() and not only.has(kind):
			continue
		for i in seeds * 2:
			var tier := 4 if i % 2 == 1 else 1
			var q := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "closed_%s" % kind, seed = 5471 + tier + (i >> 1) * 7919, kind = kind, tier = tier}), DungeonRoster.resolve_knobs({}))
			for lv2 in (q.levels as Array).size():
				var b2 := SiteDungeonBuilder.build_level(q, lv2)
				SitePuzzlePieces.lay(b2, q, lv2)
				n += 1
				_look(b2, "%s t%d seed %d level %d" % [kind, tier, (i >> 1) + 1, lv2], bad)
	_ok("CL2", n > 0 and bad.is_empty(), "%d levels of the kinds; open: %s" % [n, "; ".join(bad.slice(0, 12))])
	var vol: VoxelVolume = planted.volume
	var sz := vol.get_size()
	var mid := Vector3(sz.x >> 1, 24, sz.z >> 1)
	var before := open_in(vol, [mid]).size()
	vol.set_voxel(int(mid.x), 0, int(mid.z), 0)
	vol.set_voxel(int(mid.x) + 14, sz.y - 1, int(mid.z), 0)
	vol.set_voxel(int(mid.x), sz.y - 1, int(mid.z), 0)
	var found := open_in(vol, [mid]).size() - before
	_ok("CL3", found == 2, "planted: of a voxel out of the floor, one out of the roof beside a shaft and one above it %d are found (2 wanted)" % found)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(int(_f > 0))


func _look(b: Dictionary, name: String, bad: Array[String]) -> void:
	var at := open_in(b.volume, (b.anchors as Dictionary).get("shaft", []), b.get("ladders", []))
	if not at.is_empty():
		var lo: Vector3i = at[0]
		var hi: Vector3i = at[0]
		for c: Vector3i in at:
			lo = lo.min(c)
			hi = hi.max(c)
		bad.append("%s: %d voxels, %s to %s of %s, way in %s" % [name, at.size(), str(lo), str(hi), str((b.volume as VoxelVolume).get_size()), str((b.entrance_pos as Vector3i) - (b.get("origin", Vector3i.ZERO) as Vector3i))])


## The empty voxels of the block's six outer faces, without those of the top above a fallen roof (12 = its widest reach)
## and those of the floor in the shaft of a ladder down.
static func open_in(vol: VoxelVolume, shafts: Array, ladders: Array = []) -> Array[Vector3i]:
	var sz := vol.get_size()
	var out: Array[Vector3i] = []
	for x in sz.x:
		for z in sz.z:
			for y: int in [0, sz.y - 1]:
				if vol.get_voxel(x, y, z) == 0 and not (_over(shafts, x, z) if y > 0 else _down(ladders, x, z)):
					out.append(Vector3i(x, y, z))
	for y2 in range(1, sz.y - 1):
		for x2 in sz.x:
			for z2: int in [0, sz.z - 1]:
				if vol.get_voxel(x2, y2, z2) == 0:
					out.append(Vector3i(x2, y2, z2))
		for z3 in range(1, sz.z - 1):
			for x3: int in [0, sz.x - 1]:
				if vol.get_voxel(x3, y2, z3) == 0:
					out.append(Vector3i(x3, y2, z3))
	return out


static func _over(shafts: Array, x: int, z: int) -> bool:
	for s: Vector3 in shafts:
		if Vector2(s.x - 0.5, s.z - 0.5).distance_to(Vector2(x, z)) <= 12.0:
			return true
	return false


static func _down(ladders: Array, x: int, z: int) -> bool:
	for l: Dictionary in ladders:
		if bool(l.down) and (l.shaft as Rect2i).has_point(Vector2i(x, z)):
			return true
	return false

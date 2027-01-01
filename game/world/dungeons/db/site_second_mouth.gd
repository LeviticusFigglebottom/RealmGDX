class_name SiteSecondMouth
extends RefCounted
## What stands where a dungeon lets him out that is not where he came in (country number 5 on; the rows are WORLDGEN's,
## RegionDesign.second_mouths): a heap of dug earth with a robbers' hole in it, or a shaft's kerb with a windlass and an iron grate.
## Both are shut from without and say so: the hole is choked with the stones they pushed out behind them, the grate is barred below.
## A row whose `way` is "in" has one of SiteFoundWay's pieces instead, and by that he goes in.
##   parts(row)      the one part RegionSites builds at the spot
##   below(head)     what the country is told lies there: the kind, and "" where no second mouth is wanted
##   prefab(part)    the grown piece {mesh or surfaces, col, lights, flames, size}, as SiteMouths.prefab
## Piece space: he stands at the middle and looks along +z; the piece lies behind him, from 1.5 m to 3.6 m.
## Pure and worker-safe.

const S := 1.0 / 16.0
const VERSION := 1                       # part of the prefab's key: raise it when the look changes
const KIND := "second_mouth"
const W := 72
const D := 44
const SUNK := 18                         # so deep it goes into the land: the ground behind him may fall a metre
const H := SUNK + 44
const BACK := 24 + D / 2                 # from where he stands to the piece's middle

const EARTH := &"dirt"                   # theme-lint: ok (ids of the palette's groups)
const STONE := &"stone"                  # theme-lint: ok
const WOOD := &"wood"                    # theme-lint: ok
const IRON := &"iron"                    # theme-lint: ok
const ROPE := &"rope"                    # theme-lint: ok
const ROOT := &"trunk"                   # theme-lint: ok
const DARK := &"dark"                    # theme-lint: ok


## Half a minute back to the way in asks for nothing (measured over six countries: every place of one or two levels is there or under it),
## and a house of the dead that a family kept has its barred door (judge.json `barred`). What is left: the long ones, and the barrows the
## composer lays out (47 s), where the robbers were before him. `head`: SiteMouths.heads.
static func below(head: Dictionary) -> String:
	var kind := String(head.get("kind", ""))
	if String(head.get("made", "")) != "":
		return kind
	if not String(head.get("size", "")) in ["delve", "deep_delve"] or ((SiteJudge.data().get("barred", {}) as Dictionary).get("kinds", []) as Array).has(kind):
		return ""
	return kind


static func parts(row: Dictionary) -> Array:
	var sd := absi(RealmRng.hash_string("%s|%s" % [row.site, row.kind])) % 3      # (three of each are enough: no two lie near each other)
	return [{"id": "second_%s_piece" % row.site, "kind": KIND, "type": "%s/v%d" % [row.kind, VERSION], "seed": sd, "pos": row.pos, "rot": int(row.rot), "y": float(row.y),
		"spec": {"way": String(row.kind), "seed": sd}}]


## The voxel where its dark begins, behind what shuts it: nobody comes there from without (test_site_second_mouth).
static func dark(way: String) -> Vector3i:
	return Vector3i(W / 2, SUNK + 2, 22) if way == "shaft" else Vector3i(W / 2, SUNK + 8, 22)


static func grow(spec: Dictionary) -> VoxelVolume:
	if SiteFoundWay.KINDS.has(String(spec.way)):
		return SiteFoundWay.grow(spec)
	var b := _B.new(int(spec.seed))
	if String(spec.way) == "shaft":
		b.shaft()
	else:
		b.hole()
	return b.vol


static func prefab(part: Dictionary, surfaces_only := false) -> Dictionary:
	var vol := grow(part["spec"])
	var sz := vol.get_size()
	var w := sz.x
	var deep := sz.z
	var off := Vector3(-w / 2, -SUNK, -BACK + D / 2 - deep)      # its face always where he would touch it
	var out := {}
	if surfaces_only and vol.has_method(&"mesh_surfaces"):
		out["surfaces"] = vol.call(&"mesh_surfaces", Vector2i.ZERO, Vector2i(w, deep), S, off, true)
	else:
		out["mesh"] = vol.build_mesh_merged(Vector2i(0, 0), Vector2i(w, deep), S, off)
	var faces: Variant = vol.build_collision(Vector2i(0, 0), Vector2i(w, deep), S, off)
	out.merge({"col": faces if faces is PackedVector3Array else PackedVector3Array(), "size": Vector3(sz) * S, "lights": [], "flames": []})
	return out


class _B:
	var vol := VoxelVolume.new()
	var pal := VoxelPalette.new(&"overworld")
	var R: SiteRng
	var salt := 0

	var nx := W
	var ny := H
	var nz := D

	func _init(seed: int, size := Vector3i(W, H, D)) -> void:
		nx = size.x
		ny = size.y
		nz = size.z
		R = SiteRng.new(seed + 1, 0x2D17)
		salt = seed * 131 + 7
		vol.create(size)
		pal.apply_to(vol)

	func put(x: int, y: int, z: int, g: StringName) -> void:
		if x >= 0 and y >= 0 and z >= 0 and x < nx and y < ny and z < nz:
			vol.set_voxel(x, y, z, pal.ppick(g, x, y, z))

	func box(lo: Vector3i, hi: Vector3i, g: StringName) -> void:
		for y in range(lo.y, hi.y + 1):
			for z in range(lo.z, hi.z + 1):
				for x in range(lo.x, hi.x + 1):
					put(x, y, z, g)

	## A bar from a to b, `r` voxels thick.
	func bar(a: Vector3, b: Vector3, r: int, g: StringName) -> void:
		var n := int(ceil(a.distance_to(b) * 1.5))
		for i in n + 1:
			var p := a.lerp(b, float(i) / float(n))
			box(Vector3i(p.round()), Vector3i(p.round()) + Vector3i.ONE * (r - 1), g)

	func stone(c: Vector3, r: Vector3) -> void:
		vol.fill_blob(c, r, PackedInt32Array(pal.groups[STONE]), 0.35, (salt + int(c.x) * 7) % 997, false)

	## Dug earth thrown up behind a gap one man can crawl out of: flat and wide, worn by rain, with the stones they pushed out after
	## them stuck fast in it, and the spade that broke on the last of them.
	func hole() -> void:
		var cx := W / 2.0
		for z in D:
			for x in W:
				var dx := (x + 0.5 - cx) / 33.0
				var dz := (z + 0.5 - 20.0) / (19.0 if z < 20 else 22.0)
				var d := sqrt(dx * dx + dz * dz) + (VoxelVolume.fbm(x / 9.0, z / 9.0, salt, 3) - 0.5) * 0.34
				if d >= 1.0:
					continue
				var h := int(20.0 * pow(1.0 - d, 0.72) + (VoxelVolume.fbm(x / 4.0, z / 4.0, salt + 3, 2) - 0.5) * 3.0)
				for y in range(0, SUNK + maxi(h, 0)):
					put(x, y, z, EARTH)
		# the gap, in the heap's face: black inside
		var gap := Vector3(cx, SUNK + 5, 30)
		for z in range(20, D):
			for x in range(int(cx) - 11, int(cx) + 11):
				for y in range(SUNK - 2, SUNK + 13):
					var q := Vector2((x + 0.5 - cx) / 10.0, (y - SUNK - 1.0) / 11.0)
					if q.length() < 1.0 + (VoxelVolume.hash3(x, y, z / 3) - 0.5) * 0.14:
						vol.set_voxel(x, y, z, 0)
		box(Vector3i(int(cx) - 12, SUNK - 3, 17), Vector3i(int(cx) + 11, SUNK + 14, 19), DARK)
		# what chokes it
		for p: Array in [[-6.0, 2.0, 5.5, 4.0], [2.5, 1.5, 6.5, 4.5], [8.0, 3.0, 4.0, 3.5], [-1.5, 8.0, 5.0, 3.5], [5.5, 9.0, 4.0, 3.0], [-8.0, 8.0, 3.5, 3.0]]:
			stone(Vector3(cx + float(p[0]) + R.f() * 1.5, SUNK + float(p[1]), gap.z - 4.0 + R.f() * 3.0), Vector3(float(p[2]), float(p[3]), 4.0))
		for k in 5:                                          # roots hang over its lip
			var x := int(cx) + R.i(-10, 9)
			bar(Vector3(x, SUNK + 14, 29 + k % 3), Vector3(x + R.i(-2, 2), SUNK + R.i(6, 10), 33), 1, ROOT)
		for k in 7:                                          # and some lie about
			stone(Vector3(R.i(8, W - 9), SUNK + 0.5, R.i(34, D - 4)), Vector3(R.i(2, 4), 2.0, R.i(2, 3)))
		# the spade: its blade flat on the earth, its broken shaft upright beside it
		var sx := 12 if R.f() < 0.5 else W - 15
		var foot := vol.get_column_top(sx, 27)
		bar(Vector3(sx, foot - 4, 27), Vector3(sx + 3, foot + 15, 24), 2, WOOD)
		for i in 3:
			put(sx + 3 + i % 2, foot + 16 + i, 24, WOOD)
		var bx := sx + (8 if sx < W / 2 else -10)
		for z in range(33, 41):
			for x in range(bx, bx + 6):
				if z < 39 or absi(x - bx - 2) < 2:
					put(x, maxi(vol.get_column_top(x, z), SUNK - 1), z, IRON)
		bar(Vector3(bx + 2, SUNK + 1, 33), Vector3(bx + 4, SUNK + 2, 27), 2, WOOD)

	## An old winding shaft: a low kerb of stones, a grate let into it with its bars crossed, over it a windlass with what is left of its rope.
	func shaft() -> void:
		var c := Vector2(W / 2.0, 22.0)
		for z in D:
			for x in W:
				var d := Vector2(x + 0.5, z + 0.5).distance_to(c)
				var ang := atan2(z + 0.5 - c.y, x + 0.5 - c.x)
				if d < 13.5:
					for y in range(0, SUNK + 2):      # (above the land, which nobody has dug out here)
						put(x, y, z, DARK)
				elif d < 20.0:
					var block := int(floor(ang * 20.0 / 9.0))
					var top := SUNK + 6 - int(VoxelVolume.hash3(block, salt, 3) * 2.6)
					for y in range(0, top):
						var joint := y % 5 == 4 or posmod(int(ang * 20.0) + (y / 5) * 4, 9) == 0
						if joint and y == top - 1 and VoxelVolume.hash3(x, z, 1) < 0.5:
							continue
						put(x, y, z, EARTH if joint and y < SUNK + 1 else STONE)
				elif d < 21.9 and VoxelVolume.hash3(x, z, salt) < 0.6:
					for y in range(0, SUNK + 1):
						put(x, y, z, EARTH)
		# the grate: flat bars crossed, its frame on the kerb's inner edge, the bolt's staple from below
		for k in range(-2, 3):
			var w := int(sqrt(maxf(0.0, 14.5 * 14.5 - float(k * 6) * float(k * 6))))
			box(Vector3i(int(c.x) - w, SUNK + 3, int(c.y) + k * 6), Vector3i(int(c.x) + w - 1, SUNK + 3, int(c.y) + k * 6 + 1), IRON)
			box(Vector3i(int(c.x) + k * 6, SUNK + 2, int(c.y) - w), Vector3i(int(c.x) + k * 6 + 1, SUNK + 2, int(c.y) + w - 1), IRON)
		for a in 96:
			var q := c + Vector2.from_angle(TAU * a / 96.0) * 13.6
			box(Vector3i(int(q.x), SUNK + 2, int(q.y)), Vector3i(int(q.x), SUNK + 4, int(q.y)), IRON)
		# the windlass: two forked posts beside the kerb, a roller, its crank, four turns of rope and a frayed end
		var y_r := SUNK + 31
		for side: int in [-1, 1]:
			var px := int(c.x) + side * 24 - 1
			box(Vector3i(px, 0, int(c.y) - 2), Vector3i(px + 2, y_r + 1, int(c.y) + 1), WOOD)
			bar(Vector3(px, SUNK - 2, c.y - 13), Vector3(px, y_r - 8, c.y - 2), 2, WOOD)
			bar(Vector3(px, SUNK - 2, c.y + 11), Vector3(px, y_r - 8, c.y + 1), 2, WOOD)
			box(Vector3i(px, y_r + 2, int(c.y) - 4), Vector3i(px + 2, y_r + 5, int(c.y) - 3), WOOD)
			box(Vector3i(px, y_r + 2, int(c.y) + 2), Vector3i(px + 2, y_r + 5, int(c.y) + 3), WOOD)
		box(Vector3i(int(c.x) - 27, y_r + 2, int(c.y) - 2), Vector3i(int(c.x) + 26, y_r + 5, int(c.y) + 1), WOOD)
		box(Vector3i(int(c.x) + 27, y_r + 3, int(c.y) - 1), Vector3i(int(c.x) + 30, y_r + 4, int(c.y)), IRON)
		box(Vector3i(int(c.x) + 29, y_r - 7, int(c.y) - 1), Vector3i(int(c.x) + 30, y_r + 4, int(c.y)), IRON)
		box(Vector3i(int(c.x) + 31, y_r - 7, int(c.y) - 1), Vector3i(int(c.x) + 34, y_r - 6, int(c.y)), WOOD)
		for k in 5:
			var rx := int(c.x) - 8 + k * 3
			box(Vector3i(rx, y_r + 1, int(c.y) - 3), Vector3i(rx + 1, y_r + 6, int(c.y) + 2), ROPE)
		bar(Vector3(c.x + 4, y_r + 1, c.y + 2), Vector3(c.x + 5, SUNK + 17, c.y + 2), 1, ROPE)
		put(int(c.x) + 4, SUNK + 16, int(c.y) + 3, ROPE)

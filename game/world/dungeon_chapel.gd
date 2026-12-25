class_name DungeonChapel
extends RefCounted
## The Sunken Chapel, behind the hall's north wall: an older holy place the dungeon was dug beneath,
## sunk into the rock. Three levels, each with its own way in:
##
##   Nave (hall floor level)   a tall ashlar nave with a curved apse. The altar stands in a thin crack of
##                             daylight. Pews in two blocks with a centre aisle and a cross-aisle in front
##                             of the side entrance. The original west door is bricked up and broken.
##                             The south-east floor has subsided into the crypt and the pews have slid
##                             towards the hole. A confessional, a font, the saint in the apse with its
##                             face chiselled off, and stained glass that is mostly shards.
##   Triforium (gallery level) a stone ledge along the south wall, broken in two places, reached through a
##                             blocked lancet window that has been knocked open from the hall gallery.
##                             From its east end, corbels lead up to the tie-beams; walk the last beam to
##                             a hole into the anchorite's cell.
##   Anchorite's cell (roof)   where a hermit walled himself in: his bones still kneel at the squint
##                             (the slit through which he watched the altar), with a reliquary and his
##                             book. The only way out is the long drop back to the nave.
##   Crypt (undercroft level)  under the nave: burial niches in rows, sarcophagi in the side aisles
##                             between the pillars, an ossuary wall of skulls at the west end, a
##                             flooded south aisle, and a squatter's camp. Somebody still lights the
##                             candles. Reached by the stair behind the north pews, by the collapse,
##                             or along the ossuary channel from the drains.
##
## Ways in: the crack in the hall's north wall under the gallery (ground); the gallery window (high);
## the channel from the drains (low). Every join comes out somewhere quiet: a corner, a side wall, or
## the far end of an aisle.

const FY := DungeonBuilder.FY
const UY := 8
const NAVE := {lo = Vector3i(200, FY, 16), hi = Vector3i(360, FY + 140, 90)}
const MID := 53                                   # the nave's centre line
const APSE_C := Vector2i(360, 53)
const APSE_R := 33
const APSE_H := FY + 124
const CRYPT := {lo = Vector3i(204, UY, 18), hi = Vector3i(356, FY - 4, 88)}
const CELL := {lo = Vector3i(330, FY + 108, 2), hi = Vector3i(362, FY + 132, 14)}
const CHANNEL_N := {lo = Vector3i(292, UY, 88), hi = Vector3i(308, UY + 30, 362)}
const CHANNEL_W := {lo = Vector3i(308, UY, 346), hi = Vector3i(320, UY + 30, 362)}
const LEDGE_Y := DungeonBuilder.GALLERY_Y        # the triforium walks at gallery height
const LEDGE_Z := Vector2i(82, 90)
const LEDGE_GAPS: Array[Vector2i] = [Vector2i(270, 284), Vector2i(316, 330)]
const WINDOW_X := Vector2i(236, 248)
const SPLIT_X := 275
const BEAMS_X: Array[int] = [214, 246, 278, 310, 342]
const BEAM_TOP := FY + 108
const STAIRWELL := {lo = Vector3i(300, FY - 8, 18), hi = Vector3i(348, FY, 30)}
const COLLAPSE := {lo = Vector3i(330, FY - 4, 62), hi = Vector3i(352, FY, 78)}
const POOL := {lo = Vector3i(236, UY, 70), hi = Vector3i(292, UY, 88)}
const X := Vector3i(1, 0, 0)
const Z := Vector3i(0, 0, 1)

var b: DungeonBuilder
var k: BedroomKit
var raw: int


func _init(builder: DungeonBuilder) -> void:
	b = builder
	k = BedroomKit.new(builder)
	raw = builder.pal.groups[&"drock"][1]


func build() -> void:
	_split()                    # first: its floor refill must not touch the crypt
	b.carve(NAVE.lo, NAVE.hi)
	_carve_apse()
	b.carve(CRYPT.lo, CRYPT.hi)
	b.carve(CELL.lo, CELL.hi)
	b.carve(Vector3i(340, BEAM_TOP, CELL.hi.z), Vector3i(350, BEAM_TOP + 20, NAVE.lo.z))   # cell's mouth
	b.carve(CHANNEL_N.lo, CHANNEL_N.hi)
	b.carve(CHANNEL_W.lo, CHANNEL_W.hi)
	_window()
	_ashlar(NAVE.lo - Vector3i(2, 2, 2), Vector3i(APSE_C.x + APSE_R + 2, NAVE.hi.y + 2, NAVE.hi.z + 2), &"plank")
	_ashlar(CRYPT.lo - Vector3i(2, 2, 2), CRYPT.hi + Vector3i(2, 4, 2), &"vault")
	_ashlar(CELL.lo - Vector3i(2, 2, 2), CELL.hi + Vector3i(2, 2, 8), &"plank")
	b.dress(CHANNEL_N, &"flag", &"rock")
	b.dress(CHANNEL_W, &"flag", &"rock")
	_daylight()
	_stairwell()
	_collapse()
	_ledge()
	_roof()
	_nave()
	_apse()
	_pulpit()
	_crypt()
	_channel()
	_cell()


# ---------- shell ----------

func _carve_apse() -> void:
	for z in range(APSE_C.y - APSE_R, APSE_C.y + APSE_R):
		for x in range(APSE_C.x, APSE_C.x + APSE_R):
			var d := Vector2(x + 0.5 - APSE_C.x, z + 0.5 - APSE_C.y).length()
			if d >= APSE_R:
				continue
			# A half-dome: the crown drops towards the curved wall.
			var top := APSE_H - int((d / APSE_R) * (d / APSE_R) * 30.0)
			for y in range(FY, top):
				b.volume.set_voxel(x, y, z, 0)


## Built masonry, unlike the dug rock around it: coursed ashlar blocks with recessed joints, big
## flagstones underfoot; plank ceilings (nave, cell) or ashlar vaulting (crypt).
func _ashlar(lo: Vector3i, hi: Vector3i, ceiling: StringName) -> void:
	for y in range(lo.y, hi.y):
		for z in range(lo.z, hi.z):
			for x in range(lo.x, hi.x):
				if b.volume.get_voxel(x, y, z) != raw:
					continue
				if not b.solid(x, y + 1, z):
					_flag(x, y, z)
				elif not b.solid(x, y - 1, z):
					if ceiling == &"plank":
						var board := floori(x / 6.0)
						b.put(x, y, z, &"dark" if posmod(x, 6) == 0 else &"dplank", b.line_shade(z, x, board, z / 40))
					else:
						_block(x, y, z, x + z * 3)
				else:
					for n: Vector3i in [X, -X, Z, -Z]:
						if not b.solid(x + n.x, y, z + n.z):
							_wall_block(Vector3i(x, y, z), n, z if n.x != 0 else x)
							break


func _flag(x: int, y: int, z: int) -> void:
	var row := floori(z / 16.0)
	var off := int(VoxelVolume.hash3(row, 1, 9) * 16.0)
	var col := floori((x + off) / 18.0)
	if posmod(z, 16) == 0 or posmod(x + off, 18) == 0:
		b.put(x, y, z, &"dmortar", 0)
	else:
		var s := int(VoxelVolume.hash3(col, row, 4) * 3.99)
		if VoxelVolume.hash3(x, y, z) < 0.05:
			s = maxi(s - 1, 0)
		b.put(x, y, z, &"cstone", s)


func _block(x: int, y: int, z: int, u: int) -> void:
	b.put(x, y, z, &"cstone", int(VoxelVolume.hash3(u / 12, y / 7, 3) * 3.99))


func _wall_block(p: Vector3i, inward: Vector3i, u: int) -> void:
	var course := floori(p.y / 7.0)
	var off := (course % 2) * 7
	var joint := posmod(p.y, 7) == 0 or posmod(u + off, 14) == 0
	if joint:
		b.volume.set_voxel(p.x, p.y, p.z, 0)
		var q := p - inward
		b.put(q.x, q.y, q.z, &"dmortar", 0)
		return
	var block := floori((u + off) / 14.0)
	var s := int(VoxelVolume.hash3(block, course, 7) * 3.99)
	var low := 0
	while low < 30 and not b.solid(p.x + inward.x, p.y - low - 1, p.z + inward.z):
		low += 1
	if VoxelVolume.value_noise(u / 3.0, p.y / 40.0, 33) > 0.66:
		s = 4 if VoxelVolume.hash3(u, p.y, 1) < 0.7 else 0     # damp streaks down from the vault
	if low < 7:
		s = 4                                         # a darker plinth course
	elif low < 16 and VoxelVolume.value_noise(u / 8.0, p.y / 6.0, 31) > 0.62:
		b.put(p.x, p.y, p.z, &"dmoss", int(VoxelVolume.hash3(p.x, p.y, p.z) * 2.99))
		return
	b.put(p.x, p.y, p.z, &"cstone", s)


## A crack through the hall's north wall under the gallery, widening into the nave's south aisle.
func _split() -> void:
	var path: Array[Vector3] = [Vector3(SPLIT_X, FY + 13, 101), Vector3(SPLIT_X - 2, FY + 13, 97),
			Vector3(SPLIT_X + 1, FY + 13, 92), Vector3(SPLIT_X, FY + 13, 88)]
	b.burrow(path, Vector3(7, 16, 5), 71)
	b.finish(Vector3i(SPLIT_X - 12, FY - 4, 88), Vector3i(SPLIT_X + 12, FY + 32, 102))
	# Fallen masonry on the hall side, a few dressed blocks among the rubble: a hint of what's beyond.
	b.volume.fill_blob(Vector3(SPLIT_X + 9, FY, 104), Vector3(5, 3, 4), PackedInt32Array(b.pal.groups[&"dcobble"]), 0.6, 73, true)
	for p: Vector3i in [Vector3i(SPLIT_X - 10, FY, 103), Vector3i(SPLIT_X - 9, FY, 106)]:
		b.box(p, p + Vector3i(4, 3, 3), &"cstone")


const CRACK_HALF := 9                   # voxels: the crack is this wide to each side of its middle at a man's height, 1.1 m in all
const CRACK_TALL := 38
const CRACK_LEAN := 12                  # it closes to a seam over this many of them

## The places on the way to the crypt where a body was held up, made passable in the volume as it stands: the crack in the
## hall's wall was half a metre wide at the floor (he needs 0.6), so was the gap between the pews and the stair's rail, and
## each step of that stair was a voxel higher than he climbs without a jump. Done after the volume is built or read (dungeon.gd), so the shipped copy of
## it is the same file; it changes nothing when done twice.
static func ease_ways(b: DungeonBuilder) -> void:
	for z in range(88, 101):
		var mid := SPLIT_X + roundi(1.5 * sin(z * 0.45))
		for y in range(FY, FY + CRACK_TALL):
			var half := CRACK_HALF - maxi(0, y - (FY + CRACK_TALL - CRACK_LEAN)) * CRACK_HALF / CRACK_LEAN
			if y > FY + 26:
				half += roundi(VoxelVolume.value_noise(z / 3.0, y / 4.0, 71) * 2.0) - 1       # ragged where no shoulder comes
			for x in range(mid - half, mid + half):
				b.volume.set_voxel(x, y, z, 0)
		for x in range(mid - CRACK_HALF, mid + CRACK_HALF):
			for y in range(FY - 4, FY):
				if not b.solid(x, y, z):
					b.put(x, y, z, &"ddirt", int(VoxelVolume.hash3(x, y, z) * 2.99))
	b.finish(Vector3i(SPLIT_X - 14, FY - 2, 88), Vector3i(SPLIT_X + 14, FY + CRACK_TALL + 2, 101))
	for x in range(STAIRWELL.lo.x, STAIRWELL.lo.x + 9):       # the rail begins past the first tread: between it and the pews he had 0.4 m
		for y in range(FY, FY + 15):
			b.volume.set_voxel(x, y, STAIRWELL.hi.z, 0)
	for s in range(1, 9):                                    # a riser cut in two: 3 up, 2 up
		var top := FY - 5 * s
		var x0: int = STAIRWELL.lo.x + (s - 1) * 6
		for z in range(STAIRWELL.lo.z, STAIRWELL.hi.z):
			for x in range(x0, x0 + 3):
				for y in range(top, top + 3):
					b.put(x, y, z, &"cstone", 3 if y == top + 2 else 4)


## The blocked lancet in the gallery's back wall, its infill knocked through.
func _window() -> void:
	var y0 := LEDGE_Y
	var xc := (WINDOW_X.x + WINDOW_X.y) * 0.5
	var r := (WINDOW_X.y - WINDOW_X.x) * 0.5
	for x in range(WINDOW_X.x - 3, WINDOW_X.y + 3):
		var dx := absf(x + 0.5 - xc)
		for y in range(y0, y0 + 34):
			var h := y - (y0 + 20)
			# A pointed arch: two arcs struck from the opposite springing points.
			var inside := x >= WINDOW_X.x and x < WINDOW_X.y and (h < 0 or Vector2(dx + r, h).length() < 2.0 * r - 0.5)
			var ring := not inside and (h < 0 and (x < WINDOW_X.x or x >= WINDOW_X.y) or h >= 0 and Vector2(dx + r, h).length() < 2.0 * r + 2.5)
			if inside:
				for z in range(LEDGE_Z.y, DungeonBuilder.HALL.lo.z):
					b.volume.set_voxel(x, y, z, 0)
			elif ring:
				b.put(x, y, DungeonBuilder.HALL.lo.z, &"cstone", 2 + int(VoxelVolume.hash3(x / 3, y / 4, 2) * 1.99))
	# What is left of the infill: a ragged edge of rough stones round the hole, and rubble on the deck.
	_ashlar(Vector3i(WINDOW_X.x - 2, y0 - 2, LEDGE_Z.y), Vector3i(WINDOW_X.y + 2, y0 + 34, DungeonBuilder.HALL.lo.z), &"vault")
	for y in range(y0 + 16, y0 + 26):
		for x: int in [WINDOW_X.x, WINDOW_X.y - 1]:
			if VoxelVolume.hash3(x, y, 5) < 0.45:
				b.put(x, y, 92, &"dcobble", 1)
	b.volume.fill_blob(Vector3(xc, y0, 102), Vector3(5, 2, 3), PackedInt32Array(b.pal.groups[&"dcobble"]), 0.6, 75, true)
	b.volume.fill_blob(Vector3(xc + 3, y0, 88), Vector3(4, 2, 2), PackedInt32Array(b.pal.groups[&"dcobble"]), 0.6, 77, true)


## A crack of daylight down through the rock to the altar, leaning with the sun so the beam lands on it.
func _daylight() -> void:
	var lean := Vector2(-DungeonBuilder.LIGHT_DIR.x, -DungeonBuilder.LIGHT_DIR.z) / -DungeonBuilder.LIGHT_DIR.y
	var land := Vector2(375, MID)
	var y := NAVE.hi.y - 4
	while y < b.ny:
		var p := land + lean * float(y - FY)
		var w := 1.0 + 0.3 * sin(y * 0.2)
		b.volume.fill_blob(Vector3(p.x, y, p.y), Vector3(4.0 * w, 4.0, 3.0 * w), PackedInt32Array([0]), 0.4, y + 500, false)
		y += 3
	for yy in range(NAVE.hi.y - 6, b.ny):
		var c := land + lean * float(yy - FY)
		for z in range(int(c.y) - 9, int(c.y) + 10):
			for x in range(int(c.x) - 10, int(c.x) + 11):
				if b.volume.get_voxel(x, yy, z) != raw:
					continue
				if not b.solid(x, yy + 1, z) and VoxelVolume.hash3(x, yy, z) < 0.5:
					b.put(x, yy, z, &"dmoss")
				elif not (b.solid(x + 1, yy, z) and b.solid(x - 1, yy, z) and b.solid(x, yy, z + 1) and b.solid(x, yy, z - 1) and b.solid(x, yy - 1, z)):
					b.volume.set_voxel(x, yy, z, b.pal.ppick(&"drock", x, yy, z, 4.0))


# ---------- the nave ----------

## The way down to the crypt behind the north pews: stone steps descending east, a rail on the open
## sides at nave level.
func _stairwell() -> void:
	var lo: Vector3i = STAIRWELL.lo
	var hi: Vector3i = STAIRWELL.hi
	b.carve(Vector3i(lo.x, CRYPT.hi.y, lo.z), Vector3i(hi.x, FY, hi.z))
	for s in range(1, 9):
		var top := FY - 5 * s
		var x0 := lo.x + (s - 1) * 6
		for y in range(UY, top):
			for z in range(lo.z, hi.z):
				for x in range(x0, x0 + 6):
					var tread := y == top - 1
					b.put(x, y, z, &"cstone", (3 if x == x0 else 2) if tread else 4)
	_ashlar(Vector3i(lo.x - 1, CRYPT.hi.y - 1, lo.z - 1), Vector3i(hi.x + 1, FY, hi.z + 1), &"vault")
	for x in range(lo.x, hi.x + 1):
		b.put(x, FY + 14, hi.z, &"dtimber", 3)
		if posmod(x - lo.x, 8) == 0 or x == hi.x:
			for y in range(FY, FY + 14):
				b.put(x, y, hi.z, &"dtimber", 1)
	for z in range(lo.z, hi.z):
		b.put(hi.x, FY + 14, z, &"dtimber", 3)
		if posmod(z - lo.z, 6) == 0:
			for y in range(FY, FY + 14):
				b.put(hi.x, y, z, &"dtimber", 1)


## The subsided corner: the floor has broken away into the crypt, slabs snapped and tipped at the edge.
func _collapse() -> void:
	var lo: Vector3i = COLLAPSE.lo
	var hi: Vector3i = COLLAPSE.hi
	var c := Vector2((lo.x + hi.x) * 0.5, (lo.z + hi.z) * 0.5)
	var rad := Vector2((hi.x - lo.x) * 0.5, (hi.z - lo.z) * 0.5)
	for z in range(lo.z - 4, hi.z + 4):
		for x in range(lo.x - 4, hi.x + 4):
			var d := Vector2((x - c.x) / rad.x, (z - c.y) / rad.y).length() + (VoxelVolume.value_noise(x / 3.0, z / 3.0, 41) - 0.5) * 0.5
			if d < 1.0:
				for y in range(CRYPT.hi.y, FY):
					b.volume.set_voxel(x, y, z, 0)
			elif d < 1.25 and VoxelVolume.hash3(x, 2, z) < 0.5:
				b.put(x, FY - 1, z, &"cstone", 4)       # cracked, darkened slab edges
				if VoxelVolume.hash3(x, 3, z) < 0.25:
					b.put(x, FY, z, &"cstone", 1)       # tipped up
	b.volume.fill_blob(Vector3(c.x, UY, c.y), Vector3(12, 7, 9), PackedInt32Array(b.pal.groups[&"cstone"]), 0.7, 81, true)
	b.volume.fill_blob(Vector3(c.x - 4, UY, c.y + 2), Vector3(8, 5, 6), PackedInt32Array(b.pal.groups[&"dcobble"]), 0.7, 83, true)


## The triforium: a stone walk on stepped corbels along the south wall at gallery height, broken in
## two places; corbels from its east end up to the tie-beams.
func _ledge() -> void:
	var x0: int = NAVE.lo.x
	var x1: int = NAVE.hi.x
	for x in range(x0, x1):
		var gap := false
		for g: Vector2i in LEDGE_GAPS:
			if x >= g.x and x < g.y:
				gap = true
		if gap:
			continue
		for z in range(LEDGE_Z.x, LEDGE_Z.y):
			for y in range(LEDGE_Y - 14, LEDGE_Y):
				var reach := LEDGE_Z.y - z
				var need := 1 + (y - (LEDGE_Y - 14)) * 2 / 3
				if reach > need:
					continue
				var top := y == LEDGE_Y - 1
				b.put(x, y, z, &"cstone", 3 if top else 1 + int(VoxelVolume.hash3(x / 8, y / 4, 6) * 2.99))
		# Broken ends crumble.
		for g: Vector2i in LEDGE_GAPS:
			if x == g.x - 1 or x == g.y:
				for z in range(LEDGE_Z.x, LEDGE_Z.x + 3):
					b.volume.set_voxel(x, LEDGE_Y - 1, z, 0)
	for g: Vector2i in LEDGE_GAPS:   # the fallen pieces lie on the nave floor below each break
		b.volume.fill_blob(Vector3((g.x + g.y) * 0.5, FY, 78), Vector3(6, 3, 5), PackedInt32Array(b.pal.groups[&"cstone"]), 0.7, g.x, true)
	# A low parapet on the open side, every so often.
	for x in range(x0, x1, 3):
		var gap := false
		for g: Vector2i in LEDGE_GAPS:
			if x >= g.x - 2 and x < g.y + 2:
				gap = true
		if not gap and posmod(x, 12) < 9:
			for y in range(LEDGE_Y, LEDGE_Y + 5):
				b.put(x, y, LEDGE_Z.x, &"cstone", 2)
	# Up: a block at the east end, a corbel above the second gap, then the last tie-beam.
	b.box(Vector3i(348, LEDGE_Y, LEDGE_Z.x), Vector3i(360, LEDGE_Y + 14, LEDGE_Z.y), &"cstone")
	for y in range(LEDGE_Y + 14, LEDGE_Y + 26):
		for z in range(84, 90):
			for x in range(326, 336):
				if y >= LEDGE_Y + 22 or (z - 84) >= (LEDGE_Y + 22 - y) / 2:
					b.put(x, y, z, &"cstone", 3 if y == LEDGE_Y + 25 else 2)
	k.candle(Vector3i(358, LEDGE_Y + 14, 86), 2)
	k.cobweb(Vector3i(NAVE.lo.x, LEDGE_Y + 20, LEDGE_Z.y - 1), X, -Z, 8)
	k.item(&"books", Vector3i(212, LEDGE_Y, 86), X, Z, 11)      # a monk's hymnal left at the west end
	k.candle(Vector3i(206, LEDGE_Y, 88), 2)


## Tie-beams across the nave with king posts and braces; plank roof above.
func _roof() -> void:
	for bx: int in BEAMS_X:
		b.box(Vector3i(bx, BEAM_TOP - 6, NAVE.lo.z), Vector3i(bx + 6, BEAM_TOP, NAVE.hi.z), &"dtimber")
		if bx != 342:          # the walking beam's king post fell long ago (it lies in the crypt)
			b.box(Vector3i(bx + 1, BEAM_TOP, MID - 2), Vector3i(bx + 5, NAVE.hi.y, MID + 2), &"dtimber")
			for kk in 16:
				b.box(Vector3i(bx + 1, BEAM_TOP + 2 + kk * 2, MID - 2 - kk), Vector3i(bx + 5, BEAM_TOP + 4 + kk * 2, MID - kk), &"dtimber")
				b.box(Vector3i(bx + 1, BEAM_TOP + 2 + kk * 2, MID + kk), Vector3i(bx + 5, BEAM_TOP + 4 + kk * 2, MID + 2 + kk), &"dtimber")
		# North end: a wall post on a stone corbel with a brace. South end rests on a small corbel
		# above head height, so the triforium walk below stays clear.
		b.box(Vector3i(bx, BEAM_TOP - 30, NAVE.lo.z), Vector3i(bx + 6, BEAM_TOP - 6, NAVE.lo.z + 4), &"dtimber")
		b.box(Vector3i(bx - 1, BEAM_TOP - 34, NAVE.lo.z), Vector3i(bx + 7, BEAM_TOP - 30, NAVE.lo.z + 4), &"cstone")
		for kk in 10:
			b.box(Vector3i(bx + 1, BEAM_TOP - 16 + kk, NAVE.lo.z + 4 + kk), Vector3i(bx + 5, BEAM_TOP - 15 + kk, NAVE.lo.z + 5 + kk), &"dtimber")
		b.box(Vector3i(bx - 1, BEAM_TOP - 9, NAVE.hi.z - 3), Vector3i(bx + 7, BEAM_TOP - 6, NAVE.hi.z), &"cstone")
	b.box(Vector3i(334, UY + 6, 66), Vector3i(352, UY + 10, 70), &"dtimber")
	# The beam-walker's beam is worn smooth along its top and a rope is knotted round it at the cell.
	for z in range(NAVE.lo.z, NAVE.hi.z):
		b.put(342 + int(VoxelVolume.hash3(z, 1, 3) * 6.0), BEAM_TOP - 1, z, &"dplank", 3)
	for y in range(BEAM_TOP - 30, BEAM_TOP):
		b.put(345, y, 20, &"rope", posmod(y, 2))
	for bx: int in [246, 310]:
		k.lantern(Vector3i(bx + 3, BEAM_TOP - 7, MID), 28)


func _nave() -> void:
	# Pews, two blocks either side of the centre aisle; the south block opens for the side entrance.
	for x in range(226, 300, 10):
		if x < 290:
			_pew(x, 30, 48)          # (the last bay is kept clear before the crypt stair)
		if x < 262 or x > 288:
			_pew(x, 58, 76)
	# East of them the floor has dropped: two pews have slid and toppled towards the hole.
	_fallen_pew(304, 60, 0)
	_fallen_pew(316, 58, 1)
	# The bricked-up west door, broken open at its foot, the rubble behind it spilling in.
	var wx: int = NAVE.lo.x
	for z in range(MID - 11, MID + 11):
		for y in range(FY, FY + 44):
			var dz := absf(z + 0.5 - MID)
			var h := y - (FY + 30)
			var arch := h < 0 or Vector2(dz + 11.0, h).length() < 22.0
			var ring := not arch and (h >= 0 and Vector2(dz + 11.0, h).length() < 25.0 or h < 0 and dz < 14.0)
			if arch:
				var brick := posmod(y, 4) == 0 or posmod(z + (y / 4 % 2) * 3, 6) == 0
				b.put(wx, y, z, &"dmortar" if brick else &"dcobble", 0 if brick else 2 + int(VoxelVolume.hash3(z / 6, y / 4, 1) * 2.0))
			elif ring and dz < 14.0:
				b.put(wx, y, z, &"cstone", 3)
	for z in range(MID - 5, MID + 4):
		for y in range(FY, FY + 10 - absi(z - MID + 1)):
			b.volume.set_voxel(wx, y, z, 0)
			b.volume.set_voxel(wx - 1, y, z, 0)
			b.put(wx - 2, y, z, &"dark")
	b.volume.fill_blob(Vector3(wx + 3, FY, MID - 1), Vector3(5, 3, 6), PackedInt32Array(b.pal.groups[&"ddirt"]), 0.7, 85, true)
	# The confessional in the north-west corner: two booths, a grille between, one curtain torn down.
	var cx := wx + 2
	var cz: int = NAVE.lo.z
	for x in range(cx, cx + 20):
		for z in range(cz, cz + 10):
			for y in range(FY, FY + 30):
				var shell := x == cx or x == cx + 19 or x == cx + 9 or x == cx + 10 or z == cz or y >= FY + 28
				var front := z == cz + 9
				if shell and not front:
					b.put(x, y, z, &"dtimber", 1 if y < FY + 28 else 0)
				elif front and (x <= cx + 1 or x >= cx + 18 or x == cx + 9 or x == cx + 10 or y >= FY + 24):
					b.put(x, y, z, &"dtimber", 2)
	for y in range(FY + 12, FY + 22):
		for z in range(cz + 3, cz + 7):
			b.put(cx + 9 + (y + z) % 2, y, z, &"iron", 0)
	for x in range(cx + 2, cx + 9):           # the curtain still hanging on the priest's side
		for y in range(FY + 4, FY + 24):
			b.put(x, y, cz + 9, &"damask", 1 + (x % 2))
	for x in range(cx + 12, cx + 18):         # the other lies in a heap
		for z in range(cz + 10, cz + 14):
			b.put(x, FY, z, &"damask", 2)
	b.put(cx + 14, FY + 1, cz + 11, &"damask", 1)
	b.put(cx + 15, FY + 8, cz + 3, &"canvas", 0)          # a folded note on the penitent's bench
	for x in range(cx + 11, cx + 18):
		b.put(x, FY + 7, cz + 2, &"dplank", 2)
	# The font in the south-west corner: a stone bowl, the water black and still.
	var f := Vector3i(wx + 9, FY, NAVE.hi.z - 10)
	b.box(f + Vector3i(-2, 0, -2), f + Vector3i(3, 10, 3), &"cstone")
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			var d := Vector2(dx, dz).length()
			if d < 5.5:
				for y in range(FY + 10, FY + 15):
					b.put(f.x + dx, y, f.z + dz, &"cstone", 3 if d > 4.0 else 2)
				if d < 4.0:
					b.liquid(f.x + dx, FY + 14, f.z + dz)
	# Kneelers left on the floor, a fallen candlestick in the aisle, cobwebs in the corners.
	for p: Vector3i in [Vector3i(239, FY, 49), Vector3i(282, FY, 66)]:
		for x in range(p.x, p.x + 3):
			for z in range(p.z, p.z + 5):
				b.put(x, FY, z, &"damask", 0)
	for s in 10:
		b.put(270 + s, FY, MID + (s / 4), &"brass", 1)
	k.cobweb(Vector3i(NAVE.lo.x, FY + 60, NAVE.lo.z), X, Z, 12)
	k.cobweb(Vector3i(NAVE.lo.x, FY + 40, NAVE.hi.z - 1), X, -Z, 10)


## A pew across the nave (along z), facing the altar: back on the west side, seat, end boards.
func _pew(x: int, z0: int, z1: int) -> void:
	for z in range(z0, z1):
		var end := z == z0 or z == z1 - 1
		for y in range(FY, FY + 18):
			if end and y < FY + 16:
				for xx in range(x, x + 6):
					b.put(xx, y, z, &"dtimber", 1)
			elif y >= FY + 7 and y < FY + 18:
				b.put(x, y, z, &"dplank", 2 if y < FY + 17 else 3)
		for xx in range(x + 1, x + 6):
			b.put(xx, FY + 7, z, &"dplank", b.line_shade(z, xx, 0, x))
		b.put(x + 7, FY + 2, z, &"dtimber", 2)            # the kneeling rail
		b.put(x + 7, FY + 3, z, &"dtimber", 2)


## A pew on its back, slewed round, sliding towards the collapse.
func _fallen_pew(x: int, z: int, seed: int) -> void:
	for i in 16:
		var zz := z + i
		var xx := x + i / (3 + seed)
		for kk in 10:                              # the back, flat on the floor
			b.put(xx + kk, FY, zz, &"dplank", 2)
		for kk in 6:                               # the seat, now upright
			b.put(xx + 10, FY + kk, zz, &"dplank", 1)
	for kk in 7:
		b.put(x + kk, FY + 1, z, &"dtimber", 1)


func _apse() -> void:
	# A dais of two steps across the apse; the altar on it, under the daylight.
	for z in range(APSE_C.y - APSE_R, APSE_C.y + APSE_R):
		for x in range(APSE_C.x - 8, APSE_C.x + APSE_R):
			if x >= APSE_C.x and Vector2(x + 0.5 - APSE_C.x, z + 0.5 - APSE_C.y).length() >= APSE_R:
				continue
			if b.solid(x, FY, z):
				continue
			var h := 2 if x < APSE_C.x - 4 else 4
			for y in range(FY, FY + h):
				b.put(x, y, z, &"cstone", 3 if y == FY + h - 1 else 4)
	var ax := 372
	b.box(Vector3i(ax, FY + 4, MID - 6), Vector3i(ax + 10, FY + 16, MID + 6), &"cstone")
	for z in range(MID - 7, MID + 7):                   # the altar cloth, torn and hanging to one side
		for x in range(ax - 1, ax + 11):
			b.put(x, FY + 16, z, &"linen" if (x + z) % 7 else &"damask", 0)
		if z < MID:
			for y in range(FY + 9, FY + 16):
				b.put(ax - 1, y, z, &"linen", 1)
	for z: int in [MID - 5, MID - 2, MID + 2, MID + 5]:
		k.candle(Vector3i(ax + 8, FY + 17, z), 3 + (z % 3))
	b.put(ax + 4, FY + 17, MID, &"gold", 1)       # a chalice, knocked over
	b.put(ax + 5, FY + 17, MID, &"gold", 2)
	b.put(ax + 6, FY + 17, MID + 1, &"gold", 1)
	k.candelabra(Vector3i(APSE_C.x + 2, FY + 4, APSE_C.y - 16))
	k.candelabra(Vector3i(APSE_C.x + 2, FY + 4, APSE_C.y + 16))
	# The saint in a niche at the back: a robed stone figure, the face chiselled off.
	var sx := APSE_C.x + APSE_R + 4
	for z in range(APSE_C.y - 6, APSE_C.y + 7):
		for y in range(FY + 20, FY + 64):
			for x in range(sx - 6, sx):
				b.volume.set_voxel(x, y, z, 0)
	for y in range(FY + 20, FY + 58):
		var half := 4.0 if y < FY + 46 else (2.6 if y < FY + 52 else 2.0)
		for z in range(APSE_C.y - 5, APSE_C.y + 6):
			for x in range(sx - 4, sx):
				if absf(z + 0.5 - (APSE_C.y + 0.5)) <= half and (x - (sx - 4)) >= int(absf(z - APSE_C.y) / 2.0):
					var face := y >= FY + 48 and x == sx - 4
					b.put(x, y, z, &"cstone", 4 if face else 2 + (z + y / 3) % 2)
	for y in range(FY + 38, FY + 44):            # the hands, folded in prayer
		b.put(sx - 5, y, APSE_C.y, &"cstone", 3)
		b.put(sx - 5, y, APSE_C.y + 1, &"cstone", 3)
	b.volume.fill_blob(Vector3(sx - 8, FY + 4, APSE_C.y + 3), Vector3(2, 1, 2), PackedInt32Array(b.pal.groups[&"cstone"]), 0.5, 87, true)
	# Five tall lancets round the apse, still mostly glazed. Light wells behind them catch the day, so
	# each throws its colour across the apse (a tinted light just inside the glass).
	var tints: Array[Color] = [Color("#e0404a"), Color("#4a6ae8"), Color("#f0c048"), Color("#4ab060"), Color("#9a50d8")]
	var angles: Array[float] = [-1.15, -0.58, 0.0, 0.58, 1.15]
	for w in 5:
		var a := angles[w]
		var cxz := Vector2(APSE_C) + Vector2(cos(a), sin(a)) * APSE_R
		var along := Vector2(-sin(a), cos(a))
		var y0 := FY + 70 if w == 2 else FY + 40
		var y1 := FY + 104
		for t in range(-4, 5):
			for y in range(y0, y1):
				if y >= y1 - absi(t) * 3:         # the pointed head
					continue
				var p := cxz + along * t
				var lead := absi(t) == 4 or posmod(y - y0, 8) == 0 or t == 0
				if lead:
					b.put(int(p.x), y, int(p.y), &"iron", 0)
				elif VoxelVolume.hash3(t + w * 9, y / 4, 13) < 0.12:
					b.put(int(p.x), y, int(p.y), &"dark")          # a pane long gone
				else:
					var c := w if VoxelVolume.hash3(t, y / 4, w) < 0.6 else int(VoxelVolume.hash3(t, y / 4, w + 7) * 4.99)
					b.put(int(p.x), y, int(p.y), &"stained", c)
		var lp := cxz + (Vector2(APSE_C) - cxz).normalized() * 8.0
		b.anchors.stained.append({pos = Vector3(lp.x, (y0 + y1) * 0.5, lp.y), tint = tints[w]})
	for i in 14:                                  # shards of glass glinting on the dais
		var p := Vector2(APSE_C) + Vector2(VoxelVolume.hash3(i, 1, 1) * 18.0 + 4.0, VoxelVolume.hash3(i, 2, 1) * 30.0 - 15.0)
		b.put(int(p.x), FY + 4, int(p.y), &"stained", i % 5)


## The pulpit at the north end of the dais, where the goblin priest reads to his empty pews: an oak
## lectern on a stepped stone base, its board sloping towards him with the great book open on it,
## a candle stub guttering on the corner. He stands on the dais step behind it, facing the nave.
func _pulpit() -> void:
	var o := Vector3i(345, FY, 33)                 # base corner; the reader stands on its east side
	b.box(o, o + Vector3i(8, 2, 9), &"cstone")
	b.box(o + Vector3i(1, 2, 1), o + Vector3i(7, 3, 8), &"cstone")
	b.box(o + Vector3i(3, 3, 3), o + Vector3i(5, 14, 6), &"dtimber")      # the post
	for i in 4:                                  # carved collar rings
		b.put(o.x + 2, o.y + 6 + i * 2, o.z + 3 + (i % 2) * 2, &"dtimber", 0)
	for x in range(o.x, o.x + 8):                 # the sloping board: high on the nave side
		for z in range(o.z + 1, o.z + 8):
			var y := o.y + 14 + (o.x + 7 - x) / 3
			b.put(x, y, z, &"dtimber", 1 if z == o.z + 1 or z == o.z + 7 or x == o.x else 2)
	for x in range(o.x + 1, o.x + 7):            # the book: leather boards under open pages
		for z in range(o.z + 2, o.z + 7):
			var y := o.y + 15 + (o.x + 7 - x) / 3
			var spine := z == o.z + 4
			b.put(x, y, z, &"dark" if spine else &"canvas", 0 if not spine else 0)
	b.put(o.x + 1, o.y + 16, o.z + 2, &"rag", 1)      # a ribbon marker trailing over the edge
	b.put(o.x, o.y + 15, o.z + 2, &"rag", 1)
	b.put(o.x - 1, o.y + 14, o.z + 2, &"rag", 1)
	k.candle(Vector3i(o.x + 6, o.y + 15, o.z + 7), 2)
	b.anchors.priest = {pos = Vector3(355.0, FY + 2, o.z + 4.5), yaw = -PI / 2.0}


# ---------- the crypt ----------

func _crypt() -> void:
	var lo: Vector3i = CRYPT.lo
	var hi: Vector3i = CRYPT.hi
	# Pillars either side of the centre lane, ribs springing across between them.
	for x in range(236, 336, 32):
		for z0: int in [MID - 13, MID + 9]:
			b.box(Vector3i(x, lo.y, z0), Vector3i(x + 4, hi.y, z0 + 4), &"cstone")
		for z in range(MID - 13, MID + 13):
			var dz := absf(z + 0.5 - MID)
			var rib_y := hi.y - 1 - int((13.0 - sqrt(maxf(169.0 - dz * dz, 0.0))) * 0.6)
			for y in range(rib_y, hi.y):
				b.put(x + 1, y, z, &"cstone", 3)
				b.put(x + 2, y, z, &"cstone", 3)
	# Burial niches in rows along the north wall (west of the stair) and the south wall (east of the
	# pool): most hold bones; some are still sealed by a plaque; a few have candles.
	for row in 3:
		var y0 := lo.y + 4 + row * 10
		for x in range(212, 296, 16):
			_niche(Vector3i(x, y0, lo.z), Z, row * 7 + x)
		_niche(Vector3i(312, y0, hi.z - 1), -Z, row * 5 + 3)     # (west of here the channel comes in)
	# Sarcophagi in the north aisle between pillars; one in the pool, half drowned.
	_sarcophagus(Vector3i(244, lo.y, 25), true)
	_sarcophagus(Vector3i(276, lo.y, 25), false)
	_sarcophagus(Vector3i(258, lo.y - 2, 75), false)
	# The flooded south aisle: the floor has sunk two voxels and the drain water has backed up.
	for z in range(POOL.lo.z, POOL.hi.z):
		for x in range(POOL.lo.x, POOL.hi.x):
			var edge := VoxelVolume.value_noise(x / 4.0, z / 4.0, 51) * 6.0
			if x < POOL.lo.x + edge:
				continue
			b.volume.set_voxel(x, UY - 1, z, 0)
			b.volume.set_voxel(x, UY - 2, z, 0)
			b.liquid(x, UY - 3, z)
	# The ossuary wall: the whole west end built of skulls and long bones.
	for z in range(lo.z, hi.z):
		for y in range(lo.y, hi.y):
			var u := posmod(z, 6)
			var v := posmod(y, 6)
			var bone_course := posmod(y / 6, 3) == 2
			var g := &"bone"
			var s := 1 + int(VoxelVolume.hash3(z / 6, y / 6, 8) * 1.99)
			if bone_course:
				if v == 0 or v == 5:
					g = &"dark"
				elif u == 0:
					s = 0
			else:
				if (v == 2 or v == 3) and (u == 1 or u == 4):
					g = &"dark"                   # eye sockets
				elif v == 0 or u == 0 or (v == 5 and u != 2 and u != 3):
					g = &"dark"
			b.put(lo.x, y, z, g, s)
			b.put(lo.x - 1, y, z, &"dark")
	# A squatter's camp before the ossuary: bedroll, a fire ring, a pot, sacks; someone lives here.
	k.bedroll(Vector3i(212, lo.y, 62), Z, X, 3)
	var fire := Vector3i(224, lo.y, MID)
	for a in 10:
		var t := a * TAU / 10.0
		b.put(fire.x + int(cos(t) * 4.0), lo.y, fire.z + int(sin(t) * 4.0), &"dcobble", 3)
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if absi(dx) + absi(dz) < 3:
				b.put(fire.x + dx, lo.y, fire.z + dz, &"ember", int(VoxelVolume.hash3(dx, 1, dz) * 2.99))
	b.anchors.braziers.append(Vector3(fire.x + 0.5, lo.y + 2, fire.z + 0.5))
	k.pot(Vector3i(fire.x, lo.y + 6, fire.z))
	for y in range(lo.y, lo.y + 7):
		b.put(fire.x - 4, y, fire.z, &"iron", 0)
		b.put(fire.x + 4, y, fire.z, &"iron", 0)
	for x in range(fire.x - 4, fire.x + 5):
		b.put(x, lo.y + 7, fire.z, &"iron", 1)
	k.sack(Vector3i(212, lo.y, 44), 3)
	k.sack(Vector3i(216, lo.y, 40), 3)
	k.backpack(Vector3i(214, lo.y, 78), X, -Z)
	for p: Vector3i in [Vector3i(232, lo.y, 49), Vector3i(300, lo.y, 57), Vector3i(330, lo.y, 49)]:
		k.candle(p, 2 + p.x % 3)
	k.rat(Vector3i(286, lo.y, 49), X)
	# The dead who never made it into a niche: one sat against a coffin, one by the south wall, one
	# hung from a ring on a pillar (scene: SkeletonBuilder, their skulls follow you).
	b.anchors.skeletons.append({pos = Vector3(276.5, lo.y, 33.5), yaw = 0.0, pose = &"slumped"})
	b.anchors.skeletons.append({pos = Vector3(320.5, lo.y, 82.5), yaw = PI, pose = &"slumped"})
	b.anchors.skeletons.append({pos = Vector3(332.5, lo.y, 44.5), yaw = 0.0, pose = &"hung"})
	k.rat(Vector3i(318, lo.y, 66), -Z)
	k.cobweb(Vector3i(hi.x - 1, hi.y - 1, lo.z), -X, Z, 10)
	b.fungus(300, 84, lo.y, 4)
	b.fungus(230, 72, lo.y, 3)


func _niche(o: Vector3i, n: Vector3i, seed: int) -> void:
	for x in range(o.x, o.x + 12):
		for y in range(o.y, o.y + 6):
			for d in range(1, 8):
				b.volume.set_voxel(x, y, o.z - n.z * d, 0)
		b.put(x, o.y - 1, o.z, &"cstone", 3)
		b.put(x, o.y + 6, o.z, &"cstone", 3)
	var kind := posmod(seed * 7, 5)
	var back := o.z - n.z * 6
	if kind == 0:      # sealed: an inscribed plaque
		for x in range(o.x, o.x + 12):
			for y in range(o.y, o.y + 6):
				var letter := y == o.y + 2 or y == o.y + 3
				b.put(x, y, o.z - n.z, &"cstone", 1 if letter and posmod(x * 3 + seed, 4) == 0 else 3)
		return
	for x in range(o.x + 1, o.x + 11):             # a shroud, long gone to rags, and the bones in it
		b.put(x, o.y, back + n.z * 2, &"rag", posmod(x, 3))
		b.put(x, o.y, back + n.z * 3, &"rag", posmod(x + 1, 3))
	for x in range(o.x + 3, o.x + 10):
		b.put(x, o.y + 1, back + n.z * 2, &"bone", 1)
	for dx in 3:
		for dy in 3:
			b.put(o.x + 1 + dx, o.y + dy, back + n.z * 3, &"bone", 2)
	b.put(o.x + 2, o.y + 1, back + n.z * 4, &"dark")
	if kind == 3:
		k.candle(Vector3i(o.x + 10, o.y, o.z - n.z * 2), 2)
	if kind == 4:     # broken open: the plaque in pieces on the floor below
		for x in range(o.x + 2, o.x + 9, 3):
			b.put(x, CRYPT.lo.y, o.z + n.z * 2, &"cstone", 3)


func _sarcophagus(o: Vector3i, lid_off: bool) -> void:
	for x in range(o.x, o.x + 20):
		for z in range(o.z, o.z + 10):
			for y in range(o.y, o.y + 9):
				var shell := x == o.x or x == o.x + 19 or z == o.z or z == o.z + 9 or y == o.y
				var band := y == o.y + 1 or y == o.y + 7
				if shell:
					b.put(x, y, z, &"cstone", 4 if band else 2)
	if lid_off:   # the lid slid aside and cracked; inside, the bones and a gold ring
		for x in range(o.x + 6, o.x + 26):
			for z in range(o.z + 4, o.z + 14):
				b.put(x, o.y + 9 if x < o.x + 18 else o.y + 8, z, &"cstone", 3 if x != o.x + 17 else 1)
		for x in range(o.x + 3, o.x + 16):
			b.put(x, o.y + 1, o.z + 4, &"bone", 1)
		for dx in 3:
			for dz in 3:
				b.put(o.x + 2 + dx, o.y + 1, o.z + 3 + dz, &"bone", 2)
		b.put(o.x + 12, o.y + 1, o.z + 6, &"gold", 2)
	else:
		for x in range(o.x - 1, o.x + 21):
			for z in range(o.z - 1, o.z + 11):
				b.put(x, o.y + 9, z, &"cstone", 3)
		for x in range(o.x + 4, o.x + 16):        # a carved effigy lying on the lid
			b.put(x, o.y + 10, o.z + 4, &"cstone", 2)
			b.put(x, o.y + 10, o.z + 5, &"cstone", 2)
		b.put(o.x + 3, o.y + 11, o.z + 4, &"cstone", 2)
		b.put(o.x + 3, o.y + 11, o.z + 5, &"cstone", 2)


# ---------- the ossuary channel ----------

## North from the drains' west end: a narrow vaulted channel under the hall, water down its middle,
## skulls set in alcoves along it, into the crypt's flooded aisle.
func _channel() -> void:
	for z in range(CHANNEL_N.lo.z, CHANNEL_N.hi.z):
		for x in range(298, 303):
			b.volume.set_voxel(x, UY - 1, z, 0)
			b.liquid(x, UY - 2, z)
	for x in range(CHANNEL_W.lo.x, CHANNEL_W.hi.x):
		for z in range(352, 357):
			b.volume.set_voxel(x, UY - 1, z, 0)
			b.liquid(x, UY - 2, z)
	for z in range(CHANNEL_N.lo.z + 30, CHANNEL_N.hi.z - 20, 40):
		for side: int in [CHANNEL_N.lo.x - 1, CHANNEL_N.hi.x]:
			var inward := 1 if side < CHANNEL_N.lo.x else -1
			for y in range(UY + 12, UY + 18):
				for zz in range(z, z + 6):
					b.volume.set_voxel(side, y, zz, 0)
					b.volume.set_voxel(side - inward, y, zz, 0)
					b.put(side - inward * 2, y, zz, &"dark")
			for dz in range(1, 5):          # the skull
				for dy in range(0, 4):
					b.put(side - inward, UY + 12 + dy, z + dz, &"bone", 1 if dy > 0 else 2)
			b.put(side, UY + 14, z + 2, &"dark")
			b.put(side, UY + 14, z + 3, &"dark")
	for z in range(CHANNEL_N.lo.z + 50, CHANNEL_N.hi.z, 70):
		b.fungus(CHANNEL_N.lo.x + 2 + (z % 2) * 10, z, UY, 3)


# ---------- the anchorite's cell ----------

func _cell() -> void:
	var lo: Vector3i = CELL.lo
	var hi: Vector3i = CELL.hi
	# The squint: a slit low in the south wall, angled at the altar.
	for y in range(lo.y + 10, lo.y + 13):
		for z in range(hi.z, NAVE.lo.z):
			b.volume.set_voxel(354, y, z, 0)
			b.volume.set_voxel(355, y, z, 0)
	k.skeleton(Vector3i(352, lo.y, hi.z - 8), Z, X)
	b.volume.fill_blob(Vector3(lo.x + 6, lo.y, lo.z + 6), Vector3(5, 2, 4), PackedInt32Array(b.pal.groups[&"straw"]), 0.5, 91, true)
	# A lectern with his book open, the reliquary he guarded, prayers scratched over the walls.
	b.box(Vector3i(lo.x + 16, lo.y, lo.z + 2), Vector3i(lo.x + 18, lo.y + 12, lo.z + 4), &"dtimber")
	for x in range(lo.x + 14, lo.x + 21):
		for z in range(lo.z + 1, lo.z + 6):
			b.put(x, lo.y + 12 + (z - lo.z) / 3, z, &"dtimber", 1)
	for x in range(lo.x + 15, lo.x + 20):
		for z in range(lo.z + 2, lo.z + 5):
			b.put(x, lo.y + 13 + (z - lo.z) / 3, z, &"canvas", 0 if x != lo.x + 17 else 1)
	k.chest(Vector3i(hi.x - 16, lo.y, lo.z + 1), X, Z, true)
	for x in range(hi.x - 13, hi.x - 5):       # the reliquary's gilt shining in the open chest
		b.put(x, lo.y + 7, lo.z + 4, &"gold", 1 + x % 2)
	for i in 30:
		var x := lo.x + 2 + int(VoxelVolume.hash3(i, 1, 5) * float(hi.x - lo.x - 4))
		var y := lo.y + 6 + int(VoxelVolume.hash3(i, 2, 5) * 14.0)
		for s in 3:
			b.put(x + s, y, lo.z, &"chalk")
	k.candle(Vector3i(353, lo.y, hi.z - 2), 1)
	k.cobweb(Vector3i(lo.x, hi.y - 1, lo.z), X, Z, 8)

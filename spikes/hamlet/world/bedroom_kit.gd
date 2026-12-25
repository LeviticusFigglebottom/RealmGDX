class_name BedroomKit
extends DungeonKit
## Furniture and lived-in clutter for bedrooms: beds (single, four-poster, bunk) with patchwork, plain or
## fur covers, a sleeper under the blankets, washstand, wardrobe, chest, desk and chair, a copper bath,
## a folding screen, a standing mirror, a bearskin rug, peg rails with cloaks, a wall map strung with
## red thread, a laundry line, packs, bedrolls and boots, a target with knives in it, a mouse hole,
## cobwebs, tapestries and candelabras.
##
## Every piece takes the local frame of DungeonKit.vox: o = front-left-bottom corner, a = along the
## piece's width, d = away from the viewer (its back goes against a wall), up = +y.


# ---------- beds ----------

## A bed with its head at the far end (j = length - 1). `cover`: &"patch", &"plain", &"fur";
## `lift` raises it (the top bunk). Returns the mattress-top height.
func bed(o: Vector3i, a: Vector3i, d: Vector3i, w: int, length: int, cover: StringName, seed: int, lift := 0, posts := true) -> int:
	var top := lift + 8
	if posts:
		for c: Vector2i in [Vector2i(0, 0), Vector2i(w - 2, 0), Vector2i(0, length - 2), Vector2i(w - 2, length - 2)]:
			var hgt := lift + (18 if c.y > 0 else 11)
			for k in range(lift if lift == 0 else lift - 2, hgt):
				for di in 2:
					for dj in 2:
						vox(o, a, d, c.x + di, c.y + dj, k, &"dtimber", 1 if di == 0 else 2)
	# Side rails and slats.
	for j in length:
		for k in range(lift + 3, lift + 5):
			vox(o, a, d, 0, j, k, &"dtimber", 1)
			vox(o, a, d, w - 1, j, k, &"dtimber", 2)
	for i in range(1, w - 1):
		for j in range(1, length - 1):
			vox(o, a, d, i, j, lift + 4, &"dplank", 2)
	# Headboard (panelled) and footboard.
	for i in range(1, w - 1):
		for k in range(lift + 5, lift + 16):
			var panel := k > lift + 7 and k < lift + 14 and i > 2 and i < w - 3
			vox(o, a, d, i, length - 1, k, &"dplank" if panel else &"dtimber", 2 if panel else 1)
		for k in range(lift + 5, lift + 10):
			vox(o, a, d, i, 0, k, &"dtimber", 1)
	# Straw mattress, a pillow, the cover.
	for i in range(1, w - 1):
		for j in range(1, length - 1):
			for k in range(lift + 5, top):
				vox(o, a, d, i, j, k, &"straw", 0 if k == top - 1 else 1)
	for i in range(2, w - 2):
		for j in range(length - 8, length - 2):
			var puff := 1 if (i > 3 and i < w - 4 and j > length - 7 and j < length - 3) else 0
			for k in range(top, top + 2 + puff):
				vox(o, a, d, i, j, k, &"linen", 0 if k > top else 1)
	cover_sheet(o, a, d, 0, w - 1, 1, length - 9, top, cover, seed)
	return top


## A blanket over the mattress from j0 to j1 that drapes down both sides, gently rumpled.
func cover_sheet(o: Vector3i, a: Vector3i, d: Vector3i, i0: int, i1: int, j0: int, j1: int, top: int, cover: StringName, seed: int) -> void:
	var ngroup := (b.pal.groups[&"quilt"] as Array).size()
	for j in range(j0, j1 + 1):
		for i in range(i0 - 1, i1 + 2):
			var edge := i < i0 + 1 or i > i1 - 1
			var bump := 1 if VoxelVolume.value_noise(i * 0.5 + seed, j * 0.35, 41) > 0.7 else 0
			var k_lo := top - 4 if edge else top
			var k_hi := top + (0 if edge else bump)
			for k in range(k_lo, k_hi + 1):
				match cover:
					&"patch":
						var patch := posmod(floori(i / 4.0) + floori(j / 4.0) * 2 + seed, ngroup)
						var tack := posmod(i, 4) == 2 and posmod(j, 4) == 2
						if tack:
							vox(o, a, d, i, j, k, &"linen", 1)
						else:
							vox(o, a, d, i, j, k, &"quilt", patch)
					&"fur":
						vox(o, a, d, i, j, k, &"fur", 1 if VoxelVolume.hash3(i, j, k) < 0.7 else 2)
					&"silk":
						var hem := edge or j == j0 or j == j1
						var sheen := VoxelVolume.value_noise(i * 0.3, j * 0.2 + seed, 5) > 0.6
						vox(o, a, d, i, j, k, &"gold" if hem and k == k_hi else &"damask", 1 if hem else (3 if sheen else 2))
					_:
						var stripe := posmod(j, 7) == 0
						vox(o, a, d, i, j, k, &"rug" if stripe else &"canvas", 2 if stripe else (0 if k == k_hi else 1))
	# Turned-down hem at the head end.
	for i in range(i0, i1 + 1):
		vox(o, a, d, i, j1, top + 1, &"linen", 0)


func four_poster(o: Vector3i, a: Vector3i, d: Vector3i, w: int, length: int, seed: int) -> void:
	bed(o, a, d, w, length, &"silk", seed, 0, false)   # a silk coverlet with a gold hem
	var canopy := 44
	for c: Vector2i in [Vector2i(0, 0), Vector2i(w - 2, 0), Vector2i(0, length - 2), Vector2i(w - 2, length - 2)]:
		for k in canopy:
			var turned := posmod(k, 6) < 2 and k < 30
			for di in 2:
				for dj in 2:
					vox(o, a, d, c.x + di, c.y + dj, k, &"dtimber", 0 if turned else (1 if di == 0 else 2))
		for di in 2:
			for dj in 2:
				vox(o, a, d, c.x + di, c.y + dj, canopy, &"gold", 2)
	# Canopy roof, valance and curtains (tied back at the foot, full at the head).
	for i in range(-1, w + 1):
		for j in range(-1, length + 1):
			var rim := i < 1 or i > w - 2 or j < 1 or j > length - 2
			vox(o, a, d, i, j, canopy + 1, &"dtimber" if rim else &"rug", 1 if rim else 1)
			if rim:
				for k in range(canopy - 4, canopy + 1):
					var scallop := k == canopy - 4 and posmod(i + j, 4) < 2
					if not scallop:
						vox(o, a, d, i, j, k, &"rug", 3 if k == canopy - 3 else 1)
	for side: int in [-1, w]:
		for j in range(0, length + 1):
			for k in range(6, canopy - 4):
				var gathered := j < 6
				var t := float(k - 6) / (canopy - 10)
				var tie := 10 + int(absf(t - 0.55) * 18.0)
				if gathered and j > 3:
					continue
				if not gathered and j < length - tie:
					continue
				var fold := posmod(j + k / 3, 3)
				vox(o, a, d, side, j, k, &"rug", 1 + fold % 2)
		vox(o, a, d, side, 3, 24, &"gold", 2)       # tie-backs
		vox(o, a, d, side, 2, 24, &"gold", 1)


func bunk(o: Vector3i, a: Vector3i, d: Vector3i, w: int, length: int, seed: int) -> int:
	bed(o, a, d, w, length, &"plain", seed)
	var upper := bed(o, a, d, w, length, &"patch", seed + 1, 20, false)
	for c: Vector2i in [Vector2i(0, 0), Vector2i(w - 2, 0), Vector2i(0, length - 2), Vector2i(w - 2, length - 2)]:
		for k in 38:
			for di in 2:
				for dj in 2:
					vox(o, a, d, c.x + di, c.y + dj, k, &"dtimber", 1 if di == 0 else 2)
	# Ladder up the foot end, a guard rail on the open side of the top bunk.
	for k in range(0, 30):
		vox(o, a, d, w - 4, -1, k, &"dtimber", 1)
		vox(o, a, d, w - 9, -1, k, &"dtimber", 1)
		if k % 5 == 3:
			for i in range(w - 9, w - 3):
				vox(o, a, d, i, -1, k, &"dtimber", 2)
	for j in range(4, length - 4):
		vox(o, a, d, 0, j, 31, &"dtimber", 1)
	for j in range(4, length - 4, 8):
		for k in range(28, 31):
			vox(o, a, d, 0, j, k, &"dtimber", 1)
	return upper


## Someone asleep under the blankets: a long lumpy mound, a tuft of hair on the pillow and two bare
## feet poking out of the end.
func sleeper(o: Vector3i, a: Vector3i, d: Vector3i, w: int, length: int, top: int, hair: StringName) -> void:
	var cx := w / 2.0
	for j in range(3, length - 5):
		var t := float(j - 3) / (length - 8)
		var r := 3.2 + sin(t * PI) * 1.2 + (1.0 if t > 0.55 and t < 0.75 else 0.0)
		for i in range(1, w - 1):
			var dx := (i + 0.5 - cx) / r
			if absf(dx) > 1.0:
				continue
			var hgt := int(sqrt(1.0 - dx * dx) * (3.0 + sin(t * PI) * 1.5))
			for k in range(top, top + hgt + 1):
				var patch := posmod(floori(i / 4.0) + floori(j / 4.0) * 3, 5)
				vox(o, a, d, i, j, k, &"quilt", patch if posmod(i, 4) and posmod(j, 4) else 0)
	for di in range(-2, 2):
		for k in 3:
			vox(o, a, d, int(cx) + di, length - 5, top + 1 + k, hair, 1 if k < 2 else 0)
		vox(o, a, d, int(cx) + di, length - 4, top + 2, hair, 2)
	for side: int in [-2, 1]:     # feet
		for k in 3:
			vox(o, a, d, int(cx) + side, 1, top + k, &"skin", 1)
			vox(o, a, d, int(cx) + side + 1, 1, top + k, &"skin", 2)
		vox(o, a, d, int(cx) + side, 0, top + 2, &"skin", 0)
		vox(o, a, d, int(cx) + side + 1, 0, top + 2, &"skin", 1)


# ---------- furniture ----------

## Washstand: a little table, a basin of water, a jug, a towel over the rail, soap on the shelf.
func washstand(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in 12:
		for j in 8:
			vox(o, a, d, i, j, 12, &"dplank", 1 if i == 0 or j == 0 else 2)
			vox(o, a, d, i, j, 4, &"dplank", 2)
	for c: Vector2i in [Vector2i(0, 0), Vector2i(11, 0), Vector2i(0, 7), Vector2i(11, 7)]:
		for k in 12:
			vox(o, a, d, c.x, c.y, k, &"dtimber", 1)
	for i in range(1, 8):
		for j in range(1, 7):
			var r := Vector2(i - 4.0, j - 3.5).length()
			if r < 3.4:
				vox(o, a, d, i, j, 13, &"clay", 2 if r > 2.4 else 1)
				if r < 2.4:
					vox(o, a, d, i, j, 14, &"bathwater", 1)
				else:
					vox(o, a, d, i, j, 14, &"clay", 2)
	for k in range(13, 19):   # the jug
		var r := 1 if k < 17 else 0
		for di in range(-r, r + 1):
			for dj in range(-r, r + 1):
				vox(o, a, d, 9 + di, 4 + dj, k, &"clay", 1 if di < 0 else 0)
	vox(o, a, d, 10, 4, 17, &"clay", 0)
	vox(o, a, d, 9, 3, 18, &"clay", 1)
	for j in range(1, 7):     # towel draped over the rim
		for k in range(6, 13):
			vox(o, a, d, -1, j, k, &"linen", 0 if posmod(j, 3) else 1)
	vox(o, a, d, 3, 3, 5, &"wax", 1)
	vox(o, a, d, 4, 3, 5, &"wax", 1)


## Wardrobe with two doors, a cornice; `ajar` swings one door open on clothes hanging inside.
func wardrobe(o: Vector3i, a: Vector3i, d: Vector3i, ajar: bool, seed: int) -> void:
	var w := 18
	var dep := 10
	var h := 36
	for i in w:
		for j in dep:
			for k in h:
				var shell := i < 1 or i > w - 2 or j > dep - 2 or k < 2 or k > h - 3
				var front := j == 0
				if not shell and not front:
					continue
				if front and not shell:
					if ajar and i >= w / 2:
						continue
					var frame := i == w / 2 or i == w / 2 - 1 or k < 4 or k > h - 5
					var panel_inset := not frame and posmod(k, 15) > 2 and i % (w / 2) > 1 and i % (w / 2) < w / 2 - 2
					vox(o, a, d, i, j, k, &"dplank" if panel_inset else &"dtimber", 2 if panel_inset else 1)
				else:
					vox(o, a, d, i, j, k, &"dtimber", 1 if k > h - 3 else 2)
	for i in range(-1, w + 1):
		for j in range(-1, dep):
			vox(o, a, d, i, j, h, &"dtimber", 0)
	vox(o, a, d, w / 2 - 2, -1, 18, &"brass", 1)
	if ajar:
		for j in range(-8, 0):           # the open door, swung out
			for k in range(3, h - 3):
				vox(o, a, d, w, j, k, &"dtimber", 1 if j == -8 or k < 5 or k > h - 6 else 2)
		vox(o, a, d, w + 1, -7, 18, &"brass", 1)
		for i in range(2, w - 1):        # the rail and the clothes on it
			vox(o, a, d, i, 5, h - 6, &"iron", 0)
		var colours: Array[StringName] = [&"coat", &"hat", &"linen", &"apron"]
		var i := w / 2 + 1
		var n := 0
		while i < w - 2:
			var g := colours[(n + seed) % colours.size()]
			var long := 12 + (n * 7) % 9
			for k in range(h - 6 - long, h - 6):
				for j in range(2, 8):
					vox(o, a, d, i, j, k, g, 1 + (k + j) % 2)
			i += 2
			n += 1


## A chest: planks, iron bands and corners; `open_loot` props the lid up over a heap of gold.
func chest(o: Vector3i, a: Vector3i, d: Vector3i, open_loot: bool) -> void:
	var w := 14
	var dep := 9
	for i in w:
		for j in dep:
			for k in 8:
				var wall := i == 0 or i == w - 1 or j == 0 or j == dep - 1 or k == 0
				if not wall and open_loot:
					if k < 6:
						vox(o, a, d, i, j, k, &"gold", 1 + (i + j + k) % 3)
					continue
				var band := i == 2 or i == w - 3
				vox(o, a, d, i, j, k, &"iron" if band else &"dplank", 0 if band else 1 + (k % 2))
	if open_loot:
		for i in w:
			for k in range(8, 15):
				vox(o, a, d, i, dep, k, &"iron" if i == 2 or i == w - 3 else &"dplank", 0 if i == 2 or i == w - 3 else 2)
		for i in range(3, w - 3):
			for j in range(2, dep - 2):
				if (i + j) % 3 == 0:
					vox(o, a, d, i, j, 8, &"gold", 3)
		vox(o, a, d, 5, 4, 9, &"potion", 1)
		vox(o, a, d, 5, 4, 10, &"potion", 1)
		vox(o, a, d, 9, 3, 8, &"bone", 2)
	else:
		for i in w:
			for j in dep:
				vox(o, a, d, i, j, 8, &"dplank", 2)
				vox(o, a, d, i, j, 9, &"dplank", 3 if j > 1 and j < dep - 2 else 2)
	vox(o, a, d, w / 2, -1, 6, &"brass", 1)


## Writing desk: drawers, a quill in its inkpot, letters, a wax seal, books, a candle; a chair.
func desk(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	var w := 24
	var dep := 11
	for i in w:
		for j in dep:
			vox(o, a, d, i, j, 13, &"dplank", 3 if j == 0 else 2)
	for i: int in [0, 1, w - 2, w - 1]:
		for j: int in [1, dep - 2]:
			for k in 13:
				vox(o, a, d, i, j, k, &"dtimber", 1)
	for i in range(w - 9, w - 1):      # drawer stack
		for j in range(1, dep - 1):
			for k in range(1, 13):
				vox(o, a, d, i, j, k, &"dtimber", 1 if j > 1 else (0 if k % 4 == 0 else 2))
	for k: int in [3, 7, 11]:
		vox(o, a, d, w - 5, 0, k - 1, &"brass", 1)
	var p := 14
	for i in range(3, 10):              # letters
		for j in range(2, 7):
			vox(o, a, d, i, j, p, &"canvas", 0 if (i + j) % 5 else 2)
	vox(o, a, d, 8, 4, p + 1, &"rug", 3)                      # wax seal
	for k in 2:                          # inkpot and quill
		vox(o, a, d, 13, 7, p + k, &"dark")
	for k in range(0, 7):
		vox(o, a, d, 13 + k / 3, 7, p + 2 + k, &"bone" if k < 2 else &"linen", 2 if k < 2 else 0)
	for k in 4:                          # book stack
		for i in range(16, 21):
			for j in range(6, 10):
				vox(o, a, d, i, j, p + k, &"book", (k * 2) % 5)
	candle(o + a * 2 + d * 8 + Vector3i(0, p, 0), 4)
	chair(o + a * 6 + d * -8, a, d, true)


## A chair whose back is on the far side unless `facing_viewer` turns the back toward the viewer.
func chair(o: Vector3i, a: Vector3i, d: Vector3i, facing_viewer: bool) -> void:
	var back_j := 0 if facing_viewer else 7
	for i in 8:
		for j in 8:
			vox(o, a, d, i, j, 8, &"dplank", 2)
	for c: Vector2i in [Vector2i(0, 0), Vector2i(7, 0), Vector2i(0, 7), Vector2i(7, 7)]:
		for k in 8:
			vox(o, a, d, c.x, c.y, k, &"dtimber", 1)
	for i in 8:
		for k in range(9, 20):
			if i == 0 or i == 7 or k > 16 or (k > 11 and k < 14):
				vox(o, a, d, i, back_j, k, &"dtimber", 1)


## A copper bath on clawed feet, full of soapy water; steam rises from it.
func bathtub(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	var w := 28
	var dep := 16
	var c := Vector2(w / 2.0, dep / 2.0)
	for i in w:
		for j in dep:
			var e := Vector2((i + 0.5 - c.x) / c.x, (j + 0.5 - c.y) / c.y).length()
			if e > 1.0:
				continue
			for k in range(2, 11):
				var wall := e > 0.8 or k == 2
				if wall:
					var hoop := k == 4 or k == 9
					vox(o, a, d, i, j, k, &"iron" if hoop else &"brass", 0 if hoop else (2 if k == 10 else 1))
				elif k == 8:
					var suds := VoxelVolume.value_noise(i * 0.6, j * 0.6, 7) > 0.62
					vox(o, a, d, i, j, k, &"linen" if suds else &"bathwater", 0 if suds else 1)
	for f: Vector2i in [Vector2i(5, 3), Vector2i(w - 6, 3), Vector2i(5, dep - 4), Vector2i(w - 6, dep - 4)]:
		vox(o, a, d, f.x, f.y, 0, &"gold", 1)
		vox(o, a, d, f.x, f.y, 1, &"gold", 2)
		vox(o, a, d, f.x + 1, f.y, 0, &"gold", 1)
	for k in range(5, 11):    # towel over the rim
		vox(o, a, d, w - 4, -1 if k < 11 else 0, k, &"linen", 0)
		vox(o, a, d, w - 5, -1, k, &"linen", 1)
	for j in range(0, 3):
		vox(o, a, d, w - 4, j, 11, &"linen", 0)
		vox(o, a, d, w - 5, j, 11, &"linen", 1)
	var centre := o + a * (w / 2) + d * (dep / 2) + Vector3i(0, 9, 0)
	b.anchors.steam.append(Vector3(centre) + Vector3(0.5, 0.0, 0.5))


## A three-panel folding screen, zigzagging; cloth panels with a pattern.
func screen(o: Vector3i, a: Vector3i, d: Vector3i, panel_w: int) -> void:
	for p in 3:
		var j0 := 0 if p % 2 == 0 else 3
		for i in range(p * panel_w, (p + 1) * panel_w):
			var t := float(i - p * panel_w) / panel_w
			var j := j0 + int(t * 3.0) * (1 if p % 2 == 0 else -1)
			for k in range(1, 32):
				var frame := i == p * panel_w or k == 1 or k == 31 or k == 30
				var motif := absi(k - 18) + absi(i - p * panel_w - panel_w / 2) < 3
				vox(o, a, d, i, j, k, &"dtimber" if frame else (&"gold" if motif else &"damask"), 1 if frame else (2 if motif else 1 + (k / 4) % 2))


## A standing mirror in a gilt frame.
func mirror(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in 10:
		for k in range(4, 32):
			var e := Vector2((i + 0.5 - 5.0) / 5.0, (k + 0.5 - 18.0) / 14.0).length()
			if e > 1.0:
				continue
			var rim := e > 0.8
			var glint := not rim and absi(i - k / 4) < 1
			vox(o, a, d, i, 1, k, &"gold" if rim else (&"linen" if glint else &"bathwater"), 2 if rim else (0 if glint else 2))
	for k in 6:
		vox(o, a, d, 0, 2, k, &"dtimber", 1)
		vox(o, a, d, 9, 2, k, &"dtimber", 1)
	for j in range(0, 5):
		vox(o, a, d, 0, j, 0, &"dtimber", 1)
		vox(o, a, d, 9, j, 0, &"dtimber", 1)


## A bearskin laid flat: body, four splayed legs, the head with its snout and teeth.
func bearskin(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	var w := 22
	var len := 26
	for i in range(-6, w + 6):
		for j in range(-2, len + 8):
			var body := Vector2((i + 0.5 - w / 2.0) / (w / 2.0), (j + 0.5 - len / 2.0) / (len / 2.0)).length() < 1.0
			var leg := false
			for l: Vector2 in [Vector2(-3, 4), Vector2(w + 2, 4), Vector2(-3, len - 6), Vector2(w + 2, len - 6)]:
				if Vector2(i - l.x, (j - l.y) * 1.4).length() < 3.6:
					leg = true
			var head := Vector2(i + 0.5 - w / 2.0, (j + 0.5 - (len + 3.0)) * 1.2).length() < 5.2
			if body or leg or head:
				var claw := leg and (j < 2 or j > len - 4) and posmod(i, 2) == 0 and (i < 0 or i >= w)
				var tuft := VoxelVolume.value_noise(i * 0.4, j * 0.4, 13)
				var edge_dark := not body and not head
				vox(o, a, d, i, j, 0, &"bone" if claw else &"hair", 2 if claw else (2 if edge_dark else (0 if tuft > 0.62 else 1)))
				if head:
					vox(o, a, d, i, j, 1, &"hair", 1)
	for di: int in [-2, 2]:
		vox(o, a, d, w / 2 + di, len + 3, 2, &"dark")      # eyes
	for k in 2:
		for di in range(-1, 2):
			vox(o, a, d, w / 2 + di, len + 7, 1 + k, &"hair", 2)
	vox(o, a, d, w / 2, len + 8, 2, &"dark")              # nose
	vox(o, a, d, w / 2 - 1, len + 8, 1, &"bone", 2)        # teeth
	vox(o, a, d, w / 2 + 1, len + 8, 1, &"bone", 2)
	for di: int in [-4, 4]:
		vox(o, a, d, w / 2 + di, len + 1, 2, &"hair", 1)    # ears
		vox(o, a, d, w / 2 + di, len + 1, 3, &"hair", 2)


# ---------- on the walls ----------

## A peg rail on a wall (o is the first air voxel in front of it, d points into the wall), things hung.
func peg_rail(o: Vector3i, a: Vector3i, d: Vector3i, length: int, seed: int) -> void:
	for i in length:
		vox(o, a, d, i, 0, 0, &"dtimber", 1)
		vox(o, a, d, i, 0, 1, &"dtimber", 2)
	var i := 3
	var n := seed
	while i < length - 3:
		vox(o, a, d, i, -1, 1, &"dtimber", 0)
		match n % 3:
			0:   # a cloak, hood at the top, folds down
				for k in range(-18, 1):
					for di in range(-3, 4):
						if absi(di) <= 1 + (-k) / 6:
							vox(o, a, d, i + di, -1, k, &"coat", 1 + posmod(di + (k / 3), 2))
							if absi(di) < 2 and k < -4:
								vox(o, a, d, i + di, -2, k, &"coat", 1 + posmod(di + (k / 3), 2))
			1:   # a hat
				vox(o, a, d, i, -1, 0, &"hat", 1)             # crown rests on peg
				for di in range(-3, 4):
					vox(o, a, d, i + di, -2, -1, &"hat", 2)
				for k in range(0, 4):
					for di in range(-2, 3):
						vox(o, a, d, i + di, -2, k - 1, &"hat", 1)
			2:   # a satchel on its strap
				for k in range(-10, 1):
					var sx := i + ((-k) / 3)
					vox(o, a, d, sx, -1, k, &"belt", 0)
					if k < 0 and ((-k) % 3 == 0):
						vox(o, a, d, sx - 1, -1, k, &"belt", 0)
				for k in range(-14, -8):
					for di in range(-3, 3):
						vox(o, a, d, i + di, -2, k, &"apron", 1 if k > -12 else 2)
				vox(o, a, d, i + 2, -1, -9, &"apron", 1)      # satchel hangs from strap
		i += 9
		n += 1


## A map pinned to the wall, a coast and roads in ink, red thread between brass pins.
func wall_map(o: Vector3i, a: Vector3i, d: Vector3i, w: int, h: int, seed: int) -> void:
	for i in w:
		for k in h:
			var torn := (i == 0 or i == w - 1 or k == 0 or k == h - 1) and VoxelVolume.hash3(i, k, seed) < 0.3
			if torn:
				continue
			var coast := absf(VoxelVolume.value_noise(i / 6.0, k / 6.0, seed) - 0.5) < 0.05
			var sea := VoxelVolume.value_noise(i / 6.0, k / 6.0, seed) < 0.5
			vox(o, a, d, i, -1, k, &"dark" if coast else &"canvas", 0 if sea and not coast else 1)
	var pins: Array[Vector2i] = [Vector2i(4, h - 5), Vector2i(w / 2, h / 2 + 2), Vector2i(w - 5, 4), Vector2i(w / 3, 3)]
	for p in pins.size() - 1:
		var q0: Vector2i = pins[p]
		var q1: Vector2i = pins[p + 1]
		var steps := maxi(absi(q1.x - q0.x), absi(q1.y - q0.y))
		for s in steps:
			var q := Vector2(q0).lerp(Vector2(q1), float(s) / steps)
			vox(o, a, d, int(q.x), -2, int(q.y), &"rug", 3)
	for q: Vector2i in pins:
		vox(o, a, d, q.x, -2, q.y, &"brass", 2)
	vox(o, a, d, w - 6, -2, h - 4, &"rug", 3)   # an X marks the spot
	vox(o, a, d, w - 4, -2, h - 4, &"rug", 3)
	vox(o, a, d, w - 5, -2, h - 5, &"rug", 3)
	vox(o, a, d, w - 6, -2, h - 6, &"rug", 3)
	vox(o, a, d, w - 4, -2, h - 6, &"rug", 3)


## A woven tapestry on a rod, a stag in the middle, gold fringe at the bottom.
func tapestry(o: Vector3i, a: Vector3i, d: Vector3i, w: int, h: int) -> void:
	for i in range(-1, w + 1):
		vox(o, a, d, i, -1, h, &"iron", 0)
	for i in w:
		for k in h:
			var border := i < 2 or i > w - 3 or k < 3 or k > h - 3
			var cx := absf(i + 0.5 - w / 2.0)
			var cy := k - h / 2.0
			var stag := (cx < 3 and cy > -4 and cy < 2) or (cx < 1.5 and cy >= 2 and cy < 5) or (absf(cx - 3) < 1 and cy >= 4 and cy < 8)
			var g := &"gold" if border and k > 1 else (&"bone" if stag else &"damask")
			vox(o, a, d, i, -1, k, g, 1 if border else (2 if stag else 1 + (i + k) % 2))
		if i % 2 == 0:
			vox(o, a, d, i, -1, -1, &"gold", 2)


## A round archery target hung on the wall, knives stuck in it.
func target(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in range(-7, 8):
		for k in range(-7, 8):
			var r := Vector2(i, k).length()
			if r > 7.2:
				continue
			var ring := int(r / 1.8)
			vox(o, a, d, i, -1, k, &"straw" if ring % 2 == 0 else &"rug", 0 if ring % 2 == 0 else 2)
	vox(o, a, d, 0, -1, 0, &"gold", 2)
	for kn: Vector2i in [Vector2i(1, 1), Vector2i(-3, 2), Vector2i(4, -3)]:
		for s in 4:
			vox(o, a, d, kn.x, -2 - s, kn.y, &"iron" if s < 2 else &"belt", 0)


## A mouse hole at the foot of a wall, and its mouse.
func mouse_hole(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in 4:
		for k in 4:
			if k == 3 and (i == 0 or i == 3):
				continue
			vox(o, a, d, i, 0, k, &"dark")
			vox(o, a, d, i, 1, k, &"dark")
	vox(o, a, d, 5, -2, 0, &"fur", 1)
	vox(o, a, d, 6, -2, 0, &"fur", 1)
	vox(o, a, d, 6, -2, 1, &"fur", 1)
	vox(o, a, d, 7, -2, 0, &"fur", 2)
	vox(o, a, d, 6, -3, 1, &"skin", 1)   # ear
	for s in 3:
		vox(o, a, d, 4 - s, -3 - s / 2, 0, &"nose", 1)


## Cobwebs strung across an upper corner: o is the corner air voxel, a and d run along the two walls.
func cobweb(o: Vector3i, a: Vector3i, d: Vector3i, size: int) -> void:
	for s in range(1, size):
		vox(o, a, d, s, 0, -s / 2, &"linen", 0)
		vox(o, a, d, 0, s, -s / 2, &"linen", 0)
	for ring in range(3, size, 3):
		for t in ring + 1:
			vox(o, a, d, ring - t, t, -int(ring * 0.35), &"linen", 1)
	if size >= 6:   # a web big enough to keep a spider
		b.anchors.webs.append({corner = Vector3(o) + Vector3(0.5, 0.5, 0.5), a = Vector3(a), d = Vector3(d), size = size})


# ---------- clutter ----------

## A laundry line strung between two points (same height), socks and shirts pegged on.
func laundry(p0: Vector3i, p1: Vector3i, seed: int) -> void:
	var n := maxi(absi(p1.x - p0.x), absi(p1.z - p0.z))
	var colours: Array[StringName] = [&"linen", &"coat", &"quilt", &"canvas", &"hat"]
	for s in n + 1:
		var t := float(s) / n
		var sag := int(sin(t * PI) * 4.0)
		var p := Vector3i(Vector3(p0).lerp(Vector3(p1), t)) - Vector3i(0, sag, 0)
		b.put(p.x, p.y, p.z, &"rope", 0)
		if s > 3 and s < n - 3 and posmod(s, 9) == 4:
			var g := colours[(s / 9 + seed) % colours.size()]
			var sock := posmod(s / 9 + seed, 2) == 0
			var w := 3 if sock else 7
			var hgt := 6 if sock else 9
			for k in hgt:
				for i in w:
					var q := Vector3i(Vector3(p0).lerp(Vector3(p1), float(s + i - w / 2) / n)) - Vector3i(0, sag + 1 + k, 0)
					b.put(q.x, q.y, q.z, g, 2 if i == w - 1 or k == hgt - 1 else 1)
			if sock:
				var q := Vector3i(Vector3(p0).lerp(Vector3(p1), float(s + 2) / n)) - Vector3i(0, sag + hgt, 0)
				b.put(q.x, q.y, q.z, g, 1)


func backpack(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in 9:
		for j in 6:
			for k in 11:
				var e := Vector2((i + 0.5 - 4.5) / 4.5, (j + 0.5 - 3.0) / 3.0).length()
				if e > 1.05:
					continue
				vox(o, a, d, i, j, k, &"apron", 1 if k < 9 else 2)
	for i in range(1, 8):
		vox(o, a, d, i, -1, 8, &"apron", 2)                 # flap
		vox(o, a, d, i, 0, 10, &"apron", 0)
	vox(o, a, d, 4, -1, 6, &"brass", 1)
	for k in range(11, 15):                                 # rolled blanket on top
		for i in range(0, 9):
			if absi(k - 13) + 0 < 2:
				vox(o, a, d, i, 3, k, &"quilt", 1)
	for k in range(2, 10):
		vox(o, a, d, 1, 6, k, &"belt", 0)
		vox(o, a, d, 7, 6, k, &"belt", 0)


func bedroll(o: Vector3i, a: Vector3i, d: Vector3i, seed: int) -> void:
	for i in 14:
		for j in range(-3, 4):
			for k in range(0, 6):
				if Vector2(j, k - 2.5).length() > 3.0:
					continue
				var strap := i == 3 or i == 10
				vox(o, a, d, i, j + 3, k, &"belt" if strap else &"quilt", 0 if strap else (seed % 5))
	for j in range(0, 7):     # the end of the roll shows the spiral
		vox(o, a, d, -1, j, 2 + (1 if j % 3 == 0 else 0), &"canvas", 1)


func boots(o: Vector3i, a: Vector3i, d: Vector3i, fallen: bool) -> void:
	for side: int in [0, 5]:
		for j in 7:
			for i in 3:
				vox(o, a, d, side + i, j, 0, &"boot", 2)
				if j > 3 or not fallen:
					for k in range(1, 7 if not fallen else 3):
						if j > 3 or k < 3:
							vox(o, a, d, side + i, j, k, &"boot", 1 if i == 0 else 0)
	if fallen:   # one boot lying on its side
		for j in 7:
			for k in 3:
				vox(o, a, d, 12, j, k, &"boot", 1)
		for i in range(12, 18):
			for k in 3:
				vox(o, a, d, i, 6, k, &"boot", 0)


func chamber_pot(p: Vector3i) -> void:
	for k in 4:
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				var r := Vector2(dx, dz).length()
				if r > 2.3 or (k > 0 and r < 1.2):
					continue
				b.put(p.x + dx, p.y + k, p.z + dz, &"clay", 2 if k == 3 else 1)
	b.put(p.x + 3, p.y + 2, p.z, &"clay", 1)


func candelabra(p: Vector3i) -> void:
	for k in 7:
		b.put(p.x, p.y + k, p.z, &"gold", 1 if k > 0 else 0)
	b.put(p.x - 1, p.y, p.z, &"gold", 0)
	b.put(p.x + 1, p.y, p.z, &"gold", 0)
	for s: int in [-3, 3]:
		for t in range(1, 4):
			b.put(p.x + s * t / 3, p.y + 5, p.z, &"gold", 1)
		candle(Vector3i(p.x + s, p.y + 6, p.z), 3)
	candle(Vector3i(p.x, p.y + 7, p.z), 3)


## A small oval braided rug.
func rag_rug(c: Vector3i, rx: int, rz: int) -> void:
	for dz in range(-rz, rz + 1):
		for dx in range(-rx, rx + 1):
			var e := Vector2(dx / float(rx), dz / float(rz)).length()
			if e <= 1.0:
				var ring := int(e * 5.0)
				var braid := posmod(int(atan2(dz, dx) * 6.0), 2)   # the braid's twist round each ring
				b.put(c.x + dx, c.y, c.z + dz, &"rug" if ring != 2 else &"apron", (1 + braid) if ring != 2 else 1)


## A rectangular woven carpet with geometric border (imperial, wellfolk, steppe_riders).
func woven_rug(c: Vector3i, rx: int, rz: int) -> void:
	for dz in range(-rz, rz + 1):
		for dx in range(-rx, rx + 1):
			var border := absi(dx) >= rx - 1 or absi(dz) >= rz - 1
			var inner := absi(dx) == rx - 3 or absi(dz) == rz - 3
			var motif := (absi(dx) + absi(dz)) % 4 == 0
			var g: StringName = &"damask" if border else (&"rug" if (inner or motif) else &"rug")
			var sh := 0 if border else (2 if inner else (1 if motif else 0))
			b.put(c.x + dx, c.y, c.z + dz, g, sh)

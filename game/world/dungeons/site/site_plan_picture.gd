class_name SitePlanPicture
extends RefCounted
## Top-down plan pictures of site dungeons (Image, no GPU): each level side by side, north up, 1 px = `vox_per_px`
## voxels. Legend (docs/slice/site-dungeons/PICTURES.md): rock dark; rooms by role (entrance green, boss crimson,
## key/lever gold, reward amber, secret violet, set piece teal, stair down blue, stair up pale blue, halls/rooms
## stone, upper floor tier lighter); corridors by kind (open grey, door brown, locked red with a red bar, lever gate
## orange-red, secret violet dashes, one-way orange, bridge cyan, crawl thin, flooded blue-green); traps as small
## red crosses, occupant packs as small dark-red dots, links as white rings on their rooms.

const ROLE_COL := {
	"entrance": Color8(80, 190, 90), "boss": Color8(200, 40, 50), "key": Color8(235, 200, 40), "lever": Color8(235, 160, 30),
	"reward": Color8(220, 150, 60), "secret": Color8(150, 80, 200), "set_piece": Color8(60, 170, 170),
	"stair_down": Color8(60, 110, 220), "stair_up": Color8(140, 180, 240), "hall": Color8(150, 140, 125),
	"room": Color8(120, 112, 100), "junction": Color8(105, 100, 92), "side": Color8(95, 90, 84),
}
const EDGE_COL := {
	"open": Color8(170, 165, 155), "door": Color8(150, 110, 70), "lock": Color8(220, 40, 40), "lever_gate": Color8(240, 90, 40),
	"secret": Color8(160, 90, 220), "oneway": Color8(250, 150, 30), "bridge": Color8(80, 210, 230), "crawl": Color8(140, 130, 110),
	"collapse": Color8(120, 100, 80), "flooded": Color8(60, 160, 150),
}
const ROCK := Color8(22, 20, 24)
const BG := Color8(10, 10, 12)


static func render(plan: Dictionary, vox_per_px := 2) -> Image:
	var levels: Array = plan.levels
	var gap := 8
	var w := gap
	var h := 0
	for L: Dictionary in levels:
		var s: Vector3i = L.size
		w += s.x / vox_per_px + gap
		h = maxi(h, s.z / vox_per_px)
	var img := Image.create(maxi(w, 16), h + 2 * gap, false, Image.FORMAT_RGB8)
	img.fill(BG)
	var ox := gap
	for L: Dictionary in levels:
		_level(img, plan, L, Vector2i(ox, gap), vox_per_px)
		ox += (L.size as Vector3i).x / vox_per_px + gap
	return img


static func _level(img: Image, plan: Dictionary, L: Dictionary, o: Vector2i, k: int) -> void:
	var s: Vector3i = L.size
	img.fill_rect(Rect2i(o, Vector2i(s.x / k, s.z / k)), ROCK)
	var top := 24
	for f: Variant in L.get("floors", [24]):
		top = maxi(top, int(f))
	# corridors under rooms
	for e: Dictionary in L.edges:
		var kind := String(e.kind)
		var col: Color = EDGE_COL.get(kind, EDGE_COL.open)
		if String(e.lock) != "" and kind == "door":
			col = EDGE_COL.lock
		var pts: Array = e.path
		var half := maxi(1, int(e.w) / (2 * k))
		if kind == "crawl":
			half = maxi(1, half - 1)
		for i in range(1, pts.size()):
			var a: Vector3i = pts[i - 1]
			var b: Vector3i = pts[i]
			var lo := Vector2i(mini(a.x, b.x), mini(a.z, b.z)) / k
			var hi := Vector2i(maxi(a.x, b.x), maxi(a.z, b.z)) / k
			if a.x == b.x:
				lo.x -= half
				hi.x += half
			else:
				lo.y -= half
				hi.y += half
			var r := Rect2i(o + lo, hi - lo + Vector2i.ONE)
			if kind == "secret":
				_dashed(img, r, col)
			else:
				img.fill_rect(r, col)
			if a.y != b.y:
				_stripes(img, r, col.darkened(0.45), a.x == b.x)
		if String(e.lock) != "" and pts.size() >= 2:
			var m: Vector3i = (pts[0] as Vector3i + pts[pts.size() - 1] as Vector3i) / 2
			img.fill_rect(Rect2i(o + Vector2i(m.x, m.z) / k - Vector2i(3, 3), Vector2i(7, 7)), EDGE_COL.lock)
	# rooms
	var ids: Array = (L.rooms as Dictionary).keys()
	ids.sort()
	for id: String in ids:
		var r: Dictionary = L.rooms[id]
		var col: Color = ROLE_COL.get(String(r.role), ROLE_COL.room)
		if int(r.floor_y) > 24:
			col = col.lightened(0.18 * float(int(r.floor_y) - 24) / 16.0)
		_room(img, r, o, k, col)
	# traps, packs, links
	for t: Dictionary in plan.mission.get("traps", []):
		if int(t.level) == int(L.index):
			var c := _centre(L.rooms[t.room]) / k + o + Vector2i(-6, 6)
			for d in range(-3, 4):
				_px(img, c + Vector2i(d, d), Color8(255, 60, 60))
				_px(img, c + Vector2i(d, -d), Color8(255, 60, 60))
	for p: Dictionary in plan.occupants.get("packs", []):
		if int(p.level) == int(L.index):
			var c := _centre(L.rooms[p.room]) / k + o + Vector2i(6, -6)
			var col := Color8(120, 10, 20) if String(p.role) != "boss" else Color8(255, 255, 255)
			img.fill_rect(Rect2i(c - Vector2i(2, 2), Vector2i(5, 5)), col)
	for lk: Dictionary in plan.links:
		for pair: Array in [[lk.from_level, lk.from_room], [lk.to_level, lk.to_room]]:
			if int(pair[0]) == int(L.index) and String(pair[1]) != "":
				_ring(img, _centre(L.rooms[pair[1]]) / k + o, 5, Color8(240, 240, 240) if not bool(lk.get("shortcut", false)) else Color8(250, 150, 30))


static func _centre(r: Dictionary) -> Vector2i:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	return Vector2i((lo.x + hi.x) / 2, (lo.z + hi.z) / 2)


static func _room(img: Image, r: Dictionary, o: Vector2i, k: int, col: Color) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var x0 := lo.x / k
	var z0 := lo.z / k
	var x1 := hi.x / k
	var z1 := hi.z / k
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var rx := maxf(1.0, (x1 - x0) * 0.5)
	var rz := maxf(1.0, (z1 - z0) * 0.5)
	var shape := String(r.shape)
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			var u := (x - cx) / rx
			var v := (z - cz) / rz
			var inside := true
			match shape:
				"round", "tower":
					inside = u * u + v * v <= 1.0
				"blob":
					var a := atan2(v, u)
					var wob := 0.82 + 0.18 * sin(a * 3.0 + float(hash(r.id) % 7)) * cos(a * 2.0)
					inside = u * u + v * v <= wob * wob
				"octagon":
					inside = absf(u) + absf(v) <= 1.45
				"cross":
					inside = absf(u) <= 0.45 or absf(v) <= 0.45
				"chasm":
					inside = true
			if inside:
				var c := col
				if shape == "chasm" and (u * u + v * v) < 0.45:
					c = Color8(40, 90, 120) if String(r.get("purpose", "")).find("magma") < 0 else Color8(200, 70, 20)
				_px(img, o + Vector2i(x, z), c)


static func _px(img: Image, p: Vector2i, c: Color) -> void:
	if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
		img.set_pixelv(p, c)


static func _dashed(img: Image, r: Rect2i, c: Color) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if ((x + y) / 3) % 2 == 0:
				_px(img, Vector2i(x, y), c)


static func _stripes(img: Image, r: Rect2i, c: Color, along_z: bool) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if ((y if along_z else x) % 3) == 0:
				_px(img, Vector2i(x, y), c)


static func _ring(img: Image, c: Vector2i, rad: int, col: Color) -> void:
	for a in 64:
		var t := TAU * a / 64.0
		_px(img, c + Vector2i(int(round(cos(t) * rad)), int(round(sin(t) * rad))), col)

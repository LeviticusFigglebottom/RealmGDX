extends RefCounted
## What one sees in a small house whose rooms are finely worked (RoomsSwitch.for_home): the shell read off its voxels (HouseSkin), its
## furniture piece by piece as CottageInterior set it down, and what makes it this trade's house and no other's: the stuffs its walls, beams
## and floors are of, where its lamps hang, and one thing of its own. The voxels stay the body one walks against and the outside.
##
## CottageInterior writes the pieces into the house's meta (`meta["fine"]`, plain numbers and words: it is cached as JSON); dress() is the
## fast half and runs on a worker at every start.
##
## A piece is drawn in its own frame: `i` along it, `j` in toward the wall, `h` up, from its front corner on the floor.

const FineCraft := preload("res://world/grammar/fine_craft.gd")
const FlagonLook := preload("res://world/grammar/flagon_look.gd")
const Upper := preload("res://world/grammar/flagon_upper.gd")
const Fine := preload("res://world/interiors/house_skin.gd")
const Street := preload("res://world/interiors/house_street.gd")
const U := Vector3.UP
const S := 1.0 / 16.0
const OPENS := 6.0                     # the hours of a shop that sells over its sill, and when the morning's goods have thinned
const NOON := 12.5
const SHUTS := 18.0
const OVER_THE_SILL := ["bakery"]      # theme-lint: ok (a trade id)
const PANES_MOST := 4                  # windows of a floor that give light of their own, the largest

## Stuffs every house may use beside the Flagon's.
const ROLES := {
	"crust": ["#9a5f26", "#ad7030", "#86501f", "#b98040"],  # theme-lint: ok (house stuff)
	"crumb": ["#dcc08a", "#e4cd9c"],  # theme-lint: ok (house stuff)
	"flour": ["#ddd5c2", "#d2c9b4"],  # theme-lint: ok (house stuff)
	"sacking": ["#a08a63", "#937d57", "#ab966f"],  # theme-lint: ok (house stuff)
	"brick": ["#8a4a34", "#7c4230", "#96553c", "#6f3b2b", "#a0614a"],  # theme-lint: ok (house stuff)
	"tile": ["#6a4030", "#5f392b", "#744a37", "#573326", "#664537"],  # theme-lint: ok (house stuff)
	"honey": ["#c3b091"],  # theme-lint: ok (house stuff)
	"pale": ["#7d5c3a", "#6f5133", "#8a6842"],  # theme-lint: ok (house stuff)
	"red": ["#74302a", "#7f3a30", "#692a26"],  # theme-lint: ok (house stuff)
	"tin": ["#8d8a82", "#7a776f"],  # theme-lint: ok (house stuff)
	"soot": ["#2a2320", "#352c27"],  # theme-lint: ok (house stuff)
	"milk": ["#e6e0d0"],  # theme-lint: ok (house stuff)
}
const KINDS := {"crust": 8.0, "crumb": 8.0, "flour": 7.0, "sacking": 7.0, "brick": 2.0, "tile": 2.0, "honey": 2.0, "tin": 4.0, "soot": 2.0, "milk": 8.0}
## What a trade's house is built and floored with; `ground` the ground floor's kind.
const TRADES := {
	"bakery": {"lime": "honey", "beam": "beam", "board": "ceil", "floor": "floor", "tile": "tile", "ground": "tiles", "leaf": "red"},  # theme-lint: ok (a trade id)
}
const PLAIN := {"lime": "lime", "beam": "beam", "board": "ceil", "floor": "floor", "tile": "tile", "ground": "boards", "leaf": "board"}

var k := FineCraft.new()
var h := Upper.new()                   # its joinery: beds, chests, lumps, jugs
var meta := {}
var shown: VoxelVolume
var off := Vector3.ZERO                # the volume's place in the prefab, in voxels
var lights: Array = []
var flames: Array = []
var wares: Array = []                  # what is there by the hours: {arrays, from, to, body (AABB, metres) when one stops at it}
var street: Array[AABB] = []           # where it reaches out of its walls, prefab metres
var _early: FineCraft                  # what the morning has over the evening, on the same boards
var _day: Array = []                   # [where, on which floor (0, 1)] the day comes in
var _bright := {}                      # what of the day comes to a spot
var _fires: Array[Vector3] = []        # what soots the wall over it
var _trodden: Array = []               # [from, to, the floor's level]: the way from the door to the counter
var _dusty: Array[Vector3] = []        # where flour is worked: the floor round it is white
var _upper_at := 9999.0                # where the upper floor begins, prefab voxels
var _skin: Fine
var straightened := 0                  # braces of the outside drawn as one timber
var _floor_at := 0.0                   # and the lower
var _o := Vector3.ZERO                 # the piece being drawn: its corner, along, in
var _a := Vector3.RIGHT
var _d := Vector3.BACK
var _seed := 0.0


## `vol` grown, `p_meta["fine"]` as CottageInterior left it. {shown: the volume to mesh, fine: the FineCraft, lights, flames}.
static func dress(vol: VoxelVolume, pal: VoxelPalette, fine: Dictionary, offset: Vector3) -> Dictionary:
	var me := new()
	me._go(vol, pal, fine, offset)
	return {"shown": me.shown, "fine": me.k, "lights": me.lights, "flames": me.flames, "wares": me.wares, "street": me.street, "braces": me.straightened}


func _go(vol: VoxelVolume, pal: VoxelPalette, fine: Dictionary, offset: Vector3) -> void:
	meta = fine
	off = offset
	shown = VoxelVolume.new()
	shown.create(vol.get_size())
	pal.apply_to(shown)
	shown.set_data(vol.get_data())
	k.set_roles(FlagonLook.ROLES, FlagonLook.KINDS)
	k.add_roles(Upper.ROLES, Upper.KINDS)
	k.add_roles(ROLES, KINDS)
	k.uneven = 0.04
	h.k = k
	var stuff: Dictionary = TRADES.get(String(meta.get("trade", "")), PLAIN)
	for p: Array in meta["pieces"]:
		if has_method(StringName("_draw" + String(p[0]))):
			_take_out(p)
	_open_stair()
	var skin := Fine.new(shown, pal, k, off)
	_skin = skin
	skin.stuff.merge(stuff, true)
	var rooms: Array = []
	for r: Array in meta["rooms"]:
		rooms.append([Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])), int(r[4]), int(r[5])])
		if String(r[6]) == "up":
			_upper_at = float(r[4]) + off.y - 3.0
	if String(stuff["ground"]) == "tiles":
		skin.tiled = int((meta["rooms"] as Array)[0][4])
	skin.read(rooms)
	_floor_at = float((meta["rooms"] as Array)[0][4]) + off.y
	for w: Array in skin.panes():
		var into: Array = k.panes_up if (w[0] as Vector3).y > _upper_at else k.panes
		if into.size() < PANES_MOST:
			into.append(w)
	if meta.has("door"):
		var dr: Array = meta["door"]
		k.panes.append([Vector3(float(dr[0]) + 0.5, float(dr[1]) + float(dr[4]) * 0.5, float(dr[2])) + off, Vector3.FORWARD, float(dr[3]) * 0.5, float(dr[4]) * 0.5])
	for w2: Array in k.panes:
		_day.append([w2[0], 0])
	for w3: Array in k.panes_up:
		_day.append([w3[0], 1])
	for p2: Array in meta["pieces"]:
		_place(p2)
		match String(p2[0]):
			"_hearth", "_oven":
				_fires.append(_at(float(p2[7]) * 0.5, 0.0, 18.0))
			"_oven_breast":
				_fires.append(_at(float(p2[7]) * 0.5, 0.0, 16.0))
			"_trough":
				_dusty.append(_at(float(p2[7]) * 0.5, -3.0, 0.0))
			"_loaves_counter":
				if meta.has("door"):
					var dr2: Array = meta["door"]
					_trodden.append([Vector3(float(dr2[0]) + 0.5, 0.0, float(dr2[2])) + off, _at(float(p2[7]) * 0.5, -4.0, 0.0)])
	k.tint = _worn
	_early = _craft_beside()
	_early.tint = _worn
	skin.draw()
	k.casts(true)
	for p3: Array in meta["pieces"]:
		var how := StringName("_draw" + String(p3[0]))
		if has_method(how):
			_place(p3)
			call(how, float(p3[7]), float(p3[8]), float(p3[9]))
	_rails()
	k.casts(false)
	if _upper_at < 9000.0:                                  # the lamps below do not shine through the boards
		for q: Array in meta["rooms"]:
			if String(q[6]) == "up":
				var a := Vector3(float(q[0]), float(q[4]) - 1.5, float(q[1])) + off
				k.shade(a, a + Vector3(float(q[2]), 0, 0), a + Vector3(float(q[2]), 0, float(q[3])), a + Vector3(0, 0, float(q[3])))
	_out_of_doors(skin)


## Another bench with the same stuffs, for what is not always there.
func _craft_beside() -> FineCraft:
	var c := FineCraft.new()
	c.shades = k.shades
	c.kinds = k.kinds
	c.uneven = k.uneven
	return c


func _at_bench(c: FineCraft) -> void:
	k = c
	h.k = c


## The street's side: in the open sky, without the room's soot and dust.
func _out_of_doors(skin: Fine) -> void:
	if not _early.fm.v.is_empty():
		wares.append({"arrays": _early.fm.result()["arrays"], "from": OPENS, "to": NOON})
	if not meta.has("door"):
		return
	var dr: Array = meta["door"]
	var sill := Vector3(float(dr[0]) + 0.5, float(dr[1]), float(dr[2]) + 1.0) + off
	var own := k
	var inside := k.open_sky
	k.tint = Callable()
	k.open_sky = 1.0
	var me := Street.new(self)
	var roof := 0
	for r: Array in meta["rooms"]:
		roof = maxi(roof, int(r[4]) + 20)
	me.braces(shown, skin, off, roof)
	straightened = me.straightened
	var from := k.fm.v.size()
	me.sign_of(String(meta.get("trade", "")), sill, float(dr[3]) * 0.5)
	if k.fm.v.size() > from:
		var box := AABB(k.fm.v[from], Vector3.ZERO)
		for i in range(from, k.fm.v.size()):
			box = box.expand(k.fm.v[i])
		street.append(box)
	k.open_sky = inside
	k.tint = _worn
	if String(meta.get("trade", "")) in OVER_THE_SILL:
		var at: Array = []
		for w: Array in k.panes:                                # the window in the front nearest to the door, and not over its step
			var gap := absf((w[0] as Vector3).x - sill.x) - float(w[2]) - float(dr[3]) * 0.5
			if (w[1] as Vector3).z < -0.5 and (w[0] as Vector3).distance_to(sill) > 1.0 and gap > 0.5 and (at.is_empty() or absf((at[0] as Vector3).x - sill.x) > absf((w[0] as Vector3).x - sill.x)):
				at = w
		if not at.is_empty():
			_at_bench(_craft_beside())
			k.open_sky = 1.0
			me.k = k
			var b := me.counter(at, sill.z)
			wares.append({"arrays": k.fm.result()["arrays"], "from": OPENS, "to": SHUTS, "body": AABB(b.position * S, b.size * S)})
			_at_bench(own)


## The piece's own voxels out of what is drawn; the volume that is walked in keeps them.
func _take_out(p: Array) -> void:
	var o := Vector3i(int(p[1]), int(p[2]), int(p[3]))
	var a := Vector3i(int(p[4]), 0, int(p[5]))
	var d := Vector3i(-a.z, 0, a.x) * int(p[6])
	var e := o + a * (int(p[7]) - 1) + d * (int(p[8]) - 1) + Vector3i(0, int(p[9]), 0)
	var from := 1 if String(p[0]) == "_hearth" else 0
	if from == 1:                                             # only what burns and hangs in it, not the stone round it
		o += a * 2 + d
		e = Vector3i(o.x, 0, o.z) + a * (int(p[7]) - 5) + d * (int(p[8]) - 3) + Vector3i(0, int(p[2]) + int(p[9]), 0)
	shown.fill_box(Vector3i(mini(o.x, e.x), o.y, mini(o.z, e.z)), Vector3i(maxi(o.x, e.x), e.y, maxi(o.z, e.z)), 0)


func _place(p: Array) -> void:
	_a = Vector3(float(p[4]), 0.0, float(p[5]))
	_d = Vector3(-_a.z, 0.0, _a.x) * float(p[6])
	_o = Vector3(float(p[1]) + 0.5, float(p[2]), float(p[3]) + 0.5) + off - _a * 0.5 - _d * 0.5
	_seed = VoxelVolume.hash3(int(p[1]), int(p[2]), int(p[3])) * 9.0


func _at(i: float, j: float, y: float) -> Vector3:
	return _o + _a * i + _d * j + U * y


## Half sizes along the piece, up, and into it, as the axes of the prefab.
func _r(i: float, y: float, j: float) -> Vector3:
	return Vector3(absf(_a.x) * i + absf(_d.x) * j, y, absf(_a.z) * i + absf(_d.z) * j)


func _light(p: Vector3, energy: float, reach: float, col: Color, shade := 0.6, by_day := false) -> void:
	lights.append({"pos": p * S, "color": col, "energy": energy, "range": reach, "casts": true, "shade": shade, "night": not by_day})


## The day by the windows of the floor it stands on, dust in the corners, soot over the fire.
func _worn(p: Vector3, c: Color) -> Color:
	var on := 1 if p.y > _upper_at else 0
	var spot := Vector3i(roundi(p.x * 2.0), on, roundi(p.z * 2.0))      # to half a voxel: many corners share one
	var sum: float = _bright.get(spot, -1.0)
	if sum < 0.0:
		sum = 0.0
		for q: Array in _day:
			if int(q[1]) == on:
				var w: Vector3 = q[0]
				sum += exp(-Vector2(p.x - w.x, p.z - w.z).length() / 20.0)
		_bright[spot] = sum
	var g := 1.0
	for f: Vector3 in _fires:
		var by := Vector2(p.x - f.x, p.z - f.z).length()
		if p.y > f.y and p.y < _upper_at:
			g *= lerpf(0.62, 1.0, smoothstep(4.0, 17.0, by + (p.y - f.y) * 0.15))
	if on == 0 and _skin.on_floor:                            # the floor alone: the foot of a door or a post is not walked on
		for w4: Array in _trodden:                             # swept pale and dull where everybody goes
			var q := Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0.0, p.z), w4[0] * Vector3(1, 0, 1), w4[1] * Vector3(1, 0, 1))
			var near := 1.0 - smoothstep(3.0, 11.0, Vector2(p.x - q.x, p.z - q.z).length())
			c = c.lerp(Color(0.46, 0.38, 0.31, c.a), 0.42 * near)  # theme-lint: ok (house stuff)
		for d: Vector3 in _dusty:
			var by2 := Vector2(p.x - d.x, p.z - d.z).length() + 5.0 * VoxelVolume.hash3(roundi(p.x), 3, roundi(p.z))
			c = c.lerp(Color(0.60, 0.55, 0.47, c.a), 0.50 * (1.0 - smoothstep(3.0, 16.0, by2)))  # theme-lint: ok (house stuff)
	return Color(c.r * g, c.g * g, c.b * g, 0.03 + 0.24 * minf(sum, 1.0))


# ------------------------------------------------------------------ in every house

## The fire in its nook: logs on irons, coals, a pot on the crane.
func _draw_hearth(w: float, deep: float, _high: float) -> void:
	var m := w * 0.5
	for e: float in [-1.0, 1.0]:
		var x := m + e * (w * 0.5 - 4.6)
		k.rod("wrought", [_at(x, 1.4, 0.0), _at(x, 1.4, 5.0)], 0.4)  # theme-lint: ok (a stuff to draw in)
		k.rod("wrought", [_at(x, 1.4, 1.6), _at(x, deep - 1.6, 1.6)], 0.35)  # theme-lint: ok (a stuff to draw in)
	for l: Array in [[2.4, 1.35, 2.7, 0.2], [4.0, 1.1, 2.6, -0.3], [3.2, 1.0, 4.7, 0.7]]:
		var from := _at(3.0, float(l[0]), float(l[2]))
		var to := _at(w - 3.0, float(l[0]) + float(l[3]), float(l[2]) + k.between(-0.3, 0.3))
		_log(from, to, float(l[1]), 0.5)
	for c in 18:
		var r := k.between(0.4, 0.85)
		k.turned("coal" if c < 13 else "dark", _at(k.between(3.0, w - 3.0), k.between(1.4, deep - 1.6), 0.1), U, [Vector2(r, 0.0), Vector2(r * 0.8, r * 0.9), Vector2(0.0, r * 1.2)], 5, 0.2, -1.0, 1.0, c < 13)
	k.rod("wrought", [_at(2.1, 3.0, 15.0), _at(m, 3.0, 15.0), _at(m, 3.0, 11.0)], 0.3)  # theme-lint: ok (a stuff to draw in)
	k.turned("wrought", _at(m, 3.0, 5.9), U, [Vector2(0.0, 0.0), Vector2(1.6, 0.3), Vector2(2.3, 1.6), Vector2(2.2, 3.0), Vector2(1.9, 3.5), Vector2(2.2, 3.8), Vector2(1.7, 3.8), Vector2(1.6, 3.2), Vector2(0.0, 3.2)], 12)  # theme-lint: ok (a stuff to draw in)
	k.hoop("wrought", _at(m, 3.0, 9.3), _d, 2.0, 0.16, 10)  # theme-lint: ok (a stuff to draw in)
	flames.append({"pos": _at(m, 2.8, 2.6) * S, "size": 0.42, "fine": true})
	_light(_at(m, -3.0, 9.0), 3.4, 5.4, Color(1.0, 0.60, 0.32), 0.6, true)  # theme-lint: ok (a flame's own light)


func _log(a: Vector3, b: Vector3, r: float, gain: float) -> void:
	var long := a.distance_to(b)
	k.turned("bark", a, b - a, [Vector2(r * 0.96, 0.0), Vector2(r, long * 0.4), Vector2(r * 0.92, long)], 8, 0.16, -1.0, gain)
	for e: Array in [[a, a - b], [b, b - a]]:
		k.turned("cut", e[0], e[1], [Vector2(r * 0.95, 0.0), Vector2(r * 0.7, 0.05), Vector2(0.0, 0.1)], 8, 0.09, -1.0, gain)


## The front door's leaf, standing open against the wall: four planks, ledges, straps, a ring.
func _draw_leaf(w: float, _deep: float, high: float) -> void:
	var role := String(TRADES.get(String(meta.get("trade", "")), PLAIN)["leaf"])
	var each := w / 4.0
	for i in 4:
		var x := each * (float(i) + 0.5)
		k.bar(role, _at(x, 0.5, 0.3), _at(x, 0.5, high - 0.3), _d, each * 0.5 - 0.05, 0.42, {"segs": 3, "strips": 4, "t": k.rnd()})
	for y: float in [6.0, high - 7.0]:
		k.bar("wrought", _at(0.2, 0.5, y), _at(w - 1.6, 0.5, y), _d, 0.75, 0.56, {"strips": 1})  # theme-lint: ok (a stuff to draw in)
	for s: float in [-1.0, 1.0]:
		k.hoop("wrought", _at(w - 2.0, 0.5 + s * 0.75, high * 0.45), _d, 0.9, 0.14, 10)  # theme-lint: ok (a stuff to draw in)


## An iron lantern that stands: at the counter's end, out of everybody's way.
func _stand_lamp(c: Vector3) -> void:
	k.turned("wrought", c, U, [Vector2(0.0, 0.0), Vector2(1.5, 0.0), Vector2(1.5, 0.4), Vector2(0.0, 0.4)], 6)  # theme-lint: ok (a stuff to draw in)
	k.turned("wrought", c + U * 4.2, U, [Vector2(1.6, 0.0), Vector2(1.6, 0.25), Vector2(0.7, 1.3), Vector2(0.0, 1.5)], 6)  # theme-lint: ok (a stuff to draw in)
	k.hoop("wrought", c + U * 6.4, _d, 0.9, 0.13, 9)  # theme-lint: ok (a stuff to draw in)
	for i in 6:
		var d := Vector3(cos(TAU * float(i) / 6.0), 0, sin(TAU * float(i) / 6.0)) * 1.25
		k.rod("wrought", [c + d + U * 0.3, c + d + U * 4.3], 0.11, 4)  # theme-lint: ok (a stuff to draw in)
	k.turned("wax", c + U * 0.4, U, [Vector2(0.55, 0.0), Vector2(0.5, 1.6), Vector2(0.0, 1.6)], 7)
	k.burn(c + U * 2.1, 1.2)
	_light(c + U * 5.0 - _d * 3.4, 2.2, 4.4, Color(1.0, 0.76, 0.48), 0.5)  # theme-lint: ok (a flame's own light)


func _draw_lantern(w: float, deep: float, high: float) -> void:
	h._hang_lamp(_at(w * 0.5, deep * 0.5, 2.6), _at(0, 0, high + 1.0).y)
	_light(_at(w * 0.5, deep * 0.5, -1.0), 2.3, 4.2, Color(1.0, 0.76, 0.48), 0.5)  # theme-lint: ok (a flame's own light)


## A rug of rags wound round and sewn: rings of what was worn out.
func _draw_rug(w: float, deep: float, _high: float) -> void:
	var c := _at(w * 0.5, deep * 0.5, 0.5)
	var worn: Array[String] = ["madder", "linen", "woad", "russet", "moss", "weld", "linen", "madder"]
	var n := 8
	for r in n:
		var r0 := float(r) / float(n)
		var r1 := float(r + 1) / float(n)
		for s in 26:
			var a0 := TAU * float(s) / 26.0
			var a1 := TAU * float(s + 1) / 26.0
			var pt := func(f: float, a: float) -> Vector3: return c + _a * cos(a) * f * w * 0.5 + _d * sin(a) * f * deep * 0.5
			k.plain(worn[r], pt.call(r0, a0), pt.call(r1, a0), pt.call(r1, a1), pt.call(r0, a1), U, k.rnd(), k.between(0.86, 1.08))


func _draw_pegs(w: float, deep: float, _high: float) -> void:
	h._pegs(_at(0.4, deep - 0.4, 25.0), _at(w - 0.4, deep - 0.4, 25.0), -_d, 4)
	k.hung("linen", _at(w * 0.14, deep - 1.6, 25.0), -_d, 15.0, 2.5, 0.3, _seed)
	k.hung("russet", _at(w * 0.62, deep - 1.6, 25.0), -_d, 19.0, 3.0, 0.2, _seed + 3.0)
	h._lump("linen", _at(w * 0.88, deep - 2.4, 25.4), _r(1.7, 1.5, 1.3), 0.8)       # his cap


func _draw_barrel(w: float, deep: float, high: float) -> void:
	k.cask(_at(w * 0.5, deep * 0.5, 0.0), U, high, minf(w, deep) * 0.44)
	k.turned("table", _at(w * 0.5, deep * 0.5, high - 0.5), U, [Vector2(3.7, 0.0), Vector2(3.8, 0.5), Vector2(0.0, 0.6)], 14, 0.1)
	k.turned("jar", _at(w * 0.5 + 1.2, deep * 0.5, high + 0.1), U, [Vector2(0.9, 0.0), Vector2(1.5, 1.1), Vector2(1.3, 2.4), Vector2(1.5, 2.8), Vector2(1.1, 2.8), Vector2(0.0, 1.8)], 10)
	k.rod("table", [_at(w * 0.5 - 2.6, deep * 0.5 + 1.0, high + 0.4), _at(w * 0.5 + 0.4, deep * 0.5 - 1.6, high + 0.45)], 0.22, 5)
	h._lump("table", _at(w * 0.5 - 2.7, deep * 0.5 + 1.1, high + 0.6), _r(0.9, 0.5, 0.8), 0.9)


func _draw_chest(w: float, deep: float, high: float) -> void:
	h._chest(_at(w * 0.5, deep * 0.5, 0.0), _a, -_d, w * 0.5 - 0.7, deep * 0.5 - 0.7, high - 0.8, "board")
	k.hung("weld", _at(w * 0.78, 0.35, high - 0.4), -_d, 4.0, 1.7, 0.4, _seed)


func _draw_bed(w: float, deep: float, _high: float) -> void:
	h._bed(_at(0.6, deep - 0.4, 0.0), -_d, _a, deep - 1.4, w - 1.2, 7.6, "table", "woad", "linen", 6.0, false)
	h._boots(_at(w + 1.5, deep * 0.45, 0.1), -_d, "leather")


## Two sacks: one tied, one rolled down with the scoop in it.
func _draw_sacks(w: float, deep: float, high: float) -> void:
	var one := 0 if _seed < 4.5 else 1
	for s in 2:
		var x := w * (0.26 if s == 0 else 0.74)
		var tall := high * (0.62 if s == one else 0.86)
		var c := _at(x, deep * 0.52, tall * 0.5)
		h._lump("sacking", c, _r(w * 0.255, tall * 0.53, deep * 0.44), 0.62, 0.0, 1.0, 8, 14)
		if s == one:
			var rim: Array[Vector2] = [Vector2(2.6, 0.0), Vector2(2.95, 0.7), Vector2(2.4, 1.2), Vector2(2.1, 0.5)]
			k.turned("sacking", _at(x, deep * 0.52, tall - 0.4), U, rim, 14, 0.1, 0.6)
			h._lump("flour", _at(x, deep * 0.52, tall + 0.1), _r(2.2, 0.9, 2.2), 0.9)
			k.rod("table", [_at(x + 0.4, deep * 0.4, tall + 0.7), _at(x + 1.6, deep * 0.1, tall + 2.8)], 0.26, 6)
		else:
			k.turned("sacking", _at(x, deep * 0.52, tall - 0.6), U, [Vector2(1.5, 0.0), Vector2(0.7, 1.2), Vector2(1.5, 2.7), Vector2(0.9, 2.4), Vector2(0.0, 1.8)], 11, 0.16)
			k.hoop("cord", _at(x, deep * 0.52, tall + 0.6), U, 0.8, 0.2, 9)
	for f in 7:                                               # what was spilled
		h._lump("flour", _at(k.between(0.5, w - 0.5), k.between(-1.4, 0.5), 0.42), _r(k.between(0.5, 1.3), 0.08, k.between(0.4, 1.0)), 1.0, 0.0, 0.95, 3, 7)


# ------------------------------------------------------------------ the bakery

## A long loaf lying along the piece, cut over the back.
func _loaf(c: Vector3, half: float, along: Vector3, gain := 1.0) -> void:
	var over := Vector3(-along.z, 0.0, along.x)
	var r := Vector3(absf(along.x) * half + absf(over.x) * 1.45, 1.35, absf(along.z) * half + absf(over.z) * 1.45)
	h._lump("crust", c + U * 1.1, r, 0.8, 0.0, gain, 6, 14)
	for s in 3:
		var x := (float(s) - 1.0) * half * 0.5
		_cut(c + U * 1.1, along * x - along * 0.35 - over * 0.8, along * x + along * 0.35 + over * 0.8, along, r, gain)


## A cut in a crust: a dark line that lies on the loaf's own round, from `a` to `b` (flat, from its middle).
func _cut(mid: Vector3, a: Vector3, b: Vector3, along: Vector3, r: Vector3, gain: float) -> void:
	var v := (b - a).normalized()
	var w := Vector3(-v.z, 0.0, v.x) * 0.13
	var on := func(q: Vector3) -> Vector3:
		var e := clampf(1.0 - pow(absf(q.x) / r.x, 2.4) - pow(absf(q.z) / r.z, 2.4), 0.0, 1.0)
		return mid + q + U * (r.y * pow(e, 0.42) + 0.03)
	for s in 4:
		var p := a.lerp(b, float(s) / 4.0)
		var q2 := a.lerp(b, float(s + 1) / 4.0)
		var f := 1.0 if s == 1 or s == 2 else 0.6
		k.plain("crust", on.call(p - w * f), on.call(q2 - w * f), on.call(q2 + w * f), on.call(p + w * f), U, 0.0, gain * 0.42)


func _round(c: Vector3, r: float, gain := 1.0) -> void:
	h._lump("crust", c + U * r * 0.5, Vector3(r, r * 0.62, r), 1.0, 0.0, gain, 6, 14)
	for t in 2:
		var d := Vector3(1, 0, 0).rotated(U, _seed + float(t) * PI * 0.5)
		_cut(c + U * r * 0.5, -d * r * 0.6, d * r * 0.6, d, Vector3(r, r * 0.62, r), gain)


## The counter: boarded front under a thick top, a cloth, the morning's bread by kinds, a basket of rolls, the scales, and the slate with
## what is ordered hung on its front.
func _draw_loaves_counter(w: float, _deep: float, _high: float) -> void:
	k.bar("bar", _at(0.8, 1.0, 1.0), _at(w - 0.8, 1.0, 1.0), -_d, 1.0, 0.5, {"segs": 2})
	k.plain("dark", _at(1.0, 1.35, 0.0), _at(w - 1.0, 1.35, 0.0), _at(w - 1.0, 1.35, 11.0), _at(1.0, 1.35, 11.0), -_d)
	var n := roundi(w / 3.6)
	for i in n:
		var x0 := lerpf(1.0, w - 1.0, float(i) / float(n))
		var x1 := lerpf(1.0, w - 1.0, float(i + 1) / float(n))
		k.block("board", _at(0, 1.2, 0), _a, U, -_d, x0 + 0.06, 1.9, x1 - 0.06, 10.9, 0.3, 0.2, k.rnd())
	for x2: float in [0.9, w * 0.5, w - 0.9]:
		k.bar("bar", _at(x2, 0.9, 0.0), _at(x2, 0.9, 11.0), -_d, 0.85, 0.55, {"segs": 2, "no_ends": true})
	for e: float in [1.0, w - 1.0]:                            # its ends
		var way := -_a if e < 2.0 else _a
		for b in 2:
			k.block("board", _at(e, 0, 0), _d, U, way, 1.2 + 2.6 * float(b), 0.2, 3.7 + 2.6 * float(b), 10.9, 0.3, 0.2, k.rnd())
	for t in 3:
		k.bar("table", _at(-0.2, 1.1 + 2.4 * float(t), 11.5), _at(w + 0.2, 1.1 + 2.4 * float(t), 11.5), U, 1.17, 0.62, {"segs": 4, "strips": 5, "edge": 0.2})
	# the cloth, over the front by a hand
	var x3 := w - 8.6
	h._spread("linen", _at(1.0, 0.0, 12.8), _a, _d, x3 - 1.0, 6.2, 2.4, _seed, 1.0, "madder")
	_loaf(_at(3.6, 1.7, 13.1), 2.2, _a)
	_loaf(_at(3.9, 4.6, 13.1), 2.3, _a, 0.92)
	_loaf(_at(4.0, 3.2, 15.0), 2.1, _a, 1.06)
	_round(_at(8.6, 2.0, 13.1), 1.9)
	_round(_at(9.0, 4.9, 13.1), 1.7, 0.86)
	if x3 > 13.0:
		_round(_at(12.4, 3.0, 13.1), 2.1, 1.08)
	# the basket of rolls
	var b2 := _at(w - 5.4, 3.4, 12.1)
	k.turned("straw", b2, U, [Vector2(2.3, 0.0), Vector2(2.9, 1.4), Vector2(3.1, 2.6), Vector2(2.75, 2.6), Vector2(2.5, 1.5), Vector2(0.0, 1.2)], 16, 0.22)
	k.hoop("straw", b2 + U * 2.65, U, 2.95, 0.3, 16, 0.8)
	for r in 9:
		var an := TAU * float(r) / 7.0
		var out := 1.65 if r < 7 else 0.45
		h._lump("crust", b2 + Vector3(cos(an) * out, 2.5 if r < 7 else 3.5, sin(an) * out), Vector3(0.95, 0.75, 0.95), 1.0, 0.0, k.between(0.95, 1.2), 4, 8)
	_stand_lamp(_at(1.5, 5.4, 12.2))
	# a knife
	k.bar("tin", _at(w - 1.9, 1.0, 12.35), _at(w - 1.7, 3.8, 12.35), U, 0.4, 0.08, {"strips": 1})
	k.bar("bar", _at(w - 1.7, 3.8, 12.4), _at(w - 1.6, 5.4, 12.4), U, 0.35, 0.28, {"strips": 1})
	# the slate of orders
	var s := _at(w * 0.27, 0.2, 5.0)
	k.block("bar", s, _a, U, -_d, -2.9, -0.4, 2.9, 5.0, 0.25, 0.1, 0.4)
	k.block("slate", s - _d * 0.26, _a, U, -_d, -2.5, 0.0, 2.5, 4.6, 0.08, 0.05, 0.4)
	for l in 5:
		var y := 4.0 - float(l) * 0.8
		var far := k.between(-0.2, 1.5)
		var q := s - _d * 0.36
		k.plain("chalk", q - _a * 2.1 + U * y, q + _a * far + U * (y + 0.05), q + _a * far + U * (y + 0.25), q - _a * 2.1 + U * (y + 0.2), -_d, 0.3)
		k.plain("chalk", q + _a * 1.8 + U * y, q + _a * 2.05 + U * y, q + _a * 2.05 + U * (y + 0.45), q + _a * 1.8 + U * (y + 0.45), -_d, 0.3)


## The bread oven: a beehive of brick against the wall, its mouth arched, coals raked to one side, two loaves on the sole, the iron door
## leant below, the peel standing by.
func _draw_oven(w: float, deep: float, high: float) -> void:
	var m := w * 0.5
	var half := func(y: float) -> float:
		return m - 0.4 if y < 16.0 else (m - 0.4) * sqrt(maxf(1.0 - pow((y - 16.0) / (high - 14.0), 2.0), 0.0))
	var mouth := func(y: float) -> float:                     # half the arch's width at y, 0 where it is shut
		if y < 7.6 or y > 15.4:
			return 0.0
		return 5.2 if y < 11.4 else 5.2 * sqrt(maxf(1.0 - pow((y - 11.4) / 4.0, 2.0), 0.0))
	var wood := func(y: float) -> float: return 4.2 if y < 5.0 else 0.0
	var rows := roundi(high / 1.7)
	var tall := high / float(rows)
	for r in rows:
		var y0 := tall * float(r)
		var mid := y0 + tall * 0.5
		var hw: float = half.call(mid)
		var open := maxf(float(mouth.call(mid)), float(wood.call(mid)))
		var up_hw: float = half.call(mid + tall) if r < rows - 1 else 0.0
		for side: float in [-1.0, 1.0]:
			var from := open
			while from < hw - 0.05:
				var long := k.between(3.0, 4.0) if from > open or posmod(r, 2) == 0 else 1.8
				if hw - from - long < 1.2:
					long = hw - from
				var a0 := m + side * from
				var a1 := m + side * (from + long)
				k.block("brick", _at(0, 0.3, 0), _a, U, -_d, minf(a0, a1) + 0.1, y0 + 0.1, maxf(a0, a1) - 0.1, y0 + tall - 0.1, 0.35, 0.16, k.rnd(), k.between(0.86, 1.1))
				from += long
			var e := _at(m + side * hw, 0, 0)                   # the course's end, and the step the next one leaves
			k.block("brick", e, _d, U, _a * side, 0.3, y0, deep, y0 + tall, 0.05, 0.1, k.rnd())
			if hw - up_hw > 0.02:
				k.plain("brick", _at(m + side * up_hw, 0.0, y0 + tall), _at(m + side * hw, 0.0, y0 + tall), _at(m + side * hw, deep, y0 + tall), _at(m + side * up_hw, deep, y0 + tall), U, k.rnd(), 0.9)
		if open < hw - 0.05:
			for side2: float in [-1.0, 1.0]:
				k.plain("mortar", _at(m + side2 * open, 0.32, y0), _at(m + side2 * hw, 0.32, y0), _at(m + side2 * hw, 0.32, y0 + tall), _at(m + side2 * open, 0.32, y0 + tall), -_d)
	_oven_mouth(m, deep)


## The oven in the chimney's breast: the Flagon's stone to the height of the mantel, a brick arch in it, and over the mantel the hood,
## plastered, drawn in to the wall. The peel leans beside it.
func _draw_oven_breast(w: float, deep: float, high: float) -> void:
	var m := w * 0.5
	var mouth := func(y: float) -> float:
		if y < 7.6 or y > 15.4:
			return 0.0
		return 5.2 if y < 11.4 else 5.2 * sqrt(maxf(1.0 - pow((y - 11.4) / 4.0, 2.0), 0.0))
	var rows := 5
	var tall := 17.0 / float(rows)
	for r in rows:                                            # the front, course by course round mouth and wood hole
		var y0 := tall * float(r)
		var open := 0.0
		for s in 5:
			var y := y0 + tall * float(s) / 4.0
			open = maxf(open, maxf(float(mouth.call(y)) + (0.9 if y > 7.6 and y < 15.4 else 0.0), 4.2 if y < 4.9 else 0.0))
		for side: float in [-1.0, 1.0]:
			var a0 := m + side * open
			var a1 := m + side * m
			k.masonry("stone", _at(0, 0.3, 0), _a, U, -_d, minf(a0, a1), y0, maxf(a0, a1), y0 + tall, tall, 0.86)
	for e: float in [0.0, w]:                                 # the cheeks
		k.masonry("stone", _at(e, 0, 0), _d, U, -_a if e < 1.0 else _a, 0.3, 0.0, deep, 17.0, tall, 0.8)
	k.bar("beam", _at(-0.9, 0.5, 18.0), _at(w + 0.9, 0.5, 18.0), -_d, 1.25, 1.3, {"segs": 4, "wob": 0.12, "gain": 1.5})
	for s2: Array in [[3.0, 1.7], [w - 4.6, 1.3]]:            # two crocks on it
		k.turned("jar", _at(float(s2[0]), 0.9, 19.3), U, [Vector2(0.8, 0.0), Vector2(1.3, 1.0), Vector2(1.1, float(s2[1]) + 0.6), Vector2(0.9, float(s2[1]) + 1.0), Vector2(0.0, float(s2[1]) + 0.6)], 10)
	# the hood: four rings of plaster, each a little further in
	var n := 4
	var ring := func(f: float) -> Array:
		var into := 1.9 + (deep - 2.4) * pow(f, 0.85)
		return [lerpf(0.3, w * 0.10, f), into, lerpf(19.2, high, f)]
	for i in n:
		var p: Array = ring.call(float(i) / float(n))
		var q: Array = ring.call(float(i + 1) / float(n))
		for h2 in 4:
			var f0 := float(h2) / 4.0
			var f1 := float(h2 + 1) / 4.0
			var at := func(t: Array, f: float) -> Vector3: return _at(lerpf(float(t[0]), w - float(t[0]), f), float(t[1]), float(t[2]))
			var a2: Vector3 = at.call(p, f0)
			var b2: Vector3 = at.call(p, f1)
			var c2: Vector3 = at.call(q, f1)
			var d2: Vector3 = at.call(q, f0)
			var nn := (-_d * (float(q[2]) - float(p[2])) + U * (float(q[1]) - float(p[1]))).normalized()
			k.plain(String(_stuff("lime")), a2, b2, c2, d2, nn, 0.3, k.between(0.9, 1.0))
		for e2: float in [0.0, 1.0]:
			var x0 := lerpf(float(p[0]), w - float(p[0]), e2)
			var x1 := lerpf(float(q[0]), w - float(q[0]), e2)
			k.plain(String(_stuff("lime")), _at(x0, float(p[1]), float(p[2])), _at(x1, float(q[1]), float(q[2])), _at(x1, deep, float(q[2])), _at(x0, deep, float(p[2])), _a * (e2 * 2.0 - 1.0), 0.3, 0.9)
	_sheaf(_at(8.2, 1.7, 19.7), 0.67)                         # the harvest loaf stands on the mantel against the hood
	_oven_mouth(m, deep - 0.6)
	k.rod("table", [_at(w - 1.4, -0.9, 0.2), _at(w - 1.9, 0.1, 17.0)], 0.28, 6)          # the peel
	k.bar("pale", _at(w - 1.9, 0.05, 16.4), _at(w - 1.95, 0.2, 18.0), -_d, 0.9, 0.16, {"strips": 1})
	k.bar("pale", _at(w - 1.95, 0.2, 17.8), _at(w - 2.1, 0.5, 22.4), -_d, 1.5, 0.14, {"strips": 1})


func _stuff(what: String) -> String:
	return String((TRADES.get(String(meta.get("trade", "")), PLAIN) as Dictionary)[what])


## Arch, sole, embers, two loaves, the wood under it and the iron door leant by: in any front with a mouth and a hole at `m`.
func _oven_mouth(m: float, deep: float) -> void:
	# the arch's own bricks, on edge
	for v in 11:
		var an := PI * (float(v) + 0.5) / 11.0
		var c := _at(m + cos(an) * 6.0, -0.15, 11.4 + sin(an) * 4.8)
		var out := (_a * cos(an) + U * sin(an)).normalized()
		k.bar("brick", c - out * 1.1, c + out * 1.1, -_d, 0.72, 0.4, {"strips": 1, "t": k.rnd()})
	k.bar("stone", _at(m - 7.0, 0.0, 7.2), _at(m + 7.0, 0.0, 7.2), U, 0.9, 0.5, {"segs": 2, "strips": 2})
	# within: the sole, the vault, the fire's glow at the back
	k.plain("tile", _at(m - 5.2, 0.3, 7.7), _at(m + 5.2, 0.3, 7.7), _at(m + 5.2, deep, 7.7), _at(m - 5.2, deep, 7.7), U, 0.2, 0.7)
	k.plain("soot", _at(m - 5.6, deep - 0.2, 7.0), _at(m + 5.6, deep - 0.2, 7.0), _at(m + 5.6, deep - 0.2, 16.0), _at(m - 5.6, deep - 0.2, 16.0), -_d)
	for sd: float in [-1.0, 1.0]:
		k.plain("soot", _at(m + sd * 5.2, 0.3, 7.6), _at(m + sd * 5.2, deep, 7.6), _at(m + sd * 5.2, deep, 11.4), _at(m + sd * 5.2, 0.3, 11.4), -_a * sd)
		k.plain("soot", _at(m + sd * 4.2, 0.3, 0.0), _at(m + sd * 4.2, deep, 0.0), _at(m + sd * 4.2, deep, 5.1), _at(m + sd * 4.2, 0.3, 5.1), -_a * sd)
	for g in 8:
		var a2 := PI * float(g) / 8.0
		var b2 := PI * float(g + 1) / 8.0
		var p0 := _at(m + cos(a2) * 5.2, 0.3, 11.4 + sin(a2) * 4.0)
		var p1 := _at(m + cos(b2) * 5.2, 0.3, 11.4 + sin(b2) * 4.0)
		k.plain("soot", p0, p1, p1 + _d * (deep - 0.4), p0 + _d * (deep - 0.4), -(_a * cos((a2 + b2) * 0.5) + U * sin((a2 + b2) * 0.5)))
	for c2 in 16:
		var r2 := k.between(0.35, 0.75)
		k.turned("coal", _at(m + k.between(1.6, 4.6), k.between(2.6, deep - 0.8), 7.7), U, [Vector2(r2, 0.0), Vector2(r2 * 0.8, r2 * 0.9), Vector2(0.0, r2 * 1.2)], 5, 0.2, -1.0, 1.0, true)
	_loaf(_at(m - 2.6, 1.9, 7.6), 1.7, _a, 0.9)
	_loaf(_at(m - 2.4, 4.6, 7.6), 1.6, _a, 0.8)
	# split wood in the hole under it
	k.plain("soot", _at(m - 4.2, deep - 0.3, 0), _at(m + 4.2, deep - 0.3, 0), _at(m + 4.2, deep - 0.3, 5.1), _at(m - 4.2, deep - 0.3, 5.1), -_d)
	k.plain("soot", _at(m - 4.2, 0.3, 5.05), _at(m + 4.2, 0.3, 5.05), _at(m + 4.2, deep, 5.05), _at(m - 4.2, deep, 5.05), -U)
	for row in 2:
		for l in 4 - row:
			var x := m - 2.9 + 1.95 * float(l) + 0.95 * float(row)
			_log(_at(x, 0.9 + k.between(0.0, 0.5), 0.95 + 1.7 * float(row)), _at(x + k.between(-0.2, 0.2), deep - 0.6, 0.95 + 1.7 * float(row)), 0.92, 0.9)
	# the iron door, leant against the brick
	var dr := _at(m + 7.4, -0.4, 0.4)
	k.bar("wrought", dr + U * 0.1 - _d * 0.5, dr + U * 7.4 + _d * 0.5, -_d, 2.0, 0.22, {"strips": 2})  # theme-lint: ok (a stuff to draw in)
	k.hoop("wrought", dr + U * 4.0 - _d * 0.4, _d, 0.7, 0.13, 8)  # theme-lint: ok (a stuff to draw in)
	_light(_at(m + 1.0, -1.6, 10.5), 1.9, 3.6, Color(1.0, 0.52, 0.24), 0.5, true)  # theme-lint: ok (a flame's own light)


## The rack: slatted boards, the morning's bread thinned out, one shelf bare but for a cloth, two tins; and over it the
## harvest loaf, a sheaf of wheat baked in one piece and varnished, that hangs in no other house.
func _draw_bread_rack(w: float, deep: float, _high: float) -> void:
	for x: float in [0.5, w - 0.5]:
		for y: float in [0.5, deep - 0.5]:
			k.bar("table", _at(x, y, 0.0), _at(x, y, 20.4), _a, 0.5, 0.5, {"segs": 3})
	for row in 3:
		var z: float = [3.4, 10.4, 17.4][row]
		for j in 4:
			k.bar("board", _at(0.1, 0.6 + float(j) * (deep - 1.2) / 3.0, z), _at(w - 0.1, 0.6 + float(j) * (deep - 1.2) / 3.0, z), U, 0.5, 0.26, {"segs": 2, "strips": 2})
	for l: Array in [[2.9, 2], [6.9, 2], [3.4, 1], [11.0, 1]]:
		_loaf(_at(float(l[0]), 2.3, [3.7, 10.7, 17.7][int(l[1])]), 1.95, _a, k.between(0.86, 1.1))
	_round(_at(6.9, 2.4, 10.8), 1.7)
	_round(_at(3.0, 2.5, 3.8), 1.8, 0.9)
	h._spread("linen", _at(8.4, 0.2, 4.4), _a, _d, 5.4, deep - 0.6, 2.6, _seed)
	for t in 2:
		var p := _at(11.0 + 2.9 * float(t), 1.8 + 1.3 * float(t), 17.7)
		k.turned("tin" if t != 0 else "copper", p, U, [Vector2(1.3, 0.0), Vector2(1.85, 1.9), Vector2(1.95, 2.0), Vector2(1.6, 1.9), Vector2(1.1, 0.5), Vector2(0.0, 0.45)], 12)  # theme-lint: ok (a stuff to draw in)
	_sheaf(_at(w * 0.5, deep - 0.4, 22.6), 1.0)


## The shelves behind the counter: next morning's dough rising in straw baskets, some under a cloth, and bare boards where they are out.
func _draw_proving(w: float, deep: float, high: float) -> void:
	for x: float in [0.5, w - 0.5]:
		k.bar("table", _at(x, deep * 0.5 + 0.4, 0.0), _at(x, deep * 0.5 + 0.4, minf(high, 26.6)), _a, deep * 0.5 - 0.4, 0.45, {"segs": 2, "strips": 3})
	var n := int((w - 2.0) / 4.7)
	var cloths: Array[String] = ["linen", "woad", "linen"]
	for row in 4:
		var z: float = [2.4, 9.4, 16.4, 23.4][row]
		k.bar("board", _at(0.4, deep * 0.5 + 0.4, z), _at(w - 0.4, deep * 0.5 + 0.4, z), U, deep * 0.5 - 0.4, 0.42, {"segs": 2, "strips": 4})
		for i in n if row < 3 else 0:
			if posmod(i * 3 + row * 5, 7) == 0:
				continue
			var c := _at(3.2 + 4.7 * float(i), deep * 0.5 + 0.5, z + 0.4)
			k.turned("straw", c, U, [Vector2(1.5, 0.0), Vector2(2.0, 0.9), Vector2(2.1, 2.0), Vector2(1.8, 2.0), Vector2(1.5, 1.1), Vector2(0.0, 1.0)], 12, 0.2)
			if posmod(i + row, 3) == 0:
				k.turned(cloths[row], c + U * 1.9, U, [Vector2(2.3, -0.5), Vector2(2.15, 0.2), Vector2(1.2, 0.9), Vector2(0.0, 1.1)], 12, 0.1)
			else:
				h._lump("crumb", c + U * 1.9, Vector3(1.7, 0.95, 1.7), 0.9, 0.0, k.between(0.95, 1.1), 4, 10)
	k.turned("jar", _at(w * 0.3, deep * 0.5 + 0.4, 23.8), U, [Vector2(1.2, 0.0), Vector2(1.7, 1.2), Vector2(1.5, 2.8), Vector2(1.1, 3.1), Vector2(0.0, 2.6)], 10)
	k.turned("straw", _at(w * 0.62, deep * 0.5 + 0.4, 23.8), U, [Vector2(1.9, 0.0), Vector2(2.3, 1.0), Vector2(0.0, 1.3)], 12, 0.2)


## The long rack: slats and posts, three boards of bread by kinds, gaps where it is sold, tins on top and the harvest sheaf over them.
func _draw_bread_wall(w: float, deep: float, _high: float) -> void:
	var posts := 3 if w > 19.0 else 2
	for i in posts:
		for y: float in [1.5, deep - 0.5]:
			k.bar("table", _at(lerpf(0.5, w - 0.5, float(i) / float(posts - 1)), y, 0.0), _at(lerpf(0.5, w - 0.5, float(i) / float(posts - 1)), y, 25.4), _a, 0.5, 0.5, {"segs": 3})
	for row in 4:
		var z: float = [3.4, 10.4, 17.4, 24.4][row]
		for j in 4:
			k.bar("board", _at(0.1, 1.5 + float(j) * (deep - 2.1) / 3.0, z), _at(w - 0.1, 1.5 + float(j) * (deep - 2.1) / 3.0, z), U, 0.5, 0.26, {"segs": 2, "strips": 2})
	var n := int((w - 2.0) / 4.1)
	var mine := k
	for row2 in 3:
		for i2 in n:
			if (row2 == 0 and i2 == n - 1) or (row2 == 2 and i2 == 1):       # sold
				continue
			_at_bench(_early if posmod(i2 * 2 + row2, 5) < 3 and _early != null else mine)          # by noon three of five are
			var c := _at(2.9 + 4.1 * float(i2) + (0.3 if row2 == 1 else 0.0), deep * 0.5 + 0.6, [3.7, 10.7, 17.7][row2])
			if row2 == 1:
				_round(c, 1.85, k.between(0.86, 1.1))
			else:
				_loaf(c, 1.9, _a, k.between(0.84, 1.1))
	_at_bench(mine)
	h._spread("linen", _at(w - 6.0, 1.2, 4.3), _a, _d, 5.0, deep - 1.6, 2.4, _seed)
	for t in 3:                                               # tins and a basket on the top board
		k.turned("tin" if t != 1 else "copper", _at(2.6 + 3.9 * float(t), deep * 0.5 + 0.4, 24.7), U, [Vector2(1.3, 0.0), Vector2(1.85, 1.9), Vector2(1.95, 2.0), Vector2(1.6, 1.9), Vector2(1.1, 0.5), Vector2(0.0, 0.45)], 12)  # theme-lint: ok (a stuff to draw in)


# ------------------------------------------------------------------ the stair, drawn open

## The boards that close the stair's side stay what one walks against; seen, they end a hand over each tread, and the landing's blocks go.
func _open_stair() -> void:
	var lv: Array = meta.get("levels", [])
	if lv.is_empty():
		return
	for c: Array in meta["side"]:
		for y in range(int(c[2]) + 1, int(lv[1]) - 1):
			shown.set_voxel(int(c[0]), y, int(c[1]), 0)
	for q: Array in meta["rail"]:
		for y2 in range(int(lv[1]), int(lv[1]) + 15):
			shown.set_voxel(int(q[0]), y2, int(q[1]), 0)


## Handrail, balusters and posts where those boards were, and round the well above.
func _rails() -> void:
	var lv: Array = meta.get("levels", [])
	if lv.is_empty():
		return
	for of: Array in [[meta["side"], float(int(lv[1]) - 1)], [meta["rail"], 9999.0]]:
		var high := {}
		for c: Array in of[0]:
			high[Vector2i(int(c[0]), int(c[1]))] = float(c[2])
		for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			for s: Vector2i in high.keys():
				if high.has(s - step):
					continue
				var run: Array[Vector2i] = [s]
				while high.has(run[-1] + step):
					run.append(run[-1] + step)
				if run.size() > 4:
					_railing(run, high, float(of[1]))


func _railing(run: Array[Vector2i], high: Dictionary, roof: float) -> void:
	# where the rail bends: the middle of each tread's stretch, both ends of a landing
	var pts: Array[Vector2] = []
	var i := 0
	while i < run.size():
		var t: float = high[run[i]]
		var j := i
		while j + 1 < run.size() and is_equal_approx(high[run[j + 1]], t):
			j += 1
		if j - i > 7:
			pts.append(Vector2(float(i), t))
			pts.append(Vector2(float(j), t))
		else:
			pts.append(Vector2(float(i + j) * 0.5, t))
		i = j + 1
	var rise := func(x: float) -> float:
		var q := 1
		while q < pts.size() - 1 and pts[q].x < x:
			q += 1
		if pts.size() == 1:
			return pts[0].y
		return lerpf(pts[q - 1].y, pts[q].y, clampf((x - pts[q - 1].x) / maxf(pts[q].x - pts[q - 1].x, 0.01), 0.0, 1.0))
	var spot := func(x: float) -> Vector3:
		var c := Vector2(run[0]) + Vector2(run[1] - run[0]) * x
		return Vector3(c.x + 0.5 + off.x, 0.0, c.y + 0.5 + off.z)          # (its height is told with `off` already)
	const RAIL := 14.0
	var top := roof + off.y
	var last := float(run.size() - 1)
	var x2 := 0.0
	while x2 <= last + 0.01:
		var foot: float = high[run[clampi(roundi(x2), 0, run.size() - 1)]] + off.y + 0.9
		var head: float = minf(float(rise.call(x2)) + RAIL + off.y - 0.6, top)
		var c3: Vector3 = spot.call(x2) + U * foot
		if x2 < 0.01 or x2 > last - 0.01:                          # a post where the run begins and ends
			k.bar("beam", c3 - U * 0.9, Vector3(c3.x, minf(head + 0.9, top), c3.z), Vector3.RIGHT, 0.95, 0.95, {"segs": 2, "strips": 2})
			if head + 0.9 < top:
				k.turned("beam", Vector3(c3.x, head + 0.9, c3.z), U, [Vector2(0.9, 0.0), Vector2(1.15, 0.5), Vector2(0.9, 1.3), Vector2(0.0, 1.6)], 8)
		elif head - foot > 3.0:
			var long := head - foot
			k.turned("table", c3, U, [Vector2(0.5, 0.0), Vector2(0.5, long * 0.14), Vector2(0.28, long * 0.2), Vector2(0.56, long * 0.42), Vector2(0.3, long * 0.78), Vector2(0.48, long * 0.84), Vector2(0.48, long)], 6)
		x2 += last / maxf(1.0, roundf(last / 3.6))
	var bends: Array[Vector3] = []
	for x3: float in [0.0] + Array(pts.map(func(p: Vector2) -> float: return p.x)) + [last]:
		var at: Vector3 = spot.call(x3) + U * (float(rise.call(x3)) + RAIL + off.y)
		if bends.is_empty() or bends[-1].distance_to(at) > 0.4:
			bends.append(at)
	for b in range(1, bends.size()):
		var lo := bends[b - 1]
		var hi := bends[b]
		if minf(lo.y, hi.y) > top - 1.0:
			continue
		if maxf(lo.y, hi.y) > top - 1.0:                            # it runs into the floor above
			var f := (top - 1.0 - lo.y) / (hi.y - lo.y)
			if lo.y < hi.y:
				hi = lo.lerp(hi, f)
			else:
				lo = lo.lerp(hi, f)
		k.bar("beam", lo, hi, U, 1.0, 0.62, {"strips": 2})


func _sheaf(c: Vector3, g: float) -> void:
	var a := _a * g
	var d := _d * g
	var u := U * g
	k.block("bar", c, _a, U, -_d, -5.6 * g, -0.6 * g, 5.6 * g, 10.8 * g, 0.35, 0.25, 0.2)
	var o := c - d * 0.7
	for s in 15:                                             # the stalks, bound in the middle
		var f := lerpf(-1.0, 1.0, float(s) / 14.0)
		var foot := o + a * f * 2.6 + u * 0.4
		var tie := o + a * f * 1.15 + u * 4.0 - d * 0.5
		var top := o + a * f * 3.4 + u * (8.4 - absf(f) * 1.6) - d * 0.2
		k.rod("crust", [foot, tie, top], 0.24 * g, 5, k.between(0.9, 1.15))
		for e in 4:
			var q := tie.lerp(top, 0.62 + 0.15 * float(e))
			h._lump("crust", q + a * (0.22 if posmod(e, 2) == 0 else -0.22) - d * 0.15, _r(0.32, 0.55, 0.32) * g, 1.0, 0.0, k.between(1.0, 1.25), 3, 6)
	for b in 3:
		k.rod("crust", [o + a * -1.6 + u * (3.6 + 0.4 * float(b)) - d * 0.5, o + u * (3.5 + 0.4 * float(b)) - d * 1.0, o + a * 1.6 + u * (3.6 + 0.4 * float(b)) - d * 0.5], 0.24 * g, 5, 0.8)
	h._lump("crust", o + a * 2.0 + u * 2.4 - d * 0.7, _r(0.85, 0.5, 0.45) * g, 0.9, 0.0, 0.8, 4, 8)      # and the mouse bakers put on it
	k.rod("crust", [o + a * 2.8 + u * 2.3 - d * 0.7, o + a * 3.9 + u * 1.8 - d * 0.6, o + a * 4.3 + u * 2.4 - d * 0.6], 0.12 * g, 4, 0.8)


## Split wood for the oven, stacked.
func _draw_logs(w: float, deep: float, _high: float) -> void:
	for row in 4:
		for l in int(w / 2.1) - posmod(row, 2):
			var x := 1.2 + 2.1 * float(l) + 1.05 * float(posmod(row, 2))
			_log(_at(x, 0.4 + k.between(0.0, 0.6), 1.0 + 1.8 * float(row)), _at(x + k.between(-0.2, 0.2), deep - 0.4, 1.0 + 1.8 * float(row)), 1.0, k.between(0.8, 1.05))


## The trough on its trestles: splayed boards, dough risen under a cloth that is half turned back, the scraper.
func _draw_trough(w: float, deep: float, high: float) -> void:
	for x: float in [2.6, w - 2.6]:
		for s: float in [-1.0, 1.0]:
			k.bar("table", _at(x, deep * 0.5 + s * 2.6, 0.0), _at(x, deep * 0.5 - s * 1.6, 4.6), _a, 0.5, 0.5)
		k.bar("table", _at(x, 0.8, 4.4), _at(x, deep - 0.8, 4.4), U, 0.6, 0.5)
	for s2: float in [-1.0, 1.0]:
		var j := deep * 0.5
		k.bar("board", _at(0.2, j + s2 * 2.65, 7.2), _at(w - 0.2, j + s2 * 2.65, 7.2), (_d * s2 - U * 0.28).normalized(), 2.6, 0.4, {"segs": 3, "strips": 4})
	for e: float in [0.6, w - 0.6]:
		k.bar("board", _at(e, 0.5, 7.0), _at(e, deep - 0.5, 7.0), _a, 2.3, 0.35, {"strips": 3})
	k.bar("board", _at(0.6, deep * 0.5, 5.0), _at(w - 0.6, deep * 0.5, 5.0), U, 2.3, 0.3)
	h._lump("crumb", _at(w * 0.5, deep * 0.5, 7.4), _r(w * 0.43, 2.2, 2.4), 0.55, 0.0, 1.15, 6, 16)
	h._spread("linen", _at(w * 0.44, 0.7, high + 0.1), _a, _d, w * 0.5, deep - 1.4, 1.2, _seed)
	k.bar("tin", _at(1.4, deep * 0.36, high - 0.1), _at(3.8, deep * 0.5, high - 0.1), U, 1.0, 0.1, {"strips": 1})
	h._lump("flour", _at(w * 0.24, deep * 0.5, 9.3), _r(2.2, 0.35, 1.4), 1.0, 0.0, 1.0, 3, 9)


# ------------------------------------------------------------------ the bakery's loft

## The apprentice's table: the book of receipts open, a candle, his bread and cheese, a tally cut in the edge.
func _draw_receipts(w: float, deep: float, high: float) -> void:
	h._desk(_at(w * 0.5, deep * 0.5, 0.0), _a, _d, w * 0.5 - 0.2, deep * 0.5 - 0.2, high, "table")
	k.block("table", _at(1.2, 0.5, 0.0), _a, U, -_d, 0.0, high - 5.0, w - 2.4, high - 1.2, 0.3, 0.16, 0.5)      # its drawer and the knob
	k.turned("wrought", _at(w * 0.5, 0.3, high - 3.0), -_d, [Vector2(0.35, 0.0), Vector2(0.5, 0.5), Vector2(0.0, 0.8)], 7)  # theme-lint: ok (a stuff to draw in)
	k.book(_at(w * 0.42, deep * 0.44, high), _a, 2.7, 1.9)
	k.candle(_at(w - 2.2, deep - 2.2, high), 2.6)
	_round(_at(w - 2.3, 2.2, high), 1.3)
	k.turned("jar", _at(1.8, deep - 1.9, high), U, [Vector2(0.7, 0.0), Vector2(0.8, 1.5), Vector2(0.5, 1.7), Vector2(0.0, 1.2)], 8)
	k.rod("linen", [_at(1.8, deep - 1.9, high + 0.8), _at(2.6, deep - 2.8, high + 4.4)], 0.09, 4)
	_light(_at(w - 2.2, deep - 2.8, high + 5.0), 1.7, 3.8, Color(1.0, 0.76, 0.48))  # theme-lint: ok (a flame's own light)


## A shelf of what bread is made with beside flour: crocks of seed, honey, salt in a box, moulds, eggs in a bowl.
func _draw_larder(w: float, deep: float, high: float) -> void:
	for x: float in [0.6, w - 0.6]:
		k.bar("pale", _at(x, deep * 0.5, 0.0), _at(x, deep * 0.5, high), _a, deep * 0.5, 0.45, {"segs": 2, "strips": 3})
	for z: float in [1.4, 9.4, 17.4, high - 0.6]:
		k.bar("pale", _at(0.4, deep * 0.5, z), _at(w - 0.4, deep * 0.5, z), U, deep * 0.5, 0.42, {"segs": 2, "strips": 4})
	var cloths: Array[String] = ["linen", "weld", "madder", "moss"]
	for c in 4:
		var p := _at(2.5 + 3.4 * float(c), deep * 0.5, 9.8)
		k.bottle(p, "jar", 3, 0.92 if posmod(c, 2) == 0 else 1.1)
		k.turned(cloths[c], p + U * 3.4, U, [Vector2(1.35, 0.0), Vector2(1.2, 0.6), Vector2(0.0, 0.75)], 9, 0.08)
	for b in 3:
		k.bottle(_at(2.4 + 2.6 * float(b), deep * 0.55, 17.8), "amber", 1, 0.95)
	h._basin(_at(w - 3.6, deep * 0.5, 17.8), "chalk", 2.2)
	for g in 5:
		h._lump("milk", _at(w - 3.6 + cos(float(g) * 1.26) * 1.0, deep * 0.5 + sin(float(g) * 1.26) * 0.9, 19.7), _r(0.62, 0.5, 0.5), 1.0, 0.0, 1.0, 4, 8)
	for t in 2:
		k.turned("copper", _at(3.2 + 5.0 * float(t), deep * 0.5, 1.9), U, [Vector2(1.5, 0.0), Vector2(2.1, 1.0), Vector2(2.2, 3.0), Vector2(1.9, 3.0), Vector2(1.7, 1.0), Vector2(0.0, 0.7)], 12)  # theme-lint: ok (a stuff to draw in)
	k.block("table", _at(w - 3.0, 0.9, 1.8), _a, U, -_d, -1.8, 0.0, 1.8, 3.4, 0.3, 0.2, 0.5)
	for o in 5:                                               # onions plaited on the side
		h._lump("onion", _at(-0.6 - 0.2 * float(posmod(o, 2)), 0.8, 21.0 - 1.7 * float(o)), Vector3(0.85, 0.8, 0.85), 1.0, 0.0, k.between(0.9, 1.1), 4, 8)


## The cat, asleep on an empty sack beside its bowl: what keeps the mice out of the flour.
func _draw_cat_bowl(w: float, deep: float, _high: float) -> void:
	h._lump("sacking", _at(w * 0.5, deep * 0.62, 0.6), _r(w * 0.48, 0.6, deep * 0.34), 0.5, 0.0, 0.95, 4, 14)
	var c := _at(w * 0.5, deep * 0.62, 1.1)
	for s in 16:                                             # curled: a ring that thins to its tail
		var an := TAU * float(s) / 17.0
		var fat := lerpf(1.35, 0.45, pow(float(s) / 15.0, 2.0))
		h._lump("cat", c + _a * cos(an) * 1.75 + _d * sin(an) * 1.35 + U * fat * 0.75, Vector3(fat, fat * 0.95, fat), 1.0, 0.0, k.between(0.95, 1.05), 5, 9)
	var head := c + _a * 2.0 - _d * 0.9 + U * 1.2
	h._lump("cat", head, Vector3(1.05, 0.9, 1.0), 1.0, 0.0, 1.05, 5, 10)
	for e: float in [-1.0, 1.0]:
		k.turned("cat", head + (_a * 0.4 + _d * e * 0.55) + U * 0.6, U + _d * e * 0.2, [Vector2(0.36, 0.0), Vector2(0.0, 0.8)], 5)
	k.turned("jar", _at(w * 0.5 - 1.4, 1.3, 0.35), U, [Vector2(0.8, 0.0), Vector2(1.25, 0.9), Vector2(1.1, 0.95), Vector2(0.8, 0.4), Vector2(0.0, 0.35)], 11)
	k.turned("milk", _at(w * 0.5 - 1.4, 1.3, 0.95), U, [Vector2(0.95, 0.0), Vector2(0.0, 0.02)], 11)

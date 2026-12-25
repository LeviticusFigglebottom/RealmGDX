class_name HomesteadRooms
extends CottageInterior
## Lane N, V118 (docs/cloud/n/reach/home_inside.md): the inside of the player's own homestead. The town grammar's
## shell, stairs and stone hearth (CottageInterior), but none of a stranger's furniture: each furnishing slot of the
## plan gets its place, found once per house, whether or not the player has bought the piece, and where the house has the
## room a second one he may set it in instead. All places are kept free together, so any mix of them can be walked. Runs in
## CottageBuilder.build on the worker thread when a plan's `interior` names this script (`rooms`), with
##   interior.slots: Array[String]   the plan's furnishing slots (HomesteadBusinessSim slot_types)
##
## Writes c.anchors[&"home"] = {
##   slots: {slot: {at, w, h, floor_y, use: Vector3i (where a man stands to use it), lo: Vector3i, vol: VoxelVolume (the piece
##           alone, its cell (0,0,0) at `lo`), pegs: VoxelVolume (the empty place, pegged out)}},
##   other: {slot: the same}        the second place
##   door:  {at, w, h, hinge, vol} (the front door's leaf, taken out of the doorway so that it can shut),
##   stand: Array[Vector3i]          spots on the ground floor where the household stands}
## All voxels are plan-local, as the prefab's. A slot with no room for it is left out and the log says so.

const PAD := 4
## The slots in the order they claim their places: along the wall, out of it, tall (voxels); the first size that fits.
const SIZES := {
	"bed": [[24, 32, 19], [16, 30, 19], [14, 26, 5]],
	"chest": [[14, 10, 11]],
	"workbench": [[22, 9, 16]],
	"shelves": [[14, 3, 24]],
}

var _home := {"slots": {}, "other": {}, "door": {}, "stand": []}
var _spot := {}
var _shut := {}      # floor -> {cell index: true}: under a piece's place (the pieces are not in the house's own voxels)


func build() -> void:
	var zzt := Time.get_ticks_usec()
	_take_leaf()
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd build:34")
	super.build()
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd build:35")
	c.anchors[&"home"] = _home


## No way leads through a place: the floor read anew from the voxels does not know of the pieces.
func _rescan(f: StringName, r: Rect2i) -> void:
	var zzt := Time.get_ticks_usec()
	super._rescan(f, r)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _rescan:41")
	for i: int in (_shut.get(f, {}) as Dictionary):
		fl[f].walk[i] = 0


## The open leaf the builder set in the doorway, out of the house and into a volume of its own (shut: along +x).
func _take_leaf() -> void:
	var zzt := Time.get_ticks_usec()
	var doors: Array = c.anchors.get(&"doors", [])
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _take_leaf:48")
	if doors.is_empty() or String((doors[0] as Dictionary).get("kind", "")) != "front":
		return
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _take_leaf:50")
	var d: Dictionary = doors[0]
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _take_leaf:51")
	var hinge: Vector3i = d["hinge"]
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _take_leaf:52")
	var w := int(d["w"])
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _take_leaf:53")
	var h := int(d["h"])
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _take_leaf:54")
	var v := _volume(Vector3i(w, h, 1))
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _take_leaf:55")
	for j in w:
		for k in h:
			var at := Vector3i(hinge.x, hinge.y + k, hinge.z - j)
			v.set_voxel(j, k, 0, vol.get_voxel(at.x, at.y, at.z))
			vol.set_voxel(at.x, at.y, at.z, 0)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _take_leaf:60")
	_home["door"] = {"at": d["at"], "w": w, "h": h, "hinge": hinge, "vol": v}


func _volume(size: Vector3i) -> VoxelVolume:
	var zzt := Time.get_ticks_usec()
	var v := VoxelVolume.new()
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _volume:65")
	v.create(size)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _volume:66")
	c.pal.apply_to(v)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _volume:67")
	return v


## Before the hearth, where its use point lies: `_fire`'s own frame looks into the room, the furniture's at the wall.
func _hearth() -> void:
	var zzt := Time.get_ticks_usec()
	super._hearth()
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _hearth:73")
	var h: Dictionary = (_home["slots"] as Dictionary).get("hearth", {})
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _hearth:74")
	if not h.is_empty():
		var at: Vector2i = ((fl[&"g"].targets as Array)[-1] as Array)[0]
		h["use"] = Vector3i(at.x, int(fl[&"g"].y), at.y)


## The fire is the hearth he buys: the stone, the crane and the pot stand from the first, the bed of embers is a piece.
func _fire(o: Vector3i, a: Vector3i, d: Vector3i, w: int, dep: int) -> void:
	var zzt := Time.get_ticks_usec()
	var far := o + a * (w - 1) + d * (dep - 1) + Vector3i(0, 6, 0)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _fire:82")
	_put("hearth", o, far, a, d, w, 2, o, func() -> void: _burn(o, a, d, w, dep), &"g")


func _burn(o: Vector3i, a: Vector3i, d: Vector3i, w: int, dep: int) -> void:
	var zzt := Time.get_ticks_usec()
	super._fire(o, a, d, w, dep)


## Draws one piece into a volume of its own: the kits write through `host` and `vol`, which point at it meanwhile.
func _put(slot: String, p: Vector3i, q: Vector3i, a: Vector3i, d: Vector3i, w: int, h: int, use: Vector3i, draw: Callable, f: StringName,
		to := "slots") -> void:
	var zzt := Time.get_ticks_usec()
	var lo := Vector3i(mini(p.x, q.x), p.y, mini(p.z, q.z)) - Vector3i(PAD, 0, PAD)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _put:93")
	var hi := Vector3i(maxi(p.x, q.x), maxi(q.y, p.y + h), maxi(p.z, q.z)) + Vector3i(PAD, PAD, PAD)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _put:94")
	_home[to][slot] = {"f": f, "at": Vector3i((p.x + q.x) / 2, p.y, (p.z + q.z) / 2), "w": w, "h": h, "floor_y": p.y, "use": use, "lo": lo,
		"a": a, "d": d, "vol": _draw_at(lo, hi, draw), "pegs": _draw_at(lo, hi, func() -> void: _pegged(p, q))}


func _draw_at(lo: Vector3i, hi: Vector3i, draw: Callable) -> VoxelVolume:
	# The kits write in the house's frame: a volume as large as the house up to the piece, then only the piece is kept.
	var zzt := Time.get_ticks_usec()
	var big := _volume(hi + Vector3i.ONE)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _draw_at:101")
	var was_vol := vol
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _draw_at:102")
	var was_host := host
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _draw_at:103")
	var was_kit := kit
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _draw_at:104")
	vol = big
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _draw_at:105")
	host = InteriorHost.new(big, was_host.pal)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _draw_at:106")
	kit = BedroomKit.new(host)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _draw_at:107")
	draw.call()
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _draw_at:108")
	vol = was_vol
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _draw_at:109")
	host = was_host
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _draw_at:110")
	kit = was_kit
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _draw_at:111")
	var out := _volume(hi - lo + Vector3i.ONE)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _draw_at:112")
	for y in range(lo.y, hi.y + 1):
		for z in range(maxi(0, lo.z), hi.z + 1):
			for x in range(maxi(0, lo.x), hi.x + 1):
				var id := big.get_voxel(x, y, z)
				if id != 0:
					out.set_voxel(x - lo.x, y - lo.y, z - lo.z, id)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _draw_at:118")
	return out


## An empty place: a peg at each corner and a cord between them, a hand high, as the plot was staked.
func _pegged(p: Vector3i, q: Vector3i) -> void:
	var zzt := Time.get_ticks_usec()
	var x0 := mini(p.x, q.x)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _pegged:124")
	var x1 := maxi(p.x, q.x)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _pegged:125")
	var z0 := mini(p.z, q.z)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _pegged:126")
	var z1 := maxi(p.z, q.z)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _pegged:127")
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var cx := x == x0 or x == x1
			var cz := z == z0 or z == z1
			if cx and cz:
				for k in 3:
					host.put(x, p.y + k, z, &"dtimber", 1)
			elif cx or cz:
				host.put(x, p.y, z, &"canvas", 1)


## Each slot's place, the wide pieces first; then where the household stands. Nothing else: the rest is his to buy.
func _furnish() -> void:
	var zzt := Time.get_ticks_usec()
	var want: Array = plan.interior.get("slots", [])
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _furnish:141")
	var rooms: Array = [[&"g", &"main"], [&"g", &"wing"], [&"g", &"lean"], [&"u", &"up"]]
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _furnish:142")
	for slot: String in SIZES:
		if not slot in want:
			continue
		var placed := false
		for size: Array in SIZES[slot]:
			for fr: Array in rooms:
				if _place(slot, fr[0], fr[1], int(size[0]), int(size[1]), int(size[2])):
					placed = true
					break
			if placed:
				break
		if not placed:
			notes.append("%s: no place for it in this house" % slot)  # l10n: ok (a note for whoever lays the rooms, not shown)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _furnish:155")
	for slot: String in SIZES:
		var first: Dictionary = (_home["slots"] as Dictionary).get(slot, {})
		if first.is_empty():
			continue
		var size: Array = first["size"]
		for fr: Array in [[&"u", &"up"], [&"g", &"wing"], [&"g", &"lean"], [&"g", &"main"]]:
			if _place(slot, fr[0], fr[1], int(size[0]), int(size[1]), int(size[2]), "other"):
				break
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _furnish:163")
	_stands()


func _place(slot: String, f: StringName, room: StringName, w: int, dep: int, h: int, to := "slots") -> bool:
	var zzt := Time.get_ticks_usec()
	if not fl.has(f):
		return false
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _place:169")
	_spot = {}
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _place:170")
	var keep := func(o: Vector3i, a: Vector3i, d: Vector3i) -> void: _spot = {"o": o, "a": a, "d": d}
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _place:171")
	if not _wall(f, room, w, dep, h, keep, StringName("bed" if slot == "bed" else slot), _score(slot, f) if to == "slots" else _away_from(_home["slots"][slot], f)):
		return false
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _place:173")
	var o: Vector3i = _spot["o"]
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _place:174")
	var a: Vector3i = _spot["a"]
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _place:175")
	var d: Vector3i = _spot["d"]
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _place:176")
	if h > STEP or slot == "bed":
		if not _shut.has(f):
			_shut[f] = {}
		for i in w:
			for j in dep:
				var q := o + a * i + d * j
				_shut[f][_i(Vector2i(q.x, q.z))] = true
				fl[f].walk[_i(Vector2i(q.x, q.z))] = 0
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _place:184")
	var use := o - d * 6 + a * (w / 2)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _place:185")
	var alts: Array = (fl[f].targets as Array)[-1]
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _place:186")
	var seen := _reach(f, fl[f].walk)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _place:187")
	for p: Vector2i in alts:
		if _served(seen, p):
			use = Vector3i(p.x, o.y, p.y)
			break
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _place:191")
	_put(slot, o, o + a * (w - 1) + d * (dep - 1), a, d, w, h, use, func() -> void: _fit_piece(slot, o, a, d, w), f, to)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _place:192")
	_home[to][slot]["size"] = [w, dep, h]
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _place:193")
	return true


## The second place: well away from the first, on the other floor or at another wall.
func _away_from(first: Dictionary, f: StringName) -> Callable:
	var zzt := Time.get_ticks_usec()
	var b := Vector2((first["at"] as Vector3i).x, (first["at"] as Vector3i).z)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _away_from:199")
	var on: StringName = first["f"]
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _away_from:200")
	var same: bool = on == f
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _away_from:201")
	return func(_f: StringName, p: Vector2) -> float: return -p.distance_to(b) if same else 0.0


func _score(slot: String, f: StringName) -> Callable:
	var zzt := Time.get_ticks_usec()
	match slot:
		"bed":
			return _far_from_door(f)
		"chest":
			var s: Dictionary = (_home["slots"] as Dictionary).get("bed", {})
			if not s.is_empty():
				var b := Vector2((s["at"] as Vector3i).x, (s["at"] as Vector3i).z)
				return func(_f: StringName, p: Vector2) -> float: return p.distance_to(b)
		"shelves":
			return _near_hearth(false)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _score:215")
	return _any()


func _fit_piece(slot: String, o: Vector3i, a: Vector3i, d: Vector3i, w: int) -> void:
	var zzt := Time.get_ticks_usec()
	match slot:
		"bed":
			if w >= 16:
				_bed(o, a, d, &"plain", w - 2)
			else:
				_pallet(o + a, a, d, &"plain")
		"chest":
			_chest(o, a, d)
		"workbench":
			_workbench(o, a, d)
		"shelves":
			_shelf(o, a, d)


## Up to five spots in the hall where somebody can stand: nearest the hearth first, clear of each other, of every
## place that is used and of the way in.
func _stands() -> void:
	var zzt := Time.get_ticks_usec()
	var F: Dictionary = fl[&"g"]
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _stands:237")
	var seen := _reach(&"g", F.walk)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _stands:238")
	var r: Rect2i = F.rooms["main"]
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _stands:239")
	var h: Vector2i = r.get_center()
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _stands:240")
	if (_home["slots"] as Dictionary).has("hearth"):
		var hu: Vector3i = _home["slots"]["hearth"]["use"]
		h = Vector2i(hu.x, hu.z)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _stands:243")
	var off: Array = [[F.seed, 18]]
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _stands:244")
	for s: Dictionary in (_home["slots"] as Dictionary).values() + (_home["other"] as Dictionary).values():
		if int(s["floor_y"]) != int(F.y):
			continue
		off.append([Vector2i((s["use"] as Vector3i).x, (s["use"] as Vector3i).z), 10])
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _stands:248")
	var cells: Array = []
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _stands:249")
	for z in range(r.position.y, r.end.y, 2):
		for x in range(r.position.x, r.end.x, 2):
			var p := Vector2i(x, z)
			if _in(p) and seen[_i(p)] == 1:
				cells.append(p)
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _stands:254")
	cells.sort_custom(func(p: Vector2i, q: Vector2i) -> bool:
		var dp := p.distance_squared_to(h)
		var dq := q.distance_squared_to(h)
		return dp < dq if dp != dq else (p.x < q.x if p.x != q.x else p.y < q.y))
	zzt = LoadTrace.zz(zzt, "homestead_rooms.gd _stands:258")
	for ease: float in [1.0, 0.7, 0.4]:
		for p: Vector2i in cells:
			if (_home["stand"] as Array).size() >= 5:
				return
			var clear := true
			for e: Array in off:
				if Vector2(p).distance_to(Vector2(e[0] as Vector2i)) < float(e[1]) * ease:
					clear = false
					break
			if clear:
				(_home["stand"] as Array).append(Vector3i(p.x, int(F.y), p.y))
				off.append([p, 14])

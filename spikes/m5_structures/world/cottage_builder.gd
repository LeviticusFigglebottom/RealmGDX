class_name CottageBuilder
extends RefCounted
## A timber-framed, thatched medieval cottage, designed frame-first, built from a BuildingPlan.
##
## The frame is the design: every wall is a row of (bay - 2)-voxel panels between 2-voxel posts, with a
## sill beam, mid rail and wall plate. Openings (windows, door) are assigned to bays, so every opening is
## bounded by real timbers; timbers stand one voxel proud of the plaster so the structure reads in light.
## Every hand-authored decision (proportions, facade tokens, gable window, chimney, entrance, materials)
## comes from the plan; the operations below are the reference vocabulary and are unchanged
## (BuildingPlan.from_reference_cottage() is byte-identical to the original builder: tools/golden.gd).
##
## Wall-local coordinates: u runs along the wall, h is height above the floor line (y0), d is depth
## out of the wall plane (+1 = outside, -1 = inside). Reference plan (PLATE 42, plinth 6):
##
##   h 41-42 wall plate   (roof thatch sits directly on it)
##   h 26-40 upper panel  (one central stud pair per bay)
##   h 24-25 mid rail     (window heads)
##   h  9-23 lower panel  (windows, braces)
##   h  7-8  sill beam
##   h  0-6  stone plinth

# Reference values, kept for readers and old call sites (the plan carries the live ones).
const BAY := 16
const PLATE := 42
const EAVE := 7
const VERGE := 5
const THATCH := 4

var plan: BuildingPlan
var vol: VoxelVolume
var pal: VoxelPalette
var x0: int
var x1: int
var z0: int
var z1: int
var y0: int
var wall_top: int
var anchors := {}
# Plan values hoisted for the hot loops.
var _bay: int
var _plate: int
var _plinth: int
var _eave: int
var _verge: int
var _thatch: int
var _pitch: float
var _m := {}
# v2 form (reference: all at their single-storey defaults, so the reference path is unchanged).
var rz0: int                  # roof footprint z (= z0/z1 unless the upper storey is jettied)
var rz1: int
var _jn := 0
var _js := 0
var _up_h := 0                # upper-storey wall height above its sill beam (0 = single storey)
var _y_up := 0                # the upper storey's sill line
var _tiled := false
# Opening heights (wall-local h). Reference values below; plan.v2 moves them to human scale (SCALE.md):
# a 32-voxel (2.0 m) door, ground lights from 0.75 to 1.6 m above the floor, upper lights likewise.
var _v2 := false
var _door_top := 32           # last door voxel (the head beam is the two above)
var _win_lo := 12             # ground-floor glass rows
var _win_hi := 23
var _rail := 24               # mid rail (window heads), 2 rows
var _brace := 14.0            # lower-panel brace rise (h 9 .. 9 + _brace)
var _uwin_lo := 4             # upper-storey glass rows (above its sill line)
var _uwin_hi := 13
var _urail := 14
var _dy := 0                  # how far the door dressing (lamp, porch) rises with the door
var _knee := false            # v2: a 1.5-storey upper wall is a knee wall whatever its height
var auto_interior := true     # M4: callers may suppress generic CottageInterior to furnish a specialized structure
var wall_infill_mode := &"plaster"  # &"plaster" | &"log" | &"stone" | &"plank"
var no_roof := false          # underdeep dug-in structures: rugged flat cavern roof instead of pitched roof
var stilt_foundation := false # lakeland / fishery boathouses: timber pier stilts over open water instead of stone block
var window_slit_mode := false # goblin_warren / underdeep: narrow iron-barred slits instead of leaded cottage glass


## `origin` = (x0, floor_y, z0): the footprint's north-west corner and the floor line.
func _init(volume: VoxelVolume, palette: VoxelPalette, building_plan: BuildingPlan, origin: Vector3i) -> void:
	vol = volume
	pal = palette
	plan = building_plan
	x0 = origin.x
	z0 = origin.z
	x1 = x0 + plan.length_x()
	z1 = z0 + plan.length_z()
	y0 = origin.y
	_bay = plan.bay
	_plate = plan.plate
	_plinth = plan.plinth_top
	_eave = plan.eave
	_verge = plan.verge
	_thatch = plan.thatch
	_pitch = plan.pitch
	var ref := BuildingPlan.new().materials
	for k: StringName in plan.materials:
		var g: StringName = plan.materials[k]
		_m[k] = g if pal.groups.has(g) else ref.get(k, g)   # a group this palette lacks: the reference one
	_tiled = plan.roof.get("style", &"thatch") != &"thatch" and plan.roof.get("style", &"thatch") != &"none" and plan.roof.get("style", &"thatch") != &"turf" and pal.groups.has(_m.thatch) and pal.groups[_m.thatch].size() >= 4
	no_roof = plan.roof.get("style", &"thatch") == &"none"
	wall_top = y0 + _plate
	rz0 = z0
	rz1 = z1
	if plan.storeys > 1.0 and not plan.upper.is_empty():
		_jn = plan.jetty_n()
		_js = plan.jetty_s()
		_up_h = plan.upper.h
		_y_up = y0 + _plate + 3
		rz0 = z0 - _jn
		rz1 = z1 + _js
		wall_top = _y_up + _up_h
	if plan.v2:
		_v2 = true
		_door_top = 38
		_win_lo = 19
		_win_hi = 32
		_rail = 33
		_brace = 23.0
		_uwin_lo = 12
		_uwin_hi = 25
		_urail = 26
		_dy = 6
		_knee = plan.storeys < 2.0
	

func build() -> void:
	# Interior first (floor + hollow), so walls can recess glass and the door into it.
	var floor_g: StringName = _m.floor
	var found: int = pal.groups[_m.found][1]
	if stilt_foundation:
		# Open stilt-pier boathouse foundation: floor deck + cross-joists on timber pilings over visible water!
		_fill(Vector3i(x0 + 1, y0 + 6, z0 + 1), Vector3i(x1 - 1, y0 + 6, z1 - 1), func(x: int, _y: int, z: int) -> int:
			return pal.pick(floor_g, x, 0, z / 3))
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				if posmod(x - x0, _bay) <= 1:
					vol.set_voxel(x, y0 + 5, z, _timber(x, y0 + 5, z, false))
				if posmod(x - x0, _bay) <= 1 and posmod(z - z0, _bay) <= 1:
					for y in range(y0 - 6, y0 + 6):
						vol.set_voxel(x, y, z, _timber(x, y, z, true))
	else:
		_fill(Vector3i(x0 + 1, y0 - 8, z0 + 1), Vector3i(x1 - 1, y0 + 6, z1 - 1), func(x: int, y: int, z: int) -> int:
			return pal.pick(floor_g, x, 0, z / 3) if y == y0 + 6 else found)
	var clear := maxi(30, _roof_top(rz0 + (rz1 - rz0) / 2) - wall_top + 2)
	_fill(Vector3i(x0 + 1, y0 + 7, z0 + 1), Vector3i(x1 - 1, wall_top + clear, z1 - 1), func(_x: int, _y: int, _z: int) -> int: return 0)
	if _up_h > 0 and (rz0 < z0 or rz1 > z1):   # the jettied upper storey's room over the oversail
		_fill(Vector3i(x0 + 1, _y_up, rz0 + 1), Vector3i(x1 - 1, wall_top + clear, rz1 - 1), func(_x: int, _y: int, _z: int) -> int: return 0)

	var f: Dictionary = plan.facade
	_wall(Vector3i(x0, y0, z1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), x1 - x0, f.south)     # front, faces the path
	_wall(Vector3i(x0, y0, z0), Vector3i(1, 0, 0), Vector3i(0, 0, -1), x1 - x0, f.north)
	_wall(Vector3i(x0, y0, z0), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), z1 - z0, f.west)
	_wall(Vector3i(x1, y0, z0), Vector3i(0, 0, 1), Vector3i(1, 0, 0), z1 - z0, f.east)
	for c: Vector2i in [Vector2i(x0 - 1, z0 - 1), Vector2i(x1 + 1, z0 - 1), Vector2i(x0 - 1, z1 + 1), Vector2i(x1 + 1, z1 + 1)]:
		for h in range(-6, _plate + 1):  # outer corner of the proud corner posts / plinth (or timber stilt piling)
			var use_stone := h <= _plinth and not stilt_foundation
			vol.set_voxel(c.x, y0 + h, c.y, _ashlar(c.x, y0 + h, c.y) if use_stone else _timber(c.x, y0 + h, c.y, true))
	if _up_h > 0:
		_upper_storey()

	if not no_roof:
		_gable(x0, -1, plan.gable_window.west)
		_gable(x1, 1, plan.gable_window.east)
		if _tiled:
			_roof_tiled()
		else:
			_roof()
		for d: Dictionary in plan.dormers:
			_dormer(d)
	else:
		_flat_cavern_deck()
	if not plan.lean_to.is_empty():
		_lean_to()
	if not plan.wing.is_empty():
		_wing()
	if plan.chimney.side != &"":
		if plan.chimney.get("style", &"gable") == &"ridge":
			_chimney_ridge()
		else:
			_chimney()
	if not plan.porch.is_empty():
		_porch()
	_door_dressing()
	if _v2:
		_v2_openings()
		if _up_h > 0 and not no_roof:
			_seal_eaves()
		if auto_interior:
			CottageInterior.new(self).build()


# ---------- helpers ----------

func _fill(a: Vector3i, b: Vector3i, f: Callable) -> void:
	for y in range(a.y, b.y + 1):
		for z in range(a.z, b.z + 1):
			for x in range(a.x, b.x + 1):
				vol.set_voxel(x, y, z, f.call(x, y, z))


# Timber with grain along its length: vertical members streak vertically, horizontal ones horizontally.
func _timber(x: int, y: int, z: int, vertical: bool) -> int:
	var g: Array = pal.groups[_m.timber]
	var n := VoxelVolume.hash3(x, (y / 5) if vertical else y, z) if vertical else VoxelVolume.hash3(x / 5, y, z / 5)
	return g[mini(g.size() - 1, 0 if n > 0.75 else (2 if n < 0.12 else 1))]


func _ashlar(x: int, y: int, z: int) -> int:
	return _stone(x, y, z, _m.plinth, plan.masonry)


## Masonry in a bond: ashlar (the reference), brick, flint, or rubble (Masonry ops).
func _stone(x: int, y: int, z: int, group: StringName, bond: StringName) -> int:
	match bond:
		&"brick": return Masonry.brick(pal, x, y, z, group)
		&"flint": return Masonry.flint(pal, x, y, z, group)
		&"rubble": return Masonry.rubble(pal, x, y, z, group)
	return Masonry.ashlar(pal, x, y, z, group)


## The chimney's masonry (defaults to the plinth's).
func _chim(x: int, y: int, z: int) -> int:
	var c: Dictionary = plan.chimney
	if not c.has("material") or not pal.groups.has(c.material):
		return _ashlar(x, y, z)
	return _stone(x, y, z, c.material, c.get("bond", &"ashlar"))


func _plaster(x: int, y: int, z: int) -> int:
	if wall_infill_mode == &"stone":
		return _ashlar(x, y, z)
	if wall_infill_mode == &"log":
		var g: Array = pal.groups[_m.plaster]
		var row := posmod(y, 4)
		if row == 0:
			return g[g.size() - 1]
		var seg := floori((x + z) / 8.0)
		var n := VoxelVolume.hash3(seg, floori(y / 4.0), 19)
		return g[mini(g.size() - 1, int(n * (g.size() - 1)))]
	if wall_infill_mode == &"plank":
		var g: Array = pal.groups[_m.plaster]
		var board := posmod(x + z, 4)
		if board == 0:
			return g[g.size() - 1]
		return g[int(VoxelVolume.hash3(floori((x + z) / 4.0), y / 6, 17) * (g.size() - 1))]
	return pal.ppick(_m.plaster, x, y, z, 8.0)


func _flat_cavern_deck() -> void:
	# Underdeep / goblin_warren dug-in roof: rugged mismatched rubble-rock slab, heavy rough cross-timbers,
	# low uneven rubble lip, and crude timber corner spikes (no tidy medieval castle battlements!).
	for z in range(rz0 - 2, rz1 + 3):
		for x in range(x0 - 2, x1 + 3):
			var edge := x <= x0 - 1 or x >= x1 + 1 or z <= rz0 - 1 or z >= rz1 + 1
			var beam := posmod(x - x0, _bay / 2) <= 1 or posmod(z - rz0, _bay) <= 1
			vol.set_voxel(x, wall_top + 1, z, _timber(x, wall_top + 1, z, false) if beam else _ashlar(x, wall_top + 1, z))
			vol.set_voxel(x, wall_top + 2, z, _ashlar(x, wall_top + 2, z))
			if not edge and VoxelVolume.hash3(x / 2, 13, z / 2) > 0.62:
				vol.set_voxel(x, wall_top + 3, z, _ashlar(x, wall_top + 3, z))  # uneven cavern stone cap
			if edge:
				var h_lip := 3 + int(VoxelVolume.hash3(x / 3, 7, z / 3) * 2.4)
				for ky in range(3, h_lip + 1):
					vol.set_voxel(x, wall_top + ky, z, _ashlar(x, wall_top + ky, z))
	# Crude goblin timber corner horn-spikes & iron strapping on the 4 roof corners
	for c: Vector2i in [Vector2i(x0 - 1, rz0 - 1), Vector2i(x1 + 1, rz0 - 1), Vector2i(x0 - 1, rz1 + 1), Vector2i(x1 + 1, rz1 + 1)]:
		for ky in range(3, 9):
			vol.set_voxel(c.x, wall_top + ky, c.y, _timber(c.x, wall_top + ky, c.y, true) if ky < 8 else pal.groups[_m.iron][0])
	anchors[&"apex"] = wall_top + 8


func _roof_top(z: int) -> int:
	var k := mini(z - (rz0 - _eave), (rz1 + _eave) - z)
	return wall_top - 3 + (k if _pitch == 1.0 else int(k * _pitch))


func _post_at(u: int, length: int) -> bool:
	return u <= 1 or u >= length - 1 or posmod(u, _bay) <= 1


# ---------- walls ----------

func _wall(origin: Vector3i, along: Vector3i, out: Vector3i, length: int, bays: Array) -> void:
	var at := func(u: int, h: int, d: int) -> Vector3i: return origin + along * u + Vector3i(0, h, 0) + out * d
	for u in range(0, length + 1):
		var bay := clampi((u - 2) / _bay, 0, bays.size() - 1)
		var a := bay * _bay + 2
		var b := a + _bay - 3
		var kind: String = bays[bay]
		for h in range(-6, _plate + 1):
			var p: Vector3i = at.call(u, h, 0)
			var q: Vector3i = at.call(u, h, 1)
			if h <= _plinth:
				if stilt_foundation:
					if h <= 4:
						if _post_at(u, length):
							var t := _timber(p.x, p.y, p.z, true)
							vol.set_voxel(p.x, p.y, p.z, t)
							vol.set_voxel(q.x, q.y, q.z, t)
					elif h <= 6:
						if not (_v2 and kind in ["door", "loading_door", "open_bay"] and h >= 7 and u >= a and u <= b):
							var t := _timber(p.x, p.y, p.z, false)
							vol.set_voxel(p.x, p.y, p.z, t)
							vol.set_voxel(q.x, q.y, q.z, t)
					continue
				if _v2 and kind in ["door", "loading_door", "open_bay"] and h >= 7 and u >= a and u <= b:
					continue
				if _v2 or not (kind == "door" and h >= 5 and u >= a and u <= b):
					vol.set_voxel(p.x, p.y, p.z, _ashlar(p.x, p.y, p.z))
					vol.set_voxel(q.x, q.y, q.z, _ashlar(q.x, q.y, q.z))
				continue
			var cell := _wall_cell(u, h, a, b, length, kind)
			match cell:
				"timber", "timber_v":
					var t := _timber(p.x, p.y, p.z, cell == "timber_v")
					vol.set_voxel(p.x, p.y, p.z, t)
					vol.set_voxel(q.x, q.y, q.z, t)
				"jamb":  # thin frame flush with the plaster
					vol.set_voxel(p.x, p.y, p.z, _timber(p.x, p.y, p.z, true))
				"glass", "stained":
					var gid := _stained_pane(u - a, h) if cell == "stained" else _pane(u - a, h)
					if _v2:   # v2: glazed in the wall plane, so the room's first column stays clear
						vol.set_voxel(p.x, p.y, p.z, gid)
					else:
						vol.set_voxel(p.x, p.y, p.z, 0)
						var r: Vector3i = at.call(u, h, -1)
						vol.set_voxel(r.x, r.y, r.z, gid)
				"door", "open":
					vol.set_voxel(p.x, p.y, p.z, 0)
					vol.set_voxel(q.x, q.y, q.z, 0)
					var r: Vector3i = at.call(u, h, -1)
					vol.set_voxel(r.x, r.y, r.z, 0 if (_v2 or cell == "open") else _door_plank(u - a, h))
				"louver":
					vol.set_voxel(p.x, p.y, p.z, pal.groups[&"dark"][0] if posmod(h, 3) == 0 else _timber(p.x, p.y, p.z, false))
				"slit_bar":
					vol.set_voxel(p.x, p.y, p.z, pal.groups[_m.iron][0] if posmod(u - a, 3) == 1 else pal.groups[&"dark"][0])
				"arch_ring":
					var st_id := _ashlar(p.x, p.y, p.z)
					vol.set_voxel(p.x, p.y, p.z, st_id)
					vol.set_voxel(q.x, q.y, q.z, st_id)
				_:
					vol.set_voxel(p.x, p.y, p.z, _plaster(p.x, p.y, p.z))
		if kind == "window" and u == (a + b) / 2:  # lit-window light source, just outside the glass
			if not anchors.has(&"windows"):
				anchors[&"windows"] = []
			anchors[&"windows"].append([at.call(u, 16 + _win_lo - 12, 6), out])
		if plan.flower_boxes and not window_slit_mode and kind == "window" and u >= a - 1 and u <= b + 1:  # projecting sill + flower box
			for d: int in [1, 2]:
				var s: Vector3i = at.call(u, _win_lo - 1, d)
				vol.set_voxel(s.x, s.y, s.z, _timber(s.x, s.y, s.z, false))
			if u >= a and u <= b:
				for d in range(1, 4):
					for h: int in [_win_lo, _win_lo + 1]:
						var f: Vector3i = at.call(u, h, d)
						var edge: bool = d == 3 or u == a or u == b or h == _win_lo
						vol.set_voxel(f.x, f.y, f.z, pal.pick(_m.box, f.x, h, f.z) if edge else pal.groups[_m.soil][1])
				var top: Vector3i = at.call(u, _win_lo + 2, 2)
				var hv := VoxelVolume.hash3(top.x, 3, top.z)
				if hv > 0.25:
					vol.set_voxel(top.x, top.y, top.z, pal.pick(_m.flower, top.x, 0, top.z) if hv > 0.62 else pal.pick(_m.leaf, top.x, 1, top.z))
				if hv > 0.8:
					var t2: Vector3i = at.call(u, _win_lo + 3, 2)
					vol.set_voxel(t2.x, t2.y, t2.z, pal.pick(_m.leaf, t2.x, 2, t2.z))
		elif (not plan.flower_boxes or window_slit_mode) and kind == "window" and not window_slit_mode and u >= a - 1 and u <= b + 1:  # sill only
			for d: int in [1, 2]:
				var s: Vector3i = at.call(u, _win_lo - 1, d)
				vol.set_voxel(s.x, s.y, s.z, _timber(s.x, s.y, s.z, false))


func _wall_cell(u: int, h: int, a: int, b: int, length: int, kind: String) -> String:
	if _post_at(u, length):
		return "timber_v"
	if h <= _plinth + 2 and not (kind in ["door", "loading_door", "open_bay"]):
		return "timber"                                  # sill beam
	if kind in ["door", "loading_door", "open_bay"] and h <= 6:
		return "timber"                                  # threshold (only on plinths lower than the floor)
	if h >= _plate - 1:
		return "timber"                                  # wall plate
	var c := (_bay - 2) / 2 - 1 + a                      # central stud pair: bay-local u 6, 7 at BAY 16
	match kind:
		"door":
			if h >= _door_top + 1 and h <= _door_top + 2:
				return "timber"                          # door head
			if h <= _door_top:
				return "jamb" if (u == a or u == b) else "door"
			return "timber_v" if (u == c or u == c + 1) else "plaster"
		"loading_door":
			if h >= _door_top + 1 and h <= _door_top + 2:
				return "timber"
			if h <= _door_top:
				return "open"
			return "timber_v" if (u == c or u == c + 1) else "plaster"
		"open_bay":
			if h <= _plate - 2:
				# Knee braces in top corners of open bay (STYLE_RULES R2.4)
				if h >= _plate - 7 and ((u - a) + (_plate - 2 - h) < 5 or (b - u) + (_plate - 2 - h) < 5):
					return "timber"
				return "open"
		"shopfront":
			if window_slit_mode:
				if h >= _win_lo + 1 and h <= _win_hi - 1 and u >= a + 3 and u <= b - 3:
					return "slit_bar"
			elif h >= _win_lo - 2 and h <= _win_hi + 2:
				var m := (b - a - 1) / 2
				return "timber_v" if u == a + m else "glass"
		"arched":
			var mid := (a + b) * 0.5
			var rad := (b - a) * 0.42
			var top_arch := _plate - 17
			if h >= _win_lo - 2 and h <= top_arch + int(ceilf(rad)) + 2:
				var dist_a := Vector2(u - mid, (h - top_arch) * 1.05).length()
				var in_opening := (h <= top_arch and absi(u - int(mid)) <= int(rad)) or (h > top_arch and dist_a <= rad)
				if in_opening:
					return "timber_v" if u == int(mid) else "stained"
				if h > top_arch - 1 and dist_a > rad and dist_a <= rad + 1.5:
					return "arch_ring"
			return "plaster"
		"vent_slit":
			if h >= _win_lo and h <= _win_hi and u >= a + 3 and u <= b - 3:
				return "louver"
		"window":
			if window_slit_mode:
				if h >= _win_lo + 2 and h <= _win_hi - 2 and u >= a + 4 and u <= b - 4:
					return "slit_bar"
			elif h >= _win_lo and h <= _win_hi:
				var m := (b - a - 1) / 3                 # 4 at BAY 16: mullions at bay-local u 4 and 9
				return "timber_v" if (u == a + m or u == b - m) else "glass"  # three lights, two mullions
	if h == _rail or h == _rail + 1:
		return "timber"                                  # mid rail
	if h >= _rail + 2:
		return "timber_v" if (u == c or u == c + 1) else "plaster"
	if kind == "brace_l" or kind == "brace_r":
		var t := (h - 9) / _brace
		var bu := a + roundi(t * (b - a - 1)) if kind == "brace_l" else b - 1 - roundi(t * (b - a - 1))
		if u == bu or u == bu + 1:
			return "timber"
	return "plaster"


func _stained_pane(lu: int, h: int) -> int:
	# Lancet diamond-quarry leadwork with restrained jewel medallions (non-glow shaded glass!).
	if posmod(lu + h, 5) == 0 or posmod(lu - h, 5) == 0:
		return pal.groups[_m.lead][0]
	if pal.groups.has(&"stained"):
		var st: Array = pal.groups[&"stained"]
		# Subtle amber border quarries around rich central jewel medallions
		if lu <= 1 or lu >= 11 or posmod(h, 9) == 0:
			return st[mini(2, st.size() - 1)]
		return st[posmod((lu / 3) + (h / 6), st.size())]
	return _pane(lu, h)


# Leaded glazing: diamond quarries in lead cames.
func _pane(lu: int, h: int) -> int:
	if posmod(lu + h, 4) == 0 or posmod(lu - h, 4) == 0:
		return pal.groups[_m.lead][0]
	var pg: Array = pal.groups[_m.pane]
	return pg[mini(pg.size() - 1, posmod(lu + h, 8) / 4)]


func _door_plank(lu: int, h: int) -> int:
	if (h >= 12 and h <= 13 or h >= 27 and h <= 28) and lu <= 9:
		return pal.groups[_m.iron][0]                    # strap hinges
	if lu == 10 and h == 20:
		return pal.groups[_m.iron][1]                    # ring pull
	var plank := (lu - 1) / 3
	var g: Array = pal.groups[_m.door]
	if (lu - 1) % 3 == 2:
		return g[1]                                      # plank joint
	return g[mini(g.size() - 1, [0, 2, 0, 2][plank % 4])]


# ---------- gables + roof ----------

func _gable(gx: int, out: int, window: bool) -> void:
	var zc := (rz0 + rz1) / 2.0
	var wlo: int = plan.gable_window.lo
	var whi: int = wlo + plan.gable_window.width - 1
	var wm: int = wlo + (plan.gable_window.width - 2) / 2    # mullion pair (u 24, 25 in the reference)
	for z in range(rz0, rz1 + 1):
		var u := z - rz0
		var under := _roof_top(z) - _thatch  # first voxel below the thatch
		for y in range(wall_top + 1, under + 1):
			var hg := y - wall_top
			var cell := "plaster"
			if y >= under - 1:
				cell = "timber"                           # raking rafter along the roof line
			elif hg == 14 or hg == 15:
				cell = "timber"                           # collar beam
			elif absf(z + 0.5 - zc) <= 1.0 and hg > 15:
				cell = "timber_v"                         # king post
			elif hg <= 13 and (posmod(u - _jn, _bay) <= 1):
				cell = "timber_v"                         # studs continue the posts below
			elif window and hg >= 4 and hg <= 11 and u >= wlo and u <= whi:
				cell = "timber_v" if (u == wm or u == wm + 1) else "glass"
			elif window and hg == 12 and u >= wlo and u <= whi:
				cell = "timber"                           # gable window head
			var p := Vector3i(gx, y, z)
			var q := Vector3i(gx + out, y, z)
			match cell:
				"timber", "timber_v":
					var t := _timber(gx, y, z, cell == "timber_v")
					vol.set_voxel(p.x, p.y, p.z, t)
					vol.set_voxel(q.x, q.y, q.z, t)
				"glass":
					if window_slit_mode:
						vol.set_voxel(p.x, p.y, p.z, pal.groups[_m.iron][0] if posmod(u - wlo, 3) == 1 else pal.groups[&"dark"][0])
					else:
						vol.set_voxel(p.x, p.y, p.z, _pane(u - wlo, hg) if _v2 else 0)
						if not _v2:
							vol.set_voxel(gx - out, y, z, _pane(u - wlo, hg))
				_:
					vol.set_voxel(p.x, p.y, p.z, _plaster(gx, y, z))
		if window and u >= wlo - 1 and u <= whi + 1:  # gable window sill
			for d: int in [1, 2]:
				vol.set_voxel(gx + out * d, wall_top + 3, z, _timber(gx, wall_top + 3, z, false))


func _roof() -> void:
	var zc := (rz0 + rz1) / 2.0
	var g: Array = pal.groups[_m.thatch]
	for z in range(rz0 - _eave, rz1 + _eave + 1):
		var k := mini(z - (rz0 - _eave), (rz1 + _eave) - z)
		var top := _roof_top(z)
		for x in range(x0 - _verge, x1 + _verge + 1):
			var verge := x == x0 - _verge or x == x1 + _verge
			for t in range(0, _thatch + (1 if verge else 0)):
				var y := top - t
				var id: int
				if k == 0:
					id = g[0] if t < _thatch - 1 else g[1]   # fresh-cut eave lip
				elif verge:
					id = g[2]                               # rolled verge edge
				else:
					# Courses parallel to the eaves: a darker line every 5 steps, soft patches between.
					var course := posmod(k, 5) == 0 and t == 0
					var n := VoxelVolume.value_noise(x / 9.0, k / 3.0, 17) * 0.75 + VoxelVolume.hash3(x, y, z) * 0.35
					id = g[3] if course else g[mini(2, int(n * 3.0))]
				vol.set_voxel(x, y, z, id)
		# Rafters under the eave overhang, one under every post and stud line.
		if z < rz0 or z > rz1:
			for x in range(x0, x1 + 1):
				if posmod(x - x0, _bay / 2) <= 1:
					vol.set_voxel(x, top - _thatch, z, _timber(x, top, z, false))
		# Barge boards under the verges.
		for x: int in [x0 - _verge + 1, x1 + _verge - 1]:
			for t: int in [_thatch, _thatch + 1]:
				vol.set_voxel(x, top - t, z, _timber(x, top - t, z, false))
	# Ridge: a raised, darker cap with a scalloped lower edge and crossed hazel liggers.
	var apex := _roof_top(int(zc))
	var lig_id: int = pal.groups[_m.ligger][0]
	for z in range(rz0 - _eave, rz1 + _eave + 1):
		var dz := absf(z + 0.5 - (zc + 0.5))
		if dz > 7.0:
			continue
		var top := _roof_top(z)
		for x in range(x0 - _verge, x1 + _verge + 1):
			var scallop := posmod(x - x0, 6) < 3
			if dz > 5.0 and not scallop:
				continue
			var lift := 1 if dz > 2.0 else 2
			for y in range(top + 1, top + lift + 1):
				var lig := (dz >= 3.0 and dz <= 4.0) or (posmod(x + int(dz), 6) == 0 and dz < 3.0)
				vol.set_voxel(x, y, z, lig_id if lig and y == top + lift else pal.pick(_m.ridge, x, y, z))
	anchors[&"apex"] = apex


func _chimney() -> void:
	# External stone stack on a gable: wide breast, weathered shoulders, slim flue above the ridge.
	# East (reference) grows +x from x1 + 2; west mirrors it about the footprint.
	var c: Dictionary = plan.chimney
	var east: bool = c.side == &"east"
	var zc := (rz0 + rz1) / 2
	var sh: int = c.shoulder
	if no_roof:
		# For flat-deck subterranean structures, chimney stack rises 8 vox above wall_top.
		var top_u := wall_top + 10
		for y in range(y0 - 6, top_u + 1):
			var h := y - y0
			var half: int = c.breast_half if h < sh else c.stack_half
			var depth: int = c.breast_depth if h < sh else c.stack_depth
			for z in range(zc - half, zc + half + 2):
				for i in range(0, depth):
					var x := x1 + 2 + i if east else x0 - 2 - i
					var flue := y >= top_u - 3 and z >= zc - 1 and z <= zc + 2 and i >= 1 and i <= 2
					vol.set_voxel(x, y, z, 0 if flue else _chim(x, y, z))
		anchors[&"chimney"] = Vector3i(x1 + 4 if east else x0 - 4, top_u + 1, zc)
		return
	var apex := _roof_top(zc) + 2
	var top: int = apex + c.above_apex
	for y in range(y0 - 6, top + 1):
		var h := y - y0
		var half: int
		var depth: int
		if h < sh:
			half = c.breast_half; depth = c.breast_depth
		elif h < sh + 6:
			var s := h - sh
			half = c.breast_half - s / 2; depth = c.breast_depth - s / 2
		else:
			half = c.stack_half; depth = c.stack_depth
		if y >= top - 2:
			half += 1; depth += 1                        # corbelled cap
		for z in range(zc - half, zc + half + 2):
			for i in range(0, depth):
				var x := x1 + 2 + i if east else x0 - 2 - i
				var flue := y >= top - 3 and z >= zc - 1 and z <= zc + 2 and i >= 1 and i <= 2
				vol.set_voxel(x, y, z, 0 if flue else _chim(x, y, z))
		# Clear thatch where the stack passes through the verge.
		if h >= sh + 6:
			for z in range(zc - half, zc + half + 2):
				for i in range(0, 2):
					var x := x1 + i if east else x0 - i
					if y > wall_top:
						vol.set_voxel(x, y, z, _chim(x, y, z))
	anchors[&"chimney"] = Vector3i(x1 + 4 if east else x0 - 4, top + 1, zc)
	if c.get("pots", 0) > 0:
		_pots(x1 + 3 if east else x0 - 4, zc, top, c.pots)


const V2_STEP_GOING := 6     # v2 front steps: each tread this deep (SCALE.md D3)


## How far the front steps run out from the wall (the reference plan's own depth; v2: two deep treads).
func _steps_depth() -> int:
	return 2 * V2_STEP_GOING if _v2 else int(plan.entrance.get("steps_depth", 4))


func _door_dressing() -> void:
	# The front door's bay (from the facade tokens): stone steps, and a lantern on a door post.
	var bay := plan.door_bay()
	if bay < 0:
		bay = (plan.facade.south as Array).find("loading_door")
	if bay < 0:
		return
	var a := x0 + bay * _bay + 2
	var b := a + _bay - 3
	var e: Dictionary = plan.entrance
	if e.steps:
		var depth := _steps_depth()
		# Reference: a 2-deep lower step (rise 4 from the ground line) under the threshold slab (rise 3).
		# v2 (SCALE.md D3): the same rises on treads the capsule can stand on (going >= 5, radius 4.5):
		# a 6-deep top step at the threshold and a 6-deep bottom step, 12 in all (0.75 m).
		var lower := V2_STEP_GOING if _v2 else 2
		for x in range(a - 1, b + 2):
			for z in range(z1 + 1, z1 + depth + 1):
				for y in range(y0 - 6, y0 + 7):
					var step := y <= y0 + 6 - (3 if z >= z1 + depth - lower + 1 else 0)
					if step:
						vol.set_voxel(x, y, z, _ashlar(x, y, z))
	if not e.lamp or not plan.porch.is_empty():         # a porch hangs its own lantern
		return
	var right: bool = e.lamp_side > 0
	if not plan.wing.is_empty():                        # never on the post the wing swallows
		var wl: int = int(plan.wing.bays) * _bay
		var wx0 := x0 if plan.wing.side == &"west" else x1 - wl
		var lx0 := b + 2 if right else a - 3
		if lx0 >= wx0 - 1 and lx0 <= wx0 + wl + 1:
			right = not right
	var lx := b + 2 if right else a - 3                # the door post: right-hand (reference) or left-hand
	var ox := 1 if right else -1                       # the lamp hangs outward from the post
	var iron: Array = pal.groups[_m.iron]
	var ly := y0 + _dy
	vol.set_voxel(lx, ly + 31, z1 + 1, iron[0])
	vol.set_voxel(lx, ly + 31, z1 + 2, iron[0])
	vol.set_voxel(lx, ly + 31, z1 + 3, iron[0])
	for y in range(ly + 25, ly + 31):
		for z: int in [z1 + 3, z1 + 4]:
			for x: int in [lx, lx + ox]:
				var cap := y == ly + 25 or y == ly + 30
				vol.set_voxel(x, y, z, iron[1] if cap else pal.groups[_m.lamp][0])
	anchors[&"lamp"] = Vector3i(lx, ly + 27, z1 + 4)


# ================= v2 forms (generated plans only; the reference plan never reaches these) =================

const _X := Vector3i(1, 0, 0)
const _Z := Vector3i(0, 0, 1)


# ---------- upper storey ----------

## The upper storey: a floor band of girts (and joist ends under a jetty), the floor, four framed walls on
## their own sill beams, proud corner posts. Full storeys (h >= 20) take window/close/brace/plain tokens;
## knee walls (1.5 storeys) are studs and braces under the eaves.
func _upper_storey() -> void:
	var f: Dictionary = plan.upper.facade
	_floor_band(Vector3i(x0, 0, z1), _X, _Z, x1 - x0, _js)
	_floor_band(Vector3i(x0, 0, z0), _X, -_Z, x1 - x0, _jn)
	_floor_band(Vector3i(x0, 0, rz0), _Z, -_X, rz1 - rz0, 0)
	_floor_band(Vector3i(x1, 0, rz0), _Z, _X, rz1 - rz0, 0)
	for z in range(rz0 + 1, rz1):
		for x in range(x0 + 1, x1):
			vol.set_voxel(x, y0 + _plate + 2, z, pal.pick(_m.floor, x, 1, z / 3))
	_upper_wall(Vector3i(x0, 0, rz1), _X, _Z, x1 - x0, f.south, 0)
	_upper_wall(Vector3i(x0, 0, rz0), _X, -_Z, x1 - x0, f.north, 0)
	_upper_wall(Vector3i(x0, 0, rz0), _Z, -_X, rz1 - rz0, f.west, _jn)
	_upper_wall(Vector3i(x1, 0, rz0), _Z, _X, rz1 - rz0, f.east, _jn)
	for c: Vector2i in [Vector2i(x0 - 1, rz0 - 1), Vector2i(x1 + 1, rz0 - 1), Vector2i(x0 - 1, rz1 + 1), Vector2i(x1 + 1, rz1 + 1)]:
		for h in range(0, _up_h + 1):
			vol.set_voxel(c.x, _y_up + h, c.y, _timber(c.x, _y_up + h, c.y, true))


## Two voxels between the ground plate and the upper sill: a girt in the wall plane, or (jetty > 0) joists
## every half bay running out under the oversailing wall with floorboards between them.
func _floor_band(origin: Vector3i, along: Vector3i, out: Vector3i, length: int, jetty: int) -> void:
	for u in range(0, length + 1):
		var joist := jetty > 0 and posmod(u, _bay / 2) <= 1
		for hh: int in [1, 2]:
			var y := y0 + _plate + hh
			for d in range(0, (jetty + 2) if joist else 2):
				var p := origin + along * u + out * d
				vol.set_voxel(p.x, y, p.z, _timber(p.x, y, p.z, false))
			if jetty > 0 and not joist and hh == 2:
				for d in range(2, jetty + 2):
					var p := origin + along * u + out * d
					vol.set_voxel(p.x, y, p.z, pal.pick(_m.floor, p.x, 1, p.z))


func _upper_wall(origin: Vector3i, along: Vector3i, out: Vector3i, length: int, bays: Array, off: int) -> void:
	var n := bays.size()
	var at := func(u: int, h: int, d: int) -> Vector3i: return origin + along * u + Vector3i(0, _y_up + h, 0) + out * d
	var full := _up_h >= 20 and not _knee
	for u in range(0, length + 1):
		var bay := clampi((u - off - 2) / _bay, 0, n - 1) if u - off - 2 >= 0 else 0
		var a := 2 if bay == 0 else off + bay * _bay + 2
		var b := length - 2 if bay == n - 1 else off + bay * _bay + _bay - 1
		var kind: String = bays[bay]
		for h in range(0, _up_h + 1):
			var p: Vector3i = at.call(u, h, 0)
			var q: Vector3i = at.call(u, h, 1)
			var ucell := _upper_cell(u, h, a, b, length, kind, off, n)
			match ucell:
				"timber", "timber_v":
					var t := _timber(p.x, p.y, p.z, ucell == "timber_v")
					vol.set_voxel(p.x, p.y, p.z, t)
					vol.set_voxel(q.x, q.y, q.z, t)
				"jamb":
					vol.set_voxel(p.x, p.y, p.z, _timber(p.x, p.y, p.z, true))
				"louver":
					vol.set_voxel(p.x, p.y, p.z, pal.groups[&"dark"][0] if posmod(h, 3) == 0 else _timber(p.x, p.y, p.z, false))
				"slit_bar":
					vol.set_voxel(p.x, p.y, p.z, pal.groups[_m.iron][0] if posmod(u - a, 3) == 1 else pal.groups[&"dark"][0])
				"loft_door":
					var ld := u - a
					var seam := ld == (b - a) / 2
					var hinge := (h == 7 or h == 8 or h == 22 or h == 23) and (ld <= 4 or ld >= (b - a) - 4)
					if hinge or seam:
						vol.set_voxel(p.x, p.y, p.z, pal.groups[_m.iron][0] if hinge else pal.groups[&"dark"][0])
					else:
						vol.set_voxel(p.x, p.y, p.z, _door_plank(ld, h + 6))
				"glass":
					if _v2:   # v2: glazed in the wall plane, so the room's first column stays clear
						vol.set_voxel(p.x, p.y, p.z, _pane(u - a, h))
					else:
						vol.set_voxel(p.x, p.y, p.z, 0)
						var r: Vector3i = at.call(u, h, -1)
						vol.set_voxel(r.x, r.y, r.z, _pane(u - a, h))
				_:
					vol.set_voxel(p.x, p.y, p.z, _plaster(p.x, p.y, p.z))
		if full and kind == "loading_door" and u >= a - 1 and u <= b + 1:
			# Projecting timber loading-bay threshold sill & open shutter cleats on 2F!
			for d: int in [1, 2]:
				var s: Vector3i = at.call(u, 2, d)
				vol.set_voxel(s.x, s.y, s.z, _timber(s.x, s.y, s.z, false))
		if full and kind == "window" and not window_slit_mode and u == (a + b) / 2:
			if not anchors.has(&"windows"):
				anchors[&"windows"] = []
			anchors[&"windows"].append([at.call(u, 9 + _uwin_lo - 4, 6), out])
		if full and kind == "window" and not window_slit_mode and u >= a - 1 and u <= b + 1:   # projecting sill under the lights
			for d: int in [1, 2]:
				var s: Vector3i = at.call(u, _uwin_lo - 1, d)
				vol.set_voxel(s.x, s.y, s.z, _timber(s.x, s.y, s.z, false))


func _upper_post(u: int, length: int, off: int, n: int) -> bool:
	if u <= 1 or u >= length - 1:
		return true
	var g := u - off
	return g >= _bay and g <= (n - 1) * _bay + 1 and posmod(g, _bay) <= 1


func _upper_cell(u: int, h: int, a: int, b: int, length: int, kind: String, off: int, n: int) -> String:
	if _upper_post(u, length, off, n):
		return "timber_v"
	if h <= 1 or h >= _up_h - 1:
		return "timber"                                  # sill beam (bressumer) / wall plate
	var c := (a + b) / 2                                 # central stud pair (bay-local 6, 7 at bay 16)
	if _up_h < 20 or _knee:                              # knee wall
		if kind == "brace_l" or kind == "brace_r":
			var t := (h - 2) / float(maxi(1, _up_h - 4))
			var bu := a + roundi(t * (b - a - 1)) if kind == "brace_l" else b - 1 - roundi(t * (b - a - 1))
			if u == bu or u == bu + 1:
				return "timber"
		return "timber_v" if (u == c or u == c + 1) else "plaster"
	if h == _urail or h == _urail + 1:
		return "timber"                                  # mid rail (window heads)
	match kind:
		"loading_door":
			if h == _urail + 4 or h == _urail + 5:
				return "timber"                          # loft loading-door lintel
			if h >= 3 and h <= _urail + 3:
				return "jamb" if (u == a or u == b) else "loft_door"
			return "timber_v" if (u == c or u == c + 1) else "plaster"
		"vent_slit":
			if h >= _uwin_lo and h <= _uwin_hi and u >= a + 3 and u <= b - 3:
				return "louver"
		"window":
			if window_slit_mode:
				if h >= _uwin_lo + 1 and h <= _uwin_hi - 1 and u >= a + 4 and u <= b - 4:
					return "slit_bar"
			elif h >= _uwin_lo and h <= _uwin_hi:
				var m := (b - a - 1) / 3
				return "timber_v" if (u == a + m or u == b - m) else "glass"
		"close":
			return "timber_v" if posmod(u - a, 3) == 1 else "plaster"   # close studding
		"brace_l", "brace_r":
			if h <= _urail - 1:
				var t := (h - 2) / float(_urail - 3)
				var bu := a + roundi(t * (b - a - 1)) if kind == "brace_l" else b - 1 - roundi(t * (b - a - 1))
				if u == bu or u == bu + 1:
					return "timber"
	if h >= _urail + 2:
		return "timber_v" if (u == c or u == c + 1) else "plaster"
	return "plaster"


# ---------- coverings other than thatch ----------

## One voxel of a shingle, slate or tile covering. Shades: [mid, darker, lighter, darkest]. Courses of 3
## steps up the slope with the butt edge in shadow (J3), pieces staggered course to course, each piece its
## own tone (J4); tiles show the gap between pegs. `along` runs along the courses.
func _cover(along: int, k: int, t: int, edge: bool) -> int:
	var g: Array = pal.groups[_m.thatch]
	if t > 0:
		return g[1]
	if k == 0 or edge:
		return g[3]
	var style: StringName = plan.roof.style
	var w := 4 if style == &"slate" else 3
	var course := k / 3
	var shift := posmod(course, 2) * (w / 2 + 1)
	if posmod(k, 3) == 0:
		return g[3]
	if style == &"tile" and posmod(along + shift, w) == 0:
		return g[1]
	var n := VoxelVolume.hash3(floori((along + shift) / float(w)), course, 23)
	return g[0] if n < 0.5 else (g[1] if n < 0.8 else g[2])


## A covering voxel for the secondary roofs (dormer, wing, porch, lean-to) in the main roof's material.
func _roof_id(x: int, y: int, z: int, along: int, k: int, t: int, th: int, edge: bool) -> int:
	if _tiled:
		return _cover(along, k, t, edge)
	var g: Array = pal.groups[_m.thatch]
	var gm := g.size() - 1
	if k == 0:
		return g[0] if t < th - 1 else g[mini(1, gm)]
	if edge:
		return g[mini(2, gm)]
	var n := VoxelVolume.value_noise(along / 9.0, k / 3.0, 17) * 0.75 + VoxelVolume.hash3(x, y, z) * 0.35
	return g[mini(3, gm)] if (posmod(k, 5) == 0 and t == 0) else g[mini(gm, mini(2, int(n * 3.0)))]


func _roof_tiled() -> void:
	var zc := (rz0 + rz1) / 2.0
	for z in range(rz0 - _eave, rz1 + _eave + 1):
		var k := mini(z - (rz0 - _eave), (rz1 + _eave) - z)
		var top := _roof_top(z)
		for x in range(x0 - _verge, x1 + _verge + 1):
			var verge := x == x0 - _verge or x == x1 + _verge
			for t in range(0, _thatch + (1 if verge else 0)):
				vol.set_voxel(x, top - t, z, _cover(x, k, t, verge))
		if z < rz0 or z > rz1:
			for x in range(x0, x1 + 1):
				if posmod(x - x0, _bay / 2) <= 1:
					vol.set_voxel(x, top - _thatch, z, _timber(x, top, z, false))
		for x: int in [x0 - _verge + 1, x1 + _verge - 1]:
			for t: int in [_thatch, _thatch + 1]:
				vol.set_voxel(x, top - t, z, _timber(x, top - t, z, false))
	# Ridge: a rolled ridge along the apex, jointed every 4 (slate: a dark roll; tile: ridge tiles;
	# shingle: a capping board).
	var apex := _roof_top(int(zc))
	var rg: Array = pal.groups[_m.ridge]
	for z in range(rz0 - _eave, rz1 + _eave + 1):
		if absf(z + 0.5 - (zc + 0.5)) > 1.5:
			continue
		var top := _roof_top(z)
		for x in range(x0 - _verge, x1 + _verge + 1):
			vol.set_voxel(x, top + 1, z, rg[rg.size() - 1] if posmod(x - x0, 4) == 0 else pal.pick(_m.ridge, x, top + 1, z))
	anchors[&"apex"] = apex


# ---------- gables across x (wing, porch) ----------

## A framed gable triangle in the plane z = gz between posts xa..xb, from base_y up to the roof given by
## `top_of(x)` (covering top) minus `th`: raking rafters, a collar, a king post, studs on the bay grid and an
## optional small window on the centre line.
func _gable_x(gz: int, out: int, xa: int, xb: int, base_y: int, top_of: Callable, th: int, window: bool) -> void:
	var xc := (xa + xb) / 2.0
	for x in range(xa, xb + 1):
		var u := x - xa
		var under: int = top_of.call(x) - th
		for y in range(base_y + 1, under + 1):
			var hg := y - base_y
			var cell := "plaster"
			if y >= under - 1:
				cell = "timber"
			elif hg == 12 or hg == 13:
				cell = "timber"
			elif absf(x + 0.5 - xc) <= 1.0 and hg > 13:
				cell = "timber_v"
			elif window and hg >= 3 and hg <= 10 and absf(x + 0.5 - xc) <= 4.0:
				cell = "timber_v" if absf(x + 0.5 - xc) <= 1.0 else "glass"
			elif window and hg == 11 and absf(x + 0.5 - xc) <= 5.0:
				cell = "timber"
			elif hg <= 11 and posmod(u, _bay) <= 1:
				cell = "timber_v"
			match cell:
				"timber", "timber_v":
					var t := _timber(x, y, gz, cell == "timber_v")
					vol.set_voxel(x, y, gz, t)
					vol.set_voxel(x, y, gz + out, t)
				"glass":
					vol.set_voxel(x, y, gz, _pane(x - xa, hg) if _v2 else 0)
					if not _v2:
						vol.set_voxel(x, y, gz - out, _pane(x - xa, hg))
				_:
					vol.set_voxel(x, y, gz, _plaster(x, y, gz))


# ---------- dormers ----------

## A wall dormer: the front wall's bay carried up through the eave as a small framed face (posts, sill,
## leaded window, head rail, plate), cheeks back into the slope, and a gabled roof of the main covering
## whose ridge runs back into the main roof. The main eave is cut in front of it.
func _dormer(d: Dictionary) -> void:
	var xa := x0 + int(d.bay) * _bay
	var xb := xa + _bay + 1
	var ov := 2
	var th := 2 if _tiled else 3
	# The face may not rise past the main ridge (a dormer is in the roof, never over it).
	var dh: int = mini(int(d.h), _roof_top((rz0 + rz1) / 2) - 6 - th + ov - wall_top)
	if dh < 12:
		return
	var zf := rz1
	var ye := wall_top + dh
	# The dormer's ridge must stay below the main ridge (a low knee wall under a steep dormer would
	# otherwise run it out through the back slope): flatten its pitch to fit, never past the main ridge.
	var zc := (rz0 + rz1) / 2
	var half := (xb - xa) / 2 + ov
	var rise := clampi(_roof_top(zc) - 3 - (ye + th - ov), 2, half)
	var dtop := func(x: int) -> int: return ye + th - ov + roundi(mini(x - (xa - ov), (xb + ov) - x) * float(rise) / half)
	var ridge: int = dtop.call((xa + xb) / 2)
	var zb := zf
	while zb > zc + 2 and _roof_top(zb) < ridge + 1:
		zb -= 1
	# Cut: the eave in front of the face, the slope inside the dormer.
	for z in range(zf + 2, zf + _eave + 2):
		for x in range(xa, xb + 1):
			for y in range(wall_top - 4, ridge + 3):
				vol.set_voxel(x, y, z, 0)
	for z in range(zb, zf):
		for x in range(xa + 2, xb - 1):
			for y in range(wall_top + 1, dtop.call(x) - th + 1):
				vol.set_voxel(x, y, z, 0)
	# Face.
	var c := (xa + xb) / 2
	for x in range(xa, xb + 1):
		for hd in range(1, dh + 1):
			var y := wall_top + hd
			var cell := "plaster"
			if x <= xa + 1 or x >= xb - 1:
				cell = "timber_v"
			elif hd <= 2 or hd >= dh - 1 or hd == dh - 3 or hd == dh - 4:
				cell = "timber"
			elif hd >= 4 and hd <= dh - 5:
				cell = "timber_v" if (x == c or x == c + 1) else "glass"
			match cell:
				"timber", "timber_v":
					var t := _timber(x, y, zf, cell == "timber_v")
					vol.set_voxel(x, y, zf, t)
					vol.set_voxel(x, y, zf + 1, t)
				"glass":
					vol.set_voxel(x, y, zf, _pane(x - xa, hd) if _v2 else 0)
					if not _v2:
						vol.set_voxel(x, y, zf - 1, _pane(x - xa, hd))
				_:
					vol.set_voxel(x, y, zf, _plaster(x, y, zf))
		if x >= xa + 1 and x <= xb - 1:                     # sill projecting under the lights
			vol.set_voxel(x, wall_top + 3, zf + 2, _timber(x, wall_top + 3, zf + 2, false))
	if not anchors.has(&"windows"):
		anchors[&"windows"] = []
	anchors[&"windows"].append([Vector3i(c, wall_top + 8, zf + 6), _Z])
	# Cheeks: plaster under a plate, wherever they stand clear of the main slope.
	for z in range(zb, zf):
		var main := _roof_top(z)
		for x: int in [xa + 1, xb - 1]:
			for y in range(maxi(wall_top + 1, main - th), dtop.call(x) - th + 1):
				vol.set_voxel(x, y, z, _timber(x, y, z, false) if y >= dtop.call(x) - th - 1 else _plaster(x, y, z))
	# Gable over the face, then the roof (only above the main slope, so it runs into it as a valley).
	_gable_x(zf, 1, xa, xb, ye, dtop, th, false)
	for z in range(zb, zf + ov + 2):
		var main := _roof_top(z) if z <= zf else -1000
		for x in range(xa - ov, xb + ov + 1):
			var k := mini(x - (xa - ov), (xb + ov) - x)
			var top: int = dtop.call(x)
			for t in th:
				var y := top - t
				if y > main or z > zf:
					vol.set_voxel(x, y, z, _roof_id(x, y, z, z, k, t, th, z == zf + ov + 1))
		if z >= zb + 2:
			var rg: Array = pal.groups[_m.ridge]
			vol.set_voxel(c, ridge + 1, z, rg[0])
			vol.set_voxel(c + 1, ridge + 1, z, rg[rg.size() - 1])


# ---------- cross wing ----------

## A single-storey cross wing on a front corner: its gable to the street, its ridge across the main one,
## framed on the same bay grid (it reuses `_wall`), roofed in the main covering; the main eave over it is
## taken out so the two roofs meet in valleys.
func _wing() -> void:
	var w: Dictionary = plan.wing
	var west: bool = w.side == &"west"
	var wl: int = int(w.bays) * _bay
	var wx0 := x0 if west else x1 - wl
	var wx1 := wx0 + wl
	var wz1 := z1 + int(w.depth) * _bay
	var wtop := y0 + _plate
	var th := _thatch
	var rtop := func(x: int) -> int:
		var k := mini(x - (wx0 - _eave), (wx1 + _eave) - x)
		return wtop - 3 + (k if _pitch == 1.0 else int(k * _pitch))
	# Make room: the main eave over the wing, then the wing's floor and hollow.
	for z in range(z1 + 2, z1 + _eave + 2):
		for x in range(wx0 - _eave, wx1 + _eave + 1):
			for y in range(wtop - 8, wall_top + _eave + _thatch + 4):
				vol.set_voxel(x, y, z, 0)
	var found: int = pal.groups[_m.found][1]
	_fill(Vector3i(wx0 + 1, y0 - 8, z1 + 2), Vector3i(wx1 - 1, y0 + 6, wz1 - 1), func(x: int, y: int, z: int) -> int:
		return pal.pick(_m.floor, x, 0, z / 3) if y == y0 + 6 else found)
	_fill(Vector3i(wx0 + 1, y0 + 7, z1 + 2), Vector3i(wx1 - 1, rtop.call((wx0 + wx1) / 2), wz1 - 1), func(_x: int, _y: int, _z: int) -> int: return 0)
	var f: Dictionary = w.facade
	var side: Array = f.side
	var mirror := side.duplicate()
	mirror.reverse()
	_wall(Vector3i(wx0, y0, wz1), _X, _Z, wl, f.south)
	_wall(Vector3i(wx0, y0, z1), _Z, -_X, wz1 - z1, side if west else mirror)
	_wall(Vector3i(wx1, y0, z1), _Z, _X, wz1 - z1, mirror if west else side)
	for cc: Vector2i in [Vector2i(wx0 - 1, wz1 + 1), Vector2i(wx1 + 1, wz1 + 1)]:
		for h in range(-6, _plate + 1):
			vol.set_voxel(cc.x, y0 + h, cc.y, _ashlar(cc.x, y0 + h, cc.y) if h <= _plinth else _timber(cc.x, y0 + h, cc.y, true))
	_gable_x(wz1, 1, wx0, wx1, wtop, rtop, th, w.get("gable_window", false) and wl >= 30)
	# Roof: front verge, eaves over the side walls, back into the main roof until it is under it.
	var xc := (wx0 + wx1) / 2.0
	var z := wz1 + _verge
	while z >= z1 - 40:
		var placed := false
		var main := _roof_top(z) if z <= z1 + 1 else -1000
		for x in range(wx0 - _eave, wx1 + _eave + 1):
			var k := mini(x - (wx0 - _eave), (wx1 + _eave) - x)
			var top: int = rtop.call(x)
			var front := z == wz1 + _verge
			for t in range(0, th + (1 if front else 0)):
				var y := top - t
				if y > main:
					vol.set_voxel(x, y, z, _roof_id(x, y, z, z, k, t, th, front))
					placed = true
			if (x < wx0 or x > wx1) and z > z1 + 1 and z < wz1 and posmod(z - z1, _bay / 2) <= 1:
				vol.set_voxel(x, top - th, z, _timber(x, top, z, false))       # rafter feet under the eave
			if absf(x + 0.5 - xc) <= 1.0 and top + 1 > main:
				vol.set_voxel(x, top + 1, z, pal.pick(_m.ridge, x, top + 1, z))   # ridge cap
		if z == wz1 + _verge - 1:                           # barge board under the front verge
			for x: int in range(wx0 - _eave + 1, wx1 + _eave):
				var top: int = rtop.call(x)
				vol.set_voxel(x, top - th, z, _timber(x, top - th, z, false))
		if not placed:
			break
		z -= 1


# ---------- lean-to ----------

## A lean-to (outshot) against a gable end: framed walls one bay out on the same grid, a mono-pitch roof
## from just under the main wall plate down onto its own plate, in the main covering.
func _lean_to() -> void:
	var l: Dictionary = plan.lean_to
	var east: bool = l.side == &"east"
	var dep: int = l.depth
	var lz0 := z0 + int(l.z_lo_bays) * _bay
	var gx := x1 if east else x0
	var ox := gx + dep if east else gx - dep
	var sgn := 1 if east else -1
	var lp: int = l.plate
	var th := 2 if _tiled else 3
	var hi := _plate + 2
	var ov := 3
	var rt := func(dx: int) -> int: return y0 + hi + th - roundi(dx * float(hi - lp) / dep)
	var xlo := mini(gx, ox)
	var found: int = pal.groups[_m.found][1]
	_fill(Vector3i(xlo + 1, y0 - 8, lz0 + 1), Vector3i(xlo + dep - 1, y0 + 6, z1 - 1), func(x: int, y: int, z: int) -> int:
		return pal.pick(_m.floor, x, 0, z / 3) if y == y0 + 6 else found)
	_fill(Vector3i(xlo + 1, y0 + 7, lz0 + 1), Vector3i(xlo + dep - 1, y0 + hi, z1 - 1), func(_x: int, _y: int, _z: int) -> int: return 0)
	var saved := _plate
	_plate = lp
	_wall(Vector3i(ox, y0, lz0), _Z, _X * sgn, z1 - lz0, l.facade.out)
	_wall(Vector3i(xlo, y0, z1), _X, _Z, dep, l.facade.south)
	_wall(Vector3i(xlo, y0, lz0), _X, -_Z, dep, l.facade.north)
	_plate = saved
	for cz: int in [lz0 - 1, z1 + 1]:
		for h in range(-6, lp + 1):
			vol.set_voxel(ox + sgn, y0 + h, cz, _ashlar(ox + sgn, y0 + h, cz) if h <= _plinth else _timber(ox + sgn, y0 + h, cz, true))
	# The side walls' raking tops, then the roof.
	for dx in range(1, dep):
		var x := gx + dx * sgn
		var under: int = rt.call(dx) - th
		for z: int in [lz0, z1]:
			for y in range(y0 + lp + 1, under + 1):
				vol.set_voxel(x, y, z, _timber(x, y, z, false) if y >= under - 1 else _plaster(x, y, z))
	for dx in range(1, dep + ov + 1):
		var x := gx + dx * sgn
		var top: int = rt.call(dx)
		for z in range(lz0 - 2, z1 + 3):
			var edge := z == lz0 - 2 or z == z1 + 2
			for t in th:
				vol.set_voxel(x, top - t, z, _roof_id(x, top - t, z, z, dep + ov - dx, t, th, edge))
			if dx > dep and posmod(z - lz0, _bay / 2) <= 1 and not edge:
				vol.set_voxel(x, top - th, z, _timber(x, top - th, z, false))


# ---------- porch ----------

func _porch() -> void:
	var bay := plan.door_bay()
	var a := x0 + bay * _bay + 2
	var b := a + _bay - 3
	if plan.porch.style == &"hood":
		# A pentice hood on two braced brackets over the door head, boards falling away from the wall;
		# it tucks in under the main eave (only fills air).
		var hx0 := a - 2
		var hx1 := b + 2
		for d in range(2, 9):
			var y := y0 + _dy + 37 - (d - 2) / 2
			for x in range(hx0 - 1, hx1 + 2):
				for t in 2:
					if vol.get_voxel(x, y - t, z1 + d) == 0:
						vol.set_voxel(x, y - t, z1 + d, _roof_id(x, y - t, z1 + d, x, 8 - d, t, 2, x == hx0 - 1 or x == hx1 + 1))
		for x: int in [hx0, hx1]:
			for d in range(2, 8):
				vol.set_voxel(x, y0 + _dy + 35 - (d - 2) / 2 - 1, z1 + d, _timber(x, y0 + _dy + 34, z1 + d, false))   # bearer
			for k in 7:
				var by := y0 + _dy + 27 + k
				var bz := z1 + 2 + k * 4 / 6
				vol.set_voxel(x, by, bz, _timber(x, by, z1 + 2, false))  # brace (6-connected)
				vol.set_voxel(x, by + 1, bz, _timber(x, by + 1, z1 + 2, false))
		return
	# Gabled porch: two posts on stone pads, a tie beam and plates back to the wall, knee braces, a gable
	# with rafters and a king post, the main covering, a lantern hung from the tie beam.
	var px0 := a - 3
	var px1 := b + 3
	var pd: int = _steps_depth() + (2 if _v2 else 5)      # v2: the posts stand beside the deeper steps' foot
	var zf := z1 + pd
	var ytb := y0 + 36 + _dy
	var ov := 2
	var th := _thatch if not _tiled else 2
	for x: int in [px0, px1 - 1]:
		for dx in 2:
			for dz in 2:
				for y in range(y0 - 6, ytb + 1):
					var p := Vector3i(x + dx, y, zf - 1 + dz)
					vol.set_voxel(p.x, p.y, p.z, _ashlar(p.x, p.y, p.z) if y <= y0 + 1 else _timber(p.x, p.y, p.z, true))
	for x in range(px0, px1 + 1):
		for y: int in [ytb - 1, ytb]:
			for dz in 2:
				vol.set_voxel(x, y, zf - 1 + dz, _timber(x, y, zf, false))
	for x: int in [px0, px0 + 1, px1 - 1, px1]:
		for z in range(z1 + 2, zf + 1):
			for y: int in [ytb - 1, ytb]:
				vol.set_voxel(x, y, z, _timber(x, y, z, false))
	for k in 5:                                            # knee braces in the front frame (6-connected)
		vol.set_voxel(px0 + 2 + k, ytb - 6 + k, zf, _timber(px0 + 2 + k, ytb - 6 + k, zf, false))
		vol.set_voxel(px0 + 2 + k, ytb - 5 + k, zf, _timber(px0 + 2 + k, ytb - 5 + k, zf, false))
		vol.set_voxel(px1 - 2 - k, ytb - 6 + k, zf, _timber(px1 - 2 - k, ytb - 6 + k, zf, false))
		vol.set_voxel(px1 - 2 - k, ytb - 5 + k, zf, _timber(px1 - 2 - k, ytb - 5 + k, zf, false))
	var ptop := func(x: int) -> int: return ytb + th - ov + mini(x - (px0 - ov), (px1 + ov) - x)
	_gable_x(zf, 1, px0, px1, ytb, ptop, th, false)
	for z in range(z1 + 2, zf + ov + 1):
		for x in range(px0 - ov, px1 + ov + 1):
			var k := mini(x - (px0 - ov), (px1 + ov) - x)
			var top: int = ptop.call(x)
			for t in th:
				if vol.get_voxel(x, top - t, z) == 0:
					vol.set_voxel(x, top - t, z, _roof_id(x, top - t, z, z, k, t, th, z == zf + ov))
	var lx := (px0 + px1) / 2
	var iron: Array = pal.groups[_m.iron]
	vol.set_voxel(lx, ytb - 2, zf, iron[0])
	for y in range(ytb - 8, ytb - 2):
		for x: int in [lx, lx + 1]:
			for z: int in [zf - 1, zf]:
				vol.set_voxel(x, y, z, iron[1] if (y == ytb - 8 or y == ytb - 3) else pal.groups[_m.lamp][0])
	anchors[&"lamp"] = Vector3i(lx, ytb - 6, zf)


# ---------- chimney variants ----------

## A stack straight up through the ridge on an interior post line: a plain shaft, a corbelled cap, a flue,
## optional pots. Built from the floor so it is a real chimney breast inside.
func _chimney_ridge() -> void:
	var c: Dictionary = plan.chimney
	var xc := x0 + int(c.get("bay_line", 1)) * _bay
	var zc := (rz0 + rz1) / 2
	var hx: int = c.stack_half
	var hz: int = maxi(3, int(c.stack_depth) / 2 + 1)
	var top: int = _roof_top(zc) + 2 + int(c.above_apex)
	for y in range(y0 + 7, top + 1):
		var cap := 1 if y >= top - 2 else 0
		for z in range(zc - hz - cap, zc + hz + 2 + cap):
			for x in range(xc - hx - cap, xc + hx + 2 + cap):
				var flue := y >= top - 3 and x >= xc and x <= xc + 1 and z >= zc and z <= zc + 1
				vol.set_voxel(x, y, z, 0 if flue else _chim(x, y, z))
	anchors[&"chimney"] = Vector3i(xc, top + 1, zc)
	if c.get("pots", 0) > 0:
		_pots(xc, zc + 1, top, c.pots)


## Clay chimney pots on a cap: 2 x 2 columns, 3 tall, a darker rim; the smoke anchor moves above them.
func _pots(x: int, z: int, top: int, n: int) -> void:
	if not pal.groups.has(&"pot"):
		return
	var g: Array = pal.groups[&"pot"]
	for i in n:
		var pz := z - 1 + i * 2
		for dx in 2:
			for dz in 2:
				vol.set_voxel(x + dx, top, pz + dz, _chim(x + dx, top, pz + dz))
		for y in range(top + 1, top + 4):
			for dx in 2:
				for dz in 2:
					vol.set_voxel(x + dx, y, pz + dz, g[1] if y == top + 3 else g[0])
	var a: Vector3i = anchors.get(&"chimney", Vector3i(x, top + 1, z))
	anchors[&"chimney"] = Vector3i(a.x, top + 4, a.z)


# ================= v2: openings (plan.v2 only; docs/SCALE.md D1-D4) =================

## The front door's leaf stands open, swung 90 degrees into the room on its hinge jamb, and each annex
## (cross wing, lean-to) gets a framed doorway through the main wall with the floor carried through flush.
## anchors.doors: [{kind, at (sill centre, wall plane), w, h, n (outward), hinge, open}] for the scene
## (a swinging door node can replace the voxel leaf later) and for tools/walkability.gd.
func _v2_openings() -> void:
	anchors[&"doors"] = []
	var bay := plan.door_bay()
	if bay >= 0:
		var kind: String = (plan.facade.south as Array)[bay]
		var a := x0 + bay * _bay + 2
		var b := a + _bay - 3
		var w := b - a - 1 if kind == "door" else b - a + 1
		if kind == "door":
			for j in range(1, w + 1):
				for h in range(7, _door_top + 1):
					var z := z1 - j
					if vol.get_voxel(a, y0 + h, z) == 0:
						vol.set_voxel(a, y0 + h, z, _door_plank(j, 7 + (h - 7) * 25 / maxi(1, _door_top - 7)))
		elif kind == "loading_door":
			# Twin half-leaves swung inward against both jambs so interior grain/cargo is visible!
			var hw := w / 2
			for j in range(1, hw + 1):
				for h in range(7, _door_top + 1):
					var z := z1 - j
					if vol.get_voxel(a, y0 + h, z) == 0:
						vol.set_voxel(a, y0 + h, z, _door_plank(j, 7 + (h - 7) * 25 / maxi(1, _door_top - 7)))
					if vol.get_voxel(b, y0 + h, z) == 0:
						vol.set_voxel(b, y0 + h, z, _door_plank(j, 7 + (h - 7) * 25 / maxi(1, _door_top - 7)))
		anchors[&"doors"].append({kind = &"front", at = Vector3i((a + b + 1) / 2, y0 + 7, z1), w = w, h = _door_top - 6,
				n = Vector3i(0, 0, 1), hinge = Vector3i(a, y0 + 7, z1 - 1), open = true})
	if not plan.wing.is_empty():
		var wd: Dictionary = plan.wing
		var wl: int = int(wd.bays) * _bay
		var wx0 := x0 if wd.side == &"west" else x1 - wl
		var a := wx0 + (int(wd.bays) - 1) / 2 * _bay + 2
		var b := a + _bay - 3
		_doorway(Vector3i(a, 0, z1), _X, Vector3i(0, 0, 1), b - a)
		anchors[&"doors"].append({kind = &"wing", at = Vector3i((a + b + 1) / 2, y0 + 7, z1), w = b - a - 1,
				h = _door_top - 6, n = Vector3i(0, 0, 1), open = true})
	if not plan.lean_to.is_empty():
		var l: Dictionary = plan.lean_to
		var east: bool = l.side == &"east"
		var j: int = (int(l.z_lo_bays) + plan.bays_z - 1) / 2
		var a := z0 + j * _bay + 2
		var b := a + _bay - 3
		var gx := x1 if east else x0
		var n := Vector3i(1 if east else -1, 0, 0)
		_doorway(Vector3i(gx, 0, a), _Z, n, b - a)
		anchors[&"doors"].append({kind = &"lean_to", at = Vector3i(gx, y0 + 7, (a + b + 1) / 2), w = b - a - 1,
				h = _door_top - 6, n = n, open = true})


## A framed doorway through a main wall: jambs at u = 0 and u = span, the opening between them from the
## floor line to _door_top through the wall's three planes (inside skin, wall, outside skin), a head beam
## above, and the floor carried through at the ground floor's level.
func _doorway(o: Vector3i, along: Vector3i, n: Vector3i, span: int) -> void:
	var floor_g: StringName = _m.floor
	for u in range(0, span + 1):
		for d in range(-1, 2):
			var p := o + along * u + n * d
			for h in range(_plinth + 1, _door_top + 3):
				var y := y0 + h
				if u == 0 or u == span:
					if d == 0 and h >= 7:
						vol.set_voxel(p.x, y, p.z, _timber(p.x, y, p.z, true))       # jamb
					elif h >= 7 and h <= _door_top:
						vol.set_voxel(p.x, y, p.z, 0)
				elif h > _door_top:
					if d == 0:
						vol.set_voxel(p.x, y, p.z, _timber(p.x, y, p.z, false))      # head beam
				elif h >= 7:
					vol.set_voxel(p.x, y, p.z, 0)
				elif h == 6:
					vol.set_voxel(p.x, y, p.z, pal.pick(floor_g, p.x, 0, p.z / 3))
				else:
					vol.set_voxel(p.x, y, p.z, pal.groups[_m.found][1])


## v2: close the gap between the upper storey's wall plate and the thatch on the eaves sides. Where the
## pitch puts the roof's underside above the plate (2001: 4 voxels), daylight showed through a slot
## along the top of the chamber wall. The slot is boarded with a timber eaves plate, column by column,
## only where the run of air from the wall top is short and closed by the roof above it.
func _seal_eaves() -> void:
	for z: int in [rz0, rz1]:
		for x in range(x0, x1 + 1):
			var y := _y_up + 1
			while y < _y_up + 80 and vol.get_voxel(x, y, z) != 0:
				y += 1
			var top := y
			while top < y + 9 and vol.get_voxel(x, top, z) == 0:
				top += 1
			if top == y or top >= y + 9:
				continue
			for k in range(y, top):
				vol.set_voxel(x, k, z, _timber(x, k, z, false))

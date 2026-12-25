class_name RiverIce
extends RefCounted
## Cloud SK magic (docs/cloud/sk/reach/magic_river.md): what cold does to the valley's open water, and heat to the ice.
## A patch is a set of square metres of the water's face, laid by one cast (SpellField tells it of each), that bears
## whoever comes: ValleyWorld.stand_y_at, query_water_y ask `top_at`, so foes, townsfolk, beasts and horses stand on it
## by the same question as on the ground, boats stop at it as at a bank, and the players' bodies have a floor of boxes.
## It goes by itself (longer in the cold), or at once where heat touches it: the whole patch, with whoever is on it.
##
## Nobody is caught under it: it does not close over a swimmer or a boat, and it breaks over a head that comes up beneath.
## Numbers: data/magic/walked.json "ice". Kept in ValleyM9SpellBridge.world_ice (world state, saved with runes and wards).
## Only in the country: a dungeon's own pools do not freeze.

signal melted(cells: Dictionary)       # {Vector2i: its top}, before anything stands on nothing
signal went_in(enc: ValleyCombatEncounters, rec: Dictionary)   # a foe thrown over the edge (FoeWater)

const THICK_M := 0.26
const OVER_M := 0.05                   # its top above the water
const UNDER_M := 0.45                  # a point so far below the top is in the water under it

var patches: Array[Dictionary] = []    # {id, slot, left, cells: {Vector2i: top}, key, body, view}
var _top: Dictionary = {}              # Vector2i -> top (m) of every frozen metre
var version := 0                       # goes up whenever a metre freezes or thaws
var fell: Array[String] = []           # tests: who went in at the last melt, and since
var _next := 1
var _lv: WeakRef = null
var _keep_t := 0.0


func _init(lv: Node) -> void:
	_lv = weakref(lv)


static func rules() -> Dictionary:
	return SpellCraft.rules().get("ice", {})


static func num(k: String, d: float) -> float:
	return float(rules().get(k, d))


static func cell_of(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x), floori(z))


static func mid(c: Vector2i) -> Vector2:
	return Vector2(c.x + 0.5, c.y + 0.5)


func is_empty() -> bool:
	return _top.is_empty()


## The ice's top over a point of the ground plan, or -INF where the water is open.
func top_at(x: float, z: float) -> float:
	return float(_top.get(cell_of(x, z), -INF))


## Whether ice lies between this point and the air as far as the water's own question goes: above or in it, not under it.
func covers(p: Vector3) -> bool:
	return p.y > top_at(p.x, p.z) - UNDER_M and _top.has(cell_of(p.x, p.z))


func cells() -> Dictionary:
	return _top


func lv() -> Node:
	return _lv.get_ref() as Node if _lv != null else null


func world() -> ValleyWorld:
	var host := lv()
	var w: Variant = host.get(&"world") if host != null else null
	return w as ValleyWorld if is_instance_valid(w) and w is ValleyWorld else null


# ------------------------------------------------------------------ where a spell meets the water

## The first point from `a` toward `b` that is on the water's face or the ice, or INF: the line passes over land only.
func meets(a: Vector3, b: Vector3) -> Vector3:
	var w := world()
	if w == null:
		return Vector3.INF
	var n := maxi(1, ceili(a.distance_to(b) / 0.25))
	for i in range(n + 1):
		var p := a.lerp(b, float(i) / float(n))
		var y := face_at(w, p.x, p.z)
		if y > -INF and p.y <= y + 0.12:
			return Vector3(p.x, y, p.z)
	return Vector3.INF


## The height of the water's face or the ice over a point, -INF on land (and where a deck lies over the water).
func face_at(w: ValleyWorld, x: float, z: float) -> float:
	var t := top_at(x, z)
	if t > -INF:
		return t
	var y := w.query_water_y(Vector3(x, 0.0, z))
	return y if is_finite(y) and w.ground_y_at(x, z) < y - 0.05 else -INF


## The square metres a shape takes. `at`: the middle of a disc, or where a strip begins; `dir`: its way.
static func strip(at: Vector3, dir: Vector3, back: float, ahead: float, wide: float) -> Dictionary:
	var d := Vector2(dir.x, dir.z).normalized() if Vector2(dir.x, dir.z).length() > 0.01 else Vector2(0, 1)
	var o := Vector2(at.x, at.z)
	var out := {}
	var r := ceili(maxf(back, ahead) + wide) + 1
	for iz in range(floori(o.y) - r, floori(o.y) + r + 1):
		for ix in range(floori(o.x) - r, floori(o.x) + r + 1):
			var q := Vector2(ix + 0.5, iz + 0.5) - o
			var along := q.dot(d)
			if along >= -back and along <= ahead and absf(q.dot(d.orthogonal())) <= wide * 0.5:
				out[Vector2i(ix, iz)] = true
	return out


static func disc(at: Vector3, r: float, dir := Vector3.ZERO, half_deg := 180.0) -> Dictionary:
	var o := Vector2(at.x, at.z)
	var out := {}
	var n := ceili(r) + 1
	for iz in range(floori(o.y) - n, floori(o.y) + n + 1):
		for ix in range(floori(o.x) - n, floori(o.x) + n + 1):
			var q := Vector2(ix + 0.5, iz + 0.5) - o
			if q.length() > r:
				continue
			if half_deg < 180.0 and q.length() > 1.0 and absf(q.angle_to(Vector2(dir.x, dir.z))) > deg_to_rad(half_deg):
				continue
			out[Vector2i(ix, iz)] = true
	return out


# ------------------------------------------------------------------ freezing

## Freezes what of `want` is open water. `y`: the caster's or the bolt's height; water far under or over it is not meant.
## `key`: a cast that goes on (a mantle) adds to its own patch. Returns the patch, or {} where nothing froze.
func freeze(slot: int, want: Dictionary, y: float, lasts := 1.0, key := "") -> Dictionary:
	var w := world()
	if w == null or rules().is_empty():
		return {}
	var secs := num("lasts_s", 0.0) * _cold(w) * lasts
	var open: Array[Vector3] = _bodies_in_water()
	var boats := _boats()
	var got := {}
	for c: Vector2i in want:
		if _top.has(c):
			for p: Dictionary in patches:              # over ice that lies already: it holds as long as fresh ice
				if (p.cells as Dictionary).has(c):
					p.left = maxf(float(p.left), secs)
			continue
		var m := mid(c)
		if ValleyWorld.in_dungeon(Vector3(m.x, 0.0, m.y)):
			continue
		var f := face_at(w, m.x, m.y)
		if f == -INF or absf(f - y) > 4.0:
			continue
		if open.any(func(b: Vector3) -> bool: return Vector2(b.x, b.z).distance_to(m) < num("clear_m", 0.9)) \
				or boats.any(func(b: Vector3) -> bool: return Vector2(b.x, b.z).distance_to(m) < num("boat_m", 2.4)):
			continue
		got[c] = f + OVER_M
	if got.is_empty() or secs <= 0.0:
		return {}
	var mine := {}
	for p: Dictionary in patches:
		if key != "" and String(p.key) == key:
			mine = p
	if mine.is_empty():
		var had: Array[Dictionary] = patches.filter(func(p: Dictionary) -> bool: return int(p.slot) == slot)
		while had.size() >= maxi(1, int(rules().get("keep", 1))):
			_gone(had.pop_front())                     # the oldest gives way
		mine = {"id": _next, "slot": slot, "left": secs, "cells": {}, "key": key}
		_next += 1
		patches.append(mine)
	var room := int(rules().get("max_cells", 1)) - (mine.cells as Dictionary).size()
	for c: Vector2i in got:
		if room <= 0:
			break
		room -= 1
		(mine.cells as Dictionary)[c] = got[c]
		_top[c] = got[c]
	mine.left = secs
	_skirt(w, mine.cells)
	_dress(mine)
	_changed()
	return mine


## The strand: where the bank lies lower than the water's face the water is not asked for (ValleyWorld.query_water_y ends
## a stride out), and the ice's edge would stand there as a wall. It runs on over such ground to where the bank meets it.
func _skirt(w: ValleyWorld, cells: Dictionary) -> void:
	var rim: Array = cells.keys()
	for _ring in 5:
		var more: Array = []
		for c: Vector2i in rim:
			var top := float(cells[c])
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := c + d
				if _top.has(n) or cells.has(n):
					continue
				var m := mid(n)
				if w.ground_y_at(m.x, m.y) < top - 0.2 and not is_finite(w.query_water_y(Vector3(m.x, 0.0, m.y))):
					cells[n] = top
					more.append(n)
		rim = more
	for c: Vector2i in cells:
		_top[c] = cells[c]


## How many times as long it lies in this air.
func _cold(_w: ValleyWorld) -> float:
	var host := lv()
	var s: Variant = host.get(&"session") if host != null else null
	var ws: Variant = (s as Object).get(&"weather_sim") if is_instance_valid(s) and s is Object else null
	if not (ws is WeatherClimateSim):
		return 1.0
	return cold_mult(float((ws as WeatherClimateSim).ambient_temp_dc))


static func cold_mult(dc: float) -> float:
	return remap(clampf(dc, num("cold_dc", 0.0), num("mild_dc", 100.0)), num("mild_dc", 100.0), num("cold_dc", 0.0), 1.0, num("cold_mult", 1.0))


## Everybody who is in the water now: players who swim and foes who do.
func _bodies_in_water() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for a: RigActor in _players():
		if a.in_water:
			out.append(a.global_position)
	var ce := _encounters()
	if ce != null:
		for t: Dictionary in ce._fighters + ce._wolves:
			if bool(t.get("alive", false)) and bool(t.get("in_water", false)):
				out.append(t.pos)
	return out


func _boats() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var host := lv()
	var s: Variant = host.get(&"session") if host != null else null
	var li: Variant = (s as Object).get(&"livelihoods") if is_instance_valid(s) and s is Object else null
	var rb: Variant = (li as Object).get(&"rowboats") if is_instance_valid(li) and li is Object else null
	if rb is RowboatSim:
		for id: int in (rb as RowboatSim).boat_ids():
			out.append((rb as RowboatSim).state_of_boat(id)["pos"])
	return out


func _players() -> Array[RigActor]:
	var out: Array[RigActor] = []
	var host := lv()
	if host == null:
		return out
	var slots: Array = [int(host.get(&"local_slot"))]
	var s: Variant = host.get(&"session")
	var gs: Variant = (s as Object).get(&"game_session") if is_instance_valid(s) and s is Object else null
	if gs is GameSession:
		for r: Dictionary in (gs as GameSession).slots.players():
			if not (int(r.get("slot", 0)) in slots):
				slots.append(int(r.get("slot", 0)))
	for n: int in slots:
		var a: Variant = host.call(&"fight_actor", n) if host.has_method(&"fight_actor") else host.get(&"player_actor")
		if is_instance_valid(a) and a is RigActor and not (a in out):
			out.append(a)
	return out


func _encounters() -> ValleyCombatEncounters:
	var host := lv()
	var ce: Variant = host.get(&"combat_encounters") if host != null else null
	return ce as ValleyCombatEncounters if is_instance_valid(ce) and ce is ValleyCombatEncounters else null


# ------------------------------------------------------------------ thawing

## Heat on these square metres: every patch it touches goes at once, whole. How many went.
func thaw(where: Dictionary) -> int:
	var n := 0
	for i in range(patches.size() - 1, -1, -1):
		for c: Vector2i in patches[i].cells:
			if where.has(c):
				_melt(patches[i])
				n += 1
				break
	return n


## A patch goes with whoever stands on it.
func _melt(p: Dictionary) -> void:
	var was: Dictionary = (p.cells as Dictionary).duplicate()
	_gone(p)
	var host := lv()
	if host != null and host.has_method(&"spell_form_vfx") and not was.is_empty():
		var c := mid((was.keys() as Array)[was.size() / 2])
		var at := Vector3(c.x, float(was.values()[0]), c.y)
		(host.call(&"spell_form_vfx") as SpellFormVfx).play("water", "cone", at, at + Vector3(0.0, 1.2, 0.0), {"quiet": true})
		_sound(&"splash", at)
	melted.emit(was)


func _gone(p: Dictionary) -> void:
	for c: Vector2i in p.cells:
		_top.erase(c)
	for k: String in ["body", "view"]:
		if is_instance_valid(p.get(k)):
			(p[k] as Node).queue_free()
	patches.erase(p)
	_changed()


## One square metre breaks: a head came up beneath it.
func break_at(c: Vector2i) -> void:
	for p: Dictionary in patches.duplicate():
		if (p.cells as Dictionary).erase(c):
			_top.erase(c)
			if (p.cells as Dictionary).is_empty():
				_gone(p)
			else:
				_dress(p)
	_changed()


func clear() -> void:
	for p: Dictionary in patches.duplicate():
		_gone(p)


# ------------------------------------------------------------------ the frame

func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if patches.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "river_ice.gd tick:332")
	var w := world()
	zzt = LoadTrace.zz(zzt, "river_ice.gd tick:333")
	if w != null and w.ice != self:
		w.ice = self                                   # (each load builds a world of its own)
	zzt = LoadTrace.zz(zzt, "river_ice.gd tick:335")
	for p: Dictionary in patches.duplicate():
		var before := float(p.left)
		p.left = before - dt
		if float(p.left) <= 0.0:
			_melt(p)
		elif float(p.left) < num("crack_s", 0.0) and floori(before / 3.0) != floori(float(p.left) / 3.0):
			_crack(p)
	zzt = LoadTrace.zz(zzt, "river_ice.gd tick:342")
	for a: RigActor in _players():
		var at := a.global_position
		var c := cell_of(at.x, at.z)
		var t := float(_top.get(c, -INF))
		if t > -INF and at.y < t - UNDER_M and at.y + SwimController.BODY_HEIGHT > t - THICK_M - 0.25:
			break_at(c)
	zzt = LoadTrace.zz(zzt, "river_ice.gd tick:348")
	_keep_t -= dt
	zzt = LoadTrace.zz(zzt, "river_ice.gd tick:349")
	if _keep_t <= 0.0:
		_keep_t = 1.0
		_keep()


## It shows that it will not hold much longer: darker, and it is heard.
func _crack(p: Dictionary) -> void:
	var v: Variant = p.get("view")
	if is_instance_valid(v) and v is MeshInstance3D:
		((v as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(0.42, 0.52, 0.58, 0.7)
	var c := mid((p.cells as Dictionary).keys()[0])
	_sound(&"crack", Vector3(c.x, float((p.cells as Dictionary).values()[0]), c.y))


func _sound(kind: StringName, at: Vector3) -> void:
	var host := lv()
	var ab: Variant = host.get(&"audio_bridge") if host != null else null
	if is_instance_valid(ab) and DisplayServer.get_name() != "headless":
		(ab as Object).call(&"on_spell_event", "cold" if kind == &"crack" else "water", "impact", at, int(host.get(&"local_slot")), "ice")


## The floor and the look of a patch, made again when its metres change: boxes by rows, so a patch is a handful.
func _dress(p: Dictionary) -> void:
	for k: String in ["body", "view"]:
		if is_instance_valid(p.get(k)):
			(p[k] as Node).queue_free()
	var host := lv()
	if host == null or not host.is_inside_tree():
		return
	var body := StaticBody3D.new()
	body.name = "RiverIce_%d" % int(p.id)
	body.collision_layer = SpellField.WALL_MASK
	body.collision_mask = 0
	var runs := _runs(p.cells)
	for r: AABB in runs:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = r.size
		cs.shape = box
		cs.position = r.get_center()
		body.add_child(cs)
	host.add_child(body)
	p["body"] = body
	if DisplayServer.get_name() == "headless":
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: AABB in runs:
		var bm := BoxMesh.new()
		bm.size = r.size
		st.append_from(bm, 0, Transform3D(Basis.IDENTITY, r.get_center()))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.78, 0.90, 0.96, 0.86)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.18
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	p["view"] = mi


static func _runs(cs: Dictionary) -> Array[AABB]:
	var keys: Array = cs.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var out: Array[AABB] = []
	var last := Vector2i(1 << 30, 0)
	for c: Vector2i in keys:
		var top := float(cs[c])
		if c.y == last.y and c.x == last.x + 1 and absf(out[-1].end.y - top) < 0.01:
			out[-1].size.x += 1.0
		else:
			out.append(AABB(Vector3(c.x, top - THICK_M, c.y), Vector3(1.0, THICK_M, 1.0)))
		last = c
	return out


# ------------------------------------------------------------------ a save and a load

func _changed() -> void:
	version += 1
	var w := world()
	if w != null:
		w.ice = self if not _top.is_empty() else null
	_keep()


func _bridge() -> ValleyM9SpellBridge:
	var host := lv()
	return SpellField.of(host).bridge() if host != null else null


func _keep() -> void:
	var br := _bridge()
	if br != null:
		br.world_ice = pack()


## Whole numbers: [{slot, left_ms, cells: [x, z, x, z, ..]}]. The heights are the water's own when it is laid again.
func pack() -> Array:
	var out: Array = []
	for p: Dictionary in patches:
		var cs: Array = []
		var keys: Array = (p.cells as Dictionary).keys()
		keys.sort()
		for c: Vector2i in keys:
			cs.append(c.x)
			cs.append(c.y)
		out.append({"slot": int(p.slot), "left_ms": maxi(1, roundi(float(p.left) * 1000.0)), "cells": cs})
	return out


## The ice a save holds, laid again, and whoever stood on it when it was saved stands on it: a body that has sunk in the
## moment before is lifted, for nobody goes through ice that is there.
func restore(rows: Array) -> void:
	clear()
	var w := world()
	if w == null or rules().is_empty():
		return
	for r: Variant in rows.duplicate(true):
		if not (r is Dictionary) or not ((r as Dictionary).get("cells") is Array) or float(r.get("left_ms", 0)) <= 0.0:
			continue
		var cs: Array = r.cells
		var got := {}
		for i in range(0, mini(cs.size() - 1, 4 * int(rules().get("max_cells", 1))), 2):
			var c := Vector2i(int(cs[i]), int(cs[i + 1]))
			var f := face_at(w, mid(c).x, mid(c).y)
			if f > -INF and not _top.has(c):
				got[c] = f + OVER_M
		if got.is_empty():
			continue
		var p := {"id": _next, "slot": int(r.get("slot", 0)), "left": float(r.left_ms) / 1000.0, "cells": got, "key": ""}
		_next += 1
		patches.append(p)
		_top.merge(got)
		_skirt(w, got)
		_dress(p)
	_changed()
	for a: RigActor in _players():
		var t := top_at(a.global_position.x, a.global_position.z)
		if t > -INF and a.global_position.y < t + 0.05 and a.global_position.y > t - SwimController.BODY_HEIGHT:
			a.global_position.y = t + 0.05
			a.velocity = Vector3.ZERO

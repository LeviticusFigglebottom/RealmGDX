class_name CtBodies
extends RefCounted
## Cloud CT's sixteen places with a body of their own (docs/cloud/PLACE_BODIES.md): one script a kind beside this file,
## `static func draw(c: PoiCanvas, spec: Dictionary) -> void`, grown on the set pieces' canvas (PoiCanvas, 1/8 m) in the
## land's and the people's own stuff (PoiStyle). This file grows one, holds the brushes they share, and says what a kind's
## foot is. Pure: a spec gives the same voxels on any thread (every draw is a hash of its seed).
##
## A spec: {kind, seed, culture, biome, state: "occupied"|"intact"|"abandoned"|"ruined", gore: "off"|"low"|"full",
##   done: [what has been done here: "laid", "looted"], night: bool}.
## What comes back (grow): the canvas with its lights, flames and hooks ({kind, pos}: "stand:<choice>" is where a card's
## choice is done, "person" where its people stand, "enter" the threshold), and `movers`: what moves, each a small canvas of
## its own: {name, pivot (m, local), canvas, motion: {kind: "swing"|"turn", deg, period_s, axis}}.

const DIR := "res://world/pois/bodies/ct/"
const INV := PoiCanvas.INV
## kind -> [half x, half z, height] in metres. A row's script is <kind>.gd.
const FOOT := {
	"lighthouse": [9.0, 9.0, 27.0],
	"shepherd_hut": [9.0, 8.0, 7.0],
	"hermit_cottage": [8.5, 8.5, 9.0],
	"witch_hut": [8.0, 8.0, 12.0],
	"hunting_lodge": [12.0, 11.0, 12.0],
	"nomad_camp": [15.0, 14.0, 7.0],
	"mushroom_hollow": [9.5, 9.5, 14.0],
	"oracle_cave": [10.0, 11.0, 10.0],
	"leper_colony": [15.0, 14.0, 9.0],
	"plague_village": [19.0, 18.0, 10.0],
	"haunted_manor": [16.0, 15.0, 15.0],
	"gallows_hill": [9.0, 9.0, 9.0],
	"gibbet_cage": [5.0, 5.0, 7.5],
	"hanging_tree": [9.0, 9.0, 14.0],
	"execution_block": [7.5, 7.0, 6.5],
	"pirate_gibbets": [11.0, 6.0, 8.0],
}
const DOOR_W := 5                      # half a doorway's width in voxels: 1.4 m clear
const DOOR_H := 17                     # 2.1 m clear


static func kinds() -> Array:
	return FOOT.keys()


static func has(kind: String) -> bool:
	return FOOT.has(kind)


## Grows one place. {canvas, movers, sdigest, vdigest, ms, floaters}.
static func grow(spec: Dictionary) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var kind := String(spec["kind"])
	var f: Array = FOOT[kind]
	var c := PoiCanvas.new(PoiStyle.make(String(spec.get("culture", "")), String(spec.get("biome", ""))), Vector2(f[0], f[1]), float(f[2]), 1.0,
		int(spec["seed"]), String(spec.get("state", "occupied")), String(spec.get("gore", "low")))
	c.set_meta(&"movers", [])
	(load(DIR + kind + ".gd") as GDScript).call(&"draw", c, spec)
	_weather(c)
	c.footing()
	c.clear_border()
	c.sweep_floaters()
	return {"canvas": c, "movers": c.get_meta(&"movers"), "sdigest": c.structure_digest(), "vdigest": c.voxel_digest(),
		"ms": (Time.get_ticks_usec() - t0) / 1000.0, "floaters": c.removed_floaters}


## The finished prefab, as PoiSetpieceGrammar.prefab gives it, and `movers`: [{name, pivot, motion, mesh}].
static func prefab(spec: Dictionary) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var g := grow(spec)
	var c: PoiCanvas = g["canvas"]
	var off := Vector3(-float(c.cx), -float(c.gy), -float(c.cz))
	var col := PackedVector3Array()
	var faces: Variant = c.vol.build_collision(Vector2i(0, 0), Vector2i(c.sx, c.sz), PoiCanvas.S, off)
	if faces is PackedVector3Array:
		col = faces
	var movers: Array = []
	for m: Dictionary in g["movers"]:
		var mc: PoiCanvas = m["canvas"]
		movers.append({"name": m["name"], "pivot": m["pivot"], "motion": m["motion"],
			"mesh": mc.vol.build_mesh_merged(Vector2i(0, 0), Vector2i(mc.sx, mc.sz), PoiCanvas.S, Vector3(-float(mc.cx), -float(mc.sy - 4), -float(mc.cz)))})
	return {"mesh": c.vol.build_mesh_merged(Vector2i(0, 0), Vector2i(c.sx, c.sz), PoiCanvas.S, off), "col": col,
		"size": Vector3(c.sx, c.sy, c.sz) * PoiCanvas.S, "lights": c.lights, "flames": c.flames, "hooks": c.hooks, "movers": movers,
		"grow_ms": (Time.get_ticks_usec() - t0) / 1000.0, "canvas_ms": g["ms"], "sdigest": g["sdigest"], "vdigest": g["vdigest"],
		"palette_ids": c.pal._entries.size() - 1, "floaters": g["floaters"]}


static func _weather(c: PoiCanvas) -> void:
	var t := c.traits
	var wv := float({"ruined": 1.0, "abandoned": 0.65, "intact": 0.15, "occupied": 0.1}.get(c.state, 0.2))
	if c.state in ["ruined", "abandoned"]:
		c.drift_pass(float(t.get("drift", 0.0)) * wv)
	c.moss_pass(float(t.get("moss", 0.3)) * wv)
	c.snow_pass(float(t.get("snow_cap", 0.0)))


# ------------------------------------------------------------------ what a place says of itself

static func lived_in(c: PoiCanvas) -> bool:
	return c.state == "occupied"


static func done(spec: Dictionary, what: String) -> bool:
	return what in (spec.get("done", []) as Array)


## A place to do a card's choice, or where somebody stands: voxel column and layer.
static func at(c: PoiCanvas, what: String, i: int, y: int, k: int) -> void:
	c.hook(what, c.at_m(i, y, k))


# ------------------------------------------------------------------ brushes (voxels, relative to the canvas' middle and ground)

## A box, corners relative to the place's middle and its ground.
static func box(c: PoiCanvas, role: String, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	c.fill(role, c.cx + x0, c.gy + y0, c.cz + z0, c.cx + x1, c.gy + y1, c.cz + z1)


static func bands(c: PoiCanvas, role: String, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, band := 2) -> void:
	c.bands(role, c.cx + x0, c.gy + y0, c.cz + z0, c.cx + x1, c.gy + y1, c.cz + z1, band)


static func stones(c: PoiCanvas, role: String, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	c.courses(role, c.cx + x0, c.gy + y0, c.cz + z0, c.cx + x1, c.gy + y1, c.cz + z1)


static func cut(c: PoiCanvas, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	c.clear(c.cx + x0, c.gy + y0, c.cz + z0, c.cx + x1, c.gy + y1, c.cz + z1)


static func rod(c: PoiCanvas, role: String, a: Vector3, b: Vector3, thick := 1) -> void:
	var o := Vector3(c.cx, c.gy, c.cz)
	c.beam(role, o + a, o + b, thick)


static func limb(c: PoiCanvas, role: String, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var o := Vector3(c.cx, c.gy, c.cz)
	c.taper(role, o + a, o + b, ra, rb)


static func lump(c: PoiCanvas, role: String, p: Vector3, r: Vector3, rough := 0.3, only_air := false) -> void:
	c.blob(role, Vector3(c.cx, c.gy, c.cz) + p, r, rough, only_air)


## A house one can walk into: walls of `walls` ("stone", "log", "plank", "wall") over a stone foot, a plank floor flush with
## the ground's first layer, corner posts, a doorway in the middle of its front (+Z) unless `door_x` moves it, windows, a
## hollow roof. Rect in voxels, outer walls. Returns {x0, z0, x1, z1 (inside), top, door: Vector2i}.
static func house(c: PoiCanvas, x0: int, z0: int, x1: int, z1: int, hv: int, o := {}) -> Dictionary:
	var walls := String(o.get("walls", "wall"))
	var th := 3 if walls == "stone" else 2
	var skin := "logwall" if walls == "log" else walls
	for r: Array in [[x0, z0, x1, z0 + th - 1], [x0, z1 - th + 1, x1, z1], [x0, z0, x0 + th - 1, z1], [x1 - th + 1, z0, x1, z1]]:
		if walls == "stone":
			stones(c, "stone", r[0], 0, r[1], r[2], hv - 1, r[3])
		else:
			stones(c, "stone", r[0], 0, r[1], r[2], 1, r[3])
			if walls == "wall":
				box(c, "wall", r[0], 2, r[1], r[2], hv - 1, r[3])
			else:
				bands(c, skin, r[0], 2, r[1], r[2], hv - 1, r[3], 2)
	if walls != "stone":
		for q: Array in [[x0, z0], [x1 - 1, z0], [x0, z1 - 1], [x1 - 1, z1 - 1]]:
			box(c, "timber", q[0], 0, q[1], q[0] + 1, hv - 1, q[1] + 1)
		if walls == "wall":      # a frame over the infill: a rail, a plate, studs
			for z: int in [z0, z1]:
				box(c, "timber", x0, hv - 2, z, x1, hv - 1, z)
				box(c, "timber", x0, 8, z, x1, 8, z)
				for x in range(x0, x1 + 1, 9):
					box(c, "timber", x, 2, z, x, hv - 1, z)
			for x2: int in [x0, x1]:
				box(c, "timber", x2, hv - 2, z0, x2, hv - 1, z1)
				box(c, "timber", x2, 8, z0, x2, 8, z1)
				for z2 in range(z0, z1 + 1, 9):
					box(c, "timber", x2, 2, z2, x2, hv - 1, z2)
	box(c, "plank", x0 + th, 0, z0 + th, x1 - th, 0, z1 - th)
	for x3 in range(x0 + th, x1 - th + 1, 3):        # boards
		c.fill("timber" if (x3 / 3) % 5 == 0 else "plank", c.cx + x3, c.gy, c.cz + z0 + th, c.cx + mini(x3 + 2, x1 - th), c.gy, c.cz + z1 - th)
	var dx := int(o.get("door_x", (x0 + x1) / 2))
	doorway(c, dx, z1, th, hv, String(o.get("leaf", "open")))
	for w: Array in o.get("windows", []):            # [side: "n"|"s"|"e"|"w", place along it, half width]
		window(c, x0, z0, x1, z1, th, w)
	var top := hv
	var style := String(o.get("roof", "gable"))
	if style != "none":
		top = hollow_roof(c, x0, z0, x1, z1, hv, style, String(o.get("roof_role", "roof")), skin if walls != "stone" else "stone")
	c.take(float(x0 + x1) * 0.5 / INV, float(z0 + z1) * 0.5 / INV, float(x1 - x0) * 0.5 / INV + 0.5, float(z1 - z0) * 0.5 / INV + 0.5)
	return {"x0": x0 + th, "z0": z0 + th, "x1": x1 - th, "z1": z1 - th, "top": top, "door": Vector2i(dx, z1)}


## A doorway in a wall whose outer face is z1: a clear way 1.4 m by 2.1 m, a frame, a sill one can step over, and its leaf:
## "open" (swung in against the wall), "none", "shut", "barred" (boards nailed over it).
static func doorway(c: PoiCanvas, dx: int, z1: int, th: int, hv: int, leaf := "open") -> void:
	var dh := mini(DOOR_H, hv - 2)
	cut(c, dx - DOOR_W, 1, z1 - th + 1, dx + DOOR_W, dh, z1)
	box(c, "plank", dx - DOOR_W, 0, z1 - th + 1, dx + DOOR_W, 0, z1 + 1)
	box(c, "timber", dx - DOOR_W - 1, 1, z1, dx - DOOR_W - 1, dh + 1, z1 + 1)
	box(c, "timber", dx + DOOR_W + 1, 1, z1, dx + DOOR_W + 1, dh + 1, z1 + 1)
	box(c, "timber", dx - DOOR_W - 1, dh + 1, z1, dx + DOOR_W + 1, dh + 2, z1 + 1)
	match leaf:
		"open":
			box(c, "door", dx - DOOR_W, 1, z1 - th - 9, dx - DOOR_W, dh, z1 - th)
			box(c, "iron", dx - DOOR_W + 1, 8, z1 - th - 8, dx - DOOR_W + 1, 8, z1 - th - 7)
		"shut", "barred":
			box(c, "door", dx - DOOR_W, 1, z1 - 1, dx + DOOR_W, dh, z1 - 1)
			box(c, "iron", dx + DOOR_W - 2, 8, z1, dx + DOOR_W - 2, 9, z1)
			if leaf == "barred":
				rod(c, "plank", Vector3(dx - DOOR_W - 2, 5, z1 + 2), Vector3(dx + DOOR_W + 2, 8, z1 + 2), 2)
				rod(c, "plank", Vector3(dx - DOOR_W - 2, 13, z1 + 2), Vector3(dx + DOOR_W + 2, 10, z1 + 2), 2)


static func window(c: PoiCanvas, x0: int, z0: int, x1: int, z1: int, th: int, w: Array) -> void:
	var a := int(w[1])
	var hw := int(w[2]) if w.size() > 2 else 2
	var y := int(w[3]) if w.size() > 3 else 8
	match String(w[0]):
		"n":
			cut(c, a - hw, y, z0, a + hw, y + 5, z0 + th - 1)
			box(c, "timber", a - hw - 1, y - 1, z0 - 1, a + hw + 1, y - 1, z0)
			box(c, "timber", a, y, z0, a, y + 5, z0)
		"s":
			cut(c, a - hw, y, z1 - th + 1, a + hw, y + 5, z1)
			box(c, "timber", a - hw - 1, y - 1, z1, a + hw + 1, y - 1, z1 + 1)
			box(c, "timber", a, y, z1, a, y + 5, z1)
			box(c, "door", a - hw - 3, y, z1 + 1, a - hw - 1, y + 5, z1 + 1)
			box(c, "door", a + hw + 1, y, z1 + 1, a + hw + 3, y + 5, z1 + 1)
		"w":
			cut(c, x0, y, a - hw, x0 + th - 1, y + 5, a + hw)
			box(c, "timber", x0 - 1, y - 1, a - hw - 1, x0, y - 1, a + hw + 1)
			box(c, "timber", x0, y, a, x0, y + 5, a)
		"e":
			cut(c, x1 - th + 1, y, a - hw, x1, y + 5, a + hw)
			box(c, "timber", x1, y - 1, a - hw - 1, x1 + 1, y - 1, a + hw + 1)
			box(c, "timber", x1, y, a, x1, y + 5, a)


## A roof two voxels thick with the room open to it, tie beams across, gable ends closed in the walls' stuff. "gable", "hip"
## or "cone". Returns its top layer.
static func hollow_roof(c: PoiCanvas, x0: int, z0: int, x1: int, z1: int, y: int, style: String, role := "roof", gable := "plank") -> int:
	var pitch := clampf(float(c.style.get("pitch", 1.0)), 0.6, 1.5)
	var along_x := (x1 - x0) >= (z1 - z0)
	var top := y
	if style == "cone":
		var r := float(maxi(x1 - x0, z1 - z0)) * 0.5 + 3.0
		var hv := int(ceil(r * pitch)) + 1
		var mx := c.cx + (x0 + x1) / 2
		var mz := c.cz + (z0 + z1) / 2
		c.cone(role, mx, mz, c.gy + y, hv, r, 0.8)
		for t in maxi(hv - 5, 0):
			var ri := lerpf(r, 0.8, float(t) / float(hv - 1)) - 3.0
			if ri > 1.0:
				c.vol.fill_box(Vector3i(mx - int(ri * 0.7), c.gy + y + t, mz - int(ri * 0.7)), Vector3i(mx + int(ri * 0.7), c.gy + y + t, mz + int(ri * 0.7)), 0)
		return y + hv
	var span := (z1 - z0 if along_x else x1 - x0) + 6
	var rise := int(ceil(float(span) * 0.5 * pitch))
	for t2 in rise + 1:
		var n := int(floor(float(t2) / pitch))
		var nx := int(floor(float(t2 + 1) / pitch))
		var hip := n if style == "hip" else 0
		var thick := maxi(nx - n + 1, 2)
		if along_x:
			var a := z0 - 3 + n
			var b := z1 + 3 - n
			if a > b:
				break
			box(c, role, x0 - 3 + hip, y + t2, a, x1 + 3 - hip, y + t2, mini(a + thick, b))
			box(c, role, x0 - 3 + hip, y + t2, maxi(b - thick, a), x1 + 3 - hip, y + t2, b)
			for gx: int in ([x0, x1] if style == "gable" else [x0 - 3 + hip, x1 + 3 - hip]):
				var o := 0 if style == "gable" else (1 if gx < (x0 + x1) / 2 else -1) * thick
				if b - thick - 1 >= a + thick + 1:
					box(c, gable if style == "gable" else role, mini(gx, gx + o), y + t2, a + thick + 1, maxi(gx, gx + o), y + t2, b - thick - 1)
		else:
			var a2 := x0 - 3 + n
			var b2 := x1 + 3 - n
			if a2 > b2:
				break
			box(c, role, a2, y + t2, z0 - 3 + hip, mini(a2 + thick, b2), y + t2, z1 + 3 - hip)
			box(c, role, maxi(b2 - thick, a2), y + t2, z0 - 3 + hip, b2, y + t2, z1 + 3 - hip)
			for gz: int in ([z0, z1] if style == "gable" else [z0 - 3 + hip, z1 + 3 - hip]):
				var o2 := 0 if style == "gable" else (1 if gz < (z0 + z1) / 2 else -1) * thick
				if b2 - thick - 1 >= a2 + thick + 1:
					box(c, gable if style == "gable" else role, a2 + thick + 1, y + t2, mini(gz, gz + o2), b2 - thick - 1, y + t2, maxi(gz, gz + o2))
		top = y + t2
	# tie beams under the roof
	if along_x:
		for x in range(x0 + 10, x1 - 6, 14):
			box(c, "timber", x, y - 1, z0, x + 1, y, z1)
	else:
		for z in range(z0 + 10, z1 - 6, 14):
			box(c, "timber", x0, y - 1, z, x1, y, z + 1)
	return top + 1


## A hearth against the back wall with its chimney through the roof; it burns when somebody lives here.
static func hearth(c: PoiCanvas, x: int, z: int, top: int) -> void:
	stones(c, "stone", x - 6, 0, z - 1, x + 6, 11, z + 3)
	cut(c, x - 4, 1, z + 1, x + 4, 7, z + 3)
	stones(c, "stone", x - 3, 12, z - 1, x + 3, top + 6, z + 2)
	cut(c, x - 1, top + 5, z, x + 1, top + 6, z + 1)
	box(c, "timber", x - 7, 9, z + 4, x + 7, 9, z + 4)
	box(c, "bark", x - 3, 1, z + 2, x + 3, 1, z + 2)
	if lived_in(c):
		box(c, "ember", x - 2, 2, z + 2, x + 2, 2, z + 2)
		c.flame(c.at_m(c.cx + x, c.gy + 3, c.cz + z + 2), 0.55)
		c.light(c.at_m(c.cx + x, c.gy + 7, c.cz + z + 8), Color(1.0, 0.66, 0.36), 1.3, 6.5)
	else:
		box(c, "ash", x - 2, 1, z + 3, x + 2, 1, z + 3)


## A bed, head to -Z; `cloth` its blanket.
static func bed(c: PoiCanvas, x: int, z: int, blanket := "cloth", y := 0) -> void:
	box(c, "timber", x, y + 1, z, x + 7, y + 3, z + 15)
	box(c, "straw", x + 1, y + 4, z + 1, x + 6, y + 4, z + 14)
	box(c, "canvas", x + 1, y + 5, z + 1, x + 6, y + 5, z + 3)
	box(c, blanket, x + 1, y + 5, z + 5, x + 6, y + 5, z + 14)
	box(c, "timber", x, y + 4, z, x + 7, y + 7, z)


static func table(c: PoiCanvas, x: int, z: int, w := 9, d := 6, y := 0) -> void:
	for q: Array in [[0, 0], [w - 1, 0], [0, d - 1], [w - 1, d - 1]]:
		box(c, "timber", x + q[0], y + 1, z + q[1], x + q[0], y + 5, z + q[1])
	box(c, "plank", x, y + 6, z, x + w - 1, y + 6, z + d - 1)


static func stool(c: PoiCanvas, x: int, z: int, y := 0) -> void:
	box(c, "timber", x, y + 1, z, x + 2, y + 2, z + 2)
	box(c, "plank", x, y + 3, z, x + 2, y + 3, z + 2)


## A shelf on a wall along x with what stands on it, by the seed.
static func shelf(c: PoiCanvas, x0: int, x1: int, y: int, z: int, things: Array, deep := 2) -> void:
	box(c, "plank", x0, y, z, x1, y, z + deep)
	var x := x0
	while x < x1:
		var th := String(things[c.rint(0, things.size() - 1)])
		var w := c.rint(0, 1)
		box(c, th, x, y + 1, z, mini(x + w, x1), y + c.rint(1, 3), z + deep - 1)
		x += w + 2


static func barrel(c: PoiCanvas, x: int, z: int, y := 0, hv := 7) -> void:
	c.disc("plank", c.cx + x, c.cz + z, 2.6, c.gy + y, c.gy + y + hv - 1, hv)
	c.ring("iron", c.cx + x, c.cz + z, 3.0, 2.2, c.gy + y + 1, c.gy + y + 1)
	c.ring("iron", c.cx + x, c.cz + z, 3.0, 2.2, c.gy + y + hv - 2, c.gy + y + hv - 2)


## A spoked wheel standing on the ground plane of its rim: centre (x, y, z), radius r, `thick` voxels wide along its axle ("x" or "z").
static func wheel(c: PoiCanvas, role: String, x: int, y: int, z: int, r: int, axle: String, thick := 2) -> void:
	for a in range(-r, r + 1):
		for b in range(-r, r + 1):
			var d := sqrt(float(a * a + b * b))
			if d > r + 0.4 or (d < r - 1.1 and a != 0 and b != 0 and d > 1.5):
				continue
			if axle == "x":
				box(c, role, x, y + b, z + a, x + thick - 1, y + b, z + a)
			else:
				box(c, role, x + a, y + b, z, x + a, y + b, z + thick - 1)


static func candle(c: PoiCanvas, x: int, y: int, z: int, lit := true) -> void:
	box(c, "bone", x, y, z, x, y + 1, z)
	if lit:
		box(c, "ember", x, y + 2, z, x, y + 2, z)
		c.flame(c.at_m(c.cx + x, c.gy + y + 2, c.cz + z), 0.14)


## What the laying to rest leaves, and only that: candles round the spot, a posy, a cloth. Each place calls it where its dead are.
static func laid_out(c: PoiCanvas, x: int, y: int, z: int) -> void:
	for a in 5:
		candle(c, x + int(roundf(cos(a * TAU / 5.0) * 6.0)), y, z + int(roundf(sin(a * TAU / 5.0) * 6.0)))
	box(c, "canvas", x - 3, y, z - 2, x + 3, y, z + 2)
	box(c, "accent", x - 1, y + 1, z, x + 1, y + 1, z)
	c.light(c.at_m(c.cx + x, c.gy + y + 6, c.cz + z), Color(1.0, 0.78, 0.5), 0.9, 5.0)


## A chest, or, once emptied, the same chest open.
static func chest(c: PoiCanvas, x: int, z: int, empty: bool, y := 0) -> void:
	box(c, "plank", x, y + 1, z, x + 8, y + 4, z + 4)
	box(c, "iron", x + 4, y + 1, z + 5, x + 4, y + 4, z + 5)
	if empty:
		cut(c, x + 1, y + 3, z + 1, x + 7, y + 4, z + 3)
		box(c, "plank", x, y + 5, z - 1, x + 8, y + 9, z)
	else:
		box(c, "plank", x, y + 5, z, x + 8, y + 6, z + 4)
		box(c, "iron", x + 1, y + 5, z, x + 1, y + 6, z + 5)
		box(c, "iron", x + 7, y + 5, z, x + 7, y + 6, z + 5)


# ------------------------------------------------------------------ what moves

## A thing that hangs or turns, on a canvas of its own whose top layer is the pivot. `half` in metres. Draw it with the
## brushes and voxel layers from `top(mc)` downward.
static func mover(c: PoiCanvas, name_s: String, pivot: Vector3, half: Vector2, height_m: float, motion: Dictionary) -> PoiCanvas:
	var mc := PoiCanvas.new(c.style, half, height_m, 0.5, c.seed_v + (c.get_meta(&"movers") as Array).size() * 101 + 7, c.state, c.gore)
	(c.get_meta(&"movers") as Array).append({"name": name_s, "pivot": pivot, "canvas": mc, "motion": motion})
	return mc


static func hang_top(mc: PoiCanvas) -> int:
	return mc.sy - 5


## A noose: `len_v` voxels of rope and the loop.
static func noose(mc: PoiCanvas, len_v: int) -> void:
	var y := hang_top(mc)
	mc.fill("rope", mc.cx, y - len_v, mc.cz, mc.cx, y, mc.cz)
	var b := y - len_v
	mc.fill("rope", mc.cx - 1, b, mc.cz, mc.cx + 1, b, mc.cz)
	mc.fill("rope", mc.cx - 2, b - 3, mc.cz, mc.cx - 2, b - 1, mc.cz)
	mc.fill("rope", mc.cx + 2, b - 3, mc.cz, mc.cx + 2, b - 1, mc.cz)
	mc.fill("rope", mc.cx - 1, b - 4, mc.cz, mc.cx + 1, b - 4, mc.cz)


## What hangs where a man was hanged, by content.gore: "low" a figure in sacking from hood to foot, "full" one in his own
## clothes with a sack over the head. No face, no wound. Hung from layer `y` downward.
static func hanged(mc: PoiCanvas, y: int) -> void:
	var x := mc.cx
	var z := mc.cz
	var full := mc.gore == "full"
	mc.fill("rope", x, y, z, x, hang_top(mc), z)
	mc.fill("canvas", x - 1, y - 4, z - 1, x + 1, y - 1, z + 1)
	mc.fill("rope", x - 1, y - 5, z - 1, x + 1, y - 5, z + 1)
	mc.fill("cloth" if full else "canvas", x - 2, y - 11, z - 1, x + 2, y - 6, z + 1)
	if full:
		mc.fill("cloth", x - 3, y - 11, z, x - 3, y - 6, z)
		mc.fill("cloth", x + 3, y - 11, z, x + 3, y - 6, z)
		mc.fill("hide", x - 2, y - 17, z, x - 1, y - 12, z)
		mc.fill("hide", x + 1, y - 17, z, x + 2, y - 12, z)
	else:
		mc.fill("canvas", x - 1, y - 16, z - 1, x + 1, y - 12, z + 1)
		mc.fill("rope", x - 2, y - 9, z - 1, x + 2, y - 9, z + 1)


## An iron cage hung from its ring; what is in it follows content.gore. `gone`: opened and emptied.
static func cage(mc: PoiCanvas, y: int, gone := false) -> void:
	var x := mc.cx
	var z := mc.cz
	mc.fill("iron", x, y, z, x, hang_top(mc), z)
	mc.fill("iron", x - 1, y - 1, z - 1, x + 1, y, z + 1)
	for ring_y: int in [y - 3, y - 8, y - 16]:
		mc.ring("rust" if ring_y == y - 8 else "iron", x, z, 3.6, 2.6, ring_y, ring_y)
	for a in 8:
		var bx := x + int(roundf(cos(a * TAU / 8.0) * 3.0))
		var bz := z + int(roundf(sin(a * TAU / 8.0) * 3.0))
		if gone and a in [1, 2]:
			continue
		mc.fill("iron", bx, y - 16, bz, bx, y - 3, bz)
	for q: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		mc.fill("iron", x + q.x * 2, y - 2, z + q.y * 2, x + q.x * 2, y - 2, z + q.y * 2)
	mc.disc("iron", x, z, 3.0, y - 17, y - 17, 1)
	if gone or mc.gore == "off":
		return
	mc.fill("bone", x - 1, y - 16, z, x + 1, y - 15, z + 1)
	mc.fill("canvas" if mc.gore == "low" else "cloth", x - 1, y - 14, z, x + 1, y - 9, z + 1)
	mc.fill("bone", x, y - 8, z, x + 1, y - 6, z + 1)


const SWING := {"kind": "swing", "deg": 5.0, "period_s": 3.4, "axis": "x"}


static func swing(c: PoiCanvas, deg := 5.0) -> Dictionary:
	return {"kind": "swing", "deg": deg * c.rrange(0.7, 1.3), "period_s": c.rrange(2.8, 4.2), "axis": "x" if c.r01() < 0.5 else "z"}

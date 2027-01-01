class_name TableWare
extends RefCounted
## The tableware of a tavern, worked as finely as the taproom it stands in: turned, thrown and cut, not built of cubes. Each thing keeps the
## name, the size and the zero of the voxel model it is drawn for (data/ai/voxel_props.json), so whoever lays a table (TableSets) or takes a
## tankard in his hand (AiProps) places it as before. AiVoxelModels.mesh() asks here in journeys that have the new rooms.
## Pure: no dice but the thing's own name. Lengths in the model's voxels.

const FineCraftT := preload("res://world/grammar/fine_craft.gd")
const U := Vector3.UP
const NAMES: Array[String] = ["tankard", "mug_wood", "mug_wood_e", "mug_clay", "mug_clay_e", "mug_pewter", "mug_pewter_e", "jug_clay", "candle_lit",  # theme-lint: ok (a model's key)
	"dish_porridge", "dish_stew", "dish_trencher", "dish_pie", "dish_done", "loaf_cut", "loaf_round", "cheese_cut", "dice_cup", "card_game"]
## What only the worked rooms have: no voxel model stands behind it.
const NEW: Array[String] = ["dish_feast"]
const ROLES := {
	"stave": ["#84582f", "#75491f", "#946738", "#6a4526"],  # theme-lint: ok (house stuff)
	"wrought": ["#2c2a29", "#383534"],  # theme-lint: ok (house stuff)
	"clay": ["#a0623f", "#94583a"],  # theme-lint: ok (house stuff)
	"glaze": ["#4f6f5c"],  # theme-lint: ok (house stuff)
	"plate": ["#8d9094", "#7d8085"],  # theme-lint: ok (house stuff)
	"copper": ["#a1623f", "#8c4f2c"],  # theme-lint: ok (house stuff)
	"brew": ["#a47a44"],  # theme-lint: ok (house stuff)
	"froth": ["#e2d8bb", "#d6caa8"],  # theme-lint: ok (house stuff)
	"dregs": ["#3c2714"],  # theme-lint: ok (house stuff)
	"dark": ["#1a120c"],  # theme-lint: ok (house stuff)
	"board": ["#a98455", "#9c794c", "#b48f60"],  # theme-lint: ok (house stuff)
	"crust": ["#ab783b", "#9a6a33"],  # theme-lint: ok (house stuff)
	"crumb": ["#ddcda3", "#d3c196"],  # theme-lint: ok (house stuff)
	"oats": ["#cdbb92"],  # theme-lint: ok (house stuff)
	"honey": ["#b08a4c"],  # theme-lint: ok (house stuff)
	"stew": ["#6b4420"],  # theme-lint: ok (house stuff)
	"meat": ["#7a4129", "#6b3722"],  # theme-lint: ok (house stuff)
	"fat": ["#d3b98c"],  # theme-lint: ok (house stuff)
	"root": ["#b57f4c", "#c08a55"],  # theme-lint: ok (house stuff)
	"onion": ["#d8c9a0"],  # theme-lint: ok (house stuff)
	"herb": ["#5d8040", "#4f7036"],  # theme-lint: ok (house stuff)
	"roast": ["#a8622c", "#955224", "#b87236"],  # theme-lint: ok (house stuff)
	"apple": ["#97402c", "#a8562f", "#8d9242"],  # theme-lint: ok (house stuff)
	"cheese": ["#d0ac5e", "#c5a156"],  # theme-lint: ok (house stuff)
	"rind": ["#8a8574"],  # theme-lint: ok (house stuff)
	"bone": ["#d8d0b8"],  # theme-lint: ok (house stuff)
	"leather": ["#5d3a22"],  # theme-lint: ok (house stuff)
	"pip": ["#26211d"],  # theme-lint: ok (house stuff)
	"card": ["#dcd2b4", "#d2c7a6"],  # theme-lint: ok (house stuff)
	"back": ["#7d2f2c"],  # theme-lint: ok (house stuff)
	"wax": ["#e0d3ac", "#d3c598"],  # theme-lint: ok (house stuff)
	"flame": ["#ffae4c"],  # theme-lint: ok (house stuff)
}
const KINDS := {"clay": 2.0, "glaze": 5.0, "plate": 4.0, "copper": 4.0, "wrought": 4.0, "froth": 7.0, "crumb": 7.0, "oats": 7.0, "card": 7.0, "back": 7.0,  # theme-lint: ok (a stuff to draw in)
	"wax": 7.0, "bone": 7.0, "onion": 7.0, "herb": 7.0, "cheese": 7.0, "fat": 7.0, "honey": 7.0, "flame": 5.0}

## In the hand a worked tankard is the size of the mugs on the table, not of a small keg (AiProps.FIT is the voxel one's).
const HELD := {&"tankard": 0.30}

var c: FineCraftT = null


## The mesh of `model`: one surface in the rig's material, as every held thing has.
static func mesh(model: String) -> ArrayMesh:
	var me := new()
	me.c = FineCraftT.new()
	me.c.open_sky = 1.0
	me.c.uneven = 0.055
	me.c.set_roles(ROLES, KINDS)
	me._make(model)
	return me.c.mesh()


func _make(model: String) -> void:
	match model:
		"tankard":
			_tankard()
		"mug_wood", "mug_wood_e":
			_mug_wood(model.ends_with("_e"))
		"mug_clay", "mug_clay_e":
			_mug_clay(model.ends_with("_e"))
		"mug_pewter", "mug_pewter_e":  # theme-lint: ok (a model's key)
			_mug_plate(model.ends_with("_e"))
		"jug_clay":
			_jug()
		"candle_lit":
			_candle()
		"dish_porridge":
			_bowl("clay")
			_disc("oats", Vector3(0, 5.0, 0), 7.2, 0.5)
			_disc("honey", Vector3(0.8, 5.4, -0.6), 2.6, 0.35)
			_spoon(Vector3(3.0, 5.6, 2.0), Vector3(12.0, 8.2, 5.0))
		"dish_stew":
			_bowl("board")
			_disc("stew", Vector3(0, 5.0, 0), 7.2, 0.3)
			for n in 11:
				var a := TAU * float(n) * 0.382
				var at := Vector3(cos(a), 0, sin(a)) * (1.2 + 0.5 * float(n)) + U * 5.0
				_lump(["meat", "root", "onion"][posmod(n, 3)], at, 1.15, 0.9)
			_sprig(Vector3(0.5, 5.8, 0.4), 1.6)
			_spoon(Vector3(3.0, 5.6, 2.0), Vector3(11.0, 8.4, 6.0))
		"dish_trencher":
			_trencher(20.0, 15.0)
			for n2 in 3:
				var z := -3.6 + 2.5 * float(n2)
				c.bar("meat", Vector3(-6.5, 2.4 + 0.3 * float(n2), z), Vector3(1.2, 2.4 + 0.3 * float(n2), z + 0.9), (U + Vector3(0, 0, -0.5)).normalized(), 1.7, 0.5, {"segs": 3, "strips": 2, "edge": 0.3})
				c.bar("fat", Vector3(-6.4, 2.7 + 0.3 * float(n2), z + 1.6), Vector3(1.0, 2.7 + 0.3 * float(n2), z + 2.4), U, 0.3, 0.35, {"segs": 2, "strips": 1, "edge": 0.1})
			_wedge(Vector3(5.0, 1.9, -3.2), 3.4, 1.6, 0.5)
			_lump("root", Vector3(4.2, 1.9, 2.6), 1.3, 1.1)
			_lump("onion", Vector3(6.8, 1.9, 1.6), 1.4, 1.2)
			_sprig(Vector3(-1.6, 3.4, 4.4), 1.6)
			c.bar("plate", Vector3(-5.5, 2.1, 5.9), Vector3(2.5, 2.1, 5.9), U, 0.55, 0.12, {"segs": 1, "strips": 1, "edge": 0.05})
			c.bar("leather", Vector3(2.5, 2.2, 5.9), Vector3(7.0, 2.2, 5.9), U, 0.55, 0.4, {"segs": 1, "strips": 1, "edge": 0.2})
		"dish_pie":
			_trencher(19.0, 17.0)
			_prof("crust", Vector3(0, 1.8, 0), [Vector2(5.6, 0.0), Vector2(6.8, 3.8), Vector2(7.4, 4.1), Vector2(7.1, 5.0), Vector2(6.2, 4.9), Vector2(3.4, 5.8), Vector2(0.0, 6.1)], 14, 0.12)
			for a2 in 3:
				var d := Vector3(cos(TAU * float(a2) / 3.0), 0, sin(TAU * float(a2) / 3.0))
				c.bar("dark", d * 1.0 + U * 7.8, d * 3.2 + U * 7.4, U, 0.25, 0.12, {"segs": 1, "strips": 1, "edge": 0.05})
		"dish_done":
			_trencher(20.0, 15.0)
			c.rod("bone", [Vector3(-5, 2.3, -1), Vector3(0.5, 2.5, 1.4), Vector3(4.6, 2.3, 1.0)], 0.5, 6)
			_lump("bone", Vector3(-5.2, 1.8, -1.0), 0.95, 1.0)
			_lump("bone", Vector3(4.9, 1.8, 1.0), 0.95, 1.0)
			_disc("stew", Vector3(-1.5, 1.8, -3.0), 2.4, 0.06)
			for n3 in 8:
				_lump("crumb", Vector3(-6.0 + 1.7 * float(n3), 1.8, 3.0 + 2.0 * sin(float(n3) * 2.4)), 0.4, 0.4)
		"dish_feast":
			_feast()
		"loaf_round":
			_loaf_round()
		"loaf_cut":
			_loaf_cut()
		"cheese_cut":
			_cheese()
		"dice_cup":
			_dice()
		"card_game":
			_cards()


func _prof(role: String, at: Vector3, prof: Array, sides := 12, each := 0.05, axis := U) -> void:
	var p: Array[Vector2] = []
	for v: Vector2 in prof:
		p.append(v)
	c.turned(role, at, axis, p, mini(sides, 9), maxf(each, 0.09))


func _disc(role: String, at: Vector3, r: float, h: float) -> void:
	_prof(role, at, [Vector2(r, 0.0), Vector2(r * 0.86, h * 0.8), Vector2(0.0, h)], 12, 0.06)


func _lump(role: String, at: Vector3, r: float, tall: float) -> void:
	_prof(role, at, [Vector2(r * 0.7, 0.0), Vector2(r, r * 0.6 * tall), Vector2(r * 0.6, r * 1.3 * tall), Vector2(0.0, r * 1.5 * tall)], 7, 0.12)


func _sprig(at: Vector3, r: float) -> void:
	for n in 5:
		var a := TAU * float(n) / 5.0 + 0.3
		var d := Vector3(cos(a), 0.25, sin(a))
		c.bar("herb", at, at + d * r, U, 0.35, 0.1, {"segs": 1, "strips": 1, "edge": 0.05})


func _spoon(bowl: Vector3, tip: Vector3) -> void:
	c.rod("board", [bowl, bowl.lerp(tip, 0.5) + U * 0.2, tip], 0.4, 5, 0.85)


func _handle(role: String, r: float, lo: float, hi: float, out: float, thick: float) -> void:
	c.rod(role, [Vector3(r - 0.4, lo, 0), Vector3(r + out * 0.8, lo + 0.5, 0), Vector3(r + out, (lo + hi) * 0.5 + 0.6, 0), Vector3(r + out * 0.75, hi, 0), Vector3(r - 0.4, hi + 0.2, 0)], thick, 6)


## What is in a mug whose inside is `r` wide and whose brim is `y` high: ale under its froth, or the dregs.
func _drink(r: float, y: float, empty: bool, at := Vector3.ZERO, axis := U) -> void:
	if empty:
		_prof("dregs", at + axis * (y - 7.0), [Vector2(r, 0.0), Vector2(0.0, 0.1)], 10, 0.02, axis)
		return
	_prof("froth", at + axis * (y - 1.0), [Vector2(r, 0.0), Vector2(r * 1.02, 1.0), Vector2(r * 0.8, 1.7), Vector2(r * 0.35, 1.9), Vector2(0.0, 1.8)], 11, 0.05, axis)


func _mug_wood(empty: bool) -> void:
	_prof("stave", Vector3.ZERO, [Vector2(0.0, 0.2), Vector2(4.7, 0.2), Vector2(4.4, 11.4), Vector2(3.7, 11.4), Vector2(3.8, 4.0)], 12, 0.13)
	for y: float in [1.8, 8.8]:
		c.hoop("wrought", U * y, U, 4.75, 0.55, 12)  # theme-lint: ok (a stuff to draw in)
	_handle("stave", 4.5, 2.6, 8.4, 4.4, 0.75)
	_drink(3.75, 11.2, empty)


func _mug_clay(empty: bool) -> void:
	_prof("clay", Vector3.ZERO, [Vector2(0.0, 0.1), Vector2(3.6, 0.1), Vector2(3.8, 0.7), Vector2(4.7, 3.4), Vector2(4.7, 6.0)], 14, 0.03)
	_prof("glaze", Vector3.ZERO, [Vector2(4.78, 5.9), Vector2(4.5, 8.4), Vector2(4.0, 10.2), Vector2(4.3, 11.5), Vector2(3.7, 11.5), Vector2(3.5, 10.0), Vector2(3.9, 4.0)], 14, 0.03)
	_handle("clay", 4.4, 3.2, 9.4, 4.3, 0.7)
	_drink(3.6, 11.0, empty)


func _mug_plate(empty: bool) -> void:
	_prof("plate", Vector3.ZERO, [Vector2(0.0, 0.1), Vector2(4.9, 0.1), Vector2(4.9, 0.9), Vector2(4.3, 1.6), Vector2(3.9, 11.6), Vector2(4.2, 12.3), Vector2(3.5, 12.3), Vector2(3.5, 5.0)], 14, 0.05)
	c.hoop("plate", U * 6.0, U, 4.2, 0.35, 14)
	_handle("plate", 4.0, 2.6, 10.4, 4.6, 0.6)
	_drink(3.4, 12.0, empty)


## Its axis lies along the forearm (z), the handle over it: the place of the voxel tankard, so the fist is where it was.
func _tankard() -> void:
	var at := Vector3(0.5, -4.5, -3.0)
	var z := Vector3(0, 0, 1)
	_prof("stave", at, [Vector2(0.0, 0.0), Vector2(2.55, 0.0), Vector2(2.35, 6.6), Vector2(1.95, 6.6), Vector2(2.0, 5.2)], 12, 0.13, z)
	for l: float in [1.2, 5.2]:
		c.hoop("wrought", at + z * l, z, 2.55, 0.3, 12)  # theme-lint: ok (a stuff to draw in)
	c.rod("wrought", [Vector3(0.5, -2.2, -1.8), Vector3(0.5, 0.2, -1.8), Vector3(0.5, 0.7, -1.0), Vector3(0.5, 0.7, 1.4), Vector3(0.5, 0.2, 2.2), Vector3(0.5, -2.2, 2.2)], 0.38, 6)  # theme-lint: ok (a stuff to draw in)
	_prof("froth", at + z * 6.2, [Vector2(1.98, 0.0), Vector2(2.05, 0.6), Vector2(1.5, 1.05), Vector2(0.0, 1.15)], 11, 0.05, z)


func _jug() -> void:
	_prof("clay", Vector3.ZERO, [Vector2(0.0, 0.1), Vector2(4.4, 0.1), Vector2(4.8, 1.0), Vector2(7.2, 6.5), Vector2(7.3, 9.0)], 16, 0.03)
	_prof("glaze", Vector3.ZERO, [Vector2(7.38, 8.9), Vector2(6.4, 12.5), Vector2(4.2, 15.8), Vector2(4.0, 18.0), Vector2(5.0, 20.8), Vector2(4.3, 20.8), Vector2(3.4, 18.0)], 16, 0.03)
	_prof("brew", U * 17.8, [Vector2(3.5, 0.0), Vector2(0.0, 0.05)], 12, 0.02)
	c.rod("clay", [Vector3(0, 7.5, 6.6), Vector3(0, 10.0, 9.8), Vector3(0, 14.5, 9.8), Vector3(0, 18.6, 7.2), Vector3(0, 19.2, 4.2)], 0.85, 6)


func _candle() -> void:
	_prof("copper", Vector3.ZERO, [Vector2(0.0, 0.1), Vector2(5.0, 0.1), Vector2(5.8, 1.5), Vector2(5.4, 1.5), Vector2(4.7, 0.6), Vector2(1.9, 0.6), Vector2(1.8, 3.0), Vector2(0.0, 3.0)], 14, 0.05)  # theme-lint: ok (a stuff to draw in)
	c.rod("copper", [Vector3(5.2, 0.9, 0), Vector3(7.2, 0.8, 1.0), Vector3(8.4, 1.2, 0), Vector3(7.2, 0.8, -1.0), Vector3(5.2, 0.9, 0)], 0.35, 5)  # theme-lint: ok (a stuff to draw in)
	_prof("wax", Vector3.ZERO, [Vector2(1.7, 2.6), Vector2(1.45, 5.0), Vector2(1.4, 11.6), Vector2(1.0, 11.9), Vector2(0.0, 11.5)], 9, 0.04)
	c.rod("wax", [Vector3(1.4, 11.4, 0.3), Vector3(1.6, 8.8, 0.4), Vector3(1.65, 6.6, 0.4)], 0.35, 5)
	c.rod("dark", [Vector3(0, 11.5, 0), Vector3(0.1, 12.6, 0)], 0.16, 4)
	c.burn(Vector3(0, 12.2, 0), 3.2)


func _bowl(role: String) -> void:
	_prof(role, Vector3.ZERO, [Vector2(0.0, 0.1), Vector2(4.0, 0.1), Vector2(4.2, 0.8), Vector2(7.2, 3.0), Vector2(8.4, 6.0), Vector2(7.8, 6.1), Vector2(7.0, 4.2)], 16, 0.05)


## A board with its corners off and a groove for the gravy, its handle to the side.
func _trencher(long: float, wide: float) -> void:
	var half := wide * 0.5
	for n in 3:
		var z := -half + wide * (float(n) + 0.5) / 3.0
		var short := 0.0 if n == 1 else 0.8
		c.bar("board", Vector3(-long * 0.5 + short, 0.95, z), Vector3(long * 0.5 - short, 0.95, z), U, wide / 6.0, 0.85, {"segs": 3, "strips": 2, "edge": 0.25})


func _wedge(at: Vector3, r: float, tall: float, yaw: float) -> void:
	var d := Vector3(cos(yaw), 0, sin(yaw))
	c.bar("crust", at - d * r + U * tall * 0.5, at + d * r + U * tall * 0.5, U, r * 0.62, tall * 0.5, {"segs": 2, "strips": 1, "edge": 0.5})
	c.bar("crumb", at - d * r * 0.8 + U * (tall + 0.05), at + d * r * 0.8 + U * (tall + 0.05), U, r * 0.46, 0.1, {"segs": 2, "strips": 2, "edge": 0.05})


## The board in the middle of the table: a roast fowl, apples and onions heaped round it, a heel of bread, leaves under all.
func _feast() -> void:
	_trencher(23.0, 16.0)
	for n in 9:
		var a := TAU * float(n) / 9.0 + 0.2
		_sprig(Vector3(cos(a) * 7.6, 1.9, sin(a) * 5.2), 1.9)
	_prof("roast", Vector3(-6.0, 5.0, 0), [Vector2(0.0, 0.0), Vector2(2.2, 0.4), Vector2(3.6, 2.6), Vector2(4.1, 5.2), Vector2(3.4, 8.4), Vector2(1.7, 10.6), Vector2(0.0, 11.2)], 9, 0.10, Vector3(1, 0.06, 0).normalized())
	for s: float in [-1.0, 1.0]:                                 # its legs drawn up, a knuckle at each end; its wings
		_prof("roast", Vector3(-0.6, 4.4, s * 3.0), [Vector2(0.0, 0.0), Vector2(1.7, 0.7), Vector2(1.9, 2.2), Vector2(0.8, 4.6), Vector2(0.0, 5.0)], 7, 0.10, Vector3(0.85, 0.42, s * 0.1).normalized())
		c.rod("bone", [Vector3(3.4, 6.3, s * 3.4), Vector3(5.0, 7.0, s * 3.5)], 0.42, 5)
		_lump("bone", Vector3(5.1, 6.6, s * 3.5), 0.7, 0.8)
		_prof("roast", Vector3(-4.4, 5.4, s * 3.3), [Vector2(0.0, 0.0), Vector2(1.0, 0.6), Vector2(0.9, 2.6), Vector2(0.0, 3.6)], 6, 0.10, Vector3(0.9, -0.25, s * 0.25).normalized())
	for f: Array in [[7.9, 1.8, -2.6, 1.9], [8.3, 1.8, 1.4, 2.0], [9.0, 4.0, -0.7, 1.7], [5.2, 1.8, 5.2, 1.7], [-8.8, 1.8, 3.4, 1.9], [-9.2, 1.8, -0.4, 1.7], [-7.0, 1.8, -5.0, 1.8]]:
		var r := float(f[3])
		_prof("apple", Vector3(float(f[0]), float(f[1]), float(f[2])), [Vector2(r * 0.5, 0.0), Vector2(r, r * 0.8), Vector2(r * 0.85, r * 1.45), Vector2(r * 0.3, r * 1.75), Vector2(0.0, r * 1.5)], 8, 0.08)
	for g: Array in [["onion", 1.6, 5.8], ["root", -1.8, 6.0], ["onion", -4.6, 5.6], ["root", 2.2, -5.8], ["onion", -1.2, -5.9]]:
		_lump(String(g[0]), Vector3(float(g[1]), 1.8, float(g[2])), 1.45, 1.1)


func _loaf_round() -> void:
	_prof("crust", Vector3.ZERO, [Vector2(0.0, 0.1), Vector2(7.6, 0.1), Vector2(8.7, 1.8), Vector2(8.0, 4.2), Vector2(5.4, 6.2), Vector2(2.4, 6.9), Vector2(0.0, 7.0)], 15, 0.07)
	for d: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		c.bar("crumb", -d * 4.2 + U * 6.55, d * 4.2 + U * 6.55, U, 0.4, 0.35, {"segs": 1, "strips": 1, "edge": 0.1})


## A long loaf on its board, two slices off it.
func _loaf_cut() -> void:
	for n in 3:
		var x := -4.4 + 5.0 * float(n)
		c.bar("board", Vector3(x, 0.7, -18.0), Vector3(x, 0.7, 8.0), U, 2.5, 0.65, {"segs": 3, "strips": 2, "edge": 0.25})
	var z := Vector3(0, 0, 1)
	_prof("crust", Vector3(0.6, 4.3, -16.5), [Vector2(0.0, 0.0), Vector2(2.4, 0.5), Vector2(3.6, 2.4), Vector2(4.2, 7.0), Vector2(4.1, 15.0)], 12, 0.08, z)
	_prof("crumb", Vector3(0.6, 4.3, -1.5), [Vector2(4.1, 0.0), Vector2(3.7, 0.12), Vector2(0.0, 0.12)], 12, 0.02, z)
	for n2 in 3:
		c.bar("dark", Vector3(-1.4, 8.1, -13.0 + 3.6 * float(n2)), Vector3(2.6, 8.1, -11.6 + 3.6 * float(n2)), U, 0.18, 0.2, {"segs": 1, "strips": 1, "edge": 0.05})
	for s: float in [0.8, 3.6]:
		var lean := Vector3(0, 0.62, 0.78)
		var at := Vector3(0.6, 3.2, s)
		_prof("crust", at, [Vector2(0.0, 0.0), Vector2(3.7, 0.0), Vector2(3.8, 1.1)], 12, 0.06, lean)
		_prof("crumb", at, [Vector2(3.8, 1.1), Vector2(3.4, 1.2), Vector2(0.0, 1.2)], 12, 0.02, lean)
	for n3 in 6:
		_lump("crumb", Vector3(-4.0 + 1.7 * float(n3), 1.35, 6.0 + sin(float(n3) * 2.1)), 0.35, 0.5)


## Three quarters of a cheese on a round board, the quarter cut out of it lying by.
func _cheese() -> void:
	_prof("board", Vector3.ZERO, [Vector2(0.0, 0.1), Vector2(10.4, 0.1), Vector2(10.6, 0.6), Vector2(10.4, 1.3), Vector2(0.0, 1.3)], 18, 0.06)
	var r := 6.8
	var o := Vector3(-1.4, 1.3, -1.4)
	for n in 12:
		var a0 := TAU * 0.25 + TAU * 0.75 * float(n) / 12.0
		var a1 := TAU * 0.25 + TAU * 0.75 * float(n + 1) / 12.0
		_slice(o, a0, a1, r, 5.0, n == 0, n == 11)
	_slice(Vector3(3.0, 1.3, 3.0), 0.5, 0.95, 5.6, 4.4, true, true)


func _slice(o: Vector3, a0: float, a1: float, r: float, h: float, first: bool, last: bool) -> void:
	var p := o + Vector3(cos(a0), 0, sin(a0)) * r
	var q := o + Vector3(cos(a1), 0, sin(a1)) * r
	var up := U * h
	var rind := c.col("rind", 0.5, 1.0)
	var body := c.col("cheese", 0.3, 1.0)
	c.quad(p, q, q + up, p + up, (p + q - o * 2.0).normalized(), rind, rind, rind, rind, 7.0)
	c.quad(o + up, p + up, q + up, o.lerp(q, 0.5) + up, U, rind, rind, rind, rind, 7.0)
	if first:
		c.quad(o, p, p + up, o + up, Vector3(sin(a0), 0, -cos(a0)), body, body, body, body, 7.0)
	if last:
		c.quad(q, o, o + up, q + up, Vector3(-sin(a1), 0, cos(a1)), body, body, body, body, 7.0)


func _die(at: Vector3, yaw: float) -> void:
	var u := Vector3(cos(yaw), 0, sin(yaw))
	c.bar("bone", at + U * 0.9 - u * 0.9, at + U * 0.9 + u * 0.9, U, 0.9, 0.9, {"segs": 1, "strips": 1, "edge": 0.2})
	for d: float in [-0.45, 0.0, 0.45]:
		_prof("pip", at + U * 1.8 + u * d + Vector3(-u.z, 0, u.x) * d, [Vector2(0.2, 0.0), Vector2(0.0, 0.03)], 6, 0.0)


func _dice() -> void:
	_prof("leather", Vector3(-7.0, 0, 0), [Vector2(0.0, 0.1), Vector2(3.6, 0.1), Vector2(3.4, 1.0), Vector2(3.7, 8.0), Vector2(3.95, 8.6), Vector2(3.3, 8.6), Vector2(3.0, 2.0), Vector2(0.0, 2.0)], 14, 0.06)
	c.hoop("copper", Vector3(-7.0, 1.6, 0), U, 3.7, 0.3, 14)  # theme-lint: ok (a stuff to draw in)
	_die(Vector3(1.0, 0, 2.6), 0.4)
	_die(Vector3(4.4, 0, -1.6), 1.1)
	_die(Vector3(6.6, 0, 3.4), 0.1)
	for n in 5:
		_prof("copper", Vector3(9.4 + 0.5 * sin(float(n) * 2.0), 0.45 * float(posmod(n, 3)), -4.5 + (0.0 if n < 3 else 3.2)), [Vector2(1.2, 0.0), Vector2(1.2, 0.4), Vector2(0.0, 0.42)], 10, 0.05)  # theme-lint: ok (a stuff to draw in)


func _card(at: Vector3, yaw: float, role: String) -> void:
	var u := Vector3(cos(yaw), 0, sin(yaw))
	c.bar(role, at - u * 2.6, at + u * 2.6, U, 1.8, 0.09, {"segs": 1, "strips": 1, "edge": 0.03})


func _cards() -> void:
	for n in 7:
		_card(Vector3(0.2, 0.15 + 0.2 * float(n), 0.1), 0.05 * sin(float(n) * 3.0), "card")
	_card(Vector3(0.2, 1.6, 0.1), 0.06, "back")
	for h: Array in [[2.5, 6.0, 0.4], [4.2, 6.3, 0.0], [5.9, 5.6, -0.4]]:
		var at := Vector3(float(h[0]) + 1.0, 0.15 + 0.06 * float(h[0]), float(h[1]))
		_card(at, PI * 0.5 + float(h[2]), "card")
		_prof("back" if float(h[2]) != 0.0 else "pip", at + U * 0.1, [Vector2(0.5, 0.0), Vector2(0.0, 0.03)], 4, 0.0)

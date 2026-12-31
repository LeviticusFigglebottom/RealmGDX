class_name DbBarrowRefuge
extends Node3D
## The small chamber off one of the first halls of dungeon slot 0, behind a real door: somebody can shut himself in there and be heard
## through it. BarrowHalls.dig_refuge digs it last of all, so that nothing else of the place is laid otherwise for it.
## For whoever tells a story here (the first errand), all of it on `ValleyWorld.barrow.refuge`:
##   outside() / inside() / behind()   where the hero stands to be heard, where the one within stands, a corner beside the way in (world)
##   is_open(), open(slot)     the door, kept in the save; `opened` is given once it stands open
##   way_back_clear()          nobody who fights is left between this door and the way out
##   voice                     a Callable (asked: StringName, slot: int) -> String, set while somebody is within: &"prompt" gives the HUD's
##                             words at the door, &"use" is the key there and gives words for the HUD ("" for none). It opens the door by open().
## With no voice it is a door like any other: the key opens it.

signal opened

const HOOP := &"iron"                   # theme-lint: ok (a voxel group of the palette)
const S := 1.0 / 16.0
const ID := "refuge"

var site: DbBarrow = null
var at := {}                                  # survey's row
var voice := Callable()
var _leaf: StaticBody3D = null
var _bench: Node3D = null
var _light: OmniLight3D = null
var _open := false


# ------------------------------------------------------------------ on the worker

## {lo, hi, dir, face, wide, high, host, out (cell before the door), within, aside (cells)}; {} where none was dug.
static func survey(p: DungeonGrammar.Plan, reach: Dictionary) -> Dictionary:
	var u: Dictionary = p.refuge
	if u.is_empty():
		return {}
	var dir: Vector3i = u.dir
	var side := Vector3i(absi(dir.z), 0, absi(dir.x))
	var face: Vector3i = u.face
	var out := DbBarrowTraps._stand(reach, face.x - dir.x * 12, face.z - dir.z * 12, face.y, 6)
	var mid: Vector3i = u.home
	var within := DbBarrowTraps._stand(reach, mid.x, mid.z, face.y, 6)
	var aside := DbBarrowTraps._stand(reach, mid.x + side.x * 10 + dir.x * 6, mid.z + side.z * 10 + dir.z * 6, face.y, 6)
	if out.x < 0 or within.x < 0:
		return {}
	var row := u.duplicate()
	row.merge({out = out, within = within, aside = aside if aside.x >= 0 else within})
	return row


# ------------------------------------------------------------------ when the place stands

func setup(p_site: DbBarrow, root: Node3D, found: Dictionary, visuals: bool) -> void:
	site = p_site
	at = found
	name = "BarrowRefuge"
	root.add_child(self)
	_hang(visuals)
	_set_open(is_open(), true)


func _w(c: Vector3i) -> Vector3:
	return site._stand_world(DbBarrow.HERE, c)


func outside() -> Vector3:
	return _w(at.out)


func inside() -> Vector3:
	return _w(at.within)


func behind() -> Vector3:
	return _w(at.aside)


func is_open() -> bool:
	var s := SiteDungeonSave.of(site.world.get(&"session")) if site.world.get(&"session") != null else null
	return s != null and (s.site_state(DbBarrow.site_id_of()).get("oneways_opened", []) as Array).has(ID)


func open(slot: int) -> void:
	var s: Object = site.world.get(&"session")
	if s != null and s.has_method(&"submit_sim_command"):
		s.call(&"submit_sim_command", slot, &"site_dungeon_progress", {site_id = DbBarrow.site_id_of(), action = "open_oneway", arg = ID})
	if not _open:
		_set_open(true, not is_inside_tree())


## Nobody who would fight him is left in the halls between this door and the way out (those of the king's hall keep to it).
func way_back_clear() -> bool:
	var best: DungeonBestiary = site.slots[DbBarrow.HERE].bestiary
	for rec: Dictionary in best.occupants:
		if not bool(rec.alive) or bool(rec.get("db_seated", false)):
			continue
		if (at.back as Array).has(String(rec.room_id)):
			return false
		if bool(rec.awake) and best.cell_to_world(rec.cell).distance_to(outside()) < 12.0:      # one of another hall who has come after him
			return false
	return true


func _process(_dt: float) -> void:
	if Engine.get_process_frames() % 20 == 0 and is_open() != _open:
		_set_open(is_open(), true)               # a load, or another player's hand


# ------------------------------------------------------------------ the interact key

func use_points(w: Vector3) -> Dictionary:
	var d := outside().distance_to(w)
	return {"door": {pos = outside()}} if d < 1.5 and (not _open or voice.is_valid() and prompt("door") != "") else {}


func prompt(_id: String) -> String:
	if voice.is_valid():
		return String(voice.call(&"prompt", 0))
	return "" if _open else String((DbBarrow.text().get("refuge", {}) as Dictionary).get("door_prompt", ""))


func use(_id: String, slot: int) -> String:
	if voice.is_valid():
		return String(voice.call(&"use", slot))
	open(slot)
	return String((DbBarrow.text().get("refuge", {}) as Dictionary).get("empty", ""))


# ------------------------------------------------------------------ the door

## One leaf of old planks with two bands, on its hinge at the left; within, the bench that stood against it.
func _hang(visuals: bool) -> void:
	var dir: Vector3i = at.dir
	var wide := int(at.wide)
	var high := int(at.high)
	var side := Vector3(-dir.z, 0.0, dir.x)
	var basis_in := Basis(side, Vector3.UP, -Vector3(dir))         # its z looks out at who stands before it
	var face := _w(at.face) - Vector3(0.0, 0.3 * S, 0.0)
	_leaf = StaticBody3D.new()
	_leaf.name = "Leaf"
	_leaf.collision_layer = 1
	_leaf.collision_mask = 0
	add_child(_leaf)
	_leaf.global_transform = Transform3D(basis_in, face - side * wide * 0.5 * S + Vector3(dir) * 2.0 * S)
	_leaf.set_meta(&"shut", _leaf.transform.basis)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(wide, high, 2.0) * S
	cs.shape = b
	cs.position = Vector3(wide * 0.5, high * 0.5, 0.0) * S
	_leaf.add_child(cs)
	_bench = Node3D.new()
	_bench.name = "Bench"
	add_child(_bench)
	if not visuals:
		return
	var m := MeshInstance3D.new()
	m.mesh = _planks(wide, high)
	ValleySiteDungeons._dress_mesh(m, site.world.get(&"dungeon_view"))
	_leaf.add_child(m)
	var bm := MeshInstance3D.new()
	bm.mesh = _bench_mesh()
	ValleySiteDungeons._dress_mesh(bm, site.world.get(&"dungeon_view"))
	_bench.add_child(bm)
	_bench.global_basis = basis_in
	_light = OmniLight3D.new()                                     # the candle end he has with him: it shows under the door
	_light.light_color = Color("ffb361")   # theme-lint: ok (candle light, as every flame of the place)
	_light.light_energy = 1.4
	_light.omni_range = 3.2
	add_child(_light)
	# what whoever sleeps here has: a heap of straw with his blanket thrown back, beyond the middle, and the candle end in the corner
	var home := _w(at.home) - Vector3(0.0, 0.3 * S, 0.0)
	var along := Vector3(absi(dir.z), 0.0, absi(dir.x))
	for q: Array in [["Bed", _bed_mesh(), Vector3(dir) * 7.0 - along * 4.0], ["Candle", _candle_mesh(), Vector3(dir) * 8.0 + along * 13.0]]:
		var part := MeshInstance3D.new()
		part.name = String(q[0])
		part.mesh = q[1]
		ValleySiteDungeons._dress_mesh(part, site.world.get(&"dungeon_view"))
		add_child(part)
		part.global_transform = Transform3D(basis_in, home + (q[2] as Vector3) * S)
	_light.global_position = home + (Vector3(dir) * 8.0 + along * 13.0) * S + Vector3(0.0, 0.5, 0.0)


static func _new_builder(size: Vector3i) -> DungeonGrammar._GrammarBuilder:
	var p := DungeonGrammar.Plan.new()
	p.size = size
	var b := DungeonGrammar._GrammarBuilder.new(p)
	b.create_volume()
	return b


static func _planks(wide: int, high: int) -> Mesh:
	var b := _new_builder(Vector3i(wide + 2, high + 2, 6))
	var x := 0
	var n := 0
	while x < wide:
		var w := mini(4 + n % 2, wide - x)
		b.box(Vector3i(x + 1, 1 + n % 2, 2), Vector3i(x + w, high - (n * 3) % 2, 4), &"dplank")       # a finger's gap between two planks
		b.box(Vector3i(x + w, 1, 2), Vector3i(x + w + 1, high, 3), &"dtimber")
		x += w
		n += 1
	for y: int in [6, high - 9]:
		b.box(Vector3i(1, y, 1), Vector3i(wide, y + 3, 2), &"dtimber")
		b.box(Vector3i(1, y + 1, 4), Vector3i(wide - 3, y + 2, 5), HOOP)
	b.box(Vector3i(wide - 3, high / 2, 4), Vector3i(wide - 1, high / 2 + 4, 5), HOOP)
	return b.volume.build_mesh_merged(Vector2i.ZERO, Vector2i(wide + 2, 6), S, Vector3(-1.0, 0.0, -3.0))


static func _bench_mesh() -> Mesh:
	var b := _new_builder(Vector3i(24, 12, 10))
	b.box(Vector3i(1, 7, 1), Vector3i(23, 9, 8), &"dplank")
	for x: int in [3, 18]:
		b.box(Vector3i(x, 0, 2), Vector3i(x + 2, 7, 7), &"dtimber")
	return b.volume.build_mesh_merged(Vector2i.ZERO, Vector2i(24, 10), S, Vector3(-12.0, 0.0, -5.0))


## Straw heaped higher at the head, uneven at its edge, and half of it under a blanket.
static func _bed_mesh() -> Mesh:
	var b := _new_builder(Vector3i(26, 8, 14))
	for z in range(1, 13):
		for x in range(1, 25):
			var edge := mini(mini(x - 1, 24 - x), mini(z - 1, 12 - z))
			var h := int(VoxelVolume.hash3(x / 2, 7, z / 2) * 2.6)
			if edge == 0 and h == 0:
				continue                                   # straw strewn, not cut to a rule
			var top := mini(edge, 2) + (2 if x > 18 else 0) + mini(h, 1)
			b.box(Vector3i(x, 0, z), Vector3i(x + 1, top + 1, z + 1), &"straw")
			if x < 15 - int(VoxelVolume.hash3(3, 1, z) * 3.0) and z > 1:
				b.put(x, top + 1, z, &"coat")
	return b.volume.build_mesh_merged(Vector2i.ZERO, Vector2i(26, 14), S, Vector3(-13.0, 0.0, -7.0))


static func _candle_mesh() -> Mesh:
	var b := _new_builder(Vector3i(8, 10, 8))
	b.box(Vector3i(2, 0, 2), Vector3i(6, 1, 6), &"dplank")
	b.box(Vector3i(3, 1, 3), Vector3i(5, 4, 5), &"wax")
	b.box(Vector3i(3, 4, 3), Vector3i(4, 6, 4), &"ember")
	return b.volume.build_mesh_merged(Vector2i.ZERO, Vector2i(8, 8), S, Vector3(-4.0, 0.0, -4.0))


func _set_open(on: bool, at_once: bool) -> void:
	_open = on
	var ways: DungeonPaths = site.slots[DbBarrow.HERE].bestiary.paths
	if ways != null and on:
		ways.open_door(ID)
	elif ways != null and not ways.shut.has(ID):
		ways.shut_door(ID, at.lo, at.hi)
	var shut: Basis = _leaf.get_meta(&"shut")
	var to := shut * Basis(Vector3.UP, 1.5) if on else shut        # inward, against the wall of the chamber
	var dir := Vector3(at.dir as Vector3i)
	var floor_at := _w(at.face) - Vector3(0.0, 0.3 * S, 0.0)
	_bench.global_position = floor_at + dir * (9.0 if not on else 26.0) * S + (Vector3(-dir.z, 0.0, dir.x) * 12.0 * S if on else Vector3.ZERO)
	if at_once:
		_leaf.transform.basis = to
	else:
		var from := Quaternion(_leaf.transform.basis)
		var goal := Quaternion(to)
		create_tween().tween_method(func(k: float) -> void: _leaf.transform.basis = Basis(from.slerp(goal, k)), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
		var v: Variant = site.world.get_parent().get(&"sound_bank") if site.world.get_parent() != null else null
		if v is SoundBank and is_instance_valid(v):
			(v as SoundBank).play_3d(&"door_open", _leaf.global_position, SoundBank.BUS_SFX, 12, DbBarrow.HERE, 1.0, 3.0, 24.0, "")
	if on:
		opened.emit()

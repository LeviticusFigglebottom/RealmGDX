class_name BarrowHero
extends Node3D
## Dungeons lane: who lies on the bier at the end of the Hollowbone Barrow, and the stone at his head with its words.
## He is carved: one of the people's own figures (PersonFoe's way: a description, sculpted once on a worker) in one worn
## stone, half sunk in the slab it was cut from, hands folded over the hilt of a true sword, his shield against the bier.
## He never moves: when his face has closed its eyes the rig is put to sleep. Without the sculptor (headless) the bier is bare.
## The stone's face is cut in cells half the level's size. All of it is dressed by data/themes/<theme>/dungeons/hollowbone.json.
## Under BarrowEnd. BarrowHalls.lay_the_hero built the bier and the body of the stone, and left the place for both.

const S := 1.0 / 16.0
const F := S * 0.5                    # a cell of the stone's face
const FACE := Vector3i(78, 108, 4)    # the stone's face in those cells: as wide and high as its body, and room for moss before it
const SETTLE_S := 2.5                 # drawn for this long he has shut his eyes, and is left as he is
const TOP := 11.0                     # the cloth he lies on, in voxels over the floor
const SLAB := Vector3(32.0, 1.9, 11.0)    # the slab he was cut from, on the cloth (voxels: along him, up, across)
const CARVED := preload("res://scenes/valley/stone_figure.gdshader")
## Letters five wide and seven high (an I three wide), a row a string.
const LETTERS := {
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"], "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
	"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"], "F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
	"H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"], "I": ["111", "010", "010", "010", "010", "010", "111"],
	"L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"], "N": ["10001", "11001", "11001", "10101", "10011", "10011", "10001"],
	"O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"], "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
	"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"], "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
}

var rig: CrowdRig = null
var _row: Dictionary = {}
var _bier: Dictionary = {}
var _got: Array = [null]
var _task := -1
var _seen_s := 0.0
var _stone: ShaderMaterial = null


## `at`: world place of a voxel position of the level. `biome`: the level's, whose stone the walls are of.
static func lay(under: Node3D, bier: Dictionary, row: Dictionary, words: Array, at: Callable, biome: StringName, view: Variant) -> BarrowHero:
	var n := BarrowHero.new()
	n.name = "Hero"
	n._row = row
	n._bier = bier
	under.add_child(n)
	var c := Vector3(bier["at"] as Vector3i) + Vector3(0.5, 0.0, 0.5)
	n.global_position = at.call(c)
	var toward := Vector3(bier["toward"] as Vector3i)
	var stone := _stone_mesh(words, biome, view)
	n.add_child(stone)
	stone.global_position = at.call(c + toward * 15.5)
	stone.rotation.y = atan2(toward.x, toward.z)
	n._lean_shield()
	n._ask()
	return n


# ------------------------------------------------------------------ himself

func _ask() -> void:
	set_process(false)
	if not FigureModel.usable():
		return
	PersonFoe.warm_up()                 # what the description code fills lazily, on the main thread
	var got := _got
	var r: Dictionary = _row["figure"]
	_task = WorkerThreadPool.add_task(func() -> void: got[0] = PersonFoe._describe(r, 0x0F0D, true), false, "BarrowHero")
	set_process(true)


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		if _got[0] is Dictionary and bool((_got[0] as Dictionary)["ok"]):
			_raise((_got[0] as Dictionary)["desc"] as Dictionary)
		_got[0] = null
	zzt = LoadTrace.zz(zzt, "barrow_hero.gd _process:83")
	if rig == null:
		set_process(false)
		return
	zzt = LoadTrace.zz(zzt, "barrow_hero.gd _process:86")
	_carve()                            # a mesh for near by comes a little later, with paint on it
	zzt = LoadTrace.zz(zzt, "barrow_hero.gd _process:87")
	_seen_s += dt
	zzt = LoadTrace.zz(zzt, "barrow_hero.gd _process:88")
	if _seen_s > SETTLE_S:
		rig.set_process(false)
		set_process(false)


func _raise(desc: Dictionary) -> void:
	rig = CrowdRig.from_desc(desc, RigBake.material(), null)
	rig.name = "Orrin"
	add_child(rig)
	rig.set_mood(&"asleep")
	_carve()
	rig.fists = true
	var sword := WeaponKit.make_archetype(String(_row["sword"][0]), String(_row["sword"][1]))
	if sword != null:
		# On his breast, the point to his feet, flat on the mail: under his hands, in the trunk's own frame.
		(rig.bones[&"torso"] as Node3D).add_child(sword)
		sword.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(1, 0, 0)), Vector3(0.0, 1.9, 2.85) * S) * Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(6.5)), Vector3.ZERO)
	rig.set_pose(RigAnimator._to_radians(pose()))
	# He looks up, his head to the left of one who stands before him.
	var right := Vector3(_bier["right"] as Vector3i)
	var b := Basis(Vector3.UP, 0.0)
	b.y = -right
	b.z = Vector3.UP
	b.x = b.y.cross(b.z)
	rig.transform = Transform3D(b, right * 13.5 * S + Vector3.UP * (TOP + float(_row["lies_at"])) * S)


## All of him and the slab under him in one stone. The sword keeps its own material.
func _carve() -> void:
	if _stone == null:
		_stone = ShaderMaterial.new()
		_stone.shader = CARVED
		_stone.set_shader_parameter(&"stone", Color.html(String(_row["stone"])))
		var right := Vector3(_bier["right"] as Vector3i)
		for piece: Array in [[SLAB, 0.0, 0.0], [Vector3(6.5, 1.0, 8.5), SLAB.y, -11.5]]:      # and the cushion under his head
			var size: Vector3 = piece[0]
			var box := BoxMesh.new()
			box.size = size * S
			var m := MeshInstance3D.new()
			m.mesh = box
			m.material_override = _stone
			add_child(m)
			m.basis = Basis(right, Vector3.UP, right.cross(Vector3.UP))
			m.position = right * float(piece[2]) * S + Vector3.UP * (TOP + float(piece[1]) + size.y * 0.5) * S
	for sk in rig.skins:
		sk.material_override = _stone


## The one pose he has: straight, the feet fallen a little apart, both hands over the hilt.
static func pose() -> Dictionary:
	var p := RigPoseKit.pose({
		"head": Vector3(6, 0, 0),
		"r": {"fist": RigPoseKit.to_board(Vector3(-0.35, 2.7, 3.0)), "fwd": Vector3(0.12, 1.0, 0.0), "up": Vector3(-1.0, 0.1, -0.12), "pole": Vector3(-1.0, -0.5, -0.4)},
		"l": {"fist": RigPoseKit.to_board(Vector3(0.35, 1.2, 3.0)), "fwd": Vector3(-0.12, 1.0, 0.0), "up": Vector3(1.0, 0.1, -0.12), "pole": Vector3(1.0, -0.5, -0.4)},
	})
	p[&"upper_leg_r"] = Vector3(0, 0, -2)
	p[&"upper_leg_l"] = Vector3(0, 0, 2)
	p[&"foot_r"] = Vector3(24, -14, 0)
	p[&"foot_l"] = Vector3(20, 18, 0)
	return p


## His shield stands on the bier's step and leans at the slab, before his feet.
func _lean_shield() -> void:
	var sh := WeaponKit.make_shield(String(_row["shield"][0]), String(_row["shield"][1]))
	if sh == null:
		return
	add_child(sh)
	var out := -Vector3(_bier["toward"] as Vector3i)
	var right := Vector3(_bier["right"] as Vector3i)
	var z := (out + Vector3.UP * 0.24).normalized()
	var x := Vector3.UP.cross(z).normalized()
	var b := Basis(x, z.cross(x), z) * Basis(Vector3(0, 0, 1), deg_to_rad(float(_row["shield"][2])))
	var low := INF
	for m: MeshInstance3D in sh.find_children("*", "MeshInstance3D", true, false):
		var to_sh := Transform3D.IDENTITY
		var at: Node = m
		while at != sh:
			to_sh = (at as Node3D).transform * to_sh
			at = at.get_parent()
		var box := to_sh * m.get_aabb()
		for i in 8:
			low = minf(low, (b * box.get_endpoint(i)).y)
	if not is_finite(low):
		low = -0.35
	sh.transform = Transform3D(b, right * 15.0 * S + out * 10.6 * S + Vector3.UP * (2.0 * S - low))


# ------------------------------------------------------------------ the stone

## The face of the stone: the walls' stone, words cut one cell deep with the light on their lower edge, a crack, moss at its foot.
static func _stone_mesh(words: Array, biome: StringName, view: Variant) -> MeshInstance3D:
	var p := DungeonGrammar.Plan.new()
	p.biome = biome
	p.size = FACE
	var b := DungeonGrammar._GrammarBuilder.new(p)
	b.create_volume()
	var half := FACE.x >> 1
	for y in FACE.y:
		var reach := stone_half(y >> 1) * 2 + 1
		for x in FACE.x:
			if absi(x - half) > reach:
				continue
			var worn := VoxelVolume.hash3(x >> 1, y >> 1, 5)
			var edge := absi(x - half) > reach - 3 or y > FACE.y - 5
			b.put(x, y, 3, &"cstone", 0)
			if edge and worn < 0.3:
				continue                          # chipped along its edges
			b.put(x, y, 2, &"cstone", int(VoxelVolume.value_noise(x / 13.0, y / 8.0, 21) * 1.7 + worn * 0.8))
	var y := 94
	for li in words.size():
		var line := String(words[li])
		var wide := -2
		for ch in line:
			wide += String((LETTERS[ch] as Array)[0]).length() + 2
		var at := -(wide >> 1)
		for ci in line.length():
			var rows: Array = LETTERS[line[ci]]
			var slip := int(VoxelVolume.hash3(li, ci, 77) * 2.99) - 1           # nobody drew lines for the mason
			for row in rows.size():
				for col in String(rows[row]).length():
					if String(rows[row])[col] != "1":
						continue
					var cx := half - (at + col)                             # he who reads it sees the face from its -z side
					var cy := y - row + (slip if ci > 0 else 0)
					b.volume.set_voxel(cx, cy, 2, 0)
					b.put(cx, cy, 3, &"dark", 0)
			for row in rows.size():                                         # the lower lip of each cut catches the candles
				for col in String(rows[row]).length():
					if String(rows[row])[col] == "1" and (row == rows.size() - 1 or String(rows[row + 1])[col] != "1"):
						b.put(half - (at + col), y - row - 1 + (slip if ci > 0 else 0), 2, &"cstone", 4)
			at += String(rows[0]).length() + 2
		y -= 12
	# One crack, from the right shoulder down past the words.
	var crack := half - 31.0
	for down in range(100, 26, -1):
		crack += VoxelVolume.hash3(down, 3, 41) * 1.7 - 0.62
		var cx := roundi(crack)
		b.volume.set_voxel(cx, down, 2, 0)
		b.put(cx, down, 3, &"dark", 0)
	for x in FACE.x:
		if absi(x - half) > stone_half(0) * 2 + 1:
			continue
		var high := int(VoxelVolume.value_noise(x / 7.0, 2.0, 33) * 26.0 * (0.45 + absf(x - half) / half))
		for up in high:
			if VoxelVolume.hash3(x, up, 8) < 0.82:
				b.put(x, up, 2, &"dmoss", int(VoxelVolume.hash3(x, up, 12) * 2.99))
				if VoxelVolume.hash3(x >> 1, up >> 1, 15) < 0.4:
					b.put(x, up, 1, &"dmoss", 1 + int(VoxelVolume.hash3(up, x, 12) * 1.99))
	var m := MeshInstance3D.new()
	m.name = "Stone"
	m.mesh = b.volume.build_mesh_merged(Vector2i.ZERO, Vector2i(FACE.x, FACE.z), F, Vector3(-(half + 0.5), 0.0, -float(FACE.z)))
	ValleySiteDungeons._dress_mesh(m, view)
	return m


## Half the stone's width (voxels) at a height: straight sides and a round head.
static func stone_half(up: int) -> int:
	return 19 - (0 if up < 44 else ((up - 43) * (up - 43)) >> 3)

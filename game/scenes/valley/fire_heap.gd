class_name FireHeap
extends Node3D
## What lies on the heap of a burning house. The simulation's ash settles in even steps and reads as a neat cone of
## tiles; a house comes down with its timbers. Charred beams stick out of the heap and clods break its slope, wherever
## the ash lies deep enough. Drawn only: nothing is put into the simulation, so what counts as lost is what is lost.
##   worker: meshes() once, look(region) after each step (a few columns at a time)
##   main  : show_heap(what look() gave)

const PLACES := 44                # places tried over the site, each with its own piece
const PER_STEP := 4               # columns read per step
const BEAMS := 9                  # the first places hold beams, the rest clods
const DEEP := 4                   # cells of ash a piece needs under it

var _mat: Material
var _meshes: Array = []
var _nodes := {}                  # place -> MeshInstance3D


static func _h(i: int, k: int) -> float:
	return clampf(float(VoxelVolume.hash3(i, k, 7717)), 0.0, 0.9999)


## Four beams and four clods in charred voxels, a few of them still glowing red.
static func meshes() -> Array:
	var out: Array = []
	for i in 8:
		var v := VoxelVolume.new()
		v.create(Vector3i(48, 14, 14))
		for e: Array in [[1, "#2a2420"], [2, "#1f1a17"], [3, "#3a302a"], [4, "#4c4742"]]:
			v.set_palette_entry(int(e[0]), Color.from_string(String(e[1]), Color.BLACK), 0.0, 0.0)
		if i < 4:
			var n := 24 + 6 * i                                  # 1.5 to 2.6 m, three or four voxels thick, burnt thinner to one end
			for x in n:
				var t := 4 if x < n * 0.6 else 3
				for y in t:
					for z in t:
						var edge := int(y == 0 or y == t - 1) + int(z == 0 or z == t - 1)
						var r := _h(x * 31 + y * 7 + z, i + 50)
						if (edge == 2 and r < 0.28) or (x > n - 5 and r < 0.2 * (x - n + 6)):
							continue
						v.set_voxel(x, y + 4, z + 4, 1 + int(_h((x >> 1) + z * 5, i + 90) * 2.99))
		else:
			var c := Vector3(7, 5, 7)
			var half := Vector3(2.5 + _h(i, 1) * 3.0, 1.6 + _h(i, 2) * 1.8, 2.5 + _h(i, 3) * 2.5)
			for x in 14:
				for y in 11:
					for z in 14:
						var d := (Vector3(x, y, z) - c) / half
						if d.length() + (_h(x + 17 * y + 331 * z, i) - 0.5) * 0.5 < 1.0:
							v.set_voxel(x, y, z, 1 + int(_h(x + z * 3 + y * 11, i + 9) * 3.99))
		out.append(v.build_mesh(Vector2i.ZERO, Vector2i(48, 14), 1.0 / 16.0, Vector3(-9.0, -5.5, -6.0) if i < 4 else Vector3(-7.0, -4.0, -7.0)))
	return out


## Worker, right after a step: how deep the ash lies at the next few places: {place: [top (region metres), cells]}.
static func look(r: MatterRegion) -> Dictionary:
	var out := {}
	if not r.has_meta(&"heap_ids"):
		var ids := {}
		for n: String in ["ash", "rubble", "char"]:
			ids[int(r.ids.get(n, -1))] = true       # (the simulation's ids, not the registry's order)
		r.set_meta(&"heap_ids", ids)
	var ash: Dictionary = r.get_meta(&"heap_ids")
	var at := int(r.get_meta(&"heap_at", 0))
	for k in PER_STEP:
		var i: int = posmod(at + k, PLACES)
		var x := int((0.12 + 0.76 * _h(i, 11)) * r.size.x)
		var z := int((0.10 + 0.72 * _h(i, 12)) * r.size.z)
		var top := int(r.volume.get_column_top(x, z))
		var deep := 0
		while deep < 24 and top - deep > 0 and ash.has(int(r.sim.get_cell(Vector3i(x, top - deep, z)))):
			deep += 1
		out[i] = [r.cell_to_world(Vector3(x, top, z)), deep]
	r.set_meta(&"heap_at", posmod(at + PER_STEP, PLACES))
	return out


func setup(mat: Material, built: Array) -> FireHeap:
	_mat = mat
	_meshes = built
	return self


func show_heap(seen: Dictionary) -> void:
	for i: int in seen:
		var deep := int(seen[i][1])
		var n: MeshInstance3D = _nodes.get(i)
		if n == null:
			if deep < DEEP or _meshes.is_empty():
				continue
			n = MeshInstance3D.new()
			n.mesh = _meshes[i % 4 if i < BEAMS else 4 + i % 4]
			n.material_override = _mat
			# a beam leans out of the heap, its thick end in it; a clod only lies turned
			n.basis = Basis.from_euler(Vector3((_h(i, 21) - 0.5) * 0.5, _h(i, 22) * TAU, 0.25 + 0.75 * _h(i, 23) if i < BEAMS else (_h(i, 23) - 0.5) * 0.6))
			add_child(n)
			_nodes[i] = n
		n.visible = deep >= DEEP
		n.position = seen[i][0]

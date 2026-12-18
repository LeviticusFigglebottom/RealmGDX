extends SceneTree
## P1 perf (round ten): the craft prefabs (every M4 and M5 building type and the road props) meshed both ways:
## face per voxel (VoxelVolume.build_mesh) and merged (build_mesh_merged, as VoxelCraft.mesh_of now does). Prints a
## line a prefab with both vertex counts, both times and whether the bounds agree, and the totals:
##   godot --headless --path game --script res://tools/perf/craft_merge_probe.gd -- [seeds=2] [only=house_small]
## Grows on the main thread, one at a time (no workers), so a fault names its prefab in the line before it.

const Craft := preload("res://world/grammar/voxel_craft.gd")
const PROPS: Array[String] = ["milestone", "junction_signpost", "wayside_shrine", "roadside_well", "roadside_campfire",
	"cart_rest", "beehive_garden", "field_corner_scarecrow", "woodcutters_camp", "fallen_tree_detour", "shepherd_fold",
	"hay_rick_and_wain", "hunters_lean_to", "lamp_post"]


func _init() -> void:
	var seeds := 2
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = int(a.get_slice("=", 1))
		elif a.begins_with("only="):
			only = a.get_slice("=", 1)
	var craft := Craft.new()
	var kinds: Array = []
	for t: StringName in M4StructureBuilder.ALL_TYPES:
		kinds.append(["structure", String(t)])
	for t: StringName in M5StructureBuilder.ALL_TYPES:
		kinds.append(["structure", String(t)])
	for t: StringName in CottageGrammar.TYPES:
		kinds.append(["structure", String(t)])
	for t: String in PROPS:
		kinds.append(["prop", t])
	var tot := {"plain": 0, "merged": 0, "plain_ms": 0.0, "merged_ms": 0.0, "n": 0, "bounds_differ": 0}
	for k: Array in kinds:
		if only != "" and String(k[1]) != only:
			continue
		for sd in range(1, seeds + 1):
			print("craft_merge_probe: growing %s %s seed %d" % [k[0], k[1], sd])
			var vol: VoxelVolume = null
			var off := Vector3.ZERO
			if String(k[0]) == "structure":
				var g: Dictionary = craft.grow_structure(String(k[1]), sd)
				vol = g.get("vol") as VoxelVolume
				off = -Vector3(vol.get_size()) * 0.5
			else:
				var pf: Dictionary = craft.build_prop(String(k[1]), sd)
				var m: ArrayMesh = pf.get("mesh")
				print("craft_merge_probe: %s seed %d prop verts %d (through mesh_of)" % [k[1], sd, _verts(m)])
				continue
			if vol == null:
				print("craft_merge_probe: %s seed %d no volume" % [k[1], sd])
				continue
			var sz: Vector3i = vol.get_size()
			var t0 := Time.get_ticks_usec()
			var a: ArrayMesh = vol.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), Craft.S, off)
			var t1 := Time.get_ticks_usec()
			var b: ArrayMesh = vol.build_mesh_merged(Vector2i.ZERO, Vector2i(sz.x, sz.z), Craft.S, off)
			var t2 := Time.get_ticks_usec()
			var va := _verts(a)
			var vb := _verts(b)
			var same := a.get_aabb().is_equal_approx(b.get_aabb()) if a != null and b != null else a == b
			tot["plain"] += va
			tot["merged"] += vb
			tot["plain_ms"] += (t1 - t0) / 1000.0
			tot["merged_ms"] += (t2 - t1) / 1000.0
			tot["n"] += 1
			if not same:
				tot["bounds_differ"] += 1
			print("craft_merge_probe: %s seed %d size %s verts %d -> %d (%.0f%%) ms %.1f -> %.1f bounds %s" % [k[1], sd,
				str(sz), va, vb, 100.0 * float(vb) / maxf(float(va), 1.0), (t1 - t0) / 1000.0, (t2 - t1) / 1000.0,
				"same" if same else "DIFFER"])
	print("craft_merge_probe: TOTAL %s" % str(tot))
	quit(0)


static func _verts(m: ArrayMesh) -> int:
	if m == null:
		return 0
	var v := 0
	for s in m.get_surface_count():
		v += m.surface_get_array_len(s)
	return v

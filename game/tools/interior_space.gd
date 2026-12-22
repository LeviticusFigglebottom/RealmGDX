extends SceneTree
## How much room there is indoors (docs/prod/dungeons/SPACE.md): the largest clear disc of floor in the main room of
## houses as they are generated and furnished, and in the rooms of the vault and the inn, by DungeonSpace.clear_disc at a
## body's height. Reports, judges nothing.
## godot --headless --path game --script res://tools/interior_space.gd -- [n=40] [seed=2000]

const S := 1.0 / 16.0
const BODY := 30


func _initialize() -> void:
	var n := 40
	var seed0 := 2000
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("seed="):
			seed0 = int(a.substr(5))
	var by := {}
	for i in n:
		var pal := VoxelPalette.new()
		var plan := BuildingPlan.generate(seed0 + i, {v2 = true}, pal)
		var size := Vector3i(plan.length_x() + 80, 12 + plan.plate + 80, plan.length_z() + 3 * plan.bay + 80)
		var vol := VoxelVolume.new()
		vol.create(size)
		pal.apply_to(vol)
		vol.fill_box(Vector3i.ZERO, Vector3i(size.x - 1, 11, size.z - 1), pal.groups[&"dirt"][0])
		var c := CottageBuilder.new(vol, pal, plan, Vector3i(40, 12, 30))
		c.build()
		var r := {lo = Vector3i(c.x0 + 1, 19, c.z0 + 1), hi = Vector3i(c.x1, 19 + 40, c.z1), floor_y = 19}
		var g := DungeonSpace.clear_disc(vol.get_data(), DungeonSpace.solid_ids(pal), size, r, PackedByteArray(), BODY)
		var w := (c.x1 - c.x0 - 1) * S
		var d := (c.z1 - c.z0 - 1) * S
		print("HOUSE %d %-9s bays %dx%d of %d  room %.1f x %.1f m  clear %.1f m across" % [plan.seed, plan.culture, plan.bays_x, plan.bays_z, plan.bay, w, d, g.r * 2 * S])
		var k := "%dx%d" % [plan.bays_x, plan.bays_z]
		if not by.has(k):
			by[k] = []
		(by[k] as Array).append(g.r * 2 * S)
	for k: String in by:
		var v: Array = by[k]
		v.sort()
		print("SIZE %s: %d houses, clear floor least %.1f, middle %.1f, most %.1f m across" % [k, v.size(), v[0], v[v.size() / 2], v[-1]])
	var b := DungeonBuilder.new()
	b.build()
	var data := b.volume.get_data()
	var sol := DungeonSpace.solid_ids(b.pal)
	for id: StringName in b.plan.rooms:
		var r: Dictionary = b.plan.room(id)
		var lo: Vector3i = r.lo
		var hi: Vector3i = r.hi
		var g := DungeonSpace.clear_disc(data, sol, b.volume.get_size(), {lo = lo, hi = hi, floor_y = lo.y}, PackedByteArray(), BODY)
		print("VAULT %-10s %.1f x %.1f x %.1f m  clear %.1f m across" % [id, (hi.x - lo.x) * S, (hi.z - lo.z) * S, (hi.y - lo.y) * S, g.r * 2 * S])
	# the reliquary altar is a scene of its own (dungeon.gd, voxel 283, 196), not in the volume: the hall with it standing
	b.volume.fill_box(Vector3i(270, DungeonBuilder.FY, 183), Vector3i(296, DungeonBuilder.FY + 30, 209), 1)
	var h: Dictionary = b.plan.room(&"HALL")
	var g2 := DungeonSpace.clear_disc(b.volume.get_data(), sol, b.volume.get_size(), {lo = h.lo, hi = h.hi, floor_y = h.lo.y}, PackedByteArray(), BODY)
	print("VAULT HALL with its altar: clear %.1f m across, about %s" % [g2.r * 2 * S, g2.at])
	print("SUMMARY interior_space done")
	quit()

extends SceneTree
## Every inn character builder rigged with a joint table (RigParts.figure): villager, innkeeper, trader,
## priest, prisoner, each patron recipe (seated and standing), the slumped and the hung skeleton.
##  - split integrity: every source voxel lands in exactly one bone with its palette id;
##  - authored pose: the rig posed with rd.authored_pose reproduces the builder's figure (every bone
##    unrotated and every joint where the table put it), so a figure at rest looks exactly as authored;
##  - neutral pose: with an empty pose the limbs hang straight down (what the walk / fight clips expect);
##  - all 15 bones exist; the figure is a sensible height.
## Run: godot --headless --path game --script res://rig/tests/test_figures.gd   (exit = failed checks)

const S := 1.0 / 16.0
const LIMBS := [&"upper_arm_r", &"lower_arm_r", &"upper_arm_l", &"lower_arm_l", &"upper_leg_r", &"lower_leg_r", &"upper_leg_l", &"lower_leg_l"]

var fails := 0
var checks := 0


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _initialize() -> void:
	var cases: Array = [[&"villager", &""], [&"innkeeper", &""], [&"trader", &""], [&"priest", &""], [&"prisoner", &""],
		[&"skeleton", &"slumped"], [&"skeleton", &"hung"]]
	for r: Array in NpcLook.patron_recipes():
		cases.append([&"patron", r[0]])
	var mat := StandardMaterial3D.new()
	for c: Array in cases:
		var arch: StringName = c[0]
		var variant: StringName = c[1]
		var name := String(arch) + ("/" + String(variant) if variant != &"" else "")
		var rd := RigParts.figure(arch, null, variant)
		var src := _source_hist(arch, variant)
		var got := {}
		# The split is compared with the builder's own palette ids, so a patron is counted before the working
		# kit repaints its shoes and belt (RigParts.patron(look, false); the kit has its own test_npc_kits).
		var split_rd := RigParts.patron(NpcLook.from_reference_patron(variant), false) if arch == &"patron" else rd
		for b: StringName in split_rd.parts:
			_hist(split_rd.parts[b].volume, got)
		# A voxel may only go missing where two builder parts (body / head / hands) put a voxel in the very
		# same cell of the same bone: those duplicates are coincident and invisible in the inn as well.
		var diff := []
		var missing := 0
		for k in src:
			if got.get(k, 0) > src[k]:
				diff.append([k, src[k], got.get(k, 0)])
			missing += src[k] - got.get(k, 0)
		for k in got:
			if not src.has(k):
				diff.append([k, 0, got[k]])
		var total := 0
		for k in src:
			total += src[k]
		var same := _coincident(arch, variant)
		check(total > 0 and diff.is_empty() and missing <= same, "%s: all %d voxels kept with their palette ids (%d coincident duplicates merged, %d cells overlap) %s" % [name, total, missing, same, diff.slice(0, 4)])
		var rig := VoxelRig.new()
		root.add_child(rig)
		rig.build(rd, mat, mat)
		check(rig.bones.size() == 15 and rd.parts.has(&"head") and rd.parts.has(&"torso"), "%s: 15 bones, %d with voxels" % [name, rd.parts.size()])
		check(float(rd.height) > 0.5 and float(rd.height) < 3.0, "%s: height %.2f m (head volumes include hats)" % [name, rd.height])
		# Authored pose: every bone unrotated, every joint at the table's position.
		rig.set_pose(rd.get("authored_pose", {}))
		var worst_rot := 0.0
		var worst_pos := 0.0
		var j0: Vector3 = rd.joints[&"hips"]
		var h0 := _xf(rig, rig.bones[&"hips"]).origin
		for b: StringName in RigParts.BONES:
			var n: Node3D = rig.bones[b]
			var bas := _xf(rig, n).basis
			worst_rot = maxf(worst_rot, (bas.x - Vector3.RIGHT).length() + (bas.y - Vector3.UP).length())
			var want := h0 + ((rd.joints[b] as Vector3) - j0) * S
			worst_pos = maxf(worst_pos, _xf(rig, n).origin.distance_to(want))
		check(worst_rot < 0.002 and worst_pos < 0.001, "%s: authored pose reproduces the builder's figure (rot err %.4f, joint err %.4f m)" % [name, worst_rot, worst_pos])
		# Neutral: limbs hang (only bones whose table gives a real limb, i.e. a bind).
		rig.set_pose({})
		var bent := []
		for b: StringName in LIMBS:
			if not (rd.get("bind", {}) as Dictionary).has(b) and arch != &"villager":
				continue
			var child: Node3D = rig.bones[RigParts.LIMB_CHILD[b]]
			var d := _xf(rig, child).origin - _xf(rig, rig.bones[b]).origin
			if d.length() > 0.02 and d.normalized().dot(Vector3.DOWN) < 0.95:
				bent.append("%s %.2f" % [b, d.normalized().dot(Vector3.DOWN)])
		check(bent.is_empty(), "%s: neutral pose hangs the limbs straight %s" % [name, bent])
		rig.free()
	print("FIGURES: %d checks, %d failed" % [checks, fails])
	quit(fails)


## A bone's transform in rig space (product of local transforms; no scene-tree update needed).
func _xf(rig: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var c: Node = n
	while c != rig and c is Node3D:
		t = (c as Node3D).transform * t
		c = c.get_parent()
	return t


func _hist(v: VoxelVolume, h: Dictionary) -> void:
	var sz := v.get_size()
	for y in sz.y:
		for z in sz.z:
			for x in sz.x:
				var id := v.get_voxel(x, y, z)
				if id:
					h[id] = h.get(id, 0) + 1


## The builders' own output, independent of RigParts: body + head (+ hands) for kit figures.
func _source_hist(arch: StringName, variant: StringName) -> Dictionary:
	var h := {}
	var p := _builder_parts(arch, variant)
	if p.has("merged"):
		_hist(p.merged, h)
		return h
	_hist(p.body, h)
	_hist(p.head, h)
	if p.has("hands"):
		_hist(p.hands, h)
	return h


## Cells where two builder parts both put a voxel (head / hands volumes placed as VoxelNpc places them).
func _coincident(arch: StringName, variant: StringName) -> int:
	var p := _builder_parts(arch, variant)
	if p.has("merged"):
		return 0
	var occ := {}
	var n := 0
	var srcs := [[p.body, Vector3i.ZERO], [p.head, Vector3i(((p.neck as Vector3) - (p.pivot as Vector3)).round())]]
	if p.has("hands"):
		srcs.append([p.hands, Vector3i(((p.hands_at as Vector3) - (p.hands_pivot as Vector3)).round())])
	for k in srcs.size():
		var v: VoxelVolume = srcs[k][0]
		var sz := v.get_size()
		for y in sz.y:
			for z in sz.z:
				for x in sz.x:
					if v.get_voxel(x, y, z):
						var c := Vector3i(x, y, z) + (srcs[k][1] as Vector3i)
						if occ.has(c) and occ[c] != k:
							n += 1
						occ[c] = k
	return n


func _builder_parts(arch: StringName, variant: StringName) -> Dictionary:
	var pal := VoxelPalette.new(&"dungeon")   # as tools/golden.gd builds the inn's kit figures
	var p := {}
	match arch:
		&"villager":
			return {merged = VillagerBuilder.new(VoxelPalette.new(&"people"), NpcLook.from_reference_villager()).build()}
		&"innkeeper":
			var b := InnkeeperBuilder.new(pal, NpcLook.from_reference_innkeeper())
			b.build()
			p = b.parts()
		&"trader":
			var b := TraderBuilder.new(pal, NpcLook.from_reference_trader())
			b.build()
			p = b.parts()
		&"priest":
			var b := GoblinPriestBuilder.new(pal, NpcLook.from_reference_priest())
			b.build()
			p = b.parts()
		&"prisoner":
			var b := PrisonerBuilder.new(pal, NpcLook.from_reference_prisoner())
			b.build()
			p = b.parts()
		&"patron":
			var b := PatronBuilder.new(NpcLook.from_reference_patron(variant))
			b.build()
			p = b.parts()
		&"skeleton":
			var b := SkeletonBuilder.new(NpcLook.from_reference_skeleton(variant))
			b.build()
			p = b.parts()
	return p

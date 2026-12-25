extends SceneTree
## The sleeve and the forearm meet at the elbow, on the people of a town as they stand and walk (a gap was open there in pictures of a
## square, 25 December). Both the native bones (FigureBones) and the script's.
##   EL1  the drawn upper arm ends where the forearm's joint is
##   EL2  the skin of both reaches the joint: the nearest point of each is within a sleeve's thickness of it
##   EL3  the check bites: a forearm drawn 6 cm lower is found
##   godot --headless --path game --script res://rig/figure/tests/test_elbows.gd

const OFF_M := 0.012
const SKIN_M := 0.075               # m from the joint to the skin round it, a stout man's wide sleeve
const ARMS := {"r": [3, 4], "l": [6, 7]}      # RigParts.BONES: upper and lower arm
const WHO: Array = [[&"hearthfolk", &"f", &"adult"], [&"hearthfolk", &"m", &"adult"], [&"hearthfolk", &"f", &"child"], [&"hearthfolk", &"m", &"child"],
	[&"fjordfolk", &"f", &"elder"], [&"fjordfolk", &"m", &"adult"], [&"wellfolk", &"f", &"adult"], [&"clanfolk", &"m", &"elder"]]

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, more := "") -> void:
	print("%s %s %s%s" % ["PASS" if good else "FAIL", id, what, "" if good and id != "EL1" else "  [%s]" % more])
	fails += int(not good)


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	for native: bool in [true, false]:
		VoxelRig.use_bones = native
		var off := 0.0
		var off_at := ""
		var bare := 0.0
		var bare_at := ""
		var planted := INF
		var drawn := 0
		for k in WHO.size():
			var w: Array = WHO[k]
			var p := {person_seed = 911 + k * 37, lineage_seed = 911 + k * 37, culture = w[0], sex = w[1], age_band = w[2], role = &"commoner", wealth = &"common"}
			var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(NpcAssembler.look_for(p, {culture = w[0]})), null, null)
			root.add_child(rig)
			for i in 900:                     # (a figure is made in the background)
				await process_frame
				if rig.figure != null:
					break
			if rig.figure == null:
				rig.queue_free()
				continue
			drawn += 1
			var anim := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle).fit(rig)
			anim.on_floor = true
			for walks: bool in [false, true]:
				anim.speed = 1.1 if walks else 0.0
				anim.local_vel = Vector3(0, 0, anim.speed)
				for q in 6:
					for i in 9:
						rig.set_pose(anim.evaluate(1.0 / 60.0))
						await process_frame
					rig.sync_skin()
					for side: String in ARMS:
						var up: Transform3D = rig._put.get(ARMS[side][0], Transform3D.IDENTITY)
						var fore := rig.drawn_bone(ARMS[side][1])
						var end := up * rig.figure.sculpt.heads()[1 if side == "r" else 3]
						var name := "%s %s %s, %s, %s" % [w[0], w[1], w[2], "walking" if walks else "standing", side]
						var d := end.distance_to(fore.origin)
						if d > off:
							off = d
							off_at = name
						planted = minf(planted, end.distance_to(fore.origin + Vector3(0, -0.06, 0)))
						for skin: Array in [[up, ARMS[side][0]], [fore, ARMS[side][1]]]:
							var n := _nearest(rig, skin[0], skin[1], fore.origin)
							if n > bare:
								bare = n
								bare_at = name + (" upper" if skin[1] == ARMS[side][0] else " fore")
			rig.queue_free()
		var by := "native bones" if native else "script"
		_ok("EL1", drawn == WHO.size() and off < OFF_M, "%s: the upper arm ends at the forearm's joint" % by, "%d of %d drawn, most %.3f m off: %s" % [drawn, WHO.size(), off, off_at])
		_ok("EL2", drawn > 0 and bare < SKIN_M, "%s: no air at the elbow" % by, "%.3f m to the skin: %s" % [bare, bare_at])
		_ok("EL3", planted > OFF_M, "%s: the check bites: a forearm drawn 6 cm lower is found" % by, "%.3f" % planted)
	print("test_elbows: %d failed" % fails)
	quit(fails)


## How near the skin of one bone, drawn at `x`, comes to a point (m).
func _nearest(rig: CrowdRig, x: Transform3D, bone: int, at: Vector3) -> float:
	var near := INF
	for sk in rig.skins:
		var a := sk.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var on: PackedInt32Array = a[Mesh.ARRAY_BONES]
		for i in v.size():
			if on[i * 4] == bone:
				near = minf(near, (x * v[i]).distance_to(at))
	return near

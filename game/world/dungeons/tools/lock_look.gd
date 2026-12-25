extends SceneTree
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var de := RegionDesign.new()
	de.setup(bel, 1, RegionDesign.make_plan(1, [], 0, {}), true)
	var ro := SiteDungeonRoster.from_region_plan(de.plan, DungeonRoster.resolve_knobs({}), {}, {})
	var p: Dictionary = (ro.plans_by_site_id["site_12"] as Dictionary).duplicate(true)
	var b: Dictionary = SiteDungeonBuilder.build_level(p, 5)
	var og: Vector3i = b.get("origin", Vector3i.ZERO)
	print("S2 origin ", og, " entrance ", b.entrance_pos, " links ", b.link_points)
	var shut := {}
	for bl: Dictionary in b.get("blockers", []):
		print("S2 blocker ", str(bl).left(500))
		shut[String(bl.get("id", ""))] = true
	for m: String in b.mission_points:
		print("S2 point ", m, " ", (b.mission_points[m] as Dictionary).pos)
	for c: Dictionary in [{}, shut]:
		var w: Dictionary = SiteDungeonWalk.lint(b, p, 5, {closed = c, keep_reach = true})
		print("S2 closed ", c.keys(), " points ", w.reached_points, " links ", w.reached_links, " viol ", w.get("violations", []))
		var xs := {}
		for k: Vector3i in (w.reach as Dictionary):
			if k.x > 330 and k.x < 560:
				var a: Array = xs.get_or_add(k.x, [999, -1, 999, -1])
				a[0] = mini(a[0], k.z); a[1] = maxi(a[1], k.z); a[2] = mini(a[2], k.y); a[3] = maxi(a[3], k.y)
		var ks: Array = xs.keys(); ks.sort()
		for k: int in ks:
			print("S2 x ", k, " z,y ", xs[k])
	var v: VoxelVolume = b.volume
	var d := v.get_data(); var S := v.get_size()
	for z: int in [138, 130, 146]:
		print("S2 SIDE z=", z, " x 340..540 by 2, y 18..90 by 2 from the top")
		for y in range(90, 17, -2):
			var ln := ""
			for x in range(340, 540, 2):
				ln += "." if d[x + S.x * (z + S.z * y)] == 0 else "#"
			print("S2 ", "%3d " % y, ln)
	quit(0)

extends SceneTree
## The trial barrow (last_procession) and what it brought: fires lit in order, foes who stand where their author put them.
##   T1  the fires: the shown order solves it, the wrong bowl puts all out, a draught holds a bowl dark until its shutter is down
##   T2  each of its riddles is solved by its own hands, and the wrong first bowl does not solve or shut it for good
##   T3  it stands in no world: on no list, drawn by no kind; its family is given to no generated place
##   T4  every foe with a scene stands within a stride of its place, looking where it was told; the same twice
##   F   planted: the riddle with its order turned round is not solved by the shown one

var _bad := 0


func _ok(ok: bool, id: String, what: String, got := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	_bad += 0 if ok else 1


func _initialize() -> void:
	call_deferred("_run")


static func _light(P: Dictionary, v: Array, moves: Array) -> Array:
	for m: String in moves:
		v = SitePuzzleModels.step("train", P, v, m).v
	return v


func _run() -> void:
	var P := {n = 4, order = [1, 3, 0, 2], gusts = [[0, 0], [3, 1]]}
	var from := [0, 0, 0, 0, 0, 0]
	_ok(SitePuzzleModels.goal("train", P, _light(P, from, ["pull:0", "pull:1", "light:1", "light:3", "light:0", "light:2"])), "T1", "the shown order lights them all")
	_ok(_light(P, from, ["pull:0", "pull:1", "light:1", "light:3", "light:2"]).slice(0, 4) == [0, 0, 0, 0], "T1", "the wrong bowl puts them all out")
	_ok(_light(P, from, ["light:1", "light:3"]).slice(0, 4) == [0, 1, 0, 0], "T1", "in the draught it goes out alone, the others stand")
	_ok(not SitePuzzleModels.goal("train", {n = 4, order = [2, 0, 3, 1]}, _light({n = 4, order = [2, 0, 3, 1]}, [0, 0, 0, 0], ["light:1", "light:3", "light:0", "light:2"])),
		"F", "another order is not solved by it")
	var plan := SitePresetProof.plan_for("last_procession")
	_ok(not plan.is_empty(), "T2", "there is a plan")
	for pz: Dictionary in (SiteLive.site(plan).puzzles as Dictionary).puzzles:
		for wrong: bool in [false, true]:
			var s := SitePuzzleHands.fresh(pz)
			var solved := false
			if wrong:
				s = SitePuzzleHands.work(pz, s, "fire%d" % int((pz.params.order as Array).back())).s
			for w: Array in SitePuzzleHands.way_from(pz, s):
				var r := SitePuzzleHands.work(pz, s, String(w[0]))
				s = r.s
				solved = bool(r.solved)
			_ok(solved, "T2", "%s solved by hand%s" % [String(pz.id), " after a wrong bowl" if wrong else ""])
	_ok(not SitePreset.ids().has("last_procession"), "T3", "on no list")
	var F: Dictionary = (SiteDungeonBuilder.data(ThemeData.resolve_rel("dungeons/puzzles.json")) as Dictionary)
	_ok(not JSON.stringify(F.get("kind_weights", {})).contains("bearers_fires"), "T3", "no kind draws its riddles")
	for li in (plan.levels as Array).size():
		var b := SiteDungeonBuilder.build_level(plan, li)
		var a1 := _stands(plan, b, li)
		_ok(a1.wrong.is_empty() and int(a1.n) > 0, "T4", "level %d: %d foes in their places" % [li, int(a1.n)], str(a1.wrong))
		_ok(str(a1.all) == str(_stands(plan, b, li).all), "T4", "level %d: the same twice" % li)
	print("RESULT: %s (%d wrong)" % ["PASS" if _bad == 0 else "FAIL", _bad])
	quit(0 if _bad == 0 else 1)


static func _stands(plan: Dictionary, b: Dictionary, li: int) -> Dictionary:
	var out := {n = 0, wrong = [], all = []}
	var o: Vector3i = b.get("origin", Vector3i.ZERO)
	var reach: Dictionary = SiteDungeonWalk.lint(b, plan, li, {keep_reach = true}).get("reach", {})
	for row: Dictionary in SiteDungeonOccupants.plan(plan, li, b, reach).occupants:
		if not row.has("scene"):
			continue
		out.n += 1
		out.all.append([row.id, row.cell, row.yaw])
		var near := INF
		for pk: Dictionary in plan.occupants.packs:
			if String(pk.room) == String(row.room_id):
				for q: Array in (pk.get("scene", {}) as Dictionary).get("at", []):
					if absf(angle_difference(deg_to_rad(float(q[2])), float(row.yaw))) < 0.01:
						near = minf(near, Vector2((row.cell as Vector3i).x - o.x - int(q[0]), (row.cell as Vector3i).z - o.z - int(q[1])).length())
		if near > 16.0:
			out.wrong.append([row.id, near])
	return out

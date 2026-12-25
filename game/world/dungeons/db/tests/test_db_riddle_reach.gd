extends SceneTree
## Whoever is given a riddle can walk to it: every thing of a puzzle that is worked or read (SitePuzzlePieces) stands where the hero's
## body gets within its reach, the level's doors open, on his own feet and without a jump.
##   RR1 every kind, its hold, delve and den, seeds of a country: each thing has floor he comes to within his hand's reach
##   RR2 the sewer it was found in is whole; planted: with a thing allowed to plug a ledge again it is not
##   RR3 and the things shut nobody out: every room, stair, chest and lever he came to on the bare level he comes to still
## (Found by a bot, 25 December: the tablet of a sewer's water riddle stood on the ledge that led to its gutters.)
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_riddle_reach.gd [-- seeds=3 kinds=sewer,mine]

const TIERS := [1, 3, 5]
const ARM := (SitePuzzleStage.REACH_M - 0.15) / ValleySiteDungeons.S      # voxels, flat, from the thing to where he stands (as the bots ask it)

var _pass := 0
var _fail := 0


func _ok(ok: bool, label: String, detail := "") -> void:
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", label, "" if detail == "" else " -- " + detail])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## The things of `built` (its works laid) nobody gets to: [words].
static func out_of_reach(built: Dictionary, plan: Dictionary, level: int) -> Array:
	var out: Array = []
	var reach: Dictionary = SiteDungeonWalk.lint(built, plan, level, {keep_reach = true}).get("reach", {})
	for w: Dictionary in built.works:
		for p: Dictionary in w.pieces:
			var at: Vector3 = p.at
			var r := ARM
			var near := false
			for x in range(int(at.x - r), int(at.x + r) + 1):
				for z in range(int(at.z - r), int(at.z + r) + 1):
					if Vector2(x - at.x, z - at.z).length() > r:
						continue
					for y in range(int(at.y) - 19, int(at.y) + 20):      # (a thing on a table: 1.2 m, as the bots ask it)
						if reach.has(Vector3i(x, y, z)):
							near = true
							break
					if near:
						break
				if near:
					break
			if not near:
				out.append("%s %s/%s in %s" % [w.family, w.id, p.id, p.get("room", w.room)])
	return out


func _run() -> void:
	var n_seeds := 1
	var kinds: Array = SiteDungeonPlanner.theme_kinds().kinds.keys()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			n_seeds = int(a.get_slice("=", 1))
		if a.begins_with("kinds="):
			kinds = a.get_slice("=", 1).split(",")
	kinds.sort()
	var knobs := DungeonRoster.resolve_knobs({})
	var things := 0
	var levels := 0
	var bad: Array = []
	var by := {}
	var shut: Array = []
	var ms := 0
	for kind: String in kinds:
		for ti in TIERS.size():
			for s in n_seeds:
				var plan := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "rr", seed = 9100 + 613 * s + 7 * ti, kind = kind, tier = TIERS[ti], biome = "mixed_forest"}), knobs)
				for lv in (plan.levels as Array).size():
					var built := SiteDungeonBuilder.build_level(plan, lv)
					SiteLive.site(plan)
					var bare: Array = SiteDungeonWalk.lint(built, plan, lv).violations
					var t := Time.get_ticks_msec()
					SitePuzzlePieces.lay(built, plan, lv)
					ms += Time.get_ticks_msec() - t
					levels += 1
					for w: Dictionary in built.works:
						things += (w.pieces as Array).size()
					for v: String in SiteDungeonWalk.lint(built, plan, lv).violations:
						if v.begins_with("UNREACHABLE") and not v.contains("set_piece:") and not bare.has(v):      # (a set piece's point is the middle of its room, and things may lie there)
							shut.append("%s t%d s%d L%d: %s" % [kind, TIERS[ti], s, lv, v])
					var far := out_of_reach(built, plan, lv)
					if not far.is_empty():
						bad.append("%s t%d s%d L%d: %s" % [kind, TIERS[ti], s, lv, far])
						by[kind] = int(by.get(kind, 0)) + 1
	print("     %d levels, %d things, laying them %d ms a level; out of reach by kind %s" % [levels, things, ms / maxi(levels, 1), by])
	for b: String in bad:
		print("     ", b.left(400))
	_ok(bad.is_empty() and things > 0, "RR1 %d things on %d levels, each within his reach" % [things, levels], "%d levels with one nobody gets to" % bad.size() if not bad.is_empty() else "")
	_ok(shut.is_empty(), "RR3 no room, stair or chest is shut off by a riddle's things", str(shut.slice(0, 12)) if not shut.is_empty() else "")
	# RR2: the sewer it was found in, laid with open eyes and with the old ones
	var left := []
	for plug: bool in [false, true]:
		SitePuzzlePieces.planted_plug = plug
		var q := DelveBotRun.plan_of({kind = "sewer", size = "hold", tier = 1, seed = 11, size_own = true}, knobs)
		var b2 := SiteDungeonBuilder.build_level(q, 0)
		SiteLive.site(q)
		SitePuzzlePieces.lay(b2, q, 0)
		left.append(out_of_reach(b2, q, 0))
	SitePuzzlePieces.planted_plug = false
	_ok((left[0] as Array).is_empty(), "RR2 the sewer in which a bot found it: he gets to all of it now", str(left[0]))
	_ok(not (left[1] as Array).is_empty(), "RR2 planted: with a thing allowed to plug the ledge again %d things of it stand where nobody comes" % (left[1] as Array).size())
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)

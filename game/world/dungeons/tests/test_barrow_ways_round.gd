extends SceneTree
## Whoever lives in the Hollowbone Barrow can walk to where its hero lies, and from there to every other (DungeonPaths:
## the ways a body of its breadth has). On valley seed 11 the bier's stone filled the causeway behind it: the leader stood
## there in full sight of him, ten minutes long, and had no way round (cloud, 2026-12-23).
##   WR1  every occupant has a whole way to the place before the bier, on SEEDS barrows, all doors open
##   WR2  there is a way round behind the stone itself, from one side of the bier to the other, no longer than ROUND_M
##   WR3  planted: with the ground behind the stone shut, WR2's way is longer or none (the check can fail)
## godot --headless --path game --script res://world/dungeons/tests/test_barrow_ways_round.gd -- [seeds=14]

const S := 1.0 / 16.0
const NEAR_VOX := 16.0           # a way counts as whole when it ends this near
const ROUND_M := 9.0
var _p := 0
var _f := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _whole(paths: DungeonPaths, a: Vector3, b: Vector3) -> float:
	var w := paths.way(a, b)
	if w.is_empty() or w[-1].distance_to(b) > NEAR_VOX:
		return INF
	return DungeonPaths.length_of(w) * S


func _run() -> void:
	var n := 14
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("seeds="):
			n = arg.trim_prefix("seeds=").to_int()
	# The barrow of the bots' valley (seed 11) and of the suites' (seed 42) come first, then others.
	var seeds: Array[int] = []
	for vs: int in [11, 42]:
		seeds.append(int(RealmRng.draw_int_range(vs, 4001, RealmRng.STREAM_WG_LAIRS, 0, 0, 1, 0x7FFFFFFE)))      # as ValleyMap.dungeon_zone
	while seeds.size() < n:
		seeds.append(4001 + seeds.size() * 37)
	var md := MonsterData.new()
	md.load_all()
	var cut: Array[String] = []
	var long: Array[String] = []
	var planted := 0
	for sd: int in seeds:
		var plan := BarrowHalls.plan_for(sd, &"lakeland", &"reliquary")
		var built := DungeonGrammar.build(plan, null, Vector3i.ZERO)
		var reach: Dictionary = DungeonWalkability.lint(built, {keep_reach = true}).get("reach", {})
		var data := DungeonBestiary.plan_data(built, reach, sd)
		var paths: DungeonPaths = data["paths"]
		var org: Vector3i = built.get("origin", Vector3i.ZERO)
		var bier: Dictionary = (plan.rooms[&"hero_room"] as Dictionary).bier
		var at := Vector3((bier["at"] as Vector3i) - org)
		var toward := Vector3(bier["toward"] as Vector3i)
		var right := Vector3(bier["right"] as Vector3i)
		var before := at - toward * 32.0
		for o: Dictionary in (data["layout"] as Dictionary).occupants:
			if _whole(paths, Vector3(o.cell as Vector3i), before) == INF:
				cut.append("%d %s at %s" % [sd, o.id, o.cell])
		var one := at + toward * 6.0 + right * 48.0
		var other := at + toward * 6.0 - right * 48.0
		# (his feet are free ground, so the short way leads before the bier: that is shut to ask for the one behind it)
		var lo := at - toward * 200.0 - right * 3.0
		var hi := at + toward * 10.0 + right * 3.0
		_shut(paths, "front", lo, hi)
		var behind := _whole(paths, one, other)
		if behind > ROUND_M:
			long.append("%d %.1f m" % [sd, behind])
		_shut(paths, "behind", at + toward * 10.0 - right * 3.0, at + toward * 126.0 + right * 3.0)
		if _whole(paths, one, other) > ROUND_M:
			planted += 1
	_ok("WR1", cut.is_empty(), "%d barrows; without a way to the bier: %s" % [seeds.size(), ", ".join(cut)])
	_ok("WR2", long.is_empty(), "round behind the stone, more than %.0f m or no way: %s" % [ROUND_M, ", ".join(long)])
	_ok("WR3", planted == seeds.size(), "planted, the ground behind the stone shut: %d of %d find no short way" % [planted, seeds.size()])
	print("BARROW_WAYS_ROUND_SUMMARY: passed=%d failed=%d" % [_p, _f])
	quit(int(_f > 0))


func _shut(paths: DungeonPaths, id: String, a: Vector3, b: Vector3) -> void:
	var lo := a.min(b)
	var hi := a.max(b)
	paths.shut_door(id, Vector3i(lo) - Vector3i(0, 8, 0), Vector3i(hi) + Vector3i(1, 40, 1))

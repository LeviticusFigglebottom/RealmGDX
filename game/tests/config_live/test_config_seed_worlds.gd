extends SceneTree
## Lane c-config gate: two seeds with the same settings give two different worlds on the valley path, and one seed
## gives the same world twice.
##   S1  the realm: the Chronicle a ValleySession boots (settlement names, the valley's hamlets, the history's hash)
##   S2  the ground: the valley landscape's height (ValleyLandscapeBuilder.sample_height, the design ground the voxel
##       field is cut from; ValleyWorld grows hamlet i > 0 from session.world_seed + i * 97, Belorgard from home_land_seed) at 41 x 41 points over the
##       playable valley: how many points stand more than half a metre apart
##   S3  the same seed twice: the same realm and the same ground (determinism)
##   godot --headless --path game --script res://tests/config_live/test_config_seed_worlds.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const SEED_A := 4
const SEED_B := 9
const GRID := 41


func _initialize() -> void:
	var u = U.new("config_seed_worlds")
	var a := _realm(SEED_A)
	var b := _realm(SEED_B)
	var a2 := _realm(SEED_A)
	u.check(bool(a.ok) and bool(b.ok) and bool(a2.ok), "the valley boots on both seeds", [a.get("error", ""), b.get("error", "")])
	u.check(String(a.hash) != String(b.hash), "S1: two seeds grow two different histories", [a.hash, b.hash])
	u.check(str(a.hamlets) != str(b.hamlets), "S1: the valley's hamlets differ (names, settlements)", [a.hamlets, b.hamlets])
	u.check(str(a.hamlets) == str(a2.hamlets) and String(a.hash) == String(a2.hash), "S3: the same seed grows the same realm",
		[a.hash, a2.hash])

	var ga := _ground(SEED_A)
	var gb := _ground(SEED_B)
	var ga2 := _ground(SEED_A)
	var differ := 0
	var max_d := 0.0
	for i in ga.size():
		var d := absf(float(ga[i]) - float(gb[i]))
		max_d = maxf(max_d, d)
		if d > 0.5:
			differ += 1
	u.check(differ >= ga.size() / 4, "S2: the ground differs by more than half a metre at a quarter of the valley or more",
		["%d of %d points, max %.1f m" % [differ, ga.size(), max_d]])
	u.check(ga == ga2, "S3: the same seed raises the same ground")
	quit(u.finish())


func _realm(seed_v: int) -> Dictionary:
	var s := ValleySession.new()
	var r := s.boot({"seed": seed_v, "player_slots": [0], "jump_in_year": 1})
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "")), "hash": "", "hamlets": []}
	var hamlets: Array = []
	for h: Dictionary in s.valley_map.hamlets:
		hamlets.append([String(h.get("name", "")), int(h.get("settlement_id", -1))])
	return {"ok": true, "hash": String(s.chronicle.state_hash()), "hamlets": hamlets}


func _ground(seed_v: int) -> Array:
	var lb := ValleyLandscapeBuilder.new()
	lb.seed_val = seed_v
	lb._build_splines_and_buckets()
	var out: Array = []
	var half := ValleyLandscapeBuilder.PLAYABLE_HALF_EXTENT * 0.95
	for iz in GRID:
		for ix in GRID:
			var x := -half + 2.0 * half * float(ix) / float(GRID - 1)
			var z := -half + 2.0 * half * float(iz) / float(GRID - 1)
			out.append(snappedf(lb.sample_height(x, z), 0.001))
	return out

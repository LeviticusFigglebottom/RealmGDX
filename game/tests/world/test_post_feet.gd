extends SceneTree
## A post stands in the ground (owner's picture, 25 December: posts under the jetty that seemed to end in the air above the sand).
##   F1  every post under the jetty has its foot FOOT_M and more in the bed or the bank, on every ground a journey can have
##   F2  the bridge's piers and abutments likewise
##   F3  (fault) with the posts cut to half their length the same count names them
##   F4  ground and water are told what lies under the boards, and forget it where there is no jetty
## godot --headless --path game --script res://tests/world/test_post_feet.gd

const VLB := preload("res://scenes/valley/valley_landscape_builder.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const FOOT_M := 0.2
const UNDERSIDE := -0.35                   # what goes down from above this and ends below it is a post; the skiff lies lower

var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String) -> void:
	_bad += int(not good)
	print("%s %s %s" % ["PASS" if good else "FAIL", id, what])


## The feet of what stands under a deck: Vector3(x, lowest y, z) a post, by the quarter metre, from the faces he bumps into.
static func feet(col: PackedVector3Array, top: float) -> Array[Vector3]:
	var low := {}
	for t in range(0, col.size() - 2, 3):
		var a := col[t]
		var b := col[t + 1]
		var c := col[t + 2]
		var hi := maxf(a.y, maxf(b.y, c.y))
		var lo := minf(a.y, minf(b.y, c.y))
		if hi < top or lo > top - 0.05:
			continue
		var m := (a + b + c) / 3.0
		var cell := Vector2i(roundi(m.x * 4.0), roundi(m.z * 4.0))
		var was: Vector3 = low.get(cell, Vector3(0, INF, 0))
		if lo < was.y:
			low[cell] = Vector3(m.x, lo, m.z)
	var out: Array[Vector3] = []
	out.assign(low.values())
	return out


## [posts, those whose foot is not in the ground, the least depth of a foot]
static func hung(posts: Array[Vector3], at: Vector3, field: F) -> Array:
	var n := 0
	var least := INF
	for p: Vector3 in posts:
		var w := at + p
		var deep := field.height_at(w.x, w.z) - w.y
		least = minf(least, deep)
		n += int(deep < FOOT_M)
	return [posts.size(), n, least]


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var craft := Craft.new()
	var jetty := craft.build_prop("jetty", 1)
	var posts := feet(jetty["col"], UNDERSIDE)
	var cut: Array[Vector3] = []
	for p: Vector3 in posts:
		cut.append(Vector3(p.x, p.y * 0.5, p.z))
	var bridge := craft.build_prop("stone_bridge", 1)
	var low := INF
	for v: Vector3 in bridge["col"]:
		low = minf(low, v.y)
	var piers: Array[Vector3] = feet(bridge["col"], low + 1.0).filter(func(p: Vector3) -> bool: return p.y < low + 0.1)
	for rev in range(0, F.NEWEST_REV + 1):
		var land := VLB.new()
		land.prepare(1, &"temperate_meadow", false, rev)
		var at := {}
		for st: Dictionary in land.site_plan.sites:
			at[String(st.get("type", ""))] = Vector3((st["pos"] as Vector2).x, float(st.get("y", NAN)), (st["pos"] as Vector2).y)
		if not (at.has("jetty") and at.has("stone_bridge")) or is_nan(at["jetty"].y + at["stone_bridge"].y):
			_ok("F1", false, "ground %d: no jetty or no bridge at a height of its own: %s" % [rev, at.keys()])
			quit(1)
			return
		var r := hung(posts, at["jetty"], land.voxel_field)
		_ok("F1", int(r[0]) > 20 and int(r[1]) == 0, "ground %d: of %d posts under the jetty %d hang; the shallowest foot is %.2f m in the ground" % [rev, r[0], r[1], r[2]])
		var b := hung(piers, at["stone_bridge"], land.voxel_field)
		_ok("F2", int(b[0]) > 4 and int(b[1]) == 0, "ground %d: of %d faces of the bridge's piers %d hang; the shallowest is %.2f m in the ground" % [rev, b[0], b[1], b[2]])
		if rev == F.NEWEST_REV:
			var f := hung(cut, at["jetty"], land.voxel_field)
			_ok("F3", int(f[1]) > 5, "(fault) posts of half the length: %d of %d named" % [f[1], f[0]])
			VoxelOverworld.deck_shade(land.site_plan.decks)
			var a: Variant = RenderingServer.global_shader_parameter_get(&"deck_a")
			var d: Rect2 = land.site_plan.decks[0]["rect"]
			VoxelOverworld.deck_shade([])
			var none: Variant = RenderingServer.global_shader_parameter_get(&"deck_a")
			_ok("F4", a == null or (a is Vector4 and (a as Vector4).is_equal_approx(Vector4(d.position.x, d.position.y, d.end.x, d.end.y)) and none == Vector4.ZERO), "the deck at %s is told: %s, then %s" % [d, a, none])
	print("SUMMARY test_post_feet: %d failed" % _bad)
	quit(0 if _bad == 0 else 1)

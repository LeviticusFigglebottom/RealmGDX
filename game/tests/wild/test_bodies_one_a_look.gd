extends SceneTree
## Places' bodies are begun one a look, the nearest first (PoiBodyStand.tend): each costs up to some 15 ms of its frame for the ground
## and the colours it is grown on, and three in one look were a frame of 60 ms.
##   OL1  no look begins more than one, and the first is the one nearest to him
##   OL2  in the end all stand, as they do when all are begun at once
##   OL3  ground that moved under two of them at once is not forgotten for the one that has to wait
## The planted fault (`-- --planted`): all begun in one look, as before. OL1 must fail.
##   godot --headless --path game --script res://tests/wild/test_bodies_one_a_look.gd [-- --planted]   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const KINDS: Array[String] = ["hillfort", "cliff_dwellings", "bandit_camp"]

var u: Object


func _initialize() -> void:
	_go.call_deferred()


func _stand() -> PoiBodyStand:
	var b := PoiBodyStand.new()
	root.add_child(b)
	b.setup(null, WildPlaces.Terrain.new(), 7, false)
	var list: Array = []
	for i in KINDS.size():
		list.append({"id": "place_%d" % i, "poi": KINDS[i], "pos": Vector3(20.0 * float(KINDS.size() - i), 0.0, 0.0)})      # the last is the nearest
	b.set_rows(list)
	return b


## Looks until nothing is being grown and `want` have been built: [the most begun in one look, the first begun].
func _looks(b: PoiBodyStand, want: int) -> Array:
	var eyes: Array[Vector3] = [Vector3.ZERO]
	var most := 0
	var first := ""
	for _i in 3000:
		var had := b._busy.keys()
		var built := int(b.stats["built"])
		b.tend(eyes, 12.0, 0.0)
		var begun := b._busy.size() - had.size() + int(b.stats["built"]) - built
		most = maxi(most, begun)
		if first == "" and not b._busy.is_empty():
			first = String(b._busy.keys()[0])
		if b._busy.is_empty() and int(b.stats["built"]) >= want and begun == 0:
			break
		await process_frame
	return [most, first]


func _digests(b: PoiBodyStand) -> Array:
	return b.rows.keys().map(func(id: String) -> String: return String(b.made_of(id).get("vdigest", "none")) if b.is_up(id) else "not up")


func _go() -> void:
	u = U.new("bodies_one_a_look")
	var n := KINDS.size()
	PoiBodyStand.planted_all_at_once = true
	var a := _stand()
	await _looks(a, n)
	var want := _digests(a)
	a.queue_free()
	PoiBodyStand.planted_all_at_once = OS.get_cmdline_user_args().has("--planted")
	var b := _stand()
	var got := await _looks(b, n)
	u.check(int(got[0]) == 1 and String(got[1]) == "place_%d" % (n - 1), "OL1: one is begun a look, the nearest first", got)
	u.check(_digests(b) == want and not want.has("not up") and not want.has("none") and b.rows.size() == n, "OL2: all stand, as when all are begun at once", [want, _digests(b)])
	for id: String in ["place_0", "place_1"]:
		b.rows[id]["settled"] = false                  # read from afar, and since then the ground itself has come: it is asked a single time
		b.rows[id]["relief"] = PackedFloat32Array()
	var built := int(b.stats["built"])
	got = await _looks(b, built + 2)
	u.check(int(b.stats["built"]) == built + 2 and _digests(b) == want, "OL3: ground that moved under two at once, and both are grown anew", [int(b.stats["built"]) - built, got])
	b.queue_free()
	await process_frame
	quit(u.finish())

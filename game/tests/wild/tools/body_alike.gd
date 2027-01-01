extends SceneTree
## Cloud Y (the same place twice): how much of a place's body is the same form in another people's land. Same seed, so only land and people
## differ; then same land and people, another seed. Of the voxels that stand in either, the share that stands in both; colours are not asked.
##   godot --headless --path game --script res://tests/wild/tools/body_alike.gd -- kinds=hermit_cottage,wayshrine
const Stage := preload("res://tests/wild/test_place_moments_stage.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var kinds: Array = PlaceMoments.kinds()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kinds="):
			kinds = Array(a.get_slice("=", 1).split(","))
	PoiBody.warm()
	for k: String in kinds:
		if not PoiBody.has_body(k):
			continue
		var home := _vol(k, 101, "temperate_meadow", "hearthfolk")
		var line := "%-26s" % k
		for who: String in Stage.LAND:
			line += " %s %3d" % [who.left(4), roundi(100.0 * _same(home, _vol(k, 101, "temperate_meadow", who)))]
		print("ALIKE %s | other land too %3d | other seed %3d" % [line, roundi(100.0 * _same(home, _vol(k, 101, "taiga", "fjordfolk"))), roundi(100.0 * _same(home, _vol(k, 108, "temperate_meadow", "hearthfolk")))])
	quit(0)


func _vol(k: String, key: int, biome: String, who: String) -> PackedByteArray:
	var c: PoiCanvas = PoiBody.make(PoiBody.spec_of(k, key, biome, who, {"only_canvas": true}), false)["canvas"]
	return c.vol.get_data()


static func _same(a: PackedByteArray, b: PackedByteArray) -> float:
	var any := 0
	var both := 0
	if a.size() != b.size():
		return 0.0
	for i in range(0, a.size(), 3):                          # every third will do
		if a[i] != 0 or b[i] != 0:
			any += 1
			both += 1 if a[i] != 0 and b[i] != 0 else 0
	return float(both) / maxf(float(any), 1.0)

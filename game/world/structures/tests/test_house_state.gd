extends SceneTree
## HouseState at the end of VoxelCraft.grow_structure: every people's homes, a cottage and a tavern, burnt, scorched and
## half raised.
##   HS1  without a state the building is byte for byte what its grammar grew (planted: with one it is not)
##   HS2  burnt: it has lost at least a fifth of what can burn, stands on (a tenth is left), and has no lamp; the same seed
##        gives the same ruin. A house of stone, snow or earth keeps its walls: it must only have changed
##   HS3  scaffold: the house is up in part, with poles round it, and no lamp
##   HS4  scorched: it stands (nine tenths left) and keeps its lamp
## godot --headless --path game --script res://world/structures/tests/test_house_state.gd [-- kinds=a,b]

const Craft := preload("res://world/grammar/voxel_craft.gd")
var _p := 0
var _f := 0


func _initialize() -> void:
	_go.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


static func _solid(v: VoxelVolume) -> int:
	var n := 0
	for b: int in v.get_data():
		n += int(b != 0)
	return n


func _go() -> void:
	var kinds: Array = ["cottage", "farmstead", "tavern", "yurt", "boat_longhouse", "court_house", "stilt_house", "tree_house", "hold_house", "villa", "roundhouse", "blackhouse", "burrow", "hat_house"]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kinds="):
			kinds = Array(a.trim_prefix("kinds=").split(","))
	var bad := {"HS1": [], "HS2": [], "HS3": [], "HS4": []}
	var c := Craft.new()
	for k: String in kinds:
		var ctx := {"culture": "hearthfolk", "biome": "temperate_meadow", "wealth": 1}
		var whole: VoxelVolume = c.grow_structure(k, 5, ctx)["vol"]
		var h := FireDamagePass.voxel_hash(whole)
		var n := _solid(whole)
		var g := {}
		var share := {}
		for st: String in ["burnt", "scaffold", "scorched"]:
			var cx := ctx.duplicate()
			cx["state"] = st
			g[st] = c.grow_structure(k, 5, cx)
			share[st] = float(_solid(g[st]["vol"])) / maxf(1.0, n)
		var cx2 := ctx.duplicate()
		cx2["state"] = "burnt"
		var hb := FireDamagePass.voxel_hash(g.burnt["vol"])
		var res: Dictionary = (g.burnt["meta"] as Dictionary).get("state", {})
		var burns := int(res.get("removed", 0)) + int(res.get("charred", 0)) + int(res.get("thatch_lost", 0))
		if FireDamagePass.voxel_hash(c.grow_structure(k, 5, {"culture": "hearthfolk", "biome": "temperate_meadow", "wealth": 1, "state": ""})["vol"]) != h or hb == h:
			bad.HS1.append(k)
		var lost := int(res.get("removed", 0)) + int(res.get("thatch_lost", 0)) + int(res.get("fallen", 0))
		if (burns > n / 4 and lost < burns / 5) or float(share.burnt) < 0.1 or not bool((g.burnt["meta"] as Dictionary).get("dark", false)) or FireDamagePass.voxel_hash(c.grow_structure(k, 5, cx2)["vol"]) != hb:
			bad.HS2.append(k)
		if int(((g.scaffold["meta"] as Dictionary).get("state", {}) as Dictionary).get("poles", 0)) < 8 or float(share.scaffold) < 0.1 or not bool((g.scaffold["meta"] as Dictionary).get("dark", false)):
			bad.HS3.append(k)
		if float(share.scorched) < 0.75 or bool((g.scorched["meta"] as Dictionary).get("dark", false)) or FireDamagePass.voxel_hash(g.scorched["vol"]) == h:
			bad.HS4.append(k)
		print("    %-15s %7d voxels, %3d %% can burn; left: burnt %.0f %%, scaffold %.0f %%, scorched %.0f %%" % [k, n, 100 * burns / maxi(1, n), share.burnt * 100.0, share.scaffold * 100.0, share.scorched * 100.0])
	_ok("HS1", (bad.HS1 as Array).is_empty(), "no state: byte for byte as grown; burnt: another house %s" % str(bad.HS1))
	_ok("HS2", (bad.HS2 as Array).is_empty(), "burnt %s" % str(bad.HS2))
	_ok("HS3", (bad.HS3 as Array).is_empty(), "being raised %s" % str(bad.HS3))
	_ok("HS4", (bad.HS4 as Array).is_empty(), "scorched %s" % str(bad.HS4))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)

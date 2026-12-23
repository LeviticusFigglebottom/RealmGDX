extends SceneTree
## What hangs from the roofs follows the kind of place, not the damp of the country alone (kinds.json `hang`).
##   GK1 every kind says how far growth hangs in it
##   GK2 in one damp country a kept hall, a library and a manor bear next to nothing away from the way in; caves, drowned
##       places and barrows bear their curtains
##   GK3 where it burns or freezes nothing hangs at all
## Planted (`-- --plant=same`): every kind as a cave. GK2 and GK3 red.
##   godot --headless --path game --script res://world/dungeons/tests/test_growth_by_kind.gd

var _p := 0
var _f := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	_p += int(ok)
	_f += int(not ok)
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])


## Hanging growth over a thousand cells of roof, [by the way in, elsewhere].
func _hung(kind: String) -> Array:
	var q := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "grow_%s" % kind, seed = 4242, kind = kind, tier = 2, biome = "plains"}), DungeonRoster.resolve_knobs({}))
	(q.ambience as Dictionary)["moisture"] = 0.6
	(q.ambience as Dictionary)["growth"] = "moss"
	var b := SiteDungeonBuilder.build_level(q, 0)
	var vol: VoxelVolume = b.volume
	var ids := {}
	for id: int in b.pal.groups[&"hmoss"]:
		ids[id] = true
	var n := [0, 0]
	var roof := [0, 0]
	for rid: String in b.rooms:
		var rm: Dictionary = b.rooms[rid]
		var i := 0 if rid == String(b.entry) else 1
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		for z in range(lo.z, hi.z):
			for x in range(lo.x, hi.x):
				roof[i] += 1
				for y in range(lo.y + 30, vol.get_size().y - 1):
					if ids.has(vol.get_voxel(x, y, z)):
						n[i] += 1
						break
	return [1000.0 * float(n[0]) / maxf(1.0, float(roof[0])), 1000.0 * float(n[1]) / maxf(1.0, float(roof[1]))]


func _run() -> void:
	var kinds: Dictionary = SiteDungeonPlanner.theme_kinds().kinds
	var none: Array = []
	for k: String in kinds:
		if not (kinds[k] as Dictionary).has("hang"):
			none.append(k)
		elif OS.get_cmdline_user_args().has("--plant=same"):
			kinds[k]["hang"] = 1.0
	_ok("GK1", none.is_empty(), "%d kinds; without a word: %s" % [kinds.size(), str(none)])
	var said := ""
	var kept := 0.0
	var wild := INF
	for k: String in ["delve_hold", "haunted_manor", "vault_library"]:
		var h := _hung(k)
		said += "%s %.0f/%.0f  " % [k, h[0], h[1]]
		kept = maxf(kept, h[1])
	for k: String in ["cave", "sunken_temple", "barrow"]:
		var h := _hung(k)
		said += "%s %.0f/%.0f  " % [k, h[0], h[1]]
		wild = minf(wild, h[1])
	_ok("GK2", wild > 20.0 and kept < wild * 0.2, "of 1000 cells of roof, by the way in / elsewhere: " + said)
	said = ""
	var hot := 0.0
	for k: String in ["lava_depth", "ice_cavern"]:
		var h := _hung(k)
		said += "%s %.0f/%.0f  " % [k, h[0], h[1]]
		hot = maxf(hot, maxf(h[0], h[1]))
	_ok("GK3", hot < 3.0, said)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(int(_f > 0))

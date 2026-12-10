extends SceneTree
## GOLDEN parity for "lift without change" (M1 Track V; STYLE_RULES §12 G-COT, G-VIL, G-NPC, G-REG, G-DUN).
##
## OLD path: the original builders in ../ours/game, run unmodified in their own project by a subprocess
## (tools/golden/oracle.gd, loaded by absolute path) -> compressed dumps in tools/golden/out/.
## NEW path: this project's plan-driven builders fed the reference plans, built here in-process.
## Asserts per item: VoxelVolume.get_data() byte-identical (and size), palette identical (every entry's
## linear colour/sway/glow/surface + the group table), anchors identical, NPC parts identical.
##
## Run:  godot --headless --path game --script res://tools/golden.gd [-- [--reuse] [item ...]]
##   --reuse  skip the oracle when its dumps already exist (fast re-checks of the new path).
## Exit code 0 = all PASS.

const ORACLE := "res://tools/golden/oracle.gd"
const RACE := preload("res://tools/region_race.gd")
const REGION_RUNS := 4                 # oracle region builds (>= 3): the reference's fern race is measured, not assumed
const OUT := "res://tools/golden/out"
const ITEMS := ["cottage", "slice", "region", "dungeon", "villager_overworld", "villager_dungeon",
		"innkeeper", "trader", "priest", "prisoner", "patrons", "skeleton_slumped", "skeleton_hung", "npc_sweep"]
const NEW_ONLY := ["npc_sweep"]        # checks of the new path with no oracle side

var _out := ""
var _lines: PackedStringArray = []
var _fails := 0


func _initialize() -> void:
	_out = ProjectSettings.globalize_path(OUT)
	var args := OS.get_cmdline_user_args()
	var reuse := args.has("--reuse")
	var want: Array = []
	for a in args:
		if not a.begins_with("--"):
			want.append(a)
	if want.is_empty():
		want = ITEMS
	if not reuse or not FileAccess.file_exists(_out.path_join("cottage.golden")):
		_run_oracle(want)
	for item: String in want:
		var t := Time.get_ticks_msec()
		match item:
			"cottage":
				var pal := VoxelPalette.new()
				var vol := VoxelVolume.new()
				vol.create(Vector3i(110, 130, 100))
				pal.apply_to(vol)
				var c := CottageBuilder.new(vol, pal, BuildingPlan.from_reference_cottage(), Vector3i(20, 20, 24))
				c.build()
				_check(item, {vol = _pack_vol(vol), pal = _pack_pal(pal), anchors = var_to_str(c.anchors)}, t)
			"slice":
				var s := SliceBuilder.new()
				s.build()
				_check(item, {vol = _pack_vol(s.volume), pal = _pack_pal(s.pal), anchors = var_to_str(s.anchors), pad_h = s.pad_h}, t)
			"region":
				var r := RegionBuilder.new()
				r.build()
				# Determinism of the new path: a second build must be byte-identical (GAME_PLAN §3.4).
				var t2 := Time.get_ticks_msec()
				var r2 := RegionBuilder.new()
				r2.build()
				var same := r2.volume.get_data() == r.volume.get_data() and r2.water == r.water
				if not same:
					_fails += 1
				_emit("GOLDEN %-20s %s  new region built twice: %s  [%d ms]" % ["region_repeatable", "PASS" if same else "FAIL",
						"identical" if same else "DIFFERENT", Time.get_ticks_msec() - t2])
				r2 = null
				_region(r, t)
			"dungeon":
				var d := DungeonBuilder.new(DungeonPlan.from_reference())
				d.build()
				_check(item, {vol = _pack_vol(d.volume), pal = _pack_pal(d.pal), anchors = var_to_str(d.anchors)}, t)
			"villager_overworld":
				var pal := VoxelPalette.new()
				_check(item, {vol = _pack_vol(VillagerBuilder.new(pal, NpcLook.from_reference_villager()).build()), pal = _pack_pal(pal)}, t)
			"villager_dungeon":
				var pal := VoxelPalette.new(&"dungeon")
				_check(item, {vol = _pack_vol(VillagerBuilder.new(pal, NpcLook.from_reference_villager()).build()), pal = _pack_pal(pal)}, t)
			"innkeeper":
				_check(item, _pack_kit(InnkeeperBuilder.new(VoxelPalette.new(&"dungeon"), NpcLook.from_reference_innkeeper())), t)
			"trader":
				_check(item, _pack_kit(TraderBuilder.new(VoxelPalette.new(&"dungeon"), NpcLook.from_reference_trader())), t)
			"priest":
				_check(item, _pack_kit(GoblinPriestBuilder.new(VoxelPalette.new(&"dungeon"), NpcLook.from_reference_priest())), t)
			"prisoner":
				_check(item, _pack_kit(PrisonerBuilder.new(VoxelPalette.new(&"dungeon"), NpcLook.from_reference_prisoner())), t)
			"patrons":
				var i := 0
				for e: Array in NpcLook.patron_recipes():
					_check("patron_%02d" % i, _pack_kit(PatronBuilder.new(NpcLook.from_reference_patron(e[0]))), t, " (%s)" % e[0])
					i += 1
			"skeleton_slumped":
				_check(item, _pack_kit(SkeletonBuilder.new(NpcLook.from_reference_skeleton(&"slumped"))), t)
			"skeleton_hung":
				_check(item, _pack_kit(SkeletonBuilder.new(NpcLook.from_reference_skeleton(&"hung"))), t)
			"npc_sweep":
				# Subprocesses: a script error inside a figure must be counted, never hang this run.
				for neg: bool in [false, true]:
					var t3 := Time.get_ticks_msec()
					var argv := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tools/npc_sweep.gd", "--", "seeds=500"]
					if neg:
						argv.append("negctl")
					var out: Array = []
					var code := OS.execute(_exe(), PackedStringArray(argv), out, true)
					var lines := "
".join(PackedStringArray(out)).split("
")
					var res := ""
					for line: String in lines:
						if line.begins_with("SWEEP"):
							res += line.strip_edges() + " | "
					var ok := (code == 0 and res.contains("RESULT PASS")) if not neg else (code != 0 and res.contains("RESULT FAIL") and res.contains("script/engine error") and res.contains("detached"))
					if not ok:
						_fails += 1
					_emit("GOLDEN %-20s %s  exit=%d %s [%d ms]" % ["npc_sweep_negctl" if neg else "npc_sweep", "PASS" if ok else "FAIL", code,
							res.trim_suffix(" | "), Time.get_ticks_msec() - t3])
			_:
				_emit("GOLDEN %-20s SKIP (unknown item)" % item)
	_emit("GOLDEN SUMMARY %s: %d failed" % ["PASS" if _fails == 0 else "FAIL", _fails])
	var f := FileAccess.open(_out.path_join("results.txt"), FileAccess.WRITE)
	f.store_string("\n".join(_lines) + "\n")
	f.close()
	quit(0 if _fails == 0 else 1)


func _run_oracle(want: Array) -> void:
	var ours := ProjectSettings.globalize_path("res://").path_join("../ours/game").simplify_path()
	var items: Array = []
	for w: String in want:
		if NEW_ONLY.has(w):
			continue
		items.append(w)
		if w == "region":
			for k in range(1, REGION_RUNS):
				items.append("region_r%d" % k)
	if items.is_empty():
		return
	var exe := _exe()
	var argv := ["--headless", "--path", ours, "--script", ProjectSettings.globalize_path(ORACLE), "--", _out] + items
	var output: Array = []
	var t := Time.get_ticks_msec()
	var code := OS.execute(exe, PackedStringArray(argv), output, true)
	for line: String in "\n".join(PackedStringArray(output)).split("\n"):
		if line.begins_with("ORACLE") or line.contains("ERROR"):
			print("  ", line.strip_edges())
	_emit("GOLDEN oracle (ours/game, original builders) exit=%d in %.1f s" % [code, (Time.get_ticks_msec() - t) / 1000.0])


func _exe() -> String:
	var exe := OS.get_executable_path()
	var console := exe.get_basename() + "_console.exe"
	if not exe.ends_with("_console.exe") and FileAccess.file_exists(console):
		exe = console
	return exe


func _load(item: String) -> Dictionary:
	var path := _out.path_join(item + ".golden")
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var rec: Dictionary = f.get_var()
	f.close()
	return rec


static func _diff_count(a: PackedByteArray, b: PackedByteArray) -> int:
	if a.size() != b.size():
		return -1
	if a == b:
		return 0
	var n := 0
	for i in a.size():
		if a[i] != b[i]:
			n += 1
	return n


## The most common (old group -> new group) changes, for FAIL reports.
static func _pairs(a: PackedByteArray, b: PackedByteArray) -> String:
	var names := {0: "air"}
	for kit: StringName in [&"overworld", &"dungeon"]:
		var pal := VoxelPalette.new(kit)
		for g: StringName in pal.groups:
			for id: int in pal.groups[g]:
				if not names.has(id):
					names[id] = "%s/%s" % [kit, g] if kit != &"overworld" else str(g)
	var hist := {}
	for i in a.size():
		if a[i] != b[i]:
			var key: String = "%s->%s" % [names.get(a[i], str(a[i])), names.get(b[i], str(b[i]))]
			hist[key] = hist.get(key, 0) + 1
	var keys := hist.keys()
	keys.sort_custom(func(x: String, y: String) -> bool: return hist[x] > hist[y])
	var s: PackedStringArray = []
	for key: String in keys.slice(0, 8):
		s.append("%s x%d" % [key, hist[key]])
	return ", ".join(s)


func _check(item: String, new_rec: Dictionary, t0: int, label := "", skip: Array = []) -> void:
	var old := _load(item)
	if old.is_empty():
		_fails += 1
		_emit("GOLDEN %-20s FAIL  no oracle dump" % item)
		return
	var bad: PackedStringArray = []
	var notes: PackedStringArray = []
	var keys := old.keys()
	for k in new_rec.keys():
		if not keys.has(k):
			keys.append(k)
	for k in keys:
		if skip.has(k):
			continue
		if not old.has(k) or not new_rec.has(k):
			bad.append("%s missing on %s side" % [k, "new" if old.has(k) else "old"])
			continue
		var a: Variant = old[k]
		var b: Variant = new_rec[k]
		if a is Dictionary and a.has("data"):
			if a.size != b.size:
				bad.append("%s size %s != %s" % [k, a.size, b.size])
			elif a.data != b.data:
				var n := _diff_count(a.data, b.data)
				bad.append("%s %d of %d voxels differ: %s" % [k, n, a.data.size(), _pairs(a.data, b.data)])
			else:
				notes.append("%s %s bytes identical" % [k, _fmt(a.data.size())])
		elif a is Dictionary:
			for kk in a:
				if a[kk] != b.get(kk):
					bad.append("%s.%s differs" % [k, kk])
		elif a != b:
			bad.append("%s differs" % k)
	var ms := Time.get_ticks_msec() - t0
	if bad.is_empty():
		_emit("GOLDEN %-20s PASS  %s%s  [%d ms]" % [item, ", ".join(notes), label, ms])
	else:
		_fails += 1
		_emit("GOLDEN %-20s FAIL  %s%s  %s [%d ms]" % [item, "; ".join(bad), label, " | ".join(notes), ms])


func _emit(s: String) -> void:
	print(s)
	_lines.append(s)


static func _fmt(n: int) -> String:
	return "%.1fM" % (n / 1e6) if n >= 1000000 else str(n)


## The region: palette, anchors and water byte-exact; the volume through the race classifier
## (tools/region_race.gd) against REGION_RUNS oracle runs, plus two negative controls that must FAIL.
func _region(r: RegionBuilder, t0: int) -> void:
	_check("region", {pal = _pack_pal(r.pal), anchors = var_to_str(r.anchors), water = var_to_bytes(r.water)}, t0,
			" (pal, anchors, water; volume below)", ["vol"])
	var t := Time.get_ticks_msec()
	var runs: Array = []
	var sz: Variant = null
	for k in REGION_RUNS:
		var rec := _load("region" if k == 0 else "region_r%d" % k)
		if rec.is_empty():
			break
		runs.append(rec.vol.data)
		sz = rec.vol.size
	var cand := r.volume.get_data()
	if runs.size() < 3 or sz != r.volume.get_size():
		_fails += 1
		_emit("GOLDEN %-20s FAIL  %d oracle runs (need >= 3), size %s vs %s" % ["region_volume", runs.size(), sz, r.volume.get_size()])
		return
	var fp: Dictionary = RACE.footprint(r)
	var res: Dictionary = RACE.classify(cand, runs, fp)
	if not res.ok:
		_fails += 1
	_emit("GOLDEN %-20s %s  %s%s  [%d ms]" % ["region_volume", "PASS" if res.ok else "FAIL", "; ".join(res.reasons) + (" | " if not res.ok else ""),
			" ".join(res.notes), Time.get_ticks_msec() - t])
	# Negative controls: the classifier must reject (1) a region with every fern deleted and (2) one stone
	# voxel changed outside the fern footprint. A control that passes means the golden cannot bite.
	var fern := {}
	for id: int in r.pal.groups[&"fern"]:
		fern[id] = true
	var no_ferns := cand.duplicate()
	var removed := 0
	var lo: PackedInt32Array = fp.lo
	var hi: PackedInt32Array = fp.hi
	var plane: int = r.nx * r.nz
	for j in lo.size():                       # ferns only ever stand inside the footprint
		for y in range(lo[j], hi[j] + 1):
			var i := j + y * plane
			if i < no_ferns.size() and fern.has(no_ferns[i]):
				no_ferns[i] = 0
				removed += 1
	var c1: Dictionary = RACE.classify(no_ferns, runs, fp)
	var one := cand.duplicate()
	var flip := -1
	var stone: Array = r.pal.groups[&"stone"]
	for i in range(one.size() / 3, one.size()):
		if one[i] == stone[0] and not RACE.in_footprint(fp, i):
			one[i] = stone[1]
			flip = i
			break
	var c2: Dictionary = RACE.classify(one, runs, fp)
	for c: Array in [["region_negctl_ferns", c1, "all %d fern voxels deleted" % removed], ["region_negctl_stone", c2, "one stone voxel (idx %d) recoloured" % flip]]:
		var bites: bool = not (c[1] as Dictionary).ok
		if not bites:
			_fails += 1
		_emit("GOLDEN %-20s %s  %s -> classifier %s: %s" % [c[0], "PASS" if bites else "FAIL", c[2], "rejects" if bites else "ACCEPTS (golden cannot bite)",
				"; ".join((c[1] as Dictionary).reasons)])


# ---- serialisation: identical to tools/golden/oracle.gd ----

func _pack_vol(v: VoxelVolume) -> Dictionary:
	return {size = v.get_size(), data = v.get_data()}


func _pack_pal(p: VoxelPalette) -> Dictionary:
	return {entries = var_to_str(p._entries), groups = var_to_str(p.groups)}


func _pack_kit(k: CharacterKit) -> Dictionary:
	k.build()
	var parts: Dictionary = k.parts()
	var rec := {pal = _pack_pal(k.pal)}
	for key: String in parts:
		var val: Variant = parts[key]
		rec["part_" + key] = _pack_vol(val) if val is VoxelVolume else var_to_str(val)
	return rec

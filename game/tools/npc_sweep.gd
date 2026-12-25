extends SceneTree
## NpcLook generator sweep: NpcLook.generate(seed, palette) for SEEDS seeds on each of the three palettes
## a villager can be built on (overworld, dungeon, people), built with VillagerBuilder. Asserts per figure:
##   - no script error or engine error while generating or building (a Logger counts them);
##   - every slot the look names is a group of that palette (the generator only emits what the kit has);
##   - no detached voxels: the figure is one 6-connected solid (flood fill from its lowest voxel);
##   - a round trip through VillagerBuilder.new(null, look) rebuilds the same palette kit (NpcLook.kit).
## One figure per call from _process, so a script error aborts only that figure (and is counted), never
## the sweep. Prints "SWEEP RESULT PASS|FAIL ..." and exits 0/1. Also run by tools/golden.gd (npc_sweep).
##   godot --headless --path game --script res://tools/npc_sweep.gd [-- seeds=500 base=1] [negctl]
## `negctl` is the negative control: the first overworld figure is forced to wear a hat from a group the
## overworld palette lacks (the old generator's crash) and the first people figure gets a floating voxel;
## the sweep must then FAIL with both reported.

const KITS := [&"overworld", &"dungeon", &"people"]

class ErrorCount extends Logger:
	var n := 0
	var first := ""
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
			_error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		n += 1
		if first == "":
			first = "%s (%s:%d %s)" % [rationale if rationale != "" else code, file.get_file(), line, function]
	func _log_message(_message: String, _error: bool) -> void:
		pass

var seeds := 500
var base := 1
var negctl := false
var _i := 0
var _done := 0
var _logger := ErrorCount.new()
var _pals := {}
var _bad: PackedStringArray = []
var _stats := {hats = 0, aprons = 0, bald = 0}
var _t0 := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = int(a.substr(6))
		elif a.begins_with("base="):
			base = int(a.substr(5))
		elif a == "negctl":
			negctl = true
	OS.add_logger(_logger)
	for k: StringName in KITS:
		_pals[k] = VoxelPalette.new(k)
	_t0 = Time.get_ticks_msec()


func _process(_delta: float) -> bool:
	var total := seeds * KITS.size()
	var budget := 60
	while _i < total and budget > 0:
		budget -= 1
		var k: StringName = KITS[_i % KITS.size()]
		var s := base + _i / KITS.size()
		_i += 1                                   # advance first: an aborted figure is skipped, not retried
		var errs := _logger.n
		_one(s, k)
		if _logger.n != errs:
			_bad.append("seed %d %s: %d script/engine error(s): %s" % [s, k, _logger.n - errs, _logger.first])
	if _i < total:
		return false
	var ok := _bad.is_empty() and _done == total and _logger.n == 0
	print("SWEEP RESULT %s  %d figures (%d seeds x %s) built clean %d, errors %d, hats %d, aprons %d, bald %d  [%d ms]" % [
			"PASS" if ok else "FAIL", total, seeds, ",".join(KITS), _done, _logger.n, _stats.hats, _stats.aprons, _stats.bald,
			Time.get_ticks_msec() - _t0])
	for b in _bad.slice(0, 20):
		print("SWEEP BAD ", b)
	OS.remove_logger(_logger)
	quit(0 if ok else 1)
	return true


func _one(s: int, k: StringName) -> void:
	var pal: VoxelPalette = _pals[k]
	var look := NpcLook.generate(s, pal)
	if negctl and s == base and k == &"overworld":
		look.accessories.hat = &"cap"
		look.slots.hat = &"hat"              # not an overworld group: building must error, and be caught
		VillagerBuilder.new(pal, look).build()
		return
	for role: StringName in look.slots:
		if not pal.groups.has(look.slots[role]):
			_bad.append("seed %d %s: slot %s -> %s not in the palette" % [s, k, role, look.slots[role]])
			return
	if look.kit != k:
		_bad.append("seed %d %s: look.kit = %s" % [s, k, look.kit])
		return
	var v := VillagerBuilder.new(pal, look).build()
	if v == null:
		_bad.append("seed %d %s: build returned null" % [s, k])
		return
	if negctl and s == base and k == &"people":
		var sz := v.get_size()
		v.set_voxel(0, sz.y - 1, 0, pal.groups[&"tunic"][0])   # a floating voxel in the top corner
	var loose := detached(v)
	if loose > 0:
		_bad.append("seed %d %s: %d detached voxel(s) (hat %s, hair %s, beard %s, apron %s)" % [s, k, loose,
				look.acc(&"hat", &""), look.feature(&"hair_style", &""), look.feature(&"beard", &""), look.acc(&"apron", &"")])
		return
	var again := VillagerBuilder.new(null, look)
	if again.pal._kit != k:
		_bad.append("seed %d %s: VillagerBuilder(null, look) built kit %s" % [s, k, again.pal._kit])
		return
	_stats.hats += 1 if look.acc(&"hat", &"") != &"" else 0
	_stats.aprons += 1 if look.acc(&"apron", &"") != &"" else 0
	_stats.bald += 1 if look.feature(&"hair_style", &"") == &"bald" else 0
	_done += 1


## Solid voxels not 6-connected to the figure's lowest voxel (0 = one piece).
static func detached(v: VoxelVolume) -> int:
	var sz := v.get_size()
	var d := v.get_data()
	var plane := sz.x * sz.z
	var start := -1
	var solid := 0
	for i in d.size():
		if d[i] != 0:
			solid += 1
			if start < 0:
				start = i                          # y is the slowest axis: the first solid is the lowest
	if solid == 0:
		return 0
	var seen := PackedByteArray()
	seen.resize(d.size())
	var stack := PackedInt32Array([start])
	seen[start] = 1
	var reached := 0
	while not stack.is_empty():
		var i := stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		reached += 1
		var x := i % sz.x
		var z := (i / sz.x) % sz.z
		var y := i / plane
		for n: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			var nx := x + n.x
			var ny := y + n.y
			var nz := z + n.z
			if nx < 0 or ny < 0 or nz < 0 or nx >= sz.x or ny >= sz.y or nz >= sz.z:
				continue
			var j := nx + sz.x * (nz + sz.z * ny)
			if d[j] != 0 and seen[j] == 0:
				seen[j] = 1
				stack.append(j)
	return solid - reached

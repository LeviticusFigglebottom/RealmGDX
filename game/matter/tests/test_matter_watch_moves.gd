extends SceneTree
## ws6b gate (item 5): MatterWatch moves a fire to where it burns now. Before, `_scan_fires` kept the position of a
## fire's first detection, so FireResponse's buckets kept landing where the fire had started.
## A stand-in region feeds MatterWatch a fire that creeps 4 m along a wall (hot spots from the sim's brick lights, as
## MatterRegion.hot_spots gives them), scan by scan:
##   - it stays one fire (same id) as it moves, and its `pos` is its strongest spot now;
##   - FireResponse.nearest_fire finds it where it burns, not where it began;
##   - when it goes dark, FireOut is reported where it went out.
## Deterministic (no sim, no RNG). Run: godot --headless --path game --script res://matter/tests/test_matter_watch_moves.gd

var checks := 0
var fails := 0


## The sim's blame histogram only (MatterWatch._attribution reads it for a new fire): no live slots.
class FakeSim extends RefCounted:
	func blame_histogram(_a: Vector3i, _b: Vector3i) -> PackedInt32Array:
		var h := PackedInt32Array()
		h.resize(BlameTable.LAST + 1)
		return h


class FakeRegion extends MatterRegion:
	var spots: Array = []

	func hot_spots(_max_n := 64) -> Array:
		return spots


func _initialize() -> void:
	var reg := FakeRegion.new()
	reg.sim = FakeSim.new()
	reg.blame = BlameTable.new()
	var deeds := MatterDeeds.new()
	var watch := MatterWatch.new(reg, deeds)
	var started := []
	var outs := []
	watch.fire_started.connect(func(f: Dictionary) -> void: started.append(f.duplicate()))
	watch.fire_out.connect(func(f: Dictionary) -> void: outs.append(f.duplicate()))
	var a := Vector3(0.0, 1.0, 0.0)
	var b := Vector3(2.0, 1.2, 0.0)
	var c := Vector3(4.0, 1.5, 0.0)
	var flame := Color(1.0, 0.6, 0.2)
	# phase 1: the fire is lit at A
	reg.spots = [_spot(a, 5.0, flame)]
	_scans(watch, 2)
	_ok(watch.fires.size() == 1 and started.size() == 1, "one fire seen at A (%d fires)" % watch.fires.size())
	var fid: int = watch.fires.keys()[0]
	_ok((watch.fires[fid].pos as Vector3).is_equal_approx(a), "its position is A %s" % [watch.fires[fid].pos])
	# phase 2: it spreads to B, which now burns hardest; A smoulders
	reg.spots = [_spot(a, 2.0, flame), _spot(b, 6.0, flame)]
	_scans(watch, 2)
	_ok(watch.fires.size() == 1 and watch.fires.has(fid), "still one fire, the same one (ids %s)" % [watch.fires.keys()])
	_ok((watch.fires[fid].pos as Vector3).is_equal_approx(b), "its position moved to where it burns hardest, B %s" % [watch.fires[fid].pos])
	_ok(is_equal_approx(float(watch.fires[fid].w), 8.0), "its weight is the sum of its spots this scan (%.1f)" % float(watch.fires[fid].w))
	# phase 3: A is out, the fire creeps on to C (4 m from where it began, 2 m from B)
	reg.spots = [_spot(b, 3.0, flame), _spot(c, 8.0, flame)]
	_scans(watch, 2)
	reg.spots = [_spot(c, 7.0, flame)]
	_scans(watch, 1)
	var f: Dictionary = watch.fires.get(fid, {})
	_ok(watch.fires.size() == 1 and not f.is_empty() and (f.pos as Vector3).is_equal_approx(c),
		"the fire followed itself to C %s, %.1f m from where it was first seen (%d fires)" % [f.get("pos", Vector3.ZERO), a.distance_to(c), watch.fires.size()])
	_ok(started.size() == 1 and (started[0].pos as Vector3).is_equal_approx(a), "the start was reported once, at A (%d starts)" % started.size())
	var fr := FireResponse.new(reg, watch, MatterActors.new(reg), deeds)
	var near_c := fr.nearest_fire(c + Vector3(0.5, 0.0, 0.0), 1.5)
	var near_a := fr.nearest_fire(a, 1.5)
	_ok(not near_c.is_empty() and int(near_c.id) == fid and near_a.is_empty(),
		"FireResponse finds the fire at C (where buckets should land), and none is left at A")
	# a colour that is not a flame (an ice-blue arc) is not a fire and does not drag it
	reg.spots = [_spot(c, 7.0, flame), _spot(c + Vector3(1.0, 0, 0), 20.0, Color(0.6, 0.8, 1.0))]
	_scans(watch, 1)
	_ok((watch.fires[fid].pos as Vector3).is_equal_approx(c), "a stronger non-fire light nearby does not move it %s" % [watch.fires[fid].pos])
	# dark for two seconds: it goes out where it last burned
	reg.spots = []
	_scans(watch, 4)
	_ok(watch.fires.is_empty() and outs.size() == 1 and (outs[0].pos as Vector3).is_equal_approx(c),
		"dark for 2 s: FireOut where it last burned, C %s" % [outs[0].pos if not outs.is_empty() else "none"])
	print("SUMMARY %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


static func _spot(p: Vector3, w: float, col: Color) -> Dictionary:
	return {pos = p, cell = Vector3i(p * 16.0), w = w, color = col}


## MatterWatch scans fires every 15th step.
static func _scans(watch: MatterWatch, n: int) -> void:
	for k in n * 15:
		watch.step()


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print(("ok   " if cond else "FAIL ") + what)

extends SceneTree
## Pools and mires lie level in their ground (RegionDesign.pool_lean, the countries of RegionSwitch.QUARTERED and after):
##   RP1 the kernel gives GDScript's ground bit for bit in and round them, in the lands that have them and by a great water;
##   RP2 no bank stands over the water like a wall; planted, the older rule on the same ground, which cuts pits into the slopes;
##   RP3 none lies near the great water, where the shore has a shape of its own;
##   RP4 a country begun before has the ground it had: sums taken of the code before this rule.
## godot --headless --path game --script res://world/region/tests/test_region_pools.gd

const D := preload("res://world/region/region_design.gd")
const Probe := preload("res://world/region/tools/landform_probe.gd")
const Wide := preload("res://world/region/tests/test_wide_country.gd")
const LANDS := ["fen", "highland_moor", "tundra", "taiga"]
const STEP := 0.5
## RP4's sums, from the commit before the rule (f74803d89a): each land's ground as the country of RegionSwitch.GROUNDED has it.
const OLD := {"fen": "a818bda5edb29227", "highland_moor": "6342f27cb7ac8472", "tundra": "dbaa53cb3536d4f5", "taiga": "fe8defee5fa4ad5c"}

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


static func _hash2(k: int, s: int) -> float:
	return ValleyLandscapeBuilder._hash2(k, s, 91)


## The pool cells' centres in the country, as `_basins` has them, at most `most`.
static func _cells(d: RegionDesign, most: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var pc: float = d._lfk[D.K_POOL_CELL]
	var n := int(d.half / pc)
	for k in 200000:
		if out.size() >= most:
			break
		var i := int((_hash2(k, 1) - 0.5) * 2.0 * n)
		var j := int((_hash2(k, 2) - 0.5) * 2.0 * n)
		if d._hash2(i, j, d.seed_val + 495) >= d._lfk[D.K_POOL_MAX]:
			continue
		var c := Vector2((i + 0.3 + 0.4 * d._hash2(i, j, d.seed_val + 497)) * pc, (j + 0.3 + 0.4 * d._hash2(i, j, d.seed_val + 499)) * pc)
		if maxf(absf(c.x), absf(c.y)) > 256.0 + 170.0:
			out.append(c)
	return out


## [pools met, the steepest banks (m over the water within 2 m of it, where), those near the great water]
static func _banks(d: RegionDesign, cells: PackedVector2Array) -> Array:
	var pools := 0
	var walls: Array = []
	var by_sea: Array = []
	for c in cells:
		var v := Probe.node_values(d, c.x, c.y)
		var lv := v[D.O_WATER + 1]
		if lv <= D.NO_WATER or v[0] >= lv or v[D.O_EDGE + 1] < -40.0:
			continue
		var was := d.great_edge(c.x, c.y)
		if was < 8.0:
			continue                            # the great water itself
		pools += 1
		if was < 100.0:
			by_sea.append([c.round(), snappedf(was, 1.0)])
		var top := 0.0
		for a in 16:
			var dir := Vector2.from_angle(TAU * a / 16.0)
			var out_m := 0.0
			for s in range(1, 60):
				var p := c + dir * (STEP * s)
				var w := Probe.node_values(d, p.x, p.y)
				if w[0] < lv and out_m == 0.0:
					continue
				out_m += STEP
				if out_m > 2.0:
					break
				top = maxf(top, w[0] - lv)
		walls.append([top, c.round()])
	walls.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return [pools, walls, by_sea]


func _parity(d: RegionDesign, cells: PackedVector2Array, what: String) -> void:
	if d.native == null:
		_ok(false, "RP1 %s: the kernel knows the rule" % what)
		return
	var o := PackedFloat64Array()
	o.resize(D.O_N)
	var n := 0
	var bad := 0
	for c in cells.slice(0, 60):
		for k in 10:
			var p := c + Vector2.from_angle(TAU * _hash2(n, 5)) * 16.0 * _hash2(n, 6)
			n += 1
			var h := d.node(p.x, p.y, o)
			var nv: PackedFloat64Array = d.native.call(&"node_values", p.x, p.y)
			var same := nv[0] == h
			for q in D.O_N:
				same = same and nv[q + 1] == o[q]
			if not same:
				bad += 1
				if bad <= 3:
					print("     %s differs at %s: %s / %s %s" % [what, p, nv, h, o])
	_ok(bad == 0 and n > 300, "RP1 %s: %d points in and round the pools, %d differ between kernel and GDScript" % [what, n, bad])


static func _sum(d: RegionDesign) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for c in _cells(d, 400):
		ctx.update(Probe.node_values(d, c.x, c.y).to_byte_array())
		ctx.update(Probe.node_values(d, c.x + 5.0, c.y - 3.0).to_byte_array())
	for k in 4000:
		ctx.update(Probe.node_values(d, (_hash2(k, 7) - 0.5) * 2.0 * d.ext, (_hash2(k, 8) - 0.5) * 2.0 * d.ext).to_byte_array())
	return ctx.finish().hex_encode().left(16)


func _design(bel: ValleyLandscapeBuilder, s: int, plan: Dictionary, rev: int, native := true) -> RegionDesign:
	var d := RegionDesign.new()
	d.country_rev = rev
	d.setup(bel, s, plan, native)
	return d


func _run() -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var near := D.make_plan(1, [], 0, {}, "?", RegionSwitch.GROUNDED)
	var sums_only := OS.get_cmdline_user_args().has("sums")
	for id: String in LANDS:
		var plan := Probe.forced_plan(near, [id])
		var old := _design(bel, 1, plan, RegionSwitch.GROUNDED)
		var sum := _sum(old)
		if sums_only:
			print("SUM \"%s\": \"%s\"," % [id, sum])
			continue
		_ok(sum == OLD.get(id, ""), "RP4 %s: a country begun before keeps its ground (%s)" % [id, sum])
		var d := _design(bel, 1, plan, RegionSwitch.QUARTERED)
		var cells := _cells(d, 500)
		_parity(d, cells, id)
		_told(id, _banks(d, cells), _banks(old, cells))
	if not sums_only:
		_shore()
	print("RESULT: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(fails)


func _told(what: String, now: Array, was: Array) -> void:
	var now_top: float = (now[1] as Array)[0][0] if not (now[1] as Array).is_empty() else 99.0
	var was_top: float = (was[1] as Array)[0][0] if not (was[1] as Array).is_empty() else 0.0
	_ok(now[0] * 4 > was[0] and now[0] > 5 and now_top <= 1.7, "RP2 %s: %d pools, the steepest bank rises %.1f m within two metres %s" % [what, now[0], now_top, (now[1] as Array).slice(0, 3)])
	_ok(was_top > 2.0, "RP2 %s planted, the older rule: %d pools, the steepest %.1f m %s" % [what, was[0], was_top, (was[1] as Array).slice(0, 3)])


## The country of the landing that lay under a pool's wall (seed 12 of test_great_water_dry).
func _shore() -> void:
	var over := {"world.climate": "frozen", "world.size": "medium", "world.great_water": "always"}
	var plan := D.make_plan(12, Wide.world_rows("old_empire", 12), 0, over, "?", RegionSwitch.QUARTERED)
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(12)
	var d := _design(bel, 12, plan, RegionSwitch.QUARTERED)
	var all := _cells(d, 6000)
	var coast := PackedVector2Array()
	for c in all:
		if absf(d.great_edge(c.x, c.y)) < 420.0:
			coast.append(c)
	_parity(d, coast, "by the great water")
	var got := _banks(d, coast)
	var top: float = (got[1] as Array)[0][0] if not (got[1] as Array).is_empty() else 0.0
	_ok((got[2] as Array).is_empty() and top <= 1.7, "RP3 by the great water: %d of %d pool cells lie by it, %d pools, the steepest bank %.1f m, within 100 m of the sea %s" % [coast.size(), all.size(), got[0], top, (got[2] as Array).slice(0, 4)])
	d.pool_lean = 0.0
	d.native = null
	var was := _banks(d, coast)
	_ok(not (was[2] as Array).is_empty(), "RP3 planted, the older rule: %d pools, %d of them within 100 m of the sea %s, steepest %s" % [was[0], (was[2] as Array).size(), (was[2] as Array).slice(0, 3), (was[1] as Array).slice(0, 2)])

extends SceneTree
## The towers of the great castles (great_towers.gd): each is made, the same every time, all of it stands on its foot, it fits the ground
## kept for it, and a capital's stands half as high again as a city's, which stands over any house.
## Each check with a planted fault. Run: godot --headless --path game --script res://world/structures/tests/test_great_towers.gd

const HOUSE_M := 12.5                  # no house of a town is higher (CultureForms.LOT_SIZES: wynd_house)

var _bad := 0


func _initialize() -> void:
	_run()
	print("RESULT: %s" % ("PASS" if _bad == 0 else "FAIL %d" % _bad))
	quit(0 if _bad == 0 else 1)


func _ok(what: String, good: bool, fault_seen: bool, detail := "") -> void:
	if not (good and fault_seen):
		_bad += 1
	print("  [%s] %s -- %s" % ["PASS" if good and fault_seen else "FAIL", what, detail if fault_seen else "the planted fault was not seen"])


## [height over the ground, half width, half depth] in metres of what stands.
static func _size(v: VoxelVolume) -> Vector3:
	var s := v.get_size()
	var all := v.get_data()
	var top := 0
	var lo := Vector2i(s.x, s.z)
	var hi := Vector2i.ZERO
	for y in range(s.y):
		for z in s.z:
			for x in s.x:
				if all[(y * s.z + z) * s.x + x] != 0:
					top = y
					lo = Vector2i(mini(lo.x, x), mini(lo.y, z))
					hi = Vector2i(maxi(hi.x, x), maxi(hi.y, z))
	return Vector3(float(maxi(s.x / 2 - lo.x, hi.x - s.x / 2)) / 16.0, float(top - CultureForms.Y0) / 16.0, float(maxi(s.z / 2 - lo.y, hi.y - s.z / 2)) / 16.0)


func _run() -> void:
	print("== test_great_towers ==")
	var bodies: Dictionary = SettlementPlanner.rules()["bodies"]
	var of: Array = SeatPlan.TOWERS.values()
	var seen := {}
	for base: String in of:
		if seen.has(base):
			continue
		seen[base] = true
		var high: Array = []
		for t: String in [base, base + "_high"]:
			var t0 := Time.get_ticks_msec()
			var v: VoxelVolume = CultureForms.grow(StringName(t), 7, {})["vol"]
			var ms := Time.get_ticks_msec() - t0
			var again: VoxelVolume = CultureForms.grow(StringName(t), 7, {})["vol"]
			var sz := _size(v)
			var b: Array = bodies[t]
			var fits := func(room: float) -> bool: return sz.x <= room + 0.07 and sz.z <= room + 0.07
			_ok("%s is made alike and fits its ground" % t, v.get_data() == again.get_data() and fits.call(float(b[0])), not fits.call(float(b[0]) - 1.2), "%.1f m high, half %.2f by %.2f, %d ms" % [sz.y, sz.x, sz.z, ms])
			var was := CultureForms.loose_runs(v, CultureForms.Y0).size()
			var s := v.get_size()
			v.fill_box(Vector3i(1, s.y - 4, 1), Vector3i(2, s.y - 3, 2), 5)
			_ok("%s stands on its foot" % t, was == 0, CultureForms.loose_runs(v, CultureForms.Y0).size() > 0, "%d loose" % was)
			high.append(sz.y)
		_ok("%s: a city's stands over the houses, a capital's far over a city's" % base, high[0] > HOUSE_M * 1.35 and high[1] > high[0] * 1.45, not (high[0] > high[0] * 1.45), "%.1f and %.1f m" % high)
	var tiers := ["hamlet", "village", "town", "city", "metropolis", "capital"]
	var rank := tiers.map(func(t2: String) -> float: return float(SeatPlan.MOUND.get(t2, 0.0)))
	var rises := func(a: Array) -> bool: return range(1, a.size()).all(func(i: int) -> bool: return float(a[i]) >= float(a[i - 1])) and float(a[0]) == 0.0 and float(a[1]) == 0.0
	_ok("rank gives the height: nothing in a village, the most in a capital", rises.call(rank) and SeatPlan.tower_of("clanfolk", "town") == "" and SeatPlan.tower_of("clanfolk", "capital").ends_with("_high"), not rises.call([1.0] + rank.slice(1)), str(rank))
	var r := SettlementPlanner.rules().merged(SeatPlan.over(), true)
	r["footprints"] = (r["footprints"] as Dictionary).merged(r["bodies"], true)      # as within a town's walls
	for people: String in SeatPlan.TOWERS:
		var rule := SeatPlan.of(r, people)
		if rule.is_empty():
			continue
		var at := SeatPlan.tower_spot(r, rule)
		var full := rule.duplicate()
		full["items"] = (rule["items"] as Array) + [["stone_keep", at.x, at.y, 0]]
		_ok("there is room for it in the ward of %s" % people, at.is_finite(), SeatPlan.tower_spot(r, full) != at, str(at))

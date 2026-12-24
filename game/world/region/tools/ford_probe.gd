extends SceneTree
## How the open country's river lies, over several worlds (docs/cloud/we/water.md): how wide and how deep it is on cross-sections
## every 6 m, whether any of them is shallow enough to walk (a ford), and how far its water would spread if it rose.
## godot --headless --path game --script res://world/region/tools/ford_probe.gd [-- seeds=1,2,5]

const EVERY := 6.0
const RISES := [0.25, 0.35, 0.45, 0.5, 0.6]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds := PackedStringArray(["1", "2", "5", "11", "15"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = a.trim_prefix("seeds=").split(",")
	for s in seeds:
		var made := _design(int(s))
		_one(s, made)
	quit(0)


func _design(s: int) -> RegionDesign:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(s, &"temperate_meadow", true)
	var d := RegionDesign.new()
	d.setup(bel, s, RegionDesign.make_plan(s), true)
	return d


func _one(s: String, d: RegionDesign) -> void:
	var n := 0
	var deeps: Array[float] = []
	var widths: Array[float] = []
	var shallow: Array[String] = []
	var spread := {}
	var over := {}
	for r: float in RISES:
		spread[r] = 0.0
		over[r] = 0
	var acc := 0.0
	for i in range(1, d._rx.size() - 1):
		var a := Vector2(d._rx[i], d._rz[i])
		var b := Vector2(d._rx[i + 1], d._rz[i + 1])
		var dir := (b - a).normalized()
		var side := dir.orthogonal()
		while acc < a.distance_to(b):
			var c := a + dir * acc
			acc += EVERY
			if maxf(absf(c.x), absf(c.y)) < RegionDesign.HALF_B + 2.0 or maxf(absf(c.x), absf(c.y)) > d.half - 8.0:
				continue
			var hw := float(d._rw[i])
			var lv := d.water_at(c.x, c.y)
			var deep := 0.0
			var wide := 0
			var ends := [0.0, 0.0]
			for sg: int in [0, 1]:
				var k := 0
				while float(k) * 0.5 < hw + 12.0:
					var q := c + side * (float(k) * 0.5 * (1.0 if sg == 0 else -1.0))
					var h := d.sample_height(q.x, q.y)
					deep = maxf(deep, lv - h)
					if h >= lv - 0.08:
						break
					wide += 1
					k += 1
				ends[sg] = float(k) * 0.5
				for r: float in RISES:
					var m := k
					while float(m) * 0.5 < hw + 12.0:
						var q2 := c + side * (float(m) * 0.5 * (1.0 if sg == 0 else -1.0))
						if d.sample_height(q2.x, q2.y) >= lv + r:
							break
						m += 1
					var out_m := float(m) * 0.5 - hw
					spread[r] = maxf(spread[r], out_m)
					if out_m > 6.0:
						over[r] += 1
			n += 1
			deeps.append(deep)
			widths.append(float(wide) * 0.5)
			if deep < 1.4 and shallow.size() < 8:
				shallow.append("%s %.2f m" % [str(c.round()), deep])
		acc -= a.distance_to(b)
	deeps.sort()
	widths.sort()
	var under := {}
	for lim: float in [0.8, 1.1, 1.4, 1.8]:
		under[lim] = deeps.filter(func(v: float) -> bool: return v < lim).size()
	var narrow := {}
	for lim2: float in [6.0, 8.0, 10.0, 12.0, 14.0, 18.0]:
		narrow[lim2] = widths.filter(func(v: float) -> bool: return v < lim2).size()
	print("world %s: %d sections of the river; its middle is %.2f m deep at the shallowest, %.2f typical; sections under a depth %s; wet width %.1f to %.1f m, under a width %s" % [
		s, n, deeps[0], deeps[deeps.size() / 2], str(under), widths[0], widths[-1], str(narrow)])
	print("     shallow at %s; falls %s; bridges %s" % [str(shallow), str(d.falls.map(func(f: Dictionary) -> String: return "%s drop %.1f" % [str((f["pos"] as Vector2).round()), float(f["drop"])])),
		str(d.bridges.map(func(g: Dictionary) -> String: return "%s deck %.2f over the water" % [str((g["pos"] as Vector2).round()), float(g["deck_y"]) - float(g["water_y"])]))])
	print("     raised by: most it spreads past the drawn half width %s, bank sections past 6 m %s" % [str(spread), str(over)])

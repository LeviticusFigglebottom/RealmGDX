extends SceneTree
## Nothing leafy grows where the ground is snow (RegionFlora.in_snow, GroundCarpet.cell_plants), on the pages a player walks:
##   SN1  every kind the snowy lands may plant is needles, stone or dead wood, or gives its place to one that is
##   SN2  on the whitest blocks no leafy tree or bush and no fungus stands where the ground's look draws snow, but something does stand
##        there; planted: the same blocks without the rule have leaves in the snow
##   SN3  of the small plants only those of the list `winter` and a few straw tufts come through it; planted: without the list they all do
##   SN4  what is green keeps growing below the snow line
##   SN5  how much snow the trees reckon with is what the ground draws
## godot --headless --path game --script res://world/nature/tests/test_snow_rule.gd

const RegionFloraT := preload("res://world/region/region_flora.gd")
const WHITE := 0.65
const HARDY := ["heather", "marram", "steppe_grass"]     # heath and dry straw stand in snow
const FUNGI := ["cap"]
const BLOCKS := 5

var _fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	_fails += 0 if good else 1
	print("%s %s" % ["ok  " if good else "FAIL", what])


func _run() -> void:
	var plan := RegionDesign.make_plan(1, [], 0, {"biomes.enabled": ["taiga", "alpine", "tundra", "mixed_forest", "birch_hills"], "biomes.overlay_rate": 4.0})
	_ok(not plan.has("error"), "a cold country is planned %s" % str(plan.get("error", "")))
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "region_plan": plan, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	var d := rg.design
	if rg.look == null:
		rg.look = RegionBiomeLook.new()
		rg.look.start(d, true)
	else:
		rg.look.wait()
	var data: Dictionary = ThemeData.load_json("lands/biome_flora.json")
	var bank: Object = vw.overworld.bank
	var fl: RefCounted = RegionFloraT.new(d, data)
	var form_of := func(v: String) -> String:
		var own: Dictionary = data["variants"]
		return String((own[v] if own.has(v) else VoxelOverworld.Bank.FINE_SPECS[v])["form"])
	var leafy := func(v: String) -> bool:
		return (form_of.call(v) in RegionFloraT.LEAFY or form_of.call(v) in FUNGI) and not v in HARDY and not v in ["birch_bare", "birch_winter", "reed_winter", "willow_bare"]
	# SN1
	var stays: Array[String] = []
	var as_of: Dictionary = fl.get(&"_snow_as")
	for v: String in fl.get(&"names"):
		for w: String in as_of.get(v, [v]):
			if w != "" and leafy.call(w):
				stays.append("%s -> %s" % [v, w])
	_ok((fl.get(&"names") as Array).size() > 20 and stays.is_empty(), "SN1 of %d kinds none stands in leaf over snow: %s" % [(fl.get(&"names") as Array).size(), stays])
	# The whitest blocks, and the greenest of the same lands.
	var rows: Array = []
	for p: Vector2i in rg.open_pages:
		for bz in RegionGrid.BLOCKS:
			for bx in RegionGrid.BLOCKS:
				var r := RegionGrid.block_rect(p, Vector2i(bx, bz))
				var c := r.get_center()
				var hs := d.design_heights(PackedFloat64Array([c.x, c.x + 30.0, c.x - 30.0]), PackedFloat64Array([c.y, c.y + 30.0, c.y - 30.0]))
				var s := 0.0
				for i in 3:
					s += float(fl.call(&"snow_share", c.x + [0.0, 30.0, -30.0][i], c.y + [0.0, 30.0, -30.0][i], hs[i])) / 3.0
				rows.append([s, r])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var cp := GroundCarpet.new()
	cp.setup(vw.overworld, rg, rg.seed_val, String(vw.biome_id), 1.0)
	var fields := {}
	var asked := {"in": 0, "bad": {}, "was": {}, "all": {}, "small": 0, "by": {}, "small_bad": {}, "small_was": 0, "off": 0.0, "off_n": 0}
	for row: Array in rows.slice(0, BLOCKS):
		await _block(rg, vw, d, row[1], fl, cp, fields, asked, leafy, bank)
	print("     the whitest blocks: %s" % [rows.slice(0, BLOCKS)])
	print("     in the snow: %s" % [asked["all"]])
	_ok(int(asked["in"]) > 30 and (asked["bad"] as Dictionary).is_empty(), "SN2 %d trees, bushes and stones stand in snow, leafy among them: %s" % [asked["in"], asked["bad"]])
	_ok(not (asked["was"] as Dictionary).is_empty(), "SN2 planted: without the rule there are leaves in the snow: %s" % [asked["was"]])
	_ok(int(asked["small"]) > 50 and (asked["small_bad"] as Dictionary).is_empty(), "SN3 %d small plants come through the snow, others than its own: %s" % [asked["small"], asked["small_bad"]])
	_ok(int(asked["small_was"]) > 200, "SN3 planted: without the list %d of other kinds do" % asked["small_was"])
	print("     through the snow: %s" % [asked["by"]])
	_ok(float(asked["off"]) / maxf(float(asked["off_n"]), 1.0) < 0.08, "SN5 the trees' reckoning is %.3f from the ground's snow on average (%d places)" % [float(asked["off"]) / maxf(float(asked["off_n"]), 1.0), asked["off_n"]])
	var low := {"in": 0, "bad": {}, "was": {}, "all": {}, "small": 0, "by": {}, "small_bad": {}, "small_was": 0, "off": 0.0, "off_n": 0, "green": 0}
	var green := rows.filter(func(e: Array) -> bool: return float(e[0]) == 0.0)
	if not green.is_empty():
		await _block(rg, vw, d, green[green.size() / 2][1], fl, cp, fields, low, leafy, bank)
	_ok(int(low.get("green", 0)) > 5, "SN4 below the snow %d leafy trees and bushes stand on one block" % int(low.get("green", 0)))
	cp.free()
	print("SNOW RULE %s, %d fails" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _block(rg: RegionPager, vw: ValleyWorld, d: RegionDesign, r: Rect2, fl: RefCounted, cp: GroundCarpet, fields: Dictionary, out: Dictionary, leafy: Callable, bank: Object) -> void:
	var pid := RegionGrid.page_at(r.get_center().x, r.get_center().y)
	if not fields.has(pid):
		var nf := RegionPageField.new()
		nf.setup_page(d, pid, rg.seed_val, rg.use_native)
		nf.serial = false
		nf.build_page()
		fields[pid] = nf
	var f: RegionPageField = fields[pid]
	for planted: bool in [false, true]:
		var gen := VoxelOverworld.new()
		gen.setup_page(d, f, vw.overworld, rg.seed_val + pid.x * 7919 + pid.y * 104729)
		var own: Dictionary = gen.page_flora.get(&"_snow_as")
		if planted:
			gen.page_flora.set(&"_snow_as", {})
		var buckets := {}
		gen.scatter_flora(buckets, r)
		gen.page_flora.set(&"_snow_as", own)
		gen.free()
		for key: String in buckets:
			var v := key.get_slice("|", 2)
			for xf: Transform3D in buckets[key]:
				var o := xf.origin
				var white := rg.look.snow_at(o.x, o.y, o.z, f.mat_at(o.x, o.z) * 4 + 1)
				if not planted and f.mat_at(o.x, o.z) == VoxelTerrainField.Mat.MEADOW:
					out["off"] += absf(white - float(fl.call(&"snow_share", o.x, o.z, o.y)))
					out["off_n"] += 1
				if white < WHITE:
					if not planted and white == 0.0 and leafy.call(v):
						out["green"] = int(out.get("green", 0)) + 1
					continue
				if planted:
					if leafy.call(v):
						out["was"][v] = int(out["was"].get(v, 0)) + 1
					continue
				out["in"] += 1
				out["all"][v] = int(out["all"].get(v, 0)) + 1
				if leafy.call(v):
					out["bad"][v] = int(out["bad"].get(v, 0)) + 1
	var winter: Array = cp._data["winter"]
	var c0 := Vector2i((r.position / GroundCarpet.CELL).floor())
	var kept := cp._winter_kinds
	for planted2: bool in [false, true]:
		if planted2:
			cp._winter_kinds = {}
			for k: String in cp._data["kinds"]:
				cp._winter_kinds[k] = true
		for ring: String in ["near", "mid"]:
			for q in 64:
				var got := cp.cell_plants(ring, c0 + Vector2i((q % 8) * 2, (q / 8) * 2), f, false, 1.0)
				for kind: String in got:
					if kind.begins_with("fly_") or kind == "shaft":
						continue
					var b: PackedFloat32Array = got[kind]
					for o2 in range(0, b.size(), GroundCarpet.STRIDE):
						var x := b[o2 + 3]
						var z := b[o2 + 11]
						if rg.look.snow_at(x, b[o2 + 7], z, f.mat_at(x, z) * 4 + 1) < WHITE:
							continue
						var own_kind := kind in winter or kind.begins_with("grass") or kind.begins_with("tall")
						if planted2:
							out["small_was"] += 0 if own_kind else 1
							continue
						out["small"] += 1
						out["by"][kind] = int(out["by"].get(kind, 0)) + 1
						if not own_kind:
							out["small_bad"][kind] = int(out["small_bad"].get(kind, 0)) + 1
	cp._winter_kinds = kept
	await process_frame

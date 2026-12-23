extends SceneTree
## Top-down plan pictures of where the places of interest stand in the region (docs/cloud/l/pois/plan_seed<N>.png):
## ground shaded by height and the dominant biome, the river, the roads, Belorgard's square, the settlements' and
## other sites' keep rectangles (grey), and each place's footprint in its kind's colour (legend in
## docs/cloud/l/POIS.md). Headless:
##   godot --headless --path game --script res://world/pois/tools/plan_poi_map.gd

const PX := 4.0                         # metres a pixel
const KIND_COLS := {
	"watchtower": "#e04040", "roadside_shrine": "#ffd040", "standing_stones": "#c080ff", "battlefield": "#801010",
	"outlying_farm": "#f0a040", "woodcutter_camp": "#40a040", "hunting_lodge": "#a06030", "bandit_camp": "#ff40c0",
	"mine_entrance": "#808080", "hermit_hut": "#40e0e0", "wizards_ruin": "#4060ff", "shipwreck": "#ffffff",
	"monster_nest": "#202020", "old_bridge": "#b0b0ff", "border_post": "#ff8000"}


func _initialize() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	var out := ProjectSettings.globalize_path("res://").path_join("../docs/cloud/l/pois")
	for sd: int in [1, 2]:
		var d := RegionDesign.new()
		d.setup(vw.landscape, sd, RegionDesign.make_plan(sd), rg.use_native)
		var pr := d.playable()
		var n := int(pr.size.x / PX)
		var img := Image.create(n, n, false, Image.FORMAT_RGB8)
		var xs := PackedFloat64Array()
		var zs := PackedFloat64Array()
		for j in n:
			for i in n:
				xs.append(pr.position.x + (float(i) + 0.5) * PX)
				zs.append(pr.position.y + (float(j) + 0.5) * PX)
		var hs := d.design_heights(xs, zs)
		var lo := INF
		var hi := -INF
		for hv in hs:
			lo = minf(lo, hv)
			hi = maxf(hi, hv)
		var bcol := {}
		for j2 in n:
			for i2 in n:
				var k := j2 * n + i2
				var x := xs[k]
				var z := zs[k]
				var b := d.biome_at(x, z) if (i2 % 4 == 0 and j2 % 4 == 0) or not bcol.has(Vector2i(i2 / 4, j2 / 4)) else ""
				if b != "":
					var bj := PoiStyle.biome_json(b)
					var top := String(((bj.get("palette", {}) as Dictionary).get("roles", {}) as Dictionary).get("top", "grass"))
					var hx: Array = PoiStyle.group_hexes(top, bj)
					bcol[Vector2i(i2 / 4, j2 / 4)] = Color.html(String(hx[0])) if not hx.is_empty() else Color(0.4, 0.5, 0.3)
				var c: Color = bcol.get(Vector2i(i2 / 4, j2 / 4), Color(0.4, 0.5, 0.3))
				var t := (hs[k] - lo) / maxf(hi - lo, 1.0)
				c = c.lerp(Color(0.3, 0.3, 0.3), 0.35).darkened(0.35 - t * 0.5)
				if d._query_river_info(x, z).x < 0.0:
					c = Color(0.15, 0.3, 0.45)
				elif RegionSites._road_at(d, x, z).x < 0.0:
					c = Color(0.55, 0.45, 0.3)
				if absf(x) < 256.0 and absf(z) < 256.0:
					c = c.lerp(Color(0.1, 0.1, 0.1), 0.5)
				img.set_pixel(i2, j2, c)
		for st: Dictionary in d.sites:
			var kind := String(st["kind"])
			var col := Color(0.75, 0.75, 0.75)
			if kind.begins_with("poi_"):
				col = Color.html(String(KIND_COLS.get(kind.substr(4), "#ff00ff")))
			for kr: Rect2 in st.get("keep_rects", []):
				var r := Rect2((kr.position - pr.position) / PX, kr.size / PX).grow(1.0 if kind.begins_with("poi_") else 0.0)
				img.fill_rect(Rect2i(r), col)
		var p := out.path_join("plan_seed%d.png" % sd)
		print("saved %s (%s)" % [p, error_string(img.save_png(p))])
	quit()

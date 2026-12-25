extends SceneTree
## Cloud Y: every land has its two scenic places, by a rule of the land and not of the seed (the lead, 2026-12-23: nature's census found
## nine lands without a story place). Real countries laid with the lands asked for by name (RegionDesign, no world).
##   SL1  wherever a land lies, both its places stand in it, each on its own land's ground, with a form of its own
##        (planted: a planner that knows no place for the first land is caught)
##   SL2  no place is in two lands, none stands twice
##   SL3  one of each land's two at the least is made out from 80 m or more
##   SL5  a detour, not a secret: how far from a road they lie (red on the planner of before: up to 870 m).
##        400 m: the planners that took what lies out of sight for faultless measured 409 and more; the crystal barrens of seed 2, all cliffs
##        and uneven ground, measure 357 with every spot looked at, for a place he cannot come to is no better for being near
##   SL4  the same twice from one seed
## Prints a line a place: seed, lands asked, where, how far off the road, from how far it is made out (the photographer's list).
## Env: Y_LANDS=alpine,glacier;ashlands,... (groups), Y_LAND_SEEDS=1,2
## Run: godot --headless --path game --script res://tests/wild/test_wild_scenic_lands.gd   (about half a minute a country)

const GROUPS := "alpine,redrock_canyon,necropolis_plain;ashlands,blighted_land,crystal_barrens;glacier,obsidian_fields,skyshard_reach;cactus_scrub,laurel_forest,olive_terraces"

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func missing(laid: Array, rows: Array, wc: WildCountry) -> Array[String]:
	var out: Array[String] = []
	for land: String in laid:
		var own := wc.scenic_of(land)
		if own.size() < 2:
			out.append("%s has %d places" % [land, own.size()])
		for poi: String in own:
			if not rows.any(func(r: Dictionary) -> bool: return String(r["poi"]) == poi):
				out.append("%s without %s" % [land, poi])
	return out


func _run() -> void:
	ScenicStand.Forms.warm()
	var wc := WildCountry.new(WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL))))
	var env := OS.get_environment("Y_LANDS")
	var seeds := OS.get_environment("Y_LAND_SEEDS")
	var bad: Array[String] = []
	var off: Array[String] = []
	var near: Array[String] = []
	var same := true
	var fault := false
	var far_off := 0
	var far_of := 0
	var worst := 0.0
	var never: Array[String] = []
	var laid_all := {}
	for group: String in (env if env != "" else GROUPS).split(";"):
		var ids := Array(group.split(","))
		for sd_s: String in (seeds if seeds != "" else "1,2").split(","):
			var sd := int(sd_s)
			var plan := RegionDesign.make_plan(sd, [], 0, {"biomes.enabled": ids, "biomes.overlay_rate": 4.0})
			var bel := ValleyLandscapeBuilder.new()
			bel.prepare(sd)
			var d := RegionDesign.new()
			d.setup(bel, sd, plan, true)
			var t := WildCountry.RegionTerrain.new(d, RegionPlaces.hamlet_places(d.plan["hamlets"] as Array, []))
			var known := wc.plan(sd, t)
			var out := known.duplicate()
			var t0 := Time.get_ticks_msec()
			var rows := wc.add_scenic(sd, t, out, [])
			var ms := Time.get_ticks_msec() - t0
			var again := wc.add_scenic(sd, t, known.duplicate(), [])
			same = same and str(again) == str(rows)
			# A land lies here when one of the planner's own spots is in it.
			var ground := {}
			var nearest := {}                         # land -> how far its nearest spot is from a road: no place of it can do better
			for pg: Rect2 in t.pages():
				for i in 16:
					var q := pg.position + pg.size * Vector2(0.125 + 0.25 * (i % 4), 0.125 + 0.25 * (i / 4))
					var b := t.biome(q.x, q.y)
					nearest[b] = minf(float(nearest.get(b, INF)), WildCountryNests.road_dist(t.roads(), q))
					ground[b] = int(ground.get(b, 0)) + 1
			var laid := ids.filter(func(l: String) -> bool: return ground.has(l))
			for l: String in ids:
				if laid.has(l):
					laid_all[l] = true
			print("  seed %d, asked %s: spots a land %s, %d scenic places in %d ms" % [sd, str(ids), str(ground), rows.size(), ms])
			for m in missing(laid, rows, wc):
				bad.append("seed %d %s" % [sd, m])
			if not laid.is_empty() and not fault:
				var gone := rows.filter(func(r: Dictionary) -> bool: return not wc.scenic_of(String(laid[0])).has(String(r["poi"])))
				fault = not missing(laid, gone, wc).is_empty()
			var seen := {}
			for r: Dictionary in rows:
				var at: Vector3 = r["pos"]
				var poi := String(r["poi"])
				if seen.has(poi) or not wc.scenic_of(t.biome(at.x, at.z)).has(poi) or not ScenicStand.Forms.has_form(poi.trim_prefix("sc:")):
					off.append("seed %d %s at (%.0f, %.0f) on %s" % [sd, poi, at.x, at.z, t.biome(at.x, at.z)])
				seen[poi] = true
				var from_road := (r["road"] as Vector2).distance_to(Vector2(at.x, at.z))
				worst = maxf(worst, from_road - maxf(ScenicStand.seen_m(poi), float(nearest[t.biome(at.x, at.z)])))
				far_of += 1
				far_off += 1 if from_road > ScenicStand.seen_m(poi) + 100.0 else 0
				if ids.has(t.biome(at.x, at.z)):
					print("  PLACE %s %s seed %d at (%.0f, %.0f) yaw %.2f, %.0f m off the road, made out from %.0f m" % [t.biome(at.x, at.z), poi, sd, at.x, at.z, float(r["yaw"]),
						(r["road"] as Vector2).distance_to(Vector2(at.x, at.z)), ScenicStand.seen_m(poi)])
	for l: String in laid_all:
		if not wc.scenic_of(l).any(func(p: String) -> bool: return ScenicStand.seen_m(p) >= 80.0):
			near.append(l)
	for group: String in (env if env != "" else GROUPS).split(";"):
		for l: String in group.split(","):
			if not laid_all.has(l):
				never.append(l)
	_gate("SL1", bad.is_empty() and fault and never.is_empty(), "both of each land's places stand wherever the land lies (planted: a land without them is caught)", "%s; never laid: %s; planted caught %s" % [str(bad), str(never), fault])
	_gate("SL2", off.is_empty(), "each on its own land's ground, once, with its form", str(off))
	_gate("SL3", near.is_empty(), "one of each two is made out from 80 m or more", str(near))
	_gate("SL5", far_off * 4 <= far_of and worst <= 400.0, "a detour, not a secret: three in four are made out from a road or lie within 100 m of being so, none over 400 m farther than its land's nearest spot", "%d of %d are not; the worst %.0f m farther" % [far_off, far_of, worst])
	_gate("SL4", same, "the same twice from one seed")
	print("test_wild_scenic_lands: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)

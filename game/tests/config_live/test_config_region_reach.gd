extends SceneTree
## Lane c-config gate: the New Journey rules the country round Belorgard reads (schema `reach_region: live`), on the
## valley path with the region on. Each rule is set alone against a journey without it: a ValleySession boots with
## the journey's overrides (as the Living Valley does), then ValleyWorld.build_valley(session, 0, {region: true}) builds
## the country the player walks into (RegionDesign.plan_for reads game_session.config_overrides; SettlementPlanner
## reads the settlement.* rules). The two countries must differ in what the player meets there:
##   R1  each region-live rule (schema list): the facet it governs differs (the extent a player can walk, the relief,
##       the biomes and where each lies on a 33 x 33 grid, the blend between them, the dungeon entrances, the hamlets,
##       the settlements' buildings and layout)
##   R2  with the region off (the shipped default) the same rules leave the valley as it is: no country, the same
##       bounds, no hamlet places. That is why these rules stay `reach: pending` (no row) until the region is on.
##   R3  seeds: two seeds with the same settings build two different countries; one seed twice builds the same one
##   R4  the menu offers the region-live rules when the region is on (M6SchemaConfig.region_view 1), and not when off
##   godot --headless --path game --script res://tests/config_live/test_config_region_reach.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const RegionPlanT := preload("res://world/region/region_plan.gd")
const GRID := 33
const SIX := ["birch_hills", "chalk_downs", "fen", "highland_moor", "steppe", "taiga"]

## [knob, overrides A, overrides B, facet that must differ]
var cases: Array = [
	["world.size", {}, {"world.size": "tiny"}, "extent"],
	["world.size_km", {"world.size": "custom", "world.size_km": 3.5}, {"world.size": "custom", "world.size_km": 6.0}, "extent"],
	["world.mountainousness", {}, {"world.mountainousness": 2.0}, "relief"],
	["world.climate", {}, {"world.climate": "cold"}, "biome_ids"],
	["world.climate_spread", {}, {"world.climate_spread": 2.0}, "biome_grid"],
	["world.climate_axis", {}, {"world.climate_axis": "radial"}, "biome_grid"],
	["world.rainfall", {}, {"world.rainfall": 0.5}, "biome_grid"],
	["world.dungeon_density", {"world.dungeon_density": 0.0}, {"world.dungeon_density": 2.0}, "entrances"],
	["settlement.density", {}, {"settlement.density": 2.0}, "hamlets"],
	["biomes.target_count", {"biomes.target_count": 3}, {"biomes.target_count": 8}, "biome_ids"],
	["biomes.enabled", {}, {"biomes.enabled": SIX}, "biome_ids"],
	["biomes.weights", {}, {"biomes.weights": {"__first__": 0.0}}, "biome_ids"],
	["biomes.patch_scale_km", {}, {"biomes.patch_scale_km": 0.5}, "biome_grid"],
	["biomes.climate_fidelity", {}, {"biomes.climate_fidelity": 0.1}, "biome_grid"],
	["biomes.edge_blend_m", {}, {"biomes.edge_blend_m": 160.0}, "blend"],
	["settlement.rural_spread", {}, {"settlement.rural_spread": 2.0}, "settlements"],
	["settlement.identity_strength", {}, {"settlement.identity_strength": 0.0}, "settlements"],
	["settlement.max_tier", {}, {"settlement.max_tier": "hamlet"}, "settlements"],
	["settlement.size_distribution", {}, {"settlement.size_distribution": "few_large"}, "settlements"],
]

var _cache := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var u = U.new("config_region_reach")
	var t0 := Time.get_ticks_msec()
	var schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DataRoot.schema_path()))
	var region_live: Array[String] = []
	for kd: Dictionary in schema.get("knobs", []):
		if String(kd.get("reach_region", "")) == "live":
			region_live.append(String(kd["key"]))
	var tested := {}
	for c: Array in cases:
		tested[String(c[0])] = true
	var untested: Array[String] = []
	for k in region_live:
		if not tested.has(k):
			untested.append(k)
	u.check(region_live.size() >= 15 and untested.is_empty(), "every region-live rule has a case here", [region_live.size(), untested])

	var base := _country({})
	u.check(bool(base.get("ok", false)), "the valley builds with the region on", [base.get("error", "")])
	if not bool(base.get("ok", false)):
		quit(u.finish())
		return
	var first_biome := String((base["biome_ids"] as Array)[0])
	print("default country: extent %s, %d biomes %s, %d hamlets (%d places to arrive in), %d entrances, %d settlements, %d ms" % [str(base["extent"]),
		(base["biome_ids"] as Array).size(), str(base["biome_ids"]), (base["hamlets"] as Array).size(), int(base["places"]), int(base["entrances"]),
		(base["settlements"] as Array).size(), int(base["ms"])])

	# R1: two values, two countries.
	for c: Array in cases:
		var key := String(c[0])
		if not region_live.has(key):
			u.check(false, "R1 %s is marked reach_region live in the schema" % key)
			continue
		var a := _country(_fix(c[1], first_biome))
		var b := _country(_fix(c[2], first_biome))
		var facet := String(c[3])
		var ok := bool(a.get("ok", false)) and bool(b.get("ok", false)) and str(a.get(facet)) != str(b.get(facet))
		u.check(ok, "R1 %s: the country's %s differs" % [key, facet], [_short(a.get(facet)), _short(b.get(facet))])
		match key:
			"world.size":
				u.check(float((b["extent"] as Array)[0]) < float((a["extent"] as Array)[0]), "R1 world.size: a tiny valley is smaller")
			"world.mountainousness":
				u.check(float(b["relief"][1]) > float(a["relief"][1]) + 5.0, "R1 world.mountainousness: the hills stand higher", [a["relief"], b["relief"]])
			"world.dungeon_density":
				u.check(int(a["entrances"]) == 0 and int(b["entrances"]) >= 5, "R1 world.dungeon_density: none at 0, five or more at 2", [a["entrances"], b["entrances"]])
			"settlement.density":
				u.check((a["hamlets"] as Array).size() == 3 and (b["hamlets"] as Array).size() == 4, "R1 settlement.density: 3 hamlets, then 4",
					[(a["hamlets"] as Array).size(), (b["hamlets"] as Array).size()])
				u.check((b["settlements"] as Array).size() > (a["settlements"] as Array).size(), "R1 settlement.density: a settlement is built for the 4th",
					[(a["settlements"] as Array).size(), (b["settlements"] as Array).size(), "places to arrive in: %d, %d" % [int(a["places"]), int(b["places"])]])
			"biomes.target_count":
				u.check((a["biome_ids"] as Array).size() == 3 and (b["biome_ids"] as Array).size() == 8, "R1 biomes.target_count: 3 biomes, then 8",
					[a["biome_ids"], b["biome_ids"]])
			"biomes.enabled":
				var only := true
				for id: Variant in b["biome_ids"]:
					only = only and (SIX.has(String(id)) or String(id) == String(b["basin_biome"]))
				u.check(only, "R1 biomes.enabled: only the chosen biomes (and the basin's own)", [b["biome_ids"]])
			"biomes.weights":
				u.check(not (b["biome_ids"] as Array).has(first_biome) or first_biome == String(b["basin_biome"]),
					"R1 biomes.weights: a biome weighted 0 leaves the valley", [first_biome, b["biome_ids"]])

	# R2: with the region off the valley is the shipped one whatever these rules say.
	var off_base := _country({}, false)
	for ov: Dictionary in [{"world.size": "tiny"}, {"settlement.density": 2.0}, {"biomes.target_count": 3}, {"world.dungeon_density": 2.0}]:
		var off := _country(ov, false)
		u.check(bool(off.get("ok", false)) and not bool(off["region"]) and str(off["extent"]) == str(off_base["extent"])
			and int(off["places"]) == 0 and String(off["ground"]) == String(off_base["ground"]),
			"R2 region off: %s leaves the valley as shipped" % str(ov.keys()), [off.get("extent"), off_base.get("extent")])

	# R3: two seeds, two countries; one seed twice, one country.
	var s4 := _country({}, true, 4)
	var s9 := _country({}, true, 9)
	var s4b := _country({}, true, 4, false)
	u.check(str(s4["biome_grid"]) != str(s9["biome_grid"]) and str(s4["relief"]) != str(s9["relief"]),
		"R3 seeds 4 and 9: the biomes lie differently and the ground stands differently", [s4["biome_ids"], s9["biome_ids"]])
	u.check(str(s4["hamlets"]) != str(s9["hamlets"]) and str(s4["settlements"]) != str(s9["settlements"]),
		"R3 seeds 4 and 9: other hamlets, other settlements", [_short(s4["hamlets"]), _short(s9["hamlets"])])
	u.check(str(_strip(s4)) == str(_strip(s4b)), "R3 seed 4 twice: the same country")

	# R4: the menu offers these rules with the region on, not with it off.
	var cfg := M6SchemaConfig.new()
	var lr: Dictionary = cfg.load_all()
	cfg.region_view = 0
	var off_keys := cfg.offered_keys()
	cfg.region_view = 1
	var on_keys := cfg.offered_keys()
	var hidden_ok := true
	var shown_ok := true
	for k in region_live:
		hidden_ok = hidden_ok and (off_keys.has(k) == (String(_knob(schema, k).get("reach", "")) in ["live", "chronicle"]))
		shown_ok = shown_ok and (on_keys.has(k) or String(_knob(schema, k).get("tier", "")) == "hidden")
	u.check(not off_keys.is_empty() and hidden_ok and shown_ok and on_keys.size() > off_keys.size(),
		"R4 the menu offers the region's rules only when the region is on", [off_keys.size(), on_keys.size(), lr.get("ok", "?")])
	print("config_region_reach: %d ms" % (Time.get_ticks_msec() - t0))
	quit(u.finish())


func _knob(schema: Dictionary, key: String) -> Dictionary:
	for kd: Dictionary in schema.get("knobs", []):
		if String(kd["key"]) == key:
			return kd
	return {}


func _fix(ov: Dictionary, first_biome: String) -> Dictionary:
	var out := ov.duplicate(true)
	if out.get("biomes.weights") is Dictionary and (out["biomes.weights"] as Dictionary).has("__first__"):
		out["biomes.weights"] = {first_biome: 0.0}
	return out


func _short(v: Variant) -> String:
	var s := str(v)
	return s if s.length() < 160 else s.substr(0, 157) + "..."


func _strip(c: Dictionary) -> Dictionary:
	var o := c.duplicate()
	o.erase("ms")
	return o


## Boots the journey (ValleySession, overrides as the menu hands them) and builds its valley as the Living Valley does,
## the region on or off; returns what a player meets there.
func _country(ov: Dictionary, region := true, seed_v := 1, cached := true) -> Dictionary:
	var ck := "%s|%s|%d" % [JSON.stringify(ov, "", true), region, seed_v]
	if cached and _cache.has(ck):
		return _cache[ck]
	var t := Time.get_ticks_msec()
	var s := ValleySession.new()
	var r := s.boot({"seed": seed_v, "player_slots": [0], "jump_in_year": 1, "config_overrides": ov})
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", ""))}
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(s, 0, {"region": region, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var out := {"ok": true, "region": vw.region != null, "ground": String(vw.biome_id)}
	var wb: Rect2 = vw.world_bounds
	out["extent"] = [snappedf(wb.size.x, 0.1), snappedf(wb.size.y, 0.1), snappedf(wb.position.x, 0.1)]
	out["places"] = vw.hamlet_places.size()      # the hamlets a player can arrive in (those ValleyMap's roster knows)
	out["hamlets"] = []
	out["biome_ids"] = []
	out["basin_biome"] = ""
	out["biome_grid"] = []
	out["blend"] = 0
	out["relief"] = []
	out["entrances"] = 0
	out["settlements"] = []
	if vw.region != null:
		var d: RegionDesign = vw.region.design
		out["biome_ids"] = (d.plan.get("biomes", {}) as Dictionary).get("ids", []).duplicate()
		out["basin_biome"] = String((d.plan.get("basin", {}) as Dictionary).get("biome", ""))
		var pr := d.playable()
		var grid: Array = []
		var mixed := 0
		var lo := INF
		var hi := -INF
		for iz in GRID:
			for ix in GRID:
				var x := pr.position.x + pr.size.x * (float(ix) + 0.5) / float(GRID)
				var z := pr.position.y + pr.size.y * (float(iz) + 0.5) / float(GRID)
				grid.append(d.biome_at(x, z))
				var w := RegionPlanT.biome_weights_at(d.plan, x, z)
				var top := 0.0
				for wi in w.size():
					top = maxf(top, w[wi])
				if top < 0.95:
					mixed += 1
				var y := d.design_height(x, z)
				lo = minf(lo, y)
				hi = maxf(hi, y)
		out["biome_grid"] = grid
		out["blend"] = mixed
		out["relief"] = [snappedf(lo, 0.01), snappedf(hi, 0.01)]
		out["entrances"] = d.entrances.size()
		var hp: Array = []
		for h: Variant in d.hamlets:                 # the plan's outlying hamlets, standing in the country
			if h is Dictionary and not bool((h as Dictionary).get("hub", false)):
				hp.append([String((h as Dictionary).get("id", "")), int((h as Dictionary).get("settlement_id", 0)), str(RegionPlaces.hamlet_pos(h))])
		out["hamlets"] = hp
		var recs: Array = []
		for rec: Dictionary in d.settlement_recs:
			var sum := Vector2.ZERO
			for bd: Variant in rec.get("buildings", []):
				if bd is Dictionary and (bd as Dictionary).get("pos") is Vector2:
					sum += (bd as Dictionary)["pos"]
			recs.append([String(rec.get("name", "")), String(rec.get("pattern", "")), String(rec.get("trade", "")),
				String(rec.get("culture", "")), (rec.get("buildings", []) as Array).size(), str(sum.snapped(Vector2(0.1, 0.1)))])
		out["settlements"] = recs
	out["ms"] = Time.get_ticks_msec() - t
	vw.get_parent().remove_child(vw)
	vw.free()
	if cached:
		_cache[ck] = out
	return out

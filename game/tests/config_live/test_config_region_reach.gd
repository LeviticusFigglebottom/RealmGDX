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
## Speed: a full ValleyWorld build with the region on takes 15-45 s on a shared box, so the full build is done for the
## default country, the region-off valley (R2) and seeds (R3); the R1 pairs build the country the way ValleyWorld.build_valley
## does it (RegionDesign.plan_for + SettlementPlanner.journey_inputs + RegionDesign.setup on the valley's prepared
## landscape) and R0 checks that this gives exactly the full build's country.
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
	["settlement.identity_strength", {"settlement.identity_strength": 0.0}, {"settlement.identity_strength": 2.0}, "settlements", [1, 2, 3, 4, 5, 6]],
	["settlement.max_tier", {}, {"settlement.max_tier": "hamlet"}, "settlements"],
	["settlement.size_distribution", {}, {"settlement.size_distribution": "few_large"}, "settlements"],
	["world.poi_density", {"world.poi_density": 0.3}, {"world.poi_density": 2.5}, "pois"],
	["biomes.overlay_rate", {"biomes.overlay_rate": 0.0}, {"biomes.overlay_rate": 2.0}, "biome_ids", [1, 2, 3, 4]],     # a rare land needs a host land with room for it
	["content.flora_density", {"content.flora_density": 0.25}, {"content.flora_density": 1.75}, "flora"],
	["content.clutter", {"content.clutter": 0.0}, {"content.clutter": 2.0}, "dress"],
	["content.variety", {"content.variety": 0.0}, {"content.variety": 2.0}, "looks"],
	["content.age_bias", {"content.age_bias": -1.0}, {"content.age_bias": 1.0}, "looks"],
	["content.storeys_max", {"content.storeys_max": 1}, {"content.storeys_max": 3}, "looks"],
	["culture.style_spread", {"culture.style_spread": 0.0}, {"culture.style_spread": 2.0}, "looks"],
	["culture.biome_adaptation", {"culture.biome_adaptation": 0.0}, {"culture.biome_adaptation": 1.0}, "looks"],
	["settlement.district_contrast", {"settlement.district_contrast": 0.0}, {"settlement.district_contrast": 2.0}, "looks"],
	["people.uniqueness_strictness", {}, {"people.uniqueness_strictness": 0.0}, "look_rules"],
]

var _cache := {}
var _landscapes := {}
var _base_design: RegionDesign = null   # the default country of _fast({}), for _replanned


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

	# R0: the R1 builder gives the full build's country.
	var fast_base := _fast({})
	u.check(str(_strip(fast_base)) == str(_strip(base)), "R0 the R1 builder makes the country ValleyWorld.build_valley makes",
		[_short(_strip(fast_base)), _short(_strip(base))])

	# R1: two values, two countries. A rule that tunes a draw (identity_strength: how far each hamlet strays from the
	# trade its land suits) may leave one seed's hamlets as they were, so its case names seeds to try: some must differ.
	for c: Array in cases:
		var key := String(c[0])
		if not region_live.has(key):
			u.check(false, "R1 %s is marked reach_region live in the schema" % key)
			continue
		var facet := String(c[3])
		var a := {}
		var b := {}
		var ok := false
		var tried: Array = []
		for sd: Variant in (c[4] if c.size() > 4 else [1]):
			var sites_only := facet in ["pois", "flora", "dress", "looks", "look_rules"]
			a = _replanned(c[1]) if sites_only else _fast(_fix(c[1], first_biome), int(sd))
			b = _replanned(c[2]) if sites_only else _fast(_fix(c[2], first_biome), int(sd))
			tried.append(int(sd))
			ok = bool(a.get("ok", false)) and bool(b.get("ok", false)) and str(a.get(facet)) != str(b.get(facet))
			if ok:
				break
		u.check(ok, "R1 %s: the country's %s differs" % [key, facet], [_short(a.get(facet)), _short(b.get(facet)), "seeds tried %s" % str(tried)])
		match key:
			"world.size":
				u.check(float((b["extent"] as Array)[0]) < float((a["extent"] as Array)[0]), "R1 world.size: a tiny valley is smaller")
			"world.mountainousness":
				u.check(float(b["relief"][1]) > float(a["relief"][1]) + 5.0, "R1 world.mountainousness: the hills stand higher", [a["relief"], b["relief"]])
			"world.dungeon_density":
				# The plan lays the sites; cloud F's SettlementPlanner.plan_entrances keeps an entrance only where the ground
				# is level enough (relief_m), so fewer entrances than sites stand in the country.
				u.check(int(a["sites"]) == 0 and int(b["sites"]) >= 5 and int(a["entrances"]) == 0 and int(b["entrances"]) >= 1,
					"R1 world.dungeon_density: no dungeon at 0; at 2 five or more sites and an entrance to walk into",
					["sites", a["sites"], b["sites"], "entrances", a["entrances"], b["entrances"]])
			"settlement.density":
				u.check((a["hamlets"] as Array).size() == 3 and (b["hamlets"] as Array).size() == 4, "R1 settlement.density: 3 hamlets, then 4",
					[(a["hamlets"] as Array).size(), (b["hamlets"] as Array).size()])
				u.check((b["settlements"] as Array).size() > (a["settlements"] as Array).size(), "R1 settlement.density: a settlement is built for the 4th",
					[(a["settlements"] as Array).size(), (b["settlements"] as Array).size(), "places to arrive in: %d, %d" % [int(a["places"]), int(b["places"])]])
			"world.poi_density":
				u.check((b["pois"] as Array).size() > (a["pois"] as Array).size() * 2, "R1 world.poi_density: far more places to find at 2.5 than at 0.3",
					[(a["pois"] as Array).size(), (b["pois"] as Array).size()])
			"content.flora_density":
				u.check(int(b["flora"]) > int(a["flora"]) * 2, "R1 content.flora_density: more than twice the trees and undergrowth at 1.75 as at 0.25", [a["flora"], b["flora"]])
			"content.clutter":
				u.check(int(b["dress"]) > int(a["dress"]) * 3 / 2, "R1 content.clutter: more stands about the houses at 2 than at 0", [a["dress"], b["dress"]])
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
	var s9 := _fast({}, 9)
	var s4b := _fast({}, 4)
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
	_facets(out, vw.region.design if vw.region != null else null)
	out["ms"] = Time.get_ticks_msec() - t
	vw.get_parent().remove_child(vw)
	vw.free()
	if cached:
		_cache[ck] = out
	return out


## What a player meets in the country `d` (null: the region is off), into `out`.
func _facets(out: Dictionary, d: RegionDesign) -> void:
	out["hamlets"] = []
	out["biome_ids"] = []
	out["basin_biome"] = ""
	out["biome_grid"] = []
	out["blend"] = 0
	out["relief"] = []
	out["entrances"] = 0
	out["sites"] = 0
	out["settlements"] = []
	out["pois"] = []
	out["looks"] = []
	out["dress"] = 0
	out["flora"] = 0
	out["look_rules"] = {}
	if d != null:
		_look_facets(out, d)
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
		out["sites"] = (d.plan.get("sites", []) as Array).size()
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


## What the look rules move (LookKnobs, the places of interest, the flora), into `out`.
func _look_facets(out: Dictionary, d: RegionDesign) -> void:
	out["pois"] = []
	out["looks"] = []
	out["dress"] = 0
	out["flora"] = 0
	out["look_rules"] = LookKnobs.of_design(d)
	for st: Dictionary in d.sites:
		for p: Dictionary in st.get("parts", []):
			if String(p["kind"]) == "poi":
				out["pois"].append([String(p["type"]), str(st["pos"])])
			elif p.has("style"):
				out["looks"].append(RegionSites.part_key(p))
	for rd: Dictionary in d.settlement_recs:
		out["dress"] = int(out["dress"]) + int((rd.get("dress", {}) as Dictionary).get("props", 0))
	var rf: RefCounted = preload("res://world/region/region_flora.gd").new(d, ThemeData.load_json("lands/biome_flora.json"))
	for q in 6000:
		var fx := 300.0 + float(q % 100) * 4.0
		var fz := -120.0 + float(q / 100) * 4.0
		var ch: Array = rf.call(&"choose", fx, fz, q % 100, q / 100, 1, d.sample_biome(fx, fz), 40.0, 0.5, 0.5)
		if not ch.is_empty() and String(ch[0]) != "":
			out["flora"] = int(out["flora"]) + 1


## The default country with only its sites planned again under `ov` (the look rules leave the plan, the ground and the
## roads alone, so a whole new country for each would only cost minutes): the inputs come from a journey booted with the
## rule, through SettlementPlanner.journey_inputs, as RegionPager.prepare takes them.
func _replanned(ov: Dictionary) -> Dictionary:
	var s := ValleySession.new()
	var r := s.boot({"seed": 1, "player_slots": [0], "jump_in_year": 1, "config_overrides": ov})
	if not bool(r.get("ok", false)) or _base_design == null:
		return {"ok": false, "error": String(r.get("error", "no base design"))}
	var settle := SettlementPlanner.journey_inputs(s, _base_design.plan)
	_base_design.settlement_facts = settle.get("facts", {})
	_base_design.settlement_knobs = settle.get("knobs", {})
	_base_design.set_meta(&"poi_knobs", settle.get("poi_knobs", {}))
	RegionSites.plan(_base_design)
	var out := {"ok": true}
	_look_facets(out, _base_design)
	return out


## The country as ValleyWorld.build_valley makes it with the region on (valley_world.gd, the "B1 S0" block: the valley's
## landscape prepared for the seed, RegionDesign.plan_for, SettlementPlanner.journey_inputs, the design set up on it,
## the session's roster adopted from the plan (_adopt_plan_roster), the places a player can arrive in),
## without the overworld, collision and pages the player's world adds around it. R0 holds it to the full build.
func _fast(ov: Dictionary, seed_v := 1) -> Dictionary:
	var ck := "fast|%s|%d" % [JSON.stringify(ov, "", true), seed_v]
	if _cache.has(ck):
		return _cache[ck]
	var t := Time.get_ticks_msec()
	var s := ValleySession.new()
	var r := s.boot({"seed": seed_v, "player_slots": [0], "jump_in_year": 1, "config_overrides": ov})
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", ""))}
	var h: Dictionary = s.valley_map.hamlets[0]
	var sid := int(h["settlement_id"])
	var wseed := int(s.world_seed)
	if not _landscapes.has(wseed):
		var ls: ValleyLandscapeBuilder = load("res://scenes/valley/valley_landscape_builder.gd").new()
		ls.prepare(wseed, StringName(String(h["biome"])), false)
		_landscapes[wseed] = ls
	var land: ValleyLandscapeBuilder = _landscapes[wseed]
	var plan := RegionDesign.plan_for(s, sid, wseed, {})
	var settle := SettlementPlanner.journey_inputs(s, plan)
	var d := RegionDesign.new()
	d.settlement_facts = settle.get("facts", {})
	d.settlement_knobs = settle.get("knobs", {})
	d.set_meta(&"poi_knobs", settle.get("poi_knobs", {}))
	d.set_meta(&"poi_sites", settle.get("poi_sites", []))
	d.set_meta(&"poi_events", settle.get("poi_events", []))
	d.setup(land, wseed, plan, OS.get_environment("REALM_REGION_NATIVE") != "0")
	if ov.is_empty() and seed_v == 1:
		_base_design = d
	var out := {"ok": true, "region": true, "ground": String(h["biome"])}
	var wb := d.playable()
	out["extent"] = [snappedf(wb.size.x, 0.1), snappedf(wb.size.y, 0.1), snappedf(wb.position.x, 0.1)]
	var src: Array = []                          # ValleyWorld._adopt_plan_roster: the session's hamlets become the plan's
	for ph: Variant in (d.plan.get("hamlets", []) as Array):
		if not (ph is Dictionary):
			continue
		var dh := (ph as Dictionary).duplicate()
		var rec := SettlementPlanner.record_at(d.settlement_recs, RegionPlaces.hamlet_pos(dh))
		if not rec.is_empty() and String(rec.get("culture", "")) != "":
			dh["culture"] = String(rec["culture"])
		src.append(dh)
	s.valley_map.adopt_plan(src, s.chronicle, s.structure_states)
	var roster: Array = s.valley_map.hamlets
	out["places"] = (RegionPlaces.hamlet_places(d.plan["hamlets"] as Array, roster) if d.plan.get("hamlets") is Array
		else RegionPlaces.hamlet_places(roster, roster)).size()
	_facets(out, d)
	out["ms"] = Time.get_ticks_msec() - t
	_cache[ck] = out
	return out

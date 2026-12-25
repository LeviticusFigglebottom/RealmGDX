extends SceneTree
## Inspect Chronicle SiteDescriptor output for seed/preset/settlement with and without fire.

func _init() -> void:
	for cfg: Dictionary in [
		{label = "CTL s4 y40", preset = "old_empire", seed = 1, settlement = 4, years = 40, ignite_year = -1},
		{label = "IGN s4 y20->40", preset = "old_empire", seed = 1, settlement = 4, years = 40, ignite_year = 20, intensity = 200, delay_h = 6},
		{label = "IGN s4 y38->40", preset = "old_empire", seed = 1, settlement = 4, years = 40, ignite_year = 38, intensity = 220, delay_h = 6},
		{label = "IGN s4 y39->40", preset = "old_empire", seed = 1, settlement = 4, years = 40, ignite_year = 39, intensity = 220, delay_h = 6},
	]:
		var d := SiteSource.from_chronicle(cfg)
		var fp: Array = d.footprint
		print("=== %s: name=%s kind=%s biome=%s(%s) culture=%s wealth=%d pop=%d hh=%d centre=%s fp=%s (%dx%d) roads=%d bldgs=%d ===" % [
			cfg.label, d.name, d.settlement_kind, d.biome, d.biome_class, str(d.culture), d.wealth_tier,
			d.population, d.households, str(d.centre), str(fp), fp[2] - fp[0], fp[3] - fp[1],
			d.roads.size(), d.buildings.size()
		])
		for r: Dictionary in d.roads:
			print("  road from=%s end=%s" % [str(r.from), str(r.end)])
		var counts := {}
		for b: Dictionary in d.buildings:
			var st := BuildingState.of(b, d.tick)
			var k := "%s/%s%s%s" % [b.type, st.kind, "+exp" if st.expanded else "", "+abn" if st.abandoned else ""]
			counts[k] = counts.get(k, 0) + 1
			var changes := []
			for h: Dictionary in b.history:
				changes.append(h.change)
			var l: Array = b.lot
			print("  slot=%2d type=%-14s st=%d cond=%3d burn=%d lot=[%d,%d..%d,%d](%dx%d) flags=%s state=%s hist=%s" % [
				b.slot, b.type, b.storeys, b.condition, b.burn,
				l[0] - d.centre[0], l[1] - d.centre[1], l[2] - d.centre[0], l[3] - d.centre[1],
				l[2] - l[0], l[3] - l[1], str(b.flags), str(st.to_dict()), ",".join(changes)
			])
		print("  summary: ", counts)
	quit()

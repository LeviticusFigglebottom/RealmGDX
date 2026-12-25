extends SceneTree
## Probe (not a test): the places of the near country, planned without building the valley. For each: size, tier, land, trade; every
## business with its keeper, hours and house; every workplace nobody keeps; each good's price at its stalls; and what a load carried
## from one place to another leaves, unit by unit as the stalls count it (without the glut a sale leaves).
## Begun at the world's first town, not at the home New Journey picks: its places are not those test_town_near_places walks for a seed.
##   godot --headless --path game --script res://tests/townlife/probe_near_places.gd -- seeds=1,2,3 [preset=old_empire] [short=1]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds: PackedStringArray = ["1"]
	var short := false
	var preset := "old_empire"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = a.get_slice("=", 1).split(",")
		short = short or a == "short=1"
		if a.begins_with("preset="):
			preset = a.get_slice("=", 1)
	for sd: String in seeds:
		_seed(int(sd), short, preset)
	quit(0)


func _seed(wseed: int, short: bool, preset: String) -> void:
	var s := ValleySession.new()
	var boot := s.boot({"seed": wseed, "player_slots": [0], "preset": preset, "config_overrides": {}})
	if not bool(boot.get("ok", false)):
		print("SEED %d boot failed %s" % [wseed, String(boot.get("error", ""))])
		return
	var h: Dictionary = s.valley_map.hamlets[0]
	var land := ValleyLandscapeBuilder.new()
	land.prepare(int(s.world_seed), StringName(String(h["biome"])), false)
	var plan := RegionDesign.plan_for(s, int(h["settlement_id"]), int(s.world_seed), {})
	var settle := SettlementPlanner.journey_inputs(s, plan)
	var d := RegionDesign.new()
	d.settlement_facts = settle.get("facts", {})
	d.settlement_knobs = settle.get("knobs", {})
	d.setup(land, int(s.world_seed), plan, true)
	var mids := {}
	for r: Dictionary in d.settlement_recs:
		var row: Dictionary = (d.settlement_facts as Dictionary).get(int(r.get("settlement_id", 0)), {})
		var t := TownSizes.from_record(r, row)
		var cast := SettlementPeople.cast(r, d.seed_val)
		t["own_people"] = true
		t["people"] = TownSizes.people_of(cast)
		var bizs := TownModel.plan_town(wseed, t)
		var used := {}
		var by_type := {}
		for b: Dictionary in (t["buildings"] as Array):
			by_type[String(b["type"])] = int(by_type.get(String(b["type"]), 0)) + 1
		print("PLACE " + preset + " seed %d %s (%s, sid %s) %s, %s, %s, trades %s, wealth %d, %d buildings, %d people, crises %s" % [wseed, r["name"], r["id"], r.get("settlement_id", 0), r.get("tier", ""), r["culture"],
			r.get("biome", ""), t["trades"], int(t["wealth"]), (r["buildings"] as Array).size(), (cast["residents"] as Array).size(), str(TownSizes.live_crises(s.chronicle, int(r.get("settlement_id", 0))))])
		print("  goods %s  services %s  stalls %d" % [r.get("goods", []), str((cast.get("services", []) as Array).map(func(x: Dictionary) -> String: return String(x.get("kind", "")))), (cast["stalls"] as Array).size()])
		if not short:
			print("  houses %s" % str(by_type))
		for b2: Dictionary in bizs:
			used[String(b2["building_id"])] = true
			var hr := TownModel.hours_of(b2)
			print("  KIND %s | %s | %s | %s-%s" % [b2["kind"], b2["name"], b2["keeper"], hr["open"], hr["close"]])
		var dark: Array = []
		for b3: Dictionary in (t["buildings"] as Array):
			if String(b3["role"]) in (TownCatalog.top()["work_roles"] as Array) and not used.has(String(b3["id"])):
				dark.append(String(b3["type"]))
		print("  UNKEPT %s" % str(dark))
		var have := bizs.map(func(x: Dictionary) -> String: return String(x["kind"]))
		var lacks: Array = []
		for k: String in TownCatalog.kind_ids():
			if not (k in have):
				lacks.append("%s:%s" % [k, TownSizes.why_not(wseed, t, k)])
		print("  LACKS %s" % ", ".join(PackedStringArray(lacks)))
		mids[String(r["name"])] = SettlementServices.open_market(s.surfaces, r, s.chronicle, s)
	_prices(wseed, s, mids, short)
	s.release()


func _prices(wseed: int, s: ValleySession, mids: Dictionary, short: bool) -> void:
	mids["(home)"] = &""
	print("PRICES seed %d: %s" % [wseed, str(mids.keys())])
	for g: StringName in ValleySurfaces.BASE_PRICES:
		var row: Array = []
		for n: String in mids:
			row.append("%d/%d" % [s.surfaces.buy_price(g, mids[n]), s.surfaces.sell_price(g, mids[n])])
		if not short:
			print("  %-14s %s" % [g, "  ".join(PackedStringArray(row))])
	for a: String in mids:
		for b: String in mids:
			if a == b:
				continue
			var best: Array = []
			for g2: StringName in ValleySurfaces.BASE_PRICES:
				var gain := 0
				var n2 := 0
				var paid := 0
				while n2 < 12:
					var buy := s.surfaces.buy_price_for(0, g2, mids[a], n2)
					var sell := s.surfaces.sell_price_for(0, g2, mids[b], n2)
					if sell <= buy:
						break
					gain += sell - buy
					paid += buy
					n2 += 1
				if n2 > 0:
					best.append([gain, "%s x%d +%d on %d" % [g2, n2, gain, paid]])
			best.sort_custom(func(x: Array, y: Array) -> bool: return int(x[0]) > int(y[0]))
			print("  LOAD %s -> %s: %s" % [a, b, ", ".join(PackedStringArray(best.slice(0, 4).map(func(x: Array) -> String: return String(x[1]))))])

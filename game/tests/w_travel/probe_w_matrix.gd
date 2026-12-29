extends "res://tests/w_travel/test_w_trading_days_live.gd"
## Not a test (cloud W): what each good costs, fetches and how many lie at the stalls, in every place of the near country and at home.
func _run() -> void:
	D = TD.new(self, "w_matrix_%d" % seed_v)
	await D.boot("", seed_v)
	v = D.v
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	sf = v.session.surfaces
	await _frames(30)
	for i in v.session.valley_map.hamlets.size():
		var h: Dictionary = v.session.valley_map.hamlets[i]
		var sid := int(h["settlement_id"])
		var shelf: Dictionary = {} if i == 0 else SettlementServices.shelves_of(v, sid, v.session.chronicle, v.session).get("goods", {})
		var rec: Dictionary = v.session.place_lands.get(sid, {})
		var row := PackedStringArray()
		for g: StringName in ValleySurfaces.BASE_PRICES:
			var p := TownBoard.prices(tl, v, _sid_of(i), g)
			row.append("%s%s %d/%d x%d (%.2f)" % ["*" if i == 0 or shelf.has(String(g)) else "", g, p[0], p[1], p[2], LandWorth.of_land(rec, g) if not rec.is_empty() else 0.0])
		print("M %d %s [%s, %s, %s] %s" % [seed_v, h["name"], rec.get("tier", ""), rec.get("biome", ""), ", ".join(PackedStringArray(rec.get("goods", []))), "; ".join(row)])
	quit(0)

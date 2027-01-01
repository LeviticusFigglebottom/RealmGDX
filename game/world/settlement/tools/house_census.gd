extends SceneTree
## Cloud CT: which houses of the peoples' own forms stand in the country he meets who begins a journey in the menu, what each is used as, and
## where to find it (the lead, 31 December: "name one seed, preset and house for each form, so that nobody needs to swap houses"). Laid as the
## journey lays it (journey_country.gd): the menu, the Chronicle's facts, the journey's rules. A country laid by RegionDesign.make_plan(seed)
## alone has other peoples in other places and says nothing about what a player meets.
##   godot --headless --path game --script res://world/settlement/tools/house_census.gd -- [presets=old_empire] [seeds=1,2] [near=1: one of each form and use]
##   [place=Name: every kind of house of that place, once, with the business in it and all that stands in its rooms: INSIDE {...}]
## CENSUS {preset, seed, country, place, people, tier, form, use, id, x, z, home_m, wealth}

const Journey := preload("res://world/settlement/tools/journey_country.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var opt := {"presets": "old_empire", "seeds": "1", "near": "1", "place": ""}
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	for pr: String in String(opt["presets"]).split(","):
		for sd: String in String(opt["seeds"]).split(","):
			var d := Journey.lay(int(sd), pr)
			var parts := {}
			for st: Dictionary in d.sites:
				for p: Dictionary in st.get("parts", []):
					parts[String(p["id"])] = p
			for r0: Dictionary in d.settlement_recs:
				print("PLACE %s %s %s, %s of the %s, %d houses" % [pr, sd, r0["name"], r0["tier"], r0["culture"], (r0["buildings"] as Array).size()])
				if String(r0["name"]) == String(opt["place"]):
					_insides(int(sd), r0, parts)
			if String(opt["place"]) != "":
				continue
			var rows: Array = []
			for rec: Dictionary in d.settlement_recs:
				for b: Dictionary in rec["buildings"]:
					var p2: Dictionary = parts.get(String(b["id"]), {})
					if p2.is_empty() or not HouseFill.takes(String(p2["type"])):
						continue
					var at: Vector2 = p2["pos"]
					rows.append({"preset": pr, "seed": int(sd), "country": d.country_rev, "place": rec["name"], "people": rec["culture"], "tier": rec["tier"], "form": p2["type"],
						"use": p2.get("use", "home"), "id": b["id"], "x": snappedf(at.x, 0.1), "z": snappedf(at.y, 0.1), "home_m": int(at.length()), "wealth": int((p2.get("style", {}) as Dictionary).get("wealth", 1))})
			rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["home_m"]) < int(y["home_m"]) or (int(x["home_m"]) == int(y["home_m"]) and String(x["id"]) < String(y["id"])))
			var seen := {}
			for row: Dictionary in rows:
				var k := "%s|%s" % [row["form"], row["use"]]
				if String(opt["near"]) == "1" and seen.has(k):
					continue
				seen[k] = true
				print("CENSUS ", JSON.stringify(row))
			print("LAID %s %s: %d of %d houses are peoples' forms" % [pr, sd, rows.size(), parts.size()])
			await process_frame
	quit(0)


## One of each: the business there (as the first day plans it), the house, and the kinds of piece in it, storey by storey.
func _insides(sd: int, rec: Dictionary, parts: Dictionary) -> void:
	var keeps := {}
	var cast := SettlementPeople.cast(rec, sd)
	if CityDay.has_day(rec) or VillageDay.has_day(rec):
		CityDay.appoint(rec, cast, sd)                # as SettlementCrowd does
	for z: Dictionary in TownModel.plan_town(sd, TownSizes.as_met(rec, cast)):
		keeps[String(z["building_id"])] = "%s, %s" % [z["kind"], z["keeper"]]
	var craft: RefCounted = (load("res://world/grammar/voxel_craft.gd") as GDScript).new()
	var seen := {}
	for b: Dictionary in rec["buildings"]:
		var p: Dictionary = parts.get(String(b["id"]), {})
		var k := "%s|%s|%s" % [b["type"], p.get("type", ""), keeps.get(String(b["id"]), "")]
		if p.is_empty() or seen.has(k) or String(b["role"]) == "ruin":
			continue
		seen[k] = true
		var led := RoomPieces.new()
		var g: Dictionary = craft.call("grow_structure", String(p["type"]), int(p["seed"]), (p.get("style", {}) as Dictionary).merged({"rooms": int(p.get("rooms", 0)), "use": p.get("use", "home"), "pieces": led}))
		var n := {}
		for one: Dictionary in led.list:
			if int(one["n"]) > 0:
				n[one["kind"]] = int(n.get(one["kind"], 0)) + 1
		print("INSIDE ", JSON.stringify({"id": b["id"], "civic": b["type"], "role": b["role"], "form": p["type"], "use": p.get("use", ""), "business": keeps.get(String(b["id"]), ""), "pieces": n,
			"rooms": (g.get("meta", {}) as Dictionary).get("filled", []).map(func(a: Array) -> String: return "%s: %s" % [a[4], a[0]])}))

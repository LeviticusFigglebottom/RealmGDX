extends SceneTree
## Cloud CT (docs/cloud/ct/RECIPE.md): what a home has of its people (HouseRecipe, HomeSpots; towns/house_recipe.json), in countries of number 5.
##   HR1  the table: every trade one of the country's, every model there, three means, a deed, an odd thing of its own or anybody's
##   HR2  each model stands on the floor its slot has (HomeSpots.SLOTS), no higher than a man can look over from the door
##   HR3  every home has an odd thing, and no two neighbours the same; planted: the same for everybody
##   HR4  most homes have a trade the table knows (printed: every trade by how often it is met, "-" for one it does not know)
##   HR5  twice the same; a country of number 3 has none of it
##   HR6  who is out at his trade is out by day and home by night; who works at home is at home
##   HR7  a business that took a home took one of its own trade, where there is one
##   HR8  the grown houses have room for it: the work place in eight of ten, the odd thing in nine; and nothing got worse for whoever walks
##        planted: a thing set in the doorway
##   godot --headless --path game --script res://world/settlement/tests/test_house_recipe.gd -- [only=old_empire:1] [grow=0|1] [part=0 of=1] [every=1: every prefab, not one a kind]

const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const Spots := preload("res://world/grammar/home_spots.gd")
const Fill := preload("res://world/settlement/tests/test_house_fill.gd")
const FULL: Array[String] = ["naust"]      # homes with no floor to give: a boat lies in it (RECIPE.md 3)
const TALL := 60                    # voxels of 1/32 m

var fails := 0


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])
	fails += 0 if good else 1


func _initialize() -> void:
	_run.call_deferred()


static func homes(rec: Dictionary) -> Array:
	return (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return b.has(HouseTrades.KEY))


static func same_next_door(rec: Dictionary) -> int:
	var hs := homes(rec)
	var n := 0
	for i in hs.size():
		for k in i:
			n += int(hs[i].get(HouseRecipe.ODD, "") == hs[k].get(HouseRecipe.ODD, "") and (hs[i]["pos"] as Vector2).distance_to(hs[k]["pos"]) < HouseRecipe.NEAR_M)
	return n


func _table() -> void:
	var t := HouseRecipe.table()
	var bad: Array = []
	var known: Dictionary = HouseTrades.table()["trades"]
	for id: String in t["crafts"]:
		var c: Dictionary = t["crafts"][id]
		if not known.has(id) or (c["look"] as Array).size() != 3 or String((c["act"] as Dictionary).get("again", "")) == "" or int((c["act"] as Dictionary)["minutes"]) <= 0:
			bad.append(id)
	for m in 3:
		for id2: String in known:
			if HouseRecipe.odds_for(id2, m).size() < 6:
				bad.append("odd %s %d" % [id2, m])
	for o: Dictionary in (t["odd"] as Dictionary).values():
		bad.append_array((o.get("trades", []) as Array).filter(func(x: String) -> bool: return not known.has(x)))
	for k: String in ["children", "old", "many", "pair", "alone"]:
		if not (t["kin"] as Dictionary).has(k):
			bad.append(k)
	for kind: String in t["kinds"]:
		if TownCatalog.kind(kind).is_empty() or HouseRecipe.craft_of(String(t["kinds"][kind])).is_empty():
			bad.append("kind " + kind)
	var big: Array = []
	for g: Array in [["crafts", "work"], ["odd", "odd"], ["kin", "kin"]]:
		for row: Dictionary in (t[g[0]] as Dictionary).values():
			var m2 := AiVoxelModels.model(String(row["model"]))
			if m2.is_empty():
				bad.append(row["model"])
				continue
			var sz: Array = m2["size"]
			var per := roundi(AiVoxelModels.S / AiVoxelModels.voxel_m(m2))
			var room: Vector2i = Spots.SLOTS[g[1]] * per
			if int(sz[0]) > room.x or int(sz[2]) > room.y or int(sz[1]) > TALL:
				big.append("%s %s" % [row["model"], sz])
	_ok("HR1", bad.is_empty() and (t["crafts"] as Dictionary).size() >= 20, "%d trades, %d odd things" % [(t["crafts"] as Dictionary).size(), (t["odd"] as Dictionary).size()], str(bad))
	_ok("HR2", big.is_empty(), "each stands on the floor it was given", str(big))


func _country(j: String) -> RegionDesign:
	var d: RegionDesign = JourneyCountry.lay(int(j.get_slice(":", 1)), j.get_slice(":", 0), RegionSwitch.TOWNED)
	var all := 0
	var none: Array = []
	var near := 0
	var with_craft := 0
	var count := {}
	var day: Array = []
	var out_n := 0
	var misplaced: Array = []
	var took := 0
	var took_own := 0
	var big: Dictionary = {}
	for rec: Dictionary in d.settlement_recs:
		var cast := SettlementPeople.cast(rec, d.seed_val)
		near += same_next_door(rec)
		if big.is_empty() or homes(rec).size() > homes(big).size():
			big = rec
		for b: Dictionary in homes(rec):
			all += 1
			var id := String(b[HouseTrades.KEY])
			count[id] = int(count.get(id, 0)) + 1
			with_craft += int(not HouseRecipe.craft_of(id).is_empty())
			if not (HouseRecipe.table()["odd"] as Dictionary).has(String(b.get(HouseRecipe.ODD, ""))):
				none.append(b["id"])
		for r: Dictionary in cast["residents"]:
			if not r.has("trade") or String(r["work"]) != "" or String(r["age_band"]) != "adult":
				continue
			var h := HouseRecipe.away(String(r["trade"]))
			if h.size() == 2:
				var mid := SettlementDoors.place_at(r, int(h[0]) + 2)
				out_n += int(mid[0] != "home")
				if SettlementDoors.place_at(r, 2)[0] != "home":
					day.append("%s %s" % [r["id"], r["schedule"]])
		var town := TownSizes.from_record(rec)
		town["own_people"] = true
		for z: Dictionary in TownModel.plan_town(d.seed_val, town):
			var want := HouseRecipe.trade_of_kind(String(z["kind"]))
			for b2: Dictionary in homes(rec):
				if String(b2["id"]) == String(z["building_id"]) and want != "" and not String(b2["type"]) in (TownCatalog.kind(String(z["kind"]))["types"] as Array):      # (a house built for the kind is its own first)
					took += 1
					if String(b2[HouseTrades.KEY]) == want:
						took_own += 1
					elif homes(rec).any(func(o: Dictionary) -> bool: return String(o[HouseTrades.KEY]) == want and String(o["role"]) == "home" and not TownModel.plan_town(d.seed_val, town).any(func(y: Dictionary) -> bool: return String(y["building_id"]) == String(o["id"]))):
						misplaced.append("%s in %s" % [z["kind"], b2["id"]])
	_ok("HR3", none.is_empty() and near == 0 and all > 50, "%s: %d homes, each with its odd thing, %d beside its like" % [j, all, near], str(none.slice(0, 5)))
	var order := count.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return int(count[a]) > int(count[b]))
	print("     trades: %s" % [order.map(func(k: String) -> String: return "%s%s %d" % ["" if not HouseRecipe.craft_of(k).is_empty() else "-", k, count[k]])])
	_ok("HR4", with_craft * 10 >= all * 6, "%s: %d of %d homes have a trade of the table" % [j, with_craft, all])
	_ok("HR6", day.is_empty() and out_n > 0, "%s: %d are out at their trade by day, and all of them home at night" % [j, out_n], str(day.slice(0, 3)))
	var away_h: Array = []
	var by_plan := 0
	for rec2: Dictionary in d.settlement_recs:
		var cast2 := SettlementPeople.cast(rec2, d.seed_val)
		var ctx2 := CityDay.context(rec2, cast2, {}, d.seed_val)
		for ri in (cast2["residents"] as Array).size():
			var r2: Dictionary = cast2["residents"][ri]
			var c2 := HouseRecipe.craft_of(String(r2.get("trade", "")))
			if c2.is_empty() or c2.has("away"):
				continue
			var roam := 0
			for pl: String in ["", "roams"]:
				HouseRecipe.planted = pl
				var hrs := CityDay.hours_of_day(r2, ri, ctx2, {})
				HouseRecipe.planted = ""
				var out_h := [9, 10, 14, 15].filter(func(hh: int) -> bool: return String(hrs[hh][0]) != "home").size()
				if pl == "" and out_h > 0:
					away_h.append("%s %s %s" % [r2["id"], r2["trade"], hrs.slice(8, 17)])
				roam = out_h
			by_plan += roam
	_ok("HR6", away_h.is_empty(), "%s: by the town's own day too, who works at home is at home at ten and at three" % j, str(away_h.slice(0, 3)))
	_ok("HR6", by_plan > 0, "PLANTED: without the rule they are out %d hours of it" % by_plan)
	_ok("HR7", misplaced.is_empty() and took > 0, "%s: %d businesses in homes, %d in one of their own trade" % [j, took, took_own], str(misplaced.slice(0, 5)))
	var was := var_to_str(big["buildings"])
	var again: Dictionary = big.duplicate(true)
	for b3: Dictionary in again["buildings"]:
		b3.erase(HouseRecipe.ODD)
	HouseRecipe.settle(again, d.seed_val)
	_ok("HR5", var_to_str(again["buildings"]) == was, "%s: twice the same" % j)
	HouseRecipe.planted = "same"
	HouseRecipe.settle(again, d.seed_val)
	HouseRecipe.planted = ""
	_ok("HR3", same_next_door(again) > 0, "PLANTED: a street of milestones is seen")
	return d


## A box where each thing stands, as high as a table.
static func _stamp(vol: VoxelVolume, spots: Array) -> void:
	for s: Array in spots:
		var size: Vector2i = Spots.SLOTS[String(s[0])]
		var half := (size if int(s[5]) != 0 else Vector2i(size.y, size.x)) / 2
		vol.fill_box(Vector3i(int(s[1]) - half.x, int(s[2]), int(s[3]) - half.y), Vector3i(int(s[1]) + half.x - 1, int(s[2]) + 20, int(s[3]) + half.y - 1), 5)


static func _free_at(vol: VoxelVolume, s: Array) -> bool:
	var size: Vector2i = Spots.SLOTS[String(s[0])]
	var half := (size if int(s[5]) != 0 else Vector2i(size.y, size.x)) / 2
	for z in range(int(s[3]) - half.y, int(s[3]) + half.y):
		for x in range(int(s[1]) - half.x, int(s[1]) + half.x):
			for y in range(int(s[2]), int(s[2]) + 26, 2):
				if vol.get_voxel(x, y, z) != 0:
					return false
	return true


func _grow(d: RegionDesign, part: int, of: int, every: bool) -> void:
	var rows := {}
	for st: Dictionary in d.sites:
		for p: Dictionary in st["parts"]:
			var style: Dictionary = p.get("look", p.get("style", {})) if p.has("look") else p.get("style", {})
			if int(style.get("spots", 0)) > 0 and String(p["kind"]) == "structure":
				rows["%s|%s|%d%s" % [p["type"], style.get("culture", ""), int(style.get("wealth", 1)), "|%d" % int(p["seed"]) if every else ""]] = [p, style]
	var keys := rows.keys()
	keys.sort()
	var craft := Craft.new()
	var solid := Fill._solid()
	var n := 0
	var has := {"work": 0, "odd": 0, "kin": 0}
	var bare: Array = []
	var bad: Array = []
	var ms := 0
	var planted := false
	for i in keys.size():
		if i % of != part:
			continue
		var p2: Dictionary = rows[keys[i]][0]
		var ctx: Dictionary = (rows[keys[i]][1] as Dictionary).duplicate(true)
		if p2.has("rooms"):
			ctx["rooms"] = p2["rooms"]
		var plain := ctx.duplicate(true)
		plain.erase("spots")
		var t0 := Time.get_ticks_msec()
		var a := craft.grow_structure(String(p2["type"]), int(p2["seed"]), plain)
		var t1 := Time.get_ticks_msec()
		var g := craft.grow_structure(String(p2["type"]), int(p2["seed"]), ctx)
		ms += (Time.get_ticks_msec() - t1) - (t1 - t0)
		n += 1
		if String(p2["type"]) in FULL:
			n -= 1                                    # (its way in is measured all the same)
		for s0: Array in (g["meta"] as Dictionary).get("spots", []):      # what was set out afterwards keeps off it
			if not _free_at(g["vol"], s0):
				bad.append("%s: a piece stands where the %s goes" % [keys[i], s0[0]])
		var spots: Array = (g["meta"] as Dictionary).get("spots", [])
		for s: Array in spots if not String(p2["type"]) in FULL else []:
			has[String(s[0])] += 1
		if spots.size() < 2:
			bare.append("%s %s" % [keys[i], spots.map(func(s2: Array) -> String: return String(s2[0]))])
		var before := HouseRoom.measure(a["vol"], a["meta"], solid)
		_stamp(g["vol"], spots)
		var was := before.duplicate()
		if not before.is_empty() and not spots.is_empty():      # (a home with things of its own keeps two and a half metres, as the floors upstairs do)
			before["clear"] = mini(int(before["clear"]), Spots.TIGHT + Fill.HAIR)
		var w: Array = Fill.worse(before, HouseRoom.measure(g["vol"], g["meta"], solid))
		if not w.is_empty():
			bad.append("%s: %s" % [keys[i], w])
		if not planted and not was.is_empty() and int(was.get("clear", 0)) >= 48:
			planted = true
			var fd: Array = a["meta"]["front_door"] if (a["meta"] as Dictionary).has("front_door") else []
			if fd.size() > 2:
				_stamp(a["vol"], [["work", int(fd[0]), int(fd[1]), int(fd[2]) - 12, 0, 1]])
				_ok("HR8", not Fill.worse(was, HouseRoom.measure(a["vol"], a["meta"], solid)).is_empty(), "PLANTED: a bench in the doorway is seen")
	_ok("HR8", bad.is_empty() and n > 0, "%d kinds of home: nobody's way is worse for it" % n, str(bad))
	_ok("HR8", has["work"] * 10 >= n * 8 and has["odd"] * 10 >= n * 9, "room for the work place in %d, the odd thing in %d, the kin's in %d of %d; %d ms a house" % [has["work"], has["odd"], has["kin"], n, ms / maxi(n, 1)], str(bare))


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var arg := {"only": "old_empire:1", "grow": "1", "part": "0", "of": "1", "every": "0"}
	for a: String in OS.get_cmdline_user_args():
		arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_table()
	for j: String in String(arg["only"]).split(","):
		var d := _country(j)
		if arg["grow"] == "1":
			_grow(d, int(arg["part"]), int(arg["of"]), arg["every"] == "1")
	var old: RegionDesign = JourneyCountry.lay(1, "old_empire", RegionSwitch.GROUNDED)
	_ok("HR5", old.settlement_recs.all(func(r: Dictionary) -> bool: return (r["buildings"] as Array).all(func(b: Dictionary) -> bool: return not b.has(HouseRecipe.ODD)))
		and old.sites.all(func(s: Dictionary) -> bool: return (s["parts"] as Array).all(func(p: Dictionary) -> bool: return not (p.get("style", {}) as Dictionary).has("spots"))), "a country of number 3 has none of it")
	print("test_house_recipe: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(int(fails > 0))

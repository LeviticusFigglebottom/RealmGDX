extends SceneTree
## Grader B, 30 December: what stands in the country a new journey gets (country number RegionSwitch.NEW_JOURNEYS), counted over many journeys. No play.
## A Chronicle of the world's card two years on, the country planned and laid out by the game's own planners (wide_cost.gd lay()). For each place:
## tier, people, houses, kinds, walls and gates, castle, quarters, marks of its past. For each dungeon mouth: kind, size, tier, made by hand or not, lord.
## Control: plant=1 counts as walled only a place with a wall of 999 pieces: the walled count must fall to 0.
##   -- from=1 to=6 presets=old_empire,free_cities [plant=1]
const Cost := preload("res://world/region/tools/wide_cost.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var plant := a.has("plant")
	var presets := String(a.get("presets", "old_empire,free_cities,frontier_colonies,dark_age")).split(",")
	var T := {countries = 0, places = 0, tiers = {}, cultures = {}, biomes = {}, types = {}, walled = [], two_gates = 0, castles = [], capitals = [], big = [], burnt = [], rebuilt = [], old_core = [],
		districts = {}, layouts = {}, patterns = {}, centres = {}, trades = {}, same_trade = 0, wharf = 0, compounds = {}, kinds = {}, sizes = {}, hand = {}, lords = {}, dtiers = {}, mouths = [], longest_m = 0.0, longest = "", eras = {}}
	var shown := false
	for pi in presets.size():
		var preset := presets[pi]
		for sd in range(int(a.get("from", "1")), int(a.get("to", "5")) + 1):
			var got := Cost.lay(preset, sd, RegionSwitch.NEW_JOURNEYS)
			var d: RegionDesign = got["design"]
			T.countries += 1
			var tr := {}
			for rec: Dictionary in d.settlement_recs:
				var id := "%s %d %s" % [preset, sd, rec["name"]]
				if not shown and not (rec["buildings"] as Array).is_empty():
					shown = true
					print("KEYS rec %s\nKEYS plan %s\nKEYS b %s" % [str(rec.keys()), str(rec.get("plan", {})).left(1500), str((rec["buildings"] as Array)[0]).left(900)])
				var pl: Dictionary = rec.get("plan", {})
				var tier := String(pl.get("tier_name", rec.get("tier", "")))
				if tier == "":
					tier = "?" + str(rec.get("tier", ""))
				var bs: Array = rec["buildings"]
				var types := {}
				var marks := {}
				for b: Dictionary in bs:
					types[String(b["type"])] = true
					T.types[String(b["type"])] = int(T.types.get(String(b["type"]), 0)) + 1
					if b.has("quarter"):
						marks[String(b["quarter"])] = int(marks.get(String(b["quarter"]), 0)) + 1
					if String(b.get("state", "")) != "":
						marks["state:" + String(b["state"])] = int(marks.get("state:" + String(b["state"]), 0)) + 1
					var hl: Vector2 = b.get("half_l", Vector2.ZERO)
					var m := maxf(hl.x, hl.y) * 2.0
					if m > float(T.longest_m):
						T.longest_m = m
						T.longest = "%s in %s" % [b["type"], id]
				var walls: Array = rec.get("walls", []) if rec.get("walls", []) is Array else []
				var gates := walls.filter(func(w: Dictionary) -> bool: return bool(w.get("gate", false))).size()
				var ds := {}
				for dw: Variant in rec.get("districts", []):
					ds[String((dw as Dictionary).get("id", dw)) if dw is Dictionary else String(dw)] = true
				var cps: Array = []
				for cp: Variant in rec.get("compounds", []):
					cps.append(String((cp as Dictionary).get("id", (cp as Dictionary).get("kind", "?"))) if cp is Dictionary else str(cp))
				print("PLACE %s | tier %s kind %s | %s, %s | %d houses, %d kinds | walls %d gates %d plan %s | castle %s compounds %s | quarters %s plan %s | marks %s | layout %s pattern %s centre %s trade %s" % [id, tier, pl.get("kind_id", ""), rec["culture"], rec["biome"],
					bs.size(), types.size(), walls.size(), gates, str(pl.get("walls", {})).left(120), str(pl.get("castle", false)), str(cps), str(ds.keys()), str(pl.get("quarters", [])).left(200), str(marks), rec.get("layout", ""), rec["pattern"], rec["centre"], rec["trade"]])
				T.places += 1
				_n(T.tiers, tier); _n(T.cultures, String(rec["culture"])); _n(T.biomes, String(rec["biome"])); _n(T.layouts, String(rec.get("layout", ""))); _n(T.patterns, String(rec["pattern"])); _n(T.centres, String(rec["centre"])); _n(T.trades, String(rec["trade"]))
				T.same_trade += int(tr.has(rec["trade"]))
				tr[rec["trade"]] = true
				for q: String in ds:
					_n(T.districts, q)
				for q: String in cps:
					_n(T.compounds, q)
				if walls.size() > (998 if plant else 0):
					T.walled.append("%s (%d, %d gates)" % [id, walls.size(), gates])
				if bool(pl.get("castle", false)) or types.has("castle") or types.has("keep") or cps.any(func(x: String) -> bool: return x.contains("castle")):
					T.castles.append(id)
				if tier in ["capital", "metropolis"] or String(pl.get("kind_id", "")).contains("capital"):
					T.capitals.append(id)
				if bs.size() >= 100:
					T.big.append("%s %d" % [id, bs.size()])
				if marks.has("state:burnt"):
					T.burnt.append(id)
				if marks.has("burned_district"):
					T.rebuilt.append(id)
				if marks.has("old_core"):
					T.old_core.append(id)
				T.wharf += int(types.has("wharf") or types.has("harbour") or types.has("harbor"))
			var ro := SiteDungeonRoster.from_region_plan(d.plan, DungeonRoster.resolve_knobs({}), {}, {})
			var slots: Array = []
			for sid: Variant in (ro.slots_by_site_id as Dictionary).keys():
				var p: Dictionary = (ro.plans_by_site_id as Dictionary).get(sid, {})
				if p.is_empty():
					continue
				var lord := String(DbBossBook.pick(p).get("id", "(none)"))
				var hand := String(p.get("preset", ""))
				slots.append("%d:%s/%s/t%d%s/%s" % [int(ro.slots_by_site_id[sid]), p.kind, SiteSize.band(p), int(p.get("tier", 0)), ("/HAND " + hand) if hand != "" else "", lord])
				_n(T.kinds, String(p.kind)); _n(T.sizes, SiteSize.band(p)); _n(T.lords, lord); _n(T.dtiers, str(p.get("tier", 0)))
				_n(T.eras, str((p.get("eras", []) as Array).size()) if p.get("eras") is Array else "none")
				if hand != "":
					_n(T.hand, hand)
			T.mouths.append(slots.size())
			print("MOUTHS %s %d: %s" % [preset, sd, " ; ".join(PackedStringArray(slots))])
	for k: String in T:
		print("TOTAL %s: %s" % [k, str(T[k])])
	print("TOTAL kinds of building: %d; walled %d; castles %d; old core %d; burnt quarter %d" % [(T.types as Dictionary).size(), (T.walled as Array).size(), (T.castles as Array).size(), (T.old_core as Array).size(), (T.rebuilt as Array).size()])
	quit(0)


static func _n(d: Dictionary, k: String) -> void:
	d[k] = int(d.get(k, 0)) + 1

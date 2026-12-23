extends SceneTree
## Row 4 of the slice as numbers: every people's settlements from hamlet to capital, laid as in the game (real Chronicle plans,
## site_plans.json, on a region's hamlets), and what each of them holds: walls, gates, districts, grounds of their own, water
## front, and for each kind of business the building it stands in. Headless, quick, no pictures:
##
##   godot --headless --path game --script res://world/settlement/tools/peoples_table.gd -- [seeds=1,7] [sizes=town/fortress_town] [grow=1] [out=/abs/file.json]
##
## Lines begin with "P ". grow=1 also grows each different building once and measures its inside (HouseRoom): the largest open
## floor reached from the front door. tools/worldgen/peoples_table.py makes the table (there / half / missing) of out=.

const D := preload("res://world/region/region_design.gd")
const Lab := preload("res://world/settlement/tools/town_lab.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const SIZES := ["hamlet/hamlet", "village/village", "village/port", "town/market_town", "town/port", "town/fortress_town", "city/city", "city/port", "capital/capital"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	if args.has("bodies"):                      # measure the buildings of an earlier table again, without laying any place
		var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(args["bodies"])))
		_measure(old["bodies"])
		var g := FileAccess.open(String(args["out"]), FileAccess.WRITE)
		g.store_string(JSON.stringify(old, " "))
		g.close()
		quit(0)
		return
	var peoples: Array = SettlementPlanner.cultures().map(func(c: Dictionary) -> String: return String(c["id"]))
	var seeds := Array(String(args.get("seeds", "1,7")).split(",", false)).map(func(x: String) -> int: return x.to_int())
	var places: Array = []
	var bodies := {}
	for sd: int in seeds:
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(sd)
		var asked: Array = []
		for p: String in peoples:
			for z: String in (SIZES if not args.has("sizes") else Array(String(args["sizes"]).split(",", false))):
				asked.append("%s:%s" % [z, p])
		var at := 0
		while at < asked.size():
			var n := 0
			var facts := asked.slice(at, at + 12).map(func(x: String) -> Dictionary: return Lab.facts_of(x))
			SettlementPlanner.tool_facts = facts
			var d := RegionDesign.new()
			d.settlement_knobs = {}
			d.setup(bel, sd, D.make_plan(sd, [], 0, {}), true)
			n = mini(d.hamlets.size(), facts.size())
			if n == 0:
				print("P no hamlets on seed %d" % sd)
				break
			for rec: Dictionary in d.settlement_recs:
				var i := -1
				for k in d.hamlets.size():
					if String((d.hamlets[k] as Dictionary).get("id", "")) == String(rec["hamlet_id"]):
						i = k
				if i < 0 or i >= n:
					continue
				places.append(_place(sd, asked[at + i], rec, bodies))
			at += n
	SettlementPlanner.tool_facts = []
	print("P %d places, %d peoples, %d different buildings" % [places.size(), peoples.size(), bodies.size()])
	if String(args.get("grow", "0")) == "1":
		_measure(bodies)
	if args.has("out"):
		var f := FileAccess.open(String(args["out"]), FileAccess.WRITE)
		f.store_string(JSON.stringify({"places": places, "bodies": bodies}, " "))
		f.close()
	print("P done")
	quit(0)


func _place(sd: int, asked: String, rec: Dictionary, bodies: Dictionary) -> Dictionary:
	var people := String(rec["culture"])
	var types := {}
	for b: Dictionary in rec["buildings"]:
		var body := String(b.get("model", b["type"]))
		var key := "%s>%s" % [b["type"], body]
		types[key] = int(types.get(key, 0)) + 1
		if String(b["role"]) != "home" or not bodies.has(people + "|" + body):
			bodies.get_or_add(people + "|" + body, {"people": people, "body": body, "seed": int(b.get("seed", 1)),
				"style": {"culture": people, "biome": String(rec.get("biome", "")), "wealth": int(b.get("wealth", rec.get("wealth", 1))), "look": b.get("look", {})}})
	var walls := {}
	for w: Dictionary in rec.get("walls", []):
		var wt := String(w.get("type", w.get("model", "?")))
		walls[wt] = int(walls.get(wt, 0)) + 1
	var water := {}
	for s: Dictionary in rec.get("pieces", []):
		water[String(s.get("type", "?"))] = true
	var out := {"seed": sd, "asked": asked, "people": people, "tier": String(rec.get("tier", "")), "layout": String(rec.get("layout", "")), "buildings": (rec["buildings"] as Array).size(), "types": types,
		"walls": walls, "districts": (rec.get("districts", []) as Array).map(func(x: Variant) -> String: return String((x as Dictionary).get("id", "?")) if x is Dictionary else str(x)),
		"compounds": (rec.get("compounds", []) as Array).map(func(x: Dictionary) -> String: return String(x["id"])), "pieces": water.keys(), "misses": str(rec.get("misses", ""))}
	print("P %s" % JSON.stringify(out))
	return out


## Each people's every building once, grown: the open floor inside, the door, both in metres.
func _measure(bodies: Dictionary) -> void:
	var craft := Craft.new()
	var solid := PackedByteArray()
	solid.resize(256)
	solid.fill(1)
	solid[0] = 0
	for key: String in bodies:
		var b: Dictionary = bodies[key]
		var st: Dictionary = b["style"]
		var t0 := Time.get_ticks_msec()
		var gr: Dictionary = craft.grow_structure(b["body"], int(b["seed"]), st.duplicate(true))
		if gr.is_empty() or not gr.has("vol"):
			b["inside"] = {}
			print("P inside %s: not grown" % key)
			continue
		var m := HouseRoom.measure(gr["vol"] as VoxelVolume, gr["meta"], solid)
		b["inside"] = {} if m.is_empty() else {"clear_m": float(m["clear"]) / 16.0, "door_m": float(m["door"]) / 16.0, "step_m": float(m["step"]) / 16.0, "court_m": float(m["court"]) / 16.0, "room_m2": float(m["room"]) / 256.0}
		print("P inside %s: %s, %d ms" % [key, JSON.stringify(b["inside"]), Time.get_ticks_msec() - t0])

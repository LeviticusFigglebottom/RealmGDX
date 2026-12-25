extends SceneTree
## Cloud Y (the lead, 25 December: an ice cave stood in plain grey stone with every test green): a material a recipe names and no palette
## has is a failure, for every place. Headless, no world.
##   MA1  every land with every people has a material for every role (PoiStyle)
##   MA2  the bodies of all kinds: lived in, ruined, and with all done there that can be done, their moving parts too
##   MA3  the land's set pieces, every layout, lived in and ruined
##   MA4  the scenic places' forms, both kits
##   MA5  planted: a role nobody knows and a shade nobody mixed are told
## Run: godot --headless --path game --script res://tests/wild/test_place_materials.gd

const LANDS := [["temperate_meadow", "hearthfolk"], ["glacier", "fjordfolk"], ["desert_dunes", "wellfolk"]]

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	PoiBody.warm()
	ScenicStand.Forms.warm()
	var n := 0
	var bad := {}
	for bf: String in DirAccess.get_files_at(DataRoot.path("biomes")):
		if bf.begins_with("_") or not bf.ends_with(".json"):
			continue
		for cf: String in DirAccess.get_files_at(DataRoot.path("cultures")):
			if cf.begins_with("_") or not cf.ends_with(".json"):
				continue
			n += 1
			bad.merge(PoiStyle.make(cf.get_basename(), bf.get_basename())["lost"])
	_gate("MA1", n > 300 and bad.is_empty(), "every role has its material in every land, for every people", "%d styles, %s" % [n, bad])

	bad = {}
	n = 0
	for kind: String in PoiBody.rows():
		var acts := {}
		for i in LANDS.size():
			for st: String in ["occupied", "ruined"]:
				var spec := PoiBody.spec_of(kind, 11 + i * 101, LANDS[i][0], LANDS[i][1], {"state": st})
				if i > 0:                                        # all that can be done there, done
					(spec["marks"] as Dictionary).merge({"did": acts, "tended": i == 1, "laid": i == 1, "looted": i == 2}, true)
				var made := PoiBody.make(spec, false)
				n += 1
				for role: Variant in made["lost"]:
					bad["%s: %s" % [kind, role]] = made["lost"][role]
				if i == 0:
					for h: Dictionary in made["hooks"]:
						if String(h["kind"]).begins_with("act:"):
							acts[String(h["kind"]).get_slice(":", 1)] = 0
	_gate("MA2", n > 400 and bad.is_empty(), "no body asks for a material that is not there", "%d built, %s" % [n, bad])

	bad = {}
	n = 0
	for row: Variant in PoiSetpieceGrammar.index():
		var kind2 := String(row["id"]) if row is Dictionary else String(row)
		for lay: Variant in PoiSetpieceGrammar.layout_ids(kind2):
			for i in LANDS.size():
				for st2: String in ["occupied", "ruined"]:
					var out := PoiSetpieceGrammar.grow({"kind": kind2, "layout": String(lay), "state": st2, "seed": 21 + i, "biome": LANDS[i][0], "culture": LANDS[i][1]})
					n += 1
					for role2: Variant in out["lost"]:
						bad["%s %s: %s" % [kind2, lay, role2]] = out["lost"][role2]
	_gate("MA3", n > 100 and bad.is_empty(), "no set piece of the land does", "%d grown, %s" % [n, bad])

	bad = {}
	n = 0
	for id: String in ScenicStand.Forms.forms():
		for key: int in [5, 77]:
			var f: Dictionary = ScenicStand.Forms.make_form(id, key)
			n += 1
			for role3: Variant in f.get("lost", {"(it does not say)": true}):
				bad["%s: %s" % [id, role3]] = true
	_gate("MA4", n > 100 and bad.is_empty(), "no scenic form does", "%d made, %s" % [n, bad.keys()])

	var c := PoiCanvas.new(PoiStyle.make("hearthfolk", "glacier"), Vector2(3, 3), 3.0, 1.0, 5, "intact", "low")
	c.fill("stone", 8, 9, 8, 9, 9, 9)
	var before := c.lost.size()
	c.fill("blue_ice", 8, 9, 8, 9, 9, 9)
	c.roles["moonstone"] = &"moonstone"
	c.fill("moonstone", 8, 9, 8, 9, 9, 9)
	var fm: RefCounted = (load("res://world/nature/nature_pieces.gd") as GDScript).new()
	fm.call(&"set_groups", {"bark": ["#443322"]})
	fm.call(&"col", "bark", 0.5)
	var clean: bool = (fm.get(&"lost") as Dictionary).is_empty()
	fm.call(&"col", "blue_ice", 0.5)
	_gate("MA5", before == 0 and c.lost.size() == 2 and clean and (fm.get(&"lost") as Dictionary).size() == 1, "planted: an unknown role and an unmixed shade are told", str(c.lost))
	print("test_place_materials: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)

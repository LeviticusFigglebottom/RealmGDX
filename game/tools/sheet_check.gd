extends SceneTree
## Headless check of the generators: builds the contact sheet scene without rendering and prints
## a summary of every plan (what varied), then a uniqueness check (no two plans alike).
## Run: godot --headless --path game --script res://tools/sheet_check.gd -- cottages|villagers [seed=N]
func _initialize() -> void:
	var s: Node = load("res://scenes/test/contact_sheet.tscn").instantiate()
	root.add_child(s)
	await process_frame
	var sigs := {}
	for p: Dictionary in s.plans:
		var line := ""
		if p.has("plan"):
			var d: Dictionary = p.plan
			line = "%s %dx%d bay %d plate %d st %.1f up %s pitch %.2f roof %s/%s timber %s plaster %s plinth %s/%s door %s chim %s/%s pots %d wing %s lean %s porch %s dormers %d S=%s" % [d.culture, d.bays_x, d.bays_z, d.bay, d.plate, d.storeys,
					str(d.upper.get("h", 0)) + ("j%d/%d" % [d.upper.get("jetty_s", 0), d.upper.get("jetty_n", 0)]), d.pitch, d.roof.style, d.materials.thatch, d.materials.timber,
					d.materials.plaster, d.materials.plinth, d.masonry, d.materials.door, d.chimney.side, d.chimney.get("style", &""), d.chimney.get("pots", 0),
					d.wing.get("side", "-"), d.lean_to.get("side", "-"), d.porch.get("style", "-"), d.dormers.size(), d.facade.south]
		else:
			var l: Dictionary = p.look
			line = "legs %d torso %d %s %s %s %s hair %s/%s beard %s hat %s apron %s skin+%d" % [l.body.leg_h, l.body.torso_h, l.slots.tunic, l.slots.trous, l.slots.boot, l.slots.belt, l.slots.hair, l.face.hair_style, l.face.beard, l.accessories.hat, l.accessories.apron, l.face.skin_shift]
		print("cell %2d seed %d %s" % [p.cell, p.seed, line])
		sigs[line] = sigs.get(line, 0) + 1
	var dup := 0
	for k in sigs:
		dup += sigs[k] - 1
	print("SHEET_CHECK %d plans, %d distinct, %d duplicates" % [s.plans.size(), sigs.size(), dup])
	quit()

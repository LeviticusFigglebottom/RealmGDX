class_name Critters
extends Node3D
## Every small creature in the dungeon, brought to life from the builder's anchors: rats where the
## builder put them, bugs in the damp places, spiders in the big webs, moths at the flames, bats in
## their roosts, flies over the dead.


## A sound-worthy moment (kind names a sound in audio/sounds.json), at a scene position.
signal noise(kind: StringName, at: Vector3)


func setup(world: CritterWorld, anchors: Dictionary) -> void:
	var rats := RatPack.new()
	rats.name = "Rats"
	add_child(rats)
	rats.setup(world, anchors.get("rats", []))
	var bugs := Crawlers.new()
	bugs.name = "Bugs"
	add_child(bugs)
	bugs.setup(world, anchors.get("bugs", []))
	var spiders := Spiders.new()
	spiders.name = "Spiders"
	add_child(spiders)
	spiders.setup(world, anchors.get("webs", []))
	# Moths go to the steady lights people tend: lamps, torches, the bigger candles.
	var lights: Array = []
	for p: Vector3 in anchors.get("lamps", []):
		lights.append(p)
	for p: Vector3 in anchors.get("torches", []):
		lights.append(p + Vector3(0, 3, 0))
	var candles: Array = anchors.get("candles", [])
	for i in candles.size():
		if i % 4 == 0:
			lights.append(candles[i] + Vector3(0, 2, 0))
	var flyers := Flyers.new()
	flyers.name = "Flyers"
	add_child(flyers)
	flyers.setup(world, lights, anchors.get("roosts", []), anchors.get("flies", []))
	for c: Node in get_children():
		c.noise.connect(noise.emit)
	print("Critters: %d rats, %d bug haunts, %d webs, %d moth lights, %d roosts, %d fly clouds" % [anchors.get("rats", []).size(),
			anchors.get("bugs", []).size(), anchors.get("webs", []).size(), lights.size(), anchors.get("roosts", []).size(), anchors.get("flies", []).size()])

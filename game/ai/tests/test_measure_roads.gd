extends SceneTree
## TRIAL, a measure and no test: off the road, how many of those who set upon him a person who heeds the sign is spared.
## The roads are the country's own; the land is taken to be all of one kind, as in WILD-25. Pressure as a new journey has it.

const D := preload("res://world/region/region_design.gd")
const PACE := 2.8                 # RigActor.WALK
const DT := 1.0 / 20.0
const SEEDS := [1, 2, 3, 4, 5, 6]
const OURS := ["harpy_flock", "dust_devil", "giant_scorpion", "charcoal_outlaws", "bone_coyote", "vrykolakas", "satyr_band"]


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Variant = null
	var world_bounds := Rect2(-6000, -6000, 12000, 12000)
	func ground_y_at(_x: float, _z: float) -> float:
		return 2.0
	func is_walkable(_p: Vector3) -> bool:
		return true


class AllOf extends WildMonsters:
	var land := ""
	func land_at(_x: float, _z: float) -> String:
		return land


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	RegionSwitch.play(6)
	var designs: Array[RegionDesign] = []
	for seed_v: int in SEEDS:
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(seed_v)
		var design := RegionDesign.new()
		design.setup(bel, seed_v, D.make_plan(seed_v, [], 0, {}, "", 6), true)
		designs.append(design)
	var fr := FakeRegion.new()
	var world := FakeWorld.new()
	root.add_child(world)
	world.region = fr
	var hero := RigActor.new()
	root.add_child(hero)
	var mat := StandardMaterial3D.new()
	hero.setup(RigParts.villager(), RigWorld.style(&"default"), mat, mat)
	var pressure := "low"                 # the schema's own default
	for land: String in ["cactus_scrub", "olive_terraces", "laurel_forest"]:
		for how: String in ["walks on", "creeps", "goes round", "runs when it comes"]:
			_walk(world, fr, designs, hero, land, 23.0, true, pressure, how)
	world.region = null
	hero.free()
	world.free()
	RegionSwitch.leave()
	quit(1)


## `off`: not on the roads but straight across the country, as far, 60 to 110 m beside them.
func _walk(world: Object, fr: FakeRegion, designs: Array[RegionDesign], hero: RigActor, land: String, hour: float, off: bool, pressure: String, how: String) -> void:
	var n := {}                    # species -> [in sight, warned or called, set upon]
	var gone := 0.0
	for i_s in designs.size():
		var design := designs[i_s]
		fr.design = design
		var towns: Array = []
		for h: Dictionary in design.settlement_recs:
			towns.append(WildlifeHerds.town_ring(h, h["pos"] as Vector2, float(h.get("radius", 30.0)), {}))
		var w := AllOf.new()
		w.land = land
		root.add_child(w)
		w.setup(world, {"world_seed": SEEDS[i_s], "visuals": false, "knobs": {"monsters.pressure": pressure}, "towns": towns, "country_rev": 6})
		w.hour = hour
		for id: String in design.road_ids:
			var poly: PackedVector2Array = design.road_splines[id].duplicate()
			if off:
				var line := PackedVector2Array()
				for i in poly.size():
					var dir := (poly[mini(i + 1, poly.size() - 1)] - poly[maxi(i - 1, 0)]).normalized()
					line.append(poly[i] + dir.orthogonal() * (85.0 + 25.0 * sin(i * 0.13)))
				poly = line
			w.cleared.clear()
			w.slain.clear()
			var seen := {}
			var told := {}
			for i in poly.size() - 1:
				var a := poly[i]
				var len := a.distance_to(poly[i + 1])
				var s := 0.0
				while s < len:
					var p := a.lerp(poly[i + 1], s / len)
					s += PACE * DT
					gone += PACE * DT
					hero.global_position = Vector3(p.x, 2.0, p.y)
					if how == "goes round":                    # what he sees he passes at 24 m
						for lid: int in w.lairs.keys():
							var e := w.lairs[lid] as WildBestiary
							for q: Dictionary in e.occupants:
								var at := e.cell_to_world(q.cell)
								var by := Vector3(hero.global_position.x - at.x, 0.0, hero.global_position.z - at.z)
								if bool(q.alive) and not e.buried(q) and by.length() < 24.0 and by.length() > 0.1:
									hero.global_position = Vector3(at.x, 2.0, at.z) + by.normalized() * 24.0
					w.tick(DT, [hero.global_position])
					for lid: int in w.lairs.keys():
						var b := w.lairs[lid] as WildBestiary
						if b.centre.distance_to(hero.global_position) > 125.0:
							continue
						b.tick_combat(DT, [{"slot": 0, "actor": hero, "untouchable": false, "gait": "sneak" if how == "creeps" and b.nearest_m(hero.global_position) < 40.0 else "walk"}], false)
						var row: Array = n.get_or_add(b.species, [0, 0, 0, 0, 0])
						var d := b.nearest_m(hero.global_position)
						if d < 40.0 and not seen.has(lid):
							seen[lid] = true
							row[0] += 1
						if (b.mood != "" and b.mood != "angry" or b.arts_done > 0 and d < 60.0) and not told.has(lid):
							told[lid] = true
							row[1] += 1
						if b.occupants.any(func(q: Dictionary) -> bool: return bool(q.alive) and bool(q.awake)):
							row[2] += 1
							if how == "runs when it comes":
								var got := _runs(b, hero)
								row[3] += int(got[0])
								row[4] += int(got[1])
							w.send_away(b)
							w.cleared[lid] = true
					hero.vitals.reset()
		w.free()
	var hours := gone / PACE / 3600.0
	var all := [0, 0, 0]
	var said := PackedStringArray()
	for sp: String in n:
		for k in 3:
			all[k] += n[sp][k]
		said.append("%s%s %d/%d/%d" % ["" if OURS.has(sp) else "(", sp + ("" if OURS.has(sp) else ")"), n[sp][0], n[sp][1], n[sp][2]] + (", got away %d, blows %d" % [n[sp][3], n[sp][4]] if how.begins_with("runs") else ""))
	said.sort()
	print("FAIL MEASURE %s, %s, %s, he %s: %.1f km, %.1f h on foot; an hour, in sight within 40 m %.1f, warned or did its art %.1f, set upon him %.1f; counted: %s" % [land, "by night" if hour > 20.0 else "by day", "off the road" if off else "on the road", how, gone / 1000.0, hours, all[0] / hours, all[1] / hours, all[2] / hours, ", ".join(said)])


## He runs from them: ten seconds at a sprint, then at a walk, thirty in all. [whether they let him go, blows that struck him].
func _runs(b: WildBestiary, hero: RigActor) -> Array:
	var hit := [0]
	var count := func(e: Dictionary) -> void: hit[0] += 1 if float(e.get("hp_lost", 0.0)) > 0.0 else 0
	b.enemy_attack_resolved.connect(count)
	var t := 0.0
	while t < 30.0:
		t += DT
		var near := Vector3.INF
		for q: Dictionary in b.occupants:
			var at := b.cell_to_world(q.cell)
			if bool(q.alive) and at.distance_to(hero.global_position) < near.distance_to(hero.global_position):
				near = at
		var off := Vector3(hero.global_position.x - near.x, 0.0, hero.global_position.z - near.z)
		hero.global_position += (off.normalized() if off.length() > 0.05 else Vector3.RIGHT) * (RigActor.SPRINT if t < 10.0 else RigActor.WALK) * DT
		b.tick_combat(DT, [{"slot": 0, "actor": hero, "untouchable": false, "gait": "sprint" if t < 10.0 else "walk"}], false)
		hero.vitals.reset()
		if not b.occupants.any(func(q: Dictionary) -> bool: return bool(q.alive) and bool(q.awake)):
			return [true, hit[0]]
	return [false, hit[0]]

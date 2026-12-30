extends SceneTree
## TRIAL, a measure and no test: how often a man on foot meets the lands' own beasts on the road, by day and by night.
## The roads are the country's own; the land is taken to be all of one kind, as in WILD-25. Pressure as a new journey has it.

const D := preload("res://world/region/region_design.gd")
const PACE := 2.8                 # RigActor.WALK
const DT := 1.0 / 20.0
const KM := 45.0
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
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var design := RegionDesign.new()
	design.setup(bel, 1, D.make_plan(1, [], 0, {}, "", 6), true)
	var fr := FakeRegion.new()
	fr.design = design
	var world := FakeWorld.new()
	root.add_child(world)
	world.region = fr
	var hero := RigActor.new()
	root.add_child(hero)
	var pressure := "low"                 # the schema's own default
	for land: String in ["cactus_scrub", "olive_terraces", "laurel_forest"]:
		for hour: float in [12.0, 23.0]:
			var towns: Array = []
			for h: Dictionary in design.settlement_recs:
				towns.append(WildlifeHerds.town_ring(h, h["pos"] as Vector2, float(h.get("radius", 30.0)), {}))
			var w := AllOf.new()
			w.land = land
			root.add_child(w)
			w.setup(world, {"world_seed": 1, "visuals": false, "knobs": {"monsters.pressure": pressure}, "towns": towns, "country_rev": 6})
			w.hour = hour
			var n := {}                    # species -> [in sight, warned or called, set upon]
			var gone := 0.0
			var heard := {}
			w.warned.connect(func(sp: String, at: Vector3, how: String) -> void:
				if at.distance_to(hero.global_position) < 60.0:
					heard["%s|%s" % [sp, how]] = int(heard.get("%s|%s" % [sp, how], 0)) + 1)
			for id: String in design.road_ids:
				if gone >= KM * 1000.0:
					break
				var poly: PackedVector2Array = design.road_splines[id]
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
						w.tick(DT, [hero.global_position])
						for lid: int in w.lairs.keys():
							var b := w.lairs[lid] as WildBestiary
							if b.centre.distance_to(hero.global_position) > 125.0:
								continue
							b.tick_combat(DT, [{"slot": 0, "actor": hero, "untouchable": false, "gait": "walk"}], false)
							var row: Array = n.get_or_add(b.species, [0, 0, 0])
							var d := b.nearest_m(hero.global_position)
							if d < 40.0 and not seen.has(lid):
								seen[lid] = true
								row[0] += 1
							if (b.mood != "" and b.mood != "angry" or b.arts_done > 0 and d < 60.0) and not told.has(lid):
								told[lid] = true
								row[1] += 1
							if b.occupants.any(func(r: Dictionary) -> bool: return bool(r.alive) and bool(r.awake)):
								row[2] += 1
								w.send_away(b)
								w.cleared[lid] = true
						hero.vitals.reset()
			var hours := gone / PACE / 3600.0
			var all := [0, 0, 0]
			var said := PackedStringArray()
			for sp: String in n:
				for k in 3:
					all[k] += n[sp][k]
				if OURS.has(sp):
					said.append("%s %.1f/%.1f/%.1f" % [sp, n[sp][0] / hours, n[sp][1] / hours, n[sp][2] / hours])
			said.sort()
			print("FAIL MEASURE %s at %d h, %.1f km, %.1f h on foot; an hour, in sight within 40 m / warned, called or did its art / set upon him: all kinds %.1f/%.1f/%.1f; %s; signs within 60 m %s" % [land, int(hour), gone / 1000.0, hours, all[0] / hours, all[1] / hours, all[2] / hours, ", ".join(said), str(heard)])
			w.free()
	world.region = null
	hero.free()
	world.free()
	RegionSwitch.leave()
	quit(1)

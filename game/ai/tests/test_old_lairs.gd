extends SceneTree
## The lairs of the open country in journeys begun before the lands had beasts of their own (monsters/wilds.json `since`), cell by cell
## against what the build of 25 December laid (the country numbers it could begin or read: near, wide, twelve mouths).
##   OL1 every cell has the very lair it had: species, place, how many, by night or not
##   OL2 (planted) with another seed for the draw there are others, so this can fail
## godot --headless --path game --script res://ai/tests/test_old_lairs.gd [-- write=PATH]
## `write` puts down what this build lays; it also runs in the old build, which made the fixture.

const D := preload("res://world/region/region_design.gd")
const FIX := "res://ai/tests/fixtures/old_lairs_2026-12-25.json"
const SEEDS := [1, 20261223]
const REVS := [0, 1, 2]
const CELLS := 14
const HOME := 3                         # the home land's number such a journey carries (ValleySession.home_land_rev): on 4 the sides of passes are broken, and lairs shift

var _bad := 0


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Variant = null
	var world_bounds := Rect2(-6000, -6000, 12000, 12000)
	func ground_y_at(_x: float, _z: float) -> float:
		return 2.0
	func is_walkable(_p: Vector3) -> bool:
		return true


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	_bad += int(not c)


func _wilds(world: Object, seed_v: int, rev: int) -> WildMonsters:
	var towns: Array = []
	for h: Dictionary in ((world.get(&"region") as FakeRegion).design).settlement_recs:
		towns.append(WildlifeHerds.town_ring(h, h["pos"] as Vector2, float(h.get("radius", 30.0)), {}))
	var w := WildMonsters.new()
	root.add_child(w)
	w.setup(world, {"world_seed": seed_v, "visuals": false, "knobs": {"monsters.pressure": "very_high"}, "towns": towns, "country_rev": rev})
	return w


## Cell -> the lair in it, in words.
func _said(w: WildMonsters) -> Dictionary:
	var out := {}
	for cz in range(-CELLS, CELLS + 1):
		for cx in range(-CELLS, CELLS + 1):
			var p := w.plan(cx, cz)
			if not p.is_empty():
				out["%d,%d" % [cx, cz]] = "%d %s, %s, at %.2f %.2f%s" % [int(p.n), p.species, p.lair, (p.at as Vector2).x, (p.at as Vector2).y, ", by night" if bool(p.night_only) else ""]
	return out


func _run() -> void:
	var write := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("write="):
			write = a.trim_prefix("write=")
	var want: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIX)) if write == "" and FileAccess.file_exists(FIX) else null
	if write == "":
		_ok(want is Dictionary and (want as Dictionary).size() == SEEDS.size() * REVS.size(), "OL1 the fixture is there")
	var got := {}
	var planted := 0
	for seed_v: int in SEEDS:
		for rev: int in REVS:
			RegionSwitch.play(rev)
			var bel := ValleyLandscapeBuilder.new()
			bel.prepare(seed_v, &"temperate_meadow", false, HOME)
			var design := RegionDesign.new()
			design.setup(bel, seed_v, D.make_plan(seed_v, [], 0, {}, "", rev, HOME), true)
			var fr := FakeRegion.new()
			fr.design = design
			var world := FakeWorld.new()
			root.add_child(world)
			world.region = fr
			var key := "seed %d, country %d" % [seed_v, rev]
			var w := _wilds(world, seed_v, rev)
			got[key] = _said(w)
			w.free()
			if want is Dictionary:
				var was: Dictionary = (want as Dictionary).get(key, {})
				var apart: Array[String] = []
				for c: String in was:
					if String(got[key].get(c, "none")) != String(was[c]):
						apart.append("%s was %s, is %s" % [c, was[c], got[key].get(c, "none")])
				for c: String in got[key]:
					if not was.has(c):
						apart.append("%s had none, is %s" % [c, got[key][c]])
				_ok(apart.is_empty() and was.size() > 5, "OL1 %s: %d lairs as they were, %d not %s" % [key, was.size(), apart.size(), str(apart.slice(0, 6))])
				planted += _planted(world, seed_v, rev, was)
			world.region = null
			world.free()
	RegionSwitch.leave()
	if write != "":
		var f := FileAccess.open(write, FileAccess.WRITE)
		f.store_string(JSON.stringify(got, " "))
		f.close()
		print("OLD_LAIRS_JSON " + JSON.stringify(got))
		print("OLD LAIRS: written, %s" % str(got.values().map(func(d: Dictionary) -> int: return d.size())))
		quit(0)
		return
	_ok(planted > 0, "OL2 planted: another seed of the same land has others (%d)" % planted)
	print("OLD LAIRS: %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(0 if _bad == 0 else 1)


func _planted(world: Object, seed_v: int, rev: int, was: Dictionary) -> int:
	var w := _wilds(world, seed_v + 1, rev)
	var other := _said(w)
	w.free()
	var n := 0
	for c: String in was:
		n += int(String(other.get(c, "none")) != String(was[c]))
	return n

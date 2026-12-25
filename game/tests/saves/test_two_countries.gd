extends SceneTree
## The near country and the wide one, side by side in one build: a journey begun in either stays in it for good, whatever a journey begun
## today would get and whatever journey is open when it is loaded. Every hamlet, house, door, road, river, site, wild place, den and lair
## (country_known_lib.gd) is asked before the save and after each opening; the hero is saved out in the country, in the wide one past
## where the near one ends.
##   TC1  a journey is begun: its number, how wide its land is, whether it has a city
##   TC2  saved out there, opened while new journeys get the OTHER country: number, plan, everything he knows and his place are the same
##   TC3  saved by that game and opened again under its own rule: the same once more
##   TC4  each opened with the quick load's key inside the other, there and back
##   TC5  the owner's journey of 24 December, the first country, opened while new ones get the wide one, saved and opened again
##   godot --headless --path game --script res://tests/saves/test_two_countries.gd [-- part=near|wide|first|across] [-- plant=number]
## plant=number: the save is written with the other country's number, as a build that forgot to keep it would do. The test fails.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const Known := preload("res://tests/saves/country_known_lib.gd")
const RegionPlan := preload("res://world/region/region_plan.gd")
const Basin := preload("res://scenes/valley/valley_landscape_builder.gd")
const FIRST := "res://tests/saves/fixtures/released/devbuild-2026-12-24_country_seed1_f3.rlmsav.gz"
const SEED := 3                        # said again when a save is opened, as the title does from the save's header (RealmLauncher)

var fails := 0
var tmp := ""
var plant := false


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


## What a journey begun from now on gets.
func _rule(wide: bool) -> void:
	OS.set_environment("REALM_COUNTRY", "wide" if wide else "")


func _run() -> void:
	OS.unset_environment("REALM_REGION")
	tmp = OS.get_user_data_dir().path_join("two_countries_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(tmp)
	var args := Array(OS.get_cmdline_user_args())
	plant = args.has("plant=number")
	var part := ""
	for a: String in args:
		if a.begins_with("part="):
			part = a.trim_prefix("part=")
	if part in ["", "near"]:
		await _kept("near", false)
	if part in ["", "wide"]:
		await _kept("wide", true)
	if part in ["", "first"]:
		await _first()
	if part in ["", "across"]:
		await _across()
	print("TWO COUNTRIES: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _facts(lv: LivingValley) -> Dictionary:
	var d: RegionDesign = lv.world.region.design
	return {"rev": lv.session.country_rev, "wide": d.plan.has("wide"), "size": float(d.plan["bounds"]["size_m"]), "digest": RegionPlan.compute_digest(d.plan),
		"bounds": str(lv.world.world_bounds), "known": JSON.parse_string(JSON.stringify(Known.known(lv), "", true, true)), "hero": lv.player_actor.global_position}


## Everything that differs, by name; empty when the journey is where it was.
static func _differs(now: Dictionary, was: Dictionary) -> Array:
	var out: Array = []
	for k: String in ["rev", "wide", "size", "digest", "bounds"]:
		if now[k] != was[k]:
			out.append("%s %s, was %s" % [k, str(now[k]), str(was[k])])
	var a: Dictionary = now["known"]
	var b: Dictionary = was["known"]
	var off := b.keys().filter(func(id: String) -> bool: return not a.has(id) or a[id] != b[id])
	var more := a.keys().filter(func(id: String) -> bool: return not b.has(id))
	if not off.is_empty() or not more.is_empty():
		out.append("%d of %d things moved or gone %s, %d new %s" % [off.size(), b.size(), str(off.slice(0, 4)), more.size(), str(more.slice(0, 4))])
	return out


## A dry, level spot by a road, as far from home as the country goes: in the wide one by the city's road, past the near one's edge.
func _far_spot(lv: LivingValley) -> Vector3:
	var d: RegionDesign = lv.world.region.design
	var far := Vector2.ZERO
	for id: String in d.road_splines:
		for p: Vector2 in d.road_splines[id]:
			if p.length() > far.length() and maxf(absf(p.x), absf(p.y)) < d.half - 150.0:
				far = p
	return Known._spot(lv, far, 40.0)


func _settle(lv: LivingValley) -> void:
	for _i in 1800:
		var q := lv.player_actor.global_position
		if Basin.WORLD_BOUNDS.has_point(Vector2(q.x, q.z)) or lv.world.region.page_field(q.x, q.z) != null:
			break
		await physics_frame
	for _i in 60:
		await physics_frame


## A new journey of the country `wide` says, the hero far out in it.
func _begin(wide: bool) -> LivingValley:
	_rule(wide)
	var lv: LivingValley = await Lib.open(self, tmp, {"seed": SEED})
	await Known._go(lv, _far_spot(lv))
	return lv


func _save(lv: LivingValley, to: String) -> bool:
	if plant:
		lv.session.country_rev = RegionSwitch.NEW_JOURNEYS if lv.session.country_rev == RegionSwitch.WIDE else RegionSwitch.WIDE
	var ok := bool(lv.action_quick_save().get("ok", false))
	DirAccess.copy_absolute(lv.quick_save_path(), to)
	return ok


func _same(lv: LivingValley, was: Dictionary, what: String) -> void:
	var now := _facts(lv)
	var off := _differs(now, was)
	_ok(off.is_empty(), "%s: number %d, %.0f m, all %d things he knows are where they were %s" % [what, now["rev"], now["size"], (was["known"] as Dictionary).size(), str(off)])
	var a: Vector3 = now["hero"]
	var moved := Vector2(a.x, a.z).distance_to(Vector2((was["hero"] as Vector3).x, (was["hero"] as Vector3).z))
	var over := a.y - lv.world.ground_y_at(a.x, a.z)
	_ok(moved < 0.6 and absf(over) < 0.6, "%s: he stands where he stood (%.2f m off, %.2f m over the ground)" % [what, moved, over])


func _kept(name: String, wide: bool) -> void:
	var lv := await _begin(wide)
	var was := _facts(lv)
	var city := (lv.session.valley_map.hamlets as Array).any(func(h: Dictionary) -> bool: return String(h.get("part", "")) == "city")
	var at := Vector2((was["hero"] as Vector3).x, (was["hero"] as Vector3).z).length()
	_ok(was["rev"] == (RegionSwitch.WIDE if wide else RegionSwitch.NEW_JOURNEYS) and was["wide"] == wide and city == wide and (was["size"] > 4000.0) == wide and at > (1000.0 if wide else 400.0),
		"TC1 %s: begun as number %d, %.0f m of land, a city: %s; he stands %.0f m from home" % [name, was["rev"], was["size"], str(city), at])
	var p := tmp.path_join(name + ".rlmsav")
	_ok(_save(lv, p), "TC1 %s: saved" % name)
	await Lib.close(self, lv)
	for turn: Array in [["TC2 %s, opened while new journeys get the other" % name, not wide], ["TC3 %s, saved by that game and opened again" % name, wide]]:
		_rule(turn[1])
		lv = await Lib.open(self, tmp, {"seed": SEED, "save_path": p, "mode": "load_game"})
		_ok(lv.load_failed == "", "%s: opens %s" % [turn[0], lv.load_failed])
		if lv.load_failed == "":
			await _settle(lv)
			_same(lv, was, turn[0])
			_ok(_save(lv, p), "%s: saves" % turn[0])
		await Lib.close(self, lv)


func _first() -> void:
	var p := tmp.path_join("first.rlmsav")
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIRST).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()
	_rule(true)
	var was := {}
	for turn: String in ["opened while new journeys get the wide one", "saved and opened again"]:
		var lv: LivingValley = await Lib.open(self, tmp, {"seed": 1, "save_path": p, "mode": "load_game"})
		_ok(lv.load_failed == "", "TC5 %s %s" % [turn, lv.load_failed])
		await _settle(lv)
		if was.is_empty():
			was = _facts(lv)
			_ok(was["rev"] == RegionSwitch.NEAR and not was["wide"], "TC5 %s: the first country, number %d" % [turn, was["rev"]])
		else:
			_same(lv, was, "TC5 " + turn)
		_ok(_save(lv, p), "TC5 %s: saves" % turn)
		await Lib.close(self, lv)


## The journeys of both countries, each loaded inside the other.
func _across() -> void:
	var saves := {}
	var facts := {}
	for wide: bool in [false, true]:
		var lv := await _begin(wide)
		facts[wide] = _facts(lv)
		saves[wide] = tmp.path_join("across_%s.rlmsav" % str(wide))
		_ok(_save(lv, saves[wide]), "TC4 the %s journey is saved" % ("wide" if wide else "near"))
		if wide:
			for to: bool in [false, true]:
				DirAccess.copy_absolute(saves[to], lv.quick_save_path())
				_ok(bool(lv.action_quick_load().get("ok", false)), "TC4 quick load of the %s journey" % ("wide" if to else "near"))
				await _settle(lv)
				_same(lv, facts[to], "TC4 the %s journey, opened inside the %s one" % (["wide", "near"] if to else ["near", "wide"]))
		await Lib.close(self, lv)

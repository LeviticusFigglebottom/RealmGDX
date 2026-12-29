extends SceneTree
## A journey of any preset, home land and settings keeps its country when a later game opens it. Six were begun and saved by the owner's
## build of 24 December 2026 (0e1889845), one of each preset, each in another land, one with settings of its own (more dungeons and houses
## than usual: the ruins that adds stand in no plan, and one of them had become another dungeon). Opened by the game's own way without its
## scene (country_shown_lib.gd), every hamlet, house, road, bridge, river, site, wayside thing, wild place, den, piece of ground and
## dungeon is what it was. test_country_kept.gd asks more of three journeys; this one asks the settings.
##   godot --headless --path game --script res://tests/saves/test_country_settings.gd [-- preset=dark_age] [-- plant=unmarked]
## plant=unmarked: the dungeons are drawn by today's numbers. The test fails.
const Shown := preload("res://tests/saves/country_shown_lib.gd")
const FIX := "res://tests/saves/fixtures/released/devbuild-2026-12-24_"

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, text: String) -> void:
	print("ok   " if good else "FAIL ", text)
	fails += 0 if good else 1


## The same but for a centimetre: two systems' maths libraries round the last bit apart.
static func _same(a: Variant, b: Variant) -> bool:
	if a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			return false
		for i in (a as Array).size():
			if not _same(a[i], b[i]):
				return false
		return true
	if (a is float or a is int) and (b is float or b is int):
		return absf(float(a) - float(b)) <= 1.0
	return typeof(a) == typeof(b) and a == b


func _run() -> void:
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX + "settings_expect.json"))
	var one := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("preset="):
			one = a.trim_prefix("preset=")
		elif a == "plant=unmarked":
			SiteDungeonRoster.keeps_first = false
	const Inputs := preload("res://world/region/region_plan_inputs.gd")
	var free := Inputs.FIRST_MOUTHS.filter(func(m: String) -> bool: return not SiteDungeonRoster.FIRST_KINDS.has(m))
	_ok(free.is_empty(), "every kind of mouth that country has keeps the dungeons it could lead to then %s" % [free])
	var tmp := OS.get_user_data_dir().path_join("country_settings.rlmsav")
	for file: String in was:
		if one != "" and not file.contains(one):
			continue
		var f := FileAccess.open(tmp, FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(FIX.get_base_dir().path_join(file + ".rlmsav.gz")).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
		f.close()
		var then: Dictionary = was[file]
		var now := Shown.shown(tmp)
		var off := {}
		var first: Array = []
		for k: String in then.keys() + now.keys():
			if not _same(then.get(k), now.get(k)):
				off[k.get_slice(":", 0)] = int(off.get(k.get_slice(":", 0), 0)) + 1
				if first.size() < 4:
					first.append([k, then.get(k), now.get(k)])
		_ok(off.is_empty() and then.size() > 200, "%s: all %d things of the country are what they were %s %s" % [str(then.get("journey")), then.size(), "" if off.is_empty() else str(off), "" if off.is_empty() else str(first)])
	DirAccess.remove_absolute(tmp)
	print("COUNTRY_SETTINGS: ", "PASS" if fails == 0 else "FAIL %d" % fails)
	quit(mini(fails, 1))

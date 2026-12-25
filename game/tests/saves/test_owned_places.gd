extends SceneTree
## What a player owns stays where his save has it: the plot he bought, the strip he sowed, his hens' pen, the stable his horse is in. Two saves
## of a build that did not write those places down (and wrote the skill book a second time with the people's talk), on lands where its finders had found no clear ground (owned_places_lib.gd), are
## opened, saved by the game of today, and opened again. What nobody has touched in such a journey may move to clear ground.
##   godot --headless --path game --script res://tests/saves/test_owned_places.gd [-- plant=today]
## plant=today: the owned things are found anew by the rule of today. They stand elsewhere then, and the test fails.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const Owned := preload("res://tests/saves/owned_places_lib.gd")
const FIX := "res://tests/saves/fixtures/released/devbuild-2026-12-24_owned_land%d"
const NEAR_M := 0.02                       # a horse's place is saved in whole centimetres

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


static func _off(now: Dictionary, was: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k: String in was:
		var a: Array = now[k] if now[k] is Array else [now[k]]
		var b: Array = was[k] if was[k] is Array else [was[k]]
		for i in b.size():
			if absf(float(a[i]) - float(b[i])) > NEAR_M:
				out.append("%s %s, was %s" % [k, str(a), str(b)])
				break
	return out


## What a save holds of the talk of Belorgard's people.
static func _talk_of(path: String) -> Dictionary:
	for c: Dictionary in SaveGame.validate_file(path)["envelope"]["chunks"]:
		if String(c["tag"]) == "CRIM":
			for sec: Dictionary in SaveGame.unpack_sections(c["payload"])["sections"]:
				if int(sec["key"]) == SaveGame.SHARED_SECTION:
					return SaveGame.decode_json_payload(sec["payload"])["value"]["valley_people"]["people"]["dialogue"]
	return {}


## Where two values first differ, and what stands there: "" when they are the same. `may_grow`: what `b` holds besides is no difference.
static func _first_apart(a: Variant, b: Variant, at := "", may_grow := false) -> String:
	if a is Dictionary and b is Dictionary:
		for k: Variant in (a as Dictionary).keys() + (b as Dictionary).keys():
			if may_grow and not (a as Dictionary).has(k):
				continue
			if not (a as Dictionary).has(k) or not (b as Dictionary).has(k):
				return "%s/%s only %s" % [at, str(k), "before" if (a as Dictionary).has(k) else "after"]
			var d := _first_apart(a[k], b[k], "%s/%s" % [at, str(k)], may_grow)
			if d != "":
				return d
		return ""
	if a is Array and b is Array:
		for i in mini((a as Array).size(), (b as Array).size()):
			var d := _first_apart(a[i], b[i], "%s[%d]" % [at, i], may_grow)
			if d != "":
				return d
		return "" if (a as Array).size() == (b as Array).size() or may_grow and (a as Array).size() < (b as Array).size() else "%s holds %d before, %d after" % [at, (a as Array).size(), (b as Array).size()]
	return "" if RealmRng.canonical_json(a, false) == RealmRng.canonical_json(b, false) else "%s %s, was %s" % [at, str(b).left(80), str(a).left(80)]


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var tmp := OS.get_user_data_dir().path_join("owned_places")
	DirAccess.make_dir_recursive_absolute(tmp)
	var elsewhere := 0
	for land: int in [55120011, 7]:
		var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX % land + "_expect.json"))
		var was: Dictionary = want["places"]
		var p := tmp.path_join("old%d.rlmsav" % land)
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(FIX % land + "_f3.rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
		f.close()
		var lv: LivingValley = await Lib.open(self, tmp, {"seed": land, "save_path": p})
		var slot := lv.local_slot
		var name := "land %d, an old save" % land
		_ok(lv.session.home_land_seed == land and lv.session.home_land_rev == int(want["home_land_rev"]), name + ": its own land")
		if OS.get_cmdline_user_args().has("plant=today"):
			_today(lv, int(want["plot"]))
		var off := _off(Owned.places(lv), was)
		_ok(off.is_empty(), "%s: his plot, his strip, his pen, his stable and the horse in her stall are where they were %s" % [name, str(off)])
		_ok(ValleyMounts.of(lv).horse_state(slot, "bramble").get("state") == "stabled" and int(ValleyHomestead.of(lv).state[slot]["pile"]["stone"]) == 3 and ValleyLand.of(lv).rented(slot),
			"%s: and they are still his" % name)
		_ok(bool(lv.action_quick_save().get("ok", false)), name + ": saves")
		var again := lv.quick_save_path()
		var old_talk := _talk_of(p)
		var new_talk := _talk_of(again)
		# (Time goes on between the opening and the save: whoever is spoken to for the first time gets a memory of his own.)
		var kept := func(k: String) -> bool: return RealmRng.canonical_json(old_talk.get(k, {}), false) == RealmRng.canonical_json(new_talk.get(k, {}), false)
		for k: String in old_talk:
			if k != "skill_book" and not kept.call(k):
				print("     land %d, the talk's %s: %s" % [land, k, _first_apart(old_talk[k], new_talk.get(k, null))])
		print("     land %d: the talk held %s, holds %s" % [land, str(old_talk.keys()), str(new_talk.keys())])
		var less: Dictionary = {"a": [1, {"b": 2}]}
		_ok(_first_apart(less, {"a": [1, {"b": 2, "c": 3}, 4], "d": 5}, "", true) == "" and _first_apart(less, {"a": [1, {"b": 3}]}, "", true) != "" and _first_apart(less, {"a": [1]}, "", true) != "",
			"what may grow may lose nothing and change nothing")
		_ok(old_talk.has("skill_book") and new_talk.size() == old_talk.size() - 1 and not new_talk.has("skill_book") and ["attitudes", "topics", "deed_surfacing"].all(kept) \
			and old_talk.has("memories") and _first_apart(old_talk["memories"], new_talk.get("memories", null), "", true) == "" \
			and lv.session.deeds.dialogue.skill_book == lv.session.surfaces.skill_book and lv.session.surfaces.skill_book != null,
			"%s: his people's talk is whole, asks the journey's own skill book, and is written without the copy of it the old save had" % name)
		var rec: Dictionary = ValleyHomestead.of(lv).capture_slot(slot)
		_ok(rec.has("at") and ValleyMounts.of(lv).capture_slot(slot).has("stables") and ValleyLand.of(lv).capture_slot(slot).has("stands"), name + ": the new save says where they lie")
		await Lib.close(self, lv)
		var next: LivingValley = await Lib.open(self, tmp, {"seed": land, "save_path": again})
		off = _off(Owned.places(next), was)
		_ok(off.is_empty(), "land %d, saved again and opened: all of it where it was %s" % [land, str(off)])
		var held := tmp.path_join("held%d.rlmsav" % land)
		DirAccess.copy_absolute(again, held)
		await Lib.close(self, next)
		# Loaded inside a running journey of the same land, whose things stand by the rule of today.
		var other: LivingValley = await Lib.open(self, tmp, {"seed": land, "home_land_seed": land})
		_today(other, int(want["plot"]))
		var there := _off(Owned.places(other), was)
		elsewhere += there.size()
		print("     land %d: a new journey has %s" % [land, str(there)])
		other.quick_save_base = tmp.path_join("other%d.rlmsav" % land)
		other.action_quick_save()
		DirAccess.copy_absolute(held, other.quick_save_path())
		_ok(bool(other.action_quick_load().get("ok", false)), "land %d: loaded inside a running new journey" % land)
		for _i in 60:
			await physics_frame
		off = _off(Owned.places(other), was)
		_ok(off.is_empty(), "land %d, there: all of it where it was %s" % [land, str(off)])
		await Lib.close(self, other)
	_ok(elsewhere > 0, "a new journey's things stand elsewhere on those lands, so this can fail")
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


## The plot and the stable found by the rule of today.
func _today(lv: LivingValley, site: int) -> void:
	var hs := ValleyHomestead.of(lv)
	var m := ValleyMounts.of(lv)
	hs.state.clear()
	hs._clear()
	m.kept_stables = {}
	m._stood = {}
	m.first_laid = false
	m._stale = true
	m.build(lv.world, false)
	hs._ensure_site(site)
	hs.state[lv.local_slot] = ValleyHomesteadSave.make_slot(site, "", {"stone": 3}, -1, 0, "", lv.world.settlement_id)

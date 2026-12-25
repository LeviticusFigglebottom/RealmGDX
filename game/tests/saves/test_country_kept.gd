extends SceneTree
## A journey in the open country keeps the country it knows when a later game opens it. The saves are the owner's package of 24 December
## 2026 (0e1889845, seeds 1, 2 and 3; country_known_lib.gd): it found its wild places anew at every opening. Opened, saved and opened again
## by the game of today, every hamlet, house and door, road, river, bridge, site, wild place, den and lair is where it was, what he took
## is taken, and he, his horse and what he dropped stand on the ground, with a way to go.
##   godot --headless --path game --script res://tests/saves/test_country_kept.gd [-- seed=2] [-- plant=shifted | plant=blind]
## plant=shifted: a place he knows is a metre off. The test fails.
##
## The first of these openings also gives him the kinds of place that stand on ground of their own, where he has not been (ValleyPlaces.
## grow_country): there are such, none near his track, a mark or anything that was there, and the next opening has the same ones.
## plant=blind: they are laid as if he had been nowhere. The test fails.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const Known := preload("res://tests/saves/country_known_lib.gd")
const FIX := "res://tests/saves/fixtures/released/devbuild-2026-12-24_country_seed%d"

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


static func _same(a: Variant, b: Variant) -> bool:
	if a is Array and b is Array:
		return (a as Array).size() == (b as Array).size() and range((a as Array).size()).all(func(i: int) -> bool: return _same(a[i], b[i]))
	if a is String or b is String:
		return str(a) == str(b)
	return absf(float(a) - float(b)) < 0.021


## What was done to the country's wild places. (The valley's own memories of history go on by the day.)
static func _wild(st: Dictionary) -> String:
	var out := {}
	for id: String in st:
		if id.begins_with("wc:"):
			out[id] = st[id]
	return JSON.stringify(out, "", true)


## What is no longer where it was, by kind, and what is new.
static func _moved(now: Dictionary, was: Dictionary) -> Dictionary:
	var off := {}
	var by := {}
	for id: String in was:
		if not now.has(id) or not _same(now[id], was[id]):
			var k := id.get_slice(":", 0)
			by[k] = int(by.get(k, 0)) + 1
			if off.size() < 4:
				off[id] = [now.get(id, "gone"), was[id]]
	return {"by": by, "first": off, "new": now.keys().filter(func(id: String) -> bool: return not was.has(id)).size()}


## By the map's own grey, cell by cell.
static func _been(lv: LivingValley, at: Vector2, m: float) -> bool:
	var mk := MapKnowledge.of(lv)
	for z in range(int(at.y - m), int(at.y + m) + 1, 8):
		for x in range(int(at.x - m), int(at.x + m) + 1, 8):
			if Vector2(x, z).distance_to(at) <= m and mk.is_revealed(lv.local_slot, x, z):
				return true
	return false


func _on_ground(lv: LivingValley, name: String) -> void:
	var over := Known.over(lv)
	_ok(over.values().all(func(m: float) -> bool: return absf(m) < 0.4), "%s: he, his horse and what he dropped stand on the ground %s" % [name, str(over)])
	var stuck: Array = []
	for p: Vector3 in [lv.player_actor.global_position, ValleyMounts.of(lv).body(lv.local_slot).global_position]:
		if not lv.world._way_off(p):
			stuck.append(p)
	_ok(stuck.is_empty(), "%s: and he and she have a way to go %s" % [name, str(stuck)])


func _run() -> void:
	OS.set_environment("REALM_REGION", "")
	var tmp := OS.get_user_data_dir().path_join("country_kept")
	DirAccess.make_dir_recursive_absolute(tmp)
	var args: Array = Array(OS.get_cmdline_user_args())
	for seed_v: int in [1, 2, 3]:
		if args.any(func(a: String) -> bool: return a.begins_with("seed=")) and not args.has("seed=%d" % seed_v):
			continue
		var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX % seed_v + "_expect.json"))
		var was: Dictionary = want["known"]
		var did: Dictionary = want["his"]
		var p := tmp.path_join("old%d.rlmsav" % seed_v)
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(FIX % seed_v + "_f3.rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
		f.close()
		var name := "seed %d" % seed_v
		var first: Array = []
		for turn: String in ["opened", "saved by today's game and opened again"]:
			ValleyPlaces.blind = args.has("plant=blind")
			var lv: LivingValley = await Lib.open(self, tmp, {"seed": seed_v, "save_path": p})
			for _i in 120:
				await physics_frame
			var here := "%s, %s" % [name, turn]
			_ok(lv.session.country_rev == 0, here + ": a journey of the first country")
			var now := Known.known(lv)
			if args.has("plant=shifted"):
				var one: String = now.keys().filter(func(id: String) -> bool: return id.begins_with("place:"))[0]
				now[one][0] = float(now[one][0]) + 1.0
			var off := _moved(now, was)
			_ok((off["by"] as Dictionary).is_empty(), "%s: all %d things of the country he knows are where they were, %d are new %s" % [here, was.size(), off["new"], str([off["by"], off["first"]])])
			var grown := now.keys().filter(func(id: String) -> bool: return id.begins_with("place:") and not was.has(id))
			var near: Array = []
			for id: String in grown:
				var at := Vector2(now[id][0], now[id][2])
				if _been(lv, at, 80.0):
					near.append(id)
				for old: String in was:
					var o: Array = was[old]
					if not old.get_slice(":", 0) in ["road", "river", "house", "hamlet"] and at.distance_to(Vector2(o[0], o[2] if old.get_slice(":", 0) in ["place", "nest"] else o[1])) < 8.0:
						near.append([id, old])
			_ok(grown.size() >= 20 and near.is_empty() and (turn == "opened" or grown == first), "%s: %d new places, none where he has been or on anything that was there %s" % [here, grown.size(), str(near.slice(0, 5))])
			first = grown
			var his := Known.his(lv)
			_ok(_wild(his["places"]) == _wild(did["places"]) and _wild(did["places"]) != "{}" and int(his["found"]) == int(did["found"]), here + ": what he found and took is as he left it")
			_ok((his["heaps"] as Array).size() == (did["heaps"] as Array).size(), "%s: %d heaps lie there" % [here, (his["heaps"] as Array).size()])
			_ok(_same(his["horse"], did["horse"]) and Vector2(his["hero"][0], his["hero"][2]).distance_to(Vector2(did["hero"][0], did["hero"][2])) < 0.3,
				"%s: he stands at %s and she at %s" % [here, str(his["hero"]), str(his["horse"])])
			_on_ground(lv, here)
			var lay: RegionLay = RegionLay.register(lv.session)
			var key := RegionLay.key_of(seed_v, lv.world.settlement_id)
			_ok(lay.said(key, "places") != "" and lay.said(key, "nests") != "", "%s: its places are written down (%d KB)" % [here, lay.said(key, "places").length() / 1024])
			_ok(bool(lv.action_quick_save().get("ok", false)), here + ": saves")
			p = tmp.path_join("again%d.rlmsav" % seed_v)
			DirAccess.copy_absolute(lv.quick_save_path(), p)
			await Lib.close(self, lv)
	print("COUNTRY_KEPT: %s" % ("PASS" if fails == 0 else "FAIL %d" % fails))
	quit(1 if fails > 0 else 0)

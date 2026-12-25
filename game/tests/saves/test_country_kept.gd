extends SceneTree
## A journey in the open country keeps the country it knows when a later game opens it. The saves are the owner's package of 24 December
## 2026 (0e1889845, seeds 1, 2 and 3; country_known_lib.gd): it found its wild places anew at every opening. Opened, saved and opened again
## by the game of today, every hamlet, house and door, road, river, bridge, site, wild place, den and lair is where it was, what he took
## is taken, and he, his horse and what he dropped stand on the ground, with a way to go.
##   godot --headless --path game --script res://tests/saves/test_country_kept.gd [-- seed=2] [-- plant=shifted]
## [-- well]: only the well travelled journeys (country_known_lib.gd, live_well): a companion, something laid down at every place of the
## valley, a dungeon half done; seed 2 was saved inside it.
## plant=shifted: a place he knows is a metre off. plant=valley: the valley's places get their bodies whoever has been there. The test fails.
##
## The first of these openings also gives him the kinds of place that stand on ground of their own, where he has not been (ValleyPlaces.
## grow_country): there are such, none near his track, a mark or anything that was there, and the next opening has the same ones.
## plant=blind: they are laid as if he had been nowhere. The test fails.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const Basin := preload("res://scenes/valley/valley_landscape_builder.gd")
const Known := preload("res://tests/saves/country_known_lib.gd")
const FIX := "res://tests/saves/fixtures/released/devbuild-2026-12-24_country_%s"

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
		if id.begins_with("wc:") and not (st[id] as Dictionary).is_empty():      # asked after, nothing done there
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


var _lies := ""


## The bodies the places have got since: none where he has been, and none on a road, in water, on a site or on a stone by the road.
func _bodies(lv: LivingValley, name: String, taken: String) -> void:
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	var stood := 0
	var bare := 0
	var wrong: Array = []
	var lies := {}
	for r: Dictionary in vp.country_list + ValleyPlaces.nest_bodies(vp.wn, vp.country_nests):
		var id := String(r["id"])
		if not PoiBody.has_body(String(r["poi"])):
			continue
		if not vp.bodies.rows.has(id):
			bare += 1
			continue
		stood += 1
		var lie: Dictionary = vp.bodies.rows[id]["lie"]
		lies[id] = [Known._v2(lie["mid"]), snappedf(lie["yaw"], 0.001), snappedf(lie["y"], 0.01)]
		var at := Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)
		var pinned := MapKnowledge.of(lv).world_pins(lv.local_slot, 0).any(func(m: Dictionary) -> bool: return Vector2(float(m["x"]), float(m["z"])).distance_to(at) < 80.0)
		if not bool(lie["clear"]) or id == taken or _been(lv, at, 80.0) or pinned:
			wrong.append(id)
		var box := PoiBody.corners(lie["mid"], PoiBody.half_of(String(r["poi"])), float(lie["yaw"]))
		for it: Dictionary in lv.world.region.roadside.items:
			if Geometry2D.is_point_in_polygon(it["pos"], box):
				wrong.append([id, it["kind"], it["pos"]])
	var said := JSON.stringify(lies, "", true)
	_ok(_lies == "" or _lies == said, "%s: they lie as they lay when it was first opened" % name)
	_lies = said
	_ok(stood > 0 and bare > 0 and wrong.is_empty() and not vp.bodies.rows.has(taken), "%s: %d old places and dens have got a body, %d stay as they were; wrong: %s" % [name, stood, bare, str(wrong)])


## Three places that got their body: had he set a pin at the first, found the second or done something at the third, they would have none.
func _marked(lv: LivingValley, name: String) -> void:
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	var rows: Array = vp.country_list.filter(func(r: Dictionary) -> bool: return vp.bodies.rows.has(String(r["id"]))).slice(0, 3).duplicate(true)
	var t := WildCountry.RegionTerrain.new(lv.world.region.design, lv.world.hamlet_places)
	ValleyPlaces.leave_bare(t, rows, lv.session)
	var before := rows.filter(func(r: Dictionary) -> bool: return bool(r.get("bare", false))).size()
	var mk := MapKnowledge.of(lv)
	var store := WildPlacesStore.of(lv.session)
	var pin := mk.pin(lv.local_slot, rows[0]["pos"], "here")
	store.slot(lv.local_slot)["discovered"][String(rows[1]["id"])] = 1
	store.places[String(rows[2]["id"])] = {"looted_until": 1.0}
	ValleyPlaces.leave_bare(t, rows, lv.session)
	mk.unpin(lv.local_slot, pin)
	(store.slot(lv.local_slot)["discovered"] as Dictionary).erase(String(rows[1]["id"]))
	store.places.erase(String(rows[2]["id"]))
	_ok(rows.size() == 3 and before == 0 and rows.all(func(r: Dictionary) -> bool: return bool(r.get("bare", false))), "%s: pinned, found or used, each stays without a body %s" % [name, str(rows.map(func(r: Dictionary) -> String: return String(r["id"])))])


## The place he half emptied: no body, but the marker and the folk it had (built as for every place without a body), the words of its card
## and its state. `was` (wild_places.json of 0e1889845, written into the expectation from its own file).
func _as_he_knew_it(lv: LivingValley, name: String, id: String, was: Dictionary) -> void:
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	var row: Dictionary = vp.plan_row(id)
	var poi := String(row["poi"])
	var e: Dictionary = vp.wp.places[poi]
	var tpl := String(e["template"])
	var props: Dictionary = vp.wp.valley["props"]
	var now := {"poi": poi, "title": e["title"], "prompt": e["prompt"], "line": e["line"], "item": e.get("item", ""), "occupants": e.get("occupants", {}),
		"prop": props["places"].get(poi, props["templates"].get(tpl, props["templates"]["wonder"])), "folk": props["people"].get(poi, props["people"].get(tpl, {}))}
	var ctx: Dictionary = vp._ctx(lv, row)
	var states: Array = vp.wp.states_of(poi, ctx["st"], int(ctx["day"]), float(ctx["hour"]), ctx["facts"])
	_ok(not PoiBody.stands(row) and now == was and "looted" in states, "%s: %s is as he knew it, states %s" % [name, str(was["title"]), str(states)])


## The well travelled journey (country_known_lib.gd, live_well): the valley's places where he has been stay as they were, his companion is
## with him, what he laid down lies there, and every dungeon of the country is the one it was, the one he began as he left it.
func _well(lv: LivingValley, name: String, want: Dictionary) -> void:
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	var d: Dictionary = want["did"]
	var now := Known.valley(lv)
	var was: Dictionary = want["valley"]
	var moved := was.keys().filter(func(id: String) -> bool: return not now.has(id) or String(now[id][3]) != String(was[id][3]) or Vector2(now[id][0], now[id][2]).distance_to(Vector2(was[id][0], was[id][2])) > 0.02)
	_ok(was.size() > 2 and moved.is_empty() and now.size() == was.size(), "%s: the valley's %d places are where they were %s" % [name, was.size(), str(moved)])
	var bodied: Array = (d["valley"] + d["country"] + [d["pinned"]]).filter(func(id: String) -> bool: return vp.bodies.rows.has(id) or PoiBody.stands(vp.plan_row(id)))
	_ok((d["valley"] as Array).size() > 1 and bodied.is_empty(), "%s: no body has come where he was: %s %s" % [name, str(d["valley"] + d["country"]), str(bodied)])
	_ok(lv.session.progression.companion_party.get_party(lv.local_slot).any(func(m: Dictionary) -> bool: return String(m["companion_id"]) == String(d["companion"])), "%s: %s is with him" % [name, str(d["companion"])])
	var heaps: Array = Known.his(lv)["heaps"]
	var gone: Array = (want["his"]["heaps"] as Array).filter(func(h: Array) -> bool: return not heaps.any(func(q: Array) -> bool: return Vector2(q[0], q[2]).distance_to(Vector2(h[0], h[2])) < 0.3))
	_ok(gone.is_empty(), "%s: what he laid down lies where he laid it %s" % [name, str(gone)])
	var first := String(d["valley"][0])                     # half emptied
	_ok(int((Known.his(lv)["places"].get(first, {}) as Dictionary).get("looted_until", 0)) == 100000, "%s: %s is still emptied" % [name, first])
	var dun := Known.dungeons(lv)
	var other := {}
	for id: String in want["dungeons"]:
		var o: Dictionary = want["dungeons"][id]
		var n: Dictionary = JSON.parse_string(JSON.stringify(dun.get(id, {}), "", true))
		var off := o.keys().filter(func(k: String) -> bool: return JSON.stringify(n.get(k), "", true) != JSON.stringify(o[k], "", true))
		if not off.is_empty():
			other[id] = [String(o["kind"]), String(n.get("kind", "gone")), off, "begun" if bool(o["been"]) else "never entered"]
	_ok(dun.size() == (want["dungeons"] as Dictionary).size() and other.is_empty(), "%s: the country's %d dungeons are what they were, begun: %s; other: %s" % [name, dun.size(), str(d["dungeon"]), str(other)])
	if bool(d["below"]):
		var slot := lv.site_dungeon_slot_here()
		var st: Dictionary = lv.world.site_dungeons.state(slot) if slot > 0 else {}
		var best := st.get("bestiary") as DungeonBestiary
		var dead: Array = want["dungeons"][d["dungeon"]]["state"]["packs_slain"]
		var up: Array = (best.occupants as Array).filter(func(r: Dictionary) -> bool: return String(r.get("pack_key", "")) in dead) if best != null else []
		var due := (st.get("occupants", []) as Array).filter(func(r: Dictionary) -> bool: return String(r.get("species", "")) != "" and not String(r.get("pack_key", "")) in dead).size()
		var stand := best.occupants.size() if best != null else 0
		var at := lv.player_actor.global_position
		_ok(String(st.get("site_id", "")) == String(d["dungeon"]) and up.is_empty() and stand == due and lv.world.dungeon_stand_ok(at),
			"%s: he stands in %s (%s) at %s where one can stand (%s), none of the dead stands again %s, of the living %d of %d" % [name, str(d["dungeon"]), str(st.get("site_id")), str(at), str(lv.world.dungeon_stand_ok(at)), str(up), stand, due])


func _on_ground(lv: LivingValley, name: String) -> void:
	var over := Known.over(lv)
	var below := lv.site_dungeon_slot_here() > 0
	if below:
		over.erase("hero")
	_ok(over.values().all(func(m: float) -> bool: return absf(m) < 0.4), "%s: he, his horse and what he dropped stand on the ground %s" % [name, str(over)])
	var stuck: Array = []
	for p: Vector3 in ([] if below else [lv.player_actor.global_position]) + [ValleyMounts.of(lv).body(lv.local_slot).global_position]:
		if not lv.world._way_off(p):
			stuck.append(p)
	_ok(stuck.is_empty(), "%s: and he and she have a way to go %s" % [name, str(stuck)])


func _run() -> void:
	OS.set_environment("REALM_REGION", "")
	var tmp := OS.get_user_data_dir().path_join("country_kept")
	DirAccess.make_dir_recursive_absolute(tmp)
	var args: Array = Array(OS.get_cmdline_user_args())
	ValleyPlaces.keeps_valley = not args.has("plant=valley")
	for which: String in ["seed1", "seed2", "seed3", "well_seed1", "well_seed2", "well_seed3"]:
		var seed_v := which.right(1).to_int()
		var well := which.begins_with("well")
		if args.any(func(a: String) -> bool: return a.begins_with("seed=")) and not args.has("seed=%d" % seed_v) or args.has("well") and not well:
			continue
		var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX % which + "_expect.json"))
		var was: Dictionary = want["known"]
		var did: Dictionary = want["his"]
		var p := tmp.path_join("old_%s.rlmsav" % which)
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(FIX % which + "_f3.rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
		f.close()
		var name := ("travelled, " if well else "") + "seed %d" % seed_v
		var first: Array = []
		_lies = ""
		for turn: String in ["opened", "saved by today's game and opened again"]:
			ValleyPlaces.blind = args.has("plant=blind")
			var lv: LivingValley = await Lib.open(self, tmp, {"seed": seed_v, "save_path": p})
			for _i in 120:
				await physics_frame
			var built := func() -> bool:           # the pages come round him one by one; until his is there the design's height answers, and she and the heap are far off
				var q := lv.player_actor.global_position
				return lv.site_dungeon_slot_here() > 0 or Basin.WORLD_BOUNDS.has_point(Vector2(q.x, q.z)) or lv.world.region.page_field(q.x, q.z) != null
			for _i in 1800:
				if built.call():
					break
				await physics_frame
			var here := "%s, %s" % [name, turn]
			_ok(lv.session.country_rev == 0, here + ": a journey of the first country")
			_ok(built.call(), here + ": the ground under him is built")
			for a: String in args:
				if a.begins_with("renew=") and turn == "opened":      # the same things in today's words, into this folder: only where nothing has moved in the old words
					Known.old_text = true
					var same := (_moved(Known.known(lv), was)["by"] as Dictionary).is_empty()
					Known.old_text = false
					if same:
						FileAccess.open(a.trim_prefix("renew=").path_join("known%d.json" % seed_v), FileAccess.WRITE).store_string(JSON.stringify(Known.known(lv), "", true, true))
					print("renew: seed %d %s" % [seed_v, "written" if same else "REFUSED"])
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
			var found: Array = did["found_ids"] if well else [String(want["did"]["place"])]
			found.sort()
			(his["found_ids"] as Array).sort()
			_ok(_wild(his["places"]) == _wild(did["places"]) and (_wild(did["places"]) != "{}" or well) and his["found_ids"] == found, "%s: what he found and took is as he left it: %s, found %s (was %s, %s)" % [here, _wild(his["places"]), str(his["found_ids"]), _wild(did["places"]), str(found)])
			_ok((his["heaps"] as Array).size() == (did["heaps"] as Array).size(), "%s: %d heaps lie there" % [here, (his["heaps"] as Array).size()])
			_ok(["hero", "horse"].all(func(k: String) -> bool: return Vector2(his[k][0], his[k][2]).distance_to(Vector2(did[k][0], did[k][2])) < 0.3),
				"%s: he stands at %s and she at %s" % [here, str(his["hero"]), str(his["horse"])])
			_bodies(lv, here, String(want["did"]["pinned" if well else "place"]))
			if well:
				_well(lv, here, want)
			else:
				_as_he_knew_it(lv, here, String(want["did"]["place"]), want["view"])
			_on_ground(lv, here)
			for a: String in args:
				if a.begins_with("ground=") and not well:          # the heights of that game (gen_country_kept_fixture.gd): how far the land has moved
					var then: PackedFloat64Array = FileAccess.open(a.trim_prefix("ground=").path_join(FIX.get_file() % which + "_ground.bin"), FileAccess.READ).get_var()
					var today := Known.ground(lv)
					var n := 0
					var most := 0.0
					for i in then.size():
						n += int(absf(then[i] - today[i]) > 0.05)
						most = maxf(most, absf(then[i] - today[i]))
					print("ground: %d of %d points moved, %.2f m at the most" % [n, then.size(), most])
			if turn != "opened" and not well:
				_marked(lv, here)
			var lay: RegionLay = RegionLay.register(lv.session)
			var key := RegionLay.key_of(seed_v, lv.world.settlement_id)
			_ok(lay.said(key, "places") != "" and lay.said(key, "nests") != "" and lay.said(key, "plan") != "", "%s: its plan and its places are written down (%d and %d KB)" % [here, lay.said(key, "plan").length() / 1024, lay.said(key, "places").length() / 1024])
			if args.has("cost"):                      # what the plan in the record adds to a save, on the main thread
				var rec: Dictionary = lay.records[key]
				var ms := {true: [], false: []}
				for k in 6:
					var plan_said: String = rec["plan"]
					if k % 2 == 1:
						rec["plan"] = ""
					var t0 := Time.get_ticks_usec()
					lv.action_quick_save()
					(ms[k % 2 == 0] as Array).append(snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.1))
					rec["plan"] = plan_said
				print("cost: a save with the plan %s ms, without %s ms" % [str(ms[true]), str(ms[false])])
			_ok(bool(lv.action_quick_save().get("ok", false)), here + ": saves")
			p = tmp.path_join("again_%s.rlmsav" % which)
			DirAccess.copy_absolute(lv.quick_save_path(), p)
			await Lib.close(self, lv)
	print("COUNTRY_KEPT: %s" % ("PASS" if fails == 0 else "FAIL %d" % fails))
	quit(1 if fails > 0 else 0)

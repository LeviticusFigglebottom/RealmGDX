extends SceneTree
## Belorgard's fences, walls, hedges, pens and dressings in a journey from before the rails (RegionSwitch.rails, country number 2 on
## ground 3), piece by piece against what the build of 25 December laid. The ground had such a row (test_kept_ground), what stands on it
## had none: the fences changed, and the plants that grow clear of them.
##   OF1 each kind of thing has the very pieces it had (a missing, a new and a moved one are named)
##   OF2 (planted) a new journey of the same land has others, so this can fail
##   godot --headless --path game --script res://tests/saves/test_old_fences.gd [-- write=PATH]
## `write` puts down what this build lays; it also runs in the old build, which made the fixture.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const FIX := "res://tests/saves/fixtures/old_fences_2026-12-25.json"
const SEED := 20261223
const GROUND := 3
const COUNTRY := 2
const RAILED := 3               # RegionSwitch.GROUNDED, by number: the build that made the fixture has no such word

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


static func _sum(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(b)
	return h.finish().hex_encode().substr(0, 12)


## Kind of thing -> its pieces, sorted.
static func said(lv: LivingValley) -> Dictionary:
	var ow: Node = lv.world.overworld
	var plan: Object = lv.world.landscape.site_plan
	var runs: Array[String] = []
	for r: Dictionary in plan.get(&"runs"):
		var pts: PackedVector2Array = r["pts"]
		runs.append("%s %s from %s, %d points %s" % [r["type"], r["road"], pts[0], pts.size(), _sum(pts.to_byte_array())])
	var pieces: Array[String] = []
	for p: Vector2 in (ow.call(&"_boundary_pieces", plan) as Dictionary)["counts"]:
		pieces.append("%.2f, %.2f" % [p.x, p.y])
	var shapes: Array[String] = []           # how a piece looks: without a card no fence is drawn, but each is made
	for kind: String in ["fence_post", "fence_rail_x", "wall", "wall_cap", "hedge"]:
		for v in 2:
			var arr: Array = (ow.get(&"craft") as Object).call(&"boundary_piece", kind, v)
			var corners: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			shapes.append("%s %d: %d corners %s" % [kind, v, corners.size(), _sum(corners.to_byte_array())])
	var pens: Array[String] = []
	var solid: Array[String] = []
	for n: Node in lv.find_children("*", "", true, false):
		if n is StockPens:
			for pc: Dictionary in (n as StockPens).pieces:
				pens.append("%s at %s, %s" % [pc["pen"], pc["pos"], "a post" if bool(pc["post"]) else "a rail"])
		elif n is CollisionShape3D and (String(n.get_parent().name).begins_with("BoundaryCollision_") or String(n.get_parent().name).begins_with("PenBody_")):
			var f: PackedVector3Array = ((n as CollisionShape3D).shape as ConcavePolygonShape3D).get_faces()
			solid.append("%s: %d corners %s" % [n.get_parent().name, f.size(), _sum(f.to_byte_array())])
	var stands: Array[String] = []
	for st: Dictionary in plan.get(&"sites"):
		stands.append("%s %s at %s, turned %s" % [st.get("id", ""), st.get("prefab", st.get("kind", "")), st["pos"], st.get("rot", 0)])
	var out := {"runs": runs, "pieces": pieces, "shapes": shapes, "pens": pens, "solid": solid, "stands": stands}
	for k: String in out:
		(out[k] as Array).sort()
	return out


## What `now` lacks of `was` and has beside it.
static func apart(was: Array, now: Array) -> Array[String]:
	var left := {}
	for w: String in was:
		left[w] = int(left.get(w, 0)) + 1
	var out: Array[String] = []
	for n: String in now:
		if int(left.get(n, 0)) > 0:
			left[n] = int(left[n]) - 1
		else:
			out.append("new: " + n)
	for w: String in left:
		if int(left[w]) > 0:
			out.append("gone: " + w)
	return out


func _run() -> void:
	OS.set_environment("REALM_NO_SHIPPED_CACHE", "1")
	var tmp := OS.get_user_data_dir().path_join("old_fences")
	DirAccess.make_dir_recursive_absolute(tmp)
	var cfg := {"seed": SEED, "home_land_seed": SEED, "home_land_rev": GROUND, "country_rev": COUNTRY}
	var old: LivingValley = await Lib.open(self, tmp, cfg)
	var got := said(old)
	_ok(int(old.session.get(&"country_rev")) == COUNTRY and int(old.session.get(&"home_land_rev")) == GROUND, "a journey of country %d on ground %d" % [COUNTRY, GROUND])
	await Lib.close(self, old)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("write="):
			var f := FileAccess.open(a.trim_prefix("write="), FileAccess.WRITE)
			f.store_string(JSON.stringify(got, " "))
			f.close()
			print("OLD_FENCES: written, %s" % [got.keys().map(func(k: String) -> String: return "%s %d" % [k, (got[k] as Array).size()])])
			quit(0)
			return
	var want: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIX)) if FileAccess.file_exists(FIX) else null
	_ok(want is Dictionary, "OF1 the fixture is there")
	if want is Dictionary:
		for k: String in got:
			var d := apart((want as Dictionary)[k], got[k])
			_ok(d.is_empty() and not (got[k] as Array).is_empty(), "OF1 %s: %d as they were, %d not %s" % [k, (got[k] as Array).size(), d.size(), str(d.slice(0, 5))])
	cfg["country_rev"] = RAILED
	var fresh: LivingValley = await Lib.open(self, tmp, cfg)
	var today := said(fresh)
	await Lib.close(self, fresh)
	for k2: String in ["runs", "pieces", "pens", "solid"]:
		_ok(not apart(got[k2], today[k2]).is_empty(), "OF2 planted: the rails change the %s (%d)" % [k2, apart(got[k2], today[k2]).size()])
	print("OLD_FENCES: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)

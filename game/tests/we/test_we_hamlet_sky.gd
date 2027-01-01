extends SceneTree
## Cloud WE: a hamlet answers the sky (docs/cloud/we/hamlet_sky.md), its parts by themselves.
##   HS1  a washing line comes apart into the line and what hangs on it, and nothing is lost of either
##   HS2  a grown house's windows are found, all in its outer walls, and a shut leaf covers its half of one
##   HS3  the sky turns: washing in for rain, boards to for a storm, each at its moment; over, all as it was; come upon in a
##        storm it stands so at once
##   HS4  the larger beasts have a roof in their pen, clear of walls, posts apart, and it is solid over whoever stands there
##   HS5  a storm: they walk under it, no step longer than a run; it passes: they come out again; a yard that wakes in it has them there
##   HS6  rain: nobody stands at a well, and who works goes on; dry: they are back; the same through the live sky
##   HS7  Belorgard: nobody at the well in rain or storm, by the table, and in dry weather there is
## WE_HAMLET_PLANT=deaf  PLANTED: nothing hears of the weather; HS3, HS5, HS6 must fail
## Run: godot --headless --path game --script res://tests/we/test_we_hamlet_sky.gd

const D := preload("res://world/region/region_design.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")

var checks := 0
var fails := 0
var deaf := OS.get_environment("WE_HAMLET_PLANT") == "deaf"


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Object = null
	var players: Array = []
	var culture_id := &"hearthfolk"

	func ground_y_at(x: float, z: float) -> float:
		var reg := region as FakeRegion
		return reg.design.sample_height(x, z) if reg != null and reg.design != null else 0.0


class FakeSession extends RefCounted:
	var chronicle: Object = null
	var weather_sim: WeatherClimateSim = null


class FakeValley extends Node:
	var session: Object = null
	var ai_director: AiDirector = null
	var local_slot := 0


class Viewer extends Node3D:
	var crouched := false
	var sprint := false
	var velocity := Vector3.ZERO
	var slot := 0
	var face_yaw := 0.0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if c else 1
	print("%s %s %s  [%s]" % ["PASS" if c else "FAIL", id, what, str(detail)])


func _run() -> void:
	_line()
	var wins := _windows()
	await _turns(wins)
	_belorgard()
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	for s: int in [1, 4]:
		var design := RegionDesign.new()
		design.setup(bel, s, D.make_plan(s, [], 0, {}), true)
		await _beasts(design, s)
		_well(design, s)
	for _i in 4:
		await process_frame
	var orph := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok("HS9", orph == 0, "no orphan nodes", orph)
	print("test_we_hamlet_sky: %d/%d" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _line() -> void:
	for sd in [1, 4]:
		var craft := Craft.new()
		craft.surfaces_only = true
		var pf: Dictionary = craft.build_prop(HamletSky.LINE, sd)
		var a: Array = (pf["surfaces"] as Array)[0][0]
		var two := HamletSky.split_washing(a)
		var whole := (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
		var stay := (two[0][Mesh.ARRAY_INDEX] as PackedInt32Array).size()
		var hung := (two[1][Mesh.ARRAY_INDEX] as PackedInt32Array).size() if not (two[1] as Array).is_empty() else 0
		var box := AABB()
		var v: PackedVector3Array = two[1][Mesh.ARRAY_VERTEX]
		for i in v.size():
			box = AABB(v[0], Vector3.ZERO) if i == 0 else box.expand(v[i])
		var stands := AABB()
		var sv: PackedVector3Array = two[0][Mesh.ARRAY_VERTEX]
		for i in sv.size():
			stands = AABB(sv[0], Vector3.ZERO) if i == 0 else stands.expand(sv[i])
		_ok("HS1", stay + hung == whole and hung > 200 and box.size.x > 4.5 and box.size.z < 0.1 and box.position.y > 0.4 and stands.size.x > 6.0 and stands.end.y > 1.9,
			"seed %d: the line and what hangs on it" % sd, "%d + %d of %d; cloth %s; the rest %s" % [stay, hung, whole, box, stands])


func _windows() -> Array:
	var out: Array = []
	for type: String in ["cottage", "croft", "longhouse", "tavern"]:
		var craft := Craft.new()
		craft.surfaces_only = true
		var pf: Dictionary = craft.build_structure(type, 3, {})
		if pf.is_empty() or not pf.has("surfaces"):
			print("note: no %s here" % type)
			continue
		var wins := HamletSky.learn("test|%s" % type, pf["surfaces"])
		var solid := AABB()
		var first := true
		for sf: Array in pf["surfaces"]:
			if bool(sf[1]):
				continue
			for p: Vector3 in (sf[0][Mesh.ARRAY_VERTEX] as PackedVector3Array):
				solid = AABB(p, Vector3.ZERO) if first else solid.expand(p)
				first = false
		var inside := 0
		for w: Array in wins:
			inside += 1 if solid.grow(0.1).has_point(w[0]) else 0
		_ok("HS2", wins.size() >= 2 and wins.size() <= 40 and inside == wins.size(), "%s: its windows" % type, "%d; the first %s" % [wins.size(), str(wins.slice(0, 4))])
		var sunk := 0.0                      # how far wall and frame stand out before a pane over its flower box, whose sprigs may show before the boards
		for w: Array in wins:
			var n: Vector3 = w[1]
			for sf: Array in pf["surfaces"]:
				for p: Vector3 in (sf[0][Mesh.ARRAY_VERTEX] as PackedVector3Array):
					var r := p - (w[0] as Vector3)
					var d := r.dot(n)
					if r.y > -0.1 and r.y < float(w[3]) * 0.5 and absf(r.dot(Vector3(-n.z, 0.0, n.x))) < float(w[2]) * 0.5 and d < 0.4:
						sunk = maxf(sunk, d)
		_ok("HS2", sunk < float(HamletSky.rules()["shutter_off_m"]), "%s: nothing of the frame stands through a board" % type, "%.3f m" % sunk)
		out = wins if wins.size() > out.size() else out
	if not out.is_empty():
		var w: Array = out[0]
		var l := HamletSky.leaf_at(w, 0, 1.0)
		var r := HamletSky.leaf_at(w, 1, 1.0)
		var tip := l * Vector3(1.0, 0.0, 0.0)
		var tip2 := r * Vector3(1.0, 0.0, 0.0)
		var open := HamletSky.leaf_at(w, 0, 0.01) * Vector3(1.0, 0.0, 0.0)
		_ok("HS2", tip.distance_to(tip2) < 0.02 and absf((tip - (w[0] as Vector3)).dot(w[1])) < 0.2 and (open - tip).dot(w[1]) > 0.1 and l.basis.determinant() > 0.0 and r.basis.determinant() > 0.0,
			"shut, the leaves meet before the middle; they swing on the outside", [tip, tip2, open, w[0], w[1]])
	return out


func _turns(wins: Array) -> void:
	var site := Node3D.new()
	site.name = "Site_test"
	var wash := MeshInstance3D.new()
	wash.name = HamletSky.WASHING
	site.add_child(wash)
	HamletSky.mark(site, wins)
	root.add_child(site)
	var hs := HamletSky.new()
	root.add_child(hs)
	hs.turn(&"", true)
	var c0 := hs.counts()
	if not deaf:
		hs.turn(&"wet")
	for _i in 30 * 30:
		hs.tick(1.0 / 30.0)
	var c1 := hs.counts()
	_ok("HS3", c0["washing"] == 1 and c0["boards"] == 0 and c1["washing"] == 0 and c1["boards"] == 0, "rain: the washing is in, the shutters stand open", [c0, c1])
	if not deaf:
		hs.turn(&"hard")
	var some := 0
	for i in 30 * 45:
		hs.tick(1.0 / 30.0)
		if i == 30 * 15:
			some = int(hs.counts()["boards"])
	var c2 := hs.counts()
	_ok("HS3", some > 0 and some < int(c2["boards"]) and int(c2["boards"]) >= int(c2["windows"]) and int(c2["windows"]) > 0, "a storm: one after another they are shut", [some, c2])
	hs.turn(&"")
	for _i in 30 * 45:
		hs.tick(1.0 / 30.0)
	var c3 := hs.counts()
	_ok("HS3", c3["washing"] == 1 and c3["boards"] == 0 and site.get_node_or_null(^"Shutters") == null or site.get_node(^"Shutters").is_queued_for_deletion(), "it passes: all as it was", c3)
	hs.free()
	var late := HamletSky.new()
	root.add_child(late)
	late.turn(&"" if deaf else &"hard", true)
	var c4 := late.counts()
	_ok("HS3", c4["washing"] == 0 and int(c4["boards"]) == int(c4["windows"]) and int(c4["windows"]) > 0, "come upon in a storm it stands so", c4)
	late.free()
	site.free()
	await process_frame


func _beasts(design: RegionDesign, s: int) -> void:
	var reg := FakeRegion.new()
	reg.design = design
	var w := FakeWorld.new()
	w.region = reg
	root.add_child(w)
	var roofs := 0
	var herds := 0
	var bad: Array = []
	var walked := false
	for rec: Dictionary in design.settlement_recs:
		var clock := ValleyClock.new()
		clock.set_fixed_minute(720.0) if clock.has_method(&"set_fixed_minute") else clock.set_minute(720.0)
		var sa := SettlementAnimals.new()
		root.add_child(sa)
		sa.setup(w, clock, design, {"visuals": true})
		var c: Vector2 = rec["pos"]
		var eye := Vector3(c.x, design.sample_height(c.x, c.y), c.y)
		var th := [{"pos": eye, "gait": "walk"}]
		for _i in 40:
			sa.tick(0.05, th)
			OS.delay_msec(4)
		var y: YardAnimals = null
		for y1: YardAnimals in sa.yards():
			if y1.settlement == String(rec["id"]):
				y = y1
		if y == null:
			sa.teardown()
			root.remove_child(sa)
			sa.free()
			continue
		var ctx := SettlementAnimals.clear_of(rec)
		var kinds := {}
		for b: YardAnimals.Beast in y.beasts:
			if (HamletSky.rules().get("byre", {}) as Dictionary).has(b.species):
				kinds["%s %s" % [b.species, b.home]] = true
		herds += kinds.size()
		roofs += y.byres.size()
		await physics_frame
		await physics_frame
		for r: Dictionary in y.byres:
			var at: Array = r["at"]
			for q: Vector2 in HamletSky.byre_posts(r["b"]):
				var p := (at[0] as Vector2) + q.rotated(-float(at[1]))
				if SettlementAnimals.blocked(ctx, p):
					bad.append("%s post %s" % [rec["id"], p])
			var up := Vector3((at[0] as Vector2).x, float(r["y"]) + 1.0, (at[0] as Vector2).y)
			if root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(up, up + Vector3.UP * 4.0, 1)).is_empty():
				bad.append("%s no roof over %s" % [rec["id"], up])
			if ((r["node"] as Node).get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D)).is_empty():
				bad.append("%s not drawn" % rec["id"])
		if not walked and y.byres.size() >= 2:
			walked = true
			await _storm(y, sa, th, s)
		sa.teardown()
		root.remove_child(sa)
		sa.free()
	_ok("HS4", bad.is_empty() and roofs > 0 and float(roofs) >= float(herds) * 0.6, "seed %d: a roof in the pens of the larger beasts" % s, "%d roofs for %d herds; wrong %s" % [roofs, herds, str(bad.slice(0, 4))])
	_ok("HS5", walked, "seed %d: a storm walked through" % s)
	root.remove_child(w)
	w.free()


func _under(y: YardAnimals) -> Array:
	var n := 0
	var of := 0
	for b: YardAnimals.Beast in y.beasts:
		if y._stalls.has(b.id):
			of += 1
			n += 1 if y.under_roof(b) else 0
	return [n, of]


func _storm(y: YardAnimals, sa: SettlementAnimals, _th: Array, s: int) -> void:
	# Who looks on stands clear of them all and has them all in sight: what is farther off than a yard is drawn (110 m) stands still, unseen,
	# and a village is broader than the hamlet this was written for: 40 m from the first beast, three stood 125 m away and never went in.
	var eye := Vector2.INF
	for ring in range(0, 24):
		for k in 24:
			var q := y.beasts[0].pos + Vector2.from_angle(TAU * float(k) / 24.0) * float(ring) * 5.0
			var ds := y.beasts.map(func(b: YardAnimals.Beast) -> float: return b.pos.distance_to(q))
			if eye == Vector2.INF and float(ds.min()) >= 20.0 and float(ds.max()) <= 95.0:
				eye = q
	_ok("HS5", eye != Vector2.INF, "seed %d: there is a place that has the whole yard in sight" % s, eye)
	if eye == Vector2.INF:
		return
	var far := [{"pos": Vector3(eye.x, 0.0, eye.y), "gait": "walk"}]
	for _i in 200:
		sa.tick(0.05, far)
	var before := _under(y)
	if not deaf:
		y.sheltering = true
	var fast := 0.0
	var was := {}
	for _i in 20 * 180:
		sa.tick(0.05, far)
		for b: YardAnimals.Beast in y.beasts:
			if was.has(b.id):
				fast = maxf(fast, (was[b.id] as Vector2).distance_to(b.pos) * 20.0)
			was[b.id] = b.pos
	var in_it := _under(y)
	y.sheltering = false
	for _i in 20 * 180:
		sa.tick(0.05, far)
	var after := _under(y)
	_ok("HS5", int(before[0]) < int(in_it[0]) and int(in_it[0]) >= int(in_it[1]) - 1 and fast < 4.0 and fast > 0.1 and int(after[0]) <= int(in_it[1]) / 2,
		"seed %d: they go in under it on their own feet, and come out" % s, "%s, in the storm %s, after %s, fastest %.2f m/s" % [before, in_it, after, fast])
	y._lived = 0.0
	y.sheltering = not deaf
	sa.tick(0.05, far)
	_ok("HS5", _under(y)[0] == _under(y)[1], "seed %d: a yard that wakes in it has them there" % s, _under(y))


func _at_well(sc: SettlementCrowd, minute: float) -> Array:
	var out: Array = []
	for r: Dictionary in sc.roster_at(minute):
		var a := sc.agent(r["key"])
		if r["phase"] == SettlementCrowd.PH_AT and bool((a.spots[a.entry] as Dictionary).get("well", false)):
			out.append(r["key"])
	return out


func _well(design: RegionDesign, s: int) -> void:
	var n_wells := 0
	for rec: Dictionary in design.settlement_recs:
		if (rec.get("centre_pieces", []) as Array).any(func(p: Dictionary) -> bool: return String(p["type"]) in SettlementCrowd.WELLS):
			n_wells += 1
			if _well_of(design, rec, s):
				return
	_ok("HS6", n_wells == 0, "seed %d: some hour somebody stands at a well" % s, "%d wells" % n_wells)


## False when nobody ever stands at this one.
func _well_of(design: RegionDesign, rec: Dictionary, s: int) -> bool:
	var c: Vector2 = rec["pos"]
	var reg := FakeRegion.new()
	reg.design = design
	var w := FakeWorld.new()
	w.region = reg
	root.add_child(w)
	var eye := Viewer.new()
	w.add_child(eye)
	w.players = [eye]
	eye.position = Vector3(c.x + 3.0, design.sample_height(c.x + 3.0, c.y), c.y + 3.0)
	var vale := FakeValley.new()
	var ses := FakeSession.new()
	ses.weather_sim = WeatherClimateSim.new()
	ses.weather_sim.weather_state = "clear"
	vale.session = ses
	root.add_child(vale)
	var d := AiDirector.new()
	root.add_child(d)
	d.setup(vale, w, {"world_seed": 1, "visuals": false, "threaded_rigs": false, "fixed_minute": 660.0,
		"ai_residents": false, "ai_traffic": false, "ai_wildlife": false, "ai_yard": false, "ai_settlement_animals": false})
	for _i in 40:
		d.tick(0.05)
	var sc := d.settlements
	var best := 0
	var hour := 0.0
	for h in range(6, 20):
		var n := _at_well(sc, float(h) * 60.0 + 59.0).size()
		if n > best:
			best = n
			hour = float(h) * 60.0 + 59.0
	if best == 0:
		d.teardown()
		for n0: Node in [d, w, vale]:
			root.remove_child(n0)
			n0.free()
		return false
	var out_dry := sc.roster_at(hour).filter(func(r: Dictionary) -> bool: return r["phase"] != "indoors").size()
	ses.weather_sim.weather_state = "rain"
	ses.weather_sim.precipitation_bps = 6200
	if not deaf:
		for _i in 20:
			d.tick(0.05)
	var worst := 0
	var workers := 0
	for h in range(6, 20):
		var m := float(h) * 60.0 + 59.0
		if posmod(int(m - 660.0), 1440) < 120:
			continue                        # the turn is still walked
		worst = maxi(worst, _at_well(sc, m).size())
		workers = maxi(workers, sc.roster_at(m).filter(func(r: Dictionary) -> bool: return r["phase"] != "indoors").size())
	_ok("HS6", best > 0 and worst == 0 and workers > 0 and sc.sky_asks == &"pour", "seed %d: rain: nobody at the well, and who works goes on" % s, "dry %d at the well at %d:59, %d out; in the rain %d at most, %d out; %s" % [best, int(hour / 60.0), out_dry, worst, workers, sc.sky_asks])
	ses.weather_sim.weather_state = "clear"
	ses.weather_sim.precipitation_bps = 0
	for _i in 20:
		d.tick(0.05)
	_ok("HS6", _at_well(sc, hour).size() == best, "seed %d: it is dry again: they are back" % s, _at_well(sc, hour).size())
	d.teardown()
	for n: Node in [d, w, vale]:
		root.remove_child(n)
		n.free()
	return true


func _belorgard() -> void:
	var t := ResidentScheduleTable.new()
	if t.people.is_empty():
		t.call(&"load_data") if t.has_method(&"load_data") else null
	var res := {}
	for sky: String in ["", "weather_wet", "weather_hard"]:
		t.sky_turned([] if sky == "" else [sky], 0, true)
		var n := {}
		for m in range(0, 1440, 10):
			for p: Dictionary in t.people:
				var a := t.at_person(p, m, false)
				if String(a.get("zone", "")) == "well":
					n["%s %s" % [p["key"], a["activity"]]] = int(n.get("%s %s" % [p["key"], a["activity"]], 0)) + 10
		res[sky] = n
	_ok("HS7", not (res[""] as Dictionary).is_empty() and (res["weather_wet"] as Dictionary).is_empty() and (res["weather_hard"] as Dictionary).is_empty(),
		"Belorgard: people at the well when it is dry, nobody when it rains", res)

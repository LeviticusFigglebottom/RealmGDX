extends SceneTree
## The dens' grown beasts are live foes where the body has them (BeastLairs), on level ground by themselves. Headless.
##   BL1  from a hundred metres nobody is live; near by all are who are at home by the hour, and only they; the young never
##   BL2  they go about the day BeastLife gives them, where the body has them, until they notice him
##   BL3  each that falls is one fewer in the den, told once; the body does not change before his eyes meanwhile
##   BL4  "go in after them" rouses every one; "drive them off" leaves none live, and the runners are gone at the end of a way
##   BL5  he goes and comes back: they are no more than the den has left
##   BL7  a week later, in another season, the den is what it has become meanwhile: more grown ones, no young in the snow
##   BL6  planted: a den with nobody at home has no lair; a dead one counted twice is seen
## Run: godot --headless --path game --script res://world/wild/beasts/tests/test_beast_lairs.gd

var _ok_n := 0
var _bad := 0


class FakeRegion extends RefCounted:
	var design: RegionDesign = RegionDesign.new()


class FakeWorld extends Node3D:
	var region: Variant = null
	var wild_monsters: WildMonsters = null
	var world_bounds := Rect2(-3000, -3000, 6000, 6000)
	func ground_y_at(_x: float, _z: float) -> float:
		return 2.0
	func is_walkable(_p: Vector3) -> bool:
		return true


class FakePlaces extends ValleyPlaces:
	var left := 6
	var fell := 0
	var season := "summer"
	func body_state(id: String, _lv: Node) -> Dictionary:
		var k := dens.held(id)
		return {"state": "intact", "marks": k if not k.is_empty() else {"did": {}, "cleared": left < 1, "n": left}, "facts": {"season": season}}
	func beast_fell(_lv: Node, _id: String) -> void:
		fell += 1
		left -= 1


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, more := "") -> void:
	_ok_n += 1 if ok else 0
	_bad += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, "  [" + more + "]" if more != "" else ""])


func _up(vp: FakePlaces, id: String, at: Vector3, hour: float) -> void:
	for _i in 400:
		vp.bodies.tend([at] as Array[Vector3], hour, 0.0)
		if vp.bodies.is_up(id) and vp.bodies._busy.is_empty():
			return
		await create_timer(0.02).timeout


func _run() -> void:
	PoiBody.warm()
	BeastPlaces.groups()
	var w := FakeWorld.new()
	w.region = FakeRegion.new()
	root.add_child(w)
	var wm := WildMonsters.new()
	w.add_child(wm)
	wm.setup(w, {"world_seed": 7, "visuals": false})
	w.wild_monsters = wm
	for row: Array in [["snow_wolf_den", "wolf_den", 10.0], ["sounder_thicket", "monster_lair", 10.0], ["carrion_kennels", "bone_pit", 6.0]]:
		await _den(w, wm, String(row[0]), String(row[1]), float(row[2]))
	if _ok_n + _bad != 21:                                   # an error breaks a den off without a word: seven of each
		_bad += 1
		print("FAIL BL0 every den was walked to its end  [%d of 21 were asked]" % (_ok_n + _bad - 1))
	print("BEAST LAIRS: %s (%d passed, %d failed)" % ["PASS" if _bad == 0 else "FAIL", _ok_n, _bad])
	w.free()
	quit(0 if _bad == 0 else 1)


func _den(w: FakeWorld, wm: WildMonsters, id: String, kind: String, hour: float) -> void:
	var vp := FakePlaces.new()
	vp.bodies = PoiBodyStand.new()
	w.add_child(vp.bodies)
	vp.bodies.setup(w, WildPlaces.Terrain.new(), 7, false)
	vp.bodies.state_of = vp.body_state.bind(null)
	var at := Vector3(300.0, 2.0, 300.0)
	vp.bodies.set_rows([{"id": id, "poi": kind, "pos": at, "nest": true}])
	await _up(vp, id, at, hour)
	var form: Dictionary = vp.bodies.made_of(id).get("form", {})
	var fighters := BeastLairs.fighters(form)
	vp.dens.tick(null, vp, at + Vector3(100, 0, 0), hour, "summer")
	var far_live := vp.dens.is_live(id)
	vp.dens.tick(null, vp, at + Vector3(50, 0, 0), hour, "summer")
	var here := BeastLife.now(kind, form, hour, BeastLairs.HOUR_S, "summer", 0.0)
	var home := fighters.filter(func(i: int) -> bool: return bool(here[i]["shown"]))
	var lair: WildBestiary = wm.lairs.get(BeastLairs.lair_id(id))
	_gate("BL1 " + kind, not far_live and lair != null and lair.alive_count() == home.size() and home.size() == vp.left, "live near by, all who are at home, none from afar", "%d live, %d at home of %d grown" % [lair.alive_count() if lair != null else -1, home.size(), fighters.size()])
	if lair == null:
		return
	var off := 0.0
	var node := vp.bodies.node_of(id)
	for rec: Dictionary in lair.occupants:
		lair._live(rec)
		var q: Vector3 = node.global_transform * ((here[home[int(rec.uid) - 1]]["at"] as Vector3) + (form["off"] as Vector3))
		off = maxf(off, lair.cell_to_world(rec.cell).distance_to(q))
	_gate("BL2 " + kind, off < 0.2, "they stand where the body has them", "%.2f m off at most" % off)
	var sig := PoiBodyStand._sig(vp.bodies.spec_for(id))
	var one: Dictionary = lair.occupants[0]
	for _i in 60:
		if bool(one.alive):
			lair._damage_occupant(one, 60.0, "slash", 0, Vector3.FORWARD, 0, "test")
	vp.dens.tick(null, vp, at, hour, "summer")
	vp.dens.tick(null, vp, at, hour, "summer")
	_gate("BL3 " + kind, not bool(one.alive) and vp.fell == 1 and vp.left == 5 and PoiBodyStand._sig(vp.bodies.spec_for(id)) == sig, "one that falls is one fewer, told once; the body stays as it is", "%d told" % vp.fell)
	var up := vp.dens.rouse(id) and lair.occupants.all(func(r: Dictionary) -> bool: return bool(r.awake) or not bool(r.alive))
	vp.dens.tick(null, vp, at + Vector3(200, 0, 0), hour, "summer")
	var let_go := not vp.dens.is_live(id) and not wm.lairs.has(BeastLairs.lair_id(id))
	await _up(vp, id, at, hour)
	vp.dens.tick(null, vp, at, hour, "summer")
	var back := (wm.lairs[BeastLairs.lair_id(id)] as WildBestiary).alive_count() if vp.dens.is_live(id) else -1
	_gate("BL5 " + kind, up and let_go and back == 5, "gone and come back: as many as the den has left", "%d of 5" % back)
	vp.dens.drive(vp, id)
	form = vp.bodies.made_of(id)["form"]
	var gone := true
	var steps := true
	var was: Array[Dictionary] = []
	for s in 40:
		var now := BeastLife.now(kind, form, hour, BeastLairs.HOUR_S, "summer", 0.0)
		for e in now:
			BeastLife.run_off(e, form["paths"], float(s) * 0.25)
		for i in was.size():
			if bool(was[i]["shown"]) and bool(now[i]["shown"]):
				steps = steps and (was[i]["at"] as Vector3).distance_to(now[i]["at"]) < BeastLife.RUN_MPS * 0.25 + 0.05
		was = now
	var left := BeastLairs.fighters(form)                    # the form is another since the losses
	for i in left:
		gone = gone and not bool(was[i]["shown"])
	vp.dens.tick(null, vp, at, hour, "summer")
	_gate("BL4 " + kind, up and not vp.dens.is_live(id) and gone and not left.is_empty() and steps, "roused all at once; driven off they run, and are gone")
	# he is away a week and more: it is winter, two have grown up and the rest have come back
	vp.dens.tick(null, vp, at + Vector3(200, 0, 0), hour, "summer")
	vp.bodies.tend([at + Vector3(900, 0, 0)] as Array[Vector3], hour, 0.0)
	vp.left = 7
	vp.season = "winter"
	await _up(vp, id, at, hour)
	vp.dens.tick(null, vp, at, hour, "winter")
	form = vp.bodies.made_of(id)["form"]
	var winter := BeastLife.now(kind, form, hour, BeastLairs.HOUR_S, "winter", 0.0)
	var young := [0, 0]                                      # there in winter; there in summer
	for i in winter.size():
		if String(form["beasts"][i]["role"]) == "young":
			young[0] += 1 if bool(winter[i]["shown"]) else 0
			young[1] += 1 if bool(BeastLife.now(kind, form, hour, BeastLairs.HOUR_S, "summer", 0.0)[i]["shown"]) else 0
	var many := (wm.lairs[BeastLairs.lair_id(id)] as WildBestiary).alive_count() if vp.dens.is_live(id) else -1
	_gate("BL7 " + kind, many == vp.left and young[0] == 0 and (young[1] > 0 or kind == "bone_pit"), "a week later it is what it has become: more of them, no young in the snow (planted: summer has them)", "%d live, young %s" % [many, str(young)])
	vp.dens.tick(null, vp, at + Vector3(200, 0, 0), hour, "summer")
	vp.left = 0
	await _up(vp, id, at, hour)
	vp.dens.tick(null, vp, at, hour, "summer")
	_gate("BL6 " + kind, not vp.dens.is_live(id), "an empty den has nobody (planted)")
	vp.bodies.free()

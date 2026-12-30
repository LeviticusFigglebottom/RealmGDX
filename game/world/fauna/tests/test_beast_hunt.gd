extends SceneTree
## Gates for hunting the wild herds (BeastHunt over ForageHunt), each with the fault that must make it fail:
##   1 an arrow through a beast's body hits it, one over its back or behind it does not, and the wrong body is never hurt;
##   2 one clean stroke gives everything; more wounds cost meat, then the hide; fire the hide at once; a half grown one half;
##   3 the fallen beast is out of the herd, lies where it fell, is dressed once, only from near by;
##   4 a badly hurt beast runs, bleeds and falls later; one lightly hurt lives;
##   5 the herd remembers: a hunted land breaks sooner, a land hunted hard is thinner, and both mend with the days;
##   6 all of it holds through a save; an old save without it loads; a rotten row is left out and the rest kept;
##   8 a blow that does not kill throws the body over away from it, and it is upright again within the second;
##   7 with nothing hurt and nothing dead the hunt adds no beast, no state and next to no time to a frame.
## godot --headless --path game --script res://world/fauna/tests/test_beast_hunt.gd

var fails := 0
var passed := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if c:
		passed += 1
	else:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	await _world()
	print("BEAST HUNT: %s (%d passed, %d failed)" % ["PASS" if fails == 0 else "FAILED", passed, fails])
	quit(0 if fails == 0 else 1)


func _fresh() -> ForageHunt:
	return ForageHunt.new(SgData.new(), 7)


static func _qty(drops: Array, id: String) -> int:
	for d: Dictionary in drops:
		if String(d.item_id) == id:
			return int(d.qty)
	return 0


func _killed(fh: ForageHunt, key: String, wounds: int, burnt := false, s := 1.0, day := 10) -> Dictionary:
	var id := fh.beast_down(key, Vector3(5, 0, 5), {"kind": "red_deer", "game": "red_deer", "creature": "stag", "wounds": wounds, "burnt": burnt, "s": s, "day": day, "land": "0,0"})
	return fh.dress_down(id, 0, Vector3(6, 0, 5))


func _rules() -> void:
	var fh := _fresh()
	var one := _killed(fh, "1:0", 1)
	var two := _killed(fh, "1:1", 2)
	var three := _killed(fh, "1:2", 3)
	var fire := _killed(fh, "1:3", 1, true)
	var kid := _killed(fh, "1:4", 1, false, 0.5)
	var meat := func(r: Dictionary) -> int: return _qty(r.drops, "meat.game")
	var hide := func(r: Dictionary) -> int: return _qty(r.drops, "hide.raw")
	_ok(bool(one.clean) and int(hide.call(one)) == 1 and int(meat.call(one)) == int(ForageHunt.GAME_PROFILES.red_deer.meat_qty), "one stroke: all the meat and the hide whole (%s)" % [one.drops])
	_ok(not bool(two.clean) and int(meat.call(two)) < int(meat.call(one)) and int(hide.call(two)) == 1, "two strokes: less meat, the hide still good")
	_ok(int(meat.call(three)) < int(meat.call(two)) and int(hide.call(three)) == 0 and String(three.hide) == "torn", "three: the hide is torn")
	_ok(int(hide.call(fire)) == 0 and String(fire.hide) == "burnt" and int(meat.call(fire)) == int(meat.call(one)), "fire: the hide burnt, the meat good")
	_ok(int(meat.call(kid)) < int(meat.call(one)) and int(meat.call(kid)) >= 1, "half grown: about half")
	for r: Dictionary in [one, two, three, fire, kid]:
		for d: Dictionary in r.drops:
			if int(d.qty) < 1:
				_ok(false, "no drop of nought")
	var id := fh.beast_down("2:0", Vector3(50, 0, 50), {"kind": "hare", "game": "hare", "day": 10, "land": "0,0"})
	_ok(not bool(fh.dress_down(id, 0, Vector3(56, 0, 50)).ok), "not from six metres off")
	_ok(bool(fh.dress_down(id, 0, Vector3(51, 0, 50)).ok) and not bool(fh.dress_down(id, 0, Vector3(51, 0, 50)).ok), "dressed once and no more")
	_ok(not bool(fh.dress_down(999, 0, Vector3.ZERO).ok), "nothing where nothing lies")
	# 5 the memory
	var n0 := fh.hunted_now("0,0", 10)
	_ok(is_equal_approx(n0, 6.0) and fh.hunted_now("1,0", 10) == 0.0, "six kills remembered in their land, none next door (%.1f)" % n0)
	_ok(fh.hunted_now("0,0", 20) < n0 and fh.hunted_now("0,0", 60) == 0.0, "and forgotten with the days")
	_ok(fh.is_fallen("1:0", 10) and not fh.is_fallen("1:0", 10 + ForageHunt.REGROW_DAYS) and not fh.is_fallen("9:9", 10), "another stands in its place after %d days" % ForageHunt.REGROW_DAYS)
	# 6 the save
	var d := fh.to_dict()
	var text := JSON.stringify(d)
	var back := ForageHunt.from_dict(JSON.parse_string(text), SgData.new())
	_ok(bool(back.ok), "the save loads (%s)" % String(back.get("error", "")))
	if bool(back.ok):
		var k: ForageHunt = back.kernel
		_ok(JSON.stringify(k.to_dict()) == text, "and says the same again")
		_ok(k.down.size() == fh.down.size() and k.is_fallen("1:0", 10) and is_equal_approx(k.hunted_now("0,0", 10), n0), "the dead, the gone and the memory are all there")
		_ok(not bool(k.dress_down(id, 0, Vector3(51, 0, 50)).ok), "a dressed beast stays dressed")
		var nid := k.beast_down("3:0", Vector3.ZERO, {"kind": "hare", "game": "hare", "day": 10, "land": "0,0"})
		_ok(not fh.down.has(nid), "a new carcass takes no old one's number")
	var old: Dictionary = JSON.parse_string(text)
	for key: String in ["down", "fallen", "hunted"]:
		old.erase(key)
	var ob := ForageHunt.from_dict(old, SgData.new())
	_ok(bool(ob.ok) and (ob.kernel as ForageHunt).down.is_empty(), "a save from before the hunt loads")
	var bad: Dictionary = JSON.parse_string(text)
	(bad.down as Dictionary)["77"] = {"pos": ["x", 1, 2], "game": "hare"}
	(bad.down as Dictionary)["78"] = "rubbish"
	(bad.fallen as Dictionary)["zz"] = "never"
	(bad.hunted as Dictionary)["0,9"] = [1]
	var bb := ForageHunt.from_dict(bad, SgData.new())
	_ok(bool(bb.ok) and (bb.kernel as ForageHunt).down.size() == fh.down.size() and not (bb.kernel as ForageHunt).fallen.has("zz") and not (bb.kernel as ForageHunt).hunted.has("0,9"), "rotten rows are left out, the rest is kept")
	fh.tidy(10 + ForageHunt.REGROW_DAYS)
	_ok(fh.down.is_empty() and fh.fallen.is_empty(), "time clears the dead away")
	for i in ForageHunt.DOWN_MAX + 20:
		fh.beast_down("m:%d" % i, Vector3.ZERO, {"kind": "hare", "game": "hare", "day": 30, "land": "5,5"})
	_ok(fh.down.size() == ForageHunt.DOWN_MAX, "and the list never grows beyond %d" % ForageHunt.DOWN_MAX)
	# every ground kind of the land is either game or named as none
	var kinds: Dictionary = (DataRoot.load_json("themes/fantasy/lands/fauna.json") as Dictionary).kinds
	var none := PackedStringArray()
	for k2: String in kinds:
		if String(kinds[k2].get("class", "")) == "ground" and BeastHunt.profile(k2).is_empty():
			none.append(k2)
	print("no game: ", ", ".join(none))
	_ok(not none.has("red_deer") and not none.has("hare") and not none.has("wild_horse"), "the herds are game")


# ------------------------------------------------------------------ in the land

func _world() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	if rg == null or rg.look == null:
		_ok(false, "region opened")
		return
	var d := rg.design
	var fauna := RegionFauna.new()
	fauna.setup(d, rg.look, rg.seed_val)
	var view := RegionFaunaView.new()
	root.add_child(view)
	view.setup(fauna, {"visuals": false, "threaded": false, "ground_fn": func(x: float, z: float) -> float: return d.sample_height(x, z), "hour_fn": func() -> float: return 12.0})
	var fh := _fresh()
	var today := [10]
	var hunt := BeastHunt.new()
	root.add_child(hunt)
	hunt.setup(view, null, func(_make: bool) -> ForageHunt: return fh, func() -> int: return today[0])
	var g := _herd(fauna, d)
	_ok(not g.is_empty(), "a herd of deer to hunt")
	if g.is_empty():
		return
	var c: Vector2 = g["c"]
	var eye := Vector3(c.x + 60.0, d.sample_height(c.x + 60.0, c.y), c.y)
	for f in 40:
		view.tick(1.0 / 30.0, [{"pos": eye, "gait": "sneak"}])
	var got := hunt.beasts_near(Vector3(c.x - 12, 0, c.y), Vector3(c.x + 12, 0, c.y), 12.0).filter(func(b: Dictionary) -> bool: return int((b.g as Dictionary)["id"]) == int(g["id"]))
	_ok(got.size() == (g["m"] as Array).size(), "every one of the herd is there to be met (%d of %d)" % [got.size(), (g["m"] as Array).size()])
	if got.is_empty():
		return
	# 1 the arrow
	var b: Dictionary = got[0]
	var f := Vector3(sin(float(b.face)), 0, cos(float(b.face)))
	var side := Vector3(f.z, 0, -f.x)
	var mid := (b.at as Vector3) + Vector3(0, (b.size as Vector2).y * 0.62, 0)
	var shot := func(at: Vector3) -> Dictionary: return hunt.projectile_sweep(at - side * 1.0, at + side * 1.0)
	var hit: Dictionary = shot.call(mid)
	_ok(String(hit.get("target_id", "")) == "beast:" + String(b.key), "an arrow through its ribs meets it")
	_ok((shot.call(mid + Vector3(0, (b.size as Vector2).y * 0.6, 0)) as Dictionary).is_empty(), "one over its back does not")
	_ok(bool((shot.call(mid + f * (b.size as Vector2).x * 0.3) as Dictionary).get("is_headshot", false)) and not bool((shot.call(mid - f * (b.size as Vector2).x * 0.3) as Dictionary).get("is_headshot", false)), "before the middle it is a good shot, behind it a poor one")
	# 1b a missile that goes close by sends them off, but only when it is past; one high over them, and a mere look along the line, does not
	var gone := func(up: float, real: bool) -> Array:
		var id := int(g["id"])
		var was: Dictionary = view.herd_state(id).duplicate(true)
		var at := mid + Vector3(0, up, 0)
		hunt.projectile_sweep(at - side * 1.0, at + side * 1.0, RefCounted.new() if real else null)
		hunt.tick(0.1)
		var soon := bool(view.herd_state(id).moving)
		hunt.tick(0.3)
		var then := bool(view.herd_state(id).moving)
		view._herds[id] = was
		return [soon, then]
	var over := (b.size as Vector2).y * 0.6 + 0.3
	_ok(gone.call(over, true) == [false, true], "an arrow that goes close over it is heard, and they run when it is past")
	_ok(gone.call(BeastHunt.WHIRR_M + 1.5, true) == [false, false] and gone.call(over, false) == [false, false], "one high over them is not, nor is a look along the line")
	hunt.register_projectile_hit({"position": mid, "target_id": "somebody else", "damage": 999.0, "dir": side})
	_ok(fh.down.is_empty() and hunt._hurt.is_empty(), "an arrow meant for another hurts no beast")
	# 3 one clean arrow
	var r := hunt.register_projectile_hit({"position": hit.position, "target_id": hit.target_id, "damage": 200.0, "dir": side, "variant": "arrow"})
	_ok(bool(r.hit) and bool(r.defeated) and bool(r.clean) and fh.down.size() == 1, "it falls at one clean arrow")
	_ok(hunt._find(String(b.key)).is_empty() and hunt.is_fallen(String(b.key)), "and is gone from the herd")
	_ok((shot.call(mid) as Dictionary).get("target_id", "") != hit.target_id, "a dead one is not hit again")
	var at: Vector3 = fh.down.values()[0].pos
	_ok(absf(at.y - d.sample_height(at.x, at.z)) < 0.2, "it lies on the ground")
	_ok(float(hunt._bloody.get(int(fh.down.keys()[0]), 0.0)) > 0.9, "in its blood")
	_ok(hunt.candidates(at + Vector3(1, 0, 0)).size() == 1 and hunt.candidates(at + Vector3(6, 0, 0)).is_empty(), "to be dressed from beside it")
	var res := hunt.dress(int(fh.down.keys()[0]), 0, null, at + Vector3(1, 0, 0))
	_ok(bool(res.ok) and String(res.text) != "" and hunt.candidates(at + Vector3(1, 0, 0)).is_empty(), "dressed: %s" % res.text)
	_ok(bool(view.herd_state(int(g["id"])).get("moving", false)), "the rest of them run")
	# 4 the wounded
	for f2 in 300:
		view.tick(1.0 / 30.0, [{"pos": eye, "gait": "sneak"}])
	var left := hunt.beasts_near(Vector3(eye.x - 100, 0, eye.z), Vector3(eye.x + 100, 0, eye.z), 90.0)
	_ok(not left.is_empty(), "others stand about")
	if not left.is_empty():
		var w: Dictionary = left[0]
		var life := float(BeastHunt.profile(String(w.kind)).hp) * maxf(0.35, float(w.s) * float(w.s))
		w.aware = true
		hunt.strike(w, life * 0.15, side, 0, "arrow")
		# 8 the blow goes through its body: over away from the arrow at once, upright again and forgotten within the second
		var row: Dictionary = ((w.g as Dictionary)["m"] as Array)[int(w.i)]
		_ok(row.has("jolt"), "a beast struck and not killed is thrown by the blow")
		var red := float(row.get("blood", 0.0))
		_ok(red > 0.18 and red < 0.6 and hunt.get_node_or_null(^"Blood") != null, "and its hide is bloody (%.2f)" % red)
		hunt._bleed(w, {"max": 10.0}, 5.0, side, "fire", false)
		_ok(is_equal_approx(float(row.get("blood", 0.0)), red), "fire opens no hide")
		var worst := 0.0
		var early := 0.0
		var copy := row.duplicate(true)
		for f8 in 60:
			if not copy.has("jolt"):
				break
			var up := BeastHunt.jolt(copy, 1.0 / 60.0) * Vector3.UP
			worst = maxf(worst, up.dot(side))
			if f8 == 6:
				early = up.dot(side)
		_ok(worst > 0.15 and worst < 0.3 and early > worst * 0.8 and not copy.has("jolt"), "over away from the arrow within a tenth of a second (%.2f), and back on its feet" % worst)
		var herd: Dictionary = w.g
		var kd: Dictionary = fauna.kinds[String(herd["kind"])]
		var body := CreatureCrowd.make("T", String(kd["creature"]), [], 32)
		body.set_meta(&"creature", String(kd["creature"]))
		var plays: Array = (herd["m"] as Array).map(func(_m: Dictionary) -> CreatureCrowd.Play: return CreatureCrowd.Play.new())
		for f9 in 40:
			body.begin()
			view._draw_herd(herd, kd, body, plays, 0, Color.WHITE, 0.75, 1.0 / 30.0, 20.0)
			body.finish()
		body.free()
		_ok(not row.has("jolt"), "the herd's drawing spends it")
		_ok((plays[int(w.i)] as CreatureCrowd.Play).blood == red and (plays[(int(w.i) + 1) % plays.size()] as CreatureCrowd.Play).blood == 0.0, "and shows the blood on it and on no other")
		for f3 in 600:
			hunt.tick(1.0 / 30.0)
		_ok(not hunt.is_fallen(String(w.key)) and float(hunt._hurt[w.key].hp) > life * 0.8, "a scratch does not kill it")
		hunt.strike(w, life * 0.45, side, 0, "arrow")
		_ok(not hunt.is_fallen(String(w.key)), "badly hurt it still runs")
		var s := 0.0
		while not hunt.is_fallen(String(w.key)) and s < 30.0 and hunt._hurt.has(w.key):
			view.tick(1.0 / 30.0, [{"pos": eye, "gait": "sneak"}])
			s += 1.0 / 30.0
		_ok(s > 2.0 and s < 20.0 and hunt._hurt.is_empty(), "and falls after %.1f s" % s)
	# 5 fear
	var before := hunt.fear(c)
	for i in 8:
		fh.beast_down("x:%d" % i, Vector3(c.x, 0, c.y), {"kind": "deer", "game": "deer", "day": 10, "land": hunt.land_of(Vector3(c.x, 0, c.y))})
	_ok(hunt.fear(c) > before and hunt.fear(c) <= 2.3, "hunted, they break at %.1f times the distance (was %.1f)" % [hunt.fear(c), before])
	var thin := 0
	for i2 in 200:
		if hunt.keeps_away({"c": c, "u": i2 / 200.0}):
			thin += 1
	_ok(thin > 20 and thin < 140, "%d of 200 herds keep away for now" % thin)
	today[0] = 80
	thin = 0
	for i3 in 200:
		if hunt.keeps_away({"c": c, "u": i3 / 200.0}):
			thin += 1
	_ok(thin == 0 and hunt.fear(c) == 1.0, "and come back when it has been quiet")
	await _faces_him(view, hunt, fh, fauna, d)
	_net(view, hunt, fh, fauna, d)
	_the_valleys_own(hunt, fh)
	# 7 the cost
	fh.tidy(80)
	hunt._hurt.clear()
	var pts: Array[Vector3] = [eye]
	var t0 := Time.get_ticks_usec()
	for i4 in 1000:
		hunt.tick(1.0 / 60.0)
		hunt.draw_fallen(pts, 1.0 / 60.0)
	var us := (Time.get_ticks_usec() - t0) / 1000.0
	print("idle: %.2f us a frame" % us)
	_ok(hunt._plays.is_empty() and us < 60.0, "at peace it does nothing")
	hunt.queue_free()
	view.teardown()
	view.queue_free()
	vw.queue_free()
	for f4 in 10:
		await process_frame


class FlatWorld extends Node3D:
	var region: Variant = null
	var d: RegionDesign = null
	func ground_y_at(x: float, z: float) -> float:
		return d.sample_height(x, z)
	func is_walkable(_p: Vector3) -> bool:
		return true


static func _one(fauna: RegionFauna, d: RegionDesign, kinds: Array, kids := 0) -> Dictionary:
	var c0 := fauna.cell_at(-d.half, -d.half)
	var c1 := fauna.cell_at(d.half, d.half)
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			for g: Dictionary in fauna.cell_plan(Vector2i(cx, cz)):
				if String(g["cls"]) == "ground" and String(g["kind"]) in kinds and fauna.group_shows(g, "day", "clear") and int(g.get("kids", 0)) >= kids:
					return g
	return {}


## 8 a bear does not run: it goes to face him in the same place, its herd shows one fewer, he backs off and it is one of the
## herd again; killed in the fight it lies there to be dressed.
func _faces_him(view: RegionFaunaView, hunt: BeastHunt, fh: ForageHunt, fauna: RegionFauna, d: RegionDesign) -> void:
	var g := _one(fauna, d, ["brown_bear"])
	_ok(not g.is_empty(), "a bear lives in this land")
	if g.is_empty():
		return
	var w := FlatWorld.new()
	w.d = d
	root.add_child(w)
	var wild := WildMonsters.new()
	root.add_child(wild)
	wild.setup(w, {"visuals": false})
	hunt.wild_fn = func() -> Object: return wild
	var hero := RigActor.new()
	root.add_child(hero)
	var c: Vector2 = g["c"]
	var gid := int(g["id"])
	var go := func(secs: float, off: float) -> void:
		var at := Vector3(c.x + off, d.sample_height(c.x + off, c.y), c.y)
		hero.global_position = at
		for i in int(secs * 30.0):
			view.tick(1.0 / 30.0, [{"pos": at, "gait": "walk"}])
			for b: WildBestiary in wild.all():
				b.tick_combat(1.0 / 30.0, [{"slot": 0, "actor": hero, "untouchable": false, "gait": "walk"}], false)
	go.call(1.0, 60.0)
	_ok(hunt._out.is_empty() and wild.all().is_empty(), "from sixty metres it is a bear of the woods")
	go.call(1.0, 14.0)
	_ok(hunt._out.has(gid) and wild.all().size() == 1, "at fourteen it turns to him")
	if not hunt._out.has(gid):
		return
	var b := hunt._out[gid].b as WildBestiary
	var rec: Dictionary = b.occupants[0]
	var off0: Vector2 = view.herd_state(gid).get("off", Vector2.ZERO)
	var was: Vector2 = (g["m"][int(hunt._out[gid].i)]["p"] as Vector2) + off0
	var now := b.cell_to_world(rec.cell)
	_ok(Vector2(now.x, now.z).distance_to(was) < 0.5 and String(rec.figure) == "brown_bear" and b.mood == "warn", "the same body on the same spot, and it warns (%.2f m, %s)" % [Vector2(now.x, now.z).distance_to(was), b.mood])
	_ok(hunt.is_out(gid, int(hunt._out[gid].i)) and hunt.beasts_near(now, now, 2.0).filter(func(o: Dictionary) -> bool: return String(o.key) == BeastHunt.key_of(gid, int(hunt._out[gid].i))).is_empty(), "there are not two of it")
	_ok(not hunt.is_out(gid, 7), "the others of its herd are still there")
	go.call(6.0, 60.0)
	_ok(hunt._out.is_empty() and wild.all().is_empty() and not hunt.is_out(gid, 0), "he goes, and it is one of its own again")
	go.call(1.0, 14.0)
	if not hunt._out.has(gid):
		_ok(false, "it turns to him again")
		return
	b = hunt._out[gid].b as WildBestiary
	var before := fh.down.size()
	var hits := 0
	while bool(b.occupants[0].alive) and hits < 40:
		b._damage_occupant(b.occupants[0], 30.0, "slash", 0, Vector3.RIGHT, 0, "melee")
		hits += 1
	_ok(hits > 2 and b.mood != "", "it takes %d blows" % hits)
	go.call(3.0, 14.0)
	_ok(fh.down.size() == before + 1 and String(fh.down.values()[-1].kind) == "brown_bear" and hunt._out.is_empty() and wild.all().is_empty(), "dead, it lies there as any hunted beast does")
	_ok(hunt.is_out(gid, 0), "and is gone from the land")
	hunt.wild_fn = Callable()
	hero.queue_free()
	wild.teardown()
	wild.queue_free()
	w.queue_free()
	await process_frame


## 10 the valley's stags and wolves die in their own fight, and lie there to be dressed like the rest.
func _the_valleys_own(hunt: BeastHunt, fh: ForageHunt) -> void:
	var n := fh.down.size()
	_ok(hunt.fell({"id": "stag_hart", "kind": "stag", "pos": Vector3(3, 1, 3), "hits_taken": 1, "yaw": 0.4, "scale": 1.0, "hurt_by_slot": 0}, false) and fh.down.size() == n + 1, "the great hart is game")
	_ok(hunt.is_fallen("v:stag_hart") and not hunt.is_fallen("v:stag_buck"), "and is not there tomorrow; his fellow is")
	var id: int = fh.down.keys()[-1]
	_ok(CreatureLibrary.has(String(fh.down[id].creature)) and _qty(fh.dress_down(id, 0, Vector3(3, 1, 4)).drops, "meat.game") == int(ForageHunt.GAME_PROFILES.red_deer.meat_qty), "one clean stroke, all of the meat")
	_ok(not hunt.fell({"id": "x", "kind": "bandit", "pos": Vector3.ZERO}, false), "planted: a man is no game")


## 9 the net: a small one is caught alive and taken along, a deer throws it off, a net beside them catches nothing.
func _net(view: RegionFaunaView, hunt: BeastHunt, fh: ForageHunt, fauna: RegionFauna, d: RegionDesign) -> void:
	for kinds: Array in [["hare", "rabbit", "squirrel", "gamebird"], ["deer", "red_deer"]]:
		var g := _one(fauna, d, kinds)
		if g.is_empty():
			_ok(false, "%s in this land" % [kinds])
			continue
		var c: Vector2 = g["c"]
		for i in 20:
			view.tick(1.0 / 30.0, [{"pos": Vector3(c.x + 50.0, 0.0, c.y), "gait": "sneak"}])
		var got := hunt.beasts_near(Vector3(c.x, 0, c.y), Vector3(c.x, 0, c.y), 3.0)
		if got.is_empty():
			_ok(false, "%s near" % [kinds])
			continue
		var b: Dictionary = got[0]
		var small := kinds.has("hare")
		var n := fh.down.size()
		var miss := hunt.register_projectile_hit({"position": (b.at as Vector3) + Vector3(0, 0, 25), "variant": "casting_net"})
		_ok(not bool(miss.hit) and fh.down.size() == n, "a net that comes down beside them catches nothing")
		var r := hunt.register_projectile_hit({"position": b.at, "variant": "casting_net"})
		_ok(bool(r.hit) and bool(r.netted) == small and fh.down.size() == n + int(small), "%s: %s" % [b.kind, "caught" if small else "throws it off"])
		if small and bool(r.netted):
			var id: int = fh.down.keys()[-1]
			_ok(bool(ForageHunt.from_dict(JSON.parse_string(JSON.stringify(fh.to_dict())), SgData.new()).kernel.down[id].alive), "alive, in the save too")
			var t := hunt.dress(id, 0, null, b.at)
			_ok(bool(t.ok) and String((t.drops as Array)[0].item_id) == "live.catch" and not fh.down.has(id), "taken along: %s" % t.text)


## The first herd of three deer or more that shows by day.
static func _herd(fauna: RegionFauna, d: RegionDesign) -> Dictionary:
	var c0 := fauna.cell_at(-d.half, -d.half)
	var c1 := fauna.cell_at(d.half, d.half)
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			for g: Dictionary in fauna.cell_plan(Vector2i(cx, cz)):
				if String(g["cls"]) == "ground" and String(g["kind"]) in ["deer", "red_deer"] and (g["m"] as Array).size() >= 3 and fauna.group_shows(g, "day", "clear"):
					return g
	return {}

extends SceneTree
## Lane creatures: the monsters of the open country (WildMonsters, WildBestiary). A stand-in world of level ground with
## a real region design: lairs come from the biomes' own rows, the same on every visit, off towns and roads; the bodies
## stand on the ground, live, sleep, wake, fight and stay dead.
##   godot --headless --path game --script res://ai/tests/test_wild_monsters.gd

const D := preload("res://world/region/region_design.gd")

var _pass := 0
var _fail := 0


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Variant = null
	var world_bounds := Rect2(-3000, -3000, 6000, 6000)
	func ground_y_at(_x: float, _z: float) -> float:
		return 2.0
	func is_walkable(p: Vector3) -> bool:
		return not (absf(p.x - 1000.0) < 1.0)          # a wall along x = 1000


class Rolling extends FakeWorld:
	func ground_y_at(x: float, z: float) -> float:
		return 2.0 + 0.7 * sin(x * 0.9) + 0.5 * cos(z * 0.7)


func _initialize() -> void:
	_run.call_deferred()


## The most that the underside of either end of a long piece of a roost stands clear of the ground there, in metres.
func _hangs(on: Node3D, d: LairDress) -> float:
	var worst := 0.0
	for q: Array in d.laid:
		var t := q[0] as Transform3D
		if t.basis.y.length() < 2.0 or absf(t.basis.y.normalized().y) > 0.8:
			continue
		for e: float in [-0.5, 0.5]:
			var p := d.position + t * Vector3(0.0, e, 0.0)
			worst = maxf(worst, p.y - t.basis.x.length() * 0.5 - (on as FakeWorld).ground_y_at(p.x, p.z))
	return worst


## WILD-14: a giant's step shakes the lens of a player near it, by the way a player is really attached; WILD-15: not one far
## off, not under motion reduction, and a small thing not at all; WILD-16: a leshy sheds.
func _felt() -> void:
	var hero := RigActor.new()
	root.add_child(hero)
	var mat := StandardMaterial3D.new()
	hero.setup(RigParts.villager(), RigWorld.style(&"default"), mat, mat)
	var pc := PlayerController.new()
	root.add_child(pc)
	pc.cameras = false                      # no lens is drawn here: the shake is read off the controller
	pc.attach(hero, null, 0, {})
	var air := MonsterPresence.new()
	root.add_child(air)
	var walk := func(uid: int, id: String, at: Vector3) -> float:
		pc._shake = 0.0
		for i in 40:
			air.feel(uid, id, "walk", fposmod(i * 0.05, 1.0), at, 0.0, 1.0, 0.05, [hero])
			air.settle(0.05)
		return pc._shake
	hero.global_position = Vector3.ZERO
	pc.motion_reduction = false
	var near: float = walk.call(1, "stone_giant", Vector3(4, 0, 0))
	var steps := air.thuds
	_ok("WILD-14 a giant's steps shake the ground under him", near > 0.02 and steps in [3, 4], "%.2f, %d steps in two strides" % [near, steps])
	var far: float = walk.call(2, "stone_giant", Vector3(36, 0, 0))
	var small: float = walk.call(3, "goblin_tribe", Vector3(2, 0, 0))
	pc.motion_reduction = true
	var still: float = walk.call(4, "stone_giant", Vector3(4, 0, 0))
	_ok("WILD-15 not from afar, not by a goblin, not under motion reduction", far <= 0.0 and small <= 0.0 and still <= 0.0, "%.2f %.2f %.2f" % [far, small, still])
	var before := air.leaves
	for i in 200:
		air.feel(5, "leshy", "stand", 0.0, Vector3(3, 0, 0), 0.0, 1.0, 0.05, [hero])
		air.settle(0.05)
	_ok("WILD-16 a leshy sheds leaves", air.leaves - before >= 4, "%d in ten seconds" % (air.leaves - before))
	# WILD-20: a great body coming down is felt on the beats its fall was made with, each once; a man's raises dust and shakes
	# nobody; one that was dead already when he came does neither
	pc.motion_reduction = false
	var bad: Array = []
	for id: String in ["frost_wyrm", "river_drake", "stone_giant", "kelpie", "bandit"]:
		var beats := MonsterPresence.falls_of(id)
		air.thuds = 0
		pc._shake = 0.0
		var most := 0.0
		air.feel(20, id, "hurt", 0.5, Vector3(3, 0, 0), 0.0, 1.0, 0.05, [hero])
		for i in 60:
			air.feel(20, id, "dead", minf(1.0, i * 0.02), Vector3(3, 0, 0), 0.0, 1.0, 0.05, [hero])
			most = maxf(most, pc._shake)
		var big := float(MonsterLook.stature(id).height) >= MonsterPresence.HEAVY_M
		if beats.is_empty() or air.thuds != beats.size() or (most > 0.02) != big:
			bad.append("%s: %d of %d, %.2f" % [id, air.thuds, beats.size(), most])
	air.thuds = 0
	for i in 20:
		air.feel(21, "stone_giant", "dead", 1.0, Vector3(3, 0, 0), 0.0, 1.0, 0.05, [hero])
	_ok("WILD-20 a great body coming down is felt on its beats, a man's is only dust, one long dead is nothing", bad.is_empty() and air.thuds == 0, str(bad))
	air.free()
	pc.free()
	hero.free()


## WILD-21: what leaves no body leaves something, in every such species, and one planted without is seen; WILD-22: killed, it
## lies on the ground where the thing died, one node for the lot, as long as a body would, and goes with it; WILD-23: a leshy
## goes with the year.
func _left(md: MonsterData) -> void:
	var bad: Array = []
	var n := 0
	for f in DirAccess.get_files_at(DataRoot.dir().path_join("creatures")):
		if not f.ends_with(".json"):
			continue
		var id := f.get_basename()
		var spec := CreatureLibrary.spec_of(id)
		n += 1 if bool(spec.get("sinks", false)) else 0
		var said := MonsterRemains.fault(spec)
		if said != "":
			bad.append("%s %s" % [id, said])
	_ok("WILD-21 nothing dies without a trace", bad.is_empty() and n >= 12, "%d without a body%s" % [n, "" if bad.is_empty() else ": " + str(bad)])
	_ok("WILD-21 planted: one that leaves nothing, and one that leaves what nobody describes, are seen", MonsterRemains.fault({"sinks": true}) != "" and MonsterRemains.fault({"sinks": true, "remains": "nought"}) != "")
	var w := FakeWorld.new()
	root.add_child(w)
	bad.clear()
	for sid: String in ["fire_elemental", "flood_spirit", "wind_elemental", "djinn", "ooze", "will_o_wisp", "restless_ghost", "shard_wraith", "crow_murder", "bat_swarm"]:
		var b := WildBestiary.new()
		root.add_child(b)
		b.setup_wild(w, "l_" + sid, [{"species": sid, "pos": Vector3(500, 2, 500), "yaw": 0.0, "leads": false}, {"species": sid, "pos": Vector3(505, 2, 500), "yaw": 0.0, "leads": false}], Vector3(502, 2, 500), 7, true, md)
		b._sync_visuals(0.05)
		var before := b.remains != null
		for rec: Dictionary in b.occupants:
			rec.alive = false
			rec.corpse_t = 0.0
		for i in 80:
			b._sync_visuals(0.05)
		var lying := 0
		var off := 0
		if b.remains != null:
			for rec: Dictionary in b.occupants:
				for q: Dictionary in b.remains.pieces(int(rec.uid)):
					lying += 1
					off += 1 if absf((q.at as Vector3).y - 2.0) > 0.45 or (q.at as Vector3).distance_to(b.cell_to_world(rec.cell)) > 2.6 else 0
		var shown := b.remains != null and b.remains.visible and b.remains.multimesh.visible_instance_count == lying
		for rec: Dictionary in b.occupants:
			rec.corpse_t = DungeonBestiary.CORPSE_S + 1.0
		b._sync_visuals(0.05)
		if before or lying < 20 or off > 0 or not shown or b.remains.visible:
			bad.append("%s: %d pieces, %d off the ground, early %s, shown %s" % [sid, lying, off, before, shown])
		b.free()
	_ok("WILD-22 what is left lies on the ground where it died, and goes when a body would", bad.is_empty(), str(bad))
	var wilds := WildMonsters.new()
	root.add_child(wilds)
	wilds.setup(w, {"world_seed": 5, "visuals": false})
	var pack := wilds.raise_at("leshy", 2, Vector3(40, 2, 60), 78)
	var names: Array = (CreatureLibrary.spec_of("leshy").get("coats", {}) as Dictionary).keys()
	var worn: Array = []
	for s in 4:
		wilds.turn_of_year(s)
		worn.append(names[int(pack.occupants[0].coat)])
	var late: bool = String(names[MonsterLook.coat("leshy", 1, false)]) == "winter"
	wilds.turn_of_year(-1)
	_ok("WILD-23 a leshy goes with the year, one met and one still to come", String(worn[0]) in ["summer", "birch"] and String(worn[1]) in ["summer", "birch"] and worn[2] == "autumn" and worn[3] == "winter" and late, str(worn))
	wilds.free()
	w.free()


## WILD-17: a great beast keeps a roost: a ring wider than itself, nothing in it too high to step over but the ribs, in its
## own coat's colour, the same every time; a small one keeps none.
func _roost(on: Node3D) -> void:
	var a := LairDress.make(on, Vector3(40, 2, 60), "river_drake", 9, 0)
	var b := LairDress.make(on, Vector3(40, 2, 60), "river_drake", 9, 0)
	var other := LairDress.make(on, Vector3(40, 2, 60), "river_drake", 9, 1)
	var high := 0.0
	var wide := 0.0
	var same := true
	for i in a.laid.size():
		var t := a.laid[i][0] as Transform3D
		high = maxf(high, t.origin.y + absf(t.basis.y.y) * 0.5)
		wide = maxf(wide, Vector2(t.origin.x, t.origin.z).length())
		same = same and t.is_equal_approx(b.laid[i][0] as Transform3D)
	for i in 26:                                           # the trunks lie along the ring, not across it
		var t := a.laid[i][0] as Transform3D
		var flat := Vector2(t.basis.y.x, t.basis.y.z).normalized()
		same = same and absf(flat.dot(Vector2(t.origin.x, t.origin.z).normalized())) < 0.45
	var hue: bool = (a.laid.back() as Array)[1] != (other.laid.back() as Array)[1] and a.laid.size() == LairDress.PIECES
	_ok("WILD-17 a dragon keeps a roost and a wolf none", LairDress.wanted("river_drake") and not LairDress.wanted("goblin_tribe") and high > 0.2 and high < 1.0 and wide > 9.0 and wide < 16.0 and same and hue,
		"%.1f m across, %.2f m high, same %s, its own colour %s" % [wide * 2.0, high, same, hue])
	var hills := Rolling.new()
	root.add_child(hills)
	var up := LairDress.make(hills, Vector3(40, 2, 60), "river_drake", 9, 0)
	var lies := _hangs(hills, up)
	var t0 := up.laid[0][0] as Transform3D                       # planted: one end of a trunk lifted as they were
	up.laid[0][0] = Transform3D(t0.basis.rotated(t0.basis.y.cross(Vector3.UP).normalized(), 0.25), t0.origin)
	_ok("WILD-24 no trunk of a roost hangs in the air at an end, on rolling ground", lies < 0.12 and _hangs(hills, up) > 0.12, "%.2f m, planted %.2f m" % [lies, _hangs(hills, up)])
	up.free()
	hills.free()
	for d: LairDress in [a, b, other]:
		d.free()


## The clips one live body is drawn in, in order, over `seconds` with these players near (`rows`).
func _drawn(b: WildBestiary, seconds: float, rows: Array) -> Array:
	var rec: Dictionary = b.occupants[0]
	var out: Array = []
	for i in roundi(seconds / 0.05):
		b.tick_combat(0.05, rows)
		b._sync_visuals(0.05)
		for c: Node in b.get_children():
			if c is CreatureCrowd and (c as CreatureCrowd).motion_clips.has("notice") and rec.has("play"):
				for nm: String in (c as CreatureCrowd).motion_clips:
					if int((c as CreatureCrowd).motion_clips[nm]["i"]) == (rec.play as CreatureCrowd.Play).clip and (out.is_empty() or out[-1] != nm):
						out.append(nm)
	return out


## WILD-18: its moments are really played by a live body: `idle` now and then while it is left alone, its `signature` when it
## first sees a man and before any blow, and only that once; WILD-19: with either clip gone from its data the rule goes red.
func _moments(world: Object, md: MonsterData) -> void:
	var hero := RigActor.new()
	root.add_child(hero)
	var mat := StandardMaterial3D.new()
	hero.setup(RigParts.villager(), RigWorld.style(&"default"), mat, mat)      # a whole man: a blow that lands gives him a command
	var bad: Array = []
	var caught := 0
	for id: String in ["hill_troll", "leshy", "ghoul", "dire_boar", "griffin", "restless_ghost"]:
		var clips := MonsterLook.clips(id)
		for gone: String in ["", "idle", "signature"]:
			var kept: Variant = clips.get(gone)
			clips.erase(gone)
			var said := _acts(world, md, hero, id)
			if gone != "":
				clips[gone] = kept
				caught += 1 if said.contains(gone) else 0
			elif said != "":
				bad.append("%s: %s" % [id, said])
	hero.free()
	_ok("WILD-18 a live body plays its idle, and its signature once, before any blow", bad.is_empty(), str(bad))
	_ok("WILD-19 planted: with either gone from the data it is missed", caught == 12, "%d of 12" % caught)


## He stands again, whoever struck him down: nobody bristles at a dead man.
func _whole(hero: RigActor) -> void:
	hero.vitals.reset()
	hero.dead = false
	hero.downed_t = -1.0


func _acts(world: Object, md: MonsterData, hero: RigActor, id: String) -> String:
	var sid := id
	for s: String in md.species:
		if DungeonBestiary.creature_of(s) == id:
			sid = s
	var b := WildBestiary.new()
	root.add_child(b)
	b.setup_wild(world, "m_" + id, [{"species": sid, "pos": Vector3(700, 2, 700), "yaw": 0.0, "leads": false}], Vector3(700, 2, 700), 7, true, md)
	var rec: Dictionary = b.occupants[0]
	rec.uid = 1                                              # one that is up and feeding, not one asleep
	var said: Array = []
	if not _drawn(b, 40.0, []).has("idle"):
		said.append("idle never")
	_whole(hero)
	hero.global_position = b.cell_to_world(rec.cell) + Vector3(0, 0, 7)
	var row := {"slot": 0, "actor": hero, "untouchable": false}
	var met := _drawn(b, 6.0, [row])
	var first := met.find("signature")
	var blow := met.size()
	for c: String in ["rear", "rear2", "strike", "strike2"]:
		if met.has(c):
			blow = mini(blow, met.find(c))
	if first < 0 or first > blow:
		said.append("signature not first %s" % str(met))
	_drawn(b, 1.0, [])
	rec.awake = false
	rec.seen_t = -1.0
	_whole(hero)
	var second := _drawn(b, 6.0, [row])
	if second.has("signature") or not second.has("notice"):
		said.append("again %s" % str(second))
	b.free()
	return ", ".join(said)


func _ok(name: String, ok: bool, more := "") -> void:
	print("%s %s%s" % ["PASS:" if ok else "FAIL:", name, "" if more == "" else "  (" + more + ")"])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _run() -> void:
	var md := MonsterData.new()
	md.load_all()
	# WILD-01: every species a biome fields on dry land has a figure of its own, with the clips a monster answers to
	var doc := DataRoot.load_json("monsters/wilds.json") as Dictionary
	var missing: Array = []
	var fielded := {}
	for f in DirAccess.get_files_at(DataRoot.dir().path_join("biomes")):
		if f.begins_with("_") or not f.ends_with(".json"):
			continue
		for m: Dictionary in (DataRoot.load_json("biomes/" + f) as Dictionary).get("monsters", []):
			fielded[String(m["species"])] = true
	for sid: String in fielded:
		var cid := DungeonBestiary.creature_of(sid)
		if not MonsterLook.has(cid):
			missing.append(sid)
			continue
		if MonsterLook.stature(cid).is_empty():
			continue                                       # the wolf, the spider, the skeleton: their own rules
		for c: String in ["stand", "walk", "run", "notice", "rear", "strike", "rear2", "strike2", "hurt", "dead", "rest", "feed"]:
			if not MonsterLook.clips(cid).has(c):
				missing.append("%s.%s" % [sid, c])
	_ok("WILD-01 every biome's monsters have a figure and all twelve clips", missing.is_empty(), "%d species%s" % [fielded.size(), "" if missing.is_empty() else ", missing " + str(missing)])
	# WILD-11: they are drawn where they fight (they were not: a lair's node stood at the world's middle, its bodies with
	# it, and every rule passed), and none hangs from a ceiling there is not
	var far_off: Array = []
	for sid: String in ["hedge_goblin", "ettercap", "crow_murder", "bandit", "leshy"]:
		var w11 := FakeWorld.new()
		root.add_child(w11)
		var b11 := WildBestiary.new()
		root.add_child(b11)
		b11.setup_wild(w11, "d_" + sid, [{"species": sid, "pos": Vector3(500, 2, 500), "yaw": 0.0, "leads": false}, {"species": sid, "pos": Vector3(503, 2, 500), "yaw": 0.0, "leads": false}], Vector3(501, 2, 500), 7, true, md)
		b11._sync_visuals(0.016)
		var shown := 0
		for c: Node in b11.get_children():
			if c is CreatureCrowd and (c as CreatureCrowd).visible:
				var box := (c as CreatureCrowd).global_transform * (c as CreatureCrowd).custom_aabb
				for rec: Dictionary in b11.occupants:
					shown += 1 if box.has_point(b11.cell_to_world(rec.cell)) and box.size.length() < 60.0 else 0
		if shown < b11.occupants.size() or b11.occupants.any(func(r: Dictionary) -> bool: return bool(r.lurk) or absf(b11._visual_pos(r).y - 2.0) > 0.2):
			far_off.append("%s %d of %d" % [sid, shown, b11.occupants.size()])
		b11.free()
		w11.free()
	_ok("WILD-11 they are drawn where they fight, on the ground", far_off.is_empty(), str(far_off))
	# WILD-12: any species a scene names has its own body and a pose for what it is asked to do; and a pack put on the road is
	# real: on its ground, awake to him, drawn, and gone when it is sent
	var nobody: Array = []
	for sid: String in md.species:
		if String((md.species[sid] as Dictionary).get("fielded_by", "")) != "":
			continue                            # halls field the lords, the herds their bears: no road calls them
		var si := MonsterLook.stand_in(sid, 3)
		if si.is_empty() or not MonsterLook.clips(String(si[0])).has(MonsterLook.clip_for(String(si[0]), "stand")) or (not MonsterLook.stature(String(si[0])).is_empty() and (MonsterLook.clip_for(String(si[0]), "alert") != "notice" or MonsterLook.clip_for(String(si[0]), "crouch") != "feed")):
			nobody.append(sid)
	var rw := FakeWorld.new()
	root.add_child(rw)
	var road := WildMonsters.new()
	root.add_child(road)
	road.setup(rw, {"world_seed": 5, "visuals": true})
	var pack := road.raise_at("black_dog", 3, Vector3(40, 2, 60), 77)
	var twice := road.raise_at("black_dog", 3, Vector3(40, 2, 60), 77)
	var there := pack != null and twice == pack and pack.occupants.size() == 3 and pack.alive_count() == 3 and pack.nearest_m(Vector3(40, 2, 60)) < 8.0 and road.foes_at(Vector3(42, 2, 60)) == pack and pack.get_child_count() > 0
	road.send_away(pack)
	_ok("WILD-12 whatever a road calls up has its own body, and is there to be fought", nobody.is_empty() and there and road.lairs.is_empty() and road.raise_at("no_such_beast", 2, Vector3.ZERO) == null, "%d species, without %s" % [md.species.size(), str(nobody)])
	road.free()
	rw.free()
	# WILD-02: a lair of one species on open ground
	var world := FakeWorld.new()
	root.add_child(world)
	var b := WildBestiary.new()
	root.add_child(b)
	var bodies: Array = []
	for i in 6:
		bodies.append({"species": "hedge_goblin", "pos": Vector3(500.0 + float(i) * 2.0, 2.0, 500.0), "yaw": 0.0, "leads": true})
	b.setup_wild(world, "t", bodies, Vector3(505, 2, 500), 7, false, md)
	_ok("WILD-02 they stand where they were put, on the ground", b.occupants.size() == 6 and absf(b.cell_to_world(b.occupants[0].cell).x - 500.0) < 0.1 and absf(b.cell_to_world(b.occupants[0].cell).y - 2.0) < 0.1)
	# WILD-03: they live: after two minutes alone some have moved, nobody has gone far, sleepers have not stirred
	var start: Array = []
	for rec: Dictionary in b.occupants:
		start.append(b.cell_to_world(rec.cell))
	var moved := 0
	var far := 0.0
	var slept := true
	var walked := {}
	for k in 1200:
		b.tick_combat(0.1, [])
		for i in b.occupants.size():
			var d := b.cell_to_world(b.occupants[i].cell).distance_to(start[i])
			far = maxf(far, d)
			if d > 0.5:
				walked[i] = true
	moved = walked.size()
	for i in b.occupants.size():
		if posmod(int(b.occupants[i].uid), 3) == 0 and walked.has(i):
			slept = false
	_ok("WILD-03 awake ones amble, sleepers lie, nobody strays", moved >= 3 and far < 8.0 and slept, "%d moved, farthest %.1f m" % [moved, far])
	# WILD-04: the walk is held by the ground: nobody crosses a wall
	var b2 := WildBestiary.new()
	root.add_child(b2)
	b2.setup_wild(world, "w", [{"species": "moor_hound", "pos": Vector3(995, 2, 500), "yaw": 0.0, "leads": false}], Vector3(995, 2, 500), 9, false, md)
	var rec2: Dictionary = b2.occupants[0]
	for k in 60:
		b2._walk(rec2, Vector3(rec2.cell), Vector3(rec2.cell) + Vector3(2.4, 0, 0))
	_ok("WILD-04 a fast one is stopped by a wall like a slow one", b2.cell_to_world(rec2.cell).x < 1000.0, "at x %.2f" % b2.cell_to_world(rec2.cell).x)
	# WILD-05: looks: a band is mixed, its leader wears the leader's coat, and only he does
	var lead := MonsterLook.coat("goblin_tribe", 1, true)
	var others := {}
	for u in 12:
		others[MonsterLook.coat("goblin_tribe", u, false)] = true
	_ok("WILD-05 a band's looks are mixed and its leader is alone in his", others.size() >= 3 and not others.has(lead))
	# WILD-06: the pace is the kind's own
	var pace := {}
	for sid: String in ["moor_hound", "hill_troll", "ooze"]:
		var bb := WildBestiary.new()
		root.add_child(bb)
		bb.setup_wild(world, sid, [{"species": sid, "pos": Vector3(200, 2, 200), "yaw": 0.0, "leads": false}], Vector3(200, 2, 200), 3, false, md)
		pace[sid] = float(bb.occupants[0].pace)
		bb.free()
	_ok("WILD-06 a hound is quicker than a troll, a troll than an ooze", float(pace.moor_hound) > float(pace.hill_troll) and float(pace.hill_troll) > float(pace.ooze), str(pace))
	# WILD-07: a real region: lairs lie where they should, the same twice, none with the knobs off
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var design := RegionDesign.new()
	design.setup(bel, 1, D.make_plan(1, [], 0, {}), true)
	var fr := FakeRegion.new()
	fr.design = design
	world.region = fr
	var towns: Array = []
	for h: Dictionary in design.settlement_recs:
		towns.append(WildlifeHerds.town_ring(h, h["pos"] as Vector2, float(h.get("radius", 30.0)), {}))
	var a := _wilds(world, {"monsters.pressure": "normal"}, towns)
	var again := _wilds(world, {"monsters.pressure": "normal"}, towns)
	var kinds := {}
	var bad: Array = []
	var n := 0
	for cz in range(-9, 10):
		for cx in range(-9, 10):
			var pl := a.plan(cx, cz)
			if str(pl) != str(again.plan(cx, cz)):
				bad.append("differs %d,%d" % [cx, cz])
			if pl.is_empty():
				continue
			n += 1
			kinds[pl.species] = int(kinds.get(pl.species, 0)) + 1
			for t: Dictionary in towns:
				if (pl.at as Vector2).distance_to(t["c"] as Vector2) < float(t["r"]) + 40.0:
					bad.append("%s in a town" % pl.species)
			if (pl.at as Vector2).length() < 299.0:
				bad.append("%s in Belorgard" % pl.species)
	print("  lairs in 361 cells: %d of %d kinds: %s" % [n, kinds.size(), str(kinds)])
	_ok("WILD-07 lairs from the land's own rows, off the towns, the same on every visit", n > 20 and kinds.size() >= 4 and bad.is_empty(), "%d lairs, %d kinds %s" % [n, kinds.size(), str(bad.slice(0, 4))])
	_since(world, towns)
	var off := _wilds(world, {"systems.monsters": false}, towns)
	var none := _wilds(world, {"monsters.pressure": "off"}, towns)
	_ok("WILD-07b none with systems.monsters or monsters.pressure off", not off.enabled() and not none.enabled() and a.enabled())
	# WILD-09: they stand up as a player comes near, one lair a look, and go when he leaves; the dead stay dead
	var spot := Vector2.INF
	for id: int in a.plans:
		if not (a.plans[id] as Dictionary).is_empty() and not bool((a.plans[id] as Dictionary).night_only):
			spot = (a.plans[id] as Dictionary).at
			break
	for k in 40:
		a.tick(0.6, [Vector3(spot.x, 2.0, spot.y)])
	var lair := a.foes_at(Vector3(spot.x, 2.0, spot.y), 20.0)
	_ok("WILD-09 a lair stands up round its own ground", lair != null and lair.alive_count() > 0, "%d lairs near" % a.lairs.size())
	# WILD-10: a weather that keeps a species at home (wilds.json `airs`) takes its lair away while nobody stands by it, and brings it back
	if lair != null:
		var airs: Dictionary = a._doc.airs
		var aside := Vector3(spot.x + 80.0, 2.0, spot.y)
		var at := Vector3(spot.x, 2.0, spot.y)
		airs[lair.species] = ["rain"]
		for k in 4:
			a.tick(0.6, [aside])
		var dry := a.foes_at(at, 20.0) != null
		a.sky = "rain"
		a.tick(0.6, [at])
		var beside := a.foes_at(at, 20.0) != null
		for k in 4:
			a.tick(0.6, [aside])
		var wet := a.foes_at(at, 20.0) != null
		a.sky = "clear"
		for k in 40:
			a.tick(0.6, [at])
		lair = a.foes_at(at, 20.0)
		airs.erase(lair.species if lair != null else "")
		_ok("WILD-10 rain keeps them away, but not from under his eyes, and they come again", dry and beside and not wet and lair != null, "dry %s, beside him %s, in the rain %s" % [dry, beside, wet])
	if lair != null:
		var killed := String(lair.occupants[0].id)
		lair.occupants[0].alive = false
		for k in 6:
			a.tick(0.6, [Vector3(spot.x + 900.0, 2.0, spot.y)])
		var gone := a.foes_at(Vector3(spot.x, 2.0, spot.y), 20.0) == null
		for k in 40:
			a.tick(0.6, [Vector3(spot.x, 2.0, spot.y)])
		var dead_still := true
		for w: Variant in a.all():
			for rec3: Dictionary in (w as WildBestiary).occupants:
				if String(rec3.id) == killed and bool(rec3.alive):
					dead_still = false
		_ok("WILD-10 let go when he leaves; whom he killed does not get up again", gone and dead_still)
	_felt()
	_left(md)
	_roost(world)
	_moments(world, md)
	for w: WildMonsters in [a, again, off, none]:
		w.free()
	_hill(md)
	world.region = null
	_ok("WILD-08 no lair without a region", not _off(world))
	b.free()
	b2.free()
	world.free()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)


class Hill extends FakeWorld:
	func ground_y_at(x: float, z: float) -> float:
		return 2.0 + (x - 500.0) * 0.3 + (z - 500.0) * 0.2


## WILD-24: on a hill a beast stands with it, whoever stands on two stands upright, and every dead one lies along it, head and side.
func _hill(md: MonsterData) -> void:
	var w := Hill.new()
	root.add_child(w)
	var up := Vector3(-0.3, 1.0, -0.2).normalized()          # square to the hill
	var bad: Array = []
	for sid: String in ["wolf", "dire_boar", "bandit", "ettercap"]:
		for dead: bool in [false, true]:
			var b := WildBestiary.new()
			root.add_child(b)
			b.setup_wild(w, "h_" + sid, [{"species": sid, "pos": Vector3(500, 2, 500), "yaw": 0.7, "leads": false}], Vector3(500, 2, 500), 7, true, md)
			var rec: Dictionary = b.occupants[0]
			rec.alive = not dead
			if dead:
				rec.corpse_t = 0.0
			for i in 60:
				b._sync_visuals(0.05)
			var fours := WildBestiary._on_fours(String(rec.figure))
			var drawn := Basis(Vector3.UP, float(rec.drawn_yaw))
			if rec.has("leans"):
				drawn = drawn * WildBestiary.GroundLean.turned((rec["leans"] as Dictionary)["lean"] as Vector2)
			var off := rad_to_deg((drawn * Vector3.UP).angle_to(up))
			var along := absf((drawn * Vector3.BACK).dot(up))
			if dead and off > 4.0 or not dead and fours and along > 0.05 or not dead and not fours and rec.has("leans"):
				bad.append("%s %s: %.0f degrees off the hill" % [sid, "dead" if dead else "standing", off])
			b.free()
	_ok("WILD-24 on a hill beasts stand along it, two legs stand upright, and the dead lie along it", bad.is_empty() and WildBestiary._on_fours("wolf") and not WildBestiary._on_fours("skeleton_risen"), str(bad))
	w.free()


## WILD-25: from the country number that brings them (wilds.json `since`) a land's own beasts are met there, stood up by the spawner as
## a player walks up to a lair it planned itself; under every lower number the land has the lairs it had without them, cell by cell.
## Planted: with the numbers gone from the data an older journey's lairs do change.
func _since(world: Object, towns: Array) -> void:
	var numbers: Dictionary = (DataRoot.load_json("monsters/wilds.json") as Dictionary).since
	var lands := {}                                   # land -> its own new ones
	for f: String in DirAccess.get_files_at(DataRoot.path("world/region_biomes")):
		var land := f.get_basename()
		var doc: Variant = DataRoot.load_json("world/region_biomes/" + f)
		for m: Dictionary in (doc as Dictionary).get("monsters", []) if doc is Dictionary else []:
			if numbers.has(String(m.species)):
				lands[land] = (lands.get(land, []) as Array) + [String(m.species)]
	var unmet: Array = []
	var changed: Array = []
	var planted := 0
	var newest := 0
	for sp: String in numbers:
		newest = maxi(newest, int(numbers[sp]))
	var was := {}
	for land: String in lands:
		var before := _in_land(world, towns, land, newest - 1)
		var bare := _in_land(world, towns, land, newest - 1)
		var now := _in_land(world, towns, land, newest)
		var ungated := _in_land(world, towns, land, newest - 1)
		(ungated._doc as Dictionary)["since"] = {}
		bare._biomes[land] = (bare._rows(land) as Array).filter(func(m: Dictionary) -> bool: return not numbers.has(String(m.species)))
		var where := {}
		for cz in range(-9, 10):
			for cx in range(-9, 10):
				if str(before.plan(cx, cz)) != str(bare.plan(cx, cz)):
					changed.append("%s %d,%d" % [land, cx, cz])
				planted += int(str(before.plan(cx, cz)) != str(ungated.plan(cx, cz)))
				var pl := now.plan(cx, cz)
				if not pl.is_empty() and not where.has(pl.species):
					where[pl.species] = pl
		for sp: String in lands[land]:
			if not where.has(sp):
				unmet.append("%s: no lair in %s" % [sp, land])
				continue
			var at: Vector2 = where[sp].at
			now.hour = 23.0 if bool(where[sp].night_only) else 12.0
			for k in 60:
				now.tick(0.6, [Vector3(at.x + 24.0, 2.0, at.y)])
			var met := now.foes_at(Vector3(at.x, 2.0, at.y), 20.0)
			was[sp] = met != null and met.species == sp and met.alive_count() > 0
			if not was[sp]:
				unmet.append("%s: planned in %s, not met" % [sp, land])
		for w: WildMonsters in [before, bare, now, ungated]:
			w.free()
	_ok("WILD-25 each of the lands' own beasts is met in its land, set there by the spawner", unmet.is_empty() and was.size() == numbers.size(), "%s %s" % [str(was.keys()), str(unmet)])
	_ok("WILD-25 a journey with a lower number keeps the lairs it had", changed.is_empty() and not lands.is_empty(), str(changed.slice(0, 4)))
	_ok("WILD-25 planted: without the numbers its lairs would change", planted > 10, "%d of %d cells" % [planted, 361 * lands.size()])


## The open country as if all of it were `land`, in a journey of country number `rev`.
func _in_land(world: Object, towns: Array, land: String, rev: int) -> WildMonsters:
	var w := AllOf.new()
	w.land = land
	root.add_child(w)
	w.setup(world, {"world_seed": 1, "visuals": false, "knobs": {"monsters.pressure": "very_high"}, "towns": towns, "country_rev": rev})
	return w


class AllOf:
	extends WildMonsters
	var land := ""
	func land_at(_x: float, _z: float) -> String:
		return land


func _wilds(world: Object, knobs: Dictionary, towns: Array) -> WildMonsters:
	var w := WildMonsters.new()
	root.add_child(w)
	w.setup(world, {"world_seed": 1, "visuals": false, "knobs": knobs, "towns": towns})
	return w


func _off(world: Object) -> bool:
	var w := WildMonsters.new()
	root.add_child(w)
	w.setup(world, {"world_seed": 1})
	var on := w.enabled()
	w.free()
	return on

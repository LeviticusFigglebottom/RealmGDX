extends SceneTree
## A door he opened can be shut behind him (SiteDoors; lead: "he runs through a door with a foe two metres behind and shuts
## it"). A real door of a real dungeon, the hero on his own key, the dwellers on their own legs.
##   SD1  from both sides the key says shut, then open; the leaf stands again voxel for voxel, a ray stops at it, the same key
##        opens it; the save tells it, an old save has no such word, and the level built anew has it shut
##   SD2  he runs through, one with hands two metres behind him: shut in his face, no way leads through, and after a moment
##        he opens it and comes on
##   SD3  a wolf cannot: the door holds, it gives him up and goes home; opened again, its ways lead on
##   SD4  a great beast beats it down, with gashes first; a broken door has no leaf to shut; bound with iron it holds against
##        the beast, not against the lord of the place
##   SD5  it never closes on anyone: a foe in the frame, a body, the hero's own body, a heap
##   SD6  one with hands who goes home opens what was shut between
##   SD7  what lies behind a shut door has no word on the screen, and has it again when the door stands open
##   SD8  who must beat it down takes a way round first, if one is within his reach; who has hands opens it when that is sooner
##   SD10 a shot does not go through the leaf, nor hurt who stands right behind it
##   SD9  he who gives him up looks about, goes back to his post, and rouses whom he passes on the way
##   SDF  planted: a foe with hands whom nobody lets work the door stays outside
## godot --headless --path game --script res://scenes/valley/tests/test_shut_door.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _p := 0
var _f := 0
var lv: LivingValley
var sd: ValleySiteDungeons
var a: RigActor
var slot := -1
var id := ""
var door := {}
var box: Array[Vector3] = []
var sides: Array[Vector3] = []          # a place to stand 1.2 m off the wood, on either side
var best: DungeonBestiary


func _ok(tag: String, good: bool, what: String) -> void:
	_p += int(good)
	_f += int(not good)
	print("  [%s] [%s] %s" % ["PASS" if good else "FAIL", tag, what])


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame


func _initialize() -> void:
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _site() -> Dictionary:
	return SiteDungeonSave.of(lv.session).site_state(String(sd.state(slot).site_id))


## A floor to stand on `off` m from the wood on side `s` (+1, -1); INF when there is none.
func _spot(s: float, off: float) -> Vector3:
	var along := Vector3.RIGHT if box[1].x - box[0].x < box[1].z - box[0].z else Vector3.BACK
	var mid := (box[0] + box[1]) * 0.5
	var p := Vector3(mid.x, box[0].y, mid.z) + along * s * (absf((box[1] - box[0]).dot(along)) * 0.5 + off)
	var hit := lv.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p - Vector3.UP * 0.6, 1))
	return (hit.position as Vector3) + Vector3.UP * 0.05 if not hit.is_empty() else Vector3.INF


## The first unlocked-by-key door with room on both sides, unlocked for him.
func _find() -> bool:
	for e: Dictionary in lv.world.region.design.entrances:
		var s := int(e["slot"])
		if lv.world.site_dungeon_slot(s, 0) == null:
			continue
		sd = lv.world.site_dungeons
		var many := ((sd.state(s).get("plan", {}) as Dictionary).get("levels", []) as Array).size()
		for l in many:
			if lv.world.site_dungeon_slot(s, l) == null:
				continue
			for b: Dictionary in (sd.state(s).built as Dictionary).blockers:
				if not SiteDoors.is_door(b) or not String(b.id).begins_with("lock:") or not (sd.state(s).get("bestiary", null) is DungeonBestiary):
					continue
				slot = s
				id = String(b.id)
				door = b
				box = SiteDoors.box_of(sd, s, b)
				await _frames(2)
				sides = [_spot(1.0, 1.0), _spot(-1.0, 1.0)]
				var far := [_spot(1.0, 3.2), _spot(-1.0, 3.2)]
				if [sides[0], sides[1], far[0], far[1]].all(func(p: Vector3) -> bool: return p.is_finite() and absf(p.y - box[0].y) < 0.35) \
						and not ((sd.state(s).bestiary as DungeonBestiary).occupants as Array).is_empty():
					return true
	return false


func _voxels() -> int:
	var o: Vector3i = (sd.state(slot).built as Dictionary).origin
	var n := 0
	for v: int in SiteDoors.leaf_kept((sd.state(slot).built as Dictionary).volume, (door.lo as Vector3i) - o, (door.hi as Vector3i) - o):
		n += int(v != 0)
	return n


func _barred() -> bool:
	var q := PhysicsRayQueryParameters3D.create(sides[0] + Vector3.UP * 1.0, sides[1] + Vector3.UP * 1.0, 1)
	q.exclude = [a.get_rid()]
	return not lv.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _put(at: Vector3) -> void:
	lv.world.teleport_player(a, at)
	lv._in_dungeon = true
	a.vitals.reset()
	await _frames(4)
	var t0 := Time.get_ticks_msec()
	while lv.world.is_held(a) and Time.get_ticks_msec() - t0 < 60000:
		await physics_frame


## One dweller made to be of `kind`, awake on him, at `at`; all the others out of it.
func _foe(kind: String, at: Vector3, home: Vector3) -> Dictionary:
	var one: Dictionary = {}
	for rec: Dictionary in best.occupants:
		if one.is_empty() and not rec.has("db_boss") and not bool(rec.get("lurk", false)):
			one = rec
		else:
			rec.alive = false
	one.alive = true
	var ai: MonsterAI = one.ai
	ai.species_data = ai.species_data.duplicate(true)
	ai.species_data["archetype_id"] = kind
	one.radius = 0.4
	one.room_c = DungeonPaths.TIGHT
	one.cell = best.world_to_cell(at)
	one.home = best.world_to_cell(home)
	one.awake = true
	one.seen_t = -1.0
	one.reel_t = 0.0
	one.hurt_by_slot = lv.local_slot
	one["leash_m"] = 60.0
	for k: String in ["way", "hunt", "door_t", "last_hero", "lost_t"]:
		one.erase(k)
	return one


## A shot of the hero's from his side of the door at the chest of `rec`: whether it hurt him.
func _shot(rec: Dictionary, variant: String) -> bool:
	var ai: MonsterAI = rec.ai
	ai.hp = ai.max_hp
	var from := sides[0] + Vector3.UP * 1.1
	var to := best.cell_to_world(rec.cell) + Vector3.UP * best._height_of(rec) * 0.6
	var p := RangedArrowProjectile.create_launched(from, (to - from).normalized() * 45.0, variant, "steel", 8.0, 0.2, a.actor_id, "flame")
	p.gravity = 0.0
	for rid: RID in lv._player_shot_exclude():
		p.exclude_rids.append(rid)
	p.impacted.connect(lv._on_player_projectile_impacted)
	lv.player_projectiles_root.add_child(p)
	for i in 30:
		await physics_frame
	if is_instance_valid(p):
		p.queue_free()
	return ai.hp < ai.max_hp


func _side_of(at: Vector3) -> int:
	return 0 if at.distance_to(sides[0]) < at.distance_to(sides[1]) else 1


func _reset() -> void:
	if SiteDoors.is_shut(_site(), id):
		SiteDoors.work(sd, slot, lv.local_slot, id)
	await _frames(3)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("shut_door_tmp")
	lv.valley_seed = 1
	lv.autosave_root = tmp.path_join("saves")
	lv.prefs_dir = tmp.path_join("prefs")
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(10)
	a = lv.player_actor
	lv.world.arrival_timeout_s = 280.0
	lv.world.ensure_dungeon(0)
	var there := await _find()
	_ok("SD1", there, "there is a door to try: %s of place %d" % [id, slot])
	if not there:
		_end()
		return
	best = sd.state(slot).bestiary
	var whole := _voxels()
	_ok("SD1", whole > 100 and _barred() and SiteDoors.near(sd, slot, sides[0]).is_empty(), "locked, it is no door to swing: %d voxels stand" % whole)
	SiteBreak._said(sd, sd.state(slot), lv.local_slot, "open_lock", id.substr(5))
	var opened := sd.sync_blockers(slot)
	await _frames(3)
	_ok("SD1", opened.has(id) and _voxels() == 0 and not _barred(), "unlocked it stands open")
	for rec: Dictionary in best.occupants:
		rec.reel_t = 1.0e9
	var said: Array[String] = []
	for k in 2:
		await _put(sides[k])
		said.append(lv.interact_prompt())
		var did := lv.site_dungeon_interact()
		await _frames(3)
		_ok("SD1", did and _voxels() == whole and _barred() and SiteDoors.is_shut(_site(), id), "side %d: \"%s\", and it is shut, %d voxels, solid" % [k, said[-1], _voxels()])
		said.append(lv.interact_prompt())
		if k == 0:
			lv.site_dungeon_interact()
			await _frames(3)
			_ok("SD1", _voxels() == 0 and not _barred(), "\"%s\", and it is open" % said[-1])
	_ok("SD1", said[0].contains("Shut") and said[1].contains("Open") and said[2] == said[0] and said[3] == said[1], "the words are the same from both sides %s" % str(said))
	# saved shut, and the level built anew
	var save := SiteDungeonSave.of(lv.session)
	var twin := SiteDungeonSave.new()
	twin.load_shared_dict(JSON.parse_string(JSON.stringify(save.save_shared_dict())))
	_ok("SD1", SiteDoors.is_shut(twin.site_state(String(sd.state(slot).site_id)), id) and not SiteDungeonSave.new().site_state("x").has("shut"), "saved and read back it is shut; a place where nobody shut a door is saved as before")
	var level := int(sd.state(slot).level)
	sd.unmount(slot)
	lv.world.site_dungeon_slot(slot, level)
	for b: Dictionary in (sd.state(slot).built as Dictionary).blockers:
		if String(b.id) == id:
			door = b
	best = sd.state(slot).bestiary
	for rec: Dictionary in best.occupants:
		rec.reel_t = 1.0e9
	await _frames(4)
	_ok("SD1", _voxels() == whole and _barred() and best.shut_by_hand.has(id), "built anew it stands shut, and its dwellers know it")
	# SD10 a real shot flies at a man right behind the wood
	await _put(sides[0])
	var stands := _foe("outlaw_band", _spot(-1.0, 0.45), _spot(-1.0, 3.2))
	stands.reel_t = 1.0e9
	var through: Array[String] = []
	for v: String in ["arrow", "bodkin", "spell_bolt"]:
		if await _shot(stands, v):
			through.append(v)
	SiteDoors.work(sd, slot, lv.local_slot, id)
	await _frames(4)
	var open_hit := await _shot(stands, "arrow")
	_ok("SD10", through.is_empty() and open_hit, "arrows and a bolt of flame at a man half a metre behind the shut leaf: %s hurt him; planted: open, the same arrow does" % ("none" if through.is_empty() else str(through)))
	SiteDoors.work(sd, slot, lv.local_slot, id)
	await _frames(4)
	await _put(sides[0])
	lv.site_dungeon_interact()
	await _frames(3)
	_ok("SD1", not _barred() and not best.shut_by_hand.has(id), "and it opens")

	# SD2 and the planted one
	for planted: bool in [true, false]:
		await _reset()
		await _put(sides[0])
		var man := _foe("outlaw_band", _spot(1.0, 3.2), _spot(1.0, 3.2))
		await _put(sides[1])                                  # through, and the man two metres behind him
		man.cell = best.world_to_cell(_spot(1.0, 1.6))
		var prompt := lv.interact_prompt()
		var shut := lv.site_dungeon_interact()
		if planted:
			best.door_hand = Callable()
		await _frames(2)
		var in_face := _barred() and _side_of(best.cell_to_world(man.cell)) == 0
		var opened_at := -1.0
		var came := -1.0
		var t := 0.0
		while t < 9.0 and came < 0.0:
			await physics_frame
			a.vitals.reset()
			t += 1.0 / Engine.physics_ticks_per_second
			if opened_at < 0.0 and not SiteDoors.is_shut(_site(), id):
				opened_at = t
			if opened_at >= 0.0 and (_side_of(best.cell_to_world(man.cell)) == 1 or best.cell_to_world(man.cell).distance_to(a.global_position) < 1.9):
				came = t
		if planted:
			_ok("SDF", in_face and opened_at < 0.0 and _side_of(best.cell_to_world(man.cell)) == 0, "planted: nobody lets him work it, and he stays outside for %.0f s" % t)
			SiteDoors.tell(sd, slot, [id])
		else:
			_ok("SD2", prompt.contains("Shut") and shut and in_face, "\"%s\" with a man on his heels: shut in his face" % prompt)
			_ok("SD2", opened_at > 0.9 and opened_at < 5.0, "he opens it after %.1f s" % opened_at)
			_ok("SD2", came > 0.0 and came < 9.0, "and comes on (%.1f s)" % came)

	# SD3 the wolf
	await _reset()
	await _put(sides[1])
	var wolf := _foe("pack_hunter", _spot(1.0, 1.6), _spot(1.0, 3.2))
	await _frames(10)                                      # it has him before its eyes, as one that was after him
	lv.site_dungeon_interact()
	var gave_up := -1.0
	var t2 := 0.0
	while t2 < 12.0 and gave_up < 0.0:
		await physics_frame
		wolf.hurt_by_slot = -1
		t2 += 1.0 / Engine.physics_ticks_per_second
		if not bool(wolf.awake):
			gave_up = t2
	_ok("SD3", SiteDoors.is_shut(_site(), id) and gave_up > 0.0, "a wolf before it: the door holds, and it gives him up after %.1f s" % gave_up)
	# SD9 he walks home past another of the level
	var other: Dictionary = {}
	for rec: Dictionary in best.occupants:
		if rec != wolf and not rec.has("db_boss") and not bool(rec.get("lurk", false)) and not bool(rec.get("dormant", false)):
			other = rec
	var had := 0.0
	if not other.is_empty():
		other.alive = true
		other.awake = false
		other.reel_t = 0.0
		other.hurt_by_slot = -1
		other.cell = best.world_to_cell(_spot(1.0, 3.2))
		other.home = other.cell
		other["hunt"] = {}
		had = best.wake_radius(other, {})
	var home_at := -1.0                                    # (his post is a step away: nearly all of it is the looking about)
	var t9 := 0.0
	while t9 < 14.0 and home_at < 0.0:
		await physics_frame
		wolf.hurt_by_slot = -1
		t9 += 1.0 / Engine.physics_ticks_per_second
		if not wolf.has("tells") and Vector3(wolf.cell).distance_to(Vector3(wolf.home)) * ValleySiteDungeons.S < 1.5:
			home_at = t9
	_ok("SD9", gave_up > 0.0 and home_at > 1.5, "he looks about and is at his post again after %.1f s" % home_at)
	_ok("SD9", not other.is_empty() and best.wake_radius(other, {}) > had * 1.4, "and one he passed is roused: notices from %.1f m, before %.1f m" % [best.wake_radius(other, {}), had])
	if not other.is_empty():
		other.erase("told_until")
		other.alive = false
	_ok("SD3", best.paths.way(best.world_to_cell(sides[0]), best.world_to_cell(sides[1]))[-1].distance_to(best.world_to_cell(sides[1])) * ValleySiteDungeons.S > 0.6, "no way leads through")
	lv.site_dungeon_interact()
	await _frames(3)
	var w := best.paths.way(best.world_to_cell(sides[0]), best.world_to_cell(sides[1]))
	_ok("SD3", not w.is_empty() and w[-1].distance_to(best.world_to_cell(sides[1])) * ValleySiteDungeons.S < 0.6, "open again its ways lead on")

	# SD7 a snare laid just behind the door
	var mps: Dictionary = (sd.state(slot).built as Dictionary).mission_points
	wolf.alive = false                                     # (he came through the open door and stood in the frame)
	wolf.cell = best.world_to_cell(_spot(1.0, 3.2))
	await _reset()
	await _put(sides[1])
	var snare := best.world_to_cell(_spot(1.0, 0.3))
	mps["trap:test"] = {pos = Vector3i(snare) + ((sd.state(slot).built as Dictionary).origin as Vector3i), kind = "trap"}
	var reach := sd._stand_world(slot, (mps["trap:test"] as Dictionary).pos as Vector3i).distance_to(a.global_position)
	var seen := String(sd.nearest_use(slot, a.global_position).get("id", ""))
	var closed := bool(SiteDoors.work(sd, slot, lv.local_slot, id).ok)
	var hidden := String(sd.nearest_use(slot, a.global_position).get("id", ""))
	_ok("SD7", closed and seen == "trap:test" and hidden == "d|" + id, "a snare %.1f m off, the door open: %s; shut: %s" % [reach, seen, hidden])
	mps.erase("trap:test")
	await _reset()

	# SD5 nobody shut into the leaf
	var mid := Vector3((box[0].x + box[1].x) * 0.5, box[0].y + 0.05, (box[0].z + box[1].z) * 0.5)
	await _put(sides[1])
	wolf.alive = true
	wolf.cell = best.world_to_cell(mid)
	wolf.reel_t = 1.0e9
	var r1 := SiteDoors.work(sd, slot, lv.local_slot, id)
	wolf.alive = false
	var r2 := SiteDoors.work(sd, slot, lv.local_slot, id)
	wolf.cell = best.world_to_cell(_spot(1.0, 3.2))
	_ok("SD5", not bool(r1.ok) and not bool(r2.ok) and String(r1.text) != "" and String(r2.text) != String(r1.text) and not _barred(), "a foe in the frame: \"%s\"; a body: \"%s\"" % [r1.text, r2.text])
	await _put(mid)
	var r3 := SiteDoors.work(sd, slot, lv.local_slot, id)
	_ok("SD5", not bool(r3.ok) and SiteDoors.near(sd, slot, mid).is_empty() and not _barred(), "himself in the frame: not offered, and it would not")
	await _put(sides[1])
	_ok("SD5", bool(SiteDoors.work(sd, slot, lv.local_slot, id).ok), "the frame clear, it shuts")
	await _reset()

	# SD6 homeward
	await _put(_spot(-1.0, 3.2))
	var home := _foe("goblinkin", sides[1], _spot(1.0, 3.2))
	home.hurt_by_slot = -1
	home.awake = false
	home.reel_t = 1.0e9
	await _put(sides[1])
	home.cell = best.world_to_cell(_spot(-1.0, 1.5))
	SiteDoors.work(sd, slot, lv.local_slot, id)
	home["hunt"] = {}
	home.reel_t = 0.0
	var steps := 0
	while steps < 120 and SiteDoors.is_shut(_site(), id):
		best._search(home)
		steps += 1
	_ok("SD6", not SiteDoors.is_shut(_site(), id) and steps > 5, "on his way home one with hands opens it (%d steps of a tenth of a second)" % steps)
	await _reset()

	# SD8 a way round of a given length, laid into the ways of the level (the choice is asked for, nobody walks it)
	await _put(sides[1])
	var chooser := _foe("great_beast", _spot(1.0, 1.6), _spot(1.0, 3.2))
	chooser.reel_t = 1.0e9
	SiteDoors.work(sd, slot, lv.local_slot, id)
	var g := best.paths.graph
	var from := best.world_to_cell(sides[0])
	var to := best.world_to_cell(sides[1])
	var ends := [best.paths._near(from), best.paths._near(to)]
	var chose := {}
	for round_m: float in [0.0, 12.0, 60.0]:
		var pid := g.get_available_point_id()
		if round_m > 0.0:
			g.add_point(pid, (g.get_point_position(ends[0]) + g.get_point_position(ends[1])) * 0.5 + Vector3.UP * round_m * 0.5 / ValleySiteDungeons.S)
			g.connect_points(ends[0], pid)
			g.connect_points(pid, ends[1])
		for kind: String in ["great_beast", "outlaw_band"]:
			(chooser.ai as MonsterAI).species_data["archetype_id"] = kind
			chose["%s %d" % [kind, int(round_m)]] = not best._rather_the_door(chooser, best.paths.way(Vector3(chooser.cell), to), to).is_empty()
		if round_m > 0.0:
			g.remove_point(pid)
	_ok("SD8", chose == {"great_beast 0": true, "outlaw_band 0": true, "great_beast 12": false, "outlaw_band 12": true, "great_beast 60": true, "outlaw_band 60": true}, "to the door (metres of the way round, 0 none): %s" % str(chose))
	await _reset()

	# SD4 the great beast; iron; the lord of the place
	await _put(sides[1])
	var boar := _foe("great_beast", _spot(1.0, 1.6), _spot(1.0, 3.2))
	lv.site_dungeon_interact()
	var was_bound := bool((best.shut_by_hand.get(id, {bound = false}) as Dictionary).bound)
	if best.shut_by_hand.has(id):
		best.shut_by_hand[id].bound = true
	_ok("SD4", String(best._at_doors(boar, id).how) == "", "bound with iron it holds against the beast")
	boar["db_boss"] = {}
	_ok("SD4", best._at_doors(boar, id).how == &"beat" and float(best._at_doors(boar, id).force) > 0.0, "and not against the lord of the place%s" % (" (this one is bound)" if was_bound else ""))
	boar.erase("db_boss")
	if best.shut_by_hand.has(id):
		best.shut_by_hand[id].bound = false
	var least := whole
	var down := -1.0
	var t3 := 0.0
	while t3 < 14.0 and down < 0.0:
		await physics_frame
		a.vitals.reset()
		t3 += 1.0 / Engine.physics_ticks_per_second
		var n := _voxels()
		if n > 0:
			least = mini(least, n)
		if n == 0:
			down = t3
	_ok("SD4", down > 2.0 and least < whole, "a great beast has it down after %.1f s, and one saw the planks go (%d of %d)" % [down, least, whole])
	_ok("SD4", not SiteDoors.may_swing(_site(), id) and not String(sd.nearest_use(slot, sides[1]).get("id", "")).begins_with("d|"), "a broken door has no leaf to shut")
	_end()


func _end() -> void:
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)

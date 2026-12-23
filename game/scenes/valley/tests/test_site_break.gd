extends SceneTree
## Blows break a dungeon's doors, crates and barrels (SiteBreak, data/combat/destruction.json `places`).
##   SB1  the table: which weapons a locked wooden door gives to, and in how many blows; a crate gives to all in four at most
##   SB2  the hero himself before a locked door, an axe in his hand, the attack key: it takes his blows, opens over the bus,
##        its voxels are gone and the save holds it open; he never had the key
##   SB3  a sword does nothing to it, and he is told
##   SB4  each blow is heard: a dweller near by who had noticed nobody comes; one far off does not
##   SB5  a crate breaks, stays broken when the level is built again and in a saved and read back state; what it held is
##        the same each time and lands in the pack; an old save without the set reads as before
##   SB8  looking into a crate gives what it holds and calls nobody; once only, and a blow after it finds nothing. Breaking
##        never gives more than looking: it spoils about half
##   SB11 web, vines, cloth and rope give to an edge, not to a mace; fire takes the first three; what is bound holds; told once
##   SB10 a blow that bites is seen in the door, and at half it is split through
##   SB9  a door a riddle guards, and the last one before the lord, is bound with iron: it looks it, no axe opens it, the
##        key does; the others have no iron and give. Whoever is in the room behind a door hears the blow on it
##   SB6  a foe in reach comes before the door
##   SB7  combat.destruction off: the wood is left alone
##   SBF  planted: without the thing handed to the swing nothing breaks
## godot --headless --path game --script res://scenes/valley/tests/test_site_break.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _p := 0
var _f := 0
var lv: LivingValley
var sd: ValleySiteDungeons
var a: RigActor


## [voxels of the door still there, lines of sight through it].
func _wood(slot: int, t: Dictionary) -> Array[int]:
	var built: Dictionary = sd.state(slot).built
	var lo: Vector3i = (t.lo as Vector3i) - (built.origin as Vector3i)
	var hi: Vector3i = (t.hi as Vector3i) - (built.origin as Vector3i)
	var along_x := hi.x - lo.x < hi.z - lo.z
	var n := 0
	var through := 0
	for y in range(lo.y, hi.y):
		for w in range(lo.z if along_x else lo.x, hi.z if along_x else hi.x):
			var here := 0
			for d in range(lo.x if along_x else lo.z, hi.x if along_x else hi.z):
				here += int((built.volume as VoxelVolume).get_voxel(d if along_x else w, y, w if along_x else d) != 0)
			n += here
			through += int(here == 0)
	return [n, through]


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if c else "FAIL", id, what])
	_p += int(c)
	_f += int(not c)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1500 s")
		quit(2))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


static func _blows(wid: String, thing: String, heavy: bool) -> int:
	var T: Dictionary = SiteBreak.rules()[thing]
	var w := SiteBreak.work(wid, &"right", String(T["class"]))
	if w < float(T.bites):
		return 0
	if thing != "door":
		w = maxf(w * (1.5 if heavy else 1.0), float(T.whole) * 0.25)
	elif heavy:
		w *= float(SiteBreak.rules().heavy)
	return ceili(float(T.whole) / w - 0.001)


func _table() -> void:
	var bad: Array[String] = []
	for row: Array in [["wpn.heavy.axe", 4, 6], ["wpn.heavy.great_axe", 3, 5], ["wpn.blunt.mace", 4, 6], ["wpn.blunt.maul", 2, 3], ["wpn.polearm.halberd", 3, 5]]:
		var l := _blows(String(row[0]), "door", false)
		var h := _blows(String(row[0]), "door", true)
		print("     %s: door %d light, %d heavy; crate %d" % [row[0], l, h, _blows(String(row[0]), "crate", false)])
		if h < int(row[1]) or l > int(row[2]) or h > l:
			bad.append("%s %d/%d" % [row[0], l, h])
	for wid: String in ["wpn.blade.arming", "wpn.short.dagger", "wpn.polearm.spear", "wpn.unarmed.fists"]:
		if _blows(wid, "door", true) != 0:
			bad.append("%s opens a door" % wid)
		var c := _blows(wid, "crate", false)
		if c < 1 or c > 4:
			bad.append("%s: crate %d" % [wid, c])
	_ok("SB1", bad.is_empty(), "axe, mace, maul and halberd open a door, sword, dagger, spear and fist do not; a crate gives to all %s" % str(bad))


## The first level with a thing of `kind` still whole: {slot, level, thing}.
func _find(kind: String, bound := false) -> Dictionary:
	for e: Dictionary in lv.world.region.design.entrances:
		var s := int(e["slot"])
		var st0 := sd.state(s) if sd != null else {}
		var many := maxi(1, ((st0.get("plan", {}) as Dictionary).get("levels", []) as Array).size())
		for l in many:
			if lv.world.site_dungeon_slot(s, l) == null:
				continue
			sd = lv.world.site_dungeons
			for t: Dictionary in SiteBreak.things(sd, s):
				if String(t.kind) == kind and (kind != "door" or (String(t.id).begins_with("lock:") and bool(t.get("bound", false)) == bound)):
					var at := _before(s, t)
					if at.is_finite():
						return {slot = s, level = l, thing = t, at = at}
	return {}


## A place to stand a sword's length before thing `t`, looking at it.
func _before(s: int, t: Dictionary) -> Vector3:
	var origin: Vector3i = ((sd.slots[s] as Dictionary).built as Dictionary).get("origin", Vector3i.ZERO)
	var lo := sd.cell_world(s, Vector3((t.lo as Vector3i) - origin))
	var hi := sd.cell_world(s, Vector3((t.hi as Vector3i) - origin))
	var mid := (lo + hi) * 0.5
	var space := lv.get_world_3d().direct_space_state
	for k: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var half := absf((hi - lo).dot(k)) * 0.5
		var other := (hi - lo).length() if half * 2.0 > 1.0 else 0.0         # (the door's own plane is no side to stand on)
		if String(t.kind) == "door" and other > 0.0:
			continue
		var p := Vector3(mid.x, lo.y + 0.4, mid.z) + k * (half + 0.9)
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 0.8, 0.0), p - Vector3(0.0, 1.0, 0.0), 1)
		var hit := space.intersect_ray(q)
		var clear := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 0.7, 0.0), Vector3(mid.x, p.y + 0.7, mid.z) + k * (half + 0.06), 1)).is_empty()
		if not hit.is_empty() and clear and absf((hit.position as Vector3).y - lo.y) < 0.3:
			return (hit.position as Vector3) + Vector3(0.0, 0.05, 0.0)
	return Vector3.INF


func _stand(f: Dictionary) -> void:
	lv.world.teleport_player(a, f.at)
	lv._in_dungeon = true
	await _frames(8)
	_face(f)
	await _frames(2)


func _face(f: Dictionary) -> void:
	var origin: Vector3i = ((sd.slots[int(f.slot)] as Dictionary).built as Dictionary).get("origin", Vector3i.ZERO)
	var c := sd.cell_world(int(f.slot), (Vector3(f.thing.lo) + Vector3(f.thing.hi)) * 0.5 - Vector3(origin))
	var to := c - a.global_position
	a.face_yaw = atan2(to.x, to.z)
	a.rotation.y = a.face_yaw


func _give(base: String) -> void:
	var g := PlayerGear.of(lv.session, lv.local_slot)
	var it := GearMaker.make(g.ledger.data, base, GearMaker.context(lv.session, int(g.ledger.slot_state(lv.local_slot)["person_id"])))
	var r := g.take_new(it)
	g.equip(int(r["item_id"]))
	lv.valley_gear.sync()
	await _frames(4)


func _hush(slot: int) -> void:
	var b: Variant = (sd.slots[slot] as Dictionary).get("bestiary", null)
	if b is DungeonBestiary:
		for rec: Dictionary in (b as DungeonBestiary).occupants:
			rec.reel_t = 1.0e9


var cuts: Array[StringName] = []         # the ways he struck, blow by blow


## He swings by his own body: [blows struck, last answer of the wood].
func _swing(f: Dictionary, most: int, dir := &"auto") -> Array:
	var n := 0
	var last := {}
	while n < most and not (sd.slots[int(f.slot)].cleared as Dictionary).has(String(f.thing.id)):
		_face(f)
		a.vitals.reset()
		(lv.dungeon_fight()._st(lv.local_slot).last as Dictionary).erase("thing_blow")
		a.command(&"attack_press", {"dir": dir})
		await _frames(2)
		a.command(&"attack_release")
		for i in 150:
			await physics_frame
			if i > 20 and a.fsm.state == ActionFSM.State.IDLE:
				break
		n += 1
		last = (lv.dungeon_fight()._st(lv.local_slot).last as Dictionary).get("thing_blow", {})
		cuts.append(a.fsm.dir)
	return [n, last]


## Is `line` on the screen, or was it in this last while?
func _told(line: String) -> bool:
	for n: Node in lv.hud.find_children("*", "Label", true, false):
		if (n as Label).text.contains(line):
			return true
	for n: Node in lv.hud.find_children("*", "RichTextLabel", true, false):
		if (n as RichTextLabel).get_parsed_text().contains(line) or (n as RichTextLabel).text.contains(line):
			return true
	return false


## SB8: his hand in a crate, by the key.
func _look_in() -> void:
	var k := _find("barrel")
	if k.is_empty():
		k = _find("crate")
	if k.is_empty():
		_ok("SB8", false, "there is one to look into")
		return
	var slot := int(k.slot)
	var st := sd.state(slot)
	var id := String(k.thing.id)
	await _stand(k)
	_hush(slot)
	var foes: Variant = st.get("bestiary", null)
	if foes is DungeonBestiary:
		for rec: Dictionary in (foes as DungeonBestiary).occupants:
			rec.awake = false
			rec.called_slot = -1
	# straight to the thing: a clue or a chest in reach would come first at the key
	var u := SiteBreak.unlooked_near(sd, slot, a.global_position)
	_ok("SB8", String(u.get("id", "")) == "t|" + id and sd.use_prompt(slot, u).contains("Look inside"), "in reach of the hand he is asked to look inside (%s)" % str(u))
	var r := sd.use_point(slot, "t|" + id, lv.local_slot)
	var called := foes is DungeonBestiary and (foes as DungeonBestiary).occupants.any(func(o: Dictionary) -> bool: return int(o.called_slot) >= 0)
	_ok("SB8", bool(r.ok) and String(r.text) != "" and not called, "he looks (%s) and nobody hears it" % String(r.text))
	_ok("SB8", not bool(sd.use_point(slot, "t|" + id, lv.local_slot).ok) and String(SiteBreak.unlooked_near(sd, slot, a.global_position).get("id", "")) != "t|" + id, "a second look is not offered")
	await _give("wpn.heavy.axe")
	var s := await _swing(k, 5)
	_ok("SB8", bool((s[1] as Dictionary).get("broken", false)) and String(s[1].found) == "" and not bool(s[1].spoiled), "broken after it, it holds nothing more %s" % str(s[1]))


## SB11: web, vines, cloth, rope: rows as the level will bring them, hung in the open before a crate's place.
func _soft() -> void:
	var k := _find("crate")
	if k.is_empty():
		k = _find("barrel")
	if k.is_empty():
		_ok("SB11", false, "there is a place to hang them")
		return
	var slot := int(k.slot)
	await _stand(k)
	_hush(slot)
	var built: Dictionary = (sd.slots[slot] as Dictionary).built
	var heard: Array[String] = []
	var hear := func(_s: int, id: String, kind: String, by: int) -> void: heard.append("%s/%s/%d" % [id, kind, by])
	sd.thing_broken.connect(hear)
	var face := Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw))
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var c0 := sd.cell_world(slot, Vector3.ZERO)
	var one := sd.cell_world(slot, Vector3.ONE) - c0
	var at := (a.global_position + face * 0.8 - c0) / one
	var lo := Vector3i(roundi(at.x) - 3, roundi(at.y), roundi(at.z) - 3) + origin
	var hi := lo + Vector3i(6, 24, 6)
	var row := func(kind: String, bound: bool, n: int) -> Dictionary:
		var b := {id = "%s:test/%d" % [kind, n], room = "", kind = kind, lo = lo, hi = hi, bound = bound, soft = n}
		(built.get_or_add("breakables", []) as Array).append(b)
		return {slot = slot, thing = b, at = k.at}
	var n := 0
	for kind: String in ["web", "vines", "cloth", "rope"]:
		n += 1
		var f: Dictionary = row.call(kind, false, n)
		await _give("wpn.blunt.mace")
		var past := 0                                      # (a cut goes by a thin thing now and then: till one meets it)
		var m := await _swing(f, 1)
		while (m[1] as Dictionary).is_empty() and past < 6:
			past += 1
			m = await _swing(f, 1)
		var blunt := not (m[1] as Dictionary).is_empty() and not bool((m[1] as Dictionary).get("bites", true)) and _told(String((SiteBreak.rules().soft.text as Dictionary).blunt))
		await _give("wpn.short.dagger")
		var s := await _swing(f, 8)
		_ok("SB11", blunt and bool((s[1] as Dictionary).get("broken", false)) and heard.count("%s/%s/%d" % [f.thing.id, kind, lv.local_slot]) == 1, "%s: a mace does nothing, a dagger is through in %d; told once (the mace: %s after %d that went by, said %s; heard %d)" % [kind, s[0], m[1], past, _told(String((SiteBreak.rules().soft.text as Dictionary).blunt)), heard.count("%s/%s/%d" % [f.thing.id, kind, lv.local_slot])])
	var held: Dictionary = row.call("web", true, 5)
	var h := await _swing(held, 2)
	SiteBreak.burn(sd, slot, 0, a.global_position + face * 0.8 + Vector3.UP * 0.5)
	_ok("SB11", not bool((h[1] as Dictionary).get("bites", true)) and not (sd.slots[slot].cleared as Dictionary).has(String(held.thing.id)), "one that is bound gives neither to a blade nor to fire")
	(built.breakables as Array).erase(held.thing)
	var burns: Dictionary = row.call("vines", false, 6)
	var rope: Dictionary = row.call("rope", false, 7)
	var foes: Variant = (sd.slots[slot] as Dictionary).get("bestiary", null)
	var bolt := {position = a.global_position + face * 0.8 + Vector3.UP * 0.5, variant = "spell_bolt", element = "arcane", attacker_slot = 0, damage = 0.0}
	if foes is DungeonBestiary:
		(foes as DungeonBestiary).register_projectile_hit(bolt)
		var cold := not (sd.slots[slot].cleared as Dictionary).has(String(burns.thing.id))
		for el: String in DungeonBestiary.ELEMENT_DTYPE:
			if String(DungeonBestiary.ELEMENT_DTYPE[el]) == "heat":
				bolt.element = el
		var hp0 := a.vitals.hp
		(foes as DungeonBestiary).register_projectile_hit(bolt)
		for i in 180:
			await physics_frame
		_ok("SB11", a.vitals.hp >= hp0, "it burns away an arm's length from him and he is not burnt: %.0f of %.0f health after 3 s" % [a.vitals.hp, hp0])
		var cleared: Dictionary = sd.slots[slot].cleared
		_ok("SB11", cold and cleared.has(String(burns.thing.id)) and not cleared.has(String(rope.thing.id)), "a bolt of flame (%s) takes the vines, another does not; the rope holds" % bolt.element)
	else:
		_ok("SB11", false, "nobody lives here to hear the bolt fall")
	(built.breakables as Array).erase(rope.thing)
	sd.thing_broken.disconnect(hear)


var _plain_iron := -1.0                 # of the plain door, before it is broken (-1: none was looked at)


## The voxels of a door that are iron, as a share of it.
func _iron(slot: int, t: Dictionary) -> float:
	var built: Dictionary = sd.state(slot).built
	var o: Vector3i = built.origin
	var ids: Array = (built.pal as VoxelPalette).groups[&"iron"]
	var n := 0
	var fe := 0
	for x in range(int(t.lo.x), int(t.hi.x)):
		for y in range(int(t.lo.y), int(t.hi.y)):
			for z in range(int(t.lo.z), int(t.hi.z)):
				var v := (built.volume as VoxelVolume).get_voxel(x - o.x, y - o.y, z - o.z)
				if v == 0:
					continue
				n += 1
				fe += int(v in ids)
	return float(fe) / float(maxi(n, 1))


func _bound_door(save: SiteDungeonSave) -> void:
	var d := _find("door", true)
	_ok("SB9", not d.is_empty(), "there is a door bound with iron (%s)" % str(d.get("thing", {}).get("id", "")))
	if d.is_empty():
		return
	var slot := int(d.slot)
	var site := String(sd.state(slot).site_id)
	var ref := String(d.thing.id).substr(5)
	var look := _iron(slot, d.thing)
	await _stand(d)
	var foes: Variant = sd.state(slot).get("bestiary", null)
	var e := SiteMission._edge_by_id(sd.state(slot).plan, String(d.thing.edge))
	if foes is DungeonBestiary:
		var behind := 0
		for rec: Dictionary in (foes as DungeonBestiary).occupants:
			rec.awake = false
			rec.called_slot = -1
			behind += int(String(rec.room_id) in [String(e.a), String(e.b)])
		var came := SiteBreak.hear(sd.state(slot), sd, slot, a.global_position, lv.local_slot, 0.0, String(d.thing.edge))
		_ok("SB9", came == behind, "of those behind the door all hear it, however far (%d of %d)" % [came, behind])
	_hush(slot)
	await _give("wpn.heavy.great_axe")
	var s := await _swing(d, 9)
	_ok("SB9", bool((s[1] as Dictionary).get("bound", false)) and not save.is_lock_open(site, ref) and _told(String(SiteBreak.rules().text.bound)), "nine blows of a great axe do nothing to it, and he is told (%d)" % int(s[0]))
	var r := sd.use_point(slot, "lock:" + ref, lv.local_slot)
	_ok("SB9", not bool(r.ok) and String(r.text) == String(SiteBreak.rules().text.bound_lock), "the lock says that it is the key it wants")
	save.take_key(lv.local_slot, site, ref)
	_ok("SB9", bool(sd.use_point(slot, "lock:" + ref, lv.local_slot).ok) and save.is_lock_open(site, ref), "and the key opens it")
	var plain := _plain_iron
	_ok("SB9", look > 0.3 and plain >= 0.0 and plain < 0.05, "iron in the bound door %.2f, in the plain one %.2f" % [look, plain])


func _run() -> void:
	print("== test_site_break ==")
	_table()
	OS.set_environment("REALM_REGION", "1")
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("site_break_tmp")
	lv.valley_seed = 1
	lv.autosave_root = tmp.path_join("saves")
	lv.prefs_dir = tmp.path_join("prefs")
	lv.enable_autosave = false
	lv.session_config["loot_without_page"] = true
	root.add_child(lv)
	await _frames(10)
	a = lv.player_actor
	lv.world.arrival_timeout_s = 280.0
	lv.world.ensure_dungeon(0)
	for e: Dictionary in lv.world.region.design.entrances:
		lv.world.site_dungeon_slot(int(e["slot"]))
	sd = lv.world.site_dungeons
	await _frames(3)
	var save := SiteDungeonSave.of(lv.session)

	var d := _find("door")
	_ok("SB2", not d.is_empty(), "there is a locked wooden door to try (%s)" % str(d.get("thing", {}).get("id", "")))
	if not d.is_empty():
		var slot := int(d.slot)
		var site := String(sd.state(slot).site_id)
		var id := String(d.thing.id)
		await _stand(d)
		_ok("SB2", lv.site_dungeon_slot_here() == slot and String(lv.fight_things(lv.local_slot, 1.8).get("id", "")) == id, "the door is what stands before him")
		_plain_iron = _iron(slot, d.thing)
		var b: Variant = sd.state(slot).get("bestiary", null)
		# SB6: one of the dwellers set between him and the door, and put back
		var tried := false
		if b is DungeonBestiary and not (b as DungeonBestiary).occupants.is_empty():
			tried = true
			var one: Dictionary = (b as DungeonBestiary).occupants[0]
			var was: Vector3 = one.cell
			one.cell = (b as DungeonBestiary).world_to_cell(a.global_position + Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw)) * 0.5)
			var met := lv.dungeon_fight().pick_target(lv.local_slot, 2.0, 0.3)
			one.cell = was
			var gone := lv.dungeon_fight().pick_target(lv.local_slot, 2.0, 0.3)
			_ok("SB6", not met.is_empty() and not met.has("thing") and gone.is_empty(), "with a foe in reach the swing goes to him (%s); planted: without him to nobody, and the door is next" % str(met.get("id", "none")))
		_ok("SB6", tried, "there was a dweller to set before the door")
		# SB4 first, while everybody still sleeps
		if b is DungeonBestiary and (b as DungeonBestiary).occupants.size() >= 2:
			var occ: Array = (b as DungeonBestiary).occupants
			for rec: Dictionary in occ:
				rec.awake = false
				rec.called_slot = -1
				rec.reel_t = 1.0e9
			var at := (b as DungeonBestiary).cell_to_world(occ[0].cell)
			var near := 0
			for rec: Dictionary in occ:
				near += int((b as DungeonBestiary).cell_to_world(rec.cell).distance_to(at) <= 3.0)
			var came := SiteBreak.hear(sd.state(slot), sd, slot, at, lv.local_slot, 3.0)
			_ok("SB4", came == near and came >= 1 and occ.any(func(r: Dictionary) -> bool: return int(r.called_slot) == lv.local_slot), "a blow at one's feet calls the %d who stand within 3 m of %d" % [came, occ.size()])
		_hush(slot)
		await _give("wpn.blade.arming")
		var s := await _swing(d, 3)
		_ok("SB3", int(s[0]) == 3 and not (s[1] as Dictionary).is_empty() and not bool(s[1].bites) and not save.is_lock_open(site, id.substr(5)), "three cuts of a sword do nothing to it %s" % str(s[1]))
		_ok("SB3", _told(String(SiteBreak.rules().text.stout)), "and he is told what it wants")
		# SB7 off
		var ov: Dictionary = lv.session.game_session.config_overrides
		ov["combat.destruction"] = "off"
		_ok("SB7", lv.fight_things(lv.local_slot, 1.8).is_empty(), "with the rule off no blow meets the wood")
		ov.erase("combat.destruction")
		# SBF planted: the thing kept from the swing
		await _give("wpn.heavy.axe")
		ov["combat.destruction"] = "off"
		var none := await _swing(d, 6)
		_ok("SBF", int(none[0]) == 6 and (none[1] as Dictionary).is_empty() and not save.is_lock_open(site, id.substr(5)), "planted: kept from the swing, the door stands after six blows of the axe")
		ov.erase("combat.destruction")
		var had := save.has_key(lv.local_slot, site, id.substr(5))
		var origin: Vector3i = (sd.state(slot).built as Dictionary).origin
		var whole := _wood(slot, d.thing)
		var one := await _swing(d, 1)
		var bitten := _wood(slot, d.thing)
		var two := await _swing(d, 1)
		var split := _wood(slot, d.thing)
		_ok("SB10", bitten[0] < whole[0] and split[0] < bitten[0] and split[0] > whole[0] * 0.8, "each blow is seen in the door: %d voxels of wood, %d, %d" % [whole[0], bitten[0], split[0]])
		_ok("SB10", whole[1] == 0 and split[1] > bitten[1] and split[1] - bitten[1] >= SiteBreak.NOTCH_MIN, "a slit through it, wider with the next blow (%.2f whole: %d, %d)" % [float(two[1].share), bitten[1], split[1]])
		s = await _swing(d, 9)
		s[0] = int(s[0]) + int(one[0]) + int(two[0])
		var c := (d.thing.lo as Vector3i) - origin
		_ok("SB2", not had and save.is_lock_open(site, id.substr(5)) and (sd.state(slot).built.volume as VoxelVolume).get_voxel(c.x, c.y, c.z) == 0,
			"%d blows of an axe and the door is down, without the key" % int(s[0]))
		_ok("SB2", int(s[0]) >= 3 and int(s[0]) <= 8, "as many blows as an axe takes (%d)" % int(s[0]))

	var k := _find("crate")
	if k.is_empty():
		k = _find("barrel")
	_ok("SB5", not k.is_empty(), "there is a crate or a barrel to try (%s)" % str(k.get("thing", {}).get("id", "")))
	if not k.is_empty():
		var slot := int(k.slot)
		var st := sd.state(slot)
		var site := String(st.site_id)
		var id := String(k.thing.id)
		await _stand(k)
		_hush(slot)
		print("     %s stands %.2f m high, he is in place %d of %d" % [id, float(k.thing.hi.y - k.thing.lo.y) * sd.cell_world(slot, Vector3.UP).distance_to(sd.cell_world(slot, Vector3.ZERO)), lv.site_dungeon_slot_here(), slot])
		cuts.clear()
		var side := await _swing(k, 1, &"right")
		var s := await _swing(k, 5)
		print("     a cut to the side: %s; then %s" % [str(side[1]), str(cuts.slice(1))])
		_ok("SB5", cuts.size() > 1 and cuts.slice(1).all(func(c: StringName) -> bool: return c == &"overhead"), "at what stands low he strikes from above")
		_ok("SB5", (save.site_state(site).get("broken", []) as Array).has(id), "%d blows and it is broken (%s)" % [int(s[0]), str(s[1])])
		sd.unmount(slot)
		lv.world.site_dungeon_slot(slot, int(k.level))
		var again: Array = SiteBreak.things(sd, slot).filter(func(t: Dictionary) -> bool: return String(t.id) == id)
		_ok("SB5", again.is_empty(), "the level built again has it broken still")
		var twin := SiteDungeonSave.new()
		twin.load_shared_dict(JSON.parse_string(JSON.stringify(save.save_shared_dict())))
		_ok("SB5", (twin.site_state(site).get("broken", []) as Array).has(id), "saved and read back it is broken")
		_ok("SB5", not SiteDungeonSave.new().site_state(site).has("broken"), "a place where nothing broke is saved as before")
		# what they hold: count over many names, the same for the same name
		var led := PlayerGear.of(lv.session, lv.local_slot).ledger
		var n0 := (led.slot_state(lv.local_slot).get("items", {}) as Dictionary).size() if led.slot_state(lv.local_slot).get("items", {}) is Dictionary else 0
		var held := 0
		for i in 40:
			held += int(SiteBreak._found(sd, "probe", lv.local_slot, "crate:%d" % i, false) != "")
		print("     40 crates: %d held something (items in the pack %d before)" % [held, n0])
		_ok("SB5", held >= 8 and held <= 30 and SiteBreak._found(sd, "probe", lv.local_slot, "crate:3", false) == SiteBreak._found(sd, "probe", lv.local_slot, "crate:3", false), "some hold a small thing, the same one each time (%d of 40)" % held)
		var whole := 0
		var lost := 0
		for i in 200:
			var q := SiteBreak._found(sd, "probe", lv.local_slot, "barrel:%d" % i, false)
			var w := SiteBreak._found(sd, "probe", lv.local_slot, "barrel:%d" % i, true)
			whole += int(q != "")
			lost += int(q != "" and w == SiteBreak.SPOILED)
			if w != SiteBreak.SPOILED and w != q:
				lost = -10000
		_ok("SB8", lost > whole / 4 and lost < whole * 3 / 4, "of %d that held something the blow spoiled %d, and gave nothing the hand would not have" % [whole, lost])
		await _look_in()
		await _soft()
		await _bound_door(save)
	root.remove_child(lv)
	lv.free()
	await process_frame
	OS.move_to_trash(tmp)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(0 if _f == 0 else 1)

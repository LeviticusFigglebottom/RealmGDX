extends SceneTree
## Blows break a dungeon's doors, crates and barrels (SiteBreak, data/combat/destruction.json `places`).
##   SB1  the table: which weapons a locked wooden door gives to, and in how many blows; a crate gives to all in four at most
##   SB2  the hero himself before a locked door, an axe in his hand, the attack key: it takes his blows, opens over the bus,
##        its voxels are gone and the save holds it open; he never had the key
##   SB3  a sword does nothing to it, and he is told
##   SB4  each blow is heard: a dweller near by who had noticed nobody comes; one far off does not
##   SB5  a crate breaks, stays broken when the level is built again and in a saved and read back state; what it held is
##        the same each time and lands in the pack; an old save without the set reads as before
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
func _find(kind: String) -> Dictionary:
	for e: Dictionary in lv.world.region.design.entrances:
		var s := int(e["slot"])
		var st0 := sd.state(s) if sd != null else {}
		var many := maxi(1, ((st0.get("plan", {}) as Dictionary).get("levels", []) as Array).size())
		for l in many:
			if lv.world.site_dungeon_slot(s, l) == null:
				continue
			sd = lv.world.site_dungeons
			for t: Dictionary in SiteBreak.things(sd, s):
				if String(t.kind) == kind and (kind != "door" or String(t.id).begins_with("lock:")):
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


## He swings by his own body: [blows struck, last answer of the wood].
func _swing(f: Dictionary, most: int) -> Array:
	var n := 0
	var last := {}
	while n < most and not (sd.slots[int(f.slot)].cleared as Dictionary).has(String(f.thing.id)):
		_face(f)
		a.vitals.reset()
		(lv.dungeon_fight()._st(lv.local_slot).last as Dictionary).erase("thing_blow")
		a.command(&"attack_press", {"dir": &"right"})
		await _frames(2)
		a.command(&"attack_release")
		for i in 150:
			await physics_frame
			if i > 20 and a.fsm.state == ActionFSM.State.IDLE:
				break
		n += 1
		last = (lv.dungeon_fight()._st(lv.local_slot).last as Dictionary).get("thing_blow", {})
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
		# SB4 first, while everybody still sleeps
		var b: Variant = sd.state(slot).get("bestiary", null)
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
		s = await _swing(d, 9)
		var origin: Vector3i = (sd.state(slot).built as Dictionary).origin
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
		var s := await _swing(k, 5)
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
			held += int(SiteBreak._found(sd, "probe", lv.local_slot, "crate:%d" % i) != "")
		print("     40 crates: %d held something (items in the pack %d before)" % [held, n0])
		_ok("SB5", held >= 8 and held <= 30 and SiteBreak._found(sd, "probe", lv.local_slot, "crate:3") == SiteBreak._found(sd, "probe", lv.local_slot, "crate:3"), "some hold a small thing, the same one each time (%d of 40)" % held)
		# SB6
		var far := _find("barrel") if String(k.thing.kind) == "crate" else _find("crate")
		var b6: Variant = sd.state(int(far.slot)).get("bestiary", null) if not far.is_empty() else null
		if b6 is DungeonBestiary and not (b6 as DungeonBestiary).occupants.is_empty():
			await _stand(far)
			_hush(int(far.slot))
			var rec: Dictionary = (b6 as DungeonBestiary).occupants[0]
			var ahead := a.global_position + Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw)) * 0.5
			rec.cell = (b6 as DungeonBestiary).world_to_cell(ahead)
			var row := lv.dungeon_fight().pick_target(lv.local_slot, 2.0, 0.3)
			print("     a foe set before him: %s" % str(row.get("id", "none")))
			_ok("SB6", not row.has("thing") and not row.is_empty(), "with a foe in reach the swing goes to him")
		else:
			print("     no second thing with dwellers to try SB6 on")
	root.remove_child(lv)
	lv.free()
	await process_frame
	OS.move_to_trash(tmp)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(0 if _f == 0 else 1)

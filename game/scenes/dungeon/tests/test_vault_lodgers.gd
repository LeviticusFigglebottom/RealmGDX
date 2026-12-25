extends SceneTree
## Cloud DB, spec ledger P42: the ooze of the Sunken Vault's cell block (VaultLodgers). Headless, about a minute.
##   VL1  one ooze lies in the cell block, on the floor a body reaches on foot from the hall; the doors on the way are not
##        locked, and the bones in the hall are the bones alone
##   VL2  the clue comes first: at the guardroom's gate, before the ooze notices, a line tells of the eaten sword, once
##   VL3  three strikes with an iron blade by the hero's own swing (DungeonFight): three steps of corrosion on that blade,
##        said on its card (ItemCard.warnings), and it has worn
##   VL4  three strikes with a wooden club and three with a blade of bone: no corrosion, no word of it on the card
##   VL5  its touch: an iron breastplate over the chest takes a step for each blow that lands, a leather one none; a blow
##        held off with the iron blade bites the blade
##   VL6  the pack goes home as it is: VaultJourney.purse_out carries the corrosion (the journey's own save road)
##   VP1  planted: an ooze that eats wood too (VaultLodgers.fault "eats_all") is caught by VL4's own check
##   godot --headless --path game --script res://scenes/dungeon/tests/test_vault_lodgers.gd

var _passed := 0
var _failed := 0
var d: Node3D = null
var vf: VaultFight = null
var hero: RigActor = null
var led: ItemLedger = null
var gear: PlayerGear = null


func _ok(tag: String, cond: bool, detail: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", tag, detail])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Cells a body walks to from `from` over the vault's voxels (4 a step, 6 up or down, 28 of air), until `goals` are met.
static func way_over(b: DungeonBuilder, from: Vector3i, goals: Array[Vector3i]) -> Array[bool]:
	var met: Array[bool] = []
	met.resize(goals.size())
	var seen := {}
	var stand := func(x: int, y: int, z: int) -> int:
		for dy: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6]:
			if b.solid(x, y + dy - 1, z) and not b.solid(x, y + dy, z):
				for up in range(4, 29, 4):
					if b.solid(x, y + dy + up, z):
						return -1
				return y + dy
		return -1
	var open: Array[Vector3i] = [from]
	seen[Vector2i(from.x, from.z)] = true
	var i := 0
	while i < open.size() and met.has(false):
		var p := open[i]
		i += 1
		for g in goals.size():
			if absi(p.x - goals[g].x) <= 6 and absi(p.z - goals[g].z) <= 6 and absi(p.y - goals[g].y) <= 8:
				met[g] = true
		for s: Vector2i in [Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, 4), Vector2i(0, -4)]:
			var k := Vector2i(p.x + s.x, p.z + s.y)
			if seen.has(k):
				continue
			var y: int = stand.call(k.x, p.y, k.y)
			if y < 0 or (stand.call(p.x + s.x / 2, p.y, p.z + s.y / 2) as int) < 0:
				continue
			seen[k] = true
			open.append(Vector3i(k.x, y, k.y))
	return met


func _arm(base: String, tier := "", material := "") -> ItemModel:
	var it := GearMaker.make(led.data, base, {"seed": 1, "person": 1, "salt": base.length(), "place": "", "wealth": "middling"}, {"tier": tier} if tier != "" else {})
	if material != "":
		it.craft_profile["dominant_material"] = material
	led.add_item(0, it)
	var r := gear.equip(it.item_id)
	if not bool(r.get("ok", false)):
		print("     not worn: %s %s" % [it.display_name, str(r)])
	gear.sync_loadout(d.get("vault_loadout"))
	return it


## Stands the hero a metre north of the ooze, in its sight, and swings once.
func _strike(rec: Dictionary) -> Dictionary:
	var ai: MonsterAI = rec.ai
	ai.hp = ai.max_hp
	rec.reel_t = 0.0
	var at := vf.lodgers.bestiary.cell_to_world(rec.cell as Vector3)
	hero.global_position = at + Vector3(0.0, 0.05, -1.1)
	hero.face_yaw = 0.0
	hero.rotation.y = 0.0
	hero.hp = hero.max_hp
	var pc: PlayerController = d.get("vault_hero_pc")
	pc.cam_yaw = PI
	pc.cam_pitch = 0.0
	return vf.fight.perform_swing(0, false)


static func steps(it: ItemModel) -> int:
	return int(it.condition.get("corrosion_steps", 0))


static func card(it: ItemModel) -> String:
	return "; ".join(PackedStringArray(ItemCard.warnings(it)))


func _run() -> void:
	print("== test_vault_lodgers ==")
	d = (load("res://scenes/dungeon/dungeon.tscn") as PackedScene).instantiate() as Node3D
	d.set("player_session_override", 1)
	root.add_child(d)
	var t0 := Time.get_ticks_msec()
	while d.get("vault_hero") == null and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	await _frames(8)
	d.call("mount_vault_fight", false)
	vf = d.get("vault_fight") as VaultFight
	hero = d.get("vault_hero") as RigActor
	var lod: VaultLodgers = vf.lodgers if vf != null else null
	if lod == null or hero == null:
		_ok("VL1", false, "the vault did not open with its lodgers")
		_finish()
		return
	vf.set_process(false)                  # the test keeps the time
	led = (d.get("vault_hud_ctx") as Dictionary).get("ledger") as ItemLedger
	gear = PlayerGear.new(led, 0)

	var best := lod.bestiary
	var ooze: Dictionary = {}
	for rec: Dictionary in best.occupants:
		if String(rec.species) == "ooze":
			ooze = rec
	var b: DungeonBuilder = d.get("builder")
	var cell := Vector3i(ooze.cell as Vector3) if not ooze.is_empty() else Vector3i.ZERO
	var met := way_over(b, Vector3i(280, DungeonBuilder.FY, 270), [Vector3i(VaultLodgers.CLUE_VOX), cell])
	var shut := 0
	var doors := 0
	for dr: Dictionary in b.anchors.doors:
		var h: Vector3 = dr.hinge
		for at: Vector3 in [Vector3(418, 48, 330), Vector3(514, 48, 390)]:
			if Vector2(h.x, h.z).distance_to(Vector2(at.x, at.z)) < 20.0:
				doors += 1
				shut += 1 if bool(dr.get("locked", false)) else 0
	var bones_only := vf.bestiary.occupants.all(func(r: Dictionary) -> bool: return String(r.species) == "skeleton")
	_ok("VL1", not ooze.is_empty() and not met.has(false) and doors >= 2 and shut == 0 and bones_only and String(ooze.get("room_id", "")) == "block",
		"an ooze at %s; on foot from the hall to the clue and to it: %s; %d doors on the way, %d locked" % [str(cell), str(met), doors, shut])

	hero.global_position = lod.to_world(Vector3(496, DungeonBuilder.FY, 372)) + Vector3(0, 0.05, 0)
	lod.tick(0.05, vf.rows(), false)
	lod.tick(0.05, vf.rows(), false)
	_ok("VL2", lod.said.size() == 1 and lod.said[0] == VaultLodgers.line("ooze_clue") and lod.said[0].contains("eaten") and not bool(ooze.awake),
		"at the gate: %s; the ooze awake: %s" % [str(lod.said), str(ooze.awake)])

	var blade := _arm("wpn.blade.arming", "iron")
	var clean := card(blade)
	var full := int(blade.condition["durability_hits"])
	var hits := 0
	for _i in 3:
		hits += 1 if bool(_strike(ooze).get("hit", false)) else 0
	_ok("VL3", hits == 3 and steps(blade) == 3 and card(blade).contains("rust") and not clean.contains("rust") and int(blade.condition["durability_hits"]) < full and lod.said.size() == 2,
		"%d strikes with %s: %d steps; its card: '%s'; %d of %d left; told: %s" % [hits, blade.display_name, steps(blade), card(blade), int(blade.condition["durability_hits"]), full, lod.said.back()])

	var club := _arm("wpn.blunt.club")
	hits = 0
	for _i in 3:
		hits += 1 if bool(_strike(ooze).get("hit", false)) else 0
	var bone := _arm("wpn.blade.chopper", "", "mon.bone")
	for _i in 3:
		hits += 1 if bool(_strike(ooze).get("hit", false)) else 0
	var in_hand_ok := lod.in_hand(0) == bone
	_ok("VL4", hits == 6 and in_hand_ok and spared([club, bone]) and steps(blade) == 3,
		"%d strikes with wood and bone: %d and %d steps; cards '%s', '%s'" % [hits, steps(club), steps(bone), card(club), card(bone)])

	# its touch
	gear.equip(blade.item_id)
	gear.sync_loadout(d.get("vault_loadout"))
	var plate := _arm("arm.breastplate", "iron")
	ooze.reel_t = 0.0
	var real: Dictionary = best.call(&"_blow", ooze, hero, 6.0)      # one of its own blows, on the standing hero
	var by_blow := steps(plate)
	_touch(ooze, "hit")
	var bitten := steps(plate)
	_touch(ooze, "dodged")
	_touch(ooze, "missed")
	var dodged := steps(plate) == bitten
	var held := steps(blade)
	_touch(ooze, "blocked")
	var guard := steps(blade) == held + 1 and steps(plate) == bitten
	gear.unequip(gear.slot_of(plate.item_id))
	var hide := _arm("arm.jerkin")
	_touch(ooze, "hit")
	_ok("VL5", String(real.get("result", "")) == "hit" and by_blow == 1 and bitten == 2 and dodged and guard and steps(hide) == 0 and steps(plate) == bitten and card(plate).contains("rust"),
		"%s: its own blow (%s) %d step, %d after a second, none for a miss; held off with the blade %d -> %d; %s %d" % [plate.display_name, String(real.get("result", "")), by_blow, bitten, held, steps(blade), hide.display_name, steps(hide)])

	# home
	var vj := VaultJourney.new()
	vj.ledger = led
	vj.slot = 0
	vj.scene = d
	var out := vj.purse_out()
	vj.free()
	var home := ItemLedger.new(CraftingData.new(), 1)
	var r := home.from_slot_save_dict(0, out.get("ledger_out", {}))
	var there := home.get_item(0, blade.item_id)
	_ok("VL6", bool(r.get("ok", false)) and there != null and steps(there) == steps(blade) and card(there) == card(blade), "at home the blade's card says '%s'" % (card(there) if there != null else "nothing"))

	# planted
	VaultLodgers.fault = "eats_all"
	gear.equip(club.item_id)
	gear.sync_loadout(d.get("vault_loadout"))
	for _i in 3:
		_strike(ooze)
	VaultLodgers.fault = ""
	_ok("VP1", not spared([club]), "planted: an ooze that eats wood leaves %d steps on the club, and VL4's check sees it" % steps(club))
	_finish()


static func spared(items: Array) -> bool:
	return items.all(func(it: ItemModel) -> bool: return steps(it) == 0 and not card(it).contains("rust"))


func _touch(ooze: Dictionary, result: String) -> void:
	vf.lodgers.bestiary.enemy_attack_resolved.emit({"species": "ooze", "attacker_id": String(ooze.id), "result": result, "hp_lost": 5.0})


func _finish() -> void:
	d.queue_free()
	await _frames(4)
	print("SUMMARY test_vault_lodgers: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

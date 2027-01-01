extends SceneTree
## The friendly bout ends when it is over, and a shield is worth holding (QA playtest 2). In the live valley, against Ser
## Aldric's own blows:
##   BT1  the hero stands and loses: the bout ends the moment he is down, Aldric steps back, he gets up whole and is let be
##   BT2  a cut at Aldric after it starts no new bout and hurts nobody; asking does
##   BT3  a bout nobody wins ends by the clock; one the hero walks away from ends too
##   BT4  while a lesson on the straw men is open, a shot that strikes him is no assault: he steps out of the line, and goes back
##        to his post when it is learnt (planted: without a lesson the third cut calls the watch)
##   GD1  a whole bout's ten blows on a heater held to them cost at most 15 health, and stamina; the same on each shield
##   GD2  the sword alone lets more through than any shield; no guard takes them all
##   GD3  a guard with no stamina left breaks; a shield slung on the back stops nothing
##   NM1  what a fallen foe leaves is told by the name of what the hero gets, and no name reads like code
## godot --headless --path game --script res://scenes/valley/tests/test_bout_and_guard.gd

const BLOWS := 10
const BLOW := 21.0               # Ser Aldric's heavier cuts, unarmoured

var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor
var ce: ValleyCombatEncounters


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _phys(n: int) -> void:
	for i in n:
		await physics_frame


func _aldric() -> Dictionary:
	return ce._targets_by_id["duelist_ser_aldric"]


## A cut at Ser Aldric from where he is struck at: within a step of him and toward him, wherever the bout has left the two. (It went to the
## north whoever stood where, and reached him one time in two.)
func _cut() -> Dictionary:
	var to: Vector3 = _aldric()["pos"]
	var way := Vector3(to.x - a.global_position.x, 0.0, to.z - a.global_position.z)
	if way.length() > 1.3:
		lv.world.teleport_player(a, to - way.normalized() * 1.2 + Vector3.UP * 0.05)
	way = way.normalized() if way.length() > 0.01 else Vector3.FORWARD
	return ce.apply_player_melee_hit(to + Vector3.UP, way, lv.weapon_loadout.get_active_moveset(), a.global_position)


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var base := OS.get_user_data_dir().path_join("test_bout_and_guard")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _phys(30)
	a = lv.player_actor
	ce = lv.combat_encounters
	if lv.ai_director != null:
		lv.ai_director.set_hour(12.0)
	ce.set_duelist_present(true)
	await _guards()
	await _bouts()
	await _pupil()
	_names()
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	for i in 5:
		await process_frame
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)


func _stand() -> void:
	var at: Vector3 = _aldric()["pos"]
	lv.world.teleport_player(a, at + Vector3(0.0, 0.2, 1.7))
	a.face_yaw = PI
	lv.player_ctrl.cam_yaw = 0.0       # and his eyes with him: the key goes by the look
	await _phys(5)


## The key beside him is his talk, and the bout is a row of it, taken there (never a blow by the key alone).
func _ask() -> void:
	for _k in 3:                   # (what he has to say himself may come first)
		if await _ask_once():
			return
		await _phys(60)


func _ask_once() -> bool:
	lv.action_context_interact()
	await _phys(6)
	var t := ValleyTalk.of(lv)
	var label := WilkinLine.words("keep.aldric_bout")
	for more: String in ["", "card:more"]:
		if more != "":
			t.choose(more)
		for m: Dictionary in t.last_response.get("menu", []):
			if String(m.get("label", "")) == label:
				t.choose(String(m["id"]))
				t.choose(TalkScenes.ROW + "now")
				t.close()
				await _phys(4)
				for _i in 90:
					if bool(_aldric()["spar_active"]):
						return true
					await physics_frame
				return false
	print("     no row for a bout: ", (t.last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m.get("label", ""))))
	t.close()
	await _phys(4)
	return false


func _bouts() -> void:
	await _stand()
	await _ask()
	_ok("BT1", bool(_aldric()["spar_active"]), "he asks for the bout in Ser Aldric's talk")
	# ---- one rule for every fight: nothing is offered while it runs, everything again after it
	var said := 0
	var acted := false
	for i in 90:
		await physics_frame
		await process_frame
		if not bool(_aldric()["spar_active"]):
			break
		if i >= 6:            # the screen follows the fight by a frame or two
			said += int(lv.interact_prompt() != "" or lv.hud.prompt_text() != "")
	lv.action_context_interact()
	acted = ValleyTalk.of(lv).is_open()
	ValleyKeyGate.planted_fight_talks = true
	await process_frame
	var planted := lv.interact_prompt()
	ValleyKeyGate.planted_fight_talks = false
	await process_frame
	_ok("BT4", said == 0 and not acted and ValleyKeyGate.fight_on(lv) == &"bout", "all through the bout no words for the key, and the key does nothing (%d frames with words)" % said)
	_ok("BT4", planted != "" and lv.interact_prompt() == "", "planted, the old way: \"%s\" stands there" % planted)
	var n := 0
	while not a.is_down() and n < 60 * 90:
		await physics_frame
		n += 1
	_ok("BT1", a.is_down(), "standing still he loses it after %.0f s" % (n / 60.0))
	var gap := ce._flat_dist(_aldric()["pos"], a.global_position)
	await _phys(20)                       # (the beat of the last blow holds both of them first)
	_ok("BT1", not bool(_aldric()["spar_active"]) and String(_aldric()["state"]) == "parted", "the bout is over with him on the ground (Aldric: %s)" % _aldric()["state"])
	# (the last blow may throw him out of earshot: he is laid beside him, so that the prompt is wanting for the right reason)
	print("     the last blow left them %.1f m apart" % ce._flat_dist(_aldric()["pos"], a.global_position))
	var lay := a.global_position
	lv.world.teleport_player(a, (_aldric()["pos"] as Vector3) + Vector3(0.0, 0.2, 1.7))
	await _phys(5)
	_ok("BT1", a.is_down() and lv.interact_prompt() != "" and lv.hud.prompt_text() == "", "no prompt on the screen while he lies there (standing it were: %s; %.1f m off)" % [lv.interact_prompt(), ce._flat_dist(_aldric()["pos"], a.global_position)])
	lv.world.teleport_player(a, lay)
	lv.action_context_interact()
	ce.start_sparring_duel()
	_ok("BT1", not bool(_aldric()["spar_active"]) and not (_aldric()["actor"] as RigActor).anim.ready, "no new bout can be asked for from the ground, and his blade hangs")
	await _phys(80)
	var gap2 := ce._flat_dist(_aldric()["pos"], a.global_position)
	_ok("BT1", gap2 > gap + 0.8, "Aldric steps back from him, %.1f m to %.1f" % [gap, gap2])
	await _phys(90)
	_ok("BT1", not a.is_down() and a.vitals.hp >= a.vitals.max_hp - 0.5, "he is up again, health %.0f" % a.vitals.hp)
	lv.world.teleport_player(a, (_aldric()["pos"] as Vector3) + Vector3(0.0, 0.2, 1.7))
	await _phys(30)
	_ok("BT1", lv.hud.prompt_text() != "", "and up again beside him he reads it (%s)" % lv.hud.prompt_text())
	# a foe of any other kind, by the row the lock and the lens know him by
	var foe := {"id": "test_foe", "valid": true, "aggro": true, "hostile": true, "height": 1.7, "radius": 0.35}
	var here := {"on": true}
	lv.player_ctrl.lock.providers.append(func(_slot: int) -> Array: return [foe] if here.on else [])
	var by := {}
	for at: float in [3.0, 9.0]:
		for boss: bool in [false, true]:
			foe["boss"] = boss
			foe["feet"] = a.global_position + Vector3(at, 0.0, 0.0)
			foe["point"] = foe["feet"] + Vector3.UP
			await process_frame
			await process_frame
			by["%s %d m" % ["boss" if boss else "foe", int(at)]] = [String(ValleyKeyGate.fight_on(lv)), lv.interact_prompt() == ""]
	foe["boss"] = false
	foe["feet"] = a.global_position + Vector3(3.0, 0.0, 0.0)
	foe["point"] = (foe["feet"] as Vector3) + Vector3.UP
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(0.2, 6.0, 8.0)
	wall.add_child(cs)
	lv.add_child(wall)
	wall.global_position = a.global_position + Vector3(1.4, 0.0, 0.0)
	await _phys(3)
	await process_frame
	_ok("BT4", ValleyKeyGate.fight_on(lv) == &"", "a foe awake behind a wall is no fight")
	wall.queue_free()
	await _phys(3)
	# the Flagon's door, with the same foe two metres behind him
	var stood := a.global_position
	var fd := FlagonDoor.of(lv).entry()
	a.global_position = fd["outside"]
	foe["boss"] = false
	foe["feet"] = a.global_position + (fd.get("out_dir", Vector3.FORWARD) as Vector3) * 2.0
	foe["point"] = (foe["feet"] as Vector3) + Vector3.UP
	# A journey from before the town's own hall has a door with a key: its words stand, foe or no foe.
	var rooms := lv.session.rooms_rev
	lv.session.rooms_rev = RoomsSwitch.OLD
	await _phys(3)
	await process_frame
	var pick: Dictionary = lv.key_use().get("pick", {})
	_ok("BT4", ValleyKeyGate.fight_on(lv) == &"foes" and String(pick.get("kind", "")) == "flagon_door" and lv.interact_prompt() != "", "an old journey: with a foe two metres behind him the Flagon's door is no less a door (%s)" % lv.interact_prompt())
	# A journey of today walks in through an open doorway: no key, so no words, and nothing holds him back from it.
	lv.session.rooms_rev = RoomsSwitch.NEW_JOURNEYS
	await _phys(3)
	await process_frame
	var fought := ValleyKeyGate.fight_on(lv)
	var od: Vector3 = fd["out_dir"]
	var to: Vector3 = (fd["door"] as Vector3) - od * 2.0
	for i in 240:
		var way := Vector3(to.x - a.global_position.x, 0.0, to.z - a.global_position.z)
		if way.length() < 0.3:
			break
		a.velocity = way.normalized() * 2.4 + Vector3.DOWN
		a.move_and_slide()
		foe["feet"] = a.global_position + od * 2.0
		foe["point"] = (foe["feet"] as Vector3) + Vector3.UP
		await physics_frame
	_ok("BT4", FlagonDoor.of(lv).own_hall() and fought == &"foes" and bool(lv.world.landscape.call(&"in_tavern", a.global_position)),
		"a new journey: with the foe at his back he walks in through the open door (%.1f m past it)" % ((fd["door"] as Vector3) - a.global_position).dot(od))
	lv.session.rooms_rev = rooms
	_ok("BT4", ValleyKeyGate.fight_keeps(lv, {"kind": "gear_heap"}) and not ValleyKeyGate.fight_keeps(lv, {"kind": "talk"}), "a weapon at his feet may be taken up, a neighbour is left alone")
	a.global_position = stood
	await _phys(3)
	here.on = false
	await process_frame
	await process_frame
	_ok("BT4", by == {"foe 3 m": ["foes", true], "boss 3 m": ["boss", true], "foe 9 m": ["", false], "boss 9 m": ["boss", true]} and lv.interact_prompt() != "",
		"a foe at him and a boss across the hall silence the key, a foe far off does not, and gone it speaks again (%s)" % str(by))
	_ok("BT4", ValleyKeyGate.fight_keeps(lv, {"kind": "talk"}) and not ValleyKeyGate.yields(lv, 0.0), "out of a fight the key is anybody's")
	var least := a.vitals.hp
	var swung := false
	for i in 60 * 30:
		await physics_frame
		least = minf(least, a.vitals.hp)
		swung = swung or String(_aldric()["state"]) in ["windup", "active"]
	_ok("BT1", not (_aldric()["actor"] as RigActor).anim.ready, "and his blade and shield still hang")
	_ok("BT1", least >= a.vitals.max_hp - 0.5 and not swung, "half a minute beside him: not one blow, health never under %.0f" % least)
	var hit := _cut()
	await _phys(60)
	_ok("BT2", not bool(_aldric()["spar_active"]) and float(_aldric()["hp"]) >= float(_aldric()["max_hp"]) and String(hit.get("reason", "")) == "no_bout", "a cut at him starts no bout and does him no harm (%s)" % hit.get("reason", "landed"))
	var dl := lv.session.deeds as ValleyDeeds
	var before := dl.log.size()
	for i in 2:
		_cut()
		if i == 0:
			_ok("BT2", dl.log.size() == before, "the second cut is a warning")
	await _phys(5)
	var last: Dictionary = dl.log[-1] if dl.log.size() > before else {}
	_ok("BT2", String(last.get("kind", "")) == "Assault" and int(last.get("victim", 0)) != 0, "the third is an assault the watch hears of (%s)" % last.get("kind", "none"))
	var minutes := 0
	while dl.arrest_goal(lv.local_slot).is_empty() and minutes < 24 * 60:
		dl.advance_minutes(60)
		minutes += 60
	_ok("BT2", not dl.arrest_goal(lv.local_slot).is_empty(), "and a watchman takes the warrant after %d minutes of the valley's day (%s)" % [minutes, dl.arrest_goal(lv.local_slot).get("guard_name", "nobody")])
	await _stand()
	await _ask()
	_ok("BT2", bool(_aldric()["spar_active"]), "asked, he fights again")
	for _w in 30:
		if (_aldric()["actor"] as RigActor).anim.ready:
			break
		await physics_frame
	_ok("BT2", (_aldric()["actor"] as RigActor).anim.ready, "and is on his guard for it")
	_aldric()["spar_t"] = ValleyCombatEncounters.SPAR_MAX_S - 0.05
	await _phys(8)
	_ok("BT3", not bool(_aldric()["spar_active"]) and String(_aldric()["state"]) == "parted", "the clock ends a bout nobody has won")
	await _phys(int(60 * ValleyCombatEncounters.PARTED_S) + 10)
	ce.start_sparring_duel()
	# He walks off thirty metres and stands there, as a man does who wants the smith. Ser Aldric comes after him.
	var from: Vector3 = _aldric()["pos"]
	var way := Vector3(-from.x, 0.0, -from.z).normalized()             # toward the green
	if a.global_position.distance_to(from) > 4.0:
		lv.world.teleport_player(a, from + way * 1.5 + Vector3.UP * 0.1)
	var gone := 0.0
	var t := 0
	var nearest := INF
	while bool(_aldric()["spar_active"]) and t < 60 * 40:
		await physics_frame
		t += 1
		if gone < 30.0:
			gone += 3.0 / 60.0
			var q := from + way * (1.5 + gone)
			a.global_position = Vector3(q.x, float(lv.world.ground_y_at(q.x, q.z)) + 0.05, q.z)
		else:
			nearest = minf(nearest, ce._flat_dist(_aldric()["pos"], a.global_position))
		a.vitals.hp = a.vitals.max_hp
	_ok("BT3", not bool(_aldric()["spar_active"]) and t < 60 * 30, "he walked thirty metres off: over after %.0f s, with Ser Aldric %.0f m behind him (measured from him, nobody ever left)" % [t / 60.0, nearest])
	await _phys(5)
	_ok("BT3", ValleyKeyGate.fight_on(lv) != &"bout" and ValleyKeyGate.fight_keeps(lv, {"kind": "talk"}), "and the town's keys are his again")
	var off := (_aldric()["pos"] as Vector3).distance_to(_aldric()["home_pos"])
	for _k in 60 * 40:
		if (_aldric()["pos"] as Vector3).distance_to(_aldric()["home_pos"]) < 1.5:
			break
		await physics_frame
	_ok("BT3", off > 5.0 and (_aldric()["pos"] as Vector3).distance_to(_aldric()["home_pos"]) < 1.5, "and Ser Aldric walks back to his post (%.0f m off when it ended, %.1f m now)" % [off, (_aldric()["pos"] as Vector3).distance_to(_aldric()["home_pos"])])


## Four shots along one line at Ser Aldric at his post: {watch: how often he called it, said, off: metres out of the line}.
func _shots(pupil: bool) -> Dictionary:
	var f := _aldric()
	f["pos"] = f["home_pos"]
	f["state"] = "idle"
	f.erase("strays")
	f.erase("aside_at")
	ce.pupil_fn = func() -> bool: return pupil
	var out := {"watch": 0, "said": []}
	var hear := func(t: String, w: bool) -> void:
		out["watch"] = int(out["watch"]) + int(w)
		(out["said"] as Array).append(t)
	ce.duelist_said.connect(hear)
	var dir := Vector3(0.6, 0.0, 0.8)
	for _i in 4:
		if (Vector3((f["pos"] as Vector3) - (f["home_pos"] as Vector3)).cross(dir)).length() < 0.6:      # the shot flies where he stood
			ce._apply_damage_to_target(f, {"raw_damage": 20.0, "source": "arrow", "hit_stop_ms": 0, "hit_dir": dir, "attacker_slot": lv.local_slot})
		await _phys(60 * 2)
	ce.duelist_said.disconnect(hear)
	var gone := (f["pos"] as Vector3) - (f["home_pos"] as Vector3)
	gone.y = 0.0
	out["off"] = gone.cross(dir).length()
	return out


func _pupil() -> void:
	var asks := ce.pupil_fn.is_valid()
	var was := ce.pupil_fn
	var planted := await _shots(false)
	var got := await _shots(true)
	ce.pupil_fn = func() -> bool: return false
	for _k in 60 * 10:
		if (_aldric()["pos"] as Vector3).distance_to(_aldric()["home_pos"]) < 1.2:
			break
		await physics_frame
	var home := (_aldric()["pos"] as Vector3).distance_to(_aldric()["home_pos"])
	ce.pupil_fn = was
	_ok("BT4", asks and int(got["watch"]) == 0 and (got["said"] as Array).size() == 1 and float(got["off"]) > 2.0 and home < 1.2 and int(planted["watch"]) == 1,
		"a shot of the lesson at him: %s; back at his post %.1f m; planted, no lesson: %s" % [got, home, planted])


## BLOWS of BLOW on the raised guard, one at a time with the wind back: {lost, stamina, results}.
func _take(shield_id: String, guard := true, stamina := -1.0) -> Dictionary:
	a.rig.hold(&"weapon_l", WeaponMeshFactory.build_shield_item(shield_id, WeaponMeshFactory.map_shield_id_to_kind(shield_id)) if shield_id != "" else null)
	a.vitals.reset()
	var lost := 0.0
	var spent := 0.0
	var how := {}
	for i in BLOWS:
		a.fsm.revive()
		a.vitals.hp = a.vitals.max_hp
		a.vitals.stamina = a.vitals.max_stamina if stamina < 0.0 else stamina
		a.fsm.set_block(guard)
		a._block_t = 99.0
		var st0 := a.vitals.stamina
		var dir := -(a.global_basis.z)
		var r := a.receive_hit({attacker = null, attacker_id = 99, target = a, target_id = a.actor_id, zone = &"torso", bone = &"", point = a.global_position,
			from = a.global_position - dir, dir = dir, push = dir, swing = &"right", heavy = false, family = &"blade", kind = &"swing", style = &"simple",
			stance = &"guard", from_back = false, damage = BLOW, dtype = "cut", knock = 0.0, poise = 5.0})
		how[r] = int(how.get(r, 0)) + 1
		lost += a.vitals.max_hp - a.vitals.hp
		spent += st0 - a.vitals.stamina
	a.vitals.reset()
	a.fsm.revive()
	return {"lost": lost, "stamina": spent, "how": how}


func _guards() -> void:
	await _stand()
	a.input_style = &"simple"
	var worst := 0.0
	for id: String in ["shd.heater", "shd.round", "shd.tower", "shd.buckler"]:
		var r := _take(id)
		worst = maxf(worst, r.lost)
		_ok("GD1", float(r.lost) <= 15.0 and int((r.how as Dictionary).get(&"blocked", 0)) == BLOWS and float(r.stamina) > 60.0, "%s: ten blows of %.0f cost %.1f health and %.0f stamina" % [id, BLOW, r.lost, r.stamina])
	var own := a.weapon                   # (he sets out with a knife)
	a.weapon = WeaponMeshFactory.build_item("", "arming_sword")
	a.add_child(a.weapon)
	var sword := _take("")
	a.weapon.free()
	_ok("GD2", float(sword.lost) > worst * 2.0 and float(sword.lost) <= BLOWS * BLOW * 0.27, "the sword alone lets %.1f through, for %.0f stamina" % [sword.lost, sword.stamina])
	for two: String in ["great_dane_axe", "halberd"]:
		a.weapon = WeaponMeshFactory.build_item("", two)
		a.add_child(a.weapon)
		var r2 := _take("")
		a.weapon.free()
		_ok("GD2", float(r2.lost) <= BLOWS * BLOW * 0.27 and float(r2.stamina) > float(sword.stamina) * 0.99, "%s alone: %.1f through, %.0f stamina" % [two, r2.lost, r2.stamina])
	a.weapon = WeaponMeshFactory.build_item("", "rondel_dagger")
	a.add_child(a.weapon)
	var knife := _take("")
	a.weapon.free()
	a.weapon = own
	_ok("GD2", float(knife.lost) > float(sword.lost) * 1.5, "a dagger alone is a poor guard: %.1f" % knife.lost)
	var bare := _take("shd.heater", false)
	_ok("GD2", float(bare.lost) > 200.0, "planted: no guard, %.1f" % bare.lost)
	var tired := _take("shd.heater", true, 5.0)
	var home := floori(BLOWS / 3.0)       # each third in a row comes through (vitals.json guard.press_home)
	_ok("GD3", int((tired.how as Dictionary).get(&"guard_break", 0)) == int(BLOWS) - home and int((tired.how as Dictionary).get(&"hit", 0)) == home,
		"without stamina the guard breaks, and each third blow comes through: %s" % tired.how)
	a.rig.hold(&"weapon_l", WeaponMeshFactory.build_shield_item("shd.heater", "heater_shield"))
	var on_arm := a.arm_shield()
	a.rig.sling(&"bow_draw")
	_ok("GD3", not on_arm.is_empty() and a.arm_shield().is_empty(), "slung on the back it is no guard")
	a.rig.sling(&"")
	lv.action_select_weapon_slot(1)


func _names() -> void:
	var eb := ValleyEconomyBinding.of(lv)
	var data := CraftingData.new()
	var coded: Array = []
	for id: String in data.loot_items:
		var row: Dictionary = data.loot_items[id]
		if bool(row.get("unique", false)) and id in ["victim_belongings", "shiny_hoard", "stolen_tools"] and String(row.get("display_name", "")) == "":
			coded.append(id)
	_ok("NM1", coded.is_empty(), "every find that reads like code has a name of its own %s" % [coded])
	var told := 0
	var wrong: Array = []
	for lair in 60:
		var r := LootRoller.roll_hoard(data, "victims_pile", 7, 0x7000 + lair, "underdeep", "the barrow", 300, 1000, {"looter_id": 1001})
		r["slot"] = lv.local_slot
		var got := eb.award_hoard_result(lv.local_slot, r)
		var text := DungeonBestiary._loot_text({"display_name": "Bone Guard"}, r)
		for iid: int in got.get("item_ids", []):
			var it := eb.ledger().get_item(lv.local_slot, iid)
			told += 1
			if it == null or not text.contains(it.display_name):
				wrong.append([it.display_name if it != null else "?", text])
			if text.contains("Victim Belongings"):
				wrong.append(text)
	_ok("NM1", told >= 5 and wrong.is_empty(), "%d finds told by the name of what he got %s" % [told, wrong.slice(0, 3)])

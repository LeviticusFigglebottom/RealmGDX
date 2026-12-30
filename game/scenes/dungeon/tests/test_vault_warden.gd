extends SceneTree
## The Vault Warden fought with the sword (VaultWardenFight on cloud DB's boss layer), in the vault with its hero.
##   VW1  the card holds his words and two answers, no numbers; taking him on brings the statue off its plinth
##   VW2  each of his five strokes hurts a hero who stands still, and none hurts one who gives its answer: a guard for the
##        cuts, a step off the line for the overhead and the thrust, a step back from the great sweep
##   VW3  planted: the wrong answer does not serve (a guard against the great sweep, a step back from the thrust)
##   VW4  every tell is long enough to read, and longer by the lit braziers
##   VW5  the five raised poses are told apart by where the halberd's point is
##   VW18 a blow is told in full the first time, in short the second, then only after it has hurt twice running (or always,
##        by the preference); VW19 whoever beat him has a free hand for the seal, and his weapon again afterwards
##   VW6  half his health: the shield falls; no health: he kneels, the seal is given and saved, the shield goes back up
##   VW8  in the fight no prompt offers E and the plates in the floor sleep; after it both are as before
##   VW10 to VW14  his words, what asking changes, beaten stays beaten and the plates know the seal, struck down he wakes at
##        the way in, who draws off is come for, and with his four fires lit he is relieved without a blow
##   VW16 the warning's light does not paint him
##   VW15 the words under a blow are that blow's
##   VW18 he holds the seal out until it is taken, and until then the hall offers nothing else
##   VW7  walking off yields, falling loses: no seal, he is home, and he can be taken on again; a save in mid-fight
##        gives no seal and leaves him to be fought
## godot --headless --path game --script res://scenes/dungeon/tests/test_vault_warden.gd -- --player-session

const LAUNCHER_SCRIPT := preload("res://scenes/launcher.gd")
const DUNGEON_SCRIPT := preload("res://scenes/dungeon/dungeon.gd")
const DT := 1.0 / 60.0

var seen := {}                           # moments his body was shown in
var _passed := 0
var _failed := 0
var vf: VaultFight
var wf: VaultWardenFight
var hz: DungeonHazardsWarden
var hero: RigActor


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print(("  [PASS] " if cond else "  [FAIL] ") + msg)


func _run() -> void:
	var launcher: RealmLauncher = LAUNCHER_SCRIPT.new()
	launcher.prefs_dir = "user://vault_warden_tmp/prefs"
	launcher.saves_root = "user://vault_warden_tmp/saves"
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	root.get_tree().node_added.connect(func(n: Node) -> void:
		if n.get_script() == DUNGEON_SCRIPT and int(n.get(&"player_session_override")) < 0:
			n.set(&"player_session_override", 1))
	root.add_child(launcher)
	for i in 3:
		await process_frame
	launcher.start_world_from_config({"mode": "new_game", "scene": RealmLauncher.SCENE_DUNGEON, "theme_id": "fantasy", "slot": 0, "use_disk_cache": false})
	var t_wait := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_wait < 120000:
		var w0: Node = launcher.active_world
		if w0 != null and is_instance_valid(w0) and w0.get("vault_hero") != null:
			break
		await process_frame
	var dung := launcher.active_world as Node3D
	if dung == null or dung.get("vault_hero") == null:
		_ok(false, "the vault opens with its hero")
		quit(1)
		return
	dung.call("mount_vault_fight", false)
	vf = dung.get("vault_fight")
	hz = dung.get("hazards_warden")
	hero = dung.get("vault_hero")
	for i in 200:
		if vf.warden != null:
			break
		await process_frame
	wf = vf.warden
	_ok(wf != null and hz.live_duel.is_valid(), "VW1 with a hero in the vault the duel is his to fight")
	if wf == null:
		quit(1)
		return

	# ---------------------------------------------------------------- VW1
	hero.global_position = hz.get_warden_position() + Vector3(1.6, 0.05, 1.6)
	hz.open_warden_duel_panel(0)
	var ids := func() -> Array: return (wf.words(0).choices as Array).map(func(c: Dictionary) -> String: return String(c.id))
	var first: Array = ids.call()
	var greet := String(wf.words(0).body)
	hz._on_card_choice("ask")
	var told := String(wf.words(0).body)
	_ok(hz.is_panel_open and first == ["live", "ask", "leave"] and told != greet and told.length() > 60 and not (ids.call() as Array).has("ask") and wf._names_answers(0),
		"VW10 he can be asked what he guards: he answers, and from then on his blows name their answers (%s)" % str(first))
	wf.answer("relieve", 0)
	_ok(wf.done == "" and not wf.active, "VW10 planted: with his fires out nobody relieves him")
	hz._on_card_choice("live")
	_ok(not hz.is_panel_open and wf.active and hz.get_warden_duel_state(0).status == "active", "VW1 \"Draw, and face him\" closes the card and he is on")
	vf.set_process(false)
	wf.set_process(false)
	wf.show_headless = true
	hero.set_physics_process(false)
	_tick(90)
	var piv: Node3D = hz._warden_body_pivot
	_ok(Vector2(piv.position.x, piv.position.z).length() > 0.7, "VW1 the statue stands off its plinth (%.1f m)" % Vector2(piv.position.x, piv.position.z).length())

	var plate := hz.get_trap_position("trap_0")
	var on_plate := hz.check_step_hazards(plate, 0)
	_ok(dung.foe_on_him() and String(on_plate.get("reason", "")) == "asleep", "VW8 while he fights nothing offers E, and a plate underfoot is still")
	# ---------------------------------------------------------------- VW2, VW3, VW4
	var answers := {"overhead": "side", "left_cut": "guard", "thrust": "side", "right_cut": "guard", "great_sweep": "back"}
	var tells := {}
	var tips := {}
	for id: String in answers:
		var still := _stroke(id, "")
		var met := _stroke(id, String(answers[id]))
		tells[id] = still.tell
		tips[id] = still.tip
		_ok(still.stroke == id and float(still.lost) > 0.5 and float(met.lost) < float(still.lost) * 0.45 and (answers[id] == "guard" or float(met.lost) <= 0.0),
			"VW2 %s: %.1f to one who stands still, %.1f to one who %s (tell %.2f s)" % [id, still.lost, met.lost, {"side": "steps aside", "guard": "guards", "back": "steps back"}[answers[id]], still.tell])
	var guard_sweep := _stroke("great_sweep", "guard")
	var back_thrust := _stroke("thrust", "back_little")
	_ok(String(guard_sweep.result) == "guard_break" and float(back_thrust.lost) > 0.5, "VW3 planted: a guard against the sweep: %s (staggered, open to the next); half a step back from the thrust costs %.1f" % [guard_sweep.result, back_thrust.lost])
	var shortest := 9.0
	for id: String in tells:
		shortest = minf(shortest, tells[id])
	for b: String in DungeonHazardsWarden.BRAZIER_ORDER:
		if not hz.is_brazier_lit(b):
			hz._braziers[b]["lit"] = true
	var lit := _stroke("great_sweep", "back")
	_ok(shortest >= 0.6 and float(lit.tell) > float(tells.great_sweep) + 0.1, "VW4 the shortest tell is %.2f s; the sweep's %.2f s is %.2f with every brazier lit" % [shortest, tells.great_sweep, lit.tell])

	# ---------------------------------------------------------------- VW15: what is said under a blow is of that blow
	var warns := func(hush: bool) -> Array:
		wf._told.erase("great_sweep")
		wf._told["overhead"] = 2
		_stroke("great_sweep", "back")
		var under_sweep := _strip()
		wf._warned = wf._warned and hush
		_stroke("overhead", "side")
		return [under_sweep, _strip()]
	var w1: Array = warns.call(true)
	var w2: Array = warns.call(false)
	_ok(String(w1[0]).begins_with("No guard will hold that.") and String(w1[0]).contains("The Vault Warden turns") and String(w1[1]) == "" and String(w2[1]).begins_with("No guard"),
		"VW15 the sweep's warning opens with what to do and is gone under the next blow; planted: left alone it stands there still (%s)" % str(w1))

	# ---------------------------------------------------------------- VW18: told in full once, in short once, then left to be read
	wf._told.clear()
	wf._hurt_run.clear()
	var hear := func(id: String, how: String) -> String:
		var from := wf.lines.size()
		_stroke(id, how)
		return " | ".join(wf.lines.slice(from))
	var one: String = hear.call("overhead", "side")
	var two: String = hear.call("overhead", "side")
	var three: String = hear.call("overhead", "side")
	var four: String = hear.call("overhead", "stand")
	var five: String = hear.call("overhead", "stand")
	var six: String = hear.call("overhead", "side")
	var seven: String = hear.call("overhead", "side")
	_ok(one.contains("The Vault Warden raises") and two == "Meet it." and three == "" and four == "" and five == "" and six == one and seven == "",
		"VW18 the first overhead in full (\"%s\"), the second in short (\"%s\"), then nothing; hurt by it twice running he is told again (\"%s\"), and once he has met it no more (\"%s\")" % [one, two, six, seven])

	# ---------------------------------------------------------------- VW23: his shield works for him, and the hero can tell when it does not
	var shielded := wf.boss_rec()
	var cut := func(when: String) -> Array:
		_stroke("left_cut", "stand")
		(shielded.ai as MonsterAI).hp = (shielded.ai as MonsterAI).max_hp
		shielded.hold_t = 0.5 if when == "arm" else 0.0
		shielded.reel_t = 0.4 if when in ["fallen", "twice"] else 0.0
		wf._since = 2.0
		var fwd := Vector3(sin(float(shielded.yaw)), 0.0, cos(float(shielded.yaw)))
		hero.global_position = vf.bestiary.cell_to_world(shielded.cell) + fwd * (-1.4 if when == "behind" else 1.4)
		var r := vf.bestiary._damage_occupant(shielded, 20.0, "cut", 0, -fwd, 0, "melee")
		if when == "twice":
			shielded.reel_t = 0.4
			r = vf.bestiary._damage_occupant(shielded, 20.0, "cut", 0, -fwd, 0, "melee")
		return [snappedf(float(r.damage), 0.1), bool(r.blocked)]
	var said_n := wf.lines.size()
	var by := {}
	for when: String in ["shield", "arm", "fallen", "behind", "twice"]:
		by[when] = cut.call(when)
	_ok(bool(by.shield[1]) and bool(by.twice[1]) and [by.arm, by.fallen, by.behind].all(func(b: Array) -> bool: return not b[1] and float(b[0]) > float(by.shield[0]) * 4.0),
		"VW23 a cut on his raised shield rings and does little; with his arm up, his blow fallen, or from behind it bites, once an opening: %s" % str(by))
	_ok(" ".join(wf.lines.slice(said_n)).contains("His shield takes it"), "VW23 and the first time he is told when to strike")

	# ---------------------------------------------------------------- VW5
	var nearest := 9.0
	var pair := ""
	for a: String in tips:
		for b: String in tips:
			if a < b:
				var d := (tips[a] as Vector3).distance_to(tips[b])
				if d < nearest:
					nearest = d
					pair = "%s and %s" % [a, b]
	_ok(nearest > 0.7, "VW5 raised, the halberd's point is somewhere else for every stroke (nearest: %s, %.1f m apart) %s" % [pair, nearest, str(tips)])

	# ---------------------------------------------------------------- VW6
	var rec := wf.boss_rec()
	var ai: MonsterAI = rec.ai
	_hit_to(0.45)
	_tick(5)
	var down := wf._shield_parent != null and wf.fight.phase == 1
	var sh := hz._warden_shield
	var drawn := sh.find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return (m as MeshInstance3D).visible and (m as MeshInstance3D).mesh != null and (m as MeshInstance3D).mesh.get_surface_count() > 0)
	down = down and not drawn.is_empty() and absf(sh.global_position.y - hz.get_warden_position().y) < 0.2 and absf(sh.global_basis.y.normalized().y) < 0.1
	_ok(down, "VW6 at half his health the shield is on the floor and the second phase is on")
	var mid := hz.export_state_dict()
	var victories := int(hz.get_slot_profile(0).get("warden_victories", 0))
	_ok(not bool(hz.get_slot_profile(0).get("iron_seal_awarded", false)), "VW7 a save in mid-fight holds no seal")
	hero.global_position = piv.global_position + ((hero.global_position - piv.global_position) * Vector3(1, 0, 1)).normalized() * 0.9
	var close := Vector2(piv.global_position.x - hero.global_position.x, piv.global_position.z - hero.global_position.z).length()
	var armed := hero.rig.held(&"weapon_r") != null
	_hit_to(0.0)
	_tick(4)
	_ok(not wf.active and bool(hz.get_slot_profile(0).get("iron_seal_awarded", false)) and int(hz.get_slot_profile(0).warden_victories) == victories + 1, "VW6 he kneels and the seal is given")
	var after := hz.export_state_dict()
	_tick(60 * 2)
	var gap := Vector2(piv.global_position.x - hero.global_position.x, piv.global_position.z - hero.global_position.z).length()
	_ok(close < 1.2 and gap > 1.5, "VW6 he does not kneel on top of him: %.2f m between them as he fell, %.2f m on his knee" % [close, gap])
	var free := hero.rig.held(&"weapon_r") == null
	_tick(60 * 40)                          # (nobody takes the seal from his hand: he holds it OFFER_S, then stands up)
	_ok(armed and free and hero.rig.held(&"weapon_r") != null, "VW19 the hero's hand is empty while the seal is held out to him, and armed before and after")
	_ok(Vector2(piv.position.x, piv.position.z).length() < 0.1 and wf._shield_parent == null and absf(piv.scale.y - 1.0) < 0.02, "VW6 he walks home and takes his shield up again")
	var refused: Dictionary = wf.begin(0)
	_ok(wf.done == "beaten" and not bool(refused.ok) and not wf.active and (wf.words(0).choices as Array).size() == 1, "VW11 beaten he stays beaten: %s" % str(refused.get("error", "")))
	hero.global_position = plate + Vector3(0.0, 0.05, 0.0)
	_ok(String(hz.check_step_hazards(plate, 0).get("reason", "")) == "asleep", "VW11 the plates in the floor know his seal and lie still")
	_ok(bool(hz.import_state_dict_checked(mid).get("ok", false)) and not bool(hz.get_slot_profile(0).get("iron_seal_awarded", false)), "VW7 loading the save from mid-fight: no seal, he waits")
	_ok(bool(hz.import_state_dict_checked(after).get("ok", false)) and bool(hz.get_slot_profile(0).get("iron_seal_awarded", false)), "VW7 loading the save after it: the seal is kept")

	wf._remember()
	_ok(wf.done == "beaten", "VW11 and after a load he is known for beaten by his seal")
	hz.import_state_dict_checked(mid)
	wf._remember()
	hero.global_position = plate + Vector3(0.0, 0.05, 0.0)
	var bites := hz.check_step_hazards(plate, 0)
	_ok(not dung.foe_on_him() and bool(bites.get("triggered", false)), "VW8 planted: while he keeps his watch and nobody fights him the prompts are there and the same plate bites")
	# ---------------------------------------------------------------- VW7
	hero.global_position = hz.get_warden_position() + Vector3(1.6, 0.05, 1.6)
	var again: Dictionary = wf.begin(0)
	_tick(30)
	hero.global_position = piv.global_position + Vector3(0.15, 0.05, 0.0)
	_tick(45)
	var off := Vector2(piv.global_position.x - hero.global_position.x, piv.global_position.z - hero.global_position.z).length()
	_ok(off > 0.7, "VW20 who stands where he steps down is set beside him, not inside him: from 0.15 m to %.2f m" % off)
	hero.global_position = hz.get_warden_position() + Vector3(VaultWardenFight.YIELD_M + 1.0, 0.0, 0.0)
	_tick(3)
	_ok(bool(again.ok) and not wf.active and hz.get_warden_duel_state(0).status == "retreated" and vf.bestiary.find(VaultWardenFight.BODY_ID).is_empty(), "VW7 walking away yields: he is home, no body left behind")
	hero.global_position = hz.get_warden_position() + Vector3(1.6, 0.05, 1.6)
	for b: String in DungeonHazardsWarden.BRAZIER_ORDER:       # (the hero had lit them all for VW4: now one is his, three are nobody's)
		hz._braziers[b]["lit"] = b == DungeonHazardsWarden.BRAZIER_ORDER[0]
	var third: Dictionary = wf.begin(0)
	var clear := ((vf.bestiary.cell_to_world(wf.boss_rec().cell) - hero.global_position) * Vector3(1.0, 0.0, 1.0)).length()
	_ok(clear >= VaultWardenFight.STEP_CLEAR_M, "VW21 he steps down where the hero is not: %.2f m from him" % clear)
	var lit_before := hz.get_lit_brazier_count()
	var caught: Array[float] = []
	for i in 180:
		_tick(1)
		hero.vitals.reset()
		hero.hp = hero.vitals.hp
		var burning := wf._fires.filter(func(f: Dictionary) -> bool: return (f.node as Node3D).visible)
		if burning.size() > caught.size():
			caught.append(((burning[-1].node as Node3D).global_position - hz.get_warden_position()).length())
	var outward := caught.duplicate()
	outward.sort()
	_ok(caught.size() == DungeonHazardsWarden.BRAZIER_ORDER.size() - lit_before and caught.size() == 3 and caught == outward and hz.get_lit_brazier_count() == lit_before,
		"VW22 his watch-fires catch one after another from him outward, and are none of the hero's: at %s m" % [caught])
	hero.hp = 0.0
	hero.vitals.hp = 0.0
	hero.receive_hit({attacker = null, attacker_id = 0, target = hero, target_id = hero.actor_id, zone = &"torso", bone = &"", point = hero.global_position + Vector3.UP,
		local_point = Vector3.UP, zone_gap = 0.0, from = hero.global_position + Vector3.BACK, dir = Vector3.FORWARD, push = Vector3.FORWARD, swing = &"thrust", heavy = false,
		family = &"fist", kind = &"swing", style = &"simple", stance = &"guard", from_back = false, damage = 500.0, dtype = "cut", knock = 0.1, guard_break = true, poise = 1.0,
		riposte = false, clip_t = 0.0, counter = false, attack_id = "t", attacker_name = "t"})
	_tick(5)
	_ok(bool(third.ok) and hero.is_down() and not wf.active and hz.get_warden_duel_state(0).status == "defeat" and not bool(hz.get_slot_profile(0).get("iron_seal_awarded", false)), "VW7 a hero who falls has lost, and no seal")
	_tick(120)
	_ok(wf._fires.is_empty(), "VW22 and they are out when it is over")
	# ---------------------------------------------------------------- VW12: struck down, he is carried out; VW13: who draws off is come for
	for i in 260:
		vf._process(DT)
	_ok(not hero.is_down() and hero.global_position.distance_to(hz.get_warden_position()) > VaultWardenFight.YIELD_M and not wf.wake(0),
		"VW12 he wakes where he came in, %.1f m from the Warden, once" % hero.global_position.distance_to(hz.get_warden_position()))
	for i in int(VaultFight.WAKE_GRACE_S / DT) + 5:      # and nobody strikes him till his grace is over
		vf._process(DT)
	var slow := 0.0
	var where := ""
	var tried := 0
	var never := 0
	for k in 12:
		var a := TAU * k / 12.0
		var stand := vf.stand_near(hz.get_warden_position() + Vector3(sin(a), 0.0, cos(a)) * 9.0, hz.get_warden_position(), 6.0)
		if stand.x < 0:
			continue
		var far := vf.bestiary.cell_to_world(Vector3(stand))
		if far.distance_to(hz.get_warden_position()) > 10.5:
			continue
		hero.revive(hz.get_warden_position() + Vector3(1.6, 0.05, 1.6), 0.0)
		if not bool(wf.begin(0).ok):
			continue
		tried += 1
		hero.global_position = far
		var took := 0.0
		while took < 30.0 and wf.active and wf.strokes_shown == 0:
			_tick(1)
			took += DT
		if wf.strokes_shown == 0:
			never += 1
		if took > slow:
			slow = took
			where = "%.1f, %.1f" % [far.x - hz.get_warden_position().x, far.z - hz.get_warden_position().z]
		if wf.active:
			wf._home("")
	_ok(tried >= 5 and never == 0 and slow < 12.0, "VW13 whoever draws off inside the hall is come for: from %d places, never from %d, the longest took %.1f s (at %s)" % [tried, never, slow, where])

	# ---------------------------------------------------------------- VW14: his four fires lit, he is relieved
	for b: String in DungeonHazardsWarden.BRAZIER_ORDER:
		hz._braziers[b]["lit"] = true
	wf.asked.clear()
	hz.open_warden_duel_panel(0)
	var offers := (wf.words(0).choices as Array).map(func(c: Dictionary) -> String: return String(c.id))
	hz._on_card_choice("relieve")
	_ok(offers.has("relieve") and offers.has("live") and wf.done == "relieved" and not wf.active and not hz.is_panel_open and bool(hz.get_slot_profile(0).get("iron_seal_awarded", false))
		and String(wf.moment({}, false)[0]) == "kneel", "VW14 with his four fires lit he can be relieved: he kneels and gives his seal without a blow")
	# ---------------------------------------------------------------- VW18: the seal is held out until it is taken
	hero.global_position = hz.get_warden_position() + Vector3(1.6, 0.05, 1.6)
	var early: String = dung._vault_prompt_words()
	_tick(60 * 6)
	var held := wf._body.point("seal")
	var knee: Vector3 = hz._warden_body_pivot.global_position
	var reach := Vector2(held.x - knee.x, held.z - knee.z).length()
	var words: String = dung._vault_prompt_words()
	var no_other: bool = dung.foe_on_him()
	hero.global_position += Vector3(4.0, 0.0, 4.0)
	var from_afar: String = dung._vault_prompt_words()
	hero.global_position -= Vector3(4.0, 0.0, 4.0)
	_ok(early == "" and words == wf._line("take") and words != "" and from_afar == "" and no_other and String(wf.moment({}, false)[0]) == "kneel" and reach > 0.5 and wf._seal_light != null and wf._seal_light.visible,
		"VW18 six seconds on he still kneels and holds the seal %.2f m out before him, lit; the one thing offered is to take it (\"%s\"), from afar nothing" % [reach, words])
	var took := wf.take_seal(0)
	_tick(60 * 8)
	_ok(took and not wf.take_seal(0) and not wf.holds_the_hall() and not wf._seal_light.visible, "VW18 taken, he stands up and goes home, and the hall offers its things again")
	_ok(wf.visor_light(wf.moment({}, false)) == 0.0 and String(hz.check_step_hazards(plate, 0).get("reason", "")) == "asleep", "VW14 his light stays out and the plates lie still")

	# ---------------------------------------------------------------- VW9
	var missing := ["step_down", "stand", "shield_falls", "kneel", "plinth", "overhead", "left_cut", "right_cut", "thrust", "great_sweep"].filter(func(k: String) -> bool: return not seen.has(k))
	_ok(wf._body != null and not piv.visible and missing.is_empty(), "VW9 he is seen as the stone knight and the plates are hidden; every moment of the fight was shown (missing: %s)" % str(missing))
	_ok(_gathers() and wf.visor_light(["kneel", 1.0]) > 0.9 and wf.visor_light(["plinth", 0.0]) <= 0.0, "VW9 the light behind the visor gathers before a blow, stays while he kneels and is out when his watch is over")
	_ok(_false_up(0.8) and not _false_up(0.0), "VW9 a false overhead goes up as `feint` and comes down as the great sweep; planted: with no false stroke marked it does not")
	var l := hz._warden_visor_light
	var skins := wf._body.find_children("*", "GeometryInstance3D", true, false)
	var lit_by := func(o: OmniLight3D) -> int: return skins.filter(func(g: Node) -> bool: return ((g as GeometryInstance3D).layers & o.light_cull_mask) != 0).size()
	_ok(skins.size() >= 2 and wf._edge != null and int(lit_by.call(l)) == 0 and int(lit_by.call(wf._edge)) == skins.size() and (VaultWardenFight.STONE_LAYER & (PlayerController.OWN_VIEW_HIDE | ViewModel.VM_LAYER)) == 0 and wf._edge.light_energy <= 0.34 * maxf(l.light_energy, 0.001) + 0.001,
		"VW16 the light of his visor falls on the hall; on himself a third of it at most (%d parts)" % skins.size())
	print("test_vault_warden: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


## A false stroke of 1.6 s that turns `turns` before it lands, seen through: the moments it shows.
func _false_up(turns: float) -> bool:
	var was := [wf.active, wf._last, wf._false_s]
	wf.active = true
	wf._last = "great_sweep"
	wf._false_s = turns
	var up := wf.moment({hold_t = 1.2, windup_s = 1.6, reel_kind = "", reel_t = 0.0, reel_s = 1.0}, false)
	var turned := wf.moment({hold_t = 0.4, windup_s = 1.6, reel_kind = "", reel_t = 0.0, reel_s = 1.0}, false)
	var lands := wf.moment({hold_t = 0.1, windup_s = 1.6, reel_kind = "", reel_t = 0.0, reel_s = 1.0}, false)
	wf.active = was[0]
	wf._last = was[1]
	wf._false_s = was[2]
	return String(up[0]) == "feint" and float(up[1]) <= VaultWardenBody.FALSE_TURN and String(turned[0]) == "feint" and float(turned[1]) > VaultWardenBody.FALSE_TURN and String(lands[0]) == "great_sweep"


func _strip() -> String:
	var strip := hz.get_slot_caption_strip(0)
	return "" if strip == null or strip._active_captions.is_empty() else String(strip._active_captions[0].raw_text)


func _gathers() -> bool:
	var was := wf.done
	wf.done = ""
	var up := wf.visor_light(["thrust", 0.5]) > 2.0 * wf.visor_light(["stand", 0.0])
	wf.done = was
	return up


func _tick(n: int) -> void:
	for i in n:
		vf.bestiary.tick_combat(DT, vf.rows())
		wf._run(DT) if wf.active else null
		wf._draw(DT)
		wf._show(DT)
		wf._tend_fires(DT)
		if wf._body != null:
			seen[String(wf.moment(wf.boss_rec() if wf.active else {}, false)[0])] = true


## Brings him to `frac` of his health by one blow.
func _hit_to(frac: float) -> void:
	var rec := wf.boss_rec()
	var ai: MonsterAI = rec.ai
	ai.hp = ai.max_hp * maxf(frac, 0.0) + 1.0
	vf.bestiary._damage_occupant(rec, 60.0 if frac <= 0.0 else 1.0, "cut", 0, Vector3.FORWARD, 0, "melee", 0.0)


## He begins the `k`th stroke of his first round on a hero 1.5 m before him, who answers with `how` once he has committed.
## One blow of his by name, in the first half he has it in.
func _stroke(id: String, how: String) -> Dictionary:
	var half := 0
	while not (((wf.card.def as Dictionary).phases[half] as Dictionary).strokes as Array).has(id):
		half += 1
	var best := vf.bestiary
	var rec := wf.boss_rec()
	var ai: MonsterAI = rec.ai
	ai.hp = ai.max_hp
	wf.fight.phase = half
	if half == 0:
		wf._take_shield_up()
	hero.revive(best.cell_to_world(rec.cell) + Vector3(1.3, 0.02, 0.0), 0.0) if hero.is_down() else null
	hero.hp = 100.0
	hero.vitals.hp = 100.0
	hero.vitals.stamina = hero.vitals.max_stamina
	hero.fsm.state = ActionFSM.State.IDLE
	rec.reel_t = 0.0
	rec.hold_t = 0.0
	rec.special = ""
	wf.swing_n = (((wf.card.def as Dictionary).phases[half] as Dictionary).strokes as Array).find(id)
	var from := wf.swing_n
	var guard := 0
	while wf.swing_n == from and guard < 1200:
		var at := best.cell_to_world(rec.cell)
		var side := Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw)))
		hero.global_position = at + side * 1.5
		hero.face_yaw = float(rec.yaw) + PI
		hero.rotation.y = hero.face_yaw
		_tick(1)
		guard += 1
	var out := {"stroke": String(rec.get("stroke", "")), "tell": float(rec.windup_s), "lost": 0.0, "tip": Vector3.ZERO}
	var told := {"r": ""}
	var hear := func(b: Dictionary) -> void: told.r = String(b.get("result", ""))
	best.enemy_attack_resolved.connect(hear)
	var hp0 := hero.hp
	var acted := false
	while float(rec.hold_t) > 0.0 and guard < 2400:
		if float(rec.hold_t) < 0.30 and out.tip == Vector3.ZERO:
			var hal := hz._warden_weapon_arm.get_node("CryptHalberd") as Node3D
			out.tip = hz._warden_body_pivot.to_local(hal.to_global(Vector3(0.0, 1.6, 0.0)))
		if not acted and float(rec.hold_t) < float(wf._cur.commit_s) - 0.04:
			acted = true
			var f := Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw)))
			match how:
				"side": hero.global_position += f.rotated(Vector3.UP, PI / 2.0) * 1.3
				"back": hero.global_position += f * 1.7
				"back_little": hero.global_position += f * 0.5
				"guard": hero.fsm.state = ActionFSM.State.BLOCK
		_tick(1)
		guard += 1
	_tick(3)
	best.enemy_attack_resolved.disconnect(hear)
	out["result"] = told.r
	out.lost = maxf(0.0, hp0 - hero.hp)
	hero.fsm.state = ActionFSM.State.IDLE
	return out

extends SceneTree
## One of Belorgard killed by the player's own blade (TownDead; lane people, 29 December). From New Journey, with the attack key.
##   TD1  struck down, they lie there alive; the rest of the flurry does them nothing, the key offers a hand
##   TD2  a cut at somebody else beside them does the one who lies there nothing: it was not meant for them
##   TD3  who is needed (Marta on the first evening) lies there and does not die, however often he strikes; it is said once
##   TD4  another is struck again where they lie: dead. One Kill in the book, charged when it was seen, none of the town sits on
##   TD5  the body stays; what is on it can be taken once; taken before eyes it is a theft; the figure is nowhere in the town
##   TD6  saved and loaded: the body lies where it lay, still dead, not to be searched twice
##   TD7  the day after the body is gone, there is a burial, and within DAYS days somebody has the post
##   TD8  PLANTED: with the need for Marta unnoticed she dies of the same blows
##   TD10 the same for one never talked with, whom the book did not know: struck down unmet, entered, dead, buried, mourned, the
##        post taken over; and everybody grown who walks the town can be entered. PLANTED: unentered they lie there for ever;
##        a save made so is put right when it is opened
##   godot --headless --path game --script res://tests/playtest3/test_town_dead.gd

const LJ := preload("res://tests/life/life_journey.gd")
const E := preload("res://people/people_enums.gd")
const DAYS := 6

var fails := 0
var v: LivingValley = null
var tf: TownFighters = null
var res: ValleyResidents = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


var _came := {}


func ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	fails += int(not good)
	_came[id] = true
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(detail).left(700)])


## `n` steps of the game, and the frame they are in to its end: on a slow box several steps fall into one frame, and to count
## frames was to wait five times as long there.
func _physics(n: int) -> void:
	var till := Engine.get_physics_frames() + n
	while true:
		await physics_frame
		await process_frame
		if Engine.get_physics_frames() >= till:
			return


func _kills() -> Array:
	return (v.session.deeds.get(&"log") as Array).filter(func(r: Dictionary) -> bool: return String(r.get("kind", "")) == "Kill")


func _lives(key: String) -> bool:
	var pid := int(v.session.deeds.person_by_key(key))
	return pid != 0 and (int(v.session.deeds.store.persons[pid].flags) & E.P_ALIVE) != 0


## Before `at`, looking at it (down at whoever lies there).
func _before(at: Vector3, m := 1.1) -> void:
	if v._deeds_presenter() != null and v._deeds_presenter().is_card_open():      # the watch has come up to him meanwhile
		await _answered()
	for k in 8:
		LJ.stand(v, at + Vector3(sin(k * TAU / 8.0), 0.0, cos(k * TAU / 8.0)) * m, at)
		await _physics(3)
		var p := v.player_actor.global_position
		var bar := HitSweeper.world_blocks(v.player_actor.get_world_3d().direct_space_state, p + Vector3.UP * 1.1, at + Vector3.UP * 0.9, [v.player_actor.get_rid()] as Array[RID], 0.45)
		if Vector2(p.x - at.x, p.z - at.z).length() < m + 0.3 and not bar:        # (a post between them stops a blade: from another side, then)
			break
	_look(at)
	await _physics(2)


func _look(at: Vector3) -> void:
	LJ.face(v, at)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
	var eye := v.player_actor.global_position + Vector3.UP * 1.5
	v.player_ctrl.cam_pitch = -atan2(eye.y - at.y, maxf(Vector2(at.x - eye.x, at.z - eye.z).length(), 0.2))


## The watch has had its due for what was done so far: the arrest card, which holds his hands, is away.
func _answered() -> void:
	ValleyLaw.of(v.session).answer_all(0)
	if v._deeds_presenter() != null and v._deeds_presenter().is_card_open():
		v._deeds_presenter().close_card()
	await _physics(4)


## Nobody is after him: the watch has had its word, and whoever goes for him has given up. (A foe on his feet is met before one who lies
## there, and a guard who comes for the first blow stands between them, or does not, by how fast the box is.)
func _let_be() -> void:
	await _answered()
	for _i in 40:
		var chase: Array = tf.rows.values().filter(func(r: Dictionary) -> bool: return bool(r["f"]["aggro"]))
		tf._blow_at = -1000.0        # (and the watch with its warrant finds no fight to step into)
		if chase.is_empty():
			break
		for r: Dictionary in chase:
			r["last_at"] = -1000.0
		await _physics(10)


## Where they lie: the middle of the body, which is not where their feet stood.
func _lies(a: ValleyResidents.Agent) -> Vector3:
	var f: Dictionary = tf.row_of(a.key).get("f", {})
	if f.get("actor") is RigActor:
		for hb: Hurtbox in (f["actor"] as RigActor)._hurt_areas():
			if hb.zone == &"torso":
				return Vector3(hb.centre().x, a.pos.y + 0.2, hb.centre().z)
	return a.pos


func _blow() -> void:
	v.player_actor.vitals.stamina = v.player_actor.vitals.max_stamina
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	Input.action_press(&"attack")
	await _physics(3)
	Input.action_release(&"attack")
	for _i in 120:
		await _physics(1)
		if v.player_actor.fsm.state == ActionFSM.State.IDLE:
			break


func _cuts(a: ValleyResidents.Agent, n: int) -> void:
	for i in n:
		if not _lives(a.key):
			return
		await _before(_lies(a))
		var f: Dictionary = tf.row_of(a.key).get("f", {})
		await _blow()
		var b := f.get("actor") as RigActor
		if _lives(a.key) and is_instance_valid(b):
			print("INFO cut %d: state %s, mortal %s, down %.1f s, fight %s, meant %s, off his view %s, cuts %d, he is %.2f m from them, the swing met %s" % [i + 1, f["state"], b.get(&"mortal"), b.downed_t, tf._in_a_fight_now(v.player_actor), f.get("meant"), v.player_ctrl._fallen_off(b), b.finish_cuts,
				v.player_actor.global_position.distance_to(_lies(a)), str({"hit": v.last_melee_swing.get("hit"), "whom": v.last_melee_swing.get("target_id", v.last_melee_swing.get("targets"))}).left(200)])


## `a` struck down by his own blows; true when they lie there.
func _fell(a: ValleyResidents.Agent) -> bool:
	for _i in 40:
		await _before(a.pos, 1.25)
		await _blow()
		var r := tf.row_of(a.key)
		if not r.is_empty():
			if String(r["f"]["state"]) == "floored":
				return true
			r["f"]["hp"] = minf(float(r["f"]["hp"]), 6.0)
	print("INFO %s would not fall: phase %s, at %s, he at %s, held elsewhere %s, a row %s, weapon %s, keys %s, cards %s, state %s, the last swing %s" % [a.key, a.phase, a.pos, v.player_actor.global_position, res.external_hold.get(a.eid, "no"),
		not tf.row_of(a.key).is_empty(), v.fight_archetype(0), KeysOwner.of(v.player_ctrl).names(), LJ.card_ids(v), v.player_actor.fsm.state, str(v.last_melee_swing).left(200)])
	return false


func _agent(keys: Array) -> ValleyResidents.Agent:
	for key: String in keys:
		var a := res.agent(key)
		if a != null and a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and not a.hidden_as_duelist and not res.external_hold.has(a.eid):
			return a
	return null


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "town_dead")
	v = j.get("v")
	if not bool(j.ok):
		ok("TD0", false, "the journey opens", j.get("error"))
		quit(1)
		return
	await _physics(20)
	tf = v.town_fighters()
	res = v.ai_director.residents
	if "part=unmet" in OS.get_cmdline_user_args():       # that part alone, for whoever mends it
		await _unmet()
		quit(1 if fails > 0 else 0)
		return
	await _needed()
	await _young()
	await _killed()
	await _after()
	await _unmet()
	for id: String in ["TD1", "TD2", "TD3", "TD4", "TD5", "TD6", "TD7", "TD8", "TD9", "TD10"]:
		if not _came.has(id):
			ok(id, false, "this part was reached (a script error ends a part without a word)")
	LJ.finish(self, j)
	print("TOWN DEAD: %d failed" % fails)
	quit(1 if fails > 0 else 0)


func _who_has_the_key(where: String) -> void:
	var at := v.player_actor.global_position
	var near: Array = []
	for c: Dictionary in v.interact_candidates():
		var d := Vector2(c["pos"].x - at.x, c["pos"].z - at.z).length()
		if d < 4.0:
			near.append("%s %.2f m of %.1f" % [c.get("id", ""), d, float(c.get("reach", 0.0))])
	var foes: Array = v.player_ctrl.lock.candidates(self).filter(func(x: Dictionary) -> bool: return bool(x.get("aggro", false))).map(func(x: Dictionary) -> String: return "%s %s" % [x.get("id", x.get("name", "?")), x.get("state", "")])
	print("INFO the key %s: fight '%s', picked %s, near %s, aggro %s, keys %s, cards %s, modal %s" % [where, ValleyKeyGate.fight_on(v), v.interact_target().get("id", "nothing"), near, foes,
		KeysOwner.of(v.player_ctrl).names(), LJ.card_ids(v), v._is_any_modal_open()])


func _needed() -> void:
	var marta := res.agent("marta_quillfeather")
	var what := tf.dead.needed_by("marta_quillfeather")
	ok("TD3", what != "", "the first evening still needs Marta", what)
	print("INFO Marta stands in the hall: %s" % bool(v.world.get(&"landscape").call(&"in_tavern", marta.pos)))
	if not (marta.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]):
		ok("TD3", false, "Marta is about", marta.phase)
		return
	var down := await _fell(marta)
	ok("TD1", down and _lives("marta_quillfeather"), "struck down, she lies there alive", tf.row_of(marta.key).get("f", {}).get("state", ""))
	if not down:
		return
	await _physics(60)
	for _i in 5:
		await _before(marta.pos)
		await _blow()
	ok("TD3", _lives("marta_quillfeather") and _kills().is_empty() and tf.dead._told.has(marta.key), "five cuts over her, and she lives; it was said why", what)
	for _i in 6:                       # in her hall others stand up for her: they are met first, and then he bends down to her
		var by: Array = tf.rows.values().filter(func(r: Dictionary) -> bool: return r["a"] != marta and bool(r["f"]["aggro"]) and String(r["f"]["state"]) != "floored")
		if by.is_empty():
			break
		print("INFO %s stands up for her: brought down %s" % [(by[0]["a"] as ValleyResidents.Agent).key, await _fell(by[0]["a"])])
		await _physics(30)
	await _before(_lies(marta))                # (at her, where she lies: where she stood the cask is as near)
	for _i in 600:
		if ValleyKeyGate.fight_on(v) == &"":
			break
		if not tf.row_of(marta.key).is_empty():
			tf.row_of(marta.key)["f"]["state_t"] = 0.0
		await _physics(1)
	_who_has_the_key("over Marta")
	ok("TD1", v.interact_prompt().contains(marta.speaker), "the key offers her a hand", v.interact_prompt())
	await LJ.press(self, v, &"interact")
	await _physics(10)
	ok("TD1", String(tf.row_of(marta.key).get("f", {}).get("state", "")) != "floored", "a hand, and she is up")


## Neither a child nor a youth dies of his blade, whatever their size: the age is asked.
func _young() -> void:
	var ages := {}
	for a: ValleyResidents.Agent in res.agents:
		ages[a.age] = int(ages.get(a.age, 0)) + 1
	var y: ValleyResidents.Agent = null
	for a: ValleyResidents.Agent in res.agents:
		if a.age == "youth" and a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and not a.hidden_as_duelist and not res.external_hold.has(a.eid):
			y = a
			break
	print("INFO ages in the town: %s; the youth: %s" % [ages, y.key if y != null else "none out of doors, a grown one is given the age"])
	if y == null:
		y = _agent(["tessa_road", "mags", "tobble", "wendel_marsh"])
		if y == null:
			ok("TD9", false, "somebody is out of doors")
			return
		y.age = "youth"
	if not await _fell(y):
		ok("TD9", false, "struck down", y.key)
		return
	await _physics(60)
	for _i in 5:
		await _before(_lies(y))
		await _blow()
	ok("TD9", _lives(y.key) and tf.dead._told.has(y.key), "five cuts over a youth, and they live; it was said why", [y.key, TownDead.why_not(y.speaker, "")])
	TownDead.planted_unneeded = true
	ok("TD9", not TownDead.young("youth"), "PLANTED: with the age unasked nothing would spare them")
	TownDead.planted_unneeded = false


func _killed() -> void:
	var a := _agent(["harl_tenpenny", "dain_copper", "vela_loom", "tobble", "mags", "tessa_road", "wendel_marsh", "orin_forge"])
	if a == null:
		ok("TD4", false, "somebody is out of doors")
		return
	set_meta(&"victim", a.key)
	ok("TD4", tf.dead.needed_by(a.key) == "", "nothing needs %s" % a.speaker)
	if not await _fell(a):
		ok("TD4", false, "struck down", a.key)
		return
	await _physics(60)
	var f: Dictionary = tf.row_of(a.key)["f"]
	# a cut past them, looking away from where they lie
	var at := v.player_actor.global_position
	LJ.face(v, at + (at - a.pos))
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
	await _physics(2)
	await _blow()
	ok("TD2", _lives(a.key) and int(f["actor"].get(&"finish_cuts")) == 0, "a cut that is not for them does them nothing")
	var n := 0
	while _lives(a.key) and n < 4:
		await _let_be()
		await _before(_lies(a))
		await _blow()
		n += 1
		if _lives(a.key):
			var fa: RigActor = f["actor"]
			print("INFO over them, blow %d: state %s, meant %s, mortal %s, down %.1f s, off his view %s, weapon %s, cuts %s, the swing met %s" % [n, f["state"], f.get("meant"), fa.get(&"mortal"), fa.downed_t,
				v.player_ctrl._fallen_off(fa), v.fight_archetype(0), fa.finish_cuts, v.last_melee_swing])
	var k := _kills()
	ok("TD4", not _lives(a.key) and n <= 2 and k.size() == 1, "struck again where they lie, they are dead", [n, k.size()])
	if k.is_empty():
		return
	var law := ValleyLaw.of(v.session)
	var seen: Array = k[0]["witnesses"]
	ok("TD4", seen.is_empty() or law.bounty(0) > 0, "seen, it is charged", [seen.size(), law.bounty(0)])


func _shift(body: Dictionary, by: Vector3) -> void:
	body["pos"] = (body["pos"] as Vector3) + by
	var actor := body["actor"] as EncounterActor
	actor.global_position += by


## The body beside the town's strongbox, both in reach and fifteen degrees apart: the key does what he looks at, and says so.
func _beside_the_box(body: Dictionary) -> void:
	var box := ValleyThiefLife.box_at(v)
	var stood := false
	for k in 16:
		var out := Vector3(sin(k * TAU / 16.0), 0.0, cos(k * TAU / 16.0))
		var h := Vector3(box.x, v.player_actor.global_position.y, box.z) + out * 1.3
		LJ.stand(v, h, box)
		await _physics(4)
		var p := v.player_actor.global_position
		if Vector2(p.x - h.x, p.z - h.z).length() > 0.12:
			continue
		var there := p + (-out).rotated(Vector3.UP, deg_to_rad(15.0)) * 1.3
		var mid := TownDead.middle(body)
		_shift(body, Vector3(there.x - mid.x, p.y - (body["pos"] as Vector3).y, there.z - mid.z))
		await _physics(3)
		_look(box)
		await _physics(3)
		if String(v.interact_target().get("id", "")) != "":
			stood = true
			break
	ok("TD5", stood, "he stands before the box and the body", v.player_actor.global_position)
	var cands := v.interact_candidates()
	var at := v.player_actor.global_position
	var lie := TownDead.middle(body)
	var loose: Array = cands.map(func(c: Dictionary) -> Dictionary: return c.merged({"fixed": false}, true) if String(c.get("kind", "")) == TownDead.KIND else c)
	print("INFO at the box: %s" % [cands.map(func(c: Dictionary) -> String: return "%s %.2f m fixed %s bias %s" % [c.get("id", ""), Vector2(c["pos"].x - at.x, c["pos"].z - at.z).length(), c.get("fixed", false), c.get("bias_deg", 0)])])
	var words := v.interact_prompt()
	await LJ.press(self, v, &"interact")
	await _physics(8)
	var opened := LJ.card_ids(v)
	ok("TD5", words.contains("strongbox") and not opened.is_empty() and not bool(tf.dead.fallen()[String(get_meta(&"victim", ""))]["searched"]), "looking at the box, the key is the box's and says so", [words, opened])
	LJ.press_card(v, "leave")
	await _physics(5)
	_look(lie)
	await _physics(3)
	var bare := InteractPick.choose(loose, at, lie - at)
	print("INFO looking at the body, were it not fixed: the key is for %s" % bare.get("id", ""))


func _after() -> void:
	var key := String(get_meta(&"victim", ""))
	if key == "" or _lives(key):
		return
	var a := res.agent(key)
	await _physics(30)
	var body: Dictionary = tf.dead.bodies.get(key, {})
	ok("TD5", not body.is_empty() and a.phase == ValleyResidents.PH_INDOORS and (a.rig == null or not a.rig.visible), "one body, and no figure of theirs in the town", a.phase)
	if body.is_empty():
		return
	for _i in 40:                    # whoever is at his heels has given up first: while they are, the key is the fight's and the prompt says nothing
		var chase: Array = tf.rows.values().filter(func(r: Dictionary) -> bool: return bool(r["f"]["aggro"]))
		tf._blow_at = -1000.0        # (and the watch with its warrant finds no fight to step into)
		if chase.is_empty():
			break
		for r: Dictionary in chase:
			r["last_at"] = -1000.0
		await _physics(10)
	var at: Vector3 = body["pos"]
	await _answered()                # the watch has come with the warrant by now, on a slow box: its page holds the keys, and what is asked here is the body
	await _beside_the_box(body)
	await _answered()
	var said := v.interact_prompt()
	_who_has_the_key("over the body")
	var had := v.session.surfaces.coin_of(0)
	await LJ.press(self, v, &"interact")
	await _physics(5)
	var got := v.session.surfaces.coin_of(0) - had
	ok("TD5", said.contains(a.speaker) and got > 0 and bool(tf.dead.fallen()[key]["searched"]), "what is on them is taken", [said, got])
	await LJ.press(self, v, &"interact")
	await _physics(5)
	ok("TD5", v.session.surfaces.coin_of(0) - had == got and not v.interact_prompt().contains("[@interact]"), "and once only", v.interact_prompt())
	_shift(body, at - (body["pos"] as Vector3))

	v.action_quick_save(true)
	await _physics(5)
	v.action_quick_load()
	for _i in 200:
		await _physics(1)
	tf = v.town_fighters()
	res = v.ai_director.residents
	LJ.stand(v, at + Vector3(3.0, 0.0, 0.0), at)
	await _physics(120)
	var again: Dictionary = tf.dead.bodies.get(key, {})
	ok("TD6", not again.is_empty() and (again["pos"] as Vector3).distance_to(at) < 0.3 and not _lives(key) and bool(tf.dead.fallen()[key]["searched"]) \
		and res.agent(key).phase == ValleyResidents.PH_INDOORS, "loaded, the body lies where it lay", again.get("pos", "none"))

	LJ.stand(v, at + Vector3(80.0, 0.0, 0.0), at)
	v.session.deeds.advance_days(1)
	await _physics(90)
	var st: Dictionary = v.session.deeds.store.lives
	ok("TD7", not tf.dead.fallen().has(key) and not tf.dead.bodies.has(key) and (st["funerals"] as Array).any(func(x: Dictionary) -> bool: return String(x["key"]) == key),
		"the morning has taken the body up; there is a burial", tf.dead.fallen().keys())
	for _d in DAYS:
		v.session.deeds.advance_days(1)
	ok("TD7", _lives(key), "somebody has the post", TownLives.holder(st, key).get("name", ""))

	TownDead.planted_unneeded = true
	var marta := res.agent("marta_quillfeather")
	if marta.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and await _fell(marta):
		await _physics(60)
		for _i in 4:
			if _lives(marta.key):
				await _before(_lies(marta))
				await _blow()
	TownDead.planted_unneeded = false
	ok("TD8", not _lives(marta.key), "PLANTED: with the need unnoticed she dies of it", marta.phase)


## Back in the morning on which everybody lived, before one whom the book does not know.
func _to_the_unmet(slot_key: String) -> ValleyResidents.Agent:
	v.action_quick_load()
	for _i in 200:
		await _physics(1)
	tf = v.town_fighters()
	res = v.ai_director.residents
	await _answered()
	v.action_equip_weapon_in_slot(1, "arming_sword")
	v.action_select_weapon_slot(1)
	var a := res.agent(slot_key)
	print("INFO the unmet: %s, phase %s, at %s, held elsewhere %s, a duellist %s, minute %d" % [slot_key, a.phase, a.pos, res.external_hold.get(a.eid, "no"), a.hidden_as_duelist, int(v.session.deeds.store.tick) % 1440])
	return a


func _days_after(key: String, at: Vector3) -> void:
	LJ.stand(v, at + Vector3(80.0, 0.0, 0.0), at)
	v.session.deeds.advance_days(1)
	await _physics(90)


func _unmet() -> void:
	var unmet: Array = res.agents.filter(func(a: ValleyResidents.Agent) -> bool: return tf._pid(a) == 0 and a.age in ["adult", "elder"])
	print("INFO grown and in no book: %s" % [unmet.map(func(a: ValleyResidents.Agent) -> String: return "%s (%s)" % [a.key, a.speaker])])
	if unmet.is_empty():
		ok("TD10", false, "somebody of the town is in no book yet, or this row proves nothing")
		return
	var key := (unmet[0] as ValleyResidents.Agent).key
	# He is far off meanwhile: whoever comes by him and the dead runs, and runs on for as many seconds of play as it takes, however many hours
	# go by on the clock (the baker came to the hall at six and was held until the next day's noon and on).
	LJ.stand(v, v.player_actor.global_position + Vector3(80.0, 0.0, 0.0))
	var seen := []
	for _h in 40:                                 # till they are about, into the next day if it must be (14 hours ended at five in the morning, indoors)
		if res.agent(key).phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and not res.external_hold.has(res.agent(key).eid) \
				and not bool(v.world.landscape.call(&"in_tavern", res.agent(key).pos)):         # (in the full taproom others stand up for them)
			break
		# Whoever runs from him runs by seconds of play, and is held for as long: they get those seconds, not hours on the clock.
		for _i in 40:
			if not res.external_hold.has(res.agent(key).eid):
				break
			await _physics(60)
		if not res.agent(key).phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] or res.external_hold.has(res.agent(key).eid) \
				or bool(v.world.landscape.call(&"in_tavern", res.agent(key).pos)):
			ValleyOrientation.pass_minutes(v, 60)
			await _physics(60)
		var who := res.agent(key)
		seen.append("%d %s %s %s" % [int(v.session.deeds.store.tick) % 1440 / 60, who.phase, who.activity, res.external_hold.get(who.eid, "")])
	print("INFO by the hour: %s" % [seen])
	print("INFO the save is made with %s at phase %s, minute %d" % [key, res.agent(key).phase, int(v.session.deeds.store.tick) % 1440])
	v.action_quick_save(true)
	await _physics(5)

	TownFighters.planted_unentered = true
	var a := await _to_the_unmet(key)
	var down := await _fell(a)
	await _physics(60)
	for _i in 5:
		if down and not tf.dead.fallen().has(key):
			await _before(_lies(a))
			await _blow()
	var at := a.pos
	ok("TD10", tf.dead.fallen().has(key) and tf._pid(a) == 0, "struck down unmet and in no book, they are dead", [key, down])
	await _days_after(key, at)
	ok("TD10", tf.dead.fallen().has(key), "PLANTED: in no book they still lie there the day after, and nobody buries them")
	TownFighters.planted_unentered = false
	for _i in 60:
		await _physics(1)
	await _days_after(key, at)
	ok("TD10", not tf.dead.fallen().has(key) and _buried(key).size() > 0, "a save made so is put right: they are entered, taken up and buried")

	a = await _to_the_unmet(key)
	ok("TD10", not tf.dead.fallen().has(key) and tf._pid(a) == 0, "back before it: alive, unmet, in no book")
	down = await _fell(a)
	ok("TD10", down and _lives(key), "struck down, they are one of the town's people", a.speaker)
	await _physics(60)
	for _i in 5:
		if _lives(key):
			await _before(_lies(a))
			await _blow()
	at = a.pos
	var st: Dictionary = v.session.deeds.store.lives
	ok("TD10", not _lives(key) and tf.dead.fallen().has(key) and int(_kills().back()["victim"]) == tf._pid(a), "dead, and the deed names them", _kills().size())
	await _days_after(key, at)
	var f: Array = _buried(key)
	ok("TD10", not tf.dead.fallen().has(key) and not tf.dead.bodies.has(key) and f.size() == 1 and not (f[0]["with"] as Array).is_empty(),
		"the morning has taken them up; there is a burial, and somebody goes to it", f[0]["with"] if f.size() > 0 else [])
	for _d in DAYS:
		v.session.deeds.advance_days(1)
	ok("TD10", (st["posts"] as Dictionary).has(key), "somebody has their post", TownLives.holder(st, key).get("name", ""))
	for x: ValleyResidents.Agent in unmet:
		var y := res.agent(x.key) if res.agent(x.key) != null else x
		ok("TD10", y.key == key or ValleyTalk.of(v).enter(y) != 0, "%s can be entered" % y.speaker)


func _buried(key: String) -> Array:
	return (v.session.deeds.store.lives["funerals"] as Array).filter(func(x: Dictionary) -> bool: return String(x["key"]) == key)

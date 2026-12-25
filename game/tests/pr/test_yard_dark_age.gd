extends SceneTree
## Ser Aldric's yard in Dark Age, walked: the realm forbids the art, so the last lesson is a javelin, by the player's own keys.
##   YD1  the yard asks for the throw, not for the spell, and the card says in one sentence why
##   YD2  he is lent javelins and no staff
##   YD3  the javelin taken up with the weapon key and thrown with the attack at the straw man ends the lesson and the yard
##   YD4  the loans go back and his own weapon is in his hand again; the ledger holds none of them, in the pack or on the ground
##   YD5  a spell in the yard all the same: warned once, by name, no crime on the sheet; a second only Aldric sees: no crime either
##   YD6  seen by somebody else the second time it is the crime it was (the control), and in the street at once
##   YD7  the warning is kept in the save
## Run: godot --headless --fixed-fps 60 --path game --script res://tests/pr/test_yard_dark_age.gd
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")
var fails := 0
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, d: Variant = "") -> void:
	fails += int(not ok)
	print("%s %s %s -- %s" % ["PASS" if ok else "FAIL", id, what, str(d).left(700)])


func _both(n: int) -> void:
	for _i in n:
		await process_frame
		await physics_frame


func _key(kc: Key) -> void:
	for on: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = on
		Input.parse_input_event(ev)
		await _both(3)


func _settled() -> void:
	var was := [-1, -1]
	for _i in 60:
		await _both(12)
		var now := [int(v.session.chronicle.call(&"get_tick")), ValleyOrientation.visible_minute(v)]
		if now[0] == was[0] and absi(now[1] - was[1]) <= 1:
			return
		was = now


func _until_hour(hour: int) -> void:
	var left := posmod(hour * 60 - ValleyOrientation.visible_minute(v), 1440)
	while left > 0:
		var m := mini(left, ValleyRest.MAX_WAIT_MIN)
		ValleyRest.of(v).wait(m)
		left -= m
		await _settled()


func _stand(at: Vector3, d: float) -> void:
	var p := at + Vector3.BACK * d
	p.y = v.world.ground_y_at(p.x, p.z) + 0.1
	v.world.teleport_player(v.player_actor, p)
	v.player_actor.velocity = Vector3.ZERO
	v.player_actor.face_yaw = PI
	v.player_ctrl.cam_yaw = TAU
	await _both(24)
	for _i in 6:
		await _both(4)
		var ray: Dictionary = v._player_aim_ray()
		var to := (at + Vector3(0.0, 1.1, 0.0) - (ray["origin"] as Vector3)).normalized()
		var f := (ray["forward"] as Vector3).normalized()
		v.player_ctrl.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
		v.player_ctrl.cam_pitch += asin(clampf(to.y, -1.0, 1.0)) - asin(clampf(f.y, -1.0, 1.0))


func _hand() -> String:
	var it := v.valley_gear.gear.in_hand()
	return it.display_name if it != null else "nothing"


func _crimes() -> int:
	return (v.session.deeds.log as Array).filter(func(r: Dictionary) -> bool: return String(r.get("kind", "")) == "IllegalCasting").size()


## One bolt at the straw man by its key; what the law made of it.
func _cast(at: Vector3, d: float) -> Dictionary:
	await _stand(at, d)
	var ml := ValleyMagicLife.of(v)
	ml.last_law = {}
	var w := v._valley_spells().will_of(v.player_actor.actor_id)
	w["cur"] = w["max"]
	await _key(KEY_G)
	for _i in 90:
		await _both(1)
		if not ml.last_law.is_empty():
			break
	await _both(90)
	return ml.last_law


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("yard_dark")
	DirAccess.make_dir_recursive_absolute(tmp)
	var la := FD.make_launcher(self, tmp, "yard")
	await _both(3)
	FD.wizard_journey(la, "dark_age", 2, 0, "market_craft")
	await _both(40)
	v = la.active_world as LivingValley
	var ori := ValleyOrientation.of(v)
	var l := ori.line()
	if l.offer_pending(0):
		ori.choose("begin")
	await _both(20)
	await _until_hour(9)
	for sid: String in ["arrival", "welcome", "rest", "errand"]:
		if l.current_step_id(0) == sid:
			for c: String in l.needs(0, sid):
				l.set_fact(0, c, 99)
	await _both(20)
	var own := _hand()
	for c: String in ["guard", "parry", "light", "heavy", "bow"]:
		l.set_fact(0, c, 99)
	var beat := l.beat(0)
	_ok("YD1", l.current_step_id(0) == "yard" and l.next_lesson(0) == "throw" and not l.needs(0, "yard").has("spell") and String(beat["body"]).contains("Spells are a crime here"),
		"the last lesson is the javelin, and why", [l.current_step_id(0), l.next_lesson(0), beat["body"]])
	var g := v.valley_gear.gear
	var lent := g.ledger.list_items(0).filter(func(it: ItemModel) -> bool: return it.craft_spec.has(ValleyGear.LOAN_KEY)).map(func(it: ItemModel) -> String: return it.base_id)
	_ok("YD2", lent.count("wpn.thrown.javelin") == 2 and not lent.has("wpn.blunt.staff"), "two javelins lent, no staff", lent)
	var straw: Vector3 = v.combat_encounters.get_target_status("dummy_timber")["pos"]
	await _stand(straw, 4.0)
	for _q in 8:
		if Throwing.model(v._equipped_world_weapon) == "javelin":
			break
		await _key(KEY_Q)
		await _both(50)
	var took := _hand()
	await _stand(straw, 4.0)
	v.player_actor.command(&"attack_press", {"dir": &"auto"})
	await _both(2)
	v.player_actor.command(&"attack_release", {})
	await _both(150)
	_ok("YD3", took == "practice javelin" and l.current_step_id(0) == "road", "thrown at the straw man, the yard is learnt", [took, l.current_step_id(0), v.last_projectile_fired.get("variant", "nothing flew")])
	var kept: Array = g.ledger.list_items(0)
	for h: Dictionary in g.heaps():
		kept.append_array(h["items"])
	var left := kept.filter(func(it: ItemModel) -> bool: return it.craft_spec.has(ValleyGear.LOAN_KEY)).size()
	_ok("YD4", left == 0 and _hand() == own and v._equipped_world_weapon != null, "the loans went back, his own weapon is in his hand", [left, _hand(), own])

	# A staff of his own, and the spell all the same.
	var st := GearMaker.make(g.ledger.data, "wpn.blunt.staff", GearMaker.context(v.session, 0, "poor", 77), {"tier": "iron", "focus": true})
	g.take_new(st, false)
	g.equip(st.item_id)
	await _both(30)
	var craft := ValleyMagicLife.craft(v)
	var before := _crimes()
	var one := await _cast(straw, 4.0)
	var said := String(v.hud.get(&"_status_toast_lbl").text)
	_ok("YD5a", String(one.get("crime", "")) == "forbidden" and String(one.get("what", "")) == "warned" and _crimes() == before and craft.yard_warned(0),
		"the first is a warning and no crime", [one, said])
	_ok("YD7", bool(craft.to_dict(0).get("yard_warned", false)), "the warning is kept in the save")
	# By rule: Aldric alone near, then somebody else as well.
	var alone := _judged(straw, true)
	_ok("YD5b", alone["what"] == "warned" and _crimes() == before, "a second that only Aldric sees: he hands nobody over", alone)
	var other := _judged(straw, false)
	_ok("YD6", other["what"] == "charged" and _crimes() == before + 1, "a second somebody else sees is the crime it was (the control)", other)
	print("YARD IN DARK AGE: %s" % ("PASS" if fails == 0 else "FAIL"))
	la.queue_free()
	await _both(4)
	quit(1 if fails > 0 else 0)


## What the law makes of a bolt in the yard with only those observers about.
func _judged(at: Vector3, aldric_alone: bool) -> Dictionary:
	var ob: Array = v._deeds_presenter().observers()
	var here := at + Vector3(0.0, 1.0, 2.0)
	var rows: Array = []
	for o: Dictionary in ob:
		var teacher := String(o.get("key", "")) == "ser_aldric"
		if teacher or (not aldric_alone and rows.size() < 3):
			rows.append(o.merged({"pos": here + Vector3(float(rows.size()) - 1.0, 0.5, 2.0), "facing": Vector3.FORWARD, "awake": true}, true))
	var out := {"what": "", "form": "bolt", "crime": "forbidden", "regime": "feared", "witnesses": [], "rec": {}}
	MagicLaw.planted_eyes = rows
	MagicLaw._seen(v, ValleyMagicLife.craft(v), 0, {"substance": "heat", "form": "bolt", "witness_radius_m": 20.0}, here, out, true)
	MagicLaw.planted_eyes = []
	return {"what": out["what"], "rows": rows.map(func(o: Dictionary) -> String: return String(o.get("key", ""))), "witnesses": out["witnesses"]}

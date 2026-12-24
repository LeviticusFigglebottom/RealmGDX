extends SceneTree
## Cloud SK (MC7b, the bow): the first arrow after a load leaves the string.
## A new body counts its swings from one. The valley keeps the number of the last shot loosed; kept over a load, that
## number reads the new body's first shot as one already loosed and swallows it.
##   FS1  New Journey, the bow in hand: one press looses one arrow, and the valley notes its number
##   FS2  after every one of three quick loads the first press of the attack key looses an arrow
##   FS3  planted fault: with the number of the shot about to come noted as loosed already, the arrow does not leave
## The bow is put in hand by the loadout (the test's one help).
## Run: godot --headless --path game --script res://tests/sk/test_sk_first_shot.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const LOADS := 3

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _bow(v: LivingValley) -> bool:
	v.action_equip_weapon_in_slot(v.weapon_loadout.get_active_slot(), "recurve_bow")
	var n := 0
	while SkWeaponFx.family_in_hand(v, v.local_slot) != "ranged" and n < 300:
		await process_frame
		n += 1
	await J.frames(self, 40)
	return SkWeaponFx.family_in_hand(v, v.local_slot) == "ranged"


## One press of the attack key, held as long as a short draw. {left, swing}.
func _shoot(v: LivingValley) -> Dictionary:
	var before: Variant = v.last_projectile_fired.get("projectile", null)
	Input.parse_input_event(LJ.action_event(&"attack", true))
	await J.frames(self, 24)
	Input.parse_input_event(LJ.action_event(&"attack", false))
	var n := 0
	while n < 150 and v.last_projectile_fired.get("projectile", null) == before:
		await process_frame
		n += 1
	var left: bool = v.last_projectile_fired.get("projectile", null) != before
	await J.frames(self, 60)
	return {"left": left, "swing": v.player_actor.fsm.swing_id}


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_first_shot")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("FS1", false, "New Journey boots the valley", String(j.get("error", "")))
	else:
		await _shots(v)
	await LJ.finish(self, j)
	print("sk_first_shot: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 3 else 0)


func _shots(v: LivingValley) -> void:
	await J.frames(self, 10)
	var held := await _bow(v)
	var one := await _shoot(v)
	_gate("FS1", held and bool(one.left) and v._last_swing_id_resolved == int(one.swing), "one press of the attack key looses one arrow",
		"bow %s, %s, noted %d" % [held, one, v._last_swing_id_resolved])
	await J.press(self, &"quick_save")
	await J.frames(self, 30)

	var firsts: Array = []
	var bodies := {}
	for _i in LOADS:
		await J.press(self, &"quick_load")
		await J.frames(self, 60)
		bodies[v.player_actor.get_instance_id()] = true
		var ready := await _bow(v)
		var shot := await _shoot(v)
		firsts.append([ready and bool(shot.left), int(shot.swing)])
	_gate("FS2", bodies.size() == LOADS and firsts.all(func(f: Array) -> bool: return bool(f[0])), "the first arrow after every load leaves",
		"%d new bodies, [left, swing] %s" % [bodies.size(), firsts])

	v._last_swing_id_resolved = v.player_actor.fsm.swing_id + 1
	var kept := await _shoot(v)
	_gate("FS3", not bool(kept.left), "planted fault: a number kept from before swallows the shot", str(kept))

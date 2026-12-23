extends SceneTree
## Outlaws and wolves above ground who are shot at from afar (ValleyCombatEncounters._note_shot; the same rule as below ground:
## data encounter_tuning barrow.under_fire). He stands 26 m from the camp, 24 m from the den, and looses every 0.92 s at each.
##   VF1  the cleaver, without a shield, comes slantwise to both sides and is there sooner than one that is not told
##   VF2  the skirmisher comes on straight with the shield up
##   VF3  the archer does not stand for the next shot
##   VF4  a wolf comes slantwise and sooner
##   VF5  a shot that goes by wakes the camp though nobody has seen him; one that goes wide does not, nor one in a truce
##   VF6  within near_m nothing of it: they fight as ever
##   VFP  planted: not told of the shots the cleaver walks up their line
##   godot --headless --path game --script res://scenes/valley/tests/test_valley_under_fire.gd

const Enc := preload("res://scenes/valley/valley_combat_encounters.gd")
const DT := 1.0 / 60.0
const EVERY_S := 0.92

var _p := 0
var _f := 0
var enc: Node3D


func _initialize() -> void:
	create_timer(280.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _ok(id: String, good: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if good else "FAIL", id, what])
	_p += int(good)
	_f += int(not good)


func _fresh() -> void:
	if enc != null:
		_close()
	enc = Enc.new()
	root.add_child(enc)
	enc.call(&"build_encounters", null, 42, true)


func _close() -> void:
	enc.call(&"prepare_for_teardown")
	root.remove_child(enc)
	enc.free()
	enc = null


func _one(id: String) -> Dictionary:
	return (enc.get(&"_targets_by_id") as Dictionary)[id]


## A shot from `from` that ends `off` m beside `f` (0: in him) and does him no harm to speak of.
func _shoot(f: Dictionary, from: Vector3, off := 0.0) -> void:
	var mid: Vector3 = (f["pos"] as Vector3) + Vector3.UP * 0.7
	var dir := (mid - from - Vector3.UP * 1.4).normalized()
	var side := Vector3.UP.cross(dir).normalized() * off
	enc.call(&"register_projectile_hit", {position = mid + side + (dir * 3.0 if off > 0.0 else Vector3.ZERO), dir = dir, normal = -dir, variant = "arrow", damage = 0.0})
	f["hp"] = f["max_hp"]
	f["poise"] = f["max_poise"]


## `id` alone comes at him, shot at or not: {t, left, right, up: share of the way with the shield up, moved}
func _go(id: String, from_home: Vector3, shots: bool, tell: bool, secs := 14.0) -> Dictionary:
	_fresh()
	var me := _one(id)
	for f: Dictionary in (enc.get(&"_fighters") as Array) + (enc.get(&"_wolves") as Array):
		if String(f["kind"]) == "bandit" and not is_same(f, me):      # (a pack that has lost two goes home: the wolves stay)
			f["alive"] = false
	me["rallied"] = true                                   # (alone he would lose heart: not what is asked)
	var start: Vector3 = me["pos"]
	if String(me["kind"]) == "wolf":                       # he stands beyond the den, seen from this one: inside the pack's leash
		var over: Vector3 = ((enc.get(&"_wolf_home") as Vector3) - start) * Vector3(1, 0, 1)
		from_home = (over.normalized() if over.length() > 0.5 else Vector3.RIGHT) * from_home.length()
	var hero := start + from_home
	var on := (from_home * Vector3(1, 0, 1)).normalized()
	var across := Vector3.UP.cross(on)
	var out := {t = secs, left = 0.0, right = 0.0, up = 0.0, moved = 0.0, state = ""}
	var t := 0.0
	var n := 0
	var up := 0
	_shoot(me, hero)
	me["state"] = "circle" if String(me["kind"]) == "wolf" else "chase"
	while t < secs:
		if shots and fmod(t, EVERY_S) < DT:
			_shoot(me, hero)
		if not tell:
			me.erase("shot_t")
		enc.call(&"tick_encounters", DT, hero, false, false, false)
		if String(me["state"]) == "staggered":
			me["stagger_t"] = 0.0
		t += DT
		var d: Vector3 = (me["pos"] as Vector3) - start
		if t < 1.0:                                        # (he sets off from beside his post: his line begins where he is by then)
			start = me["pos"]
			on = ((hero - start) * Vector3(1, 0, 1)).normalized()
			across = Vector3.UP.cross(on)
			d = Vector3.ZERO
		out.left = maxf(float(out.left), d.dot(across))
		out.right = maxf(float(out.right), -d.dot(across))
		out.moved = maxf(float(out.moved), absf(d.dot(across)))
		n += 1
		up += int(bool(me.get("blocking", false)))
		if Vector2(hero.x - me.pos.x, hero.z - me.pos.z).length() <= 5.0:
			out.t = t
			break
	out.up = float(up) / maxf(n, 1)
	out.state = String(me["state"])
	return out


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	await process_frame
	var far := Vector3(26.0, 0.0, 0.0)
	var plain := _go("bandit_cleaver", far, true, false)
	var cleaver := _go("bandit_cleaver", far, true, true)
	_ok("VF1", cleaver.left > 0.4 and cleaver.right > 0.4 and cleaver.t < plain.t * 0.95, "the cleaver goes %.1f m to the one side and %.1f to the other, is near after %.1f s, not told after %.1f (%s, %s)" % [cleaver.left, cleaver.right, cleaver.t, plain.t, cleaver.state, plain.state])
	_ok("VFP", maxf(plain.left, plain.right) < 0.25 and plain.t < 14.0, "planted, not told: %.2f m off the line" % maxf(plain.left, plain.right))
	var shield := _go("bandit_skirmisher", far, true, true)
	_ok("VF2", shield.t < 14.0 and shield.up > 0.8 and shield.moved < 0.25, "the shield comes on in %.1f s, raised %.0f %% of the way, %.2f m off the line" % [shield.t, shield.up * 100.0, shield.moved])
	var archer := _go("bandit_marksman", Vector3(16.0, 0.0, 0.0), true, true, 5.0)
	_ok("VF3", archer.moved > 1.2, "the archer has moved %.1f m aside in 5 s" % archer.moved)
	var wolf0 := _go("wolf_runner", Vector3(24.0, 0.0, 0.0), true, false)
	var wolf := _go("wolf_runner", Vector3(24.0, 0.0, 0.0), true, true)
	_ok("VF4", wolf.left > 0.4 and wolf.right > 0.4 and wolf.t < wolf0.t, "the wolf goes %.1f m and %.1f aside, near after %.1f s, not told after %.1f (%s, %s)" % [wolf.left, wolf.right, wolf.t, wolf0.t, wolf.state, wolf0.state])
	# a shot gone by, nobody in sight
	var woke := {}
	for what: String in ["wide", "by", "truce"]:
		_fresh()
		var f := _one("bandit_cleaver")
		var hero: Vector3 = (f["pos"] as Vector3) + Vector3(34.0, 0.0, 0.0)
		enc.call(&"tick_encounters", DT, hero, false, false, false)
		if what == "truce":
			enc.call(&"set_truce", "test", f["pos"], 6.0)
		_shoot(f, hero, 5.0 if what == "wide" else 1.0)
		woke[what] = bool(f["aggro"])
	_ok("VF5", woke.by and not woke.wide and not woke.truce, "gone by at 1 m wakes them, at 5 m or in a truce it does not: %s" % str(woke))
	_fresh()
	var near := _one("bandit_cleaver")
	near["shot_t"] = enc.get(&"sim_time")
	_ok("VF6", not bool(enc.call(&"_shot_at", near, 3.5)) and bool(enc.call(&"_shot_at", near, 9.0)), "3.5 m from him it is a fight as ever, 9 m off it is not")
	_close()
	print("SUMMARY: %d passed, %d failed" % [_p, _f])
	quit(0 if _f == 0 else 1)

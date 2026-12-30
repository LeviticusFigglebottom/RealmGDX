extends SceneTree
## Cloud SK magic, specs G110 and G118, lived from New Journey (hybrid) with the spells every staff knows, by the spell key and
## the cast key: Tide and then Storm at the wolf pack, and Flame cast on past the end of his Will.
## Seeded and placed, said here: before each spell at the pack three wolves are set down whole, two metres apart, nine from him
## (they live and come on from there), and his Will is filled; his health is kept up in that part. In the other nothing is.
##   SO0  New Journey boots, the staff is in hand, the pack is there
##   SO1  Storm alone: it strikes one and leaps to one more
##   SO2  Tide soaks all three; then the same Storm hurts each of the three more than Storm alone ever did
##   SO3  planted: without the splash and the chain (what it was), not all three
##   SO4  Flame from a full Will: nothing is taken of him while he has the Will; the first cast beyond it takes health, the
##        next more, and the screen says why; then no spell answers
##   SO5  planted: where what he has not costs nothing, the same casts leave him whole; nor with the journey's backlash at 0
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_soaked.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley
var ce: ValleyCombatEncounters
var field: SpellField
var keep := false
var seen := {}
var home := Vector3.INF


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	process_frame.connect(_look)
	_run.call_deferred()


func _look() -> void:
	if not is_instance_valid(v) or not is_instance_valid(v.player_actor):
		return
	if keep:
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	if v.hud != null and float(v.hud._status_toast_timer) > 0.0:
		for l: String in v.hud._status_toast_lbl.text.split("\n"):
			seen[l] = true


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	keep = false
	await LJ.finish(self, j)
	print("sk_magic_soaked: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 6 else 0)


func _pack() -> Array[Dictionary]:
	return ce._wolves.slice(0, 3)


## Three whole wolves before him, the first in the middle.
func _place(dry: bool) -> void:
	LJ.stand(v, home, home + Vector3(0.0, 0.0, 9.0))
	var at := 0
	for w: Dictionary in _pack():
		var p := LJ.ground(v, home + Vector3([0.0, -2.0, 2.0][at], 0.0, [9.0, 10.0, 10.0][at]))
		w["hp"] = w["max_hp"]
		w["pos"] = Vector3(p.x, p.y - 0.1, p.z)
		w["poise"] = w["max_poise"]
		if dry:
			for s: String in ["wet", "burning", "chilled"]:
				field._drop(String(w["id"]), s)
		at += 1
	J.fill(v)


## One spell at the middle one by the keys: what each of the three lost by it, once the middle one was struck ([] when never).
func _at(spell: String, dry: bool) -> Array:
	for _try in 6:
		if not await J.ready(self, v, spell):
			return []
		_place(dry)
		var had := _pack().map(func(w: Dictionary) -> float: return float(w["hp"]))
		var first: Dictionary = _pack()[0]
		v.player_ctrl.cam_pitch = 0.0
		LJ.face(v, first["pos"])
		await J.look(self, v, (first["pos"] as Vector3) + Vector3(0.0, 0.5, 0.0))
		await J.cast(self, v, 5000)
		await J.frames(self, 20)
		var lost: Array = range(3).map(func(i: int) -> float: return snappedf(float(had[i]) - float(_pack()[i]["hp"]), 0.1))
		if float(lost[0]) > 0.0:
			return lost
	return []


func _wet() -> int:
	return _pack().filter(func(w: Dictionary) -> bool: return field.has_status(String(w["id"]), "wet")).size()


## Tide till all three drip, then Storm. {wet, lost}
func _both() -> Dictionary:
	var out := {"wet": 0, "lost": []}
	for _try in 4:
		await _at("Tide", true)
		out.wet = _wet()
		out.lost = await _at("Storm", false)
		if not (out.lost as Array).is_empty() and int(out.wet) == 3:
			break
	return out


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_soaked")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("SO0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	v.enable_autosave = false
	v.session.set_weather_mode("clear")
	ce = v.combat_encounters
	field = SpellField.of(v)
	await J.frames(self, 10)
	var staffed := await J.staff(self, v)
	keep = true
	_gate("SO0", staffed and _pack().size() == 3, "the staff in hand, a pack in the wood", "%d wolves" % ce._wolves.size())
	if checks == 1 and fails == 1:
		await _end(j)
		return
	home = _open_ground()
	await _soak()
	await _over()
	await _end(j)


## Level ground near the pack with nothing between him and them.
func _open_ground() -> Vector3:
	var den: Vector3 = _pack()[0]["pos"]
	for ring in 8:
		for k in 16:
			var p := LJ.ground(v, den + Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0)) * 6.0 * ring)
			var ok := true
			for q: Vector3 in [Vector3(0, 0, 9), Vector3(-2, 0, 10), Vector3(2, 0, 10)]:
				var g := LJ.ground(v, p + q)
				ok = ok and absf(g.y - p.y) < 1.0 and field._wall(p + Vector3(0.0, 1.2, 0.0), g + Vector3(0.0, 0.5, 0.0)).is_empty()
			if ok:
				return p
	return LJ.ground(v, den + Vector3(0.0, 0.0, -9.0))


func _soak() -> void:
	var alone := [0.0, 0.0, 0.0]                  # the most each has lost to Storm alone in three casts
	var reached: Array = []
	for _i in 3:
		var l := await _at("Storm", true)
		reached.append(l.filter(func(x: float) -> bool: return x > 0.0).size())
		for i in l.size():
			alone[i] = maxf(alone[i], l[i])
	_gate("SO1", reached.min() >= 1 and reached.max() <= 2 and alone[0] > 0.0, "Storm alone strikes one and leaps to one more", "bodies reached %s, the most lost %s" % [reached, alone])
	var both := await _both()
	# (who of the three stands in the bolt's way is chance: the one struck is held against the one struck, the leaps against the leaps)
	var by_size := (both.lost as Array).duplicate()
	var was := alone.duplicate()
	by_size.sort()
	was.sort()
	var more: bool = by_size.size() == 3 and range(3).all(func(i: int) -> bool: return float(by_size[i]) > float(was[i]))
	_gate("SO2", int(both.wet) == 3 and more, "soaked first, each of the three is hurt more than by Storm alone", "soaked %d, lost %s against %s" % [both.wet, both.lost, alone])
	var water := SpellField.school_rule("water")
	var charge := SpellField.school_rule("charge")
	var had := [water.splash_m, charge.chain_most]
	water["splash_m"] = 0.0
	charge["chain_most"] = 0
	var old := await _both()
	water["splash_m"] = had[0]
	charge["chain_most"] = had[1]
	_gate("SO3", int(old.wet) < 3 and (old.lost as Array).size() == 3 and not range(3).all(func(i: int) -> bool: return float(old.lost[i]) > float(alone[i])),
		"planted: without splash and chain not all of them", "soaked %d, lost %s" % [old.wet, old.lost])


## Flame, cast after cast at the empty ground from a full Will, till nothing answers: [[over, health it took, its line], ..]
func _spend() -> Array:
	var out: Array = []
	var a := v.player_actor
	while not field._embers._touches.is_empty():    # (what the last round lit on him has burnt out)
		await process_frame
	a.vitals.reset()
	J.fill(v)
	seen.clear()
	await J.ready(self, v, "Flame")
	for _i in 16:
		await J.look(self, v, a.global_position + Vector3(0.0, 0.2, 7.0))
		a.vitals.stamina = a.vitals.max_stamina
		var hp := a.vitals.hp
		var r := await J.cast(self, v, 5000)
		if r.is_empty():
			continue
		if not bool(r.get("ok", false)):
			out.append(["no", snappedf(hp - a.vitals.hp, 0.1), String(r.get("why", ""))])
			break
		var o: Dictionary = r.get("overcast", {})
		out.append([snappedf(float(r.get("will_over", 0.0)), 0.1), snappedf(hp - a.vitals.hp, 0.1), String(o.get("line", ""))])
	return out


func _over() -> void:
	keep = false
	for w: Dictionary in ce._wolves.duplicate():
		ce._apply_damage_to_target(w, {"raw_damage": 5000.0, "source": "spell_tick", "hit_stop_ms": 0})
	await J.frames(self, 30)
	var got := await _spend()
	var within := got.filter(func(r: Array) -> bool: return r[0] is float and float(r[0]) <= 0.0)
	var past := got.filter(func(r: Array) -> bool: return r[0] is float and float(r[0]) > 0.0)
	var line: String = past[0][2] if not past.is_empty() else ""
	await J.frames(self, 30)
	_gate("SO4", within.size() >= 4 and within.all(func(r: Array) -> bool: return float(r[1]) <= 0.0) and past.size() >= 2 and float(past[0][1]) >= 3.0
		and float(past[-1][1]) > float(past[0][1]) and line != "" and seen.has(line) and String(got[-1][0]) == "no", "past his Will the spell takes the rest out of him, and the screen says so",
		"[over, health, words] %s; on the screen %s" % [got, seen.has(line)])
	Overcast.planted_free = true
	var free := await _spend()
	Overcast.planted_free = false
	var sp := v._valley_spells()
	sp.knobs["magic.backlash"] = 0.0
	var none := await _spend()
	sp.knobs["magic.backlash"] = 1.0
	var whole := func(rows: Array) -> bool: return rows.any(func(r: Array) -> bool: return r[0] is float and float(r[0]) > 0.0) and rows.all(func(r: Array) -> bool: return float(r[1]) <= 0.0)
	_gate("SO5", whole.call(free) and whole.call(none), "planted: with nothing to pay he stays whole; nor with backlash at 0", "%s; %s" % [free, none])

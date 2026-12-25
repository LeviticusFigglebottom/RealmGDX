extends "res://tests/sk/test_sk_magic_law.gd"
## Cloud T, the country's own row beside test_sk_magic_law, whose streets are Belorgard's: a fire spell in the street of the next town
## of the country. New Journey with a staff, by keys (sk_magic_journey.gd); he runs there; the hour is passed by code.
## STAGED: the journey's rule magic.legality says "licensed", so that every people holds a flame alike.
##   CS1  New Journey has the country, and the next town's street has people who look
##   CS2  the first flame they see is a warning in words, by one of them by name
##   CS3  the next is a charge, by that town's own people, and the sheet names that town
##   CS4  F5 and F9 keep both
##   CS5  out on the field nobody's law asks
##   CS6  PLANTED: with one town in the world (as it was) the same street is "outside"
##   godot --headless --path game --script res://tests/country/test_country_spell.gd

const CR := preload("res://tests/country/country_rows.gd")


## Open ground, wherever it is.
func _open(p: Vector3) -> bool:
	var c := LJ.ground(v, p) + Vector3(0.0, 1.3, 0.0)
	if not _clear(c, c + Vector3(0.0, 12.0, 0.0)):
		return false
	return range(8).all(func(a: int) -> bool: return _clear(c, c + Vector3(sin(TAU * a / 8.0), 0.35, cos(TAU * a / 8.0)) * 3.0))


func _run() -> void:
	OS.set_environment("REALM_REGION", "")
	var j: Dictionary = await J.begin(self, "country_spell")
	v = j.get("v")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_gate("CS1", false, "New Journey with the country", String(j.get("error", "")))
		await _end(j)
		return
	await J.frames(self, 10)
	slot = v.local_slot
	var c: RefCounted = CR.new()
	c.v = v
	c.D = CR.TD.new(self, "country_spell")
	c.D.v = v
	c.D.launcher = j["launcher"]
	(v.session.game_session as Object).get("config_overrides")["magic.legality"] = "licensed"
	await c.pass_to_hour(11.0)
	var town: Dictionary = c.next_town()
	await c.into(town)
	var sid := int(town["settlement_id"])
	var street := await find_street()
	_gate("CS1", street and eyes_now() > 0, "in the street of %s people look" % town["name"], "%d of them, %.0f m from its middle" % [eyes_now(), c.off(town)])
	if not street:
		await _end(j)
		return
	var fh := ValleyFirstHour.of(v)
	v.hud.shown_hook = func(t: String) -> void:
		toasts.append(t)
		fh._on_line_shown(t)
	ValleyWorld.planted_one_town = true
	_gate("CS6", not MagicLaw.in_town(v, here()), "planted: with one town in the world this street was outside")
	ValleyWorld.planted_one_town = false
	await J.staff(self, v)
	await J.ready(self, v, "Flame")
	var r1 := await cast_up("warned")
	var said := toasts.filter(func(t: String) -> bool: return t.contains("licence"))
	_gate("CS2", String(r1.get("what", "")) == "warned" and craft().warned(slot) and casts_logged().is_empty() and said.size() == 1 and not String(said[0]).contains("{"), "the first flame they see is a warning", "%s said %s" % [r1, toasts])
	await find_street()
	await J.ready(self, v, "Flame")
	var r2 := await cast_up("charged")
	var sheet: Array = c.law().charges_here(slot)
	_gate("CS3", String(r2.get("what", "")) == "charged" and casts_logged().size() == 1 and sheet.size() == 1 and String(sheet[0]["kind"]) == "IllegalCasting" and int(sheet[0].sid) == sid,
		"the next is a charge in %s" % town["name"], "%s | sheet %s" % [str(r2).left(300), str(sheet).left(300)])
	await quick_save_load(func() -> void: craft().from_dict(slot, {}))
	await c.D.wait_ground()
	_gate("CS4", craft().warned(slot) and c.law().charges_here(slot).size() == 1 and int(c.law().charges_here(slot)[0].sid) == sid, "F5 and F9 keep the warning and the charge")
	var mid: Vector2 = town["pos"]
	var out := mid + (Vector2(v.world.player_spawn.x, v.world.player_spawn.z) - mid).normalized() * 200.0
	_gate("CS5", not MagicLaw.in_town(v, Vector3(out.x, 0.0, out.y)), "out on the field nobody's law asks")
	await _end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("COUNTRY SPELL: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 or checks < 6 else 0)

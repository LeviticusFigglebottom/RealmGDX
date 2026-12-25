extends SceneTree
## Cloud SK magic, weather and iron (docs/cloud/sk/reach/magic_weather.md), lived from New Journey (sk_magic_journey.gd):
## the three spells every staff has, readied by the spell key and cast by the cast key at the yard's posts (one bare
## timber, one in mail), first in fine weather, then in rain. Every rule with and without: test_sk_magic_bodies_keys.gd BK18-21.
## Seeded: the weather itself (ValleySession.set_weather_mode: fine, then rain), Will before each cast, the hour (ten).
##   MW0  New Journey boots, the staff is in hand
##   MW1  Storm: the same bolt hurts the same post more in rain than in fine weather
##   MW2  Storm runs through mail that turns Flame: Storm leaves more of its hurt in the mail post than Flame does
##   MW3  Flame burns on in fine weather and takes no hold in the rain
##   MW4  Storm leaps on to one more post, in either weather (how much further in rain: BK19)
## Planted fault: SK_MAGIC_FAULT=bodies.rain fails MW1 and MW3;
## bodies.schools.charge.iron fails MW2.
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_rain.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const POSTS := ["dummy_timber", "dummy_mail", "dummy_plate"]

var checks := 0
var fails := 0
var v: LivingValley
var field: SpellField


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("sk_magic_rain: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 5 else 0)


func _sky(state: String) -> void:
	v.session.set_weather_mode(state)


func _rec(id: String) -> Dictionary:
	return v.combat_encounters._targets_by_id.get(id, {})


## One readied spell at one post: {ok, hurt: what its first blow left, on: the statuses seen on it, hits: every body it met}.
func _at(spell: String, id: String) -> Dictionary:
	await _quiet()
	if not await J.ready(self, v, spell):
		return {"ok": false, "why": "not ready: " + spell}
	J.fill(v)
	var had := int(_rec(id).hits_taken)
	var first: Array = [0.0]
	var on := {}
	var watch := func() -> void:
		if float(first[0]) == 0.0 and int(_rec(id).hits_taken) > had:
			first[0] = float(_rec(id).last_damage)
		for k: String in field.statuses(id):
			on[k] = true
	process_frame.connect(watch)
	await J.look(self, v, (_rec(id).pos as Vector3) + Vector3(0.0, 1.0, 0.0))
	var r := await J.cast(self, v)
	var end := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < end and float(first[0]) == 0.0:
		await process_frame
	await J.frames(self, 10)
	process_frame.disconnect(watch)
	return {"ok": bool(r.get("ok", false)), "hurt": float(first[0]), "on": on.keys(), "hits": (field.last.get("hits", []) as Array).duplicate()}


func _quiet() -> void:
	var end := Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < end and POSTS.any(func(id: String) -> bool: return not field.statuses(id).is_empty()):
		await process_frame


func _run() -> void:
	J.plant()
	var j: Dictionary = await J.begin(self, "sk_magic_rain")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("MW0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	field = SpellField.of(v)
	v.ai_director.set_hour(10.0)
	_sky("clear")
	await J.frames(self, 20)
	var staffed := await J.staff(self, v)
	await LJ.walk_to(self, v, (_rec("dummy_timber").pos as Vector3) + Vector3(0.0, 0.0, 6.0), 0.0)
	_gate("MW0", staffed, "New Journey boots, the staff is in hand", "sky %s" % v.session.weather_sim.weather_state)
	var fine := {"storm": await _at("Storm", "dummy_timber"), "flame": await _at("Flame", "dummy_timber"),
		"storm_mail": await _at("Storm", "dummy_mail"), "flame_mail": await _at("Flame", "dummy_mail")}
	await _quiet()
	_sky("rain")
	await J.frames(self, 5)
	var rain := {"storm": await _at("Storm", "dummy_timber"), "flame": await _at("Flame", "dummy_timber")}
	print("INFO fine %s" % fine)
	print("INFO rain %s, sky %s %d" % [rain, v.session.weather_sim.weather_state, v.session.weather_sim.precipitation_bps])
	_gate("MW1", float(fine.storm.hurt) > 0.0 and float(rain.storm.hurt) > float(fine.storm.hurt) * 1.25, "Storm hurts more in the rain",
		"fine %.1f, rain %.1f" % [fine.storm.hurt, rain.storm.hurt])
	var kept := func(s: String) -> float: return float(fine[s + "_mail"].hurt) / maxf(0.1, float(fine[s].hurt))
	_gate("MW2", float(fine.flame.hurt) > 0.0 and kept.call("storm") > 1.1 and kept.call("flame") < 0.95, "mail turns Flame and draws Storm",
		"left in the mail of the bare post's hurt: Storm %.2f, Flame %.2f" % [kept.call("storm"), kept.call("flame")])
	_gate("MW3", (fine.flame.on as Array).has("burning") and float(rain.flame.hurt) > 0.0 and not (rain.flame.on as Array).has("burning"),
		"Flame burns on in fine weather, takes no hold in rain", "fine %s, rain %s" % [fine.flame.on, rain.flame.on])
	_gate("MW4", (fine.storm.hits as Array).size() == 2 and (rain.storm.hits as Array).size() == 2, "Storm leaps to the next post either way", "fine %s, rain %s" % [fine.storm.hits, rain.storm.hits])
	await _end(j)

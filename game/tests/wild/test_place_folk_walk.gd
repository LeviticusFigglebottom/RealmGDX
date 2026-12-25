extends "res://tests/wild/test_place_bodies_stand.gd"
## The folk of a place in the living country, as a player meets them (REALM_REGION=1, New Journey by clicks, keys). He is set down 30 m
## off and comes on foot; where the country has no such place one of its own wears it, and that is written.
##   FW1  whoever the day has there is there, of the land's people, dressed for the land
##   FW2  he walks up to one: the key speaks of him, E opens the place's card
##   FW3  the hour of his next work comes while the player looks: he goes there on foot, gets there, and is never set down there
##   FW4  at night nobody is out but one whose day has the night; next morning the same person is there again
##   FW5  F5, F9: the same person
##   FW6  one who died there is gone, today, tomorrow and after a load; the others are as they were
##   FW7  no SCRIPT ERROR
##   FW8  a storm sends him in; when it clears he is out again
##   FW9  saved half way to his next work and loaded: he stands once, at what is his by the hour
## Env: Y_COUNTRY_SEED (5), Y_BODIES=<kind,kind> (default windmill,spore_shrine,sulfur_vent)
## Run: godot --headless --path game --script res://tests/wild/test_place_folk_walk.gd   (some minutes)

const Folk := preload("res://people/place_folk.gd")


func _run() -> void:
	if OS.get_environment("Y_BODIES") == "":
		OS.set_environment("Y_BODIES", "windmill,spore_shrine,sulfur_vent")
	await super()


func _blessings(_p: Variant, _pl: ValleyPlaces) -> void:
	pass


func _clock_to(p: Variant, hour: float) -> void:
	var v: LivingValley = p.v
	var go := posmod(int(hour * 60.0) - posmod(int(ValleyPlaces._tick(v)), 1440), 1440)
	v.session.chronicle.call(&"run_to_tick", int(v.session.chronicle.call(&"now_tick")) + go if v.session.chronicle.has_method(&"now_tick") else p.chron() + go)
	await p.frames(70)


## Person id -> his face and dress as asked for.
func _met(pl: ValleyPlaces, id: String) -> Dictionary:
	var out := {}
	for pid: String in pl.bodies.people_of(id):
		var who: Dictionary = pl.bodies._people._people[pid]["person"].duplicate()
		who.erase(&"climate")                              # what he puts on is the day's
		out[pid] = who
	return out


func _body(p: Variant, kind: String, id: String, wear: Dictionary) -> void:
	var v: LivingValley = p.v
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	await _clock_to(p, 9.1)
	var at: Vector3 = pl.plan_row(id)["pos"]
	await _stand_near(p, at, float(pl.bodies.rows[id]["lie"]["yaw"]), 30.0)
	v.set_live_weather("clear")
	if not await _up(p, pl, id):
		_gate("FW1 " + kind, false, "its body stands")
		return
	await p.frames(80)
	var live := "%s/%s" % [id, Folk.doc()["kinds"][kind]["live"][0]]
	var one := _met(pl, id)
	var who: Dictionary = one.get(live, {})
	_gate("FW1 " + kind, not who.is_empty() and String(who[&"culture"]) == String(pl.bodies.rows[id]["culture"]), "somebody lives there, of the land's people", "%s, sky %s" % [one.keys(), pl.bodies.sky_at(id).get("state")])
	if who.is_empty():
		return
	await _come(p, at)
	var to: Vector3 = pl.bodies._people.pos_of(live)
	for i in 3:
		if v.player_actor.global_position.distance_to(to) > 1.7:
			await _beside(p, to, 1.2)
			to = pl.bodies._people.pos_of(live)
	var title := String(Folk.doc()["callings"][Folk.doc()["kinds"][kind]["live"][0]]["title"])
	var pr: String = p.hud_prompt()
	await p.key("E")
	await p.frames(6)
	var card: String = p.card_text()
	await p.close_all()
	_gate("FW2 " + kind, pr.ends_with("Speak with " + title) and card.contains(String(pl.wp.places[kind]["line"]).left(30)) and not card.contains("nobody"), "he is come up to and spoken to, and the card does not say that nobody is here",
		"%.1f m off, '%s'" % [v.player_actor.global_position.distance_to(to), pr])
	# A storm sends him in, on foot; it clears, and he is out again.
	v.set_live_weather("storm")
	await p.frames(3)
	var sky_of: Callable = pl.bodies.sky_of
	if not bool(pl.bodies.sky_at(id)["storm"]):          # over another land than home's it only rains: his own storm, then
		pl.bodies.sky_of = func(at_id: String) -> Dictionary: return (sky_of.call(at_id) as Dictionary).merged({"storm": true, "state": "storm", "acts": true, "live": true}, true)
	var left := false
	for q in 400:
		await p.frames(3)
		if not pl.bodies._up[id]["folk"].has(live) or bool(pl.bodies._up[id]["folk"][live]["leaves"]):
			left = true
			break
	var storm: Dictionary = pl.bodies.sky_at(id)
	pl.bodies.sky_of = sky_of
	v.set_live_weather("clear")
	await p.frames(120)
	_gate("FW8 " + kind, left == PoiSky.gone_in(kind, storm) and left and pl.bodies._up[id]["folk"].has(live) and not bool(pl.bodies._up[id]["folk"][live]["leaves"]),
		"a storm sends him in, and he comes back out", "storm: %s, %s" % [storm.get("state"), "went" if left else "stayed"])
	# To shortly before his next spot; then the sky goes on in small steps, as it does in play while the Chronicle waits for its whole
	# hour, till he has turned to it, and stands still while he walks. His place is read at every look.
	var hooks: Array = (pl.bodies.made_of(id)["hooks"] as Array).map(func(h: Dictionary) -> String: return String(h["kind"]))
	var me: Dictionary = {}
	for q: Dictionary in Folk.of({"id": id, "kind": kind, "key": pl.bodies.key, "day": ValleyPlaces.today(v), "culture": pl.bodies.rows[id]["culture"], "biome": pl.bodies.rows[id]["biome"]}):
		if q["id"] == live:
			me = q
	var first := String(Folk.at_hour(me, 9.1, {}, hooks)["spot"])
	var turns := 9.1
	while turns < 22.0 and String(Folk.at_hour(me, turns, {}, hooks)["spot"]) in [first, ""]:
		turns += 0.05
	await _clock_to(p, turns - 0.2)
	var goes_to := String(Folk.at_hour(me, turns + 0.02, {}, hooks)["spot"])
	var aim: Vector3 = pl.bodies.hooks_of(id, goes_to)[0]["pos"] if goes_to != "" else Vector3.INF
	var leap := 0.0
	var walked := 0.0
	var was := pl.bodies._people.pos_of(live)
	var began := was
	for q in 900:
		if q % 10 == 0:
			(v.atmosphere_rig as AtmosphereRig).set_hour(minf(turns - 0.2 + float(q) / 10.0 * 0.03, turns + 0.02), false)
		await p.frames(3)
		if not pl.bodies._people.has_person(live):
			break
		var now := pl.bodies._people.pos_of(live)
		leap = maxf(leap, now.distance_to(was))
		walked += now.distance_to(was)
		was = now
		if walked > 0.5 and not pl.bodies._people.on_way(live):
			break
	_gate("FW3 " + kind, leap < 0.6 and walked > 1.0 and was.distance_to(aim) < 0.3, "he goes to his next work on foot and gets there",
		"at %.2f from %s %s to %s %s: %.1f m walked, longest step %.2f m, ends %.2f m off" % [turns, first, began, goes_to, aim, walked, leap, was.distance_to(aim)])
	# He is called back to where he was and the journey saved with him half way: loaded, he is there once, at what is his by the hour.
	(v.atmosphere_rig as AtmosphereRig).set_hour(turns - 0.15, false)
	was = pl.bodies._people.pos_of(live)
	var half := false
	for q in 300:
		await p.frames(2)
		if not pl.bodies._people.has_person(live):
			break
		half = pl.bodies._people.on_way(live) and pl.bodies._people.pos_of(live).distance_to(was) > 0.5
		if half:
			break
	await p.key("F5")
	await p.frames(10)
	await p.key("F9")
	await p.frames(60)
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	_dress(pl, v, wear)
	await _up(p, pl, id)
	await p.frames(80)
	for q in 400:                                # the hour of his next work may come while the place loads: then he is on his way to it
		if pl.bodies._people != null and pl.bodies._people.has_person(live) and not pl.bodies._people.on_way(live) \
				and pl.bodies._people.pos_of(live).distance_to(pl.bodies.hooks_of(id, String(Folk.at_hour(me, ValleyPlaces.sky_hour(v), {}, hooks)["spot"]))[0]["pos"]) < 0.3:
			break
		await p.frames(3)
	var due := String(Folk.at_hour(me, ValleyPlaces.sky_hour(v), {}, hooks)["spot"])
	var back: Vector3 = pl.bodies._people.pos_of(live) if pl.bodies._people != null else Vector3.INF
	var stands: Vector3 = pl.bodies.hooks_of(id, due)[0]["pos"] if due != "" else Vector3.INF
	_gate("FW9 " + kind, half and pl.bodies.people_of(id).count(live) == 1 and str(_met(pl, id).get(live)) == str(who) and back.distance_to(stands) < 0.3, "saved half way between two works, he is at his work after the load",
		"half way: %s; at %.2f due at %s %s, stands at %s" % [half, ValleyPlaces.sky_hour(v), due, stands, back])
	await _clock_to(p, 2.0)
	var night := pl.bodies.people_of(id)
	var his_night := String(Folk.at_hour(me, 2.0, {}, hooks)["spot"]) != ""      # one who sits up by his fire is seen there
	await _clock_to(p, 9.1)
	var again := _met(pl, id)
	_gate("FW4 " + kind, night.has(live) == his_night and (his_night or night.is_empty()) and str(again.get(live)) == str(who), "at night nobody is out but one whose day says so; next day the same person", "at two %s, by his day %s; %s" % [night, his_night, again.keys()])
	await p.key("F5")
	await p.frames(10)
	await p.key("F9")
	await p.frames(60)
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	_dress(pl, v, wear)
	await _up(p, pl, id)
	await p.frames(80)
	_gate("FW5 " + kind, str(_met(pl, id).get(live)) == str(who), "after a load the same person", str(pl.bodies.people_of(id)))
	pl.store(v).place(id)["folk"] = {live.get_slice("/", 1): {"gone": "dead"}}
	await _clock_to(p, 2.0)
	await _clock_to(p, 9.1)
	var dead := pl.bodies.people_of(id).has(live)
	await p.key("F5")
	await p.frames(10)
	pl.store(v).place(id).erase("folk")
	await p.key("F9")
	await p.frames(60)
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	_dress(pl, v, wear)
	await _up(p, pl, id)
	await p.frames(80)
	_gate("FW6 " + kind, not dead and not pl.bodies.people_of(id).has(live), "who died there stays gone, after a load too", str(pl.bodies.people_of(id)))

extends SceneTree
## Cloud X: the curfew of a town in the country is kept by its own watch. New Journey (the near country), its largest town, half past ten at
## night; he stands in the square.
##   CC1  nobody of the watch is in the street: the nearest gets up, says who he is, comes to him and asks him his business
##   CC2  the fine is paid and he goes his way; nobody asks him again that night
##   CC3  PLANTED (planted_stale_door): the way to him measured from where the watchman was last seen by daylight, he gives up on his own
##        doorstep, as he did (test_life_thief_country TH7)
## STAGED by code: the town's curfew and that the realm has none of its own, a clear night, the hours, and where the watchman was last seen (beside the player: by day he may stand there).
##   godot --headless --path game --script res://tests/life/test_curfew_country.gd [-- seed=N]

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null
var told: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


## A new night: the curfew from 22, nobody asked yet, the watchman's body where the player saw him last.
func _night(town: Dictionary) -> void:
	var sid := int(town["settlement_id"])
	await c.pass_to_hour(18.0)
	var st: Dictionary = ValleyNight.state(c.v.session)
	st["curfew"] = {}
	st["curfew_over"] = -1
	ValleyNight.step_curfew(c.v.session, ["unrest"], c.tick(), sid)
	RealmLawBook.of(c.v.session).pins = {0: ["open_market"]}      # this realm may have a curfew of its own (batch 11: the Dusk Horn), whose card comes up first
	await c.pass_to_hour(22.5)
	c.v.set_live_weather("clear")                                  # in fog he may lose him, and rightly
	await c.go(town["pos"])
	var towns: ValleyLawTowns = c.life().towns_of(c.v)
	var a: SettlementCrowd.Agent = towns.town(sid).by_key.get(towns.watch_key(sid), null)
	if a != null and not a.drawn:
		a.pos = c.v.player_actor.global_position + Vector3(3.0, 0.0, 0.0)
	print("    the watch: %s, %.0f m off, indoors %s" % [a.r.get("name", "?") if a != null else "nobody", a.pos2.distance_to(Vector2(c.v.player_actor.global_position.x, c.v.player_actor.global_position.z)) if a != null else -1.0,
		a != null and a.phase == SettlementCrowd.PH_INDOORS])


## Until he is spoken to, or `s` seconds; how long.
func _asked(s: float) -> float:
	var night := ValleyNightLife.of(c.v)
	var t := 0.0
	while t < s:
		if night.mode == "card":
			return t
		if night.last_stop == "lost":
			return -1.0
		await c.seconds(0.5)
		t += 0.5
	return -1.0


func _run() -> void:
	var seed_v := 1
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("seed="):
			seed_v = int(arg.trim_prefix("seed="))
	c = LC.new()
	if not c.gate("CC0", await c.boot_seed(self, "curfew_country", seed_v, {}), "New Journey with the near country"):
		quit(await c.end("CURFEW COUNTRY"))
		return
	c.v.hud.shown_hook = func(t: String) -> void: told.append(t)
	var recs: Array = SettlementServices.design_of(c.v).settlement_recs.duplicate()
	recs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["buildings"] as Array).size() > (b["buildings"] as Array).size())
	var town: Dictionary = recs[0]
	await c.into(town)
	c.tl().pay(c.v, 200)
	var night := ValleyNightLife.of(c.v)

	ValleyNightLife.planted_stale_door = true
	night.last_stop = ""
	await _night(town)
	var bad := await _asked(90.0)
	c.gate("CC3", bad < 0.0 and night.last_stop == "lost", "PLANTED: measured from where he was last seen, he gives up at his door", "%.0f s, %s" % [bad, night.last_stop])
	ValleyNightLife.planted_stale_door = false

	told.clear()
	night.last_stop = ""
	await _night(town)
	var t1 := await _asked(140.0)
	var ids: PackedStringArray = c.D.card_ids()
	c.gate("CC1", t1 >= 0.0 and "go" in ids and "fine" in ids and told.any(func(t: String) -> bool: return t.contains(" of the watch")), "the town's own watch comes to him, with a word first",
		"after %.0f s, %s, %s | %s" % [t1, night.last_stop, str(ids), str(told).left(300)])
	var p0: int = c.purse()
	await c.D.click("fine")
	await c.seconds(1.0)
	var paid: bool = night.last_stop == "fine" and c.purse() < p0
	await c.seconds(35.0)
	c.gate("CC2", paid and night.mode == "", "he pays, and is asked no more that night", "%d coppers, %s" % [p0 - c.purse(), night.last_stop])
	quit(await c.end("CURFEW COUNTRY"))

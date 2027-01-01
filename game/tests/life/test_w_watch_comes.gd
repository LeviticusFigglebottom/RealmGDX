extends SceneTree
## QA 2026-12-23 (INBOX_W 22:20 ET, 3): a theft in plain sight, "Guards!", and nobody came for hours; the granary burnt, and
## the town had no word for it. The live valley, seed 42:
##   WC1  a bystander sees a theft with no guard in earshot: charged at once, and nobody of the watch knows
##   WC2  PLANTED FAULT: nobody carries it: an hour later the watch still does not know
##   WC3  with the word carried, the watch knows within the hour
##   WC4  and comes: the arrest card is before him while he stands in the square
##   WF0  the granary burns (a thatch the day has wetted only smokes: then the sky is dried first)
##   WF1  PLANTED FAULT: the granary's fire is no word to the town
##   WF2  the same evening the town's trouble is the fire, and most of whom he asks speak of it
##   WF4  with the granary gone nobody praises the harvest; and only who knows it was he says so
##   WF3  two days on they still speak of it, as of something past
## godot --headless --path game --script res://tests/life/test_w_watch_comes.gd

const FIRE_WORDS := ["fire", "smoke", "burn", "ash", "flame", "bucket", "nobody was in there", "got it out", "how it started"]

var _p := 0
var _f := 0
var lv: LivingValley
var _know := 0          # of those asked last: who holds the deed as his; who said so to his face; did any praise the harvest
var _blame := 0
var _praise := false


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_p += int(good)
	_f += int(not good)
	print("  [%s] [%s] %s%s" % ["PASS" if good else "FAIL", id, what, ("  -- " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


## The clock set on to `hour` today or tomorrow.
func _to_hour(hour: int) -> void:
	var now := posmod(ValleyOrientation.visible_minute(lv), 1440)
	ValleyOrientation.pass_minutes(lv, posmod(hour * 60 - now, 1440))
	await _frames(20)


## How many of the townspeople asked have a word of the fire, of how many; and one of the lines.
func _speak_of_fire() -> Array:
	var said := 0
	var asked := 0
	var one := ""
	_know = 0
	_blame = 0
	_praise = false
	for k: String in ["marta_quillfeather", "maelis_coin", "vela_loom", "dain_copper", "orin_forge", "wendel_marsh", "tessa_road", "harl_tenpenny"]:
		var npc: int = lv.session.deeds.person_by_key(k)
		if npc == 0:
			continue
		var t := ValleyTalk.of(lv)
		var r: Dictionary = t.talk_to(npc)
		var lines: Array = (r.get("lines", []) as Array).duplicate()
		for m: Dictionary in r.get("menu", []):
			if String(m.get("id", "")) == "topic:town":
				lines.append_array((lv.session.deeds.dialogue.choose(0, npc, "topic:town") as Dictionary).get("lines", []))
		t.close()
		if lines.is_empty():
			continue
		var names_him := false
		for l: Dictionary in lines:
			var low := String(l.get("text", "")).to_lower()
			_praise = _praise or low.contains("harvest i can remember") or low.contains("barns are full") or low.contains("we'll feast")
			names_him = names_him or low.contains("since you put the torch") or low.contains("you set fire to") or low.contains("you burned") or low.contains("you torched") or low.contains("alight and watched it burn") or low.contains("was your doing") or low.contains("i know you lit it") or low.contains("fire-starter") or low.contains("welcome here again")      # (all of deeds.what.Arson, the verbs of lexicon deed.Arson, and town.deed.set_fire)
			print("      %s [%s] %s" % [k, String(l.get("kind", "")), String(l.get("text", ""))])
		_blame += int(names_him)
		asked += 1
		_know += int(ValleyDeedConsequences.knows_newest(lv.session, 0, npc))
		for l: Dictionary in lines:
			if not (String(l.get("kind", "")) in ["town", "topic"]):      # (the talk of what grain costs since is another's)
				continue
			var hit := false
			for w: String in FIRE_WORDS:
				hit = hit or String(l.get("text", "")).to_lower().contains(w)
			if hit:
				said += 1
				one = String(l.text)
				break
	return [said, asked, one]


func _run() -> void:
	var base := OS.get_user_data_dir().path_join("test_w_watch_comes")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(20)
	await _to_hour(10)
	var d: ValleyDeeds = lv.session.deeds
	d.ensure()
	var law := ValleyLaw.of(lv.session)
	var pr := lv._deeds_presenter()
	var at: Vector3 = pr.stall_front_at(0, 0.0)
	at.y = float(lv.world.landscape.ground_y_at(at.x, at.z)) + 0.1
	lv.world.teleport_player(lv.player_actor, at)
	await _frames(10)

	# A theft two townspeople see from 4 m, no guard in earshot.
	var keeper: int = d.person_by_key("dain_copper")
	var obs: Array = [{"id": keeper, "key": "dain_copper", "pos": at + Vector3(0.0, 1.5, 1.5), "facing": Vector3(0.0, 0.0, -1.0), "awake": true}]
	for k: String in ["vela_loom", "maelis_coin"]:
		obs.append({"id": d.person_by_key(k), "key": k, "pos": at + Vector3(4.0 if k == "vela_loom" else -4.0, 1.5, 0.0), "facing": Vector3(-1.0 if k == "vela_loom" else 1.0, 0.0, 0.0), "awake": true})
	var rec := {}
	for _i in 8:
		rec = d.steal_from_stall(0, at, obs, Callable())
		if not law.open_charges(0).is_empty():
			break
	var charges := law.open_charges(0)
	var ev := int((charges[0] as Dictionary).ev) if not charges.is_empty() else 0
	_ok("WC1", ev != 0 and String(rec.get("hue_and_cry", "")) == "" and not law.watch_told(ev), "seen and charged at once, and nobody of the watch knows", str(charges).left(200))
	ValleyLaw.planted_no_word = true
	ValleyOrientation.pass_minutes(lv, 61)
	await _frames(90)
	_ok("WC2", not law.watch_told(ev), "PLANTED FAULT: with nobody to carry it the watch does not know an hour on")
	ValleyLaw.planted_no_word = false
	ValleyOrientation.pass_minutes(lv, 61)
	await _frames(90)
	_ok("WC3", law.watch_told(ev), "the word is carried: the watch knows within the hour")
	var t0 := Time.get_ticks_msec()
	var m0 := ValleyOrientation.visible_minute(lv)
	while Time.get_ticks_msec() - t0 < 150000 and not (pr.is_card_open() and String(pr.get(&"_card_kind")) == "arrest"):
		await process_frame
	_ok("WC4", pr.is_card_open() and String(pr.get(&"_card_kind")) == "arrest", "the watch comes for him where he stands", "%.0f s, %d game minutes" % [(Time.get_ticks_msec() - t0) / 1000.0, ValleyOrientation.visible_minute(lv) - m0])
	d.arrest_choice(0, "pay")
	pr.close_card()
	await _frames(10)

	# The granary, burnt in the afternoon with nobody by.
	await _to_hour(16)
	ValleyDeeds.planted_mute_fire = true
	# A wet thatch only smokes (cloud WE): the day this world draws may be a wet one, and this row asks after a fire that took.
	var ws := WeatherActs.sim_of(lv.session)
	print("      the sky at four: %s, the thatch %s" % [ws.weather_state, "would burn" if WeatherActs.thatch_refuses(lv.session) == &"" else "refuses: " + String(WeatherActs.thatch_refuses(lv.session))])
	if WeatherActs.thatch_refuses(lv.session) != &"":
		ws.set_weather_override("clear")
		ws.ground_soak_bps = 0
		ws.ground_snow_bps = 0
	var fire := d.burn_granary(0, ValleyDeeds.GRANARY_POS + Vector3(-5.0, 0.0, 1.0), [])
	_ok("WF0", not fire.has("smoulder") and bool((lv.session.get_structure_state(0) as Dictionary).get("granary_burned", false)), "the granary's thatch took fire", String(WeatherActs.thatch_refuses(lv.session)))
	await _to_hour(18)
	d.update_town_pressure()
	var mute := await _speak_of_fire()
	_ok("WF1", not (&"fire" in d.store.town_reasons or "fire" in d.store.town_reasons), "PLANTED FAULT: the granary's fire is no word to the town", "%d of %d; %s" % [mute[0], mute[1], str(d.store.town_reasons)])
	ValleyDeeds.planted_mute_fire = false
	d.update_town_pressure()                             # it burns
	await _to_hour(20)
	d.update_town_pressure()                             # it is out
	var stage := String(preload("res://people/town_story.gd").stage_of(d.store.town_story, "fire"))
	var said := await _speak_of_fire()
	_ok("WF2", stage in ["here", "easing"] and int(said[0]) * 2 >= int(said[1]) and int(said[1]) >= 5 and int(said[0]) > int(mute[0]), "the same evening the town speaks of the fire", "%d of %d; \"%s\"; reasons %s, fire %s" % [said[0], said[1], said[2], str(d.store.town_reasons), preload("res://people/town_story.gd").stage_of(d.store.town_story, "fire")])
	_ok("WF4", not _praise and _blame == _know, "nobody praises the harvest, and he is named for it only by who knows it was he", "%d name him, %d know" % [_blame, _know])
	ValleyOrientation.pass_minutes(lv, 2 * 1440 - 180)
	await _frames(30)
	d.update_town_pressure()
	var later := await _speak_of_fire()
	_ok("WF3", not ("fire" in d.store.town_reasons) and int(later[0]) >= 1, "two days on it is past, and still spoken of", "%d of %d; \"%s\"" % [later[0], later[1], later[2]])

	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await process_frame
	print("WATCH COMES: %d passed, %d failed" % [_p, _f])
	quit(_f)

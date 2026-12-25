extends "res://scenes/valley/tests/test_key_as_told.gd"
## test_key_as_told with the country on (REALM_REGION=1): the key does what the HUD says at a settlement's stall, bed and
## people, at a dungeon's mouth and at the wild places, and nothing where the HUD is empty.
##   KC0  the valley stands with the country on
##   KC1  every place, nest and lookout of the land that hears the key has words of its own
##   KC2  rings about stalls, beds, residents, a mouth and wild places: wherever the HUD is empty, E changes nothing
##   KC3  where the words stand E does something, for each kind of place (a card, a talk, the way down)
##   KC3b below a mouth, in a site's own level, the HUD names the way out and E takes it
##   KC4  PLANTED FAULT: a stall's card opened at a silent spot is caught by the sweep's own look, and a place without
##        words by KC1's
##   godot --headless --path game --script res://scenes/valley/tests/test_key_as_told_country.gd   (exit = failures)

const NEAR_RINGS: Array[float] = [0.8, 2.4, 3.4, 4.6, 7.0, 9.5]


## Goes far off and waits until the ground there is live.
func _travel(at: Vector3) -> void:
	lv.world.teleport_player(lv.player_actor, Vector3(at.x, float(lv.world.ground_y_at(at.x, at.z)) + 0.3, at.z))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 90000 and lv.world.is_held(lv.player_actor):
		await physics_frame
	await _settle(30)


static func _wordless(rows: Array) -> Array[String]:
	var out: Array[String] = []
	for r: Array in rows:
		var t := String(r[1])
		if t.substr(t.find("]") + 1).strip_edges() == "":
			out.append(String(r[0]))
	return out


## Until the ground under him is live (the open country holds him till then).
func _set_down() -> void:
	var t0 := Time.get_ticks_msec()
	while lv.world.is_held(lv.player_actor) and Time.get_ticks_msec() - t0 < 90000:
		await _settle(1)


## Faces `at` from close by and presses E where words stand: what they said and whether anything changed.
func _use(at: Vector3) -> Dictionary:
	for r: float in [1.6, 1.0, 2.2, 3.0]:
		for k in 6:
			await _stand(at + Vector3(sin(TAU * k / 6.0), 0.0, cos(TAU * k / 6.0)) * r, at)
			await _set_down()
			await _settle(18)
			var w := _words()
			if w == "":
				continue
			var s0 := _state()
			var tick0 := Time.get_ticks_msec()
			await _key(KEY_E)
			while _state() == s0 and Time.get_ticks_msec() - tick0 < (90000 if SiteDescent.is_waiting(lv) else 20000):
				await _settle(2)         # a mouth's level may still be building
			var changed := _state() != s0
			await _clear()
			return {"words": w, "changed": changed}
	return {"words": "", "changed": false}


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	await _boot("test_key_as_told_country")
	var ok0 := lv.world != null and lv.world.region != null
	_ok("KC0", ok0, "the valley stands with the country on")
	if not ok0:
		await _end()
		return
	var t0 := Time.get_ticks_msec()
	while "_warm_task" in lv.world.region and int(lv.world.region.get("_warm_task")) >= 0 and Time.get_ticks_msec() - t0 < 400000:
		await physics_frame

	var wild: ValleyPlaces = ValleyLife.of(lv).provider("places") as ValleyPlaces
	wild.ensure_plan(lv)
	var rows: Array = []
	for p: Dictionary in wild.plan_list + wild.nest_list:
		rows.append([String(p["id"]), wild.interact_prompt(lv, {"id": ValleyPlaces.CAND + String(p["id"])})])
	for vt: Dictionary in wild.wp.valley.get("vantages", []):
		rows.append([String(vt["id"]), wild.interact_prompt(lv, {"id": ValleyPlaces.CAND + ValleyPlaces.VANTAGE_PREFIX + String(vt["id"])})])
	var mute := _wordless(rows)
	_ok("KC1", rows.size() > 10 and mute.is_empty(), "%d places, nests and lookouts have words" % rows.size(), "without: %s" % str(mute))

	var design := SettlementServices.design_of(lv)
	var pts := SettlementServices.points_of(design, SettlementServices.kit_of(lv))
	var stops: Array = []                                # [kind, place]
	for kind: String in ["stall", "bed"]:
		var n := 0
		for pt: Dictionary in pts:
			if String(pt["kind"]) == kind and n < 2:
				stops.append([kind, pt["pos"]])
				n += 1
	for e: Dictionary in SettlementEntrances.entrances_of(lv).slice(0, 1):
		stops.append(["mouth", Vector3((e["mouth"] as Vector2).x, 0.0, (e["mouth"] as Vector2).y)])
	for p: Dictionary in wild.plan_list.slice(0, 2):
		stops.append(["wild", p["pos"]])
	var silent := 0
	var bad: Array[String] = []
	var words := {}
	var used := {}
	var talked := false
	for st: Array in stops:
		await _travel(st[1])
		var u := await _use(st[1])
		if String(u.words) != "":
			used[st[0]] = bool(used.get(st[0], false)) or bool(u.changed)
			words[u.words] = u.changed
		# Seven to a ring, not five: with more people about the places fewer spots are empty (58 of the 61 asked for, none of them bad).
		var sw := await _sweep([[st[0], st[1]]], NEAR_RINGS, 7)
		silent += int(sw.silent)
		bad.append_array(sw.bad as Array)
		if not talked and String(st[0]) in ["stall", "bed"]:
			var crowd := SettlementTalk.crowd_of(lv)
			for a: SettlementCrowd.Agent in (crowd.drawn_agents() if crowd != null else []).slice(0, 4):
				var ut := await _use(a.pos)
				if String(ut.words).begins_with("Talk to"):
					used["resident"] = bool(ut.changed)
					words[ut.words] = ut.changed
					talked = true
				var sr := await _sweep([["a resident", a.pos]], [1.2, 3.2, 5.0], 4)
				silent += int(sr.silent)
				bad.append_array(sr.bad as Array)
	_ok("KC2", silent > 60 and bad.is_empty(), "where the HUD is empty E changes nothing (%d such spots)" % silent, "%d bad: %s" % [bad.size(), "; ".join(bad.slice(0, 5))])
	var want: Array[String] = ["stall", "bed", "mouth", "wild", "resident"]
	_ok("KC3", want.all(func(k: String) -> bool: return bool(used.get(k, false))), "at the words E does something, for each kind", "%s | %s" % [str(used), str(words)])

	var mouth: Array = stops.filter(func(x: Array) -> bool: return x[0] == "mouth")
	await _travel(mouth[0][1])
	var down := ""
	var up := false
	for k in 8:
		var at: Vector3 = mouth[0][1]
		await _stand(at + Vector3(sin(TAU * k / 8.0), 0.0, cos(TAU * k / 8.0)) * 1.5, at)
		await _settle(18)
		if not _words().begins_with("Go down"):
			continue
		await _key(KEY_E)
		var tick1 := Time.get_ticks_msec()
		while not (lv._in_dungeon and lv.site_dungeon_slot_here() >= 0) and Time.get_ticks_msec() - tick1 < (90000 if SiteDescent.is_waiting(lv) else 10000):
			await _settle(1)
		await _settle(20)
		down = _words() if lv._in_dungeon else "(never got down)"
		await _key(KEY_E)
		up = not lv._in_dungeon
		break
	_ok("KC3b", UiPanelModel.shared_strings().tr_marked(LivingValley.WAY_OUT_WORDS).ends_with(down) and down.length() > 6 and up, "in a site's level the HUD names the way out and E takes it", down)

	await _clear()
	var s0 := _state()
	SettlementServices.of(lv).use_point(pts[0])
	await _settle(2)
	var seen := _state() != s0
	_ok("KC4", seen and str(_wordless([["a", "[@interact] "], ["b", "[@interact] Read it"]])) == "[\"a\"]", "PLANTED FAULT: a card with no words, and a place without any, are caught", "%s -> %s" % [s0, _state()])
	OS.set_environment("REALM_REGION", "")
	await _end()

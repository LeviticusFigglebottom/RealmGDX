extends "res://tests/life/test_fix_forge.gd"
## Cloud X voice, the slips of AUDIT_2 #9 (PLAY_1 B5-B7, PLAY_2 #13), read where the player reads them. From New
## Journey (hands and eyes from test_fix_forge):
##   VS1  the five systems that read the interact key themselves (yard muster, sellswords, stable, land for sale, Maud):
##        no visible label, button or key cap on the screen holds a raw "[@interact]", and the cap shows the bound key
##        (ValleyHUD.prompt_text() does give the raw marker: it is what QA's driver printed). Also with the interact key
##        unbound. Planted: a label with the marker in it is found by the same reader
##   VS2  every choice of every place of the wild (88 kinds): no two articles in a row in what it says
##   VS3  the Chronicle's lines as the places tell them: no tag, no state word, no raw date; the live valley's own
##        events too. Planted: the raw line fails the same check
##   VS4  people who stood on the road and were never spoken to leave without a word; once spoken to, it is said
##   VS5  the date on a trip's card is said in words
##   VS6  0 SCRIPT ERRORs
##
## Run: godot --headless --path game --script res://tests/voice/test_voice_slips.gd

const Cap := preload("res://ui/kit/ui_keycap.gd")

## Lines as chronicle/theme/theme.cpp writes them (tag padded to ten), and what must not be left of them.
const RAW_LINES: Array[String] = [
	"y  5 m07  SITUATION threat opens in Pellaemund", "SITUATION missing_person resolved in Draidor",
	"ARMY      the Empire of Caeliabrook raises a host of 174 at Pellaemund", "ARMY      the host of Norrim breaks up",
	"LEAGUE    the league against Norrim disbands (3 realms)", "OFFICE    Aldwin is given the lands of Draidor by Yvain",
	"DELAY     a caravan of Draidor bound for Pellaemund is held up near Draidor by snow: 2 days late",
	"THREAT    raiders strike Draidor (strike 2)", "FIRE OUT  the fire in Draidor is out", "A quiet year in Draidor",
]


static func two_articles(text: String) -> bool:
	return RegEx.create_from_string("(?i)\\b(a|an|the) (a|an|the) ").search(text) != null


## What is wrong with a Chronicle line as it is told ("" = nothing).
static func untold(line: String) -> String:
	if RegEx.create_from_string("\\b[A-Z]{3,}\\b").search(line) != null:
		return "a tag"
	if RegEx.create_from_string("\\b(opens|moot|resolved|expired) in |_|\\(strike").search(line) != null:
		return "a state word"
	if RegEx.create_from_string("(?i)\\by ?\\s*\\d+ m\\d").search(line) != null:
		return "a raw date"
	return ""


## Every text the player can see now: labels, rich text, buttons, key caps, words in the world.
func _visible_texts() -> Array[String]:
	var out: Array[String] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if (n is CanvasItem and not (n as CanvasItem).is_visible_in_tree()) or (n is Node3D and not (n as Node3D).is_visible_in_tree()):
			continue
		if n is Label or n is Button or n is Label3D:
			out.append(String(n.get(&"text")))
		elif n is RichTextLabel:
			out.append((n as RichTextLabel).get_parsed_text())
		elif n is Control and n.get(&"key") is String:      # a key cap (the kit's and the valley HUD's own) draws its key
			out.append(String(n.get(&"key")))
	return out


func _raw_markers() -> Array:
	return _visible_texts().filter(func(t: String) -> bool: return t.contains("[@") or t.contains("@interact"))


func _run() -> void:
	var j := await LJ.begin(self, "voice_slips")
	_gate("VS0", bool(j.get("ok", false)), "New Journey boots into the walked valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		_end(j)
		return
	v = j["v"]
	await _frames(90)
	await _close_all()

	# ---- VS1: the marker
	var mo := ValleyMounts.of(v)
	var hs := ValleyHomestead.of(v)
	var spots := {"the yard muster": ValleyWarBand.of(v)._yard_pos(), "the sellswords": ValleySellswords.of(v).captain_pos(),
		"the stable": mo.stable_anchor(), "Maud": mo.stablemaster_pos()}
	var site: Dictionary = hs.sites.get(hs.site_of(v.local_slot), {})
	if site.has("table"):
		spots["the land for sale"] = site["table"]
	var cap: Control = v.hud.get(&"_prompt_key")
	var lbl: Label = v.hud.get(&"_prompt_lbl")
	var bound := Cap.action_text(&"interact")
	var shown := 0
	var raw_seen: Array = []
	for what: String in spots:
		var at: Vector3 = spots[what]
		var said := ""
		for k in 8:
			var a := TAU * float(k) / 8.0
			await LJ.walk_to(self, v, at + Vector3(sin(a), 0.0, cos(a)) * 1.4, 0.0)
			_look_at(at)
			for _i in 30:
				await process_frame
				raw_seen.append_array(_raw_markers())
			if _prompt().begins_with("[@interact]") and v.hud.prompt_is_manual():
				said = _prompt()
				break
		print("  %s: prompt_text() '%s'; the screen: cap '%s' visible=%s, words '%s'" % [what, said, cap.get(&"key"), str(cap.visible), lbl.text])
		if said != "" and cap.is_visible_in_tree() and String(cap.get(&"key")) == bound and not lbl.text.contains("["):
			shown += 1
	_gate("VS1", spots.size() == 5 and shown == 5 and raw_seen.is_empty() and lbl.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"at all five the screen shows the bound key '%s' and the words, never the marker" % bound, "shown %d raw %s" % [shown, str(raw_seen.slice(0, 5))])
	var keep := InputMap.action_get_events(&"interact")
	InputMap.action_erase_events(&"interact")
	v.hud.show_prompt("[@interact] Hire swords")
	await _frames(3)
	var unbound := _raw_markers()
	var unbound_txt := "panel %s cap '%s' visible=%s words '%s'" % [str(lbl.is_visible_in_tree()), cap.get(&"key"), str(cap.visible), lbl.text]
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_MIDDLE
	InputMap.action_add_event(&"interact", mouse)
	v.hud.show_prompt("[@interact] Hire swords")
	await _frames(3)
	var on_mouse := String(cap.get(&"key"))
	InputMap.action_erase_events(&"interact")
	for ev: InputEvent in keep:
		InputMap.action_add_event(&"interact", ev)
	v.hud.clear_prompt()
	_gate("VS1", unbound.is_empty() and on_mouse == "Middle Click", "with no key bound to interact, or a mouse button, no marker is shown either", "%s; mouse '%s'" % [unbound_txt, on_mouse])
	var bad := Label.new()
	bad.text = "[@interact] Hire swords"
	v.hud.add_child(bad)
	await _frames(1)
	cap.call(&"set_key", "@interact")      # what an unbound key wrote on the cap before the fix
	cap.visible = true
	v.hud.get(&"_prompt_panel").visible = true
	var caught := _raw_markers()
	bad.free()
	v.hud.clear_prompt()
	_gate("VS1", caught.size() == 2, "planted: a label and a key cap with the raw marker are both found by the same reader", str(caught))

	# ---- VS2: the places' words
	var wp := WildPlaces.new()
	var doubled: Array = []
	var n_said := 0
	for poi: String in wp.places:
		var states: Array[String] = ["day"]
		for c: Dictionary in wp.choices_of(poi, states):
			for hour: float in [12.0, 1.0]:
				var r := wp.resolve(poi, String(c["id"]), {"day": 1, "hour": hour, "money": 500, "st": {}, "slot_st": {}, "facts": {}})
				for t: String in [String(c["text"]), String(r.get("text", ""))]:
					n_said += 1
					if two_articles(t):
						doubled.append("%s: %s" % [poi, t])
	var flour := WildPlaces.fill("You pay and stow {item_the}.", {"item_the": wp.item_the("flour")})
	_gate("VS2", n_said > 300 and doubled.is_empty() and flour == "You pay and stow the sack of flour." and wp.item_the("bandit_loot") == "the outlaws' spoil"
		and two_articles("You pay and stow the a sack of flour."), "%d lines of the places: no two articles in a row (planted: the old line is caught)" % n_said, str(doubled.slice(0, 4)))

	# ---- VS3: the Chronicle told
	var wrong: Array = []
	for l: String in RAW_LINES:
		var told := ValleyPlaces.event_words({"text": l})
		print("  '%s' -> '%s'" % [l, told])
		if untold(told) != "" or not told.ends_with("."):
			wrong.append("%s (%s)" % [told, untold(told)])
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	var live: Array = pl._town_events(v) if pl != null else []
	for e: Dictionary in live:
		var told := ValleyPlaces.event_words(e)
		if untold(told) != "":
			wrong.append("%s (%s)" % [told, untold(told)])
	_gate("VS3", pl != null and wrong.is_empty() and untold(RAW_LINES[0]) != "" and untold(RAW_LINES[2]) != "",
		"%d of the core's lines and %d of the valley's own are told as sentences (planted: the raw ones fail)" % [RAW_LINES.size(), live.size()], str(wrong.slice(0, 4)))

	# ---- VS4: people on the road never spoken to
	var we := ValleyLife.of(v).provider("wild") as WildEncounters
	var vars := {"who": "toll-takers", "road": "the mill road"}
	var lines: Array = []
	ValleyFirstHour.planted_no_pacing = true      # the words are judged here; how soon the road's talk may come is test_z_first_hour's
	for met: bool in [false, true]:
		v.hud.show_toast("nothing yet")
		await _frames(2)
		we._live[v.local_slot] = {"id": 990 + int(met), "kind": "highwaymen", "state": "waiting", "born_min": 0.0, "road": "", "pos": Vector3(400, 0, 400),
			"cast": {}, "hook": {}, "facts": {}, "fighters": [], "nodes": [], "met": met, "vars": vars}
		we._wander_off(v, v.local_slot, we._live[v.local_slot])
		await _frames(2)
		lines.append(_toast())
	ValleyFirstHour.planted_no_pacing = false
	_gate("VS4", not String(lines[0]).contains("No sign now") and String(lines[1]).contains("No sign now of the toll-takers you met on the mill road."),
		"strangers never spoken to go without a word; those spoken to are missed", str(lines))

	# ---- VS5: a trip's date
	# With the country off no trip is offered to a player (QA audit 2 #2); the developer's switch builds the other town on
	# this ground, and the card's words are the same ones. test_arrival_truth AT7 walks the player's way with the country on.
	var rt := ValleyRoadTravel.of(v)
	rt.rebuild_trips = true
	var dest := rt.destinations(v.local_slot)
	var out: Dictionary = rt.travel(v.local_slot, int(dest[0]["idx"]), "road") if not dest.is_empty() else {}
	await _frames(6)
	var lead := String((out.get("news", {}) as Dictionary).get("lead", ""))
	_gate("VS5", bool(out.get("ok", false)) and untold(lead) == "" and lead.contains("Year") and untold("It is y  5 m07.") != "",
		"the arrival card says the date in words (planted: the old line is caught)", "'%s' / '%s'" % [String(out.get("date", "")), lead])
	await _close_all()

	_gate("VS6", trap.count == 0, "0 SCRIPT ERRORs", "\n".join(trap.lines))
	_end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("test_voice_slips: %d checks, %d failed" % [checks, fails])
	print("RESULT: %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(1 if fails > 0 else 0)

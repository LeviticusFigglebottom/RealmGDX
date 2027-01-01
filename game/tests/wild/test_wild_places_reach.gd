extends SceneTree
## QA audit 1 #10, repaired and proved as the explorer played it: New Journey through the wizard by clicks (every rule
## on), then keys only (W held with the camera turned, E, a card's button clicked, Esc). The same spots the explorer
## stood at (PLAY_1, player 2) and found "nothing to press":
##   WR0  New Journey by clicks boots the valley
##   WR1  the wayside shrine (96,-18): its prompt is up; E opens its card; "pray" points you to a place you have not
##        found and it is on the map (before: text only)
##   WR2  Stag Hollow (132,92): its prompt is up where the explorer stood; E reads the prints (no card since the hunt by bow, HUNT.md): how many, which way, the wind
##   WR3  the standing stones (136,135): the prompt is up at any hour 10 m from the post; "look" marks another place
##   WR4  the wolf den (118,138): it is found with a warning before or as the wolves come, and the prompt is up;
##        watching from cover marks it watched (a fight or a drive today goes better)
##   WR5  the crag camp, by its fire (walked up the path to (-45,171); lane N play review 10 moved the card from
##        (-28,150) to the fire): the prompt is up; counting them from cover gives a place on the map
##   WR6  the lookout on the switchback (-66,150): "Look out over the valley" marks the places not yet found
##   WR7  every prompt E answered opened the card it named, or said its words (no words, no act; no act without words)
##   WR8  no SCRIPT ERROR on the walk
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_places_reach.gd   (a few minutes)

const QP := preload("res://tests/qa/qa_play_lib.gd")

## [label, spot the explorer stood at, words the prompt must carry, the card's button, what must change]
const LEGS := [
	["WR1", "the wayside shrine", Vector3(96, 0, -18), "wayside shrine", "pray", "revealed"],
	["WR2", "Stag Hollow", Vector3(132, 0, 92), "Stag Hollow", "", "read"],
	["WR3", "the standing stones", Vector3(136, 0, 135), "standing stones", "look", "revealed"],
	["WR4", "the wolf den", Vector3(118, 0, 138), "wolf den", "scout", "tracked"],
	["WR5", "the crag camp", Vector3(-45, 0, 171), "", "scout", "revealed"],
	["WR6", "the lookout", Vector3(-66, 0, 150), "Look out over the valley", "", "vantage"],
]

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


static func _places(v: LivingValley) -> ValleyPlaces:
	return ValleyLife.of(v).provider("places") as ValleyPlaces


## Walks by keys toward `spot`, passing over other prompts on the way (a traveller, a vignette), until the prompt
## carrying `want` is up or the spot is reached; there, one turn of the mouse toward the place itself.
func _approach(p: Variant, spot: Vector3, want: String, place_at: Vector3) -> String:
	p.stop_on_prompt = true
	for _try in 10:
		if want != "" and p.hud_prompt().contains(want):
			break
		await p.go(spot, 2.5)
		var pr: String = p.hud_prompt()
		if want != "" and pr.contains(want):
			break
		if pr != "":
			p.tried_prompts[pr] = p.played_min()      # not this one: walk on past it
		var at: Vector3 = p.v.player_actor.global_position
		if Vector2(spot.x - at.x, spot.z - at.z).length() <= 3.5:
			break
	p.stop_on_prompt = false
	if (want == "" or not p.hud_prompt().contains(want)) and place_at.is_finite():
		p.look_at(place_at)                         # the player turns to look at what is there
		await p.frames(10)
	return p.hud_prompt()


func _run() -> void:
	var p := QP.new(self, "y_places_reach")
	var wall := Time.get_ticks_msec()
	var booted: bool = await p.boot(true)
	_gate("WR0", booted, "New Journey through the wizard by clicks boots the valley")
	if not booted:
		_end(p)
		return
	var v: LivingValley = p.v
	var pl := _places(v)
	pl.ensure_plan(v)
	ValleyPlaces.planted_two_truths = true      # the camp's own card, as it is when the first line is over
	var st := pl.store(v)
	var opened_ok := true
	var opened_notes: Array[String] = []
	for leg: Array in LEGS:
		var gid := String(leg[0])
		var spot: Vector3 = leg[2]
		var want := String(leg[3])
		var place_at := Vector3.INF
		match gid:
			"WR1": place_at = pl.pos_of(v, "wayshrine")
			"WR2": place_at = pl.pos_of(v, "stag_hollow")
			"WR3": place_at = pl.pos_of(v, "standing_stones")
			"WR4": place_at = pl.pos_of(v, "deepwood_wolf_den")
			"WR5": place_at = pl.pos_of(v, "bandit_camp")
			"WR6": place_at = pl.call(&"vantage_pos", v, "vantage:switchback_lookout") if pl.has_method(&"vantage_pos") else Vector3(-66, 0, 151)
		if gid == "WR5":
			want = String((pl.wp.places.get("bandit_camp", {}) as Dictionary).get("prompt", "~"))
		var toasts0: int = p.toasts.size()
		var found0 := (st.slot(v.local_slot)["discovered"] as Dictionary).size()
		var pins0: int = p.markers().size()
		var pr := await _approach(p, spot, want, place_at)
		var fought := false
		for i in (40 if gid == "WR4" else 0):                 # a living pack: between one wolf and the next there is a frame without a fight
			fought = fought or ValleyKeyGate.fight_on(v) != &""
			await p.frames(1)
		if fought or ValleyKeyGate.fight_on(v) != &"":        # Z's rule since next5: in a fight only what belongs to it is offered
			var held := p.hud_prompt() == "" and not pl.interact_candidates(v, v.player_actor.global_position, Vector3.FORWARD).is_empty()
			v.combat_encounters.set_wolves_lie_low(true)
			var calm := 0
			for i in 900:                                     # they break off and go home; he stays where he stands
				calm = calm + 1 if ValleyKeyGate.fight_on(v) == &"" else 0
				if calm >= 30:
					break
				if i % 60 == 0:
					v.combat_encounters.stand_down()
				await p.frames(1)
			await p.frames(20)
			pr = p.hud_prompt()
			print("  %s: withheld in the fight %s, after it '%s'" % [gid, held, pr])
			if not held and pr == "":
				_gate(gid + "f", false, "in a fight the place is known and withheld, not missing")
		var at: Vector3 = v.player_actor.global_position
		var where := "(%d,%d) %.0f m from the place, %s, hp %d" % [roundi(at.x), roundi(at.z),
			Vector2(place_at.x - at.x, place_at.z - at.z).length() if place_at.is_finite() else -1.0, p.clock_str(), roundi(v.player_actor.hp)]
		if not pr.contains(want):
			_gate(gid, false, "%s: the prompt is up where the explorer stood" % leg[1], "HUD '%s' at %s" % [pr, where])
			await p.close_all()
			continue
		var tid := String(v.interact_target().get("id", ""))
		var ok := false
		var detail := ""
		if String(leg[5]) == "vantage":
			await p.key("E")
			await p.frames(6)
			var o: Dictionary = pl.last_outcome
			ok = tid.begins_with("places:vantage:") and String(o.get("id", "")) != "" and \
				(((o.get("revealed", []) as Array).size() > 0 and p.markers().size() > pins0) or String(o.get("text", "")).contains("nothing you have not found"))
			detail = "%s | %s | pins %d -> %d" % [pr, String(o.get("text", "")), pins0, p.markers().size()]
		elif String(leg[5]) == "read":
			await p.key("E")
			await p.frames(6)
			var nid := tid.trim_prefix("places:")
			var o: Dictionary = pl.last_outcome
			var said := String(o.get("text", ""))
			var heard := false
			for i in range(toasts0, p.toasts.size()):
				heard = heard or (said != "" and String((p.toasts[i] as Dictionary).get("text", "")).contains(said.left(30)))
			if not heard or p.panel().contains("card:"):
				opened_ok = false
				opened_notes.append("%s -> '%s', heard %s, %s" % [pr, said, heard, p.panel()])
			ok = heard and int((st.slot(v.local_slot)["tracked"] as Dictionary).get(nid, -1)) == ValleyPlaces.today(v) and p.markers().size() > pins0
			detail = "%s | %s %s | %d beasts | pins %d -> %d" % [pr, said, String(o.get("wind", "")), int(o.get("count", 0)), pins0, p.markers().size()]
		else:
			await p.key("E")
			await p.frames(6)
			var card: String = p.panel()
			var ids: PackedStringArray = p.card_ids()
			if not card.contains("card:") or not tid.begins_with("places:"):
				opened_ok = false
				opened_notes.append("%s -> %s (%s)" % [pr, card, tid])
			var pressed: bool = await p.press_card(String(leg[4]))
			await p.frames(6)
			var o: Dictionary = pl.last_outcome
			var txt: String = p.card_text()
			match String(leg[5]):
				"revealed":
					ok = pressed and (o.get("revealed", []) as Array).size() > 0 and (st.slot(v.local_slot)["discovered"] as Dictionary).size() > found0 \
						and p.markers().size() > pins0         # on the map at once (before: only after a sleep flushed it)
				"tracked":
					var nid := tid.trim_prefix("places:")
					ok = pressed and int((st.slot(v.local_slot)["tracked"] as Dictionary).get(nid, -1)) == ValleyPlaces.today(v)
			detail = "%s | ids %s | %s | pins %d -> %d" % [pr, str(ids), txt.right(170), pins0, p.markers().size()]
			await p.close_all()
		if gid == "WR4":
			var warned := false
			for i in range(toasts0, p.toasts.size()):
				if String((p.toasts[i] as Dictionary).get("text", "")).contains("is close"):
					warned = true
			ok = ok and (warned or (st.slot(v.local_slot)["discovered"] as Dictionary).has("deepwood_wolf_den"))
			detail += " | warned %s" % str(warned)
		_gate(gid, ok, "%s: the prompt is up where the explorer stood, and the act changes something" % leg[1], detail + " | at " + where)
	_gate("WR7", opened_ok, "every prompt E answered opened its card or said its words (no act without words)", str(opened_notes))
	_gate("WR8", p.trap.count == 0, "no SCRIPT ERROR on the walk", str(p.trap.lines.slice(0, 4)))
	print("  wall %.0f s, how %s" % [(Time.get_ticks_msec() - wall) / 1000.0, str(p.how)])
	_end(p)


func _end(p: Variant) -> void:
	print("test_wild_places_reach: %d/%d passed" % [checks - fails, checks])
	if p != null and p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)

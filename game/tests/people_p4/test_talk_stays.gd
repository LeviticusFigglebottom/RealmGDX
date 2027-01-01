extends SceneTree
## Whoever he talks with stays until the talk ends; who is called away by others says so, and the window closes.
##   ST1  the country: one on his way and one behind a stall, spoken to while an hour passes, stand where they stood
##        (the valley's street, stall and home: test_talk_face_valley V3; the hamlet: H3; the Flagon: test_followups F8)
##   ST2  the valley: a fight takes her from the talk: she says so, the talk is over, and the fight keeps her
##   ST3  the country: one led off by the watch says so, and the watch keeps him
##   ST4  planted: without the rule both run off with the window open
##   ST5  in the Flagon, the hall a new journey has: Marta stays through an hour and every row, the lens keeps its place (5 cm)
##        unless somebody steps before it, and blows or
##        a fire end it with a word. (F8 and F9 of test_followups are the old room behind the door.)
##   ST6  a card to read stands aside while a villager speaks with him, and comes back after
##   ST7  the cup she carries about the bar is set down while he speaks with her
##   (a house on fire, by the crew itself: test_sk_house_burns HB3)
##   godot --headless --path game --script res://tests/people_p4/test_talk_stays.gd

const LC := preload("res://tests/life/life_country.gd")

var _passed := 0
var _failed := 0
var c: RefCounted


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String, detail: Variant = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", gid, what, str(detail).left(600)])


func _near(talk: ResidentTalk, at: Vector3) -> void:
	c.v.world.teleport_player(c.v.player_actor, at + Vector3(1.2, 0.1, 0.0))
	talk.parted = ""


## Marta behind her bar at seven in the evening, in the town's own hall.
func _hall(words: Dictionary) -> void:
	var v: LivingValley = c.v
	await c.pass_to_hour(19.0)
	var vt := ValleyTalk.of(v)
	var res := vt._residents()
	var m := res.agent("marta_quillfeather")
	for _i in 60:
		if m.phase == ValleyResidents.PH_AT and bool(v.world.get(&"landscape").call(&"in_tavern", m.pos)):
			break
		await c.seconds(1.0)
	var inside: bool = FlagonDoor.of(v).own_hall() and bool(v.world.get(&"landscape").call(&"in_tavern", m.pos))
	_near(vt, m.pos)
	await c.seconds(0.5)
	for _i in 1200:                  # he is set beside her, and she is drawn some seconds later: a player has walked in and sees her (the lens comes with her body)
		if m.rig != null and m.drawn:
			break
		await process_frame
	vt.talking_key = ""
	var opened: bool = vt.use_key(m.key)
	await c.seconds(1.0)
	for _w in 300:                            # (on a busy machine the first picture can come later than that; what is measured is whether it stays)
		if vt.shot.has("at"):
			break
		await process_frame
	var from := m.pos
	var at: Vector3 = vt.shot.get("at", Vector3.INF)
	var moves: Array = []       # [when, why, how far]: it goes elsewhere only when somebody has come to stand before it
	var asked := []
	for _n in 12:
		var next := ""
		for row: Dictionary in vt.last_response.get("page", []):
			var id := String(row["id"])
			if next == "" and not asked.has(id) and not id in ["farewell", FlagonRoom.TAKE] and not id.begins_with("attitude:") and not id.begins_with("stake:"):
				next = id
		if next == "" or not vt.is_open():
			break
		asked.append(next)
		vt.choose(next)
		for _f in 20:
			await process_frame
			var now: Vector3 = vt.shot.get("at", Vector3.INF)
			if at.distance_to(now) > 0.001:
				moves.append([next, vt.shot_told, snappedf(at.distance_to(now), 0.001)])
				at = now
	for _i in 6:
		ValleyOrientation.pass_minutes(v, 10)
		await c.seconds(0.6)
		var now: Vector3 = vt.shot.get("at", Vector3.INF)
		if at.distance_to(now) > 0.001:
			moves.append(["the hour", vt.shot_told, snappedf(at.distance_to(now), 0.001)])
			at = now
	_ok("ST5", at != Vector3.INF and inside and opened and asked.size() >= 3 and vt.is_open() and m.pos.distance_to(from) < 0.2 and moves.all(func(m2: Array) -> bool: return String(m2[1]).begins_with("stood") or float(m2[2]) <= 0.05), "in the hall Marta stays through %d rows and an hour, and the lens keeps its place" % asked.size(), [inside, opened, vt.is_open(), snappedf(m.pos.distance_to(from), 0.01), moves, asked])
	vt.close()
	await c.seconds(0.3)
	# She carries cups about the bar: while he speaks with her she has none in her hand.
	var cups: Array = []
	for keeps: bool in [false, true]:
		ValleyResidents.planted_keeps_cup = keeps
		for _w in 900:
			if m.held_r == &"tankard" and m.phase == ValleyResidents.PH_AT:
				break
			await process_frame
		var had := m.held_r
		_near(vt, m.pos)
		vt.talking_key = ""
		vt.use_key(m.key)
		await c.seconds(0.8)
		cups.append([had, vt.is_open(), m.held_r])
		vt.close()
		await c.seconds(0.3)
	ValleyResidents.planted_keeps_cup = false
	_ok("ST7", cups == [[&"tankard", true, &""], [&"tankard", true, &"tankard"]], "the cup she carries is set down while he speaks with her; planted: it stays in her hand", cups)
	# Her back to him when he speaks to her, eight times, through the turns of her habits: she comes round and looks at him, and the lens keeps its place.
	var back: Array = [[], []]
	var at_habit := 0
	for aside: int in 2:
		ValleyResidents.planted_looks_aside = aside == 1
		for n in 8:
			_near(vt, m.pos)
			await c.seconds(0.5)
			m.yaw = ResidentTalk.yaw_toward(v.player_actor.global_position, m.pos) + deg_to_rad(20.0 * n - 70.0)
			await process_frame
			vt.talking_key = ""
			vt.use_key(m.key)
			for i in 1200:                       # (her own clock at a turn where her habit is to look aside)
				var h: Vector3 = IdleManners.apply({&"plant": Vector3.ONE}, m.look, m.t + 0.5 * i + 0.5).get(&"head", Vector3.ZERO)
				if absf(h.y) > deg_to_rad(20.0) and absf((IdleManners.apply({&"plant": Vector3.ONE}, m.look, m.t + 0.5 * i + 3.0).get(&"head", Vector3.ZERO) as Vector3).y) > deg_to_rad(20.0):
					m.t += 0.5 * i
					at_habit += 1
					break
			await process_frame
			await process_frame
			var was: Vector3 = vt.shot.get("at", Vector3.INF)
			for _i in 90:
				await process_frame
				var now: Vector3 = vt.shot.get("at", Vector3.INF)
				if was.distance_to(now) > 0.05:
					(back[aside] as Array).append("%d: %.2f m %s" % [n, was.distance_to(now), vt.shot_told])
					was = now
			vt.close()
			await c.seconds(0.3)
	ValleyResidents.planted_looks_aside = false
	_ok("ST5", back[0].all(func(x: String) -> bool: return x.contains(" stood: ")) and back[1].any(func(x: String) -> bool: return x.contains(" turned: ")), "her back to him when he speaks to her: she comes round, looks at him, and the lens keeps its place; planted: her habit of looking aside sends it away", [at_habit, back])
	var ends: Array = []
	for why: String in ["fight", "fire"]:
		_near(vt, m.pos)
		await c.seconds(0.3)
		vt.talking_key = ""
		var open: bool = vt.use_key(m.key)
		await c.seconds(0.5)
		if why == "fight":
			res.external_hold[m.eid] = TownFighters.HOLD
		else:
			vt.called_away(m.key, why)
		await c.seconds(0.5)
		ends.append([open, vt.is_open(), vt.parted in words[why], vt.parted])
		vt.close()
		res.external_hold.erase(m.eid)
		await c.seconds(0.3)
	_ok("ST5", ends.all(func(e: Array) -> bool: return e[0] and not e[1] and e[2]), "blows or a fire end it there, and she says so", ends)


## With his talk open: [the card is out of sight; after it the same card with all its words, and a press on it is taken; a card told meanwhile comes].
func _card_waits(talk: SettlementTalk, key: String) -> Array:
	var o := ValleyOrientation.of(c.v)
	var told := {"title": "A card", "body": "Every word of it.", "told": "Go on", "told_hint": "Read on."}
	if o.has_method(&"_show_card"):
		o.call(&"_show_card", told)
	else:
		o._choice = RoadChoicePanel.new()
		o._choice.configure(told, 1.0)
		var layer := CanvasLayer.new()
		o.add_child(layer)
		layer.add_child(o._choice)
		o._choice.chosen.connect(o._on_road_choice)
		o._choice.open()
	var it := o._choice
	var words := _words_of(it)
	await c.seconds(0.3)
	var out := [not it.is_visible_in_tree() and not it.is_processing_input()]
	talk.close()
	await c.seconds(0.5)
	var back := o._choice == it and it.is_visible_in_tree() and it.is_processing_input() and _words_of(it) == words and "Every word of it." in words
	it.chosen.emit("told")
	await c.seconds(0.3)
	out.append(back and not ValleyOrientation.is_asking(c.v))
	if not o.has_method(&"told_text"):
		return out + [true]                  # (no cards told in play in this build)
	talk.talk_to_key(key)
	await c.seconds(0.3)
	o.call(&"tell_card", {"kind": &"moved", "title": "Another", "body": "Told while he spoke.", "aim": "Go on."})
	await c.seconds(1.5)
	var early := String(o.call(&"told_text")).contains("Told while he spoke.") and (o._choice == null or o._choice.is_visible_in_tree())
	talk.close()
	var came := false
	var seen: Array = []                       # (they come one after another, twelve seconds each: whatever else the journal told goes first)
	for _i in 100:
		await c.seconds(0.5)
		if not String(o.call(&"told_text")) in seen + [""]:
			seen.append(String(o.call(&"told_text")))
		came = came or String(o.call(&"told_text")).contains("Told while he spoke.")
		if came:
			break
	print("ST6 the cards after the talk: %s | before its end: %s" % [seen, early])
	if o._choice != null:
		o._close_road_choice()
	return out + [came and not early]


func _words_of(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Node) -> String: return String(l.get("text"))) + n.find_children("*", "RichTextLabel", true, false).map(func(l: Node) -> String: return String(l.get("text")))


func _run() -> void:
	LC.LJ.FD.rooms = RoomsSwitch.NEW_JOURNEYS            # the player's rooms, not the shared drivers' old ones
	c = LC.new()
	await c.boot_seed(self, "stays", 1, {})
	FlagonDoor.one_verb = true
	var v: LivingValley = c.v
	v.rebuild_combat_encounters(true)
	v._mount_ai_stack(true)       # the bodies too (headless boots without them): the lens looks at a face
	await c.pass_to_hour(10.0)
	if ValleyOrientation.of(v) != null:
		ValleyOrientation.of(v).choose("begin")
	await c.seconds(1.0)
	var words: Dictionary = TalkMenu.doc()["called_away"]
	await _hall(words)
	await c.pass_to_hour(10.0)
	var vt := ValleyTalk.of(v)
	var res := vt._residents()
	var she := res.agent("orin_forge")
	var fights: Array = []
	for mute: bool in [false, true]:
		ResidentTalk.planted_mute = mute
		_near(vt, she.pos)
		await c.seconds(0.3)
		vt.talking_key = ""
		var opened: bool = vt.use_key("orin_forge")
		await c.seconds(0.5)
		res.external_hold[she.eid] = TownFighters.HOLD
		await c.seconds(0.5)
		fights.append([opened, vt.is_open(), vt.parted, res.external_hold.get(she.eid, null) == TownFighters.HOLD])
		vt.close()
		res.external_hold.erase(she.eid)
		await c.seconds(0.3)
	ResidentTalk.planted_mute = false
	_ok("ST2", fights[0][0] and not fights[0][1] and fights[0][2] in words["fight"] and fights[0][3], "taken by a fight she says so, and the talk is over", fights[0])

	var rec: Dictionary = {}
	for r: Dictionary in SettlementServices.design_of(v).settlement_recs:
		await c.into(r)
		if SettlementTalk.of(v) != null and SettlementTalk.of(v).crowd() != null and not SettlementTalk.of(v).crowd().live_towns().is_empty():
			rec = r
			break
	var talk := SettlementTalk.of(v)
	var sc := talk.crowd()
	var tw: SettlementCrowd.Town = sc.live_towns()[0]
	var stood: Array = []
	var card: Array = []
	for want: String in ["walking", "stall"]:
		var a: SettlementCrowd.Agent = null
		for _i in 40:
			for x: SettlementCrowd.Agent in tw.agents:
				if a == null and x.drawn and (x.phase == SettlementCrowd.PH_WALK and x.age != "child" if want == "walking" else SettlementCrowd.at_stall(x)):
					a = x
			if a != null:
				break
			await c.seconds(1.0)
		if a == null:
			stood.append([want, "nobody"])
			continue
		_near(talk, a.pos)
		var resp: Dictionary = talk.talk_to_key(a.key)
		await c.seconds(0.3)
		var from := a.pos
		for _i in 6:
			ValleyOrientation.pass_minutes(v, 10)
			await c.seconds(0.6)
		stood.append([want, not resp.is_empty(), talk.is_open(), talk.talking_key == a.key, snappedf(a.pos.distance_to(from), 0.01)])
		if card.is_empty():
			card = await _card_waits(talk, a.key)
		talk.close()
		await c.seconds(0.3)
	_ok("ST6", card.size() == 3 and card.all(func(x: bool) -> bool: return x), "a card to read stands aside for a villager's talk as for a townsman's, comes back whole and is answered; one that falls due meanwhile comes after", card)
	_ok("ST1", stood.size() == 2 and stood.all(func(s: Array) -> bool: return s.size() == 5 and s[1] and s[2] and s[3] and float(s[4]) < 0.2), "in the country an hour passes, and who is spoken to stands where he stood", stood)

	var led: Array = []
	var who: SettlementCrowd.Agent = null
	for x: SettlementCrowd.Agent in tw.agents:
		if who == null and x.drawn and x.phase == SettlementCrowd.PH_AT and x.age != "child" and not sc.sits(x):
			who = x
	for mute: bool in [false, true]:
		if who == null:
			break
		ResidentTalk.planted_mute = mute
		_near(talk, who.pos)
		var opened: bool = not talk.talk_to_key(who.key).is_empty()
		await c.seconds(0.3)
		who.phase = SettlementCrowd.PH_WALK                 # as ValleyWatchPursuit._take does
		sc.hold(who.key, true)
		for _i in 120:
			who.pos += Vector3(0.0, 0.0, 1.5 / 60.0)
			who.pos2 = Vector2(who.pos.x, who.pos.z)
			await physics_frame
		led.append([opened, talk.is_open(), talk.parted, who.held])
		talk.close()
		sc.send_back(who.key)
		await c.seconds(0.3)
	ResidentTalk.planted_mute = false
	_ok("ST3", led.size() == 2 and led[0][0] and not led[0][1] and led[0][2] in words["other"] and led[0][3], "led off by the watch he says so, and the watch keeps him", led)
	_ok("ST4", fights[1][0] and fights[1][1] and fights[1][2] == "" and led.size() == 2 and led[1][1] and led[1][2] == "", "planted: without the rule the window stands open", [fights[1], led])
	print("TALK STAYS: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _passed + _failed, _failed])
	await c.end("TALK STAYS")
	quit(mini(_failed, 1))

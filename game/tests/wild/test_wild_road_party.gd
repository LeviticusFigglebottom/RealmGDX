extends SceneTree
## One encounter at a time on the road (docs/cloud/z/OWNERS.md, "Road encounters": "W's road party and a Y walk-in
## encounter do not check each other"). Played as a player: New Journey through the wizard by clicks with the
## journey's encounter rate at 3 (a journey setting), then keys (W held with the camera turned, E) and card buttons.
##   RP0  New Journey by clicks boots the valley
##   RP1  trips from the wayfarers' waystone (E, a trip's button) until one arrives to a road party standing
##   RP2  with the party standing, walking out along the road past the town's edge draws no walk-in from the wild
##        director (before: one was drawn while the party stood; the walk is long enough that it would be)
##   RP3  the party is resolved by its card's button; the walk-in's quiet stretch then runs from that moment
##   RP4  after walking on, a walk-in is drawn and spoken with (E, then Esc); a trip from the waystone leaves it behind with no
##        "No sign now of ..." toast on arrival elsewhere (before: told as they "moved on" in another town)
##   RP5  no SCRIPT ERROR on the walk
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_road_party.gd   (a few minutes)

const QP := preload("res://tests/qa/qa_play_lib.gd")
const ZJ := preload("res://tests/z/z_journey.gd")

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")       # a player has trips only while the wide country is on (QA audit 2 #2)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _boot(p: Variant) -> bool:
	var knobs: Dictionary = ZJ.ALL_ON.duplicate()
	knobs["travel.encounter_rate"] = 3.0          # the journey's setting, picked in the wizard
	p.j = await ZJ.begin(self, "qa_y_road_party", "old_empire", 11, "market_craft", knobs)
	p.v = p.j.get("v")
	if not bool(p.j.get("ok", false)) or p.v == null:
		print("BOOT FAILED: " + String(p.j.get("error", "")))
		return false
	p.t0_tick = p.tick()
	await p.frames(90)
	p._prev = p.state()
	return true


static func _wild(v: LivingValley) -> WildEncounters:
	return ValleyLife.of(v).provider("wild") as WildEncounters


## The road party standing for the slot (lane W's, open or fighting), {} when none.
static func _party(v: LivingValley, slot: int) -> Dictionary:
	var rt := ValleyRoadTravel.find(v)
	var party: Dictionary = rt.party_of(slot) if rt != null else {}
	return party if String(party.get("stage", "")) in ["open", "fight"] else {}


static func _st(v: LivingValley) -> Dictionary:
	return WildEncounterLog.of(v.session).slot(v.local_slot)


## E at the wayfarers' waystone, then the first trip's button that goes somewhere other than `avoid`.
func _trip(p: Variant, rt: ValleyRoadTravel) -> Dictionary:
	await p.close_all()
	var rec: Dictionary = rt.town_post(p.v.world.hamlet_index_at(p.v.player_actor.global_position))   # a town's road post
	var st := ValleyWaystoneStones.find(p.v)
	if rec.is_empty():
		if st == null or not st.placed.has("waystone_wayfarer"):
			return {"ok": false, "error": "no wayfarers' waystone"}
		rec = st.placed["waystone_wayfarer"]
	await p.go(rec["use"], 1.2)
	p.look_at(rec["pos"])
	await p.frames(6)
	await p.key("E")
	await p.frames(6)
	var ids: PackedStringArray = p.card_ids()
	var pick := ""
	for id: String in ids:
		if id.begins_with(ValleyRoadTravel.TRIP_PREFIX):
			pick = id
			break
	if pick == "":
		return {"ok": false, "error": "no trip on the card: %s (HUD '%s')" % [str(ids), p.hud_prompt()]}
	var before := rt.last_trip.duplicate(true)
	await p.press_card(pick)
	for _i in 180:
		await p.frames(1)
		if rt.last_trip != before and not rt.last_trip.is_empty():
			break
	for _i in 1800:                                 # the country holds him until the ground there is live
		if not p.v.world.is_held(p.v.player_actor):
			break
		await p.frames(1)
	await p.frames(20)
	return {"ok": rt.last_trip != before, "trip": rt.last_trip.duplicate(true), "pick": pick}


## Walks by keys round the country outside the town (a ring 120-160 m from the green, inside the world's edge), in
## legs, until `metres` are walked or `stop_when` says so. Returns the metres walked.
func _walk_ring(p: Variant, metres: float, stop_when: Callable) -> float:
	var walked := 0.0
	var a0: Vector3 = p.v.player_actor.global_position
	var mid := Vector3.ZERO                          # the town he is at (its pad's middle; Belorgard's is the origin)
	for pl: Dictionary in p.v.world.hamlet_places:
		if int(pl["idx"]) == p.v.world.hamlet_index_at(a0):
			mid = Vector3((pl["pos"] as Vector2).x, 0.0, (pl["pos"] as Vector2).y)
	var ang := atan2(a0.z - mid.z, a0.x - mid.x)
	for i in 60:
		ang += 0.24
		var r := 125.0 if i % 2 == 0 else 150.0
		var to := mid + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		var a: Vector3 = p.v.player_actor.global_position
		await p.go(to, 2.5, false)
		var b: Vector3 = p.v.player_actor.global_position
		walked += minf(Vector2(b.x - a.x, b.z - a.z).length(), 80.0)
		if walked >= metres or stop_when.call():
			break
	return walked


## Whether a toast since the `n0`th tells that they moved on.
static func _told(p: Variant, n0: int) -> bool:
	return p.toasts.slice(n0).any(func(t: Dictionary) -> bool: return String(t.get("text", "")).begins_with("No sign now"))


## Up to the walk-in by keys until the prompt is theirs, E, and Esc: spoken with, not answered.
func _speak_to(p: Variant, wild: WildEncounters, slot: int) -> void:
	await p.close_all()
	var e := wild.live_of(slot)
	var at: Vector3 = e["pos"]
	var want := WildEncounterDirector.fill(String(WildEncounterDirector.doc()["kinds"][String(e["kind"])]["texts"]["prompt"]), e["vars"])
	for k in 12:
		var ang := float(k) * TAU / 8.0
		await p.go(at + Vector3(cos(ang), 0.0, sin(ang)) * (1.6 if k < 8 else 3.6), 0.8, false)
		p.look_at(at)
		await p.frames(6)
		if p.hud_prompt() == want:
			await p.key("E")
			await p.frames(6)
			return


func _run() -> void:
	var p := QP.new(self, "y_road_party")
	var wall := Time.get_ticks_msec()
	var booted: bool = await _boot(p)
	_gate("RP0", booted, "New Journey through the wizard by clicks boots the valley (encounter rate 3)")
	if not booted:
		_end(p)
		return
	var v: LivingValley = p.v
	var slot := v.local_slot
	var rt := ValleyRoadTravel.of(v)
	var wild := _wild(v)
	if wild == null:
		_gate("RP1", false, "the wild encounters provider is registered")
		_end(p)
		return
	# ---- RP1 trips until a road party stands
	var party := {}
	var trips: Array = []
	for _n in 10:
		var r := await _trip(p, rt)
		trips.append("%s:%s" % [String(r.get("pick", "")), String((r.get("trip", {}) as Dictionary).get("encounter", r.get("error", "")))])
		if not bool(r.get("ok", false)):
			break
		party = _party(v, slot)
		if not party.is_empty():
			break
		await p.close_all()                         # the News on Arrival card
	_gate("RP1", not party.is_empty(), "a trip from the waystone arrives to a road party standing", str(trips))
	if party.is_empty():
		_end(p)
		return
	await p.close_all()                             # its card is open: the player steps away from it instead
	# ---- RP2 walk on past the party, out of town, while it stands
	var st := _st(v)
	var walked0 := float(st["walked_m"])
	var drawn := [false]
	var drawn_kind := [""]
	var watch := func() -> bool:
		if not wild.live_of(slot).is_empty():
			drawn[0] = true
			drawn_kind[0] = String(wild.live_of(slot).get("kind", ""))
			return true
		return false
	var d := WildEncounterDirector.doc()
	var q := WildEncounterDirector.quiet_bounds(d, WildEncounters.rate_of(v.session))
	var need := float(q["m"]) + 220.0                # past the quiet stretch, with a dozen checks after it
	await _walk_ring(p, 99999.0, func() -> bool: return watch.call() or float(st["walked_m"]) - walked0 >= need)
	var outside := float(st["walked_m"]) - walked0
	var still := not _party(v, slot).is_empty()
	_gate("RP2", not drawn[0] and still and outside >= need,
		"no walk-in is drawn from the wild while the road party stands (%.0f m walked outside the town)" % outside,
		"drawn=%s kind='%s' party still=%s last_draw=%s" % [drawn[0], drawn_kind[0], still, str(wild.last_draw.get("reason", ""))])
	# ---- RP3 back to the party; its card's button resolves it
	party = _party(v, slot)
	var resolved := false
	var chose := ""
	var at_party := ""
	if not party.is_empty():
		var ppos2: Vector3 = party["pos"]
		var want_pr := ValleyRoadTravel.word("party_prompt_" + String(party["kind"]))
		# Round the party until its own prompt is up (a river's or a passer-by's may be nearer from one side).
		# (Standing in a river, the wading "Drink" prompt wins over all: the party is spoken to from dry ground.)
		for k in 16:
			var ang := float(k) * TAU / 8.0
			await p.go(ppos2 + Vector3(cos(ang), 0.0, sin(ang)) * (2.5 if k < 8 else 4.3), 1.0, false)
			p.look_at(ppos2)
			await p.frames(10)
			if p.hud_prompt().contains(want_pr):
				break
		var me: Vector3 = v.player_actor.global_position
		at_party = "HUD '%s' %.1f m from it" % [p.hud_prompt(), Vector2(ppos2.x - me.x, ppos2.z - me.z).length()]
		await p.key("E")
		await p.frames(6)
		var ids: PackedStringArray = p.card_ids()
		at_party += " ids %s" % str(ids)
		for cid: String in ["flee", "listen", "pick", "help", "leave", "ride", "refuse", "pay", "news"]:
			if cid in ids:
				chose = cid
				break
		if chose != "":
			await p.press_card(chose)
			await p.frames(10)
		resolved = _party(v, slot).is_empty()
		await p.close_all()
	await p.frames(10)
	var lm := float(st["last_m"])
	var wm := float(st["walked_m"])
	_gate("RP3", resolved and absf(wm - lm) < 30.0 and wild.live_of(slot).is_empty(),
		"the party is resolved by its card ('%s'); the walk-in's quiet stretch runs from then" % chose,
		"resolved=%s walked %.0f last %.0f; %s" % [resolved, wm, lm, at_party])
	# ---- RP4 walk until a walk-in is drawn, speak with them; a trip leaves them behind untold
	# "Seen" was set within 35 m of them until 933075ca1 (AUDIT_2 PLAY_1 B7) moved it to the moment he presses E on them;
	# this walk only went past, so no distance could ever pass it. He speaks with them now, which is also the only case
	# in which their leaving would be told at all.
	var drawn_now := func() -> bool: return String(wild.live_of(slot).get("state", "")) == "waiting"
	await _walk_ring(p, 1600.0, drawn_now)
	if drawn_now.call():
		await _speak_to(p, wild, slot)
	var met: Dictionary = wild.live_of(slot).duplicate()
	if met.is_empty() or not bool(met.get("seen", false)):
		_gate("RP4", false, "a walk-in is drawn and spoken with on the walk on", "walked %.0f m, live %s, HUD '%s', last_draw=%s" % [float(st["walked_m"]) - wm,
			str(met.get("kind", "")), p.hud_prompt(), str(wild.last_draw.get("reason", ""))])
	else:
		await p.close_all()
		var n0: int = p.toasts.size()
		var r := await _trip(p, rt)
		await p.frames(60)
		var told := _told(p, n0)
		var gone := int(wild.live_of(slot).get("id", 0)) != int(met["id"])
		_gate("RP4", bool(r.get("ok", false)) and gone and not told,
			"the walk-in ('%s') is left behind by a trip, with no 'moved on' toast on arrival" % String(met.get("kind", "")),
			"trip ok=%s live gone=%s told=%s" % [bool(r.get("ok", false)), gone, told])
		n0 = p.toasts.size()
		wild._toast(v, WildEncounterDirector.fill(String(d["words"]["toast_wandered"]), met["vars"]))
		await p.frames(4)
		_gate("RP4p", _told(p, n0), "planted fault: such a toast is noticed")
	_gate("RP5", p.trap.count == 0, "no SCRIPT ERROR on the walk", str(p.trap.lines.slice(0, 3)))
	print("walk: keys %d, step %d, tp %d; %.0f s" % [p.how["keys"], p.how["step"], p.how["tp"], (Time.get_ticks_msec() - wall) / 1000.0])
	_end(p)


func _end(p: Variant) -> void:
	print("test_wild_road_party: %d/%d passed" % [checks - fails, checks])
	if p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)

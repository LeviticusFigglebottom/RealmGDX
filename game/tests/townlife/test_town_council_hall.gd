extends SceneTree
## Cloud CT, spec rows V91 and A52: the council's chamber in Belorgard, one listens, speaks and is counted. From a default
## New Journey, by player keys, cards and commands only (the drivers of test_town_trade_rooms and test_life_factions):
##   CH1  an ordinary day: the hall's door answers the key, its card has the way down
##   CH2  the chamber: he stands on its floor inside it, nobody of the street answers the key there, only the keeper is in
##   CH3  the floor is the agreed one: 7.8 m clear, a walker goes from the door to both of his places with every place taken
##        (planted: a bench across the carpet stops the same walker)
##   CH4  the keeper says when it sits and what is on the table; nobody sits, the listening place says nothing
##   CH5  the key at the stair sets him before the hall's door
##   CH6  he waits (the wait key) until the sitting evening: the prompt at the door and the board say it sits
##   CH7  the councillors are at their places by what they think, hearers round them; the town's own business is before them
##   CH8  he listens: who is for and who against, by name, and each speaker's words
##   CH9  a member's ballot is not offered to a stranger; he speaks once: the button says whom it wins, no more than the
##        stated number change sides, those walk to the other half; a second word is refused (planted: asked of the council)
##   CH10 quick save and quick load inside the chamber: in it, on its floor, the evening, the motion and his word as they were
##   CH11 he stays for the vote: said in the room with the count, and his word named as it counted
##   CH12 the outcome is felt outside: the stalls' prices or the watch's pay, as the council's own data say
##   CH13 the turn of the day does not vote again, and the next sitting is a week on
##   CH14 his word decided it (planted: the vote counted without it goes the other way)
##   CH15 the room is drawn as one mesh of its own size, its flames in the glowing surface (headless: built, not looked at)
##   godot --headless --path game --script res://tests/townlife/test_town_council_hall.gd

const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var D: RefCounted
var v: LivingValley
var hall: ValleyFactionHall
var ch: TownCouncilHall


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _c() -> ValleyCouncil:
	return ValleyCouncil.of(v.session)


func _room() -> CouncilRoom:
	return TownCouncilHall.room(v)


func _at() -> Vector3:
	return v.player_actor.global_position


func _open_hall() -> bool:
	await LJ.walk_to(self, v, hall.hall_pos(v), 1.0)
	await D.press(&"interact")
	await D.frames(3)
	return hall.is_card_open()


## The body walks to `local` on the room's floor by its own physics (move_and_slide), as the stick would push it; how far
## it ended from there.
func _stroll(local: Vector3, secs := 6.0) -> float:
	var a := v.player_actor
	var to := _room().at(local)
	for _i in int(secs * 60.0):
		var d := Vector3(to.x - a.global_position.x, 0.0, to.z - a.global_position.z)
		if d.length() < 0.12:
			break
		var dir := d.normalized()
		a.velocity = Vector3(dir.x * 2.4, a.velocity.y - 0.2, dir.z * 2.4)
		a.face_yaw = atan2(dir.x, dir.z)
		v.player_ctrl.cam_yaw = a.face_yaw + PI
		a.move_and_slide()
		await physics_frame
	a.velocity = Vector3.ZERO
	await D.frames(4)
	return Vector2(to.x - a.global_position.x, to.z - a.global_position.z).length()


func _look(local: Vector3) -> void:
	LJ.face(v, _room().at(local))
	await D.frames(3)


## The wait key and its card, until `until` says so (at most `most` waits).
func _wait_until(until: Callable, most := 60) -> bool:
	for _i in most:
		if until.call():
			return true
		await D.press(&"rest_wait")
		await D.frames(2)
		var rq := ValleyRest.of(v)
		if not rq.card_open():
			await D.frames(10)
			continue
		var pick := "wait_hour"
		if _c().sits_in_days() > 1 or TownLife.hour_of(v) < 5.0:
			for id: String in rq.choice_ids():
				if id != "leave":
					pick = id                 # the longest wait on the card
		rq._card.choice_selected.emit(pick)
		await D.frames(8)
	return until.call()


func _sides() -> Dictionary:
	var out := {-1: 0, 0: 0, 1: 0}
	for id: String in ch.seats:
		if id.begins_with("c:"):
			var s := int(ch.seats[id]["side"])
			out[s] = int(out[s]) + 1
	return out


func _run() -> void:
	D = TD.new(self, "town_council_hall")
	var j: Dictionary = await D.boot()
	v = D.v
	if not bool(j.get("ok", false)):
		_gate("CH0", false, "New Journey boots", str(j))
		quit(1)
		return
	var orient := ValleyOrientation.of(v)
	if orient != null and orient.has_method(&"choose"):
		orient.choose("skip")
	hall = ValleyLife.of(v).provider(ValleyFactionHall.NAME) as ValleyFactionHall
	ch = ValleyLife.of(v).provider(TownCouncilHall.NAME) as TownCouncilHall
	var cfg := TownCouncilHall.cfg()
	var slot := v.local_slot
	var floor_at := AssemblyFloor.places("council", "", 8, 8)
	var listen_at: Vector3 = floor_at["player_listen"]["pos"]
	var speak_at: Vector3 = floor_at["player_step_in"]["pos"]

	# ---- an ordinary day
	await _wait_until(func() -> bool: return TownCouncilHall.state_of(v) == "open" and _c().sits_in_days() > 1)
	var up := await _open_hall()
	var ids: PackedStringArray = LJ.card_ids(v)
	_gate("CH1", up and ids.has(TownCouncilHall.WAY_IN) and ids.has("rank") and TownCouncilHall.state_of(v) == "open", "the hall's card has the way down to the chamber", str(ids))
	await D.click(TownCouncilHall.WAY_IN)
	await D.frames(60)
	var r := _room()
	var foreign := v.interact_candidates().filter(func(c: Dictionary) -> bool: return String(c.get("provider", "")) != TownCouncilHall.NAME)
	_gate("CH2", r != null and TownCouncilHall.is_inside(v) and absf(_at().y - r.position.y) < 0.3 and v.world.out_of_world(_at()) == "" and foreign.is_empty()
		and ch.seats.keys() == [TownCouncilHall.KEEPER_ID] and ch._people.has_person(TownCouncilHall.KEEPER_ID),
		"down in the chamber: on its floor, only the keeper there, nothing of the street answers", "%s; %s; others %d" % [str(_at() - r.position), str(ch.seats.keys()), foreign.size()])

	# ---- the keeper
	await _stroll(Vector3(-1.4, 0, 5.2))
	await _look(CouncilRoom.KEEPER)
	var kpr: String = D.prompt()
	await D.press(&"interact")
	await D.frames(2)
	# What is before the council: a motion already put (a quarrel of the town puts its own), else the town's next item.
	var table: Array = ch._motions(v).map(func(m: Dictionary) -> String: return String(m["title"]))
	if table.is_empty() and _c().next_item() != "":
		table = [TownCouncilHall._title(_c().next_item())]
	var said := str(ch.last_card)
	var no_ear := v.interact_candidates().filter(func(c: Dictionary) -> bool: return String(c["id"]) in ["council:listen", "council:speak"])
	_gate("CH4", kpr.begins_with("[@interact] ") and ch.card_open() and not table.is_empty() and said.contains(_c().sits_when()) and table.all(func(t: String) -> bool: return said.contains(t)) and no_ear.is_empty(),
		"the keeper says when it sits next and what is on the table", "'%s' -> %s" % [kpr, ch.last_text + " " + str(table)])
	await D.click("leave")

	# ---- out again
	await _stroll(Vector3(0, 0, 5.6))
	await _look(CouncilRoom.DOOR)
	var opr: String = D.prompt()
	await D.press(&"interact")
	await D.frames(20)
	_gate("CH5", not TownCouncilHall.is_inside(v) and Vector2(_at().x - hall.hall_pos(v).x, _at().z - hall.hall_pos(v).z).length() < 3.5 and _at().y > r.position.y + 6.0,
		"the key at the stair sets him before the hall's door", opr)

	# ---- the sitting evening
	var came := await _wait_until(func() -> bool: return TownCouncilHall.state_of(v) == "sitting")
	var board: Array = v.session.quest_board.proclamations.map(func(p: Dictionary) -> String: return String(p.get("title", "")))
	await LJ.walk_to(self, v, hall.hall_pos(v), 1.0)
	var dpr: String = D.prompt()
	_gate("CH6", came and dpr.contains("sits") and board.has(ValleyCouncil.word("notice_title")), "on the sitting evening the hall's prompt and the notice board say so",
		"day %d %.1f h '%s'" % [_c().today(), TownLife.hour_of(v), dpr])
	await _open_hall()
	await D.click(TownCouncilHall.WAY_IN)
	await D.frames(60)
	var c := _c()
	var fid := c.town_faction()
	var ms := c.open_motions(fid)
	var n_c := ((c.ledger().factions[fid] as Dictionary)["councillors"] as Array).size()
	var hearers := ch.seats.keys().filter(func(id: String) -> bool: return id.begins_with("h:")).size()
	var mid := String(ms[0]["motion_id"]) if not ms.is_empty() else ""
	var vote0 := c.standing_vote(fid, mid) if mid != "" else {}
	var sides := _sides()
	var right_half := true
	for id: String in ch.seats:
		var s: Dictionary = ch.seats[id]
		if String(s["place"]) == "speaker" and int(s["side"]) != 0:
			right_half = right_half and signf((s["pos"] as Vector3).x) == float(s["side"])
	_gate("CH7", ms.size() == 1 and String(ms[0].get("tabled_by", "")) != "" and n_c >= 3 and hearers == int(cfg["hearers"]) and right_half
		and int(sides[1]) == (vote0["aye"] as Array).size() and int(sides[-1]) == (vote0["nay"] as Array).size(),
		"%d councillors at their places, those for on one side and those against on the other, %d hearers" % [n_c, hearers],
		"'%s' put by %s; %s" % [ms[0]["title"] if not ms.is_empty() else "", ms[0].get("tabled_by", "") if not ms.is_empty() else "", str(sides)])

	# Scaffolding: members are talked round by a lobby's own sway until the motion stands one vote short, so that one word can decide it.
	while mid != "" and bool(vote0["passed"]):
		var b: Dictionary = (vote0["aye"] as Array)[-1]
		c.ledger().sway_councillor(fid, mid, int(b["id"]), -ceili(float(b["score"]) + FactionLedger.VOTE_AT + 0.01))
		var next := c.standing_vote(fid, mid)
		if int(next["ayes"]) >= int(vote0["ayes"]):
			break
		vote0 = next
	# And the other way: where more stand against it than for it, some of them are brought to keep out of it, until it is one vote short again.
	while mid != "" and not bool(vote0["passed"]) and int(vote0["ayes"]) < int(vote0["nays"]):
		var n: Dictionary = (vote0["nay"] as Array)[-1]
		c.ledger().sway_councillor(fid, mid, int(n["id"]), ceili(-float(n["score"]) - FactionLedger.VOTE_AT + 0.01))
		var after := c.standing_vote(fid, mid)
		if int(after["nays"]) >= int(vote0["nays"]):
			break
		vote0 = after

	# ---- the floor, with every place taken
	var walked := [await _stroll(listen_at), await _stroll(speak_at), await _stroll(listen_at)]
	var clear := _blocked(r)
	var bench := StaticBody3D.new()
	var bs := CollisionShape3D.new()
	bs.shape = BoxShape3D.new()
	(bs.shape as BoxShape3D).size = Vector3(9.4, 1.0, 0.4)
	bench.add_child(bs)
	r.add_child(bench)
	bench.position = Vector3(0, 0.5, 2.2)
	await physics_frame
	await physics_frame
	var barred: float = await _stroll(speak_at, 3.0)
	var seen := _blocked(r)
	bench.free()
	await _stroll(listen_at)
	_gate("CH3", walked.all(func(d: float) -> bool: return d < 0.3) and clear == 0 and barred > 0.8 and seen > 0,
		"the agreed floor is clear and he walks from the door to both of his places (planted: a bench across it stops him)", "%s; blocked %d; with the bench %.1f m short, %d" % [str(walked), clear, barred, seen])

	# ---- listening
	await _look(Vector3(0, 0, -2.5))
	var lpr: String = D.prompt()
	await D.press(&"interact")
	await D.frames(2)
	var heard: Dictionary = {}
	for _i in n_c:
		heard[ch.last_text] = true
		await D.click("hear")
	var told := str(ch.last_card["facts"])
	var all_named := true
	for b: Dictionary in c.ledger().council_ballots(fid, mid)["ballots"]:
		all_named = all_named and told.contains(String(b["name"])) and heard.keys().any(func(t: String) -> bool: return t.begins_with(String(b["name"])))
	_gate("CH8", lpr.contains("Listen") and ch.card_open() and all_named and heard.size() == n_c, "he hears what is decided, who is for and who against, and each of them speak",
		"%s | %s" % [str(ch.last_card["title"]), str(heard.keys())])
	await D.click("leave")

	# ---- speaking: on the side that turns the vote, if his word can
	await _stroll(speak_at)
	await _look(Vector3(0, 0, -2.5))
	var spr: String = D.prompt()
	await D.press(&"interact")
	await D.frames(2)
	var fids: PackedStringArray = LJ.card_ids(v)
	var side := "nay" if bool(vote0["passed"]) else "aye"
	if c.would_win(slot, mid, side).is_empty():
		side = "aye" if side == "nay" else "nay"
	var would := c.would_win(slot, mid, side)
	var btn := str((ch.last_card["choices"] as Array).filter(func(x: Dictionary) -> bool: return String(x["id"]) == "speak:" + side))
	await D.click("speak:" + side)
	var vote1 := c.standing_vote(fid, mid)
	var went := (vote1[side] as Array).size() - (vote0[side] as Array).size()
	var twice := c.speak(slot, mid, side)
	var still := (c.standing_vote(fid, mid)[side] as Array).size()
	var again: PackedStringArray = LJ.card_ids(v)
	await D.click("leave")
	await D.frames(20)
	var walking := 0
	for w: Dictionary in would:
		var id := "c:" + str(int(w["id"]))
		walking += int((ch._people._people[id]["pos"] as Vector3).distance_to(r.at(ch.seats[id]["pos"])) > 0.1)
	for _i in 900:
		await process_frame
	var there := would.all(func(w: Dictionary) -> bool:
		var id := "c:" + str(int(w["id"]))
		return int(ch.seats[id]["side"]) == (1 if side == "aye" else -1) and (ch._people._people[id]["pos"] as Vector3).distance_to(r.at(ch.seats[id]["pos"])) < 0.1)
	_gate("CH9", spr.contains("speak") and not fids.has("ballot:aye") and fids.has("speak:" + side) and went == would.size() and went <= int(cfg["speech"]["votes"]) and there
		and (would.is_empty() or btn.contains(String(would[0]["name"]))) and not again.has("speak:" + side) and String(twice.get("error", "")) == "spoken" and still == (vote1[side] as Array).size(),
		"he speaks once (%s): %d change sides, the stated number at most, and stand there (planted: a second word is refused)" % [side, went],
		"%s; %d to %d -> %d to %d; walking %d" % [btn.left(120), vote0["ayes"], vote0["nays"], vote1["ayes"], vote1["nays"], walking])

	# ---- quick save, quick load in the chamber
	var qp := v.quick_save_path()
	if FileAccess.file_exists(qp):
		DirAccess.remove_absolute(qp)
	var was := _at() - r.position
	await D.press(&"quick_save")
	var saved := FileAccess.file_exists(qp)
	await _stroll(Vector3(0, 0, 5.6))
	await _look(CouncilRoom.DOOR)
	await D.press(&"interact")
	await D.frames(10)
	var out_now := not TownCouncilHall.is_inside(v)
	await D.press(&"quick_load")
	await D.frames(60)
	for _i in 60:
		await physics_frame
	c = _c()
	r = _room()
	var now := _at() - r.position
	_gate("CH10", saved and out_now and TownCouncilHall.is_inside(v) and now.distance_to(was) < 0.4 and TownCouncilHall.state_of(v) == "sitting"
		and c.has_spoken(slot, mid) and c.spoken_side(slot, mid) == side and int(c.standing_vote(fid, mid)["ayes"]) == int(vote1["ayes"])
		and _sides()[1] == (vote1["aye"] as Array).size(),
		"quick save and quick load inside: the chamber, the evening, the motion and his word as they were", "%s -> %s, %.1f h" % [str(was), str(now), TownLife.hour_of(v)])

	# ---- the vote
	var bare := c.standing_vote(fid, mid, (c._slots[slot]["spoken"] as Dictionary)[mid]["sway"])
	var full := c.standing_vote(fid, mid)
	var kind := String(c.ledger().get_motion(fid, mid)["motion_kind"])
	var prices0 := _prices()
	await _stroll(listen_at)
	await _look(Vector3(0, 0, -2.5))
	await D.press(&"interact")
	await D.frames(2)
	var sittings := c.sittings
	await D.click("stay")
	await D.frames(4)
	var outs := c.last_outcomes()
	var o: Dictionary = outs[-1] if not outs.is_empty() else {}
	var words: Array = o.get("words", [])
	var counted := bool(full["passed"]) != bool(bare["passed"])
	var key: String = "counted_nobody" if would.is_empty() else ("counted" if counted else "counted_not")
	var line := TownCouncilHall.W(key, {"names": TownCouncilHall.names(would)})
	_gate("CH11", c.sittings == sittings + 1 and ch.card_open() and bool(o.get("passed", false)) == bool(full["passed"]) and int(o["ayes"]) == int(full["ayes"]) and int(o["nays"]) == int(full["nays"])
		and String(ch.last_card["title"]).contains(str(int(o["ayes"]))) and ch.last_text.contains(line) and words.size() == 1 and bool(words[0]["counted"]) == counted,
		"he stays for the vote: said in the room, with what his word did", "%s | %s" % [ch.last_card.get("title", ""), ch.last_text.replace("\n", " / ")])
	_gate("CH14", counted and int(bare["ayes"]) == int(vote0["ayes"]) and int(bare["nays"]) == int(vote0["nays"]) and (would.is_empty() or int(bare["ayes"]) != int(full["ayes"]) or int(bare["nays"]) != int(full["nays"])),
		"his word decided it (planted: with it taken out the vote is the one he walked in on, and goes the other way)", "%d to %d without, %d to %d with; it %s" % [bare["ayes"], bare["nays"], full["ayes"], full["nays"], "decided" if counted else "did not decide"])
	await D.click("leave")
	await _stroll(Vector3(0, 0, 5.6))
	await _look(CouncilRoom.DOOR)
	await D.press(&"interact")
	await D.frames(20)

	# ---- the town
	var passed := bool(o.get("passed", false))
	var prices1 := _prices()
	var cheaper := 0
	for g: Variant in prices1:
		cheaper += int(int(prices1[g]) < _unrelieved(StringName(String(g))))
	var pay := c.watch_pay(100, fid)
	var peak := int(ValleyCouncil.motion_cfg(kind).get("peak_bp", 0))
	var felt := (cheaper >= 4 if kind == "lower_tariff" else pay > 100 and pay <= 100 + peak / 100) if passed else (cheaper == 0 and pay == 100)
	_gate("CH12", not TownCouncilHall.is_inside(v) and felt and (c.effects.has(kind) == passed) and hall.last_crier != "",
		"outside, the town has what the council voted, no more", "%s %s; %d goods cheaper (%s -> %s grain); the watch pays %d for 100" % [kind, "passed" if passed else "did not pass", cheaper, prices0.get(&"grain"), prices1.get(&"grain"), pay])

	# ---- the day turns
	sittings = c.sittings
	var d0 := c.today()
	await _wait_until(func() -> bool: return _c().today() > d0 and TownCouncilHall.state_of(v) == "open", 12)
	_gate("CH13", _c().sittings == sittings and _c().sits_in_days() == ValleyCouncil.sits_every() and _c().open_motions(fid).is_empty(),
		"the turn of the day does not vote again; it sits a week on", "day %d, in %d days" % [_c().today(), _c().sits_in_days()])

	var probe := CouncilRoom.new()
	var t0 := Time.get_ticks_msec()
	probe._draw(StandardMaterial3D.new(), StandardMaterial3D.new())
	var ms_drawn := Time.get_ticks_msec() - t0
	var drawn := probe.get_node_or_null("Drawn") as MeshInstance3D
	var box := drawn.mesh.get_aabb() if drawn != null else AABB()
	var glows := drawn != null and range(drawn.mesh.get_surface_count()).any(func(i: int) -> bool: return (drawn.mesh as ArrayMesh).surface_get_name(i) == "glow")
	_gate("CH15", drawn != null and glows and absf(box.position.y + 0.25) < 0.01 and box.size.x > CouncilRoom.HALF_X * 2.0 and box.size.z > CouncilRoom.FRONT_Z - CouncilRoom.BACK_Z,
		"the room is drawn as one mesh", "%s in %d ms" % [str(box), ms_drawn])
	probe.free()

	print("TOWN COUNCIL HALL: %d/%d passed" % [checks - fails, checks])
	hall = null
	ch = null
	await D.finish()
	quit(1 if fails > 0 else 0)


func _prices() -> Dictionary:
	var out: Dictionary = {}
	for g: Variant in ValleySurfaces.BASE_PRICES.keys():
		out[g] = v.session.surfaces.buy_price(g)
	return out


## The same stall's price with the council's relief taken off for a moment.
func _unrelieved(g: StringName) -> int:
	var s := v.session.surfaces
	var bp := s.policy_buy_relief_bp
	s.policy_buy_relief_bp = 0
	var p := s.buy_price(g)
	s.policy_buy_relief_bp = bp
	return p


## Spots of the agreed 7.8 x 7.8 m floor (every 0.3 m) where something but the head's step stands between knee and head.
func _blocked(r: CouncilRoom) -> int:
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.28, 1.2, 0.28)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.collision_mask = 1
	q.exclude = [v.player_actor.get_rid()]
	var n := 0
	var half := CouncilRoom.CLEAR_HALF
	for ix in 26:
		for iz in 26:
			var p := Vector3(-half + 0.15 + ix * 0.3, 1.1, -half + 0.15 + iz * 0.3)
			if absf(p.x) < 1.2 and p.z < -1.8:
				continue
			q.transform = Transform3D(Basis.IDENTITY, r.at(p))
			n += int(not v.world.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty())
	return n

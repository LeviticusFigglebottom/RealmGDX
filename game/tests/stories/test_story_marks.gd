extends SceneTree
## Cloud MQ, MK: what a great line leaves to be seen stands on open ground in the town and country as they are built today
## (data/stories/lines "mark": at an anchor, "off" metres from it). New Journey by its buttons; the endings are put into the
## shared record by code, one after another; he is set down beside each mark and turns to it.
##   MK1  no mark stands in a wall, a stall or a tree, on a slope, on a meeting place or on another line's mark
##   MK2  the HUD names it to a man who stands before it and looks at it; E opens its words
##   MK4  what stands about a meeting while it waits ("sight": tents, a cage) stands on open ground too, and is there only as long as the
##        meeting waits for him; planted: bare places. "find": a sound spot for each ("SIGHT ..."); "sights": only this
##   MK3  planted: a mark put inside a house is seen by MK1
##   godot --headless --path game --script res://tests/stories/test_story_marks.gd [-- find [only=line,line]]   (exit = failures)
##   find: for each line and place without a sound spot prints one that is ("OFF {...}"); only=: these lines alone, the others stay where they are

const SP := preload("res://tests/stories/story_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var p: SP


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + str(detail).left(1500) + "]") if str(detail) != "" else ""])


## Why a mark of model `prop` cannot stand at `at`, "" when it can. `others`: the other lines' marks.
func _fault(at: Vector3, prop: String, others: Array, widest := 1.2) -> String:
	var size := AiVoxelModels.size_m(prop)
	var half := clampf(maxf(size.x, size.z) * 0.5, 0.3, widest)
	if p.v.ai_director.residents.nav.box_index_at(Vector2(at.x, at.z), half) >= 0:
		return "in a house or a stall"
	for a: String in StoryEngine.anchors().keys():
		if SP._flat(ValleyStories.anchor_pos(a), at) < (2.1 + half * 0.5 if half <= 1.2 else 1.6 + half):
			return "on the meeting place %s" % a
	for o: Vector3 in others:
		if SP._flat(o, at) < maxf(2.3, half + 0.6):
			return "on another line's mark"
	var ls: Object = p.v.world.landscape
	var y := float(ls.ground_y_at(at.x, at.z))
	for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		if absf(float(ls.ground_y_at(at.x + o.x * half, at.z + o.y * half)) - y) > 0.35 + half * 0.3:
			return "on a slope"
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(half * 2.0, 1.0, half * 2.0)
	q.shape = box
	q.exclude = [p.v.player_actor.get_rid()]
	q.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, y + 1.1, at.z))
	return "in something solid" if not p.v.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty() else ""


func _leave(e: StoryEngine, lid: String, en: String) -> void:
	e.endings = e.endings.filter(func(x: Dictionary) -> bool: return String(x["line"]) != lid)
	var nm := {}
	for r: String in (StoryEngine.line(lid)["roles"] as Dictionary).keys():
		nm[r] = "Somebody"
	e.endings.push_front({"line": lid, "ending": en, "day": e.day, "slot": 0, "names": nm})


## He stands before it, on the anchor's side, and looks at it: the HUD's words.
func _before(at: Vector3, anchor: Vector3) -> String:
	var d := (anchor - at)
	d.y = 0.0
	var pr := ""
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var side := at + d.normalized().rotated(Vector3.UP, turn) * 1.7
		LJ.stand(p.v, Vector3(side.x, p.v.world.landscape.ground_y_at(side.x, side.z), side.z))
		p.look_at(at)
		await p.frames(6)
		await LJ.answer_official(self, p.v)                  # the realm's man at the bridge has a card up till he is answered
		p.look_at(at)
		await p.frames(4)
		pr = p.prompt()
		if pr.contains("Look") or pr.contains("Read"):
			return pr
	return pr


const WHOLE := 2.5          # half the width of the widest of them (a lock-up is four metres): taken for what it is


## MK4: each step's things, looked at where they stand.
func _sights(e: StoryEngine, vs: ValleyStories, find: bool) -> void:
	var bad: Array = []
	var n := 0
	var marks_: Array = []
	for lid: String in StoryEngine.line_ids():
		for m: Dictionary in (StoryEngine.line(lid)["endings"] as Dictionary).values():
			if m.has("mark"):
				var ma := ValleyStories.anchor_pos(String(m["mark"]["at"]))
				marks_.append(Vector3(ma.x + float(m["mark"]["off"][0]), 0.0, ma.z + float(m["mark"]["off"][1])))
	for lid: String in StoryEngine.line_ids():
		for sid: String in (StoryEngine.line(lid)["stages"] as Dictionary):
			var st: Dictionary = StoryEngine.line(lid)["stages"][sid]
			var here: Array = []
			if (st.get("sight", []) as Array).is_empty():
				continue
			var a := ValleyStories.anchor_pos(String(st["at"]))
			LJ.stand(p.v, Vector3(a.x, p.v.world.landscape.ground_y_at(a.x, a.z), a.z))
			await p.idle(0.8)
			for g: Dictionary in st["sight"]:
				n += 1
				var at := Vector3(a.x + float(g["off"][0]), 0.0, a.z + float(g["off"][1]))
				var why := _fault(at, String(g["prop"]), marks_ + here, WHOLE)
				if find and why != "":
					for r: float in [3.0, 3.6, 4.3, 5.0, 6.0, 7.0, 8.0]:
						for i in 24:
							var q := a + Vector3(cos(TAU * i / 24.0), 0.0, sin(TAU * i / 24.0)) * r
							if why != "" and _fault(q, String(g["prop"]), marks_ + here, WHOLE) == "":
								why = ""
								at = q
				if find:
					print("SIGHT %s.%s %s [%.1f, %.1f] %s" % [lid, sid, g["prop"], at.x - a.x, at.z - a.z, why])
				if why != "":
					bad.append([lid, sid, g["prop"], why])
				here.append(at)
	# the Crown's cage: there while the step waits for him, gone with it
	e._begin_run(ValleyStories.snapshot(p.v.session), 0, "crown", e.day)
	var run := e.run_of(0, "crown")
	run["state"] = "active"
	e._enter(0, run, "cage", e.day - 2)
	var shown := vs.sights(p.v).map(func(g: Dictionary) -> String: return String(g["prop"]))
	ValleyStories.planted_bare = true
	var bare := vs.sights(p.v).size()
	ValleyStories.planted_bare = false
	e.choose(0, "crown", "allow", {"purse": 0})
	var later := vs.sights(p.v).filter(func(g: Dictionary) -> bool: return String(g["line"]) == "crown").size()
	e.runs(0).erase("crown")
	_gate("MK4", bad.is_empty() and n >= 7 and shown == ["lockup"] and bare == 0 and later == 0, "%d things stand about the meetings on open ground; the cage is there while the boy is in it; planted: bare places" % n, [bad, shown, bare, later])


func _run() -> void:
	p = SP.new(self, "marks")
	if not await p.boot(11):
		_gate("MK0", false, "New Journey reaches the valley")
		quit(1)
		return
	await p.idle(2.0)
	var find := "find" in OS.get_cmdline_user_args()
	var only: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=").split(",")
	var e := StoryEngine.of(p.v.session)
	var vs: ValleyStories = ValleyLife.of(p.v).provider(ValleyStories.NAME)
	await _sights(e, vs, find)
	if "sights" in OS.get_cmdline_user_args():
		print("story_marks: %d/%d checks pass" % [checks - fails, checks])
		await p.finish()
		quit(fails)
		return
	var bad: Array[String] = []
	var unseen: Array[String] = []
	var spots := {}                                          # "line:anchor" -> Vector3
	var models := {}                                         # "line:anchor" -> the widest prop there
	for lid: String in StoryEngine.line_ids():
		for en: String in (StoryEngine.line(lid)["endings"] as Dictionary).keys():
			var m: Dictionary = (StoryEngine.line(lid)["endings"][en] as Dictionary).get("mark", {})
			if m.is_empty():
				continue
			var k := "%s:%s" % [lid, m["at"]]
			var a := ValleyStories.anchor_pos(String(m["at"]))
			spots[k] = Vector3(a.x + float(m["off"][0]), 0.0, a.z + float(m["off"][1]))
			if not models.has(k) or AiVoxelModels.size_m(String(m["prop"])).x > AiVoxelModels.size_m(String(models[k])).x:
				models[k] = String(m["prop"])
	var off := {}
	for k: String in spots.keys():
		if find and not only.is_empty() and not (k.get_slice(":", 0) in only):
			continue
		var a := ValleyStories.anchor_pos(k.get_slice(":", 1))
		LJ.stand(p.v, Vector3(a.x, p.v.world.landscape.ground_y_at(a.x, a.z), a.z))
		await p.idle(0.6)                                    # the ground and what stands on it are laid out round him
		var others: Array = spots.keys().filter(func(o: String) -> bool: return o != k and (not find or off.has(o) or (not only.is_empty() and not (o.get_slice(":", 0) in only)))).map(func(o: String) -> Vector3: return spots[o])
		var why := _fault(spots[k], models[k], others)
		if find:
			var got := Vector3.INF
			for r: float in [2.8, 3.2, 3.7, 4.3, 5.0, 6.0]:
				for i in 24:
					var at := a + Vector3(cos(TAU * i / 24.0), 0.0, sin(TAU * i / 24.0)) * r
					if got == Vector3.INF and _fault(at, models[k], others) == "":
						spots[k] = at
						for en: String in (StoryEngine.line(k.get_slice(":", 0))["endings"] as Dictionary).keys():
							var m: Dictionary = (StoryEngine.line(k.get_slice(":", 0))["endings"][en] as Dictionary).get("mark", {})
							if String(m.get("at", "")) == k.get_slice(":", 1):
								m["off"] = [snappedf(at.x - a.x, 0.1), snappedf(at.z - a.z, 0.1)]
								_leave(e, k.get_slice(":", 0), en)
						if RegEx.create_from_string("Look|Read").search(await _before(at, a)) != null:
							got = at
			if got == Vector3.INF:
				bad.append(k + ": nowhere")
			else:
				off[k] = [snappedf(got.x - a.x, 0.1), snappedf(got.z - a.z, 0.1)]
		elif why != "":
			bad.append("%s (%.1f, %.1f): %s" % [k, spots[k].x, spots[k].z, why])
	if find:
		print("OFF " + JSON.stringify(off))
	_gate("MK1", spots.size() > 20 and bad.is_empty(), "%d places, all on open ground" % spots.size(), bad)
	var n := 0
	for lid: String in StoryEngine.line_ids():
		if find and not only.is_empty() and not (lid in only):
			continue
		for en: String in (StoryEngine.line(lid)["endings"] as Dictionary).keys():
			var m: Dictionary = (StoryEngine.line(lid)["endings"][en] as Dictionary).get("mark", {})
			if m.is_empty():
				continue
			_leave(e, lid, en)
			n += 1
			var mine: Dictionary = vs._mark_of(p.v, lid)
			var pr := ""
			for _wait in 5:                                    # a passer-by takes the key for a moment: he waits till he is by
				pr = await _before(mine["pos"], ValleyStories.anchor_pos(String(m["at"])))
				if pr.contains(String(m["prompt"])):
					break
				await p.idle(4.0)
			var read := ""
			if pr.contains(String(m["prompt"])):
				await p.key(KEY_E)
				await p.frames(6)
				read = p.card_line()
				await p.press_card("close")
				await p.close_all()
			if not read.contains(String(m["title"])):
				unseen.append("%s.%s at %s: HUD '%s' card '%s'" % [lid, en, m["at"], pr, p.card_line().left(80)])
	_gate("MK2", n >= 41 and unseen.is_empty(), "%d marks, each named by the HUD and read with E" % n, unseen)
	var house := Vector3.INF
	for i in 3600:                                           # the first walled ground from the green outward
		var q := SP.GREEN + Vector3(cos(i * 0.5), 0.0, sin(i * 0.5)) * (5.0 + i * 0.02)
		if house == Vector3.INF and p.v.ai_director.residents.nav.box_index_at(Vector2(q.x, q.z), -0.5) >= 0:
			house = q
	_gate("MK3", house != Vector3.INF and _fault(house, "crate", []) != "", "planted: a mark inside a house is told from an open place", _fault(house, "crate", []))
	_gate("MK4", p.trap.count == 0, "0 SCRIPT ERROR", p.trap.lines)
	print("STORY MARKS: %d checks, %d failed" % [checks, fails])
	await p.finish()
	quit(fails)

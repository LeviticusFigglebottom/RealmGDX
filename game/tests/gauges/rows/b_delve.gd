extends "res://tests/qa/pt2/pt_delve2.gd"
## Grader B, 30 December: one generated dungeon from its mouth to its lord and out again by keys (QA's pt_delve2.gd, which walks by W, strikes by the mouse,
## guards, dodges, drinks and works things with E), with a second pair of eyes that only looks:
##   B_ROOM    each room he comes into, in order: its words, outline, size, who is in it, twin of which room before
##   B_NOTICE  each foe the moment it knows of him: where he stood (in its room or not), how far off
##   B_WAYS    rooms walked through twice or more, before the lord fell and after
##   B_RIDDLE  each riddle: where it is, in which rooms its clues hang and how far, solved or not
##   B_LORD    what the lord said and did
##   B_SAID    every line the game told him below
## HARNESS (from pt_delve2): set down on the nearest road (--road) or 15 m from the mouth; the proof bot's memory chooses the next room; New Journey by its
## buttons. Mine: none. Control: --plant=deaf puts every foe's knowledge out (nobody may be noted: B_NOTICE rows must be 0 while fights are none).
##   --native --road --slot=N --world=S [--style=guard] [--cap=25]

const ModalCardT := preload("res://ui/kit/modal_card.gd")
const Form := preload("res://tests/gauges/rows/b_form.gd")
var way: Array = []                # [level|room, seconds]
var noticed := {}
var notes: Array = []
var _lord_way := -1
var _tick := 0
var _here := ""
var _plan: Dictionary = {}


func _new_journey(tag: String) -> bool:
	FD.rooms = RoomsSwitch.NEW_JOURNEYS
	ModalCardT.force = true
	var ok: bool = await super._new_journey(tag)
	FlagonDoor.one_verb = true
	return ok


func _step(n := 1) -> void:
	for _i in n:
		await super._step(1)
		_tick += 1
		if _tick % 3 == 0:
			_eyes()



func _eyes() -> void:
	if sd == null or not p.v._in_dungeon or sd.state(slot).is_empty():
		return
	var st := sd.state(slot)
	_plan = st.plan
	var lv := int(st.level)
	var best: Variant = st.get("bestiary", null)
	var r := sd.room_at(slot, _me())
	var key := "%d|%s" % [lv, r]
	if r != "" and key != _here:
		_here = key
		var again := way.filter(func(w: Array) -> bool: return w[0] == key).size()
		way.append([key, snappedf(frames_below / 60.0, 1.0)])
		if again == 0:
			_say_room(st, lv, r, best)
	if not best is DungeonBestiary:
		return
	var b := best as DungeonBestiary
	if _is("plant=deaf"):
		for o: Dictionary in b.occupants:
			o["awake"] = false
	for o: Dictionary in b.occupants:
		var id := "%d|%s" % [lv, o.id]
		if noticed.has(id) or not (bool(o.awake) or int(o.get("called_slot", -1)) >= 0):
			continue
		var at := b.cell_to_world(o.cell as Vector3)
		var its := sd.room_at(slot, at)
		var row := {id = id, species = String(o.species), its = its, he = r, same = its == r and r != "", m = snappedf(at.distance_to(_me()), 0.1), called = int(o.get("called_slot", -1)) >= 0, asleep = bool(o.get("asleep", false)), s = roundi(frames_below / 60.0)}
		noticed[id] = row
		notes.append(row)
	if _lord_way < 0 and float(boss_log.ended_s) >= 0.0:
		_lord_way = way.size()


func _say_room(st: Dictionary, lv: int, r: String, best: Variant) -> void:
	var rr: Dictionary = (_plan.levels[lv].rooms as Dictionary)[r]
	var dm := (rr.hi as Vector3i) - (rr.lo as Vector3i)
	var twins: Array = []
	for li in (_plan.levels as Array).size():
		var L: Dictionary = _plan.levels[li]
		for o: String in L.rooms:
			var q: Dictionary = L.rooms[o]
			var e := (q.hi as Vector3i) - (q.lo as Vector3i)
			if not (o == r and li == lv) and String(q.shape) == String(rr.shape) and absi(maxi(e.x, e.z) - maxi(dm.x, dm.z)) <= 16 and absi(mini(e.x, e.z) - mini(dm.x, dm.z)) <= 16 and absi(e.y - dm.y) <= 8:
				twins.append(o)
	var who: Array = []
	if best is DungeonBestiary:
		for o: Dictionary in (best as DungeonBestiary).occupants:
			if bool(o.alive) and sd.room_at(slot, (best as DungeonBestiary).cell_to_world(o.cell as Vector3)) == r:
				who.append(String(o.species) + (" asleep" if bool(o.get("asleep", false)) else "") + (" above" if bool(o.get("lurk", false)) else ""))
	var bn := sd.banner(slot, r)
	print("B_ROOM %d s, level %d %s | '%s' / '%s' %s | %s %.1f x %.1f x %.1f m high | foes %s | twins %d %s" % [frames_below / 60, lv, r, bn.get("room_label", ""), bn.get("purpose_label", ""), bn.get("moment_line", ""),
		rr.shape, dm.x / 16.0, dm.z / 16.0, dm.y / 16.0, str(who), twins.size(), str(twins).left(100)])


func _finish(kind: String, size: String, tier: int, plan: Dictionary) -> void:
	var inn := 0
	for q: Dictionary in notes:
		inn += int(q.same)
		print("B_NOTICE %s" % JSON.stringify(q))
	var before := way.slice(0, _lord_way if _lord_way >= 0 else way.size())
	var cnt := {}
	for w: Array in before:
		cnt[w[0]] = int(cnt.get(w[0], 0)) + 1
	var cnt2 := {}
	for w: Array in way:
		cnt2[w[0]] = int(cnt2.get(w[0], 0)) + 1
	var twice := func(c: Dictionary) -> int: return c.values().filter(func(x: int) -> bool: return x > 1).size()
	print("B_WAYS to the lord: %d rooms, %d of them entered twice or more, most often %s; whole visit: %d rooms, %d twice; way %s" % [cnt.size(), twice.call(cnt), str(cnt.values().max() if not cnt.is_empty() else 0), cnt2.size(), twice.call(cnt2), str(way.map(func(w: Array) -> String: return "%s@%d" % [w[0], w[1]])).left(3000)])
	print("B_NOTICED %d foes knew of him; %d only when he stood in their room; all in the plan's walk: %s" % [notes.size(), inn, str(Form.rooms_of(plan))])
	for pz: Dictionary in SitePuzzles.generate(plan).puzzles:
		print("B_RIDDLE %s %s in level %s room %s; clues %s; solved %s" % [pz.get("id", ""), pz.family, str(pz.level), pz.room, str((pz.clues as Array).map(func(c: Dictionary) -> String: return "level %s room %s%s: %s" % [str(c.get("level", "?")), c.get("room", ""), "" if String(c.get("room", "")) != String(pz.room) else " (same room)", String(c.get("text", c.get("line", ""))).left(160)])).left(900),
			str(bot != null and bot.save.is_puzzle_solved(bot.site_id, String(pz.get("id", ""))))])
	print("B_CLUES %s" % JSON.stringify(Form.clues_of(plan)))
	print("B_PLANWAYS %s" % JSON.stringify(Form.ways_of(plan)))
	print("B_PLAN keys %s; mission %s; eras %s; story %s" % [str(plan.keys()), str((plan.get("mission", {}) as Dictionary).keys()), str(plan.get("eras", plan.get("era", ""))).left(400), str(plan.get("story", {})).left(700)])
	print("B_SECRETS %s" % str((plan.get("mission", {}) as Dictionary).get("secrets", [])).left(700))
	print("B_LORD %s" % JSON.stringify(boss_log))
	print("B_LOOK room errors %d; panel %s" % [p.trap.count, p.panel()])
	for t: Dictionary in p.toasts:
		print("B_SAID %s" % JSON.stringify(t).left(330))
	super._finish(kind, size, tier, plan)

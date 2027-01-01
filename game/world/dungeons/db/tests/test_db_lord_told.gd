extends "res://world/dungeons/db/tests/test_db_lord_bier.gd"
## Who wants to know a lord's own stroke is told of it on the way to him, by a book nobody can go round.
##   LT1  the lords whose own move is played from country number 5: each has a record, and it speaks of that move (a word of `SAYS`)
##   LT2  in twenty places of each the record's room is one he cannot come to the lord without; how many doors before the lord's
##   LT3  stood up, the book lies in that room, on floor he can come to
##   LP1  planted: where it lay before (the room whose middle is nearest), and places are found where he walks past it
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_told.gd

const SAYS := {
	"naga_oracle": "changes his mind", "grey_lady": "wreath", "bone_lich": "", "blight_source": "", "last_procession": "", "house_founder": "",
}
const PLACES := 20


func _run() -> void:
	RegionSwitch.play(5)
	var knobs := DungeonRoster.resolve_knobs({})
	_cfg = DelveBotRun.config()
	_world = DelveBotWorld.new()
	root.add_child(_world)
	_world.setup(DelveBotRun.boot(""))
	RegionSwitch.play(5)
	var aside := 0
	for id: String in SAYS:
		var d := DbBossBook.def_of(id)
		var rec := String((((DbBossBook.text().get("bosses", {}) as Dictionary).get(id, {}) as Dictionary).get("weakness", {}) as Dictionary).get("record", ""))
		_ok(((d.weakness as Dictionary).from as Array).has("record") and rec != "" and (SAYS[id] == "" or rec.contains(SAYS[id])), "LT1 %s: %s" % [id, rec.left(160)])
		if id == "last_procession":                 # (laid by hand: one place)
			continue
		var past: Array = []
		var doors := {}
		var n := 0
		for i in PLACES:
			Duels.shift = i
			var p := Duels.plan_for(d, 1 + i % 4, knobs)
			if p.is_empty():
				continue
			n += 1
			var pk := DbBossBook.boss_pack(p)
			var L: Dictionary = p.levels[int(pk.level)]
			var G := SiteMission.graph(p)
			var rooms: Dictionary = {}
			for rid: String in L.rooms:
				rooms[rid] = {centre = ((L.rooms[rid].lo as Vector3i) + (L.rooms[rid].hi as Vector3i)) / 2}
			DbBossLive.planted_aside = true
			var was := DbBossLive.record_room(p, rooms, String(pk.room), String(L.entry))
			DbBossLive.planted_aside = false
			var now := DbBossLive.record_room(p, rooms, String(pk.room), String(L.entry))
			aside += int(was != String(L.entry) and DbBossLive.reached_without(G, rooms, String(L.entry), String(pk.room), was))
			if now != String(L.entry) and DbBossLive.reached_without(G, rooms, String(L.entry), String(pk.room), now):
				past.append([i, now])
			var off := _steps(G, rooms, now, String(pk.room))
			doors[off] = int(doors.get(off, 0)) + 1
			if i < 2:
				_plan = p
				_prep = Duels.open_level(p, int(pk.level))
				var bot := _stand()
				var bl := bot.boss_live()
				var at: Dictionary = bl.points.get("record", {})
				var c: Vector3 = Vector3(at.get("cell", Vector3i.ZERO)) - Vector3(bl.built.get("origin", Vector3i.ZERO))
				var r: Dictionary = L.rooms[now]
				_ok(not at.is_empty() and c.x >= (r.lo as Vector3i).x and c.x <= (r.hi as Vector3i).x and c.z >= (r.lo as Vector3i).z and c.z <= (r.hi as Vector3i).z, "LT3 %s, place %d: the book lies in %s" % [id, i, now], str([at, r.lo, r.hi, bl.built.get("origin")]))
				bot._teardown()
		_ok(n >= 15 and past.is_empty(), "LT2 %s: in %d places nobody comes to the lord past the book; rooms from it to him: %s" % [id, n, doors], str(past))
	_ok(aside > 0, "LP1 planted: in %d places he could walk past where it lay before" % aside)
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(1 if _bad > 0 else 0)


func _steps(G: Dictionary, rooms: Dictionary, a: String, b: String) -> int:
	var far := {a: 0}
	var q: Array = [a]
	while not q.is_empty():
		var cur: String = q.pop_front()
		if cur == b:
			return far[cur]
		for nb: Array in G[cur]:
			if rooms.has(nb[0]) and not far.has(nb[0]):
				far[nb[0]] = int(far[cur]) + 1
				q.append(nb[0])
	return -1

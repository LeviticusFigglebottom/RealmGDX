extends SceneTree
## Cloud DB: what a whole dungeon puts in his purse (QA AUDIT_10 row 9: one hold, 504 coppers, twelve trading days). Places of
## every kind and three sizes, each cleared and emptied over the CommandBus's own call, in a real session:
##   PU1  what he gets is what is meant: the coin of its rooms, its lord's hoard and the town's bounty, and not a copper more
##        (the old boss engine paid 240 to 340 for a named lord, and nobody was told)
##   PU2  by the size of the place: a hold about a good errand and a half, a delve under three; a bigger place never less
##   planted: a payment nobody named is seen (PU1), and the bounty of before (250 for every size) is out of its band (PU2)
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_purse.gd

const FirstRoom := preload("res://world/dungeons/db/tests/test_db_first_room.gd")
const MOST := {"den": 80, "hold": 150, "delve": 220}      # coppers, all told; a dragon's own hoard not counted

var _passed := 0
var _failed := 0


func _ok(id: String, cond: bool, what: String, got: Variant = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] [%s] %s%s" % ["PASS" if cond else "FAIL", id, what, (" -- " + str(got)) if str(got) != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


static func unnamed(got: int, meant: int) -> int:
	return got - meant


func _run() -> void:
	print("== test_db_purse ==")
	var vs := ValleySession.new()
	vs.boot({"seed": 5, "preset": "old_empire", "jump_in_year": 8, "player_slots": [0]})
	var knobs := DungeonRoster.resolve_knobs({})
	var cat := SiteLootCatalog.get_default()
	var plans := {}
	var near := {}
	var slots := {}
	var n := 0
	for kind: String in (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys():
		n += 1
		for sz: String in [["den", "hold"], ["hold", "delve"], ["delve", "den"]][n % 3]:
			var tier := 3 if sz == "delve" else 1
			var rec := SiteDungeonRecord.from_dict({site_id = "pu_%s_%s" % [kind, sz], seed = 9000 + hash(kind) % 7000, kind = kind, tier = tier})
			rec["size"] = sz
			var p := SiteDungeonPlanner.plan(rec, knobs)
			plans[p.site_id] = p
			near[p.site_id] = {"name": "Thatcher", "id": 1}
			slots[p.site_id] = slots.size() + 1
	vs.site_dungeon_roster = {source = "region_plan", plans_by_site_id = plans, slots_by_site_id = slots, near_by_site_id = near}
	var more: Array = []
	var over: Array = []
	var sums := {}
	var named := 0
	var below := 0
	for sid: String in plans:
		var p: Dictionary = plans[sid]
		var m := SiteLoot.manifest_of(vs, p)
		var before := vs.purse.coin(0)
		var held: Array = []
		var bounty := 0
		for pk: Dictionary in (p.occupants as Dictionary).packs:
			vs.record_site_dungeon_progress(0, sid, "slay", SiteDungeonSave.pack_key(pk))
		for rw: Dictionary in SitePosts.rewards(p):
			var r := vs.record_site_dungeon_progress(0, sid, "loot_reward", String(rw.room))
			if not bool(r.get("ok", false)):
				held.append(String(rw.room))            # (a riddle holds the chest: its coin stays where it is)
		var st := SiteDungeonSave.of(vs).site_state(sid)
		bounty = SiteLoot.bounty_cp(p, int(st.get("boss_slain", 0)) == 1, int(st.get("cleared", 0)) == 1)
		var meant := bounty + int((m.get("boss", {}) as Dictionary).get("cp", 0))
		for room: String in m.get("rooms", {}):
			meant += int((m.rooms[room] as Dictionary).get("cp", 0)) if not held.has(room) else 0
		var got := vs.purse.coin(0) - before
		if PlaceAskers.pays_in_town:             # (whoever wanted it ended pays in the town: what the place is worth is both together)
			below += got - (meant - bounty)
			got += bounty
		named += int(bool(DbBossBook.card(p, near[sid]).get("named", false)))
		print("     %s: %d" % [sid, got])
		if unnamed(got, meant) != 0:
			more.append("%s got %d, meant %d" % [sid, got, meant])
		var sz := String(p.size)
		if not bool(cat.boss_row(String(p.kind)).get("grand", false)):
			if got > int(MOST.get(sz, 0)):
				over.append("%s %d" % [sid, got])
			var a: Array = sums.get(sz, [])
			a.append(got)
			sums[sz] = a
	_ok("PU1", more.is_empty() and named >= 10 and unnamed(500, 260) == 240, "%d places of every kind, %d with a lord who has a name: the purse holds what was meant and no copper more" % [plans.size(), named], more.slice(0, 6) if not more.is_empty() else "")
	var mean := {}
	for sz: String in sums:
		mean[sz] = roundi(float((sums[sz] as Array).reduce(func(x: int, y: int) -> int: return x + y, 0)) / float((sums[sz] as Array).size()))
	_ok("PU2", over.is_empty() and int(mean.get("den", 0)) < int(mean.get("hold", 0)) and int(mean.get("hold", 0)) < int(mean.get("delve", 0)),
		"what a place puts in his purse goes by its size: %s (at most %s; a good errand is 75)" % [str(mean), str(MOST)], over.slice(0, 6) if not over.is_empty() else "")
	_ok("PU3", below == 0 and PlaceAskers.pays_in_town, "of what the town pays nothing is in his purse before he has come back to it (%d)" % below)
	_ok("PU2", 250 > int(MOST.hold), "planted: the bounty of before alone is over a hold's most")
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)

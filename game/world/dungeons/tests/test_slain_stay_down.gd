extends SceneTree
## What he has put down stays down: one body of a pack that still stands is remembered, and a level built after it leaves it out.
##   SD1  a kill of one of three is told over the bus as a body, the last of them as the pack; a lord's household is told only with him
##   SD2  the save keeps the body, round trips it, forgets it when its whole pack is down, and an older save reads and writes as before
##   SD3  a level built again leaves out the one who fell and keeps the others (planted: a save that forgets him fields him again)
##   SD4  a hearth before a lord's door burns always and fills the draughts once, and once more for every fall; another fire does neither
## godot --headless --path game --script res://world/dungeons/tests/test_slain_stay_down.gd

const PACK := "1/L1R04/skeleton"
const LORD := "0/L0R06/barrow_wight"

var _good := 0
var _bad := 0


class Bus extends RefCounted:
	var said: Array = []
	func submit_sim_command(_slot: int, _op: StringName, a: Dictionary) -> Dictionary:
		said.append([String(a.action), String(a.arg)])
		return {"ok": true}


class World extends Node3D:
	var session := Bus.new()


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ("" if c else " -- " + more))
	_good += int(c)
	_bad += int(not c)


func _initialize() -> void:
	var plan := {tier = 2, occupants = {packs = [{level = 1, room = "L1R04", species = "skeleton", role = "guard"}, {level = 0, room = "L0R06", species = "barrow_wight", role = "boss"}]},
		posts = {rev = 2, price = [], held = [], rests = [{level = 0, room = "L0R04", alone = true, hearth = true}, {level = 1, room = "L1R02", alone = true}], den = {}}}
	var w := World.new()
	root.add_child(w)
	var sd := ValleySiteDungeons.new(w)
	sd.slots[1] = {site_id = "s", plan = plan, pack_bodies = {"skeleton": [[PACK, 3]], "barrow_wight": [[LORD, 3]]}}
	for n: int in [1, 0, 2]:
		sd._on_site_hit({defeated = true, slot = 0, target_kind = "skeleton", target_id = "site_%s#%d" % [PACK, n]}, 1)
	_ok(w.session.said == [["slay_body", PACK + "#1"], ["slay_body", PACK + "#0"], ["slay", PACK]], "SD1 two bodies, then the pack", str(w.session.said))
	w.session.said.clear()
	sd._on_site_hit({defeated = true, slot = 0, target_kind = "barrow_wight", target_id = "site_%s#1" % LORD}, 1)
	_ok(w.session.said.is_empty(), "SD1 one of the lord's own is not told apart from him", str(w.session.said))

	var save := SiteDungeonSave.new()
	save.visit_level(0, "s", 0)
	save.open_lock(0, "s", "lock0")
	var old := save.save_shared_dict()
	_ok(not JSON.stringify(old).contains(SiteDungeonSave.BODIES), "SD2 a save with no such kill is written as before")
	var first := save.slay_body("s", PACK + "#1")
	var again := save.slay_body("s", PACK + "#1")
	var twin := SiteDungeonSave.new()
	twin.load_shared_dict(JSON.parse_string(JSON.stringify(save.save_shared_dict())))
	_ok(bool(first.first) and not bool(again.first) and twin.fallen_of("s") == [PACK + "#1"], "SD2 kept once, and through a save", str(twin.fallen_of("s")))
	var before := SiteDungeonSave.new()
	_ok(bool(before.load_shared_dict(old).ok) and before.save_shared_dict() == old, "SD2 an older save reads and writes the same")

	var rows: Array = range(3).map(func(i: int) -> Dictionary: return {id = "%s#%d" % [PACK, i], pack_key = PACK, species = "skeleton", room_id = "L1R04", cell = Vector3i(i, 0, 0), yaw = 0.0, boss = false})
	var left := func(slain: Array) -> Array: return rows.filter(func(r: Dictionary) -> bool: return not SiteTrophy.left_out(r, slain)).map(func(r: Dictionary) -> String: return String(r.id).get_slice("#", 1))
	_ok(left.call(twin.fallen_of("s")) == ["0", "2"], "SD3 the one who fell is not there, the others are", str(left.call(twin.fallen_of("s"))))
	_ok(left.call([]) == ["0", "1", "2"], "SD3 planted: a save that forgets fields all three")
	twin.slay(0, "s", PACK)
	_ok(twin.fallen_of("s") == [PACK] and (left.call(twin.fallen_of("s")) as Array).is_empty(), "SD3 the pack down: nobody, and one mark for all", str(twin.fallen_of("s")))
	_ok(not bool(twin.slay_body("s", PACK + "#2").ok), "SD2 no body of a pack that is down")

	var still := {occupants = {packs = [{level = 0, room = "a", species = "skeleton", role = "guard", scene = {asleep = true}}, {level = 0, room = "b", species = "mummy", role = "guard", scene = {}}, plan.occupants.packs[1]]}}
	var two := SiteDungeonSave.new()
	two.slay(0, "t", "0/b/mummy", still)
	var won := two.slay(0, "t", LORD, still)
	_ok((won.events as Array).has("cleared"), "SD2 those he left asleep do not keep the place from being done", str(won.events))
	var three := SiteDungeonSave.new()
	_ok(not (three.slay(0, "t", LORD, still).events as Array).has("cleared"), "SD2 one who is awake does")

	_ok(SitePosts.times_of(plan.posts, 0) > 90 and SitePosts.times_of(plan.posts, 1) == int(SitePosts.rules("rest").times), "SD4 the hearth has wood for ever, the other fire has not")
	var live := HearthProbe.new()
	live.save = save
	live.plan = plan
	var none := func(_what: String) -> int: return 0
	var one := func(_what: String) -> int: return 1
	live.level = 0
	_ok(live.fills(0, none) == [["healing_draught", 2]] and live.fills(0, one) == [["healing_draught", 1]], "SD4 it fills up to two", str(live.fills(0, none)))
	var full := func(_what: String) -> int: return 4
	for i in 3:
		SitePostsSave.apply(null, save, 0, "s", "rest:L00:%d" % (i + 1), plan)
	_ok(SitePostsSave.rests(save, "s", 0) == 3 and live.fills(0, full).is_empty() and live.fills(0, none) == [["healing_draught", 2]], "SD4 three rests with all he can carry use nothing up")
	var fill := func() -> Dictionary: return SitePostsSave.apply(null, save, 0, "s", SitePostsSave.fill_key(save, "s", 0, 0), plan)
	_ok(bool(fill.call().ok) and live.fills(0, none).is_empty() and not bool(fill.call().ok), "SD4 filled once, it does not again, and the save refuses it too")
	DelveRecord.apply(save, 0, "s", "delve_fall", {outcome = "found_by_passerby"})
	_ok(live.fills(0, none).size() == 1 and bool(fill.call().ok) and live.fills(0, none).is_empty(), "SD4 and once more after a fall")
	live.level = 1
	_ok(live.fills(0, none).is_empty(), "SD4 another fire fills nothing")
	live.free()
	w.free()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	quit(0 if _bad == 0 else 1)


## The posts of a place with its save and plan put in by hand.
class HearthProbe extends SitePostsLive:
	var save: SiteDungeonSave
	func _init() -> void:
		site_id = "s"
	func _save() -> SiteDungeonSave:
		return save
	func _posts() -> Dictionary:
		return SitePosts.of(plan)

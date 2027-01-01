extends SceneTree
## Cloud Z, QA AUDIT_6 (the lead, 23 December, no. 6): one old teacher, the same out of doors and in the Flagon.
##   OT1  for every opening that ties him to somebody, the valley's people name one partner; carried in, the Flagon's people name the same
##        person or nobody
##   OT2  the way there: from New Journey through the door, the inn's opening has the valley's partner or none
##   OT3  planted: with nothing carried in, the Flagon draws its own, and for some opening it is somebody else
##   godot --headless --path game --script res://tests/z/test_z_one_teacher.gd

const LJ := preload("res://tests/life/life_journey.gd")
const OpeningT := preload("res://people/opening.gd")

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(600)])


func _initialize() -> void:
	_go.call_deferred()


static func _key(store: Object, op: Dictionary) -> String:
	return String((store.extra.get(int((op.get("tie", {}) as Dictionary).get("partner", 0)), {}) as Dictionary).get("key", ""))


static func _same(valley: String, inn: String) -> bool:
	return inn == "" or inn == valley or valley.begins_with(inn + "_")


func _go() -> void:
	var j: Dictionary = await LJ.begin(self, "z_teacher", "old_empire", 11, "culture_kin")
	var v := j.get("v") as LivingValley
	if not bool(j.get("ok", false)):
		_ok("OT0", false, "a journey begins", j.get("error", ""))
		quit(1)
		return
	for _i in 30:
		await process_frame
	var outside := ValleyOpening.of(v).partner_key(v.local_slot)
	var carried := JourneyPurse.capture(v.session, v.local_slot)
	var theirs := {}                     # opening -> whom the valley's people name
	for pid: String in ["sellsword", "hedge_witch", "pilgrim", "smuggler", "nobody"]:
		theirs[pid] = _key(v.session.deeds.store, OpeningT.apply(v.session.deeds.store, v.session.deeds.person_of(v.local_slot), "preset", pid))
	var la := j["launcher"] as RealmLauncher
	FlagonDoor.of(v).enter()
	var inn: Node = null
	for _i in 1200:
		await process_frame
		if la.active_world != null and is_instance_valid(la.active_world) and la.active_world != v and la.active_world.get(&"bubble") != null:
			inn = la.active_world
			break
	for _i in 60:
		await process_frame
	var bubble: Object = inn.get(&"bubble") if inn != null else null
	var pl: Dictionary = ((bubble.get(&"players") as Dictionary).values()[0] as Dictionary) if bubble != null and not (bubble.get(&"players") as Dictionary).is_empty() else {}
	var store: Object = bubble.get(&"store") if bubble != null else null
	var inside := _key(store, pl.get("opening", {})) if store != null else "?"
	_ok("OT2", outside != "" and String(carried.get("tie_partner", "?")) == outside and _same(outside, inside), "through the door he has the same past", [outside, carried.get("tie_partner", "?"), inside])

	var seen: Array = []
	var bad: Array = []
	var other: Array = []
	if store != null:
		for pid: String in theirs:
			var me := int(pl.get("person", 0))
			var k := String(theirs[pid])
			var there := _key(store, OpeningT.apply(store, me, "preset", pid, k))
			var own := _key(store, OpeningT.apply(store, me, "preset", pid))
			seen.append([pid, k, there, own])
			if not _same(k, there):
				bad.append([pid, k, there])
			if not _same(k, own):
				other.append([pid, k, own])
	_ok("OT1", seen.size() >= 2 and bad.is_empty(), "for every opening the Flagon names the same person or nobody", [seen, bad])
	_ok("OT3", not other.is_empty(), "planted: drawing for itself the Flagon names somebody else", other)
	print("ONE TEACHER: %d/%d passed" % [_checks - _failed, _checks])
	await LJ.finish(self, j)
	quit(1 if _failed > 0 else 0)

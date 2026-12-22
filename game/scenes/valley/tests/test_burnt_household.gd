extends SceneTree
## The people of a burnt house, in the live valley (TownMarks -> ValleyResidents).
##   BH1  before: at two in the night the household of cottage_nw sleeps in its own house
##   BH2  its house a ruin: they all sleep at the tavern, no one else has moved
##   BH3  raised again: at noon two of them are at work on their own house, facing it; they still sleep at the tavern
##   BH7  with a ladder at the scaffold the first of them is up on the planks, and climbs down before he walks away
##   BH8  the scaffold is gone while he is up: he is on the ground at once
##   BH4  whole: they are home again, nobody hammers
##   BH5  the town's reasons say ruins as long as the burnt house stands before their eyes, and not after (nor before)
##   BH6  planted: with the record unbound the ruin changes nobody's bed
## godot --headless --path game --script res://scenes/valley/tests/test_burnt_household.gd

const HOUSE := "cottage_nw"
var _p := 0
var _f := 0
var lv: LivingValley
var r: ValleyResidents


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _go() -> void:
	var base := OS.get_user_data_dir().path_join("test_burnt_household")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	for i in 6:
		await physics_frame
	r = lv.ai_director.residents if lv.ai_director != null else null
	var tm: ValleyTownMarks = lv.world.town_marks
	_ok("BH0", r != null and tm != null and r.house_state.is_valid(), "the residents ask the record")
	if r == null or tm == null:
		quit(1)
		return
	r.set_process(false)
	var m := tm.marks
	var town := tm.town
	var folk: Array = r.agents.filter(func(a: Variant) -> bool: return String(a.person.get("home", "")) == HOUSE)
	var beds0 := _beds()
	_ok("BH1", folk.size() >= 3 and folk.all(func(a: Variant) -> bool: return r.lodging_of(a) == HOUSE), "%d people live in %s" % [folk.size(), HOUSE])
	var why0: Array = (lv.session.deeds.update_town_pressure().get("reasons", []) as Array).duplicate()
	m.set_burning(town, HOUSE, 90, "player", tm.tick())
	m.burnt_out(town, HOUSE, tm.tick(), lv.local_slot)
	var beds1 := _beds()
	var moved := 0
	for k: String in beds0:
		moved += int(beds0[k] != beds1[k])
	_ok("BH2", folk.all(func(a: Variant) -> bool: return r.lodging_of(a) == ValleyResidents.LODGING and _door_of(a, 2 * 60).distance_to(r.places.home(ValleyResidents.LODGING)["door"]) < 0.5) and moved == folk.size(),
		"all %d sleep at the tavern, nobody else moved (%d)" % [folk.size(), moved])
	var why1: Array = (lv.session.deeds.update_town_pressure().get("reasons", []) as Array).duplicate()
	(m.house(town, HOUSE) as Dictionary)["state"] = "scaffold"
	var hands: Array = folk.filter(func(a: Variant) -> bool: return String(r.plan_of(a, 12 * 60, false).activity) == ValleyResidents.RAISING)
	var at_it := true
	for a: Variant in hands:
		r._begin(a, r.plan_of(a, 12 * 60, false), true)
		var h: Dictionary = r.places.home(HOUSE)
		var to: Vector2 = (h["door"] as Vector2) - Vector2(a.pos.x, a.pos.z)
		at_it = at_it and to.length() < 5.0 and Vector2(sin(a.yaw), cos(a.yaw)).dot(-(h["out"] as Vector2)) > 0.9 and a.pose_kind == &"hammer"
	_ok("BH3", hands.size() == ValleyResidents.RAISING_HANDS and at_it and folk.all(func(a: Variant) -> bool: return String(r.plan_of(a, 23 * 60, false).activity) != ValleyResidents.RAISING and r.lodging_of(a) == ValleyResidents.LODGING),
		"%d of them hammer at their own house at noon, and still lodge at the tavern" % hands.size())
	var hh: Dictionary = r.places.home(HOUSE)
	var by: Vector2 = (hh["door"] as Vector2) + (hh["out"] as Vector2) * 1.2 + (hh["side"] as Vector2) * 2.5
	var foot := r.places.ground(by)
	var top := foot + Vector3(-hh["out"].x, 0.0, -hh["out"].y) * 0.6 + Vector3(0.0, 2.1, 0.0)
	r.house_ladder = func(home: String) -> Dictionary: return {foot = foot, top = top} if home == HOUSE else {}
	var w: Variant = hands[0]
	r._begin(w, r.plan_of(w, 12 * 60, false), true)
	for i in 300:
		r._tick_agent(w, 1.0 / 60.0)
	var on_top: float = w.pos.distance_to(top)
	r._begin(w, r.plan_of(w, 20 * 60, false), false)
	r._tick_agent(w, 1.0 / 60.0)
	var not_at_once: float = w.pos.y - foot.y
	var flew := 0.0
	for i in 420:
		var was: Vector3 = w.pos
		r._tick_agent(w, 1.0 / 60.0)
		if was.y - r.places.ground(Vector2(was.x, was.z)).y > 0.3:       # in the air he only goes down, he does not walk off
			flew = maxf(flew, Vector2(w.pos.x - foot.x, w.pos.z - foot.z).length())
	_ok("BH7", on_top < 0.05 and not_at_once > 1.5 and flew < 0.75 and w.climb <= 0.0 and w.pos.distance_to(foot) > 0.5 and absf(w.pos.y - r.places.ground(Vector2(w.pos.x, w.pos.z)).y) < 0.05,
		"the first of them works on the planks (%.2f m from the spot), climbs down before he goes, and never walks on air (%.2f m)" % [on_top, flew])
	r._begin(w, r.plan_of(w, 12 * 60, false), true)
	for i in 300:
		r._tick_agent(w, 1.0 / 60.0)
	var high: float = w.pos.y - foot.y
	r.house_ladder = Callable()                  # the scaffold is taken down with him on it
	r._begin(w, r.plan_of(w, 20 * 60, false), false)
	r._tick_agent(w, 1.0 / 60.0)
	_ok("BH8", high > 1.5 and absf(w.pos.y - foot.y) < 0.05, "the scaffold gone he stands below at once, not in the air (%.2f m up before, %.2f after)" % [high, w.pos.y - foot.y])
	var keep: Callable = r.house_state
	r.house_state = Callable()
	_ok("BH6", folk.all(func(a: Variant) -> bool: return r.lodging_of(a) == HOUSE), "planted: without the record they would sleep in the ruin")
	r.house_state = keep
	(m.towns[town].houses as Dictionary).erase(HOUSE)
	m.changed.emit(town, HOUSE, &"")
	_ok("BH4", _beds() == beds0 and folk.all(func(a: Variant) -> bool: return String(r.plan_of(a, 12 * 60, false).activity) != ValleyResidents.RAISING), "whole again: every bed as before")
	_ok("BH5", not why0.has("ruins") and why1.has("ruins"), "what weighs on the town: %s before, %s with the ruin" % [str(why0), str(why1)])
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)


func _beds() -> Dictionary:
	var out := {}
	for a: Variant in r.agents:
		out[String(a.key)] = r.lodging_of(a)
	return out


## The door he goes in by at `minute` of the night.
func _door_of(a: Variant, minute: int) -> Vector2:
	r._begin(a, r.plan_of(a, minute, false), true)
	return Vector2(a.pos.x, a.pos.z)

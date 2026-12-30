extends SceneTree
## Cloud PR gate: the square's own things, by the player's hands, from New Journey by its buttons, on the world's first seed.
##   SW01 every thing and everyone of the kit is reached on foot from the square, offers itself, and E opens what it says
##   SW02 the one who minds the custom takes him into it: the purse, the journal and the words after
##   SW03 a quick save and load keep it; the same day he is not asked again
##   SW04 (a land of holes) he goes below by the arch and up again: the knot is his to undo, and is undone
##   SW05 the walking lines stay open: from the south road to the fountain, the well, the Flagon and the notice board by held keys
##   SW07 (a hungry land) beaten down after dark he is told what he owes, the fire's own prompt says it, and without a copper he
##        fetches a log by daylight: an hour goes by, he owes one less, and his purse is what it was; the next is laid for money
##   SW06 0 SCRIPT ERROR
##   godot --headless --path game --script res://tests/pr/test_town_sights_walk.gd [-- --preset=dark_age] [--planted]
##   (exit = failures; The Wide Country without --preset)   --planted: the world's facts choose no kit (SW01 to SW04 must fail)

const U := preload("res://people/tests/t_util.gd")
const SP := preload("res://tests/stories/story_play_lib.gd")

var u: Object
var p: Variant
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	var preset := _world()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--preset="):
			preset = a.trim_prefix("--preset=")
	u = U.new("town_sights_walk " + preset)
	p = SP.new(self, "sights_" + preset)
	if "--planted" in OS.get_cmdline_user_args():
		TownSights.doc()["kits"] = []
	if not await p.boot(maxi(1, FirstSeeds.seed_for(preset)), "", KEY_1, true, preset):
		u.check(false, "SW00 New Journey by its buttons", preset)
		quit(u.finish())
		return
	v = p.v
	await p.idle(2.0)
	await p.close_all()
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set_hour(11.0, true)
	await p.idle(1.0)
	var rec := TownSights.record(v.session, v.local_slot)
	var things: Array = ValleyTownSights.things(v)
	var bad: Array = []
	for t: Dictionary in things:
		var r := await _to(t)
		if not bool(r["ok"]):
			bad.append([t["id"], r])
	u.check(things.size() >= 3 and bad.is_empty(), "SW01 %s: each is reached, offers itself and speaks" % rec["kit"], [things.size(), bad])
	if not things.is_empty():
		await _part(rec)
	if not TownSights.debt_terms(rec).is_empty() or preset == "dark_age":
		await _debt()
	await _lines()
	u.check(p.trap.count == 0, "SW06 0 SCRIPT ERROR", p.trap.lines)
	await p.finish()
	quit(u.finish())


## To it by keys, E, and its card is open: {ok, prompt, words}.
func _to(t: Dictionary, leave := true) -> Dictionary:
	var at := Vector3((t["pos"] as Vector3).x, p.pos().y, (t["pos"] as Vector3).z)
	var want := TownSights.say(String(t["row"]["prompt"]), TownSights.args_of(v.session, v.local_slot))
	await p.close_all()
	var left: float = await p.go(at, float(t["reach"]) - 0.7)
	for k in 6:
		p.look_at(at)
		await p.frames(6)
		if p.prompt() == want or p.prompt().contains(want.trim_prefix("[@interact] ")):
			break
		await p.walk_keys(at + Vector3(sin(TAU * k / 6.0), 0.0, cos(TAU * k / 6.0)) * 1.7, 0.4, 3.0)
	var pr: String = p.prompt()
	await p.key(KEY_E)
	await p.frames(8)
	var words := String(p.card_spec().get("body", "")) if p.card_open() else ""
	var title := TownSights.say(String(t["row"]["title"]), TownSights.args_of(v.session, v.local_slot))
	var ok: bool = pr.contains(want.trim_prefix("[@interact] ")) and p.card_open() and String(p.card_spec().get("title", "")) == title and words != ""
	p.step("E before %s (%.1f m)" % [t["id"], left], "%s | %s" % [pr, words])
	if leave:
		await p.press_card("close")
		await p.close_all()
	return {"ok": ok, "prompt": pr, "left": snappedf(left, 0.1), "words": words}


func _debt() -> void:
	await p.close_all()
	var rec := TownSights.record(v.session, v.local_slot)
	rec["day"] = -1                                        # (his log of today, laid above, is not the one he owes)
	TownSights.he_fell(v.session, v.local_slot, 22.0)
	await p.idle(3.0)
	var told := bool(rec.get("logs_said", false))
	var said := ValleyTownSights.of(v).last_text if ValleyTownSights.of(v) != null else ""
	var who: Dictionary = ValleyTownSights.things(v).filter(func(t: Dictionary) -> bool: return String(t["id"]) == "fire")[0]
	var purse: int = p.purse()
	var before := WildEncounters.hour_of(v)
	await p.go(Vector3((who["pos"] as Vector3).x, p.pos().y, (who["pos"] as Vector3).z), float(who["reach"]) - 0.7)
	p.look_at(who["pos"])
	await p.frames(6)
	var pr: String = p.prompt()
	await p.key(KEY_E)
	await p.frames(8)
	var ids: Array = Array(p.card_ids())
	await p.press_card("owe_fetch")
	await p.idle(4.0)
	var words: String = String(p.card_spec().get("body", "")) if p.card_open() else ""
	var went := WildEncounters.hour_of(v) - before
	await p.close_all()
	var left := TownSights.owes(TownSights.record(v.session, v.local_slot))
	var same: bool = p.purse() == purse
	TownSights.record(v.session, v.local_slot)["day"] = -1        # the next evening
	await p.key(KEY_E)
	await p.frames(8)
	await p.press_card("owe_buy")
	await p.frames(8)
	var paid: int = purse - p.purse()
	await p.close_all()
	u.check(told and said.contains("three evenings running") and pr.contains("you owe it three logs") and "owe_buy" in ids and "owe_fetch" in ids and "owe_all" in ids and not ("log" in ids)
		and words.contains("bend") and went >= 0.95 and went < 2.0 and left == 2 and same and paid == 6 and TownSights.owes(TownSights.record(v.session, v.local_slot)) == 1,
		"SW07 what he owes the fire is said, and can be paid without a copper", [told, said, pr, ids, words, went, left, same, paid])


func _part(rec: Dictionary) -> void:
	var who: Dictionary = ValleyTownSights.things(v).filter(func(t: Dictionary) -> bool: return bool(t["row"].get("custom", false)))[-1]
	var c := TownSights.custom(rec)
	var first: Dictionary = c["choices"][0]
	var purse: int = p.purse()
	await _to(who, false)
	var ids: PackedStringArray = p.card_ids()
	await p.press_card(String(first["id"]))
	await p.frames(6)
	var after := String(p.card_spec().get("body", ""))
	await p.press_card("close")
	await p.close_all()
	var wrote := String(TownSights.say(first.get("journal", ""), TownSights.args_of(v.session, v.local_slot)))
	var kept: bool = wrote == "" or str(v.session.surfaces.player_state(v.local_slot)).contains(wrote.left(24))
	var spent: int = purse - p.purse()
	u.check(String(first["id"]) in ids and after != "" and int(rec["times"]) == 1 and (spent == int(first.get("cost", 0)) or first.has("guess") and spent in [1, -2]) and kept,
		"SW02 he takes part: %s" % first["id"], [ids, after, spent, kept])
	var loaded: bool = await p.quick_save_load()
	v = p.v
	await p.idle(1.5)
	var again := TownSights.record(v.session, v.local_slot)
	var back := await _to(ValleyTownSights.things(v)[-1] if ValleyTownSights.things(v).size() > 0 else who, false)
	ids = p.card_ids()
	await p.press_card("close")
	await p.close_all()
	u.check(loaded and not is_same(again, rec) and _same(again, rec) and not String(first["id"]) in ids, "SW03 a save and a load keep it, and today he is not asked again", [again, rec, ids, back])
	if String(c["rhythm"]) == "below":
		await _below(who)


## The same record, but for how often he has read what.
static func _same(a: Dictionary, b: Dictionary) -> bool:
	var x := a.duplicate()
	var y := b.duplicate()
	x.erase("read")
	y.erase("read")
	return x == y


func _below(who: Dictionary) -> void:
	var w := v.world
	var arch := w.barrow_pos + w.barrow_out() * 1.5
	var left: float = await p.go(w.barrow_pos + w.barrow_out() * 8.0, 2.0)
	if left > 6.0:
		await p.seek(w.barrow_pos + w.barrow_out() * 8.0, 2.0, 60.0)
	await p.walk_keys(arch, 0.8, 12.0)
	await p.key(KEY_E)
	await p.idle(2.5)
	var below := v._in_dungeon
	var from := v.world.dungeon_entrance_world()
	await p.walk_keys(from, 0.8, 8.0)
	p.look_at(from)
	await p.frames(4)
	await p.key(KEY_E)
	await p.idle(2.0)
	var up := not v._in_dungeon
	var rec := TownSights.record(v.session, v.local_slot)
	await _to(who, false)
	var ids: PackedStringArray = p.card_ids()
	await p.press_card("undo")
	await p.frames(6)
	var after := String(p.card_spec().get("body", ""))
	await p.press_card("close")
	await p.close_all()
	u.check(below and up and "undo" in ids and after != "" and not bool(rec["tied"]), "SW04 below by the arch, home again, and the knot undone", [below, up, ids, after, rec])


func _lines() -> void:
	var slow: Array = []
	for r: Array in [[Vector3(4.9, 0, 15.6), Vector3(0.5, 0, -2.6)], [Vector3(0.5, 0, -2.6), Vector3(-8.5, 0, 9.4)], [Vector3(-11.4, 0, 3.0), Vector3(-11.4, 0, -13.0)], [Vector3(-11.4, 0, -13.0), Vector3(6.5, 0, -20.8)],
			[Vector3(6.5, 0, -20.8), Vector3(7.0, 0, -8.0)], [Vector3(7.0, 0, -8.0), Vector3(3.0, 0, 3.6)], [Vector3(3.0, 0, 3.6), Vector3(15.6, 0, 11.2)]]:
		await p.go(r[0], 1.0)
		var left: float = await p.walk_keys(r[1], 1.2, 20.0)
		if left > 1.6:
			slow.append([r, snappedf(left, 0.1)])
	u.check(slow.is_empty(), "SW05 the walking lines stay open", slow)


## The world this run is of (test_town_sights_walk_dark.gd says another).
func _world() -> String:
	return "daggerfall_classic"

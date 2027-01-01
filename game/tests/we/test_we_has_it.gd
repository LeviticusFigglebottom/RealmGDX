extends SceneTree
## Cloud WE: no word speaks of a thing he does not have (QA's AUDIT_16, section 3: "Your horse ... is stiff with cold" to a man on foot), from
## New Journey with the country on.
##   HI1  beside the stable, where the mare for sale stands, he has no horse: nothing is said of one, neither on the wait card nor after the hours
##   HI1p planted: with the one for sale counted as his, as it was, both speak of her
##   HI2  she is his: the card and the hours speak of her; in her stall she stands dry
##   HI3  by night, asleep near her: she wakes him only when she is his
##   HI4  the first dark out in the country: no door is barred behind him and no town's lamps are lit; by the houses there are; HI4p planted
##   HI5  the words: whoever writes "your horse", "your hound" ... says here who asks first whether he has one; HI5p planted
##   HI6  whatever the town tells of the night, a hanging, a burial, a taken deer and the weather's meetings has its short line for the journal: whole, about 45 letters
## godot --headless --fixed-fps 60 --path game --script res://tests/we/test_we_has_it.gd

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")
## file -> who sees to it that he has one
const ASKED := {
	"ai/mount_gear.json": "the stable's card for his own horse; a charge is ridden",
	"ai/night_waking.json": "ValleyWaking.horse_near and hound_near",
	"ai/valley_weave.json": "ValleyWeave: a war saddle on his horse",
	"input/actions.json": "the key's own explanation",
	"ui/codex_words.json": "the book on horses, to any reader",
	"surfacing/wild_places.json": "\"a horse of yours\": whoever has one",
	"progression/skill_trees/riding.json": "the riding skill's own page",
	"themes/fantasy/progression/skill_trees/riding.json": "the riding skill's own page",
	"surfacing/road_weather.json": "the cart in the mud asks for him in the saddle (RoadWeather, need `mounted`)",
	"surfacing/moments/hanging_tree.json": "of a man who holds horses, and will hold nobody's",
	"themes/fantasy/realm/horses.json": "a theft of his horse; Maud's warning after a sign at his",
	"themes/fantasy/realm/weather_words.json": "ValleyShelter._horse; the _ride lines in the saddle only",
	"themes/fantasy/dialogue/world.json": "\"If your horse is tired\"",
	"themes/fantasy/towns/kinds/arena.json": "he rides the course",
}
var checks := 0
var fails := 0
var p: Variant = null
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(700)])


func _run() -> void:
	_words()
	_shorts()
	p = QP.new(self, "we_has_it")
	var ok: bool = await p.boot(false, "old_empire", 5, {"travel.encounter_rate": 0.0})
	v = p.v if ok else null
	if v == null or v.world == null or v.world.region == null:
		_gate("HI0", false, "New Journey boots with the country on")
	else:
		await _horse()
		await _dark()
	print("HAS IT: %d checks, %d failed" % [checks, fails])
	await p.finish()
	quit(1 if fails > 0 else 0)


## Two hours foul, as the wait key's card tells of them and as they end: what is said of a horse in each.
func _foul(sh: ValleyShelter) -> Array:
	v.set_live_weather("storm")
	sh._age = INF
	var card := sh.card_rows(v, ValleyOrientation.visible_minute(v))
	var n := sh.said.size()
	sh.after_hours(v, sh.before_hours(v, 120))
	return [str(card).contains("horse") or (card.get("facts", []) as Array).any(func(f: Dictionary) -> bool: return String(f["k"]) == ValleyShelter.word("fact_horse")), sh.said.slice(n).any(func(t: String) -> bool: return t == ValleyShelter.word("horse_stiff")), str(card)]


func _horse() -> void:
	var vm := ValleyMounts.of(v)
	var slot := int(v.local_slot)
	var hb := vm.body(slot)
	var open := LJ.ground(v, vm.stable_anchor() + Vector3(14.0, 0.0, 14.0))
	LJ.stand(v, open, vm.stable_anchor())
	await p.frames(60)
	await p.set_down()
	var me := v.player_actor.global_position
	hb.place(LJ.ground(v, me + Vector3(3.0, 0.0, 0.0)), 0.0)       # HARNESS: the one for sale, out of her stall beside him
	hb.mode = &"idle"
	var sh := ValleyShelter.of(v)
	var wk := ValleyWaking.of(v)
	_gate("HI1", vm.owned.get(slot, {}).is_empty() and hb.global_position.distance_to(me) < 15.0, "he has no horse, and the one for sale stands by him", "%.1f m" % hb.global_position.distance_to(me))
	var r := _foul(sh)
	_gate("HI1", not bool(r[0]) and not bool(r[1]) and String(r[2]).contains(ValleyShelter.word("body_open")), "nothing is said of a horse", r)
	_gate("HI3", wk != null and not wk.horse_near(slot), "nor does one wake him")
	sh.planted = "any_horse"
	r = _foul(sh)
	_gate("HI1p", bool(r[0]) and bool(r[1]), "planted: as it was, both speak of her", r)
	sh.planted = ""
	vm.grant_horse(slot, "bramble", "test")
	hb.place(LJ.ground(v, me + Vector3(3.0, 0.0, 0.0)), 0.0)
	hb.mode = &"idle"
	r = _foul(sh)
	_gate("HI2", bool(r[0]) and bool(r[1]) and String(r[2]).contains(ValleyShelter.word("body_open_horse")), "she is his: both speak of her", r)
	_gate("HI3", wk != null and wk.horse_near(slot), "and she would wake him")
	hb.mode = &"stabled"
	r = _foul(sh)
	_gate("HI2", bool(r[0]) and not bool(r[1]) and String(r[2]).contains(ValleyShelter.word("horse_dry")), "in her stall she stands dry", r)
	hb.mode = &"idle"
	(vm.owned[slot] as Dictionary).erase("bramble")
	hb.visible = true


func _dark() -> void:
	var said: Array[String] = []
	var hook := v.hud.shown_hook
	v.hud.shown_hook = func(t: String) -> void:
		said.append(t)
		if hook.is_valid():
			hook.call(t)
	var hn := HungryNight.of(v)
	var far := Vector3.INF
	var by := Vector3.INF
	for i in 600:
		var q := Vector3(cos(i * 2.4), 0.0, sin(i * 2.4)) * (90.0 + i)
		var t := WildEncounters.town_at(v, q)
		if bool(t["in_town"]) or not v.world.is_walkable(LJ.ground(v, q)):
			continue
		if not by.is_finite() and float(t["town_m"]) < HungryNight.HOUSES_M - 10.0:
			by = q
		if not far.is_finite() and float(t["town_m"]) > 200.0:
			far = q
	for row: Array in [["HI4", far, false, false], ["HI4", by, false, true], ["HI4p", far, true, true]]:
		if not (row[1] as Vector3).is_finite():
			_gate(row[0], false, "a spot")
			continue
		HungryNight.planted_anywhere = bool(row[2])
		(WildEncounterLog.of(v.session).slot(v.local_slot) as Dictionary).erase("night")
		ValleyOrientation.pass_minutes(v, int(fposmod(12.0 - WildEncounters.hour_of(v), 24.0) * 60.0))
		LJ.stand(v, LJ.ground(v, row[1]))
		v.set_live_weather("clear")
		await p.frames(30)
		await p.set_down()
		(WildEncounterLog.of(v.session).slot(v.local_slot) as Dictionary).erase("night")
		said.clear()
		ValleyOrientation.pass_minutes(v, int(fposmod(22.0 - WildEncounters.hour_of(v), 24.0) * 60.0))
		for _i in 900:
			if said.any(func(t: String) -> bool: return t.contains("Mind the wood") or t.contains("old saying")):
				break
			await physics_frame
		var door := said.any(func(t: String) -> bool: return t.contains("a door is barred"))
		var old := said.any(func(t: String) -> bool: return t.contains("old saying"))
		_gate(row[0], door == bool(row[3]) and old != door, "the first dark %s" % ("with houses by" if row[1] == by else "out in the country"), [hn.wood_on, said])
	HungryNight.planted_anywhere = false


func _words() -> void:
	var re := RegEx.create_from_string("(?i)\\byour (own )?(horse|mare|mule|hound|dog)\\b")
	var found := {}
	_sweep(DataRoot.dir(), "", re, found)
	var bare := found.keys().filter(func(f: String) -> bool: return not ASKED.has(f))
	_gate("HI5", found.size() >= 5 and bare.is_empty(), "every file that says \"your horse\" or \"your hound\" has somebody who asks first", bare.map(func(f: String) -> String: return "%s: %s" % [f, found[f]]))
	_gate("HI5p", re.search("You got off your horse for the stone man.") != null, "planted: a line of the kind that was wrong is seen")


func _shorts() -> void:
	var bad: Array = []
	var n := 0
	for k: String in HungryNight.doc()["kinds"]:
		for how: String in ["fought", "seen"]:
			n += 1
			if not _short_ok(HungryNight._kw(k, "short_" + how)):
				bad.append("%s %s" % [k, how])
	var w: Dictionary = WaysideModel.doc()["words"]
	for key: String in ["short_hanging", "short_funeral"]:
		n += 1
		if not _short_ok(String(w.get(key, ""))):
			bad.append(key)
	n += 1
	if not _short_ok(String((ThemeData.table(ValleyHuntingLaw.WORDS)["lines"] as Dictionary).get("found_short", ""))):
		bad.append("found_short")
	var rows: Array = []
	_rumours(DataRoot.load_json("surfacing/road_weather.json"), rows)
	for r: Array in rows:
		n += 1
		if not _short_ok(String(r[1])):
			bad.append(r)
	_gate("HI6", n >= 27 and bad.is_empty(), "every one of these rumours has its short line", bad)
	_gate("HI6p", not _short_ok("") and not _short_ok("Somebody killed a bear by the road, by night. I would like to see that somebody."), "planted: none, and one too long, are seen")


## Every rumour below `x` with the short line beside it: [text, short].
static func _rumours(x: Variant, out: Array) -> void:
	if x is Dictionary:
		for row: Array in [["rumour", "short"], ["rumour_seen", "short_seen"]]:
			if (x as Dictionary).has(row[0]):
				out.append([x[row[0]], String((x as Dictionary).get(row[1], ""))])
		for y: Variant in (x as Dictionary).values():
			_rumours(y, out)
	elif x is Array:
		for y: Variant in x:
			_rumours(y, out)


static func _short_ok(t: String) -> bool:
	return t.length() > 8 and t.length() <= 48 and t.ends_with(".") and not t.ends_with("..")


func _sweep(root: String, sub: String, re: RegEx, found: Dictionary) -> void:
	for d: String in DirAccess.get_directories_at(root.path_join(sub)):
		if d not in ["prehistoric", "tests"]:
			_sweep(root, sub.path_join(d), re, found)
	for f: String in DirAccess.get_files_at(root.path_join(sub)):
		if f.ends_with(".json"):
			_strings(JSON.parse_string(FileAccess.get_file_as_string(root.path_join(sub).path_join(f))), sub.path_join(f), re, found)


func _strings(x: Variant, f: String, re: RegEx, found: Dictionary) -> void:
	if x is Dictionary:
		for k: Variant in x:
			if String(k) not in ["doc", "_doc", "notes", "note", "comment", "example"]:
				_strings(x[k], f, re, found)
	elif x is Array:
		for y: Variant in x:
			_strings(y, f, re, found)
	elif x is String and re.search(x) != null:
		found[f] = String(x).left(120)

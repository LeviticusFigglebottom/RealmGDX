extends SceneTree
## Cloud P part 1 in the walked valley: a real Chronicle fire in Belorgard (debug_ignite, as test_valley_town_crisis)
## is named by its people. Each check carries a planted fault it must catch.
##   TV1 a quiet start: the town's story is empty or only plenty, the notice board posts nothing about the town
##   TV2 the fire: within a day the story holds fire or ruins "here", the board posts it, with the town's real name
##   TV3 passers-by bark about it (ValleyDeeds.town_bark, the residents' caption hook), every bark short enough for
##       the caption strip (planted: a max of 8 characters yields nothing)
##   TV4 a resident's greeting names the trouble, and "How are things here?" is on the menu
##   TV5 the player fought the fire (an Extinguish deed with witnesses): a witness remarks on it
##   TV6 thirty days on the ruins still stand and are still talked of; by day 150 the ruins are "over" or gone and
##       the board has posted the turn
##   TV7 a quiet run never barks about a trouble (only quiet talk or its good times), and once the good times have
##       lasted (TownStory.SETTLED_DAYS) its barks are the quiet talk again
##   TV8 same seed, same fire: the same story (deterministic)
##   godot --headless --path game --script res://scenes/valley/tests/test_valley_town_voices.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const E := preload("res://people/people_enums.gd")
const Story := preload("res://people/town_story.gd")
const SEED := 42
const KEYS := ["marta_quillfeather", "orin_forge", "maelis_coin", "vela_loom", "dain_copper", "wendel_marsh", "harl_tenpenny",
	"odile_vane", "torwald_reed", "garren_pike", "lyra_fenwick", "rowan_ash", "edyth_barrow"]


func _initialize() -> void:
	_go.call_deferred()


static func _town_procs(s: ValleySession) -> Array:
	return (s.quest_board.proclamations as Array).filter(func(p): return String(p.get("source", "")) == "town")


## Every town bark the residents would say over `n` hours (one try per resident per 10 minutes).
static func _barks(dl: ValleyDeeds, hours: int, max_chars: int = 36) -> Array:
	var out: Array = []
	for h in hours:
		for m in 6:
			for k: String in KEYS:
				var t := dl.town_bark_line(0, k, max_chars)
				if not t.is_empty():
					out.append([String(t.symbol), String(t.text)])
			dl.advance_minutes(10)
	return out


func _run(fire: bool) -> Dictionary:
	var s := ValleySession.new()
	var boot := s.boot({"seed": SEED, "player_slots": [0], "config_overrides": {"politics.model": "living", "economy.model": "living"}})
	if not bool(boot.get("ok", false)):
		return {"ok": false, "error": String(boot.get("error", "boot failed"))}
	var dl: ValleyDeeds = s.deeds
	var pid := dl.join_slot(0, "Wynn Ashby", "a red hood and muddy boots")
	dl.advance_to_hour(9)
	var out := {"ok": true, "s": s, "dl": dl, "pid": pid,
		"start_story": Story.matters(dl.store.town_story, int(dl.store.tick)).map(func(m): return [m.reason, m.stage]),
		"start_procs": _town_procs(s).size()}
	if fire:
		s.chronicle.call(&"debug_ignite", s.active_settlement_id, 255, 0)
	dl.advance_minutes(24 * 60)
	out["day1_story"] = Story.matters(dl.store.town_story, int(dl.store.tick)).map(func(m): return [m.reason, m.stage])
	out["day1_procs"] = _town_procs(s).duplicate(true)
	out["barks"] = _barks(dl, 6)
	return out


func _go() -> void:
	var u = U.new("valley_town_voices")
	var q := _run(false)
	var f := _run(true)
	if not bool(q.get("ok", false)) or not bool(f.get("ok", false)):
		u.check(false, "the valley session boots", str(q.get("error", "")) + str(f.get("error", "")))
		quit(u.finish())
		return
	var qs: Array = q.start_story
	var hard_posts := (q.day1_procs as Array).filter(func(p): return String(p.get("reason", "")) in Story.HARD or String(p.get("reason", "")) == "ruins")
	u.check(qs.all(func(m): return String(m[0]) in ["plenty", "want"]) and hard_posts.is_empty(),
		"TV1 a quiet start has no trouble in its story and no trouble on the board", [qs, hard_posts])
	var fs: Array = f.day1_story
	var here := fs.filter(func(m): return String(m[0]) in ["fire", "ruins"] and String(m[1]) == "here")
	u.check(not here.is_empty(), "TV2 within a day the fire or its ruins are 'here' in the town's story", fs)
	var fp: Array = f.day1_procs
	var name := String((f.dl as ValleyDeeds).store.town_names.get("settlement", ""))
	var fire_posts := fp.filter(func(p): return String(p.get("reason", "")) in ["fire", "ruins"])
	u.check(not fire_posts.is_empty() and name != "", "TV2 the notice board posts the fire", fp.map(func(p): return [p.title, p.text]))
	u.check((q.day1_procs as Array).filter(func(p): return String(p.get("reason", "")) in ["fire", "ruins"]).is_empty(),
		"TV2 planted: the quiet run's board posts no fire", q.day1_procs)
	# TV3
	var dl: ValleyDeeds = f.dl
	var fb: Array = f.barks
	var about := fb.filter(func(b): return String(b[0]).begins_with("town.bark.fire.") or String(b[0]).begins_with("town.bark.ruins."))
	var too_long := fb.filter(func(b): return String(b[1]).length() > 36)
	var texts := fb.map(func(b): return String(b[1]))
	var repeats := 0
	for i in texts.size():
		if texts.slice(maxi(0, i - 16), i).has(texts[i]):
			repeats += 1
	u.check(about.size() >= 5, "TV3 passers-by bark about the fire (%d of %d barks in 6 hours)" % [about.size(), fb.size()], about.slice(0, 6))
	u.check(too_long.is_empty(), "TV3 every bark fits the caption strip", too_long)
	u.check(repeats == 0, "TV3 no bark comes back within the last sixteen", repeats)
	var short := 0
	for k: String in KEYS:
		if dl.town_bark(0, k, 7) != "":
			short += 1
	u.check(short == 0, "TV3 planted: with room for 7 characters nothing is said", short)
	# TV4
	var npc := dl.person_by_key("vela_loom")
	var o: Dictionary = dl.dialogue.choose(int(f.pid), npc, "open")
	var tl := (o.lines as Array).filter(func(l): return String(l.kind) == "town")
	u.check(tl.size() == 1, "TV4 a resident's greeting names the trouble", o.lines)
	u.check((o.menu as Array).any(func(m): return String(m.id) == "topic:town"), "TV4 'How are things here?' is on the menu")
	dl.dialogue.choose(int(f.pid), npc, "farewell")
	# TV5: the player fights the fire in front of Orin
	var orin := dl.person_by_key("orin_forge")
	var obs := [{"id": orin, "key": "orin_forge", "pos": Vector3(1, 1.55, 0), "facing": Vector3(-1, 0, 0), "awake": true}]
	dl.record(0, &"Extinguish", {"pos": Vector3.ZERO, "observers": obs, "place_key": "market"})
	var heard := ""
	for k in 8:
		var d: Dictionary = load("res://dialogue/town_talk.gd").deed_line(dl.store, dl.dialogue.grammar, orin, int(f.pid),
			{"reason": "fire", "stage": "easing"}, 31 + k)
		if String(d.get("deed", "")) == "fought_fire":
			heard = String(d.text)
			break
	u.check(heard != "", "TV5 a witness remarks that the player fought the fire", heard)
	# TV6
	var s: ValleySession = f.s
	var posted := {}      # every town posting seen, day by day (the board keeps only its newest few)
	for d in range(2, 31):
		dl.advance_minutes(24 * 60)
		for p: Dictionary in _town_procs(s):
			posted[String(p.quest_id)] = [String(p.reason), String(p.stage)]
	var d30 := Story.matters(dl.store.town_story, int(dl.store.tick)).map(func(m): return [m.reason, m.stage])
	u.check(d30.any(func(m): return String(m[0]) == "ruins" and String(m[1]) == "here"), "TV6 thirty days on the ruins are still here", d30)
	for d in range(31, 151):
		dl.advance_minutes(24 * 60)
		for p: Dictionary in _town_procs(s):
			posted[String(p.quest_id)] = [String(p.reason), String(p.stage)]
	var d150 := Story.matters(dl.store.town_story, int(dl.store.tick)).map(func(m): return [m.reason, m.stage])
	var ruins_now := Story.stage_of(dl.store.town_story, "ruins")
	var turned := posted.values().filter(func(p): return String(p[0]) == "ruins" and String(p[1]) in ["easing", "over"])
	u.check(ruins_now in ["", "over", "easing"] and ruins_now != "here", "TV6 by day 150 the ruins are rebuilt (stage '%s')" % ruins_now, d150)
	u.check(turned.size() >= 2, "TV6 the board posted the turn: the rebuilding easing, then over", posted.values())
	# TV7
	var qb: Array = q.barks
	var ok_syms := ["town.bark.quiet", "town.bark.plenty.here", "town.bark.plenty.easing", "town.bark.want.here", "town.bark.want.easing"]
	var q_trouble := qb.filter(func(b): return not (String(b[0]) in ok_syms))
	u.check(q_trouble.is_empty() and not qb.is_empty(), "TV7 a quiet run barks only of quiet or plenty", [q_trouble.slice(0, 4), qb.slice(0, 4)])
	var qdl: ValleyDeeds = q.dl
	for d in 12:
		qdl.advance_minutes(24 * 60)
	var later: Array = _barks(qdl, 3)
	u.check(not later.is_empty() and later.all(func(b): return String(b[0]) == "town.bark.quiet"),
		"TV7 twelve days of good times on, the town is back to its quiet talk", later.slice(0, 6))
	var raw: Array = []
	for k in 20:
		raw.append(String(load("res://dialogue/town_talk.gd").line(qdl.store, qdl.dialogue.grammar, qdl.person_by_key("vela_loom"), 0, "bark", 50 + k, null, {}, 36).get("text", "")))
	var raw_rep := 0
	for i in raw.size():
		if raw.slice(maxi(0, i - 16), i).has(raw[i]):
			raw_rep += 1
	u.check(raw_rep > 0, "TV3 planted: without the ring, twenty quiet barks repeat", raw_rep)
	# TV8
	var f2 := _run(true)
	u.check(str(f2.day1_story) == str(f.day1_story) and str(f2.barks) == str(f.barks), "TV8 the same fire gives the same story and barks")
	quit(u.finish())


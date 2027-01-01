extends SceneTree
## Cloud MQ play, PL: one great line played as a player plays it, from New Journey to an ending, and a week and more in the
## same journey, by keys and clicks only (story_play_lib.gd: every target is read off the screen, walking by held keys, E, the
## cards' buttons pressed). Asked for at the Flagon: he walks in and asks Marta "Anyone need a hand?", and again, until the
## matter he is after is on his map. Autosaves stay on, as they are by default.
## Not run by itself: test_story_play_<line>.gd extends it and says which ways through it there are (`paths`): the first is
## the one it plays; another by `-- path=<name>`, or by a script of its own (test_story_play_<line>_2.gd, for the CI's list).
##   P0  New Journey by its buttons reaches the valley
##   P1  the line's lead is found (asked for at the Flagon, or on the road there) by its pin; he takes it up
##   P2  the line ends in the ending wanted (or one of those the dice may give); the journal settles it
##   P3  every meeting was found from the screen: no moment without a pin and a person's word
##   P4  the save and load in the middle kept the line
##   P5  what the ending did to the world is there a week later (world_check), its price term in the market's prices
##   P6  a week later one of the cast is found by the pin and has a word about it
##   P7  0 SCRIPT ERROR
##   P8  somebody of the town says something of it in his own talk, in the ending's own words
##   P9  what the ending left stands at its place and can be looked at
##   P10 a meeting that is due is named by the goal line (the guided road's errand waits)
##   P11 on no day do all three systems come to him (OneVoice)
##   --planted: the way to the meetings is switched off (ValleyStories.planted_no_way): P1 to P3 must fail

const SP := preload("res://tests/stories/story_play_lib.gd")

var line_id := ""
var experience := ""
var seed_val := 11
var paths: Dictionary = {}         # name -> {want, avoid, endings}
var path := ""
var asked := true                  # its lead has to be asked for (false: it comes of itself on the first evening)
var save_after := 3
var max_iter := 90
var live_days := 8
var last_run: Dictionary = {}      # the run as it stood when the line ended
var checks := 0
var fails := 0


## [ok, words]: what the ending should have left in the world.
func world_check(_p: Object, _run_v: Dictionary) -> Array:
	return [true, ""]


## What has to be so before he looks for it (a short line begins on its own day, not on the first).
func before(_p: Object) -> void:
	pass


## More to check of the way through ([[id, ok, what, detail], ...]).
func path_checks(_stages: Array) -> Array:
	return []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("path="):
			path = a.trim_prefix("path=")
		elif a.begins_with("seed="):
			seed_val = int(a.trim_prefix("seed="))
	if path == "":
		path = String(paths.keys()[0])
	_play.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + str(detail).left(900) + "]") if str(detail) != "" else ""])


## The market's prices as they stand, and what they would be without the stories' term: [{good: bp}, {good: bp}].
func _prices(p: Object) -> Array:
	var s: ValleySession = p.v.session
	var e := StoryEngine.of(s)
	s._sync_market_prices_from_chronicle(s.active_settlement_id)     # the stall keeps the morning's price; both are asked of this minute
	var now: Dictionary = s.surfaces.market.price_mult_bp.duplicate()
	var keep := e.price_bp
	e.price_bp = 0
	s._sync_market_prices_from_chronicle(s.active_settlement_id)
	var plain: Dictionary = s.surfaces.market.price_mult_bp.duplicate()
	e.price_bp = keep
	s._sync_market_prices_from_chronicle(s.active_settlement_id)
	return [now, plain]


## Does the term (`bp`) stand in the price of every good? At either bound a good may hide it (grain after a good harvest costs less
## than the least the stall can show, with the term and without it), but never moves against it; a board of nothing else proves nothing: false.
static func _term_shows(now: Dictionary, plain: Dictionary, bp: int) -> bool:
	var moved := func(g: Variant) -> int: return signi(int(now[g]) - int(plain[g])) * signi(bp)
	var inside := plain.keys().filter(func(g: Variant) -> bool: return int(plain[g]) > ValleySurfaces.MIN_PRICE_MULT_BP and int(plain[g]) < ValleySurfaces.MAX_PRICE_MULT_BP)
	return bp == 0 or not inside.is_empty() and inside.all(func(g: Variant) -> bool: return moved.call(g) == 1) and plain.keys().all(func(g: Variant) -> bool: return moved.call(g) >= 0)


func _play() -> void:
	ValleyStories.planted_no_way = "--planted" in OS.get_cmdline_user_args() or "--planted" in OS.get_cmdline_args()
	var way: Dictionary = paths.get(path, {})
	var wall := Time.get_ticks_msec()
	if way.is_empty():
		_gate("P0", false, "no way through %s called '%s'" % [line_id, path], paths.keys())
		await _end(null)
		return
	var p := SP.new(self, line_id + "_" + path)
	var ok := await p.boot(seed_val, experience)
	_gate("P0", ok, "New Journey by its buttons reaches the valley")
	if not ok:
		await _end(p)
		return
	var title := String(StoryEngine.line(line_id).get("title", ""))
	await before(p)
	var r := await p.play_line(line_id, title, way["want"], way["avoid"], max_iter, save_after, 8 if asked else 0)
	var e := StoryEngine.of(p.v.session)
	var run: Dictionary = e.run_of(p.v.local_slot, line_id)
	var stages: Array = (run.get("history", []) as Array).map(func(h: Array) -> String: return "%s:%s" % [String(h[1]), String(h[2])])
	print("  %s (%s) history: %s" % [line_id, path, str(stages)])
	_gate("P1", not stages.is_empty() and (not asked or int(r.get("asks", 0)) >= 1), "the lead found by its pin and taken up", "asks %d; %s" % [int(r.get("asks", 0)), str(stages)])
	var ending := String(run.get("ending", ""))
	_gate("P2", ending in (way["endings"] as Array) and p.journal_state(line_id) == "completed", "the line ends as it was played, and the journal settles it",
		"ending=%s (of %s) journal=%s" % [ending, str(way["endings"]), p.journal_state(line_id)])
	var lost_due: Array = p.lost.filter(func(x: Dictionary) -> bool: return bool(x["due"]) and not String(x["missing"]).contains("goal line"))
	_gate("P3", lost_due.is_empty(), "every meeting found from the screen", str(lost_due))
	_gate("P4", bool(r.get("saved", false)), "a quick save and load (F5, F9) in the middle, and the line went on", str(r))
	var not_named: Array = p.lost.filter(func(x: Dictionary) -> bool: return String(x["missing"]).contains("is due and"))
	_gate("P10", not stages.is_empty() and not_named.is_empty(), "the goal line names the meeting that is due", str(not_named))
	last_run = run
	for c: Array in path_checks(stages):
		_gate(String(c[0]), bool(c[1]), String(c[2]), c[3])
	var en: Dictionary = (StoryEngine.line(line_id).get("endings", {}) as Dictionary).get(ending, {})
	if en.is_empty():
		await _end(p)
		return
	var vs: ValleyStories = ValleyLife.of(p.v).provider(ValleyStories.NAME)
	print("  effects: %s; seat %s" % [str(vs.applied.slice(-14).map(func(x: Dictionary) -> String: return "%s%s" % [x["do"], "" if bool(x["ok"]) else "(refused)"])), str(vs.last_seat)])
	var mine: Array = vs.marks(p.v).filter(func(m: Dictionary) -> bool: return String(m["line"]) == line_id)
	var lived := await p.live_on(title, mine[0] if not mine.is_empty() else {}, live_days)
	e = StoryEngine.of(p.v.session)
	run = e.run_of(p.v.local_slot, line_id)
	var w := world_check(p, run)
	var term := 0
	for ef: Dictionary in en.get("effects", []):
		term += int(ef.get("by", 0)) if String(ef.get("do", "")) == "price" else 0
	var g := _prices(p)
	_gate("P5", bool(w[0]) and (term == 0 or _term_shows(g[0], g[1], e.price_bp)), "a week later the ending is in the world", "%s; the ending's price term %+d bp, all stories' %+d bp: %s, without them %s" % [w[1], term, e.price_bp, g[0], g[1]])
	_gate("P6", lived["after"] != "", "a week later somebody has a word about it", lived["after"])
	var talk: Array = (lived["said"] as Array).filter(func(l: Dictionary) -> bool: return String(l["kind"]) == "stories")
	var own: Array = (en.get("town", []) as Array).map(func(x: String) -> String: return e.fmt(p.v.local_slot, run, x))
	_gate("P8", talk.any(func(l: Dictionary) -> bool: return String(l["text"]) in own), "the town says something of it", str(talk))
	_gate("P9", String(lived["mark"]).contains(String((en["mark"] as Dictionary)["title"])), "what it left is there to be looked at", lived["mark"])
	var all_days: Array = p.came_days.values()
	_gate("P11", all_days.all(func(d: Array) -> bool: return d.size() < 3), "on no day do all three systems come to him", p.came_days)
	_gate("P7", p.trap.count == 0, "0 SCRIPT ERROR", str(p.trap.lines))
	print("  SONG %s" % lived["song"])
	print("  PLAYED %s (%s): ending %s; %s; steps %d; went along %d times; in-game days %d; keys %s; wall %.0f s; static %.0f MB" % [line_id, path, ending, str(r), p.steps, p.alongs, p.day() - 1,
		str(p.keys_used), (Time.get_ticks_msec() - wall) / 1000.0, OS.get_static_memory_usage() / 1048576.0])
	await _end(p)


func _end(p: Variant) -> void:
	if p != null:
		await p.finish()
	print("STORY PLAY %s %s: %d checks, %d failed" % [line_id.to_upper(), path.to_upper(), checks, fails])
	quit(fails)

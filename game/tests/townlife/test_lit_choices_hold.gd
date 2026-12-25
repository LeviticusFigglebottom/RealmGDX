extends SceneTree
## Cloud CT, S12 (the depth gauge: "lit, and nothing happens after the press"): a choice that will refuse is a shut button
## with its reason. From New Journey, on his own way: every point of Belorgard that answers the interact key is found
## (QA's survey), its card opened, and every lit choice on it, and on the pages it leads to, pressed once. A press that is
## answered with a refusal and changes nothing (clock, purse, pack, skills, journal, standing, health, page) fails, unless
## SPOKEN names it with the reason why the spoken refusal is the better play.
##   LC0  the valley stands and its points are found
##   LC1  planted: the watch's bounty lit by hand, with no deed in the watch's book, is caught; and an answer that is no
##        refusal is not
##   LC2  no lit choice refuses
##   LC3  no row of SPOKEN is stale: each was met and does refuse
##   LC4  most cards were reached, and the run kept within its limit
## What counts as a refusal: the system's own last_result says {ok: false}, or the words given (the card's notice, a toast)
## are a refusal's (NO_WORDS). Presses that changed nothing and refused nothing (an answer, a setting) are printed, not
## judged. Money is given back after each press, and once an hour and a half has gone by the journey is loaded again (F9), so
## that every choice is tried in the same afternoon with the same purse.
## Not covered: talk (its answers are talk's own), the hub's pages (test_press_every_button), what leads out of the valley
## (AWAY), and choices that show only in a state this afternoon does not have.
## Run: godot --headless --path game --script res://tests/townlife/test_lit_choices_hold.gd [-- only=<part of a point's id>] [from=<id>] [upto=<id>]
## The whole afternoon is some 45 to 60 minutes on a shared box: two halves, `upto=rehost:prop:t` and `from=rehost:prop:t`, may run
## side by side. A half asks LC4 for half as much.

const QP := preload("res://tests/qa/qa_play_common.gd")
const MAX_SECONDS := 2700.0
const MAX_DEPTH := 3
const SAME_AFTERNOON_MIN := 90

## Choices that lead out of the valley or end the afternoon for good: not pressed.
const AWAY: Array[String] = ["travel", "trip", "depart", "descend", "march", "ferry", "ride_to", "council:way_in", "enter"]
## Points that are no card in the valley: another scene (the Flagon's room), a room's threshold.
const NO_CARD: Array[String] = ["door:", "home_out:", "home_look:"]
## Points whose card's title is a person's name: the same card with another face, its choices pressed once.
const PEOPLE: Array[String] = ["comp:", "deeds:stall:", "caravan:", "roadlife:"]
## {point|title part, choice id part, why}: a spoken refusal that is meant.
const SPOKEN: Array[Dictionary] = [
	{"id": "lesson_", "why": "the drill-master's own words (\"Your arms are lead\", the price) are the better play: QA kept them as the measure"},
]
const NO_WORDS := "(?i)\\b(refuse[sd]?|cannot|can't|will not(?! smell)|won't|not now|not yet|too (low|poor|little|dear)|never heard|shakes? (his|her|their) head|not cover|not enough|nothing to|no (coin|money|business|use)|only (a|an|the) [\\w ]+ (may|can)|needs? (a |an |more|rank|standing)|come back|again after|not again|purse holds|you carry \\d|have no|has no|is shut|elsewhere)\\b"

var p: QP
var v: LivingValley
var slot := 0
var checks := 0
var fails := 0
var no_rx := RegEx.create_from_string(NO_WORDS)
var pressed := {}            # "point kind|title|choice" without digits -> true
var refused: Array = []      # {point, path, text, said}
var spoken_met := {}
var quiet: Array[String] = []
var cards := 0
var others: Array[String] = []
var loads := 0
var t_begin := 0
var only := ""
var from := ""
var upto := ""
var purse0 := 0
var minute0 := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "0")
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.get_slice("=", 1)
		elif a.begins_with("from="):
			from = a.get_slice("=", 1)
		elif a.begins_with("upto="):
			upto = a.get_slice("=", 1)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _bare(t: String) -> String:
	return RegEx.create_from_string("\\d+").sub(t, "#", true)


# ------------------------------------------------------------------ what a press did

func _spec() -> Dictionary:
	return p.card().get(&"_spec") as Dictionary if p.card_open() else {}


## The page the player reads: its title and its choices ("" with no card).
func _page() -> String:
	var s := _spec()
	if s.is_empty():
		return ""
	return _bare("%s|%s" % [s.get("title", ""), ",".join(PackedStringArray((s.get("choices", []) as Array).map(func(c: Dictionary) -> String: return String(c["id"]))))])


func _state() -> Dictionary:
	var b := SkillBook.of(v.session)
	var xp := 0.0
	for id: String in b.skill_order:
		if not id in ["scouting", "athletics"]:
			xp += b.xp(slot, id)
	var led: ItemLedger = v.session.m9_world.item_ledger
	var st := p.state()
	st.erase("prices")
	st.erase("pos")
	st.merge({"t": ValleyOrientation.visible_minute(v), "xp": snappedf(xp, 0.01), "pack": str(led.goods_rows(slot)), "things": led.slot_state(slot).get("items", {}).size(),
		"realm": int(ValleyRankVerbs.of(v.session).rep(slot).get("standing", 0))}, true)
	return st


static func _same(a: Dictionary, b: Dictionary) -> bool:
	for k: String in a:
		if k == "t":
			if absi(int(a[k]) - int(b[k])) > 2:
				return false
		elif str(a[k]) != str(b[k]):
			return false
	return true


## Every {ok, ...} a system of the valley keeps of its last act, by who keeps it.
func _results() -> Dictionary:
	var out := {}
	var who: Array = []
	for n: Node in v.get_children():
		who.append(n)
	who.append_array((ValleyLife.of(v).get(&"_providers") as Dictionary).values())
	for o: Object in who:
		var r: Variant = o.get(&"last_result")
		if r is Dictionary:
			out[o.get_instance_id()] = r
	return out


## Whether one press was a refusal: nothing changed, the page is the same or gone, and a system or its words said no.
## before / after: {state, page, results}; said: the words given after it.
func _is_refusal(before: Dictionary, after: Dictionary, said: String) -> bool:
	if not _same(before["state"], after["state"]) or not (String(after["page"]) in ["", String(before["page"])]):
		return false
	for k: int in (after["results"] as Dictionary):
		var r: Dictionary = after["results"][k]
		if not is_same(r, (before["results"] as Dictionary).get(k)) and r.has("ok") and not bool(r["ok"]):
			return true
	return no_rx.search(said) != null


func _look() -> Dictionary:
	return {"state": _state(), "page": _page(), "results": _results()}


## Presses `id` on the open card. {hit, refusal, said, after}.
func _press(id: String) -> Dictionary:
	if OS.get_environment("LIT_TRACE") != "":
		print("  > %s of %s" % [id, _page()])
	p.new_toasts()
	var before := _look()
	var note0 := str(_spec().get("notice", {}))
	var b: Button = p.card().call(&"choice_button", id) as Button if p.card_open() else null
	if b == null or b.disabled:
		return {"hit": false, "refusal": false, "said": "", "before": before, "after": before}
	b.pressed.emit()
	await p.frames(10)
	var after := _look()
	var n: Dictionary = _spec().get("notice", {})
	var said := " / ".join(PackedStringArray(p.new_toasts()))
	if str(n) != note0:
		said = ("%s: %s / %s" % [n.get("title", ""), n.get("text", ""), said]).trim_suffix(" / ")
	return {"hit": true, "refusal": _is_refusal(before, after, said), "said": said, "before": before, "after": after}


# ------------------------------------------------------------------ the walk

func _load() -> void:
	loads += 1
	await p.close_all()
	await p.press(&"quick_load")
	await p.frames(40)
	slot = v.local_slot


## Opens the point's card and goes down `path`; false when it is not there any more.
func _go(pt: Dictionary, path: Array) -> bool:
	await p.close_all()
	if not await p.go_to_point(pt):
		return false
	await p.press(&"interact")
	await p.frames(6)
	for id: String in path:
		var b: Button = p.card().call(&"choice_button", id) as Button if p.card_open() else null
		if b == null or b.disabled:
			return false
		b.pressed.emit()
		await p.frames(8)
	return p.card_open()


static func _away(id: String) -> bool:
	return AWAY.any(func(a: String) -> bool: return id.contains(a))


func _late() -> bool:
	return float(Time.get_ticks_msec() - t_begin) / 1000.0 > MAX_SECONDS


func _point(pt: Dictionary) -> void:
	var todo: Array = [[]]
	var seen := {}
	while not todo.is_empty() and not _late():
		var path: Array = todo.pop_front()
		if not await _go(pt, path):
			if path.is_empty():
				others.append("%s (%s)" % [pt["id"], p.modal_state() if p.modal_state() != "" else "there now: '%s' at %s" % [v.interact_prompt(), p.clock()]])
			continue
		var page := _page()
		if seen.has(page):
			continue
		seen[page] = true
		cards += 1
		var spec := _spec()
		var title := String(spec.get("title", ""))
		var ids: Array = (spec.get("choices", []) as Array).filter(func(c: Dictionary) -> bool: return bool(c.get("enabled", true))).map(func(c: Dictionary) -> String: return String(c["id"]))
		var fresh := true
		for id: String in ids:
			var key := _bare("%s|%s|%s" % [String(pt["id"]).get_slice(":", 0), title if not PEOPLE.any(func(n: String) -> bool: return String(pt["id"]).begins_with(n)) else "", id])
			if pressed.has(key) or _away(id) or _late():
				continue
			pressed[key] = true
			if not fresh and not await _go(pt, path):
				await _load()
				if not await _go(pt, path):
					break
			fresh = false
			var text := String(((_spec().get("choices", []) as Array).filter(func(c: Dictionary) -> bool: return String(c["id"]) == id)[0] as Dictionary).get("text", "")) if p.card_open() and (_spec().get("choices", []) as Array).any(func(c: Dictionary) -> bool: return String(c["id"]) == id) else ""
			var r := await _press(id)
			if not bool(r["hit"]):
				continue
			var where := "%s > %s '%s'" % [pt["id"], " > ".join(PackedStringArray(path + [id])), text]
			if bool(r["refusal"]):
				var meant := false
				for i in SPOKEN.size():
					if id.contains(String(SPOKEN[i]["id"])) and (not (SPOKEN[i] as Dictionary).has("at") or where.contains(String(SPOKEN[i]["at"]))):
						spoken_met[i] = true
						meant = true
				if not meant:
					refused.append({"where": where, "said": r["said"]})
					print("  REFUSED  %s  ->  %s" % [where, String(r["said"]).left(220)])
			elif _same(r["before"]["state"], r["after"]["state"]):
				var pg := String(r["after"]["page"])
				if pg != "" and pg != String(r["before"]["page"]):
					if path.size() + 1 < MAX_DEPTH and not seen.has(pg):
						todo.append(path + [id])
				else:
					quiet.append("%s -> %s" % [where, String(r["said"]).left(120)])
			if not v.is_inside_tree() or p.launcher.active_world != v:
				print("  LEFT THE VALLEY by %s" % where)
				return
			if p.purse() != purse0:      # HARNESS: every choice is tried with the same purse
				ValleyRankVerbs.of(v.session).settle(slot, purse0 - p.purse())
			if absi(ValleyOrientation.visible_minute(v) - minute0) > SAME_AFTERNOON_MIN:
				await _load()


# ------------------------------------------------------------------ the run

func _run() -> void:
	p = QP.new(self, "lit_choices")
	var info: Dictionary = await p.boot("sandbox")
	v = p.v
	if v == null or v.session == null:
		_gate("LC0", false, "New Journey boots the valley", str(info))
		quit(1)
		return
	slot = v.local_slot
	await p.frames(60)
	purse0 = p.purse()
	minute0 = ValleyOrientation.visible_minute(v)
	await p.press(&"quick_save")
	await p.frames(20)
	await p.survey("arrival")
	_gate("LC0", p.points.size() >= 60, "the valley stands and its points are found", "%d points" % p.points.size())
	await _planted()
	t_begin = Time.get_ticks_msec()
	var ids: Array = p.points.keys()
	ids.sort()
	for id: String in ids:
		if (only != "" and not id.contains(only)) or id < from or (upto != "" and id >= upto) or _late() or NO_CARD.any(func(n: String) -> bool: return id.begins_with(n)):
			continue
		var c0 := pressed.size()
		var t0 := Time.get_ticks_msec()
		await _point(p.points[id])
		if pressed.size() > c0:
			print("  %-44s %3d choices  %5.1f s" % [id, pressed.size() - c0, float(Time.get_ticks_msec() - t0) / 1000.0])
	for q: String in quiet:
		print("  said, changed nothing: %s" % q)
	print("  not a card: %s" % ", ".join(others))
	_gate("LC2", refused.is_empty(), "no lit choice refuses", "%d of %d: %s" % [refused.size(), pressed.size(), "; ".join(PackedStringArray(refused.map(func(r: Dictionary) -> String: return String(r["where"]))))])
	var half := from != "" or upto != ""
	if only == "" and from <= "skills:" and (upto == "" or upto > "skills:"):
		_gate("LC3", spoken_met.size() == SPOKEN.size(), "every spoken refusal that is meant was met", str(range(SPOKEN.size()).filter(func(i: int) -> bool: return not spoken_met.has(i)).map(func(i: int) -> String: return String(SPOKEN[i]["id"]))))
	if only == "":
		_gate("LC4", cards >= (20 if half else 40) and pressed.size() >= (60 if half else 120) and not _late(), "the town's cards were reached", "%d pages, %d choices, %d loads, %.0f s" % [cards, pressed.size(), loads, float(Time.get_ticks_msec() - t_begin) / 1000.0])
	else:
		_gate("LC4", not pressed.is_empty(), "what was asked for was pressed", "%d pages, %d choices" % [cards, pressed.size()])
	print("LIT CHOICES HOLD: %d/%d passed" % [checks - fails, checks])
	p.launcher.queue_free()
	await p.frames(4)
	quit(1 if fails > 0 else 0)


## The bounty's button, shut because no deed stands in the watch's book, is lit by hand and pressed: the real refusal.
func _planted() -> void:
	v.action_open_road_encounter("road_patrol", slot)
	await p.frames(4)
	var b := p.card().call(&"choice_button", "claim_bounty_stipend") as Button
	var shut := b != null and b.disabled
	if b != null:
		b.disabled = false
	var bad := await _press("claim_bounty_stipend")
	await p.close_all()
	v.action_open_road_encounter("road_patrol", slot)
	await p.frames(4)
	var fine := await _press("predator_threat_report")
	await p.close_all()
	_gate("LC1", shut and bool(bad["hit"]) and bool(bad["refusal"]) and bool(fine["hit"]) and not bool(fine["refusal"]), "planted: a lit bounty with no deed behind it is caught; the watch's news of wolves is not",
		"'%s' | '%s'" % [String(bad["said"]).left(120), String(fine["said"]).left(120)])

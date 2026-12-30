extends SceneTree
## What the map says of the country's wild places (ui/map/place_book.gd), in the open country (REALM_REGION=1), played.
##   PB1  a place he has neither seen nor heard of is not on the map in any way; one whose ground only is on his chart is a question mark
##   PB2  heard of: a round of land that holds the place, never its spot, the same each time he asks and after a load, another in
##        another world; the page tells what was said and not a word more; planted: a round about the spot itself is caught
##   PB3  seen: its spot, its sign as an outline, its own words; been there: solid, once he has stood at it
##   PB4  the look of the four differs in grey, without the words
##   PB5  the quick save and load, a defeat and the waking, and a journey by card keep all of it, and his pin and marks
##   PB6  a pin on a rumour stands in the round's middle, not on the place
##   PB7  the compass shows the few nearest he knows, none he has not heard of, none whose round he stands in, no two on one bearing
##   PB9  a story's own mark is a place of note in the story's words, never a place he heard of
##   PB8  a fingerpost of the country says the way and the place of each arm in its own words, and lays its roads and what it names on his chart
##   godot --headless --path game --script res://tests/ui/test_place_book.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const TD := preload("res://tests/townlife/town_drive.gd")
const Book := preload("res://ui/map/place_book.gd")
const Source := preload("res://ui/map/chart_source.gd")
const Goal := preload("res://quests/quest_goal.gd")

var u: Object
var v: LivingValley


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _row(id: String) -> Dictionary:
	for r: Dictionary in Book.rows(v, 0):
		if String(r["key"]) == id:
			return r
	return {}


## A round that gives the spot away: its middle on it.
func _tells(row: Dictionary, spot: Vector2) -> bool:
	return float(row["area"]) <= 0.0 or (row["at"] as Vector2).distance_to(spot) < 3.0


func _tell(id: String, spot: Vector2, name: String) -> String:
	var ru := ValleyRumours._provider(v, "rumours") as ValleyRumours
	var words := "They say %s lies out that way." % name
	var rid := ru.book(v).add(0, {"subject": "place:" + id, "topic": "wonder", "name": name, "pos": [roundi(spot.x), roundi(spot.y)], "road": "", "claim_topic": "wonder", "claim_level": 1,
		"intended": "true", "teller_kind": "innkeeper", "teller_id": "marta", "teller_name": "Marta", "day": 0, "tick": 5, "text": words, "way": "", "mark": words}, 0, 64)
	MapKnowledge.of(v.session).mark(0, {"id": rid, "kind": "rumour", "pos": Vector3(spot.x, 0, spot.y), "words": words, "source": "Marta", "truth": "true", "state": "rumoured", "tick": 5})
	return words


func _page_words(page: MapScreen) -> String:
	var out: Array[String] = []
	for l: Node in page.find_child("InspectorBody", true, false).find_children("*", "Label", true, false):
		if not l.is_queued_for_deletion():
			out.append((l as Label).text)
	return "\n".join(out)


func _go() -> void:
	u = U.new("place_book")
	var D: RefCounted = TD.new(self, "place_book")
	var j: Dictionary = await D.boot("", 7, TD.COUNTRY)
	v = D.v
	u.check(bool(j.get("ok", false)) and v != null and v.world.region != null, "PB0: a journey stands in the open country")
	if v == null or v.world.region == null:
		quit(u.finish())
		return
	var pl := Book.provider(v)
	pl.ensure_plan(v)
	var mk := MapKnowledge.of(v.session)
	var out_there: Array = pl.country_list.filter(func(p: Dictionary) -> bool: return pl.wp.places.has(String(p["poi"])) and not mk.is_revealed(0, p["pos"].x, p["pos"].z) and _row(String(p["id"])).is_empty())
	u.check(out_there.size() >= 4, "PB1: of the country's %d places %d are unknown to him and none of these is on the map" % [pl.country_list.size(), out_there.size()], Book.rows(v, 0).map(func(r: Dictionary) -> String: return "%s %s" % [r["key"], r["state"]]))
	if out_there.size() < 4:
		quit(u.finish())
		return
	var id: Array = out_there.slice(0, 4).map(func(p: Dictionary) -> String: return String(p["id"]))
	var at: Array = out_there.slice(0, 4).map(func(p: Dictionary) -> Vector2: return Vector2(p["pos"].x, p["pos"].z))
	mk.reveal(0, Vector3(at[3].x, 0, at[3].y), 30.0)
	var q := _row(id[3])
	u.check(String(q.get("state", "")) == "hint" and not bool(q["known"]) and String(q["name"]) == "" and String(q["line"]) == "", "PB1: ground on his chart, the place not looked at: a question mark and no name", q)

	# PB2
	var name := String(pl.wp.places[String(out_there[0]["poi"])]["title"])
	var words := _tell(id[0], at[0], name)
	var h := _row(id[0])
	u.check(String(h.get("state", "")) == "heard" and (h["at"] as Vector2).distance_to(at[0]) < float(h["area"]) and not _tells(h, at[0]), "PB2: heard of, it is a round that holds the place and not its spot", [h, at[0]])
	u.check(_tells({"at": at[0], "area": 110.0}, at[0]), "PB2 planted: a round about the spot itself is caught")
	u.check(_row(id[0])["at"] == h["at"] and Book.area_of(ValleyRumours._seed(v) + 1, id[0], at[0])["at"] != h["at"], "PB2: asked again it is the same round; in another world another")
	var inside := 0
	for i in 400:
		var a := Book.area_of(i, "wc:x:%d" % i, Vector2(1000, 0))
		inside += int((a["at"] as Vector2).distance_to(Vector2(1000, 0)) < float(a["r"]) * 0.75)
	u.check(inside == 400, "PB2: in 400 worlds the place always lies in its round", inside)
	var host: PlayerScreensHost = v.hud_orchestrator.screens_host
	host.open_screen(&"map")
	await _frames(5)
	var page := host.map_screen
	page.select_site(int(h["id"]))
	await _frames(6)
	var line := String(pl.wp.places[String(out_there[0]["poi"])]["line"])
	var told := _page_words(page)
	u.check(told.contains(words) and told.contains(Source.words("legend.heard")) and not told.contains(line), "PB2: the page tells what Marta said and nothing of the place's own", told)

	var scroll := page.find_child("InspectorScroll", true, false) as ScrollContainer
	var last := (page.find_child("InspectorBody", true, false) as Control).get_child(-1) as Control
	var head := page.find_child("SelectedSiteTitle", true, false) as Control
	var shown := func() -> bool:
		var frame := scroll.get_global_rect()
		return frame.encloses(head.get_global_rect()) and (head.get_global_rect().position.y < frame.position.y + 60.0 or frame.encloses(last.get_global_rect()))
	u.check(shown.call(), "PB2: the column has turned to it, so that what was said is read without scrolling", [scroll.scroll_vertical, head.get_global_rect(), scroll.get_global_rect()])
	scroll.scroll_vertical = 0
	await _frames(2)
	u.check(not shown.call(), "PB2 planted: a column left at its top is caught", [head.get_global_rect(), scroll.get_global_rect()])

	# PB6
	(page.find_child("PinButton", true, false) as Button).pressed.emit()
	await _frames(3)
	var pin := Goal.pin(v, 0)
	u.check(not pin.is_empty() and Vector2(pin["pos"].x, pin["pos"].z).distance_to(h["at"]) < 2.0 and Vector2(pin["pos"].x, pin["pos"].z).distance_to(at[0]) > 3.0, "PB6: his pin stands in the middle of the round, not on the place", [pin, at[0]])

	# PB3
	var by_ear := func() -> int:
		page.call(&"_read_chart")
		return int((page.get(&"_chart") as Dictionary)["hearsay"])
	var ear0: int = by_ear.call()
	_tell(id[1], at[1], "that")
	var ear1: int = by_ear.call()
	pl.discover(v, id[1], true)
	u.check(ear1 == ear0 + 1 and int(by_ear.call()) == ear0, "PB3: told of, it is one more by hearsay; seen, it is hearsay no longer", [ear0, ear1, by_ear.call()])
	var s := _row(id[1])
	u.check(String(s.get("state", "")) == "seen" and float(s["area"]) == 0.0 and (s["at"] as Vector2).distance_to(at[1]) < 1.0, "PB3: seen, it is on its spot", s)
	page.call(&"_read_chart")
	page.select_site(int(s["id"]))
	await _frames(3)
	u.check(_page_words(page).contains(String(pl.wp.places[String(out_there[1]["poi"])]["line"])), "PB3: and the page has its own words", _page_words(page))
	pl.discover(v, id[2], true)
	Book.arrive(v, 0, Vector3(at[2].x + 200.0, 0, at[2].y), 9)
	var not_yet := String(_row(id[2])["state"])
	Book.arrive(v, 0, Vector3(at[2].x + 1.0, 0, at[2].y), 9)
	u.check(not_yet == "seen" and String(_row(id[2])["state"]) == "been", "PB3: he has been there once he has stood at it, not from two hundred metres off", [not_yet, _row(id[2])])

	# PB4: the hands, on one sign
	var Sign := preload("res://ui/map/place_sign.gd")
	u.check(float(Sign.HAND["heard"]) < 0.6 and float(Sign.HAND["seen"]) == 1.0 and Sign.HAND.size() == 3, "PB4: a pale sign for hearsay, a full one for what he has seen")

	# PB7
	var from: Vector2 = at[1] + Vector2(60, 0)
	var t0 := Time.get_ticks_usec()
	var few := Book.near(v, 0, from)
	print("  the rows of the compass: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var keys: Array = few.map(func(r: Dictionary) -> String: return String(r["key"]))
	u.check(keys.has(id[1]) and keys.size() <= Book.COMPASS_MAX and few.all(func(r: Dictionary) -> bool: return r["state"] != "hint"), "PB7: the compass has the place he has seen, and few", keys)
	u.check(not Book.near(v, 0, h["at"]).any(func(r: Dictionary) -> bool: return r["key"] == id[0]), "PB7: in the round of a rumour he looks for himself")

	# PB8
	var posts := ValleyRumours._country_posts(v.world)
	u.check(posts.size() > 0, "PB8: the country has fingerposts", posts.size())
	if posts.size() > 0:
		var ru := ValleyRumours._provider(v, "rumours") as ValleyRumours
		var post: Dictionary = posts[0]
		var near_it := ru.interact_candidates(v, post["pos"], Vector3.FORWARD)
		var res := ru.read_signpost(v, post["pos"])
		var arms: Array = post["post"]["arms"]
		var line_all := "; ".join(res.get("arms", []))
		u.check(near_it.size() >= 1 and not arms.is_empty() and arms.all(func(a: Dictionary) -> bool: return line_all.contains(String(a["text"]))), "PB8: read, it says what each arm says", [line_all, arms])
		var rd := v.world.region.roadside.road_poly[String(arms[0]["road"])] as PackedVector2Array
		u.check(mk.is_revealed(0, rd[rd.size() / 2].x, rd[rd.size() / 2].y), "PB8: and its road is on his chart")

	# PB9
	mk.mark(0, {"id": "story:test", "kind": "story", "pos": Vector3(40, 0, 40), "words": "Marta waits", "source": "stories", "state": "known", "tick": 3})
	var calls := Book.calls(v, 0).filter(func(r: Dictionary) -> bool: return r["name"] == "Marta waits")
	u.check(calls.size() == 1 and calls[0]["kind"] == "landmark" and not Book.rows(v, 0).any(func(r: Dictionary) -> bool: return String(r["name"]) == "Marta waits"), "PB9: a story's mark is a place of note in its own words", calls)

	# PB5
	Source.set_mark(v, 0, "cache")
	var known := func() -> Array:
		var rows: Array = [id[0], id[1], id[2], id[3]].map(func(i: String) -> String: return String(_row(i).get("state", "gone")))
		return rows + [_row(id[0]).get("at"), Vector2(Goal.pin(v, 0).get("pos", Vector3.INF).x, Goal.pin(v, 0).get("pos", Vector3.INF).z), (MapKnowledge.of(v.session).slot(0)["notes"] as Array).size(), MapKnowledge.of(v.session).is_revealed(0, at[3].x, at[3].y)]
	var before: Array = known.call()
	u.check(before.slice(0, 4) == ["heard", "seen", "been", "hint"], "PB5: the four are four", before)
	host.close()
	v.action_quick_save(true)
	mk.set_been(0, id[1], 10)
	Source.clear_pin(v, 0)
	var changed: bool = known.call() != before
	v.action_quick_load(true)
	await _frames(60)
	u.check(changed and known.call() == before, "PB5: the quick save brings all of it back", [before, known.call()])
	var seen := MapKnowledge.of(v.session).revealed_cells(0)
	v._travel_to_hamlet(posmod(v._hamlet_idx + 1, v.session.valley_map.hamlets.size()), false)
	await _frames(120)
	u.check(known.call() == before and MapKnowledge.of(v.session).revealed_cells(0) >= seen, "PB5: a journey by card keeps it", [before, known.call()])
	v.defeat_behind_fade = false
	v._wake_from_defeat()
	await _frames(240)
	u.check(known.call() == before and MapKnowledge.of(v.session).revealed_cells(0) >= seen, "PB5: a defeat and the waking keep it", [before, known.call(), v.last_defeat.get("outcome", "")])
	await D.finish()
	quit(u.finish())

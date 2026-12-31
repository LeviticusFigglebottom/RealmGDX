extends SceneTree
## Five days in the second theme's small world, lived from the Title by real key events only (themes/tests/camp_drive.gd).
## test_camp_e2e plays the first choice one way; this one plays the other, and goes on until the sixth morning.
##   W0  New Journey under this setting offers no way to begin that is not true there ("Rule a Realm" among them), and one
##       chosen before the setting is set aside
##   W1  a man with a basket in his hand may hang it on the racks before anybody asked him to, and the clan's store grows
##   W2  every day after the first asks for something new, with a choice, and each follows from the day before: a roof, the
##       stones or the outcast's water, what the night's weather did, what hangs on the racks by then
##   W3  what was chosen is spoken of the next morning, and is felt: the store, the racks, the weir, a place to sleep
##   W4  people say something of their own: nobody says a sentence the player has heard that day, from anybody; on each day
##       the people talked to say other things than the day before
##   W5  words follow the hours: what is said to be a night or a day ago is that long ago
##   W6  F5, F9, out to the Title and Continue in the middle of it: the same store, the same days, the same choices
##   W7  no word of the default theme and none for coin in any text drawn
##   W8  the other roads (the clan's racks, wolves, a fallen hut, a thin pot): every work is asked for by its own cause, every
##       end can be reached and changes something; the store never passes its bound, and a full one asks for nothing more
##   W9  the work in hand is marked on the compass: where its good is to be had, then where it can be ended
##   Planted: with the day's memory off a sentence comes twice; a text with "yesterday" that waits for no hours is found; a
##       work nobody can reach is found; a store without a bound grows for ever
##   godot --headless --path game --script res://themes/tests/test_camp_days_e2e.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Drive := preload("res://themes/tests/camp_drive.gd")
const Goal := preload("res://quests/quest_goal.gd")
const Where := preload("res://quests/quest_where.gd")
const Words := preload("res://themes/tests/default_words.gd")
const HEARTH := "long_hearth"
const PEOPLE: Array[String] = ["ser_aldric", "torwald_reed", "odile_vane", "tessa_road", "rowan_ash", "garren_pike", "lyra_fenwick", "maelis_coin", "dain_copper", "vela_loom", "orin_forge", "harl_tenpenny"]
## Words that say how long ago something was, and the hours that must have passed.
const AGO := {"yesterday": 5, "last night": 5, "in the night": 5, "all night": 5, "all evening": 5, "this morning": 5, "for a day": 20, "two nights": 29}

var u: Object
var d: Drive
var heard: Array = []              # [{day, who, text}] as it stood on the screen
var by_day: Dictionary = {}        # day -> [who talked to]
var _barks := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _flag(f: String) -> bool:
	return ThemeLife.has(d.v.session, 0, f)


func _has(good: String) -> int:
	return int(ThemeSitesLedger.of(d.v.session).carried(0, good))


func _store() -> int:
	return ThemeLife.store_of(d.v.session, 0)


func _day() -> int:
	return ThemeLife.now(d.v.session) / 1440


func _note(who: String, text: String) -> void:
	if text.strip_edges() != "":
		heard.append({"day": _day(), "who": who, "text": text})


## The lines called over heads and on the strip since the last look.
func _note_barks() -> void:
	var gate: AmbientBarkGate = d.v.ai_director.gate
	for r: Dictionary in gate.log:
		var k := "%s|%s|%s" % [r.speaker, r.text, r.t]
		if not _barks.has(k):
			_barks[k] = true
			_note(String(r.speaker), String(r.text))


## At a site: opens its card by key, reads it, picks `ids`, shuts it.
func _do(gid: String, what: String, site: String, ids: Array) -> bool:
	await d.shut()
	var ok := await d.go_to(site) and await d.open_here()
	if ok and String(d.site(site).get("keeper", "")) != "":       # what a place looks like is told each time
		_note(String(d.site(site).keeper), (d.card().get(&"body_label") as Label).text)
	var has := d.choice_ids()
	for c: String in ids:
		if d.card() == null and ok:
			ok = await d.open_here()
		has = d.choice_ids()
		ok = ok and await d.pick(c)
	await d.shut()
	_note_barks()
	u.check(ok, "%s: %s" % [gid, what], [has, d.prompt(), d.at()] if not ok else "")
	return ok


## Talks to `n` people who are out and about, asks each a question; the texts are kept.
func _talk(n: int) -> void:
	var start := _day() * 3
	var met := 0
	for i in PEOPLE.size():
		var k := PEOPLE[(i + start) % PEOPLE.size()]
		var a: ValleyResidents.Agent = d.v.ai_director.residents.agent(k)
		if met >= n:
			break
		if a == null or a.phase != ValleyResidents.PH_AT:
			continue
		await d.shut()
		for _t in 2:
			await d.walk(a.pos, 1.7, 40.0)
			await d.turn_to(a.pos)
			await d.tap(KEY_W, 2)
			if String(d.v.interact_target().get("key", "")) == k:
				await d.tap(KEY_E)
				if await d.until(func() -> bool: return ValleyTalk.of(d.v).is_open(), 5.0):
					break
		if not ValleyTalk.of(d.v).is_open():
			continue
		met += 1
		_note_lines(a.speaker)
		if not (ValleyTalk.of(d.v).last_response.get("menu", []) as Array).is_empty():
			await d.tap(KEY_1)
			await d.frames(4)
			_note_lines(a.speaker)
		for _i in 3:
			if ValleyTalk.of(d.v).is_open():
				await d.tap(KEY_ESCAPE)
		_note_barks()
		by_day[_day()] = (by_day.get(_day(), []) as Array) + [k]
	u.check(met == n, "W4: day %d: %d people talked to" % [_day_no(), met], by_day)


func _note_lines(who: String) -> void:
	for l: Dictionary in ValleyTalk.of(d.v).last_response.get("lines", []):
		if int(l.get("who", 0)) == ValleyTalk.of(d.v).talking or String(l.get("kind", "")) in ["life", "greet", "deed_consequence"]:
			_note(who, String(l.text))


## The day of his life here, the first being 1.
## The site the followed work's mark stands at ("" for none).
func _marked() -> String:
	var g := Goal.goal(d.v, 0)
	for t: Dictionary in ThemeSites.of(d.v).sites:
		var at: Vector3 = ThemeSites.of(d.v).spot_of(t)
		if not g.is_empty() and Vector2(at.x - g["pos"].x, at.z - g["pos"].z).length() < 0.1:
			return String(t["id"])
	return ""


func _day_no() -> int:
	return ThemeLife.mornings(int(ThemeLife.state(d.v.session, 0).flags.get("arrived", 0)), ThemeLife.now(d.v.session)) + 1


func _night() -> void:
	var day := _day_no()
	var had := _store()
	if not ValleyOrientation.may_sleep(d.v):
		await _do("W2", "day %d: sitting until dusk" % day, HEARTH, ["dusk"])
	await _do("W2", "day %d: the night" % day, HEARTH, ["sleep"])
	await d.frames(40)
	print("    day %d: the store was %d and is %d; the night was %s, the morning %s, %s" % [_day_no(), had, _store(), ThemeLife.state(d.v.session, 0).get("night", "?"), ThemeLife.sky(d.v.session), ThemeLife.season(d.v.session)])
	u.check(_day_no() == day + 1, "W2: day %d has come" % (day + 1))


## The sentences of `text` long enough to be somebody's own (five words and more).
static func sentences(text: String) -> Array:
	var out: Array = []
	for part: String in text.replace("\n", " ").replace("\"", ".").replace("!", ".").replace("?", ".").split(".", false):
		var t := part.strip_edges().to_lower()
		if t.split(" ", false).size() >= 5:
			out.append(t)
	return out


## Every sentence of `rows` heard twice on one day: ["day: sentence (who, who)"].
static func twice(rows: Array) -> Array:
	var seen := {}
	var out: Array = []
	for r: Dictionary in rows:
		for s: String in sentences(String(r.text)):
			var k := "%d|%s" % [int(r.day), s]
			if seen.has(k):
				out.append("%s (%s, %s)" % [k, seen[k], r.who])
			seen[k] = r.who
	return out


## Texts of the theme's days that say how long ago a thing was and wait for no such hours: [text]. `rows`: {when, texts...}.
static func untimed(rows: Array) -> Array:
	var out: Array = []
	for r: Dictionary in rows:
		var c: Dictionary = r.get("when", {}) if r.get("when") is Dictionary else {}
		var hours := 0
		for f: Variant in (c.get("hours", {}) as Dictionary):
			hours = maxi(hours, int(c["hours"][f]))
		for f: Variant in (c.get("days", {}) as Dictionary):
			hours = maxi(hours, 5 + 24 * (int(c["days"][f]) - 1))
		if c.has("night") or (c.get("has", []) as Array).any(func(f: Variant) -> bool: return String(f) in MORNING_FLAGS):
			hours = maxi(hours, 5)            # what a night did is told in the morning after it
		for t: String in texts_of(r):
			for w: String in AGO:
				if t.to_lower().contains(w) and hours < int(AGO[w]):
					out.append("%s: %s" % [w, t.left(90)])
	return out

## Flags a morning sets (work.json "mornings"): the night before is behind them.
const MORNING_FLAGS := ["wolves_came", "hunt_came", "hunt_failed", "fed_hunt_came"]


static func texts_of(r: Dictionary) -> Array:
	var out: Array = []
	for v: Variant in [r.get("text", ""), r.get("bark", "")] + (r.get("own", {}) as Dictionary).values():
		for t: Variant in (v if v is Array else [v]):
			if String(t) != "":
				out.append(String(t))
	return out


## Everything in the theme's days that names what is not there: conditions with unknown keys or flags nobody sets, works and
## ends at places that do not exist.
static func loose_ends(w: Dictionary, s: Dictionary) -> Array:
	var out: Array = []
	var sites := {}
	var sets := {"arrived": true, "ate": true, "slept": true, "traded": true}
	for st: Dictionary in s.get("sites", []):
		sites[String(st.id)] = true
		sets["met:" + String(st.id)] = true
		if st.has("gather"):
			sets["gathered:" + String(st.gather.good)] = true
		if (st.get("sleep", {}) as Dictionary).has("owe"):
			sets[String(st.sleep.owe.flag)] = true
		for a: Dictionary in st.get("acts", []):
			for f: Variant in a.get("flags", []):
				sets[String(f)] = true
		if st.has("found"):
			sets["found:" + String(st.id)] = true
	for kind: String in ((s.get("quarry", {}) as Dictionary).get("kinds", {}) as Dictionary):
		var q: Dictionary = s["quarry"]["kinds"][kind]
		sets["felled:" + kind] = true
		for f: Variant in (q.get("flags", []) as Array) + ((q.get("all", {}) as Dictionary).get("flags", []) as Array):
			sets[String(f)] = true
	for deed: String in (w.get("wrongs", {}) as Dictionary):
		for f: Variant in w["wrongs"][deed].get("flags", []):
			sets[String(f)] = true
	for m: Dictionary in w.get("mornings", []):
		for f: Variant in m.get("flags", []):
			sets[String(f)] = true
	for wk: Dictionary in w.get("works", []):
		sets["taken:" + String(wk.id)] = true
		sets["done:" + String(wk.id)] = true
		var places: Array = (wk.giver as Array).duplicate() if wk.giver is Array else [wk.giver]
		for e: Dictionary in wk.get("ends", []):
			places.append_array((e.at as Array) if e.at is Array else [e.at])
			for f: Variant in e.get("flags", []):
				sets[String(f)] = true
		for p: Variant in places:
			if not sites.has(String(p)):
				out.append("%s: no place '%s'" % [wk.id, p])
	var conds: Array = []
	_conds(w, conds)
	_conds(s, conds)
	for c: Dictionary in conds:
		for k: Variant in c:
			if not ThemeLife.COND_KEYS.has(String(k)):
				out.append("unknown condition '%s'" % str(k))
		var named: Array = (c.get("has", []) as Array) + (c.get("not", []) as Array) + (c.get("any", []) as Array) + (c.get("days", {}) as Dictionary).keys() + (c.get("until", {}) as Dictionary).keys() + (c.get("hours", {}) as Dictionary).keys()
		for f: Variant in named:
			if not sets.has(String(f)):
				out.append("nobody sets '%s'" % str(f))
	return out


static func _conds(v: Variant, out: Array) -> void:
	if v is Dictionary:
		for k: Variant in v:
			if String(k) in ["when"] and v[k] is Dictionary:
				out.append(v[k])
			else:
				_conds(v[k], out)
	elif v is Array:
		for x: Variant in v:
			_conds(x, out)


func _look_back(day: int, flags: Array) -> void:
	var today: Array = heard.filter(func(r: Dictionary) -> bool: return int(r.day) == _day())
	var known: Array = []
	for m: Dictionary in (ThemeLife.doc().mentions as Array) + (ThemeLife.doc().chat as Array):
		if flags.is_empty() or str(m.get("when", {})).contains(flags[0]) or (flags.size() > 1 and str(m.get("when", {})).contains(flags[1])):
			known.append_array(texts_of(m))
	var n := today.filter(func(r: Dictionary) -> bool: return known.has(String(r.text))).size()
	u.check(n > 0, "W3: day %d: %d of %d things said are about what was done (%s)" % [day, n, today.size(), flags], today.map(func(r: Dictionary) -> String: return "%s: %s" % [r.who, r.text]))


func _go() -> void:
	u = U.new("camp_days_e2e")
	d = Drive.new(self)
	var theme_id := ""
	for id: String in ThemeRegistry.data_theme_ids():
		if ThemeRegistry.has_world(id) and id != ThemeData.DEFAULT_ID:
			theme_id = id
	var words := Words.new(theme_id)
	d.saves_tag = "campdays"
	d.launcher = Drive.FD.make_launcher(self, OS.get_user_data_dir().path_join("camp_drive"), "campdays")
	await d.frames(6)
	var menu := d.launcher.menu_node
	await d.press_named(menu, "NewGameButton")
	await d.frames(6)
	await d.press_named(menu, "Experience_ruler")
	await d.frames(6)
	u.check(menu.experience_id == "ruler", "planted: under the first setting a ruler's way is there, and chosen", menu.experience_id)
	await d.tap(KEY_ESCAPE)
	await d.frames(6)
	var r := await d.begin_from_title(theme_id, "9")
	u.check(bool(r.ok), "New Journey by keys", r)
	if not bool(r.ok):
		quit(u.finish())
		return
	var page := "\n".join(PackedStringArray(d.page_seen.keys()))
	var ways := JourneyExperiences.offered(false).map(func(e: Dictionary) -> String: return String(e.label)) + ["How you want to begin", "Where you begin"]
	var shown := ways.filter(func(w: String) -> bool: return page.contains(w))
	u.check(ways.size() >= 5 and d.page_seen.size() > 20 and shown.is_empty(), "W0: of %d ways to begin New Journey offers none here" % ways.size(), shown)
	u.check(String((d.v.session_config.get("experience", {}) as Dictionary).get("id", "")) == "" and int(d.v.session_config.get("adopt_person", 0)) == 0, "W0: and nobody's life is taken over: the ruler chosen before was set aside", d.v.session_config.get("experience"))
	d.seen.clear()
	d.read_card()
	await d.frames(40)
	u.check(_flag("arrived") and _day_no() == 1, "day 1")

	# day 1: a basket nobody asked for, then the work, and the child
	var s0 := _store()
	await _do("W1", "a basket from the weir, before anybody asked", "fish_weir", ["gather"])
	await d.go_to("racks_bare")
	await d.open_here()
	var ids := d.choice_ids()
	var body: String = (d.card().get(&"body_label") as Label).text
	u.check(ids.has("act:hang_one") and not body.contains("something to hang"), "W1: with a basket in hand the choice is there: %s" % d.choice_text("act:hang_one"), [ids, body])
	await d.shut()
	await _do("W1", "it is hung", "racks_bare", ["act:hang_one"])
	u.check(_store() == s0 + 1 and _has("river_fish") == 0, "W1: and the clan has one more: %d" % _store())
	await d.go_to("racks_bare")
	await d.open_here()
	u.check(not d.choice_ids().has("act:hang_one"), "W1: with none in hand it is shut, and says where the fish are", d.choice_ids())
	await d.shut()
	await _do("W2", "the work is taken", "bone_lodge", ["take:bare_racks"])
	await _do("W2", "three baskets", "fish_weir", ["gather", "gather", "gather"])
	await _do("W2", "set down before the child", "outcast_fire", ["end:feed"])
	await _talk(1)                      # it is late: most have gone in
	await _night()

	# day 2: the roof
	await _talk(2)
	_look_back(2, ["fed_outcasts"])
	u.check(String(ThemeLife.asked_at(d.v.session, 0, "bone_lodge").get("id", "")) == "raise_roof", "W2: day 2 asks for a roof")
	await _do("W2", "it is taken", "bone_lodge", ["take:raise_roof"])
	var poles := _marked()
	await _do("W2", "three bundles", "birch_stand", ["gather", "gather", "gather"])
	var bring := _marked()
	Where.planted_giver = true
	var old := Goal.goal(d.v, 0)
	Where.planted_giver = false
	u.check(poles == "birch_stand" and bring in ["pit_dwelling", "outcast_fire"] and bool(old.get("person", false)), "W9: the work in hand has its mark: the poles, then where they go; planted, on whoever gave it", [poles, bring, old])
	await _do("W2", "raised among the clan", "pit_dwelling", ["end:raise_in"])
	await _talk(2)
	var now_said: Array = heard.filter(func(x: Dictionary) -> bool: return int(x.day) == _day() and String(x.text).contains("for a day"))
	u.check(_flag("outcasts_home") and now_said.is_empty(), "W5: hours after it nobody speaks of a day", now_said)
	await _night()

	# day 3: the stones, or the outcast's water
	await _talk(2)
	_look_back(3, ["outcasts_home"])
	var asked := String(ThemeLife.asked_at(d.v.session, 0, "bone_lodge").get("id", ""))
	u.check(asked == "winter_pit", "W2: day 3 asks what is under the stones", asked)
	await _do("W2", "it is taken", "bone_lodge", ["take:winter_pit"])
	var ends := {"stones": ThemeLife.ends_at(d.v.session, 0, "winter_stones").size(), "ketu": ThemeLife.ends_at(d.v.session, 0, "ketu_tent").size()}
	u.check(ends.stones == 1 and ends.ketu == 1, "W2: with two ends, at two places", ends)
	await _do("W2", "the stones are looked at, and left", "winter_stones", [])
	var s1 := _store()
	await _do("W2", "Ketu is asked", "ketu_tent", ["end:ask_ketu"])
	await d.until(func() -> bool: return bool(d.site("racks_hung").get("on", false)), 5.0)
	u.check(_store() == s1 + 3 and bool(d.site("racks_hung").on) and not bool(d.site("racks_bare").on), "W3: the store went from %d to %d, and the racks are hung" % [s1, _store()])
	var keep := _now()
	await d.tap(KEY_F5)
	await d.frames(30)
	ThemeLife.store_add(d.v.session, 0, -5)
	ThemeLife.state(d.v.session, 0).flags.clear()
	await d.tap(KEY_F9)
	await d.until(func() -> bool: return _flag("ketu_shared"), 60.0)
	await d.frames(20)
	u.check(_now() == keep, "W6: F5 and F9 keep the store, the days and what was chosen", [keep, _now()])
	await _night()

	# day 4: what the night did
	var ts := d.v.get_node(ThemeSites.NODE_NAME) as ThemeSites
	u.check(ts._per_day(d.site("fish_weir").spec.gather) in [2, 5], "W3: the weir gives five a day now, or two in a storm")
	await _talk(2)
	_look_back(4, ["ketu_shared", "outcasts_home"])
	asked = String(ThemeLife.asked_at(d.v.session, 0, "bone_lodge").get("id", ""))
	var foul: bool = String(ThemeLife.state(d.v.session, 0).get("night", "")) in ["rain", "storm", "snow", "blizzard"]
	u.check(asked == ("roof_down" if foul else "herd_near"), "W2: day 4 asks by the night's weather (%s): %s" % [ThemeLife.state(d.v.session, 0).get("night", ""), asked])
	await _do("W2", "it is taken", "bone_lodge", ["take:" + asked])
	if foul:
		await _do("W2", "two hides for the fallen hut", "pit_dwelling", ["end:own_hides"])
	else:
		await _do("W2", "three flints, and the hunters go", HEARTH, ["end:send_hunt"])
	u.check(_flag("fourth_day"), "W2: the fourth day has its answer")
	keep = _now()
	await d.tap(KEY_F5)
	await d.frames(30)
	await d.tap(KEY_ESCAPE)
	await d.until(func() -> bool: return d.v.pause_menu.visible, 5.0)
	var out := await d.press_named(d.v.pause_menu, "MainMenuButton")
	await d.until(func() -> bool: return d.launcher.active_world == null or not (d.launcher.active_world is LivingValley), 60.0)
	var back := out and await d.continue_journey()
	u.check(back and _now() == keep, "W6: out to the Title and in by Continue: the same life", [keep, _now() if back else {}])
	if not back:
		quit(u.finish())
		return
	_barks.clear()
	await _night()

	# day 5: what hangs on the racks
	await _talk(2)
	_look_back(5, ["roof_mine"] if foul else ["hunt_came"])
	asked = String(ThemeLife.asked_at(d.v.session, 0, "bone_lodge").get("id", ""))
	u.check(asked == ("full_racks" if _store() >= 6 else "who_waits"), "W2: day 5 asks by the store (%d): %s" % [_store(), asked])
	await _do("W2", "it is taken", "bone_lodge", ["take:" + asked])
	var s2 := _store()
	if asked == "full_racks":
		await _do("W2", "tonight everybody eats", HEARTH, ["end:feast"])
		u.check(_store() == s2 - 4 and _flag("place_kept"), "W3: four baskets gone, and a place of his own by the fire")
	else:
		await _do("W2", "the old ones eat first", "totem_ring", ["end:old_eat"])
	await _night()

	# day 6
	await _talk(2)
	_look_back(6, ["feasted"] if asked == "full_racks" else ["old_first"])
	u.check(d.v.hud.goal_text() != "", "W2: and the sixth day has its own goal: %s" % d.v.hud.goal_text())

	# W4, W5, W7 over all of it
	for row: Dictionary in heard:
		print("HEARD day %d %s: %s" % [int(row.day), row.who, String(row.text).replace("\n", " / ")])
	var again := twice(heard)
	u.check(heard.size() > 40 and again.is_empty(), "W4: of %d things said to him in six days no sentence came twice on one day" % heard.size(), again)
	var doubled := heard.duplicate()
	var long: Array = heard.filter(func(r: Dictionary) -> bool: return not sentences(String(r.text)).is_empty())      # "Swallows fly low today." is nobody's own
	doubled.append({"day": long[-1].day, "who": "another", "text": long[-1].text})
	u.check(not twice(doubled).is_empty(), "planted: the same said by another on that day is found")
	LineMemory.planted_off = true
	var one := ThemeLife.mention(d.v.session, 0, "children_x", true)
	var two := ThemeLife.mention(d.v.session, 0, "children_x", false)
	ThemeLife.state(d.v.session, 0).told.clear()
	ThemeLife.state(d.v.session, 0).said.clear()
	var three := ThemeLife.mention(d.v.session, 0, "children_x", true)
	LineMemory.planted_off = false
	u.check(one != "" and one == two and two == three, "planted: without the day's memory the same is said again", [one, two, three])
	var w := ThemeLife.doc()
	var sites_doc := ThemeData.table(ThemeSites.SITES_DOC)
	var rows: Array = (w.mentions as Array) + (w.chat as Array)
	for s: Dictionary in sites_doc.sites:
		rows.append_array(s.get("says", []))
	u.check(rows.size() > 150 and untimed(rows).is_empty(), "W5: of %d things that may be said, each that speaks of a night or a day waits for it" % rows.size(), untimed(rows))
	u.check(untimed([{"when": {"has": ["fed_outcasts"]}, "text": "It was loud yesterday."}]).size() == 1, "planted: a 'yesterday' said at once is found")
	var bad := {}
	for t: String in d.seen:
		if not words.found_in(t).is_empty():
			bad[t.left(140)] = [words.found_in(t), String(d.seen[t]).left(80)]
	u.check(d.seen.size() > 250 and bad.is_empty(), "W7: %d different texts drawn, none of the default town and none of coin" % d.seen.size(), bad)
	var all := ""
	for f: Array in [["", w], ["", sites_doc]]:
		all += JSON.stringify(f[1])
	u.check(words.found_in(all.replace("\\\"", "\"")).is_empty(), "W7: nor any line of these days, said this time or not", words.found_in(all))
	u.check(words.found_in("Marta Quillfeather nods: eight coppers.").size() >= 2, "planted: a line of the default's is found")

	_other_roads(w, sites_doc)
	print("%d key presses" % d.keys)
	quit(u.finish())


## W8: the roads not walked above, by the rules themselves on the same session (its sky and its hour are the real ones; the
## slot's days are set back and moved by hand).
func _other_roads(w: Dictionary, sites_doc: Dictionary) -> void:
	u.check(loose_ends(w, sites_doc).is_empty(), "W8: every condition waits for something somebody does, at a place that stands", loose_ends(w, sites_doc))
	var broken := w.duplicate(true)
	(broken.works as Array)[-1].ends[0].at = "nowhere"
	(broken.mentions as Array)[0]["when"] = {"has": ["never"]}
	u.check(loose_ends(broken, sites_doc).size() == 2, "planted: a work that ends nowhere and a line that waits for ever are found", loose_ends(broken, sites_doc))
	var ses: Object = d.v.session
	var li := ThemeLife.state(ses, 0)
	var ledger := ThemeSitesLedger.of(ses)
	var asked_first := {}
	var all_ends := {}
	for foul: bool in [false, true]:
		for first: String in ["hang", "feed"]:
			for pick in 3:
				li["flags"] = {}
				li["works"] = {}
				li.erase("store")
				li["night"] = "storm" if foul else "clear"
				ThemeLife.mark(ses, 0, "arrived")
				var road: Array = []
				for g: String in ["river_fish", "mammoth_hide", "bone_poles", "flint", "smoked_meat"]:
					ledger.give_good(0, g, 12.0)
				for day in 6:
					var got := {}
					for s: Dictionary in sites_doc.sites:
						if (got.is_empty() or bool(got.get("repeat", false))) and ThemeLife.holds(ses, 0, s.get("when")) and (String(s.use) == "work"):
							var w2 := ThemeLife.asked_at(ses, 0, String(s.id))
							got = w2 if not w2.is_empty() else got
					if not got.is_empty() and not bool(got.get("repeat", false)):
						asked_first[String(got.id)] = true
						ThemeLife.take(ses, 0, String(got.id))
						var can: Array = (got.ends as Array).filter(func(e: Dictionary) -> bool:
							return (e.at as Array if e.at is Array else [e.at]).any(func(p: Variant) -> bool: return ThemeLife.holds(ses, 0, _site(sites_doc, String(p)).get("when"))))
						if can.size() < 2:
							u.check(false, "W8: %s has a choice" % got.id, can.size())
						var e: Dictionary = can[(0 if first == "hang" else 1) if day == 0 else mini(pick, can.size() - 1)]
						var before := [_store(), (li["flags"] as Dictionary).size()]
						var fin := ThemeLife.finish(ses, 0, String(e.id))
						if not bool(fin.ok) or before == [_store(), (li["flags"] as Dictionary).size()]:
							u.check(false, "W8: %s ends and changes something" % e.id, fin)
						all_ends[String(e.id)] = true
						road.append("%s:%s" % [got.id, e.id])
					# a morning
					for f: Variant in li["flags"]:
						li["flags"][f] = int(li["flags"][f]) - 1440
					for k: Variant in li["works"]:
						li["works"][k]["tick"] = int(li["works"][k]["tick"]) - 1440
					li["morning"] = int(li["morning"]) - 1
					li.erase("eve")
					ThemeLife.turn(ses, 0)
					li["night"] = "storm" if foul else "clear"
				u.check(road.size() >= 5, "W8: %s nights: %s; the store is %d" % ["foul" if foul else "fair", " > ".join(road), _store()])
	var works: Array = (w.works as Array).filter(func(x: Dictionary) -> bool: return not bool(x.get("repeat", false)) and String(x.id) != "make_good")
	var unasked: Array = works.filter(func(x: Dictionary) -> bool: return not asked_first.has(String(x.id))).map(func(x: Dictionary) -> String: return String(x.id))
	var unreached: Array = []
	for x: Dictionary in works:
		for e: Dictionary in x.ends:
			if not all_ends.has(String(e.id)):
				unreached.append(String(e.id))
	u.check(unasked.is_empty() and unreached.is_empty(), "W8: all %d works were asked for, all their %d ends reached" % [works.size(), all_ends.size()], [unasked, unreached])

	# the store's bound
	var most := int(w.store.max)
	ThemeLife.store_add(ses, 0, 99)
	u.check(_store() == most, "W8: the store holds at most %d" % most)
	li["works"] = {}
	li["flags"]["done:bare_racks"] = ThemeLife.now(ses) - 9000
	var ask := ThemeLife.asked_at(ses, 0, "bone_lodge")
	u.check(String(ask.get("id", "")) != "days_catch", "W8: a full store asks for no more fish, so nobody is paid for it", ask.get("id", ""))
	var hang: Dictionary = (_site(sites_doc, "racks_hung").acts as Array)[0]
	u.check(not ThemeLife.holds(ses, 0, hang.when), "W8: and Ukko takes no more")
	var days: Dictionary = (w.works as Array).filter(func(x: Dictionary) -> bool: return String(x.id) == "days_catch")[0]
	u.check(ThemeLife.holds(ses, 0, {"days": days["when"]["days"]}), "planted: without the store's rule he would be paid for ever")


func _site(doc: Dictionary, id: String) -> Dictionary:
	for s: Dictionary in doc.sites:
		if String(s.id) == id:
			return s
	return {}


func _now() -> Dictionary:
	var li := ThemeLife.state(d.v.session, 0)
	var fl: Array = (li.flags as Dictionary).keys()
	fl.sort()
	return {"goods": str(ThemeSitesLedger.of(d.v.session).carried_list(0)), "flags": fl, "store": _store(), "day": _day_no(), "morning": int(li.get("morning", 0)), "done": d.v.session.quest_log.get_entries(0, "completed").size()}

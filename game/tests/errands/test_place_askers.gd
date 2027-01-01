extends SceneTree
## Who wants a dungeon place ended (PlaceAskers; docs/cloud/mq/LEDGER_ERRANDS.md): a booted session, its own country and the people of its
## villages, no scene. The ends of the places are made in the save itself (SiteDungeonSave), so that no coin is credited below; PA6 alone goes by the sim's command.
##   PA1  the data: every reason is asked, every kind has all its words, in both themes; planted, one fault each, found out
##   PA2  while the first evening holds nobody asks, and after it somebody does; PLANTED (planted_no_hold): somebody asks in it
##   PA3  in twenty days: no day has two new askers, never more than three open, some by talk and some by notice, and on no day both;
##        PLANTED (planted_all_at_once): two on one day
##   PA4  each asker is a grown person who lives in the town the place is near; PLANTED (planted_nobody): a place asked about by nobody
##   PA5  asked, told, taken: the journal says what, for whom, why, how big and for how much; a day only where one is true; the sim has the errand
##   PA6  ended by the sim's own command: the journal leads back to them, the row is there, and while the coin is credited below they pay none
##   PA7  they pay (pays_in_town): the whole for a lord slain or gone, the peace's part with a hard word where he took money, half where nobody had
##        asked him, nothing where somebody else did it or it was paid below, the thanks where the place had been taken again
##   PA8  saved and read back it is the same, and nobody is paid twice; PLANTED (planted_forgets): they are. A save without the section loads
##   PA9  the asker dead: somebody of the house or whoever governs has it; with nobody left the page closes; PLANTED (planted_undying): a dead man waits
##   PA10 the crew under the fall has four days: after them the page is closed
##   PA11 a notice: signed, read, it leads to them, they say nothing of themselves on its own day; on the next that brings no other they do, and it comes down
##   PA12 taken from the Ledger's page: somebody of the town it names has it
##   PA13 the other theme: another voice, the same people's kinds
##   godot --headless --path game --script res://tests/errands/test_place_askers.gd

const Design := preload("res://world/region/region_design.gd")
const SEED := 11

var checks := 0
var fails := 0
var s: ValleySession
var b: PlaceAskers
var recs: Array = []
var plan := {}


func _ok(id: String, ok: bool, what: String, more: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(more).left(1100)])


func _village(sid: int) -> Dictionary:
	for r: Dictionary in recs:
		if int(r.get("settlement_id", 0)) == sid and sid != 0:
			return {"rec": r, "cast": SettlementServices.cast_of(r, SEED)}
	return {}


func _world() -> void:
	if s != null:
		s.release()
	s = ValleySession.new()
	s.boot({"seed": SEED, "preset": "old_empire", "player_slots": [0, 1], "jump_in_year": 5})
	s.deeds.join_slot(0)
	_lay()


func _lay() -> void:
	if recs.is_empty():
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(SEED)
		plan = Design.make_plan(SEED, s.chronicle.call(&"get_settlements"), s.active_settlement_id)
		var d := Design.new()
		d.setup(bel, SEED, plan, true)
		recs = d.settlement_recs
	s.ensure_site_dungeon_roster(plan)
	b = PlaceAskers.of(s)
	b.villages = _village


func _days(n: int) -> void:
	s.deeds.advance_minutes(1440 * n)


func _coin() -> int:
	return int(s.surfaces.coin_of(0))


func _open() -> Array:
	return b.matters(0).values().filter(func(m: Dictionary) -> bool: return String(m["state"]) in PlaceAskers.OPEN)


## The first matter of a fresh world, its asker met and asked, and taken. `reason`: written over the place's own.
func _taken(reason := "") -> Dictionary:
	b.tend(0)
	var m: Dictionary = _open()[0]
	if reason != "":
		m["reason"] = reason
	if String(m["state"]) == "posted":
		b.accept(0, PlaceAskers.quest_id(m))
	else:
		b.opens(0, String(m["key"]))
	b.answer(0, String(m["key"]), "ask:" + String(m["site"]))
	b.answer(0, String(m["key"]), "take:" + String(m["site"]))
	return m


func _lord(site: String) -> Dictionary:
	return DbBossBook.card(b._plan(site), b._near(site))


## The lord of `site` is ended by `slot`: "" slain, else an ending's tag.
func _end(site: String, tag := "", slot := 0) -> void:
	var key := String(PlaceAskers._lord_packs(s, site)[0])
	var save := SiteDungeonSave.of(s)
	if tag == "":
		save.slay(slot, site, key, b._plan(site))
	else:
		save.end_boss(slot, site, tag, key, false, "", b._plan(site))


func _bounty(site: String) -> int:
	return SiteLoot.bounty_cp(b._plan(site), true, true)


## He goes to them: what is said, and how much his purse has grown.
func _back(m: Dictionary) -> Dictionary:
	var had := _coin()
	b.tend(0)
	var got := b.opens(0, String(m["key"]))
	if got.is_empty() or String(m["state"]) == "ended":
		got = b.answer(0, String(m["key"]), "done:" + String(m["site"]))
	return {"text": String(got.get("text", "")), "got": _coin() - had}


func _status(m: Dictionary) -> String:
	return String(s.quest_log.get_entry(0, PlaceAskers.quest_id(m)).get("status", ""))


func _card(m: Dictionary) -> Dictionary:
	for t: Dictionary in s.quest_log.tasks(0, b.today()):
		if String(t["quest_id"]) == PlaceAskers.quest_id(m):
			return t
	return {}


## Twenty days of a journey: how the askers come. {new: {day: n}, most, doors: {day: {door: n}}}
func _weeks() -> Dictionary:
	var out := {"new": {}, "most": 0, "both": [], "doors": {}, "sites": {}}
	for d in 20:
		for _turn in 3:                                    # (looked at more than once a day, as the valley does)
			var had: Array = b.matters(0).keys()
			b.tend(0)
			for site: String in b.matters(0):
				var m: Dictionary = b.matters(0)[site]
				if not (site in had):
					out["new"][d] = int(out["new"].get(d, 0)) + 1
					out["doors"][String(m["door"])] = int(out["doors"].get(String(m["door"]), 0)) + 1
					out["sites"][site] = m
					var heard := 0
					for o: Dictionary in b.matters(0).values():        # everybody of the country is spoken with that day
						var new_to_him := b.matters(0).values().filter(func(x: Dictionary) -> bool: return int(x["told"]) < 0).size()
						b.opens(0, String(o["key"]))
						heard += new_to_him - b.matters(0).values().filter(func(x: Dictionary) -> bool: return int(x["told"]) < 0).size()
					if heard > int(String(m["door"]) == "talk"):
						out["both"].append([site, heard])
		out["most"] = maxi(int(out["most"]), b.open_count(0))
		_days(1)
	return out


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_data()
	_world()
	_first_evening()
	_coming()
	_one_taken()
	_by_command()
	_money()
	_saved()
	_dead()
	_late()
	_notice()
	_page()
	_other_theme()
	s.release()
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)


func _reasons() -> Array:
	return ((DataRoot.load_json("themes/fantasy/dungeons/site_text.json") as Dictionary)["reasons"] as Dictionary).keys()


func _data() -> void:
	var d := PlaceAskers.data()
	var errs := PlaceAskers.validate(d, _reasons())
	var asks := {}
	for id: String in d["reasons"]:
		asks[String(d["reasons"][id]["ask"])] = true
	_ok("PA1", errs.is_empty() and asks.size() == 37, "37 reasons, each asked in words of its own; every kind has all its words", errs)
	var found: Array = []
	for plant: Callable in [func(x: Dictionary) -> void: x["reasons"].erase("ransom"), func(x: Dictionary) -> void: x["reasons"]["ransom"]["by"] = "nobody", func(x: Dictionary) -> void: x["kinds"]["kin"].erase("hard"),
			func(x: Dictionary) -> void: x["reasons"]["lost_child"].erase("late"), func(x: Dictionary) -> void: x["reasons"]["rat_king"].erase("jobs"), func(x: Dictionary) -> void: x["reasons"]["made_up"] = {"by": "kin", "ask": "{place}"}]:
		var x := d.duplicate(true)
		plant.call(x)
		found.append(PlaceAskers.validate(x, _reasons()).size())
	_ok("PA1", not found.has(0), "planted: a reason nobody asks for, nobody's kind, a word less, a day without its end, no trade, a reason no place has", found)
	_ok("PA1", (load(PlaceAskers.HOW_ENDED) as Script).has_method(&"apply"), "a static function of DB's file is found by its name, so that `ended` will be when it is there", (load(PlaceAskers.HOW_ENDED) as Script).has_method(&"ended"))


func _first_evening() -> void:
	var l := OrientationLine.of(s)
	l.offer(0, "blade")
	l.begin(0)
	b.tend(0)
	var none := b.matters(0).size()
	_days(1)
	b.tend(0)
	none += b.matters(0).size()
	PlaceAskers.planted_no_hold = true
	b.tend(0)
	var planted := b.matters(0).size()
	PlaceAskers.planted_no_hold = false
	_ok("PA2", OrientationLine.holds(s, 0) and none == 0 and planted == 1, "the first evening holds: nobody asks; planted: somebody does", [none, planted])
	_world()
	_days(1)
	b.tend(0)
	_ok("PA2", b.open_count(0) == 1, "nothing holds him: somebody asks", b.matters(0).values())


func _coming() -> void:
	_world()
	var w := _weeks()
	_ok("PA3", (w["new"] as Dictionary).size() >= 3 and (w["new"] as Dictionary).values().max() == 1 and int(w["most"]) <= 3 and (w["both"] as Array).is_empty(), "twenty days: one new asker on a day, three open at most, never said on the day the notice is hung", [w["new"], w["most"], w["doors"]])
	_ok("PA3", (w["doors"] as Dictionary).size() == 2, "some say it themselves, some hang a notice", w["doors"])
	var bad: Array = []
	for m: Dictionary in (w["sites"] as Dictionary).values():
		print("     %s | %s, %s, %s | %s | tier %d" % [m["place"], m["name"], m["town"], m["kind"], m["reason"], int(b._plan(m["site"]).get("tier", 0))])
		if not _sound(m):
			bad.append(m)
	_ok("PA4", bad.is_empty(), "each asker is grown, has a name and lives in the town the place is near", bad)
	_world()
	PlaceAskers.planted_all_at_once = true
	w = _weeks()
	PlaceAskers.planted_all_at_once = false
	_ok("PA3", (w["new"] as Dictionary).values().max() > 1 and int(w["most"]) > 3, "planted: two askers on one day, and more than three open", [w["new"], w["most"]])
	_world()
	PlaceAskers.planted_nobody = true
	b.villages = Callable()
	w = _weeks()
	PlaceAskers.planted_nobody = false
	_ok("PA4", (w["sites"] as Dictionary).values().any(func(m: Dictionary) -> bool: return not _sound(m)), "planted: a place asked about by nobody is found out", (w["sites"] as Dictionary).size())


func _sound(m: Dictionary) -> bool:
	var near := b._near(String(m["site"]))
	return String(m["name"]) != "" and String(near["name"]) == String(m["town"]) and b.folk(SiteDungeonStory._near_id(near)).any(func(p: Dictionary) -> bool:
		return String(p["key"]) == String(m["key"]) and String(p["name"]) == String(m["name"]) and String(p["band"]) in ["adult", "elder"])


func _one_taken() -> void:
	_world()
	b.tend(0)
	var m: Dictionary = _open()[0]
	if String(m["state"]) == "posted":
		b.accept(0, PlaceAskers.quest_id(m))
	var hook := b.opens(0, String(m["key"]))
	var again := b.opens(0, String(m["key"]))
	var ask := b.answer(0, String(m["key"]), "ask:" + String(m["site"]))
	var rows := b.rows(0, String(m["key"]), String(m["site"]))
	var yes := b.answer(0, String(m["key"]), "take:" + String(m["site"]))
	var t := _card(m)
	_ok("PA5", again.is_empty() and not (ask["text"] as String).contains("{") and (ask["text"] as String).contains(VoiceWords.money(_bounty(m["site"]))) and rows.size() == 2, "they say it, once; asked, they tell it with its size and its pay; he may go or not", [hook, ask["text"]])
	_ok("PA5", String(m["state"]) == "taken" and String(yes["text"]) != "" and SiteDungeonSave.of(s).stage(0, m["site"]) == "open" and String(t.get("who", "")) == String(m["name"]) and String(t["why"]) == String(ask["text"]) \
		and String(t["aim"]).contains(String(m["place"])) and not String(t["aim"]).contains("{") and String(t["gain"]) != "" and int(t["due"]) == -1, "taken: the journal's card, and the sim has the errand", t)
	_ok("PA5", b.answer(0, String(m["key"]), "done:" + String(m["site"])).is_empty() and b.rows(0, String(m["key"])).size() == 1, "before it is over they pay nobody, and there is only to say that it is not done", b.rows(0, String(m["key"])))
	# Every reason with the words of every kind, filled for this place.
	var bad: Array = []
	for id: String in PlaceAskers.data()["reasons"]:
		for kind: String in PlaceAskers.data()["kinds"]:
			var x: Dictionary = m.duplicate(true).merged({"reason": id, "kind": kind, "late": "Somebody"}, true)
			var texts: Array = [b.asks_text(0, x)] + (PlaceAskers.data()["kind_words"] as Array).map(func(k: String) -> String: return b.say(x, k))
			for w: String in texts:
				if w == "" or w.contains("{") or w.contains(char(0x2014)) or w.contains("  "):
					bad.append([id, kind, w])
	_ok("PA5", bad.is_empty(), "every ask and every answer is filled, no dash in it", bad.slice(0, 4))


func _by_command() -> void:
	_world()
	var m := _taken()
	var site := String(m["site"])
	var had := _coin()
	s.record_site_dungeon_progress(0, site, "slay", String(PlaceAskers._lord_packs(s, site)[0]))
	var below := _coin() - had
	b.tend(0)
	var t := _card(m)
	_ok("PA6", String(m["state"]) == "ended" and String(t.get("aim", "")) == "Tell %s in %s." % [m["name"], m["town"]] and below > 0, "ended below, where the coin still is: the journal leads back to them", [t.get("aim", ""), below])
	var back := _back(m)
	_ok("PA6", String(back["text"]) != "" and int(back["got"]) == 0 and _status(m) == "completed" and b.rows(0, String(m["key"])).is_empty(), "they say what it means to them, pay nothing, and the page is closed", back)
	_world()
	m = _taken()
	s.record_site_dungeon_progress(0, String(m["site"]), "slay", String(PlaceAskers._lord_packs(s, String(m["site"]))[0]))
	PlaceAskers.pays_in_town = true
	back = _back(m)
	PlaceAskers.pays_in_town = false
	_ok("PA6", int(back["got"]) == 0 and _status(m) == "completed", "an old save: what the deed history has as paid below is not paid again", back)


func _money() -> void:
	PlaceAskers.pays_in_town = true
	_world()
	var m := _taken()
	_end(m["site"])
	var full := _bounty(m["site"])
	var got := _back(m)
	_ok("PA7", int(got["got"]) == full and String(got["text"]).contains(VoiceWords.money(full)) and _status(m) == "completed" and _back(m)["got"] == 0, "slain: both parts, the sum is said, and once", [got, full])
	_world()
	m = _taken()
	_end(m["site"], "rest")
	got = _back(m)
	_ok("PA7", int(got["got"]) == full and String(m["how"]) == "gone", "gone without money: the same", got)
	# A lord who pays to be let go: this country has none, so a smuggler sits in the place.
	_world()
	m = _taken()
	var site := String(m["site"])
	var place: Dictionary = b._plan(site)
	place.merge({"kind": "smugglers_cove", "faction": "smugglers"}, true)
	DbBossBook.boss_pack(place)["species"] = "smugglers"
	var cut := ""
	for e: Dictionary in (_lord(site).get("def", {}) as Dictionary).get("endings", []):
		if int(e.get("cost_cp", 0)) < 0:
			cut = String(e["id"])
	_end(site, cut)
	got = _back(m)
	_ok("PA7", cut != "" and int(got["got"]) == SiteLoot.bounty_cp(place, false, true) and String(got["text"]).begins_with(b.say(m, "hard")), "he took money and let it go: the peace's part, and a hard word", [site, cut, got])
	# A place without a lord is over when nothing is left in it.
	_world()
	m = _taken()
	DbBossBook.boss_pack(b._plan(m["site"]))["role"] = "guard"
	SiteDungeonSave.of(s).slay(0, m["site"], "0/hall/anything")
	b.tend(0)
	var still := String(m["state"])
	SiteDungeonSave.of(s)._site(m["site"])["cleared"] = 1
	got = _back(m)
	_ok("PA7", still == "taken" and int(got["got"]) == full, "no lord in it: over when it is cleared, and paid in full", [still, got])
	_world()
	b.tend(0)
	m = _open()[0]
	_end(m["site"])
	got = _back(m)
	_ok("PA7", int(got["got"]) == full / 2 and String(m["state"]) == "paid" and not String(got["text"]).contains("{"), "ended before he was asked: thanks, and half", got)
	_world()
	b.tend(0)
	var other := ""
	for id: String in b._ids():
		if other == "" and not b.matters(0).has(id) and not PlaceAskers._lord_packs(s, id).is_empty() and not b.folk(SiteDungeonStory._near_id(b._near(id))).is_empty():
			other = id
	_end(other)
	b.tend(0)
	m = b.matter(0, other)
	var sum := _bounty(other)
	got = _back(m) if not m.is_empty() else {"got": -1}
	_ok("PA7", int(got["got"]) == sum / 2, "a place nobody had spoken of at all: the same", [other, got, sum])
	_world()
	m = _taken()
	_end(m["site"], "", 1)
	b.tend(0)
	var closed := _status(m)
	got = _back(m)
	_ok("PA7", closed == "moot" and int(got["got"]) == 0 and String(got["text"]) != "" and String(m["state"]) == "closed", "somebody else ended it: a word, no pay, the page closed", [closed, got])
	# Taken again by others since: the same person, the town's thanks.
	_world()
	m = _taken()
	_end(m["site"])
	_back(m)
	var who := String(m["key"])
	site = String(m["site"])
	var row := SiteAfter.new_row("resettled", b.today())
	row["clears"] = 1
	for st: String in SiteAfter.rules()["states"]:
		if SiteAfter.is_hostile(st):
			row["state"] = st
	SiteAfterLive.rows(SiteDungeonSave.of(s))[site] = row
	for k: String in ["boss_slain", "cleared"]:
		SiteDungeonSave.of(s)._site(site)[k] = 0
	SiteDungeonSave.of(s)._site(site)["packs_slain"] = []
	SiteAfterLive.overlay_roster(s, s.site_dungeon_roster)
	for d in 20:
		_days(1)
		b.tend(0)
		if String(m["state"]) in ["wants", "posted"]:
			break
		for o: Dictionary in b.matters(0).values():        # the others he leaves
			if o != m and String(o["state"]) in PlaceAskers.OPEN:
				o["state"] = "closed"
	b.tend(0)
	if String(m["state"]) == "posted":
		b.accept(0, PlaceAskers.quest_id(m))
	else:
		b.opens(0, who)
	var text := String(b.answer(0, who, "ask:" + site).get("text", ""))
	b.answer(0, who, "take:" + site)
	row["state"] = "cleared"
	var packs := PlaceAskers._lord_packs(s, site)
	SiteDungeonSave.of(s).slay(0, site, String(packs[0]), b._plan(site)) if not packs.is_empty() else SiteDungeonSave.of(s)._site(site).merge({"cleared": 1}, true)
	got = _back(m)
	_ok("PA7", text.contains(VoiceWords.money(40)) and String(m["key"]) == who and int(got["got"]) == 40, "taken again since: the same person asks, and it is the thanks", [row["state"], text, got])
	PlaceAskers.pays_in_town = false


func _reload() -> void:
	var path := OS.get_user_data_dir().path_join("place_askers.sav")
	s.save_valley(path)
	s.release()
	s = ValleySession.new()
	s.boot({"seed": SEED, "preset": "old_empire", "player_slots": [0, 1], "jump_in_year": 5})
	var got := s.load_valley(path)
	if not bool(got.get("ok", false)):
		print("     load: ", got.get("error", ""))
	_lay()


func _saved() -> void:
	PlaceAskers.pays_in_town = true
	for plant: bool in [false, true]:
		_world()
		var m := _taken()
		var before := JSON.stringify(b.to_dict(0), "", true)
		_reload()
		var same := JSON.stringify(b.to_dict(0), "", true) == before
		m = b.matter(0, String(m["site"]))
		_end(m["site"])
		b.tend(0)
		_reload()
		m = b.matter(0, String(m["site"]))
		var first := int(_back(m)["got"])
		PlaceAskers.planted_forgets = plant
		_reload()
		PlaceAskers.planted_forgets = false
		m = b.matter(0, String(m["site"]))
		var second := int(_back(m)["got"])
		if plant:
			_ok("PA8", second > 0, "planted: a save that does not know it is paid pays twice", [first, second])
		else:
			_ok("PA8", same and first == _bounty(m["site"]) and second == 0 and _status(m) == "completed", "the same after a load, and after another nobody pays twice", [same, first, second])
	PlaceAskers.pays_in_town = false
	# A save from before this: the chunk has no such section, and the running journey's askers are not taken along.
	_world()
	b.tend(0)
	PlaceAskers.begin_load(s)
	_ok("PA8", b.matters(0).is_empty() and bool(b.from_dict(0, {})["ok"]) and bool(b.from_dict(1, {})["ok"]) and not bool(b.from_dict(0, {"schema_version": 9, "state": {}})["ok"]), "an old save has none of it and loads; a made up one is refused")
	_end(b._ids().filter(func(id: String) -> bool: return not PlaceAskers._lord_packs(s, id).is_empty())[0])
	s.deed_history.append({"slot": 0, "site_id": b._been(0)[0], "bounty_cp": 50, "tick": 1, "deed_kind": "site_dungeon_cleared"})
	b.tend(0)
	_ok("PA8", not b.matters(0).has(b._been(0)[0]), "what an old journey was paid for below nobody thanks him for now", b._been(0))


func _slay_person(pid: int) -> void:
	var st: Object = s.deeds.store
	st.persons[pid].flags = int(st.persons[pid].flags) & ~ValleyDeeds.E.P_ALIVE


func _home_matter() -> Dictionary:
	for site: String in b._ids():
		if SiteDungeonStory._near_id(b._near(site)) == b.home_sid() and not PlaceAskers._lord_packs(s, site).is_empty():
			var m := b._make(0, site, {})
			b._take(0, m)
			return m
	return {}


func _dead() -> void:
	_world()
	var m := _home_matter()
	if m.is_empty():                                     # no place by the town itself in this country: one of the near is said to be
		var site := String(b._ids()[0])
		b._near(site).merge({"settlement_id": b.home_sid(), "settlement": str(b.home_sid()), "name": s.settlement_name(0)}, true)
		m = _home_matter()
	var was := String(m["name"])
	_slay_person(String(m["pid"]).to_int())
	PlaceAskers.planted_undying = true
	b.tend(0)
	var waits := String(m["name"]) == was
	PlaceAskers.planted_undying = false
	_ok("PA9", waits and not b._lives(m, b.folk(b.home_sid())), "planted: a dead man waits for him, and is found out", was)
	b.tend(0)
	_ok("PA9", String(m["name"]) != was and String(m["late"]) == was and b._lives(m, b.folk(b.home_sid())) and String(_card(m)["who"]) == String(m["name"]) and String(m["state"]) == "taken", "the asker dead: somebody living has it, and the journal names them", [was, m["name"]])
	_end(m["site"])
	PlaceAskers.pays_in_town = true
	var got := _back(m)
	PlaceAskers.pays_in_town = false
	_ok("PA9", int(got["got"]) == _bounty(m["site"]) and String(got["text"]).contains(was), "they say who died, and pay as he would have", got)
	# A village: whoever asked is no more in its book; then nobody is.
	_world()
	var far := {}
	for site: String in b._ids():
		var sid := SiteDungeonStory._near_id(b._near(site))
		if far.is_empty() and sid != b.home_sid() and not b.folk(sid).is_empty():
			far = b._make(0, site, {})
	b._take(0, far)
	was = String(far["name"])
	var gone := [String(far["key"])]
	b.villages = func(sid: int) -> Dictionary:
		var v := _village(sid).duplicate(true)
		if not v.is_empty():
			v["cast"]["residents"] = (v["cast"]["residents"] as Array).filter(func(r: Dictionary) -> bool: return not (String(r["id"]) in gone) and (gone.size() == 1 or String(r["age_band"]) == "child"))
		return v
	b.tend(0)
	_ok("PA9", String(far["name"]) != was and String(far["late"]) == was and String(far["state"]) == "taken", "the same in a village", [was, far["name"], far["town"]])
	gone.append(String(far["key"]))
	b.tend(0)
	_ok("PA9", String(far["state"]) == "closed" and _status(far) == "moot" and String(s.quest_log.get_entry(0, PlaceAskers.quest_id(far))["moot_line"]).contains(String(far["town"])), "nobody left there: the page closes and says so", s.quest_log.get_entry(0, PlaceAskers.quest_id(far)).get("moot_line", ""))


func _late() -> void:
	_world()
	var m := _taken("miners_trapped")
	var t := _card(m)
	_ok("PA10", int(t["due"]) == b.today() + 4 and String(t["due_what"]) != "" and String(t["if_late"]) != "", "the crew under the fall: the day, what falls on it, and what then", t)
	_days(4)
	b.tend(0)
	var still := _status(m)
	_days(1)
	b.tend(0)
	_ok("PA10", still == "active" and _status(m) == "failed", "on the fourth day he may still go, on the fifth it is over", [still, s.quest_log.get_entry(0, PlaceAskers.quest_id(m))["outcome_note"]])


func _notice() -> void:
	_world()
	var m := {}
	for _d in 12:
		b.tend(0)
		for x: Dictionary in _open():
			if String(x["state"]) == "posted" and m.is_empty():
				m = x
		if not m.is_empty():
			break
		_days(1)
	var hangs := s.quest_board.notices(0).filter(func(n: Dictionary) -> bool: return String(n["quest_id"]) == PlaceAskers.quest_id(m))
	_ok("PA11", hangs.size() == 1 and String(hangs[0]["offer"]).contains(String(m["name"])) and b.opens(0, String(m["key"])).is_empty() and b.rows(0, String(m["key"])).is_empty(), "a notice signed with a name hangs at the board, and that day they say nothing of themselves", hangs)
	var copy := m.duplicate(true)
	var said := {}
	var waited := 0
	while said.is_empty() and waited < 5:                 # (not on a day on which another new notice is hung)
		_days(1)
		b.tend(0)
		waited += 1
		said = b.opens(0, String(m["key"]))
	_ok("PA11", waited <= 3 and String(said.get("text", "")) != "" and not s.quest_board.notices(0).any(func(n: Dictionary) -> bool: return String(n["quest_id"]) == PlaceAskers.quest_id(m)), "unread, they say it themselves on the next day that brings no other, and it hangs there no more", [waited, said])
	m.merge(copy, true)
	var took := s.quest_board.accept(0, PlaceAskers.quest_id(m))
	var t := _card(m)
	_ok("PA11", bool(took["ok"]) and String(t.get("aim", "")).contains(String(m["name"])) and String(t["aim"]).contains(String(m["town"])) and b.rows(0, String(m["key"])).size() == 1, "read: the journal says whom to ask and where, and they can be asked", t)
	b.answer(0, String(m["key"]), "ask:" + String(m["site"]))
	b.answer(0, String(m["key"]), "take:" + String(m["site"]))
	_ok("PA11", String(m["state"]) == "taken" and String(_card(m)["aim"]).contains(String(m["place"])) and (s.quest_log.accepted_entry(0, PlaceAskers.quest_id(m))["notes"] as Array).size() == 2, "and the same page goes on", _card(m))


func _page() -> void:
	_world()
	var site := ""
	for id: String in b._ids():
		if site == "" and not b.folk(SiteDungeonStory._near_id(b._near(id))).is_empty() and not PlaceAskers._lord_packs(s, id).is_empty():
			site = id
	s.record_site_dungeon_progress(0, site, "take_errand")
	b.tend(0)
	var m := b.matter(0, site)
	_ok("PA12", not m.is_empty() and String(m["state"]) == "taken" and String(m["name"]) != "" and _status(m) == "active", "taken from the page: it is somebody's now, and in the journal", m)


func _other_theme() -> void:
	_world()
	var m := _taken()
	var here := b.asks_text(0, m)
	ThemeData.set_active("prehistoric")
	var d := PlaceAskers.data()
	var errs := PlaceAskers.validate(d, _reasons())
	var there := b.asks_text(0, m)
	var base: Dictionary = DataRoot.load_json(PlaceAskers.REL)
	var same := (d["reasons"] as Dictionary).keys().filter(func(id: String) -> bool: return String(d["reasons"][id]["ask"]) == String(base["reasons"][id]["ask"]))
	var iron := RegEx.create_from_string("(?i)\\b(cart|coin|coins|sword|horse|silver|gold|letter|book|lantern|lanterns|market|church|saint|table|papers|barn|miller)\\b")
	var odd: Array = []
	for k: String in d["kinds"]:
		for w: String in (d["kinds"][k] as Dictionary):
			if iron.search(String(d["kinds"][k][w])) != null:
				odd.append([k, w, iron.search(String(d["kinds"][k][w])).get_string()])
	for id: String in d["reasons"]:
		if iron.search(String(d["reasons"][id]["ask"])) != null:
			odd.append([id, iron.search(String(d["reasons"][id]["ask"])).get_string()])
	ThemeData.set_active("fantasy")
	_ok("PA13", errs.is_empty() and same.is_empty() and odd.is_empty() and there != here, "the other theme asks for the same 37 in its own words, and names nothing it has not", [errs, same, odd, there])

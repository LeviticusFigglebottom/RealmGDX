extends "res://tests/sk/test_sk_magic_tutor.gd"
## Cloud SK teachers and books, lived (docs/cloud/sk/reach/teachers.md): New Journey by its buttons, then by the keys: E
## on a person, the row in their talk, the card's buttons, the pack, F5 and F9. (The hands, the pack and the stall's
## boards are the tutor test's own.) In this world the realm is at war as he comes, and the smith has marched with the
## levy: nobody teaches smithing until he is back. The test sends the levy home first, as peace does.
## Helps, said here: the purse is filled; the hour is moved on (pass_minutes, the clock every wait uses) until a person is
## out of doors; the regard is set where a check is about regard; berries and herbs are put in the pack as gathered; the
## mark of a charge is put on the law's record and taken off again; his Lore is 3 before the shelf, 2 to be refused there.
##   TL0  before he has asked anybody, nothing has spoken of teachers
##   TL1  the smith, met on foot: E, "Would you show me ...", his price, two hours, and as far as the card said
##   TL2  a second lesson of him that day is refused in his words; a second person teaches, a third does not; after dawn he does
##   TL3  disliked: refused in his words, and no button to pay by; liked: cheaper
##   TL4  wanted by the watch: refused
##   TL5  the healer takes herbs in place of the coin
##   TL6  every lesson there is has its person, found on foot and asked by the key
##   TL7  one who has learned all they know is not offered it: no row
##   TL8  a book bought off a stall's boards, read from the pack once; not below ground
##   TL9  the rolls on the shelf of a house: looked at, too hard, then read where they stand, once
##   TL10 F5 and F9 keep the skill, who taught him today, what he has read and the book in the pack
## Planted: SK_TEACH_FAULT (sk_teach_fault.gd), the page's table.
## Run: godot --headless --path game --script res://tests/sk/test_sk_teachers_live.gd

const TFault := preload("res://tests/sk/sk_teach_fault.gd")

var b: SkillBook
var _DBG := OS.get_environment("SK_TEACH_DBG") != ""


func _t() -> ValleyTeachers:
	return ValleyTeachers.of(v)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("SK teachers live: %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 or checks < 11 else 0)


func _run() -> void:
	TFault.plant({})
	var j: Dictionary = await J.begin(self, "sk_teachers")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("TL0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	await J.frames(self, 30)
	slot = v.local_slot
	b = SkillBook.of(v.session)
	b.rules = b.rules.duplicate(true)
	TFault.plant(b.rules)
	var rw: Object = v.session.get(&"realm_watch")
	print("INFO away with the levy: %s" % [rw.get(&"absent_keys")])
	(rw.get(&"absent_keys") as Dictionary).clear()
	rw.call(&"_apply_absence")
	var only := OS.get_environment("SK_TEACH_ONLY")      # one part by itself, while working on it (then it cannot pass)
	for part: String in ["_quiet", "_smith", "_regarded", "_kind", "_all", "_stall_book", "_shelf", "_kept"]:
		if only == "" or part in only.split(","):
			await call(part)
	await _end(j)


func _purse(to: int) -> void:
	v.session.surfaces.credit_coin(slot, to - _coin())
	v.session.purse.reconcile(slot)


func _coin() -> int:
	return int(v.session.surfaces.coin_of(slot))


func _tick() -> int:
	return int(v.session.chronicle.get_tick())


func _day() -> int:
	return SkillTeachers.day_of(_tick())


func _facts() -> String:
	return str(_spec().get("facts", []))


## Where the day has a person now, by key; INF when they are not out.
func _where(key: String) -> Vector3:
	if key == ValleyMounts.MASTER_KEY:
		var m := ValleyTalk.of(v)._mounts()
		return m.master_pos if m != null and m.master_awake() else Vector3.INF
	var a := ValleyTalk.of(v)._residents().agent(key)
	return a.pos if a != null and a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] else Vector3.INF


## Walks up to `key` from a side that gives him the interact key, presses it, and presses the row that asks for `skill`.
## {met, row (its words), card}: the hour moves on by halves until they can be reached, `tries` of them.
func _ask(key: String, skill: String, tries := 60) -> Dictionary:
	var talk := ValleyTalk.of(v)
	var out := {"met": false, "row": "", "card": false, "at": 0}
	_t().close_card()
	await J.frames(self, 2)
	for _i in tries:
		for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var at := _where(key)
			if at == Vector3.INF:
				if _DBG and side == Vector3.RIGHT:
					var ag := talk._residents().agent(key)
					print("DBG %s not out: %s min %d tick %d cards %s modal %s" % [key, [ag.phase, ag.zone, ag.activity] if ag != null else null, ValleyLawLife.of(v).minute_of_day(v), _tick(), LJ.card_ids(v), v._is_any_modal_open()])
				break
			await LJ.walk_to(self, v, at + side * 1.1, 0.0)
			LJ.face(v, _where(key) if _where(key) != Vector3.INF else at)
			await J.frames(self, 3)
			var t := v.interact_target()
			if key != ValleyMounts.MASTER_KEY and String(t.get("key", "")) != key and String(t.get("id", "")) != "needs:healer":
				if _DBG:
					print("DBG %s at %s min %d: the key is for '%s'" % [key, at, ValleyLawLife.of(v).minute_of_day(v), v.interact_prompt()])
				continue
			await J.press(self, &"interact")
			await J.frames(self, 3)
			if _DBG:
				print("DBG  after: talk %s with '%s' cards %s" % [talk.is_open(), talk._resident_key(talk.talking), LJ.card_ids(v)])
			var row := ""
			if talk.is_open() and talk._resident_key(talk.talking) == key:
				out["met"] = true
				for turn: String in [TalkMenu.QUESTIONS, TalkMenu.GROUP + "lessons", TalkMenu.MORE, TalkMenu.GROUP + "lessons", TalkMenu.MORE, TalkMenu.GROUP + "lessons"]:      # lessons stand behind the questions (the talk's menu of 31 Dec), with many of them on the next leaf
					if talk.panel.choice_buttons().any(func(b: Button) -> bool: return String(b.get_meta(&"choice_id", "")) == ValleyTeachers.ASK + skill):
						break
					for btn: Button in talk.panel.choice_buttons():
						if String(btn.get_meta(&"choice_id", "")) == turn:
							btn.pressed.emit()
							break
					await J.frames(self, 3)
				for btn: Button in talk.panel.choice_buttons():
					if String(btn.get_meta(&"choice_id", "")) == ValleyTeachers.ASK + skill:
						row = btn.text
						btn.pressed.emit()
						break
				var put := talk.panel.choice_buttons().filter(func(btn: Button) -> bool: return String(btn.get_meta(&"choice_id", "")) in ["scene:row:later", "scene:row:refuse"])
				if row == "" and not put.is_empty():          # a matter of their own comes first (Marta's slate): put off, as a player does, and asked again
					(put[0] as Button).pressed.emit()
					await J.frames(self, 5)
					talk.close()
					await J.frames(self, 10)
					out["met"] = false
					continue
				var bye := talk.panel.choice_buttons().filter(func(btn: Button) -> bool: return String(btn.get_meta(&"choice_id", "")) == "farewell")
				if row == "" and String(talk.last_response.get("scene", "")) != "" and not bye.is_empty():      # her own scene: a goodbye, and the next time it is her usual page
					(bye[0] as Button).pressed.emit()
					await J.frames(self, 10)
					out["met"] = false
					continue
			elif _pick(_spec(), ValleyTeachers.ASK + skill).size() > 0:      # the healer's own card has the key
				out["met"] = true
				row = String(_pick(_spec(), ValleyTeachers.ASK + skill)["text"])
				LJ.press_card(v, ValleyTeachers.ASK + skill)
			await J.frames(self, 5)
			out["row"] = row
			out["at"] = ValleyLawLife.of(v).minute_of_day(v)
			out["card"] = _t().card() != null and _t().step() == "lesson"
			if talk.is_open():
				talk.close()
			if not bool(out["card"]):
				if not LJ.card_ids(v).is_empty():
					await _code(KEY_ESCAPE)
			await J.frames(self, 2)
			if bool(out["met"]):
				if not bool(out["card"]):
					print("INFO no lesson row at %s: %s, %s" % [key, talk.last_response.get("scene", ""), (talk.last_response.get("menu", []) as Array).map(func(r: Dictionary) -> String: return String(r["id"]))])
				return out
		ValleyLawLife.pass_minutes(v, 30)
		await J.frames(self, 6)
	return out


func _click(id: String) -> bool:
	var c := _t().card()
	if c == null:
		return false
	for i in 12:
		var btn := c.choice_button_at(i)
		if btn != null and String(btn.get_meta(&"choice_id", "")) == id:
			if btn.disabled:
				return false
			btn.pressed.emit()
			await J.frames(self, 4)
			return true
	return false


func _quiet() -> void:
	_gate("TL0", _t() != null and _t().last_line == "" and b.taught_on(slot, _day()).is_empty() and _t().card() == null, "nothing speaks of teachers before he asks", _t().last_line)


func _npc(key: String) -> int:
	return int(_store().person_by_key(StringName(key)))


func _smith() -> void:
	b.seed_slot(slot, {"levels": {"smithing": 10}})
	_regard(_npc("orin_forge"), 0)
	_purse(500)
	var met := await _ask("orin_forge", "smithing")
	var price := _pick(_spec(), "learn")
	var facts := _facts()
	var t0 := _tick()
	var would := int(b.lesson_would(slot, "smithing", 90, 660.0)["level"])
	var took := await _click("learn")
	_gate("TL1", bool(met.card) and String(met.row).contains("Would you show me") and String(price.get("hint", "")).contains("45 coppers") and facts.contains("about %d" % would) and facts.contains("%d, your own limit" % b.limit(slot, "smithing"))
		and took and _coin() == 455 and b.level(slot, "smithing") == would and would >= 13 and _tick() - t0 >= 110 and _t().last_line.contains("nail"),
		"the smith is met on foot, asked by a row in his talk, and teaches for coin and two hours", [met, price, facts, _coin(), b.level(slot, "smithing"), _tick() - t0, _t().last_line])

	# the same day: he will not; the innkeeper does; a third person does not
	var day := _day()
	var again := await _ask("orin_forge", "smithing")
	var said := String(_spec().get("body", ""))
	var shut := _pick(_spec(), "learn").is_empty()
	var same := _day() == day
	b.note_taught(slot, _day(), "orin_forge")      # (were it past dawn already, the check above says so)
	_regard(_npc("marta_quillfeather"), 0)
	var level := b.level(slot, "charm")
	var other := await _ask("marta_quillfeather", "charm")
	_regard(_npc("marta_quillfeather"), 0)        # (put off over her slate she thinks a little less of him; this row is about the day, not that)
	_t()._show_lesson(v)
	print("INFO her lesson: %s, '%s', %s coppers" % [_pick(_spec(), "learn"), _spec().get("body", ""), _coin()])
	var second := await _click("learn")
	b.note_taught(slot, _day(), "somebody")
	var third := SkillTeachers.check(b, slot, SkillTeachers.row_of("riding"), {"key": "x", "level": 70, "regard": 0, "wanted": false, "day": _day(), "coin": 999, "goods": 0})
	ValleyLawLife.pass_minutes(v, posmod(8 * 60 - ValleyLawLife.of(v).minute_of_day(v), 1440))
	await J.frames(self, 40)
	var morning := await _ask("orin_forge", "smithing")
	var open := bool(_pick(_spec(), "learn").get("enabled", false))
	_t().close_card()
	_gate("TL2", bool(again.card) and same and said.contains("done for today") and shut and bool(other.card) and second and b.level(slot, "charm") > level and String(third["reason"]) == "full"
		and bool(morning.card) and open and _day() > day, "once a day of one person, in his words; another still teaches; after dawn he does again",
		[again, same, said, other, second, third["reason"], morning, open])


func _regarded() -> void:
	var price := {}
	for at: Array in [["hated", -400], ["friend", 400]]:
		_regard(_npc("orin_forge"), int(at[1]))
		await _ask("orin_forge", "smithing")
		price[at[0]] = {"body": String(_spec().get("body", "")), "learn": _pick(_spec(), "learn"), "facts": _facts(), "clicked": await _click("learn") if at[0] == "hated" else false}
		_t().close_card()
	var full := SkillTeachers.price_cp(SkillTeachers.row_of("smithing"), b.level(slot, "smithing"), 0)
	_gate("TL3", String(price.hated.body).contains("lend a hammer") and (price.hated.learn as Dictionary).is_empty() and not bool(price.hated.clicked) and String(price.friend.learn.get("hint", "")).contains("%d coppers" % ceili(full * 0.5))
		and String(price.friend.facts).contains("A friend"), "one he dislikes is sent away in words, a friend pays half", price)

	var tr: TrialSim = StationCraft._cc(v.session, slot).trials
	tr.wanted_by_slot[slot] = true
	_t()._show_lesson(v)
	var wanted := String(_spec().get("body", ""))
	var none := _pick(_spec(), "learn").is_empty()
	_t().close_card()
	tr.wanted_by_slot.erase(slot)
	_t()._show_lesson(v)
	var free := not _pick(_spec(), "learn").is_empty()
	_t().close_card()
	_gate("TL4", wanted.contains("watch") and none and free, "nor one the watch is asking after", wanted)


func _kind() -> void:
	b._slots[slot].erase("taught")
	_regard(_npc("edyth_barrow"), 0)
	StationCraft.add_flora(v.session, slot, "herbs", 4)
	_purse(3)
	var level := b.level(slot, "medicine")
	var met := await _ask("edyth_barrow", "medicine")
	var poor := not bool(_pick(_spec(), "learn").get("enabled", true))
	var gave := await _click("favour")
	_gate("TL5", bool(met.card) and poor and gave and StationCraft.flora_count(v.session, slot, "herbs") == 0 and _coin() == 3 and b.level(slot, "medicine") > level,
		"the healer takes four bunches of herbs from one who has no coin", [met, poor, gave, _coin(), level, b.level(slot, "medicine")])
	_purse(500)


func _all() -> void:
	var trail: Array = []
	var bad: Array = []
	for r: Dictionary in SkillTeachers.rules()["lessons"]:
		var key := String(r["who"][0][0])
		var sk := String(r["skill"])
		b._slots[slot].erase("taught")
		b.seed_slot(slot, {"levels": {sk: 5}})
		var met := await _ask(key, sk, 80)
		if _npc(key) != 0:
			_regard(_npc(key), 100)
		_t()._show_lesson(v)
		var ok := bool(met.card) and bool(_pick(_spec(), "learn").get("enabled", false)) and String(_spec().get("title", "")) != ""
		if ok and key == ValleyMounts.MASTER_KEY:
			ok = await _click("learn") and b.level(slot, sk) > 5
		var p := v.player_actor.global_position
		trail.append("%s: %s %02d:%02d (%d, %d)" % [sk, key, int(met.at) / 60, int(met.at) % 60, roundi(p.x), roundi(p.z)])
		print("INFO %s '%s'" % [trail[-1], met.row])
		if not ok:
			bad.append([sk, met, _spec().get("body", "")])
		_t().close_card()
		await J.frames(self, 2)
	var heir := func() -> int: return ValleyTeachers._asks(v, "odile_vane").size()
	var before: int = heir.call()
	_store().extra[_npc("edyth_barrow")]["away"] = "levy"
	var while_away: int = heir.call()
	(_store().extra[_npc("edyth_barrow")] as Dictionary).erase("away")
	_gate("TL6", bad.is_empty() and trail.size() == 12 and before == 0 and while_away == 1, "every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away",
		"wrong %s; %s; heir %d -> %d" % [bad, trail, before, while_away])
	b.seed_slot(slot, {"levels": {"stewardship": 50}})
	var done := await _ask("rowan_ash", "stewardship", 80)
	_t().close_card()
	b.seed_slot(slot, {"levels": {"stewardship": 5}})
	_gate("TL7", bool(done.met) and String(done.row) == "" and not bool(done.card), "one who has outgrown the clerk is not offered his lesson", done)


func _books_held() -> Array[ItemModel]:
	var out: Array[ItemModel] = []
	for it: ItemModel in v.valley_gear.gear.ledger.list_items(slot):
		if SkillTeachers.book_of(it.base_id) != "":
			out.append(it)
	return out


var _wants := ""                       # the book the market has that day


## The minutes until ten in the morning of the first day on which the market has such a book (0: now; -1: never).
func _until_a_book() -> int:
	var shop := ItemTrade.open(v.session, slot, "market")
	var ctx := GearMaker.context(v.session, shop.place & 0x7FFFFFFF)
	for k in 60:
		var week := shop._week() + k
		var plan := ItemSources.shop_plan("market", shop.place & 0x7FFFFFFF, week, v.session.world_seed, shop.population(), String(ctx["biome"]), String(ctx["culture"]))
		if plan.any(func(e: Dictionary) -> bool: return SkillTeachers.book_of(String(e["base"])) != ""):
			_wants = "kit." + String((plan.filter(func(e: Dictionary) -> bool: return SkillTeachers.book_of(String(e["base"])) != "")[0] as Dictionary)["base"])
			var day := maxi(week * ItemSources.DAYS, shop.p_day() + (0 if ValleyLawLife.of(v).minute_of_day(v) < 600 else 1))
			if day / ItemSources.DAYS == week:
				return day * 1440 + 600 - _tick()
	return -1


func _stall_book() -> void:
	var wait := _until_a_book()
	var left := wait
	while left > 0:
		ValleyLawLife.pass_minutes(v, mini(left, 720))
		left -= 720
		await J.frames(self, 20)
	ValleyLawLife.pass_minutes(v, posmod(600 - ValleyLawLife.of(v).minute_of_day(v), 1440))
	await J.frames(self, 80)
	_purse(500)
	var w := await _any_boards(_wants)      # the market's boards are shared out among its stalls: the one that lays the book
	var opened := w != null
	var key := ""
	if w != null:
		var things := w.their_things()
		for i in things.size():
			if SkillTeachers.book_of(things[i].base_id) != "":
				key = "their:%d" % i
		await _deal(w, key)
		await _shut(w)
	var got := _books_held()
	if got.is_empty():
		_gate("TL8", false, "a book is bought at a stall", "waited %d days, boards %s, '%s'" % [wait / 1440, opened, key])
		return
	var it := got[0]
	var id := SkillTeachers.book_of(it.base_id)
	var row: Dictionary = b.rules["books"][id]
	b.seed_slot(slot, {"attrs": {String(row["attr"]): int(row["min"])}, "levels": {String(row["skill"]): 3}})
	var xp0 := b.xp(slot, String(row["skill"]))
	var paid := 500 - _coin()
	v._in_dungeon = true
	ValleyTeachers.open_book(v, id)
	var dark := _pick(_spec(), "read")
	_t().close_card()
	v._in_dungeon = false
	var use := await _use_from_pack(it.item_id)
	var page := _t().card() != null and _t().step() == "book"
	var t0 := _tick()
	var read := await _click("read")
	var gained := b.xp(slot, String(row["skill"])) - xp0
	var took := _tick() - t0
	await _use_from_pack(it.item_id)
	var again := _pick(_spec(), "read")
	_t().close_card()
	_gate("TL8", paid > 0 and String(use.verb) == "Read it" and page and read and gained > 100.0 and took >= 110 and not bool(dark.get("enabled", true)) and String(dark.get("hint", "")).contains("dark")
		and not bool(again.get("enabled", true)) and String(again.get("hint", "")).contains("what there is in it") and v.valley_gear.gear.ledger.get_item(slot, it.item_id) != null,
		"%s is bought at a stall, read from the pack once, and stays; not below ground" % it.display_name, [wait / 1440, paid, use, page, gained, took, dark.get("hint", ""), again])


func _shelf() -> void:
	var hv := ValleyLife.of(v).provider("home_visits") as HomeVisits
	var h: Dictionary = hv.homes(v)["cottage_n"]
	ValleyLawLife.pass_minutes(v, posmod(11 * 60 - ValleyLawLife.of(v).minute_of_day(v), 1440))
	await J.frames(self, 40)
	var door: Vector3 = h["door"]
	await LJ.walk_to(self, v, door + (h["out"] as Vector3) * 1.3, 0.0)
	LJ.face(v, door)
	await J.frames(self, 4)
	await J.press(self, &"interact")
	await J.frames(self, 4)
	var in_ok := LJ.press_card(v, "go_in")
	await J.frames(self, 40)
	var at := Vector3.INF
	for lk: Dictionary in h["looks"]:
		if HomeVisits.plain_kind(String(lk["kind"])) == "books":
			at = lk["pos"]
	v.world.teleport_player(v.player_actor, at + Vector3(0, 0.1, 0))
	await J.frames(self, 6)
	var first := v.interact_prompt()
	await J.press(self, &"interact")
	await J.frames(self, 4)
	var said := hv.last_text
	var second := v.interact_prompt()
	b.seed_slot(slot, {"attrs": {"lore": 2}, "levels": {"stewardship": 5}})
	await J.press(self, &"interact")
	await J.frames(self, 4)
	var hard := _pick(_spec(), "read")
	_t().close_card()
	b.seed_slot(slot, {"attrs": {"lore": 3}})
	await J.frames(self, 4)
	await J.press(self, &"interact")
	await J.frames(self, 4)
	var read := await _click("read")
	await J.frames(self, 4)
	var after := v.interact_prompt()
	_gate("TL9", in_ok and first.contains("Look at the books") and said.contains("Rowan Ash") and second.contains("Rolls of a Well-Run Estate") and not bool(hard.get("enabled", true)) and String(hard.get("hint", "")).contains("Lore 3")
		and read and (b.state(slot)["read"] as Array).has("estate_rolls") and b.level(slot, "stewardship") > 5 and after.contains("Look at the books"),
		"the rolls on the shelf of the Hartley house are read where they stand, once", [in_ok, first, said, second, hard, read, b.level(slot, "stewardship"), after])
	await LJ.walk_to(self, v, door + (h["out"] as Vector3) * 2.0, 0.0)


func _kept() -> void:
	b.note_taught(slot, _day(), "orin_forge")
	var look := func() -> String: return str([b.taught_on(slot, _day()), b.state(slot)["read"], b.level(slot, "smithing"), b.level(slot, "stewardship"), b.level(slot, "charm"), _books_held().size(), _coin()])
	var was: String = look.call()
	await J.press(self, &"quick_save")
	await J.frames(self, 30)
	b._slots[slot].erase("taught")
	b._slots[slot]["read"] = []
	b.seed_slot(slot, {"levels": {"smithing": 0, "stewardship": 0, "charm": 0}})
	for it: ItemModel in _books_held():
		v.valley_gear.gear.ledger.remove_item(slot, it.item_id)
	_purse(1)
	var spoilt: String = look.call()
	await J.press(self, &"quick_load")
	await J.frames(self, 60)
	b = SkillBook.of(v.session)
	var now: String = look.call()
	_gate("TL10", was == now and spoilt != was and was.contains("orin_forge") and was.contains("estate_rolls") and _books_held().size() >= 1, "F5 and F9 keep the lessons, the day's teachers, what was read and the book", "%s -> %s" % [was, now])

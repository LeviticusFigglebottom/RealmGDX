extends SceneTree
## The page "Companions & Holdings" and the journal's "Worth having" over a journey's own records: the lanes' own functions (shops and
## stalls cloud W, house and household lane N, wishes cloud PR), a shop leased by clicks at its counter, the pages opened by their keys.
##   HL1 who owns nothing and courts nobody: no holding, and no tab that says one could
##   HL2 the shop he leased stands there with its own name, till and what he laid on its shelves; no week before one is reckoned
##   HL3 quick save and quick load: the same page, word for word
##   HL4 two weeks on: the lane's last week, with its day
##   HL5 rent he owes: said with the sum, and the way to where it is paid is a mark on the map; HL6 planted: paid, the page is silent
##   HL7 whom he courts has a tab from then on, with the place of their custom at this hour
##   HL8 what he was told is worth having stands in the journal with its price; HL9 laid aside there it is gone, and after a load too
##   godot --headless --path game --script res://tests/ui/test_holdings_live.gd
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const DAY := 1440

var p: QP
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String, detail := "") -> void:
	_passed += 1 if cond else 0
	_failed += 0 if cond else 1
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", msg, "" if cond or detail == "" else "  -- " + detail])


func _tl() -> TownLife:
	return ValleyLife.of(p.v).provider("townlife") as TownLife


func _find(n: Node, what: GDScript) -> Control:
	if is_instance_of(n, what):
		return n as Control
	for c: Node in n.get_children():
		var got := _find(c, what)
		if got != null:
			return got
	return null


## Opens a page by its key and hands its screen over.
func _open(action: StringName, what: GDScript) -> Control:
	await p.close_all()
	await p.press(action)
	await p.frames(8)
	var scr := _find(p.v, what)
	return scr if scr != null and scr.is_visible_in_tree() else null


static func _text(n: Node) -> String:
	var out := ""
	for c: Node in n.find_children("*", "", true, false):
		if (c is Label or c is Button) and (c as Control).is_visible_in_tree():
			out += String(c.get(&"text")) + "\n"
	return out


func _button(n: Node, node_name: String) -> Button:
	var b := n.find_child(node_name, true, false) as Button
	return b if b != null and b.is_visible_in_tree() else null


func _holding(id: String) -> String:
	var scr := await _open(&"open_companions", CompanionsPropertyScreen) as CompanionsPropertyScreen
	if scr == null:
		return "the page did not open"
	scr.select_tab(&"properties")
	scr.select_holding(id)
	await p.frames(3)
	return _text(scr)


func _click(id: String) -> bool:
	var ok := p._press_on(p.card(), id) if p.card_open() else false
	await p.frames(4)
	return ok


func _visit(b: Dictionary) -> bool:
	await p.close_all()
	var at: Vector3 = b["pos"]
	for off: Vector3 in [Vector3(0, 0, 1.4), Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, -1.4)]:
		await p.run_to(at + off)
		LJ.face(p.v, at)
		await p.frames(2)
		if String(p.v.interact_target().get("id", "")) == "town:" + String(b["bid"]):
			await p.press(&"interact")
			await p.frames(4)
			return p.card_open()
	return false


func _wishes_page() -> JournalScreen:
	var jr := await _open(&"open_journal", JournalScreen) as JournalScreen
	if jr != null:
		jr.select_tab(&"rumours")
		await p.frames(3)
	return jr


func _shop() -> Dictionary:
	for b: Dictionary in _tl().businesses(p.v):
		if String(b["sid"]) == TownLife.VALLEY_SID and String(b["kind"]) == "general_shop":
			return b
	return {}


func _pass_days(n: int) -> void:
	await p.close_all()
	for _i in n:
		ValleyOrientation.pass_minutes(p.v, DAY)
		await p.frames(20)
	await p.close_all()


func _entry(bid: String) -> Dictionary:
	return TownOwn.entry(TownLifeLog.of(p.v.session).part(p.v.local_slot, "own"), bid)


func _run() -> void:
	p = QP.new(self, "holdings_live")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		_ok(false, "HL0 The Open World begins", str(b))
		quit(1)
		return
	await p.frames(30)
	var slot := p.v.local_slot
	var scr := await _open(&"open_companions", CompanionsPropertyScreen) as CompanionsPropertyScreen
	_ok(scr != null and scr.get_holdings().is_empty() and not (&"household" in scr.get_tab_order()) and _button(scr, "Tab_household") == null,
		"HL1 who owns nothing and courts nobody finds neither", str([scr, scr.get_holdings() if scr != null else [], scr.get_tab_order() if scr != null else []]))

	p.v.session.surfaces.credit_coin(slot, 900)            # HARNESS: savings, so that the lease is not what is tried here
	p.v.session.purse.reconcile(slot)
	await p.close_all()
	ValleyOrientation.pass_minutes(p.v, posmod(10 * 60 - posmod(ValleyOrientation.visible_minute(p.v), DAY), DAY))
	await p.frames(60)
	var shop := _shop()
	var bid := String(shop["bid"])
	for _i in 24 * 8:
		if _tl().is_open_now(p.v, shop):
			break
		ValleyOrientation.pass_minutes(p.v, 60)
		await p.frames(4)
	await _visit(shop)
	await _click("act:haggle")
	await _click("act:odd_job")
	await _click("buy")
	await _click("buy:grain_sack")
	for _i in 8:
		if int(_tl().state_of(p.v, shop).get("friend", 0)) >= int(TownOwn.cfg("lease")["friend"]):
			break
		await _click("buy:trail_bread")
	await _click("back")
	await _click("own:lease:" + bid)
	await _click("own:store:" + bid)
	await _click("own:put:grain:" + bid)
	var e := _entry(bid)
	var laid := int(TownOwnTrade.store_view(p.v, slot, bid).get("grain", 0))
	var id := "shop:" + bid
	var said := await _holding(id)
	_ok(not e.is_empty() and laid > 0 and said.contains(ScreenWords.noun(String(e["name"]))) and said.contains("%d grain" % laid) and said.contains(ScreenWords.w("screen.holdings.no_week")),
		"HL2 the shop he leased, with what he laid on its shelves", "%s, laid %d: %s" % [str(e), laid, said])

	await p.close_all()
	await p.press(&"quick_save")
	await p.frames(10)
	(TownLifeLog.of(p.v.session).part(slot, "own")["owned"] as Dictionary).erase(bid)
	var gone := await _holding(id)
	await p.close_all()
	await p.press(&"quick_load")
	await p.frames(60)
	var again := await _holding(id)
	_ok(again == said and gone != said, "HL3 after a quick load the same page, word for word", "%s\n   was %s" % [again, said])

	await _pass_days(14)
	said = await _holding(id)
	e = _entry(bid)
	var row: Dictionary = {}
	for r: Dictionary in TownOwnTrade.holdings(p.v.session, slot):
		row = r if r["id"] == id else row
	var week: Dictionary = row.get("week", {})
	_ok(not week.is_empty() and said.contains(ChronicleFormat.format_due_day(int(week["tick"]))) and said.contains("%d copper" % int(week["takings"])) and said.contains("%d copper" % int(week["net"]))
		and int(week["tick"]) <= int(p.v.session.chronicle.call(&"get_tick")), "HL4 two weeks on, the last week with its day", "%s: %s" % [str(week), said])

	e["late"] = 1                                         # HARNESS: a week in which the rent was not to be had
	e["owed"] = maxi(1, int(e["rent"]))
	var owed := int(e["owed"])
	said = await _holding(id)
	scr = _find(p.v, CompanionsPropertyScreen) as CompanionsPropertyScreen
	var cure := _button(scr, "ShowCureBtn")
	var first := String(scr.get_holdings()[0]["urgent"])
	if cure != null:
		cure.pressed.emit()
		await p.frames(6)
	var map := _find(p.v, MapScreen) as MapScreen
	_ok(first.contains(str(owed)) and said.contains(first) and cure != null and map != null and map.is_visible_in_tree() and map.own_marks.any(func(m: Dictionary) -> bool: return bool(m["asked"])),
		"HL5 rent he owes is said with its sum, and where it is paid is shown on the map: " + first, str([cure, map, map.own_marks if map != null else []]))
	e["late"] = 0
	e["owed"] = 0
	said = await _holding(id)
	_ok(not said.contains("\u25b2"), "HL6 planted: with the rent paid nothing presses", said)

	await p.close_all()
	var a := p.v.ai_director.residents.agent("orin_forge")
	var vf := ValleyFamily.of(p.v)
	vf._ensure_suitor(slot, ValleyTalk.of(p.v)._person_for({"key": a.key, "name": a.speaker, "role": "", "age": a.age}))     # HARNESS: he has asked
	scr = await _open(&"open_companions", CompanionsPropertyScreen) as CompanionsPropertyScreen
	var tab := _button(scr, "Tab_household")
	if tab != null:
		tab.pressed.emit()
		await p.frames(3)
	var home := ValleyHousehold.household(p.v.session, slot)
	var habit := String(home["people"][0]["habit"].get("text", "")) if not home.is_empty() else ""
	said = _text(scr)
	_ok(tab != null and habit != "" and said.contains(habit) and said.contains(String(home["people"][0]["name"])), "HL7 whom he courts has a tab from then on: " + habit, said)

	await p.close_all()
	p.v.session.surfaces.credit_coin(slot, 3000)          # HARNESS: coin enough for something to be named to him
	p.v.session.purse.reconcile(slot)
	for _i in 20:
		if not StoryWishes.wishes(p.v.session, slot).is_empty():
			break
		await _pass_days(1)
	var told := StoryWishes.wishes(p.v.session, slot)
	var jr := await _wishes_page()
	var w: Dictionary = told[0] if not told.is_empty() else {}
	var head := ScreenWords.w("screen.journal.sec_wishes")
	if jr != null and not w.is_empty():
		jr.select_entry_by_id("wish:" + String(w["id"]))
		await p.frames(3)
	var book := _text(jr) if jr != null else ""
	_ok(not w.is_empty() and book.contains(head) and book.contains(VoiceWords.money(int(w["price"]))) and book.contains(String(w["who"])),
		"HL8 what he was told is worth having stands in the journal: " + String(w.get("title", "")), "%s: %s" % [str(told), book])
	var aside := _button(jr, "WishAside") if jr != null else null
	var was_there := aside != null                 # (the load frees the page and its buttons)
	if was_there:
		aside.pressed.emit()
		await p.close_all()
		await p.press(&"quick_save")
		await p.frames(10)
		await p.press(&"quick_load")
		await p.frames(60)
		jr = await _wishes_page()
	var left := StoryWishes.wishes(p.v.session, slot)
	_ok(was_there and jr != null and left.size() == told.size() - 1 and left.all(func(x: Dictionary) -> bool: return x["id"] != w["id"])
		and _text(jr).contains(head) == (not left.is_empty()) and not jr.select_entry_by_id("wish:" + String(w["id"])), "HL9 laid aside by its button it is gone, after a load too", str([was_there, left]))
	print("HOLDINGS_LIVE_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)

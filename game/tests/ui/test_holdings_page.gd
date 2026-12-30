extends SceneTree
## What he owns, on the page "Companions & Holdings" (HoldingsBook, CompanionsPropertyScreen, MapScreen): one of each kind, the numbers of
## the lane's own record, the most pressing first with what stops it, by the pad at the largest text, and shown on the map.
## HP3, HP7, HP9 are planted. Headless: --script res://tests/ui/test_holdings_page.gd

const HostT := preload("res://ui/screens/player_screens_host.gd")
const Reach := preload("res://polish/pad_reach_audit.gd")
const Lane := preload("res://tests/ui/holdings_lane.gd")
const LANE: Array[String] = ["res://tests/ui/holdings_lane.gd"]
const DAY := 1440

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	_passed += 1 if cond else 0
	_failed += 0 if cond else 1
	print("  [%s] %s" % ["PASS" if cond else "FAIL", msg])


static func _rows() -> Array[Dictionary]:
	var week := {"tick": 14 * DAY, "takings": 131, "goods": 23, "wages": 12, "rent": 28, "tax": 7, "robbed": 0, "net": 61}
	return [
		{"id": "shop:valley:general_shop", "kind": "shop", "name": "The Painted Cart", "town": "Belorgard", "sid": "valley", "pos": Vector3(12, 0, -40), "till": 112, "week": week,
			"hands": [{"name": "Frey", "wage": 12, "trait": "quick"}], "stock": [{"good": "grain", "n": 3}], "owed": 0, "lost_in_days": -1, "urgent": ""},
		{"id": "stall:s7:own:tailor", "kind": "stall", "name": "Galormar's Chalk-Mark Stall", "town": "Galormar", "sid": "s7", "pos": Vector3(300, 0, 90), "till": 5, "week": {}, "hands": [],
			"owed": 40, "lost_in_days": 3, "urgent": "The rent, 40 coppers, to the reeve at Galormar, in three days.", "cure_pos": Vector3(310, 0, 95)},
		{"id": "house:12", "kind": "house", "name": "Oaklane Cottage", "town": "Belorgard", "sid": "valley", "pos": Vector3(-20, 0, 15), "till": -1, "week": {}, "hands": [], "owed": 0,
			"lost_in_days": -1, "urgent": "", "hearth": false, "lives_here": ["Maelis", "Odo"], "building_id": 12},
		{"id": "estate:1", "kind": "estate", "name": "Ashmead", "town": "Belorgard", "sid": "valley", "pos": Vector3(80, 0, 80), "till": 300, "week": week, "hands": [], "owed": 90, "lost_in_days": 14,
			"urgent": "The estate owes the exchequer 90 coppers: pay them at the deeds office in Belorgard within fourteen days."},
		{"id": "wood:s7", "kind": "wood", "name": "The Pines", "town": "Galormar", "sid": "s7", "pos": Vector3(420, 0, 120), "till": 0, "week": {}, "hands": [], "owed": 0, "lost_in_days": -1, "urgent": ""},
		{"id": "cart:3", "kind": "cart", "name": "A share in the carter's load", "town": "Galormar", "sid": "s7", "pos": null, "till": -1, "week": {}, "hands": [], "owed": 0, "lost_in_days": -1, "urgent": "",
			"where_text": "The cart is on the road to Halarmar, and back in two days.", "goods_text": "4 timber"},
	]


func _household(host: Control, scr: CompanionsPropertyScreen, session: Lane.Session, vp: SubViewport) -> void:
	host.open_screen(&"companions")
	scr.refresh()
	await _frames(2)
	var tab := scr.find_child("Tab_household", true, false) as Button
	var hints: Array[String] = []
	for tid: StringName in scr.get_tab_order():
		scr.select_tab(tid)
		await _frames(1)
		for w: String in ["ousehold", "court", "wed", "marr"]:
			if _text(scr).to_lower().contains(w):
				hints.append("%s: %s" % [tid, w])
	_ok(not tab.is_visible_in_tree() and not scr.select_tab(&"household") and hints.is_empty(), "HH1 before he has courted anybody nothing says that one can %s" % [hints])
	scr.clear_error()

	session.home = {"away_days": 4, "wedding": {"tick": 20 * DAY + 540, "place": "before the well at Galormar", "pos": Vector3(300, 0, 60)}, "people": [
		{"key": "c1", "name": "Odo", "rel": "child", "age": "Small yet.", "since_tick": 60 * DAY, "habit": {"text": "by the door", "pos": Vector3(1, 0, 1), "hour": 10}},
		{"key": "p0", "name": "Hild", "rel": "spouse", "since_tick": 5 * DAY, "ended_tick": 40 * DAY, "ended": "Died of the fever"},
		{"key": "s1", "name": "Maelis", "rel": "suitor", "age": "In her twenties.", "since_tick": 9 * DAY, "habit": {"text": "at the loom", "pos": Vector3(5, 0, 5), "hour": 10}}]}
	scr.refresh()
	scr.select_tab(&"household")
	await _frames(2)
	var said := _text(scr)
	_ok(tab.is_visible_in_tree() and said.contains("Maelis") and said.contains("9:00") and said.contains("before the well at Galormar") and said.contains("At this hour mostly at the loom") and said.contains("4 days"),
		"HH2 whom he courts: the wedding's day, hour and place; where they mostly are, said as a habit; how long he has been away")
	scr.select_person("p0")
	await _frames(1)
	said = _text(scr)
	_ok(said.contains("Hild") and said.contains(ChronicleFormat.format_due_day(40 * DAY)) and said.contains("Died of the fever") and not said.contains("At this hour"), "HH3 who has died stays, with the day, and has no hour any more")
	session.home["wedding"] = {}
	session.home["people"][2] = {"key": "s1", "name": "Maelis", "rel": "spouse", "since_tick": 20 * DAY, "habit": {}, "ill": {"since_tick": 30 * DAY, "text": "Maelis lies ill.", "sat_today": false, "healer": true}}
	scr.refresh()
	scr.select_person("s1")
	await _frames(2)
	said = _text(scr)
	_ok(tab.text.begins_with("\u25b2") and said.contains("Maelis lies ill.") and said.contains("not sat with them") and said.contains("healer"), "HH4 an illness is marked, and what he has done today and not")
	var reach: Dictionary = await Reach.reach(scr, vp, {})
	_ok((reach["unreachable"] as Array).is_empty(), "HH5 all of it by the pad %s" % [reach["unreachable_names"]])
	scr.select_person("c1")
	await _frames(1)
	(scr.find_child("ShowPersonBtn", true, false) as Button).pressed.emit()
	await _frames()
	_ok(host.active_screen_id() == &"map" and host.map_screen.own_marks.any(func(m: Dictionary) -> bool: return m["label"] == "Odo"), "HH6 shown on the map")
	session.home = {}
	scr.refresh()
	_ok(not scr.select_tab(&"household"), "HH7 planted: a family wiped takes the page with it, so a lane that forgets the dead is seen here")
	scr.clear_error()


static func _text(root_n: Node) -> String:
	var out := PackedStringArray()
	for n: Node in root_n.find_children("*", "", true, false):
		if (n is Label or n is Button) and (n as Control).is_visible_in_tree():
			out.append(String(n.get("text")))
	return "\n".join(out)


func _frames(n := 3) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.size_2d_override = Vector2i(1600, 900)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.gui_disable_input = false
	root.add_child(vp)
	var binder := InputBinder.new(true)
	binder.apply_slot_to_input_map(0)
	var session := Lane.Session.new()
	session.rows = _rows()
	var prog := ProgressionWorld.new(7701)
	prog.join_player(0, "Callum MacBain", 1400, 1001, 1001)
	var host: Control = HostT.new()
	host.manage_mouse_mode = false
	host.text_scale = 1.3
	vp.add_child(host)
	await _frames()
	host.bind_m7_m8(prog, null, null, null, null, {"player_slot": 0, "valley_session": session, "text_scale": 1.3})
	host.holdings_book = HoldingsBook.new(LANE)
	var scr: CompanionsPropertyScreen = host.companions_screen
	scr.book = HoldingsBook.new(LANE)
	scr.family = HouseholdBook.new(LANE)
	host.open_screen(&"companions")
	scr.select_tab(&"properties")
	await _frames()

	var told := session.rows
	var got := scr.get_holdings()
	_ok(got.size() == told.size(), "HP1 one of each kind, all %d on the page (%d)" % [told.size(), got.size()])
	_ok(got[0]["id"] == "stall:s7:own:tailor" and got[1]["id"] == "estate:1", "HP2 the one lost soonest stands first, then the next (%s, %s)" % [got[0]["id"], got[1]["id"]])
	var bad: Array[String] = []
	for r: Dictionary in told:
		bad.append_array(HoldingsBook.faults(r))
	var alone: Dictionary = told[1].duplicate()
	alone["urgent"] = "Somebody else may soon have the place."
	var silent: Dictionary = told[1].duplicate()
	silent["urgent"] = ""
	_ok(bad.is_empty() and HoldingsBook.faults(alone).size() == 1 and HoldingsBook.faults(silent).size() == 1,
		"HP3 each loss is said with the sum that stops it; planted, the danger alone %s and a loss not said %s" % [HoldingsBook.faults(alone), HoldingsBook.faults(silent)])

	var lost: Array[String] = []
	for r: Dictionary in told:
		scr.select_holding(String(r["id"]))
		await _frames(1)
		var said := _text(scr)
		var wanted: Array[String] = [String(r["name"]), String(r["urgent"]), String(r.get("where_text", "")), String(r.get("goods_text", ""))]
		for g: Dictionary in r.get("stock", []):
			wanted.append("%d %s" % [int(g["n"]), ValleySurfaces.display_name(StringName(String(g["good"]))).to_lower()])
		if int(r["till"]) >= 0:
			wanted.append("%d copper" % int(r["till"]))
		for k: String in r["week"]:
			if k != "tick" and int(r["week"][k]) != 0:
				wanted.append("%d copper" % int(r["week"][k]))
		if not (r["week"] as Dictionary).is_empty():
			wanted.append(ChronicleFormat.format_due_day(int(r["week"]["tick"])))
		for h: Dictionary in r["hands"]:
			wanted.append(String(h["name"]))
		for w: String in r.get("lives_here", []):
			wanted.append(w)
		for w: String in wanted:
			if w != "" and not said.contains(w):
				lost.append("%s: %s" % [r["id"], w])
	_ok(lost.is_empty(), "HP4 name, danger, till, the settled week with its day, hands and family of each are said %s" % [lost])
	scr.select_holding("house:12")
	await _frames(1)
	var words := _text(scr)
	_ok(not words.contains("storey") and not words.contains("Chest (") and not words.contains("Stewardship"), "HP5 nothing is left of the old deed's inner words")
	_ok(String((scr.find_child("Tab_properties", true, false) as Button).text).begins_with("\u25b2"), "HP6 the tab says by a sign that something presses")

	session.rows[0]["week"]["takings"] = 9999
	_ok(not _text(scr).contains("9999"), "HP7 planted: a number that changed since the page was read is seen as another")
	scr.refresh()
	scr.select_holding("shop:valley:general_shop")
	await _frames(1)
	_ok(_text(scr).contains("9999"), "HP7 opened again it says the lane's number")

	for r: Dictionary in told:
		scr.select_holding(String(r["id"]))
		await _frames(2)
		var reach: Dictionary = await Reach.reach(scr, vp, {})
		if not (reach["unreachable"] as Array).is_empty():
			_ok(false, "HP8 %s: not reached by the pad: %s" % [r["id"], reach["unreachable_names"]])
	_ok(true, "HP8 every holding and each of its buttons is reached by the pad at the largest text")

	scr.select_holding("stall:s7:own:tailor")
	await _frames(1)
	(scr.find_child("ShowCureBtn", true, false) as Button).pressed.emit()
	await _frames()
	var marks: Array[Dictionary] = host.map_screen.own_marks
	_ok(host.active_screen_id() == &"map" and marks.size() == 5 and marks.filter(func(m: Dictionary) -> bool: return m["asked"]).size() == 1,
		"HP9 from the page to the map: %d marks of his, one of them the one he asked for" % marks.size())
	session.rows.remove_at(4)
	host.open_screen(&"journal")
	host.open_screen(&"map")
	await _frames()
	_ok(host.map_screen.own_marks.size() == 4, "HP9 planted: a holding left out is missed on the map")

	session.rows.clear()
	host.open_screen(&"companions")
	scr.refresh()
	scr.select_tab(&"properties")
	await _frames()
	_ok(scr.get_holdings().is_empty() and _text(scr).contains("shop or a stall") and not String((scr.find_child("Tab_properties", true, false) as Button).text).begins_with("\u25b2"),
		"HP10 who owns nothing reads how one comes to something, and nothing presses")

	var deed: Dictionary = {"building_id": 12, "label": "Oaklane Cottage", "settlement_name": "Belorgard", "settlement_id": 1001, "tax_arrears_cp": 0, "hearth_home": true}
	var deeds: Array[Dictionary] = [deed]
	_ok(HoldingsBook.ordered(_rows(), deeds).size() == 6 and HoldingsBook.ordered([], deeds).size() == 1, "HP11 a house its lane tells of stands there once; one it does not know, by its deed")
	await _household(host, scr, session, vp)
	host.close()
	print("HOLDINGS_PAGE_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)

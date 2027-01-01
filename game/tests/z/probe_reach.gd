extends SceneTree
## Cloud Z, the lead's order of 1 January: the first evening and the first morning where it is NOT Belorgard. New Journey by its buttons, the
## place pressed on the page; then by feet and E through every kind of business of the town, its people, its beds, a save and a load. It
## judges nothing: it writes down what is there (REACH lines) and every word on the screen that speaks of Belorgard (HOME-WORD lines).
##   godot --headless --path game --script res://tests/z/probe_reach.gd -- --seed=5 --place=hamlet_1 [--life=0] [--arrival-only=1] [--planted=1]
## --planted=1: every journey begins on Belorgard's lane, as it did until 1 January.

const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const Eyes := preload("res://tests/z/reach_eyes.gd")

var D: RefCounted
var v: LivingValley
var E: RefCounted
var rec: Dictionary = {}
var lives: Array = []             # how many lives to step into the page shows: for Belorgard, and for the place chosen
var opt := {"seed": "5", "place": "hamlet_1"}


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			opt[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	_run.call_deferred()


func say(what: String, x: Variant = "") -> void:
	print("%s %s" % [what, str(x).left(1400).replace("\n", " / ")])


## Title, New Journey, a seed typed, the place pressed, Begin: each by its button.
func _begin() -> bool:
	D = TD.new(self, "reach_%s_%s" % [opt["seed"], opt["place"]])
	D.tmp = OS.get_user_data_dir().path_join("reach_%s_%s" % [opt["seed"], opt["place"]])
	DirAccess.make_dir_recursive_absolute(D.tmp)
	D.launcher = TD.FD.make_launcher(self, D.tmp, D.tag)
	await D.frames(4)
	var menu: Node = D.launcher.menu_node
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	await D.frames(3)
	var spin := menu.find_child("SeedSpin", true, false)
	if spin is SpinBox:
		(spin as SpinBox).value = int(opt["seed"])
	await D.frames(6)
	for _i in 4:                          # on to the page "Where you begin", by its button
		if menu.find_child("SettlementList", true, false) != null or menu.find_child("PlaceAndPeople", true, false) != null or menu.find_child("OriginDetail", true, false) != null:
			break
		(menu.find_child("WizardNextButton", true, false) as Button).pressed.emit()
		await D.frames(10)
	for _i in 1800:                       # the country is planned on a worker: the list stands when it is done
		if menu.find_child("SettlementList", true, false) != null:
			break
		await process_frame
	say("PAGE step", [menu.get("current_wizard_step"), menu.find_child("OriginDetail", true, false) != null, (menu.call(&"open_start_places", menu.call(&"_start_roster")) as Array).map(func(p: Dictionary) -> String: return "%s %s (%s)" % [p["place"], p["name"], p.get("kind")])])
	E.look("the page")
	var offered: Array = menu.find_children("Place_*", "", true, false).map(func(n: Node) -> String: return String(n.name))
	say("PAGE offers", offered)
	if opt["place"] == "drawn":                    # by the seed, out of all the page offers beside Belorgard
		var others: Array = (menu.call(&"open_start_places", menu.call(&"_start_roster")) as Array).filter(func(p: Dictionary) -> bool: return String(p["place"]) != "hub")
		if others.is_empty():
			return false
		opt["place"] = String(others[absi(hash("reach %s" % opt["seed"])) % others.size()]["place"])
	if opt["place"] in ["town", "village"]:       # by its size: the greatest the page offers, or the first village that is not Belorgard
		var ranks := ["Hamlet", "Village", "Town", "City"]
		var all: Array = (menu.call(&"open_start_places", menu.call(&"_start_roster")) as Array).filter(func(p: Dictionary) -> bool: return String(p["place"]) != "hub")
		all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return ranks.find(String(a["kind"])) > ranks.find(String(b["kind"])))
		if opt["place"] == "village":
			all = all.filter(func(p: Dictionary) -> bool: return String(p["kind"]) in ["Village", "Hamlet"])
		if all.is_empty():
			return false
		opt["place"] = String(all[0]["place"])
	lives.append(menu.find_children("Takeover_*", "", true, false).size())
	if opt["place"] != "hub":
		var card := menu.find_child("Place_" + String(opt["place"]), true, false)
		var pick := card.find_child("Choose", true, false) as Button if card != null else null
		say("PAGE button", [opt["place"], pick != null])
		if pick == null:
			return false
		pick.pressed.emit()
		await D.frames(3)
		say("PAGE chosen", menu.call(&"start_place"))
	await D.frames(6)
	E.look("the page, chosen")
	lives.append(menu.find_children("Takeover_*", "", true, false).size())
	if opt.has("life"):                   # the life of somebody of that place, by the button on his card: a grown one with a trade, if the page has him
		var cards: Array = menu.find_children("Takeover_*", "", true, false)
		say("PAGE lives", [cards.size(), cards.slice(0, 8).map(func(n: Node) -> String: return " ".join(n.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)))])
		if cards.is_empty():
			return false
		((cards[mini(int(opt["life"]), cards.size() - 1)] as Node).find_child("Choose", true, false) as Button).pressed.emit()
		await D.frames(6)
		say("PAGE life", [menu.call(&"_taking_over"), menu.find_child("ChosenLife", true, false) != null])
		E.look("the page, a life chosen")
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	await D.frames(8)
	for _i in 30:
		await physics_frame
	D.v = D.launcher.active_world as LivingValley
	v = D.v
	return v != null and v.session != null


func _card() -> Array:
	return Array(D.card_ids())


func _shut() -> void:
	for _i in 6:
		if _card().is_empty() and not v._is_any_modal_open():
			return
		if not await D.click("leave"):
			if not await D.click("close"):
				await D.press(&"ui_cancel")
		await D.frames(4)


func _run() -> void:
	ValleyArrival.planted_always_here = opt.has("planted")
	E = Eyes.new(self)
	if not await _begin():
		say("NO JOURNEY")
		quit(1)
		return
	await D.wait_ground()
	await D.frames(60)
	var d := SettlementServices.design_of(v)
	rec = SettlementPlanner.start_record(d, String(opt["place"]))
	_neighbours()
	var me: Vector3 = v.player_actor.global_position
	var off := Vector2(me.x, me.z).distance_to(rec.get("pos", Vector2.ZERO))
	say("ARRIVAL", ["chosen", rec.get("name", "Belorgard"), rec.get("tier"), "he stands %.0f m from its middle, %.0f m from Belorgard's" % [off, Vector2(me.x, me.z).length()]])
	for i in 5:
		for t: String in E.look("arrival"):
			say("  SCREEN", t)
		await D.frames(90)
	var line := OrientationLine.of(v.session)
	say("FIRST LINE", [line.status(0), line.current_step_id(0), "goal", v.hud.goal_text(), "hour %.1f" % TownLife.hour_of(v)])
	if opt.has("arrival-only"):
		await D.finish()
		quit(0)
		return
	await _town()
	for k: String in E.found:
		say("FOUND", [E.found[k], k])
	await D.finish()
	quit(0)


## The people of the country's towns have names too, and may share one with Belorgard's.
func _neighbours() -> void:
	var d := SettlementServices.design_of(v)
	for r: Dictionary in d.settlement_recs:
		for p: Dictionary in SettlementServices.cast_of(r, d.seed_val)["residents"]:
			for w: String in String(p.get("name", "")).split(" "):
				if not E.own.has(w):
					E.own.append(w)


func _town() -> void:
	var life := ValleyLife.of(v)
	var tl := life.provider("townlife") as TownLife
	var mine: Dictionary = {}
	for e: Dictionary in tl.towns(v):
		if String((e["town"] as Dictionary).get("name", "")) == String(rec["name"]):
			mine = e
	await D.run_to(LJ.ground(v, Vector3(rec["pos"].x, 0.0, rec["pos"].y)))
	var cr: Object = ValleyLawLife.of(v).towns_of(v)
	var tw: Variant = null
	for _i in 900:
		tw = cr.call(&"town", int(rec["settlement_id"])) if cr != null else null
		if tw != null and tw.live and not tw.agents.is_empty():
			break
		await physics_frame
	say("PEOPLE", [tw != null and tw.live, tw.agents.size() if tw != null else 0])
	say("HUD in the middle", [v.hud.goal_text(), D.prompt()])
	E.look("the square")
	# ---- every kind of business, once
	var done := {}
	for b: Dictionary in mine.get("businesses", []):
		if done.has(b["kind"]):
			continue
		done[b["kind"]] = true
		await D.go_to(b)
		await D.frames(6)
		var pr: String = D.prompt()
		await D.press(&"interact")
		await D.frames(4)
		var ids := _card()
		var body: Dictionary = tl.last_card if tl.card_open() else {}
		say("REACH shop", [b["kind"], b["name"], "%.1f h" % TownLife.hour_of(v), "prompt", pr, "card", ids, String(body.get("body", "")).left(200)])
		E.look("%s %s" % [b["kind"], b["name"]])
		for id: String in ids:
			if id.begins_with("act:") or id in ["buy", "beds", "work", "stake", "board"]:
				pass
		if ids.has("buy"):
			await D.click("buy")
			say("  wares", _card())
			E.look("%s wares" % b["kind"])
		await _shut()
	# ---- the people: three of them, their whole first page
	var st := SettlementTalk.of(v)
	var n := 0
	for a: Variant in (tw.agents if tw != null else []):
		if n >= 4 or String(a.age) == "child" or a.phase == SettlementCrowd.PH_INDOORS:
			continue
		await D.run_to(Vector3(a.pos.x, 0.0, a.pos.z), a.pos, 1.3)
		var opened: bool = st.use_key(String(a.key))
		await D.frames(6)
		if not opened:
			continue
		n += 1
		var r: Dictionary = st.last_response
		say("REACH talk", [a.key, String(a.r.get("role", "")), (r.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.get("text", ""))), (r.get("menu", []) as Array).map(func(m: Dictionary) -> String: return "%s=%s" % [m["id"], m["label"]])])
		E.look("talk with %s" % a.key)
		st.close()
		await D.frames(4)
	# ---- a bed
	var inn: Dictionary = TD.kinds_of(mine).get("inn", {})
	if inn.is_empty():
		say("REACH bed", "no inn in this town")
	else:
		await D.go_to(inn)
		await D.to_dusk()
		await D.go_to(inn)
		await D.press(&"interact")
		await D.frames(4)
		var ids2 := _card()
		say("REACH bed card", [D.prompt(), ids2, "%.1f h" % TownLife.hour_of(v)])
		E.look("the inn at dusk")
		if ids2.has("beds"):
			await D.click("beds")
			say("  beds", _card())
			var t0 := TownLife.now_min(v)
			for id: String in _card():
				if id.begins_with("buy:") and (TownModel.row_of(inn, id.substr(4)).get("use", {}) as Dictionary).has("sleep"):
					await D.click(id)
					break
			await D.frames(20)
			say("REACH slept", ["%.0f minutes" % (TownLife.now_min(v) - t0), "%.1f h" % TownLife.hour_of(v), v.player_actor.global_position])
		E.look("after the night")
		await _shut()
	say("FIRST LINE next morning", [OrientationLine.of(v.session).status(0), OrientationLine.of(v.session).current_step_id(0), v.hud.goal_text()])
	# ---- a save and a load
	var p0: Vector3 = v.player_actor.global_position
	var sv: Dictionary = v.action_quick_save(true)
	var ld: Dictionary = v.action_quick_load(true)
	await D.frames(60)
	await D.wait_ground()
	say("REACH save and load", [sv.get("ok"), ld.get("ok"), "%.1f m off" % v.player_actor.global_position.distance_to(p0)])
	E.look("after the load")
	await _morning(mine, tl)


## Opens the card of the town's first business of `kind` and clicks through `path`, reading each page; false when a step was not there.
func _at(mine: Dictionary, kind: String, path: Array) -> bool:
	var b: Dictionary = TD.kinds_of(mine).get(kind, {})
	if b.is_empty():
		say("REACH at", [kind, "none in this place"])
		return false
	await _shut()
	await D.go_to(b)
	await D.press(&"interact")
	await D.frames(4)
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	for id: String in path:
		if not _card().has(id):
			say("REACH at", [kind, "no '%s' on the card" % id, _card()])
			return false
		var ok: bool = await D.click(id)
		await D.frames(10)
		say("REACH at", [kind, id, ok, "card", _card(), String(tl.last_card.get("body", "")).left(300)])
		E.look("%s %s" % [kind, id])
	return true


## The morning after: a meal, a lesson, the notices, the healer, a theft, the map, the journal, a horse, a dungeon and back.
func _morning(mine: Dictionary, tl: TownLife) -> void:
	await D.press(&"rest_wait")                     # the shops open at nine and ten
	await D.frames(2)
	var rq := ValleyRest.of(v)
	for id: String in ["wait_midday", "wait_hour"]:
		if rq.card_open() and rq.choice_ids().has(id):
			rq._card.choice_selected.emit(id)
			await D.frames(6)
			break
	say("REACH waited", "%.1f h" % TownLife.hour_of(v))
	var inn := "inn" if TD.kinds_of(mine).has("inn") else "tavern"
	var p0 := TownLife.money_of(v.session, v.local_slot)
	var meals: Array = ["buy:hot_supper"] if inn == "inn" else ["buy:meat_pie"]
	await _at(mine, inn, ["buy"] + meals)
	say("REACH meal", ["purse", p0, TownLife.money_of(v.session, v.local_slot)])
	await _at(mine, inn, ["about:town"])
	for k: String in TD.kinds_of(mine):             # whoever teaches
		await _at(mine, k, [])
		if _card().has("school:ask"):
			await D.click("school:ask")
			await D.frames(6)
			say("REACH lesson", [k, _card(), v.hud_orchestrator.interaction_card.call(&"is_open")])
			E.look("lesson %s" % k)
			break
	await _at(mine, "apothecary", ["service:healer"])
	await _at(mine, "town_hall", ["act:read_notices"])
	await _at(mine, "guard_tower", ["service:watch"])
	await _shut()
	# ---- the map and the journal, by their keys
	for key: StringName in [&"open_map", &"open_journal", &"open_inventory", &"open_character"]:
		if not InputMap.has_action(key):
			say("REACH page", [key, "no such key"])
			continue
		await D.press(key)
		await D.frames(30)
		var got: PackedStringArray = E.look("page %s" % key)
		say("REACH page", [key, got.size(), " | ".join(got).left(1200)])
		for _i in 4:
			if not v._is_any_modal_open():
				break
			await D.press(&"ui_cancel")
			await D.frames(8)
	# ---- a horse
	var st: Dictionary = TD.kinds_of(mine).get("stable", {})
	var near := 0
	for h: Node in get_root().find_children("*", "HorseBody", true, false):
		if not st.is_empty() and (h as Node3D).global_position.distance_to(st["pos"]) < 60.0:
			near += 1
	say("REACH horse", ["a stable", st.get("name", "none"), "horses within 60 m of it", near, "owned", ValleyMounts.of(v).owns_horse(v.local_slot)])
	# ---- stealing in the open, and what the law says
	var law := ValleyLaw.of(v.session)
	say("REACH law before", [law.bounty(v.local_slot) if law != null else "no law", RealmLawLife.realm_of(v, int(rec["settlement_id"]))])
	await _at(mine, "smith", ["act:pinch_tools"])
	say("REACH law after", [law.bounty(v.local_slot) if law != null else "no law", v.hud.goal_text()])
	await _shut()
	# ---- a dungeon and back
	var c := Vector2(rec["pos"])
	var mouths: Array = SettlementEntrances.entrances_of(v).filter(func(e: Dictionary) -> bool: return int(e.get("slot", 0)) > 0)
	mouths.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["mouth"] as Vector2).distance_to(c) < (b["mouth"] as Vector2).distance_to(c))
	say("REACH dungeons", mouths.slice(0, 4).map(func(e: Dictionary) -> String: return "%s %.0f m" % [SettlementEntrances.site_name(e), (e["mouth"] as Vector2).distance_to(c)]))
	if mouths.is_empty():
		return
	var m: Dictionary = mouths[0]
	var out := SettlementEntrances.exit_point(m, v.world)
	await D.run_to(out, Vector3(m["mouth"].x, out.y, m["mouth"].y))
	await D.wait_ground()
	await D.frames(30)
	say("REACH at the mouth", [D.prompt(), v.hud.goal_text()])
	E.look("the dungeon's mouth")
	await D.press(&"interact")
	for _i in 1800:
		if v._in_dungeon and not SiteDescent.is_waiting(v):
			break
		await process_frame
	await D.frames(60)
	say("REACH below", [v._in_dungeon, D.prompt(), v.player_actor.global_position])
	E.look("below")
	if v._in_dungeon:
		v.action_toggle_dungeon()
		await D.frames(60)
		await D.wait_ground()
		say("REACH back above", [not v._in_dungeon, "%.0f m from the mouth" % Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z).distance_to(m["mouth"]), v.hud.goal_text()])
		E.look("above again")
	# ---- and home to bed, a second evening with the whole world about him
	await D.run_to(LJ.ground(v, Vector3(c.x, 0.0, c.y)))
	await D.frames(60)
	say("REACH at the end", [v.hud.goal_text(), "%.1f h" % TownLife.hour_of(v), OrientationLine.of(v.session).status(0)])

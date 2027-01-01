extends SceneTree
## Cloud X roles (docs/cloud/x/roles.md): the law in towns a player who has never seen Belorgard lives in. From New Journey, the
## country on (seed 5), by player commands (town_drive.gd says which: a run, E, the cards' buttons, F5/F9); the hours are
## passed by code where it says so (life_country.gd pass_to_hour).
##   LC0  the journey begins, with a village and a town in the country
##   LC1  every town has its watch, lock-up, court and alley by role; the pens stand clear of houses; the home valley's come
##        out of the same lookup, where they stood
##   in the village:
##   LC1b the watch sets out from where its people are, not from where they were last seen
##   LC2  PLANTED FAULT: with its people blind, a theft from a stall is charged to nobody there and then
##   LC3  a theft from a stall or a shop, seen by its own people, is charged, and the sheet says where
##   LC4  the village's own watch comes, and the arrest card is that village's
##   LC4b until then the village's keepers meet him by their nature (SP S26, the one rule): shut, half as dear again, or a warning;
##        the cards are opened where he stands, the watch being seconds away. PLANTED FAULT: keepers who do not look serve as before
##   LC5  paid: the purse is lighter by the fine, the sheet is clean and the warrant closed
##   in the town:
##   LC6  the next theft is charged there; F5 and F9 keep the sheet, the place and the warrant
##   LC3w the theft's row says beforehand whether the seller will see it
##   LC7  going quietly is a cell by the town's own lock-up; its card names the town
##   LC8  F5 and F9 in the cell keep the sentence and the place; sat out, he is let out there
##   LC9  another theft; the court is a row on the card of the town's own court house; a plea is heard and closes the sheet
##   LC10 whose watch asks: its own town at once, another of the same realm a day later, another realm never (the realms staged)
##   LC11 the store keeps few of the country's people, and none of them spends an evening in Belorgard
##   godot --headless --path game --script res://tests/life/test_life_law_country.gd

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null
var last_theft := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _slot() -> int:
	return c.v.local_slot


## Where the watch would set out from: the body of every townsman stands where their day has them, indoors and never drawn too.
## (Selomar, seed 10: the watchman was indoors, their body at the map's middle, 601 m off, and nobody ever came for a thief.)
func _bodies() -> void:
	var crowd := SettlementTalk.crowd_of(c.v)
	var pu: Object = c.v._deeds_presenter().pursuit
	pu.crowd = crowd
	var unseen := 0
	var was_off := 0                    # PLANTED: without the pursuit's own look, so many are somewhere else
	var off: Array = []
	for a: SettlementCrowd.Agent in crowd._all:
		if a.drawn or a.held:
			continue
		unseen += 1
		was_off += int(Vector2(a.pos.x, a.pos.z).distance_to(a.pos2) > 1.0)
		var b: SettlementCrowd.Agent = pu.agent(null, a.key)
		if b == null or Vector2(b.pos.x, b.pos.z).distance_to(b.pos2) > 0.1:
			off.append(a.key)
	c.gate("LC1b", unseen >= 10 and was_off > 0 and off.is_empty(), "whoever is out of sight still has a place the watch can set out from", "%d unseen, %d of them elsewhere before, off %s" % [unseen, was_off, str(off.slice(0, 4))])


## One theft in `rec`'s town where most eyes are: from a manned stall, else the thief's act of an open shop. True when a deed
## was done.
func _steal(rec: Dictionary, skip := {}) -> bool:
	var v: LivingValley = c.v
	var svc := SettlementServices.of(v)
	var eyes: Array = c.life().towns_of(v).observers(v.session.deeds.ensure())
	var rows: Array = []
	for pt: Dictionary in SettlementServices.points_of(SettlementServices.design_of(v), SettlementServices.kit_of(v)):
		if String(pt["kind"]) != "stall" or int((pt["rec"] as Dictionary)["settlement_id"]) != int(rec["settlement_id"]) or skip.has(pt["id"]):
			continue
		var near := 0
		for o: Dictionary in eyes:
			near += 1 if Vector2((o.pos as Vector3).x - (pt["pos"] as Vector3).x, (o.pos as Vector3).z - (pt["pos"] as Vector3).z).length() < 12.0 else 0
		rows.append([near, pt])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	var n0 := (v.session.deeds.log as Array).size()
	var seq0 := v.session.deeds.next_seq()
	for row: Array in rows.slice(0, 6):
		var pt2: Dictionary = row[1]
		await c.walk_and_press(pt2["pos"], 1.0)
		if c.D.LJ.StallHand.is_open(v):             # the window's Steal asks first: what it says there is what will happen
			(c.D.LJ.StallHand.window(v).find_child("Also_steal", true, false) as Button).pressed.emit()
			await c.D.frames(3)
		var row_b: Button = v.hud_orchestrator.interaction_card.call(&"choice_button", "steal") as Button if svc.is_card_open() else null
		var row_says := row_b.text if row_b != null else ""
		if svc.is_card_open() and await c.D.click("steal"):
			var told: Dictionary = (v.session.deeds.log as Array).back() if not (v.session.deeds.log as Array).is_empty() else {}
			var under := row_says.contains("under")
			var knows: bool = not (v.session.deeds.store.info_row(int(told.get("victim", 0)), int(told.get("event", 0))) as Dictionary).is_empty()
			c.gate("LC3w", row_says != "" and under == knows, "the row said beforehand whether the seller would see it", "'%s', the seller knows %s" % [row_says, str(knows)])
			skip[pt2["id"]] = true
			last_theft = "stall %s, %d near" % [pt2["id"], int(row[0])]
			return v.session.deeds.next_seq() != seq0 or (v.session.deeds.log as Array).size() != n0
		if c.tl().card_open():
			await c.D.click("leave")
		c.D.LJ.StallHand.shut(v)
		svc.close_card()
	for b: Dictionary in c.tl().businesses(v):
		if String(b["sid"]) != "s%d" % int(rec["settlement_id"]) or skip.has(b["bid"]):
			continue
		await c.D.go_to(b)
		await c.D.press(&"interact")
		await c.D.frames(3)
		var act := String((TownCatalog.kind(String(b["kind"])).get("thief", {}) as Dictionary).get("id", ""))
		if c.tl().card_open() and act != "" and await c.D.click("act:" + act):
			skip[b["bid"]] = true
			last_theft = "%s's %s" % [b["name"], act]
			if c.tl().card_open():
				await c.D.click("leave")
			if v.session.deeds.next_seq() != seq0:
				return true
		elif c.tl().card_open():
			await c.D.click("leave")
	return false


## Steals until the sheet has a charge from this town, `tries` times at most.
func _charged(rec: Dictionary, tries := 6) -> Array:
	var skip := {}
	for _i in tries:
		if not await _steal(rec, skip):
			break
		await c.D.frames(10)
		var here: Array = c.law().charges_here(_slot())
		if not here.is_empty():
			return here
	return c.law().charges_here(_slot())


## Waits for the arrest card; at half time an hour is passed (STAGED), as the hour's word reaches the watch.
func _arrested(limit_s := 160.0) -> bool:
	for i in int(limit_s * 2.0):
		if "arrest:pay" in c.D.card_ids() or "arrest:jail" in c.D.card_ids():
			return true
		if i == int(limit_s):
			ValleyLawLife.pass_minutes(c.v, 61)
		await c.seconds(0.5)
	_where_the_watch_is()
	return false


## Why nobody came: whom the warrant names, where he is and what he does.
func _where_the_watch_is() -> void:
	var pr: Object = c.v._deeds_presenter()
	var g: Dictionary = c.v.session.deeds.arrest_goal(_slot())
	var a: Object = pr._body_of(String(g.get("guard_key", "")))
	var me: Vector3 = c.v.player_actor.global_position
	var we := WeWeatherLife.on(c.v)
	print("    WATCH %s; body %s; he at %s; law holds %s; fight %s; card %s; sight %.2f; pursuit %s, %d of %s, lost over %s; charges %s" % [str(g), "none" if a == null else "%s, %.1f m, phase %s, pace %s" % [str(a.pos), me.distance_to(a.pos), str(a.phase), str(a.speed_now)],
		str(me), str(c.law().holds_watch(_slot(), me, Vector3.INF)), str(pr._in_a_fight()), str(c.D.card_ids()), (we.eyes() if we != null else 1.0) * ValleyStealth.share(c.v), str(pr.pursuit.guard_key), pr.pursuit.path_i, str(pr.pursuit.path).left(200), str(pr.pursuit._lost_cause), str(c.law().charges_here(_slot()))])


func _run() -> void:
	# STAGED: a village, a town, a village (as the services' gate lays them), whatever the seed's history made of them.
	SettlementPlanner.tool_tiers = [1, 2, 1]
	SettlementPlanner.tool_facts = ["village:hearthfolk", "town:imperial", "village:fjordfolk"].map(func(p: String) -> Dictionary: return preload("res://world/settlement/tools/town_lab.gd").facts_of(p))
	c = LC.new()
	if not c.gate("LC0", await c.boot(self, "law_country"), "New Journey with the country"):
		quit(await c.end("LIFE LAW COUNTRY"))
		return
	var village: Dictionary = c.nearest(["village"])
	var town: Dictionary = c.nearest(["town", "city"])
	if not c.gate("LC0b", not village.is_empty() and not town.is_empty(), "a village and a town", "%s, %s of %s" % [village.get("name", "-"), town.get("name", "-"), str(SettlementServices.design_of(c.v).settlement_recs.map(func(r: Dictionary) -> String: return "%s %s %s sid %d" % [r.get("id"), r.get("name"), r.get("tier"), int(r.get("settlement_id", 0))]))]):
		quit(await c.end("LIFE LAW COUNTRY"))
		return
	_roles()
	await _village(village)
	await _town(town)
	_whose()
	var st: Object = c.v.session.deeds.store
	var guests: Array = (st.persons as Dictionary).keys().filter(func(id: int) -> bool: return st.is_visitor(id))
	var strays := guests.filter(func(id: int) -> bool: return (st.schedule as Dictionary).has(id))
	c.gate("LC11", not guests.is_empty() and guests.size() <= ValleyLawTowns.GUESTS_MAX and strays.is_empty(), "few of the country's people are written down, none of them at the Flagon",
		"%d of them, %d astray" % [guests.size(), strays.size()])
	quit(await c.end("LIFE LAW COUNTRY"))


func _roles() -> void:
	var v: LivingValley = c.v
	var towns: ValleyLawTowns = c.life().towns_of(v)
	var bad: Array = []
	var n := 0
	for r: Dictionary in SettlementServices.design_of(v).settlement_recs:
		var sid := int(r.get("settlement_id", 0))
		if sid == 0:
			continue
		n += 1
		var tw := towns.town(sid)
		for what: String in ["watch", "gaol", "court", "fence"]:
			if not bool(towns.duty(sid, what).get("ok", false)):
				bad.append("%s %s: no %s" % [r["name"], r.get("tier", ""), what])
		if towns.duty_people(tw, "watch").is_empty() or towns.duty_people(tw, "court").is_empty():
			bad.append("%s: nobody keeps the watch or the court" % r["name"])
		var pl := towns.places(sid)
		for k: String in ["cell", "fence"]:
			var p: Vector3 = pl[k]
			if not ValleyLawTowns._clear_of(r, Vector2(p.x, p.z), 1.6):
				bad.append("%s: the %s stands in a house" % [r["name"], k])
		print("    %s (%s): watch %s, lock-up %s, court %s, alley %s" % [r["name"], r.get("tier", "-"), towns.duty(sid, "watch").get("name", "-"), pl.cell_house, pl.court_house, pl.fence_house])
	var home: Dictionary = c.life().home_places(v)
	var same := true
	for d: Array in [["watch", "cell"], ["gaol", "cell"], ["court", "court"], ["fence", "fence"]]:
		var at := TownDuties.at(c.tl(), v, c.law().home_sid(), String(d[0]))
		same = same and bool(at["home"]) and at["pos"] is Vector3 and (at["pos"] as Vector3).is_equal_approx(home[d[1]])
	c.gate("LC1", n >= 3 and bad.is_empty() and same, "%d towns have the law's places by role, and home's come from the same lookup" % n, str(bad.slice(0, 6)) + str(home))


func _village(rec: Dictionary) -> void:
	var v: LivingValley = c.v
	if c.hour() < 9.0 or c.hour() > 14.5:
		await c.pass_to_hour(9.0)
	await c.into(rec)
	var sid := int(rec["settlement_id"])
	ValleyLawTowns.planted_blind = true
	var did := await _steal(rec)
	var none: Array = c.law().charges_here(_slot())
	ValleyLawTowns.planted_blind = false
	var last: Dictionary = (v.session.deeds.log as Array).back() if did else {}
	c.gate("LC2", did and (last.get("witnesses", []) as Array).is_empty() and (none.is_empty() or bool(last.get("cries", false))), "planted: nobody looks, nobody charges him",
		"%s: %s" % [last_theft, str(none)])
	_bodies()                           # here, where the village is awake round him
	var here := await _charged(rec)
	var ev := int((here[0] as Dictionary).ev) if not here.is_empty() else 0
	var st: Object = v.session.deeds.store
	var knows: Array = (st.persons as Dictionary).keys().filter(func(id: int) -> bool: return st.is_visitor(id) and not (st.info_row(id, ev) as Dictionary).is_empty())
	c.gate("LC3", not here.is_empty() and int(here[0].sid) == sid and String(here[0].town) == SettlementServices.place_name(rec) and not knows.is_empty(),
		"seen in %s, charged in %s" % [rec["name"], rec["name"]], "%s; %s; %s; knows: %s" % [last_theft, str(here), c.v._deeds_presenter().last_stand,
			str(knows.map(func(id: int) -> String: return st.display_name(id)))])
	if here.is_empty():
		return
	for _i in 120:
		if c.law().wanted_here(_slot()):
			break
		if _i == 60:                       # no guard was in earshot: the word reaches the watch within the hour (STAGED: the hour)
			ValleyLawLife.pass_minutes(c.v, 61)
		await c.D.frames(2)
	var met := _keepers(rec)
	ValleyRegard.planted_blind = true
	var blind := _keepers(rec)
	ValleyRegard.planted_blind = false
	var fit := func(k: Dictionary) -> bool:
		return (k.manner == "refuse") != bool(k.buys) and (k.manner == "") == (String(k.line) == "") and (k.manner != "dear" or int(k.price) > int(k.plain) and absf(float(k.price) - float(k.plain) * 1.5) <= float(k.rounding))
	c.gate("LC4b", met.size() >= 4 and met.all(func(k: Dictionary) -> bool: return k.manner != "" and fit.call(k)) and met.any(func(k: Dictionary) -> bool: return k.manner == "refuse")
		and blind.all(func(k: Dictionary) -> bool: return k.manner == "" and bool(k.buys)), "wanted, each keeper answers by his nature; planted: nobody looks, all serve",
		"wanted here %s, refused a bed %s: %s" % [c.law().wanted_here(_slot()), c.law().refuses_rest(_slot()), str(met.map(func(k: Dictionary) -> String: return "%s %s %s/%s" % [k.name, k.manner, k.price, k.plain]))])
	var came := await _arrested()
	var g: Dictionary = v.session.deeds.arrest_goal(_slot())
	var text: String = c.card_text()
	c.gate("LC4", came and bool(g.get("here", false)) and String(g.guard_key).begins_with(String(rec["id"])) and text.contains(SettlementServices.place_name(rec)),
		"the watch of %s comes" % rec["name"], "%s %s | %s" % [g.get("guard_name", "nobody"), g.get("guard_key", ""), text.left(260)])
	if not came:
		return
	var p0: int = c.purse()
	var due: int = c.law().fine_due(_slot())
	if p0 < due:
		c.tl().pay(v, 100)          # STAGED: a poor beginning cannot pay
		p0 += 100
		v._deeds_presenter().open_arrest()
	var paid: bool = await c.D.click("arrest:pay")
	await c.D.frames(6)
	var after := _keepers(rec)
	c.gate("LC5", after.all(func(k: Dictionary) -> bool: return k.manner == "" and bool(k.buys)) and paid and c.purse() < p0 and p0 - c.purse() <= maxi(due, 1) and c.law().charges_here(_slot()).is_empty() and (v.session.deeds.arrest_goal(_slot()) as Dictionary).is_empty(),
		"the fine is paid and the matter closed", "%d -> %d, asked %d" % [p0, c.purse(), due])


## Every keeper of the town behind an open counter now, as his card has it: {name, manner, line, buys, price, plain (the same with
## nobody looking)}. The watch's own houses and the court left out.
func _keepers(rec: Dictionary) -> Array:
	var v: LivingValley = c.v
	var tl: TownLife = c.tl()
	var towns: ValleyLawTowns = c.life().towns_of(v)
	var tw := towns.town(int(rec["settlement_id"]))
	var out: Array = []
	var was := ValleyRegard.planted_blind
	for b: Dictionary in tl.businesses(v):
		var who := ValleyLawTowns.keeper_of(tw, String(b.get("building_id", "")), String(b["keeper"]))
		if String(b["sid"]) != "s%d" % int(rec["settlement_id"]) or not tl.is_open_now(v, b) or who.is_empty() or towns.is_watch(tw, who) \
				or String(b["kind"]) in ["courthouse", "gaol"] or TownModel.rows_of(b, []).is_empty() or tl.banned(tl.state_of(v, b)):
			continue
		var m := towns.shop_manner(b)
		tl.open_card(v, b)
		var row: Dictionary = TownModel.rows_of(b, [])[0]
		var price := tl.row_price(v, b, row, [], 0, [])
		var buys: bool = "buy" in c.D.card_ids()
		tl.put_down()
		ValleyRegard.planted_blind = true
		var plain := tl.row_price(v, b, row, [], 0, [])
		ValleyRegard.planted_blind = was
		out.append({"name": b["name"], "manner": m["manner"], "line": m["line"], "buys": buys, "price": price, "plain": plain, "rounding": 1})
	var svc := SettlementServices.of(v)
	for pt: Dictionary in SettlementServices.points_of(SettlementServices.design_of(v), SettlementServices.kit_of(v)):
		if String(pt["kind"]) != "stall" or int((pt["rec"] as Dictionary)["settlement_id"]) != int(rec["settlement_id"]) or not (pt["stall"] as Dictionary).has("piece"):
			continue
		var ms := towns.seller_manner(pt)
		svc.open_stall_card(pt)
		var good := StringName(String(SettlementServices.tradable((pt["stall"] as Dictionary).get("goods", []), rec)[0]))
		var asked := v.session.surfaces.buy_price_for(_slot(), good, SettlementServices.market_id(rec))
		var sells: bool = Array(c.D.card_ids()).any(func(id: String) -> bool: return id.begins_with("buy:"))
		c.D.LJ.StallHand.shut(v)
		svc.close_card()
		out.append({"name": "stall of " + String(pt["seller"]), "manner": ms["manner"], "line": ms["line"], "buys": sells, "price": asked * 10,
			"plain": v.session.surfaces.buy_price_for(_slot(), good, SettlementServices.market_id(rec)) * 10, "rounding": 10})
	return out


func _town(rec: Dictionary) -> void:
	var sid := int(rec["settlement_id"])
	await c.pass_to_hour(9.0)
	await c.into(rec)
	var here := await _charged(rec)
	var n0: int = here.size()
	await c.save_load()
	var again: Array = c.law().charges_here(_slot())
	c.gate("LC6", n0 > 0 and int(here[0].sid) == sid and again.size() == n0 and int(again[0].sid) == sid and c.law().here_sid() == sid,
		"charged in %s, and still after F9" % rec["name"], "%s; %s -> %s" % [last_theft, str(here), str(again)])
	if n0 == 0:
		return
	var came := await _arrested()
	var jailed: bool = came and await c.D.click("arrest:jail")
	await c.seconds(1.0)
	var pl: Dictionary = c.life().places(c.v)
	var body: Vector3 = c.v.player_actor.global_position
	var house: Dictionary = c.life().towns_of(c.v).duty(sid, "gaol")
	var by_house: float = ValleyLawLife._flat(pl.cell, house["pos"])
	await c.D.press(&"interact")
	await c.D.frames(3)
	var text: String = c.card_text()
	c.gate("LC7", jailed and c.law().serving(_slot()) and int(pl.get("sid", 0)) == sid and ValleyLawLife._flat(body, pl.cell) <= ValleyLawLife.CELL_R + 0.5 and by_house < 30.0
		and "wait_out" in c.D.card_ids() and text.contains(SettlementServices.place_name(rec)), "the cell stands by %s" % house["name"],
		"came %s, %.0f m from its door, %s" % [str(came), by_house, text.left(200)])
	if not c.law().serving(_slot()):
		return
	c.life().close_card()
	# PLANTED: a stall's wares are laid at the bars. In the cell E still calls the guard, and nothing else is offered.
	var svc := SettlementServices.of(c.v)
	var near: Dictionary = svc.point_near(c.v.player_actor.global_position)
	var was: Array = svc._points
	svc._points = [{"id": "planted", "kind": "stall", "pos": c.v.player_actor.global_position, "seller": "", "settlement": String(rec["id"]), "rec": rec, "stall": {"goods": []}}]
	svc._points_design = SettlementServices.design_of(c.v)
	svc._points_ms = Time.get_ticks_msec()
	var offered: Array = c.v.interact_candidates().map(func(q: Dictionary) -> String: return String(q["id"]))
	c.gate("LC7b", offered == ["law:cell"] and String(svc.point_near(c.v.player_actor.global_position).get("id", "")) == "planted", "in the cell only the cell answers", "%s; near before: %s" % [str(offered), near.get("id", "-")])
	svc._points = was
	var rel := int(c.law().sentence(_slot()).release_tick)
	await c.save_load()
	var kept: bool = c.law().serving(_slot()) and int(c.law().sentence(_slot()).release_tick) == rel and int(c.law().sentence(_slot()).sid) == sid \
		and ValleyLawLife._flat(c.v.player_actor.global_position, c.life().places(c.v).cell) <= ValleyLawLife.CELL_R + 0.5
	var words := ""
	for _t in 8:              # the ground may still be coming in under him after the load: he presses again
		await c.D.wait_ground()
		words += " / '%s' %s" % [c.v.interact_prompt(), str(c.D.card_ids())]
		await c.D.press(&"interact")
		await c.D.frames(3)
		if "wait_out" in c.D.card_ids():
			break
		await c.seconds(1.0)
	var out: bool = await c.D.click("wait_out")
	for _i in 600:
		if not c.law().serving(_slot()):
			break
		await c.D.frames(1)
	await c.seconds(0.5)
	c.gate("LC8", kept and out and not c.law().serving(_slot()) and c.tick() >= rel and ValleyLawLife._flat(c.v.player_actor.global_position, pl.cell_door) < 4.0
		and c.law().charges_here(_slot()).is_empty(), "the sentence holds through F9 and ends at the door of the same lock-up", "kept %s, out %s, %s%s" % [str(kept), str(out), c.life().last_line, words])
	# ---- the court
	await c.pass_to_hour(9.5)
	var more := await _charged(rec)
	var court: Dictionary = c.life().towns_of(c.v).duty(sid, "court")
	var biz: Dictionary = {}
	for b: Dictionary in c.tl().businesses(c.v):
		if String(b["sid"]) == "s%d" % sid and String(b.get("building_id", "")) == String(court["building_id"]):
			biz = b
	var row := false
	for _t in 4:             # the watch may stop him on the way: he says no and goes on to the court
		await c.D.go_to(biz)
		if "arrest:resist" in c.D.card_ids():
			await c.D.click("arrest:resist")
			continue
		await c.D.press(&"interact")
		await c.D.frames(3)
		row = await c.D.click("service:court")
		if row:
			break
		if c.tl().card_open():
			await c.D.click("leave")
	var ctext: String = c.card_text()
	var plead: bool = row and await c.D.click("plead_guilty")
	await c.seconds(0.5)
	c.gate("LC9", not more.is_empty() and plead and ctext.contains(SettlementServices.place_name(rec)) and c.law().charges_here(_slot()).is_empty(),
		"the court of %s hears him at %s" % [rec["name"], court.get("name", "-")], "%s; charged %s; row %s, plead %s | %s | %s" % [last_theft, str(more), row, plead, ctext.left(260), c.life().last_line])
	c.life().close_card()
	if c.law().serving(_slot()):
		c.law().release(_slot(), true)


## Whose watch asks for a crime: the rule itself, with the realms staged.
func _whose() -> void:
	var law: ValleyLaw = c.law()
	var ev := 0
	for rec: Dictionary in c.v.session.deeds.log:
		if int(law.town_of(int(rec["event"])).sid) != 0:
			ev = int(rec["event"])
	var at := int(law.town_of(ev).sid)
	var elsewhere := 0
	for r: Dictionary in SettlementServices.design_of(c.v).settlement_recs:
		if int(r.get("settlement_id", 0)) not in [0, at]:
			elsewhere = int(r["settlement_id"])
	law.realm_of(at)
	var towns: ValleyLawTowns = law.towns
	var answers: Array = []
	var e: Dictionary = c.v.session.deeds.store.events[ev]
	var t0 := int(e.tick)
	for step: Array in [[at, 7, 7, 0], [elsewhere, 7, 7, 0], [elsewhere, 7, 7, ValleyLaw.WORD_TICKS + 5], [elsewhere, 7, 8, ValleyLaw.WORD_TICKS + 5]]:
		towns._here = {"sid": step[0], "name": "x"}
		towns._here_ms = Time.get_ticks_msec() + 60000
		law._realms[at] = step[1]
		if int(step[0]) != at:
			law._realms[elsewhere] = step[2]
		e.tick = law.now_tick() - int(step[3])
		answers.append(law.asked_here(ev))
	e.tick = t0
	towns._here_ms = -1000
	towns._here = {}
	law._realms_h = -1
	c.gate("LC10", ev != 0 and answers == [true, false, true, false], "its own town at once, the realm's others a day later, another realm never", str(answers))

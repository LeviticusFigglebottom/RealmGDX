extends SceneTree
## Cloud PR gate, spec ledger S01: the town's feast is met in the walked valley, and is the Chronicle's own.
## By the buttons and keys of a New Journey (town_drive.gd):
##   TF01 a journey opens within three days of a feast; the notice board names it beforehand
##   TF02 some of the townsfolk speak of it unasked
##   TF03 on the day the inn or a tavern has a seat at it; taking it costs what the card says, once
##   TF04 F5 and F9 on the day: the same feast, kept the same way, and his seat is still taken
##   TF05 the harvest feast of the walked town is the one the Chronicle wrote down, rich or plain
## The rule itself, on a stand-in town:
##   TF07 where the nights are hungry no feast is held in the open, however full the barns; one step less wild, it is
##   TF06 hunger, a siege and a fire each keep it from being held, with the reason; full stores make it a rich one
##
##   godot --headless --path game --script res://tests/pr/test_town_feast.gd [-- --plant]   (exit = failures)
## --plant: the hunger is left out of the town's row; TF06 must fail.

const U := preload("res://people/tests/t_util.gd")
const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const DAY := 1440


class StandIn extends RefCounted:
	var tick := 0
	var row := {}
	var log_rows: Array = []
	func get_tick() -> int: return tick
	func get_settlements() -> Array: return [row]
	func event_count() -> int: return log_rows.size()
	func events_since(i: int, _m: float, _b: bool) -> Array: return log_rows.slice(i)


class StandSession extends RefCounted:
	var chronicle: Object = null
	var active_settlement_id := 7
	var config_overrides := {}
	func settlement_culture() -> String: return "hearthfolk"


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _at(row: Dictionary, doy0: int, log_rows: Array = [], ov := {}) -> Dictionary:
	var ch := StandIn.new()
	ch.tick = (360 * 4 + doy0) * DAY + 700
	ch.row = {"id": 7, "food_security": 1.0, "food_days": 40.0, "prosperity": 0.9}.merged(row, true)
	ch.log_rows = log_rows
	var s := StandSession.new()
	s.chronicle = ch
	s.config_overrides = ov
	return TownFeast.at(s)


func _go() -> void:
	await process_frame
	var u = U.new("town_feast")
	# ---- the rule
	var harvest := TownFeast.HARVEST_DAY
	var plain := _at({}, 253 - 1)                      # Bonfire Night, day 253 of the year
	var full := _at({"food_days": 90.0}, 252)
	var row := {"famine": true, "food_security": 0.1, "food_days": 3.0}
	if "--plant" in OS.get_cmdline_user_args():
		row = {"food_days": 3.0}                       # the planted fault: nobody looks at the hunger
	var hungry := _at(row, harvest)
	var siege := _at({"besieged": true}, 252)
	var fire := _at({"fire": true}, 252)
	print("rule: %s | %s | %s | %s | %s" % [str(plain), str(full), str(hungry), str(siege), str(fire)])
	u.check(plain.get("kept") == "plain" and full.get("kept") == "rich" and hungry.get("kept") == "none" and hungry.get("why") == "hunger"
		and String(hungry.get("name")) == "the Thin Sheaf" and siege.get("why") == "siege" and fire.get("why") == "fire" and _at({}, 100).is_empty(),
		"TF06 the year decides how a feast is kept")
	var t0 := (360 * 4 + harvest) * DAY
	var wrote := _at({"food_days": 10.0}, harvest, [{"tick": t0 - 5, "text": "BIRTH x"}, {"tick": t0, "text": "FEAST     x", "place": 7, "subkind": 2}])
	var others := _at({"food_days": 90.0}, harvest, [{"tick": t0, "text": "FEAST     y", "place": 8, "subkind": 2}])
	u.check(wrote.get("kept") == "rich" and others.get("kept") == "none", "TF05 what the Chronicle wrote of the day is what is found", [wrote, others])
	var dark := _at({"food_days": 90.0}, harvest, [], {"monsters.pressure": "very_high"})
	var wild := _at({"food_days": 90.0}, harvest, [], {"monsters.pressure": "high"})
	u.check(dark.get("kept") == "none" and dark.get("why") == "dark" and String(dark.get("name")) == "the Thin Sheaf" and wild.get("kept") == "rich",
		"TF07 no feast in the open where the nights are hungry", [dark, wild])
	# ---- a journey
	var d = TD.new(self, "town_feast")
	var j: Dictionary = await d.boot("sandbox", 11)
	var v: LivingValley = d.v
	if not bool(j.get("ok", false)):
		u.check(false, "a journey starts", j)
		quit(u.finish())
		return
	var f := TownFeast.at(v.session)
	d.press(&"ui_cancel")
	await d.frames(6)
	v.hud_orchestrator.close_interaction_card()
	var b := v.deeds_presenter.open_board()
	var facts := str((v.hud_orchestrator.interaction_card.get(&"_spec") as Dictionary).get("facts", []))
	print("first evening: %s | board %s" % [str(f), facts])
	u.check(f.get("near") == "soon" and int(f.get("days", 9)) <= 3 and facts.contains(String(f.name)) and facts.contains("All are welcome"), "TF01 the board names the feast beforehand", [f, facts, b.keys()])
	v.deeds_presenter.close_card()
	v.hud_orchestrator.close_interaction_card()
	var said := 0
	var asked := 0
	var talk := ValleyTalk.of(v)
	for npc: int in (v.session.deeds.store.persons as Dictionary).keys():
		if asked >= 16:
			break
		var r: Dictionary = talk.talk_to(npc)
		if (r.get("lines", []) as Array).is_empty():
			continue
		asked += 1
		for l: Dictionary in r.get("lines", []):
			if String(l.text).contains(String(f.name)):
				said += 1
				print("said: ", l.text)
				break
		talk.close()
	u.check(said >= 2 and said < asked, "TF02 some speak of it unasked", [said, asked])
	# ---- the day
	var tl: TownLife = ValleyLife.of(v).provider("townlife") as TownLife
	v.session.chronicle.call(&"advance_days", int(f.days))
	v.session.sync_all()
	await d.frames(4)
	var now := TownFeast.at(v.session)
	var seat := {}
	for z: Dictionary in tl.businesses(v):
		if String(z["sid"]) == TownLife.VALLEY_SID and String(z["kind"]) in ["inn", "tavern", "cookshop"] and tl.is_open_now(v, z):
			seat = z
			break
	print("the day: %s | seat at %s, %.1f h" % [str(now), str(seat.get("name", "")), TownLife.hour_of(v)])
	var purse := TownLife.money_of(v.session, v.local_slot)
	var cid := "rhythm:feast:%s" % String(seat.get("bid", ""))
	if not seat.is_empty():
		await d.go_to(seat)
		await d.press(&"interact")
	var ids := Array(LJ.card_ids(v))
	var took := bool(await d.click(cid)) if cid in ids else false
	var cost := purse - TownLife.money_of(v.session, v.local_slot)
	var fd: Dictionary = (TownRhythm.doc()["feast"] as Dictionary)["act"]
	var again := bool(await d.click(cid))
	u.check(now.get("near") == "today" and took and cost == TownRhythm.feast_cost(fd, now.kept == "rich") and not again, "TF03 a seat at the feast, once", [now, ids, took, cost, again])
	v.hud_orchestrator.close_interaction_card()
	await d.press(&"ui_cancel")
	await d.frames(4)
	await d.press(&"quick_save")
	await d.frames(10)
	await d.press(&"quick_load")
	await d.frames(40)
	var after := TownFeast.at(v.session)
	var rec := TownLifeLog.of(v.session).part(v.local_slot, "rhythm")
	u.check(after == now and (rec.get("done", {}) as Dictionary).has(cid), "TF04 F5, F9: the same feast, his seat still taken", [after, rec])
	# ---- the Chronicle's own harvest feast
	var ch: Object = v.session.chronicle
	var today := floori(float(int(ch.call(&"get_tick"))) / DAY)
	ch.call(&"advance_days", posmod(harvest - today, 360) + (360 if posmod(harvest - today, 360) == 0 else 0))
	var h := TownFeast.at(v.session)
	var wrote2 := TownFeast.recorded(ch, v.session.active_settlement_id, int(h.get("first", 0)))
	print("harvest: %s, written %d" % [str(h), wrote2])
	u.check(String(h.get("id", "")) == "harvest_home" and wrote2 >= 0 and h.get("kept") == {0: "none", 1: "plain", 2: "rich"}[wrote2], "TF05 the walked harvest feast is the Chronicle's", [h, wrote2])
	await d.finish()
	quit(u.finish())

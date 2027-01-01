extends SceneTree
## Cloud Z, QA audit 4 (docs/cloud/qa/AUDIT_4.md, item 5, item 8 and row 7): the roadside stations keep their word. Played
## as QA's probe plays (qa_probe_patrol): New Journey by its buttons (seed 11, sandbox), the card's buttons clicked, and
## what the card says held against the purse, the pack, the clock and the ledger's standing.
##   SA1 no deed, no bounty: the watch says so, purse and clock stand still (the old card: 45 coppers a click)
##   SA2 a fight won on the road is paid once, by the head; a lost one, one with the watch itself, and the same one twice
##       are not (planted: such rows in the log)
##   SA3 the kinds and endings the watch pays for are the ones the encounters' data writes (planted: a made-up ending)
##   SB1 salt: the price on the button is what leaves the purse, and one salt more lies in the pack
##   SB2 an empty purse buys no salt, no news and no verse, in words
##   SB3 no hide in the pack: nothing sold; a stolen one is not bought; an honest one leaves the pack for the sum said
##   SB4 news costs its price and is in the journal
##   SC1 the farrier sells no shoes for silver, and the card names no money it does not take
##   SD1 by day the night watch is not stood: no standing, no minute
##   SD2 at dusk it is: the clock runs to dawn, standing grows by a little, nobody is paid
##   SD3 once a night: five more clicks change nothing (planted: the old rule's six clicks)
##   SD4 one number each: the card, the hall's book and the house for sale name the realm's and the town's standing alike
##   SE1 every button of every station pressed: no lab units, no ids, no capitals in what a player reads or hears
##       captioned (planted: the old lines)
##   SF0 one dark on the season's day (its light ends when DayLight says)
##   SF1 one dark: no minute is too dark for work and too bright for stars (planted: the old hours)
##   SH1 the old quarry's haulers buy one load a day, of ore he chipped, and it is gone from him
##   SG1 a save from before: the fictional purse is forgotten, the real one is read; the bounty paid stays paid
##   SZ  no script error
##
##   godot --headless --path game --script res://tests/z/test_z_stations_purse.gd      (about 3 min)

const QP := preload("res://tests/qa/qa_play_common.gd")
const QL := preload("res://tests/qa/qa_play_lib.gd")

var checks := 0
var fails := 0
var p: QP
var v: LivingValley
var slot := 0
var trap := QL.ErrorTrap.new()
var read_lines: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "0")
	OS.add_logger(trap)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + str(detail).left(900) + "]") if str(detail) != "" else ""])
	return ok


# ------------------------------------------------------------------ reading

func _minute() -> int:
	return ValleyOrientation.visible_minute(v)


func _notice() -> String:
	return String(p.read_card().get("notice", ""))


func _choice(id: String) -> Dictionary:
	for c: Dictionary in p.read_card().get("choices", []):
		if String(c.id) == id:
			return c
	return {}


func _facts() -> Dictionary:
	var out := {}
	if p.card_open():
		for f: Variant in (p.card().get(&"_spec") as Dictionary).get("facts", []):
			out[String((f as Dictionary)["k"])] = String((f as Dictionary)["v"])
	return out


## The first whole number in `t` (-1: none).
static func num(t: String) -> int:
	var m := RegEx.create_from_string("\\d+").search(t)
	return int(m.get_string()) if m != null else -1


func _rep_realm() -> int:
	return int(ValleyRankVerbs.of(v.session).rep(slot).get("standing", 0))


func _rep_town() -> int:
	return ValleyHomes.of(v.session).standing_of(slot)


func _pack(id: String) -> int:
	return v.session.m9_world.item_ledger.goods_count(slot, id)


func _money(cp: int) -> void:
	ValleyRankVerbs.of(v.session).settle(slot, cp)


## Clicks `id` on the open card: what changed. S12: a shut button takes no click; what it says is the reason on it ("id" "").
func _click(id: String) -> Dictionary:
	var row := _choice(id)
	var shut := not row.is_empty() and not bool(row.on)
	var a := {"purse": p.purse(), "min": _minute(), "realm": _rep_realm(), "town": _rep_town(), "salt": _pack("salt")}
	var got := await p.click_choice([id])
	await p.frames(8)          # the hours a deed takes are paid on the valley's next frames
	return {"id": got, "purse": p.purse() - int(a.purse), "min": _minute() - int(a.min), "realm": _rep_realm() - int(a.realm),
		"town": _rep_town() - int(a.town), "salt": _pack("salt") - int(a.salt), "said": String(row.hint) if shut else _notice()}


## A row as WildEncounters._trace writes it when a meeting on the road is over.
func _road_row(id: int, kind: String, trace: String, count: int) -> void:
	WildEncounterLog.of(v.session).record(slot, {"id": id, "kind": kind, "tick": p.tick(), "road": "", "choice": "fight", "trace": trace,
		"money_delta": 0, "text": "", "species": "", "count": count, "where": "road"}, {})


# ------------------------------------------------------------------ the rules the gates hold (each also given its fault)

## What a player must not read: lab units, percent, ids, glyph tokens, capitals, the old money words.
static func bad_words(line: String) -> String:
	for rx: String in ["\\d ?%", "°|\\bdegrees\\b", "\\d ?kJ\\b|\\bm/s\\b|\\d ?m\\b", "\\b[a-z]+_[a-z_]+\\b", "\\[[^\\]@]*\\]|\\^V|///", "\\bx\\d|\\(x", "#\\d",
			"\\b(cp|CP|silver)\\b", "\\b[A-Z]{3,}\\b", "\\b(torque|shear|dur|sim|spoor-tracker)\\b", "->", "\\(s\\)"]:
		var m := RegEx.create_from_string(rx).search(line)
		if m != null:
			return "%s in '%s'" % [m.get_string(), line.left(160)]
	return ""


## Whether six clicks in one night were one watch: the hours pass once, the standing grows once and by a little.
static func one_watch(rows: Array) -> bool:
	var grew := 0
	var walked := 0
	for r: Dictionary in rows:
		grew += int(r["realm"])
		walked += 1 if int(r["min"]) >= 4 * 60 else 0
		if int(r["realm"]) != 0 and int(r["min"]) < 4 * 60:
			return false
	return walked == 1 and grew > 0 and grew <= 30


## Minutes of the day at which work is refused as dark and the sky as bright, or neither is.
static func dark_quarrels(dark: Callable, light: Callable) -> Array:
	var out: Array = []
	for m in range(0, 1440, 7):
		if bool(dark.call(m / 60.0)) == bool(light.call(m / 60.0)):
			out.append("%02d:%02d" % [m / 60, m % 60])
	return out


## Every kind and ending the watch pays for is one the encounters' data can write for a fight that was won.
static func unwritten(kinds: Array, traces: Array) -> Array:
	var written := {}
	var all: Dictionary = WildEncounterDirector.doc()["kinds"]
	for kind: String in all:
		var kd: Dictionary = all[kind]
		for c: Dictionary in kd.get("choices", []):
			var t := String((c.get("win", {}) as Dictionary).get("trace", "")) if c.has("odds") else (String(c.get("trace", "")) if bool(c.get("fight", false)) else "")
			if String(c.get("id", "")) == "fight" and t != "":
				written[kind] = t
	written["hungry_night"] = HungryNight.WON            # not a row of the encounters' data: the night writes its own ending
	var out: Array = []
	for k: String in kinds:
		if not (String(written.get(k, "")) in traces):
			out.append(k)
	for t: String in traces:
		if not (t in written.values()):
			out.append(t)
	return out


# ------------------------------------------------------------------ the play

func _run() -> void:
	p = QP.new(self, "z_stations")
	if not _gate("SA0", bool((await p.boot("sandbox")).get("ok", false)), "New Journey by its buttons reaches the valley"):
		_end()
		return
	v = p.v
	slot = v.local_slot
	await p.frames(30)
	await p.close_all()
	await _bounty()
	await _salt()
	await _farrier()
	await _quarry()
	await _watch()
	await _all_words()
	_dark()
	_old_save()
	_gate("SZ", trap.count == 0, "no script error", "%d %s" % [trap.count, str(trap.lines.slice(0, 5))])
	_end()


func _end() -> void:
	print("Z_STATIONS_PURSE_RESULTS passed=%d failed=%d" % [checks - fails, fails])
	if p != null and p.launcher != null and is_instance_valid(p.launcher):
		p.launcher.queue_free()
	for _i in 6:
		await process_frame
	OS.remove_logger(trap)
	quit(0 if fails == 0 else 1)


func _open_watch() -> void:
	await p.close_all()
	v.action_open_road_encounter("road_patrol", slot)
	await p.frames(4)


func _bounty() -> void:
	await _open_watch()
	# S12: what the watch would refuse is a shut button with the watch's own answer on it, and past the button it is the same.
	var shut := _choice("claim_bounty_stipend")
	var a := await _click("claim_bounty_stipend")
	var forced := v.road_encounters.perform_encounter_action("road_patrol", "claim_bounty_stipend", slot)
	_gate("SA1", not shut.is_empty() and not bool(shut.on) and a.id == "" and a.purse == 0 and a.min <= 2 and String(shut.hint).contains("Pay you for what")
		and not bool(forced.get("ok", true)) and String(forced.get("reason_text", "")) == String(shut.hint), "no deed, no bounty, and the watch says so", [shut, a])
	_road_row(901, "highwaymen", "beaten", 3)
	_road_row(902, "patrol", "fought", 2)
	await _open_watch()
	var b := await _click("claim_bounty_stipend")
	_road_row(903, "highwaymen", "fought", 3)
	await _open_watch()
	var c := await _click("claim_bounty_stipend")
	var d := await _click("claim_bounty_stipend")
	var due := 3 * ValleyRoadEncounters.BOUNTY_PER_HEAD_CP
	_gate("SA2", b.purse == 0 and c.purse == due and String(c.said).contains(VoiceWords.money(due)) and String(c.said).contains(VoiceWords.money(p.purse()))
		and d.purse == 0, "a fight won is paid once, by the head, and the card names the real purse; a lost one and one with the watch are not", [b, c, d])
	_gate("SA3", unwritten(WildEncounterLog.BOUNTY_KINDS, WildEncounterLog.BOUNTY_TRACES).is_empty() and not unwritten(["highwaymen"], ["slain"]).is_empty(),
		"the watch pays for the endings the road's own data writes (planted: an ending nobody writes)", unwritten(WildEncounterLog.BOUNTY_KINDS, WildEncounterLog.BOUNTY_TRACES))


## The card asked again: what was put in his hands behind an open card shows on it the next time he comes up.
func _reopen(encounter: String) -> void:
	await p.close_all()
	v.action_open_road_encounter(encounter, slot)
	await p.frames(4)


func _salt() -> void:
	await p.close_all()
	_money(200)
	v.action_open_road_encounter("salt_caravan", slot)
	await p.frames(4)
	var price := num(String(_choice("buy_salt_provisions").get("hint", "")))
	var a := await _click("buy_salt_provisions")
	_gate("SB1", price > 0 and a.purse == -price and a.salt == 1 and String(a.said).contains(VoiceWords.money(price)) and String(a.said).contains(VoiceWords.money(p.purse()))
		and String(_facts().get("Your purse", "")) == VoiceWords.money(p.purse()), "the price on the button leaves the real purse, the salt is in the pack", [price, a, _facts()])
	var led := v.session.m9_world.item_ledger
	var none := await _click("trade_valley_pelts")
	led.add_goods(slot, "wolf_pelt", 1, {"stolen": true})
	await _reopen("salt_caravan")
	var hot := await _click("trade_valley_pelts")
	led.add_goods(slot, "wolf_pelt", 1)
	await _reopen("salt_caravan")
	var sold := await _click("trade_valley_pelts")
	_gate("SB3", none.purse == 0 and String(none.said).contains("no hide") and hot.purse == 0 and led.goods_count(slot, "wolf_pelt", "", 1) == 1
		and sold.purse > 0 and String(sold.said).contains(VoiceWords.money(sold.purse)) and led.goods_count(slot, "wolf_pelt", "", 0) == 0,
		"a hide is sold out of the pack or not at all (planted: a stolen one)", [none, hot, sold])
	led.take_goods(slot, "wolf_pelt", 9)
	var j0 := (v.session.surfaces.player_state(slot).get("journal", []) as Array).size()
	var news := await _click("purchase_trade_rumour")
	_gate("SB4", news.purse == -ValleyRoadEncounters.RUMOUR_PRICE_CP and (v.session.surfaces.player_state(slot).get("journal", []) as Array).size() > j0,
		"news costs its price and is in the journal", news)
	var had := p.purse()
	_money(-had)
	await _reopen("salt_caravan")
	var x := await _click("buy_salt_provisions")
	var y := await _click("purchase_trade_rumour")
	await _reopen("wandering_minstrel")
	var z := await _click("commission_chronicle_verse")
	_gate("SB2", p.purse() == 0 and x.salt == 0 and [x, y, z].all(func(r: Dictionary) -> bool: return String(r.said).contains("your purse holds no coppers")),
		"an empty purse buys nothing, and is told so", [x, y, z])
	_money(had)


## One load of chipped ore a day, sold and gone: the old card paid about 44 coppers a click without end.
func _quarry() -> void:
	await p.close_all()
	v.action_open_wilderness_site("quarry_outcrop", slot)
	await p.frames(4)
	var led := v.session.m9_world.item_ledger
	var ore0 := led.goods_count(slot, "ferrous.deep")
	var bare := await _click("load_salvaged_ore")
	await _click("chip_ore_seam")
	var rows: Array = [await _click("load_salvaged_ore"), await _click("load_salvaged_ore"), await _click("load_salvaged_ore")]
	var one_load := func(r: Array) -> bool: return int(r[0].purse) > 0 and int(r[1].purse) == 0 and int(r[2].purse) == 0
	_gate("SH1", bare.id == "" and bare.purse == 0 and String(bare.said).contains("nothing chipped") and one_load.call(rows) and String(rows[1].said).contains("once a day")
		and led.goods_count(slot, "ferrous.deep") == ore0 and not one_load.call([{"purse": 44}, {"purse": 44}, {"purse": 44}]),
		"the haulers buy one chipped load a day and take it along (planted: the old card's three)", [bare, rows, ore0, led.goods_count(slot, "ferrous.deep")])


func _farrier() -> void:
	await p.close_all()
	v.action_open_activity_station("royal_stables", slot)
	await p.frames(4)
	var c := p.read_card()
	var text := str(c) + str(_facts())
	var before := p.purse()
	var r := v.activity_stations.perform_station_action("royal_stables", "fit_winter_calkins", slot)
	_gate("SC1", not c.is_empty() and _choice("fit_winter_calkins").is_empty() and not text.to_lower().contains("silver") and not bool(r.get("ok", true)) and p.purse() == before,
		"the farrier sells no shoes for a silver nobody has", text)


func _watch() -> void:
	await _open_watch()
	var shut := _choice("rank_volunteer_watch")
	var day := await _click("rank_volunteer_watch")
	_gate("SD1", not bool(shut.on) and day.id == "" and day.realm == 0 and day.town == 0 and day.min <= 2 and String(shut.hint).contains("dusk"), "by day the night watch is not stood, and its button says from when", [p.clock(), shut, day])
	await p.close_all()
	for _i in 8:
		if ValleyRankVerbs.watch_minutes(_minute()) > 0:
			break
		await p.press(&"rest_wait")
		await p.frames(3)
		if await p.click_choice(["wait_dusk", "wait_hour"]) == "":
			break
		await p.close_all()
		await p.frames(5)
	await _open_watch()
	var want := ValleyRankVerbs.watch_minutes(_minute())
	var rows: Array = [await _click("rank_volunteer_watch")]
	var first: Dictionary = rows[0]
	_gate("SD2", want > 0 and absi(int(first.min) - want) <= 2 and absi(posmod(_minute(), 1440) - 360) <= 3 and first.realm > 0 and first.town > 0 and first.purse == 0
		and String(first.said).contains("06:00"), "a night watch lasts from dusk to dawn, and lifts the standing a little", [p.clock(), want, first])
	for _i in 5:
		rows.append(await _click("rank_volunteer_watch"))
	var old_rule: Array = []
	for i in 6:
		old_rule.append({"realm": 60 if i == 0 else 0, "min": 0})
	_gate("SD3", one_watch(rows) and not one_watch(old_rule), "six clicks are one watch (planted: the old rule, 60 for a click in no time)", rows)

	# One number each. The card's own line, then the hall's book, then a house for sale.
	var said := String(first.said)
	var place := v.session.settlement_name()
	var card_realm := num(said.get_slice("Your standing with", 1).get_slice(" is ", 1))
	var card_town := num(said.get_slice(" it is ", 1))
	await p.close_all()
	var hall := ValleyLife.of(v).provider(ValleyFactionHall.NAME) as ValleyFactionHall
	hall.open_hall()
	await p.frames(4)
	var hall_you := String(_facts().get("You", ""))
	var hall_body := String(p.read_card().get("body", ""))
	await p.close_all()
	var homes := ValleyHomes.of(v.session)
	var life := ValleyLife.of(v).provider("property") as ValleyHomesLife
	var asked := ""
	for bid: Variant in homes.deeds_book().properties:
		if homes.min_standing_of(int(bid)) > 0 and not homes.house_by_bid(int(bid)).is_empty():
			life.open_sale(v, int(bid))
			await p.frames(4)
			asked = String(_facts().get("Standing in " + place, ""))
			break
	await p.close_all()
	var ok := card_realm == _rep_realm() and card_town == _rep_town() and hall_you.contains("standing %d with" % _rep_realm()) and asked.contains("you have %d" % _rep_town())
	_gate("SD4", ok and card_realm != card_town and not hall_you.contains("standing %d with" % card_town) and not hall_body.contains("I do not know your name"),
		"the card, the hall's book and the house name the same two standings, each by whose it is", [said, hall_you, hall_body, asked])


func _collect() -> void:
	var c := p.read_card()
	read_lines.append_array([String(c.get("title", "")), String(c.get("body", "")), String(c.get("notice", ""))])
	for ch: Dictionary in c.get("choices", []):
		read_lines.append_array([String(ch.text), String(ch.hint)])
	var f := _facts()
	for k: String in f:
		read_lines.append("%s: %s" % [k, f[k]])


func _all_words() -> void:
	_money(600)
	v.session.m9_world.item_ledger.add_goods(slot, "bear_pelt", 1)
	_road_row(950, "looters", "fought", 2)
	var caps0 := v.sound_bank.captions_for_slot(slot).size()
	var nf := v.session.notice_feed
	var notes0 := nf.get_journal(slot).size()
	var pressed := 0
	for spec: Array in [["road", ValleyRoadEncounters.ENCOUNTER_ORDER], ["station", ValleyActivityStations.STATION_ORDER],
			["site", v.wilderness_sites.list_sites().map(func(s: Dictionary) -> String: return String(s["id"]))]]:
		for id: String in spec[1]:
			await p.close_all()
			match String(spec[0]):
				"road":
					v.action_open_road_encounter(id, slot)
				"station":
					v.action_open_activity_station(id, slot)
				"site":
					v.action_open_wilderness_site(id, slot)
			await p.frames(3)
			_collect()
			for ch: Dictionary in p.read_card().get("choices", []):
				if String(ch.id).begins_with("realm_") or not bool(ch.on):
					continue           # the decrees and plots are pages of their own, with tests of their own
				await p.click_choice([String(ch.id)])
				await p.frames(2)
				pressed += 1
				_collect()
	await p.close_all()
	for rec: Dictionary in v.sound_bank.captions_for_slot(slot).slice(caps0):
		read_lines.append(String(rec.get("raw_text", "")))
	for i in maxi(0, nf.get_journal(slot).size() - notes0):
		read_lines.append(String((nf.get_journal(slot)[i if notes0 == 0 else notes0 + i] as Dictionary).get("text", "")))
	var bad := {}
	for l: String in read_lines:
		var b := bad_words(l)
		if b != "":
			bad[b] = true
	var planted := 0
	var old_lines: Array[String] = ["SET_PIN (1/5 pins set, shear 146.4, torque 680)", "Stag-Hollow Blind: Tracked Red Deer [^V chevron_hoof] heading 65°.",
		"Destrier charged at 12.3 m/s (83.4 kJ shock impact)!", "salvaged bowstring_coil (x1)", "SALT BOUGHT (-33 CP)", "Census #3 Filed", "Farrier fitted Winter Calkin Shoes (-24 silver)"]
	for l: String in old_lines:
		planted += 1 if bad_words(l) != "" else 0
	_gate("SE1", pressed >= 30 and bad.is_empty() and planted == old_lines.size(), "every button pressed, every line read plain (planted: seven old lines)",
		"%d pressed, %d lines, planted %d; bad: %s" % [pressed, read_lines.size(), planted, "\n   ".join(PackedStringArray(bad.keys()))])
	if OS.get_environment("Z_PRINT_LINES") != "":
		for l: String in read_lines:
			print("   | " + l)


func _dark() -> void:
	var wp := WildPlaces.new()
	# The day this journey stands on has a length of its own (DayLight): there is one dark on it too, and it is the season's.
	var season := DayLight.today
	var one := true
	for m in range(0, 1440, 7):
		one = one and wp.in_hours("night", m / 60.0) == OrientationLine.is_dark(m)
	var falls := DayLight.clock_hour(20.5)
	one = one and wp.in_hours("day", falls - 0.2) and wp.in_hours("night", falls + 0.2)
	_gate("SF0", one and not is_nan(season), "one dark on this day of the year", "it falls at %s" % DayLight.hhmm(falls))
	DayLight.today = NAN                                  # and the numbers as they were tuned, on a day of no season
	var now_bad := dark_quarrels(func(h: float) -> bool: return wp.in_hours("night", h), func(h: float) -> bool: return wp.in_hours("day", h))
	var old_bad := dark_quarrels(func(h: float) -> bool: return h >= 21.0 or h < 5.0, func(h: float) -> bool: return h >= 6.0 and h < 19.0)
	var same := true
	for m in range(0, 1440, 7):
		same = same and wp.in_hours("night", m / 60.0) == OrientationLine.is_dark(m)
	_gate("SF1", now_bad.is_empty() and same and not old_bad.is_empty() and wp.in_hours("day", 20.0 + 16.0 / 60.0) and wp.in_hours("night", 20.0 + 43.0 / 60.0),
		"one dark: work until it falls (20:16), stars once it has (20:43) (planted: the old hours)", "old quarrels %s" % str(old_bad.slice(0, 6)))
	DayLight.today = season


func _old_save() -> void:
	var enc := v.road_encounters
	var st := enc.export_state_dict()
	var mine: Dictionary = (st["slots"] as Dictionary)[str(slot)]
	mine["coin_cp"] = 699
	mine["valley_pelts"] = 6
	mine["salt_provisions"] = 2
	var ok := enc.import_state_dict(JSON.parse_string(JSON.stringify(st)) as Dictionary)
	var sum := enc.get_slot_summary(slot)
	var lg := WildEncounterLog.of(v.session)
	var row: Dictionary = JSON.parse_string(JSON.stringify(lg.to_dict(slot)))
	var back := WildEncounterLog.new()
	back.from_dict(slot, row)
	row.erase("bounty_to")
	var older := WildEncounterLog.new()
	var older_ok: bool = older.from_dict(slot, row)["ok"]
	_gate("SG1", ok and p.purse() != 699 and int(sum["coin_cp"]) == p.purse() and int(sum["salt_provisions"]) == _pack("salt")
		and back.bounty_due(slot).is_empty() and older_ok and older.bounty_due(slot).size() == 2,
		"an old save loads, its made-up purse is forgotten; a bounty paid stays paid", [int(sum["coin_cp"]), p.purse(), back.bounty_due(slot).size(), older.bounty_due(slot).size()])

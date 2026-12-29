extends SceneTree
## Lane N, the city's life by keys (docs/cloud/n/CITY_LIFE.md): from New Journey with the wide country, in its far city. The road there
## is test_wide_journey's; here he is set down inside the gate (code), and from then on E, the card's buttons, F5 and F9 are his.
##   CE0 THERE    the city is awake and has its day (TownCity gave it)
##   CE1 HOURS    at half past four in the morning the baker's is open and he can buy a loaf by keys, while the smith's is shut and no smith stands
##                there; at three in the afternoon it is the other way round
##   CE2 GUEST    on market day a villager is spoken to by E and says where he is from; the dusk bell before it named the villages
##   CE3 DEEDS    in the guildhall, the court, the changer's and the theatre one thing each is done by its row, and costs what it said
##   CE4 DEARTH   the Chronicle's own famine in the city: a line before the baker's; he stands in it for a loaf, once a day
##   CE7 CRIER    a war of the city's realm or a new crown, as the Chronicle has it: at noon a crier has it on the square; heard by E, asked why
##   CE9 CURFEW   a war's curfew: one of the watch tells him to go in, and an hour later the next takes a fine, once a night
##   CE8 FIRE     the Chronicle's own fire in the city (lit by a deed, by code): a house in flames, people with buckets, he among them by E
##   CE5 QUARTER  a keeper in the fine quarter asks more for the same thing than one in the poor (where the city has both)
##   CE6 KEPT     F5 and F9 in the city: the same day, the same people in the same places, but those whose house or whose tavern has burnt since; a week on, it lives again
## Planted: N_CITY_PLANT=seven_to_six (the plain day): CE1 red.
##   REALM_REGION=1 godot --headless --path game --script res://scenes/valley/n/tests/test_n_city_e2e.gd [-- preset=old_empire seed=1]

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var rec := {}
var sid := ""
var launcher: Object = null
var passed := 0
var failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	OS.set_environment("REALM_COUNTRY", "wide")
	_run.call_deferred()


func _ok(gate: String, cond: bool, label: String, detail := "") -> void:
	passed += 1 if cond else 0
	failed += 0 if cond else 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, "" if detail == "" else " -- " + detail])


func purse() -> int:
	return v.session.surfaces.coin_of(v.local_slot)


func tw() -> SettlementCrowd.Town:
	var sc := SettlementTalk.crowd_of(v)
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if TownCity.sid_of(t) == sid:
			return t
	return null


func hour_to(h: float) -> void:
	for _i in 60:
		var d := fposmod(h - TownLife.hour_of(v), 24.0)
		if d < 0.02 or d > 23.9:
			break
		ValleyOrientation.pass_minutes(v, mini(60, maxi(1, roundi(d * 60.0))))
		await D.frames(3)
	await D.frames(60)


## Days go by (code: a night's sleep is test_n_time_e2e's), until `day` of the town and hour `h`.
func day_to(day: int, h: float) -> void:
	for _i in 90:
		var left := day * 1440.0 + h * 60.0 - TownLife.now_min(v)
		if left <= 0.5:
			break
		ValleyOrientation.pass_minutes(v, mini(720, ceili(left)))
		await D.frames(4)
	await D.frames(80)


func biz(kind: String) -> Dictionary:
	for b: Dictionary in tl.businesses(v):
		if String(b["sid"]) == sid and String(b["kind"]) == kind:
			return b
	return {}


## To the house's door, and E.
func to_door(b: Dictionary) -> void:
	tl.put_down()
	await D.frames(3)
	await D.go_to(b)
	await D.frames(20)
	await D.press(&"interact")
	await D.frames(6)


func card_text() -> String:
	var out := PackedStringArray()
	for n: Node in v.hud_orchestrator.interaction_card.find_children("*", "", true, false):
		if (n is Label or n is RichTextLabel) and (n as Control).is_visible_in_tree():
			out.append(String(n.get(&"text")))
	return " | ".join(out)


## Who works at `b` and is out of doors or within it now.
func at_work(b: Dictionary) -> int:
	var n := 0
	for a: SettlementCrowd.Agent in tw().agents:
		if CityDay.work_of(a.r, tw().ctx) == String(b["building_id"]):
			var k := String(a.spots[a.hours[int(TownLife.hour_of(v))]]["kind"])
			n += int(k in ["work", "inside", "post"])
	return n


## What a house's people do by the hour, for the log.
func say(b: Dictionary) -> void:
	var t := tw()
	for a: SettlementCrowd.Agent in t.agents:
		if CityDay.work_of(a.r, t.ctx) == String(b["building_id"]):
			print("NOTE %s at %s, %s: %s" % [a.name, b["name"], str(CityDay.hours_of(t.ctx, t.day, String(b["building_id"]))), " ".join(Array(a.hours).map(func(e: int) -> String: return String(a.spots[e]["kind"]).left(3)))])
	print("NOTE day %d, given %s, %s, laid %d of %d, crises %s, card's own %s" % [TownLife.today(v), str(t.day.get("market")), str(t.day.get("crises")), t.agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.day_rev == t.day_rev).size(), t.agents.size(),
		str(tl.crises_at(v, sid)), str(TownModel.hours_of(b, tl.crises_at(v, sid), tl.rhythm_at(v, sid)))])


func clear_fights() -> void:
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0


func _run() -> void:
	print("test_n_city_e2e: a day in the far city")
	CityDay.planted = OS.get_environment("N_CITY_PLANT")
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	D = TD.new(self, "n_city")
	var j := await LJ.begin(self, "n_city", String(args.get("preset", "old_empire")), int(args.get("seed", "1")))
	v = j.get("v")
	D.v = v
	launcher = j.get("launcher")
	if not bool(j.get("ok", false)) or v.world.region == null or not v.world.region.design.plan.has("wide"):
		_ok("CE0", false, "New Journey lays the wide country", str(j.get("error", "")))
		await _end()
		return
	v.world.arrival_timeout_s = 300.0
	clear_fights()
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	await D.frames(20)
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	var part := ""
	for want: String in ["city", "town"]:
		for h: Dictionary in v.session.valley_map.hamlets:
			if part == "" and String(h.get("part", "")) == want:
				part = want
				for r: Dictionary in v.world.region.design.settlement_recs:
					if String(r["hamlet_id"]) == String(h.get("plan_id", "")):
						rec = r
	if rec.is_empty():
		_ok("CE0", false, "the country has a city or a town")
		await _end()
		return
	sid = "s%d" % int(rec["settlement_id"])
	v.session.surfaces.credit_coin(v.local_slot, 900)
	v.session.purse.reconcile(v.local_slot)
	var c: Vector2 = rec["pos"]
	LJ.stand(v, Vector3(c.x, 0, c.y))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 300000 and (v.world.is_held(v.player_actor) or tw() == null or not tw().live):
		await physics_frame
	LJ.stand(v, Vector3(c.x, 0, c.y))
	await D.frames(90)
	print("NOTE %s, %s, wealth %d, districts %s" % [rec["name"], rec["tier"], int(rec.get("wealth", 1)), str(_districts())])
	_ok("CE0", tw() != null and tw().live and tw().laid.size() == tw().agents.size(), "%s is awake and has its day" % rec["name"], "%d people, %d ms" % [tw().agents.size() if tw() != null else 0, Time.get_ticks_msec() - t0])
	for part_name: String in String(args.get("only", "hours,guest,deeds,quarter,crier,curfew,fire,kept,dearth")).split(","):
		await call(StringName("_" + part_name))
	await _end()


func _districts() -> Dictionary:
	var out := {}
	for b: Dictionary in rec["buildings"]:
		out[String(b.get("district", ""))] = int(out.get(String(b.get("district", "")), 0)) + 1
	return out


func _end() -> void:
	print("N_CITY_E2E_SUMMARY: passed=%d failed=%d" % [passed, failed])
	CityDay.planted = ""
	if launcher != null and is_instance_valid(launcher):
		(launcher as Node).queue_free()
	await process_frame
	await process_frame
	quit(0 if failed == 0 else 1)


## The next day that is no market, no rest, no feast.
func plain_day(from: int) -> int:
	for d in range(from, from + 40):
		var st := TownCity.state(tl, v, sid, d, [])
		if not st["market"] and not st["rest"] and not st["feast"]:
			return d
	return from


func _hours() -> void:
	var baker := biz("bakery")
	var smith := biz("smith")
	if baker.is_empty() or smith.is_empty():
		_ok("CE1", false, "the city has a baker and a smith", str(TownCity.shops_of(tl, v, sid).values()))
		return
	await day_to(plain_day(TownLife.today(v) + 1), 4.5)
	say(baker)
	say(smith)
	var b5 := at_work(baker)
	var s5 := at_work(smith)
	await to_door(baker)
	print("NOTE card: %s" % card_text().left(200))
	var before := purse()
	var in_buy: bool = await D.click("buy")
	print("NOTE the shelf: %s, purse %d" % [", ".join(LJ.card_ids(v)), before])
	var first := ""
	for cid: String in LJ.card_ids(v):
		if first == "" and cid.begins_with("buy:"):
			first = cid
	var got: bool = await D.click(first)
	var paid := before - purse()
	tl.put_down()
	await to_door(smith)
	print("NOTE at the smith's: %s" % card_text().left(120))
	var shut_smith := not ((LJ.card_ids(v).has("buy") or LJ.card_ids(v).has("sell")) and card_text().begins_with(String(smith["name"])))
	await hour_to(15.0)
	var b15 := at_work(baker)
	var s15 := at_work(smith)
	await to_door(baker)
	var shut_baker := not (LJ.card_ids(v).has("buy") and card_text().begins_with(String(baker["name"])))
	print("NOTE at three: %s" % card_text().left(120))
	tl.put_down()
	_ok("CE1", b5 > 0 and s5 == 0 and in_buy and got and paid > 0 and shut_smith and b15 == 0 and s15 > 0 and shut_baker, "the baker's morning and the smith's afternoon, card and man alike",
		"at half past four: %d at the oven, %d at the forge, something baked for %d; at three: %d and %d; shut doors %s %s" % [b5, s5, paid, b15, s15, shut_smith, shut_baker])


func _guest() -> void:
	var d := TownLife.today(v) + 1
	while not TownCity.market_held(tl, v, sid, d) and d < TownLife.today(v) + 12:
		d += 1
	await day_to(d - 1, 16.5)
	var c: Vector2 = rec["pos"]
	await D.run_to(Vector3(c.x, 0, c.y))
	var toasts: Array = []
	var hud: Object = v.get(&"hud")
	var said := ""
	var dusk := 0
	for _i in 6:
		ValleyOrientation.pass_minutes(v, 40)
		await D.frames(50)
		for l: Node in (hud as Node).find_children("*", "Label", true, false):
			if String(l.get(&"text")).contains("market day in"):
				said = String(l.get(&"text"))
				dusk = int(TownLife.hour_of(v))
	toasts.append(said)
	await day_to(d, 11.0)
	await D.run_to(Vector3(c.x, 0, c.y))
	await D.frames(120)
	say(biz("bakery"))
	print("NOTE visitors: %s" % str(tw().agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.r.has("visitor")).map(func(a: SettlementCrowd.Agent) -> String: return "%s %s" % [a.phase, " ".join(Array(a.hours).map(func(e: int) -> String: return String(a.spots[e]["kind"]).left(3)))]).slice(0, 3)))
	var there: Array = tw().agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.r.has("visitor") and a.phase != &"indoors")
	var who: SettlementCrowd.Agent = null
	for a: SettlementCrowd.Agent in there:
		if a.phase == &"at" and (who == null or a.pos2.distance_to(c) < who.pos2.distance_to(c)):
			who = a
	var open := false
	var name := ""
	if who != null:
		for _try in 6:
			var side := (who.pos2 - c).normalized() if who.pos2.distance_to(c) > 0.5 else Vector2(0, 1)
			LJ.stand(v, Vector3(who.pos2.x, 0, who.pos2.y) - Vector3(side.x, 0, side.y) * 1.5, Vector3(who.pos2.x, 0, who.pos2.y))
			await D.frames(40)
			await D.press(&"interact")
			await D.frames(10)
			var talk := SettlementTalk.of(v)
			open = talk.talking_key != ""
			name = talk.talking_key
			if open:
				talk.close()
				await D.frames(6)
				if (tw().by_key.get(name) as SettlementCrowd.Agent) != null and (tw().by_key[name] as SettlementCrowd.Agent).r.has("visitor"):
					break
				open = false
			tl.put_down()
	_ok("CE2", there.size() > 0 and open and said != "", "market day: %d villagers in the city, one of them spoken to by E" % there.size(), "%s from %s; the bell at %d: \"%s\"" % [who.name if who != null else "nobody", who.r["visitor"] if who != null else "?", dusk, said])


func _deeds() -> void:
	var d := plain_day(TownLife.today(v) + 1)
	await day_to(d, 9.2)
	var did := PackedStringArray()
	var not_done := PackedStringArray()
	for row: Array in [["guildhall", "join", 9.2], ["courthouse", "bet_verdict", 10.0], ["money_changer", "assay_purse", 12.0], ["theatre", "watch_play", 15.0]]:
		var b := biz(String(row[0]))
		if b.is_empty():
			not_done.append("%s: none in %s" % [row[0], rec["name"]])
			continue
		if TownLife.hour_of(v) < float(row[2]):
			await hour_to(float(row[2]))
		var p0 := purse()
		await to_door(b)
		var ids := LJ.card_ids(v)
		var cost := 0
		for act: Dictionary in TownCatalog.kind(String(row[0])).get("acts", []):
			if String(act["id"]) == String(row[1]):
				cost = int(act.get("cost", 0))
		var ok: bool = await D.click("act:" + String(row[1]))
		await D.frames(10)
		(did if ok and purse() != p0 else not_done).append("%s: %s, %d -> %d (%d asked)%s" % [row[0], row[1], p0, purse(), cost, "" if ok else " rows " + ",".join(ids)])
		tl.put_down()
	_ok("CE3", not_done.is_empty(), "guild, court, changer and theatre: a thing done in each by its row", "; ".join(did) + (" | NOT: " + "; ".join(not_done) if not not_done.is_empty() else ""))


func _quarter() -> void:
	var by := {}
	for b: Dictionary in tl.businesses(v):
		if String(b["sid"]) == sid:
			by[TownCity.district_of(v, tl, b)] = (tl.handlers["city"] as TownCity).price_bp(tl, v, b)
	var fine := maxi(int(by.get("noble", 0)), int(by.get("palace", 0)))
	var poor := mini(int(by.get("slum", 0)), mini(int(by.get("docks", 0)), int(by.get("outside", 0))))
	_ok("CE5", (fine > 0 or not (by.has("noble") or by.has("palace"))) and (poor < 0 or not (by.has("slum") or by.has("docks") or by.has("outside"))), "the same thing costs by its quarter", str(by))


func _crier() -> void:
	var id := int(rec["settlement_id"])
	var part := tl.handlers["city"] as TownCity
	var days := 0
	var ch: Object = v.session.chronicle
	var mine := 0
	for t: Dictionary in ch.call(&"get_settlements"):
		if int(t["id"]) == id:
			mine = int(t.get("owner", 0))
	for rl: Dictionary in ch.call(&"get_realms"):
		if TownCity.news(v, id).is_empty() and int(rl["id"]) != mine and mine != 0:
			ch.call(&"debug_declare_war", int(rl["id"]), mine)
			ValleyOrientation.pass_minutes(v, 90)
			await D.frames(4)
	var news := TownCity.news(v, id)
	if news.is_empty():
		_ok("CE7", false, "in sixty days nothing for a crier")
		return
	await hour_to(12.8)
	await D.frames(300)
	var c := part._crier(v)
	var heard := ""
	var why := ""
	if not c.is_empty():
		var a: SettlementCrowd.Agent = c["agent"]
		await D.run_to(Vector3(a.pos2.x + 1.3, 0, a.pos2.y), Vector3(a.pos2.x, 0, a.pos2.y))
		await D.frames(20)
		await D.press(&"interact")
		await D.frames(6)
		heard = card_text()
		await D.click("city:why")
		await D.frames(6)
		why = card_text()
		tl.put_down()
	_ok("CE7", not c.is_empty() and heard.contains(String(news[0]["text"]).left(24)) and why != heard, "what the Chronicle has, a crier has on the square at noon", "after %d days: %s | asked why: %s" % [days, heard.left(260), why.left(200)])


func _curfew() -> void:
	var id := int(rec["settlement_id"])
	if int(tw().day.get("curfew_from", -1)) < 0:            # as _crier: a war of its realm
		var ch: Object = v.session.chronicle
		var mine := 0
		for t: Dictionary in ch.call(&"get_settlements"):
			mine = int(t.get("owner", 0)) if int(t["id"]) == id else mine
		for rl: Dictionary in ch.call(&"get_realms"):
			if int(rl["id"]) != mine and mine != 0 and not ("war" in tl.crises_at(v, sid)):
				ch.call(&"debug_declare_war", int(rl["id"]), mine)
				ValleyOrientation.pass_minutes(v, 90)
				await D.frames(4)
	await hour_to(22.0)
	await D.frames(300)
	var said: Array = []
	var p0 := purse()
	for _round in 2:
		for _try in 60:
			var best: SettlementCrowd.Agent = null
			for a: SettlementCrowd.Agent in tw().agents:
				if a.r.has("watch") and a.phase == &"at" and (best == null or a.pos2.distance_to(rec["pos"]) < best.pos2.distance_to(rec["pos"])):
					best = a
			if best != null:
				LJ.stand(v, Vector3(best.pos2.x + 3.0, 0, best.pos2.y))
			await D.frames(20)
			var cu: Dictionary = TownLifeLog.of(v.session).part(v.local_slot, "city").get("curfew", {})
			if cu.size() > 0 and int(cu["fined"]) == _round:
				break
		said.append(str(TownLifeLog.of(v.session).part(v.local_slot, "city").get("curfew", {})))
		if _round == 0:
			ValleyOrientation.pass_minutes(v, 65)
			await D.frames(60)
	_ok("CE9", int((TownLifeLog.of(v.session).part(v.local_slot, "city").get("curfew", {}) as Dictionary).get("fined", 0)) == 1 and p0 - purse() == 6, "a curfew: the watch tells him once, and an hour later takes its fine", "%s; %d coppers; crises %s, curfew from %d" % [" then ".join(PackedStringArray(said)), p0 - purse(), str(tl.crises_at(v, sid)), int(tw().day.get("curfew_from", -1))])


func _fire() -> void:
	var id := int(rec["settlement_id"])
	var lit := false
	for _i in 6:
		v.session.chronicle.call(&"debug_ignite", id, 140, 0)
		lit = true
		ValleyOrientation.pass_minutes(v, 61)
		await D.frames(4)
		if "fire" in tl.crises_at(v, sid):
			break
	await D.frames(300)
	var part := tl.handlers["city"] as TownCity
	if not ("fire" in tl.crises_at(v, sid)):
		_ok("CE8", false, "the Chronicle has a fire in the city", "deed %s, crises %s" % [lit, str(tl.crises_at(v, sid))])
		return
	var b: Dictionary = part._fires.get(tw().idx, {})
	var d: Vector2 = b.get("door", Vector2.ZERO)
	var out := (d - Vector2(b.get("pos", Vector2.ZERO))).normalized()
	await D.run_to(Vector3(d.x + out.x * 3.5, 0, d.y + out.y * 3.5), Vector3(d.x, 0, d.y))
	await D.frames(200)
	var hands := tw().agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.place_kind == "queue").size()
	await D.press(&"interact")
	await D.frames(6)
	var f0 := TownLifeLog.of(v.session).fame(v.local_slot, sid)
	var h0 := TownLife.now_min(v)
	var ok: bool = await D.click("city:carry")
	await D.frames(6)
	_ok("CE8", part.fire != null and hands >= 8 and ok and TownLifeLog.of(v.session).fame(v.local_slot, sid) > f0 and TownLife.now_min(v) - h0 >= 55.0, "a house of the city burns while the Chronicle has a fire there; he carries water with %d others" % hands, "sky '%s'; " % SettlementTalk.crowd_of(v).sky_asks + card_text().left(160))
	tl.put_down()


## Where the town's day has each of them, hour by hour (what the weather makes of it is the sky's own save).
func _look() -> Dictionary:
	var out := {}
	for a: SettlementCrowd.Agent in tw().agents:
		out[a.key] = Array(a.by_hour).map(func(e: int) -> Array: return [a.spots[e]["kind"], a.spots[e]["anchor"], a.spots[e]["pt"]])
	return out


## The same place in every hour, to a hand's breadth. (It found a fault: a town that woke before its houses had grown kept the planner's
## doors, up to 1.8 m beside the doorway, and had others after a load. SettlementCrowd._hang_doors.)
static func _same_day(a: Array, b: Array, breadth := 0.1) -> bool:
	if a.size() != b.size():
		return false
	for h in a.size():
		if a[h][0] != b[h][0] or a[h][1] != b[h][1] or (a[h][2] as Vector2).distance_to(b[h][2]) > breadth:
			return false
	return true


## Until every house of the city has its true doorway and all have taken up the day.
func _hung() -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 240000 and (tw().unhung > 0 or tw().lay_task >= 0 or tw().agents.any(func(a: SettlementCrowd.Agent) -> bool: return a.day_rev != tw().day_rev)):
		await process_frame
	print("NOTE doorways still the planner's: %d, after %d ms" % [tw().unhung, Time.get_ticks_msec() - t0])


## Every house of the city as its people and its record have it: id -> "type role, so many live there".
func _stands() -> Dictionary:
	var live := {}
	for r: Dictionary in tw().cast["residents"]:
		live[String(r["home"])] = int(live.get(String(r["home"]), 0)) + 1
	var out := {}
	for b: Dictionary in tw().rec["buildings"]:
		out[String(b["id"])] = "%s %s, %d live there" % [b["type"], b["role"], int(live.get(String(b["id"]), 0))]
	return out


const RING_M := 10.0               # the crowd stands up to 5 m round a fountain or a stand (SettlementCrowd._spot): two places in one ring


func _kept() -> void:
	await hour_to(20.0)
	var c: Vector2 = rec["pos"]
	await D.run_to(Vector3(c.x, 0, c.y))
	await _hung()
	var before := _look()
	var shops0 := TownCity.shops_of(tl, v, sid)
	var stood0 := _stands()
	var st0 := str([tw().day, SettlementTalk.crowd_of(v).sky_asks]).left(900)
	var day := TownLife.today(v)
	await D.press(&"quick_save")
	await D.frames(120)
	await D.press(&"quick_load")
	await D.frames(60)
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 300000:
		var w: Variant = launcher.get(&"active_world")
		if w is LivingValley and (w as LivingValley).world != null and (w as LivingValley).world.region != null and not (w as LivingValley).world.is_held((w as LivingValley).player_actor):
			v = w
			D.v = v
			tl = ValleyLife.of(v).provider("townlife") as TownLife
			if tl != null and tw() != null and tw().live and not tw().day.is_empty():
				break
		await process_frame
	await _hung()
	clear_fights()
	var now := _look()
	# What the fire of CE8 has ruined is seen in ruins after a load (FC): its people live next door then. Everybody else has the same day.
	var stood1 := _stands()
	var burnt: Array = stood0.keys().filter(func(b9: String) -> bool: return not String(stood0[b9]).contains(" ruin,") and String(stood1.get(b9, "")).contains(" ruin,"))
	# A business out of a ruin opens in the next free house (CT): whoever works there, or drinks there, has another door in his day. But only a
	# burnt house may have lost its business, and no more doors may have opened than were lost: a fire once moved five.
	var shops1 := TownCity.shops_of(tl, v, sid)
	var lost: Array = shops0.keys().filter(func(b5: String) -> bool: return shops1.get(b5, "") != shops0[b5])
	var opened: Array = shops1.keys().filter(func(b6: String) -> bool: return shops0.get(b6, "") != shops1[b6])
	var moved := lost.all(func(b7: String) -> bool: return b7 in burnt) and opened.size() <= lost.size()
	print("NOTE businesses out of the ruins: %s, opened in %s" % [lost, opened])
	var hit := func(k: String) -> bool:
		return (before[k] as Array).any(func(p: Array) -> bool: return String(p[1]).trim_prefix("b:") in burnt) \
			or (now.get(k, []) as Array).any(func(p2: Array) -> bool: return String(p2[1]).trim_prefix("b:") in opened)
	var housed := burnt.all(func(b9: String) -> bool: return String(stood1[b9]).contains(", 0 live there"))
	print("NOTE in ruins since: %d houses, %d people" % [burnt.size(), before.keys().filter(hit).size()])
	# Where nobody stands inside another (SettlementCrowd._room), who comes later steps aside. A guest from a burnt house has other places to
	# go, so a few who come after him in the list stand elsewhere in the ring round the same thing in the same hour (RING_M): 5 of 562 in
	# FC's run (INBOX_N, 25 December 09:43 UTC). That is no other day. More than one in fifty, or anybody at another thing, is.
	var aside := before.keys().filter(func(k: String) -> bool: return not hit.call(k) and not _same_day(before[k], now.get(k, [])) and _same_day(before[k], now.get(k, []), RING_M)).size()
	print("NOTE a few steps aside: %d of %d" % [aside, before.size()])
	var same: bool = now.size() == before.size() and housed and moved and aside * 50 <= before.size() and (not burnt.is_empty() or aside == 0) \
		and before.keys().all(func(k: String) -> bool: return hit.call(k) or _same_day(before[k], now.get(k, []), RING_M))
	if not same:
		print("NOTE before %s\nNOTE after  %s" % [st0, str([tw().day, SettlementTalk.crowd_of(v).sky_asks]).left(900)])
		for bid: String in shops0.merged(shops1):
			if shops0.get(bid, "") != shops1.get(bid, ""):
				print("NOTE house %s was a %s, is a %s" % [bid, shops0.get(bid, "-"), shops1.get(bid, "-")])
		for bid2: String in stood0.merged(stood1):
			if stood0.get(bid2, "") != stood1.get(bid2, ""):
				print("NOTE %s was %s, is %s" % [bid2, stood0.get(bid2, "-"), stood1.get(bid2, "-")])
		var others := 0
		for k: String in before:
			var is_now: Array = now.get(k, [])
			if not hit.call(k) and not _same_day(before[k], is_now):
				others += 1
				if others <= 6:
					for h in 24:
						if is_now.is_empty() or is_now[h] != before[k][h]:
							print("NOTE %s at %d was %s, is %s" % [k, h, before[k][h], is_now[h] if not is_now.is_empty() else "gone"])
							break
		print("NOTE %d of %d have another day" % [others, before.size()])
	var day2 := TownLife.today(v)
	for _i in 7:
		ValleyOrientation.pass_minutes(v, 1440)
		await D.frames(6)
	await hour_to(11.0)
	await D.frames(300)
	var out := tw().agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.phase != &"indoors").size()
	_ok("CE6", same and day2 == day and out >= 20, "saved and loaded in the city at eight in the evening: the same day for everybody; a week on it is awake", "same %s, day %d and %d, %d out of doors a week later at eleven" % [same, day, day2, out])


func _dearth() -> void:
	var id := int(rec["settlement_id"])
	var burnt := 0
	for _i in 40:
		if "famine" in tl.crises_at(v, sid):
			break
		var r: Dictionary = v.session.perform_deed(v.local_slot, "burn_granary", {"advance_days": 0, "witnessed": false, "settlement_id": id, "pct": 95})
		burnt += int(bool(r.get("ok", false)))
		ValleyOrientation.pass_minutes(v, 1440)
		await D.frames(4)
	var real := "famine" in tl.crises_at(v, sid)
	await hour_to(7.5)
	await D.frames(400)
	var baker := biz("bakery")
	var line := tw().agents.filter(func(a: SettlementCrowd.Agent) -> bool: return String(a.spots[a.hours[7]]["kind"]) == "queue").size()
	await to_door(baker)
	var body := card_text()
	var p0 := purse()
	var h0 := TownLife.now_min(v)
	var ok: bool = await D.click("city:wait")
	await D.frames(10)
	var again: Control = v.hud_orchestrator.interaction_card
	var b2: Button = again.call(&"choice_button", "city:wait") as Button if bool(again.call(&"is_open")) else null
	_ok("CE4", real and line >= 8 and ok and p0 > purse() and TownLife.now_min(v) - h0 >= 40.0 and (b2 == null or b2.disabled), "a dearth in the city: %d in line, and he among them for a loaf" % line,
		"%d burnings, crises %s; %d coppers, %d minutes; sky %s; a second time %s; card: %s" % [burnt, str(tl.crises_at(v, sid)), p0 - purse(), int(TownLife.now_min(v) - h0), SettlementTalk.crowd_of(v).sky_asks, "refused" if b2 == null or b2.disabled else "OFFERED", body.left(160)])
	tl.put_down()

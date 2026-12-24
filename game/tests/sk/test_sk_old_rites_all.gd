extends SceneTree
## Cloud SK: every old rite of data/surfacing/old_rites.json done once in the walked valley, one after another, by the same eyes
## (docs/cloud/sk/MAGIC_PLACES.md). A new kind in the data is walked here without a line more. Set, said here: one of Belorgard's native
## places wears each kind in turn; he is set down 12 m off and walks the rest; the schools a rite asks for are given him, the clock is
## let run to its hour, and where it wants a storm the sky over the place is told to be one. (By keys alone, and saved: _live.)
##   RA0  New Journey
##   RA1  each rite: reached, not possible at the wrong hour, done; it cost what it says, gave what it says, and is over
##   RA2  its card speaks of it, what it ends is off the card, and its body is grown again with it
##   RA3  planted: with the place's memory of it taken away the same looks say it was not done
##   RA4  every school and every shape that can be learned was learned at one of them, but Rot: that is the alley's
##   RA5  no SCRIPT ERROR
## Env: SK_RITES=<kind,kind> (default all; two halves side by side take half the time). Run: godot --headless --path game --script res://tests/sk/test_sk_old_rites_all.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const QP := preload("res://tests/qa/qa_play_lib.gd")
const NAME := {"heat": "Flame", "water": "Tide", "charge": "Storm"}
const RIGHT := {"night": 22.5, "dusk": 18.2, "dawn": 6.2, "day": 11.0, "": 11.0}
const WRONG := {"night": 11.0, "dusk": 11.0, "dawn": 11.0, "day": 23.0}

var checks := 0
var fails := 0
var v: LivingValley
var slot := 0
var learned := {}
var id := ""                         # the native place that wears a kind now
var poi := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _pl() -> ValleyPlaces:
	return ValleyLife.of(v).provider("places") as ValleyPlaces


func _until(hour: float) -> void:
	var m := posmod(roundi(hour * 60.0) - roundi(ValleyPlaces.hour(v) * 60.0), 1440)
	if m > 0:
		ValleyOrientation.pass_minutes(v, m)
	await J.frames(self, 12)
	_wear(id, poi)                           # a new day lays the valley's places anew


func _up(id: String) -> bool:
	var end := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < end:
		var b := _pl().bodies
		await J.frames(self, 6)
		if b.is_up(id) and not b._busy.has(id) and int(b._up[id]["sig"]) == PoiBodyStand._sig(b.spec_for(id)):
			return true
	return false


func _wear(p_id: String, p_poi: String) -> void:
	id = p_id
	poi = p_poi
	if id == "":
		return
	_pl().ensure_plan(v)
	for r: Dictionary in _pl().plan_list:
		if String(r["id"]) == id:
			r["poi"] = poi
	_pl()._stand_bodies(v, v.world)


func _stand_at(id: String, r: Dictionary) -> bool:
	var pl := _pl()
	if not pl.bodies.rows.has(id) and PoiBody.has_body(poi):
		return false
	var at: Vector3 = pl.plan_row(id)["pos"]
	if PoiBody.has_body(String(pl.plan_row(id)["poi"])):
		var lie: Dictionary = pl.bodies.rows[id]["lie"]
		var from := (lie["mid"] as Vector2) + Vector2(sin(float(lie["yaw"])), cos(float(lie["yaw"]))) * (PoiBody.half_of(String(pl.plan_row(id)["poi"])).y + 4.0)
		LJ.stand(v, Vector3(from.x, 0.0, from.y))
		if not await _up(id):
			return false
		var hs := pl.bodies.hooks_of(id, String(r.get("at", "act")))
		at = hs[0]["pos"] if not hs.is_empty() else at
	else:
		LJ.stand(v, at + Vector3(0.0, 0.0, 5.0))
		at += Vector3(0.0, 0.0, 1.4)
	await J.frames(self, 6)
	await LJ.walk_to(self, v, at, 0.0)
	await J.frames(self, 6)
	return true


## Lays the rite's spell on its thing, through the one door every spell of a player goes (ValleyMagicLife.left_hand).
func _cast(id: String, r: Dictionary, school: String) -> void:
	var thing := OldRites.thing_of(_pl(), id, r)
	var a := v.player_actor.global_position + Vector3(0.0, 1.5, 0.0)
	OldRites.last = {}
	ValleyMagicLife.left_hand(v, slot, ValleyMagicLife.plain_recipe(school, "touch"), a, thing + Vector3(0.0, 0.8, 0.0), {})
	await create_timer(1.1).timeout
	await J.frames(self, 3)


func _choice(id: String, choice: String) -> Dictionary:
	for c: Dictionary in _pl()._place_spec(v, id, {})["choices"]:
		if String(c["id"]) == choice:
			return c
	return {}


func _leave() -> void:
	if _pl()._card != null and _pl()._card.is_open():
		LJ.press_card(v, "leave")
	await J.frames(self, 3)


func _state() -> Dictionary:
	var c := ValleyMagicLife.craft(v)
	var goods := 0
	for g: Variant in (ValleyEconomyBinding.of(v).ledger().slot_state(slot)["commodities"] as Dictionary).values():
		goods += int((g as Dictionary).get("count", 0))
	return {"coin": c.coin(slot), "hp": v.player_actor.vitals.hp / v.player_actor.vitals.max_hp, "goods": goods, "min": roundi(float(ValleyPlaces._tick(v))),
		"boons": (_pl().store(v).slot(slot)["boons"] as Dictionary).duplicate(), "heat": c.pouch(slot, "heat"), "found": (_pl().store(v).slot(slot)["discovered"] as Dictionary).size()}


## What of its price and its win did not come: [] when all did.
func _owed(r: Dictionary, was: Dictionary, now: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var price: Dictionary = r.get("price", {})
	var win: Dictionary = r.get("win", {})
	if price.has("hurt") and float(now["hp"]) > 1.0 - float(price["hurt"]) + 0.12:
		out.append("hurt (%.2f)" % float(now["hp"]))
	if int(price.get("minutes", 0)) > 0 and absi(int(now["min"]) - int(was["min"]) - int(price["minutes"])) > 10:
		out.append("minutes (%d)" % (int(now["min"]) - int(was["min"])))
	if int(now["coin"]) - int(was["coin"]) != int(win.get("coin_cp", 0)) - int(price.get("cost_cp", 0)):
		out.append("coin (%d)" % (int(now["coin"]) - int(was["coin"])))
	for b: Dictionary in [price, win]:
		if b.has("boon") and int((now["boons"] as Dictionary).get(b["boon"], -1)) < ValleyPlaces.today(v) + int(b["boon_days"]) - 1:
			out.append("boon " + String(b["boon"]))
	if win.has("item") and int(now["goods"]) != int(was["goods"]) + int(win["count"]):
		out.append("item")
	if win.has("pouch") and int(now["heat"]) <= int(was["heat"]):
		out.append("pouch")
	if win.has("reveal") and int(now["found"]) <= int(was["found"]):
		out.append("reveal (%d -> %d)" % [was["found"], now["found"]])
	if win.has("learn"):
		if String(OldRites.last.get("learned", "")) != String(win["learn"][1]) or not ValleyMagicLife.craft(v).knows(slot, String(win["learn"][0]), String(win["learn"][1])):
			out.append("learn")
		else:
			learned[String(win["learn"][1])] = true
	elif win.has("practice") and float(OldRites.last.get("practised", 0.0)) <= 0.0:
		out.append("practice")
	return out


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_old_rites_all")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("RA0", false, "New Journey boots the valley", String(j.get("error", "")))
		await LJ.finish(self, j)
		quit(1)
		return
	var trap: Variant = QP.new(self, "sk_old_rites_all").trap
	v.enable_autosave = false
	slot = v.local_slot
	await J.frames(self, 10)
	var pl := _pl()
	pl.ensure_plan(v)
	v.combat_encounters.set_wolves_lie_low(true)
	var natives: Array = pl.plan_list.filter(func(r: Dictionary) -> bool: return String(r["source"]) == "native")
	_gate("RA0", not natives.is_empty(), "New Journey boots the valley, with places of its own", str(natives.map(func(r: Dictionary) -> String: return String(r["poi"]))))
	if natives.is_empty():
		await LJ.finish(self, j)
		quit(1)
		return
	var wearer := String(natives[0]["id"])
	var only := OS.get_environment("SK_RITES").split(",", false)
	var c := ValleyMagicLife.craft(v)
	var planted := 0
	var done_n := 0
	for kind: String in OldRites.doc()["kinds"]:
		if not only.is_empty() and kind not in only:
			continue
		for r: Dictionary in OldRites.kind(kind)["rites"]:
			var name := "%s.%s" % [kind, r["id"]]
			var bad: Array[String] = []
			_wear(wearer, kind)
			pl.store(v).places.erase(id)
			pl.store(v).slot(slot)["boons"].clear()
			(pl.store(v).slot(slot)["used"] as Dictionary).clear()
			var hr := String(r.get("hours", ""))
			var good := 6.3 if r.has("band") else float(RIGHT[hr])
			await _until(good)
			if not await _stand_at(id, r):
				bad.append("not reached")
			if r.has("needs"):
				pl.store(v).place(id)["rite_" + String(r["needs"])] = ValleyPlaces.today(v)
				await _up(id)
			if r.has("cast"):
				for s: String in r["cast"]:
					if not c.knows(slot, "schools", s):
						(c._st(slot)["schools"] as Array).append(s)
			# the wrong hour, the wrong weather
			if hr != "" or r.has("band") or r.has("sky"):
				await _until(12.0 if r.has("band") or r.has("sky") else float(WRONG[hr]))
				await _up(id)
				if r.has("cast"):
					await _cast(id, r, String(r["cast"][0]))
					if String(OldRites.last.get("why", "")) != "hours":
						bad.append("not refused: %s" % OldRites.last)
				elif bool(_choice(id, "rite:" + String(r["id"])).get("enabled", true)):
					bad.append("offered at the wrong hour")
				await _until(good)
				await _up(id)
			if r.has("sky"):
				WeatherActs.sim_of(v.session).weather_state = String(r["sky"])
			var before := String(pl.bodies.made_of(id).get("vdigest", ""))
			var acts_before := (pl._place_spec(v, id, {})["choices"] as Array).size()
			var win: Dictionary = r["win"]
			if win.has("learn") and c.knows(slot, String(win["learn"][0]), String(win["learn"][1])):
				(c._st(slot)[String(win["learn"][0])] as Array).erase(String(win["learn"][1]))
			if win.has("reveal"):
				pl.store(v).slot(slot)["discovered"].clear()
			v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
			v.session.surfaces.credit_coin(slot, 5)
			v.session.purse.reconcile(slot)
			var was := _state()
			OldRites.last = {}
			if r.has("cast"):
				await _cast(id, r, String(r["cast"][0]))
			else:
				pl.open_card(v, "place", id, {})
				await J.frames(self, 3)
				if not LJ.press_card(v, "rite:" + String(r["id"])):
					bad.append("its button is not there: %s" % LJ.card_ids(v))
			_wear(id, poi)
			var now := _state()
			if String(OldRites.last.get("rite", "")) != String(r["id"]) or not bool(OldRites.last.get("ok", false)):
				bad.append("not done: %s" % OldRites.last)
			bad.append_array(_owed(r, was, now))
			if not OldRites.is_done(pl.store(v).place(id), String(r["id"])) or OldRites.open(poi, pl.store(v).place(id)).any(func(o: Dictionary) -> bool: return o["id"] == r["id"]):
				bad.append("not over")
			_gate("RA1", bad.is_empty(), name, "%s '%s'" % [bad, String(OldRites.last.get("text", "")).right(80)])
			await _leave()
			var tells := String(pl._place_spec(v, id, {})["body"]).contains(String(r["after"]))
			var still_on: Array = (r.get("shuts", []) as Array).filter(func(s: String) -> bool: return bool(_choice(id, s).get("enabled", false)))
			var grown := true
			if PoiBody.has_body(poi):
				await _up(id)
				grown = String(pl.bodies.made_of(id).get("vdigest", "")) != before or name == "wishing_well.give"
			_gate("RA2", tells and still_on.is_empty() and grown, name, "tells %s, still on the card %s, body changed %s, choices before %d" % [tells, still_on, grown, acts_before])
			(pl.store(v).place(id) as Dictionary).erase("rite_" + String(r["id"]))
			planted += int(not String(pl._place_spec(v, id, {})["body"]).contains(String(r["after"])))
			done_n += 1
	_gate("RA3", planted == done_n and done_n > 0, "planted: without the place's memory nothing says it was done", "%d of %d" % [planted, done_n])
	var all: Array = (SpellCraft.rules()["schools"] as Dictionary).keys() + (SpellCraft.rules()["forms"] as Dictionary).keys()
	var miss: Array = all.filter(func(x: String) -> bool: return not learned.has(x) and x != "rot")
	_gate("RA4", miss.is_empty() or not only.is_empty(), "every school and shape that can be learned has a place that gives it, but Rot, which is the alley's", "missing %s" % [miss])
	_gate("RA5", trap == null or int(trap.count) == 0, "no SCRIPT ERROR", "" if trap == null else str(trap.lines.slice(0, 4)))
	await LJ.finish(self, j)
	print("sk_old_rites_all: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 4 else 0)

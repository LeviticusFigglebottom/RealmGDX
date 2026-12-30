extends SceneTree
## Cloud CT, row A48: "praying at a shrine gives words only". From New Journey by player commands (walk, face, interact,
## a card's button, F5, F9), three times from one quick save: without a prayer, with one at the wayside shrine, with one
## at the temple. The number is what the player lives by: how much wind comes back in a second, and what a keeper asks.
##   BT1  without: the shrine's card shows no blessing; the wind's own pace; the shop's prices
##   BT2  the wayside shrine: "Say a prayer for the road" gives the road's blessing; the card names it and its end, the
##        HUD's condition line too; the wind comes back faster by its number
##   BT3  the same prayer again that day: words, no blessing, and the button says so; the temple's prayer is off too
##        (planted: asked for directly it is refused and takes no money)
##   BT4  F5 and F9 with it running: the blessing, its end and the refusal come back
##   BT5  the temple instead: keepers ask less by its number, on the shop's own card and in the purse; the wind is as before
##   BT6  the clock past its end: gone from the card, the HUD and the number
## Prints PAIR lines: the number with and without.
## Run: godot --headless --path game --script res://tests/townlife/test_town_blessing_live.gd

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var pl: ValleyPlaces = null
var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	D = TD.new(self, "town_blessing")
	var j: Dictionary = await D.boot()
	v = D.v
	_gate("BT0", bool(j.get("ok", false)), "Title -> New Journey -> Begin Journey by the buttons boots the valley", str(j))
	if bool(j.get("ok", false)):
		_take()
		await _three_runs()
	await D.finish()
	print("TOWN BLESSING LIVE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _take() -> void:
	v = D.launcher.active_world as LivingValley if D.launcher.active_world is LivingValley else v
	D.v = v
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces


func _load() -> void:
	await D.press(&"quick_load")
	await D.frames(60)
	_take()


func _biz(kind: String) -> Dictionary:
	for b: Dictionary in tl.businesses(v):
		if String(b["kind"]) == kind and String(b["sid"]) == TownLife.VALLEY_SID:
			return b
	return {}


func _open(b: Dictionary) -> bool:
	for i in 6:
		await D.go_to(b)
		if i > 0:                        # a step aside: 1.4 m before the temple lies the very spot of the wayside shrine, and what he stands on he looks at
			var at: Vector3 = b["pos"]
			await D.run_to(at + (v.player_actor.global_position - at).rotated(Vector3.UP, 0.35 * i * (1 if i % 2 == 1 else -1)), at)
		await D.press(&"interact")
		await D.frames(2)
		if tl.card_open() and String((tl._talk as Dictionary).get("bid", "")) == String(b["bid"]):
			return true
		await D.click("leave")
		await D.frames(30)            # somebody stands in the way: a moment later
	return false


func _shrine() -> bool:
	pl.ensure_plan(v)
	for p: Dictionary in pl.plan_list:
		if String(p["poi"]) == "wayshrine":
			var at := pl.pos_of(v, String(p["id"]))
			for off: Vector3 in [Vector3(0, 0, -1.4), Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4)]:
				await D.run_to(at + off, at)
				await D.frames(20)
				if D.prompt().contains("wayside shrine"):
					await D.press(&"interact")
					return D.card_ids().has("pray")
	return false


## What a card offers or says: {id: row}; the facts as "k: v".
func _facts(spec: Dictionary) -> String:
	return " | ".join(PackedStringArray((spec.get("facts", []) as Array).map(func(f: Dictionary) -> String: return "%s: %s" % [f["k"], f["v"]])))


func _place_card() -> Dictionary:
	return pl._place_spec(v, String(pl._open.get("id", "")), {})


func _hint(spec: Dictionary, id: String) -> String:
	for c: Dictionary in (spec.get("choices", []) as Array):
		if String(c["id"]) == id:
			return String(c["hint"])
	return ""


## The wind that comes back in a second to a body standing still. The spending is the test's (a dozen swings' worth); the
## coming back is the game's own.
func _wind() -> float:
	await D.frames(40)
	var vit := v.player_actor.vitals
	vit.stamina = vit.max_stamina
	vit.spend(vit.max_stamina * 0.7)
	var low := vit.stamina
	for _i in 600:
		await physics_frame
		if vit.stamina > low:
			break
	var s0 := vit.stamina
	for _i in Engine.physics_ticks_per_second:
		await physics_frame
	return vit.stamina - s0


## {row id: price asked} on the shop's own Buy page.
func _asks() -> Dictionary:
	var out := {}
	if await _open(_biz("general_shop")) and await D.click("buy"):
		for c: Dictionary in (tl.last_card["choices"] as Array):
			if String(c["id"]).begins_with("buy:"):
				out[String(c["id"])] = int(String(c["text"]).get_slice(" — ", 1).get_slice(" ", 0))
		await D.click("back")
		await D.click("leave")
	return out


func _hud_line() -> String:
	v.hud.refresh(v.session, v.world, v.current_camera_label(), false)
	return str(v.hud.get("_condition_text")) if v.hud.get("_condition_text") != null else _find_text(v.hud, TownBlessing.line_now(v))


func _find_text(n: Node, want: String) -> String:
	if want != "":
		for l: Node in n.find_children("*", "Label", true, false):
			if (l as Label).text.contains(want):
				return (l as Label).text
	return ""


func _three_runs() -> void:
	v.session.surfaces.credit_coin(v.local_slot, 100)     # scaffolding: the purse is not what is tested
	var shop := _biz("general_shop")
	for _i in 12:                                         # the shop's own hours: an hour at a time by the wait key
		if tl.is_open_now(v, shop):
			break
		ValleyOrientation.pass_minutes(v, 60)
	await D.press(&"quick_save")
	await D.frames(6)
	# ---- without
	var asks0 := await _asks()
	var at_shrine := await _shrine()
	var facts0 := _facts(_place_card())
	await D.click("leave")
	var wind0 := await _wind()
	_gate("BT1", at_shrine and not facts0.contains("until") and TownBlessing.line_now(v) == "" and asks0.size() >= 4 and wind0 > 5.0, "without a prayer: no blessing on the card; %.1f wind a second" % wind0, facts0)
	# ---- the wayside shrine
	await _load()
	at_shrine = await _shrine()
	var went: bool = await D.click("pray")
	var said := String(pl.last_outcome.get("text", ""))
	var spec := _place_card()
	var line := TownBlessing.line_now(v)
	var hud := _hud_line()
	await D.click("leave")
	var wind1 := await _wind()
	var bp := int(TownBlessing.row("road")["stamina_bp"])
	print("PAIR wind back in a second: %.2f without, %.2f with the road's blessing (%+.1f%%)" % [wind0, wind1, (wind1 / wind0 - 1.0) * 100.0])
	_gate("BT2", at_shrine and went and said.contains("until") and _facts(spec).contains(line) and line.contains("until") and hud.contains(line), "a prayer at the wayside shrine gives a blessing with an end, on the card and on the HUD", "%s | %s | HUD: %s" % [said, _facts(spec), hud])
	_gate("BT2b", absf(wind1 / wind0 - 1.0 - bp / 10000.0) < 0.02, "the wind comes back faster by its number", "%.2f -> %.2f, wanted %+d%%" % [wind0, wind1, bp / 100])
	# ---- again the same day
	var had := RealmRng.canonical_json(TownLifeLog.of(v.session).slot(v.local_slot)["buffs"])
	at_shrine = await _shrine()
	went = await D.click("pray")
	_gate("BT3", at_shrine and went and String(pl.last_outcome.get("text", "")).contains(TownBlessing.word("refused")) and _hint(_place_card(), "pray") == TownBlessing.word("refused")
		and RealmRng.canonical_json(TownLifeLog.of(v.session).slot(v.local_slot)["buffs"]) == had, "again the same day: words, no blessing", String(pl.last_outcome.get("text", "")))
	await D.click("leave")
	var temple := _biz("temple")
	var opened := await _open(temple)
	var purse := TownLife.money_of(v.session, v.local_slot)
	var hint := _hint(tl.last_card, "act:pray")
	var pressed: bool = await D.click("act:pray")
	var forced := tl.do_act(v, temple, "pray")
	_gate("BT3p", opened and hint == TownBlessing.word("refused") and not pressed and not bool(forced["ok"]) and TownLife.money_of(v.session, v.local_slot) == purse, "the temple's prayer is off that day; planted: asked for directly it is refused, no money taken", hint)
	await D.click("leave")
	# ---- F5, F9 with it running
	await D.press(&"quick_save")
	await D.frames(6)
	TownLifeLog.of(v.session).slot(v.local_slot)["buffs"] = {}
	var spoilt := TownBlessing.line_now(v) == ""
	await _load()
	_gate("BT4", spoilt and TownBlessing.line_now(v) == line and TownBlessing.had_now(v), "quick save and quick load bring back the blessing and its end", TownBlessing.line_now(v))
	var wind2 := await _wind()
	_gate("BT4b", absf(wind2 / wind1 - 1.0) < 0.02, "and its number", "%.2f" % wind2)
	# ---- past its end
	ValleyOrientation.pass_minutes(v, int(TownBlessing.row("road")["hours"]) * 60)
	await D.frames(6)
	var gone := TownBlessing.line_now(v)
	var wind3 := await _wind()
	_gate("BT6", gone == "" and _find_text(v.hud, line) == "" and wind3 < wind1 * 0.95, "past its end it is gone from the HUD and from the number", "%.2f" % wind3)
	# ---- the temple instead, the next day (the last day's first save is gone with the second F5)
	for _i in 30:
		if not TownBlessing.had_now(v) and tl.is_open_now(v, temple) and tl.is_open_now(v, _biz("general_shop")):
			break
		ValleyOrientation.pass_minutes(v, 60)
	await D.press(&"quick_save")
	await D.frames(6)
	var asks1 := await _asks()                         # without, this day
	await _load()
	opened = await _open(_biz("temple"))
	purse = TownLife.money_of(v.session, v.local_slot)
	went = await D.click("act:pray")
	said = String(tl.last_outcome.get("text", ""))
	var paid := purse - TownLife.money_of(v.session, v.local_slot)
	var town_facts := _facts(tl.last_card)
	await D.click("leave")
	var asks2 := await _asks()
	var sum1 := 0
	var sum2 := 0
	var dear := ""
	for k: String in asks1.keys():
		sum1 += int(asks1[k])
		sum2 += int(asks2.get(k, 0))
		if dear == "" or int(asks1[k]) > int(asks1[dear]):
			dear = k
	print("PAIR a keeper asks: %s without, %s with the altar's blessing; one of each: %d and %d copper" % [str(asks1), str(asks2), sum1, sum2])
	_gate("BT5", opened and went and paid == 3 and said.contains("10%") and town_facts.contains(TownBlessing.line_now(v)) and TownBlessing.line_now(v) != "", "a prayer at the temple gives the altar's blessing; its card shows it", "%s | %s" % [said, town_facts])
	_gate("BT5b", asks1.size() >= 4 and asks2.size() == asks1.size() and sum2 < sum1 and absi(int(asks2[dear]) - roundi(int(asks1[dear]) * 0.9)) <= 1, "the shop's keeper asks a tenth less on his own card", "%s: %d -> %d" % [dear, asks1[dear], asks2[dear]])
	opened = await _open(_biz("general_shop"))
	await D.click("buy")
	purse = TownLife.money_of(v.session, v.local_slot)
	went = await D.click(dear)
	_gate("BT5c", opened and went and purse - TownLife.money_of(v.session, v.local_slot) == int(asks2[dear]), "and that is what leaves the purse")
	await D.click("back")
	await D.click("leave")

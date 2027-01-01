extends SceneTree
## Cloud CT (docs/cloud/ct/TWENTY.md, rows 19 and 20): New Journey in the Free Cities; he goes to the court of law and to the bathhouse of a
## village, finds who keeps them on their card, and does one thing there.
##   KL1  the village has both, each kept by one of its own people
##   KL2  E at the door opens the house's card with its keeper, by day, and an act on it is done: time, purse or renown have moved
##   KL3  the houses' rooms as the journey grows them: the bathhouse has the table's pieces, its keeper a place among them
##   godot --headless --path game --script res://tests/townlife/test_keepers_live.gd [-- preset=free_cities seed=2]

const TD := preload("res://tests/townlife/town_drive.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const ASKED := {"courthouse": "juror", "bathhouse": ""}      # theme-lint: ok, kinds of business: the act asked for, or the first one may do

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])
	fails += 0 if good else 1


func _run() -> void:
	var opt := {"preset": "free_cities", "seed": "2"}
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	TD.FD.rooms = RoomsSwitch.NEW_JOURNEYS          # (the shared drivers begin with the rooms of the first games)
	var drive: RefCounted = TD.new(self, "keepers")
	await drive.boot("", int(opt["seed"]), {"preset": opt["preset"]})
	var v: LivingValley = drive.v
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	var place := {}
	for e: Dictionary in tl.towns(v):
		var kinds: Dictionary = TD.kinds_of(e)
		if String((e["town"] as Dictionary)["tier"]) == "village" and ASKED.keys().all(func(k: String) -> bool: return kinds.has(k)):
			place = e
	_ok("KL1", not place.is_empty(), "a village with a court and a bathhouse, and both are kept", (place.get("town", {}) as Dictionary).get("name", ""))
	for kind: String in ASKED if not place.is_empty() else {}:
		await _to_morning(drive, v)            # (a juror sits all day: the baths are for the next)
		await _at(drive, v, tl, place, TD.kinds_of(place)[kind], String(ASKED[kind]))
	print("KEEPERS LIVE: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	await drive.finish()
	quit(0 if fails == 0 else 1)


## By the wait key, as a player who finds the court shut: until dawn, then by the hour, till both doors are open.
func _to_morning(drive: RefCounted, v: LivingValley) -> void:
	var rq := ValleyRest.of(v)
	for _i in 30:
		if TownLife.hour_of(v) >= 9.2 and TownLife.hour_of(v) < 13.0:
			break
		await drive.press(&"rest_wait")
		await drive.frames(2)
		for id: String in ["wait_dawn", "wait_hour"]:
			if rq.card_open() and rq.choice_ids().has(id) and not (id == "wait_dawn" and TownLife.hour_of(v) >= 5.0 and TownLife.hour_of(v) < 13.0):
				rq._card.choice_selected.emit(id)
				await drive.frames(6)
				break
	print("  it is %.1f o'clock" % TownLife.hour_of(v))


func _at(drive: RefCounted, v: LivingValley, tl: TownLife, place: Dictionary, b: Dictionary, want: String) -> void:
	var folk: Array = ((place["town"] as Dictionary)["people"] as Dictionary).get(String(b["building_id"]), [])
	_ok("KL1", folk.any(func(n: String) -> bool: return n.replace("~", "").replace("  ", " ").strip_edges() == String(b["keeper"])), "%s is kept by %s, one of the place" % [b["name"], b["keeper"]], folk)
	var open := false
	for _i in 4:                                            # somebody may stand at the door: wait a little and ask again
		await drive.go_to(b)
		await drive.press(&"interact")
		open = tl.card_open() and String(tl.last_card.get("title", "")) == String(b["name"])
		if open:
			break
		if tl.card_open():
			await drive.click("leave")
		else:
			await drive.press(&"ui_cancel")
		await drive.frames(60)
	_ok("KL2", open and String(tl.last_card.get("subtitle", "")).contains(String(b["keeper"])), "%s: E at its door opens its card, with its keeper" % b["name"], [TownLife.hour_of(v), drive.prompt(), tl.last_card.get("subtitle", "")])
	var did := ""
	var was := [TownLife.hour_of(v), TownLife.money_of(v.session, 0)]
	if open:
		var ids: Array = Array(drive.card_ids()).filter(func(c: String) -> bool:
			return c.begins_with("act:") and String(TownModel.act_by_id(b, c.substr(4)).get("role", "")) == "acts")
		ids.sort_custom(func(x: String, _y: String) -> bool: return x == "act:" + want)
		for cid: String in ids:
			if await drive.click(cid) and bool(tl.last_outcome.get("ok", false)):
				did = cid
				break
	var now := [TownLife.hour_of(v), TownLife.money_of(v.session, 0)]
	_ok("KL2", did != "" and now != was and String(tl.last_outcome.get("text", "")) != "", "%s: he does '%s' there" % [b["name"], did], [was, now, tl.last_outcome.get("text", "")])
	for id: String in ["back", "leave"]:
		if tl.card_open():
			await drive.click(id)
	var part := {}
	for st: Dictionary in SettlementServices.design_of(v).sites:
		for p: Dictionary in st.get("parts", []):
			if String(p["id"]) == String(b["building_id"]):
				part = p
	var g := Craft.new().grow_structure(String(part["type"]), int(part["seed"]), (part.get("style", {}) as Dictionary).merged({"rooms": part.get("rooms", 0), "use": part.get("use", "home")}))
	var things: Array = (g["meta"].get("filled", []) as Array).map(func(s: Array) -> String: return s[0])
	var at := String(((preload("res://themes/theme_data.gd").table(HouseFill.TABLE)["uses"] as Dictionary)[part.get("use", "")] as Dictionary).get("keeper", "")) if part.has("use") else ""
	_ok("KL3", things.size() >= 3 and (at == "" or (g["meta"].get("uses", []) as Array).any(func(u: Array) -> bool: return String(u[0]) == "keeper")), "%s, a %s used as %s: its rooms tell it" % [b["name"], part["type"], part.get("use", "")], things)

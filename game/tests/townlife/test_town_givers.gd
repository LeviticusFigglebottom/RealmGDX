extends SceneTree
## Cloud CT, SP's order G136: work that only one person gives, asked for in talk. From New Journey by player commands (walk,
## face, interact, a button of the talk or of a card, the wait key, quick save and quick load): the guild's clerk, the
## temple's sister and the lord each ask in their own words for something no board has; the player takes one from each, ends one
## of word carried and one of goods brought, is paid from the one purse, and finds the journal right.
##   GV1  the data: three givers, three jobs each; every person named is in the town; planted: none of it is on the board
##   GV2  each giver, met where the day has them, asks; "I'll take it on" writes it in the journal under their name
##   GV3  while it is not done they ask after it, and give no second one; planted: it cannot be handed in yet
##   GV4  word carried: the person it is for answers it, the journal notes it, the giver takes it and pays
##   GV5  goods brought: bought at a stall by its card, handed over, paid what they cost and something over
##   GV6  quick save with one in hand, quick load: it is in hand still, with its note
##   GV7  the next is asked for a day later, not at once; one not done in its days lapses
##   GV9  while stallholders march, the stalls still kept sell their goods too
##   GV8  the clerk called to the host: a deputy holds his list and says so; no job sends word to somebody who is away
## Run: godot --headless --path game --script res://tests/townlife/test_town_givers.gd

const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const GIVERS := ["rowan_ash", "odile_vane", "ser_aldric"]

var D: RefCounted = null
var v: LivingValley = null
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
	D = TD.new(self, "town_givers")
	var j: Dictionary = await D.boot()
	v = D.v
	_gate("GV0", bool(j.get("ok", false)), "Title -> New Journey -> Begin Journey by the buttons boots the valley", str(j))
	if bool(j.get("ok", false)):
		v.session.surfaces.credit_coin(v.local_slot, 200)     # scaffolding: a purse for the goods
		await _work()
	await D.finish()
	print("TOWN GIVERS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _board() -> ValleyQuestBoard:
	return v.session.quest_board


func _talk() -> ValleyTalk:
	return ValleyTalk.of(v)


func _agent(key: String) -> Object:
	for a: Object in v.ai_director.residents.agents:
		if String(a.get(&"key")) == key:
			return a
	return null


## The second job of `giver` whose word goes to somebody who is in town.
func _second(giver: String, book: ValleyErrands) -> String:
	for r: Dictionary in book._giver_rows(giver).slice(1):
		if book.away(String((r["goal"] as Dictionary).get("tell", ""))) == "":
			return String(r["id"])
	return ""


func _buttons() -> Array:
	var out: Array = []
	var list := _talk().panel.find_child("ChoicesList", true, false) if _talk().panel != null else null
	if list != null and _talk().is_open():
		for b: Node in list.get_children():
			if b is Button and not b.is_queued_for_deletion():
				out.append(b)
	return out


func _press(id: String) -> bool:
	for b: Button in _buttons():
		if String(b.get_meta(&"choice_id", "")) == id and not b.disabled:
			b.pressed.emit()
			await D.frames(4)
			return true
	return false


func _ids() -> Array:
	return _buttons().map(func(b: Button) -> String: return String(b.get_meta(&"choice_id", "")))


func _bye() -> void:
	if _talk().is_open() and not await _press("farewell"):
		_talk().close()
	for _i in 200:
		if not _talk().is_open():
			break
		if _i % 20 == 10:
			await D.press(&"interact")
		await process_frame
	if _talk().is_open():
		_talk().close()
	await D.frames(3)


## Walks up to `key` and talks; waits by the wait key, an hour at a time, until the day has them out of doors. The words said.
func _meet(key: String) -> String:
	var names := Array(_board().errand_book()._name_of(key).split(" ", false)).filter(func(w: String) -> bool: return not w in ["Clerk", "Sister", "Matron", "Ser", "Old", "Warden", "Sergeant", "Captain", "Mastersmith", "Mistress", "Factor", "Broker", "Caravaner"])
	var first := String(names[0]) if not names.is_empty() else key
	for _h in 40:
		var a := _agent(key)
		if a != null and String(a.get(&"phase")) in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]:
			for _t in 5:
				var at: Vector3 = _agent(key).get(&"pos")
				var off := v.player_actor.global_position - at
				await D.run_to(at + Vector3(off.x, 0.0, off.z).normalized() * 1.2, at)
				LJ.face(v, _agent(key).get(&"pos"))
				await D.frames(2)
				if D.prompt().contains("Talk to") and D.prompt().contains(first):      # nobody else: a word he carries would be told in passing
					await D.press(&"interact")
					await D.frames(4)
				if _talk().is_open() and _talk()._resident_key(_talk().talking) == key:
					return " | ".join(PackedStringArray((_talk().last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.get("text", "")))))
				print("  the key by %s: open %s, with '%s', said %s" % [key, _talk().is_open(), _talk().talking_key, str(_talk().last_response.get("lines", [])).left(200)])
				print("  target %s; modal %s; manual %s; person %d; reach %s; not now %s" % [str(v.last_interact_target).left(160), v._is_any_modal_open(), v.hud.prompt_is_manual(), _talk()._person_for(_talk()._candidates().filter(func(c: Dictionary) -> bool: return String(c["key"]) == key)[0]) if _talk()._candidates().any(func(c: Dictionary) -> bool: return String(c["key"]) == key) else -1, _talk().reaches(key, v.player_actor.global_position), _talk()._not_now()])
				await _bye()
				await D.frames(20)
		if _h % 4 == 0:
			print("  looking for %s at %.1f h: %s, %s; prompt '%s'" % [key, TownLife.hour_of(v), "nobody" if a == null else String(a.get(&"phase")), "" if a == null else str(a.get(&"pos")), D.prompt()])
		await _hour()
	return ""


func _hour() -> void:
	await D.press(&"rest_wait")
	await D.frames(3)
	var rq := ValleyRest.of(v)
	if rq.card_open() and rq.choice_ids().has("wait_hour"):
		rq._card.choice_selected.emit("wait_hour")
	await D.frames(8)


func _entry(id: String) -> Dictionary:
	return v.session.quest_log.get_entry(v.local_slot, ValleyErrands.quest_id_of(id))


func _purse() -> int:
	return TownLife.money_of(v.session, v.local_slot)


func _work() -> void:
	var book := _board().errand_book()
	var rows: Array = ValleyErrands.giver_doc()["errands"]
	var known := rows.all(func(r: Dictionary) -> bool: return _agent(String(r["giver"])) != null and (not (r["goal"] as Dictionary).has("tell") or _agent(String(r["goal"]["tell"])) != null))
	var posted := _board().notices(v.local_slot).filter(func(n: Dictionary) -> bool: return rows.any(func(r: Dictionary) -> bool: return String(n["title"]) == String(r["title"])))
	_gate("GV1", rows.size() == 9 and GIVERS.all(func(g: String) -> bool: return book._giver_rows(g).size() == 3) and known, "three givers with three jobs each, and every person named lives in the town")
	var loose: Dictionary = book._giver_rows(GIVERS[0])[0]      # the same row with nobody's name on it does go up on the board
	loose.erase("giver")
	var up := _board().notices(v.local_slot).any(func(n: Dictionary) -> bool: return String(n["title"]) == String(loose["title"]))
	loose["giver"] = GIVERS[0]
	_gate("GV1p", posted.is_empty() and up, "the notice board has none of it; planted: a row that nobody gives stands there")
	# ---- the clerk may be called to the host: the first deputy in town holds his list, says so, and gives it back
	var gone: Dictionary = (v.session.realm_watch as RealmWatch).absent_keys
	var was := gone.duplicate()
	var told: Array = []
	for how: String in ["", "levy", "fell"]:
		gone.clear()
		if how != "":
			gone["rowan_ash"] = how
			gone["lyra_fenwick"] = "levy"
		told.append([book.stands_for("rowan_ash"), String(book.offer_of(v.local_slot, book.stands_for("rowan_ash")).get("giver_name", "")), str(book.offer_of(v.local_slot, book.stands_for("rowan_ash"))), book.is_giver("garren_pike")])
	gone.clear()
	gone["orin_forge"] = "levy"
	var no_word: bool = book.quest_of(book._giver_rows("rowan_ash")[1])["template_id"] == "guild_measure" and _second("rowan_ash", book) != "guild_measure"
	gone.clear()
	gone.merge(was)
	_gate("GV8", told[0][0] == "rowan_ash" and not told[0][3] and told[1][0] == "garren_pike" and told[1][3] and String(told[1][1]).contains("Pike") and String(told[1][2]).contains("Rowan marched with the host")
		and String(told[2][2]).contains("Rowan is not coming back") and String(told[1][2]).contains("bring them to Sergeant Garren Pike") and no_word, "while the clerk is with the host his deputy asks in his place, and no word goes to one who is away",
		"today the clerk is '%s', his list is with %s; %s" % [book.away("rowan_ash"), book.stands_for("rowan_ash"), str(told[1]).left(300)])
	var lines: Array = ValleyDeedsPresenter.stall_cfg()["lines"]
	var on_sale := func(kept: Array) -> Array:
		var out: Array = []
		for i: int in kept:
			out.append_array((lines[i] as Array) + ValleyDeedsPresenter.minded_goods(i, kept, lines))
		return out
	var every := lines.all(func(l: Array) -> bool: return l.all(func(g: String) -> bool: return on_sale.call([0, 2]).has(g) and on_sale.call([4]).has(g)))
	_gate("GV9", every and ValleyDeedsPresenter.minded_goods(1, [0, 2], lines).is_empty() and not ((lines[0] as Array) + (lines[2] as Array)).has("timber"), "with two stalls kept, or one, every good of the market is still sold; planted: without the neighbours' help there is no timber")
	# ---- each asks, and one is taken from each
	for g: String in GIVERS:
		var first: Dictionary = book._giver_rows(g)[0]
		var said := await _meet(book.stands_for(g))
		var opened := said.contains(String(first["first"])) and _ids().has("hook:ask")
		await _press("hook:ask")                 # (what it is about, then on asking the work itself: the talk's menu of 31 Dec)
		said = _talk().panel.speech_text()
		var asked := opened and said.contains(String(first["offer"]).trim_prefix("\"").substr(0, 40)) and _ids().has("hook:accept")
		var took := await _press("hook:accept")
		var e := _entry(String(first["id"]))
		_gate("GV2-" + g, asked and took and String(e.get("status", "")) == "active" and String(e.get("giver_name", "")) != "", "%s asks for '%s'; taken, it is in the journal under their name" % [e.get("giver_name", g), first["title"]],
			"" if asked else said.left(400) + str(_ids()))
		await _bye()
	# ---- not done yet
	var temple: Dictionary = book._giver_rows("odile_vane")[0]
	var again := await _meet("odile_vane")
	_gate("GV3", again.contains(String(temple["objective"])) and not _ids().has("hook:accept") and not _ids().has("hook:turn_in"), "Sister Odile asks after it, and has nothing more to give meanwhile", again.right(200))
	_gate("GV3p", not bool(_board().turn_in(v.local_slot, ValleyErrands.quest_id_of(String(temple["id"]))).get("ok", true)), "planted: handed in undone, it is refused")
	await _bye()
	# ---- word carried
	var heard := await _meet("edyth_barrow")
	await _bye()
	_gate("GV4a", heard.contains(String(temple["heard"]).substr(0, 30)) and (_entry(String(temple["id"]))["notes"] as Array).has(temple["told_note"]), "Matron Edyth answers the word brought to her; the journal notes it", heard.right(200))
	await D.press(&"quick_save")
	await D.frames(30)
	var m0 := _purse()
	await _meet("odile_vane")
	var handed := await _press("hook:turn_in")
	await _bye()
	_gate("GV4b", handed and _purse() == m0 + int(temple["reward"]["pay"]) and String(_entry(String(temple["id"]))["status"]) == "completed", "Sister Odile takes it, and pays %d" % int(temple["reward"]["pay"]), "%d -> %d" % [m0, _purse()])
	_gate("GV7a", book.offer_of(v.local_slot, "odile_vane").is_empty(), "her next is not asked for at once")
	# ---- quick load: in hand again, told already
	await D.press(&"quick_load")
	await D.frames(90)
	book = _board().errand_book()
	_gate("GV6", String(_entry(String(temple["id"])).get("status", "")) == "active" and book.goal_met(v.local_slot, String(temple["id"])) and _purse() == m0, "quick load: it is in hand still, the word told")
	# ---- goods brought
	var guild: Dictionary = book._giver_rows("rowan_ash")[0]
	var good := StringName(String(guild["goal"]["good"]))
	var n := int(guild["goal"]["count"])
	var m1 := _purse()
	var bought := await _buy(good, n)
	var m2 := _purse()
	await _meet(book.stands_for("rowan_ash"))
	var gave := await _press("hook:turn_in")
	await _bye()
	_gate("GV5", bought and gave and v.session.surfaces.goods_of(v.local_slot, good) == 0 and _purse() > m1 and String(_entry(String(guild["id"]))["status"]) == "completed",
		"two loads of timber bought at a stall and handed over: the cost back and something for the walk", "purse %d, %d after the stall, %d paid; goods %d" % [m1, m2, _purse(), v.session.surfaces.goods_of(v.local_slot, good)])
	# ---- a day later the next; and what is not done lapses
	var lord: Dictionary = book._giver_rows("ser_aldric")[0]
	for _i in 24:
		await _hour()
	_gate("GV7b", String(book.offer_of(v.local_slot, book.stands_for("rowan_ash")).get("template_id", "")) == _second("rowan_ash", book), "a day later the clerk has another")
	var in_time := not book.in_hand(v.local_slot, "ser_aldric").is_empty()
	ValleyOrientation.pass_minutes(v, (int(lord["days"]) + 1) * 1440)          # scaffolding: the days go by
	_gate("GV7c", in_time and book.in_hand(v.local_slot, "ser_aldric").is_empty() and String(_entry(String(lord["id"]))["status"]) == "failed", "Ser Aldric's word, never carried, lapses when its days are out")


## Buys `n` of `good` at whichever of the market's stalls sells it, by the stall's card.
func _buy(good: StringName, n: int) -> bool:
	var places: Object = v.ai_director.places
	for _h in 20:
		for i in int(places.anchor_count("market", "stall_front")):
			var f: Vector2 = places.anchor("market", "stall_front", i)
			var vend: Vector2 = places.anchor("market", "stall_vendor", i)
			await D.run_to(Vector3(f.x, 0, f.y), Vector3(vend.x, 0, vend.y))
			await D.press(&"interact")
			await D.frames(4)
			var row := ""
			for id: String in D.card_ids():
				if id.contains(String(good)) and id.begins_with("buy"):
					row = id
			if row != "":
				for _k in n * 2:
					if v.session.surfaces.goods_of(v.local_slot, good) >= n:
						break
					await D.click(row)
				await D.press(&"ui_cancel")
				await D.frames(3)
				if v.hud_orchestrator.interaction_card.is_open():
					await D.click("leave")
				return v.session.surfaces.goods_of(v.local_slot, good) >= n
			if not await D.click("leave"):
				await D.press(&"ui_cancel")
			await _bye()
		await _hour()
	return false

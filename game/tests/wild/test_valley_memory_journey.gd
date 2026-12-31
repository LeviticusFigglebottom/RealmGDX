extends SceneTree
## Cloud Y, orders A96 and G143, as a player meets them: New Journey through the wizard by clicks, then keys, card and dialogue buttons.
##   MJ0  New Journey boots the valley; the picture stone and the dark place stand in it, apart, their walls up, each of a dated event
##   MJ1  walking up by keys finds the stone and offers its words; E opens its card
##   MJ2  read: the picture's figures, the year, the Chronicle's own sentence; the book can be opened now, not before
##   MJ3  "Find the year in the Chronicle": the book opens at the leaf where the same event stands under the same year
##   MJ4  clean it: time passes, the moss is off, the form is another, the town's talk has it
##   MJ5  the dark place: found, its cause told by the Chronicle's event; asking puts a token in his hand
##   MJ6  F5, rob the place, F9: it stands as it was, the token still his, the stone still clean, the purse unrobbed
##   MJ7  in town the person named takes the word at the talk's own button; nobody else is offered it
##   MJ8  the next day it is put right without him: the form, the card and who is there have changed, and a townsman speaks of it
##   MJ9  F5 and F9 after the end: it stays ended, both events stay in the book
##   MJ10 no card told a tag, a doubled article or an unfilled word; no SCRIPT ERROR; planted: a place that is not there opens nothing
## Another world: `-- seed=1` (or preset=free_cities seed=5): MJ0 to MJ3 and MJ5 there, by what that world has to tell.
##
## Run: godot --headless --fixed-fps 60 --path game --script res://tests/wild/test_valley_memory_journey.gd [-- preset=x seed=n short=1]

const QP := preload("res://tests/qa/qa_play_lib.gd")
const OP := preload("res://tests/wild/tools/onward_player.gd")
const VM := preload("res://tests/wild/test_valley_memory_data.gd")

var checks := 0
var fails := 0
var p: Variant = null
var o: Variant = null
var pl: ValleyPlaces = null
var told: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _row(poi: String) -> Dictionary:
	return pl.memory.row_of(poi)


func _state(poi: String) -> Dictionary:
	return ValleyMemory.pst_of(pl, p.v, _row(poi))


## Walks by keys to a place, turns to it, presses E while its own words are up. True when its card is open.
func _open(poi: String) -> bool:
	var id := String(_row(poi).get("id", ""))
	var at: Vector3 = pl.pos_of(p.v, id)
	for near: float in [3.0, 2.0, 1.2]:
		await p.go(at, near)
		p.look_at(_row(poi)["mid"])
		await p.frames(12)
		if String(p.v.interact_target().get("id", "")) == "places:" + id:
			var words: String = p.hud_prompt()
			await p.key("E")
			await p.frames(6)
			if String(p.panel()).contains("card:"):
				told.append(words)
				return true
		await p.close_all()
	print("  not opened: %s at %s, HUD '%s', panel '%s', target %s" % [id, str(p.v.player_actor.global_position), p.hud_prompt(), p.panel(), str(p.v.interact_target().get("id", ""))])
	return false


func _press(choice: String) -> Dictionary:
	pl.last_outcome = {}
	if not await p.press_card(choice):
		return {}
	await p.frames(8)
	told.append(String(pl.last_outcome.get("text", "")))
	return pl.last_outcome


## The words now drawn on the open book's leaf.
func _leaf() -> String:
	var book: Control = p.v.hud.get(&"_book_ctrl")
	if book == null or not book.is_visible_in_tree():
		return ""
	var out: Array[String] = []
	for l: Node in book.find_children("*", "Label", true, false):
		if not l.is_queued_for_deletion():
			out.append((l as Label).text)
	return "\n".join(out)


## The form's walls and shape, as they stand.
func _form(poi: String) -> String:
	var st: MemoryStand = pl.memory.stand
	var id := String(_row(poi)["id"])
	for _i in 240:                                   # shaped on a worker, set down twice a second
		if st.is_up(id) and not st._busy.has(id):
			break
		await p.frames(2)
	if not st.is_up(id):
		return ""
	var out: Array[String] = [String(_row(poi)["form"])]
	for c: Node in st.node_of(id).get_node("Walls").get_children():
		out.append(str(((c as CollisionShape3D).shape as BoxShape3D).size.snappedf(0.01)) + str((c as CollisionShape3D).position.snappedf(0.01)))
	return "|".join(out)


func _run() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	p = QP.new(self, "y_memory")
	if not await p.boot(true, String(a.get("preset", "old_empire")), int(a.get("seed", "11"))):
		_gate("MJ0", false, "New Journey boots the valley")
		await _end()
		return
	o = OP.new(p)
	var v: LivingValley = p.v
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	await p.frames(40)
	var stone := _row(ValleyMemory.STONE)
	var dark := _row(ValleyMemory.DARK)
	if stone.is_empty() or dark.is_empty():
		_gate("MJ0", false, "both places stand", str(pl.memory.rows))
		await _end()
		return
	var se: Dictionary = _state(ValleyMemory.STONE)["event"]
	var de: Dictionary = _state(ValleyMemory.DARK)["event"]
	var near := INF
	for r: Dictionary in pl.plan_list + pl.nest_list:
		for m: Dictionary in [stone, dark]:
			if r != m:
				near = minf(near, Vector2((r["pos"] as Vector3).x - (m["pos"] as Vector3).x, (r["pos"] as Vector3).z - (m["pos"] as Vector3).z).length())
	_gate("MJ0", near >= 29.0 and int(se["index"]) != int(de["index"]) and pl.plan_list.filter(func(p: Dictionary) -> bool: return not String(p["id"]).begins_with("wc:")).size() <= int(pl.wp.valley["max_places"]), "the picture stone and the dark place stand in the valley, each of an event of this world's own",
		"%s at %s: '%s', year %d | %s at %s: '%s', year %d | nearest other %.0f m, %d places" % [ValleyMemory.scene_of(se), str((stone["pos"] as Vector3).round()), se["told"], se["year"],
			ValleyMemory.kind_of(de), str((dark["pos"] as Vector3).round()), de["told"], de["year"], near, pl.plan_list.size()])

	# ---- the stone
	var opened := await _open(ValleyMemory.STONE)
	var ids: PackedStringArray = p.card_ids()
	_gate("MJ1", opened and pl.is_discovered(v, String(stone["id"])) and ids.has("read") and not ids.has("book") and ids.has("clean") and told.back().contains("Look at the carved stone"),
		"by keys to the stone: found, its words, its card", "%s %s %s" % [str(told), str(ids), p.card_text().left(200)])
	if not opened:
		await _end()
		return
	var form0 := await _form(ValleyMemory.STONE)
	var rd := await _press("read")
	var look := String((ValleyMemory.words("stone")["scenes"][ValleyMemory.scene_of(se)] as Dictionary)["look"]).get_slice("{", 0)
	_gate("MJ2", String(rd.get("text", "")).contains(look) and String(rd["text"]).contains(String(se["told"])) and (String(rd["text"]).contains("year %d" % int(se["year"])) or int(se["year"]) == 0) and p.card_ids().has("book"),
		"he reads the picture, the year and the sentence; now the book can be asked", String(rd.get("text", "")))
	await _press("book")
	await p.frames(10)
	var leaf := _leaf()
	var line := ChronicleFormat.told(String((v.session.chronicle.call(&"events_since", int(se["index"]), 0.0, false) as Array)[0]["text"])).trim_suffix(".")
	_gate("MJ3", leaf.contains(line) and leaf.contains("Year %d" % int(se["year"])) and leaf.contains(String(ValleyMemory.words("kept")["stone"])),
		"the book opens at the leaf where the same event stands under its year", leaf.left(700).replace("\n", " / "))
	await p.close_all()

	if a.has("short"):
		var od := await _open(ValleyMemory.DARK)
		var cause := String(ValleyMemory.vars_of(v, de)["cause"])
		_gate("MJ5", od and cause.length() > 20 and p.card_text().contains(cause.left(30)) and VM.in_book(v.session.chronicle, int(v.session.active_settlement_id), de), "the dark place tells why it is there, and the book has the day", p.card_text().left(500))
		await _end()
		return

	var t0 := ValleyLand.of(v).now_minutes()
	await _open(ValleyMemory.STONE)
	var cl := await _press("clean")
	await p.close_all()
	var spec: Dictionary = {}
	for q: Dictionary in pl.memory.stand.rows:
		if String(q["id"]) == String(stone["id"]):
			spec = q["spec"]
	_gate("MJ4", bool(cl.get("ok", false)) and ValleyLand.of(v).now_minutes() - t0 >= 45 and _state(ValleyMemory.STONE).has("clean") and bool(spec["clean"]) and form0 != "" \
		and v.session.quest_log.get_rumors(v.local_slot).any(func(r: Dictionary) -> bool: return String(r["rumor_id"]).begins_with("memory:dk:stone:clean")),
		"the moss is off: time, the form, the town's talk", "%d minutes; %s" % [ValleyLand.of(v).now_minutes() - t0, String(cl.get("text", ""))])

	# ---- the dark place
	opened = await _open(ValleyMemory.DARK)
	var card: String = p.card_text()
	var before := await _form(ValleyMemory.DARK)
	var ask := await _press("word")
	await p.close_all()
	var kind: Dictionary = ValleyMemory.words("kinds")[ValleyMemory.kind_of(de)]
	var asked := bool(ValleyMemory._flags(v, pl, _state(ValleyMemory.DARK))["asked"])
	_gate("MJ5", opened and pl.is_discovered(v, String(dark["id"])) and before.begins_with(String(kind["form"])) and card.contains(String(ValleyMemory.vars_of(v, de)["cause"]).left(30)) and bool(ask.get("ok", false)) and asked,
		"the dark place: why it is there, who asks, and what he carries away", card.left(420).replace("\n", " ") + " | " + String(ask.get("text", "")))

	await p.key("F5")
	await p.frames(8)
	var money: int = p.purse()
	await _open(ValleyMemory.DARK)
	var rob := await _press("rob")
	var robbed: bool = int(_state(ValleyMemory.DARK)["stage"]) == 2 and p.purse() > money
	await p.close_all()
	await p.key("F9")
	await p.frames(40)
	pl = ValleyLife.of(p.v).provider("places") as ValleyPlaces
	v = p.v
	_gate("MJ6", robbed and int(_state(ValleyMemory.DARK)["stage"]) == 0 and p.purse() == money and bool(ValleyMemory._flags(v, pl, _state(ValleyMemory.DARK))["asked"]) and _state(ValleyMemory.STONE).has("clean")
		and int((_state(ValleyMemory.STONE)["event"] as Dictionary)["index"]) == int(se["index"]) and await _form(ValleyMemory.DARK) == before,
		"robbed after F5, whole after F9; the stone keeps its tale and is still clean", "%s | purse %d -> robbed %s -> %d" % [String(rob.get("text", "")), money, robbed, p.purse()])

	await _word_and_after(kind, dark, before, se, de)
	await _end()


## Finds the resident `key` out of doors, walks up and talks (E). True when the talk is with them.
func _talk_to(key: String) -> bool:
	var talk := ValleyTalk.of(p.v)
	for _try in 40:
		var at := Vector3.INF
		for c: Dictionary in talk._candidates():
			if String(c["key"]) == key:
				at = c["pos"]
		if not at.is_finite():                         # indoors: he waits a while
			await p.idle(20.0)
			continue
		await o._clear_screen()
		await p.go(at, 1.4, true)
		p.look_at(at)
		await p.frames(6)
		if not p.hud_prompt().contains("Talk to"):
			continue
		await p.key("E")
		await p.frames(10)
		if talk.is_open() and talk._resident_key(talk.talking) == key:
			return true
		await o._leave_talk()
	return false


func _button(id: String) -> bool:
	var talk := ValleyTalk.of(p.v)
	talk.panel.reach(id)
	for b: Button in talk.panel.choice_buttons():
		if String(b.get_meta(&"choice_id", "")) == id and not b.disabled:
			b.pressed.emit()
			return true
	return false


func _has_button(id: String) -> bool:
	return (ValleyTalk.of(p.v).last_response.get("menu", []) as Array).any(func(m: Dictionary) -> bool: return String(m["id"]) == id)


func _word_and_after(kind: Dictionary, dark: Dictionary, before: String, se: Dictionary, de: Dictionary) -> void:
	var v: LivingValley = p.v
	var other := "marta_quillfeather"
	var wrong := await _talk_to(other) and _has_button(ValleyMemory.GIVE)
	await o._leave_talk()
	var key := String(kind["person"][0])
	var met := await _talk_to(key)
	var offered := met and _has_button(ValleyMemory.GIVE)
	var gave := offered and _button(ValleyMemory.GIVE)
	await p.frames(10)
	var says: String = ValleyTalk.of(v).panel.speech_text() if gave else ""
	var gone := gave and not _has_button(ValleyMemory.GIVE)
	await o._leave_talk()
	_gate("MJ7", met and offered and gave and gone and not wrong and says.contains(String(kind["give"]["says"]).left(24)) and _state(ValleyMemory.DARK).has("sent"),
		"%s takes the word; %s is not offered it" % [String(kind["person"][1]), other], "met %s offered %s | %s" % [met, offered, says.left(300)])

	var slept: bool = await o.sleep_to_next_day()
	await p.frames(60)
	var dp := _state(ValleyMemory.DARK)
	var line := ""
	var talk := ValleyTalk.of(v)
	var said: Array = kind["talk"]["2"]
	var stone_said: Array = ValleyMemory.words("stone")["talk"]["clean"]
	for c: Dictionary in talk._candidates():
		if line != "" or Vector2((c["pos"] as Vector3).x, (c["pos"] as Vector3).z).length() > 60.0:
			continue
		if await _talk_to(String(c["key"])):
			var txt: String = talk.panel.speech_text()
			for t: String in said + stone_said:
				if txt.contains(WildPlaces.fill(t, ValleyMemory.vars_of(v, de)).left(20)):
					line = txt
		await o._leave_talk()
		if pl.store(v).slot(v.local_slot)["used"].has("dk:talk"):
			break
	var opened := await _open(ValleyMemory.DARK)
	var card: String = p.card_text()
	var ids: PackedStringArray = p.card_ids()
	var after := await _form(ValleyMemory.DARK)
	var sat := await _press("sit")
	await p.close_all()
	_gate("MJ8", slept and opened and int(dp["stage"]) == 1 and int(dp["how"]) == ValleyMemory.WORD and after != before and after != "" and ids.has("sit") and not ids.has("rob") and bool(sat.get("ok", false)) and line != "",
		"the next day it is put right without him, and the town speaks", "stage %d how %d | %s | %s | TOWN: %s" % [int(dp["stage"]), int(dp["how"]), card.left(300).replace("\n", " "), str(ids), line.right(260)])

	await p.key("F5")
	await p.frames(8)
	await p.key("F9")
	await p.frames(40)
	v = p.v
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	var sid := int(v.session.active_settlement_id)
	_gate("MJ9", int(_state(ValleyMemory.DARK)["stage"]) == 1 and VM.in_book(v.session.chronicle, sid, se) and VM.in_book(v.session.chronicle, sid, de) and (await _form(ValleyMemory.DARK)) == after,
		"after a load it is as it was, and both days are in the book")

	var bad: Array[String] = []
	for t: String in told:
		if VM._slip(t.replace("[E]", "")) != "":
			bad.append("%s in: %s" % [VM._slip(t), t.left(100)])
	var forged := {"kind": ValleyLife.KIND, "provider": "places", "id": "places:wp:dk:nowhere"}
	_gate("MJ10", bad.is_empty() and p.trap.count == 0 and not v.use_interact_target(forged), "nothing slips in the words, no SCRIPT ERROR; planted: a place that is not there opens nothing", "%s %s" % [str(bad.slice(0, 3)), str(p.trap.lines.slice(0, 5))])


func _end() -> void:
	if p != null and p.trap.count > 0:
		print("  errors: ", p.trap.lines.slice(0, 8))
	print("VALLEY MEMORY JOURNEY: %d/%d passed" % [checks - fails, checks])
	if p != null and p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)

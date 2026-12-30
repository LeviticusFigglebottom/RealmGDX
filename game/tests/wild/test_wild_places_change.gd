extends SceneTree
## QA audit 2, places that changed only words, and the raw lines (PLAY_1 round 3: wolf den, boar wallow, grotto; the
## windmill's "stow the a sack", the mills' and the barrow's raw Chronicle lines). New Journey through the wizard by
## clicks, then keys and card buttons only, as test_wild_places_reach does:
##   WC0  New Journey boots the valley
##   WC1  the windmill: buying puts the flour in the pack, costs the purse, and reads as a sentence; its news is told
##   WC2  the wolf den: watching from cover puts what they dragged in into the pack, and not twice
##   WC3  the wolf den: a drive that works puts meat in the pack and the pack lies low: standing by the den for ten
##        seconds, no wolf starts on him; a drive that fails costs health
##   WC4  the boar wallow: watching gives a tusk; the drive pays (or, failing, costs health)
##   WC5  the grotto: the ledge behind the falls gives a pearl once, then is bare, and its shut button says so
##   WC6  the barrow's stone door, or where this world has none the picture stone: what it tells is a sentence, not a state line
##   WC7  no card told a state tag, a doubled article or an unfilled word; planted: the old words are caught
##   WC8  no SCRIPT ERROR
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_places_change.gd   (a few minutes)

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var told: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## What a player must never read: a tag in capitals, "the a", an unfilled brace, a situation's state word.
static func slip(text: String) -> String:
	for pat: String in ["\\b[A-Z]{3,}\\b", "(?i)\\b(the|a|an) (a|an|the)\\b", "[{}]", "\\bopens in\\b", " {2,}"]:
		var m := RegEx.create_from_string(pat).search(text)
		if m != null:
			return m.get_string()
	return ""


func _pack(v: LivingValley, id: String) -> int:
	var led: ItemLedger = v.session.m9_world.item_ledger
	var n := 0
	for c_v: Variant in (led.slot_state(v.local_slot).get("commodities", {}) as Dictionary).values():
		if c_v is Dictionary and String((c_v as Dictionary).get("id", "")) == id:
			n += int((c_v as Dictionary).get("count", 0))
	return n


## Walks by keys to the place, turns to it, and presses E while its own prompt is up. True when its card is open.
func _open(p: Variant, pl: ValleyPlaces, id: String) -> bool:
	var at: Vector3 = pl.pos_of(p.v, id)
	var near: float = maxf(2.5, pl.reach_of(id) * 0.6)
	for _try in 4:
		await p.go(at, near)
		p.look_at(at)
		await p.frames(10)
		var fought := false
		for i in 40:                                          # between one wolf and the next there is a frame without a fight
			fought = fought or ValleyKeyGate.fight_on(p.v) != &""
			await p.frames(1)
		if fought:                                            # in a fight no place is offered (Z's rule): the pack breaks off first
			p.v.combat_encounters.set_wolves_lie_low(true)
			var calm := 0
			for i in 900:
				calm = calm + 1 if ValleyKeyGate.fight_on(p.v) == &"" else 0
				if calm >= 30:
					break
				if i % 60 == 0:
					p.v.combat_encounters.stand_down()
				await p.frames(1)
			await p.frames(10)
		if String(p.v.interact_target().get("id", "")) == "places:" + id:
			await p.key("E")
			await p.frames(6)
			if String(p.panel()).contains("card:"):
				return true
		await p.close_all()
		near = maxf(1.2, near * 0.6)
	print("  not opened: %s at %s, HUD '%s', panel '%s', target %s" % [id, str(p.v.player_actor.global_position), p.hud_prompt(), p.panel(), str(p.v.interact_target().get("id", ""))])
	return false


func _press(p: Variant, pl: ValleyPlaces, choice: String) -> Dictionary:
	pl.last_outcome = {}
	if not await p.press_card(choice):
		return {}
	await p.frames(6)
	var t := String(pl.last_outcome.get("text", ""))
	if t != "":
		told.append(t)
	return pl.last_outcome


func _place_of(pl: ValleyPlaces, poi: String) -> String:
	for r: Dictionary in pl.plan_list:
		if String(r["poi"]) == poi:
			return String(r["id"])
	return ""


func _run() -> void:
	var p := QP.new(self, "y_places_change")
	var booted: bool = await p.boot(true)
	_gate("WC0", booted, "New Journey through the wizard by clicks boots the valley")
	if not booted:
		_end(p)
		return
	var v: LivingValley = p.v
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	# The day's plan is kept while nothing it hangs on changes: it is the one made from nothing.
	var fresh := ValleyPlaces.new().layout(v.world.landscape, v.session)
	var same: bool = pl.layout(v.world.landscape, v.session) == fresh and (fresh["places"] as Array).size() > 5
	(pl._lay_kept["places"] as Array)[0]["poi"] = "planted"
	var seen: bool = pl.layout(v.world.landscape, v.session) != fresh
	pl._lay_key = []
	_gate("WC0b", same and seen and pl.layout(v.world.landscape, v.session) == fresh, "the kept plan of the valley's places is the one made from nothing; planted, a stale one is seen",
		"%d places, %d nests" % [(fresh["places"] as Array).size(), (fresh["nests"] as Array).size()])

	var mill := _place_of(pl, "windmill")
	if await _open(p, pl, mill):
		var n0 := _pack(v, "flour")
		var c0: int = p.purse()
		var b := await _press(p, pl, "buy")
		var news := await _press(p, pl, "news")
		_gate("WC1", _pack(v, "flour") == n0 + 1 and p.purse() == c0 - 4 and slip(String(b.get("text", "?"))) == "" and slip(String(news.get("text", "?"))) == "" \
			and String(news.get("text", "")) != "", "the windmill: flour in the pack, four copper paid, told as sentences", "%s | %s" % [String(b.get("text", "")), String(news.get("text", ""))])
	else:
		_gate("WC1", false, "the windmill's card opens", mill)
	await p.close_all()

	await _nest(p, pl, "deepwood_wolf_den", "beast_hide", "beast_meat", "WC2", "WC3")
	await _nest(p, pl, "alder_boar_wallow", "boar_tusk", "", "WC4", "WC4b")

	if await _open(p, pl, _place_of(pl, "waterfall_grotto")):
		var n0 := _pack(v, "river_pearl")
		var a := await _press(p, pl, "ledge")
		var n1 := _pack(v, "river_pearl")
		var why := LJ.hint_of(v, "ledge")
		var lit: bool = await p.press_card("ledge")    # its button is shut now, and says why (cloud CT, S12)
		pl.choose(v, "ledge")                          # planted: asked for directly it is refused all the same
		var b: Dictionary = pl.last_outcome
		_gate("WC5", not lit and n1 == n0 + 1 and _pack(v, "river_pearl") == n1 and String(b.get("refused", "")) == "state" and why == String(b.get("text", "?")),
			"the grotto's ledge gives a pearl once, then is bare, and its shut button says so", "%s | %s" % [String(a.get("text", "")), String(b.get("text", ""))])
	else:
		_gate("WC5", false, "the grotto's card opens")
	await p.close_all()

	var grave := ""
	for r: Dictionary in pl.plan_list:
		for c: Dictionary in pl.wp.choices_of(String(r["poi"]), ["day"] as Array[String]):
			if String((c.get("effect", {}) as Dictionary).get("lore", "")) == "history" and grave == "":
				grave = String(r["id"])
	if grave == "":                                   # this world's Chronicle dug no grave by the valley (its sites differ since next3): the picture stone tells it then
		var stone := _place_of(pl, ValleyMemory.STONE)
		var read := ""
		if stone != "" and await _open(p, pl, stone):
			read = String((await _press(p, pl, "read")).get("text", ""))
		_gate("WC6", read.contains("The Chronicle tells it so: ") and slip(read) == "", "what a place remembers is told as a sentence", "%s: %s" % [stone, read])
	elif await _open(p, pl, grave):
		var tx := ""
		for cid: String in p.card_ids():
			for c: Dictionary in pl.wp.choices_of(String(pl.place_by_id(grave)["poi"]), ["day"] as Array[String]):
				if tx == "" and String(c["id"]) == cid and String((c.get("effect", {}) as Dictionary).get("lore", "")) == "history":
					tx = String((await _press(p, pl, cid)).get("text", ""))
		_gate("WC6", tx.contains("The valley remembers: ") and slip(tx) == "", "what a place remembers is told as a sentence", "%s: %s" % [grave, tx])
	else:
		_gate("WC6", false, "a place that remembers the valley's history opens its card", grave)
	await p.close_all()

	var bad: Array[String] = []
	for t: String in told:
		if slip(t) != "":
			bad.append("%s in: %s" % [slip(t), t])
	var planted := slip("You pay and stow the a sack of flour.") != "" and slip("The valley remembers: SITUATION threat opens in Pellaemund") != "" \
		and slip("ARMY      the Empire of Caeliabrook raises a host of 174 at Pellaemund") != ""
	_gate("WC7", bad.is_empty() and told.size() >= 7 and planted, "no state tag, doubled article or unfilled word in what the cards told; planted: QA's three lines are caught",
		"%d told; %s" % [told.size(), str(bad)])
	_gate("WC8", p.trap.count == 0, "no SCRIPT ERROR", str(p.trap.lines.slice(0, 4)))
	_end(p)


## Watch, watch again, drive: each changes the pack, the purse or the health, and is told truly.
func _nest(p: Variant, pl: ValleyPlaces, id: String, find: String, left: String, g_watch: String, g_drive: String) -> void:
	var v: LivingValley = p.v
	if not await _open(p, pl, id):
		_gate(g_watch, false, "%s: its card opens" % id)
		_gate(g_drive, false, "%s: its card opens" % id)
		return
	var n0 := _pack(v, find)
	var a := await _press(p, pl, "scout")
	var n1 := _pack(v, find)
	await _press(p, pl, "scout")
	_gate(g_watch, n1 == n0 + 1 and _pack(v, find) == n1, "%s: watching puts the find in the pack, once" % id, String(a.get("text", "")))
	var m0 := _pack(v, left) if left != "" else 0
	var c0: int = p.purse()
	var hp0: float = v.player_actor.hp
	var d := await _press(p, pl, "drive")
	var drove := bool(d.get("ok", false))
	var ok := false
	var note := "%s | purse %d -> %d, hp %.0f -> %.0f" % [String(d.get("text", "")), c0, p.purse(), hp0, v.player_actor.hp]
	if not drove:
		ok = v.player_actor.hp < hp0 - 1.0
	else:
		ok = _pack(v, left) == m0 + 1 if left != "" else p.purse() > c0
		var again := await _press(p, pl, "drive")
		ok = ok and not bool(again.get("ok", true)) and p.purse() <= c0 + 6 and (left == "" or _pack(v, left) == m0 + 1)
	await p.close_all()
	if drove and left != "":                                   # the live pack: he stands by the den and no wolf starts on him
		await p.go(pl.pos_of(v, id), 3.0)
		var woke := false
		for _i in 40:
			await p.frames(15)
			for w: Dictionary in v.combat_encounters._wolves:
				woke = woke or (bool(w["alive"]) and bool(w["aggro"]))
		ok = ok and not woke
		note += " | woke %s" % str(woke)
	_gate(g_drive, ok, "%s: driving them off %s" % [id, "pays and they keep off him" if drove else "failed and drew blood"], note)


func _end(p: Variant) -> void:
	print("test_wild_places_change: %d/%d passed" % [checks - fails, checks])
	if p != null and p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)

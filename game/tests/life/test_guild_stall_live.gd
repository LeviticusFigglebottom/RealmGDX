extends SceneTree
## A stall of his own on the square (cloud W) in the guild's eyes (cloud X, TownGuild "his own stall on the square"), by the houses'
## own cards; New Journey, the near country.
##   GS1  in a town with a guildhall the row that lets the place says what a member pays; the price is the plain one
##   GS2  on the roll the same row is cheaper, and what it says of others is so. PLANTED: a badge that moves no price is caught by the same rule
##   GS3  he takes it: his purse pays what the row said, the week's rent is the member's, the hall speaks of his stall
##   GS4  F5 and F9 keep the rent and what the guild makes of it
##   GS5  struck off, the rent goes up the next day; he is told once, and it stands in his journal. PLANTED: a day without a change tells nothing
##   GS6  taken back, it comes down again
##   GS7  under the realm's charter a stranger pays more, by law; where anybody may sell the hall has no say
##   STAGED: the purse, the hours, the theft that strikes him off (its witnesses are test_guild_live GU7's), the season, the realm's trade law (pins)
##   godot --headless --path game --script res://tests/life/test_guild_stall_live.gd [-- seed=N]

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null
var sid := ""
var kind := ""
var trade := ""
var hall := {}
var host := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _slot() -> int:
	return c.v.local_slot


func _guild() -> TownGuild:
	return c.tl().handlers[TownGuild.PART]


func _roll() -> Dictionary:
	return TownGuild.rolls(c.v.session, _slot()).get("%s|%s" % [sid, trade], {})


func _stall() -> Dictionary:
	var rec: Dictionary = (c.tl().handlers[TownOwn.PART] as TownOwn).record(c.v)
	return TownOwn.entry(rec, TownOwnTrade.pitch_in(rec, sid))


func _days(n: int) -> void:
	for _d in n:
		await c.pass_to_hour(6.0)
		await c.pass_to_hour(10.0)


## Opens the card of `b`, on its day of rest the next day's.
func _open(b: Dictionary) -> bool:
	for _i in 3:
		c.tl().put_down()
		if c.tl().is_open_now(c.v, b):
			c.tl().open_card(c.v, b)
			await c.D.frames(4)
			return c.tl().card_open()
		await _days(1)
	return false


## The row that lets the place: {down, rent, hint, on}, {} when it is not there.
func _row() -> Dictionary:
	if not await _open(host) or not await c.D.click("own:found:" + sid):
		return {}
	for r: Dictionary in c.tl().last_card.get("choices", []):
		if String(r["id"]) == "own:pitch:%s:%s" % [sid, kind]:
			var down := RegEx.create_from_string("\\((\\d+) coppers? down").search(String(r["text"]))
			var rent := RegEx.create_from_string("then (\\d+) a week").search(String(r["hint"]))
			return {"down": int(down.get_string(1)) if down != null else -1, "rent": int(rent.get_string(1)) if rent != null else -1,
				"hint": String(r["hint"]), "on": bool(r["enabled"])}
	return {}


## The copper a week that `text` says somebody else would pay, -1 when it says none.
static func _said(text: String) -> int:
	var m := RegEx.create_from_string("pays? (\\d+) a week").search_all(text)
	return int(m.back().get_string(1)) if not m.is_empty() else -1


## A member's row is right: cheaper than the plain rent, and what it says others pay is the plain rent.
static func _member_right(row: Dictionary, plain: int) -> bool:
	return int(row.get("rent", -1)) > 0 and int(row["rent"]) < plain and _said(String(row["hint"])) == plain


func _journal(what: String) -> int:
	return (c.v.session.surfaces.player_state(_slot()).get("journal", []) as Array).filter(func(j: Dictionary) -> bool: return String(j.get("body", "")).contains(what)).size()


func _find() -> bool:
	var own: TownOwn = c.tl().handlers[TownOwn.PART]
	for h: Dictionary in c.tl().businesses(c.v):
		if String(h["kind"]) != TownGuild.HALL:
			continue
		var t := String((_guild().halls(c.tl(), c.v, String(h["sid"])) as Dictionary).get(String(h["bid"]), ""))
		var kinds: Array = TownOwnTrade.pitch_kinds(c.tl().town_of(c.v, String(h["sid"])))
		print("    %s, %s: %s; a stall may be %s" % [h["name"], h["town"], t, str(kinds)])
		if hall.is_empty() and t != "" and not kinds.is_empty():
			hall = h
			sid = String(h["sid"])
			trade = t
			kind = String(kinds[0])
	for b: Dictionary in c.tl().businesses(c.v):
		if String(b["sid"]) == sid and host.is_empty() and String(b["kind"]) == own._host_kind(c.tl(), c.v, sid):
			host = b
	return not hall.is_empty() and not host.is_empty()


func _law(tags: Array) -> void:
	var book := RealmLawBook.of(c.v.session)
	var pins := {}
	for t: Dictionary in c.v.session.chronicle.call(&"get_settlements"):
		if "s%d" % int(t["id"]) == sid:
			pins[int(t["owner"])] = tags
	book.pins = pins


func _run() -> void:
	c = LC.new()
	var seed_val := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_val = a.trim_prefix("seed=").to_int()
	c.gate("GS0", await c.boot_seed(self, "guild_stall", seed_val, {}), "New Journey with the near country")
	await c.pass_to_hour(10.0)
	if not c.gate("GS0b", _find(), "a town with a guildhall and room for a stall", "seed %d" % seed_val):
		quit(await c.end("GUILD_STALL"))
		return
	c.v.session.surfaces.credit_coin(_slot(), 600 - c.purse())
	c.v.session.reconcile_purses()
	_law(["curfew"])                                                     # STAGED: a realm without a trade law
	var wealth := int((c.tl().town_of(c.v, sid) as Dictionary).get("wealth", 1))
	var plain := int(TownOwnTrade.pitch_terms(wealth)["rent"])
	var less := int(TownOwnTrade.pitch_terms(wealth, TownGuild.why_bp("member"))["rent"])
	var more := int(TownOwnTrade.pitch_terms(wealth, TownGuild.why_bp("outcast"))["rent"])

	var r1 := await _row()
	c.gate("GS1", int(r1.get("rent", 0)) == plain and int(r1["down"]) == plain * 2 and _said(String(r1["hint"])) == less, "a stranger pays the plain rent and reads what a member pays", str(r1))

	await _open(hall)
	await c.D.click("act:join")
	var r2 := await _row()
	var words: Dictionary = TownGuild.cfg()
	var keep: Variant = words["pitch_less_bp"]
	words["pitch_less_bp"] = 0                                          # PLANTED: the badge promises and the price does not move
	var bad := await _row()
	words["pitch_less_bp"] = keep
	c.gate("GS2", _member_right(r2, plain) and int(r2["rent"]) == less and not _member_right(bad, plain), "on the roll it is cheaper, and what it says of others is so", "%s | planted %s" % [str(r2), str(bad)])

	await _row()
	var p0: int = c.purse()
	await c.D.click("own:pitch:%s:%s" % [sid, kind])
	var e := _stall()
	var paid: int = p0 - c.purse()
	await _open(hall)
	var body := String(c.tl().last_card.get("body", ""))
	print("    ", body)
	c.gate("GS3", paid == int(r2["down"]) and int(e.get("rent", 0)) == less and body.contains(String(e.get("name", "?"))) and body.contains("pays %d " % less), "his for what the row said; the hall knows his stall",
		"%d paid, %s a week" % [paid, str(e.get("rent", "-"))])
	c.tl().put_down()

	await c.save_load()
	hall = c.tl().business(c.v, String(hall["bid"]))
	host = c.tl().business(c.v, String(host["bid"]))
	_law(["curfew"])
	e = _stall()
	c.gate("GS4", int(e.get("rent", 0)) == less and int(e.get("guild", 0)) == TownGuild.why_bp("member"), "F5 and F9 keep what the guild makes of it", "%s, %s" % [str(e.get("rent", "-")), str(e.get("guild", "-"))])

	await _days(1)
	var quiet := _journal("place on the square costs")
	# STAGED: struck off as TownGuild.after_act writes it for a theft in a house of the trade. (A theft from a stall reaches the guild with cloud X's
	# houses, `stall_robbed`; this suite must stand without them.)
	TownGuild._put(c.v.session, _slot(), sid, trade, {"until": -1, "out": int(TownLife.today(c.v)) + TownGuild.num("out_days", 90), "told": true})
	await _days(2)
	e = _stall()
	c.gate("GS5", quiet == 0 and int(e.get("rent", 0)) == more and _journal("costs %d " % more) == 1, "struck off, the rent goes up, and he is told once",
		"%d told before; %s a week, told %d" % [quiet, str(e.get("rent", "-")), _journal("costs %d " % more)])

	_roll()["out"] = int(TownLife.today(c.v)) - 1                       # STAGED: the season, not waited out
	await _open(hall)
	await c.D.click("act:join")
	c.tl().put_down()
	await _days(1)
	e = _stall()
	c.gate("GS6", int(e.get("rent", 0)) == less and _journal("costs %d " % less) == 1, "taken back, it comes down again", str(e.get("rent", "-")))

	_roll()["until"] = -1
	_roll()["told"] = true
	_law([RealmLaws.CHARTER])
	await _days(1)
	var under := int(_stall().get("rent", 0))
	var by_law := _journal("only guildsmen sell") == 1
	_law(["open_market"])
	await _days(1)
	var free := int(_stall().get("rent", 0))
	await _open(hall)
	var silent := not String(c.tl().last_card.get("body", "")).contains(String(_stall().get("name", "?")))
	c.tl().put_down()
	c.gate("GS7", under == more and by_law and free == plain and silent, "the charter makes a stranger's place dearer, an open market plain",
		"charter %d (told %s), open %d, the hall silent %s" % [under, by_law, free, silent])
	quit(await c.end("GUILD_STALL"))

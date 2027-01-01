extends "res://tests/playtest3/test_first_evening_keys.gd"
## The first ten minutes and the one purse in the hall a new journey has, by keys from New Journey. What test_first_ten_minutes and
## test_inn_purse ask of the old room behind the door, as far as no other suite asks it of the hall: Marta's talk, the bed and the save are
## test_first_evening_hall's, a theft test_n_rv_words_e2e's, a killing and the watch test_first_evening_keys's.
##   HT1  half a minute in the hall at dusk: two of the people there at least have said something, each in words of their own.
##        PLANTED: one voice twice does not count as two
##   HT2  on no frame of those, and on none of its pages (bar, house, wares, dice, songs), stands a template's word or a bare key
##   HT3  a ware of the house is paid from the one purse: the six places that show it say the same, before, after and after F5, a
##        second ware, and F9, which undoes it
##   godot --headless --path game --script res://tests/slice_ws2/test_first_ten_minutes_hall.gd

const PurseT := preload("res://tests/inn_purse/test_inn_purse.gd")
const WordsT := preload("res://tests/ui/test_no_template_words.gd")

var _heard := {}              # who -> what they said
var _bad := {}                # a template's words -> where
var _eyes: Object = null


func _hears(speaker: String, line: String, _opts: Dictionary) -> void:
	_heard[speaker] = line


## How many said something of their own.
static func _voices(heard: Dictionary) -> int:
	var own := {}
	for w: String in heard.values():
		if w != "":
			own[w] = true
	return own.size()


func _read(where: String) -> int:
	var got: Array = _eyes.scan(root, true)
	for w: String in got[1]:
		_bad["%s (%s)" % [w, where]] = got[1][w]
	return int(got[0])


## E at `at`, the page read, and shut.
func _page(name_: String, at: Vector3) -> bool:
	await p.go(at, 1.0, false)
	p.look_at(at)
	await p.frames(45)
	await p.key("E")
	await p.frames(20)
	var up: bool = p.panel() != ""
	print("INFO page %s: '%s', %d texts" % [name_, p.panel(), _read(name_)])
	await p.close_all()
	return up


func _six() -> Dictionary:
	return PurseT.valley_readings(p.v, 0)


func _same(r: Dictionary) -> bool:
	return PurseT.all_equal(r, int(p.purse()), 6)


## The Flagon's own page by the bar's card, and its first ware. Coppers paid.
func _a_ware() -> int:
	var had := int(p.purse())
	await p.go(FlagonDoor.of(p.v).rest_point(Vector3.ZERO), 0.4, false)
	p.look_at(FlagonHall.of(p.v).at("bed"))
	await p.frames(50)
	await p.key("E")
	await p.frames(20)
	_read("bar")
	if not ValleyRest.of(p.v).card_open():
		print("INFO no card at the bar: '%s', open '%s'" % [p.hud_prompt(), p.panel()])
		await p.close_all()
		return 0
	await _row("house")
	_read("house")
	await p.press_card("buy")
	await p.frames(10)
	_read("wares")
	for id: String in p.card_ids():
		if id.begins_with("buy:") and await p.press_card(id):
			break
	await p.frames(10)
	_read("bought")
	await p.close_all()
	return had - int(p.purse())


func _go() -> void:
	if not await _begin():
		return
	_eyes = WordsT.new()
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await _along_the_street(door + od * 2.0)
	await p.go(door - od * 1.6, 0.5, false)
	await _until("he is in the hall", _in_hall, 2.0)
	for _i in 100:
		_read("coming in")
		await process_frame
	await _talk_with(MARTA, ["who", "go"], "marta")
	await p.close_all()
	await _until_evening()
	var gate: AmbientBarkGate = p.v.ai_director.gate      # what it lets through stands over a head or on the strip, and has a voice
	gate.said.connect(_hears)
	var t0: float = p.sim_s
	while p.sim_s - t0 < 30.0:
		await p.frames(1)
	gate.said.disconnect(_hears)
	_ok("HT1", _voices(_heard) >= 2, "half a minute in the hall at dusk, and two of them have said something", _heard)
	_ok("HT1", _voices({"Harl": "Cold out.", "Vela": "Cold out."}) == 1 and _voices({"Harl": "Cold out.", "Vela": ""}) == 1, "PLANTED: two with the same words are one voice", "")

	var fam := ValleyFamily.of(p.v)
	_ok("HT2", await _page("dice", fam.table_pos) and await _page("songs", fam.stage_pos), "the hall's own pages open", "")

	p.v.session.surfaces.credit_coin(0, 117 - int(p.purse()))       # HARNESS: a purse that can pay
	p.v.session.purse.reconcile(0)
	var before := _six()
	var ok0 := _same(before) and int(p.purse()) == 117
	var paid := await _a_ware()
	var after := _six()
	_ok("HT3", ok0 and paid > 0 and int(p.purse()) == 117 - paid and _same(after), "one ware, paid once, and the six places that show the purse agree", [before, paid, after])
	await p.key("F5")
	await p.frames(40)
	var kept := int(p.purse())
	var more := await _a_ware()
	await p.key("F9")
	await _loaded()
	_ok("HT3", more > 0 and int(p.purse()) == kept and _same(_six()), "a second ware after F5 is undone by F9, on all six", [kept, more, _six()])
	_ok("HT2", _bad.is_empty(), "no template's word and no bare key on any of it", _bad)
	_eyes.free()
	print("INFO engine errors: %d %s" % [p.trap.count, p.trap.lines.slice(0, 12)])
	print("FIRST TEN MINUTES IN THE HALL: %d/%d passed" % [_n - _fails, _n])
	OS.remove_logger(p.trap)
	await p.finish()
	quit(1 if _fails > 0 else 0)

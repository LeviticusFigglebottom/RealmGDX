extends SceneTree
## QA play 2, player 1: the TRADER. New Journey -> "A Merchant's Life" -> Begin Journey, then by player commands only
## (walk, E, card clicks, Esc, sleep at the Flagon): market, stalls, produce buyer, counting house, Eastgate Cottage,
## forge / kitchen / bench, the land, the wayfarers' waystone. Samples at +1 h, about +5 h and +30 h of in-game time.
## Logs every stop (qa_play_common.gd) and writes user://qa_play_trader.json.
##   godot --headless --path game --script res://tests/qa2/qa_play_trader.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")

var p: QP
var samples: Array = []
var loop_log: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _sample_if(label: String, min_el: int) -> void:
	if p.tick() - p.start_tick >= min_el and not samples.any(func(x: Dictionary) -> bool: return String(x.label) == label):
		samples.append(p.sample(label))


func _run() -> void:
	p = QP.new(self, "trader")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(30)
	p.log_row("arrival", p.v.interact_prompt(), "(arrive)", "purse %d, who %s, journey %s" % [p.purse(), String(b.who), String(b.journey)])
	samples.append(p.sample("start"))
	await p.survey("arrival 18:00")
	# How fast does the walked clock run? Stand still a minute of real time.
	var m := await p.idle(30.0)
	p.log_row("square", p.v.interact_prompt(), "stand 30 s real", "the clock moved %d in-game minutes" % m)
	# --- the first hour: look around as a merchant
	await p.open_panel(&"open_character")
	await p.open_panel(&"open_journal")
	await p.open_panel(&"open_map")
	await p.visit(["deeds:board"], [], "notice board")
	await p.visit(["talk:maelis_coin"], [["price", "trade", "market", "work"]], "Maelis Coin")
	await p.visit(["land:buyer"], [["sell", "price"]], "produce buyer")
	await p.visit(["deeds:stall"], [["buy"], ["buy"]], "a stall")
	await p.visit(["travel:counting_house"], [["deposit"]], "counting house")
	await p.visit(["travel:counting_house"], [["loan"]], "counting house")
	await p.visit(["home:cottage_e"], [["buy", "take"]], "Eastgate Cottage")
	await p.visit(["rehost:craft:forge"], [["make", "craft", "forge", "work"]], "forge")
	await p.visit(["rehost:prop:flagon_kitchen"], [["cook", "make"]], "kitchen")
	await p.visit(["rehost:prop:wise_bench"], [["brew", "make"]], "wise-woman's bench")
	await p.visit(["rehost:waystone:admiralty_wayfarer_post"], [], "wayfarers' waystone")
	await p.visit(["rehost:waystone:grand_guild_post"], [], "guild post")
	await p.visit(["rehost:prop:guild_strongbox"], [], "guild strongbox")
	await p.visit(["rumours:sign"], [], "signpost")
	_sample_if("1h", 55)
	if samples.size() < 3:
		var w := await p.idle(20.0)
		p.log_row("market cross", "", "wait 20 s real", "+%d min" % w)
		_sample_if("1h", 55)
	# --- evening: try selling what we have, watch the board
	await p.visit(["land:buyer"], [["sell"], ["sell"], ["sell"]], "produce buyer (sell)")
	await p.visit(["home:cottage_e", "home:"], [["sleep", "rest", "bed"]], "my cottage?")
	_sample_if("5h", 300)
	if not samples.any(func(x: Dictionary) -> bool: return String(x.label) == "5h"):
		samples.append(p.sample("pre-sleep (+%d min; 5 h needs %d more real minutes of standing)" % [p.tick() - p.start_tick, 0]))
	var slept := await p.sleep_flagon()
	_sample_if("5h", 300)
	# --- day two: the stalls open; buy low at one, sell high at another, again and again
	var p0 := p.purse()
	for i in 6:
		var r1 := await p.visit(["deeds:stall"], [["buy"]], "stall buy #%d" % i)
		var r2 := await p.visit(["land:buyer"], [["sell"]], "buyer sell #%d" % i)
		loop_log.append({"i": i, "purse": p.purse(), "prices": p.state().prices})
	p.log_row("market", "", "buy-sell loop x6", "purse %d -> %d" % [p0, p.purse()])
	await p.visit(["rehost:craft:forge"], [["make", "craft", "forge", "work"], ["sell"]], "forge (day)")
	await p.visit(["rehost:prop:flagon_kitchen"], [["cook", "make"], ["sell"]], "kitchen (day)")
	await p.visit(["travel:counting_house"], [["repay"]], "counting house repay")
	await p.visit(["land:fishing"], [["fish", "cast"], ["fish", "cast"]], "the mill race")
	await p.visit(["land:buyer"], [["sell"]], "produce buyer (fish)")
	await p.visit(["land:field"], [["rent", "sow", "plant", "work"]], "the rented strip")
	await p.visit(["land:quarry"], [["dig", "cut", "work"]], "the quarry")
	await p.visit(["land:buyer"], [["sell"]], "produce buyer (stone)")
	await p.visit(["deeds:board"], [], "notice board (day 2)")
	await p.quick_save_load()
	# --- a road trip from the wayfarers' waystone
	await p.visit(["rehost:waystone:admiralty_wayfarer_post"], [["trip_0", "trip", "travel", "go"]], "waystone: travel")
	await p.frames(60)
	p.log_row("after the trip", p.v.interact_prompt(), "look about", "modal '%s', at %s, settlement %s" % [p.modal_state(), str(p.v.player_actor.global_position), str(p.v.session.active_settlement_id)])
	await p.close_all()
	# --- to 30 hours: sleep the nights at the Flagon, a stall trade each morning
	var guard := 0
	while p.tick() - p.start_tick < 1800 and guard < 6:
		guard += 1
		await p.sleep_flagon()
		await p.visit(["deeds:stall"], [["buy"]], "stall (morning)")
		await p.visit(["land:buyer"], [["sell"]], "buyer (morning)")
	_sample_if("30h", 1800)
	await p.visit(["travel:counting_house"], [], "counting house (30 h)")
	await p.finish({"samples": samples, "loop": loop_log})
	quit(0)

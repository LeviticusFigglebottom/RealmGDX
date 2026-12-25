extends SceneTree
## QA play 2, round 2, player 1 third pass: is there a profit loop and is it bounded? After trader2 found the kitchen
## (+28 a stew) and the quarry (+176 for 90 minutes) earning and the forge losing (-101 a knife, 3 a day), this pass
## repeats them: the kitchen ten times, the quarry four rounds of four digs each sold at the produce buyer, the mill
## race eight casts; then a night at home and the kitchen and the buyer again (does the daily cap and the glut reset?).
## The price board (ValleySurfaces.buy_price) and the buyer's offer are logged every round.
##   godot --headless --path game --script res://tests/qa2/qa_play_trader3.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")

var p: QP
var samples: Array = []
var rounds: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _note(what: String, p0: int, t0: int) -> void:
	var st := p.state()
	var r := {"what": what, "t": p.clock(), "purse": st.purse, "gain": st.purse - p0, "in_game_min": p.tick() - t0,
		"stone": st.prices.get("stone", 0), "iron": st.prices.get("iron", 0), "meat_fish": st.prices.get("meat_fish", 0), "grain": st.prices.get("grain", 0)}
	rounds.append(r)
	print("[trader3] ROUND " + JSON.stringify(r))


func _run() -> void:
	p = QP.new(self, "trader3")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	samples.append(p.sample("start"))
	await p.survey("arrival")
	await p.visit(["home:cottage_e"], [["home_buy"]], "buy Eastgate Cottage")
	await p.visit(["home:cottage_e"], [["home_rest"]], "sleep at home")
	p.points.clear()
	await p.survey("morning")
	# The kitchen, ten times.
	for i in 10:
		var p0 := p.purse()
		var t0 := p.tick()
		await p.visit(["rehost:prop:flagon_kitchen"], [["buy"], ["make"], ["sell"]], "kitchen %d" % i)
		_note("kitchen %d" % i, p0, t0)
	# The quarry: four rounds of four digs, sold each round.
	await p.visit(["land:quarry"], [["buy:pick"]], "quarry: a pick")
	for r in 4:
		var p0 := p.purse()
		var t0 := p.tick()
		await p.visit(["land:quarry"], [["dig"], ["dig"], ["dig"], ["dig"]], "quarry round %d" % r)
		await p.visit(["land:buyer"], [["sell:stone"], ["sell:iron"], ["sell:"]], "buyer round %d" % r)
		_note("quarry round %d" % r, p0, t0)
	# The mill race: eight casts, sold.
	var pf := p.purse()
	var tf := p.tick()
	await p.visit(["land:fishing"], [["buy:rod"], ["cast"], ["cast"], ["cast"], ["cast"]], "mill race x4")
	await p.visit(["land:fishing"], [["cast"], ["cast"], ["cast"], ["cast"]], "mill race x4 more")
	await p.visit(["land:buyer"], [["sell:"], ["sell:"]], "buyer: fish")
	_note("fish x8", pf, tf)
	samples.append(p.sample("day 1 done"))
	await p.visit(["deeds:stall"], [["wares"]], "a stall's wares")
	# A night, then again.
	await p.visit(["home:cottage_e"], [["home_rest"]], "sleep at home")
	_note("after the night", p.purse(), p.tick())
	for i in 4:
		var p0 := p.purse()
		var t0 := p.tick()
		await p.visit(["rehost:prop:flagon_kitchen"], [["buy"], ["make"], ["sell"]], "kitchen day 2 %d" % i)
		_note("kitchen day2 %d" % i, p0, t0)
	var p1 := p.purse()
	var t1 := p.tick()
	await p.visit(["land:quarry"], [["dig"], ["dig"], ["dig"], ["dig"]], "quarry day 2")
	await p.visit(["land:buyer"], [["sell:stone"], ["sell:iron"], ["sell:"]], "buyer day 2")
	_note("quarry day 2", p1, t1)
	samples.append(p.sample("end"))
	await p.finish({"samples": samples, "rounds": rounds})
	quit(0)

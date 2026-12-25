extends SceneTree
## QA play 2, player 1 second pass: the TRADER's economy core in daylight. New Journey -> "A Merchant's Life", buy
## Eastgate Cottage, sleep there to first light, survey the opened market, then: grain at a stall bought and offered
## back, the stall's wares, a simple craft at the forge / kitchen / bench (buy materials, make, sell), a rod at the
## mill race and a cast, a pick at the quarry and a dig, the produce buyer each time; ten rounds of the best loop found.
##   godot --headless --path game --script res://tests/qa2/qa_play_trader2.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")

var p: QP
var samples: Array = []
var loop_log: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	p = QP.new(self, "trader2")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	samples.append(p.sample("start"))
	await p.survey("arrival")
	await p.visit(["home:cottage_e"], [["home_buy"]], "buy Eastgate Cottage")
	await p.visit(["home:cottage_e"], [["home_rest"]], "sleep at home")
	samples.append(p.sample("morning"))
	p.points.clear()
	await p.survey("morning")
	await p.visit(["deeds:stall"], [["buy_grain"], ["buy_grain"], ["buy_grain"], ["offer_goods", "offer"]], "stall: grain x3, offer back")
	await p.visit(["deeds:stall"], [["wares"]], "stall: wares")
	await p.visit(["deeds:granary"], [["deliver"]], "granary: deliver grain")
	await p.visit(["land:buyer"], [["sell"]], "buyer")
	for st: Array in [["rehost:craft:forge", "forge"], ["rehost:prop:flagon_kitchen", "kitchen"], ["rehost:prop:wise_bench", "bench"]]:
		await p.visit([st[0]], [["mode:simple"], ["buy"], ["make"], ["sell"]], "%s: simple, buy, make, sell" % st[1])
	await p.visit(["land:buyer"], [["sell"]], "buyer after crafting")
	await p.visit(["land:fishing"], [["buy:rod"], ["fish", "cast", "work"], ["fish", "cast", "work"]], "mill race: rod and cast")
	await p.visit(["land:buyer"], [["sell"], ["sell"]], "buyer: fish")
	await p.visit(["land:quarry"], [["buy:pick"], ["dig", "cut", "work", "quarry"], ["dig", "cut", "work", "quarry"]], "quarry: pick and dig")
	await p.visit(["land:buyer"], [["sell"], ["sell"]], "buyer: stone")
	samples.append(p.sample("after the round"))
	# The loop: the best earner, ten times (forge in simple mode: buy, make, sell).
	var p0 := p.purse()
	for i in 10:
		await p.visit(["rehost:craft:forge"], [["mode:simple"], ["buy"], ["make"], ["sell"]], "forge loop %d" % i)
		var st := p.state()
		loop_log.append({"i": i, "purse": st.purse, "iron": st.prices.get("iron", 0), "tools": st.prices.get("tools_weapons", 0)})
	p.log_row("forge", "", "forge loop x10", "purse %d -> %d; %s" % [p0, p.purse(), str(loop_log)])
	await p.visit(["rehost:craft:forge"], [], "forge after the loop")
	samples.append(p.sample("end"))
	await p.finish({"samples": samples, "loop": loop_log})
	quit(0)

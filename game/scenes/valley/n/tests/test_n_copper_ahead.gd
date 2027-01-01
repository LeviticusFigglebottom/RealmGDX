extends SceneTree
## Lane N (docs/cloud/n/reach/copper_ahead.md): can a man make coin by buying a thing and selling it again at the same
## stall? The real price functions (ValleySurfaces) on the real glut steps (ValleyLand), no valley, a few seconds.
##   AHEAD    every good, board price, state of the stalls, council's relief and trade perk: n bought and the n sold again,
##            one by one and as a lot, never brings a copper
##   BACK     the same begun from the other end: n sold and bought back
##   WANDER   long runs of buying and selling in any order, until the pack is as it was, never bring a copper
##   WANT     the same in a town in want of grain (cloud W's steeper steps)
##   FIRE     cloud W: the stalls bought bare, the granary burnt, all of it sold back: the first famine price is paid a few
##            times, not twenty; planted, a dearth hidden above the price's ceiling (+396 on batch 2)
##   HONEST   a man who brings ten measures from elsewhere to the hungry town still earns by it
##   PERK     the perks are still worth having: who holds them pays less, and is paid no less, than who holds none
##   LOT      a lot costs what its units cost one by one
##   PLANTED  the rule as it was (each side judged by the board before the trade) is caught
## Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_copper_ahead.gd

const PERKS := [[1.0, 1.0], [0.75, 1.0], [1.0, 1.25], [0.75, 1.25]]


class Perked:
	extends SkillBook
	var buy := 1.0
	var sell := 1.0

	func has_slot(_slot: int) -> bool:
		return true

	func fx(_slot: int, key: String, _scope: String = "self") -> float:
		return buy if key == "trade.buy_mult" else sell


## The rule before the cure.
class Before:
	extends ValleySurfaces

	func _ask(slot: int, good: StringName, now_bp: int, _after_bp: int, relief_bp: int) -> int:
		return _perk_price(slot, good, now_bp, relief_bp)

	func _bid(slot: int, good: StringName, now_bp: int, _after_bp: int, relief_bp: int, deal_bp := BP) -> int:
		return super._bid(slot, good, now_bp, now_bp, relief_bp, deal_bp)


## One stall: a purse, the good's glut, the surfaces that price it.
class Stall:
	extends RefCounted
	var sf: ValleySurfaces
	var m: Dictionary
	var g := ""
	var base := 10000:
		set(v):
			if v != base:
				base = v
				seen = {}
	var seen := {}           # the steps as the board's price lets them show
	var glut := 0
	var purse := 0

	func _init(p_sf: ValleySurfaces, p_m: Dictionary, p_g: String) -> void:
		sf = p_sf
		m = p_m
		g = p_g
		sf.unit_mult = _unit

	func _unit(op: StringName, _good: StringName, _market: StringName, _bp: int, k: int) -> int:
		return ValleyLand.glutted_bp(base, ValleyLand._glut_after(shown(), g, glut, k, op == &"buy"), 4.0)

	func shown() -> Dictionary:
		if seen.is_empty():
			seen = ValleyLand.shown_dearth(m, g, base, 4.0)
		return seen

	var told: Array[String] = []

	func trade(qty: int, buying: bool) -> void:
		var before := purse
		var from := glut
		purse += -sf.trade_total(0, &"buy", StringName(g), qty) if buying else sf.trade_total(0, &"sell", StringName(g), qty)
		glut = ValleyLand._glut_after(shown(), g, glut, qty, buying)
		if told.size() < 12:
			told.append("%d@%d" % [purse - before, from])


var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run()
	print("test_n_copper_ahead: %d passed, %d failed" % [_passed, _failed])
	quit(_failed)


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, (" -- " + detail) if detail != "" else ""])


## Every case of `n` bought and sold again (or sold and bought back) that brings coin: [cases, gains, the worst, its words].
func _round_trips(sf: ValleySurfaces, m: Dictionary, buy_first: bool) -> Array:
	var book := Perked.new()
	sf.skill_book = book
	var cases := 0
	var gains := 0
	var worst := 0
	var words := ""
	for gs: StringName in ValleySurfaces.BASE_PRICES:
		var st := Stall.new(sf, m, String(gs))
		for perk: Array in PERKS:
			book.buy = float(perk[0])
			book.sell = float(perk[1])
			for relief: int in [0, 1000, 2500]:
				sf.policy_buy_relief_bp = relief
				for base: int in [2500, 7000, 10000, 23000, 40000]:
					st.base = base
					for start in range(-ValleyLand.step_of(m, "dearth_max_bp", st.g, 3000), ValleyLand.step_of(m, "glut_max_bp", st.g, 3000) + 1, 500):
						for n: int in [1, 2, 5]:
							for lot: bool in [false, true]:
								st.glut = start
								st.purse = 0
								st.told.clear()
								for buying: bool in [buy_first, not buy_first]:
									if lot:
										st.trade(n, buying)
									else:
										for _i in n:
											st.trade(1, buying)
								cases += 1
								if st.purse > 0:
									gains += 1
									if st.purse > worst:
										worst = st.purse
										words = "%d %s, board %d, glut %d, perks %s, relief %d: %d ahead %s" % [n, gs, base, start, str(perk), relief, st.purse, str(st.told)]
	return [cases, gains, worst, words]


## What `n` measures of grain bring one after the other at a stall of steps `m` whose board stands at `base`, his glut `glut`.
func _sold_back(m: Dictionary, base: int, glut: int, n: int) -> int:
	var st := Stall.new(ValleySurfaces.new(), m, "grain")
	st.base = base
	st.glut = glut
	for _i in n:
		st.trade(1, false)
	return st.purse


## Runs of up to 40 trades in any order, then the pack made as it was.
func _wander(sf: ValleySurfaces, m: Dictionary) -> Array:
	var book := Perked.new()
	sf.skill_book = book
	var gains := 0
	var words := ""
	var goods := ValleySurfaces.BASE_PRICES.keys()
	for run in 6000:
		var d := func(salt: int, lo: int, hi: int) -> int: return RealmRng.draw_int_range(1, 7, ValleyLand.STREAM, run, salt, lo, hi)
		var st := Stall.new(sf, m, String(goods[int(d.call(0, 0, goods.size() - 1))]))
		var perk: Array = PERKS[int(d.call(1, 0, 3))]
		book.buy = float(perk[0])
		book.sell = float(perk[1])
		sf.policy_buy_relief_bp = int(d.call(2, 0, 1)) * 2500
		st.base = int(d.call(3, 2500, 40000))
		var pack := 0
		for i in int(d.call(4, 2, 40)):
			var buying := int(d.call(10 + i, 0, 1)) == 1
			st.trade(1, buying)
			pack += 1 if buying else -1
		for _i in absi(pack):
			st.trade(1, pack < 0)
		if st.purse > 0:
			gains += 1
			words = "run %d, %s, perks %s: %d ahead" % [run, st.g, str(perk), st.purse]
	return [gains, words]


func _run() -> void:
	print("test_n_copper_ahead: bought and sold again")
	var m := ValleyLand.cfg("market")
	var a := _round_trips(ValleySurfaces.new(), m, true)
	_ok("AHEAD", "bought and sold again, nothing is ever gained", int(a[1]) == 0 and int(a[0]) > 10000, "%d cases, %d gains; %s" % [a[0], a[1], a[3]])
	var b := _round_trips(ValleySurfaces.new(), m, false)
	_ok("BACK", "sold and bought back, nothing is ever gained", int(b[1]) == 0, "%d cases, %d gains; %s" % [b[0], b[1], b[3]])
	var w := _wander(ValleySurfaces.new(), m)
	_ok("WANDER", "6000 runs in any order bring nothing", int(w[0]) == 0, "%d gains; %s" % [w[0], w[1]])
	var hungry := ValleyLand.want_steps(m, "grain")
	var h1 := _round_trips(ValleySurfaces.new(), hungry, true)
	var h2 := _round_trips(ValleySurfaces.new(), hungry, false)
	_ok("WANT", "nor in a town in want of grain, whose price falls by a larger step", int(h1[1]) == 0 and int(h2[1]) == 0 and ValleyLand.step_of(hungry, "glut_step_bp", "grain", 0) == 1500, "%s %s" % [h1[3], h2[3]])
	# A dearer board never leaves its seller with less than a cheaper one, over the mark of want as under it (stone, meat).
	for g: String in m["want_goods"]:
		var least: Array[int] = []
		for board in range(12000, 40001, 400):
			var steps := ValleyLand.want_steps(m, g, board) if board >= int(m["short_at_bp"]) else m
			least.append(ValleyLand.glutted_bp(board, ValleyLand.step_of(steps, "glut_max_bp", g, 3000), 4.0))
		var drops := range(1, least.size()).filter(func(i: int) -> bool: return least[i] < least[i - 1] - 2)
		var cliff := ValleyLand.glutted_bp(15360, ValleyLand.step_of(ValleyLand.want_steps(m, g), "glut_max_bp", g, 3000), 4.0)
		_ok("NOCLIFF", "full stalls in want of %s pay no less than full stalls short of want" % g, drops.is_empty(), "%d..%d bp, %d drops" % [least[0], least[-1], drops.size()])
		_ok("NOCLIFF", "planted: the old fall is caught (%s)" % g, cliff < least[0], str(cliff))
	var fire: Array[int] = []
	for board: int in [40000, 30000, 20000]:
		fire.append(_sold_back(hungry, board, -10000, 30))
	ValleyLand.planted_hidden_dearth = true
	var hidden := _sold_back(ValleyLand.want_steps(m, "grain").merged({"dearth_step_bp_by_good": m["dearth_step_bp_by_good"]}, true), 40000, -10000, 30)
	ValleyLand.planted_hidden_dearth = false
	_ok("FIRE", "thirty measures sold back after the fire bring less than the fine and what they cost", fire.max() < 128 + 300, str(fire))
	_ok("FIRE", "planted: the hidden dearth is caught", hidden >= 128 + 300, str(hidden))
	var honest: Array[int] = []
	for there: int in [4000, 10000]:                        # a cheap harvest's board, and an ordinary one
		var from := Stall.new(ValleySurfaces.new(), m, "grain")
		from.base = there
		var best := 0
		for n in range(1, 11):
			from.trade(1, true)
			best = maxi(best, _sold_back(hungry, 40000, 0, n) + from.purse)
		honest.append(best)
	_ok("HONEST", "who brings up to ten measures from a town that has plenty earns a day's money by it, from an ordinary one a part of it", honest[0] >= 75 and honest[1] > 20, str(honest))
	var old := _round_trips(Before.new(), m, true)
	_ok("PLANTED", "the rule as it was is caught", int(old[1]) > 0, "%d of %d cases gain; the worst: %s" % [old[1], old[0], old[3]])

	var sf := ValleySurfaces.new()
	var book := Perked.new()
	var dull: Array[String] = []
	var lots: Array[String] = []
	for gs: StringName in ValleySurfaces.BASE_PRICES:
		var st := Stall.new(sf, m, String(gs))
		for glut in range(-3000, 5001, 500):
			st.glut = glut
			sf.skill_book = null
			var buy0 := sf.buy_price_for(0, gs)
			var sell0 := sf.sell_price_for(0, gs)
			sf.skill_book = book
			book.buy = 0.75
			book.sell = 1.0
			var buy1 := sf.buy_price_for(0, gs)
			var sell1 := sf.sell_price_for(0, gs)
			book.buy = 1.0
			book.sell = 1.25
			var sell2 := sf.sell_price_for(0, gs)
			if buy1 > buy0 or sell1 < sell0 or sell2 < sell0 or (glut == 0 and (buy1 >= buy0 or sell2 <= sell0)):
				dull.append("%s at %d: buys %d/%d, sells %d/%d/%d" % [gs, glut, buy1, buy0, sell1, sell2, sell0])
			var c5 := sf.trade_total(0, &"buy", gs, 5)
			st.purse = 0
			for _i in 5:
				st.trade(1, true)
			if -st.purse != c5:
				lots.append("%s at %d: %d, one by one %d" % [gs, glut, c5, -st.purse])
	_ok("PERK", "a trade perk still pays, on its own side, and costs nothing on the other", dull.is_empty(), str(dull.slice(0, 4)))
	_ok("LOT", "five bought together cost what they cost one by one", lots.is_empty(), str(lots.slice(0, 4)))

extends SceneTree
## Gates for SettlementServices (docs/slice/b1/SETTLEMENTS.md section 13): every outlying settlement has a stall with
## goods at its own prices (not Belorgard's, not another settlement's); buying and selling there go through
## ValleySurfaces (coin and stock really change, Belorgard's market does not); an inn's bed charges its rate and time
## passes; the interact key out of reach, or with the region off, does nothing. Seeds 1 and 2.
## godot --headless --path game --script res://world/settlement/tests/test_settlement_services.gd

const D := preload("res://world/region/region_design.gd")
const Inputs := preload("res://world/region/region_plan_inputs.gd")

var fails := 0


class StubRegion extends RefCounted:
	var design: RegionDesign = null


class StubWorld extends RefCounted:
	var region: Variant = null


class StubSession extends RefCounted:
	var surfaces: ValleySurfaces = null
	var chronicle: Variant = null
	var purse: Variant = null
	var deeds: Variant = null


class StubHost extends Node:
	var world: Variant = null
	var session: Variant = null
	var local_slot := 0
	var hud: Variant = null
	var hud_orchestrator: Variant = null


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _design(seed: int) -> RegionDesign:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(seed)
	var d := RegionDesign.new()
	var setl := Inputs.demo_settlements()
	d.setup(bel, seed, D.make_plan(seed, setl, int(setl[0]["id"])), true)
	return d


func _run() -> void:
	for seed: int in [1, 2]:
		_seed(seed)
	_region_off()
	print("SETTLEMENT SERVICES: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _seed(seed: int) -> void:
	print("-- seed %d" % seed)
	var d := _design(seed)
	var recs: Array = d.settlement_recs
	_ok(recs.size() >= 3, "seed %d: %d settlements" % [seed, recs.size()])
	var pts := SettlementServices.points_of(d)
	var bel := ValleySurfaces.new(seed)
	var tables := {}
	var n_inn := 0
	for rec: Dictionary in recs:
		var sid := String(rec["id"])
		var stalls: Array = pts.filter(func(p: Dictionary) -> bool: return String(p["settlement"]) == sid and String(p["kind"]) == "stall")
		var beds: Array = pts.filter(func(p: Dictionary) -> bool: return String(p["settlement"]) == sid and String(p["kind"]) == "bed")
		var c := SettlementServices.cast_of(rec, d.seed_val)
		var inns := 0
		for b: Dictionary in rec["buildings"]:
			if String(b["role"]) == "inn":
				inns += 1
		_ok(not stalls.is_empty(), "%s (%s, %s): %d stall(s) with goods" % [sid, rec["trade"], rec["centre"], stalls.size()])
		_ok(beds.size() == inns, "%s: %d bed(s) for %d inn(s)" % [sid, beds.size(), inns])
		if stalls.is_empty():
			continue
		# Prices: the stall's goods at this place's price, not Belorgard's.
		var sf := ValleySurfaces.new(seed)
		var slot := sf.join_player(0, 1, 500)
		var mid := SettlementServices.open_market(sf, rec)
		var st: Dictionary = stalls[0]
		var goods := SettlementServices.tradable((st["stall"] as Dictionary).get("goods", []), rec)
		var differ := true
		var line := ""
		for g: String in goods:
			var here := sf.buy_price(StringName(g), mid)
			var there := bel.buy_price(StringName(g))
			line += "%s %d (Belorgard %d) " % [g, here, there]
			if here == there:
				differ = false
		_ok(differ and not goods.is_empty(), "%s: stall %s sells %s" % [sid, st["id"], line])
		var tab := {}
		for g2: StringName in ValleySurfaces.BASE_PRICES:
			tab[String(g2)] = sf.buy_price(g2, mid)
		tables[sid] = tab
		# Buy one: coin and stock change, Belorgard's stock does not.
		var g0 := StringName(String(goods[0]))
		var price := sf.buy_price(g0, mid)
		var stock0 := int(sf.market_of(mid).stock.get(g0, 0))
		var bstock0 := int(sf.market.stock.get(g0, 0))
		var r := SettlementServices.buy(sf, slot, rec, String(g0))
		_ok(bool(r["ok"]) and int(r["paid"]) == price and int(sf.market_of(mid).stock[g0]) == stock0 - 1 and sf.goods_of(slot, g0) == 1 and int(sf.market.stock.get(g0, 0)) == bstock0,
			"%s: buying %s costs %d cp (purse %d -> %d), stall stock %d -> %d, Belorgard's stock stays %d" % [sid, g0, price, int(r["coin_before"]), int(r["coin_after"]), stock0, int(sf.market_of(mid).stock[g0]), bstock0])
		var sp := sf.sell_price(g0, mid)
		var r2 := SettlementServices.sell(sf, slot, rec, String(g0))
		_ok(bool(r2["ok"]) and -int(r2["paid"]) == sp and sf.goods_of(slot, g0) == 0, "%s: selling it back pays %d cp" % [sid, sp])
		# The market rides in the save and comes back.
		var back := ValleySurfaces.from_dict(sf.to_dict())
		_ok(int(back.market_of(mid).stock.get(g0, -1)) == int(sf.market_of(mid).stock[g0]) and back.buy_price(g0, mid) == sf.buy_price(g0, mid), "%s: its market is saved and restored" % sid)
		# The inn.
		for bd: Dictionary in beds:
			n_inn += 1
			var rate := SettlementServices.bed_rate(rec, bd["service"])
			var h0 := sf.world_hour
			var c0 := sf.coin_of(slot)
			var rr := SettlementServices.rest(sf, slot, rec, bd["service"])
			_ok(bool(rr["ok"]) and int(rr["paid"]) == rate and sf.world_hour - h0 == 8 and sf.coin_of(slot) == c0 - rate, "%s: a night at the inn costs %d cp, %d h pass, rested" % [sid, rate, sf.world_hour - h0])
		# The interact key, through the node, at the stall and out of reach.
		_node_path(d, rec, st, seed)
	var ids: Array = tables.keys()
	var all_differ := true
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			if tables[ids[i]] == tables[ids[j]]:
				all_differ = false
				print("     same prices: %s %s" % [ids[i], ids[j]])
	_ok(all_differ and ids.size() >= 2, "seed %d: no two settlements have the same price table" % seed)
	_ok(true, "seed %d: %d inn bed(s) in all" % [seed, n_inn])


func _node_path(d: RegionDesign, rec: Dictionary, st: Dictionary, seed: int) -> void:
	var rg := StubRegion.new()
	rg.design = d
	var w := StubWorld.new()
	w.region = rg
	var ss := StubSession.new()
	ss.surfaces = ValleySurfaces.new(seed)
	var slot := ss.surfaces.join_player(0, 1, 200)
	var h := StubHost.new()
	h.world = w
	h.session = ss
	h.local_slot = slot
	root.add_child(h)
	var at: Vector3 = st["pos"]
	var far := at + Vector3(40.0, 0.0, 40.0)
	_ok(not SettlementServices.interact(h, far) and not SettlementServices.of(h).is_card_open(), "%s: out of reach the key does nothing" % rec["id"])
	var opened := SettlementServices.interact(h, at + Vector3(1.0, 0.0, 0.5))
	var svc := SettlementServices.of(h)
	_ok(opened and svc.is_card_open(), "%s: at the stall the key opens the stall card" % rec["id"])
	var goods := SettlementServices.tradable((st["stall"] as Dictionary).get("goods", []), rec)
	var c0 := ss.surfaces.coin_of(slot)
	svc._on_choice("buy:" + String(goods[0]))
	_ok(ss.surfaces.coin_of(slot) < c0 and ss.surfaces.goods_of(slot, StringName(String(goods[0]))) == 1, "%s: the card's buy row spends %d cp from slot %d's purse" % [rec["id"], c0 - ss.surfaces.coin_of(slot), slot])
	svc.close_card()
	h.queue_free()


func _region_off() -> void:
	print("-- region off")
	var ss := StubSession.new()
	ss.surfaces = ValleySurfaces.new(1)
	ss.surfaces.join_player(0, 1, 100)
	var h := StubHost.new()
	h.world = StubWorld.new()
	h.session = ss
	root.add_child(h)
	_ok(not SettlementServices.interact(h, Vector3.ZERO) and h.get_node_or_null(SettlementServices.NODE_NAME) == null, "region off: the key does nothing and no node is made")
	var dd := ss.surfaces.to_dict()
	_ok(not dd.has("markets") and not dd.has("inns"), "region off: the surfaces save has no markets or inns (Belorgard's digests unchanged)")
	h.queue_free()

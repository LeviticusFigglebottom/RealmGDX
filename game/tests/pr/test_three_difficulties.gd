extends SceneTree
## Cloud PR gate (spec ledger A76): fighting, trade and deadlines are three plain rows, and each changes its own thing.
##   TD01 the plain rules page opens with the three side by side, with words of their own
##   TD02 paired journeys (same seed), each rule at both ends: fights scale, shops' payout, days on the board
##   TD03 a rule at either end leaves the two other readings as they were
##   TD04 generous terms make no loop, also with the best trade perk
##   TD05 a save keeps the terms; planted fault: a misspelt word is the usual terms
##
##   godot --headless --path game --script res://tests/pr/test_three_difficulties.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const JK := preload("res://core/journey_knobs.gd")
const THREE: Array[String] = ["combat.difficulty", "quests.clock_speed", "economy.trade_terms"]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _boot(own := {}) -> ValleySession:
	var vs := ValleySession.new()
	var r := vs.boot({"preset": "old_empire", "seed": 11, "jump_in_year": 5, "config_overrides": own})
	if not bool(r.get("ok", false)):
		push_error("boot: %s" % str(r.get("error", "")))
	return vs


## {fight, trade, days}: the damage scale the fights take, what a stall pays of its price, the mean days a trouble has from its first day to its due day.
func _read(vs: ValleySession) -> Dictionary:
	vs.sync_all()
	var days := 0.0
	var n := 0
	for q: Dictionary in (vs.chronicle.call(&"view") as Object).call(&"get_all_situations", 0):      # every trouble there has been, open or closed
		var due := int(q.get("due", 0))
		var from := int(q.get("clock_start", q.get("created", 0)))
		if due > from:
			days += float(due - from) / 1440.0
			n += 1
	var paid := 0
	var asked := 0
	for g: StringName in ValleySurfaces.BASE_PRICES:
		paid += vs.surfaces.sell_price(g)
		asked += vs.surfaces.buy_price(g)
	return {"fight": [CombatRules.max_attackers_for(JK.overrides_of(vs)), CombatData.knob_value("combat.difficulty", JK.overrides_of(vs).get("combat.difficulty", "normal"))], "trade": snappedf(float(paid) / float(asked), 0.01), "days": snappedf(days / maxf(1.0, n), 0.1), "open": n}


func _go() -> void:
	await process_frame
	var u = U.new("three_difficulties")
	var sc := M6SchemaConfig.new()
	sc.load_all()
	var host := Control.new()
	root.add_child(host)
	var ui: Dictionary = sc.build_ui(host, {"default_tier": "basic"})
	var reg: Dictionary = ui["widget_registry"]
	var at: Array = THREE.map(func(k: String) -> int: return ((reg[k] as Dictionary)["row"] as Control).get_index() if reg.has(k) else -1)
	at.sort()
	var words := THREE.all(func(k: String) -> bool: return M6SchemaConfig.RULE_DOCS.has(k))
	u.check(int(at[0]) >= 0 and int(at[2]) - int(at[0]) == 2 and words and THREE.all(func(k: String) -> bool: return String(sc.knobs_by_key[k]["tier"]) == "basic"),
		"TD01 three plain rows side by side", at)
	host.queue_free()
	var usual := _read(_boot())
	print("usual %s" % str(usual))
	var got := {}
	for pair: Array in [["combat.difficulty", "story", "brutal"], ["economy.trade_terms", "hard", "generous"], ["quests.clock_speed", 0.25, 3.0]]:
		got[pair[0]] = [_read(_boot({pair[0]: pair[1]})), _read(_boot({pair[0]: pair[2]}))]
		print("%s %s" % [pair[0], str(got[pair[0]])])
	var f: Array = got["combat.difficulty"]
	var t: Array = got["economy.trade_terms"]
	var d: Array = got["quests.clock_speed"]
	u.check(str(f[0].fight) != str(f[1].fight) and t[0].trade < 0.6 and t[1].trade > 0.8 and d[0].days > usual.days and usual.days > d[1].days and d[0].days > 4.0 * d[1].days and mini(int(usual.open), mini(int(d[0].open), int(d[1].open))) >= 10, "TD02 each is felt at both ends", [f, t, d])
	var strayed := []
	for r: Dictionary in f:
		if r.trade != usual.trade or r.days != usual.days:
			strayed.append(["fight", r])
	for r: Dictionary in t:
		if str(r.fight) != str(usual.fight) or r.days != usual.days:
			strayed.append(["trade", r])
	for r: Dictionary in d:
		if str(r.fight) != str(usual.fight) or r.trade != usual.trade:
			strayed.append(["days", r])
	u.check(strayed.is_empty(), "TD03 and changes nothing of the others", strayed)
	var vs := _boot({"economy.trade_terms": "generous"})
	var loops := []
	for g: StringName in ValleySurfaces.BASE_PRICES:
		if vs.surfaces.sell_price_for(0, g) >= maxi(2, vs.surfaces.buy_price_for(0, g)):
			loops.append(g)
	for own: int in [1000, 900, 800, 500, 3]:                # a slot whose perks let it buy at this price of 1000
		if vs.surfaces._no_loop(850, own) >= own:
			loops.append(own)
	u.check(loops.is_empty(), "TD04 no loop of buying and selling", loops)
	var path := OS.get_user_data_dir().path_join("three_difficulties.rlmsav")
	vs.save_valley(path)
	var back := _boot()
	back.load_valley(path)
	var wrong := _boot({"economy.trade_terms": "generus"})
	u.check(back.surfaces.sell_ratio_bp == 8500 and wrong.surfaces.sell_ratio_bp == ValleySurfaces.SELL_RATIO_BP, "TD05 the save keeps the terms", [back.surfaces.sell_ratio_bp, wrong.surfaces.sell_ratio_bp])
	quit(u.finish())

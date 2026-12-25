extends SceneTree
## Cloud W (spec G059): a dear good names the short good behind it, true to the Chronicle. Ten seeds, every town.
##   WB1  every dear good has a reason, no cheap one has
##   WB2  where another good is named, the town really holds less of it than it wants, and it is dear itself
##   WB3  tools are laid to iron or timber somewhere, and luxuries to cloth or iron (the chain is met, not only allowed)
##   WB4  planted: a chain that blames grain for tools is caught by WB2's check
##   godot --headless --path game --script res://tests/w_travel/test_w_want_behind.gd   (exit 0 = all pass)

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(500)])


## {dear, silent, loud (a cheap good with a reason), false_ (named, but not short), named: {"tools_weapons<iron": n}}
func _look(boards: Array) -> Dictionary:
	var at := float(ValleyRoadTravel.cfg("stalls").get("dear_at", 1.5))
	var real := {"tools_weapons": ["iron", "timber"], "luxury": ["cloth", "iron"]}      # sys_economy.cpp's own recipes
	var o := {"dear": 0, "silent": 0, "loud": 0, "false_": 0, "named": {}}
	for goods: Array in boards:
		var by := {}
		for g: Dictionary in goods:
			by[String(g.theme_id)] = g
		for id: String in by:
			var want := ValleyEconomyNews.want_behind(goods, id)
			var dear := float(by[id].index_ratio) >= at
			o.dear += int(dear)
			o.silent += int(dear and want == "")
			o.loud += int(not dear and want != "")
			if want != "" and want != id:
				var w: Dictionary = by[want]
				o.false_ += int(not (want in real.get(id, [])) or float(w.stock) >= float(w.demand) or float(w.index_ratio) < at)
				o.named["%s<%s" % [id, want]] = int(o.named.get("%s<%s" % [id, want], 0)) + 1
	return o


func _run() -> void:
	var boards: Array = []
	for sd in range(1, 11):
		var cfg := M6SchemaConfig.new()
		cfg.load_all()
		cfg.apply_preset("old_empire" if sd % 2 == 1 else "dark_age")
		cfg.active_seed = sd
		var wm := M6WatchMode.new()
		wm.start_world(cfg.active_preset_id, sd, cfg.build_chronicle_sets(), cfg.schema_path, cfg.get_preset_path())
		wm.step_years(5)
		for s: Dictionary in wm.ch.call(&"get_settlements"):
			boards.append((wm.ch.call(&"prices", int(s.id)) as Dictionary).get("goods", []))
	var o := _look(boards)
	_ok("WB1", o.dear > 50 and o.silent == 0 and o.loud == 0, "every dear good has a reason, no cheap one", o)
	_ok("WB2", o.false_ == 0, "what is named is short and dear, and goes into it", o.false_)
	var tools := int(o.named.get("tools_weapons<iron", 0)) + int(o.named.get("tools_weapons<timber", 0))
	var lux := int(o.named.get("luxury<cloth", 0)) + int(o.named.get("luxury<iron", 0))
	_ok("WB3", tools > 0 and lux > 0, "the chain is met", o.named)
	var chain: Dictionary = ValleyRoadTravel.cfg("stalls").chain
	var keep: Array = chain["tools_weapons"]
	chain["tools_weapons"] = ["grain", "meat_fish"]
	var bad := _look(boards)
	chain["tools_weapons"] = keep
	_ok("WB4", bad.false_ > 0 and _look(boards).false_ == 0, "PLANTED FAULT: a wrong chain is caught", bad.named)
	print("W_WANT_BEHIND: %d failed" % _failed)
	quit(_failed)

extends SceneTree
## QA play 2, player 2: the LORD. New Journey -> "Rule a Realm" -> Begin Journey (the take-over: the highest-born of the
## start town), then by player commands only: the war-council map table (decrees: tax, levy, walls, war; plots),
## the court bench, the stocks, the hall, the war band's muster and wages, the sellswords, a companion, the band's
## order keys, the panels (K, O, \). Samples at +1 h, about +5 h and +30 h. Writes user://qa_play_lord.json.
##   godot --headless --path game --script res://tests/qa2/qa_play_lord.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")

var p: QP
var samples: Array = []
var realm_log: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _sample_if(label: String, min_el: int) -> void:
	if p.tick() - p.start_tick >= min_el and not samples.any(func(x: Dictionary) -> bool: return String(x.label) == label):
		samples.append(p.sample(label))


## What the realm looks like: the decree in force, the lord works' state, the band.
func _realm(label: String) -> void:
	var lw := ValleyLordWorks.find(p.v)
	var st: Dictionary = lw.refresh() if lw != null else {}
	var wb := WarBandSave.band_of(p.v.session)
	var band: Dictionary = wb.slot_to_dict(p.v.local_slot) if wb != null else {}
	var r := {"label": label, "t": p.clock(), "decree": str(st), "band_members": (band.get("members", []) as Array).size() if band.has("members") else -1,
		"band_keys": str(band.keys()).left(200), "purse": p.purse()}
	realm_log.append(r)
	print("[lord] REALM " + JSON.stringify(r))


func _run() -> void:
	p = QP.new(self, "lord")
	var b: Dictionary = await p.boot("ruler")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(30)
	p.log_row("arrival", p.v.interact_prompt(), "(arrive)", "purse %d, who %s, journey %s" % [p.purse(), String(b.who), String(b.journey)])
	samples.append(p.sample("start"))
	await p.survey("arrival 18:00")
	_realm("arrival")
	await p.open_panel(&"open_character")
	await p.open_panel(&"open_council")
	await p.open_panel(&"open_ledger")
	await p.open_panel(&"open_companions")
	# --- the map table: decrees and plots
	await p.visit(["war_council_table"], [], "war-council table (look)")
	await p.visit(["war_council_table"], [["realm_decrees", "decree"], ["decree_raise_taxes", "tax"]], "decree: tax")
	_realm("after tax")
	await p.visit(["war_council_table"], [["realm_decrees", "decree"], ["decree_muster", "muster"]], "decree: muster")
	_realm("after muster")
	await p.visit(["war_council_table"], [["realm_decrees", "decree"], ["declare_war", "war"]], "decree: war")
	_realm("after war")
	await p.visit(["war_council_table"], [["realm_plots", "plot"], ["plot_"]], "plots")
	await p.visit(["lord:court_bench"], [["hear", "case", "judge", "sit", "hold"], ["fine", "pardon", "guilty", "judge"]], "court bench")
	await p.visit(["lord:stocks"], [], "stocks")
	await p.visit(["lord:works", "tax_notice", "levy"], [], "lord works (notice/levy/wall)")
	await p.visit(["faction_hall"], [["rank", "join"], ["motion"]], "the hall")
	await p.visit(["side:warband_muster"], [["hire", "recruit", "muster", "pay"]], "war band muster")
	await p.visit(["side:sellswords"], [["hire", "sellsword"]], "sellswords")
	await p.visit(["side:muster_field"], [], "muster field")
	await p.visit(["comp:ask:comp_bram"], [["join"]], "Bram")
	await p.visit(["comp:ask:comp_maren"], [["join"]], "Maren")
	for k: StringName in [&"warband_follow", &"warband_hold", &"warband_charge"]:
		var b0 := p.state()
		await p.press(k)
		p.log_row("square", "", "key " + String(k), p.delta(b0, p.state()) if p.delta(b0, p.state()) != "" else "no visible change")
	await p.visit(["talk:night_watch"], [["", ]], "the watch")
	await p.visit(["talk:harl_tenpenny"], [], "Harl Tenpenny")
	_sample_if("1h", 55)
	if not samples.any(func(x: Dictionary) -> bool: return String(x.label) == "1h"):
		await p.idle(25.0)
		_sample_if("1h", 55)
	await p.survey("after decrees")
	await p.visit(["lord:", "tax_notice"], [], "a works sign")
	await p.visit(["deeds:stall"], [], "a stall (tax?)")
	await p.visit(["deeds:board"], [], "notice board")
	_realm("pre-sleep")
	samples.append(p.sample("pre-sleep"))
	await p.sleep_flagon()
	_sample_if("5h", 300)
	_realm("morning")
	await p.survey("morning")
	await p.visit(["side:warband_muster"], [["pay", "wage"]], "muster: wages")
	await p.visit(["lord:court_bench"], [["hear", "case", "judge", "sit", "hold"], ["fine", "pardon", "guilty", "stocks"]], "court bench (day)")
	await p.visit(["deeds:stall"], [["buy"]], "a stall (prices under the tax)")
	await p.visit(["war_council_table"], [["realm_decrees", "decree"], ["decree_build_wall", "wall"]], "decree: walls")
	_realm("after walls")
	await p.quick_save_load()
	var guard := 0
	while p.tick() - p.start_tick < 1800 and guard < 6:
		guard += 1
		await p.sleep_flagon()
		_realm("night %d" % guard)
		await p.visit(["side:warband_muster"], [["pay", "wage"]], "muster: wages")
	_sample_if("30h", 1800)
	await p.survey("30h")
	await p.visit(["war_council_table"], [["realm_decrees", "decree"]], "decrees at 30 h")
	await p.visit(["lord:works", "rampart"], [], "the wall at 30 h")
	_realm("30h")
	await p.finish({"samples": samples, "realm": realm_log})
	quit(0)

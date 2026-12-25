extends SceneTree
## QA play 2, round 2, player 2 second pass: the LORD tries war FIRST. New Journey -> "Rule a Realm", then by player
## commands only: the war-council table -> Realm decrees -> read every decree -> "Declare war on <neighbour>";
## F5/F9 right after (the DIRV save question); the decrees page again (does war lock the rest?); the yard muster
## (hire, companions, "March with the levy" if the realm's host is out, "Pay the wages you owe" if any is owed);
## the plots page; then nights at the Flagon with the muster card read every morning (wages, desertion, march, battle).
##   godot --headless --path game --script res://tests/qa2/qa_play_lord2.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")

var p: QP
var samples: Array = []
var realm_log: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## The realm's state: the decree in force, the wars, the host, the band, the wage log, a battle on or not.
func _realm(label: String) -> void:
	var desk: Object = null
	var st: Dictionary = {}
	var vas: Variant = p.v.activity_stations
	if vas != null and is_instance_valid(vas) and (vas as Object).has_method(&"_directive_desk"):
		desk = (vas as Object).call(&"_directive_desk")
	if desk != null:
		st = desk.call(&"realm_state", p.v.local_slot)
	var vwb := ValleyWarBand.of(p.v)
	var band: WarBand = vwb.band() if vwb != null else null
	var r := {"label": label, "t": p.clock(), "purse": p.purse(),
		"directive": str(st.get("directive", null)), "wars": str(st.get("wars", st.get("at_war", ""))), "tax": st.get("tax", st.get("tax_rate", "")),
		"band": band.living(p.v.local_slot).size() if band != null else -1,
		"owed": band.owed(p.v.local_slot) if band != null else -1,
		"wage_log": str(vwb.wage_log.slice(-3)) if vwb != null else "",
		"march": str(vwb.march_choice(p.v.local_slot)) if vwb != null else "",
		"battle": ValleyBattle.of(p.v).is_active() if ValleyBattle.of(p.v) != null else false,
		"siege": str(p.v.session.get_meta(ValleySiege.META)).left(200) if p.v.session.has_meta(ValleySiege.META) else "none"}
	realm_log.append(r)
	print("[lord2] REALM " + JSON.stringify(r))
	print("[lord2] REALM_STATE " + str(st).left(600))


func _muster(label: String, plan: Array) -> void:
	var vwb := ValleyWarBand.of(p.v)
	if vwb == null:
		p.log_row("yard", "", label, "no war band node")
		return
	# The muster rail reads E itself (side:warband_muster); the survey found where.
	await p.visit(["side:warband_muster"], plan, label)
	print("      muster choices now: " + str(vwb.muster_choices(p.v.local_slot).map(func(c: Dictionary) -> String: return ("" if bool(c.enabled) else "(off)") + String(c.id) + "=" + String(c.text))))


func _run() -> void:
	p = QP.new(self, "lord2")
	var b: Dictionary = await p.boot("ruler")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(30)
	samples.append(p.sample("start"))
	await p.survey("arrival")
	_realm("arrival")
	# --- war first: open the decrees page and read it, then declare war on the first neighbour offered
	await p.visit(["war_council_table"], [["realm_decrees"]], "table: decrees page (read)")
	await p.visit(["war_council_table"], [["realm_decrees"], ["declare_war"]], "table: declare war")
	_realm("after war")
	await p.visit(["war_council_table"], [["realm_decrees"]], "table: decrees after war (locked?)")
	await p.quick_save_load()
	# --- the band
	await _muster("muster: hire", [["hire:"], ["hire:"]])
	await p.visit(["comp:ask:comp_bram"], [["join"]], "Bram")
	await _muster("muster: companions, march", [["muster"], ["march:"]])
	_realm("after muster")
	await p.visit(["side:sellswords"], [["contract", "sign", "hire"]], "sellswords")
	# --- plots
	await p.visit(["war_council_table"], [["decrees_back"], ["realm_plots"], ["plot_back", "plot_start", "plot_join"]], "table: plots")
	await p.visit(["deeds:board"], [], "notice board after war")
	await p.visit(["villains:board"], [], "wanted post after war")
	samples.append(p.sample("1h"))
	# --- nights: every morning the muster card (wages, desertion, march), the realm, the table
	var guard := 0
	while p.tick() - p.start_tick < 60 * 24 * 4 and guard < 6:
		guard += 1
		await p.sleep_flagon()
		_realm("morning %d" % guard)
		await _muster("muster morning %d" % guard, [["pay"], ["march:"]])
		await p.visit(["war_council_table"], [["decrees_back", "plots_back"], ["realm_decrees"]], "table morning %d" % guard)
		await p.quick_save_load()
		if guard == 1:
			samples.append(p.sample("+1 night"))
	await p.survey("late")
	await p.visit(["siege", "walls", "lord:works"], [], "a siege or the walls")
	_realm("end")
	samples.append(p.sample("end"))
	await p.finish({"samples": samples, "realm": realm_log})
	quit(0)

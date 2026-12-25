extends SceneTree
## QA play 2, round 2, lord third pass: why does the war band empty? New Journey -> "Rule a Realm"; hire two at the
## yard muster, take Bram on, sign the Grey Lances; then the band's own `member_left` signal is listened to (it says
## why: dismissed / deserted / fell / a contract's end) while the lord sleeps at the Flagon three times; the band is
## read after every step. Listening to a signal is not a player act; everything the lord does is.
## User args (after `--`): `war` declares war at the map table first; `f5` presses quick save after the first sleep.
##   godot --headless --path game --script res://tests/qa2/qa_play_lord3.gd [-- war f5]
const QP := preload("res://tests/qa2/qa_play_common.gd")

var p: QP
var left: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _band(label: String) -> void:
	var vwb := ValleyWarBand.of(p.v)
	var b: WarBand = vwb.band() if vwb != null else null
	var names: Array = []
	if b != null:
		for m: Dictionary in b.living(p.v.local_slot):
			names.append("%s(%s,hp %s)" % [String(m.get("name", "")), String(m.get("source", "")), str(m.get("hp", ""))])
	var st: Dictionary = b.state(p.v.local_slot) if b != null else {}
	print("[lord3] BAND %s %s | living %s | losses %s deserted %s | left so far %s" % [label, p.clock(), str(names),
		str(st.get("losses", "")), str(st.get("deserted", "")), str(left)])


func _run() -> void:
	p = QP.new(self, "lord3")
	var b: Dictionary = await p.boot("ruler")
	if not bool(b.get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	var args := OS.get_cmdline_user_args()
	if args.has("war"):
		await p.visit(["war_council_table"], [["realm_decrees"], ["declare_war"]], "table: declare war")
	var vwb := ValleyWarBand.of(p.v)
	var wb: WarBand = vwb.band()
	wb.member_left.connect(func(slot: int, m: Dictionary, why: String) -> void:
		left.append({"t": p.clock(), "slot": slot, "who": String(m.get("name", "")), "why": why})
		print("[lord3] MEMBER_LEFT %s %s why=%s" % [p.clock(), String(m.get("name", "")), why]))
	await p.visit(["side:warband_muster"], [["hire:yard_sword"], ["hire:yard_axe"]], "muster: hire two")
	await p.visit(["comp:ask:comp_bram"], [["join"]], "Bram")
	await p.visit(["side:sellswords"], [["sign:3"]], "Grey Lances")
	_band("hired")
	await p.idle(20.0)
	_band("after 20 s standing")
	for i in 3:
		await p.sleep_flagon()
		_band("after sleep %d" % i)
		if i == 0 and args.has("f5"):
			await p.press(&"quick_save")
			p.log_row("anywhere", "", "F5", "")
			_band("after F5")
		await p.idle(5.0)
		_band("after sleep %d + 5 s" % i)
	await p.finish({"left": left})
	quit(0)

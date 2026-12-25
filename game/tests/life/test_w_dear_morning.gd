extends SceneTree
## Cloud W (QA 2026-12-23: seed 1 opens in a dearth, grain 48 coppers of the newcomer's 150, and nobody says a word):
## when grain is dear, the one who sends him for it says so and pays what it cost, and so does the stall that sells it.
##   DM1  dear: the card, the journal's words and her own line speak of it          DM2  cheap: none of them does
##   DM3  the stall's card says it when dear, not when cheap
##   DM4  dear, grain brought: she pays its price and the errand's coin; the last word says so
##   DM5  dear, something else bought: the errand's coin only          DM6  the road set aside pays for no grain
##   DM7  planted: a step that never calls grain dear stays silent at 48 coppers, and DM1's check catches it
##   godot --headless --path game --script res://tests/life/test_w_dear_morning.gd   (exit 0 = all pass)

const LJ := preload("res://tests/life/life_journey.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")
const DEAR := 40000
const CHEAP := 2600
const COIN := 10                 # the errand's own reward (orientation.json)

var v: LivingValley
var l: Object
var slot := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, good: bool, what: String, detail: Variant = "") -> void:
	fails += 0 if good else 1
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(detail).left(500)])


func _price(bp: int) -> void:
	v.session.surfaces.market.price_mult_bp[&"grain"] = bp


## Everything the errand says now: the card, the journal's words, her line.
func _words() -> String:
	return "%s | %s | %s" % [l.beat(slot).get("card", ""), l.step_body(slot, "errand"),
		" ".join(PackedStringArray(ValleyOrientation.of(v).talk_lines("marta_quillfeather").map(func(d: Dictionary) -> String: return String(d.text))))]


func _speaks(words: String) -> bool:
	var parts := words.split(" | ")
	return parts.size() == 3 and "dear" in parts[0] and "what it cost" in parts[0] and "what it cost" in parts[1] and "hungry" in parts[2]


## The stall's card as it stands at this hour's price: its words.
func _stall(keeper: int) -> String:
	var dp: Object = v._deeds_presenter()
	dp.call(&"open_stall", keeper)
	var out := ""
	for n: Node in root.find_children("*", "Control", true, false):
		if (n as Control).is_visible_in_tree() and (n is Label or n is RichTextLabel) and "Deals in" in String(n.get(&"text")):
			out = String(n.get(&"text"))
	dp.call(&"close_card") if dp.has_method(&"close_card") else null
	return out


## The step begun anew with the errand open, `grain` measures in the pack; done by its two counters. Coins gained.
func _errand(fresh: Dictionary, grain: int, aside := false) -> int:
	l.from_dict(slot, fresh)
	v.session.surfaces.credit_goods(slot, &"grain", grain - int(v.session.surfaces.goods_of(slot, &"grain")))
	var c := int(v.session.surfaces.coin_of(slot))
	if aside:
		l.skip(slot)
	else:
		l.record(slot, "bought")
		l.record(slot, "board_read")
	return int(v.session.surfaces.coin_of(slot)) - c


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "w_dear", "old_empire", 11)
	v = j.v
	if not bool(j.ok):
		_gate("DM0", false, "New Journey boots the valley", j.get("error", ""))
		quit(1)
		return
	slot = v.local_slot
	l = LineT.of(v.session)
	if l.offer_pending(slot):
		l.begin(slot)
	var st: Dictionary = l.to_dict(slot)
	st["step"] = LineT.step_index("errand")
	st["done"] = ["arrival", "welcome", "rest"]
	st["progress"] = {}
	l.from_dict(slot, st)
	st = l.to_dict(slot)

	_price(DEAR)
	var dear := _words()
	_gate("DM1", l.current_step_id(slot) == "errand" and _speaks(dear), "dear: whoever sends him for grain says that it is, and that she pays", dear)
	_price(CHEAP)
	var cheap := _words()
	_gate("DM2", not "dear" in cheap and not "hungry" in cheap and "grain" in cheap.to_lower(), "cheap: the old words", cheap)

	var keeper := int(v.session.deeds.store.persons.keys()[0])
	_price(DEAR)
	var hot := _stall(keeper)
	_price(CHEAP)
	var cold := _stall(keeper)
	_gate("DM3", "asking for grain" in hot and cold != "" and not "asking for grain" in cold, "the stall says so where it is paid for, and only then", [hot, cold])

	_price(DEAR)
	var cost := int(v.session.surfaces.buy_price_for(slot, &"grain"))
	var said: String = ""
	l.from_dict(slot, st)
	v.session.surfaces.credit_goods(slot, &"grain", 1)
	said = l.done_words(slot, "errand")
	var full := _errand(st, 1)
	_gate("DM4", cost >= 40 and full == cost + COIN and "I asked, so I pay" in said, "grain brought in a dearth is paid for at what it cost", "cost %d, she paid %d: %s" % [cost, full, said])
	var other := _errand(st, 0)
	_gate("DM5", other == COIN and not "I asked, so I pay" in l.done_words(slot, "errand"), "something else bought: the errand's coin only", other)
	var aside := _errand(st, 1, true)
	_price(CHEAP)
	var aside_cheap := _errand(st, 1, true)
	_gate("DM6", aside == aside_cheap, "the road set aside pays for no grain", "%d in a dearth, %d when cheap" % [aside, aside_cheap])

	_price(DEAR)
	l.from_dict(slot, st)
	var step: Dictionary = LineT.step_def("errand")
	var at: Variant = step.get("dear_at_bp")
	step["dear_at_bp"] = 1000000
	var planted := _words()
	var live := int(LineT.step_def("errand").get("dear_at_bp", 0)) == 1000000
	step["dear_at_bp"] = at
	_gate("DM7", live and not _speaks(planted) and _speaks(_words()), "PLANTED FAULT: a dearth nobody speaks of is caught", planted)
	print("%d failed" % fails)
	quit(fails)

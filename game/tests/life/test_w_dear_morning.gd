extends SceneTree
## Cloud W (QA 2026-12-23: seed 1 opens in a dearth, grain 48 coppers of the newcomer's 150, and nobody says a word):
##   DM3  the stall's card says that grain is dear when it is, and not when it is cheap
## (Marta's errand for grain, whose words and pay DM1, 2 and 4 to 7 held, is no part of the first line since 31 December.)
##   godot --headless --path game --script res://tests/life/test_w_dear_morning.gd   (exit 0 = all pass)

const LJ := preload("res://tests/life/life_journey.gd")
const DEAR := 40000
const CHEAP := 2600

var v: LivingValley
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


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "w_dear", "old_empire", 11)
	v = j.v
	if not bool(j.ok):
		_gate("DM0", false, "New Journey boots the valley", j.get("error", ""))
		quit(1)
		return
	slot = v.local_slot
	var keeper := int(v.session.deeds.store.persons.keys()[0])
	_price(DEAR)
	var hot := _stall(keeper)
	_price(CHEAP)
	var cold := _stall(keeper)
	_gate("DM3", "asking for grain" in hot and cold != "" and not "asking for grain" in cold, "the stall says so where it is paid for, and only then", [hot, cold])

	print("%d failed" % fails)
	quit(fails)

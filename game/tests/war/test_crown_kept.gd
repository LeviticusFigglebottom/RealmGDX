extends SceneTree
## Cloud U: whoever takes up a crown arrives with it. The journey opens a few days before a holiday, and in the days between the choice
## and that day nobody rules for him: at seed 9 of The Old Empire a plot had the crown by then, and he arrived a noble. Such a journey
## opens at once (JourneyKnobs.holds_until_opening, MainMenu.launch_new_world).
##   CK1  the look ahead changes nothing in the world it is asked of
##   CK2  every crown of the seeds is its taker's on the day his journey opens (planted fault: without the look ahead one at least is lost)
##   CK3  what the look ahead says is what happens
## Run: godot --headless --path game --script res://tests/war/test_crown_kept.gd

const WW := preload("res://tests/war/war_worlds.gd")
const Knobs := preload("res://core/journey_knobs.gd")
const Start := preload("res://scenes/valley/journey_start.gd")
const SEEDS := [9, 1, 2, 6, 11]

var _fails := 0


func _ok(tag: String, good: bool, what: String, detail := "") -> void:
	_fails += 0 if good else 1
	print("%s [%s] %s  (%s)" % ["PASS" if good else "FAIL", tag, what, detail])


## Takes crown `r` as the wizard does.
static func _take(ch: Object, r: Dictionary) -> void:
	ch.call(&"player_join", 0, int(r.seat), int(r.ruler))
	ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 60)


static func _rules(ch: Object, r: Dictionary) -> bool:
	return (ch.call(&"get_realms") as Array).any(func(q: Dictionary) -> bool: return int(q.get("leader", 0)) == int(r.ruler) and bool(q.get("alive", false)))


func _init() -> void:
	var moved: Array = []
	var lost: Array = []
	var bare: Array = []
	var wrong: Array = []
	var n := 0
	for sd: int in SEEDS:
		for i in 3:
			var ch := WW.grow("", sd)
			var rows: Array = CrownPicker.pick(ch).rows
			if i >= rows.size():
				continue
			var r: Dictionary = rows[i]
			n += 1
			var who := "seed %d %s" % [sd, String(r.id)]
			_take(ch, r)
			var h := String(ch.call(&"state_hash"))
			var holds := Knobs.holds_until_opening(ch, int(r.seat), int(r.ruler), Start.DEFAULT_NEAR_HOLIDAY_DAYS, DataRoot.schema_path())
			if String(ch.call(&"state_hash")) != h:
				moved.append(who)
			var there := WW.open(ch, int(r.seat), not holds)
			if not _rules(there, r):
				lost.append(who)
			var other := WW.grow("", sd)                 # as it was: the days pass whatever they bring
			_take(other, r)
			var kept := _rules(WW.open(other, int(r.seat)), r)
			if not kept:
				bare.append(who)
			if kept != holds:
				wrong.append(who)
	_ok("CK1", moved.is_empty(), "the look ahead leaves the world as it is", str(moved))
	_ok("CK2", n >= 10 and lost.is_empty() and not bare.is_empty(), "%d crowns are their takers' on the day the journey opens (planted fault: without the look ahead some are lost)" % n, "lost %s, without it %s" % [str(lost), str(bare)])
	_ok("CK3", wrong.is_empty(), "the look ahead says what comes", str(wrong))
	print("crown_kept: %d of 3 fail" % _fails)
	quit(1 if _fails > 0 else 0)

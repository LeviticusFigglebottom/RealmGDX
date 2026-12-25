extends SceneTree
## QA AUDIT_10: a man who walks over a border has conquered nothing. RealmLawBook.check cries "X holds this town now, and brings its
## laws" whenever the realm of the town he stands in is another than an hour ago, and it does not ask whether he has gone elsewhere.
##   QL1  he goes from his town to a town of another realm: nothing is cried
##   QL2  and home again: nothing is cried
##   QL3  the control: the hour after, in the same town, nothing is cried either
##   QL4  the control: his own town truly given to another realm is cried (the book is told that an hour ago another held it)
## No scene, some seconds. Run: godot --headless --path game --script res://tests/qa/pt11/test_q11_law_on_the_road.gd
var bad := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	bad += int(not ok)
	print("%s %s %s" % ["PASS" if ok else "FAIL", id, what])


func _run() -> void:
	var s := ValleySession.new()
	if not bool(s.boot({"seed": 2, "jump_in_year": 2}).get("ok", false)):
		print("FAIL boot")
		quit(1)
		return
	var b := RealmLawBook.of(s)
	var home := int(s.active_settlement_id)
	b.check(b._now())
	var mine := b.home_realm()
	var away := 0
	for x: Dictionary in s.chronicle.call(&"get_settlements"):
		if int(x.get("owner", 0)) != mine and int(x.get("owner", 0)) != 0:
			away = int(x["id"])
			break
	var still := b.check(b._now() + 60)
	_ok("QL3", not bool(still.changed), "an hour later in his own town: %s" % str(still.get("text", "")).left(200))
	s.active_settlement_id = away
	b._cache_key = ""
	var out := b.check(b._now() + 120)
	_ok("QL1", not bool(out.changed), "in a town of another realm: %s" % str(out.get("text", "")).left(260))
	s.active_settlement_id = home
	b._cache_key = ""
	var back := b.check(b._now() + 180)
	_ok("QL2", not bool(back.changed), "home again: %s" % str(back.get("text", "")).left(260))
	b.check(b._now() + 240)
	b.cried["realm"] = -1
	var taken := b.check(b._now() + 300)
	_ok("QL4", bool(taken.changed) and String(taken.text).contains("holds this town now"), "his town in other hands: %s" % str(taken.get("text", "")).left(160))
	print("q11 law on the road: %d failed" % bad)
	quit(mini(bad, 1))

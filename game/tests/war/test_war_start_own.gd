extends SceneTree
## Cloud U: "A Land at War" begins in a war of his own realm (WarStart). Worlds as the menu grows them, seeds 1 to 10, no scene.
##   OW1  the town the journey begins in belongs to a realm whose own serjeant has a company to call out, in nine of ten worlds
##   OW2  planted: the largest town with any banner, as it was: most begin in a realm at peace beside a war
##   OW3  the same world gives the same town, and no more months go by than before
## Run: godot --headless --path game --script res://tests/war/test_war_start_own.gd

const WW := preload("res://tests/war/war_worlds.gd")
const SEEDS := 10

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s [%s] %s  (%s)" % ["PASS" if ok else "FAIL", id, what, detail])


## [town, months, whether its own realm calls]
func _begin(sd: int) -> Array:
	var w := WW.Watch.new()
	w.ch = WW.grow("shattered_provinces", sd, "war", false)
	var got := WarStart.seek(w)
	var sid := int(got["town"])
	var reader := WarStart.Reader.new()
	reader.session.chronicle = w.ch
	reader.session.active_settlement_id = sid
	var service := ValleyService.new()
	service.host = reader
	var own := sid != 0 and ValleyService.calls_to(service.banners()[0]) != ""
	service.free()
	reader.free()
	return [sid, int(got["months"]), own]


func _run() -> void:
	var own := 0
	var before := 0
	var other: Array = []
	for sd in range(1, SEEDS + 1):
		var now := _begin(sd)
		WarStart.planted_any = true
		var was := _begin(sd)
		WarStart.planted_any = false
		own += int(now[2])
		before += int(was[2])
		if now != _begin(sd) or int(now[1]) != int(was[1]):
			other.append([sd, now, was])
		print("  seed %d: town %d, after %d months, his own realm's war: %s; before: %s" % [sd, now[0], now[1], now[2], was[2]])
	_gate("OW1", own * 10 >= SEEDS * 9, "he begins in his own realm's war", "%d of %d" % [own, SEEDS])
	_gate("OW2", before * 2 < SEEDS, "planted: beside other people's", "%d of %d" % [before, SEEDS])
	_gate("OW3", other.is_empty(), "the same town each time, and as soon", str(other))
	print("%d/%d checks" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)

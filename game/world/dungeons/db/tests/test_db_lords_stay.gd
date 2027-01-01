extends SceneTree
## A journey already begun keeps its lords and its ways out: whoever lived in a place, and how one leaves it after him, is the same when the
## save is opened with newer rules (the lead, 1 January 2027: an update must not make another man of a lord in a journey already begun).
## lords_stay.json holds what the build of 1 January 2027 gives for WORLDS worlds in the countries 3 and 4, written with --write by that
## build. It is never written anew to make this green: a changed row here is a lord changed in somebody's journey.
##   ST1  country 3: every place has the lord, the ending and the way out it had     ST2  country 4: the same
##   ST3  planted: with the rule of the second lords asked of older journeys too, lords change and ST1's question says so
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lords_stay.gd [-- --write]

const KEPT := "res://world/dungeons/db/tests/lords_stay.json"
const DEAL := "res://world/dungeons/db/lord_deal.gd"
const WORLDS := [1, 2, 3, 5, 8, 13]

var fails := 0
var passes := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ((" -- " + more) if more != "" else ""))
	passes += int(c)
	fails += int(not c)


## site id -> "kind / lord / ending / way out" of one world.
static func told(world: int, country: int) -> Dictionary:
	var plan := RegionDesign.make_plan(world, [], 0, {})
	plan["country_rev"] = country
	var r := SiteDungeonRoster.from_region_plan(plan, DungeonRoster.resolve_knobs({}))
	var out := {}
	for id: String in r.plans_by_site_id:
		var p: Dictionary = r.plans_by_site_id[id]
		var m: Dictionary = p.get("mission", {})
		out[id] = "%s / %s / %s / %s" % [p.kind, DbBossBook.pick(p).get("id", "-"), (m.get("choice", {}) as Dictionary).get("ending", "-"), (m.get("way_out", {}) as Dictionary).get("type", "-")]
	return out


static func other(was: Dictionary, now: Dictionary, where: String) -> Array:
	var out: Array = []
	for id: String in was:
		if String(now.get(id, "gone")) != String(was[id]):
			out.append("%s %s: %s, was %s" % [where, id, now.get(id, "gone"), was[id]])
	return out


func _run() -> void:
	if OS.get_cmdline_user_args().has("--write"):
		var doc := {}
		for country in [3, 4]:
			for w: int in WORLDS:
				doc["%d/%d" % [country, w]] = told(w, country)
		var f := FileAccess.open(KEPT, FileAccess.WRITE)
		f.store_string(JSON.stringify(doc, "\t", true) + "\n")
		f.close()
		print("SUMMARY: written, %d worlds" % doc.size())
		quit(0)
		return
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KEPT))
	for country in [3, 4]:
		var changed: Array = []
		var n := 0
		for w: int in WORLDS:
			var was: Dictionary = kept["%d/%d" % [country, w]]
			n += was.size()
			changed += other(was, told(w, country), "world %d" % w)
		_ok(n > 0 and changed.is_empty(), "ST%d country %d: %d places keep their lord, his other ending and the way out" % [country - 2, country, n], "%d changed: %s" % [changed.size(), str(changed.slice(0, 4))] if not changed.is_empty() else "")
	var deal: GDScript = load(DEAL)
	deal.set("planted_older", true)
	var caught: Array = []
	for w: int in WORLDS.slice(0, 3):
		caught += other(kept["3/%d" % w], told(w, 3), "world %d" % w)
	deal.set("planted_older", false)
	_ok(not caught.is_empty(), "ST3 planted: the second lords asked of an older journey are noticed, %d places" % caught.size(), str(caught.slice(0, 2)))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)

extends SceneTree
## Cloud MQ, SA: every place a great story meets the player (data/stories/stories.json "anchors") can be walked to from
## the green, in the town and country as they are built today. Held W only (story_play_lib.gd): the streets the residents
## take, and round what he bumps into. The town is built anew by other lanes; a meeting left inside a wall is a line nobody can play.
##   SA1  each anchor: he comes within a talk's reach (ValleyStories.REACH_M)
##   SA2  no anchor stands inside a house or a stall
##   SA3  planted: a spot in the middle of the Flagon's walls is not reached, and SA2 sees it
##   godot --headless --path game --script res://tests/stories/test_story_anchor_reach.gd [-- terraces,mill]   (exit = failures)
const SP := preload("res://tests/stories/story_play_lib.gd")

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + str(detail).left(900) + "]") if str(detail) != "" else ""])


func _run() -> void:
	var p := SP.new(self, "reach")
	if not await p.boot(11):
		_gate("SA0", false, "New Journey reaches the valley")
		quit(1)
		return
	await p.idle(2.0)
	var args := OS.get_cmdline_user_args()
	var only: PackedStringArray = args[0].split(",") if not args.is_empty() else PackedStringArray()
	var nav: TownNav = p.v.ai_director.residents.nav
	var short: Array = []
	var walled: Array = []
	var n := 0
	# The village out in the country last: the walker of this test knows the town's streets, and no road back from out there.
	var all: Array = StoryEngine.anchors().keys().filter(func(k: String) -> bool: return not StoryEngine.anchors()[k].has("village"))
	all.append_array(StoryEngine.anchors().keys().filter(func(k: String) -> bool: return StoryEngine.anchors()[k].has("village")))
	for a: String in all:
		if not only.is_empty() and not (a in only):
			continue
		n += 1
		await p.go(SP.GREEN, 3.0)
		var at := ValleyStories.anchor_pos(a)
		var t0 := Time.get_ticks_msec()
		var left := await p.go(at, 2.0)
		var row := "%s (%d,%d): %.1f m short at (%.1f,%.1f), %.0f s" % [a, roundi(at.x), roundi(at.z), left, p.pos().x, p.pos().z, (Time.get_ticks_msec() - t0) / 1000.0]
		print("  REACH " + row)
		if left > ValleyStories.REACH_M:
			short.append(row)
		if nav.box_index_at(Vector2(at.x, at.z), 0.1) >= 0:
			walled.append(row)
	_gate("SA1", n > 0 and short.is_empty(), "%d places, each walked to from the green" % n, short)
	_gate("SA2", walled.is_empty(), "none of them stands in a house or a stall", walled)
	var hall: Vector3 = FlagonDoor.of(p.v).entry()["room_center"]
	_gate("SA3", nav.box_index_at(Vector2(hall.x, hall.z), 0.1) >= 0 or await p.walk_keys(hall, 1.0, 8.0) > 1.0, "planted: the middle of the Flagon is told from an open place")
	print("STORY ANCHOR REACH: %d checks, %d failed" % [checks, fails])
	quit(fails)

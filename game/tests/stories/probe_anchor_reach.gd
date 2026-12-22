extends SceneTree
## Measures, does not judge: from the green to every anchor of the stories on foot (held W, story_play_lib.gd), and back.
## Prints how far short he stops, where, and how long it took.
##   godot --headless --path game --script res://tests/stories/probe_anchor_reach.gd [-- terraces,mill]
const SP := preload("res://tests/stories/story_play_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var p := SP.new(self, "reach")
	if not await p.boot(11):
		quit(1)
		return
	var only: PackedStringArray = OS.get_cmdline_user_args()[0].split(",") if not OS.get_cmdline_user_args().is_empty() else PackedStringArray()
	for a: String in StoryEngine.anchors().keys():
		if not only.is_empty() and not (a in only):
			continue
		await p.go(SP.GREEN, 3.0)
		var from := p.pos()
		var at := ValleyStories.anchor_pos(a)
		var t0 := Time.get_ticks_msec()
		var nav: TownNav = p.v.ai_director.residents.nav
		var in_house := nav.box_index_at(Vector2(at.x, at.z), 0.3)
		var left := await p.go(at, 2.2)
		print("REACH %s at (%d,%d) from (%d,%d): %.1f m short at (%.1f,%.1f,%.1f); %.0f s%s" % [a, roundi(at.x), roundi(at.z), roundi(from.x), roundi(from.z),
			left, p.pos().x, p.pos().y, p.pos().z, (Time.get_ticks_msec() - t0) / 1000.0, "; it stands in a house or a stall" if in_house >= 0 else ""])
	quit(0)

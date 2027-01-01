extends SceneTree
## What a New Journey of this preset and seed has to play: who rules, which great lines may come, and what goes on in each village. Not a
## test: it prints one line and ends.
##   godot --headless --path game --script res://tests/stories/probe_world.gd -- preset=dark_age seed=5

const HL := preload("res://tests/hamlets/hamlet_play_lib.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var o := {"preset": "dark_age", "seed": "5"}
	for a: String in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var p: Object = HL.new(self, "world_%s_%s" % [o.preset, o.seed])
	if await p.boot(int(o.seed), "", KEY_1, true, String(o.preset)):
		var snap := ValleyStories.snapshot(p.v.session)
		var may: Array = StoryEngine.line_ids().filter(func(l: String) -> bool: return StoryEngine.requires_met(snap, StoryEngine.line(l)))
		var vill: Array = []
		for r: Dictionary in p.recs():
			vill.append("%s %s: %s" % [r["hamlet_id"], r["name"], HamletBook.matter_for(r, p.v.session.world_seed).get("id", "-")])
		print("WORLD %s %s: %s, %s, day %s; may come: %s; villages: %s" % [o.preset, o.seed, StoryCast.realm_row(snap, int(snap["realm"])).get("name", "none"),
			StoryCast.realm_row(snap, int(snap["realm"])).get("government", "?"), snap["day"], ", ".join(may), "; ".join(vill)])
	quit()

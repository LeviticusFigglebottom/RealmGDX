extends SceneTree
## Cloud U, a finder and no test: the town each seed of "A Land at War" begins in, its people and its realm's war. No scene.
##   godot --headless --path game --script res://tests/war/px_war_towns.gd -- from=1 to=20

const WW := preload("res://tests/war/war_worlds.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var from := 1
	var to := 10
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("from="):
			from = int(a.trim_prefix("from="))
		elif a.begins_with("to="):
			to = int(a.trim_prefix("to="))
	for sd in range(from, to + 1):
		var w := WW.Watch.new()
		w.ch = WW.grow("shattered_provinces", sd, "war", false)
		var got := WarStart.seek(w)
		for t: Dictionary in w.ch.call(&"get_settlements"):
			if int(t.get("id", 0)) == int(got["town"]):
				print("TOWN seed %d: %s, %d people, after %d months" % [sd, t.get("name", "?"), int(t.population), int(got["months"])])
	quit(0)

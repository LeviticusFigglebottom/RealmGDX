extends SceneTree
## How often, and how soon, an envoy comes to the ruler a newcomer serves (EnvoyBearer), by preset and seed; no scene.
##   BP_PRESETS=free_cities BP_SEEDS=1,2 BP_DAYS=720 godot --headless --path game --script res://tests/war/probe_bearer.gd
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var ps := OS.get_environment("BP_PRESETS")
	for p: String in (ps.split(",") if ps != "" else PackedStringArray(["old_empire", "shattered_provinces", "free_cities", "dark_age", "frontier_colonies"])):
		for sd: String in (OS.get_environment("BP_SEEDS") if OS.get_environment("BP_SEEDS") != "" else "1,2,3").split(","):
			var s := ValleySession.new()
			s.boot({"preset": p, "seed": int(sd), "jump_in_year": 2, "player_slots": [0], "config_overrides": {"politics.model": "living", "economy.model": "living"}})
			var ch: Object = s.chronicle
			var me := s.directive_desk().person_of(0)
			var mine := {}
			for r: Dictionary in ch.call(&"get_realms"):
				if int(r.id) == int((ch.call(&"directive_check", me, 1, 0) as Dictionary).get("faction", 0)):
					mine = r
			var came: Array = []
			var last := ""
			for d in int(OS.get_environment("BP_DAYS") if OS.get_environment("BP_DAYS") != "" else "1080"):
				ch.call(&"advance_days", 1)
				var k := EnvoyBearer.waiting(s, 0)
				if not k.is_empty() and String(k.key) != last:
					last = k.key
					came.append([d, int(k.coin), "pays" if bool(k.pays) else "no"])
			print("BP ", p, " ", sd, " living=", ch.call(&"is_living"), " realm=", mine.get("name", "?"), " towns=", mine.get("settlements", "?"), " leader=", mine.get("leader", 0), " came ", came)
	quit(0)

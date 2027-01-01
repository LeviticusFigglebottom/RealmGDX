extends SceneTree
## A rider goes along smoothly, on every frame that is DRAWN (the owner, 31 December: "the character constantly snaps up and down
## as it rides"). At 60 and at 144 frames a second, at each gait, over the flat, a slope, a road's steps, a humped bridge and rough
## ground: the heights of his hips and of the lens behind him, between two ticks as TickSmooth and the skins blend them.
##   RIDE   his hips: their sharpest start and stop, and how much of it there is all along
##   LENS   the lens behind him: the same
##   POST   at the trot he rises and sits in one wave: no faster than a man rises
##   SEAT   his hips are never in the saddle nor thrown out of it
##   EYE    in first person his eye goes up and down less than his hips
##   PLANT  as it was (plant=post his rise, plant=ground the ground's steps, plant=back her back, plant=all): must be red;
##          the suite does it itself at the end, over the flat and the steps
##   godot --headless --path game --script res://mounts/tests/test_ride_smooth.gd [-- fps=60,144 out=<dir> plant=all]
## Each rate is a run of its own (`--fixed-fps`, as test_walk_smooth). `out`: a CSV a ride, for tools/motion/ride_read.py.

const STAGE := "res://mounts/tests/ride_smooth_stage.gd"
const GAITS := 4
const GROUNDS := 5
## [sharpest, all along] m/s2 of his hips and of the lens. Thrown up at 9.8 one leaves the saddle.
const HIPS := Vector2(30.0, 11.0)
const LENS := Vector2(9.0, 3.0)      # (his eye rides on it)

var _passed := 0
var _failed := 0


## The rates of this suite; test_ride_smooth_144 asks for its own and does the planted faults.
func _rates() -> String:
	return "60"


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, cond: bool, what: String) -> void:
	_passed += 1 if cond else 0
	_failed += 0 if cond else 1
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", gate, what])


func _run() -> void:
	var fps := _rates()
	var out := ""
	var plant := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("fps="):
			fps = a.substr(4)
		elif a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("plant="):
			plant = a.substr(6)
	print("== test_ride_smooth ==")
	for r: String in fps.split(","):
		var said: Array = []
		OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", r, "--script", STAGE, "--", "out=" + out, "plant=" + plant], said, true)
		var rows := 0
		for l: String in String(said[0]).split("\n"):
			if l.begins_with("ROW "):
				rows += 1
				_judge(r, JSON.parse_string(l.substr(4)) as Dictionary)
			elif l.contains("SCRIPT ERROR") or l.contains("Parse Error") or l.begins_with("   at: ") and l.contains("res://"):
				_ok("RUN", false, l.strip_edges())
		_ok("RUN", rows == GROUNDS * GAITS + 1, "%s frames a second: %d rides came back" % [r, rows])
	if plant == "" and "144" in fps:
		for how: String in ["post", "back", "ground"]:
			var said: Array = []
			OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "144", "--script", STAGE, "--", "short", "plant=" + how], said, true)
			var red := {}
			for l: String in String(said[0]).split("\n"):
				if l.begins_with("ROW "):
					var row: Dictionary = JSON.parse_string(l.substr(4))
					if row.hip_a >= HIPS.x or row.hip_rms >= HIPS.y:
						red["%s %s" % [row.ground, row.gait]] = "%.0f" % row.hip_a
			# (at the gallop he neither rises nor does her back jolt: there it was the ground's steps)
			for must: String in {"post": ["flat trot"], "back": ["flat trot"], "ground": ["steps walk", "steps gallop"]}[how]:
				_ok("PLANT", red.has(must), "as it was (%s), %s: his hips are over the limit at %s" % [how, must, red])
	print("== test_ride_smooth: %d passed, %d failed ==" % [_passed, _failed])
	quit(mini(_failed, 100))


func _judge(rate: String, r: Dictionary) -> void:
	var who := "%s a second, %s, %s" % [rate, r.ground, r.gait]
	if r.ground == "eye":
		_ok("EYE", r.eye < r.hips * 0.6, "%s: his eye goes %.1f cm up and down, his hips %.1f" % [who, r.eye, r.hips])
		return
	_ok("RIDE", r.hip_a < HIPS.x and r.hip_rms < HIPS.y, "%s (%.1f m/s): his hips %.1f m/s2 at the sharpest, %.1f all along, %.1f cm up and down" % [who, r.speed, r.hip_a, r.hip_rms, r.hips])
	_ok("LENS", r.lens_a < LENS.x and r.lens_rms < LENS.y, "%s: the lens %.1f m/s2, %.1f, %.1f cm" % [who, r.lens_a, r.lens_rms, r.lens])
	_ok("SEAT", r.gap_lo > 0.04 and r.gap_hi < 0.36, "%s: his hips %.3f to %.3f m over the saddle" % [who, r.gap_lo, r.gap_hi])
	if r.gait == "trot":
		_ok("POST", r.rise_v < 0.95, "%s: he rises at %.2f m/s at most" % [who, r.rise_v])

extends SceneTree
## Cloud U: "A Land at War" says war in its first minutes, in a small town as well (the lead's order of 25 December). From New
## Journey by the buttons; he stands and walks about the square, nothing is pressed.
##   FM1  he reads of the war where he stands: by a notice, by the goal line, or both, within the first minutes
##   FM2  he can see it: somebody driven from home, a serjeant's banner, a host, or the levy's list on the board
##   FM3  it does not all come at once: what is told in any one minute can be read in it
##   FM5  the goal line says what he can do about it: it names the serjeant; planted: the words as they were, with this world's names,
##        lost him where the line is full
##   FM4  control: in the open world, where the war is not his, no goal line calls him to it. (Seed 11 is itself at war, so refugee and
##        serjeant stand there too: U's note in STATUS_U on 02d743e6b3.)
## Run: godot --headless --path game --script res://tests/war/test_war_first_minutes.gd -- seed=2

const QP := preload("res://tests/qa/qa_play_common.gd")
const WAR := ["war", "levy", "serjeant", "siege", "besieg", "host", "drum", "muster", "refugee", "fled", "banner", "marched"]
const READS_CPS := 25.0               # letters a second a quick reader takes in while he also looks round
const MINUTE := 60.0
const LONG_S := 100.0

var checks := 0
var fails := 0
var v: LivingValley = null
var p: QP = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s [%s] %s  (%s)" % ["PASS" if ok else "FAIL", id, what, detail])


static func says_war(line: String) -> bool:
	var l := " " + line.to_lower().replace(",", " ").replace(".", " ") + " "
	return WAR.any(func(w: String) -> bool: return l.contains(" " + w))


## Stands and walks for LONG_S of the game's own time. {told: [[s, line]], goals: [], seen: {what: detail}}
func _look() -> Dictionary:
	var out := {"told": [], "goals": [], "seen": {}}
	var t := 0.0
	var leg := 0
	while t < LONG_S:
		var a := TAU * leg / 6.0
		leg += 1
		if not v._is_any_modal_open():
			await p.run_to(Vector3(2.0 + 9.0 * sin(a), 0.0, -11.0 + 6.0 * cos(a)))
		for _i in 180:
			await physics_frame
			t += 1.0 / Engine.physics_ticks_per_second
			if _i % 15 == 0:
				for l: Variant in p.new_toasts():
					out.told.append([snappedf(t, 0.1), String(l)])
				var g: String = v.hud.goal_text()
				if g != "" and not out.goals.has(g):
					out.goals.append(g)
	var rc := RealmCollectors.of(v.session)
	for w: Dictionary in rc.walkers():
		if String(w.get("role", "")) == "refugee":
			out.seen["refugee"] = String(w.get("name", ""))
	var sv := ValleyService.of(v)
	if sv != null:
		for b: Dictionary in sv.banners():
			if ValleyService.calls_to(b) != "":
				out.seen["serjeant"] = ValleyService.calls_to(b)
	for pr: Dictionary in v.session.quest_board.proclamations:
		if says_war(String(pr.get("title", "")) + " " + String(pr.get("text", ""))):
			out.seen["board"] = String(pr.get("text", "")).left(160)
	return out


func _play(way: String, sd: int) -> Dictionary:
	p = QP.new(self, "u_first_" + way)
	var b: Dictionary = await p.boot(way, sd)
	v = p.v
	if not bool(b.get("ok", false)) or v == null:
		return {}
	v.enable_autosave = false
	var town := v.session.settlement_name(v.session.active_settlement_id)
	var people := 0
	for t: Dictionary in v.session.chronicle.call(&"get_settlements"):
		if int(t.get("id", 0)) == v.session.active_settlement_id:
			people = int(t.population)
	var got := await _look()
	got["serjeant"] = ValleyService.of(v).serjeant_name()
	print("== %s, seed %d: %s, %d people, %s" % [way, sd, town, people, p.clock()])
	for l: Array in got.told:
		print("   %5.1f s  %s%s" % [l[0], "[war] " if says_war(l[1]) else "", l[1]])
	print("   goals: %s\n   seen: %s" % [got.goals, got.seen])
	p.launcher.queue_free()
	await create_timer(0.3).timeout
	return got


func _run() -> void:
	var sd := 2
	var peace := true
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			sd = int(a.trim_prefix("seed="))
		elif a == "war-only":
			peace = false
	var g := await _play("war", sd)
	if g.is_empty():
		_gate("FM0", false, "the journey begins")
	else:
		var words: Array = (g.told as Array).filter(func(l: Array) -> bool: return says_war(l[1]))
		var goals: Array = (g.goals as Array).filter(says_war)
		_gate("FM1", not words.is_empty() or not goals.is_empty(), "he reads of the war", "%d of %d notices, %d of %d goal lines" % [words.size(), g.told.size(), goals.size(), g.goals.size()])
		_gate("FM2", not (g.seen as Dictionary).is_empty(), "he can see it", str((g.seen as Dictionary).keys()))
		var first: String = goals[0] if not goals.is_empty() else ""
		var old := "Belilgard is at war with Torilwick. Serjeant Maximilian Winterbourne, by the training yard, signs men on."
		_gate("FM5", first.contains(String(g.serjeant)) and first.contains("signs men on for the war with") and not ValleyFirstHour.whole(old, 96).contains("signs men on"), "and what he can do about it", first)
		var worst := 0
		for l: Array in g.told:
			var n := 0
			for m: Array in g.told:
				if float(m[0]) >= float(l[0]) and float(m[0]) < float(l[0]) + MINUTE:
					n += String(m[1]).length()
			worst = maxi(worst, n)
		_gate("FM3", worst <= int(READS_CPS * MINUTE), "what is told in a minute can be read in it", "%d letters in the fullest minute" % worst)
	if peace:
		var q := await _play("sandbox", 11)
		var says: Array = (q.get("goals", []) as Array).filter(says_war)
		_gate("FM4", not q.is_empty() and says.is_empty(), "control: in the open world no goal line calls him to war", "%s, %s" % [says, q.get("seen", {})])
	print("war_first_minutes: %d/%d checks pass" % [checks - fails, checks])
	quit(1 if fails > 0 or checks == 0 else 0)

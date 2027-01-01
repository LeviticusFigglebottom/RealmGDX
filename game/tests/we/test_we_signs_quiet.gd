extends SceneTree
## Cloud WE: the weather does not talk without end (QA, AUDIT_14 row 11: of 86 notices on a newcomer's road 41 were weather, one of them four times).
##   SG1  the rules: a danger is told each time it comes, one roof a turn of the weather, all else once a day; what only paints the weather is
##        a picture, what asks something of him is none
##   SG2  by keys, `play` minutes on foot from village to village on seed 2 with the weather as it falls: nothing of the sky's is said twice in a day but
##        a danger or a roof, and pictures stand 4 minutes apart. It prints how many of all notices were the sky's
##   SG1p planted: with every sign once a turn of the weather, as it was, the same two days of signs hold more than twice as many
## godot --headless --fixed-fps 60 --path game --script res://tests/we/test_we_signs_quiet.gd -- [play=6] [chatty=1: as it was, for the count]

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")
var checks := 0
var fails := 0
var p: Variant = null
var v: LivingValley = null
var play := 6.0
var chatty := false


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(900)])


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("play="):
			play = float(a.get_slice("=", 1))
		chatty = chatty or a == "chatty=1"
	_rules()
	p = QP.new(self, "we_signs_quiet")
	var ok: bool = await p.boot(false, "old_empire", 2, {})
	v = p.v if ok else null
	if v == null or v.world == null or v.world.region == null:
		_gate("SG0", false, "New Journey boots with the country on")
	else:
		_two_days()
		await _walk()
	print("SIGNS QUIET: %d checks, %d failed" % [checks, fails])
	await p.finish()
	quit(1 if fails > 0 else 0)


func _rules() -> void:
	var O := ValleyOpenSky
	_gate("SG1", O.told_as("coming:rain", 7, 1) == ["coming:rain", 1] and O.told_as("coming:storm", 7, 1) == ["coming:storm", 7] and O.told_as("roof:mill_3", 7, 1) == ["roof", 7]
		and O.told_as("road:mud:fen", 7, 1) == ["road:mud:fen", 1] and O.is_picture("coming:rain") and O.is_picture("ahead:fog") and O.is_picture("gale") and O.is_picture("front:rain") and not O.is_picture("front:storm")
		and not O.is_picture("coming:blizzard") and not O.is_picture("coming:sleet") and not O.is_picture("road:mud:fen") and not O.is_picture("roof") and not O.is_picture("land:fen")
		and not O.is_picture("heat_heavy"), "what counts as told, and what only paints the weather")


## Two days of a changeable sky, a sign offered every 30 s of play, straight to the gate all signs go through: how many are told.
func _two_days() -> void:
	var sky := ValleyOpenSky.new()
	sky.planted_over = true                                   # nobody else speaks here
	var count := func(as_was: bool) -> int:
		ValleyOpenSky.planted_chatty = as_was
		sky._told.clear()
		sky._picture_at = -INF
		var n := 0
		for i in 120:                                         # 60 minutes of play, two days
			sky._play = i * 30.0
			sky._quiet = 0.0
			var turn := i / 15
			var key: String = ["coming:rain", "ahead:fog", "ahead:rain", "roof:a", "roof:b", "road:mud:fen", "coming:clear"][i % 7]
			n += int(sky._sign(self._quiet_host(), key, turn, "x"))
		ValleyOpenSky.planted_chatty = false
		return n
	var now: int = count.call(false)
	var was: int = count.call(true)
	_gate("SG1p", now > 3 and was > now * 2, "planted: as it was, twice as much and more is said of the same sky", "%d now, %d then" % [now, was])


## The valley itself has a hud that would show the "x": somebody with none.
var _host: Node = null
func _quiet_host() -> Node:
	return v


## Along the country's roads from village to village, until the time is up.
func _walk() -> void:
	ValleyOpenSky.planted_chatty = chatty
	var a := v.player_actor
	var sky := ValleyOpenSky.of(v)
	var rl := ValleyLife.of(v).provider("roadlife") as RoadLife
	var net := rl.net()
	var nodes: Array = []
	for sid: int in net["sids"]:
		nodes.append(String(net["sids"][sid]))
	nodes.sort()
	var pts := PackedVector2Array()
	var at_node: String = nodes[0]
	for k in range(1, nodes.size() * 3):
		var to: String = nodes[k % nodes.size()]
		var way := RoadRoutes.way(net, at_node, to) if to != at_node else []
		if way.is_empty():
			continue
		at_node = to
		for leg: Dictionary in way:
			var q: PackedVector2Array = (rl.roads(v)[leg["road"]]["pts"] as PackedVector2Array).duplicate()
			if not bool(leg["fwd"]):
				q.reverse()
			pts.append_array(q)
	LJ.stand(v, Vector3(pts[0].x, 0, pts[0].y))                 # HARNESS: set down at the first place
	await p.frames(30)
	await p.set_down()
	var all: Array[String] = []
	var skies: Array = []                                       # [play second, day, words]
	var hook := v.hud.shown_hook
	var n := 0
	v.hud.shown_hook = func(t: String) -> void:
		all.append(t)
		if hook.is_valid():
			hook.call(t)
	sky.said.clear()
	var seen := 0
	var k := 1
	var stuck := 0
	var last := a.global_position
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	while k < pts.size() and n < int(play * 3600.0):
		if Vector2(a.global_position.x, a.global_position.z).distance_to(pts[k]) < 4.0:
			k += 1
			continue
		v.player_ctrl.cam_yaw = atan2(-(pts[k].x - a.global_position.x), -(pts[k].y - a.global_position.z))
		await physics_frame
		n += 1
		if sky.said.size() < seen:
			seen = 0
		while seen < sky.said.size():
			skies.append([roundi(n / 60.0), ValleyOrientation.visible_minute(v) / 1440, sky.said[seen]])
			seen += 1
		if sky.said.size() >= 40:
			sky.said.clear()
			seen = 0
		if v._is_any_modal_open():
			Input.action_release(&"move_forward")
			var ids := LJ.card_ids(v)
			if ids.is_empty():
				await p.close_all()
			else:
				LJ.press_card(v, ids[-1])
				await p.frames(4)
			Input.action_press(&"move_forward")
		stuck = stuck + 1 if a.global_position.distance_to(last) < 0.01 else 0
		last = a.global_position
		if stuck > 240:                                          # HARNESS: he is caught by something
			stuck = 0
			k = mini(k + 2, pts.size() - 1)
			v.world.teleport_player(a, Vector3(pts[k].x, v.world.ground_y_at(pts[k].x, pts[k].y) + 0.1, pts[k].y))
		if a.is_down():
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	ValleyOpenSky.planted_chatty = false
	var once := {}
	var twice: Array = []
	var rows := {}
	for part: String in ["coming", "ahead"]:
		for st: String in ValleyOpenSky._row(part):
			rows[String(ValleyOpenSky._row(part)[st]).get_slice("{", 0).left(22)] = "%s:%s" % [part, st]
	var pictures: Array = []
	for row: Array in skies:
		var head := ""
		var long := 4                                            # "The {0} ahead" begins like half of all sentences
		for h: String in rows:
			if h.length() > long and String(row[2]).begins_with(h):
				head = rows[h]
				long = h.length()
		if head != "" and ValleyOpenSky.is_picture(head):
			pictures.append(row[0])
			if once.has("%s %d" % [head, row[1]]):
				twice.append(row)
			once["%s %d" % [head, row[1]]] = true
	var close := range(1, pictures.size()).filter(func(i: int) -> bool: return int(pictures[i]) - int(pictures[i - 1]) < int(ValleyOpenSky.PICTURE_S) - 2)
	var said := skies.map(func(row: Array) -> String: return row[2])
	for t: String in all:
		if not t in said:
			print("  another's: ", t.replace("\n", " / "))
	for row: Array in skies:
		print("  %4d s, day %d: %s" % row)
	print("COUNT chatty=%s: %d notices in %.1f minutes, %d of them the sky's, %d only pictures" % [chatty, all.size(), n / 3600.0, skies.size(), pictures.size()])
	if not chatty:
		_gate("SG2", n > int(play * 1800.0) and twice.is_empty() and close.is_empty(), "nothing painted twice in a day, nor two within four minutes", "%s %s" % [twice, pictures])
		var named := {}
		for row: Array in skies:
			for st: String in ValleyOpenSky._row("sky"):
				if String(row[2]).ends_with(". " + String(ValleyOpenSky._row("sky")[st])):
					named["%s %d" % [st, row[1]]] = int(named.get("%s %d" % [st, row[1]], 0)) + 1
		_gate("SG3", not named.is_empty() and named.values().max() == 1, "each kind of sky is named with a land once a day", named)

extends SceneTree
## What he chooses by looking, he chooses by the lens, as the prompt does, also when his body stands the other way: whose purse, which
## bench, where the carried piece goes. Words and act are for the same one.
##   LC1  crouched behind Harl with another before his body: the words offer Harl's purse beside "Talk to Harl", the key opens Harl's
##   LC2  another steps nearer as he presses: still Harl's; and while the card is open that one does not make Harl "walk on"
##   LC3  between two benches: the one he looks at
##   LC4  the carried piece goes where he looks
##   LC5  planted: by his body, as before: the other purse, the other bench, the other side
##   godot --headless --path game --script res://tests/people_p4/test_look_choices.gd

const LC := preload("res://tests/life/life_country.gd")

var _passed := 0
var _failed := 0
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String, detail: Variant = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", gid, what, str(detail).left(500)])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _press(act: StringName) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = act
		ev.pressed = down
		v.get_viewport().push_input(ev)


## The lens along `look`, his body the other way.
func _apart(look: Vector3) -> void:
	v.player_ctrl.cam_yaw = atan2(look.x, look.z) + PI
	v.player_actor.face_yaw = atan2(-look.x, -look.z)


func _run() -> void:
	LC.LJ.FD.rooms = RoomsSwitch.NEW_JOURNEYS            # the rooms a player has, not the shared drivers' old ones
	var c: RefCounted = LC.new()
	if not await c.boot_seed(self, "look_choices", 1, {}):
		_ok("LC1", false, "setup: a journey")
	v = c.v
	v.player_ctrl.set_view(&"tp")
	FlagonDoor.one_verb = true
	await c.pass_to_hour(11.0)
	await _frames(10)
	await _purse()
	await _bench()
	_piece()
	print("LOOK CHOICES: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _passed + _failed, _failed])
	await c.end("LOOK CHOICES")
	quit(1 if _failed > 0 else 0)


func _purse() -> void:
	var a := v.player_actor
	var can := ValleyTalk.of(v)._candidates().map(func(x: Dictionary) -> String: return String(x["key"]))
	var two := ValleyTalk.of(v)._residents().agents.filter(func(g: ValleyResidents.Agent) -> bool: return can.has(g.key) and g.age != "child" and v.session.deeds.person_by_key(StringName(g.key)) != 0).slice(0, 2)
	if two.size() < 2:
		_ok("LC1", false, "setup: two people", two.size())
		return
	var her: ValleyResidents.Agent = two[0]
	var other: ValleyResidents.Agent = two[1]
	var nm := String(v.session.deeds.store.first_name(v.session.deeds.person_by_key(StringName(her.key))))
	var look := Vector3.ZERO
	var words := ""
	a.crouched = true
	for k in 8:
		look = Vector3(sin(TAU * k / 8.0), 0.0, cos(TAU * k / 8.0))
		her.pos = a.global_position + look * 1.4
		her.yaw = atan2(look.x, look.z)
		other.pos = a.global_position - look * 0.8
		other.yaw = atan2(-look.x, -look.z)
		_apart(look)
		words = v.interact_prompt()
		if words.count(nm) == 2:
			break
	var m := ValleyThiefLife.mark(v)
	_ok("LC1", words.count(nm) == 2 and m.get("agent") == her and bool(m["ok"]), "the words name her twice, and it is her pocket", [words, nm])
	v.last_interact_target = {}
	KeyChoice.planted_body = true
	var old := ValleyThiefLife.mark(v)
	KeyChoice.planted_body = false
	var new := ValleyThiefLife.mark(v)
	_ok("LC5", old.get("agent") == other and new.get("agent") == her, "planted: by his body it is the other's purse", [old.get("pid"), new.get("pid")])
	v.interact_prompt()
	other.pos = a.global_position + look * 0.7
	other.yaw = her.yaw
	a.crouched = true
	_press(&"steal")
	var card := _words(v.hud_orchestrator)
	_ok("LC2", card.contains(nm), "another steps between as he presses: her pockets all the same", card.left(200))
	var th := ValleyThiefLife.mark(v, her.key)
	_ok("LC2", th.get("agent") == her, "while the card is open she has not walked on", th.get("why", ""))
	a.crouched = false
	await _frames(30)
	_press(&"ui_cancel")
	await _frames(4)


func _words(n: Node) -> String:
	var out := ""
	for x: Node in n.find_children("*", "", true, false):
		if x is Label and (x as Label).is_visible_in_tree():
			out += (x as Label).text + " | "
		elif x is RichTextLabel and (x as RichTextLabel).is_visible_in_tree():
			out += (x as RichTextLabel).get_parsed_text() + " | "
	return out


func _bench() -> void:
	var a := v.player_actor
	var seats: Dictionary = v.ai_director.residents.places.seats
	var ids := seats.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var p: Vector2 = seats[ids[i]]["pos"]
			var q: Vector2 = seats[ids[j]]["pos"]
			if p.distance_to(q) < 0.8 or p.distance_to(q) > 2.0:
				continue
			for off: float in [0.0, 0.5, -0.5, 0.8, -0.8]:
				var at := (p + q) * 0.5 + (q - p).normalized().orthogonal() * off
				v.world.teleport_player(a, Vector3(at.x, v.ai_director.residents.places.ground_y(at) + 0.05, at.y))
				await _frames(6)
				var got := []
				for to: Vector2 in [p, q]:
					var d := (to - Vector2(a.global_position.x, a.global_position.z)).normalized()
					_apart(Vector3(d.x, 0.0, d.y))
					got.append(String(ValleySeats.near(v).get("id", "")))
					KeyChoice.planted_body = true
					got.append(String(ValleySeats.near(v).get("id", "")))
					KeyChoice.planted_body = false
				if got.has("") or got[0] == got[2]:
					continue
				_ok("LC3", got[0] == String(ids[i]) and got[2] == String(ids[j]), "between two benches: the one he looks at", got)
				_ok("LC5", got[1] != got[0] or got[3] != got[2], "planted: by his body, not the one he looks at", got)
				return
	_ok("LC3", false, "setup: two free benches near each other", ids.size())


func _piece() -> void:
	var a := v.player_actor
	var room := ValleyHouseRoom.new()
	var f := {"door": a.global_position + Vector3(0.0, 0.0, 4.0), "out": Vector3(0.0, 0.0, 1.0), "side": Vector3(-1.0, 0.0, 0.0), "w": 6.0, "d": 9.0,
		"centre": Vector2(a.global_position.x, a.global_position.z - 0.5), "half": Vector2(3.0, 4.5), "looks": []}
	var spots := []
	for planted: bool in [false, true]:
		KeyChoice.planted_body = planted
		_apart(Vector3(0.0, 0.0, -1.0))
		spots.append((room.spot(v, f, "bed").get("at", Vector3i.ZERO) as Vector3i).z)
	KeyChoice.planted_body = false
	_ok("LC4", spots[0] > 400, "the piece stands before his eyes, inward", spots)
	_ok("LC5", spots[1] < 400, "planted: behind him, before his body", spots)

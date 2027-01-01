extends SceneTree
## A talk that a story owns while it runs (TalkScenes, TalkFirst), on the pattern scene data/quests/talks/example.json.
##   TS1  the files: every scene in the folder is sound; planted: seven deciding rows, no way on, a row to nowhere, a service with
##        no done_when, `after` a row that is not there, are each named
##   TS2  rows: conditions, after, once and gone, at most six, and the row that ends it never waits as the seventh
##   TS3  nobody is left mute: no owner, a freed owner, no file, no row left: the scene is not running
##   TS4  a kept row stays until dropped and opens its scene
##   TS5  saved and loaded: the same page; an old save and a broken one give an empty book
##   TS6  the walked valley: her page is the scene's only; Escape leaves and it goes on where it stood; a cancelled bed leaves its
##        row, a slept one takes it; the owner gone in mid-talk: the usual menu; after the end: the usual menu
##   TS7  somebody put there by a story is spoken to by the key, and not once their scene is over
##   TS8  she calls at five metres, does not open on one who looks away, opens on one who comes up and faces her, once a visit;
##        planted: with a page open nobody calls
##   TS9  the Flagon's room: the same scene, by the key, with the mouse on Leave
##   TS11 somebody a story has put into the Flagon's room: named by the key, his scene, his last word, a portrait
##   TS12 who walks by, or is on the stair, is called and let pass; who stands before her has the talk; planted: torn from his way
##   TS13 two stories want him through the same person: one is heard in a visit, the other when he comes again; planted: both at once
##   TS14 "later" ends the scene also when its story does nothing for it: the next talk is the usual one; planted: the same page for good
##   TS15 left with a goodbye, a scene with words for it is one row of the usual page; planted: it has the page till he answers
##   TS10 a guard's arrest goes before any scene
##   godot --headless --path game --script res://tests/people_p4/test_talk_scenes.gd

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const MARTA := "marta_quillfeather"

var _passed := 0
var _failed := 0


class Owner extends RefCounted:
	var facts := {"asked_for_help": true, "beasts": "the goats", "coin": 7, "slept": false}
	var acts: Array = []
	var allow := true
	func talk_fact(_slot: int, name: StringName, _key: String) -> Variant:
		return facts.get(String(name))
	func talk_act(_slot: int, name: StringName, _key: String) -> Dictionary:
		acts.append(String(name))
		return {"ok": allow, "to": "", "says": [] if allow else ["Not with that arm."]}


class NodeOwner extends Node:
	func talk_fact(_slot: int, _name: StringName, _key: String) -> Variant:
		return true
	func talk_act(_slot: int, _name: StringName, _key: String) -> Dictionary:
		return {"ok": true}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String, detail: Variant = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", gid, what, str(detail).left(600)])


func _frames(n := 6) -> void:
	for _i in n:
		await process_frame


func _secs(s: float) -> void:
	var t := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < t:
		await process_frame


func _ids(resp: Dictionary) -> Array:
	return (resp.get("menu", []) as Array).map(func(r: Dictionary) -> String: return String(r["id"]).trim_prefix(TalkScenes.ROW))


func _said(resp: Dictionary) -> String:
	return " / ".join(PackedStringArray((resp.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"]))))


func _until(la: RealmLauncher, scene_id: String) -> void:
	var n := 0
	while (la.active_scene_id != scene_id or la._transitioning or la._veiled_busy) and n < 1500:
		await process_frame
		n += 1
	await _frames(20)


static func _doc(rows: Array, more := {}) -> Dictionary:
	return {"id": "t", "who": "x", "owner": "o", "nodes": {"start": {"says": ["Yes?"], "rows": rows}}}.merged(more, true)


func _run() -> void:
	await _frames(2)
	_files()
	_rules()
	await _mute()
	_saves()
	_passing()
	_one_a_visit()
	_put_by()
	_put_off_for_good()
	if OS.get_cmdline_user_args().has("part=words"):
		quit(1 if _failed > 0 else 0)
		return
	await _played()
	print("TALK SCENES: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _passed + _failed, _failed])
	quit(1 if _failed > 0 else 0)


func _files() -> void:
	var bad: Array = []
	var files := DataPacks.list_json(TalkScenes.DIR)
	for f: String in files:
		var p := TalkScenes.problems(DataPacks.load_json(TalkScenes.DIR + "/" + f))
		if not p.is_empty():
			bad.append([f, p])
	_ok("TS1", bad.is_empty() and files.has("example.json"), "every scene in the folder is sound", [files, bad])
	var end := {"id": "e", "say": "Yes.", "ends": true}
	var seven := range(7).map(func(i: int) -> Dictionary: return {"id": "e%d" % i, "say": "Yes.", "ends": true})
	var found := {
		"seven deciding": TalkScenes.problems(_doc(seven)),
		"no way on": TalkScenes.problems(_doc([{"id": "a", "say": "Why?"}])),
		"to nowhere": TalkScenes.problems(_doc([end, {"id": "a", "say": "Why?", "to": "gone"}])),
		"service": TalkScenes.problems(_doc([end, {"id": "a", "say": "A bed?", "service": "flagon:room"}])),
		"after": TalkScenes.problems(_doc([end, {"id": "a", "say": "Why?", "after": ["b"]}])),
		"no rows": TalkScenes.problems(_doc([])),
	}
	_ok("TS1", found.values().all(func(p: Array) -> bool: return p.size() >= 1) and TalkScenes.problems(_doc([end])).is_empty(), "planted: each fault is named, a sound one is not", found)


func _rules() -> void:
	var ts := TalkScenes.new()
	var o := Owner.new()
	ts.own("example", o)
	o.facts["asked_for_help"] = false
	var early := ts.speaks(0, MARTA)
	o.facts["asked_for_help"] = true
	var r := ts.open(0, MARTA, 5, 1, "Marta")
	_ok("TS2", not early and _ids(r) == ["how_long", "weather", "night", "pay", "yes", "later"] and _said(r).contains("the goats") and not _said(r).contains("dark"),
		"it waits for its time; its rows by what holds, its words filled in", [early, r])
	r = ts.choose(0, MARTA, 5, 1, "Marta", "scene:row:how_long")
	_ok("TS2", _ids(r) == ["how_long_sure", "weather", "night", "pay", "yes", "later"] and _said(r).contains("morning bell"), "said once and gone; what follows from it stands in its place", _ids(r))
	o.facts["coin"] = 4
	r = ts.choose(0, MARTA, 5, 1, "Marta", "scene:row:later")
	r = ts.choose(0, MARTA, 5, 1, "Marta", "scene:row:back")
	_ok("TS2", _said(r).contains("You came back") and _ids(r) == ["how_long_sure", "weather", "night", "yes", "farewell"], "back at a node: its other words, the used rows gone, room for Goodbye", r)
	r = ts.open(0, MARTA, 5, 1, "Marta")
	_ok("TS2", ts.running(0, MARTA) == "example" and _said(r).contains("You came back"), "opened again it goes on where it stood", _said(r))
	o.allow = false
	r = ts.choose(0, MARTA, 5, 1, "Marta", "scene:row:yes")
	_ok("TS2", _said(r) == "Not with that arm." and _ids(r).has("yes") and ts.running(0, MARTA) == "example", "an act refused: her word, and the row stays", r)
	o.allow = true
	var ended: Array = []
	ts.scene_ended.connect(func(s: int, id: String) -> void: ended.append([s, id]))
	r = ts.choose(0, MARTA, 5, 1, "Marta", "scene:row:yes")
	_ok("TS2", bool(r.get("scene_over", false)) and ended == [[0, "example"]] and o.acts == ["take_it", "take_it"] and not ts.speaks(0, MARTA), "it ends once and does not begin again by itself", [r, ended])
	# seven usable
	var rows: Array = range(6).map(func(i: int) -> Dictionary: return {"id": "q%d" % i, "say": "Why?"})
	rows.append({"id": "end", "say": "I'll go.", "ends": true})
	var ts2 := TalkScenes.new()
	ts2.own("o", o)
	var took := ts2.add_doc(_doc(rows))
	ts2.begin(0, "t")
	r = ts2.open(0, "x", 5, 1, "X")
	var first := _ids(r)
	r = ts2.choose(0, "x", 5, 1, "X", "scene:row:q0")
	_ok("TS2", took == "" and first == ["q0", "q1", "q2", "q3", "q4", "end"] and _ids(r) == ["q1", "q2", "q3", "q4", "q5", "end"], "of seven a question waits, never the row that ends it", [took, first, _ids(r)])
	# a kept row
	ts.keep_row(0, MARTA, "about", "About your boy.", "example", "about")
	var usual := {"npc": 5, "closed": false, "menu": [{"id": "topic:rumor", "label": "x"}]}
	var dressed := ts.dress(0, MARTA, usual)
	r = ts.choose(0, MARTA, 5, 1, "Marta", "scene:keep:about")
	var again := ts.choose(0, MARTA, 5, 1, "Marta", "scene:row:not_yet")
	var still := ts.kept(0, MARTA).size()
	ts.drop_row(0, "about")
	_ok("TS4", _ids(dressed)[0] == "scene:keep:about" and _ids(dressed).size() == 2 and _said(r) == "Any sign of him?" and bool(again.get("scene_over", false)) and still == 1 and ts.kept(0, MARTA).is_empty(),
		"it stands first, opens its scene, stays after it, and goes when dropped", [_ids(dressed), r, still])


func _mute() -> void:
	var none := TalkScenes.new()
	var a := none.speaks(0, MARTA) or none.begin(0, "example")
	var ts := TalkScenes.new()
	ts.own("example", Owner.new())
	ts.begin(0, "example")
	var before := ts.running(0, MARTA)
	ts._docs.erase("example")
	var nofile := ts.running(0, MARTA)
	var n := NodeOwner.new()
	root.add_child(n)
	var ts2 := TalkScenes.new()
	ts2.add_doc(_doc([{"id": "e", "say": "Yes.", "ends": true}]))
	ts2.own("o", n)
	ts2.begin(0, "t")
	var with := ts2.running(0, "x")
	n.free()
	var without := ts2.running(0, "x")
	var pressed := ts2.choose(0, "x", 5, 1, "X", "scene:row:e")
	var o := Owner.new()
	var ts3 := TalkScenes.new()
	ts3.own("o", o)
	ts3.add_doc(_doc([{"id": "e", "say": "Yes.", "ends": true, "when": ["open"]}]))
	o.facts["open"] = true
	ts3.begin(0, "t")
	var some := ts3.running(0, "x")
	o.facts["open"] = false
	_ok("TS3", not a and before == "example" and nofile == "" and with == "t" and without == "" and bool(pressed.get("scene_over", false)) and some == "t" and ts3.running(0, "x") == "",
		"no owner, no file, a freed owner, no row that holds: not running, and a late press gives the talk back", [a, before, nofile, with, without, pressed, some])
	await _frames(1)


func _saves() -> void:
	var ts := TalkScenes.new()
	var o := Owner.new()
	ts.own("example", o)
	ts.open(0, MARTA, 5, 1, "Marta")
	ts.choose(0, MARTA, 5, 1, "Marta", "scene:row:how_long")
	ts.keep_row(0, MARTA, "about", "About your boy.", "example", "about")
	var d: Dictionary = JSON.parse_string(JSON.stringify(ts.to_dict(0)))
	var ts2 := TalkScenes.new()
	ts2.own("example", o)
	var ok := ts2.from_dict(0, d)
	var old := TalkScenes.new().from_dict(0, {})
	var broken := TalkScenes.new().from_dict(0, {"schema_version": 1, "scenes": 3, "keep": []})
	var odd := TalkScenes.new()
	odd.own("example", o)
	var odd_ok := odd.from_dict(0, {"schema_version": 1, "scenes": {"example": {"node": "gone", "used": 4}, "x": 1}, "keep": [3]})
	_ok("TS5", bool(ok["ok"]) and _ids(ts2.open(0, MARTA, 5, 1, "M")) == _ids(ts.open(0, MARTA, 5, 1, "M")) and ts2.kept(0, MARTA).size() == 1 and bool(old["ok"]) and not bool(broken["ok"])
		and bool(odd_ok["ok"]) and odd.running(0, MARTA) == "", "the same page after a load; {} is an empty book; a node that is gone does not run", [ok, old, broken, odd_ok])


class Passer extends RefCounted:
	var at := Vector3.ZERO
	var fwd := Vector3.FORWARD
	var opened := 0

	func first_hero() -> Dictionary:
		return {"pos": at, "fwd": fwd}

	func first_folk() -> Array:
		return [{"key": "caller", "name": "Edda", "pos": Vector3(0.5, 0.0, -6.0)}]

	func first_sees(_p: Vector3) -> bool:
		return true

	func first_call(_who: Dictionary, _text: String) -> void:
		pass

	func first_open(_who: Dictionary) -> void:
		opened += 1


## TS12. [opened while he walks by her, while he stands on the stair beside her, when he stands before her]
func _passing() -> void:
	var ts := TalkScenes.new()
	var o := Owner.new()
	ts.own("example", o)
	ts.add_doc(_doc([{"id": "e", "say": "I'll come.", "ends": true}], {"id": "call", "who": "caller", "owner": "example", "starts_when": ["asked_for_help"], "speaks_first": {"how": "calls_then_opens"}}))
	(ts._docs["call"]["nodes"]["start"] as Dictionary)["says"] = ["You there! Come and hear this."]
	var got: Array = []
	for planted: bool in [false, true]:
		TalkFirst.planted_in_passing = planted
		for how: String in ["walks", "stair", "stands"]:
			var first := TalkFirst.new()
			var h := Passer.new()
			h.at = Vector3(0.0, 1.1 if how == "stair" else 0.0, -2.0 if how == "walks" else -4.5)
			for i in 200:
				first.tick(ts, 0, h, 0.02)
				if how == "walks" and i > 60:
					h.at.z -= 1.4 * 0.02
			got.append(h.opened > 0)
	TalkFirst.planted_in_passing = false
	_ok("TS12", got == [false, false, true, true, true, true], "called in passing or on the stair he is let go his way; standing before her the talk opens; planted: torn from his way", got)


## TS15. [the next talk is the usual one, its one row opens the scene again, goodbye puts it by again, it is so after a load; over, no row]
func _put_by() -> void:
	var got: Array = []
	for planted: bool in [false, true]:
		TalkScenes.planted_holds_page = planted
		var ts := TalkScenes.new()
		var o := Owner.new()
		ts.own("example", o)
		o.facts["knows"] = false
		ts.add_doc(_doc([{"id": "no", "say": "It isn't my business.", "ends": true}], {"id": "waits", "who": "caller", "owner": "example", "starts_when": ["asked_for_help"], "speaks_first": {"how": "calls_then_opens"},
			"put_by": [{"when": ["knows == true"], "say": "About your boy."}, {"when": ["knows == false"], "say": "You took me for somebody."}]}))
		var calls: Array = [int(ts.first_keys(0).has("caller"))]
		var all: Array = [_ids(ts.open(0, "caller", 5, 1, "Edda"))]
		ts.put_by(0, "caller")
		calls.append(int(ts.first_keys(0).has("caller")))
		var usual := ts.open(0, "caller", 5, 1, "Edda").is_empty()
		var row: Array = ts.dress(0, "caller", {"menu": [{"id": "flagon:room", "label": "A bed."}]})["menu"]
		o.facts["knows"] = true
		var ts2 := TalkScenes.new()
		ts2.own("example", o)
		ts2.add_doc(ts.doc("waits"))
		ts2.from_dict(0, JSON.parse_string(JSON.stringify(ts.to_dict(0))))
		calls.append(int(ts2.first_keys(0).has("caller")))
		if not planted:
			_ok("TS15", calls == [1, 0, 0], "she calls him over once; put by, she opens no talk by herself, after a load neither", calls)
		var later := ts2.kept(0, "caller").map(func(r: Dictionary) -> String: return String(r["label"]))
		var back := _ids(ts2.choose(0, "caller", 5, 1, "Edda", TalkScenes.KEPT + "waits"))
		ts2.put_by(0, "caller")
		var again := ts2.kept(0, "caller").size()
		ts2.choose(0, "caller", 5, 1, "Edda", TalkScenes.KEPT + "waits")
		ts2.choose(0, "caller", 5, 1, "Edda", "scene:row:no")
		all.append_array([usual, row.map(func(r: Dictionary) -> String: return String(r["label"])), later, back, again, ts2.kept(0, "caller").size()])
		got.append(all)
	TalkScenes.planted_holds_page = false
	_ok("TS15", got[0] == [["no", "farewell"], true, ["You took me for somebody.", "A bed."], ["About your boy."], ["no", "farewell"], 1, 0] and got[1][1] == false,
		"left with a goodbye, the next talk is the usual one with the matter as one row; planted: the matter has the page", got)


## TS14. [the scene is over, it does not open again, one with a word why he cannot goes on]
func _put_off_for_good() -> void:
	var got: Array = []
	for planted: bool in [false, true]:
		TalkScenes.planted_one_after_another = planted
		var ts := TalkScenes.new()
		var o := Mum.new()
		ts.own("example", o)
		ts.add_doc(_doc([{"id": "later", "say": "Another time.", "do": "later", "ends": true}], {"id": "s", "who": "caller", "owner": "example", "starts_when": ["due"]}))
		ts.open(0, "caller", 5, 1, "Edda")
		var over := bool(ts.choose(0, "caller", 5, 1, "Edda", "scene:row:later").get("scene_over", false))
		got.append([over, ts.open(0, "caller", 5, 1, "Edda").is_empty()])
	TalkScenes.planted_one_after_another = false
	_ok("TS14", got == [[true, true], [false, false]], "put off, it is over, and the next talk is the usual one; planted: the same page again", got)


class Mum extends RefCounted:
	func talk_fact(_slot: int, _name: StringName, _key: String) -> Variant:
		return true
	func talk_act(_slot: int, _name: StringName, _key: String) -> Dictionary:
		return {"ok": false}


## TS13. [the matter she would call him over for, over with no other on its heels, silent while he stays, the row he picks himself opens,
## the other when he has been away]
func _one_a_visit() -> void:
	var got: Array = []
	var line: Array = []
	for planted: bool in [false, true]:
		TalkScenes.planted_one_after_another = planted
		var ts := TalkScenes.new()
		var o := Owner.new()
		var later := [{"id": "later", "say": "Another time.", "ends": true}]
		ts.own("example", o)
		ts.own("past", o)
		ts.add_doc(_doc(later, {"id": "a_past", "who": "caller", "owner": "past", "starts_when": ["asked_for_help"]}))
		ts.add_doc(_doc(later, {"id": "b_call", "who": "caller", "owner": "example", "starts_when": ["asked_for_help"], "speaks_first": {"how": "calls"}}))
		ts.add_doc(_doc(later, {"id": "c_kept", "who": "caller", "owner": "past"}))
		var first := TalkFirst.new()
		var h := Passer.new()
		h.at = Vector3(0.0, 0.0, -4.5)
		for i in 60:
			first.tick(ts, 0, h, 0.02)
		var one := ts.open(0, "caller", 5, 1, "Edda")
		first.opened("caller", Vector3(0.5, 0.0, -6.0))
		ts.begin(0, "a_past")                       # (its owner has just begun it as well: it stands ready behind this one)
		var over := ts.choose(0, "caller", 5, 1, "Edda", "scene:row:later")
		var quiet := not ts.speaks(0, "caller") and ts.open(0, "caller", 5, 1, "Edda").is_empty()
		ts.keep_row(0, "caller", "k", "You wanted something of me.", "c_kept", "start")
		var picked := String(ts.choose(0, "caller", 5, 1, "Edda", "scene:keep:k").get("scene", "")) if not planted else "c_kept"
		if not planted:
			ts.finish(0, "c_kept")
		ts.drop_row(0, "k")
		if not planted:                             # the opening line comes up while the other matter has just been heard: it does not wait
			var lead := Owner.new()
			lead.facts["leads"] = true
			ts.own("line", lead)
			ts.add_doc(_doc(later, {"id": "z_line", "who": "caller", "owner": "line", "starts_when": ["asked_for_help"]}))
			line = [String(ts.open(0, "caller", 5, 1, "Edda").get("scene", ""))]
			ts.choose(0, "caller", 5, 1, "Edda", "scene:row:later")
			line.append(ts.speaks(0, "caller"))
		h.at = Vector3(0.0, 0.0, 30.0)
		for i in 60:
			first.tick(ts, 0, h, 0.02)
		got.append([String(one.get("scene", "")), bool(over.get("scene_over", false)), quiet, picked, String(ts.open(0, "caller", 5, 1, "Edda").get("scene", ""))])
	TalkScenes.planted_one_after_another = false
	_ok("TS13", line == ["z_line", false], "the opening line never waits for another story, and the other waits for it", line)
	_ok("TS13", got == [["b_call", true, true, "c_kept", "a_past"], ["b_call", false, false, "c_kept", "b_call"]], "one matter a visit, and the other when he comes again; what he asks for himself he gets; planted: one on the heels of the other", got)


# ------------------------------------------------------------------ in the game

func _stand(v: LivingValley, at: Vector3, m: float, face := true) -> bool:
	var talk := ValleyTalk.of(v)
	for i in 12:
		var a := TAU * i / 12.0
		var p := at + Vector3(sin(a), 0.0, cos(a)) * m
		v.world.teleport_player(v.player_actor, p)
		_look(v, at, face)
		await _frames(4)
		if v.player_actor.global_position.distance_to(p) < 1.0 and absf(v.player_actor.global_position.y - at.y) < 1.2 and talk.first_sees(at):
			return true
	return false


func _look(v: LivingValley, at: Vector3, toward: bool) -> void:
	var to := at - v.player_actor.global_position
	v.player_actor.face_yaw = atan2(to.x, to.z) + (0.0 if toward else PI)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI


## A real mouse: it moves there, presses and lets go. What lay under it is told.
var _under := ""

func _click(b: Control) -> void:
	var vp := b.get_viewport()
	var was := root.content_scale_mode            # (the valley draws unscaled, and a window without a screen is then 2 by 2: every click falls beside it)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	await _frames(2)
	var at := b.get_global_transform_with_canvas() * (b.size * 0.5)
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	vp.push_input(m, true)
	await _frames(2)
	var h := vp.gui_get_hovered_control()
	_under = "%s of %s, mouse mode %d, at %s in %s" % [str(h.get_path()).right(90) if h != null else "nothing", b.name, Input.mouse_mode, at, vp.get_visible_rect().size]
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		vp.push_input(e, true)
		await _frames(2)
	root.content_scale_mode = was


func _escape(vp: Viewport) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.physical_keycode = KEY_ESCAPE
	e.pressed = true
	vp.push_input(e, true)
	await _frames(3)


## A journey with these rooms; its valley stands, he has arrived, and Marta's own story is over.
func _journey(rooms: int, tag: String) -> RealmLauncher:
	var tmp := OS.get_user_data_dir().path_join("talk_scenes")
	DirAccess.make_dir_recursive_absolute(tmp)
	FD.rooms = rooms
	var la := FD.make_launcher(self, tmp, tag)
	FlagonDoor.one_verb = true
	await _frames(3)
	TownKin.planted_nobody = true                 # nobody of his own past is here: the debt at the Flagon would stand before the example
	FD.wizard_journey(la, "old_empire", 11, 0, "market_craft")
	await _frames(4)
	var v := la.active_world as LivingValley
	var until := Time.get_ticks_msec() + 60000       # while the loading card is up it takes every key: on a slow machine also the Escape
	while ValleyArrival.is_arriving(v) and Time.get_ticks_msec() < until:
		await process_frame
	_ok("TS6", not ValleyArrival.is_arriving(v), "he has arrived (%s)" % tag, "")
	var ori := ValleyOrientation.of(v)
	if ori.line().offer_pending(0):
		ori.choose("begin")
	ori.line().set_fact(0, "heard")               # Marta's own story is told and refused: she has room for the example's
	ori.line().set_fact(0, "no")
	if ori.line().fact(0, "no") != 1:
		print("  the line would not be refused: ", ori.line().to_dict(0))
	await _frames(20)
	(ori.get(&"_pops") as Array).clear()          # the card that tells of the refusal would take the first Escape
	ori.call(&"_close_road_choice")
	return la


func _played() -> void:
	var la := await _journey(RoomsSwitch.NEW_JOURNEYS, "ts")      # the scenes are played where a player has them
	var v := la.active_world as LivingValley
	var ts := TalkScenes.of(v.session)
	var o := Owner.new()
	o.facts["asked_for_help"] = false
	ts.own("example", o)
	var talk := ValleyTalk.of(v)
	var npc: int = v.session.deeds.person_by_key(MARTA)
	var plain: Dictionary = talk.talk_to(npc)
	var usual := _ids(plain)
	talk.close()
	o.facts["asked_for_help"] = true
	var svc: DialogueService = talk._service()
	talk.talk_to(npc)
	var r: Dictionary = talk.last_response
	_ok("TS6", usual.has("farewell") and _ids(r) == ["how_long", "weather", "night", "pay", "yes", "later"] and _said(r).begins_with("Over here a moment."), "only the scene's rows on her page", [usual, _ids(r), _said(r)])
	var leave: Button = talk.panel._leave
	_ok("TS6", leave.is_visible_in_tree(), "six rows: Leave stands at the edge", leave.get_global_rect())
	talk.choose("scene:row:how_long")
	await _escape(v.get_viewport())
	var shut := not talk.is_open() and not talk.panel.visible
	talk.talk_to(npc)
	r = talk.last_response
	_ok("TS6", shut and _said(r).contains("You came back") and _ids(r)[0] == "how_long_sure", "Escape leaves at once, and it goes on where it stood", [shut, _said(r), _ids(r)])
	await _frames(4)
	await _click(leave)
	_ok("TS6", not talk.is_open(), "a click on Leave leaves", _under)
	ValleyOrientation.pass_minutes(v, posmod(19 * 60 - ValleyOrientation.visible_minute(v), 1440))
	await _frames(4)
	talk.talk_to(npc)
	talk.choose("scene:row:night")
	var asked := talk.last_response
	talk.choose(FlagonRoom.NOT_NOW)
	var refused := talk.last_response
	_ok("TS6", _ids(asked) == [FlagonRoom.TAKE, FlagonRoom.NOT_NOW] and _said(asked).contains("no use to him") and _ids(refused).has("night") and _ids(refused).has("yes"),
		"a bed asked for and refused: the scene's rows again, the bed among them", [_ids(asked), _said(asked), _ids(refused)])
	o.facts["slept"] = true
	talk.talk_to(npc)
	_ok("TS6", not _ids(talk.last_response).has("night"), "slept: the row is gone", _ids(talk.last_response))
	ts._owners.erase("example")
	talk.choose("scene:row:weather")
	r = talk.last_response
	_ok("TS6", _ids(r).has("farewell") and _ids(r).size() >= 4 and not _ids(r).has("yes") and talk.is_open(), "her story gone in mid-talk: the usual menu", _ids(r))
	talk.choose("topic:rumours")
	_ok("TS6", _said(talk.last_response) != "", "and she talks", _said(talk.last_response))
	talk.close()
	ts.own("example", o)
	talk.talk_to(npc)
	talk.choose("scene:row:yes")
	r = talk.last_response
	_ok("TS6", _said(r).contains("Bless you") and _ids(r).size() <= TalkMenu.MOST and _ids(r).back() == "farewell" and not _ids(r).any(func(i: String) -> bool: return i.begins_with("topic:") or i.begins_with("menu:")) and talk.is_open(), "after the end: her last word, what the scene still had to sell, goodbye, and no small talk", r)
	talk.close()

	# TS10
	o.facts["asked_for_help"] = true
	(ts._of(0)["scenes"] as Dictionary).clear()
	svc.store.goals[npc] = {"goal": &"arrest", "target": talk._player_person(), "cause": 0, "since": 0}
	var over := svc.takes_him(talk._player_person(), npc)
	talk.talk_to(npc)
	r = talk.last_response
	svc.store.goals.erase(npc)
	_ok("TS10", over and String(r.get("scene", "")) == "" and not svc.takes_him(talk._player_person(), npc), "one who comes to take him says so, whatever the scene", _ids(r))
	talk.close()

	# TS7
	var body := Node3D.new()
	v.world.add_child(body)
	body.global_position = v.player_actor.global_position + Vector3(sin(v.player_actor.face_yaw), 0.0, cos(v.player_actor.face_yaw)) * 2.0
	ts.add_doc(_doc([{"id": "e", "say": "I'll get you out.", "ends": true, "answer": ["Be quick."]}], {"id": "door", "who": "boy", "owner": "example"}))
	ts.begin(0, "door")
	ts.place_person(0, "boy", "Wilkin", body, {"through_door": true})
	await _frames(2)
	var cand := talk.nearest(v.player_actor.global_position, v.player_actor.global_position.direction_to(body.global_position))
	var used := talk.try_interact(v.player_actor.global_position, v.player_actor.global_position.direction_to(body.global_position))
	r = talk.last_response
	talk.choose("scene:row:e")
	var last := talk.last_response
	talk.choose("farewell")
	_ok("TS7", String(cand.get("key", "")) == "boy" and used and _said(r) == "Yes?" and String(r["speaker"]) == "Wilkin" and _said(last) == "Be quick." and _ids(last) == ["farewell"] and not talk.is_open()
		and not ts.placed_candidates(0, v).any(func(c: Dictionary) -> bool: return String(c["key"]) == "boy"), "spoken to where he stands; his last word is read; then he is no candidate", [cand, r, last])
	ts.remove_person(0, "boy")

	# TS8 the open air: a placed speaker with a scene that speaks first
	ts.add_doc(_doc([{"id": "e", "say": "I'll come.", "ends": true}], {"id": "call", "who": "caller", "owner": "example", "starts_when": ["asked_for_help"], "speaks_first": {"how": "calls_then_opens"}}))
	(ts._docs["call"]["nodes"]["start"] as Dictionary)["says"] = ["You there! Come and hear this."]
	ts.place_person(0, "caller", "Edda", body, {})
	var at := body.global_position
	var page := _open_page(v, true)
	await _stand(v, at, 4.2, true)
	await _secs(2.0)
	var quiet := talk.first.calling("caller")
	_open_page(v, false)
	var seen := await _stand(v, at, 4.2, false)
	await _secs(2.6)
	var called := talk.first.calling("caller")
	var prompt := ""
	v.world.teleport_player(v.player_actor, at + (v.player_actor.global_position - at).normalized() * 2.0)
	_look(v, at, false)
	await _secs(1.5)
	var away := talk.is_open()
	_look(v, at, true)
	prompt = v.interact_prompt()
	await _secs(0.8)
	var opened := talk.is_open()
	r = talk.last_response
	_ok("TS8", page and quiet == "" and seen and called == "You there!" and prompt.contains("Answer") and not away and opened and _said(r) == "You there! Come and hear this.",
		"a page open: nobody calls; then she calls, waits while he looks away, opens when he faces her, and what she called stands on the page", [page, quiet, seen, called, prompt, away, opened, _said(r)])
	talk.choose("farewell")
	await _secs(2.0)
	_ok("TS8", not talk.is_open() and v.interact_prompt().contains("Talk to"), "left: it does not open again by itself in this visit", v.interact_prompt())
	ts.remove_person(0, "caller")
	body.queue_free()
	la.queue_free()
	await _frames(4)
	# TS9 and TS11 are about the Flagon's room behind its door: only journeys begun before have it.
	la = await _journey(RoomsSwitch.OLD, "ts_old")
	v = la.active_world as LivingValley
	ts = TalkScenes.of(v.session)
	o = Owner.new()
	o.facts["asked_for_help"] = true
	ts.own("example", o)
	ValleyOrientation.pass_minutes(v, posmod(19 * 60 - ValleyOrientation.visible_minute(v), 1440))      # a bed is let in the evening
	await _inn(la, v, ts, o)
	la.queue_free()
	await _frames(4)


func _open_page(v: LivingValley, on: bool) -> bool:
	if v.pause_menu == null:
		return false
	v.pause_menu.visible = on
	return true


func _inn(la: RealmLauncher, v: LivingValley, ts: TalkScenes, o: Owner) -> void:
	(ts._of(0)["scenes"] as Dictionary).clear()
	o.facts["slept"] = false
	v.world.teleport_player(v.player_actor, (FlagonDoor.of(v).entry()["outside"] as Vector3) + Vector3(0.0, 0.1, 0.0))
	await _frames(20)
	var e := FlagonDoor.of(v).entry()
	v.player_actor.face_yaw = atan2(-(e["out_dir"] as Vector3).x, -(e["out_dir"] as Vector3).z)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
	await _frames(3)
	v.action_context_interact()
	await _until(la, "inn")
	var inn: Node = la.active_world
	var marta: int = inn.bubble.store.person_by_key(&"marta")
	var its: InnTalkScenes = inn.talk_scenes
	var first := its.scenes().first_words(0, MARTA) if its.scenes() != null else {}
	inn.talk_to(marta)
	await _frames(4)
	var r := {"menu": inn.panel._menu}
	_ok("TS9", its.scenes() == ts and not first.is_empty() and _ids(r) == ["how_long", "weather", "night", "pay", "yes", "later"], "in the room: the journey's scene on Marta's page", [first, _ids(r)])
	inn.panel.choice_selected.emit(marta, "scene:row:how_long")
	inn.panel.choice_selected.emit(marta, "scene:row:night")
	await _frames(3)
	var bed := _ids({"menu": inn.panel._menu})
	inn.panel.choice_selected.emit(marta, FlagonRoom.NOT_NOW)
	await _frames(3)
	var back := _ids({"menu": inn.panel._menu})
	_ok("TS9", bed == [FlagonRoom.TAKE, FlagonRoom.NOT_NOW] and back == ["how_long_sure", "weather", "night", "pay", "yes", "later"], "the bed asked and refused: back to the scene", [bed, back])
	await _click(inn.panel._leave)
	var left: bool = not inn.panel.visible
	inn.talk_to(marta)
	await _frames(3)
	inn.panel.choice_selected.emit(marta, "scene:row:yes")
	await _frames(3)
	var usual := _ids({"menu": inn.panel._menu})
	_ok("TS9", left and usual.has(FlagonRoom.ASK) and usual.has("farewell") and usual.size() <= TalkMenu.MOST and not usual.has("yes"), "the mouse leaves; after the end: her usual menu, the bed in it", [left, _under, usual])
	inn.panel.close()
	await _wilkin(inn, ts)
	# she calls across her own room
	(ts._of(0)["scenes"] as Dictionary).clear()
	its.first._visit.clear()
	var m: RigActor = inn.bubble.npcs[marta]
	var a: RigActor = inn.pc.actor
	var got := ""
	for i in 24:
		var ang := TAU * i / 24.0
		a.global_position = m.global_position + Vector3(sin(ang), 0.0, cos(ang)) * 4.0
		if its.first_sees(m.global_position):
			await _secs(0.3)
			got = its.first.calling(MARTA)
			if got == "":
				await _secs(1.2)
				got = its.first.calling(MARTA)
			if got != "":
				break
	_ok("TS9", got == "Over here a moment.", "she calls him over in her own room", [got, m.mode])


func _wilkin(inn: Node, ts: TalkScenes) -> void:
	var a: RigActor = inn.pc.actor
	inn.pc.set_view(&"tp")
	var boy := Node3D.new()
	inn.add_child(boy)
	var rig := VoxelRig.new()
	boy.add_child(rig)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	rig.build(InnGuest.desc(&"pip"), mat, null)
	var its: InnTalkScenes = inn.talk_scenes
	ts.add_doc(_doc([{"id": "e", "say": "Eat something.", "ends": true, "answer": ["I have. Twice."]}], {"id": "home", "who": "boy", "owner": "example"}))
	ts.begin(0, "home")
	ts.place_person(0, "boy", "Wilkin", boy, {"rig": rig})
	var it := {}
	for k in 16:
		var out := Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0))
		boy.global_position = a.global_position + out * 1.4
		inn.pc.cam_yaw = atan2(out.x, out.z) + PI
		await _frames(8)
		it = inn.interaction()
		if String(it.get("name", "")) == "Wilkin":
			break
	var other := ValleyTalk.of(inn.get_meta(&"_parked_valley_override") if inn.has_meta(&"_parked_valley_override") else ValleyStories._behind_the_door(inn))
	var outside := other._candidates().any(func(c: Dictionary) -> bool: return String(c["key"]) == "boy")
	var npc := int(it.get("id", 0))
	if npc != 0:
		inn.talk_to(npc)
	await _frames(6)
	var page := _ids({"menu": inn.panel._menu})
	var lens: bool = inn.dialogue_cam != null and inn.dialogue_cam.current
	inn.panel.choice_selected.emit(npc, "scene:row:e")
	await _frames(3)
	var last := _ids({"menu": inn.panel._menu})
	inn.panel.choice_selected.emit(npc, "farewell")
	await _frames(3)
	_ok("TS11", npc < 0 and page == ["e", "farewell"] and lens and last == ["farewell"] and not inn.panel.visible and its.candidates().is_empty() and not outside,
		"Wilkin by the fire: named, spoken to with his portrait, his last word read, then no candidate; the town outside does not offer him", [it, page, lens, last, outside])
	ts.remove_person(0, "boy")
	boy.queue_free()

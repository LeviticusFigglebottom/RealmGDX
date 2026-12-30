extends SceneTree
## A fight a story put before the player ends when he falls in it, wherever he wakes (signal_fit's row, 2026-12-23: the
## story asked the valley for a function nobody has, so a hero who woke near his foe left the story waiting).
##   SF1  foe up, player up and near: the fight goes on
##   SF2  the player falls (LivingValley writes a new last_defeat) and wakes beside the foe: the story goes on, lost
##   SF3  an older fall, before the fight, does not end it
##   SF4  a story's foe and a plea's foe have the same name (his blade and pack are drawn from it) however long the machine has
##        run, and the next one after him has another
##   SF5  the count of fights begins anew with a load: in the same minute nobody gets the name of one who stands or lies there
## A stand-in valley round a real session; the real fall is test_fix_defeat's.
##   godot --headless --path game --script res://tests/stories/test_story_fight_fall.gd


class Enc extends Node:
	var alive := true
	var there := {}                    # who stands or lies in the land, by name

	func get_target_status(id: String) -> Dictionary:
		return {"alive": alive} if id == "foe" else there.get(id, {})

	func spawn_battle_fighter(spec: Dictionary) -> Dictionary:
		there[spec["id"]] = {"alive": true}
		return spec


class Ground extends Node:
	func ground_y_at(_x: float, _z: float) -> float:
		return 0.0


class Body extends Node3D:
	var face_yaw := 0.0


class Lv extends Node:
	var world: Node = null
	var session: ValleySession = null
	var combat_encounters: Node = null
	var player_actor: Node3D = null
	var last_defeat: Dictionary = {}
	var local_slot := 0


var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	_bad += int(not ok)
	print("%s %s %s" % ["PASS" if ok else "FAIL", id, what])


func _run() -> void:
	var lv := Lv.new()
	lv.session = ValleySession.new()
	lv.session.boot({"seed": 1, "player_slots": [0], "jump_in_year": 0})
	lv.combat_encounters = Enc.new()
	lv.player_actor = Body.new()
	lv.add_child(lv.combat_encounters)
	lv.add_child(lv.player_actor)
	lv.world = Ground.new()
	lv.add_child(lv.world)
	root.add_child(lv)
	lv.last_defeat = {"text": "an older fall"}
	var vs := ValleyStories.new()
	vs._fight = {"line": "none", "fid": "foe", "slot": 0, "at": Vector3.ZERO, "fall": lv.last_defeat}
	vs._watch_fight(lv)
	_ok("SF1", vs.fight_id() == "foe", "foe up, player up and near: the fight goes on")
	_ok("SF3", not lv.last_defeat.is_empty() and vs.fight_id() == "foe", "a fall before the fight does not end it")
	lv.last_defeat = {"text": "an older fall"}      # a new record, even with the same words
	vs._watch_fight(lv)
	_ok("SF2", vs.fight_id() == "" and String(vs.last_result.get("text", "")) == StoryEngine.word("fight.lost"), "he falls and wakes beside the foe: the story goes on, lost (%s)" % str(vs.last_result.get("text", "")))
	var names: Array = []
	for n in 3:
		if n == 1:
			(lv.combat_encounters as Enc).there.clear()      # the second is the same journey again; the third is loaded beside its foes
		var st := ValleyStories.new()
		var vp := ValleyPleas.new()
		var run := {"qid": "q1", "people": {"foe": {"name": "Rook", "cm": [0, 0]}}}
		var way := {"id": "w", "fight": {"name": "foe", "won": "won"}}
		var got: Array = []
		for k in 2:
			st.start_fight(lv, "none", {})
			got.append(st.fight_id())
			vp._draw_on(lv, run, way)
			got.append(vp.fight_id())
		names.append(got)
		OS.delay_msec(40)
	var a: Array = names[0]
	_ok("SF4", a == names[1] and not a.has("") and a[0] != a[2] and a[1] != a[3], "the same journey played the same way draws the same foes, each his own (%s, then %s)" % [a, names[1]])
	var both: Array = (names[1] as Array).filter(func(x: String) -> bool: return (names[2] as Array).has(x))
	_ok("SF5", both.is_empty() and (lv.combat_encounters as Enc).there.size() == 8, "loaded in the same minute, nobody gets the name of one who stands or lies there (%s)" % [names[2]])
	lv.session.release()
	lv.queue_free()
	quit(1 if _bad > 0 else 0)

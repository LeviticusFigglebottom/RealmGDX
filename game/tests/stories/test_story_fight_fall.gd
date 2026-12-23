extends SceneTree
## A fight a story put before the player ends when he falls in it, wherever he wakes (signal_fit's row, 2026-12-23: the
## story asked the valley for a function nobody has, so a hero who woke near his foe left the story waiting).
##   SF1  foe up, player up and near: the fight goes on
##   SF2  the player falls (LivingValley writes a new last_defeat) and wakes beside the foe: the story goes on, lost
##   SF3  an older fall, before the fight, does not end it
## A stand-in valley round a real session; the real fall is test_fix_defeat's.
##   godot --headless --path game --script res://tests/stories/test_story_fight_fall.gd


class Enc extends Node:
	var alive := true

	func get_target_status(_id: String) -> Dictionary:
		return {"alive": alive}


class Lv extends Node:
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
	lv.player_actor = Node3D.new()
	lv.add_child(lv.combat_encounters)
	lv.add_child(lv.player_actor)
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
	lv.session.release()
	lv.queue_free()
	quit(1 if _bad > 0 else 0)

extends SceneTree
## Cloud Z, QA's V198 (docs/cloud/qa/ROWS_1.md): two companions, a stray hound, a great story and the performer's barrel all
## stand on the way from the market to the Flagon. Whoever asked to be shown the valley meets one of them before Marta has
## welcomed him, whatever he walks up to. The journey is a real New Journey; he is set down beside each of them in turn and
## the words on his screen are read.
##   OW1  before the welcome, five spots: the words of one of them only
##   OW2  after a quick save and a quick load it is still that one (the pacing was forgotten by a load)
##   OW3  after the welcome, and the gap, the next one comes up (the hound); no great story stands there while Wilkin's matter is his;
##        the first one still answers, and so do his fellows (companions are one system)
##   OW6  by day, until the welcome, the Flagon's door has one verb, "Enter", as far out as it speaks; from dusk or once he is
##        welcomed the bed is offered too
##   OW5  before the welcome he stops before a second companion: after a moment they answer, and passing by they still do not
##   OW7  a door not met yet: passing it he reads nothing; he stops and looks straight at it, and it answers; looking past it, not. Planted,
##        it is dumb
##   OW4  planted: with the pacing off at least three come up, so the walk does reach them
##   godot --headless --path game --script res://tests/z/test_z_one_on_the_way.gd

const FDoor := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var _failed := 0
var _checks := 0
var v: LivingValley


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(700)])


func _initialize() -> void:
	FDoor.as_before()      # this suite asks for the words at the old Flagon's own door; new journeys have the open hall there (people, 29 December)
	_go.call_deferred()


func _fh() -> ValleyFirstHour:
	return ValleyFirstHour.of(v)


## name -> where it stands, for everything of the five that is about.
func _spots() -> Dictionary:
	var out := {}
	var comp := ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	for cid: String in comp._cand:
		var a := comp._cand[cid] as EncounterActor
		if a != null and is_instance_valid(a):
			out["companion " + cid] = a.global_position
	var fam := ValleyFamily.of(v)
	for sid: String in fam.stray_pos:
		out["stray " + sid] = fam.stray_pos[sid]
	out["barrel"] = fam.stage_pos
	for s: Dictionary in (ValleyLife.of(v).provider("stories") as ValleyStories).spots(v):
		if not bool(s.get("singer", false)):
			out["story " + String(s["line"])] = s["pos"]
	return out


## Goes by each (a step to and fro beside them; `stops`: he stands still): the names of those whose words came up.
func _walk(only: Array = [], stops := false) -> Array:
	var up: Array = []
	for who: String in (only if not only.is_empty() else _spots().keys()):
		var p: Vector3 = _spots().get(who, Vector3.INF)
		if p == Vector3.INF:
			continue
		LJ.stand(v, p + Vector3(0.9, 0.0, 0.5), p)
		var began := Time.get_ticks_msec()
		var i := 0
		while i < 24 or stops and Time.get_ticks_msec() - began < 1500:
			await process_frame
			i += 1
			if not stops:
				LJ.stand(v, p + Vector3(0.9 if i % 2 == 0 else 1.1, 0.0, 0.5), p)
		var t := v.interact_target()
		var mine := false
		if who.begins_with("companion "):
			mine = String(t.get("cid", "")) == who.trim_prefix("companion ")
		elif who.begins_with("story "):
			mine = String(t.get("line", "")) == who.trim_prefix("story ") and String(t.get("provider", "")) == "stories"
		else:
			mine = ValleyFamily.of(v).last_prompt != ""
		if mine:
			up.append(who)
	return up


## The words the Flagon's door has on the way to it, 3.4 m out to its step, and a metre to either side: verb -> how often.
func _verbs() -> Dictionary:
	var e := FlagonDoor.of(v).entry()
	var out := {}
	for side: float in [-1.0, 0.0, 1.0]:
		for d: float in [2.8, 2.4, 2.0, 1.4]:
			var od: Vector3 = e["out_dir"]
			LJ.stand(v, (e["door"] as Vector3) + od * d + Vector3(-od.z, 0.0, od.x) * side, e["door"])
			for _i in 40:
				await process_frame
			var w := v.hud.prompt_text()
			for verb: String in ["enter", "rest"]:
				if w.containsn(verb + " the sunken") or w.containsn(verb + " at the tavern"):
					out[verb] = int(out.get(verb, 0)) + 1
	return out


func _go() -> void:
	var j: Dictionary = await LJ.begin(self, "z_one_way")
	FlagonDoor.one_verb = true               # as the game ships it (the shared journey turned it off)
	v = j.get("v", null)
	if not bool(j.get("ok", false)):
		_ok("OW0", false, "a journey begins", j.get("error", ""))
		quit(1)
		return
	var o := v.get_node("ValleyOrientation") as ValleyOrientation
	o.choose("begin")
	for _i in 60:
		await process_frame
	var spots := _spots()
	var kinds := {}
	for who: String in spots:
		kinds[who.get_slice(" ", 0)] = true
	var up := await _walk()
	_ok("OW1", up.size() == 1 and spots.size() >= 4 and kinds.size() >= 3, "one of them before the welcome", [up, spots.keys(), _fh().met])

	var second := ""
	for who: String in spots:
		if who.begins_with("companion ") and who not in up:
			second = who
	var kept := _fh().met.duplicate()
	var stopped := await _walk([second], true)
	_ok("OW5", second != "" and stopped == [second], "who he stops before answers him", [second, stopped, _fh().met])
	await _walk(up)                                   # away from them, else they are met again at once
	_fh().met = kept
	(v.get_node("ValleyOrientation") as ValleyOrientation).line().set_first_met(0, kept)

	var me := v.player_actor.global_position
	var door := {"id": "ow7:door", "kind": ValleyLife.KIND, "provider": "factions", "pos": me + Vector3(0.0, 0.0, 1.5), "reach": 3.0, "fixed": true}
	var says := func(still: float, turn: float) -> bool:
		_fh()._still_s = still
		var t := _fh().pick(InteractPick.new(), [door], me, Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, deg_to_rad(turn)))
		_fh().met = kept.duplicate()
		return not t.is_empty()
	_fh().met = kept.duplicate()
	var reads := [says.call(0.0, 0.0), says.call(2.0, 0.0), says.call(2.0, 30.0)]
	ValleyFirstHour.planted_dumb_doors = true
	reads.append(says.call(2.0, 0.0))
	ValleyFirstHour.planted_dumb_doors = false
	_ok("OW7", _fh().pacing_systems() and reads == [false, true, false, false], "a door answers who stops and looks at it", reads)

	var saved: Variant = v.action_quick_save(true)
	var loaded: Variant = v.action_quick_load(true)
	for _i in 60:
		await process_frame
	v = (j["launcher"] as RealmLauncher).active_world as LivingValley
	var again := await _walk()
	_ok("OW2", again == up and _fh().pacing_systems(), "and the same one after a load", [again, _fh().met, saved, loaded])

	# OW6: one verb at the Flagon's door until the welcome.
	var verbs0 := await _verbs()
	_ok("OW6", verbs0.keys() == ["enter"] and int(verbs0["enter"]) >= 6, "before the welcome the door says one thing, from as far as it speaks", verbs0)

	var h0 := v.atmosphere_rig.get_hour()
	v.atmosphere_rig.set_hour(19.0, true)
	var dusk := await _verbs()
	v.atmosphere_rig.set_hour(h0, true)
	_ok("OW6a", dusk.has("rest"), "from dusk, when rooms are let, a tired man may ask for a bed, welcomed or not", dusk)

	o = v.get_node("ValleyOrientation") as ValleyOrientation
	o.line().set_fact(0, "spoke")
	var verbs1 := await _verbs()
	_ok("OW6b", verbs1.has("enter") and verbs1.has("rest"), "after it a bed can be asked for at the step again (this is what OW6 would see)", verbs1)
	var l := o.line()
	_ok("OW3a", l.is_welcomed(0), "Marta has welcomed him", l.current_step_id(0))
	var met := l.first_met(0)
	for k: String in met:
		met[k] = int(met[k]) - 11            # the gap is behind him
	l.set_first_met(0, met)
	_fh().met = met
	var story := ""
	for who: String in _spots():
		if who.begins_with("story "):
			story = who
	var after := await _walk(["stray hound", story, String(up[0]) if not up.is_empty() else "barrel"])
	_ok("OW3", story == "" and after == ["stray hound", up[0] if not up.is_empty() else ""], "then the next, and only the next; the first still answers", [after, _fh().met])

	ValleyFirstHour.planted_no_pacing = true
	var all := await _walk()
	ValleyFirstHour.planted_no_pacing = false
	_ok("OW4", all.size() >= 3, "planted: unpaced they all come up", all)
	print("ONE ON THE WAY: %d/%d passed" % [_checks - _failed, _checks])
	await LJ.finish(self, j)
	quit(1 if _failed > 0 else 0)

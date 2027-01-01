extends SceneTree
## Cloud Z, QA's V198 (docs/cloud/qa/ROWS_1.md): two companions, a stray hound, a great story and the performer's barrel all
## stand on the way from the market to the Flagon. Whoever asked to be shown the valley meets one of them before Marta has
## welcomed him, whatever he walks up to. The journey is a real New Journey; he is set down beside each of them in turn and
## the words on his screen are read.
##   OW1  before the welcome, five spots: the words of one of them only
##   OW2  after a quick save and a quick load it is still that one (the pacing was forgotten by a load)
##   OW3  after the welcome, and the gap, the next one comes up (the hound), and what comes third (a great story, or the barrel) waits its own gap; the first
##        one still answers, and so do his fellows (companions are one system)
##   OW6  in the hall a new journey has, the Flagon's door stands open and asks for no key, by day, at dusk and after the welcome: he walks
##        in. The bed is asked for at the bar's end: by day, until Marta has welcomed him, no words for it stand there; from dusk or once
##        he is welcomed they do. (Until 1 January this row read the old door, "Enter" and "Rest"; test_flagon_door still does.)
##   OW5  before the welcome he stops before a second companion: after a moment they answer, and passing by they still do not
##   OW4  planted: with the pacing off at least three come up, so the walk does reach them
##   godot --headless --path game --script res://tests/z/test_z_one_on_the_way.gd

const LJ := preload("res://tests/life/life_journey.gd")

var _failed := 0
var _checks := 0
var v: LivingValley


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(700)])


func _initialize() -> void:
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


## The words for a bed where he stands at the bar's end and looks at it, "" when there are none.
func _bed_words() -> String:
	LJ.stand(v, FlagonDoor.of(v).rest_point(Vector3.ZERO), FlagonHall.of(v).at("bed"))
	var said := ""
	for _i in 50:
		await process_frame
		if ValleyTalk.of(v).is_open():                     # Marta has called him over: her word first
			ValleyTalk.of(v).close()
			LJ.face(v, FlagonHall.of(v).at("bed"))
		if v.hud.prompt_text().containsn(LJ.ScreenWordsT.w("valley.hall.prompt_bed")):
			said = v.hud.prompt_text()
	return said


## The words the Flagon's door has on the way to it, 3.4 m out to its step, and a metre to either side: verb -> how often.
func _verbs() -> Dictionary:
	var e := FlagonDoor.of(v).entry()
	var out := {}
	for side: float in [-1.0, 0.0, 1.0]:
		for d: float in [2.8, 2.4, 2.0, 1.4]:
			var od: Vector3 = e["out_dir"]
			LJ.stand(v, (e["door"] as Vector3) + od * d + Vector3(-od.z, 0.0, od.x) * side, e["door"])
			for _i in 4:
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

	var saved: Variant = v.action_quick_save(true)
	var loaded: Variant = v.action_quick_load(true)
	for _i in 60:
		await process_frame
	v = (j["launcher"] as RealmLauncher).active_world as LivingValley
	var again := await _walk()
	_ok("OW2", again == up and _fh().pacing_systems(), "and the same one after a load", [again, _fh().met, saved, loaded])

	# OW6: the open door asks for no key; the bed is asked for at the bar.
	var own := FlagonDoor.of(v).own_hall()
	var verbs0 := await _verbs()
	var bed0 := await _bed_words()
	_ok("OW6", own and verbs0.is_empty() and bed0 == "", "before the welcome the open door has no verb, and no bed is offered past Marta", [own, verbs0, bed0])

	var h0 := v.atmosphere_rig.get_hour()
	v.atmosphere_rig.set_hour(19.0, true)
	var dusk := await _verbs()
	var bed1 := await _bed_words()
	v.atmosphere_rig.set_hour(h0, true)
	_ok("OW6a", dusk.is_empty() and bed1 != "", "from dusk, when rooms are let, a tired man may ask for a bed, welcomed or not", [dusk, bed1])

	o = v.get_node("ValleyOrientation") as ValleyOrientation
	o.line().set_fact(0, "spoke")
	var verbs1 := await _verbs()
	var bed2 := await _bed_words()
	_ok("OW6b", verbs1.is_empty() and bed2 != "", "after it a bed can be asked for by day again (this is what OW6 would see)", [verbs1, bed2])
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
	# (No great story stands on the way in the first evening any more, by QUESTS' rule: where there is none the barrel is the one that waits.)
	var waits := story if story != "" else "barrel"
	var after := await _walk(["stray hound", waits, String(up[0]) if not up.is_empty() else waits])
	_ok("OW3", waits not in up and after == ["stray hound", up[0] if not up.is_empty() else ""], "then the next, and only the next; the first still answers", [after, waits, _fh().met])

	ValleyFirstHour.planted_no_pacing = true
	var all := await _walk()
	ValleyFirstHour.planted_no_pacing = false
	_ok("OW4", all.size() >= 3, "planted: unpaced they all come up", all)
	print("ONE ON THE WAY: %d/%d passed" % [_checks - _failed, _checks])
	await LJ.finish(self, j)
	quit(1 if _failed > 0 else 0)

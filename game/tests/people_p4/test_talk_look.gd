extends SceneTree
## Whoever is spoken to is seen from the front (ResidentTalk's lens), whatever body they are drawn with and whoever keeps them where they
## stand. Measured on the drawn head, two seconds into the talk.
##   TL1  the lens is on, near the face, and the face is turned no more than 50 degrees off it; the eyes look near the lens
##   TL2  Ser Aldric drilling in the yard, whose body is the encounters' own, the same
##   TL3  one a room keeps in place ({"talk": {}}) turns to him; one who is held by others does not, and the lens goes round to the face
##   TL4  planted: Ser Aldric without his other body has no lens, and TL2 is red
##   TL7  the lens's own light is no more than the face lacks (test_talk_face has the rule)
##   godot --headless --path game --script res://tests/people_p4/test_talk_look.gd

const LC := preload("res://tests/life/life_country.gd")
const MOST_OFF := 50.0
const MOST_M := 2.6

var _passed := 0
var _failed := 0
var c: RefCounted


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String, detail: Variant = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", gid, what, str(detail).left(600)])


## The hero stands `side` degrees round from where they look, and speaks to them: {on, off, m, gaze}.
func _look(key: String, side: float, turned := 0.0) -> Dictionary:
	var v: LivingValley = c.v
	var talk := ValleyTalk.of(v)
	var a := talk._residents().agent(key)
	if a == null:
		return {}
	var body := talk._stand_in(a)
	var yaw := float(body["yaw"]) if not body.is_empty() else a.yaw
	var at := (body["pos"] as Vector3) if not body.is_empty() else a.pos
	var to := yaw + deg_to_rad(side)
	v.world.teleport_player(v.player_actor, at + Vector3(sin(to), 0.0, cos(to)) * 1.4 + Vector3.UP * 0.1)
	for _i in 10:
		await process_frame
	talk.talking_key = ""
	if not talk.use_key(key):
		return {"on": false, "used": false}
	if turned != 0.0:                    # whoever holds them turns them while they speak
		for _i in 30:
			await process_frame
		a.yaw = wrapf(a.yaw + deg_to_rad(turned), -PI, PI)
	var eyes := INF
	for i in 120:
		await process_frame
		var r0 := talk._speaker_rig(talk.talking)
		if i > 90 and r0 != null and talk.lens != null:      # (they may look round once at another who speaks)
			eyes = minf(eyes, r0.face.look_at.distance_to(talk.lens.global_position))
	var out := {"on": talk.lens != null and talk.lens.current and not talk.shot.is_empty()}
	var rig := talk._speaker_rig(talk.talking)
	if bool(out["on"]) and rig != null:
		var face := TalkLens.face_of(rig)
		var d := talk.lens.global_position - face
		out["m"] = snappedf(d.length(), 0.01)
		out["off"] = snappedf(absf(rad_to_deg(angle_difference(TalkLens.gaze_of(rig), atan2(d.x, d.z)))), 0.1)
		out["seen"] = rig.is_visible_in_tree()
		out["eyes"] = snappedf(eyes, 0.01)
		out["light"] = [snappedf(talk.lens.lies, 0.01), snappedf(talk.lens.adds, 0.01)]
	talk.close()
	for _i in 10:
		await process_frame
	return out


static func _good(r: Dictionary) -> bool:
	return bool(r.get("on", false)) and bool(r.get("seen", false)) and float(r["off"]) <= MOST_OFF and float(r["m"]) <= MOST_M and float(r["eyes"]) < 1.0


func _run() -> void:
	LC.LJ.FD.rooms = RoomsSwitch.NEW_JOURNEYS            # the rooms a player has, not the shared drivers' old ones
	c = LC.new()
	await c.boot_seed(self, "look", 1, {})
	FlagonDoor.one_verb = true
	var v: LivingValley = c.v
	v.rebuild_combat_encounters(true)
	v._mount_ai_stack(true)       # the bodies too (headless boots without them)
	await c.pass_to_hour(10.0)
	if ValleyOrientation.of(v) != null:
		ValleyOrientation.of(v).choose("begin")
	for _i in 60:
		await process_frame
	var talk := ValleyTalk.of(v)
	var got := {}
	for k: String in ["orin_forge", "torwald_reed", "rowan_ash", "odile_vane", "wendel_marsh", "edyth_barrow"]:
		got[k] = await _look(k, 70.0)
	_ok("TL7", got.values().all(func(r: Dictionary) -> bool: return r.has("light") and float(r["light"][0]) > 0.05 and (float(r["light"][1]) < 0.05 or float(r["light"][0]) + float(r["light"][1]) <= TalkLens.FACE_WANTS + 0.1)),
		"the lens gives a face only the light it lacks", got.values().map(func(r: Dictionary) -> Variant: return r.get("light", [])))
	_ok("TL1", got.values().filter(_good).size() == got.size(), "each of the town, spoken to from the side, is seen from the front", got)
	var al := talk._residents().agent("ser_aldric")
	var other := not talk._stand_in(al).is_empty()
	var behind := await _look("ser_aldric", 150.0)
	_ok("TL2", other and _good(behind), "Ser Aldric in the yard, spoken to from behind, turns and is seen", [other, behind])
	var a := talk._residents().agent("orin_forge")
	talk._residents().external_hold[a.eid] = {"talk": {}}
	var kept := await _look("orin_forge", 110.0)
	talk._residents().external_hold[a.eid] = true
	var held := await _look("orin_forge", 80.0)
	var turned := await _look("orin_forge", 20.0, 130.0)
	talk._residents().external_hold.erase(a.eid)
	_ok("TL3", _good(kept) and _good(held) and _good(turned), "one a room keeps turns to him; round one whom others hold goes the lens", [kept, held, turned])
	# a quarrel that has hold of her waits while he talks with her; planted: it goes on
	var waits: Array = []
	for planted: bool in [false, true]:
		ValleyTalk.planted_no_way = planted
		talk._residents().external_hold[a.eid] = {"matters": true}
		talk.talking_key = "orin_forge"
		talk.talk_to(talk._person_for({"key": "orin_forge"}))
		await process_frame
		waits.append((talk._residents().external_hold.get(a.eid, {}) as Dictionary).keys())
		talk.close()
		talk._residents().external_hold.erase(a.eid)
		await process_frame
	ValleyTalk.planted_no_way = false
	_ok("TL5", waits == [["talk"], ["matters"]], "a quarrel lets go of whom he talks with; planted: it does not", waits)
	# the road's card stands aside while somebody speaks
	var o := ValleyOrientation.of(v)
	o._choice = RoadChoicePanel.new()
	o._choice.configure({"title": "The Road In", "told": "Walk in"})
	var layer := CanvasLayer.new()
	o.add_child(layer)
	layer.add_child(o._choice)
	var shows := [layer.visible]
	talk.talking_key = "orin_forge"
	talk.talk_to(talk._person_for({"key": "orin_forge"}))
	for _i in 10:
		await process_frame
	shows.append(layer.visible)
	talk.close()
	for _i in 10:
		await process_frame
	shows.append(layer.visible)
	o._close_road_choice()
	_ok("TL6", shows == [true, false, true], "a card goes while somebody speaks with him, and comes back after", shows)
	ValleyTalk.planted_one_body = true
	var plain := await _look("ser_aldric", 0.0)
	ValleyTalk.planted_one_body = false
	_ok("TL4", not _good(plain), "planted: with no body but his own there is no picture of him", plain)
	print("TALK LOOK: %d passed, %d failed" % [_passed, _failed])
	await c.end("look")
	quit(1 if _failed > 0 else 0)

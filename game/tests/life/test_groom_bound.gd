extends SceneTree
## AUDIT_1 #4, the horse's half on its own: the stables' real action (ValleyActivityStations.perform_station_action
## "royal_stables" / "groom_destrier", what the card's button calls) bonds the destrier once a day, takes an hour, keeps
## each player slot's day apart and is saved with the slot. test_fix_forge plays the same through the card and the keys
## (FF4, FF5) but plants its fault on the forge only; here the grooming's own fault is planted.
##   GB1  the first grooming bonds and the clock runs about an hour
##   GB2  the second is refused, bonds nothing, takes no time, and says when
##   GB3  another slot has its own day: its grooming is not refused by the first slot's
##   GB4  saved and loaded, the first slot's day is still taken and the second's bond is not touched
##   GB5  the next day it bonds again
##   GB6  planted fault (ValleySkillLessons.planted_off, the bound let through as before the fix): GB2's check fails
## Run: godot --headless --path game --script res://tests/life/test_groom_bound.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _tick() -> int:
	return int(v.session.chronicle.call(&"get_tick"))


func _bond(slot: int) -> int:
	var st := v.activity_stations.horsemanship_sim.get_slot_state(slot)
	var ms: Dictionary = st.get("mounts", {})
	var m: Dictionary = ms.get(int(st.get("active_mount_id", 0)), {})
	return int(m.get("bond_milli", -1))


## One press of the stables' groom button for `slot`: {ok, bond (change), minutes, text}.
func _groom(slot: int) -> Dictionary:
	v.activity_stations.ensure_slot_initialized(slot)
	var b0 := _bond(slot)
	var t0 := _tick()
	var r := v.activity_stations.perform_station_action("royal_stables", "groom_destrier", slot)
	await _frames(6)
	return {"ok": bool(r.get("ok", false)), "bond": _bond(slot) - b0, "minutes": _tick() - t0, "text": String(r.get("text", ""))}


static func refused(r: Dictionary) -> bool:
	return not bool(r["ok"]) and int(r["bond"]) == 0 and int(r["minutes"]) <= 5 and String(r["text"]).contains("after dawn")


func _run() -> void:
	var j := await LJ.begin(self, "groom_bound")
	v = j.get("v")
	_gate("GB0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	await _frames(10)
	var slot := v.local_slot
	var bl := ValleySkillLessons.of(v.session)
	var a := await _groom(slot)
	_gate("GB1", bool(a["ok"]) and int(a["bond"]) > 0 and absi(int(a["minutes"]) - ValleySkillLessons.GROOM_MINUTES) <= 15,
		"the first grooming bonds the destrier and takes about an hour", str(a))
	var b := await _groom(slot)
	_gate("GB2", refused(b), "the second that day is refused: no bond, no time, and it says when", str(b))
	var other := slot + 1
	var c := await _groom(other)
	_gate("GB3", bool(c["ok"]) and int(c["bond"]) > 0 and refused(await _groom(other)), "another player's horse has its own day", str(c))

	var kept := bl.to_dict(slot)
	var fresh := ValleySkillLessons.new()
	var ld := fresh.from_dict(slot, JSON.parse_string(JSON.stringify(kept)))
	_gate("GB4", bool(ld["ok"]) and str(fresh.to_dict(slot)) == str(kept) and int((kept.get("bounds", {}) as Dictionary).get("groom", -1)) > _tick()
		and fresh.to_dict(other).is_empty(), "the slot's save section keeps the day taken, and only that slot's", str(kept))

	ValleyLawLife.pass_minutes(v, 1440)
	await _frames(6)
	var d := await _groom(slot)
	_gate("GB5", bool(d["ok"]) and int(d["bond"]) > 0, "the next day it bonds again", str(d))
	ValleySkillLessons.planted_off = true
	var e := await _groom(slot)
	ValleySkillLessons.planted_off = false
	_gate("GB6", not refused(e) and int(e["bond"]) > 0, "planted fault: with the bound off, GB2's check catches the free bond", str(e))
	await _end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("GROOM BOUND: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)

extends SceneTree
## What a finely worked house lets him do (HomeVisits.act_of, the `acts` of towns/home_words.json), in the walked town by the real key's own way:
##   godot --headless --path game --script res://tests/world/test_house_acts.gd
## HA1. a piece is looked at first; then its prompt says what can be done with it;
## HA2. the loaf put by goes into his pack, once a day, and the next day again;
## HA3. half an hour at the oven passes half an hour;
## HA4. every act of the table has its words, and a thing that can be made.
## PLANTED: a journey with the older rooms offers none of it.

const LJ := preload("res://tests/life/life_journey.gd")
const SITE := "cottage_sw"
var _bad := 0
var v: LivingValley
var hv: HomeVisits


func _initialize() -> void:
	_run.call_deferred()


func _ok(yes: bool, what: String) -> void:
	print(("  ok   " if yes else "  FAIL ") + what)
	_bad += 0 if yes else 1


func _target(kind: String) -> Dictionary:
	var looks: Array = hv.homes(v)[SITE]["looks"]
	for i in looks.size():
		if HomeVisits.plain_kind(String(looks[i]["kind"])) == kind:
			return {"id": "%s%s:%d" % [HomeVisits.ID_LOOK, SITE, i]}
	return {}


func _loaves() -> int:
	var n := 0
	for it: ItemModel in PlayerGear.of(v.session, v.local_slot).ledger.list_items(v.local_slot):
		n += 1 if it.base_id == "kit.bread" else 0
	return n


## `spots`: Vector3(x, z, foot) as the town's scatter keeps them.
func _bush_before(ins: Dictionary, spots: Array) -> bool:
	var xf: Transform3D = ins["xf"]
	var at: Vector3 = ins["front_door"]["at"]
	var a := xf * at
	var b := xf * (at + Vector3(0.0, 0.0, 3.0))
	return spots.any(func(p: Vector3) -> bool:
		var q := Vector2(p.x, p.y)
		return q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(a.x, a.z), Vector2(b.x, b.z))) < 2.0)


func _run() -> void:
	var said := 0
	var words: Dictionary = (HomeVisits.doc()["homes"] as Dictionary).merged(HomeVisits.doc()["trades"])
	for id: String in words:
		for k: String in ((words[id] as Dictionary).get("acts", {}) as Dictionary):
			var a: Dictionary = words[id]["acts"][k]
			said += 1
			_ok(String(a["do"]) in ["take", "warm"] and not String(a["prompt"]).is_empty() and not String(a["said"]).is_empty() and ((words[id] as Dictionary)["looks"] as Dictionary).has(k), "HA4 %s, %s: its words are there" % [id, k])
	_ok(said >= 2, "HA4 %d acts" % said)
	LJ.FD.rooms = RoomsSwitch.NEW_JOURNEYS
	var j: Dictionary = await LJ.begin(self, "house_acts")
	v = j.get("v")
	if not bool(j.ok):
		_ok(false, "a journey: " + String(j.get("error")))
		quit(1)
		return
	for _i in 60:
		await process_frame
	hv = ValleyLife.of(v).provider("home_visits") as HomeVisits
	_ok(hv != null, "the houses' provider")
	var ow: VoxelOverworld = v.world.overworld
	var spots: Array = ow._plant_spots.values()
	var before_doors: Array[String] = []
	var doors := 0
	for id2: String in ow.insides:
		var fd: Dictionary = ow.insides[id2]["front_door"]
		if fd.has("at"):
			doors += 1
			if _bush_before(ow.insides[id2], spots):
				before_doors.append(id2)
	_ok(doors >= 8 and spots.size() > 500 and before_doors.is_empty(), "HA5 no tree or bush within 2 m of the way to a door (%d doors, %d plants) %s" % [doors, spots.size(), str(before_doors)])
	var own: Dictionary = ow.insides[SITE]
	var out_there: Vector3 = (own["xf"] as Transform3D) * ((own["front_door"]["at"] as Vector3) + Vector3(1.0, 0.0, 2.0))
	_ok(_bush_before(own, [Vector3(out_there.x, out_there.z, 0.35)]), "HA5 PLANTED: a bush a metre beside the way is told")
	if hv == null:
		quit(1)
		return
	var bread := _target("bread")
	var oven := _target("oven")
	_ok(not bread.is_empty() and not oven.is_empty(), "the bakery has its bread and its oven")
	var before := hv.interact_prompt(v, bread)
	_ok(not before.contains("Take the loaf"), "HA1 first he looks: " + before)
	hv.use_interact_target(v, bread)
	_ok(hv.interact_prompt(v, bread).contains("Take the loaf"), "HA1 then he may take: " + hv.interact_prompt(v, bread))
	var had := _loaves()
	hv.use_interact_target(v, bread)
	_ok(_loaves() == had + 1, "HA2 a loaf in his pack (%d, then %d): %s" % [had, _loaves(), hv.last_text])
	hv.use_interact_target(v, bread)
	_ok(_loaves() == had + 1, "HA2 one a day: " + hv.last_text)
	ValleyOrientation.pass_minutes(v, 1440)
	hv.use_interact_target(v, bread)
	_ok(_loaves() == had + 2, "HA2 the next day again: " + hv.last_text)
	hv.use_interact_target(v, oven)
	var m := FlagonDoor.valley_minute_of_day(v)
	hv.use_interact_target(v, oven)
	_ok(posmod(FlagonDoor.valley_minute_of_day(v) - m, 1440) == 30, "HA3 half an hour at the oven (%d minutes)" % posmod(FlagonDoor.valley_minute_of_day(v) - m, 1440))
	OS.set_environment("REALM_ROOMS", "1")
	_ok(hv.act_of(v, SITE, "bread").is_empty(), "PLANTED: with the older rooms there is no loaf to take")
	OS.set_environment("REALM_ROOMS", "")
	await LJ.finish(self, j)
	print("test_house_acts: %s" % ("PASS" if _bad == 0 else "FAIL (%d)" % _bad))
	quit(0 if _bad == 0 else 1)

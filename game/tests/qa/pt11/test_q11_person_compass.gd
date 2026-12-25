extends "res://tests/qa/pt6/pq_day.gd"
## QA AUDIT_10: the way to a person of a village (ValleyHamlets.person_pos: compass, map mark, journal) leads to where they are.
## The three villages of the near country, each entered at its edge, at three hours; every grown resident asked for as if a matter
## sent him to them.
##   QC1  everybody's way leads into the village they live in (who is not in view is looked for at the door or square of their hour)
##   QC2  nobody's way leads to the map's middle
##   QC3  the control: the raw place of those not in view does lie at the map's middle, which is where batch 9 87964393d led
##   QC4  some residents were out of doors and not drawn, so that the question was asked at all
## Run: godot --headless --fixed-fps 60 --path game --script res://tests/qa/pt11/test_q11_person_compass.gd
var bad := 0


func check(id: String, ok: bool, what: String) -> void:
	bad += int(not ok)
	print("%s %s %s" % ["PASS" if ok else "FAIL", id, what])


func _run() -> void:
	p = PT.new(self, "q11")
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.key("ENTER")
	await p.frames(20)
	await p.close_all()
	var lv := p.v
	var asked := 0
	var undrawn := 0
	var wrong: Array = []
	var home: Array = []
	var after := 0
	for h: float in [9.0, 13.0, 18.0]:
		ValleyOrientation.pass_minutes(lv, int(fposmod(h - float(lv.atmosphere_rig.get_hour()), 24.0) * 60.0))
		for pl: Dictionary in lv.world.hamlet_places.filter(func(x: Dictionary) -> bool: return int(x["idx"]) > 0):
			var c: Vector2 = pl["pos"]
			var at := c + Vector2(float(pl["radius_m"]) * 0.8, 0)
			lv.world.teleport_player(lv.player_actor, Vector3(at.x, lv.world.ground_y_at(at.x, at.y) + 0.1, at.y))
			var t := Time.get_ticks_msec()
			await p.frames(5)
			while lv.world.is_held(lv.player_actor) and Time.get_ticks_msec() - t < 90000:
				await process_frame
			await p.frames(240)
			var sc := SettlementTalk.crowd_of(lv)
			for tw: SettlementCrowd.Town in sc.towns:
				if not tw.live or (tw.rec["pos"] as Vector2).distance_to(c) > 30.0:
					continue
				for a: SettlementCrowd.Agent in sc._all:
					if a.town != tw or a.phase == SettlementCrowd.PH_INDOORS or a.age == "child":
						continue
					asked += 1
					undrawn += int(not a.drawn)
					var hours: Array = [[0, 24, "centre", ""]]
					var run := {"id": tw.rec["id"], "other": tw.rec["id"], "people": {"who": {"key": a.key, "far": 0, "hours": hours}}}
					var q := ValleyHamlets.person_pos(lv, run, "who")
					var d := Vector2(q.x, q.z).distance_to(c)
					if d > float(pl["radius_m"]) + 40.0:
						wrong.append("%s of %s at %02d:00, %.0f m from their village" % [a.name, tw.rec["name"], int(h), d])
					if Vector2(q.x, q.z).length() < 1.0:
						home.append(a.name)
					after += int(not a.drawn and Vector2(a.pos.x, a.pos.z).length() < 1.0)
	check("QC1", wrong.is_empty(), "%d of %d people out of doors are looked for outside their village: %s" % [wrong.size(), asked, str(wrong.slice(0, 6))])
	check("QC2", home.is_empty(), "%d ways lead to the market cross at home" % home.size())
	check("QC3", after > 0, "%d of those not in view have no place of their own yet" % after)
	check("QC4", undrawn > 0, "%d of them were not drawn" % undrawn)
	print("q11 person compass: %d failed; errors %d %s" % [bad, p.trap.count, str(p.trap.lines).left(600)])
	quit(mini(bad, 1))
